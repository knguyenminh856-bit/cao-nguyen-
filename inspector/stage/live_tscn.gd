extends RefCounted
## Live .tscn / .tres parser & instantiator for Zero-Repack Web Inspector.
## Resolves [ext_resource] from live memory cache first (falling back to res://hd2d/* in .pck),
## builds [sub_resource] instances, constructs [node] hierarchies, applies live images/recipes to
## sprite_actor & terrain prefabs, and unwraps map roots that attach res://hd2d/rig.gd.


static func norm_res_path(p: String) -> String:
	var s := p.strip_edges().replace("\\", "/")
	if s == "":
		return ""
	if not s.begins_with("res://"):
		s = "res://" + s.trim_prefix("/")
	return s


static func instantiate_scene(
	tscn_text: String,
	live_cache: Dictionary,
	live_images: Dictionary = {},
	live_tscn_texts: Dictionary = {},
	errors: Array = [],
	depth: int = 0
) -> Node:
	if depth > 16:
		errors.append("live_tscn: maximum nested scene instantiation depth (16) exceeded")
		return null
	var sections := _parse_sections(tscn_text)
	if sections.is_empty():
		errors.append("live_tscn: empty or invalid .tscn content")
		return null

	var ctx := _ParseContext.new()
	ctx.live_cache = live_cache
	ctx.live_images = live_images
	ctx.live_tscn_texts = live_tscn_texts
	ctx.errors = errors
	ctx.depth = depth

	# Pass 1: [ext_resource]
	for sec in sections:
		if sec["tag"] == "ext_resource":
			var attrs: Dictionary = sec["attrs"]
			var id := String(attrs.get("id", ""))
			var raw_path := String(attrs.get("path", ""))
			var rtype := String(attrs.get("type", ""))
			var path := norm_res_path(raw_path)
			if id != "":
				ctx.ext_paths[id] = path
				ctx.ext_types[id] = rtype
				if live_cache.has(path):
					ctx.ext_resources[id] = live_cache[path]
				elif ResourceLoader.exists(path):
					ctx.ext_resources[id] = load(path)

	# Pass 2: [sub_resource] (pre-instantiate so forward SubResource references resolve, then apply props)
	var sub_secs: Array = []
	for sec in sections:
		if sec["tag"] == "sub_resource":
			var attrs: Dictionary = sec["attrs"]
			var id := String(attrs.get("id", ""))
			var rtype := String(attrs.get("type", ""))
			if id != "" and rtype != "":
				if ClassDB.class_exists(rtype) and ClassDB.can_instantiate(rtype):
					ctx.sub_resources[id] = ClassDB.instantiate(rtype)
					sub_secs.append(sec)
				else:
					errors.append("live_tscn: cannot instantiate sub_resource type '%s' (id=%s)" % [rtype, id])

	for sec in sub_secs:
		var id := String(sec["attrs"].get("id", ""))
		var res_obj: Object = ctx.sub_resources.get(id)
		if res_obj != null:
			_apply_object_props(res_obj, sec["props"], ctx)

	# Pass 3: [node]
	var root_node: Node = null
	for sec in sections:
		if sec["tag"] != "node":
			continue
		var attrs: Dictionary = sec["attrs"]
		var node_name := String(attrs.get("name", "Node"))
		var node_type := String(attrs.get("type", ""))
		var has_parent := attrs.has("parent")
		var parent_path := String(attrs.get("parent", ""))
		var inst_ref = attrs.get("instance", null)
		var groups_raw = attrs.get("groups", [])

		var props: Array = sec["props"]
		var is_root := not has_parent

		# Detect if root of a Map .tscn attaches res://hd2d/rig.gd — unwrap into plain Node3D container!
		var root_is_rig := false
		if is_root:
			for pair in props:
				if pair[0] == "script":
					var ext_id := _extract_ext_id(String(pair[1]))
					if ext_id != "":
						var sp := String(ctx.ext_paths.get(ext_id, ""))
						if sp == "res://hd2d/rig.gd" or sp.ends_with("/rig.gd"):
							root_is_rig = true
							break

		var node: Node = null
		var existing_override := false

		if root_is_rig:
			var map_root := Node3D.new()
			map_root.name = node_name
			var rig_props := {}
			for pair in props:
				var pk: String = pair[0]
				if pk == "script":
					continue
				var pv = _parse_expr(String(pair[1]), ctx)
				if pk in ["focus", "distance", "fov", "sun_golden", "moon"]:
					rig_props[pk] = pv
				else:
					map_root.set(pk, pv)
			map_root.set_meta("_map_rig_props", rig_props)
			node = map_root
		elif inst_ref != null:
			node = _instantiate_ext_scene(inst_ref, ctx)
			if node == null:
				node = Node3D.new()
			node.name = node_name
		elif node_type != "":
			if ClassDB.class_exists(node_type) and ClassDB.can_instantiate(node_type):
				var obj = ClassDB.instantiate(node_type)
				if obj is Node:
					node = obj
					node.name = node_name
				else:
					errors.append("live_tscn: type '%s' for node '%s' is not a Node" % [node_type, node_name])
					node = Node3D.new()
					node.name = node_name
			else:
				errors.append("live_tscn: unknown node type '%s' for '%s'" % [node_type, node_name])
				node = Node3D.new()
				node.name = node_name
		elif has_parent and root_node != null:
			# Override on an existing child inside an instanced scene
			var pnode := root_node if parent_path == "." else root_node.get_node_or_null(NodePath(parent_path))
			if pnode != null:
				node = pnode.get_node_or_null(NodePath(node_name))
				if node != null:
					existing_override = true
			if node == null:
				node = Node3D.new()
				node.name = node_name
		else:
			node = Node3D.new()
			node.name = node_name

		# Add groups before script/props
		if groups_raw is Array:
			for g in groups_raw:
				var gs := String(g)
				if gs != "":
					node.add_to_group(gs, true)

		if not root_is_rig:
			_apply_node_props_and_hooks(node, props, ctx)

		if is_root:
			root_node = node
		elif not existing_override and root_node != null:
			var parent_node := root_node if parent_path == "." else root_node.get_node_or_null(NodePath(parent_path))
			if parent_node == null:
				errors.append("live_tscn: parent '%s' not found for node '%s', attaching to root" % [parent_path, node_name])
				parent_node = root_node
			parent_node.add_child(node)
			node.owner = root_node

	# Pass 4: [connection]
	if root_node != null:
		for sec in sections:
			if sec["tag"] == "connection":
				var attrs: Dictionary = sec["attrs"]
				var sig_name := String(attrs.get("signal", ""))
				var from_p := String(attrs.get("from", "."))
				var to_p := String(attrs.get("to", "."))
				var method_name := String(attrs.get("method", ""))
				if sig_name != "" and method_name != "":
					var fn := root_node if from_p == "." else root_node.get_node_or_null(NodePath(from_p))
					var tn := root_node if to_p == "." else root_node.get_node_or_null(NodePath(to_p))
					if fn != null and tn != null and fn.has_signal(sig_name) and tn.has_method(method_name):
						var cb := Callable(tn, method_name)
						if not fn.is_connected(sig_name, cb):
							fn.connect(sig_name, cb)

	return root_node


static func parse_tres(
	tres_text: String,
	live_cache: Dictionary,
	live_images: Dictionary = {},
	live_tscn_texts: Dictionary = {},
	errors: Array = []
) -> Resource:
	var sections := _parse_sections(tres_text)
	if sections.is_empty():
		return null
	var ctx := _ParseContext.new()
	ctx.live_cache = live_cache
	ctx.live_images = live_images
	ctx.live_tscn_texts = live_tscn_texts
	ctx.errors = errors

	var root_type := ""
	for sec in sections:
		if sec["tag"] == "gd_resource":
			root_type = String(sec["attrs"].get("type", ""))
		elif sec["tag"] == "ext_resource":
			var id := String(sec["attrs"].get("id", ""))
			var path := norm_res_path(String(sec["attrs"].get("path", "")))
			if id != "":
				ctx.ext_paths[id] = path
				ctx.ext_types[id] = String(sec["attrs"].get("type", ""))
				if live_cache.has(path):
					ctx.ext_resources[id] = live_cache[path]
				elif ResourceLoader.exists(path):
					ctx.ext_resources[id] = load(path)
		elif sec["tag"] == "sub_resource":
			var id := String(sec["attrs"].get("id", ""))
			var rtype := String(sec["attrs"].get("type", ""))
			if id != "" and rtype != "" and ClassDB.class_exists(rtype) and ClassDB.can_instantiate(rtype):
				var sub_obj = ClassDB.instantiate(rtype)
				ctx.sub_resources[id] = sub_obj
				_apply_object_props(sub_obj, sec["props"], ctx)

	for sec in sections:
		if sec["tag"] == "resource":
			var res: Resource = null
			if root_type != "" and ClassDB.class_exists(root_type) and ClassDB.can_instantiate(root_type):
				res = ClassDB.instantiate(root_type) as Resource
			else:
				res = Resource.new()
			if res != null:
				_apply_object_props(res, sec["props"], ctx)
			return res
	return null


static func _instantiate_ext_scene(inst_ref: Variant, ctx: _ParseContext) -> Node:
	if inst_ref is PackedScene:
		return (inst_ref as PackedScene).instantiate()
	var ext_id := ""
	if inst_ref is Dictionary and inst_ref.has("_ext_id"):
		ext_id = String(inst_ref["_ext_id"])
	elif inst_ref is String:
		ext_id = _extract_ext_id(String(inst_ref))
		if ext_id == "":
			ext_id = String(inst_ref)
	if ext_id != "":
		var path := String(ctx.ext_paths.get(ext_id, ""))
		if path != "" and ctx.live_tscn_texts.has(path):
			return instantiate_scene(
				String(ctx.live_tscn_texts[path]),
				ctx.live_cache,
				ctx.live_images,
				ctx.live_tscn_texts,
				ctx.errors,
				ctx.depth + 1
			)
		var res_val = ctx.ext_resources.get(ext_id, null)
		if res_val is PackedScene:
			return (res_val as PackedScene).instantiate()
		elif res_val is Script and (res_val as Script).can_instantiate():
			var obj = (res_val as Script).new()
			if obj is Node:
				return obj
		if path != "" and ResourceLoader.exists(path):
			var loaded := load(path)
			if loaded is PackedScene:
				return (loaded as PackedScene).instantiate()
		ctx.errors.append("live_tscn: cannot instantiate ExtResource('%s') path='%s'" % [ext_id, path])
	return null


static func _apply_node_props_and_hooks(node: Node, props: Array, ctx: _ParseContext) -> void:
	# 1. Apply 'script' property first so exported script variables exist on `node`
	for pair in props:
		if pair[0] == "script":
			var scr_val = _parse_expr(String(pair[1]), ctx)
			if scr_val is Script:
				node.set_script(scr_val)
			break

	# 2. Apply all remaining properties in order
	for pair in props:
		var k: String = pair[0]
		if k == "script":
			continue
		var val = _parse_expr(String(pair[1]), ctx)
		_set_prop_safe(node, k, val)

	# 3. Special live hooks for HD-2D prefabs: sprite_actor & terrain
	if node.has_method("set_live_image"):
		var tp := norm_res_path(String(node.get("texture_path") if node.get("texture_path") != null else ""))
		if tp != "" and ctx.live_images.has(tp):
			var fc := int(node.get("frames")) if node.get("frames") != null else 1
			node.call("set_live_image", ctx.live_images[tp], maxi(1, fc))

	if node.has_method("set_live_recipe"):
		var rp := norm_res_path(String(node.get("recipe_path") if node.get("recipe_path") != null else ""))
		var dp := norm_res_path(String(node.get("data_path") if node.get("data_path") != null else ""))
		if rp != "" and ctx.live_cache.has(rp):
			var cached_scr = ctx.live_cache[rp]
			if cached_scr is Script and (cached_scr as Script).can_instantiate():
				node.call("set_live_recipe", (cached_scr as Script).new())
			elif cached_scr is Object:
				node.call("set_live_recipe", cached_scr)
		elif rp != "" and (ResourceLoader.has_cached(rp) or ResourceLoader.exists(rp)):
			var loaded_scr := load(rp)
			if loaded_scr is Script and (loaded_scr as Script).can_instantiate():
				node.call("set_live_recipe", (loaded_scr as Script).new())
		elif (rp != "" or dp != ""):
			# Mobile Zero-Repack fallback: if .res was skipped for 4G speed, bind any bundled terrain recipe .gd
			for k in ctx.live_cache:
				var cand = ctx.live_cache[k]
				if cand is GDScript and (cand as GDScript).get_script_constant_map().has("BOUNDS") and (cand as GDScript).can_instantiate():
					node.call("set_live_recipe", (cand as GDScript).new())
					break


static func _apply_object_props(obj: Object, props: Array, ctx: _ParseContext) -> void:
	# Apply script first if present
	for pair in props:
		if pair[0] == "script":
			var scr_val = _parse_expr(String(pair[1]), ctx)
			if scr_val is Script:
				obj.set_script(scr_val)
			break

	# For Animation resources, ensure tracks exist before setting tracks/<idx>/...
	if obj is Animation:
		var anim := obj as Animation
		for pair in props:
			var k: String = pair[0]
			if k.begins_with("tracks/") and k.ends_with("/type"):
				var parts := k.split("/")
				if parts.size() == 3:
					var tidx := parts[1].to_int()
					var ttype_str := String(_parse_expr(String(pair[1]), ctx))
					while anim.get_track_count() <= tidx:
						anim.add_track(_anim_track_type(ttype_str))

	for pair in props:
		var k: String = pair[0]
		if k == "script":
			continue
		if obj is Animation and k.begins_with("tracks/") and k.ends_with("/type"):
			continue
		var val = _parse_expr(String(pair[1]), ctx)
		_set_prop_safe(obj, k, val)


static func _anim_track_type(t: String) -> int:
	match t:
		"position_3d":
			return Animation.TYPE_POSITION_3D
		"rotation_3d":
			return Animation.TYPE_ROTATION_3D
		"scale_3d":
			return Animation.TYPE_SCALE_3D
		"blend_shape":
			return Animation.TYPE_BLEND_SHAPE
		"method":
			return Animation.TYPE_METHOD
		"bezier":
			return Animation.TYPE_BEZIER
	return Animation.TYPE_VALUE


static func _set_prop_safe(obj: Object, key: String, val: Variant) -> void:
	if obj is ShaderMaterial and key.begins_with("shader_parameter/"):
		(obj as ShaderMaterial).set_shader_parameter(key.substr(17), val)
		return
	if key.begins_with("metadata/"):
		obj.set_meta(key.substr(9), val)
		return
	obj.set(key, val)


static func _extract_ext_id(raw: String) -> String:
	var s := raw.strip_edges()
	if s.begins_with("ExtResource(") and s.ends_with(")"):
		var inner := s.substr(12, s.length() - 13).strip_edges()
		if inner.length() >= 2 and inner.begins_with("\"") and inner.ends_with("\""):
			return inner.substr(1, inner.length() - 2)
		return inner
	return ""


# =============================================================================
# Section & Line Splitting
# =============================================================================

static func _parse_sections(text: String) -> Array:
	var lines := text.replace("\r\n", "\n").split("\n")
	var sections: Array = []
	var cur_sec := {}
	var i := 0
	var n := lines.size()

	while i < n:
		var raw_line := lines[i]
		var stripped := raw_line.strip_edges()
		i += 1
		if stripped == "" or stripped.begins_with(";"):
			continue
		if _is_section_header_line(stripped):
			cur_sec = _parse_section_header(stripped, _ParseContext.new())
			cur_sec["props"] = []
			sections.append(cur_sec)
			continue
		if cur_sec.is_empty():
			continue
		var eq_idx := _find_top_level_equals(raw_line)
		if eq_idx < 0:
			continue
		var key := raw_line.substr(0, eq_idx).strip_edges()
		var val_acc := raw_line.substr(eq_idx + 1).strip_edges()
		while _unclosed_count(val_acc) > 0 and i < n:
			val_acc += "\n" + lines[i]
			i += 1
		(cur_sec["props"] as Array).append([key, val_acc])

	return sections


static func _is_section_header_line(s: String) -> bool:
	if not s.begins_with("[") or not s.ends_with("]"):
		return false
	var depth := 0
	var in_str := false
	var esc := false
	for idx in s.length():
		var ch := s[idx]
		if in_str:
			if esc:
				esc = false
			elif ch == "\\":
				esc = true
			elif ch == "\"":
				in_str = false
		else:
			if ch == "\"":
				in_str = true
			elif ch == "[":
				depth += 1
			elif ch == "]":
				depth -= 1
				if depth == 0 and idx < s.length() - 1:
					return false
	return depth == 0 and not in_str


static func _find_top_level_equals(s: String) -> int:
	var in_str := false
	var esc := false
	for idx in s.length():
		var ch := s[idx]
		if in_str:
			if esc:
				esc = false
			elif ch == "\\":
				esc = true
			elif ch == "\"":
				in_str = false
		else:
			if ch == "\"":
				in_str = true
			elif ch == "=":
				return idx
	return -1


static func _unclosed_count(s: String) -> int:
	var depth := 0
	var in_str := false
	var esc := false
	for idx in s.length():
		var ch := s[idx]
		if in_str:
			if esc:
				esc = false
			elif ch == "\\":
				esc = true
			elif ch == "\"":
				in_str = false
		else:
			if ch == ";":
				# Comment until newline
				var nl := s.find("\n", idx)
				if nl < 0:
					break
				continue
			if ch == "\"":
				in_str = true
			elif ch == "(" or ch == "[" or ch == "{":
				depth += 1
			elif ch == ")" or ch == "]" or ch == "}":
				depth = maxi(0, depth - 1)
	return depth + (1 if in_str else 0)


static func _parse_section_header(header_line: String, ctx: _ParseContext) -> Dictionary:
	var body := header_line.substr(1, header_line.length() - 2).strip_edges()
	var p := _ExprCursor.new(body, ctx)
	p.skip_ws()
	var tag := p.read_ident()
	var attrs := {}
	while not p.eof():
		p.skip_ws()
		if p.eof():
			break
		var k := p.read_attr_key()
		if k == "":
			break
		p.skip_ws()
		if p.peek() == "=":
			p.pos += 1
			p.skip_ws()
			if k == "instance":
				# Keep symbolic ExtResource reference so Pass 3 can resolve after Pass 1
				var start := p.pos
				var _dummy = p.parse_value(true)
				attrs[k] = body.substr(start, p.pos - start).strip_edges()
			else:
				attrs[k] = p.parse_value(true)
		else:
			attrs[k] = true
	return {"tag": tag, "attrs": attrs}


static func _parse_expr(expr_str: String, ctx: _ParseContext) -> Variant:
	var p := _ExprCursor.new(expr_str, ctx)
	return p.parse_value(false)


# =============================================================================
# Internal Context & Recursive-Descent Value Parser
# =============================================================================

class _ParseContext extends RefCounted:
	var live_cache: Dictionary = {}
	var live_images: Dictionary = {}
	var live_tscn_texts: Dictionary = {}
	var ext_paths: Dictionary = {}
	var ext_types: Dictionary = {}
	var ext_resources: Dictionary = {}
	var sub_resources: Dictionary = {}
	var errors: Array = []
	var depth: int = 0


class _ExprCursor extends RefCounted:
	var s: String
	var len_s: int
	var pos: int = 0
	var ctx: _ParseContext

	func _init(src: String, c: _ParseContext) -> void:
		s = src
		len_s = src.length()
		ctx = c

	func eof() -> bool:
		return pos >= len_s

	func peek() -> String:
		return s[pos] if pos < len_s else ""

	func skip_ws() -> void:
		while pos < len_s:
			var ch := s[pos]
			if ch == " " or ch == "\t" or ch == "\n" or ch == "\r":
				pos += 1
			elif ch == ";":
				while pos < len_s and s[pos] != "\n":
					pos += 1
			else:
				break

	func read_ident() -> String:
		skip_ws()
		var start := pos
		while pos < len_s:
			var ch := s[pos]
			var code := ch.unicode_at(0)
			var ok := (code >= 65 and code <= 90) or (code >= 97 and code <= 122) or (code >= 48 and code <= 57) or ch == "_"
			if ok:
				pos += 1
			else:
				break
		return s.substr(start, pos - start)

	func read_attr_key() -> String:
		skip_ws()
		var start := pos
		while pos < len_s:
			var ch := s[pos]
			if ch == "=" or ch == " " or ch == "\t" or ch == "\n" or ch == "\r":
				break
			pos += 1
		return s.substr(start, pos - start)

	func read_string() -> String:
		if peek() != "\"":
			return ""
		pos += 1
		var out := ""
		while pos < len_s:
			var ch := s[pos]
			pos += 1
			if ch == "\"":
				break
			if ch == "\\" and pos < len_s:
				var esc := s[pos]
				pos += 1
				match esc:
					"n":
						out += "\n"
					"t":
						out += "\t"
					"r":
						out += "\r"
					"\"":
						out += "\""
					"\\":
						out += "\\"
					_:
						out += esc
			else:
				out += ch
		return out

	func parse_value(symbolic_ext: bool = false) -> Variant:
		skip_ws()
		if eof():
			return null
		var ch := peek()
		if ch == "\"":
			return read_string()
		if ch == "&" and pos + 1 < len_s and s[pos + 1] == "\"":
			pos += 1
			return StringName(read_string())
		if ch == "^" and pos + 1 < len_s and s[pos + 1] == "\"":
			pos += 1
			return NodePath(read_string())
		if ch == "[":
			return _parse_array(symbolic_ext)
		if ch == "{":
			return _parse_dict(symbolic_ext)
		if (ch >= "0" and ch <= "9") or ch == "-" or ch == "+" or ch == ".":
			# Check -inf
			if s.substr(pos, 4) == "-inf":
				pos += 4
				return -INF
			return _parse_number()

		var start := pos
		var ident := read_ident()
		if ident == "":
			pos += 1
			return null
		match ident:
			"true":
				return true
			"false":
				return false
			"null":
				return null
			"inf":
				return INF
			"nan":
				return NAN

		skip_ws()
		# Typed array syntax: Array[Type]([...])
		if ident == "Array" and peek() == "[":
			var bracket_depth := 0
			while pos < len_s:
				if s[pos] == "[":
					bracket_depth += 1
				elif s[pos] == "]":
					bracket_depth -= 1
					if bracket_depth == 0:
						pos += 1
						break
				pos += 1
			skip_ws()
			if peek() == "(":
				var args := _parse_call_args(symbolic_ext)
				return args[0] if args.size() > 0 else []
			return []

		if peek() == "(":
			var args := _parse_call_args(symbolic_ext)
			var raw_call := s.substr(start, pos - start)
			return _construct(ident, args, raw_call, symbolic_ext)

		return ident

	func _parse_number() -> Variant:
		var start := pos
		var is_float := false
		if peek() == "-" or peek() == "+":
			pos += 1
		if pos + 1 < len_s and s[pos] == "0" and (s[pos + 1] == "x" or s[pos + 1] == "X"):
			pos += 2
			while pos < len_s:
				var c := s[pos]
				if (c >= "0" and c <= "9") or (c >= "a" and c <= "f") or (c >= "A" and c <= "F") or c == "_":
					pos += 1
				else:
					break
			return s.substr(start, pos - start).hex_to_int()
		while pos < len_s:
			var c := s[pos]
			if c >= "0" and c <= "9" or c == "_":
				pos += 1
			elif c == ".":
				is_float = true
				pos += 1
			elif c == "e" or c == "E":
				is_float = true
				pos += 1
				if pos < len_s and (s[pos] == "-" or s[pos] == "+"):
					pos += 1
			else:
				break
		var num_str := s.substr(start, pos - start)
		return num_str.to_float() if is_float else num_str.to_int()

	func _parse_array(symbolic_ext: bool) -> Array:
		pos += 1 # skip '['
		var arr: Array = []
		while not eof():
			skip_ws()
			if peek() == "]":
				pos += 1
				break
			arr.append(parse_value(symbolic_ext))
			skip_ws()
			if peek() == ",":
				pos += 1
			elif peek() == "]":
				pos += 1
				break
			else:
				break
		return arr

	func _parse_dict(symbolic_ext: bool) -> Dictionary:
		pos += 1 # skip '{'
		var d := {}
		while not eof():
			skip_ws()
			if peek() == "}":
				pos += 1
				break
			var k = parse_value(symbolic_ext)
			skip_ws()
			if peek() == ":":
				pos += 1
			var v = parse_value(symbolic_ext)
			d[k] = v
			skip_ws()
			if peek() == ",":
				pos += 1
			elif peek() == "}":
				pos += 1
				break
			else:
				break
		return d

	func _parse_call_args(symbolic_ext: bool) -> Array:
		pos += 1 # skip '('
		var args: Array = []
		while not eof():
			skip_ws()
			if peek() == ")":
				pos += 1
				break
			args.append(parse_value(symbolic_ext))
			skip_ws()
			if peek() == ",":
				pos += 1
			elif peek() == ")":
				pos += 1
				break
			else:
				break
		return args

	func _construct(ident: String, a: Array, raw_call: String, symbolic_ext: bool) -> Variant:
		match ident:
			"ExtResource":
				var eid := String(a[0]) if a.size() > 0 else ""
				if symbolic_ext:
					return {"_ext_id": eid}
				return ctx.ext_resources.get(eid, null)
			"SubResource":
				var sid := String(a[0]) if a.size() > 0 else ""
				return ctx.sub_resources.get(sid, null)
			"NodePath":
				return NodePath(String(a[0]) if a.size() > 0 else "")
			"StringName":
				return StringName(String(a[0]) if a.size() > 0 else "")
			"Vector2":
				return Vector2(float(a[0]), float(a[1])) if a.size() >= 2 else Vector2.ZERO
			"Vector2i":
				return Vector2i(int(a[0]), int(a[1])) if a.size() >= 2 else Vector2i.ZERO
			"Vector3":
				return Vector3(float(a[0]), float(a[1]), float(a[2])) if a.size() >= 3 else Vector3.ZERO
			"Vector3i":
				return Vector3i(int(a[0]), int(a[1]), int(a[2])) if a.size() >= 3 else Vector3i.ZERO
			"Vector4":
				return Vector4(float(a[0]), float(a[1]), float(a[2]), float(a[3])) if a.size() >= 4 else Vector4.ZERO
			"Vector4i":
				return Vector4i(int(a[0]), int(a[1]), int(a[2]), int(a[3])) if a.size() >= 4 else Vector4i.ZERO
			"Rect2":
				if a.size() == 2 and a[0] is Vector2 and a[1] is Vector2:
					return Rect2(a[0], a[1])
				return Rect2(float(a[0]), float(a[1]), float(a[2]), float(a[3])) if a.size() >= 4 else Rect2()
			"Rect2i":
				if a.size() == 2 and a[0] is Vector2i and a[1] is Vector2i:
					return Rect2i(a[0], a[1])
				return Rect2i(int(a[0]), int(a[1]), int(a[2]), int(a[3])) if a.size() >= 4 else Rect2i()
			"Color":
				if a.size() == 1 and a[0] is String:
					return Color.html(String(a[0]))
				if a.size() == 2 and a[0] is String:
					var c := Color.html(String(a[0]))
					c.a = float(a[1])
					return c
				if a.size() == 3:
					return Color(float(a[0]), float(a[1]), float(a[2]), 1.0)
				if a.size() >= 4:
					return Color(float(a[0]), float(a[1]), float(a[2]), float(a[3]))
				return Color.WHITE
			"Quaternion":
				return Quaternion(float(a[0]), float(a[1]), float(a[2]), float(a[3])) if a.size() >= 4 else Quaternion.IDENTITY
			"Plane":
				if a.size() == 2 and a[0] is Vector3:
					return Plane(a[0], float(a[1]))
				return Plane(float(a[0]), float(a[1]), float(a[2]), float(a[3])) if a.size() >= 4 else Plane.PLANE_XZ
			"AABB":
				if a.size() == 2 and a[0] is Vector3 and a[1] is Vector3:
					return AABB(a[0], a[1])
				if a.size() >= 6:
					return AABB(Vector3(float(a[0]), float(a[1]), float(a[2])), Vector3(float(a[3]), float(a[4]), float(a[5])))
				return AABB()
			"Transform3D", "Basis", "Transform2D", "Projection":
				var parsed = str_to_var(raw_call)
				if parsed != null:
					return parsed
				if ident == "Transform3D" and a.size() == 2 and a[0] is Basis and a[1] is Vector3:
					return Transform3D(a[0], a[1])
				if ident == "Basis" and a.size() == 3 and a[0] is Vector3:
					return Basis(a[0], a[1], a[2])
				return Transform3D.IDENTITY if ident == "Transform3D" else Basis.IDENTITY
			"PackedByteArray":
				if a.size() == 1 and a[0] is String:
					return Marshalls.base64_to_raw(String(a[0]))
				var pba := PackedByteArray()
				pba.resize(a.size())
				for idx in a.size():
					pba[idx] = int(a[idx])
				return pba
			"PackedInt32Array":
				var pia := PackedInt32Array()
				pia.resize(a.size())
				for idx in a.size():
					pia[idx] = int(a[idx])
				return pia
			"PackedInt64Array":
				var p64 := PackedInt64Array()
				p64.resize(a.size())
				for idx in a.size():
					p64[idx] = int(a[idx])
				return p64
			"PackedFloat32Array":
				var pfa := PackedFloat32Array()
				pfa.resize(a.size())
				for idx in a.size():
					pfa[idx] = float(a[idx])
				return pfa
			"PackedFloat64Array":
				var pf64 := PackedFloat64Array()
				pf64.resize(a.size())
				for idx in a.size():
					pf64[idx] = float(a[idx])
				return pf64
			"PackedStringArray":
				var psa := PackedStringArray()
				psa.resize(a.size())
				for idx in a.size():
					psa[idx] = String(a[idx])
				return psa
			"PackedVector2Array":
				var pv2 := PackedVector2Array()
				if a.size() > 0 and a[0] is Vector2:
					pv2.resize(a.size())
					for idx in a.size():
						pv2[idx] = a[idx]
				else:
					var cnt := a.size() / 2
					pv2.resize(cnt)
					for idx in cnt:
						pv2[idx] = Vector2(float(a[idx * 2]), float(a[idx * 2 + 1]))
				return pv2
			"PackedVector3Array":
				var pv3 := PackedVector3Array()
				if a.size() > 0 and a[0] is Vector3:
					pv3.resize(a.size())
					for idx in a.size():
						pv3[idx] = a[idx]
				else:
					var cnt := a.size() / 3
					pv3.resize(cnt)
					for idx in cnt:
						pv3[idx] = Vector3(float(a[idx * 3]), float(a[idx * 3 + 1]), float(a[idx * 3 + 2]))
				return pv3
			"PackedColorArray":
				var pca := PackedColorArray()
				if a.size() > 0 and a[0] is Color:
					pca.resize(a.size())
					for idx in a.size():
						pca[idx] = a[idx]
				else:
					var cnt := a.size() / 4
					pca.resize(cnt)
					for idx in cnt:
						pca[idx] = Color(float(a[idx * 4]), float(a[idx * 4 + 1]), float(a[idx * 4 + 2]), float(a[idx * 4 + 3]))
				return pca
		var fallback = str_to_var(raw_call)
		return fallback
