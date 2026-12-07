/* ==========================================================================
   Cao Nguyên HD-2D — 2.5D/3D Interactive Blueprint & Scope Zone Editor (F2)
   Reads live data from `/api/blueprint`, supports Orbit 3D / Top 2D / Low 3D,
   Drag-Move, 8-Handle Resize, Direct 3D Height Handle, Group/Merge/Ungroup/Split,
   Scope Zones, Lock-Outside-Zones, Undo/Redo, Mobile Touch & Export.
   ========================================================================== */

(() => {
  'use strict';

  const CATEGORY_LABELS = {
    building: 'Tòa nhà',
    shed: 'Nhà xe / Mái che',
    sports: 'Sàn thể thao',
    paved: 'Sân / Lối đi lát',
    garden: 'Bồn hoa / Cây xanh',
    fence: 'Hàng rào / Cổng',
    road: 'Đường giao thông',
    prop: 'Item nhỏ / Tiện ích',
  };

  const CATEGORY_COLORS = {
    building: '#d95b43',
    shed: '#b94a48',
    sports: '#cbd5e1',
    paved: '#c2cbd4',
    garden: '#4eb86b',
    fence: '#64748b',
    road: '#64748b',
    prop: '#2563eb',
  };

  const ADD_PRESETS = {
    building: { label: 'Tòa nhà mới', category: 'building', color: '#d95b43', w: 8, d: 6, y_base: 0, height: 7.4, floors: 2, shape: 'box' },
    shed: { label: 'Nhà xe mái che mới', category: 'shed', color: '#b94a48', w: 10, d: 4, y_base: 0, height: 3.2, floors: 1, shape: 'box' },
    sports: { label: 'Sàn thể thao mới', category: 'sports', color: '#cbd5e1', w: 14, d: 10, y_base: 0, height: 0.38, floors: 0, shape: 'box' },
    paved: { label: 'Sân / Lối đi mới', category: 'paved', color: '#c2cbd4', w: 8, d: 4, y_base: 0, height: 0.05, floors: 0, shape: 'box' },
    round_garden: { label: 'Bồn hoa tròn mới', category: 'garden', color: '#4eb86b', w: 4, d: 4, y_base: 0, height: 0.45, floors: 0, shape: 'cylinder' },
    lawn: { label: 'Bồn cỏ xanh mới', category: 'garden', color: '#4eb86b', w: 6, d: 3, y_base: 0, height: 0.37, floors: 0, shape: 'box' },
    fence: { label: 'Hàng rào / Cổng mới', category: 'fence', color: '#64748b', w: 6, d: 0.5, y_base: 0, height: 2.0, floors: 0, shape: 'box' },
    prop: { label: 'Item nhỏ / Tiện ích mới', category: 'prop', color: '#2563eb', w: 1.5, d: 1.5, y_base: 0, height: 2.0, floors: 0, shape: 'box' },
  };

  // Normalized XZ polygons from models/san_bai/dao_co_san_truoc/dao_co_san_truoc.gd
  const NORM_PENTAGON = [
    [-0.60 / 8.4, -3.80 / 7.6],
    [ 3.80 / 8.4, -3.55 / 7.6],
    [ 4.20 / 8.4,  1.40 / 7.6],
    [ 1.80 / 8.4,  3.80 / 7.6],
    [-3.60 / 8.4,  3.70 / 7.6],
    [-4.20 / 8.4,  0.60 / 7.6],
  ];

  const NORM_TRAPEZOID = [
    [-1.60 / 7.2, -2.90 / 5.8],
    [ 1.40 / 7.2, -2.90 / 5.8],
    [ 2.60 / 7.2, -2.20 / 5.8],
    [ 3.60 / 7.2,  0.80 / 5.8],
    [ 3.45 / 7.2,  2.15 / 5.8],
    [ 2.35 / 7.2,  2.90 / 5.8],
    [-2.55 / 7.2,  2.90 / 5.8],
    [-3.55 / 7.2,  2.05 / 5.8],
    [-3.60 / 7.2,  0.70 / 5.8],
    [-2.65 / 7.2, -2.15 / 5.8],
  ];

  const SNAP_MODES = [0.5, 0.1, 0];

  const bp = {
    active: false,
    loaded: false,
    dirty: false,
    theme: 'light', // 'light' | 'dark'

    bounds: { x_min: -54, z_min: -30, x_max: 54, z_max: 26, w: 108, d: 56 },
    baselineBlocks: [],
    baselineById: new Map(),
    blocks: [],
    scopeZones: [],
    globalNote: '',
    lockOutsideZones: true,

    selectedIds: new Set(),
    activeZoneId: null,
    tool: 'select', // 'select' | 'pan' | 'draw_zone' | 'orbit'
    multiSelect: false,
    snapIdx: 0, // index into SNAP_MODES
    snapEdge: true,

    // Camera state (default Top-Down 2D CAD Blueprint)
    camPreset: 'top2d',
    yaw: 0,
    pitch: 90,
    zoom: 9.0,
    targetX: 0.0,
    targetY: 0.0,
    targetZ: -2.0,
    hasAutoFit: false,

    // Undo / Redo
    undoStack: [],
    redoStack: [],

    // Pointer / Interaction state
    drag: null, // { type, ... }
    hoverCursor: { x: 0, z: 0 },
    renderedOrder: [], // back-to-front draw info for accurate hit-testing
    activeTouches: new Map(),
    pinchState: null,

    // Export modal cache
    lastExportResult: null,
    idCounter: 1,
  };

  // DOM refs
  const el = {
    pane: document.getElementById('stage-blueprint-pane'),
    canvasWrap: document.getElementById('bp-canvas-wrap'),
    canvas: document.getElementById('bp-canvas'),
    hudCursor: document.getElementById('bp-hud-cursor'),
    hudCam: document.getElementById('bp-hud-cam'),
    hudStats: document.getElementById('bp-hud-stats'),
    addMenu: document.getElementById('bp-add-menu'),
    inspector: document.getElementById('bp-inspector'),

    camGroup: document.getElementById('bp-cam-group'),
    toolGroup: document.getElementById('bp-tool-group'),
    btnTheme: document.getElementById('bp-btn-theme'),
    btnMulti: document.getElementById('bp-btn-multiselect'),
    btnSnapGrid: document.getElementById('bp-btn-snap-grid'),
    btnSnapEdge: document.getElementById('bp-btn-snap-edge'),
    btnAddMenu: document.getElementById('bp-btn-add-menu'),
    btnZoomIn: document.getElementById('bp-btn-zoom-in'),
    btnZoomOut: document.getElementById('bp-btn-zoom-out'),
    btnZoomFit: document.getElementById('bp-btn-zoom-fit'),

    btnGroup: document.getElementById('bp-btn-group'),
    btnMerge: document.getElementById('bp-btn-merge'),
    btnUngroup: document.getElementById('bp-btn-ungroup'),
    btnSplitZ: document.getElementById('bp-btn-split-z'),
    btnSplitX: document.getElementById('bp-btn-split-x'),
    btnDup: document.getElementById('bp-btn-dup'),
    btnRot90: document.getElementById('bp-btn-rot90'),
    btnDelete: document.getElementById('bp-btn-delete'),
    btnUndo: document.getElementById('bp-btn-undo'),
    btnRedo: document.getElementById('bp-btn-redo'),
    btnResetLive: document.getElementById('bp-btn-reset-live'),
    btnLockOutside: document.getElementById('bp-btn-lock-outside'),
    btnToggleDrawer: document.getElementById('bp-btn-toggle-drawer'),
    btnCloseInspector: document.getElementById('bp-btn-close-inspector'),
    btnExport: document.getElementById('bp-btn-export'),
    btnExportSide: document.getElementById('bp-btn-export-side'),
    btnSaveDraft: document.getElementById('bp-btn-save-draft'),

    selCountChip: document.getElementById('bp-sel-count-chip'),
    propBody: document.getElementById('bp-prop-body'),
    zonesCountChip: document.getElementById('bp-zones-count-chip'),
    zonesList: document.getElementById('bp-zones-list'),
    btnZoneFromSel: document.getElementById('bp-btn-zone-from-sel'),
    btnZoneDraw: document.getElementById('bp-btn-zone-draw'),
    globalNote: document.getElementById('bp-global-note'),
    dirtyChip: document.getElementById('bp-dirty-chip'),

    exportBackdrop: document.getElementById('bp-export-modal-backdrop'),
    btnCloseExportModal: document.getElementById('bp-btn-close-export-modal'),
    exportPathsSub: document.getElementById('bp-export-paths-sub'),
    exportStats: document.getElementById('bp-export-stats'),
    exportPromptText: document.getElementById('bp-export-prompt-text'),
    exportMdPreview: document.getElementById('bp-export-md-preview'),
    btnCopyPrompt: document.getElementById('bp-btn-copy-prompt'),
    btnCopyMd: document.getElementById('bp-btn-copy-md'),
    btnDownloadJson: document.getElementById('bp-btn-download-json'),
    btnDownloadPng: document.getElementById('bp-btn-download-png'),
  };

  if (!el.pane || !el.canvas) return;

  // ==================== UTILITIES ====================
  const deepClone = (obj) => JSON.parse(JSON.stringify(obj));
  const round2 = (v) => Math.round(v * 100) / 100;
  const round3 = (v) => Math.round(v * 1000) / 1000;
  const clamp = (v, lo, hi) => Math.max(lo, Math.min(hi, v));

  function toast(msg, ms = 2400) {
    const t = document.getElementById('stage-toast');
    if (!t) return;
    t.textContent = msg;
    t.hidden = false;
    clearTimeout(toast._tmr);
    toast._tmr = setTimeout(() => { t.hidden = true; }, ms);
  }

  function escapeHtml(str) {
    return String(str ?? '')
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;');
  }

  async function copyText(text, label) {
    if (!text) return;
    try {
      if (navigator.clipboard && window.isSecureContext) {
        await navigator.clipboard.writeText(text);
        toast(`📋 Đã sao chép ${label}`);
        return;
      }
    } catch (_) {}
    try {
      const ta = document.createElement('textarea');
      ta.value = text;
      ta.style.position = 'fixed';
      ta.style.left = '-9999px';
      document.body.appendChild(ta);
      ta.select();
      document.execCommand('copy');
      document.body.removeChild(ta);
      toast(`📋 Đã sao chép ${label}`);
    } catch (_) {
      toast(`⚠️ Không sao chép được ${label}`);
    }
  }

  function shadeHex(hex, factor) {
    const clean = (hex || '#64748b').replace('#', '');
    if (clean.length !== 6) return hex || '#64748b';
    const r = clamp(Math.round(parseInt(clean.slice(0, 2), 16) * factor), 0, 255);
    const g = clamp(Math.round(parseInt(clean.slice(2, 4), 16) * factor), 0, 255);
    const b = clamp(Math.round(parseInt(clean.slice(4, 6), 16) * factor), 0, 255);
    return `rgb(${r}, ${g}, ${b})`;
  }

  function hexToRgba(hex, alpha) {
    const clean = (hex || '#64748b').replace('#', '');
    if (clean.length !== 6) return `rgba(100,116,139,${alpha})`;
    const r = parseInt(clean.slice(0, 2), 16);
    const g = parseInt(clean.slice(2, 4), 16);
    const b = parseInt(clean.slice(4, 6), 16);
    return `rgba(${r},${g},${b},${alpha})`;
  }

  function blockAABB(b) {
    const rad = ((b.rot_deg || 0) * Math.PI) / 180;
    const c = Math.abs(Math.cos(rad));
    const s = Math.abs(Math.sin(rad));
    const hw = 0.5 * ((b.w || 1) * c + (b.d || 1) * s);
    const hd = 0.5 * ((b.w || 1) * s + (b.d || 1) * c);
    return { x0: b.x - hw, z0: b.z - hd, x1: b.x + hw, z1: b.z + hd };
  }

  function isBlockInScope(b) {
    if (!bp.scopeZones || bp.scopeZones.length === 0) return true;
    const a = blockAABB(b);
    const eps = 0.01;
    return bp.scopeZones.some(
      (z) => a.x1 >= z.x0 - eps && a.x0 <= z.x1 + eps && a.z1 >= z.z0 - eps && a.z0 <= z.z1 + eps
    );
  }

  function isBlockLocked(b) {
    return bp.lockOutsideZones && bp.scopeZones.length > 0 && !isBlockInScope(b);
  }

  function isBlockModified(b) {
    const base = bp.baselineById.get(b.id);
    if (!base) return true;
    const numKeys = ['x', 'z', 'w', 'd', 'y_base', 'height', 'rot_deg'];
    for (const k of numKeys) {
      if (Math.abs((Number(b[k]) || 0) - (Number(base[k]) || 0)) > 0.01) return true;
    }
    if ((b.floors || 0) !== (base.floors || 0)) return true;
    if ((b.group_id || '') !== (base.group_id || '')) return true;
    if ((b.label || '') !== (base.label || '')) return true;
    if ((b.category || '') !== (base.category || '')) return true;
    if ((b.note || '').trim() !== '') return true;
    return false;
  }

  function snapValue(val) {
    const step = SNAP_MODES[bp.snapIdx];
    if (!step) return round2(val);
    return round2(Math.round(val / step) * step);
  }

  function snapEdgeCoord(val, excludeIds) {
    const step = SNAP_MODES[bp.snapIdx];
    let best = step ? Math.round(val / step) * step : val;
    if (!bp.snapEdge) return round2(best);

    const threshold = 0.45;
    let minDiff = threshold;
    for (const other of bp.blocks) {
      if (excludeIds.has(other.id)) continue;
      const a = blockAABB(other);
      for (const edge of [a.x0, a.x1, other.x, a.z0, a.z1, other.z]) {
        const diff = Math.abs(val - edge);
        if (diff < minDiff) {
          minDiff = diff;
          best = edge;
        }
      }
    }
    return round2(best);
  }

  // ==================== UNDO / REDO ====================
  function pushUndo() {
    bp.undoStack.push({
      blocks: deepClone(bp.blocks),
      scopeZones: deepClone(bp.scopeZones),
      selectedIds: Array.from(bp.selectedIds),
      globalNote: bp.globalNote,
    });
    if (bp.undoStack.length > 60) bp.undoStack.shift();
    bp.redoStack.length = 0;
    markDirty(true);
  }

  function undo() {
    if (bp.undoStack.length === 0) return;
    bp.redoStack.push({
      blocks: deepClone(bp.blocks),
      scopeZones: deepClone(bp.scopeZones),
      selectedIds: Array.from(bp.selectedIds),
      globalNote: bp.globalNote,
    });
    const snap = bp.undoStack.pop();
    bp.blocks = snap.blocks;
    bp.scopeZones = snap.scopeZones;
    bp.selectedIds = new Set(snap.selectedIds);
    bp.globalNote = snap.globalNote;
    if (el.globalNote) el.globalNote.value = bp.globalNote;
    syncAllUI();
    toast('↩️ Đã hoàn tác');
  }

  function redo() {
    if (bp.redoStack.length === 0) return;
    bp.undoStack.push({
      blocks: deepClone(bp.blocks),
      scopeZones: deepClone(bp.scopeZones),
      selectedIds: Array.from(bp.selectedIds),
      globalNote: bp.globalNote,
    });
    const snap = bp.redoStack.pop();
    bp.blocks = snap.blocks;
    bp.scopeZones = snap.scopeZones;
    bp.selectedIds = new Set(snap.selectedIds);
    bp.globalNote = snap.globalNote;
    if (el.globalNote) el.globalNote.value = bp.globalNote;
    syncAllUI();
    toast('↪️ Đã làm lại');
  }

  function markDirty(val) {
    bp.dirty = val;
    if (el.dirtyChip) {
      el.dirtyChip.textContent = val ? 'Chưa lưu' : 'Đã lưu';
      el.dirtyChip.style.color = val ? '#fbbf24' : '#34d399';
    }
  }

  // ==================== 3D/2.5D PROJECTION ====================
  function getCanvasSize() {
    const rect = el.canvasWrap.getBoundingClientRect();
    return { w: Math.max(100, rect.width), h: Math.max(100, rect.height) };
  }

  function getTrig() {
    const ry = (bp.yaw * Math.PI) / 180;
    const rx = (bp.pitch * Math.PI) / 180;
    return {
      cy: Math.cos(ry),
      sy: Math.sin(ry),
      cx: Math.cos(rx),
      sx: Math.sin(rx),
    };
  }

  function project(wx, wy, wz, cw, ch) {
    const { cy, sy, cx, sx } = getTrig();
    const dx = wx - bp.targetX;
    const dy = wy - bp.targetY;
    const dz = wz - bp.targetZ;

    const x1 = dx * cy - dz * sy;
    const z1 = dx * sy + dz * cy;
    const y1 = dy;

    const scrX = cw * 0.5 + x1 * bp.zoom;
    const scrY = ch * 0.5 + (z1 * sx - y1 * cx) * bp.zoom;
    const depth = z1 * cx + y1 * sx;
    return { sx: scrX, sy: scrY, depth };
  }

  function screenToGround(scrX, scrY, wy = 0) {
    const { w: cw, h: ch } = getCanvasSize();
    const { cy, sy, cx, sx } = getTrig();
    const safeSx = Math.abs(sx) < 0.15 ? 0.15 : sx;

    const x1 = (scrX - cw * 0.5) / bp.zoom;
    const y1 = wy - bp.targetY;
    const z1 = ((scrY - ch * 0.5) / bp.zoom + y1 * cx) / safeSx;

    const dx = x1 * cy + z1 * sy;
    const dz = -x1 * sy + z1 * cy;
    return { x: bp.targetX + dx, z: bp.targetZ + dz };
  }

  function screenOffsetToGroundDelta(scrX, scrY) {
    const { w: cw, h: ch } = getCanvasSize();
    const { cy, sy, sx } = getTrig();
    const safeSx = Math.abs(sx) < 0.15 ? 0.15 : sx;
    const x1 = (scrX - cw * 0.5) / bp.zoom;
    const z1 = (scrY - ch * 0.5) / (bp.zoom * safeSx);
    return {
      dx: x1 * cy + z1 * sy,
      dz: -x1 * sy + z1 * cy,
    };
  }

  function autoFitCamera() {
    const { w: cw, h: ch } = getCanvasSize();
    const bw = bp.bounds.w || 108;
    const bd = bp.bounds.d || 56;
    bp.targetX = (bp.bounds.x_min + bp.bounds.x_max) * 0.5;
    bp.targetZ = (bp.bounds.z_min + bp.bounds.z_max) * 0.5;
    bp.targetY = 0;
    const effBd = bp.pitch >= 85 ? bd : bd * 0.85;
    bp.zoom = clamp(Math.min((cw * 0.82) / bw, (ch * 0.80) / effBd), 1.2, 180.0);
    bp.hasAutoFit = true;
  }

  // ==================== API LOAD / SAVE / EXPORT ====================
  async function loadBlueprint(source = 'workspace') {
    try {
      const res = await fetch(`/api/blueprint?source=${encodeURIComponent(source)}`, { cache: 'no-store' });
      if (!res.ok) throw new Error(`HTTP ${res.status}`);
      const data = await res.json();
      if (!data.ok) throw new Error(data.error || 'Lỗi tải blueprint');

      bp.bounds = data.bounds || bp.bounds;
      bp.baselineBlocks = Array.isArray(data.baseline_blocks) ? data.baseline_blocks : [];
      bp.baselineById = new Map(bp.baselineBlocks.map((b) => [b.id, b]));
      bp.blocks = deepClone(Array.isArray(data.blocks) ? data.blocks : bp.baselineBlocks);

      if (source !== 'live' && data.workspace) {
        bp.scopeZones = Array.isArray(data.workspace.scope_zones) ? deepClone(data.workspace.scope_zones) : [];
        bp.globalNote = data.workspace.global_note || '';
        bp.lockOutsideZones = data.workspace.lock_outside_zones !== false;
      } else {
        bp.scopeZones = [];
        bp.globalNote = '';
        bp.lockOutsideZones = true;
      }

      if (el.globalNote) el.globalNote.value = bp.globalNote;
      bp.selectedIds.clear();
      bp.activeZoneId = null;
      bp.undoStack.length = 0;
      bp.redoStack.length = 0;
      bp.loaded = true;
      markDirty(false);

      if (!bp.hasAutoFit) {
        autoFitCamera();
      }
      syncAllUI();
      if (source === 'live') {
        toast(`🔄 Đã khôi phục ${bp.blocks.length} khối nguyên bản từ Map thật trên đĩa`);
      }
    } catch (err) {
      toast(`⚠️ Không tải được Blueprint: ${err.message}`, 3600);
    }
  }

  async function persistBlueprint(doExport) {
    try {
      const endpoint = doExport ? '/api/blueprint/export' : '/api/blueprint/save';
      const payload = {
        blocks: bp.blocks,
        groups: collectGroupsSummary(),
        scope_zones: bp.scopeZones,
        global_note: bp.globalNote,
        lock_outside_zones: bp.lockOutsideZones,
      };
      const res = await fetch(endpoint, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(payload),
      });
      const data = await res.json();
      if (!res.ok || !data.ok) {
        throw new Error(data.error || `HTTP ${res.status}`);
      }
      markDirty(false);
      if (doExport) {
        bp.lastExportResult = { ...data, payload };
        openExportModal(data);
        toast('✅ Đã xuất latest_request.json & latest_request.md lên ổ đĩa!');
      } else {
        toast('💾 Đã lưu nháp blueprint_workspace.json');
      }
    } catch (err) {
      toast(`⚠️ Lỗi lưu/xuất: ${err.message}`, 3600);
    }
  }

  function collectGroupsSummary() {
    const groupsMap = new Map();
    for (const b of bp.blocks) {
      if (!b.group_id) continue;
      if (!groupsMap.has(b.group_id)) {
        groupsMap.set(b.group_id, { id: b.group_id, member_ids: [] });
      }
      groupsMap.get(b.group_id).member_ids.push(b.id);
    }
    return Array.from(groupsMap.values());
  }

  // ==================== BLOCK & GROUP OPERATIONS ====================
  function getSelectedBlocks() {
    return bp.blocks.filter((b) => bp.selectedIds.has(b.id));
  }

  function ensureEditable(list) {
    if (list.length === 0) return false;
    const locked = list.filter(isBlockLocked);
    if (locked.length > 0) {
      toast(`🔒 ${locked.length} khối nằm ngoài vùng chỉ định đang bị khóa!`);
      return false;
    }
    return true;
  }

  function addBlockFromPreset(presetKey) {
    const p = ADD_PRESETS[presetKey];
    if (!p) return;
    pushUndo();
    const id = `custom_${presetKey}_${Date.now().toString(36)}_${bp.idCounter++}`;
    const cx = snapValue(bp.targetX);
    const cz = snapValue(bp.targetZ);
    const blk = {
      id,
      x: cx,
      z: cz,
      w: p.w,
      d: p.d,
      y_base: p.y_base,
      height: p.height,
      floors: p.floors,
      rot_deg: 0,
      category: p.category,
      color: p.color,
      shape: p.shape,
      label: p.label,
      source_path: 'custom_added',
      group_id: '',
      hollow: false,
      note: '',
    };
    bp.blocks.push(blk);
    bp.selectedIds = new Set([id]);
    if (el.addMenu) el.addMenu.hidden = true;
    syncAllUI();
    toast(`➕ Đã thêm "${blk.label}" tại (${cx}, ${cz})`);
  }

  function groupSelected() {
    const sel = getSelectedBlocks();
    if (sel.length < 2) {
      toast('Chọn ít nhất 2 khối (bật ☑️ Chọn Nhiều hoặc giữ Shift) để Gộp Nhóm');
      return;
    }
    if (!ensureEditable(sel)) return;
    pushUndo();
    const gid = `grp_${Date.now().toString(36).slice(-5)}`;
    for (const b of sel) b.group_id = gid;
    syncAllUI();
    toast(`🔗 Đã gộp ${sel.length} khối vào nhóm ${gid} (giữ dáng chữ U/L)`);
  }

  function mergeSelectedToOne() {
    const sel = getSelectedBlocks();
    if (sel.length < 2) {
      toast('Chọn ít nhất 2 khối để Hợp Nhất thành 1 khối đặc');
      return;
    }
    if (!ensureEditable(sel)) return;
    pushUndo();

    let x0 = Infinity, z0 = Infinity, x1 = -Infinity, z1 = -Infinity;
    let yMin = Infinity, yTop = -Infinity, maxFloors = 0;
    for (const b of sel) {
      const a = blockAABB(b);
      x0 = Math.min(x0, a.x0);
      z0 = Math.min(z0, a.z0);
      x1 = Math.max(x1, a.x1);
      z1 = Math.max(z1, a.z1);
      yMin = Math.min(yMin, b.y_base || 0);
      yTop = Math.max(yTop, (b.y_base || 0) + (b.height || 0.2));
      maxFloors = Math.max(maxFloors, b.floors || 0);
    }

    const first = sel[0];
    const mergedId = `merged_${Date.now().toString(36)}_${bp.idCounter++}`;
    const mergedBlock = {
      id: mergedId,
      x: round2((x0 + x1) * 0.5),
      z: round2((z0 + z1) * 0.5),
      w: round2(x1 - x0),
      d: round2(z1 - z0),
      y_base: round2(yMin),
      height: round2(Math.max(0.05, yTop - yMin)),
      floors: maxFloors,
      rot_deg: 0,
      category: first.category,
      color: first.color,
      shape: 'box',
      label: `${first.label} (Hợp nhất)`,
      source_path: first.source_path,
      group_id: '',
      hollow: false,
      merged_from: sel.map((s) => s.id),
      note: sel.map((s) => s.note).filter(Boolean).join('; '),
    };

    const selSet = new Set(sel.map((s) => s.id));
    bp.blocks = bp.blocks.filter((b) => !selSet.has(b.id));
    bp.blocks.push(mergedBlock);
    bp.selectedIds = new Set([mergedId]);
    syncAllUI();
    toast(`🧱 Đã hợp nhất ${sel.length} khối thành "${mergedBlock.label}"`);
  }

  function ungroupSelected() {
    const sel = getSelectedBlocks();
    if (sel.length === 0) return;
    if (!ensureEditable(sel)) return;
    const withGrp = sel.filter((b) => b.group_id);
    if (withGrp.length === 0) {
      toast('Khối đang chọn không nằm trong nhóm nào');
      return;
    }
    pushUndo();
    for (const b of withGrp) b.group_id = '';
    syncAllUI();
    toast(`✂️ Đã tách ${withGrp.length} khối khỏi nhóm`);
  }

  function splitSelected(axis) {
    const sel = getSelectedBlocks();
    if (sel.length !== 1) {
      toast('Chọn đúng 1 khối để Cắt Đôi');
      return;
    }
    const b = sel[0];
    if (!ensureEditable([b])) return;
    if ((axis === 'x' && b.w < 0.8) || (axis === 'z' && b.d < 0.8)) {
      toast('Khối quá nhỏ để cắt đôi');
      return;
    }
    pushUndo();
    const rad = ((b.rot_deg || 0) * Math.PI) / 180;
    const cos = Math.cos(rad);
    const sin = Math.sin(rad);

    const b1 = deepClone(b);
    const b2 = deepClone(b);
    b1.id = `${b.id}_a_${bp.idCounter++}`;
    b2.id = `${b.id}_b_${bp.idCounter++}`;
    b1.hollow = false;
    b2.hollow = false;
    b1.shape = 'box';
    b2.shape = 'box';

    if (axis === 'x') {
      const hw = b.w * 0.25;
      b1.w = round2(b.w * 0.5);
      b2.w = round2(b.w * 0.5);
      b1.x = round2(b.x - hw * cos);
      b1.z = round2(b.z - hw * sin);
      b2.x = round2(b.x + hw * cos);
      b2.z = round2(b.z + hw * sin);
      b1.label = `${b.label} (Trái)`;
      b2.label = `${b.label} (Phải)`;
    } else {
      const hd = b.d * 0.25;
      b1.d = round2(b.d * 0.5);
      b2.d = round2(b.d * 0.5);
      b1.x = round2(b.x + hd * sin);
      b1.z = round2(b.z - hd * cos);
      b2.x = round2(b.x - hd * sin);
      b2.z = round2(b.z + hd * cos);
      b1.label = `${b.label} (Bắc)`;
      b2.label = `${b.label} (Nam)`;
    }

    const idx = bp.blocks.findIndex((item) => item.id === b.id);
    bp.blocks.splice(idx, 1, b1, b2);
    bp.selectedIds = new Set([b1.id, b2.id]);
    syncAllUI();
    toast(`🔪 Đã cắt đôi khối theo trục ${axis.toUpperCase()}`);
  }

  function duplicateSelected() {
    const sel = getSelectedBlocks();
    if (sel.length === 0) return;
    pushUndo();
    const newIds = [];
    for (const b of sel) {
      const copy = deepClone(b);
      copy.id = `${b.id}_copy_${bp.idCounter++}`;
      copy.x = round2(b.x + 2.0);
      copy.z = round2(b.z + 2.0);
      copy.label = `${b.label} (Bản sao)`;
      bp.blocks.push(copy);
      newIds.push(copy.id);
    }
    bp.selectedIds = new Set(newIds);
    syncAllUI();
    toast(`📋 Đã nhân bản ${newIds.length} khối`);
  }

  function rotateSelected90() {
    const sel = getSelectedBlocks();
    if (!ensureEditable(sel)) return;
    pushUndo();
    for (const b of sel) {
      b.rot_deg = ((b.rot_deg || 0) + 90) % 360;
    }
    syncAllUI();
  }

  function deleteSelected() {
    const sel = getSelectedBlocks();
    if (!ensureEditable(sel)) return;
    pushUndo();
    const delSet = new Set(sel.map((b) => b.id));
    bp.blocks = bp.blocks.filter((b) => !delSet.has(b.id));
    bp.selectedIds.clear();
    syncAllUI();
    toast(`🗑️ Đã xóa ${sel.length} khối`);
  }

  // ==================== SCOPE ZONES ====================
  function createZoneFromSelection() {
    const sel = getSelectedBlocks();
    if (sel.length === 0) {
      toast('Hãy chọn ít nhất 1 khối hoặc dùng công cụ "🎯 Khoanh Vùng" vẽ trực tiếp trên sân');
      return;
    }
    pushUndo();
    let x0 = Infinity, z0 = Infinity, x1 = -Infinity, z1 = -Infinity;
    for (const b of sel) {
      const a = blockAABB(b);
      x0 = Math.min(x0, a.x0);
      z0 = Math.min(z0, a.z0);
      x1 = Math.max(x1, a.x1);
      z1 = Math.max(z1, a.z1);
    }
    const pad = 1.0;
    const zIdx = bp.scopeZones.length + 1;
    const zone = {
      id: `zone_${Date.now().toString(36)}_${zIdx}`,
      name: `Vùng #${zIdx}: ${sel[0].label}`,
      x0: round2(x0 - pad),
      z0: round2(z0 - pad),
      x1: round2(x1 + pad),
      z1: round2(z1 + pad),
      note: '',
    };
    bp.scopeZones.push(zone);
    bp.activeZoneId = zone.id;
    syncAllUI();
    toast(`🎯 Đã tạo ${zone.name}`);
  }

  // ==================== 3D/2.5D RENDERING ENGINE ====================
  function getCorners3D(b) {
    const hw = (b.w || 1) * 0.5;
    const hd = (b.d || 1) * 0.5;
    const y0 = b.y_base || 0;
    const y1 = y0 + Math.max(0.02, b.height || 0.1);
    const rad = ((b.rot_deg || 0) * Math.PI) / 180;
    const c = Math.cos(rad);
    const s = Math.sin(rad);

    const rot = (lx, lz) => [b.x + lx * c - lz * s, b.z + lx * s + lz * c];
    const p00 = rot(-hw, -hd);
    const p10 = rot(+hw, -hd);
    const p11 = rot(+hw, +hd);
    const p01 = rot(-hw, +hd);

    return {
      bot: [
        [p00[0], y0, p00[1]],
        [p10[0], y0, p10[1]],
        [p11[0], y0, p11[1]],
        [p01[0], y0, p01[1]],
      ],
      top: [
        [p00[0], y1, p00[1]],
        [p10[0], y1, p10[1]],
        [p11[0], y1, p11[1]],
        [p01[0], y1, p01[1]],
      ],
      localNormals: [
        [s, 0, -c],  // North (-Z local)
        [c, 0, s],   // East (+X local)
        [-s, 0, c],  // South (+Z local)
        [-c, 0, -s], // West (-X local)
      ],
    };
  }

  function pointInPoly2D(px, py, pts) {
    let inside = false;
    for (let i = 0, j = pts.length - 1; i < pts.length; j = i++) {
      const xi = pts[i].sx, yi = pts[i].sy;
      const xj = pts[j].sx, yj = pts[j].sy;
      const intersect = (yi > py) !== (yj > py) && px < ((xj - xi) * (py - yi)) / (yj - yi + 1e-9) + xi;
      if (intersect) inside = !inside;
    }
    return inside;
  }

  function getHandlePositions(b, cw, ch) {
    const hw = (b.w || 1) * 0.5;
    const hd = (b.d || 1) * 0.5;
    const y0 = b.y_base || 0;
    const y1 = y0 + (b.height || 0.1);
    const rad = ((b.rot_deg || 0) * Math.PI) / 180;
    const c = Math.cos(rad);
    const s = Math.sin(rad);

    const defs = [
      { id: 'nw', lx: -hw, lz: -hd, ax: -1, az: -1 },
      { id: 'n',  lx: 0,   lz: -hd, ax: 0,  az: -1 },
      { id: 'ne', lx: hw,  lz: -hd, ax: 1,  az: -1 },
      { id: 'e',  lx: hw,  lz: 0,   ax: 1,  az: 0 },
      { id: 'se', lx: hw,  lz: hd,  ax: 1,  az: 1 },
      { id: 's',  lx: 0,   lz: hd,  ax: 0,  az: 1 },
      { id: 'sw', lx: -hw, lz: hd,  ax: -1, az: 1 },
      { id: 'w',  lx: -hw, lz: 0,   ax: -1, az: 0 },
    ];

    const resizeHandles = defs.map((h) => {
      const wx = b.x + h.lx * c - h.lz * s;
      const wz = b.z + h.lx * s + h.lz * c;
      const p = project(wx, y0, wz, cw, ch);
      return { ...h, sx: p.sx, sy: p.sy, wx, wz };
    });

    const topC = project(b.x, y1, b.z, cw, ch);
    const stemLen = bp.pitch > 82 ? 0 : 28;
    const heightHandle = {
      sx: topC.sx,
      sy: topC.sy - stemLen,
      baseSx: topC.sx,
      baseSy: topC.sy,
    };

    return { resizeHandles, heightHandle };
  }

  function render() {
    if (!bp.active) return;
    const canvas = el.canvas;
    const { w: cw, h: ch } = getCanvasSize();
    const dpr = window.devicePixelRatio || 1;
    if (canvas.width !== Math.round(cw * dpr) || canvas.height !== Math.round(ch * dpr)) {
      canvas.width = Math.round(cw * dpr);
      canvas.height = Math.round(ch * dpr);
    }

    const ctx = canvas.getContext('2d');
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    ctx.clearRect(0, 0, cw, ch);

    const isLight = bp.theme === 'light';

    // 1. Background
    if (isLight) {
      ctx.fillStyle = '#f3f6fa';
      ctx.fillRect(0, 0, cw, ch);
    } else {
      const grad = ctx.createRadialGradient(cw * 0.5, ch * 0.45, 20, cw * 0.5, ch * 0.45, Math.max(cw, ch) * 0.75);
      grad.addColorStop(0, '#111a2b');
      grad.addColorStop(1, '#070b12');
      ctx.fillStyle = grad;
      ctx.fillRect(0, 0, cw, ch);
    }

    // 2. Campus interior grass pad (inside fence bounds) beneath ground layers
    drawCampusLawnBase(ctx, cw, ch, isLight);

    // 3. Ground Grid & Campus Bounds
    drawGridAndBounds(ctx, cw, ch, isLight);

    // 4. View vector for backface culling
    const { cy, sy, cx, sx } = getTrig();
    const viewVec = [sy * cx, sx, cy * cx];

    // 5. Separate ground-flat layers vs elevated 3D masses, sort by painter's depth
    const groundItems = [];
    const elevatedItems = [];
    for (const b of bp.blocks) {
      const isGround = (b.category === 'road' || b.category === 'paved' || (b.category === 'garden' && (b.height || 0) < 0.25)) && !b.hollow;
      const pCenter = project(b.x, (b.y_base || 0) + (b.height || 0) * 0.5, b.z, cw, ch);
      const entry = { b, depth: pCenter.depth };
      if (isGround) groundItems.push(entry);
      else elevatedItems.push(entry);
    }

    const categoryRank = { road: 0, paved: 1, sports: 2, garden: 3 };
    groundItems.sort((a, b) => {
      const ra = categoryRank[a.b.category] ?? 4;
      const rb = categoryRank[b.b.category] ?? 4;
      if (ra !== rb) return ra - rb;
      return a.depth - b.depth;
    });
    elevatedItems.sort((a, b) => {
      if (a.b.hollow !== b.b.hollow) return a.b.hollow ? -1 : 1;
      const ya = (a.b.y_base || 0) + (a.b.height || 0) * 0.5;
      const yb = (b.b.y_base || 0) + (b.b.height || 0) * 0.5;
      if (bp.pitch >= 85 && Math.abs(ya - yb) > 0.05) return ya - yb;
      return a.depth - b.depth;
    });

    bp.renderedOrder = [];

    // Draw ground layers
    for (const item of groundItems) {
      const hitPolys = drawBlock3D(ctx, item.b, cw, ch, viewVec, isLight);
      bp.renderedOrder.push({ b: item.b, hitPolys });
    }

    // Draw cast shadows for tall volumes in 3D view
    if (bp.pitch < 85) {
      for (const item of elevatedItems) {
        if ((item.b.height || 0) >= 0.8 && !item.b.hollow) {
          drawBlockShadow(ctx, item.b, cw, ch, isLight);
        }
      }
    }

    // Draw elevated blocks
    for (const item of elevatedItems) {
      const hitPolys = drawBlock3D(ctx, item.b, cw, ch, viewVec, isLight);
      bp.renderedOrder.push({ b: item.b, hitPolys });
    }

    // 6. Draw Scope Zones overlay
    drawScopeZones(ctx, cw, ch, isLight);

    // 7. Dedicated top-pass halo labels (priority-sorted, zero overlap)
    drawBlockLabelsPass(ctx, cw, ch, isLight);

    // 8. Draw Selection Outlines, 8 Resize Handles & 3D Height Handle
    drawSelectionHandles(ctx, cw, ch);

    // 9. CAD Scale Bar (10 u) & Compass Rose (B-N-Đ-T)
    drawScaleBar(ctx, cw, ch, isLight);
    drawCompassRose(ctx, cw, ch, isLight);

    // 10. Update HUD
    if (el.hudCam) {
      el.hudCam.textContent = `Yaw: ${Math.round(bp.yaw)}° · Pitch: ${Math.round(bp.pitch)}° · ${bp.zoom.toFixed(1)}px/u`;
    }
    if (el.hudStats) {
      const modCnt = bp.blocks.filter(isBlockModified).length;
      el.hudStats.textContent = `${bp.blocks.length} khối · ${modCnt} sửa · ${bp.scopeZones.length} vùng`;
    }
  }

  function drawCampusLawnBase(ctx, cw, ch, isLight) {
    const fenceBlk = bp.blocks.find((b) => b.id === 'hang_rao_chu_vi' || b.hollow);
    const x0 = fenceBlk ? fenceBlk.x - fenceBlk.w * 0.5 : -50;
    const x1 = fenceBlk ? fenceBlk.x + fenceBlk.w * 0.5 : 49;
    const z0 = fenceBlk ? fenceBlk.z - fenceBlk.d * 0.5 : -25;
    const z1 = fenceBlk ? fenceBlk.z + fenceBlk.d * 0.5 : 17.6;
    const pts = [
      project(x0, 0, z0, cw, ch),
      project(x1, 0, z0, cw, ch),
      project(x1, 0, z1, cw, ch),
      project(x0, 0, z1, cw, ch),
    ];
    ctx.save();
    ctx.fillStyle = isLight ? '#dff2e1' : 'rgba(63, 106, 78, 0.16)';
    ctx.beginPath();
    ctx.moveTo(pts[0].sx, pts[0].sy);
    for (let i = 1; i < 4; i++) ctx.lineTo(pts[i].sx, pts[i].sy);
    ctx.closePath();
    ctx.fill();
    ctx.restore();
  }

  function drawGridAndBounds(ctx, cw, ch, isLight) {
    const xMin = Math.floor((bp.bounds.x_min - 10) / 5) * 5;
    const xMax = Math.ceil((bp.bounds.x_max + 10) / 5) * 5;
    const zMin = Math.floor((bp.bounds.z_min - 10) / 5) * 5;
    const zMax = Math.ceil((bp.bounds.z_max + 10) / 5) * 5;

    ctx.save();
    // 1u subtle grid when zoomed in enough
    if (bp.zoom >= 6) {
      ctx.strokeStyle = isLight ? 'rgba(15, 23, 42, 0.06)' : 'rgba(148, 163, 184, 0.06)';
      ctx.lineWidth = 1;
      ctx.beginPath();
      for (let gx = xMin; gx <= xMax; gx += 1) {
        if (gx % 5 === 0) continue;
        const a = project(gx, 0, zMin, cw, ch);
        const b = project(gx, 0, zMax, cw, ch);
        ctx.moveTo(a.sx, a.sy);
        ctx.lineTo(b.sx, b.sy);
      }
      for (let gz = zMin; gz <= zMax; gz += 1) {
        if (gz % 5 === 0) continue;
        const a = project(xMin, 0, gz, cw, ch);
        const b = project(xMax, 0, gz, cw, ch);
        ctx.moveTo(a.sx, a.sy);
        ctx.lineTo(b.sx, b.sy);
      }
      ctx.stroke();
    }

    // 5u major grid
    ctx.strokeStyle = isLight ? 'rgba(15, 23, 42, 0.14)' : 'rgba(148, 163, 184, 0.14)';
    ctx.lineWidth = 1;
    ctx.beginPath();
    for (let gx = xMin; gx <= xMax; gx += 5) {
      const a = project(gx, 0, zMin, cw, ch);
      const b = project(gx, 0, zMax, cw, ch);
      ctx.moveTo(a.sx, a.sy);
      ctx.lineTo(b.sx, b.sy);
    }
    for (let gz = zMin; gz <= zMax; gz += 5) {
      const a = project(xMin, 0, gz, cw, ch);
      const b = project(xMax, 0, gz, cw, ch);
      ctx.moveTo(a.sx, a.sy);
      ctx.lineTo(b.sx, b.sy);
    }
    ctx.stroke();

    // Campus Bounds Frame
    const bPts = [
      project(bp.bounds.x_min, 0, bp.bounds.z_min, cw, ch),
      project(bp.bounds.x_max, 0, bp.bounds.z_min, cw, ch),
      project(bp.bounds.x_max, 0, bp.bounds.z_max, cw, ch),
      project(bp.bounds.x_min, 0, bp.bounds.z_max, cw, ch),
    ];
    ctx.strokeStyle = isLight ? 'rgba(15, 23, 42, 0.24)' : 'rgba(56, 189, 248, 0.35)';
    ctx.setLineDash([6, 4]);
    ctx.beginPath();
    ctx.moveTo(bPts[0].sx, bPts[0].sy);
    for (let i = 1; i < 4; i++) ctx.lineTo(bPts[i].sx, bPts[i].sy);
    ctx.closePath();
    ctx.stroke();
    ctx.setLineDash([]);

    // World Cardinal Labels
    ctx.font = '700 10.5px "JetBrains Mono", monospace';
    ctx.fillStyle = isLight ? 'rgba(15, 23, 42, 0.68)' : 'rgba(148, 163, 184, 0.76)';
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    const nPos = project(0, 0, bp.bounds.z_min - 2.2, cw, ch);
    const sPos = project(0, 0, bp.bounds.z_max + 2.4, cw, ch);
    const wPos = project(bp.bounds.x_min - 3.6, 0, -2, cw, ch);
    const ePos = project(bp.bounds.x_max + 3.6, 0, -2, cw, ch);
    ctx.fillText('▲ BẮC (-Z · Hẻm 96 Y Wang)', nPos.sx, nPos.sy);
    ctx.fillText('▼ NAM (+Z · Cổng Chính)', sPos.sx, sPos.sy);
    ctx.fillText('◀ TÂY (-X)', wPos.sx, wPos.sy);
    ctx.fillText('ĐÔNG (+X) ▶', ePos.sx, ePos.sy);
    ctx.restore();
  }

  function drawBlockShadow(ctx, b, cw, ch, isLight) {
    const offX = Math.min(3.5, (b.height || 1) * 0.25);
    const offZ = Math.min(2.8, (b.height || 1) * 0.18);
    const copy = { ...b, x: b.x + offX, z: b.z + offZ, y_base: 0, height: 0.01 };
    const { bot } = getCorners3D(copy);
    const pts = bot.map((p) => project(p[0], 0, p[2], cw, ch));
    ctx.save();
    ctx.fillStyle = isLight ? 'rgba(15, 23, 42, 0.14)' : 'rgba(2, 6, 14, 0.42)';
    ctx.beginPath();
    ctx.moveTo(pts[0].sx, pts[0].sy);
    for (let i = 1; i < 4; i++) ctx.lineTo(pts[i].sx, pts[i].sy);
    ctx.closePath();
    ctx.fill();
    ctx.restore();
  }

  function getBlockEffectiveColor(b, isLight) {
    if (b.category === 'road' && isLight) return '#64748b';
    return b.color || CATEGORY_COLORS[b.category] || '#64748b';
  }

  function drawBlock3D(ctx, b, cw, ch, viewVec, isLight) {
    const isSel = bp.selectedIds.has(b.id);
    const locked = isBlockLocked(b);
    const modified = isBlockModified(b);
    const baseHex = getBlockEffectiveColor(b, isLight);
    const alpha = locked ? 0.48 : (b.hollow ? 0.65 : 0.94);

    if (b.shape === 'cylinder') {
      return drawCylinder3D(ctx, b, cw, ch, baseHex, alpha, isSel, modified, isLight);
    }
    if (b.shape === 'pentagon' || b.shape === 'trapezoid') {
      const normPts = b.shape === 'pentagon' ? NORM_PENTAGON : NORM_TRAPEZOID;
      return drawPolygon3D(ctx, b, cw, ch, viewVec, baseHex, alpha, isSel, modified, isLight, normPts);
    }
    if (b.hollow) {
      return drawHollowFence3D(ctx, b, cw, ch, baseHex, isSel, modified, isLight);
    }

    const { bot, top, localNormals } = getCorners3D(b);
    const pBot = bot.map((p) => project(p[0], p[1], p[2], cw, ch));
    const pTop = top.map((p) => project(p[0], p[1], p[2], cw, ch));
    const hitPolys = [];

    // Draw visible side faces (0=N, 1=E, 2=S, 3=W) in 3D view
    const sideFaces = [
      { idx: [0, 1], norm: localNormals[0], shade: 0.72 },
      { idx: [1, 2], norm: localNormals[1], shade: 0.82 },
      { idx: [2, 3], norm: localNormals[2], shade: 0.90 },
      { idx: [3, 0], norm: localNormals[3], shade: 0.66 },
    ];

    ctx.save();
    if (bp.pitch < 89.5) {
      for (const f of sideFaces) {
        const dot = f.norm[0] * viewVec[0] + f.norm[1] * viewVec[1] + f.norm[2] * viewVec[2];
        if (dot <= 0.001) continue;
        const [i0, i1] = f.idx;
        const poly = [pBot[i0], pBot[i1], pTop[i1], pTop[i0]];
        hitPolys.push(poly);

        ctx.fillStyle = hexToRgba(shadeHex(baseHex, f.shade), alpha);
        ctx.beginPath();
        ctx.moveTo(poly[0].sx, poly[0].sy);
        ctx.lineTo(poly[1].sx, poly[1].sy);
        ctx.lineTo(poly[2].sx, poly[2].sy);
        ctx.lineTo(poly[3].sx, poly[3].sy);
        ctx.closePath();
        ctx.fill();

        if ((b.floors || 0) > 1 && (b.height || 0) > 1.0) {
          ctx.strokeStyle = isLight ? 'rgba(15, 23, 42, 0.28)' : 'rgba(15, 23, 42, 0.45)';
          ctx.lineWidth = 1;
          for (let fl = 1; fl < b.floors; fl++) {
            const t = fl / b.floors;
            const ax = pBot[i0].sx + (pTop[i0].sx - pBot[i0].sx) * t;
            const ay = pBot[i0].sy + (pTop[i0].sy - pBot[i0].sy) * t;
            const bx = pBot[i1].sx + (pTop[i1].sx - pBot[i1].sx) * t;
            const by = pBot[i1].sy + (pTop[i1].sy - pBot[i1].sy) * t;
            ctx.beginPath();
            ctx.moveTo(ax, ay);
            ctx.lineTo(bx, by);
            ctx.stroke();
          }
        }

        ctx.strokeStyle = isSel ? '#0284c7' : (isLight ? 'rgba(15, 23, 42, 0.35)' : 'rgba(15, 23, 42, 0.55)');
        ctx.lineWidth = isSel ? 1.5 : 0.9;
        ctx.stroke();
      }
    }

    // Top face
    hitPolys.push(pTop);
    const topFactor = bp.pitch >= 85 ? 1.0 : 1.08;
    ctx.fillStyle = hexToRgba(shadeHex(baseHex, topFactor), alpha);
    ctx.beginPath();
    ctx.moveTo(pTop[0].sx, pTop[0].sy);
    for (let i = 1; i < 4; i++) ctx.lineTo(pTop[i].sx, pTop[i].sy);
    ctx.closePath();
    ctx.fill();

    // Road dashed white centerline
    if (b.category === 'road') {
      const rad = ((b.rot_deg || 0) * Math.PI) / 180;
      const cos = Math.cos(rad);
      const sin = Math.sin(rad);
      const yTop = (b.y_base || 0) + (b.height || 0.02) + 0.005;
      let pa, pb;
      if ((b.w || 1) >= (b.d || 1)) {
        const hw = (b.w || 1) * 0.5;
        pa = project(b.x - hw * cos, yTop, b.z - hw * sin, cw, ch);
        pb = project(b.x + hw * cos, yTop, b.z + hw * sin, cw, ch);
      } else {
        const hd = (b.d || 1) * 0.5;
        pa = project(b.x + hd * sin, yTop, b.z - hd * cos, cw, ch);
        pb = project(b.x - hd * sin, yTop, b.z + hd * cos, cw, ch);
      }
      ctx.save();
      ctx.strokeStyle = isLight ? 'rgba(255, 255, 255, 0.9)' : 'rgba(241, 245, 249, 0.65)';
      ctx.lineWidth = Math.max(1.2, Math.min(2.6, bp.zoom * 0.14));
      ctx.setLineDash([Math.max(5, bp.zoom * 0.9), Math.max(4, bp.zoom * 0.7)]);
      ctx.beginPath();
      ctx.moveTo(pa.sx, pa.sy);
      ctx.lineTo(pb.sx, pb.sy);
      ctx.stroke();
      ctx.restore();
    }

    ctx.strokeStyle = isSel
      ? (isLight ? '#0284c7' : '#38bdf8')
      : modified
      ? '#d97706'
      : b.group_id
      ? (isLight ? 'rgba(109, 40, 217, 0.52)' : 'rgba(167, 139, 250, 0.85)')
      : (isLight ? 'rgba(15, 23, 42, 0.30)' : 'rgba(226, 232, 240, 0.32)');
    ctx.lineWidth = isSel ? 2.4 : modified ? 1.8 : 1;
    ctx.beginPath();
    ctx.moveTo(pTop[0].sx, pTop[0].sy);
    for (let i = 1; i < 4; i++) ctx.lineTo(pTop[i].sx, pTop[i].sy);
    ctx.closePath();
    ctx.stroke();

    ctx.restore();
    return hitPolys;
  }

  function drawPolygon3D(ctx, b, cw, ch, viewVec, baseHex, alpha, isSel, modified, isLight, normPts) {
    const w = b.w || 4;
    const d = b.d || 4;
    const y0 = b.y_base || 0;
    const y1 = y0 + Math.max(0.02, b.height || 0.18);
    const rad = ((b.rot_deg || 0) * Math.PI) / 180;
    const cos = Math.cos(rad);
    const sin = Math.sin(rad);

    const worldXZ = normPts.map(([nx, nz]) => {
      const lx = nx * w;
      const lz = nz * d;
      return [b.x + lx * cos - lz * sin, b.z + lx * sin + lz * cos];
    });

    const pBot = worldXZ.map(([wx, wz]) => project(wx, y0, wz, cw, ch));
    const pTop = worldXZ.map(([wx, wz]) => project(wx, y1, wz, cw, ch));
    const hitPolys = [];
    const n = worldXZ.length;

    ctx.save();
    if (bp.pitch < 89.5) {
      for (let i = 0; i < n; i++) {
        const j = (i + 1) % n;
        const ex = worldXZ[j][0] - worldXZ[i][0];
        const ez = worldXZ[j][1] - worldXZ[i][1];
        const len = Math.hypot(ex, ez) || 1;
        // Outward normal for clockwise XZ polygon
        const nx = ez / len;
        const nz = -ex / len;
        const dot = nx * viewVec[0] + nz * viewVec[2];
        if (dot <= 0.001) continue;
        const poly = [pBot[i], pBot[j], pTop[j], pTop[i]];
        hitPolys.push(poly);
        const shade = 0.70 + 0.18 * clamp((nz + 1) * 0.5, 0, 1);
        ctx.fillStyle = hexToRgba(shadeHex(baseHex, shade), alpha);
        ctx.beginPath();
        ctx.moveTo(poly[0].sx, poly[0].sy);
        ctx.lineTo(poly[1].sx, poly[1].sy);
        ctx.lineTo(poly[2].sx, poly[2].sy);
        ctx.lineTo(poly[3].sx, poly[3].sy);
        ctx.closePath();
        ctx.fill();
        ctx.strokeStyle = isSel ? '#0284c7' : 'rgba(15, 23, 42, 0.30)';
        ctx.lineWidth = 0.9;
        ctx.stroke();
      }
    }

    hitPolys.push(pTop);
    ctx.fillStyle = hexToRgba(shadeHex(baseHex, bp.pitch >= 85 ? 1.0 : 1.08), alpha);
    ctx.beginPath();
    ctx.moveTo(pTop[0].sx, pTop[0].sy);
    for (let i = 1; i < n; i++) ctx.lineTo(pTop[i].sx, pTop[i].sy);
    ctx.closePath();
    ctx.fill();

    ctx.strokeStyle = isSel
      ? (isLight ? '#0284c7' : '#38bdf8')
      : modified
      ? '#d97706'
      : (isLight ? 'rgba(20, 83, 45, 0.55)' : 'rgba(226, 232, 240, 0.45)');
    ctx.lineWidth = isSel ? 2.4 : 1.3;
    ctx.stroke();
    ctx.restore();
    return hitPolys;
  }

  function drawCylinder3D(ctx, b, cw, ch, baseHex, alpha, isSel, modified, isLight) {
    const segs = 24;
    const rx = (b.w || 4) * 0.5;
    const rz = (b.d || 4) * 0.5;
    const y0 = b.y_base || 0;
    const y1 = y0 + (b.height || 0.45);
    const topPts = [];
    const botPts = [];
    for (let i = 0; i < segs; i++) {
      const a = (i / segs) * Math.PI * 2;
      const wx = b.x + Math.cos(a) * rx;
      const wz = b.z + Math.sin(a) * rz;
      topPts.push(project(wx, y1, wz, cw, ch));
      botPts.push(project(wx, y0, wz, cw, ch));
    }
    ctx.save();
    if (bp.pitch < 89.5) {
      ctx.fillStyle = hexToRgba(shadeHex(baseHex, 0.78), alpha);
      for (let i = 0; i < segs; i++) {
        const j = (i + 1) % segs;
        ctx.beginPath();
        ctx.moveTo(botPts[i].sx, botPts[i].sy);
        ctx.lineTo(botPts[j].sx, botPts[j].sy);
        ctx.lineTo(topPts[j].sx, topPts[j].sy);
        ctx.lineTo(topPts[i].sx, topPts[i].sy);
        ctx.closePath();
        ctx.fill();
      }
    }
    ctx.fillStyle = hexToRgba(shadeHex(baseHex, bp.pitch >= 85 ? 1.0 : 1.1), alpha);
    ctx.beginPath();
    ctx.moveTo(topPts[0].sx, topPts[0].sy);
    for (let i = 1; i < segs; i++) ctx.lineTo(topPts[i].sx, topPts[i].sy);
    ctx.closePath();
    ctx.fill();
    ctx.strokeStyle = isSel ? (isLight ? '#0284c7' : '#38bdf8') : modified ? '#d97706' : (isLight ? 'rgba(20, 83, 45, 0.6)' : 'rgba(226,232,240,0.45)');
    ctx.lineWidth = isSel ? 2.4 : 1.3;
    ctx.stroke();
    ctx.restore();
    return [topPts];
  }

  function drawHollowFence3D(ctx, b, cw, ch, baseHex, isSel, modified, isLight) {
    const hw = (b.w || 1) * 0.5;
    const hd = (b.d || 1) * 0.5;
    const x0 = b.x - hw;
    const x1 = b.x + hw;
    const z0 = b.z - hd;
    const z1 = b.z + hd;
    const y0 = b.y_base || 0;
    const y1 = y0 + (b.height || 2.0);
    const hitBand = Math.max(0.7, 8 / Math.max(2, bp.zoom));

    const p00 = project(x0, y0, z0, cw, ch);
    const p10 = project(x1, y0, z0, cw, ch);
    const p11 = project(x1, y0, z1, cw, ch);
    const p01 = project(x0, y0, z1, cw, ch);

    ctx.save();
    ctx.strokeStyle = isSel
      ? (isLight ? '#0284c7' : '#38bdf8')
      : modified
      ? '#d97706'
      : (isLight ? '#475569' : baseHex);
    ctx.lineWidth = isSel ? 2.6 : 1.5;

    // Leave South gate opening (10.6..26.2) visually open for hang_rao_chu_vi
    const hasMainGateGap = b.id === 'hang_rao_chu_vi' && x0 < 10.6 && x1 > 26.2;
    ctx.beginPath();
    ctx.moveTo(p00.sx, p00.sy);
    ctx.lineTo(p10.sx, p10.sy);
    ctx.lineTo(p11.sx, p11.sy);
    if (hasMainGateGap) {
      const gR = project(26.2, y0, z1, cw, ch);
      const gL = project(10.6, y0, z1, cw, ch);
      ctx.lineTo(gR.sx, gR.sy);
      ctx.moveTo(gL.sx, gL.sy);
      ctx.lineTo(p01.sx, p01.sy);
    } else {
      ctx.lineTo(p01.sx, p01.sy);
    }
    ctx.closePath();
    ctx.stroke();

    // Draw pillar dots at corners & spaced ~4.2u along perimeter
    const posts = [];
    const step = 4.2;
    const addSpanPosts = (ax, az, bx, bz) => {
      const len = Math.hypot(bx - ax, bz - az);
      const count = Math.max(1, Math.round(len / step));
      for (let i = 0; i <= count; i++) {
        const t = i / count;
        const px = ax + (bx - ax) * t;
        const pz = az + (bz - az) * t;
        if (hasMainGateGap && Math.abs(pz - z1) < 0.05 && px > 10.65 && px < 26.15) continue;
        posts.push([px, pz]);
      }
    };
    addSpanPosts(x0, z0, x1, z0);
    addSpanPosts(x1, z0, x1, z1);
    addSpanPosts(x1, z1, x0, z1);
    addSpanPosts(x0, z1, x0, z0);

    ctx.fillStyle = isSel ? '#0284c7' : (isLight ? '#334155' : '#cbd5e1');
    const dotR = clamp(bp.zoom * 0.22, 1.8, 3.6);
    for (const [px, pz] of posts) {
      const pb = project(px, y0, pz, cw, ch);
      if (bp.pitch < 85) {
        const pt = project(px, y1, pz, cw, ch);
        ctx.strokeStyle = isLight ? 'rgba(71, 85, 105, 0.55)' : 'rgba(148, 163, 184, 0.55)';
        ctx.lineWidth = 1.1;
        ctx.beginPath();
        ctx.moveTo(pb.sx, pb.sy);
        ctx.lineTo(pt.sx, pt.sy);
        ctx.stroke();
      }
      ctx.beginPath();
      ctx.arc(pb.sx, pb.sy, dotR, 0, Math.PI * 2);
      ctx.fill();
    }
    ctx.restore();

    // Hit-test strips along perimeter only (does not block clicks inside campus)
    const stripPoly = (ax0, az0, ax1, az1) => [
      project(ax0, y0, az0, cw, ch),
      project(ax1, y0, az0, cw, ch),
      project(ax1, y0, az1, cw, ch),
      project(ax0, y0, az1, cw, ch),
    ];
    return [
      stripPoly(x0, z0 - hitBand * 0.5, x1, z0 + hitBand * 0.5),
      stripPoly(x0, z1 - hitBand * 0.5, x1, z1 + hitBand * 0.5),
      stripPoly(x0 - hitBand * 0.5, z0, x0 + hitBand * 0.5, z1),
      stripPoly(x1 - hitBand * 0.5, z0, x1 + hitBand * 0.5, z1),
    ];
  }

  function drawBlockLabelsPass(ctx, cw, ch, isLight) {
    if (bp.zoom < 3.6) return;

    const prio = {
      building: 1,
      shed: 2,
      prop: 3,
      sports: 4,
      garden: 5,
      fence: 6,
      paved: 7,
      road: 8,
    };

    const sorted = [...bp.blocks].sort((a, b) => {
      const sa = bp.selectedIds.has(a.id) ? 0 : 1;
      const sb = bp.selectedIds.has(b.id) ? 0 : 1;
      if (sa !== sb) return sa - sb;
      return (prio[a.category] ?? 9) - (prio[b.category] ?? 9);
    });

    const placedRects = [];
    const overlapsAny = (r) =>
      placedRects.some((p) => !(r.x1 < p.x0 || r.x0 > p.x1 || r.y1 < p.y0 || r.y0 > p.y1));

    ctx.save();
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    ctx.lineJoin = 'round';

    for (const b of sorted) {
      const isSel = bp.selectedIds.has(b.id);
      if (!isSel && b.category === 'road' && bp.zoom < 7.5) continue;
      if (!isSel && b.category === 'paved' && b.id !== 'san_gach_do' && bp.zoom < 10.5) continue;
      if (!isSel && b.hollow && bp.zoom < 6.0) continue;

      const pixelW = (b.w || 1) * bp.zoom;
      const pixelD = (b.d || 1) * bp.zoom;
      if (!isSel && Math.max(pixelW, pixelD) < 22 && b.category !== 'prop') continue;

      const anchorY = (b.y_base || 0) + (b.hollow ? 0 : (b.height || 0));
      const anchorZ = b.hollow ? b.z - (b.d || 1) * 0.5 : b.z;
      const anchorX = b.hollow ? b.x - (b.w || 1) * 0.5 + 9 : b.x;
      const center = project(anchorX, anchorY, anchorZ, cw, ch);

      if (center.sx < -40 || center.sx > cw + 40 || center.sy < -30 || center.sy > ch + 30) continue;

      const modified = isBlockModified(b);
      const locked = isBlockLocked(b);
      const tagMod = modified ? '* ' : '';
      const tagLock = locked ? '🔒 ' : '';
      const title = `${tagLock}${tagMod}${b.label}`.slice(0, 28);
      const showDims = isSel || ((b.height || 0) >= 0.35 && Math.min(pixelW, pixelD) >= 34 && bp.zoom >= 6.5);
      const sub = `${round2(b.w)}×${round2(b.d)}·H${round2(b.height)}`;

      ctx.font = isSel ? '700 11px "Inter", sans-serif' : '700 10.5px "Inter", sans-serif';
      const titleW = ctx.measureText(title).width;
      ctx.font = '600 9px "JetBrains Mono", monospace';
      const subW = showDims ? ctx.measureText(sub).width : 0;
      const boxW = Math.max(titleW, subW) + 8;
      const boxH = showDims ? 23 : 13;

      const candidates = [0, -16, 16, -28, 28];
      let chosenY = null;
      for (const dyOff of candidates) {
        const cy = center.sy + dyOff;
        const rect = {
          x0: center.sx - boxW * 0.5,
          y0: cy - boxH * 0.5,
          x1: center.sx + boxW * 0.5,
          y1: cy + boxH * 0.5,
        };
        if (isSel || !overlapsAny(rect)) {
          chosenY = cy;
          placedRects.push(rect);
          break;
        }
        if (dyOff === 0 && !isSel && b.category !== 'prop') break;
      }
      if (chosenY === null) continue;

      const haloColor = isLight ? 'rgba(255, 255, 255, 0.94)' : 'rgba(7, 11, 18, 0.88)';
      const titleColor = isSel
        ? (isLight ? '#0369a1' : '#7dd3fc')
        : (isLight ? '#0f172a' : '#f8fafc');
      const subColor = isLight ? '#334155' : '#cbd5e1';

      const ty = showDims ? chosenY - 5 : chosenY;
      ctx.font = isSel ? '700 11px "Inter", sans-serif' : '700 10.5px "Inter", sans-serif';
      ctx.lineWidth = 3.6;
      ctx.strokeStyle = haloColor;
      ctx.strokeText(title, center.sx, ty);
      ctx.fillStyle = titleColor;
      ctx.fillText(title, center.sx, ty);

      if (showDims) {
        ctx.font = '600 9px "JetBrains Mono", monospace';
        ctx.lineWidth = 3.0;
        ctx.strokeStyle = haloColor;
        ctx.strokeText(sub, center.sx, chosenY + 6);
        ctx.fillStyle = subColor;
        ctx.fillText(sub, center.sx, chosenY + 6);
      }
    }
    ctx.restore();
  }

  function drawScaleBar(ctx, cw, ch, isLight) {
    const candidates = [1, 2, 5, 10, 20, 50];
    let stepU = 10;
    const px10 = 10 * bp.zoom;
    if (px10 < 36 || px10 > 240) {
      stepU = candidates.reduce((best, c) => {
        const px = c * bp.zoom;
        const bestPx = best * bp.zoom;
        const err = px >= 40 && px <= 200 ? Math.abs(px - 100) : Math.abs(px - 100) + 1000;
        const bestErr = bestPx >= 40 && bestPx <= 200 ? Math.abs(bestPx - 100) : Math.abs(bestPx - 100) + 1000;
        return err < bestErr ? c : best;
      }, 10);
    }
    const barPx = stepU * bp.zoom;
    const x0 = 16;
    const y0 = ch - 18;

    ctx.save();
    ctx.fillStyle = isLight ? 'rgba(255, 255, 255, 0.88)' : 'rgba(9, 13, 22, 0.82)';
    ctx.strokeStyle = isLight ? 'rgba(15, 23, 42, 0.16)' : 'rgba(148, 163, 184, 0.25)';
    ctx.lineWidth = 1;
    ctx.beginPath();
    ctx.roundRect(x0 - 8, y0 - 22, Math.max(barPx + 16, 118), 30, 6);
    ctx.fill();
    ctx.stroke();

    // Alternating two-segment scale bar
    const halfPx = barPx * 0.5;
    ctx.fillStyle = isLight ? '#0f172a' : '#f8fafc';
    ctx.fillRect(x0, y0 - 4, halfPx, 4);
    ctx.fillStyle = isLight ? '#ffffff' : '#334155';
    ctx.fillRect(x0 + halfPx, y0 - 4, halfPx, 4);
    ctx.strokeStyle = isLight ? '#0f172a' : '#cbd5e1';
    ctx.strokeRect(x0, y0 - 4, barPx, 4);

    ctx.font = '700 10px "JetBrains Mono", monospace';
    ctx.fillStyle = isLight ? '#0f172a' : '#e2e8f0';
    ctx.textAlign = 'left';
    ctx.textBaseline = 'bottom';
    ctx.fillText(`Thước: ${stepU} u (${Math.round(stepU * 32)} px)`, x0, y0 - 7);
    ctx.restore();
  }

  function drawCompassRose(ctx, cw, ch, isLight) {
    const cx = cw - 36;
    const cy = 42;
    const r = 22;
    const ry = (bp.yaw * Math.PI) / 180;
    const rotVec = (dx, dz) => [
      dx * Math.cos(ry) - dz * Math.sin(ry),
      dx * Math.sin(ry) + dz * Math.cos(ry),
    ];

    ctx.save();
    ctx.fillStyle = isLight ? 'rgba(255, 255, 255, 0.90)' : 'rgba(9, 13, 22, 0.84)';
    ctx.strokeStyle = isLight ? 'rgba(15, 23, 42, 0.18)' : 'rgba(148, 163, 184, 0.28)';
    ctx.lineWidth = 1.2;
    ctx.beginPath();
    ctx.arc(cx, cy, r + 5, 0, Math.PI * 2);
    ctx.fill();
    ctx.stroke();

    const dirs = [
      { lbl: 'B', dx: 0, dz: -1, col: '#dc2626' },
      { lbl: 'Đ', dx: 1, dz: 0, col: isLight ? '#334155' : '#cbd5e1' },
      { lbl: 'N', dx: 0, dz: 1, col: isLight ? '#334155' : '#cbd5e1' },
      { lbl: 'T', dx: -1, dz: 0, col: isLight ? '#334155' : '#cbd5e1' },
    ];

    // North arrow needle
    const [nx, nz] = rotVec(0, -1);
    ctx.strokeStyle = '#dc2626';
    ctx.lineWidth = 2;
    ctx.beginPath();
    ctx.moveTo(cx, cy);
    ctx.lineTo(cx + nx * 11, cy + nz * 11);
    ctx.stroke();

    ctx.font = '800 9.5px "JetBrains Mono", monospace';
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    for (const d of dirs) {
      const [vx, vz] = rotVec(d.dx, d.dz);
      ctx.fillStyle = d.col;
      ctx.fillText(d.lbl, cx + vx * (r - 4), cy + vz * (r - 4));
    }
    ctx.restore();
  }

  function drawScopeZones(ctx, cw, ch, isLight) {
    ctx.save();
    for (const z of bp.scopeZones) {
      const isAct = z.id === bp.activeZoneId;
      const corners = [
        project(z.x0, 0.04, z.z0, cw, ch),
        project(z.x1, 0.04, z.z0, cw, ch),
        project(z.x1, 0.04, z.z1, cw, ch),
        project(z.x0, 0.04, z.z1, cw, ch),
      ];
      ctx.fillStyle = isAct ? 'rgba(245, 158, 11, 0.22)' : 'rgba(245, 158, 11, 0.13)';
      ctx.beginPath();
      ctx.moveTo(corners[0].sx, corners[0].sy);
      for (let i = 1; i < 4; i++) ctx.lineTo(corners[i].sx, corners[i].sy);
      ctx.closePath();
      ctx.fill();

      ctx.strokeStyle = isAct ? '#d97706' : '#f59e0b';
      ctx.lineWidth = isAct ? 2.4 : 1.7;
      ctx.setLineDash([7, 4]);
      ctx.stroke();
      ctx.setLineDash([]);

      // Zone badge
      ctx.font = '700 10.5px "Inter", sans-serif';
      const label = `🎯 ${z.name} (${round2(z.x1 - z.x0)}×${round2(z.z1 - z.z0)}u)`;
      const tw = ctx.measureText(label).width + 12;
      ctx.fillStyle = isLight ? 'rgba(180, 83, 9, 0.94)' : 'rgba(180, 83, 9, 0.92)';
      ctx.fillRect(corners[0].sx, corners[0].sy - 18, tw, 18);
      ctx.fillStyle = '#fef3c7';
      ctx.textAlign = 'left';
      ctx.textBaseline = 'middle';
      ctx.fillText(label, corners[0].sx + 6, corners[0].sy - 9);
    }

    // Active drag-drawing zone preview
    if (bp.drag && bp.drag.type === 'draw_zone' && bp.drag.curX !== undefined) {
      const x0 = Math.min(bp.drag.startX, bp.drag.curX);
      const x1 = Math.max(bp.drag.startX, bp.drag.curX);
      const z0 = Math.min(bp.drag.startZ, bp.drag.curZ);
      const z1 = Math.max(bp.drag.startZ, bp.drag.curZ);
      const pts = [
        project(x0, 0.05, z0, cw, ch),
        project(x1, 0.05, z0, cw, ch),
        project(x1, 0.05, z1, cw, ch),
        project(x0, 0.05, z1, cw, ch),
      ];
      ctx.fillStyle = 'rgba(251, 191, 36, 0.24)';
      ctx.strokeStyle = isLight ? '#d97706' : '#fde68a';
      ctx.lineWidth = 2;
      ctx.beginPath();
      ctx.moveTo(pts[0].sx, pts[0].sy);
      for (let i = 1; i < 4; i++) ctx.lineTo(pts[i].sx, pts[i].sy);
      ctx.closePath();
      ctx.fill();
      ctx.stroke();
    }
    ctx.restore();
  }

  function drawSelectionHandles(ctx, cw, ch) {
    const sel = getSelectedBlocks();
    if (sel.length !== 1) return;
    const b = sel[0];
    if (isBlockLocked(b)) return;

    const { resizeHandles, heightHandle } = getHandlePositions(b, cw, ch);
    ctx.save();

    // 8 Resize Handles (4 corners + 4 edges)
    for (const h of resizeHandles) {
      const isCorner = h.id.length === 2;
      ctx.fillStyle = isCorner ? '#38bdf8' : '#f8fafc';
      ctx.strokeStyle = '#090d14';
      ctx.lineWidth = 1.6;
      const r = isCorner ? 5.2 : 4.2;
      ctx.beginPath();
      ctx.rect(h.sx - r, h.sy - r, r * 2, r * 2);
      ctx.fill();
      ctx.stroke();
    }

    // Vertical 3D Height Handle
    if (bp.pitch <= 82) {
      ctx.strokeStyle = '#fbbf24';
      ctx.lineWidth = 2.2;
      ctx.beginPath();
      ctx.moveTo(heightHandle.baseSx, heightHandle.baseSy);
      ctx.lineTo(heightHandle.sx, heightHandle.sy);
      ctx.stroke();

      ctx.fillStyle = '#fbbf24';
      ctx.beginPath();
      ctx.arc(heightHandle.sx, heightHandle.sy, 7, 0, Math.PI * 2);
      ctx.fill();
      ctx.strokeStyle = '#090d14';
      ctx.lineWidth = 1.5;
      ctx.stroke();

      // Up/down arrow glyph + H label
      ctx.fillStyle = '#090d14';
      ctx.font = '800 10px "Inter", sans-serif';
      ctx.textAlign = 'center';
      ctx.textBaseline = 'middle';
      ctx.fillText('↕', heightHandle.sx, heightHandle.sy + 0.5);

      ctx.fillStyle = 'rgba(9, 13, 20, 0.85)';
      const hTxt = `H=${round2(b.height)}u`;
      const tw = ctx.measureText(hTxt).width + 8;
      ctx.fillRect(heightHandle.sx + 10, heightHandle.sy - 9, tw, 18);
      ctx.fillStyle = '#fcd34d';
      ctx.textAlign = 'left';
      ctx.fillText(hTxt, heightHandle.sx + 14, heightHandle.sy);
    }

    ctx.restore();
  }

  // ==================== HIT TESTING & POINTER HANDLERS ====================
  function hitTestBlock(sx, sy) {
    for (let i = bp.renderedOrder.length - 1; i >= 0; i--) {
      const { b, hitPolys } = bp.renderedOrder[i];
      for (const poly of hitPolys) {
        if (poly.length >= 3 && pointInPoly2D(sx, sy, poly)) {
          return b;
        }
      }
    }
    return null;
  }

  function hitTestZone(wx, wz) {
    for (let i = bp.scopeZones.length - 1; i >= 0; i--) {
      const z = bp.scopeZones[i];
      if (wx >= z.x0 && wx <= z.x1 && wz >= z.z0 && wz <= z.z1) {
        return z;
      }
    }
    return null;
  }

  function getCanvasLocalCoords(clientX, clientY) {
    const rect = el.canvas.getBoundingClientRect();
    return { sx: clientX - rect.left, sy: clientY - rect.top };
  }

  function onPointerDown(e) {
    if (!bp.active) return;
    if (el.addMenu && !el.addMenu.hidden) el.addMenu.hidden = true;
    el.canvas.setPointerCapture(e.pointerId);

    const { sx, sy } = getCanvasLocalCoords(e.clientX, e.clientY);
    bp.activeTouches.set(e.pointerId, { sx, sy });

    // Multi-touch pinch/pan
    if (bp.activeTouches.size === 2) {
      const pts = Array.from(bp.activeTouches.values());
      const dist = Math.hypot(pts[0].sx - pts[1].sx, pts[0].sy - pts[1].sy);
      const mid = { sx: (pts[0].sx + pts[1].sx) * 0.5, sy: (pts[0].sy + pts[1].sy) * 0.5 };
      bp.drag = null;
      bp.pinchState = {
        dist,
        mid,
        startZoom: bp.zoom,
        anchorGround: screenToGround(mid.sx, mid.sy, 0),
      };
      return;
    }

    const { w: cw, h: ch } = getCanvasSize();
    const ground = screenToGround(sx, sy, 0);

    // Right / Middle click = Pan
    if (e.button === 2 || e.button === 1) {
      bp.drag = { type: 'pan', startSx: sx, startSy: sy, startTargetX: bp.targetX, startTargetZ: bp.targetZ };
      return;
    }

    // Pan tool (1-finger / left-drag anywhere pans freely)
    if (bp.tool === 'pan') {
      bp.drag = { type: 'pan', startSx: sx, startSy: sy, startTargetX: bp.targetX, startTargetZ: bp.targetZ };
      return;
    }

    // Draw Scope Zone tool
    if (bp.tool === 'draw_zone') {
      bp.drag = {
        type: 'draw_zone',
        startX: snapValue(ground.x),
        startZ: snapValue(ground.z),
        curX: snapValue(ground.x),
        curZ: snapValue(ground.z),
      };
      render();
      return;
    }

    // Orbit tool (for 1-finger mobile rotation)
    if (bp.tool === 'orbit') {
      bp.drag = { type: 'orbit', startSx: sx, startSy: sy, startYaw: bp.yaw, startPitch: bp.pitch };
      return;
    }

    // 1. Check Height Handle & 8 Resize Handles of single selected block
    const sel = getSelectedBlocks();
    if (sel.length === 1 && !isBlockLocked(sel[0])) {
      const b = sel[0];
      const { resizeHandles, heightHandle } = getHandlePositions(b, cw, ch);
      const hitRadius = e.pointerType === 'touch' ? 16 : 11;

      if (bp.pitch <= 82 && Math.hypot(sx - heightHandle.sx, sy - heightHandle.sy) <= hitRadius) {
        pushUndo();
        bp.drag = {
          type: 'height',
          blockId: b.id,
          startSy: sy,
          startHeight: b.height,
        };
        return;
      }

      for (const h of resizeHandles) {
        if (Math.hypot(sx - h.sx, sy - h.sy) <= hitRadius) {
          pushUndo();
          bp.drag = {
            type: 'resize',
            blockId: b.id,
            handle: h,
            orig: deepClone(b),
            startGround: screenToGround(sx, sy, b.y_base || 0),
          };
          return;
        }
      }
    }

    // 2. Hit-test blocks
    const hitB = hitTestBlock(sx, sy);
    if (hitB) {
      if (bp.multiSelect || e.shiftKey) {
        if (bp.selectedIds.has(hitB.id)) bp.selectedIds.delete(hitB.id);
        else bp.selectedIds.add(hitB.id);
        syncPropertyPanel();
        render();
        return;
      }

      if (!bp.selectedIds.has(hitB.id)) {
        bp.selectedIds = new Set([hitB.id]);
      }
      syncPropertyPanel();

      const curSel = getSelectedBlocks();
      if (curSel.some(isBlockLocked)) {
        toast('🔒 Khối nằm ngoài vùng chỉ định đang bị khóa — tắt "🔒 Khóa Ngoài Vùng" hoặc mở rộng vùng để sửa');
        render();
        return;
      }

      bp.drag = {
        type: 'move',
        moved: false,
        startGround: screenToGround(sx, sy, hitB.y_base || 0),
        origPositions: new Map(curSel.map((item) => [item.id, { x: item.x, z: item.z }])),
        undoPushed: false,
      };
      render();
      return;
    }

    // 3. Check if clicked inside a scope zone
    const hitZ = hitTestZone(ground.x, ground.z);
    if (hitZ && e.shiftKey) {
      bp.activeZoneId = hitZ.id;
      syncZonesList();
      render();
      return;
    }

    // 4. Empty space: clear selection (unless multiSelect), Pan in 2D (pitch >= 85) or Orbit in 3D
    if (!bp.multiSelect && !e.shiftKey && bp.selectedIds.size > 0) {
      bp.selectedIds.clear();
      syncPropertyPanel();
    }
    if (bp.pitch >= 85) {
      bp.drag = { type: 'pan', startSx: sx, startSy: sy, startTargetX: bp.targetX, startTargetZ: bp.targetZ };
    } else {
      bp.drag = { type: 'orbit', startSx: sx, startSy: sy, startYaw: bp.yaw, startPitch: bp.pitch };
    }
    render();
  }

  function onPointerMove(e) {
    if (!bp.active) return;
    const { sx, sy } = getCanvasLocalCoords(e.clientX, e.clientY);

    if (bp.activeTouches.has(e.pointerId)) {
      bp.activeTouches.set(e.pointerId, { sx, sy });
    }

    const g = screenToGround(sx, sy, 0);
    bp.hoverCursor = { x: round2(g.x), z: round2(g.z) };
    if (el.hudCursor) {
      el.hudCursor.textContent = `X: ${bp.hoverCursor.x.toFixed(1)}u · Z: ${bp.hoverCursor.z.toFixed(1)}u`;
    }

    // 2-finger pinch/pan (zoom anchored accurately at midpoint, 1.2 .. 180.0 px/u)
    if (bp.activeTouches.size === 2 && bp.pinchState) {
      const pts = Array.from(bp.activeTouches.values());
      const dist = Math.hypot(pts[0].sx - pts[1].sx, pts[0].sy - pts[1].sy);
      const mid = { sx: (pts[0].sx + pts[1].sx) * 0.5, sy: (pts[0].sy + pts[1].sy) * 0.5 };
      const ratio = dist / Math.max(10, bp.pinchState.dist);
      bp.zoom = clamp(bp.pinchState.startZoom * ratio, 1.2, 180.0);

      const off = screenOffsetToGroundDelta(mid.sx, mid.sy);
      bp.targetX = bp.pinchState.anchorGround.x - off.dx;
      bp.targetZ = bp.pinchState.anchorGround.z - off.dz;
      render();
      return;
    }

    if (!bp.drag) return;

    if (bp.drag.type === 'orbit') {
      const dx = sx - bp.drag.startSx;
      const dy = sy - bp.drag.startSy;
      bp.yaw = bp.drag.startYaw - dx * 0.35;
      bp.pitch = clamp(bp.drag.startPitch + dy * 0.32, 14, 90);
      render();
      return;
    }

    if (bp.drag.type === 'pan') {
      const gStart = screenToGround(bp.drag.startSx, bp.drag.startSy, 0);
      const gNow = screenToGround(sx, sy, 0);
      bp.targetX = bp.drag.startTargetX - (gNow.x - gStart.x);
      bp.targetZ = bp.drag.startTargetZ - (gNow.z - gStart.z);
      bp.drag.startSx = sx;
      bp.drag.startSy = sy;
      bp.drag.startTargetX = bp.targetX;
      bp.drag.startTargetZ = bp.targetZ;
      render();
      return;
    }

    if (bp.drag.type === 'draw_zone') {
      bp.drag.curX = snapValue(g.x);
      bp.drag.curZ = snapValue(g.z);
      render();
      return;
    }

    if (bp.drag.type === 'height') {
      const b = bp.blocks.find((it) => it.id === bp.drag.blockId);
      if (!b) return;
      const { cx } = getTrig();
      const dyPx = bp.drag.startSy - sy;
      const deltaU = dyPx / (bp.zoom * Math.max(0.18, cx));
      const nextH = Math.max(0.05, round2(Math.round((bp.drag.startHeight + deltaU) / 0.1) * 0.1));
      b.height = nextH;
      syncPropertyInputsOnly(b);
      render();
      return;
    }

    if (bp.drag.type === 'move') {
      const curG = screenToGround(sx, sy, 0);
      const dx = curG.x - bp.drag.startGround.x;
      const dz = curG.z - bp.drag.startGround.z;
      if (!bp.drag.moved && Math.hypot(dx, dz) < 0.12) return;
      if (!bp.drag.undoPushed) {
        pushUndo();
        bp.drag.undoPushed = true;
      }
      bp.drag.moved = true;

      const excludeIds = new Set(bp.drag.origPositions.keys());
      for (const [id, orig] of bp.drag.origPositions.entries()) {
        const b = bp.blocks.find((it) => it.id === id);
        if (!b) continue;
        if (bp.drag.origPositions.size === 1) {
          // Snap center or edges when dragging single block
          let nx = snapValue(orig.x + dx);
          let nz = snapValue(orig.z + dz);
          if (bp.snapEdge) {
            const hw = b.w * 0.5;
            const hd = b.d * 0.5;
            const sLeft = snapEdgeCoord(nx - hw, excludeIds);
            if (Math.abs(sLeft - (nx - hw)) < 0.35) nx = round2(sLeft + hw);
            else {
              const sRight = snapEdgeCoord(nx + hw, excludeIds);
              if (Math.abs(sRight - (nx + hw)) < 0.35) nx = round2(sRight - hw);
            }
            const sTop = snapEdgeCoord(nz - hd, excludeIds);
            if (Math.abs(sTop - (nz - hd)) < 0.35) nz = round2(sTop + hd);
            else {
              const sBot = snapEdgeCoord(nz + hd, excludeIds);
              if (Math.abs(sBot - (nz + hd)) < 0.35) nz = round2(sBot - hd);
            }
          }
          b.x = nx;
          b.z = nz;
        } else {
          b.x = snapValue(orig.x + dx);
          b.z = snapValue(orig.z + dz);
        }
        syncPropertyInputsOnly(b);
      }
      render();
      return;
    }

    if (bp.drag.type === 'resize') {
      const b = bp.blocks.find((it) => it.id === bp.drag.blockId);
      if (!b) return;
      const orig = bp.drag.orig;
      const curG = screenToGround(sx, sy, orig.y_base || 0);
      const dxW = curG.x - bp.drag.startGround.x;
      const dzW = curG.z - bp.drag.startGround.z;

      const rad = ((orig.rot_deg || 0) * Math.PI) / 180;
      const cos = Math.cos(rad);
      const sin = Math.sin(rad);
      // Transform world delta into block local space
      const dxL = dxW * cos + dzW * sin;
      const dzL = -dxW * sin + dzW * cos;

      const h = bp.drag.handle;
      let left = -orig.w * 0.5;
      let right = orig.w * 0.5;
      let top = -orig.d * 0.5;
      let bot = orig.d * 0.5;

      const minSize = 0.4;
      if (h.ax < 0) left = Math.min(right - minSize, snapValue(left + dxL));
      if (h.ax > 0) right = Math.max(left + minSize, snapValue(right + dxL));
      if (h.az < 0) top = Math.min(bot - minSize, snapValue(top + dzL));
      if (h.az > 0) bot = Math.max(top + minSize, snapValue(bot + dzL));

      const newW = round2(right - left);
      const newD = round2(bot - top);
      const cxL = (left + right) * 0.5;
      const czL = (top + bot) * 0.5;

      b.w = newW;
      b.d = newD;
      b.x = round2(orig.x + cxL * cos - czL * sin);
      b.z = round2(orig.z + cxL * sin + czL * cos);

      syncPropertyInputsOnly(b);
      render();
    }
  }

  function onPointerUp(e) {
    bp.activeTouches.delete(e.pointerId);
    if (bp.activeTouches.size < 2) {
      bp.pinchState = null;
    }

    if (bp.drag && bp.drag.type === 'draw_zone') {
      const x0 = Math.min(bp.drag.startX, bp.drag.curX);
      const x1 = Math.max(bp.drag.startX, bp.drag.curX);
      const z0 = Math.min(bp.drag.startZ, bp.drag.curZ);
      const z1 = Math.max(bp.drag.startZ, bp.drag.curZ);
      if (x1 - x0 >= 1.0 && z1 - z0 >= 1.0) {
        pushUndo();
        const idx = bp.scopeZones.length + 1;
        const zone = {
          id: `zone_${Date.now().toString(36)}_${idx}`,
          name: `Vùng chỉ định #${idx}`,
          x0: round2(x0),
          z0: round2(z0),
          x1: round2(x1),
          z1: round2(z1),
          note: '',
        };
        bp.scopeZones.push(zone);
        bp.activeZoneId = zone.id;
        setTool('select');
        syncAllUI();
        toast(`🎯 Đã khoanh ${zone.name}`);
      }
    }

    bp.drag = null;
    render();
  }

  function onWheel(e) {
    if (!bp.active) return;
    e.preventDefault();
    const { sx, sy } = getCanvasLocalCoords(e.clientX, e.clientY);
    const before = screenToGround(sx, sy, 0);
    const factor = e.deltaY < 0 ? 1.15 : 1 / 1.15;
    bp.zoom = clamp(bp.zoom * factor, 1.2, 180.0);
    const off = screenOffsetToGroundDelta(sx, sy);
    bp.targetX = before.x - off.dx;
    bp.targetZ = before.z - off.dz;
    render();
  }

  // ==================== INSPECTOR PANEL RENDERERS ====================
  function syncPropertyInputsOnly(b) {
    const map = {
      'bp-in-x': round2(b.x),
      'bp-in-z': round2(b.z),
      'bp-in-w': round2(b.w),
      'bp-in-d': round2(b.d),
      'bp-in-ybase': round2(b.y_base),
      'bp-range-ybase': round2(b.y_base),
      'bp-in-height': round2(b.height),
      'bp-range-height': round2(b.height),
    };
    for (const [id, val] of Object.entries(map)) {
      const node = document.getElementById(id);
      if (node && document.activeElement !== node) {
        node.value = String(val);
      }
    }
  }

  function syncPropertyPanel() {
    const sel = getSelectedBlocks();
    if (el.selCountChip) el.selCountChip.textContent = String(sel.length);
    if (!el.propBody) return;

    if (sel.length === 0) {
      el.propBody.innerHTML = `<div class="meta-placeholder">Chạm/click vào một khối trên bản vẽ 2.5D/3D để chỉnh tọa độ, kích thước <code>W×D</code>, <strong>Độ cao H</strong>, <strong>Cao độ Y</strong> và <strong>Số tầng</strong>.</div>`;
      return;
    }

    if (sel.length > 1) {
      el.propBody.innerHTML = `
        <div class="meta-placeholder" style="margin-bottom:6px;">
          Đang chọn <strong>${sel.length} khối</strong>: ${sel.map((s) => escapeHtml(s.label)).join(', ')}
        </div>
        <div class="bp-zone-actions">
          <button type="button" class="action-btn" id="bp-prop-group">🔗 Gộp Nhóm (Giữ dáng)</button>
          <button type="button" class="action-btn" id="bp-prop-merge">🧱 Hợp Nhất 1 Khối</button>
        </div>
        <div class="bp-zone-actions" style="margin-top:6px;">
          <button type="button" class="action-btn" id="bp-prop-zone">🎯 Khoanh vùng quanh</button>
          <button type="button" class="action-btn bp-danger-chip" id="bp-prop-del">🗑️ Xóa tất cả</button>
        </div>
      `;
      document.getElementById('bp-prop-group')?.addEventListener('click', groupSelected);
      document.getElementById('bp-prop-merge')?.addEventListener('click', mergeSelectedToOne);
      document.getElementById('bp-prop-zone')?.addEventListener('click', createZoneFromSelection);
      document.getElementById('bp-prop-del')?.addEventListener('click', deleteSelected);
      return;
    }

    const b = sel[0];
    const locked = isBlockLocked(b);
    const groupMembers = b.group_id ? bp.blocks.filter((it) => it.group_id === b.group_id).length : 0;

    el.propBody.innerHTML = `
      ${locked ? '<div class="bp-group-badge" style="border-color:rgba(251,113,133,0.45);color:#fda4af;">🔒 Ngoài vùng chỉ định (đang khóa sửa)</div>' : ''}
      ${b.group_id ? `
        <div class="bp-group-badge">
          <span>🔗 Nhóm: <code>${escapeHtml(b.group_id)}</code> (${groupMembers})</span>
          <button type="button" class="bp-mini-btn" id="bp-btn-sel-group">Chọn cả nhóm</button>
        </div>
      ` : ''}

      <div class="bp-field">
        <label>Tên khối <span style="font-family:var(--font-mono);font-size:9.5px;">${escapeHtml(b.id)}</span></label>
        <input type="text" class="bp-input" id="bp-in-label" value="${escapeHtml(b.label)}" ${locked ? 'disabled' : ''} />
      </div>

      <div class="bp-prop-grid">
        <div class="bp-field">
          <label>Loại công trình</label>
          <select class="bp-input" id="bp-in-cat" ${locked ? 'disabled' : ''}>
            ${Object.entries(CATEGORY_LABELS).map(([k, v]) => `<option value="${k}" ${b.category === k ? 'selected' : ''}>${escapeHtml(v)}</option>`).join('')}
          </select>
        </div>
        <div class="bp-field">
          <label>Số tầng (0..6)</label>
          <input type="number" class="bp-input mono" id="bp-in-floors" min="0" max="6" step="1" value="${b.floors || 0}" ${locked ? 'disabled' : ''} />
        </div>
      </div>

      <div class="bp-prop-grid">
        <div class="bp-field">
          <label>Tâm X (u)</label>
          <input type="number" class="bp-input mono" id="bp-in-x" step="0.1" value="${round2(b.x)}" ${locked ? 'disabled' : ''} />
        </div>
        <div class="bp-field">
          <label>Tâm Z (u)</label>
          <input type="number" class="bp-input mono" id="bp-in-z" step="0.1" value="${round2(b.z)}" ${locked ? 'disabled' : ''} />
        </div>
        <div class="bp-field">
          <label>Rộng W · X (u)</label>
          <input type="number" class="bp-input mono" id="bp-in-w" min="0.2" step="0.1" value="${round2(b.w)}" ${locked ? 'disabled' : ''} />
        </div>
        <div class="bp-field">
          <label>Sâu D · Z (u)</label>
          <input type="number" class="bp-input mono" id="bp-in-d" min="0.2" step="0.1" value="${round2(b.d)}" ${locked ? 'disabled' : ''} />
        </div>
      </div>

      <div class="bp-field">
        <label>Độ cao khối H (u) <span>${Math.round((b.height || 0) * 32)} px</span></label>
        <div class="bp-slider-row">
          <input type="range" id="bp-range-height" min="0.02" max="24" step="0.05" value="${round2(b.height)}" ${locked ? 'disabled' : ''} />
          <input type="number" class="bp-input mono" id="bp-in-height" min="0.02" max="40" step="0.05" value="${round2(b.height)}" ${locked ? 'disabled' : ''} />
        </div>
      </div>

      <div class="bp-field">
        <label>Cao độ mặt sàn Y (u)</label>
        <div class="bp-slider-row">
          <input type="range" id="bp-range-ybase" min="-2" max="10" step="0.05" value="${round2(b.y_base)}" ${locked ? 'disabled' : ''} />
          <input type="number" class="bp-input mono" id="bp-in-ybase" min="-5" max="20" step="0.05" value="${round2(b.y_base)}" ${locked ? 'disabled' : ''} />
        </div>
      </div>

      <div class="bp-field">
        <label>Preset nhanh độ cao &amp; tầng</label>
        <div class="bp-preset-row">
          <button type="button" class="bp-mini-btn" data-hpreset="0.05,0,0" ${locked ? 'disabled' : ''}>Sân 0.05u</button>
          <button type="button" class="bp-mini-btn" data-hpreset="0.26,0,0" ${locked ? 'disabled' : ''}>Thể thao 0.26u</button>
          <button type="button" class="bp-mini-btn" data-hpreset="3.2,0,1" ${locked ? 'disabled' : ''}>1 tầng 3.2u</button>
          <button type="button" class="bp-mini-btn" data-hpreset="7.4,0,2" ${locked ? 'disabled' : ''}>2 lầu 7.4u</button>
          <button type="button" class="bp-mini-btn" data-hpreset="11.2,0,3" ${locked ? 'disabled' : ''}>3 lầu 11.2u</button>
        </div>
      </div>

      <div class="bp-field">
        <label>Ghi chú sửa riêng cho khối này</label>
        <textarea class="bp-textarea" id="bp-in-note" rows="2" placeholder="VD: Nâng thêm 1 lầu, mở rộng sang Tây 2u..." ${locked ? 'disabled' : ''}>${escapeHtml(b.note || '')}</textarea>
      </div>
    `;

    document.getElementById('bp-btn-sel-group')?.addEventListener('click', () => {
      bp.selectedIds = new Set(bp.blocks.filter((it) => it.group_id === b.group_id).map((it) => it.id));
      syncPropertyPanel();
      render();
    });

    const bindNum = (id, key, minVal = -Infinity) => {
      const inp = document.getElementById(id);
      if (!inp) return;
      inp.addEventListener('change', () => {
        const v = parseFloat(inp.value);
        if (Number.isNaN(v)) return;
        pushUndo();
        b[key] = Math.max(minVal, round2(v));
        syncPropertyInputsOnly(b);
        render();
      });
    };
    bindNum('bp-in-x', 'x');
    bindNum('bp-in-z', 'z');
    bindNum('bp-in-w', 'w', 0.2);
    bindNum('bp-in-d', 'd', 0.2);

    document.getElementById('bp-in-label')?.addEventListener('change', (ev) => {
      pushUndo();
      b.label = ev.target.value.trim() || b.label;
      render();
    });

    document.getElementById('bp-in-cat')?.addEventListener('change', (ev) => {
      pushUndo();
      b.category = ev.target.value;
      b.color = CATEGORY_COLORS[b.category] || b.color;
      render();
    });

    document.getElementById('bp-in-floors')?.addEventListener('change', (ev) => {
      const fl = clamp(parseInt(ev.target.value, 10) || 0, 0, 6);
      pushUndo();
      b.floors = fl;
      if (fl > 0 && b.height < 2.0) {
        b.height = round2(fl === 1 ? 3.2 : fl * 2.8 + 2.5);
        syncPropertyInputsOnly(b);
      }
      render();
    });

    const bindSliderPair = (rangeId, numId, key, minVal) => {
      const rng = document.getElementById(rangeId);
      const num = document.getElementById(numId);
      let pushedThisDrag = false;
      rng?.addEventListener('input', () => {
        if (!pushedThisDrag) { pushUndo(); pushedThisDrag = true; }
        b[key] = Math.max(minVal, round2(parseFloat(rng.value)));
        if (num) num.value = String(b[key]);
        render();
      });
      rng?.addEventListener('change', () => { pushedThisDrag = false; });
      num?.addEventListener('change', () => {
        const v = parseFloat(num.value);
        if (Number.isNaN(v)) return;
        pushUndo();
        b[key] = Math.max(minVal, round2(v));
        if (rng) rng.value = String(b[key]);
        render();
      });
    };
    bindSliderPair('bp-range-height', 'bp-in-height', 'height', 0.02);
    bindSliderPair('bp-range-ybase', 'bp-in-ybase', 'y_base', -5);

    el.propBody.querySelectorAll('button[data-hpreset]').forEach((btn) => {
      btn.addEventListener('click', () => {
        const [nh, ny, nfl] = btn.dataset.hpreset.split(',').map(Number);
        pushUndo();
        b.height = nh;
        b.y_base = ny;
        b.floors = nfl;
        syncAllUI();
      });
    });

    document.getElementById('bp-in-note')?.addEventListener('change', (ev) => {
      pushUndo();
      b.note = ev.target.value;
      render();
    });
  }

  function syncZonesList() {
    if (el.zonesCountChip) el.zonesCountChip.textContent = `${bp.scopeZones.length} vùng`;
    if (!el.zonesList) return;
    if (bp.scopeZones.length === 0) {
      el.zonesList.innerHTML = `<div class="meta-placeholder">Chưa có vùng chỉ định. Khoanh vùng để khóa chặt phạm vi cho AI sửa đúng chỗ.</div>`;
      return;
    }

    el.zonesList.innerHTML = bp.scopeZones
      .map(
        (z) => `
      <div class="bp-zone-item ${z.id === bp.activeZoneId ? 'active' : ''}" data-zone-id="${escapeHtml(z.id)}">
        <div class="bp-zone-top">
          <input type="text" class="bp-input bp-zone-name" value="${escapeHtml(z.name)}" data-zname="${escapeHtml(z.id)}" />
          <button type="button" class="icon-btn" data-zdel="${escapeHtml(z.id)}" title="Xóa vùng">🗑️</button>
        </div>
        <div class="bp-zone-coords">X:[${round2(z.x0)}..${round2(z.x1)}] · Z:[${round2(z.z0)}..${round2(z.z1)}] (${round2(z.x1 - z.x0)}×${round2(z.z1 - z.z0)}u)</div>
        <input type="text" class="bp-input" placeholder="Lời dặn sửa cho vùng này…" value="${escapeHtml(z.note || '')}" data-znote="${escapeHtml(z.id)}" />
      </div>`
      )
      .join('');

    el.zonesList.querySelectorAll('.bp-zone-item').forEach((card) => {
      card.addEventListener('click', (ev) => {
        if (ev.target.tagName === 'INPUT' || ev.target.tagName === 'BUTTON') return;
        bp.activeZoneId = card.dataset.zoneId;
        const z = bp.scopeZones.find((it) => it.id === bp.activeZoneId);
        if (z) {
          bp.targetX = (z.x0 + z.x1) * 0.5;
          bp.targetZ = (z.z0 + z.z1) * 0.5;
        }
        syncZonesList();
        render();
      });
    });

    el.zonesList.querySelectorAll('input[data-zname]').forEach((inp) => {
      inp.addEventListener('change', () => {
        const z = bp.scopeZones.find((it) => it.id === inp.dataset.zname);
        if (z) { pushUndo(); z.name = inp.value.trim() || z.name; render(); }
      });
    });
    el.zonesList.querySelectorAll('input[data-znote]').forEach((inp) => {
      inp.addEventListener('change', () => {
        const z = bp.scopeZones.find((it) => it.id === inp.dataset.znote);
        if (z) { pushUndo(); z.note = inp.value; }
      });
    });
    el.zonesList.querySelectorAll('button[data-zdel]').forEach((btn) => {
      btn.addEventListener('click', () => {
        pushUndo();
        bp.scopeZones = bp.scopeZones.filter((it) => it.id !== btn.dataset.zdel);
        if (bp.activeZoneId === btn.dataset.zdel) bp.activeZoneId = null;
        syncAllUI();
      });
    });
  }

  function syncToolbarButtons() {
    el.camGroup?.querySelectorAll('button[data-bp-cam]').forEach((b) => {
      b.classList.toggle('active', b.dataset.bpCam === bp.camPreset);
    });
    el.toolGroup?.querySelectorAll('button[data-bp-tool]').forEach((b) => {
      b.classList.toggle('active', b.dataset.bpTool === bp.tool);
    });
    el.btnMulti?.classList.toggle('active', bp.multiSelect);
    el.btnSnapEdge?.classList.toggle('active', bp.snapEdge);
    el.btnLockOutside?.classList.toggle('active', bp.lockOutsideZones);
    if (el.btnTheme) {
      const isLight = bp.theme === 'light';
      el.btnTheme.textContent = isLight ? '☀️ Sáng' : '🌙 Tối';
      el.btnTheme.classList.toggle('active', isLight);
    }
    el.pane?.classList.toggle('bp-theme-light', bp.theme === 'light');
    if (el.btnSnapGrid) {
      const step = SNAP_MODES[bp.snapIdx];
      el.btnSnapGrid.textContent = step ? `🧲 Snap ${step}u` : '🧲 Snap Tắt';
      el.btnSnapGrid.classList.toggle('active', step > 0);
    }
  }

  function syncAllUI() {
    syncToolbarButtons();
    syncPropertyPanel();
    syncZonesList();
    render();
  }

  function setTool(toolName) {
    bp.tool = toolName;
    if (el.canvas) {
      el.canvas.style.cursor = (toolName === 'orbit' || toolName === 'pan') ? 'grab' : toolName === 'draw_zone' ? 'crosshair' : 'default';
    }
    syncToolbarButtons();
  }

  function setCameraPreset(preset) {
    bp.camPreset = preset;
    if (preset === 'iso3d') {
      bp.yaw = -24;
      bp.pitch = 46;
    } else if (preset === 'top2d') {
      bp.yaw = 0;
      bp.pitch = 90;
    } else if (preset === 'low3d') {
      bp.yaw = -32;
      bp.pitch = 24;
    }
    syncToolbarButtons();
    render();
  }

  function zoomByCenter(factor) {
    bp.zoom = clamp(bp.zoom * factor, 1.2, 180.0);
    render();
  }

  // ==================== EXPORT MODAL ====================
  function openExportModal(data) {
    if (!el.exportBackdrop) return;
    const stats = data.stats || {};
    if (el.exportPathsSub) {
      el.exportPathsSub.textContent = `${data.saved_json_path || ''} · ${data.saved_md_path || ''}`;
    }
    if (el.exportStats) {
      el.exportStats.innerHTML = `
        <span class="bp-stat-pill">🎯 Trong vùng: ${stats.in_scope_changes ?? 0}</span>
        <span class="bp-stat-pill">✏️ Sửa: ${stats.modified ?? 0}</span>
        <span class="bp-stat-pill">➕ Thêm: ${stats.added ?? 0}</span>
        <span class="bp-stat-pill">🗑️ Xóa: ${stats.deleted ?? 0}</span>
        <span class="bp-stat-pill">📐 Vùng chỉ định: ${stats.scope_zones ?? 0}</span>
      `;
    }
    if (el.exportPromptText) el.exportPromptText.value = data.prompt_snippet || '';
    if (el.exportMdPreview) el.exportMdPreview.textContent = data.summary_markdown || '';
    el.exportBackdrop.hidden = false;
  }

  function closeExportModal() {
    if (el.exportBackdrop) el.exportBackdrop.hidden = true;
  }

  // ==================== BIND EVENTS ====================
  function bindEvents() {
    el.canvas.addEventListener('pointerdown', onPointerDown);
    window.addEventListener('pointermove', onPointerMove);
    window.addEventListener('pointerup', onPointerUp);
    window.addEventListener('pointercancel', onPointerUp);
    el.canvas.addEventListener('wheel', onWheel, { passive: false });
    el.canvas.addEventListener('contextmenu', (e) => e.preventDefault());

    if (typeof ResizeObserver !== 'undefined') {
      const ro = new ResizeObserver(() => {
        if (bp.active) render();
      });
      ro.observe(el.canvasWrap);
    }

    el.camGroup?.addEventListener('click', (e) => {
      const btn = e.target.closest('button[data-bp-cam]');
      if (btn) setCameraPreset(btn.dataset.bpCam);
    });

    el.toolGroup?.addEventListener('click', (e) => {
      const btn = e.target.closest('button[data-bp-tool]');
      if (btn) setTool(btn.dataset.bpTool);
    });

    el.btnTheme?.addEventListener('click', () => {
      bp.theme = bp.theme === 'light' ? 'dark' : 'light';
      syncToolbarButtons();
      render();
    });

    el.btnZoomIn?.addEventListener('click', () => zoomByCenter(1.28));
    el.btnZoomOut?.addEventListener('click', () => zoomByCenter(1 / 1.28));
    el.btnZoomFit?.addEventListener('click', () => {
      autoFitCamera();
      render();
    });

    el.btnMulti?.addEventListener('click', () => {
      bp.multiSelect = !bp.multiSelect;
      syncToolbarButtons();
      toast(bp.multiSelect ? '☑️ Đang bật Chọn Nhiều Khối' : '☑️ Đã tắt Chọn Nhiều Khối');
    });

    el.btnSnapGrid?.addEventListener('click', () => {
      bp.snapIdx = (bp.snapIdx + 1) % SNAP_MODES.length;
      syncToolbarButtons();
    });

    el.btnSnapEdge?.addEventListener('click', () => {
      bp.snapEdge = !bp.snapEdge;
      syncToolbarButtons();
    });

    el.btnAddMenu?.addEventListener('click', (e) => {
      e.stopPropagation();
      if (el.addMenu) el.addMenu.hidden = !el.addMenu.hidden;
    });

    el.addMenu?.querySelectorAll('button[data-preset]').forEach((btn) => {
      btn.addEventListener('click', () => addBlockFromPreset(btn.dataset.preset));
    });

    el.btnGroup?.addEventListener('click', groupSelected);
    el.btnMerge?.addEventListener('click', mergeSelectedToOne);
    el.btnUngroup?.addEventListener('click', ungroupSelected);
    el.btnSplitZ?.addEventListener('click', () => splitSelected('z'));
    el.btnSplitX?.addEventListener('click', () => splitSelected('x'));
    el.btnDup?.addEventListener('click', duplicateSelected);
    el.btnRot90?.addEventListener('click', rotateSelected90);
    el.btnDelete?.addEventListener('click', deleteSelected);
    el.btnUndo?.addEventListener('click', undo);
    el.btnRedo?.addEventListener('click', redo);

    el.btnResetLive?.addEventListener('click', () => {
      if (window.confirm('Khôi phục toàn bộ khối về nguyên bản đọc từ maps/truong_cao_nguyen/?')) {
        loadBlueprint('live');
      }
    });

    el.btnLockOutside?.addEventListener('click', () => {
      bp.lockOutsideZones = !bp.lockOutsideZones;
      syncAllUI();
      toast(bp.lockOutsideZones ? '🔒 Đã khóa khối ngoài vùng chỉ định' : '🔓 Đã mở khóa tất cả khối');
    });

    const toggleDrawer = (forceVal) => {
      if (!el.inspector) return;
      const collapsed = forceVal !== undefined ? forceVal : !el.inspector.classList.contains('collapsed');
      el.inspector.classList.toggle('collapsed', collapsed);
      setTimeout(render, 30);
    };
    el.btnToggleDrawer?.addEventListener('click', () => toggleDrawer());
    el.btnCloseInspector?.addEventListener('click', () => toggleDrawer(true));

    // Default collapse inspector on small screens so canvas is unobstructed
    if (window.matchMedia('(max-width: 960px)').matches) {
      el.inspector?.classList.add('collapsed');
    }

    el.btnZoneFromSel?.addEventListener('click', createZoneFromSelection);
    el.btnZoneDraw?.addEventListener('click', () => {
      setTool('draw_zone');
      if (window.matchMedia('(max-width: 960px)').matches) toggleDrawer(true);
      toast('🎯 Kéo trên mặt sân để vẽ Vùng Chỉ Định Sửa');
    });

    el.globalNote?.addEventListener('input', () => {
      bp.globalNote = el.globalNote.value;
      markDirty(true);
    });

    el.btnSaveDraft?.addEventListener('click', () => persistBlueprint(false));
    el.btnExport?.addEventListener('click', () => persistBlueprint(true));
    el.btnExportSide?.addEventListener('click', () => persistBlueprint(true));

    // Export Modal buttons
    el.btnCloseExportModal?.addEventListener('click', closeExportModal);
    el.exportBackdrop?.addEventListener('click', (e) => {
      if (e.target === el.exportBackdrop) closeExportModal();
    });
    el.btnCopyPrompt?.addEventListener('click', () => copyText(el.exportPromptText?.value, 'Lệnh gửi cho AI'));
    el.btnCopyMd?.addEventListener('click', () => copyText(el.exportMdPreview?.textContent, 'Markdown'));
    el.btnDownloadJson?.addEventListener('click', () => {
      if (!bp.lastExportResult) return;
      const blob = new Blob([JSON.stringify(bp.lastExportResult.payload, null, 2)], { type: 'application/json' });
      const a = document.createElement('a');
      a.href = URL.createObjectURL(blob);
      a.download = 'cao_nguyen_blueprint_request.json';
      a.click();
      URL.revokeObjectURL(a.href);
    });
    el.btnDownloadPng?.addEventListener('click', () => {
      const a = document.createElement('a');
      a.href = el.canvas.toDataURL('image/png');
      a.download = 'cao_nguyen_blueprint_3d.png';
      a.click();
    });

    // Keyboard shortcuts when blueprint is active
    window.addEventListener('keydown', (e) => {
      if (!bp.active) return;
      const tag = document.activeElement?.tagName;
      if (tag === 'INPUT' || tag === 'TEXTAREA' || tag === 'SELECT') return;

      if (e.key === 'Escape') {
        if (el.exportBackdrop && !el.exportBackdrop.hidden) { closeExportModal(); return; }
        setTool('select');
      } else if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 'z') {
        e.preventDefault();
        undo();
      } else if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 'y') {
        e.preventDefault();
        redo();
      } else if (e.key === 'Delete' || e.key === 'Backspace') {
        if (bp.selectedIds.size > 0) {
          e.preventDefault();
          deleteSelected();
        }
      }
    });
  }

  bindEvents();

  window.CaoNguyenBlueprintEditor = {
    setActive(isActive) {
      bp.active = Boolean(isActive);
      if (bp.active) {
        if (!bp.loaded) {
          loadBlueprint('workspace');
        } else {
          requestAnimationFrame(render);
        }
      }
    },
    reloadLive: () => loadBlueprint('live'),
    render,
  };
})();
