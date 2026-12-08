/* ==========================================================================
   Cao Nguyên HD-2D — Studio Web Inspector Client Logic (app.js)
   Live-Disk Catalog · Hot-Reload · 3D Godot Bridge · 2D Pixel Loupe · Code
   ========================================================================== */

(() => {
  'use strict';

  const CATEGORY_META = {
    maps: { icon: '🗺️', label: 'Maps', vi: 'Bản đồ & Địa hình' },
    characters: { icon: '🧍', label: 'Characters', vi: 'Nhân vật' },
    animations: { icon: '🎞️', label: 'Animations', vi: 'Hoạt ảnh' },
    models: { icon: '🧊', label: 'Models', vi: 'Model 3D & Đạo cụ' },
    textures: { icon: '🎨', label: 'Textures', vi: 'Pixel Art & Bảng màu' },
    layers: { icon: '🌤️', label: 'Layers', vi: 'Lớp cảnh & Khí quyển' },
  };

  const CATEGORY_ORDER = ['maps', 'characters', 'animations', 'models', 'textures', 'layers'];
  const IMAGE_EXTS = new Set(['png', 'webp', 'jpg', 'jpeg', 'bmp', 'gif', 'svg']);
  const TEXT_EXTS = new Set(['tscn', 'tres', 'gd', 'gdshader', 'gdshaderinc', 'json', 'cfg', 'md', 'txt']);

  const MAIN_CAMPUS_MAP_REL = 'maps/truong_cao_nguyen/truong_cao_nguyen.tscn';
  const CLASSROOM_MAP_REL = 'maps/lop_hoc_mau/lop_hoc_mau.tscn';
  const isMinimalPlay = !new URLSearchParams(window.location.search).has('studio');
  document.body.classList.toggle('minimal-play-mode', isMinimalPlay);

  // ==================== WALK 1M7 CONTROLLER FUNCTIONS ====================
  function focusGodotCanvas() {
    try {
      if (dom.godotFrame) {
        dom.godotFrame.focus();
        const win = dom.godotFrame.contentWindow;
        if (win) {
          win.focus();
          const canvas = win.document?.getElementById('canvas');
          if (canvas) canvas.focus();
        }
      }
    } catch (err) {
      // ignore cross-origin or security frames
    }
  }

  function ensureGodotInputState() {
    try {
      const win = dom.godotFrame?.contentWindow;
      if (!win) return null;
      if (!win.__cnInputState) {
        win.__cnInputState = {
          active: false,
          mx: 0,
          mz: 0,
          run: false,
          dyaw: 0,
          dpitch: 0,
          jump: false,
        };
      }
      return win.__cnInputState;
    } catch (_) {
      return null;
    }
  }

  function sendWalkCmd(obj) {
    try {
      const payload = typeof obj === 'string' ? obj : JSON.stringify(obj);
      const win = dom.godotFrame?.contentWindow;
      if (win) {
        if (typeof win.__cnPushWalk === 'function') {
          win.__cnPushWalk(payload);
        } else {
          if (!win.__cnWalkQueue) {
            win.__cnWalkQueue = [];
          }
          win.__cnWalkQueue.push(payload);
        }
      }
      if (!state.isMinimalPlay) {
        focusGodotCanvas();
      }
    } catch (err) {
      console.warn('Failed to send walk command:', err);
    }
  }

  function sendPowerSaveCmd(paused) {
    const cmd = { op: 'power_save', paused: Boolean(paused) };
    postGodotCmd(cmd);
    sendWalkCmd(cmd);
  }

  function triggerWalk1m7Mode() {
    // Switch to 3d view mode if not already
    if (state.viewMode !== '3d') {
      const btn3d = document.getElementById('tab-view-3d');
      if (btn3d) btn3d.click();
    }
    // Set golden lighting preset
    const goldenBtn = document.querySelector('.env-btn[data-env="golden"]');
    if (goldenBtn) {
      goldenBtn.click();
    } else {
      state.envPreset = 'golden';
      sendEnvToGodot();
    }
    // If not already on map, open truong_cao_nguyen.tscn
    if (state.activeRelPath !== MAIN_CAMPUS_MAP_REL) {
      loadAssetBundle(MAIN_CAMPUS_MAP_REL);
    } else {
      sendWalkCmd({ op: 'mode', mode: 1 });
    }
    // Show HUD
    if (dom.walk1m7Hud && !state.isMinimalPlay) {
      dom.walk1m7Hud.style.display = 'flex';
    }
    focusGodotCanvas();
  }
  const state = {
    isMinimalPlay,
    catalog: null,
    fingerprint: '',
    activeCategory: 'all',
    searchQuery: '',
    collapsedCategories: new Set(),
    collapsedFolders: new Set(),
    hotReload: true,
    isPolling: false,

    // Active loaded asset & bundle
    activeRelPath: null,
    activeBundle: null,
    activeFileMtimes: new Map(), // rel_path -> mtime at load time

    // View mode: '3d' | '2d' | 'code'
    viewMode: '3d',

    // Godot 3D bridge state
    godotReady: false,
    engineWasmReady: false,
    pendingBundle: null,
    envPreset: 'golden', // 'golden' | 'night' | 'rain' | 'studio'
    layerMacro: true,
    layerItems: true,
    layerTrees: true,
    layerDetails: true,
    touchMode: 'pan', // 'pan' | 'orbit'
    grid: false,
    humanRef: false,
    dof: false,
    fog: false,
    bloom: false,
    cutaway: -1, // -1 = Full, 0 = Floor 1, 1 = Floor 2, 2 = Floor 3

    // Minimal Mobile Play UI state
    play: {
      walkMode: 1, // 1 = Góc 1, 2 = Góc 3, 0 = Toàn cảnh
      inClassroom: false,
      sprintLocked: false,
      hudHidden: false,
      menuOpen: false,
      pendingTeleport: null,
      pendingTeleportXyz: null,
      pendingWalkMode: null,
      photoModalOpen: false,
      photoZone: 'Tất cả',
      photoItems: null,
    },

    // 2D Pixel Loupe state
    loupeZoom: 4,
    loupeGrid32: true,
    loupeGrid1: false,
    loupeCheckerDark: true,
    loupeMode: 'sheet', // 'sheet' | 'frame'
    loupeImageRel: null,
    loupeImageObj: null,

    // Code viewer state
    codeFileRel: null,
    codeRawText: '',

    // Animation Transport state (shared between 3D Stage & 2D Loupe)
    anim: {
      playing: false,
      frame: 0,
      frames: 1,
      hframes: 1,
      vframes: 1,
      fps: 8,
      loop: true,
      flipX: false,
    },
    lastGodotAnimTickAt: 0,
    rafLastTime: performance.now(),
    rafAccumulator: 0,

    // Mobile drawers, 1-tap Main Map & Tunnel state
    mobileDrawer: null, // 'left' | 'right' | null
    initialAutoLoadDone: false,
    tunnelModalOpen: false,
    tunnelPollTimer: null,
    tunnelStatus: 'idle',
    tunnelPublicUrl: '',
  };

  // ==================== DOM REFERENCES ====================
  const dom = {
    diskRootLabel: document.getElementById('disk-root-label'),
    engineStatusPill: document.getElementById('engine-status-pill'),
    engineStatusLabel: document.getElementById('engine-status-label'),
    activeResBadge: document.getElementById('active-res-badge'),
    btnCopyRes: document.getElementById('btn-copy-res'),
    btnQuickMainMap: document.getElementById('btn-quick-main-map'),
    btnQuickStartTopbar: document.getElementById('btn-quick-start-topbar'),
    btnTunnelModal: document.getElementById('btn-tunnel-modal'),

    panelLeftDrawer: document.getElementById('panel-left-drawer'),
    panelRightDrawer: document.getElementById('panel-right-drawer'),
    mobileDrawerBackdrop: document.getElementById('mobile-drawer-backdrop'),
    btnMobileFiles: document.getElementById('btn-mobile-files'),
    btnMobileInspector: document.getElementById('btn-mobile-inspector'),
    btnCloseLeftDrawer: document.getElementById('btn-close-left-drawer'),
    btnCloseRightDrawer: document.getElementById('btn-close-right-drawer'),
    mobileFilesCount: document.getElementById('mobile-files-count'),
    mobileExportsCount: document.getElementById('mobile-exports-count'),

    stageWelcomeCard: document.getElementById('stage-welcome-card'),
    welcomeStatusDesc: document.getElementById('welcome-status-desc'),
    btnWelcomeOpenMap: document.getElementById('btn-welcome-open-map'),
    btnWelcomeBrowse: document.getElementById('btn-welcome-browse'),

    tunnelModalBackdrop: document.getElementById('tunnel-modal-backdrop'),
    btnCloseTunnelModal: document.getElementById('btn-close-tunnel-modal'),
    btnRefreshTunnel: document.getElementById('btn-refresh-tunnel'),
    tunnelStatusBadge: document.getElementById('tunnel-status-badge'),
    tunnelPublicInput: document.getElementById('tunnel-public-input'),
    btnCopyTunnelUrl: document.getElementById('btn-copy-tunnel-url'),
    btnOpenTunnelUrl: document.getElementById('btn-open-tunnel-url'),
    btnQuickStartTunnel: document.getElementById('btn-quick-start-tunnel'),
    tunnelPublicHint: document.getElementById('tunnel-public-hint'),
    tunnelLanList: document.getElementById('tunnel-lan-list'),

    totalFilesChip: document.getElementById('total-files-chip'),
    btnRefreshDisk: document.getElementById('btn-refresh-disk'),
    chkHotReload: document.getElementById('chk-hot-reload'),
    catalogSearch: document.getElementById('catalog-search'),
    btnClearSearch: document.getElementById('btn-clear-search'),
    categoryPills: document.getElementById('category-pills'),
    catalogTreeContainer: document.getElementById('catalog-tree-container'),

    tabView3d: document.getElementById('tab-view-3d'),
    tabViewBlueprint: document.getElementById('tab-view-blueprint'),
    tabView2d: document.getElementById('tab-view-2d'),
    tabViewCode: document.getElementById('tab-view-code'),
    stage3dPane: document.getElementById('stage-3d-pane'),
    stageBlueprintPane: document.getElementById('stage-blueprint-pane'),
    stage2dPane: document.getElementById('stage-2d-pane'),
    stageCodePane: document.getElementById('stage-code-pane'),
    toolbar3dControls: document.getElementById('toolbar-3d-controls'),
    animTransportBar: document.querySelector('.anim-transport-bar'),
    godotFrame: document.getElementById('godot-frame'),
    btnQuickWalk1m7: document.getElementById('btn-quick-walk-1m7'),
    btnWelcomeWalk1m7: document.getElementById('btn-welcome-walk-1m7'),
    walk1m7Hud: document.getElementById('walk-1m7-hud'),
    walk1m7Readout: document.getElementById('walk-1m7-readout'),
    btnWalkFloorDown: document.getElementById('btn-walk-floor-down'),
    btnWalkFloorUp: document.getElementById('btn-walk-floor-up'),

    envPresetGroup: document.getElementById('env-preset-group'),
    btnLayerMacro: document.getElementById('btn-layer-macro'),
    btnLayerItems: document.getElementById('btn-layer-items'),
    btnLayerTrees: document.getElementById('btn-layer-trees'),
    btnLayerDetails: document.getElementById('btn-layer-details'),
    btnTouchMode: document.getElementById('btn-touch-mode'),
    btnCamZoomIn: document.getElementById('btn-cam-zoom-in'),
    btnCamZoomOut: document.getElementById('btn-cam-zoom-out'),
    btnToggleGrid: document.getElementById('btn-toggle-grid'),
    btnToggleHuman: document.getElementById('btn-toggle-human'),
    btnToggleDof: document.getElementById('btn-toggle-dof'),
    btnToggleFog: document.getElementById('btn-toggle-fog'),
    cameraPresetGroup: document.getElementById('camera-preset-group'),
    btnResetCam: document.getElementById('btn-reset-cam'),

    loupeZoomGroup: document.getElementById('loupe-zoom-group'),
    btnLoupeGrid32: document.getElementById('btn-loupe-grid32'),
    btnLoupeGrid1: document.getElementById('btn-loupe-grid1'),
    btnLoupeChecker: document.getElementById('btn-loupe-checker'),
    loupeCropGroup: document.getElementById('loupe-crop-group'),
    loupeImagePickerWrap: document.getElementById('loupe-image-picker-wrap'),
    loupeImageSelect: document.getElementById('loupe-image-select'),
    loupeDimsReadout: document.getElementById('loupe-dims-readout'),
    loupeScroll: document.getElementById('loupe-scroll'),
    loupeEmpty: document.getElementById('loupe-empty'),
    loupeStageInner: document.getElementById('loupe-stage-inner'),
    loupeCanvas: document.getElementById('loupe-canvas'),

    codeFileSelect: document.getElementById('code-file-select'),
    codeMetaBadge: document.getElementById('code-meta-badge'),
    btnReloadCode: document.getElementById('btn-reload-code'),
    btnCopyCode: document.getElementById('btn-copy-code'),
    codeEmpty: document.getElementById('code-empty'),
    codeTableWrap: document.getElementById('code-table-wrap'),
    codeLines: document.getElementById('code-lines'),
    codeContent: document.getElementById('code-content'),

    stageToast: document.getElementById('stage-toast'),

    btnAnimPrev: document.getElementById('btn-anim-prev'),
    btnAnimPlay: document.getElementById('btn-anim-play'),
    btnAnimNext: document.getElementById('btn-anim-next'),
    animFrameReadout: document.getElementById('anim-frame-readout'),
    animFrameSlider: document.getElementById('anim-frame-slider'),
    animFpsSlider: document.getElementById('anim-fps-slider'),
    animFpsNumber: document.getElementById('anim-fps-number'),
    btnAnimLoop: document.getElementById('btn-anim-loop'),
    btnAnimFlipx: document.getElementById('btn-anim-flipx'),

    metaExtTag: document.getElementById('meta-ext-tag'),
    diskMetaBody: document.getElementById('disk-meta-body'),
    aabbWU: document.getElementById('aabb-w-u'),
    aabbWPx: document.getElementById('aabb-w-px'),
    aabbHU: document.getElementById('aabb-h-u'),
    aabbHPx: document.getElementById('aabb-h-px'),
    aabbDU: document.getElementById('aabb-d-u'),
    aabbDPx: document.getElementById('aabb-d-px'),
    aabbRefNote: document.getElementById('aabb-ref-note'),
    exportsCountChip: document.getElementById('exports-count-chip'),
    exportsControlsBody: document.getElementById('exports-controls-body'),
    depsCountChip: document.getElementById('deps-count-chip'),
    depsListBody: document.getElementById('deps-list-body'),

    // Minimal Mobile Play UI DOM
    playUiRoot: document.getElementById('play-ui-root'),
    playLookZone: document.getElementById('play-look-zone'),
    playLoadingPill: document.getElementById('play-loading-pill'),
    playTopCorner: document.getElementById('play-top-corner'),
    btnPlayHideHud: document.getElementById('btn-play-hide-hud'),
    btnPlayMenu: document.getElementById('btn-play-menu'),
    playUnhideDot: document.getElementById('play-unhide-dot'),
    playMenuPopover: document.getElementById('play-menu-popover'),
    btnPlayToggleMap: document.getElementById('btn-play-toggle-map'),
    btnPlayPhotoGuide: document.getElementById('btn-play-photo-guide'),
    btnPlaySprint: document.getElementById('btn-play-sprint'),
    btnPlayFullscreen: document.getElementById('btn-play-fullscreen'),
    btnPlayLinkDt: document.getElementById('btn-play-link-dt'),
    playPhotoModal: document.getElementById('play-photo-modal'),
    playPhotoTitle: document.getElementById('play-photo-title'),
    btnClosePlayPhotoModal: document.getElementById('btn-close-play-photo-modal'),
    playPhotoZones: document.getElementById('play-photo-zones'),
    playPhotoList: document.getElementById('play-photo-list'),
    playJoystick: document.getElementById('play-joystick'),
    playJoystickKnob: document.getElementById('play-joystick-knob'),
    playActions: document.getElementById('play-actions'),
    btnPlayJump: document.getElementById('btn-play-jump'),
    playFloorPill: document.getElementById('play-floor-pill'),
    btnPlayFloorUp: document.getElementById('btn-play-floor-up'),
    btnPlayFloorDown: document.getElementById('btn-play-floor-down'),
    btnPlayCycleView: document.getElementById('btn-play-cycle-view'),
  };

  // Multi-touch tracking state for simultaneous walk + 360 look
  const joyTrack = {
    active: false,
    touchId: null,
    pointerId: null,
    cx: 0,
    cy: 0,
    maxTravel: 38,
    mx: 0,
    mz: 0,
    normRadius: 0,
  };

  const lookTrack = {
    touchId: null,
    pointerId: null,
    lastX: 0,
    lastY: 0,
  };

  function releasePlayJoystick() {
    joyTrack.active = false;
    joyTrack.touchId = null;
    joyTrack.pointerId = null;
    joyTrack.mx = 0;
    joyTrack.mz = 0;
    joyTrack.normRadius = 0;
    if (dom.playJoystickKnob) {
      dom.playJoystickKnob.style.transform = 'translate3d(0px, 0px, 0)';
    }
    if (dom.playJoystick) {
      dom.playJoystick.classList.remove('is-active', 'is-sprinting');
    }
    const inp = ensureGodotInputState();
    if (inp) {
      inp.active = false;
      inp.mx = 0;
      inp.mz = 0;
      inp.run = false;
    }
  }

  function releasePlayLook() {
    lookTrack.touchId = null;
    lookTrack.pointerId = null;
  }

  function showPlayLoading(label) {
    if (!dom.playLoadingPill) return;
    if (label) dom.playLoadingPill.textContent = label;
    dom.playLoadingPill.hidden = false;
  }

  function hidePlayLoading() {
    if (dom.playLoadingPill) dom.playLoadingPill.hidden = true;
  }

  function setPlayMenuOpen(open) {
    state.play.menuOpen = Boolean(open);
    if (dom.playMenuPopover) {
      dom.playMenuPopover.hidden = !state.play.menuOpen;
    }
    if (dom.btnPlayMenu) {
      dom.btnPlayMenu.classList.toggle('active', state.play.menuOpen);
      dom.btnPlayMenu.setAttribute('aria-expanded', String(state.play.menuOpen));
    }
  }

  function setPlayHudHidden(hidden) {
    state.play.hudHidden = Boolean(hidden);
    if (state.play.hudHidden) {
      setPlayMenuOpen(false);
      releasePlayJoystick();
    }
    document.body.classList.toggle('hud-hidden', state.play.hudHidden);
  }

  function syncPlayUI() {
    const isOverview = state.play.walkMode === 0;
    if (dom.playLookZone) {
      dom.playLookZone.classList.toggle('passthru', isOverview);
    }
    if (dom.playJoystick) {
      dom.playJoystick.classList.toggle('is-overview', isOverview);
    }
    if (isOverview && joyTrack.active) {
      releasePlayJoystick();
    }
    if (dom.playFloorPill) {
      dom.playFloorPill.hidden = Boolean(state.play.inClassroom);
    }
    if (dom.btnPlayToggleMap) {
      dom.btnPlayToggleMap.textContent = state.play.inClassroom
        ? '🏫 Ra Sân Trường'
        : '📖 Vào Lớp Học';
    }
    if (dom.btnPlaySprint) {
      dom.btnPlaySprint.classList.toggle('active', state.play.sprintLocked);
    }
    if (joyTrack.active) {
      const inp = ensureGodotInputState();
      if (inp) {
        inp.run = Boolean(state.play.sprintLocked || joyTrack.normRadius > 0.82);
      }
    }
    const isFs = Boolean(document.fullscreenElement || document.webkitFullscreenElement);
    if (dom.btnPlayFullscreen) {
      dom.btnPlayFullscreen.classList.toggle('active', isFs);
    }
    if (dom.playMenuPopover) {
      dom.playMenuPopover.querySelectorAll('[data-play-wmode]').forEach((b) => {
        b.classList.toggle('active', parseInt(b.dataset.playWmode, 10) === state.play.walkMode);
      });
      dom.playMenuPopover.querySelectorAll('[data-play-env]').forEach((b) => {
        b.classList.toggle('active', b.dataset.playEnv === state.envPreset);
      });
    }
    document.body.classList.toggle('hud-hidden', Boolean(state.play.hudHidden));
  }

  function setPlayWalkMode(mode) {
    const clamped = Math.max(0, Math.min(2, Number(mode) || 0));
    state.play.walkMode = clamped;
    syncPlayUI();
    sendWalkCmd({ op: 'mode', mode: clamped });
    dom.walk1m7Hud?.querySelectorAll('.walk-mode-btn').forEach((b) => {
      b.classList.toggle('active', parseInt(b.dataset.wmode, 10) === clamped);
    });
  }

  function setPlayEnvPreset(preset) {
    state.envPreset = preset;
    dom.envPresetGroup?.querySelectorAll('.env-btn').forEach((b) => {
      b.classList.toggle('active', b.dataset.env === preset);
    });
    syncPlayUI();
    sendEnvToGodot();
  }

  let toastTimer = null;

  function showToast(msg, durationMs = 2400) {
    if (!dom.stageToast) return;
    dom.stageToast.textContent = msg;
    dom.stageToast.hidden = false;
    if (toastTimer) clearTimeout(toastTimer);
    toastTimer = setTimeout(() => {
      dom.stageToast.hidden = true;
    }, durationMs);
  }

  function formatBytes(bytes) {
    if (typeof bytes !== 'number' || Number.isNaN(bytes)) return '—';
    if (bytes < 1024) return `${bytes} B`;
    if (bytes < 1024 * 1024) return `${(bytes / 1024).toFixed(1)} KB (${bytes.toLocaleString('vi-VN')} B)`;
    return `${(bytes / (1024 * 1024)).toFixed(2)} MB`;
  }

  function formatBytesShort(bytes) {
    if (typeof bytes !== 'number' || Number.isNaN(bytes)) return '';
    if (bytes < 1024) return `${bytes} B`;
    if (bytes < 1024 * 1024) return `${(bytes / 1024).toFixed(1)} KB`;
    return `${(bytes / (1024 * 1024)).toFixed(1)} MB`;
  }

  function formatMtime(epochSec) {
    if (!epochSec) return '—';
    const d = new Date(epochSec * 1000);
    return d.toLocaleString('vi-VN', {
      day: '2-digit',
      month: '2-digit',
      year: 'numeric',
      hour: '2-digit',
      minute: '2-digit',
      second: '2-digit',
    });
  }

  function escapeHtml(str) {
    return String(str)
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;')
      .replace(/'/g, '&#39;');
  }

  async function copyToClipboard(text, label = 'Đã sao chép') {
    if (!text) return;
    try {
      if (navigator.clipboard && window.isSecureContext) {
        await navigator.clipboard.writeText(text);
        showToast(`📋 ${label}: ${text}`);
        return;
      }
    } catch (_) {
      // Fall through to textarea fallback (works on mobile over HTTP LAN too)
    }
    try {
      const ta = document.createElement('textarea');
      ta.value = text;
      ta.setAttribute('readonly', '');
      ta.style.position = 'fixed';
      ta.style.opacity = '0';
      ta.style.left = '-9999px';
      document.body.appendChild(ta);
      ta.focus();
      ta.select();
      const ok = document.execCommand('copy');
      document.body.removeChild(ta);
      if (ok) {
        showToast(`📋 ${label}: ${text}`);
        return;
      }
    } catch (_) {
      // Ignore
    }
    showToast(`Không thể sao chép tự động: ${text}`);
  }

  function isMobileViewport() {
    return window.matchMedia('(max-width: 960px)').matches;
  }

  function setMobileDrawer(which) {
    const next = state.mobileDrawer === which ? null : which;
    state.mobileDrawer = next;
    const leftOpen = next === 'left';
    const rightOpen = next === 'right';
    if (dom.panelLeftDrawer) dom.panelLeftDrawer.classList.toggle('drawer-open', leftOpen);
    if (dom.panelRightDrawer) dom.panelRightDrawer.classList.toggle('drawer-open', rightOpen);
    if (dom.mobileDrawerBackdrop) dom.mobileDrawerBackdrop.hidden = !leftOpen && !rightOpen;
    if (dom.btnMobileFiles) {
      dom.btnMobileFiles.classList.toggle('active', leftOpen);
      dom.btnMobileFiles.setAttribute('aria-expanded', String(leftOpen));
    }
    if (dom.btnMobileInspector) {
      dom.btnMobileInspector.classList.toggle('active', rightOpen);
      dom.btnMobileInspector.setAttribute('aria-expanded', String(rightOpen));
    }
  }

  function closeMobileDrawers() {
    state.mobileDrawer = null;
    if (dom.panelLeftDrawer) dom.panelLeftDrawer.classList.remove('drawer-open');
    if (dom.panelRightDrawer) dom.panelRightDrawer.classList.remove('drawer-open');
    if (dom.mobileDrawerBackdrop) dom.mobileDrawerBackdrop.hidden = true;
    if (dom.btnMobileFiles) {
      dom.btnMobileFiles.classList.remove('active');
      dom.btnMobileFiles.setAttribute('aria-expanded', 'false');
    }
    if (dom.btnMobileInspector) {
      dom.btnMobileInspector.classList.remove('active');
      dom.btnMobileInspector.setAttribute('aria-expanded', 'false');
    }
  }

  function findPrimaryMapItem(catalog) {
    const mapItems = catalog?.categories?.maps?.items || [];
    if (mapItems.length === 0) return null;
    const tscns = mapItems.filter((it) => it.badge_ext === 'tscn');
    if (tscns.length > 0) {
      const preferred = tscns.find((it) => /(^|_)(main|map|world|campus|village|cao_nguyen)/i.test(it.stem));
      return preferred || tscns[0];
    }
    const recipes = mapItems.filter((it) => it.badge_ext === 'gd');
    if (recipes.length > 0) return recipes[0];
    return mapItems.find((it) => it.primary) || mapItems[0];
  }

  function syncWelcomeAndQuickMapUI() {
    const primaryMap = findPrimaryMapItem(state.catalog);
    if (dom.btnQuickMainMap) {
      dom.btnQuickMainMap.hidden = !primaryMap;
      if (primaryMap) {
        dom.btnQuickMainMap.title = `Mở nhanh ${primaryMap.rel_path}`;
      }
    }
    if (dom.stageWelcomeCard) {
      dom.stageWelcomeCard.hidden = Boolean(state.activeRelPath);
      if (!state.activeRelPath && dom.btnWelcomeOpenMap) {
        if (primaryMap) {
          dom.btnWelcomeOpenMap.textContent = `🗺️ Mở ngay Map chính (${primaryMap.name})`;
        } else {
          dom.btnWelcomeOpenMap.textContent = '🗺️ Mở ngay Map chính';
        }
      }
    }
  }

  function syncTunnelPolling() {
    const shouldPoll = state.tunnelModalOpen || state.tunnelStatus === 'starting';
    if (shouldPoll) {
      if (!state.tunnelPollTimer) {
        state.tunnelPollTimer = setInterval(() => {
          if (state.tunnelModalOpen || state.tunnelStatus === 'starting') {
            fetchAndRenderTunnelModal();
          } else {
            syncTunnelPolling();
          }
        }, 1500);
      }
    } else if (state.tunnelPollTimer) {
      clearInterval(state.tunnelPollTimer);
      state.tunnelPollTimer = null;
    }
  }

  function renderTunnelInfo(info) {
    const prevStatus = state.tunnelStatus;
    const pubUrl = typeof info?.public_url === 'string' ? info.public_url : '';
    const rawStatus = typeof info?.tunnel_status === 'string'
      ? info.tunnel_status
      : (pubUrl ? 'ready' : 'idle');
    const lastError = typeof info?.last_error === 'string' ? info.last_error : '';

    state.tunnelStatus = rawStatus;
    state.tunnelPublicUrl = pubUrl;

    const isStarting = rawStatus === 'starting';
    const isReady = Boolean(pubUrl) && (rawStatus === 'ready' || rawStatus === 'external' || !isStarting);
    const isError = rawStatus === 'error' && !pubUrl;

    if (dom.tunnelStatusBadge) {
      dom.tunnelStatusBadge.classList.remove('idle', 'starting', 'ready', 'error');
      if (isStarting) {
        dom.tunnelStatusBadge.classList.add('starting');
        dom.tunnelStatusBadge.textContent = '⏳ Đang kết nối Cloudflare…';
      } else if (isReady) {
        dom.tunnelStatusBadge.classList.add('ready');
        dom.tunnelStatusBadge.textContent = rawStatus === 'external' ? '✅ Sẵn sàng (Runner)' : '✅ Sẵn sàng';
      } else if (isError) {
        dom.tunnelStatusBadge.classList.add('error');
        dom.tunnelStatusBadge.textContent = '⚠️ Lỗi kết nối';
      } else {
        dom.tunnelStatusBadge.classList.add('idle');
        dom.tunnelStatusBadge.textContent = '⚪ Chưa bật';
      }
    }

    if (dom.tunnelPublicInput) {
      if (pubUrl) {
        dom.tunnelPublicInput.value = pubUrl;
      } else if (isStarting) {
        dom.tunnelPublicInput.value = lastError || 'Đang kết nối Cloudflare… chờ cấp link trycloudflare.com';
      } else if (isError) {
        dom.tunnelPublicInput.value = lastError || 'Không thể mở Cloudflare Tunnel.';
      } else {
        dom.tunnelPublicInput.value = 'Chưa bật — Bấm ⚡ Bật nhanh ĐT để tạo link 4G/5G ngay';
      }
    }

    if (dom.btnCopyTunnelUrl) {
      dom.btnCopyTunnelUrl.disabled = !pubUrl;
    }
    if (dom.btnOpenTunnelUrl) {
      dom.btnOpenTunnelUrl.disabled = !pubUrl;
    }

    if (dom.btnQuickStartTunnel) {
      dom.btnQuickStartTunnel.disabled = isStarting;
      dom.btnQuickStartTunnel.classList.toggle('is-starting', isStarting);
      dom.btnQuickStartTunnel.classList.toggle('is-error', isError);
      if (isStarting) {
        dom.btnQuickStartTunnel.textContent = '⏳ Đang kết nối Cloudflare…';
      } else if (isError) {
        dom.btnQuickStartTunnel.textContent = '⚡ Thử bật lại ĐT';
      } else if (pubUrl) {
        dom.btnQuickStartTunnel.textContent = '🔄 Tạo link ĐT mới';
      } else {
        dom.btnQuickStartTunnel.textContent = '⚡ Bật nhanh ĐT';
      }
    }

    if (dom.btnQuickStartTopbar) {
      dom.btnQuickStartTopbar.disabled = isStarting;
      dom.btnQuickStartTopbar.classList.toggle('is-starting', isStarting);
      dom.btnQuickStartTopbar.classList.toggle('is-ready', isReady);
      dom.btnQuickStartTopbar.classList.toggle('is-error', isError);
      if (isStarting) {
        dom.btnQuickStartTopbar.textContent = '⏳ Đang bật ĐT…';
      } else if (isReady) {
        dom.btnQuickStartTopbar.textContent = '⚡ ĐT Sẵn sàng';
      } else {
        dom.btnQuickStartTopbar.textContent = '⚡ Bật ĐT';
      }
    }

    if (dom.tunnelPublicHint) {
      dom.tunnelPublicHint.classList.toggle('is-error', isError);
      if (pubUrl) {
        dom.tunnelPublicHint.innerHTML =
          '✅ <strong>Sẵn sàng!</strong> Mở link HTTPS này trên điện thoại 4G/5G ở bất kỳ đâu để xem trực tiếp Map &amp; Model trên ổ cứng máy tính.';
      } else if (isStarting) {
        dom.tunnelPublicHint.innerHTML = lastError
          ? `⏳ <strong>Đang kết nối Cloudflare…</strong> ${escapeHtml(lastError)}`
          : '⏳ <strong>Đang kết nối Cloudflare…</strong> Đang chờ cấp link <code>https://*.trycloudflare.com</code> (thường mất 3–8 giây).';
      } else if (isError) {
        const is429 = lastError.includes('429') || lastError.toLowerCase().includes('too many requests');
        dom.tunnelPublicHint.innerHTML = is429
          ? `⚠️ <strong>Cloudflare giới hạn tạm thời (429):</strong> ${escapeHtml(lastError)} Bấm <strong>⚡ Thử bật lại ĐT</strong> để thử kết nối lại.`
          : `⚠️ <strong>Lỗi bật đường hầm:</strong> ${escapeHtml(lastError || 'Không xác định.')} Bấm <strong>⚡ Thử bật lại ĐT</strong> để thử lại.`;
      } else {
        dom.tunnelPublicHint.innerHTML =
          '💡 Bấm <strong>⚡ Bật nhanh ĐT</strong> để khởi động Cloudflare Tunnel trực tiếp ngay tại đây, hoặc chạy <code>BAT_NHANH_WEB_DT.bat</code>.';
      }
    }

    if (Array.isArray(info?.lan_urls) && dom.tunnelLanList) {
      const lanUrls = info.lan_urls;
      if (lanUrls.length === 0) {
        dom.tunnelLanList.innerHTML = '<div class="meta-placeholder">Không tìm thấy IP LAN nội bộ (chỉ có localhost 127.0.0.1).</div>';
      } else {
        dom.tunnelLanList.innerHTML = lanUrls.map((u) => `
          <div class="tunnel-url-row">
            <input type="text" class="tunnel-url-input" readonly value="${escapeHtml(u)}" />
            <button type="button" class="tunnel-copy-btn" data-copy-lan="${escapeHtml(u)}">📋 Copy Wi-Fi</button>
          </div>
        `).join('');
        dom.tunnelLanList.querySelectorAll('button[data-copy-lan]').forEach((b) => {
          b.addEventListener('click', () => copyToClipboard(b.dataset.copyLan, 'Link Wi-Fi LAN'));
        });
      }
    }

    if (prevStatus === 'starting' && isReady) {
      showToast('📱 Đường hầm Cloudflare ĐT đã sẵn sàng!');
    } else if (prevStatus === 'starting' && isError) {
      showToast('⚠️ Bật Cloudflare Tunnel thất bại — xem chi tiết trong Link ĐT.');
    }

    syncTunnelPolling();
  }

  async function fetchAndRenderTunnelModal() {
    try {
      const res = await fetch('/api/tunnel', { cache: 'no-store' });
      if (!res.ok) throw new Error(`HTTP ${res.status}`);
      const info = await res.json();
      renderTunnelInfo(info);
    } catch (err) {
      if (dom.tunnelPublicInput) {
        dom.tunnelPublicInput.value = `Lỗi kiểm tra /api/tunnel: ${err.message}`;
      }
    }
  }

  async function startQuickTunnel({ openModal = true, restart = false } = {}) {
    if (openModal && !state.tunnelModalOpen) {
      openTunnelModal();
    }
    if (state.tunnelStatus === 'starting') {
      return;
    }

    // Optimistic starting UI to prevent duplicate clicks
    renderTunnelInfo({
      public_url: '',
      tunnel_status: 'starting',
      last_error: 'Đang khởi chạy cloudflared…',
    });

    try {
      const res = await fetch('/api/tunnel/start', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ restart: Boolean(restart), max_retries: 2 }),
      });
      if (!res.ok) throw new Error(`HTTP ${res.status}`);
      const info = await res.json();
      renderTunnelInfo(info);
    } catch (err) {
      renderTunnelInfo({
        public_url: '',
        tunnel_status: 'error',
        last_error: `Không gọi được /api/tunnel/start: ${err.message}`,
        lan_urls: [],
      });
    }
  }

  function openTunnelModal() {
    state.tunnelModalOpen = true;
    if (dom.tunnelModalBackdrop) dom.tunnelModalBackdrop.hidden = false;
    fetchAndRenderTunnelModal();
    syncTunnelPolling();
  }

  function closeTunnelModal() {
    state.tunnelModalOpen = false;
    if (dom.tunnelModalBackdrop) dom.tunnelModalBackdrop.hidden = true;
    syncTunnelPolling();
  }

  // ==================== GODOT IFRAME POSTMESSAGE BRIDGE ====================
  function postGodotCmd(payloadObj) {
    if (!dom.godotFrame || !dom.godotFrame.contentWindow) return false;
    dom.godotFrame.contentWindow.postMessage(
      { target: 'cao-nguyen-godot', cmd: payloadObj },
      '*'
    );
    return true;
  }

  function updateEngineBadge() {
    if (state.godotReady) {
      dom.engineStatusPill.className = 'status-pill ready';
      dom.engineStatusLabel.textContent = 'Godot WebGL2 Sẵn sàng';
    } else if (state.engineWasmReady) {
      dom.engineStatusPill.className = 'status-pill waiting';
      dom.engineStatusLabel.textContent = 'Đang khởi chạy Godot…';
    } else {
      dom.engineStatusPill.className = 'status-pill waiting';
      dom.engineStatusLabel.textContent = 'Chờ xuất engine.html…';
    }
  }

  function sendEnvToGodot() {
    postGodotCmd({
      op: 'set_env',
      preset: state.envPreset,
      mode: state.envPreset,
      night: state.envPreset === 'night' ? 1.0 : 0.0,
      rain: state.envPreset === 'rain' ? 1.0 : 0.0,
      studio: state.envPreset === 'studio',
      grid: state.grid,
      show_grid: state.grid,
      human_ref: state.humanRef,
      scale_ref: state.humanRef,
      show_human: state.humanRef,
      dof: state.dof,
      fog: state.fog,
      bloom: state.bloom,
      cutaway: state.cutaway,
      active_floor: state.cutaway,
      floor: state.cutaway,
    });
  }

  function sendLayersToGodot() {
    postGodotCmd({
      op: 'set_layers',
      macro: state.layerMacro,
      items: state.layerItems,
      trees: state.layerTrees,
      details: state.layerDetails,
    });
  }

  function sendAnimToGodot() {
    postGodotCmd({
      op: 'set_anim',
      playing: state.anim.playing,
      frame: state.anim.frame,
      frames: state.anim.frames,
      fps: state.anim.fps,
      loop: state.anim.loop,
      flip_x: state.anim.flipX,
      flip_h: state.anim.flipX,
    });
  }

  window.addEventListener('message', (e) => {
    const raw = e.data;
    if (!raw || raw.source !== 'cao-nguyen-godot') return;

    const data = (raw.event && typeof raw.event === 'object')
      ? { ...raw, ...raw.event }
      : raw;
    const evt = (typeof data.event === 'string' && data.event)
      ? data.event
      : (data.type || data.op || '');

    if (evt === 'engine_waiting') {
      state.godotReady = false;
      updateEngineBadge();
      return;
    }

    if (evt === 'ready') {
      state.godotReady = true;
      state.engineWasmReady = true;
      updateEngineBadge();
      sendEnvToGodot();
      sendLayersToGodot();
      if (state.pendingBundle) {
        const queued = state.pendingBundle;
        state.pendingBundle = null;
        postGodotCmd(queued);
        sendAnimToGodot();
      }
      return;
    }

    if (evt === 'loaded') {
      state.godotReady = true;
      updateEngineBadge();
      hidePlayLoading();
      if (!state.isMinimalPlay) {
        applyGodotLoadedInfo(data);
      }
      const loadedPath = String(data.entry || data.path || state.activeRelPath || '');
      const isClassroom = loadedPath.includes('lop_hoc_mau');
      const isMap =
        loadedPath.startsWith('maps/') ||
        loadedPath.startsWith('res://maps/') ||
        data.category === 'maps' ||
        isClassroom ||
        loadedPath.includes('truong_cao_nguyen');

      state.play.inClassroom = isClassroom;
      syncPlayUI();

      if (isMap && state.viewMode === '3d') {
        sendLayersToGodot();
        postGodotCmd({ op: 'set_camera', yaw: 0, pitch: 42, zoom: 16, immediate: true, touch_mode: state.touchMode });
        if (dom.cameraPresetGroup && !state.isMinimalPlay) {
          dom.cameraPresetGroup.querySelectorAll('.cam-chip').forEach((b) => {
            b.classList.toggle('active', b.dataset.cam === 'wide');
          });
        }
        sendEnvToGodot();

        if (state.play.pendingTeleport || state.play.pendingTeleportXyz || state.play.pendingWalkMode !== null) {
          const queuedTp = !isClassroom ? state.play.pendingTeleport : null;
          const queuedTpXyz = !isClassroom ? state.play.pendingTeleportXyz : null;
          const queuedMode = state.play.pendingWalkMode;
          state.play.pendingTeleport = null;
          state.play.pendingTeleportXyz = null;
          state.play.pendingWalkMode = null;
          const flushQueued = () => {
            if (queuedMode !== null) {
              setPlayWalkMode(queuedMode);
            }
            if (queuedTp) {
              sendWalkCmd({ op: 'teleport', preset: queuedTp, target: queuedTp });
            }
            if (queuedTpXyz) {
              sendWalkCmd({ op: 'teleport_xyz', ...queuedTpXyz });
            }
          };
          flushQueued();
          setTimeout(flushQueued, 140);
        }
      }
      return;
    }

    if (evt === 'cleared') {
      resetAabbAndExportsPlaceholder();
      return;
    }

    if (evt === 'anim_tick') {
      state.lastGodotAnimTickAt = performance.now();
      const total = Number(data.frames ?? data.total_frames ?? state.anim.frames);
      const cur = Number(data.frame ?? data.current_frame ?? state.anim.frame);
      if (Number.isFinite(total) && total >= 1) {
        state.anim.frames = Math.max(1, Math.round(total));
      }
      if (Number.isFinite(cur) && cur >= 0) {
        state.anim.frame = Math.min(state.anim.frames - 1, Math.max(0, Math.round(cur)));
      }
      if (typeof data.playing === 'boolean') {
        state.anim.playing = data.playing;
      }
      syncTransportBarUI();
      if (state.viewMode === '2d') {
        renderLoupeCanvas();
      }
      return;
    }

    if (evt === 'error' || evt === 'bundle_error') {
      const errMsg = data.message || data.error || 'Lỗi không xác định trên sân khấu Godot';
      if (String(errMsg).includes("Unknown command op: 'power_save'")) {
        return;
      }
      showToast(`⚠️ Godot: ${errMsg}`, 4200);
    }
  });

  // ==================== CATALOG FETCH & HOT-RELOAD ====================
  async function fetchHealth() {
    try {
      const res = await fetch('/api/health', { cache: 'no-store' });
      if (!res.ok) return;
      const info = await res.json();
      if (info.root) {
        dom.diskRootLabel.textContent = `LIVE: ${info.root}`;
      }
      state.engineWasmReady = Boolean(info.engine_ready);
      updateEngineBadge();
    } catch (_) {
      // Ignore transient network errors
    }
  }

  async function fetchCatalog({ manual = false } = {}) {
    if (state.isPolling && !manual) return;
    state.isPolling = true;
    try {
      const res = await fetch('/api/catalog', { cache: 'no-store' });
      if (!res.ok) throw new Error(`HTTP ${res.status}`);
      const catalog = await res.json();

      if (catalog.root) {
        dom.diskRootLabel.textContent = `LIVE: ${catalog.root}`;
      }
      if (typeof catalog.engine_ready === 'boolean') {
        state.engineWasmReady = catalog.engine_ready;
        updateEngineBadge();
      }

      const prevFingerprint = state.fingerprint;
      const changed = catalog.workspace_fingerprint !== prevFingerprint;
      state.catalog = catalog;
      state.fingerprint = catalog.workspace_fingerprint || '';

      if (!state.isMinimalPlay && (changed || manual)) {
        updateCategoryCounts(catalog);
        renderCatalogTree();
      }
      if (!state.isMinimalPlay) {
        syncWelcomeAndQuickMapUI();
      }

      // Backfill dependency mtimes if activeBundle was fast-loaded before catalog arrived
      if (state.activeBundle && state.activeFileMtimes.size <= 1 && Array.isArray(catalog.items)) {
        const byRel = new Map(catalog.items.map((i) => [i.rel_path, i.mtime]));
        if (byRel.has(state.activeBundle.rel_path)) {
          state.activeFileMtimes.set(state.activeBundle.rel_path, byRel.get(state.activeBundle.rel_path));
        }
        for (const f of state.activeBundle.files || []) {
          if (byRel.has(f.rel_path)) {
            state.activeFileMtimes.set(f.rel_path, byRel.get(f.rel_path));
          }
        }
      }

      // Auto-select & load the first Map in `maps/` when opening for the first time (or as soon as the first map appears!)
      if (!state.activeRelPath && !state.initialAutoLoadDone) {
        const firstMap = findPrimaryMapItem(catalog);
        if (firstMap) {
          state.initialAutoLoadDone = true;
          await loadAssetBundle(firstMap.rel_path);
        }
      }

      // Hot-reload active asset if its file or any dependency on disk has a newer mtime
      if (changed && prevFingerprint !== '' && state.hotReload && state.activeRelPath) {
        const catalogMap = new Map((catalog.items || []).map((it) => [it.rel_path, it]));
        let shouldReloadActive = false;

        for (const [depRel, oldMtime] of state.activeFileMtimes.entries()) {
          const latestItem = catalogMap.get(depRel);
          if (latestItem && latestItem.mtime !== oldMtime) {
            shouldReloadActive = true;
            break;
          }
        }
        if (!shouldReloadActive && catalogMap.has(state.activeRelPath)) {
          const curEntry = catalogMap.get(state.activeRelPath);
          const prevMtime = state.activeFileMtimes.get(state.activeRelPath);
          if (prevMtime !== undefined && curEntry.mtime !== prevMtime) {
            shouldReloadActive = true;
          }
        }

        if (shouldReloadActive) {
          await loadAssetBundle(state.activeRelPath, { isHotReload: true });
        }
      }

      if (manual) {
        showToast(`🔄 Đã quét ổ đĩa trực tiếp (${catalog.total_files} file)`);
        if (state.activeRelPath) {
          await loadAssetBundle(state.activeRelPath, { isHotReload: true });
        }
      }
    } catch (err) {
      if (manual) {
        showToast(`⚠️ Không kết nối được máy chủ: ${err.message}`);
      }
    } finally {
      state.isPolling = false;
    }
  }

  function updateCategoryCounts(catalog) {
    const total = catalog.total_files || 0;
    dom.totalFilesChip.textContent = `${total} file`;
    if (dom.mobileFilesCount) dom.mobileFilesCount.textContent = String(total);
    const cntAll = document.getElementById('cnt-all');
    if (cntAll) cntAll.textContent = String(total);

    for (const catId of CATEGORY_ORDER) {
      const el = document.getElementById(`cnt-${catId}`);
      const count = catalog.categories?.[catId]?.count ?? 0;
      if (el) el.textContent = String(count);
    }
  }

  function itemMatchesSearch(item, q) {
    if (!q) return true;
    const hay = `${item.name} ${item.rel_path} ${item.subfolder} ${item.badge_ext} ${item.category}`.toLowerCase();
    return hay.includes(q);
  }

  function extBadgeClass(badgeExt) {
    if (badgeExt === 'tscn') return 'ext-tscn';
    if (badgeExt === 'png' || badgeExt === 'webp' || badgeExt === 'jpg') return 'ext-png';
    if (badgeExt === 'gd') return 'ext-gd';
    if (badgeExt === 'gdshader' || badgeExt === 'gdshaderinc') return 'ext-gdshader';
    if (badgeExt === 'anim.json') return 'ext-anim';
    return '';
  }

  function fileIconForExt(badgeExt) {
    switch (badgeExt) {
      case 'tscn': return '🧊';
      case 'png':
      case 'webp':
      case 'jpg':
      case 'jpeg': return '🖼️';
      case 'anim.json': return '🎞️';
      case 'gdshader':
      case 'gdshaderinc': return '✨';
      case 'gd': return '📜';
      case 'res':
      case 'tres': return '📦';
      default: return '📄';
    }
  }

  function renderTreeNode(folderNode, catId, q) {
    let html = '';

    // Subfolders first
    for (const sub of folderNode.folders || []) {
      const folderKey = `${catId}/${sub.path}`;
      const subContent = renderTreeNode(sub, catId, q);
      if (!subContent) continue;
      const isCollapsed = !q && state.collapsedFolders.has(folderKey);
      html += `
        <div class="tree-folder ${isCollapsed ? 'collapsed' : ''}" data-folder-key="${escapeHtml(folderKey)}">
          <button type="button" class="tree-folder-header" data-toggle-folder="${escapeHtml(folderKey)}">
            <span class="cat-caret">▾</span>
            <span>📁</span>
            <span>${escapeHtml(sub.name)}</span>
          </button>
          <div class="tree-folder-children">
            ${subContent}
          </div>
        </div>
      `;
    }

    // Files inside this folder
    for (const file of folderNode.files || []) {
      if (!itemMatchesSearch(file, q)) continue;
      const isSelected = state.activeRelPath === file.rel_path;
      const isCompanion = file.primary === false;
      const bExt = file.badge_ext || file.ext || 'file';
      const icon = isCompanion ? '↳' : fileIconForExt(bExt);
      const framesHint = file.frames_hint && file.frames_hint > 1
        ? `<span class="ext-badge ext-anim">${file.frames_hint}F</span>`
        : '';

      html += `
        <button
          type="button"
          class="tree-file-row ${isSelected ? 'selected' : ''} ${isCompanion ? 'secondary-companion' : ''}"
          data-load-path="${escapeHtml(file.rel_path)}"
          title="${escapeHtml(file.disk_abs_path)} (${formatBytesShort(file.size_bytes)})"
        >
          <span class="file-row-main">
            <span>${icon}</span>
            <span class="file-name-text">${escapeHtml(file.name)}</span>
          </span>
          <span class="file-badges">
            ${framesHint}
            <span class="ext-badge ${extBadgeClass(bExt)}">${escapeHtml(bExt)}</span>
          </span>
        </button>
      `;
    }

    return html;
  }

  function renderCatalogTree() {
    const catalog = state.catalog;
    if (!catalog) return;

    const q = state.searchQuery.trim().toLowerCase();
    const total = catalog.total_files || 0;
    let outHtml = '';

    // Clean, welcoming LIVE onboarding banner when all 6 directories are empty
    if (total === 0 && !q) {
      const rootStr = escapeHtml(catalog.root || 'd:\\cao nguyen');
      outHtml += `
        <div class="empty-workspace-card">
          <div class="empty-live-header">
            <span class="pulse-dot"></span>
            <span>KẾT NỐI Ổ ĐĨA TRỰC TIẾP · LIVE</span>
          </div>
          <p>
            Đang giám sát nóng 6 thư mục gốc tại <code>${rootStr}</code>.
            Chưa có tài nguyên nào trên đĩa — ngay khi file đầu tiên xuất hiện, danh sách sẽ tự động hiển thị mà <strong>không cần đóng gói .pck</strong>.
          </p>
          <div class="empty-folder-list">
            ${CATEGORY_ORDER.map((cid) => `
              <div class="empty-folder-item">
                <span>${CATEGORY_META[cid].icon} ${cid}/</span>
                <span>LIVE</span>
              </div>
            `).join('')}
          </div>
        </div>
      `;
    }

    const catsToShow = state.activeCategory === 'all'
      ? CATEGORY_ORDER
      : [state.activeCategory];

    for (const catId of catsToShow) {
      const catData = catalog.categories?.[catId];
      if (!catData) continue;
      const meta = CATEGORY_META[catId] || { icon: '📁', label: catId, vi: '' };
      const treeHtml = renderTreeNode(catData.tree || { folders: [], files: [] }, catId, q);

      if (q && !treeHtml) continue;

      const isCollapsed = !q && state.collapsedCategories.has(catId);
      outHtml += `
        <div class="cat-section ${isCollapsed ? 'collapsed' : ''}" data-cat-sec="${catId}">
          <button type="button" class="cat-section-header" data-toggle-cat="${catId}">
            <span class="cat-sec-left">
              <span class="cat-caret">▾</span>
              <span>${meta.icon}</span>
              <span>${escapeHtml(meta.label)}</span>
              <small style="color:var(--text-muted);font-weight:400;">· ${escapeHtml(meta.vi)}</small>
            </span>
            <span class="count-chip">${catData.count}</span>
          </button>
          <div class="cat-section-body">
            ${treeHtml || `<div class="cat-empty-hint">Thư mục <code>${catId}/</code> đang trống trên đĩa</div>`}
          </div>
        </div>
      `;
    }

    if (!outHtml && q) {
      outHtml = `<div class="cat-empty-hint" style="padding:14px;text-align:center;">Không tìm thấy file khớp với "${escapeHtml(state.searchQuery)}"</div>`;
    }

    dom.catalogTreeContainer.innerHTML = outHtml;
  }

  // ==================== ASSET BUNDLE LOADING ====================
  async function loadAssetBundle(relPath, { isHotReload = false } = {}) {
    try {
      const res = await fetch(`/api/bundle?path=${encodeURIComponent(relPath)}`, {
        cache: 'no-store',
      });
      if (!res.ok) {
        const errData = await res.json().catch(() => ({}));
        throw new Error(errData.error || `HTTP ${res.status}`);
      }
      const bundle = await res.json();

      state.activeRelPath = bundle.rel_path;
      state.activeBundle = bundle;
      state.play.inClassroom = bundle.rel_path.includes('lop_hoc_mau');
      syncPlayUI();

      // Record disk mtimes from current catalog for accurate hot-reload detection
      state.activeFileMtimes.clear();
      state.activeFileMtimes.set(bundle.rel_path, bundle.mtime);
      if (state.catalog?.items) {
        const byRel = new Map(state.catalog.items.map((i) => [i.rel_path, i.mtime]));
        for (const f of bundle.files || []) {
          if (byRel.has(f.rel_path)) {
            state.activeFileMtimes.set(f.rel_path, byRel.get(f.rel_path));
          }
        }
      }

      // Dispatch `load_bundle` to Godot WebGL2 Stage immediately (or queue until `ready`)
      if (state.godotReady) {
        postGodotCmd(bundle);
        sendAnimToGodot();
      } else {
        state.pendingBundle = bundle;
      }

      if (!state.isMinimalPlay) {
        // Highlight selected row in left tree
        document.querySelectorAll('.tree-file-row').forEach((btn) => {
          btn.classList.toggle('selected', btn.dataset.loadPath === bundle.rel_path);
        });

        // Update top header active breadcrumb
        dom.activeResBadge.textContent = bundle.entry;
        dom.btnCopyRes.hidden = false;
        syncWelcomeAndQuickMapUI();

        // Initialize animation metadata from bundle
        const am = bundle.anim_meta || {};
        const frames = Math.max(1, Number(am.frames) || 1);
        const fps = Math.min(30, Math.max(1, Math.round(Number(am.fps) || 8)));
        state.anim.frames = frames;
        state.anim.hframes = Math.max(1, Number(am.hframes) || frames);
        state.anim.vframes = Math.max(1, Number(am.vframes) || 1);
        state.anim.fps = fps;
        state.anim.loop = am.loop !== false;
        if (!isHotReload || state.anim.frame >= frames) {
          state.anim.frame = 0;
        }
        state.anim.playing = frames > 1;
        syncTransportBarUI();

        // Update Right Panel (Disk Info + Reset AABB/@export until Godot 'loaded' arrives + Deps)
        renderDiskMetadata(bundle);
        if (!isHotReload) {
          resetAabbAndExportsPlaceholder();
        }
        renderBundleDependencies(bundle);

        // Prepare 2D Pixel Loupe & Source Code Viewer from live bundle
        setupLoupeFromBundle(bundle);
        await setupCodeViewerFromBundle(bundle);
      }

      if (isHotReload) {
        showToast(`⚡ Đã nạp nóng bản mới từ đĩa: ${bundle.rel_path}`);
      }
    } catch (err) {
      hidePlayLoading();
      showToast(`⚠️ Lỗi đọc file từ đĩa: ${err.message}`, 3600);
    }
  }

  // ==================== RIGHT COLUMN RENDERERS ====================
  function renderDiskMetadata(bundle) {
    const ext = (bundle.rel_path.toLowerCase().endsWith('.anim.json'))
      ? 'anim.json'
      : (bundle.rel_path.split('.').pop() || '').toLowerCase();
    dom.metaExtTag.textContent = ext.toUpperCase();

    const am = bundle.anim_meta || {};
    const imgSizeLine = (am.width_px && am.height_px)
      ? `
        <div class="meta-kv">
          <span class="meta-k">Kích thước ảnh Pixel (32px = 1u)</span>
          <div class="meta-v">${am.width_px} × ${am.height_px} px · (${(am.width_px / 32).toFixed(2)} × ${(am.height_px / 32).toFixed(2)} u)</div>
        </div>
      `
      : '';

    dom.diskMetaBody.innerHTML = `
      <div class="meta-kv-list">
        <div class="meta-kv">
          <span class="meta-k">
            <span>Đường dẫn tuyệt đối trên ổ cứng</span>
            <button type="button" class="icon-btn" id="btn-copy-disk-path" title="Sao chép đường dẫn máy tính">📋 Copy</button>
          </span>
          <div class="meta-v">${escapeHtml(bundle.disk_abs_path)}</div>
        </div>
        <div class="meta-kv">
          <span class="meta-k">Đường dẫn Engine (Zero-Repack)</span>
          <div class="meta-v">${escapeHtml(bundle.entry)}</div>
        </div>
        <div class="meta-grid-2">
          <div class="meta-kv">
            <span class="meta-k">Dung lượng gốc</span>
            <div class="meta-v">${escapeHtml(formatBytes(bundle.size_bytes))}</div>
          </div>
          <div class="meta-kv">
            <span class="meta-k">Phân mục</span>
            <div class="meta-v">${escapeHtml(bundle.category)}</div>
          </div>
        </div>
        <div class="meta-kv">
          <span class="meta-k">Sửa đổi trên đĩa</span>
          <div class="meta-v">${escapeHtml(formatMtime(bundle.mtime))}</div>
        </div>
        ${imgSizeLine}
      </div>
    `;

    const copyBtn = document.getElementById('btn-copy-disk-path');
    if (copyBtn) {
      copyBtn.addEventListener('click', () => copyToClipboard(bundle.disk_abs_path, 'Đường dẫn đĩa'));
    }
  }

  function resetAabbAndExportsPlaceholder() {
    dom.aabbWU.textContent = '— u';
    dom.aabbWPx.textContent = '— px';
    dom.aabbHU.textContent = '— u';
    dom.aabbHPx.textContent = '— px';
    dom.aabbDU.textContent = '— u';
    dom.aabbDPx.textContent = '— px';

    dom.exportsCountChip.textContent = '0';
    if (dom.mobileExportsCount) dom.mobileExportsCount.textContent = '0';
    dom.exportsControlsBody.innerHTML = `
      <div class="meta-placeholder">
        ${state.godotReady
          ? 'Đang đợi phản hồi <code>loaded</code> từ sân khấu 3D…'
          : 'Sân khấu 3D đang khởi tạo — biến <code>@export</code> sẽ hiển thị ngay khi Godot sẵn sàng.'}
      </div>
    `;
  }

  function extractAabbDimensions(data) {
    const raw = data.aabb || data.bounds || data.bbox || data.size;
    if (!raw) return null;
    if (Array.isArray(raw) && raw.length >= 3) {
      return [Number(raw[0]) || 0, Number(raw[1]) || 0, Number(raw[2]) || 0];
    }
    if (Array.isArray(raw.size) && raw.size.length >= 3) {
      return [Number(raw.size[0]) || 0, Number(raw.size[1]) || 0, Number(raw.size[2]) || 0];
    }
    if (raw.size && typeof raw.size === 'object') {
      return [Number(raw.size.x ?? raw.size.w) || 0, Number(raw.size.y ?? raw.size.h) || 0, Number(raw.size.z ?? raw.size.d) || 0];
    }
    if ('w' in raw || 'width' in raw || 'x' in raw) {
      return [
        Number(raw.w ?? raw.width ?? raw.x) || 0,
        Number(raw.h ?? raw.height ?? raw.y) || 0,
        Number(raw.d ?? raw.depth ?? raw.z) || 0,
      ];
    }
    return null;
  }

  function normalizeExportType(exp) {
    const t = exp.type;
    if (typeof t === 'string') {
      const lower = t.toLowerCase();
      if (lower.includes('bool')) return 'bool';
      if (lower === 'int' || lower === 'integer') return 'int';
      if (lower === 'float' || lower === 'real' || lower === 'number') return 'float';
      if (lower.includes('color')) return 'color';
      return 'string';
    }
    // Godot Variant.Type numeric constants fallback: 1=BOOL, 2=INT, 3=FLOAT, 4=STRING, 20=COLOR
    if (t === 1) return 'bool';
    if (t === 2) return 'int';
    if (t === 3) return 'float';
    if (t === 20) return 'color';
    if (typeof exp.value === 'boolean') return 'bool';
    if (typeof exp.value === 'number') return Number.isInteger(exp.value) ? 'int' : 'float';
    return 'string';
  }

  function colorValueToHex(val) {
    if (typeof val === 'string') {
      if (val.startsWith('#') && (val.length === 7 || val.length === 9)) {
        return val.slice(0, 7);
      }
      if (/^[0-9a-fA-F]{6,8}$/.test(val)) {
        return `#${val.slice(0, 6)}`;
      }
    }
    if (Array.isArray(val) && val.length >= 3) {
      const toHex = (c) => Math.max(0, Math.min(255, Math.round(Number(c) * 255))).toString(16).padStart(2, '0');
      return `#${toHex(val[0])}${toHex(val[1])}${toHex(val[2])}`;
    }
    if (val && typeof val === 'object' && 'r' in val) {
      const toHex = (c) => Math.max(0, Math.min(255, Math.round(Number(c) * 255))).toString(16).padStart(2, '0');
      return `#${toHex(val.r)}${toHex(val.g)}${toHex(val.b)}`;
    }
    return '#ffffff';
  }

  function applyGodotLoadedInfo(data) {
    // 1. Update 3D AABB & texels
    const dims = extractAabbDimensions(data);
    if (dims) {
      const [w, h, d] = dims;
      dom.aabbWU.textContent = `${w.toFixed(2)} u`;
      dom.aabbWPx.textContent = `${Math.round(w * 32)} px`;
      dom.aabbHU.textContent = `${h.toFixed(2)} u`;
      dom.aabbHPx.textContent = `${Math.round(h * 32)} px`;
      dom.aabbDU.textContent = `${d.toFixed(2)} u`;
      dom.aabbDPx.textContent = `${Math.round(d * 32)} px`;
    }

    // 2. Sync animation metadata & camera cutaway if Godot Stage reported them
    if (data.camera && typeof data.camera.cutaway_floor === 'number') {
      state.cutaway = Math.round(data.camera.cutaway_floor);
      document.querySelectorAll('.cut-chip').forEach((b) => {
        b.classList.toggle('active', parseInt(b.dataset.floor, 10) === state.cutaway);
      });
    }

    const stageAnim = data.anim || data.anim_meta;
    if (stageAnim && typeof stageAnim === 'object') {
      if (Number(stageAnim.frames) >= 1) {
        state.anim.frames = Math.round(Number(stageAnim.frames));
      }
      if (Number.isFinite(Number(stageAnim.frame)) && Number(stageAnim.frame) >= 0) {
        state.anim.frame = Math.min(state.anim.frames - 1, Math.max(0, Math.round(Number(stageAnim.frame))));
      }
      if (Number(stageAnim.fps) > 0) {
        state.anim.fps = Math.min(30, Math.max(1, Math.round(Number(stageAnim.fps))));
      }
      if (typeof stageAnim.playing === 'boolean') {
        state.anim.playing = stageAnim.playing;
      }
      if (typeof stageAnim.loop === 'boolean') {
        state.anim.loop = stageAnim.loop;
      }
      if (typeof stageAnim.flip_x === 'boolean') {
        state.anim.flipX = stageAnim.flip_x;
      }
      syncTransportBarUI();
    }

    // 3. Render interactive `@export` controls
    const exportsList = Array.isArray(data.exports)
      ? data.exports
      : (Array.isArray(data.properties) ? data.properties : []);

    dom.exportsCountChip.textContent = String(exportsList.length);
    if (dom.mobileExportsCount) dom.mobileExportsCount.textContent = String(exportsList.length);
    if (exportsList.length === 0) {
      dom.exportsControlsBody.innerHTML = `
        <div class="meta-placeholder">Tài nguyên này không khai báo biến <code>@export</code> tùy chỉnh.</div>
      `;
      return;
    }

    const container = document.createElement('div');
    container.className = 'export-list';

    for (const exp of exportsList) {
      const propName = exp.name || exp.key;
      if (!propName) continue;
      const kind = normalizeExportType(exp);

      const row = document.createElement('div');
      row.className = 'export-row';

      const headerLine = document.createElement('div');
      headerLine.className = 'export-label-line';
      headerLine.innerHTML = `
        <span class="export-prop-name">${escapeHtml(propName)}</span>
        <span class="export-type-badge">${escapeHtml(kind)}</span>
      `;
      row.appendChild(headerLine);

      const inputLine = document.createElement('div');
      inputLine.className = 'export-input-line';

      const emitExport = (val) => {
        postGodotCmd({
          op: 'set_export',
          name: propName,
          property: propName,
          key: propName,
          value: val,
        });
      };

      if (kind === 'bool') {
        const lbl = document.createElement('label');
        lbl.className = 'toggle-pill';
        const chk = document.createElement('input');
        chk.type = 'checkbox';
        chk.checked = Boolean(exp.value);
        const track = document.createElement('span');
        track.className = 'toggle-track';
        const txt = document.createElement('span');
        txt.className = 'toggle-text';
        txt.textContent = chk.checked ? 'Bật (true)' : 'Tắt (false)';
        chk.addEventListener('change', () => {
          txt.textContent = chk.checked ? 'Bật (true)' : 'Tắt (false)';
          emitExport(chk.checked);
        });
        lbl.append(chk, track, txt);
        inputLine.appendChild(lbl);
      } else if (kind === 'int' || kind === 'float') {
        const isInt = kind === 'int';
        const curVal = Number(exp.value) || 0;
        const minVal = exp.min !== undefined ? Number(exp.min) : (isInt ? 0 : (curVal < 0 ? Math.floor(curVal * 2) : 0));
        const maxVal = exp.max !== undefined ? Number(exp.max) : Math.max(isInt ? 12 : 10, Math.ceil(Math.abs(curVal) * 3) || 10);
        const stepVal = exp.step !== undefined ? Number(exp.step) : (isInt ? 1 : 0.05);

        const range = document.createElement('input');
        range.type = 'range';
        range.min = String(minVal);
        range.max = String(maxVal);
        range.step = String(stepVal);
        range.value = String(curVal);

        const num = document.createElement('input');
        num.type = 'number';
        num.className = 'export-num-input';
        num.step = String(stepVal);
        num.value = String(curVal);

        range.addEventListener('input', () => {
          const v = isInt ? parseInt(range.value, 10) : parseFloat(range.value);
          num.value = String(v);
          emitExport(v);
        });
        num.addEventListener('change', () => {
          const v = isInt ? parseInt(num.value, 10) : parseFloat(num.value);
          if (!Number.isNaN(v)) {
            range.value = String(v);
            emitExport(v);
          }
        });

        inputLine.append(range, num);
      } else if (kind === 'color') {
        const hex = colorValueToHex(exp.value);
        const picker = document.createElement('input');
        picker.type = 'color';
        picker.className = 'export-color-input';
        picker.value = hex;

        const txt = document.createElement('input');
        txt.type = 'text';
        txt.className = 'export-text-input';
        txt.value = hex;

        picker.addEventListener('input', () => {
          txt.value = picker.value;
          emitExport(picker.value);
        });
        txt.addEventListener('change', () => {
          if (/^#[0-9a-fA-F]{6}$/.test(txt.value.trim())) {
            picker.value = txt.value.trim();
            emitExport(picker.value);
          }
        });
        inputLine.append(picker, txt);
      } else {
        // String or enum options
        const options = Array.isArray(exp.options)
          ? exp.options
          : (typeof exp.hint_string === 'string' && exp.hint_string.includes(',')
              ? exp.hint_string.split(',').map((s) => s.trim()).filter(Boolean)
              : null);

        if (options && options.length > 0) {
          const sel = document.createElement('select');
          sel.className = 'compact-select';
          sel.style.width = '100%';
          for (const opt of options) {
            const o = document.createElement('option');
            o.value = opt;
            o.textContent = opt;
            if (String(exp.value) === opt) o.selected = true;
            sel.appendChild(o);
          }
          sel.addEventListener('change', () => emitExport(sel.value));
          inputLine.appendChild(sel);
        } else {
          const txt = document.createElement('input');
          txt.type = 'text';
          txt.className = 'export-text-input';
          txt.value = exp.value !== undefined && exp.value !== null ? String(exp.value) : '';
          txt.addEventListener('change', () => emitExport(txt.value));
          inputLine.appendChild(txt);
        }
      }

      row.appendChild(inputLine);
      container.appendChild(row);
    }

    dom.exportsControlsBody.innerHTML = '';
    dom.exportsControlsBody.appendChild(container);
  }

  function renderBundleDependencies(bundle) {
    const files = bundle.files || [];
    const coreRefs = bundle.core_refs || [];
    dom.depsCountChip.textContent = `${files.length} file`;

    let html = '<div class="deps-list">';
    files.forEach((f, idx) => {
      const isEntry = f.res_path === bundle.entry;
      html += `
        <button
          type="button"
          class="dep-item ${isEntry ? 'is-entry' : ''}"
          data-dep-rel="${escapeHtml(f.rel_path)}"
          data-dep-ext="${escapeHtml(f.ext)}"
          title="Click để soi nhanh file phụ thuộc này (${escapeHtml(f.res_path)})"
        >
          <span class="dep-path">#${idx + 1} · ${escapeHtml(f.rel_path)}</span>
          <span class="dep-meta">${escapeHtml(f.kind)} · ${formatBytesShort(f.size_bytes)}</span>
        </button>
      `;
    });

    for (const cref of coreRefs) {
      html += `
        <div class="dep-item" style="cursor:default;opacity:0.68;" title="Lõi framework có sẵn trong nhân WebGL2">
          <span class="dep-path">⚙ ${escapeHtml(cref)}</span>
          <span class="dep-meta">hd2d core</span>
        </div>
      `;
    }
    html += '</div>';
    dom.depsListBody.innerHTML = html;

    dom.depsListBody.querySelectorAll('button[data-dep-rel]').forEach((btn) => {
      btn.addEventListener('click', async () => {
        const depRel = btn.dataset.depRel;
        const depExt = (btn.dataset.depExt || '').toLowerCase();
        if (IMAGE_EXTS.has(depExt)) {
          await loadLoupeImage(depRel);
          setViewMode('2d');
        } else if (TEXT_EXTS.has(depExt)) {
          await loadRawCodeFile(depRel);
          setViewMode('code');
        }
      });
    });
  }

  // ==================== 2D PIXEL / SPRITE SHEET LOUPE ====================
  function setupLoupeFromBundle(bundle) {
    const imgFiles = (bundle.files || []).filter((f) => IMAGE_EXTS.has((f.ext || '').toLowerCase()));
    const preferredRel = bundle.anim_meta?.sprite_rel_path || (imgFiles[0]?.rel_path ?? null);

    if (imgFiles.length === 0) {
      state.loupeImageRel = null;
      state.loupeImageObj = null;
      dom.loupeImagePickerWrap.hidden = true;
      dom.loupeEmpty.hidden = false;
      dom.loupeStageInner.hidden = true;
      dom.loupeDimsReadout.textContent = 'Không có texture ảnh trong gói này';
      return;
    }

    if (imgFiles.length > 1) {
      dom.loupeImagePickerWrap.hidden = false;
      dom.loupeImageSelect.innerHTML = imgFiles
        .map((f) => `<option value="${escapeHtml(f.rel_path)}" ${f.rel_path === preferredRel ? 'selected' : ''}>${escapeHtml(f.rel_path)}</option>`)
        .join('');
    } else {
      dom.loupeImagePickerWrap.hidden = true;
    }

    loadLoupeImage(preferredRel || imgFiles[0].rel_path);
  }

  function loadLoupeImage(relPath) {
    return new Promise((resolve) => {
      state.loupeImageRel = relPath;
      if (dom.loupeImageSelect) {
        dom.loupeImageSelect.value = relPath;
      }
      const img = new Image();
      img.decoding = 'sync';
      img.onload = () => {
        state.loupeImageObj = img;
        dom.loupeEmpty.hidden = true;
        dom.loupeStageInner.hidden = false;
        renderLoupeCanvas();
        resolve(true);
      };
      img.onerror = () => {
        state.loupeImageObj = null;
        dom.loupeEmpty.hidden = false;
        dom.loupeStageInner.hidden = true;
        dom.loupeDimsReadout.textContent = `Không tải được ${relPath}`;
        resolve(false);
      };
      img.src = `/api/raw?path=${encodeURIComponent(relPath)}&t=${Date.now()}`;
    });
  }

  function renderLoupeCanvas() {
    const img = state.loupeImageObj;
    const canvas = dom.loupeCanvas;
    if (!img || !canvas) return;

    const ctx = canvas.getContext('2d');
    const zoom = state.loupeZoom;
    const totalFrames = Math.max(1, state.anim.frames);
    const vframes = Math.max(1, state.anim.vframes || 1);
    const hframes = Math.max(1, Math.ceil(totalFrames / vframes));
    const frameW = Math.max(1, Math.floor(img.naturalWidth / hframes));
    const frameH = Math.max(1, Math.floor(img.naturalHeight / vframes));
    const curFrame = Math.min(totalFrames - 1, Math.max(0, state.anim.frame));
    const col = curFrame % hframes;
    const row = Math.floor(curFrame / hframes);

    const drawW = state.loupeMode === 'frame' ? frameW : img.naturalWidth;
    const drawH = state.loupeMode === 'frame' ? frameH : img.naturalHeight;

    canvas.width = drawW * zoom;
    canvas.height = drawH * zoom;
    ctx.imageSmoothingEnabled = false;
    ctx.clearRect(0, 0, canvas.width, canvas.height);

    ctx.save();
    if (state.anim.flipX) {
      ctx.translate(canvas.width, 0);
      ctx.scale(-1, 1);
    }

    if (state.loupeMode === 'frame') {
      ctx.drawImage(
        img,
        col * frameW,
        row * frameH,
        frameW,
        frameH,
        0,
        0,
        canvas.width,
        canvas.height
      );
    } else {
      ctx.drawImage(img, 0, 0, canvas.width, canvas.height);
    }
    ctx.restore();

    // Optional 1px texel grid when zoomed in >= 4x
    if (state.loupeGrid1 && zoom >= 4) {
      ctx.strokeStyle = 'rgba(255, 255, 255, 0.12)';
      ctx.lineWidth = 1;
      ctx.beginPath();
      for (let x = zoom; x < canvas.width; x += zoom) {
        ctx.moveTo(x + 0.5, 0);
        ctx.lineTo(x + 0.5, canvas.height);
      }
      for (let y = zoom; y < canvas.height; y += zoom) {
        ctx.moveTo(0, y + 0.5);
        ctx.lineTo(canvas.width, y + 0.5);
      }
      ctx.stroke();
    }

    // 32x32 px = 1 HD-2D unit grid overlay
    if (state.loupeGrid32) {
      const step32 = 32 * zoom;
      ctx.strokeStyle = 'rgba(56, 189, 248, 0.45)';
      ctx.lineWidth = 1;
      ctx.beginPath();
      for (let x = step32; x < canvas.width; x += step32) {
        ctx.moveTo(x + 0.5, 0);
        ctx.lineTo(x + 0.5, canvas.height);
      }
      for (let y = step32; y < canvas.height; y += step32) {
        ctx.moveTo(0, y + 0.5);
        ctx.lineTo(canvas.width, y + 0.5);
      }
      ctx.stroke();
    }

    // Active frame highlight box in full Sprite Sheet view
    if (state.loupeMode === 'sheet' && totalFrames > 1) {
      ctx.save();
      ctx.strokeStyle = 'rgba(251, 191, 36, 0.45)';
      ctx.setLineDash([4, 4]);
      for (let c = 1; c < hframes; c += 1) {
        const fx = c * frameW * zoom + 0.5;
        ctx.beginPath();
        ctx.moveTo(fx, 0);
        ctx.lineTo(fx, canvas.height);
        ctx.stroke();
      }
      for (let r = 1; r < vframes; r += 1) {
        const fy = r * frameH * zoom + 0.5;
        ctx.beginPath();
        ctx.moveTo(0, fy);
        ctx.lineTo(canvas.width, fy);
        ctx.stroke();
      }
      ctx.setLineDash([]);
      ctx.strokeStyle = '#fbbf24';
      ctx.lineWidth = 2;
      const hx = (state.anim.flipX ? (hframes - 1 - col) : col) * frameW * zoom;
      const hy = row * frameH * zoom;
      ctx.strokeRect(hx + 1, hy + 1, frameW * zoom - 2, frameH * zoom - 2);
      ctx.restore();
    }

    const unitsStr = `${(drawW / 32).toFixed(2)}×${(drawH / 32).toFixed(2)}u`;
    dom.loupeDimsReadout.textContent = totalFrames > 1
      ? `${img.naturalWidth}×${img.naturalHeight}px · Frame ${frameW}×${frameH}px (${unitsStr}) · Zoom ${zoom}×`
      : `${img.naturalWidth}×${img.naturalHeight}px (${unitsStr}) · Zoom ${zoom}×`;
  }

  // ==================== RAW SOURCE CODE VIEWER ====================
  async function setupCodeViewerFromBundle(bundle) {
    const textFiles = (bundle.files || []).filter((f) => f.kind === 'text');

    // Also include paired companion `.gd` / `.tscn` from catalog if present in same folder
    const catalogItem = state.catalog?.items?.find((it) => it.rel_path === bundle.rel_path);
    const extraRels = [];
    if (catalogItem?.companions) {
      for (const comp of catalogItem.companions) {
        const cExt = (comp.rel_path.split('.').pop() || '').toLowerCase();
        if (TEXT_EXTS.has(cExt) && !textFiles.some((tf) => tf.rel_path === comp.rel_path)) {
          extraRels.push(comp.rel_path);
        }
      }
    }

    const allCodeRels = [
      ...textFiles.map((f) => f.rel_path),
      ...extraRels,
    ];

    if (allCodeRels.length === 0) {
      state.codeFileRel = null;
      state.codeRawText = '';
      dom.codeFileSelect.innerHTML = '<option value="">(File nhị phân — không có mã nguồn văn bản)</option>';
      dom.codeMetaBadge.textContent = 'Binary';
      dom.codeEmpty.hidden = false;
      dom.codeTableWrap.hidden = true;
      return;
    }

    // Prefer entry if entry is text, else first companion/script
    const preferredCode = allCodeRels.includes(bundle.rel_path)
      ? bundle.rel_path
      : allCodeRels[allCodeRels.length - 1];

    dom.codeFileSelect.innerHTML = allCodeRels
      .map((r) => `<option value="${escapeHtml(r)}" ${r === preferredCode ? 'selected' : ''}>${escapeHtml(r)}</option>`)
      .join('');

    await loadRawCodeFile(preferredCode);
  }

  async function loadRawCodeFile(relPath) {
    if (!relPath) return;
    try {
      const res = await fetch(`/api/raw?path=${encodeURIComponent(relPath)}&t=${Date.now()}`, {
        cache: 'no-store',
      });
      if (!res.ok) throw new Error(`HTTP ${res.status}`);
      const txt = await res.text();
      state.codeFileRel = relPath;
      state.codeRawText = txt;
      if (dom.codeFileSelect && [...dom.codeFileSelect.options].some((o) => o.value === relPath)) {
        dom.codeFileSelect.value = relPath;
      }

      const lines = txt.split('\n');
      dom.codeLines.textContent = lines.map((_, idx) => idx + 1).join('\n');
      dom.codeContent.textContent = txt;
      dom.codeMetaBadge.textContent = `${lines.length} dòng · ${formatBytesShort(new Blob([txt]).size)}`;
      dom.codeEmpty.hidden = true;
      dom.codeTableWrap.hidden = false;
    } catch (err) {
      showToast(`⚠️ Không đọc được mã nguồn ${relPath}: ${err.message}`);
    }
  }

  // ==================== VIEW MODE SWITCHER ====================
  function setViewMode(mode) {
    state.viewMode = mode;
    dom.tabView3d.classList.toggle('active', mode === '3d');
    if (dom.tabViewBlueprint) dom.tabViewBlueprint.classList.toggle('active', mode === 'blueprint');
    dom.tabView2d.classList.toggle('active', mode === '2d');
    dom.tabViewCode.classList.toggle('active', mode === 'code');

    dom.stage3dPane.classList.toggle('active', mode === '3d');
    if (dom.stageBlueprintPane) dom.stageBlueprintPane.classList.toggle('active', mode === 'blueprint');
    dom.stage2dPane.classList.toggle('active', mode === '2d');
    dom.stageCodePane.classList.toggle('active', mode === 'code');

    const isBlueprint = mode === 'blueprint';
    if (dom.toolbar3dControls) dom.toolbar3dControls.hidden = isBlueprint;
    if (dom.envPresetGroup) dom.envPresetGroup.hidden = isBlueprint;
    if (dom.animTransportBar) dom.animTransportBar.hidden = isBlueprint;

    if (mode === '2d') {
      renderLoupeCanvas();
    }
    if (window.CaoNguyenBlueprintEditor && typeof window.CaoNguyenBlueprintEditor.setActive === 'function') {
      window.CaoNguyenBlueprintEditor.setActive(isBlueprint);
    }
  }

  // ==================== ANIMATION TRANSPORT BAR & LOOP ====================
  function syncTransportBarUI() {
    const maxIdx = Math.max(0, state.anim.frames - 1);
    dom.animFrameSlider.max = String(maxIdx);
    dom.animFrameSlider.value = String(Math.min(maxIdx, state.anim.frame));
    dom.animFrameSlider.disabled = state.anim.frames <= 1;

    dom.animFrameReadout.textContent = `Frame ${state.anim.frame + 1} / ${state.anim.frames}`;

    dom.btnAnimPlay.textContent = state.anim.playing ? '⏸ Pause' : '▶ Play';
    dom.btnAnimPlay.classList.toggle('playing', state.anim.playing);

    dom.animFpsSlider.value = String(state.anim.fps);
    dom.animFpsNumber.value = String(state.anim.fps);

    dom.btnAnimLoop.classList.toggle('active', state.anim.loop);
    dom.btnAnimFlipx.classList.toggle('active', state.anim.flipX);
  }

  function stepAnimationFrame(delta) {
    const total = Math.max(1, state.anim.frames);
    state.anim.playing = false;
    state.anim.frame = (state.anim.frame + delta + total) % total;
    syncTransportBarUI();
    sendAnimToGodot();
    if (state.viewMode === '2d') {
      renderLoupeCanvas();
    }
  }

  function tickLocalAnimationClock(now) {
    const dt = Math.min(0.1, Math.max(0, (now - state.rafLastTime) / 1000));
    state.rafLastTime = now;

    // Continuously feed joystick state while thumb is held
    if (joyTrack.active) {
      const inp = ensureGodotInputState();
      if (inp) {
        inp.active = true;
        inp.mx = joyTrack.mx;
        inp.mz = joyTrack.mz;
        inp.run = Boolean(state.play.sprintLocked || joyTrack.normRadius > 0.82);
      }
    }

    const godotDriving = state.viewMode === '3d' && state.godotReady && (now - state.lastGodotAnimTickAt < 450);

    if (!godotDriving && state.anim.playing && state.anim.frames > 1) {
      state.rafAccumulator += dt * state.anim.fps;
      if (state.rafAccumulator >= 1) {
        const steps = Math.floor(state.rafAccumulator);
        state.rafAccumulator -= steps;
        let next = state.anim.frame + steps;
        if (next >= state.anim.frames) {
          if (state.anim.loop) {
            next %= state.anim.frames;
          } else {
            next = state.anim.frames - 1;
            state.anim.playing = false;
          }
        }
        state.anim.frame = next;
        syncTransportBarUI();
        if (state.viewMode === '2d') {
          renderLoupeCanvas();
        }
      }
    } else {
      state.rafAccumulator = 0;
    }

    requestAnimationFrame(tickLocalAnimationClock);
  }

  // ==================== EVENT LISTENERS ====================
  function bindEvents() {
    // Copy active res:// path
    dom.btnCopyRes.addEventListener('click', () => {
      if (state.activeBundle?.entry) {
        copyToClipboard(state.activeBundle.entry, 'Đường dẫn res://');
      }
    });

    // Manual disk refresh & Hot-Reload toggle
    dom.btnRefreshDisk.addEventListener('click', () => fetchCatalog({ manual: true }));
    dom.chkHotReload.addEventListener('change', () => {
      state.hotReload = dom.chkHotReload.checked;
      showToast(state.hotReload ? '⚡ Đã bật Tự động Hot-Reload (1.5s)' : '⏸ Đã tắt Tự động Hot-Reload');
    });

    // Search input
    dom.catalogSearch.addEventListener('input', () => {
      state.searchQuery = dom.catalogSearch.value;
      dom.btnClearSearch.hidden = state.searchQuery.length === 0;
      renderCatalogTree();
    });
    dom.btnClearSearch.addEventListener('click', () => {
      dom.catalogSearch.value = '';
      state.searchQuery = '';
      dom.btnClearSearch.hidden = true;
      renderCatalogTree();
    });

    // Category filter pills
    dom.categoryPills.addEventListener('click', (e) => {
      const btn = e.target.closest('button[data-cat]');
      if (!btn) return;
      state.activeCategory = btn.dataset.cat;
      dom.categoryPills.querySelectorAll('.cat-pill').forEach((p) => {
        p.classList.toggle('active', p === btn);
      });
      renderCatalogTree();
    });

    // Delegated clicks inside the 6-folder tree (1-click file load, folder expand/collapse)
    dom.catalogTreeContainer.addEventListener('click', (e) => {
      const loadBtn = e.target.closest('button[data-load-path]');
      if (loadBtn) {
        if (isMobileViewport()) {
          closeMobileDrawers();
        }
        loadAssetBundle(loadBtn.dataset.loadPath);
        return;
      }
      const catBtn = e.target.closest('button[data-toggle-cat]');
      if (catBtn) {
        const cid = catBtn.dataset.toggleCat;
        if (state.collapsedCategories.has(cid)) state.collapsedCategories.delete(cid);
        else state.collapsedCategories.add(cid);
        renderCatalogTree();
        return;
      }
      const folderBtn = e.target.closest('button[data-toggle-folder]');
      if (folderBtn) {
        const fkey = folderBtn.dataset.toggleFolder;
        if (state.collapsedFolders.has(fkey)) state.collapsedFolders.delete(fkey);
        else state.collapsedFolders.add(fkey);
        renderCatalogTree();
      }
    });

    // View mode tabs
    [dom.tabView3d, dom.tabViewBlueprint, dom.tabView2d, dom.tabViewCode].filter(Boolean).forEach((btn) => {
      btn.addEventListener('click', () => setViewMode(btn.dataset.view));
    });

    // Environment presets (`set_env`)
    dom.envPresetGroup.addEventListener('click', (e) => {
      const btn = e.target.closest('button[data-env]');
      if (!btn) return;
      state.envPreset = btn.dataset.env;
      dom.envPresetGroup.querySelectorAll('.env-btn').forEach((b) => {
        b.classList.toggle('active', b === btn);
      });
      sendEnvToGodot();
    });

    // Map Layers (`macro`, `items`, `trees`, `details`)
    const bindLayerToggle = (btn, prop) => {
      if (!btn) return;
      btn.addEventListener('click', () => {
        state[prop] = !state[prop];
        btn.classList.toggle('active', state[prop]);
        sendLayersToGodot();
      });
    };
    bindLayerToggle(dom.btnLayerMacro, 'layerMacro');
    bindLayerToggle(dom.btnLayerItems, 'layerItems');
    bindLayerToggle(dom.btnLayerTrees, 'layerTrees');
    bindLayerToggle(dom.btnLayerDetails, 'layerDetails');

    // Free Camera Controls (`touchMode`, `zoom_in`, `zoom_out`)
    if (dom.btnTouchMode) {
      dom.btnTouchMode.addEventListener('click', () => {
        state.touchMode = state.touchMode === 'pan' ? 'orbit' : 'pan';
        const isPan = state.touchMode === 'pan';
        dom.btnTouchMode.classList.toggle('active', isPan);
        dom.btnTouchMode.textContent = isPan ? '✋ Kéo tự do' : '🔄 Xoay 360°';
        postGodotCmd({ op: 'set_camera', touch_mode: state.touchMode });
      });
    }
    if (dom.btnCamZoomIn) {
      dom.btnCamZoomIn.addEventListener('click', () => {
        postGodotCmd({ op: 'set_camera', zoom_factor: 0.72 });
      });
    }
    if (dom.btnCamZoomOut) {
      dom.btnCamZoomOut.addEventListener('click', () => {
        postGodotCmd({ op: 'set_camera', zoom_factor: 1.38 });
      });
    }

    // Stage Helpers (`grid`, `humanRef`, `dof`, `fog`)
    const bindHelperToggle = (btn, prop) => {
      btn.addEventListener('click', () => {
        state[prop] = !state[prop];
        btn.classList.toggle('active', state[prop]);
        sendEnvToGodot();
        postGodotCmd({
          op: 'set_helpers',
          grid: state.grid,
          human_ref: state.humanRef,
          scale_ref: state.humanRef,
          dof: state.dof,
          fog: state.fog,
          bloom: state.bloom,
        });
      });
    };
    bindHelperToggle(dom.btnToggleGrid, 'grid');
    bindHelperToggle(dom.btnToggleHuman, 'humanRef');
    bindHelperToggle(dom.btnToggleDof, 'dof');
    bindHelperToggle(dom.btnToggleFog, 'fog');

    // Quick Camera Angles & Reset Camera
    dom.cameraPresetGroup.addEventListener('click', (e) => {
      const camBtn = e.target.closest('button[data-cam]');
      if (!camBtn) return;
      dom.cameraPresetGroup.querySelectorAll('.cam-chip').forEach((b) => {
        b.classList.toggle('active', b === camBtn);
      });
      postGodotCmd({
        op: 'set_camera',
        preset: camBtn.dataset.cam,
        yaw: parseFloat(camBtn.dataset.yaw),
        pitch: parseFloat(camBtn.dataset.pitch),
        zoom: parseFloat(camBtn.dataset.zoom),
        reset: false,
      });
    });

    dom.btnResetCam.addEventListener('click', () => {
      dom.cameraPresetGroup.querySelectorAll('.cam-chip').forEach((b) => {
        b.classList.toggle('active', b.dataset.cam === 'wide');
      });
      postGodotCmd({
        op: 'set_camera',
        preset: 'reset',
        yaw: 0,
        pitch: 42,
        zoom: 16,
        reset: true,
      });
    });

    // Cutaway floor buttons
    document.querySelectorAll('.cut-chip').forEach((btn) => {
      btn.addEventListener('click', () => {
        state.cutaway = parseInt(btn.dataset.floor, 10);
        document.querySelectorAll('.cut-chip').forEach((b) => {
          b.classList.toggle('active', b === btn);
        });
        sendEnvToGodot();
        postGodotCmd({
          op: 'set_cutaway',
          floor: state.cutaway,
          active_floor: state.cutaway,
          cutaway: state.cutaway,
        });
      });
    });

    // 2D Pixel Loupe toolbar
    dom.loupeZoomGroup.addEventListener('click', (e) => {
      const btn = e.target.closest('button[data-zoom]');
      if (!btn) return;
      state.loupeZoom = parseInt(btn.dataset.zoom, 10) || 4;
      dom.loupeZoomGroup.querySelectorAll('.zoom-chip').forEach((b) => {
        b.classList.toggle('active', b === btn);
      });
      renderLoupeCanvas();
    });

    dom.btnLoupeGrid32.addEventListener('click', () => {
      state.loupeGrid32 = !state.loupeGrid32;
      dom.btnLoupeGrid32.classList.toggle('active', state.loupeGrid32);
      renderLoupeCanvas();
    });

    dom.btnLoupeGrid1.addEventListener('click', () => {
      state.loupeGrid1 = !state.loupeGrid1;
      dom.btnLoupeGrid1.classList.toggle('active', state.loupeGrid1);
      renderLoupeCanvas();
    });

    dom.btnLoupeChecker.addEventListener('click', () => {
      state.loupeCheckerDark = !state.loupeCheckerDark;
      dom.loupeScroll.classList.toggle('checker-dark', state.loupeCheckerDark);
      dom.loupeScroll.classList.toggle('checker-light', !state.loupeCheckerDark);
    });

    dom.loupeCropGroup.addEventListener('click', (e) => {
      const btn = e.target.closest('button[data-loupe-mode]');
      if (!btn) return;
      state.loupeMode = btn.dataset.loupeMode;
      dom.loupeCropGroup.querySelectorAll('.seg-btn').forEach((b) => {
        b.classList.toggle('active', b === btn);
      });
      renderLoupeCanvas();
    });

    dom.loupeImageSelect.addEventListener('change', () => {
      if (dom.loupeImageSelect.value) {
        loadLoupeImage(dom.loupeImageSelect.value);
      }
    });

    // Raw Source Code toolbar
    dom.codeFileSelect.addEventListener('change', () => {
      if (dom.codeFileSelect.value) {
        loadRawCodeFile(dom.codeFileSelect.value);
      }
    });

    dom.btnReloadCode.addEventListener('click', async () => {
      if (state.codeFileRel) {
        await loadRawCodeFile(state.codeFileRel);
        showToast(`🔄 Đã đọc lại trực tiếp từ đĩa: ${state.codeFileRel}`);
      }
    });

    dom.btnCopyCode.addEventListener('click', () => {
      if (state.codeRawText) {
        copyToClipboard(state.codeRawText, `Mã nguồn (${state.codeFileRel})`);
      }
    });

    // Animation Transport Bar controls
    dom.btnAnimPlay.addEventListener('click', () => {
      state.anim.playing = !state.anim.playing;
      syncTransportBarUI();
      sendAnimToGodot();
    });

    dom.btnAnimPrev.addEventListener('click', () => stepAnimationFrame(-1));
    dom.btnAnimNext.addEventListener('click', () => stepAnimationFrame(1));

    dom.animFrameSlider.addEventListener('input', () => {
      state.anim.playing = false;
      state.anim.frame = parseInt(dom.animFrameSlider.value, 10) || 0;
      syncTransportBarUI();
      sendAnimToGodot();
      if (state.viewMode === '2d') {
        renderLoupeCanvas();
      }
    });

    const applyNewFps = (rawVal) => {
      const clamped = Math.min(30, Math.max(1, Math.round(Number(rawVal) || 8)));
      state.anim.fps = clamped;
      syncTransportBarUI();
      sendAnimToGodot();
    };
    dom.animFpsSlider.addEventListener('input', () => applyNewFps(dom.animFpsSlider.value));
    dom.animFpsNumber.addEventListener('change', () => applyNewFps(dom.animFpsNumber.value));

    dom.btnAnimLoop.addEventListener('click', () => {
      state.anim.loop = !state.anim.loop;
      syncTransportBarUI();
      sendAnimToGodot();
    });

    dom.btnAnimFlipx.addEventListener('click', () => {
      state.anim.flipX = !state.anim.flipX;
      syncTransportBarUI();
      sendAnimToGodot();
      if (state.viewMode === '2d') {
        renderLoupeCanvas();
      }
    });

    // Mobile Bottom Drawers, Quick Main Map & 4G Tunnel Link Modal
    if (dom.btnMobileFiles) {
      dom.btnMobileFiles.addEventListener('click', () => setMobileDrawer('left'));
    }
    if (dom.btnMobileInspector) {
      dom.btnMobileInspector.addEventListener('click', () => setMobileDrawer('right'));
    }
    if (dom.btnCloseLeftDrawer) {
      dom.btnCloseLeftDrawer.addEventListener('click', closeMobileDrawers);
    }
    if (dom.btnCloseRightDrawer) {
      dom.btnCloseRightDrawer.addEventListener('click', closeMobileDrawers);
    }
    if (dom.mobileDrawerBackdrop) {
      dom.mobileDrawerBackdrop.addEventListener('click', closeMobileDrawers);
    }

    const triggerOpenMainMap = async () => {
      let mapItem = findPrimaryMapItem(state.catalog);
      if (!mapItem) {
        await fetchCatalog({ manual: false });
        mapItem = findPrimaryMapItem(state.catalog);
      }
      if (mapItem) {
        closeMobileDrawers();
        setViewMode('3d');
        await loadAssetBundle(mapItem.rel_path);
      } else {
        if (isMobileViewport()) {
          setMobileDrawer('left');
        }
        showToast('📂 Thư mục maps/ hiện chưa có file — hãy chọn tài nguyên hoặc tạo Map đầu tiên!');
      }
    };

    if (dom.btnWelcomeOpenMap) {
      dom.btnWelcomeOpenMap.addEventListener('click', triggerOpenMainMap);
    }
    if (dom.btnQuickMainMap) {
      dom.btnQuickMainMap.addEventListener('click', triggerOpenMainMap);
    }
    if (dom.btnQuickWalk1m7) {
      dom.btnQuickWalk1m7.addEventListener('click', triggerWalk1m7Mode);
    }
    if (dom.btnWelcomeWalk1m7) {
      dom.btnWelcomeWalk1m7.addEventListener('click', triggerWalk1m7Mode);
    }

    // Walk 1m7 HUD Interactive Events
    if (dom.walk1m7Hud) {
      dom.walk1m7Hud.querySelectorAll('.walk-mode-btn').forEach((btn) => {
        btn.addEventListener('click', () => {
          const mode = parseInt(btn.dataset.wmode, 10);
          dom.walk1m7Hud.querySelectorAll('.walk-mode-btn').forEach((b) => b.classList.remove('active'));
          btn.classList.add('active');
          sendWalkCmd({ op: 'mode', mode: mode });
        });
      });

      dom.walk1m7Hud.querySelectorAll('.walk-tp-btn').forEach((btn) => {
        btn.addEventListener('click', () => {
          const tp = btn.dataset.tp;
          sendWalkCmd({ op: 'teleport', preset: tp, target: tp });
        });
      });

      if (dom.btnWalkFloorDown) {
        dom.btnWalkFloorDown.addEventListener('click', () => {
          const readout = dom.walk1m7Readout?.textContent || '';
          if (readout.includes('Lầu 3')) {
            sendWalkCmd({ op: 'floor_step', dir: -1 });
          } else if (readout.includes('Lầu 2')) {
            sendWalkCmd({ op: 'teleport', preset: 'courtyard', target: 'courtyard' });
          } else {
            sendWalkCmd({ op: 'floor_step', dir: -1 });
          }
        });
      }
      if (dom.btnWalkFloorUp) {
        dom.btnWalkFloorUp.addEventListener('click', () => {
          sendWalkCmd({ op: 'floor_step', dir: 1 });
        });
      }
      const padToggleBtn = document.getElementById('btn-walk-pad-toggle');
      const gamepadContainer = document.getElementById('walk-hud-gamepad');
      if (padToggleBtn && gamepadContainer) {
        padToggleBtn.addEventListener('click', () => {
          const isHidden = gamepadContainer.style.display === 'none' || !gamepadContainer.style.display;
          gamepadContainer.style.display = isHidden ? 'flex' : 'none';
          padToggleBtn.classList.toggle('active', isHidden);
          padToggleBtn.textContent = isHidden ? '🎮 Tắt phím' : '🎮 Phím ảo';
        });
      }

      // Touch / Click D-Pad & Spin Buttons (move_pad with mx, mz, yaw_step)
      dom.walk1m7Hud.querySelectorAll('.pad-btn').forEach((pbtn) => {
        const dir = pbtn.dataset.dir;
        if (!dir) return;

        const sendPadState = (isDown) => {
          let mx = 0, mz = 0, yaw_step = 0;
          if (dir === 'up') mz = isDown ? 1 : 0;
          else if (dir === 'down') mz = isDown ? -1 : 0;
          else if (dir === 'left') mx = isDown ? -1 : 0;
          else if (dir === 'right') mx = isDown ? 1 : 0;
          else if (dir === 'turn_left') yaw_step = isDown ? -0.22 : 0;
          else if (dir === 'turn_right') yaw_step = isDown ? 0.22 : 0;

          sendWalkCmd({ op: 'move_pad', mx: mx, mz: mz, yaw_step: yaw_step });
        };

        pbtn.addEventListener('mousedown', (e) => { e.preventDefault(); sendPadState(true); });
        pbtn.addEventListener('mouseup', (e) => { e.preventDefault(); sendPadState(false); });
        pbtn.addEventListener('mouseleave', () => sendPadState(false));
        pbtn.addEventListener('touchstart', (e) => { e.preventDefault(); sendPadState(true); }, { passive: false });
        pbtn.addEventListener('touchend', (e) => { e.preventDefault(); sendPadState(false); }, { passive: false });
      });
    }
    if (dom.btnWelcomeBrowse) {
      dom.btnWelcomeBrowse.addEventListener('click', () => {
        if (isMobileViewport()) {
          setMobileDrawer('left');
        } else if (dom.catalogSearch) {
          dom.catalogSearch.focus();
        }
      });
    }

    if (dom.btnQuickStartTopbar) {
      dom.btnQuickStartTopbar.addEventListener('click', () => {
        if (state.tunnelPublicUrl && (state.tunnelStatus === 'ready' || state.tunnelStatus === 'external')) {
          openTunnelModal();
        } else {
          startQuickTunnel({ openModal: true, restart: false });
        }
      });
    }
    if (dom.btnTunnelModal) {
      dom.btnTunnelModal.addEventListener('click', openTunnelModal);
    }
    if (dom.btnCloseTunnelModal) {
      dom.btnCloseTunnelModal.addEventListener('click', closeTunnelModal);
    }
    if (dom.btnRefreshTunnel) {
      dom.btnRefreshTunnel.addEventListener('click', fetchAndRenderTunnelModal);
    }
    if (dom.btnQuickStartTunnel) {
      dom.btnQuickStartTunnel.addEventListener('click', () => {
        const shouldRestart = Boolean(state.tunnelPublicUrl) || state.tunnelStatus === 'error';
        startQuickTunnel({ openModal: false, restart: shouldRestart });
      });
    }
    if (dom.btnOpenTunnelUrl) {
      dom.btnOpenTunnelUrl.addEventListener('click', () => {
        const val = dom.tunnelPublicInput?.value || '';
        if (val.startsWith('https://') || val.startsWith('http://')) {
          window.open(val, '_blank', 'noopener');
        }
      });
    }
    if (dom.btnCopyTunnelUrl) {
      dom.btnCopyTunnelUrl.addEventListener('click', () => {
        const val = dom.tunnelPublicInput?.value || '';
        if (val.startsWith('http')) {
          copyToClipboard(val, 'Link ĐT 4G/5G');
        }
      });
    }
    if (dom.tunnelModalBackdrop) {
      dom.tunnelModalBackdrop.addEventListener('click', (e) => {
        if (e.target === dom.tunnelModalBackdrop) {
          closeTunnelModal();
        }
      });
    }

    // Listen for window messages from Godot iframe (walk_status)
    window.addEventListener('message', (e) => {
      try {
        const data = e.data;
        if (!data || typeof data !== 'object') return;

        const evtType = data.type || data.event || data.evt || '';

        if (evtType === 'walk_status') {
          // Sync minimal play UI & Studio Walk HUD readout
          const mode = data.mode !== undefined ? Number(data.mode) : 1;
          const y = data.y !== undefined ? Number(data.y) : 0.0;
          const x = data.x !== undefined ? Number(data.x) : 0.0;
          const z = data.z !== undefined ? Number(data.z) : 0.0;

          state.play.walkMode = mode;
          if (typeof data.in_classroom === 'boolean') {
            state.play.inClassroom = data.in_classroom;
          }
          syncPlayUI();

          if (!state.isMinimalPlay) {
            if (dom.walk1m7Hud && state.activeRelPath && state.activeRelPath.includes('maps/')) {
              dom.walk1m7Hud.style.display = 'flex';
            }

            dom.walk1m7Hud?.querySelectorAll('.walk-mode-btn').forEach((b) => {
              b.classList.toggle('active', parseInt(b.dataset.wmode, 10) === mode);
            });

            let floorStr = 'Sân trệt';
            if (y >= 2.0 && y < 5.5) floorStr = 'Lầu 2';
            else if (y >= 5.5) floorStr = 'Lầu 3';

            if (dom.walk1m7Readout) {
              dom.walk1m7Readout.textContent = `🧍 Người 1.70m (Mắt 1.59m) · ${floorStr} · (${x.toFixed(1)}, ${z.toFixed(1)})`;
            }
          }
        } else if (evtType === 'loaded') {
          const path = String(data.entry || data.path || state.activeRelPath || '');
          const isMap = path.includes('maps/') || path.includes('truong_cao_nguyen') || path.includes('lop_hoc_mau');
          if (dom.walk1m7Hud && !state.isMinimalPlay) {
            dom.walk1m7Hud.style.display = isMap ? 'flex' : 'none';
          }
          if (isMap && !state.isMinimalPlay) {
            focusGodotCanvas();
          }
        }
      } catch (err) {
        // ignore message parse errors
      }
    });

    // Keyboard shortcuts when not typing in an input
    window.addEventListener('keydown', (e) => {
      if (e.key === 'Escape') {
        if (state.tunnelModalOpen) {
          closeTunnelModal();
          return;
        }
        if (state.play.menuOpen) {
          setPlayMenuOpen(false);
          return;
        }
        if (state.play.hudHidden) {
          setPlayHudHidden(false);
          return;
        }
        if (state.mobileDrawer) {
          closeMobileDrawers();
          return;
        }
      }
      const tag = document.activeElement?.tagName;
      if (tag === 'INPUT' || tag === 'TEXTAREA' || tag === 'SELECT') {
        if (e.key === 'Escape') {
          document.activeElement.blur();
        }
        return;
      }

      // Check if walking keys (WASD, Arrows, V, F, Q, E, Space) are pressed when in 3D map mode
      const isWalkKey = ['KeyW', 'KeyA', 'KeyS', 'KeyD', 'ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight', 'KeyV', 'KeyF', 'KeyQ', 'KeyE', 'Space'].includes(e.code);
      if (isWalkKey && state.viewMode === '3d' && state.activeRelPath && state.activeRelPath.includes('maps/')) {
        focusGodotCanvas();
        if (e.code === 'Space') {
          return; // Prevent space from triggering animation pause/play
        }
      }

      if (state.isMinimalPlay) {
        return;
      }

      if (e.key === '/') {
        e.preventDefault();
        dom.catalogSearch.focus();
      } else if (state.viewMode !== 'blueprint' && e.key === ' ') {
        e.preventDefault();
        state.anim.playing = !state.anim.playing;
        syncTransportBarUI();
        sendAnimToGodot();
      } else if (state.viewMode !== 'blueprint' && e.key === '[') {
        e.preventDefault();
        stepAnimationFrame(-1);
      } else if (state.viewMode !== 'blueprint' && e.key === ']') {
        e.preventDefault();
        stepAnimationFrame(1);
      }
    });
  }

  // ==================== MINIMAL MOBILE PLAY OVERLAY EVENTS ====================
  function bindPlayOverlayEvents() {
    if (!dom.playUiRoot) return;

    const JOY_DEADZONE = 0.08;
    const LOOK_SENS_TOUCH = 0.0052;
    const LOOK_SENS_MOUSE = 0.0045;

    const updateJoystickCenter = () => {
      if (!dom.playJoystick) return;
      const r = dom.playJoystick.getBoundingClientRect();
      joyTrack.cx = r.left + r.width * 0.5;
      joyTrack.cy = r.top + r.height * 0.5;
      joyTrack.maxTravel = Math.max(26, Math.min(42, r.width * 0.34));
    };

    const applyJoystickPoint = (clientX, clientY) => {
      const dx = clientX - joyTrack.cx;
      const dy = clientY - joyTrack.cy;
      const rawDist = Math.hypot(dx, dy);
      const maxT = joyTrack.maxTravel || 38;
      const normR = Math.min(1, rawDist / maxT);

      const clampedDist = Math.min(maxT, rawDist);
      const kx = rawDist > 0.001 ? (dx / rawDist) * clampedDist : 0;
      const ky = rawDist > 0.001 ? (dy / rawDist) * clampedDist : 0;

      if (dom.playJoystickKnob) {
        dom.playJoystickKnob.style.transform = `translate3d(${kx.toFixed(1)}px, ${ky.toFixed(1)}px, 0)`;
      }

      let mx = 0;
      let mz = 0;
      if (normR >= JOY_DEADZONE && rawDist > 0.001) {
        const mag = (normR - JOY_DEADZONE) / (1 - JOY_DEADZONE);
        mx = (dx / rawDist) * mag;
        mz = -(dy / rawDist) * mag; // Up on screen (dy < 0) => forward (+mz)
      }

      const isRun = Boolean(state.play.sprintLocked || normR > 0.82);
      joyTrack.active = true;
      joyTrack.mx = mx;
      joyTrack.mz = mz;
      joyTrack.normRadius = normR;

      if (dom.playJoystick) {
        dom.playJoystick.classList.add('is-active');
        dom.playJoystick.classList.toggle('is-sprinting', isRun && normR >= JOY_DEADZONE);
      }

      const inp = ensureGodotInputState();
      if (inp) {
        inp.active = true;
        inp.mx = mx;
        inp.mz = mz;
        inp.run = isRun;
      }
    };

    const feedLookDelta = (dx, dy, sens) => {
      if (state.play.walkMode === 0) return;
      const inp = ensureGodotInputState();
      if (inp) {
        inp.dyaw = (Number(inp.dyaw) || 0) + dx * sens;
        inp.dpitch = (Number(inp.dpitch) || 0) + dy * sens;
      }
    };

    // 1) Multi-touch Joystick (tracks its own touch.identifier + desktop PointerEvent fallback)
    if (dom.playJoystick) {
      dom.playJoystick.addEventListener('touchstart', (e) => {
        if (state.play.walkMode === 0) return;
        e.preventDefault();
        if (state.play.menuOpen) setPlayMenuOpen(false);
        if (joyTrack.touchId !== null) return;
        const t = e.changedTouches[0];
        if (!t) return;
        joyTrack.touchId = t.identifier;
        joyTrack.pointerId = null;
        updateJoystickCenter();
        applyJoystickPoint(t.clientX, t.clientY);
      }, { passive: false });

      dom.playJoystick.addEventListener('pointerdown', (e) => {
        if (state.play.walkMode === 0) return;
        if (e.pointerType === 'mouse' && e.button !== 0) return;
        if (state.play.menuOpen) setPlayMenuOpen(false);
        if (joyTrack.touchId !== null || joyTrack.pointerId !== null) return;
        e.preventDefault();
        joyTrack.pointerId = e.pointerId;
        try {
          dom.playJoystick.setPointerCapture(e.pointerId);
        } catch (_) {
          // Ignore synthetic pointer events without capture
        }
        updateJoystickCenter();
        applyJoystickPoint(e.clientX, e.clientY);
      });
    }

    // 2) Multi-touch 360° Look Zone (tracks its own independent touch.identifier + mouse drag)
    if (dom.playLookZone) {
      dom.playLookZone.addEventListener('touchstart', (e) => {
        if (state.play.menuOpen) {
          setPlayMenuOpen(false);
        }
        if (state.play.walkMode === 0) return;
        e.preventDefault();
        if (lookTrack.touchId !== null) return;
        for (let i = 0; i < e.changedTouches.length; i += 1) {
          const t = e.changedTouches[i];
          if (t.identifier !== joyTrack.touchId) {
            lookTrack.touchId = t.identifier;
            lookTrack.pointerId = null;
            lookTrack.lastX = t.clientX;
            lookTrack.lastY = t.clientY;
            break;
          }
        }
      }, { passive: false });

      dom.playLookZone.addEventListener('pointerdown', (e) => {
        if (state.play.menuOpen) {
          setPlayMenuOpen(false);
        }
        if (state.play.walkMode === 0) return;
        if (e.pointerType === 'mouse' && e.button !== 0 && e.button !== 2) return;
        if (lookTrack.touchId !== null || lookTrack.pointerId !== null) return;
        if (e.pointerId === joyTrack.pointerId) return;
        e.preventDefault();
        lookTrack.pointerId = e.pointerId;
        lookTrack.lastX = e.clientX;
        lookTrack.lastY = e.clientY;
        try {
          dom.playLookZone.setPointerCapture(e.pointerId);
        } catch (_) {
          // Ignore synthetic pointer capture failures
        }
        if (e.pointerType === 'mouse') {
          focusGodotCanvas();
        }
      });
    }

    // Global touch & pointer move/up handlers so 2 thumbs never interfere
    window.addEventListener('touchmove', (e) => {
      if (!state.isMinimalPlay) return;
      let handled = false;
      for (let i = 0; i < e.changedTouches.length; i += 1) {
        const t = e.changedTouches[i];
        if (joyTrack.touchId !== null && t.identifier === joyTrack.touchId) {
          applyJoystickPoint(t.clientX, t.clientY);
          handled = true;
        } else if (lookTrack.touchId !== null && t.identifier === lookTrack.touchId) {
          const dx = t.clientX - lookTrack.lastX;
          const dy = t.clientY - lookTrack.lastY;
          lookTrack.lastX = t.clientX;
          lookTrack.lastY = t.clientY;
          feedLookDelta(dx, dy, LOOK_SENS_TOUCH);
          handled = true;
        }
      }
      if (handled) {
        e.preventDefault();
      }
    }, { passive: false });

    const onTouchFinish = (e) => {
      for (let i = 0; i < e.changedTouches.length; i += 1) {
        const t = e.changedTouches[i];
        if (joyTrack.touchId !== null && t.identifier === joyTrack.touchId) {
          releasePlayJoystick();
        }
        if (lookTrack.touchId !== null && t.identifier === lookTrack.touchId) {
          releasePlayLook();
        }
      }
    };
    window.addEventListener('touchend', onTouchFinish, { passive: true });
    window.addEventListener('touchcancel', onTouchFinish, { passive: true });

    window.addEventListener('pointermove', (e) => {
      if (!state.isMinimalPlay) return;
      if (joyTrack.touchId === null && joyTrack.pointerId !== null && e.pointerId === joyTrack.pointerId) {
        applyJoystickPoint(e.clientX, e.clientY);
      } else if (lookTrack.touchId === null && lookTrack.pointerId !== null && e.pointerId === lookTrack.pointerId) {
        const dx = e.clientX - lookTrack.lastX;
        const dy = e.clientY - lookTrack.lastY;
        lookTrack.lastX = e.clientX;
        lookTrack.lastY = e.clientY;
        const sens = e.pointerType === 'mouse' ? LOOK_SENS_MOUSE : LOOK_SENS_TOUCH;
        feedLookDelta(dx, dy, sens);
      }
    });

    const onPointerFinish = (e) => {
      if (joyTrack.pointerId !== null && e.pointerId === joyTrack.pointerId) {
        releasePlayJoystick();
      }
      if (lookTrack.pointerId !== null && e.pointerId === lookTrack.pointerId) {
        releasePlayLook();
      }
    };
    window.addEventListener('pointerup', onPointerFinish);
    window.addEventListener('pointercancel', onPointerFinish);

    window.addEventListener('blur', () => {
      releasePlayJoystick();
      releasePlayLook();
    });
    document.addEventListener('visibilitychange', () => {
      if (document.hidden) {
        releasePlayJoystick();
        releasePlayLook();
        sendPowerSaveCmd(true);
      } else {
        sendPowerSaveCmd(false);
      }
    });

    // 3) Bottom-right quick actions: Jump (⬆️), Floor Stepper (▲/▼), Cycle View (👁️)
    if (dom.btnPlayJump) {
      dom.btnPlayJump.addEventListener('pointerdown', (e) => {
        e.preventDefault();
        if (state.play.menuOpen) setPlayMenuOpen(false);
        if (state.play.walkMode === 0) {
          setPlayWalkMode(1);
        }
        const inp = ensureGodotInputState();
        if (inp) inp.jump = true;
        sendWalkCmd({ op: 'jump' });
      });
    }

    if (dom.btnPlayFloorUp) {
      dom.btnPlayFloorUp.addEventListener('click', () => {
        if (state.play.menuOpen) setPlayMenuOpen(false);
        if (state.play.walkMode === 0) setPlayWalkMode(1);
        sendWalkCmd({ op: 'floor_step', dir: 1 });
      });
    }

    if (dom.btnPlayFloorDown) {
      dom.btnPlayFloorDown.addEventListener('click', () => {
        if (state.play.menuOpen) setPlayMenuOpen(false);
        if (state.play.walkMode === 0) setPlayWalkMode(1);
        sendWalkCmd({ op: 'floor_step', dir: -1 });
      });
    }

    if (dom.btnPlayCycleView) {
      dom.btnPlayCycleView.addEventListener('click', () => {
        if (state.play.menuOpen) setPlayMenuOpen(false);
        // Cycle: 1 (Góc 1) -> 2 (Góc 3) -> 0 (Toàn cảnh) -> 1
        const nextMode = state.play.walkMode === 1 ? 2 : (state.play.walkMode === 2 ? 0 : 1);
        setPlayWalkMode(nextMode);
      });
    }

    // 4) Top-right corner: 🙈 Hide HUD, 👁️ Unhide dot, and ☰ Menu Popover
    if (dom.btnPlayHideHud) {
      dom.btnPlayHideHud.addEventListener('click', () => setPlayHudHidden(true));
    }
    if (dom.playUnhideDot) {
      dom.playUnhideDot.addEventListener('click', () => setPlayHudHidden(false));
    }
    if (dom.btnPlayMenu) {
      dom.btnPlayMenu.addEventListener('click', (e) => {
        e.stopPropagation();
        setPlayMenuOpen(!state.play.menuOpen);
      });
    }

    // Close popover on outside tap anywhere (including when walkMode === 0 passthru)
    document.addEventListener('pointerdown', (e) => {
      if (!state.play.menuOpen) return;
      const target = e.target;
      if (dom.playMenuPopover?.contains(target) || dom.btnPlayMenu?.contains(target)) {
        return;
      }
      setPlayMenuOpen(false);
    }, true);

    // 5) Popover actions: Teleports, Toggle Classroom <-> Campus, View modes, Weather, Utilities
    if (dom.playMenuPopover) {
      dom.playMenuPopover.addEventListener('click', async (e) => {
        const tpBtn = e.target.closest('button[data-play-tp]');
        if (tpBtn) {
          const tp = tpBtn.dataset.playTp;
          setPlayMenuOpen(false);
          const onCampus = state.activeRelPath === MAIN_CAMPUS_MAP_REL && !state.play.inClassroom;
          if (!onCampus) {
            state.play.pendingTeleport = tp;
            state.play.pendingWalkMode = state.play.walkMode === 0 ? 1 : state.play.walkMode;
            showPlayLoading('🏫 Đang tải Trường Cao Nguyên…');
            await loadAssetBundle(MAIN_CAMPUS_MAP_REL);
          } else {
            if (state.play.walkMode === 0) {
              setPlayWalkMode(1);
            }
            sendWalkCmd({ op: 'teleport', preset: tp, target: tp });
          }
          return;
        }

        const wmBtn = e.target.closest('button[data-play-wmode]');
        if (wmBtn) {
          const mode = parseInt(wmBtn.dataset.playWmode, 10);
          setPlayWalkMode(mode);
          setPlayMenuOpen(false);
          return;
        }

        const envBtn = e.target.closest('button[data-play-env]');
        if (envBtn) {
          setPlayEnvPreset(envBtn.dataset.playEnv);
          return;
        }
      });
    }

    if (dom.btnPlayToggleMap) {
      dom.btnPlayToggleMap.addEventListener('click', async () => {
        setPlayMenuOpen(false);
        const currentlyInClassroom =
          state.play.inClassroom ||
          Boolean(state.activeRelPath && state.activeRelPath.includes('lop_hoc_mau'));

        if (currentlyInClassroom) {
          state.play.pendingTeleport = 'courtyard';
          state.play.pendingWalkMode = state.play.walkMode === 0 ? 1 : state.play.walkMode;
          showPlayLoading('🏫 Đang ra Sân Trường…');
          await loadAssetBundle(MAIN_CAMPUS_MAP_REL);
        } else {
          state.play.pendingTeleport = null;
          state.play.pendingWalkMode = state.play.walkMode === 0 ? 1 : state.play.walkMode;
          showPlayLoading('📖 Đang vào Lớp Học Mẫu…');
          await loadAssetBundle(CLASSROOM_MAP_REL);
        }
      });
    }

    if (dom.btnPlaySprint) {
      dom.btnPlaySprint.addEventListener('click', () => {
        state.play.sprintLocked = !state.play.sprintLocked;
        syncPlayUI();
      });
    }

    if (dom.btnPlayFullscreen) {
      dom.btnPlayFullscreen.addEventListener('click', async () => {
        try {
          const fsEl = document.fullscreenElement || document.webkitFullscreenElement;
          if (fsEl) {
            if (document.exitFullscreen) await document.exitFullscreen();
            else if (document.webkitExitFullscreen) document.webkitExitFullscreen();
          } else {
            const root = document.documentElement;
            if (root.requestFullscreen) await root.requestFullscreen();
            else if (root.webkitRequestFullscreen) root.webkitRequestFullscreen();
            else showToast('💡 Trên iPhone: chọn Chia sẻ → Thêm vào MH chính để mở toàn màn hình');
          }
        } catch (_) {
          showToast('💡 Trình duyệt không cho phép bật Toàn màn hình trực tiếp');
        }
        syncPlayUI();
        setPlayMenuOpen(false);
      });
    }

    document.addEventListener('fullscreenchange', syncPlayUI);
    document.addEventListener('webkitfullscreenchange', syncPlayUI);

    if (dom.btnPlayLinkDt) {
      dom.btnPlayLinkDt.addEventListener('click', () => {
        setPlayMenuOpen(false);
        openTunnelModal();
      });
    }

    // 6) Lazy-loaded `📷 Cần chụp (36)` Photo Guide Modal (0 <img> bitmaps in RAM when closed)
    const PHOTO_REQ_DONE_KEY = 'cn_photo_req_done_v1';

    const readPhotoDoneSet = () => {
      try {
        const raw = localStorage.getItem(PHOTO_REQ_DONE_KEY);
        if (!raw) return new Set();
        const parsed = JSON.parse(raw);
        if (Array.isArray(parsed)) return new Set(parsed.map(String));
        if (parsed && typeof parsed === 'object') {
          return new Set(Object.keys(parsed).filter((k) => parsed[k]));
        }
      } catch (_) {
        // ignore storage errors
      }
      return new Set();
    };

    const writePhotoDoneSet = (doneSet) => {
      try {
        localStorage.setItem(PHOTO_REQ_DONE_KEY, JSON.stringify(Array.from(doneSet)));
      } catch (_) {
        // ignore quota errors
      }
    };

    const getPhotoItemId = (item, idx) => {
      const raw = item?.id ?? item?.code ?? item?.shot_id ?? `G${String(idx + 1).padStart(2, '0')}`;
      return String(raw).replace(/^#/, '');
    };

    const getPhotoThumbUrl = (item, itemId) => {
      const rawUrl = item?.img || item?.thumb || item?.thumb_url || item?.image || item?.image_url || item?.shot || item?.file || item?.filename || '';
      if (rawUrl) {
        if (rawUrl.startsWith('/') || rawUrl.startsWith('http')) return rawUrl;
        return `/shots/photo_requests/${encodeURIComponent(rawUrl)}`;
      }
      return `/shots/photo_requests/${encodeURIComponent(`${itemId}.jpg`)}`;
    };

    const extractPhotoPose = (item) => {
      const src = item?.tp || item?.pose || item?.cam || item?.camera || item?.pos || item || {};
      return {
        x: Number(src.x ?? item?.x ?? 0) || 0,
        y: Number(src.y ?? item?.y ?? 0) || 0,
        z: Number(src.z ?? item?.z ?? 0) || 0,
        yaw: Number(src.yaw ?? item?.yaw ?? 0) || 0,
        pitch: Number(src.pitch ?? item?.pitch ?? 0) || 0,
      };
    };

    const updatePhotoModalHeader = (items, doneSet) => {
      if (!dom.playPhotoTitle) return;
      const list = Array.isArray(items) ? items : [];
      const total = list.length;
      const done = doneSet instanceof Set ? doneSet : new Set();
      let dot1Count = 0;
      let newDoneCount = 0;
      list.forEach((item, idx) => {
        const id = getPhotoItemId(item, idx);
        const isDot1 = Boolean(item?.captured_dot1);
        if (isDot1) dot1Count += 1;
        if (done.has(id)) newDoneCount += 1;
      });
      dom.playPhotoTitle.textContent = `📷 ${total} Góc Cần Chụp (${dot1Count} ảnh Đợt 1 + ${newDoneCount} mới)`;
    };

    const closePlayPhotoModal = () => {
      state.play.photoModalOpen = false;
      if (dom.playPhotoModal) dom.playPhotoModal.hidden = true;
      if (dom.playPhotoList) dom.playPhotoList.innerHTML = '';
      state.play.photoItems = null;
    };

    const renderPlayPhotoList = () => {
      if (!dom.playPhotoList) return;
      const items = Array.isArray(state.play.photoItems) ? state.play.photoItems : [];
      const doneSet = readPhotoDoneSet();
      updatePhotoModalHeader(items, doneSet);

      let remainingCount = 0;
      items.forEach((item, idx) => {
        const id = getPhotoItemId(item, idx);
        if (!item?.captured_dot1 && !doneSet.has(id)) {
          remainingCount += 1;
        }
      });

      if (dom.playPhotoZones) {
        dom.playPhotoZones.querySelectorAll('.play-photo-zone-chip').forEach((chip) => {
          const z = chip.dataset.photoZone;
          chip.classList.toggle('active', z === state.play.photoZone);
          if (z === 'Chưa chụp') {
            let labelEl = chip.querySelector('.zone-label');
            if (!labelEl && !chip.children.length) {
              chip.textContent = '';
              labelEl = document.createElement('span');
              labelEl.className = 'zone-label';
              chip.appendChild(labelEl);
            }
            if (labelEl) {
              labelEl.textContent = `Chưa chụp (${remainingCount})`;
            }
          }
        });
      }

      const activeZone = state.play.photoZone || 'Tất cả';
      const filtered = items
        .map((item, idx) => ({ item, idx, id: getPhotoItemId(item, idx) }))
        .filter(({ item, id }) => {
          if (activeZone === 'Tất cả') return true;
          if (activeZone === 'Chưa chụp') return !doneSet.has(id) && !item?.captured_dot1;
          const z = String(item?.zone || item?.area || item?.group || '').trim();
          const zLabel = String(item?.zone_label || '').trim();
          return z === activeZone || zLabel === activeZone;
        });

      if (!filtered.length) {
        dom.playPhotoList.innerHTML = `<div class="play-photo-empty">Không có góc chụp nào trong mục “${escapeHtml(activeZone)}”.</div>`;
        return;
      }

      const html = filtered
        .map(({ item, idx, id }) => {
          const isManualDone = doneSet.has(id);
          const isDot1 = Boolean(item?.captured_dot1);
          const isDone = isManualDone || isDot1;
          const badge = id.startsWith('#') ? id : `#${id}`;
          const eyeY = Number(item?.eye_height_m ?? 1.59).toFixed(2);
          const title = String(item?.title || item?.name || `Góc ${idx + 1}`);
          const whereStand = String(item?.where_to_stand || item?.stand || '—');
          const whatShoot = String(item?.what_to_shoot || item?.shoot || '—');
          const capturedNote = String(item?.captured_note || '').trim();
          const thumbUrl = getPhotoThumbUrl(item, id);
          const dot1Badge = isDot1
            ? `<span class="play-photo-dot1"${capturedNote ? ` title="${escapeHtml(capturedNote)}"` : ''}>✅ Đã có ảnh Đợt 1</span>`
            : '';
          const dot1Line = isDot1 && capturedNote
            ? `<p class="play-photo-line"><strong>Đợt 1:</strong> ${escapeHtml(capturedNote)}</p>`
            : '';
          const doneBtnLabel = isManualDone
            ? '✅ Đã chụp'
            : (isDot1 ? '📷 Chụp thêm' : '⬜ Chưa chụp');
          return `
            <article class="play-photo-card${isDone ? ' is-done' : ''}" data-photo-idx="${idx}" data-photo-id="${escapeHtml(id)}">
              <div class="play-photo-thumb-wrap">
                <img class="play-photo-thumb" src="${escapeHtml(thumbUrl)}" alt="${escapeHtml(badge)}" loading="lazy" decoding="async" onerror="this.style.display='none';this.parentElement.textContent='${escapeHtml(badge)}';">
              </div>
              <div class="play-photo-body">
                <div class="play-photo-head">
                  <span class="play-photo-badge">${escapeHtml(badge)}</span>
                  <span class="play-photo-eye">🧍 1m7 (+${escapeHtml(eyeY)}m)</span>
                  ${dot1Badge}
                  <span class="play-photo-card-title">${escapeHtml(title)}</span>
                </div>
                <p class="play-photo-line"><strong>Đứng:</strong> ${escapeHtml(whereStand)}</p>
                <p class="play-photo-line"><strong>Chụp:</strong> ${escapeHtml(whatShoot)}</p>
                ${dot1Line}
                <div class="play-photo-actions">
                  <button type="button" class="play-photo-btn primary" data-photo-go="${idx}">📍 Tới góc này</button>
                  <button type="button" class="play-photo-btn done-toggle${isManualDone ? ' active' : ''}" data-photo-done="${escapeHtml(id)}">${doneBtnLabel}</button>
                </div>
              </div>
            </article>
          `;
        })
        .join('');

      dom.playPhotoList.innerHTML = html;
    };

    const openPlayPhotoModal = async () => {
      setPlayMenuOpen(false);
      state.play.photoModalOpen = true;
      if (dom.playPhotoModal) dom.playPhotoModal.hidden = false;
      if (dom.playPhotoList) {
        dom.playPhotoList.innerHTML = '<div class="play-photo-empty">⏳ Đang tải danh sách 36 góc chụp…</div>';
      }
      try {
        const res = await fetch('/api/photo_requests', { cache: 'no-store' });
        if (!res.ok) throw new Error(`HTTP ${res.status}`);
        const payload = await res.json();
        if (!state.play.photoModalOpen) return;
        const items = Array.isArray(payload)
          ? payload
          : (Array.isArray(payload?.items) ? payload.items : (Array.isArray(payload?.requests) ? payload.requests : []));
        state.play.photoItems = items;
        renderPlayPhotoList();
      } catch (err) {
        if (!state.play.photoModalOpen || !dom.playPhotoList) return;
        dom.playPhotoList.innerHTML = `<div class="play-photo-empty">⚠️ Chưa tải được danh sách góc chụp (${escapeHtml(err.message)}).</div>`;
      }
    };

    if (dom.btnPlayPhotoGuide) {
      dom.btnPlayPhotoGuide.addEventListener('click', () => {
        openPlayPhotoModal();
      });
    }

    if (dom.btnClosePlayPhotoModal) {
      dom.btnClosePlayPhotoModal.addEventListener('click', () => {
        closePlayPhotoModal();
      });
    }

    if (dom.playPhotoModal) {
      dom.playPhotoModal.addEventListener('click', (e) => {
        if (e.target === dom.playPhotoModal) {
          closePlayPhotoModal();
        }
      });
    }

    if (dom.playPhotoZones) {
      dom.playPhotoZones.addEventListener('click', (e) => {
        const chip = e.target.closest('button[data-photo-zone]');
        if (!chip) return;
        state.play.photoZone = chip.dataset.photoZone || 'Tất cả';
        renderPlayPhotoList();
      });
    }

    if (dom.playPhotoList) {
      dom.playPhotoList.addEventListener('click', async (e) => {
        const doneBtn = e.target.closest('button[data-photo-done]');
        if (doneBtn) {
          const itemId = doneBtn.dataset.photoDone;
          const doneSet = readPhotoDoneSet();
          if (doneSet.has(itemId)) doneSet.delete(itemId);
          else doneSet.add(itemId);
          writePhotoDoneSet(doneSet);
          renderPlayPhotoList();
          return;
        }

        const goBtn = e.target.closest('button[data-photo-go]');
        if (goBtn) {
          const idx = parseInt(goBtn.dataset.photoGo, 10);
          const items = Array.isArray(state.play.photoItems) ? state.play.photoItems : [];
          const item = items[idx];
          if (!item) return;
          const pose = extractPhotoPose(item);

          closePlayPhotoModal();
          setPlayMenuOpen(false);

          const currentlyInClassroom =
            state.play.inClassroom ||
            Boolean(state.activeRelPath && state.activeRelPath.includes('lop_hoc_mau')) ||
            state.activeRelPath !== MAIN_CAMPUS_MAP_REL;

          if (currentlyInClassroom) {
            state.play.pendingTeleport = null;
            state.play.pendingTeleportXyz = pose;
            state.play.pendingWalkMode = 1;
            showPlayLoading('🏫 Đang tải Trường Cao Nguyên…');
            await loadAssetBundle(MAIN_CAMPUS_MAP_REL);
          } else {
            setPlayWalkMode(1);
            sendWalkCmd({ op: 'teleport_xyz', ...pose });
          }
        }
      });
    }
  }

  // ==================== BOOTSTRAP ====================
  async function init() {
    bindEvents();
    bindPlayOverlayEvents();
    syncTransportBarUI();
    syncPlayUI();

    if (state.isMinimalPlay) {
      state.initialAutoLoadDone = true;
      showPlayLoading('🏫 Đang tải Trường Cao Nguyên…');
      // Load campus immediately with zero background polling / RAF overhead
      loadAssetBundle(MAIN_CAMPUS_MAP_REL);
      fetchHealth();
      return;
    }

    await Promise.all([fetchHealth(), fetchCatalog(), fetchAndRenderTunnelModal()]);

    // Poll `/api/catalog` when Hot-Reload is enabled (Studio Mode only)
    setInterval(() => {
      if (state.hotReload) {
        fetchCatalog({ manual: false });
      }
    }, 1500);

    requestAnimationFrame((now) => {
      state.rafLastTime = now;
      tickLocalAnimationClock(now);
    });
  }

  init();
})();
