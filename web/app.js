import { BrassAudio } from '/audio.js';
import {
  GLOSSARY_CATEGORIES,
  GLOSSARY_TERMS,
  getMissionTerms,
  getTermById,
  resolveInlineTermId,
} from '/glossary.js';
import { alignAnnotationsToBuffer } from '/live_explain.js';
import { BrassDioramaStage } from '/stage.js';

const STORAGE_KEY = 'odin_lab_state_v1';
const MIN_SPLIT_PCT = 38;
const MAX_SPLIT_PCT = 60;
const DEFAULT_SPLIT_PCT = 46;
const EXPANDED_SPLIT_PCT = 58;

// Curated vendor/raylib/raylib.odin reference signatures for Act II missions
const RAYLIB_FALLBACK_DIVES = {
  'm7-window': {
    title: 'Window & Frame Loop (`vendor/raylib/raylib.odin`)',
    path: 'vendor/raylib/raylib.odin',
    note: 'Raylib pairs every `InitWindow` with `defer rl.CloseWindow()`, and brackets each frame with `BeginDrawing()` / `EndDrawing()`.',
    excerpt: `InitWindow        :: proc(width, height: c.int, title: cstring) ---
CloseWindow       :: proc() ---
SetTargetFPS      :: proc(fps: c.int) ---
WindowShouldClose :: proc() -> bool ---
BeginDrawing      :: proc() ---
ClearBackground   :: proc(color: Color) ---
EndDrawing        :: proc() ---`,
  },
  'm8-physics': {
    title: 'Frame Time & Input (`vendor/raylib/raylib.odin`)',
    path: 'vendor/raylib/raylib.odin',
    note: 'Always clamp `rl.GetFrameTime()` (e.g. `min(raw_dt, 0.05)`) so dragging the window never explodes physics steps.',
    excerpt: `GetFrameTime :: proc() -> f32 ---
IsKeyPressed :: proc(key: KeyboardKey) -> bool ---
IsKeyDown    :: proc(key: KeyboardKey) -> bool ---
KeyboardKey  :: enum c.int { SPACE = 32, A = 65, D = 68, W = 87, RIGHT = 262, LEFT = 263 }`,
  },
  'm10-camera': {
    title: 'Camera2D & Coordinate Mapping (`vendor/raylib/raylib.odin`)',
    path: 'vendor/raylib/raylib.odin',
    note: '`GetScreenToWorld2D` converts mouse screen pixels into world coordinates regardless of pan or zoom.',
    excerpt: `Camera2D :: struct {
\toffset:   Vector2,
\ttarget:   Vector2,
\trotation: f32,
\tzoom:     f32,
}
GetScreenToWorld2D :: proc(position: Vector2, camera: Camera2D) -> Vector2 ---`,
  },
  'm11-arena': {
    title: 'Virtual Arenas & Implicit Context (`core:mem/virtual`)',
    path: 'core/mem/virtual/arena.odin',
    note: 'Pair `virtual.arena_init_growing(&arena)` with `defer virtual.arena_destroy(&arena)`, and flush `context.temp_allocator` each frame.',
    excerpt: `arena_init_growing :: proc(arena: ^Arena, reserved: uint = DEFAULT_ARENA_GROWING_MINIMUM_BLOCK_SIZE) -> Allocator_Error
arena_allocator    :: proc(arena: ^Arena) -> mem.Allocator
arena_destroy      :: proc(arena: ^Arena)
free_all           :: proc(allocator := context.allocator) // built-in`,
  },
  'm12-finale': {
    title: 'Starter Cartridge Entry (`starter-project/game.odin`)',
    path: 'starter-project/game.odin',
    note: 'Click Launch Raylib in the topbar to compile and open the real native desktop Raylib cartridge with your tuned physics!',
    excerpt: `Entity_Handle :: struct { idx: u32, gen: u32 }
Status_Mask   :: bit_set[Status_Flag; u8]
Game_Screen   :: union #no_nil { Screen_Title, Screen_Playing, Screen_Victory }
sparks: #soa[MAX_SPARKS]Spark`,
  },
};

const $ = (id) => document.getElementById(id);

function escapeHtml(str) {
  return String(str)
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');
}

function safeDocsUrl(url) {
  return typeof url === 'string' && url.startsWith('https://')
    ? url
    : 'https://odin-lang.org/docs/overview/';
}

function renderCodeSpan(inner, interactive) {
  if (interactive) {
    const termId = resolveInlineTermId(inner);
    if (termId) {
      return `<span class="term-inline" role="button" tabindex="0" data-term-id="${escapeHtml(termId)}" title="Click to explain ${inner}">${inner}</span>`;
    }
  }
  return `<code>${inner}</code>`;
}

function formatInlineCode(text, interactive = true) {
  const escaped = escapeHtml(text);
  const len = escaped.length;
  const tokens = [];
  let i = 0;
  let textStart = 0;
  let noMoreDouble = false;
  let noMoreSingle = false;

  const flushText = (end) => {
    if (end > textStart) {
      tokens.push({ type: 'text', val: escaped.slice(textStart, end) });
    }
  };

  while (i < len) {
    if (escaped.charCodeAt(i) === 96) {
      if (!noMoreDouble && i + 1 < len && escaped.charCodeAt(i + 1) === 96) {
        const close = escaped.indexOf('``', i + 2);
        if (close === -1) {
          noMoreDouble = true;
          i += 2;
          continue;
        }
        const inner = escaped.slice(i + 2, close).trim();
        if (inner.length > 0) {
          flushText(i);
          tokens.push({ type: 'code', html: renderCodeSpan(inner, interactive) });
          i = close + 2;
          textStart = i;
          continue;
        }
        i = close + 2;
        continue;
      }
      if (!noMoreSingle) {
        const close = escaped.indexOf('`', i + 1);
        if (close === -1) {
          noMoreSingle = true;
          i += 1;
          continue;
        }
        if (close > i + 1) {
          flushText(i);
          const inner = escaped.slice(i + 1, close);
          tokens.push({ type: 'code', html: renderCodeSpan(inner, interactive) });
          i = close + 1;
          textStart = i;
          continue;
        }
      }
    }
    i += 1;
  }
  flushText(len);

  // Strictly linear O(N) **bold** pass across text & code tokens without string sentinel placeholders
  const out = [];
  let pendingOpenIdx = -1;
  for (const tok of tokens) {
    if (tok.type === 'code') {
      out.push(tok.html);
      continue;
    }
    const s = tok.val;
    let p = 0;
    let segStart = 0;
    while (p < s.length) {
      const ch = s.charCodeAt(p);
      if (ch === 10) {
        if (p > segStart) out.push(s.slice(segStart, p));
        pendingOpenIdx = -1;
        out.push('\n');
        p += 1;
        segStart = p;
      } else if (ch === 42 && p + 1 < s.length && s.charCodeAt(p + 1) === 42) {
        if (p > segStart) out.push(s.slice(segStart, p));
        if (pendingOpenIdx === -1) {
          pendingOpenIdx = out.length;
          out.push('**');
        } else if (out.length > pendingOpenIdx + 1) {
          out[pendingOpenIdx] = '<strong>';
          out.push('</strong>');
          pendingOpenIdx = -1;
        } else {
          out.push('**');
          pendingOpenIdx = -1;
        }
        p += 2;
        segStart = p;
      } else {
        p += 1;
      }
    }
    if (segStart < s.length) out.push(s.slice(segStart));
  }
  return out.join('');
}

// Fast, accurate Odin syntax highlighter (keywords, directives, attributes, types, strings, numbers, comments)
function highlightOdinLine(line) {
  let code = line;
  let comment = '';
  let inStr = false;
  let esc = false;
  for (let i = 0; i < line.length; i++) {
    const ch = line[i];
    if (inStr) {
      if (esc) esc = false;
      else if (ch === '\\') esc = true;
      else if (ch === '"') inStr = false;
    } else {
      if (ch === '"') inStr = true;
      else if (ch === '/' && line[i + 1] === '/') {
        code = line.slice(0, i);
        comment = line.slice(i);
        break;
      }
    }
  }

  const out = [];
  const re =
    /("(?:[^"\\]|\\.)*"|`[^`]*`)|(#\w+|@\([^)]*\))|\b(package|import|proc|struct|enum|union|bit_set|distinct|for|in|not_in|if|else|switch|case|return|defer|break|continue|when|or_return|or_else|map|dynamic|context)\b|\b(bool|string|cstring|int|uint|i32|u32|i64|u64|u8|f32|f64|byte|any|nil|true|false)\b|(-?\b\d+(?:_\d+)*(?:\.\d+)?\b)|\b([A-Za-z_]\w*)\b(?=\s*(?:::|\())/g;
  let last = 0;
  let m;
  while ((m = re.exec(code)) !== null) {
    if (m.index > last) out.push(escapeHtml(code.slice(last, m.index)));
    let cls = 'fn';
    if (m[1]) cls = 'str';
    else if (m[2]) cls = 'dir';
    else if (m[3]) cls = 'kw';
    else if (m[4]) cls = 'type';
    else if (m[5]) cls = 'num';
    out.push(`<span class="tok-${cls}">${escapeHtml(m[0])}</span>`);
    last = re.lastIndex;
  }
  if (last < code.length) out.push(escapeHtml(code.slice(last)));
  if (comment) out.push(`<span class="tok-cm">${escapeHtml(comment)}</span>`);
  return out.join('');
}

function highlightOdinBlock(source) {
  return String(source || '')
    .split('\n')
    .map((line) => highlightOdinLine(line))
    .join('\n') + '\n';
}

function loadSavedState() {
  try {
    const raw = localStorage.getItem(STORAGE_KEY);
    if (!raw) return {};
    return JSON.parse(raw) || {};
  } catch {
    return {};
  }
}

const saved = loadSavedState();

const state = {
  missions: [],
  blueprints: [],
  missionId: saved.missionId || 'm1-wake',
  missionActFilter: 'all', // 'all' | 1..5
  blueprintActFilter: 1, // 1..5 | 'all'
  toastAct: null,
  tab: 'discover', // discover | edit
  selectedLine: -1,
  walkthroughIndex: 0, // 0..N-1 for guided line walkthrough, -1 for Goal
  walkthroughMode: 'step', // 'step' | 'goal' | 'custom'
  liveAlign: { byCurrentLine: new Map(), steps: [], starterLines: new Set(), totalLines: 0 },
  kenjiRawText: '',
  compareOpen: false,
  activeTermId: null,
  typesOpen: false,
  manualCategory: 'All',
  manualQuery: '',
  manualHighlightId: null,
  codes: saved.codes || {},
  preDareCodes: {},
  completed: saved.completed || {},
  quirks: Array.isArray(saved.quirks) ? saved.quirks : [],
  splitPct: typeof saved.splitPct === 'number' ? Math.max(MIN_SPLIT_PCT, Math.min(MAX_SPLIT_PCT, saved.splitPct)) : DEFAULT_SPLIT_PCT,
  muted: !!saved.muted,
  running: false,
  diagnostics: [],
  lastRun: null,
  outputOpen: false,
  activeDrawer: null,
  serverFiles: null,
  serverCache: {},
  activeServerFile: 'main.odin',
  tunedJumpVel: -420,
  tunedGravity: 980,
  tunedStartGold: 120,
  tunedWaveSpeed: 1.0,
  tunedTowerRange: 140.0,
};

// Stage B game-anything compatibility hook
window.__GA__ = {
  version: 1,
  phase: () => state.missionId,
  m2Bounds: () => (stage ? stage.getM2LayoutBounds() : null),
};

const audio = new BrassAudio();
audio.setMuted(state.muted);

let stage = null;

function persist() {
  try {
    localStorage.setItem(
      STORAGE_KEY,
      JSON.stringify({
        missionId: state.missionId,
        codes: state.codes,
        completed: state.completed,
        quirks: state.quirks,
        splitPct: state.splitPct,
        muted: state.muted,
      })
    );
  } catch {
    // Ignore storage quota errors in private contexts
  }
}

function activeMission() {
  return state.missions.find((m) => m.id === state.missionId) || state.missions[0];
}

function currentCode() {
  const m = activeMission();
  if (!m) return '';
  return state.codes[m.id] !== undefined ? state.codes[m.id] : m.starterCode;
}

function refreshLiveAlignment() {
  const m = activeMission();
  if (!m) {
    state.liveAlign = { byCurrentLine: new Map(), steps: [], starterLines: new Set(), totalLines: 0 };
    return state.liveAlign;
  }
  state.liveAlign = alignAnnotationsToBuffer(m.starterCode || '', currentCode(), m.lines || []);
  return state.liveAlign;
}

/* ==================== CLS = 0 SPLIT BENCH ENGINE ==================== */

function applySplitLayout(pct) {
  const clamped = Math.max(MIN_SPLIT_PCT, Math.min(MAX_SPLIT_PCT, pct));
  state.splitPct = clamped;
  document.documentElement.style.setProperty('--split', String(clamped));

  const splitter = $('splitter');
  if (splitter) splitter.setAttribute('aria-valuenow', String(Math.round(clamped)));

  const expanded = clamped >= 54;
  const btnExpand = $('btn-expand');
  if (btnExpand) {
    btnExpand.classList.toggle('on', expanded);
    btnExpand.setAttribute('aria-pressed', expanded ? 'true' : 'false');
    $('expand-lbl').textContent = expanded ? 'Compact Code' : 'Expand Code';
  }

  if (stage) stage.resize();
  updateStepIndicator();
}

function toggleExpandCode() {
  const next = state.splitPct >= 54 ? DEFAULT_SPLIT_PCT : EXPANDED_SPLIT_PCT;
  applySplitLayout(next);
  persist();
  audio.click();
}

function initSplitter() {
  const splitter = $('splitter');
  let dragging = false;

  splitter.addEventListener('pointerdown', (ev) => {
    ev.preventDefault();
    dragging = true;
    splitter.classList.add('dragging');
    splitter.setPointerCapture(ev.pointerId);
  });

  splitter.addEventListener('pointermove', (ev) => {
    if (!dragging) return;
    const rect = $('shell').getBoundingClientRect();
    const usable = Math.max(400, rect.width - 26);
    const rel = ((ev.clientX - rect.left - 8) / usable) * 100;
    applySplitLayout(rel);
  });

  const endDrag = (ev) => {
    if (!dragging) return;
    dragging = false;
    splitter.classList.remove('dragging');
    try {
      splitter.releasePointerCapture(ev.pointerId);
    } catch {}
    persist();
  };
  splitter.addEventListener('pointerup', endDrag);
  splitter.addEventListener('pointercancel', endDrag);

  splitter.addEventListener('keydown', (ev) => {
    const step = ev.shiftKey ? 5 : 2;
    if (ev.key === 'ArrowLeft') {
      ev.preventDefault();
      applySplitLayout(state.splitPct - step);
      persist();
    } else if (ev.key === 'ArrowRight') {
      ev.preventDefault();
      applySplitLayout(state.splitPct + step);
      persist();
    } else if (ev.key === 'Home') {
      ev.preventDefault();
      applySplitLayout(MIN_SPLIT_PCT);
      persist();
    } else if (ev.key === 'End') {
      ev.preventDefault();
      applySplitLayout(MAX_SPLIT_PCT);
      persist();
    } else if (ev.key === 'Enter' || ev.key === ' ') {
      ev.preventDefault();
      toggleExpandCode();
    }
  });
}

/* ==================== STEP RAIL & HOLLERITH CODE EDITOR ==================== */

function updateStepIndicator() {
  const seg = $('step-seg');
  const ind = $('step-indicator');
  const activeBtn = seg && seg.querySelector('button.active');
  if (!ind || !activeBtn) return;
  ind.style.width = `${activeBtn.offsetWidth}px`;
  ind.style.transform = `translate3d(${activeBtn.offsetLeft}px, 0, 0)`;
}

function setTab(tabName, focusEditor = false) {
  state.tab = tabName;
  refreshLiveAlignment();
  const editing = tabName === 'edit';
  $('code-slot').classList.toggle('editing', editing);
  $('tab-discover').classList.toggle('active', !editing);
  $('tab-discover').setAttribute('aria-selected', !editing ? 'true' : 'false');
  $('tab-edit').classList.toggle('active', editing);
  $('tab-edit').setAttribute('aria-selected', editing ? 'true' : 'false');
  updateStepIndicator();
  updateStepperUI();
  if (editing) {
    renderEditorLayer();
    if (focusEditor) $('code-editor').focus();
    if (!state.lastRun && !state.running) {
      const kbd = /Mac|iPhone|iPad/.test(navigator.platform || '') ? '⌘↵' : 'Ctrl↵';
      setStatus('idle', `Ready to edit — press RUN (${kbd}) to test`);
    }
  } else {
    renderDiscoverLines();
    if (!state.lastRun && !state.running) {
      setStatus('idle', 'Walkthrough — click "2 Edit & Run" to edit, or RUN');
    }
  }
}

function errorMapByLine() {
  const map = new Map();
  for (const d of state.diagnostics) {
    if (d.file === 'user.odin' && d.line > 0) {
      if (!map.has(d.line)) map.set(d.line, []);
      map.get(d.line).push(d);
    }
  }
  return map;
}

function isStructuralLine(rawLine) {
  const trimmed = String(rawLine || '').trim();
  return (
    !trimmed ||
    trimmed === '{' ||
    trimmed === '}' ||
    trimmed === '},' ||
    trimmed === ')' ||
    trimmed === '),' ||
    trimmed.startsWith('//')
  );
}

function renderDiscoverLines() {
  const m = activeMission();
  if (!m) return;
  const code = currentCode();
  const lines = code.split('\n');
  const byLine = (state.liveAlign && state.liveAlign.byCurrentLine) || new Map();
  const starterLines = (state.liveAlign && state.liveAlign.starterLines) || null;
  const errMap = errorMapByLine();
  const container = $('code-lines');
  container.innerHTML = '';

  lines.forEach((rawLine, idx) => {
    const lineNum = idx + 1;
    const bound = byLine.get(lineNum);
    const errs = errMap.get(lineNum);
    const row = document.createElement('div');
    row.className = 'cline';
    row.setAttribute('role', 'option');
    row.setAttribute('tabindex', '0');
    row.dataset.line = String(lineNum);
    if (bound) {
      row.classList.add('has-note');
    } else if (!isStructuralLine(rawLine) && !(starterLines && starterLines.has(lineNum))) {
      row.classList.add('user-added');
    }
    if (state.selectedLine === lineNum) row.classList.add('active');
    if (errs) row.classList.add('has-error');

    const dotHtml = errs
      ? '<span class="err-dot" title="Compiler diagnostic on this line"></span>'
      : bound
        ? '<span class="note-dot" title="Click to inspect on bench"></span>'
        : '';

    row.innerHTML = `<span class="cnum">${dotHtml}${lineNum}</span><span class="ccode">${highlightOdinLine(rawLine) || ' '}</span>`;
    row.addEventListener('click', () => selectDiscoverLine(lineNum));
    row.addEventListener('dblclick', () => {
      setTab('edit', true);
      jumpEditorToLine(lineNum);
      syncEditorCursorExplanation(false);
    });
    row.addEventListener('keydown', (ev) => {
      if (ev.key === 'Enter' || ev.key === ' ') {
        ev.preventDefault();
        selectDiscoverLine(lineNum);
      } else if (
        !ev.metaKey &&
        !ev.ctrlKey &&
        !ev.altKey &&
        (ev.key === 'Backspace' || ev.key === 'Delete' || (ev.key.length === 1 && !['m', 'g', 's', 'd', 't'].includes(ev.key.toLowerCase())))
      ) {
        ev.preventDefault();
        setTab('edit', true);
        jumpEditorToLine(lineNum);
        syncEditorCursorExplanation(false);
        audio.click();
      }
    });
    container.appendChild(row);
  });
}

function setEditorCodePreservingUndo(code) {
  const ta = $('code-editor');
  if (!ta || ta.value === code) return;
  ta.focus({ preventScroll: true });
  ta.select();
  let inserted = false;
  try {
    inserted = document.execCommand('insertText', false, code);
  } catch {
    inserted = false;
  }
  if (!inserted || ta.value !== code) {
    ta.value = code;
  }
  ta.setSelectionRange(0, 0);
}

function renderEditorLayer() {
  const code = currentCode();
  const ta = $('code-editor');
  if (ta.value !== code) ta.value = code;
  $('code-highlight').innerHTML = highlightOdinBlock(code);

  const errMap = errorMapByLine();
  const byLine = (state.liveAlign && state.liveAlign.byCurrentLine) || new Map();
  const lineCount = Math.max(1, code.split('\n').length);
  const gutter = $('editor-gutter');
  let html = '';
  for (let i = 1; i <= lineCount; i++) {
    const hasErr = errMap.has(i);
    const hasNote = byLine.has(i);
    const activeCls = state.selectedLine === i ? ' active' : '';
    if (hasErr) {
      html += `<div class="gline gerr${activeCls}" data-line="${i}" title="Click to view Odin error"><span class="err-dot"></span>${i}</div>`;
    } else if (hasNote) {
      html += `<div class="gline gnote${activeCls}" data-line="${i}" title="Click to explain line ${i}"><span class="gnote-dot"></span>${i}</div>`;
    } else {
      html += `<div class="gline${activeCls}" data-line="${i}" title="Click to jump to line ${i}">${i}</div>`;
    }
  }
  gutter.innerHTML = html;
  syncEditorScroll();
  updateResetVisibility();
}

function updateEditorGutterActive(lineNum) {
  const gutter = $('editor-gutter');
  if (!gutter) return;
  gutter.querySelectorAll('.gline').forEach((el) => {
    el.classList.toggle('active', Number(el.dataset.line) === lineNum);
  });
}

function getCursorLine(ta) {
  if (!ta) return 1;
  const pos = typeof ta.selectionStart === 'number' ? ta.selectionStart : 0;
  const before = ta.value.slice(0, pos);
  let line = 1;
  for (let i = 0; i < before.length; i++) {
    if (before.charCodeAt(i) === 10) line += 1;
  }
  return line;
}

function syncEditorScroll() {
  const ta = $('code-editor');
  const pre = $('code-highlight');
  const gutter = $('editor-gutter');
  pre.scrollTop = ta.scrollTop;
  pre.scrollLeft = ta.scrollLeft;
  gutter.scrollTop = ta.scrollTop;
}

function jumpEditorToLine(lineNum) {
  const ta = $('code-editor');
  const lines = ta.value.split('\n');
  let pos = 0;
  for (let i = 0; i < Math.min(lineNum - 1, lines.length); i++) {
    pos += lines[i].length + 1;
  }
  ta.focus();
  ta.setSelectionRange(pos, pos);
  ta.scrollTop = Math.max(0, (lineNum - 4) * 20.15);
  syncEditorScroll();
}

function updateResetVisibility() {
  const m = activeMission();
  if (!m) return;
  const dirty = currentCode() !== m.starterCode;
  $('btn-reset').classList.toggle('hidden-slot', !dirty);
}

function renderObjectiveBar() {
  const m = activeMission();
  const bar = $('objective-bar');
  const lbl = $('objective-badge-lbl');
  const txt = $('objective-text');
  if (!m || !bar || !lbl || !txt) return;

  const passed = !!state.completed[m.id];
  bar.classList.toggle('passed', passed);
  if (passed) {
    lbl.textContent = 'PASSED';
    const idx = state.missions.findIndex((x) => x.id === m.id);
    const nextM = idx >= 0 && idx < state.missions.length - 1 ? state.missions[idx + 1] : null;
    const totalCount = state.missions.length || 27;
    const clearMsg = nextM
      ? `Mission clear! Experiment with extreme values below or click Next: M${nextM.number} →`
      : `All ${totalCount} missions clear! Explore Build It Yourself Blueprints or launch your native Odin apps.`;
    txt.innerHTML = formatInlineCode(clearMsg, true);
    const hintEl = $('stage-hint');
    if (hintEl) {
      hintEl.textContent = nextM
        ? `Mission clear! Try a dare below or click Next: M${nextM.number} →`
        : `All ${totalCount} missions clear! Open Blueprints to keep building!`;
    }
  } else {
    lbl.textContent = 'GOAL';
    txt.innerHTML = formatInlineCode(m.goalSummary || '', true);
  }
}

function updateStepperUI() {
  const steps = (state.liveAlign && state.liveAlign.steps) || [];
  const total = steps.length;
  const mode = state.walkthroughMode;
  const onGoal = mode === 'goal' || total === 0;
  const onCustom = mode === 'custom' && total > 0;
  const idx = state.walkthroughIndex;
  const onLastLine = mode === 'step' && total > 0 && idx >= total - 1;

  const prevBtn = $('btn-step-prev');
  const nextBtn = $('btn-step-next');
  const goalBtn = $('btn-step-goal');
  const posEl = $('step-pos');

  if (prevBtn) {
    if (total === 0) {
      prevBtn.disabled = true;
    } else if (onCustom) {
      prevBtn.disabled = !steps.some((st) => st.currentLineNum < state.selectedLine);
    } else {
      prevBtn.disabled = !onGoal && idx <= 0;
    }
  }
  if (nextBtn) {
    nextBtn.disabled = total === 0;
    nextBtn.classList.toggle('edit-handoff', onLastLine);
    if (onLastLine) {
      if (state.tab === 'edit') {
        nextBtn.textContent = 'Run Code →';
        nextBtn.setAttribute('aria-label', 'Compile and run your Odin code');
      } else {
        nextBtn.textContent = 'Edit Code →';
        nextBtn.setAttribute('aria-label', 'Switch to 2 Edit and Run to edit code');
      }
    } else {
      nextBtn.textContent = 'Next →';
      nextBtn.setAttribute('aria-label', 'Next guided line');
    }
  }
  if (goalBtn) {
    goalBtn.classList.toggle('active', onGoal);
    goalBtn.setAttribute('aria-pressed', onGoal ? 'true' : 'false');
  }
  if (posEl) {
    if (onGoal) {
      posEl.textContent = 'Goal';
    } else if (onCustom) {
      posEl.textContent = `L${state.selectedLine > 0 ? state.selectedLine : 1}`;
    } else {
      posEl.textContent = `Line ${idx + 1}/${total}`;
    }
  }
}

function showWalkthroughStep(index, playSound = false) {
  const m = activeMission();
  if (!m) return;
  const steps = (state.liveAlign && state.liveAlign.steps) || [];
  if (steps.length === 0) {
    showMissionGoal(playSound);
    return;
  }
  const clamped = Math.max(0, Math.min(steps.length - 1, index));
  const bound = steps[clamped];
  state.walkthroughMode = 'step';
  state.walkthroughIndex = clamped;
  state.selectedLine = bound.currentLineNum;
  if (state.tab === 'edit') {
    jumpEditorToLine(bound.currentLineNum);
    updateEditorGutterActive(bound.currentLineNum);
  } else {
    renderDiscoverLines();
    const activeRow = $('code-lines').querySelector('.cline.active');
    if (activeRow) activeRow.scrollIntoView({ block: 'nearest' });
  }
  stage.highlightToy(bound.note.toyId);
  setKenjiSpeech(bound.renderedEnglish, `L${bound.currentLineNum} · ${m.badge}`, bound.compareBridge || '');
  updateStepperUI();
  if (playSound) audio.click();
}

function showMissionGoal(playSound = false) {
  const m = activeMission();
  if (!m) return;
  state.walkthroughMode = 'goal';
  state.walkthroughIndex = -1;
  state.selectedLine = -1;
  if (state.tab === 'edit') {
    updateEditorGutterActive(-1);
  } else {
    renderDiscoverLines();
  }
  const steps = (state.liveAlign && state.liveAlign.steps) || [];
  const firstBridge = steps[0] ? steps[0].compareBridge || '' : m.lines && m.lines[0] ? m.lines[0].compareBridge || '' : '';
  setKenjiSpeech(m.goalSummary, m.badge, firstBridge);
  updateStepperUI();
  if (playSound) audio.click();
}

function explainUnannotatedLine(lineNum, rawLine, playSound = false) {
  state.walkthroughMode = 'custom';
  state.selectedLine = lineNum;
  stage.highlightToy(null);
  const isStructural = isStructuralLine(rawLine);
  const isStarterLine = !!(state.liveAlign && state.liveAlign.starterLines && state.liveAlign.starterLines.has(lineNum));
  let badge;
  let msg;
  if (isStructural) {
    badge = `L${lineNum}`;
    msg = `Line ${lineNum} — blank or structural line. Move to a dotted line or press ← Prev / Next → to walk the lesson.`;
  } else if (isStarterLine) {
    badge = `L${lineNum}`;
    msg = `Line ${lineNum} — supporting starter code. Move to a dotted line or press ← Prev / Next → to walk the lesson.`;
  } else {
    badge = `Custom L${lineNum}`;
    msg = `Custom line (L${lineNum}) — your own Odin code outside the starter walkthrough. Press RUN to test it with the real Odin compiler!`;
  }
  setKenjiSpeech(msg, badge, '');
  updateStepperUI();
  if (playSound) audio.click();
}

function syncEditorCursorExplanation(playSound = false) {
  if (state.tab !== 'edit') return;
  const m = activeMission();
  const ta = $('code-editor');
  if (!m || !ta) return;

  const lineNum = getCursorLine(ta);
  state.selectedLine = lineNum;
  updateEditorGutterActive(lineNum);

  const errs = errorMapByLine().get(lineNum);
  if (errs && errs.length > 0) {
    state.walkthroughMode = 'custom';
    const d = errs[0];
    setKenjiSpeech(`Line ${lineNum}: ${d.tip || d.message}`, `Error L${lineNum}`, '');
    updateStepperUI();
    if (playSound) audio.click();
    return;
  }

  const bound = state.liveAlign && state.liveAlign.byCurrentLine.get(lineNum);
  if (bound) {
    state.walkthroughMode = 'step';
    state.walkthroughIndex = bound.stepIndex;
    stage.highlightToy(bound.note.toyId);
    setKenjiSpeech(bound.renderedEnglish, `L${lineNum} · ${m.badge}`, bound.compareBridge || '');
    updateStepperUI();
    if (playSound) audio.click();
    return;
  }

  const lines = ta.value.split('\n');
  explainUnannotatedLine(lineNum, lines[lineNum - 1] || '', playSound);
}

function selectDiscoverLine(lineNum) {
  const m = activeMission();
  if (!m) return;
  state.selectedLine = lineNum;

  const errs = errorMapByLine().get(lineNum);
  if (errs && errs.length > 0) {
    state.walkthroughMode = 'custom';
    renderDiscoverLines();
    const d = errs[0];
    setKenjiSpeech(`Line ${lineNum}: ${d.tip || d.message}`, `Error L${lineNum}`, '');
    toggleOutputOverlay(true);
    updateStepperUI();
    audio.click();
    return;
  }

  const bound = state.liveAlign && state.liveAlign.byCurrentLine.get(lineNum);
  if (bound) {
    showWalkthroughStep(bound.stepIndex, true);
    return;
  }

  // Strict non-match guarantee: never assign a neighbor annotation to user-added or unannotated lines
  const lines = currentCode().split('\n');
  explainUnannotatedLine(lineNum, lines[lineNum - 1] || '', true);
  renderDiscoverLines();
}

/* ==================== KENJI GUIDE, KEY TERMS, HARNESS & BRASS TERM EXPLAINER ==================== */

function setKenjiSpeech(text, badge, compareBridge = null) {
  state.kenjiRawText = text;
  $('kenji-text').innerHTML = formatInlineCode(text, true);
  if (badge) $('kenji-badge').textContent = badge;
  const cmp = $('compare-note');
  if (compareBridge !== null) {
    cmp.dataset.bridge = compareBridge;
  }
  const activeBridge = cmp.dataset.bridge || '';
  if (state.compareOpen && activeBridge) {
    cmp.innerHTML = `<strong>JS / Go Bridge:</strong> ${formatInlineCode(activeBridge, true)}`;
    cmp.classList.remove('hidden');
  } else {
    cmp.classList.add('hidden');
  }
}

function hasMissionHarness(m) {
  return !!(
    m &&
    ((typeof m.providedTypes === 'string' && m.providedTypes.trim().length > 0) ||
      (typeof m.harnessEntry === 'string' && m.harnessEntry.trim().length > 0))
  );
}

function updateTypesButtonVisibility() {
  const btn = $('btn-types');
  if (!btn) return;
  btn.classList.toggle('hidden-slot', !hasMissionHarness(activeMission()));
}

function renderTypesOverlay() {
  const m = activeMission();
  if (!m) return;
  const hasState = typeof m.providedTypes === 'string' && m.providedTypes.trim().length > 0;
  const hasEntry = typeof m.harnessEntry === 'string' && m.harnessEntry.trim().length > 0;
  const hasNote = typeof m.harnessNote === 'string' && m.harnessNote.trim().length > 0;

  const titleEl = $('types-overlay-title');
  if (titleEl) {
    if (hasState && hasEntry) titleEl.textContent = `M${m.number} · Harness & Provided Types`;
    else if (hasState) titleEl.textContent = `M${m.number} · Provided Types`;
    else titleEl.textContent = `M${m.number} · Harness Entry Point`;
  }

  const noteEl = $('types-overlay-note');
  if (noteEl) {
    noteEl.classList.toggle('hidden', !hasNote);
    if (hasNote) noteEl.innerHTML = formatInlineCode(m.harnessNote, true);
  }

  const secState = $('types-section-state');
  if (secState) {
    secState.classList.toggle('hidden', !hasState);
    if (hasState) $('types-state-code').innerHTML = highlightOdinBlock(m.providedTypes);
  }

  const secEntry = $('types-section-entry');
  if (secEntry) {
    secEntry.classList.toggle('hidden', !hasEntry);
    if (hasEntry) $('types-entry-code').innerHTML = highlightOdinBlock(m.harnessEntry);
  }

  const copyBtn = $('btn-copy-types');
  if (copyBtn) copyBtn.textContent = 'Copy';
}

function toggleTypesOverlay(open) {
  const m = activeMission();
  let next = open !== undefined ? !!open : !state.typesOpen;
  if (next && !hasMissionHarness(m)) next = false;

  if (next) {
    closeTermOverlay();
    closeDrawers();
    renderTypesOverlay();
  }

  state.typesOpen = next;
  const ov = $('types-overlay');
  if (ov) {
    ov.classList.toggle('open', next);
    ov.setAttribute('aria-hidden', next ? 'false' : 'true');
  }
  const btn = $('btn-types');
  if (btn) {
    btn.classList.toggle('on', next);
    btn.setAttribute('aria-expanded', next ? 'true' : 'false');
  }
}

function renderMissionTerms() {
  const m = activeMission();
  const wrap = $('terms-pills');
  if (!wrap) return;
  wrap.innerHTML = '';
  if (!m) return;

  const terms = getMissionTerms(m.id);
  terms.forEach((entry) => {
    const btn = document.createElement('button');
    btn.type = 'button';
    btn.className = 'term-pill' + (state.activeTermId === entry.id ? ' active' : '');
    btn.dataset.termId = entry.id;
    btn.textContent = entry.term;
    btn.title = `${entry.title} — click to explain`;
    btn.addEventListener('click', () => {
      if (state.activeTermId === entry.id) {
        closeTermOverlay();
      } else {
        openTermOverlay(entry.id);
      }
      audio.click();
    });
    wrap.appendChild(btn);
  });
}

function syncTermPillStates() {
  const wrap = $('terms-pills');
  if (!wrap) return;
  wrap.querySelectorAll('.term-pill').forEach((btn) => {
    const active = btn.dataset.termId === state.activeTermId;
    btn.classList.toggle('active', active);
    btn.setAttribute('aria-pressed', active ? 'true' : 'false');
  });
}

function openTermOverlay(termId) {
  const entry = getTermById(termId);
  if (!entry) return;
  toggleTypesOverlay(false);
  state.activeTermId = entry.id;

  $('term-overlay-code').textContent = entry.term;
  $('term-overlay-cat').textContent = entry.category;
  $('term-overlay-title').innerHTML = formatInlineCode(entry.title, false);
  $('term-overlay-meaning').innerHTML = formatInlineCode(entry.meaning, false);
  $('term-overlay-inputs').innerHTML = formatInlineCode(entry.validInputs, false);
  $('term-overlay-example').innerHTML = highlightOdinBlock(entry.example);
  $('term-overlay-gotcha').innerHTML = `<strong>Common Beginner Gotcha:</strong> ${formatInlineCode(entry.gotcha, false)}`;
  $('term-overlay-missions').textContent = `Used in: ${(entry.missions || []).join(', ')}`;
  $('link-term-docs').href = safeDocsUrl(entry.docsUrl);
  $('btn-copy-term-example').textContent = 'Copy';

  const ov = $('term-overlay');
  ov.classList.add('open');
  ov.setAttribute('aria-hidden', 'false');
  syncTermPillStates();
}

function closeTermOverlay() {
  state.activeTermId = null;
  const ov = $('term-overlay');
  if (ov) {
    ov.classList.remove('open');
    ov.setAttribute('aria-hidden', 'true');
  }
  syncTermPillStates();
}

function bindInlineTermClicks(container) {
  if (!container) return;
  container.addEventListener('click', (ev) => {
    const el = ev.target.closest('.term-inline');
    if (!el || !el.dataset.termId) return;
    openTermOverlay(el.dataset.termId);
    audio.click();
  });
  container.addEventListener('keydown', (ev) => {
    if (ev.key !== 'Enter' && ev.key !== ' ') return;
    const el = ev.target.closest('.term-inline');
    if (!el || !el.dataset.termId) return;
    ev.preventDefault();
    openTermOverlay(el.dataset.termId);
    audio.click();
  });
}

function setStatus(kind, msg) {
  $('status-txt').textContent = msg;
  const dot = $('lamp-dot');
  dot.className = 'lamp-dot' + (kind === 'ok' ? ' ok' : kind === 'err' ? ' err' : kind === 'busy' ? ' busy' : '');
}

function toggleOutputOverlay(open) {
  state.outputOpen = open !== undefined ? !!open : !state.outputOpen;
  const ov = $('output-overlay');
  ov.classList.toggle('open', state.outputOpen);
  ov.setAttribute('aria-hidden', state.outputOpen ? 'false' : 'true');
  $('btn-output').setAttribute('aria-expanded', state.outputOpen ? 'true' : 'false');
  $('btn-output').classList.toggle('on', state.outputOpen);
}

function renderOutputOverlay(res) {
  const body = $('output-body');
  const meta = $('output-meta');
  if (!res) {
    meta.textContent = '';
    body.innerHTML = '<div class="stdout-block">Pull RUN (Cmd/Ctrl+Enter) to compile and run your Odin code locally.</div>';
    return;
  }

  meta.textContent = `compile ${res.compileMs}ms · run ${res.runMs}ms`;
  const parts = [];

  if (res.diagnostics && res.diagnostics.length > 0) {
    res.diagnostics.forEach((d) => {
      const loc = d.line > 0 ? `${d.file}(${d.line}:${d.col})` : d.file;
      parts.push(
        `<div class="diag-item" data-jump-line="${d.line || 0}">` +
          `<div class="diag-loc">${escapeHtml(loc)} · ${escapeHtml(d.kind)}</div>` +
          `<div class="diag-msg">${escapeHtml(d.message)}</div>` +
          (d.tip ? `<div class="diag-tip"><strong>Kenji tip:</strong> ${formatInlineCode(d.tip)}</div>` : '') +
        `</div>`
      );
    });
  }

  if (res.stdout && res.stdout.trim().length > 0) {
    parts.push(`<div><div class="stdout-label">Program Output (stdout)</div><pre class="stdout-block">${escapeHtml(res.stdout)}</pre></div>`);
  }

  if (res.stderr && res.stderr.trim().length > 0 && (!res.diagnostics || res.diagnostics.length === 0)) {
    parts.push(`<div><div class="stdout-label">Compiler / Runtime stderr</div><pre class="stdout-block">${escapeHtml(res.stderr)}</pre></div>`);
  }

  if (parts.length === 0) {
    parts.push(`<div class="stdout-block">${escapeHtml(res.kenjiSummary || 'Compiled and executed cleanly with zero errors.')}</div>`);
  }

  body.innerHTML = parts.join('');
  body.querySelectorAll('.diag-item').forEach((el) => {
    el.addEventListener('click', () => {
      const ln = Number(el.dataset.jumpLine || 0);
      if (ln > 0) {
        setTab('edit', true);
        jumpEditorToLine(ln);
      }
    });
  });
}

function renderExperimentPills() {
  const m = activeMission();
  if (!m) return;
  const row = $('try-row');
  row.innerHTML = '';

  // Dares from mission spec (Try Bad Example / Extreme Value)
  const dareCodes = new Set((m.dares || []).map((d) => d.code));
  (m.dares || []).forEach((dare) => {
    const btn = document.createElement('button');
    btn.type = 'button';
    const isActiveDare = currentCode() === dare.code;
    btn.className = 'try-btn' + (isActiveDare ? ' compare-on' : '');
    btn.textContent = dare.label.replace(/`/g, '');
    btn.title = dare.hint;
    btn.addEventListener('click', () => {
      const prev = currentCode();
      if (!dareCodes.has(prev)) {
        state.preDareCodes[m.id] = prev;
      }
      setTab('edit');
      setEditorCodePreservingUndo(dare.code);
      state.codes[m.id] = dare.code;
      persist();
      refreshLiveAlignment();
      renderEditorLayer();
      runCode('run');
    });
    row.appendChild(btn);
  });

  const savedPreDare = state.preDareCodes[m.id];
  if (savedPreDare !== undefined && currentCode() !== savedPreDare) {
    const undoBtn = document.createElement('button');
    undoBtn.type = 'button';
    undoBtn.className = 'try-btn';
    undoBtn.textContent = 'Undo Dare';
    undoBtn.title = 'Restore your code from before trying the dare buttons';
    undoBtn.addEventListener('click', () => {
      setTab('edit');
      setEditorCodePreservingUndo(savedPreDare);
      if (savedPreDare === m.starterCode) {
        delete state.codes[m.id];
      } else {
        state.codes[m.id] = savedPreDare;
      }
      delete state.preDareCodes[m.id];
      state.diagnostics = [];
      persist();
      refreshLiveAlignment();
      renderEditorLayer();
      syncEditorCursorExplanation(false);
      renderExperimentPills();
      toggleOutputOverlay(false);
      setStatus('idle', 'Restored pre-dare code');
      audio.click();
    });
    row.appendChild(undoBtn);
  }

  // Collapsible Compare JS / Go button
  const hasCompare = (m.lines || []).some((ln) => ln.compareBridge);
  if (hasCompare) {
    const cmpBtn = document.createElement('button');
    cmpBtn.type = 'button';
    cmpBtn.className = 'try-btn' + (state.compareOpen ? ' compare-on' : '');
    cmpBtn.textContent = 'Compare JS/Go';
    cmpBtn.addEventListener('click', () => {
      state.compareOpen = !state.compareOpen;
      const cmp = $('compare-note');
      if (!cmp.dataset.bridge && state.walkthroughMode === 'goal' && m.lines && m.lines[0]) {
        cmp.dataset.bridge = m.lines[0].compareBridge || '';
      }
      setKenjiSpeech(state.kenjiRawText || m.goalSummary, null);
      renderExperimentPills();
      audio.click();
    });
    row.appendChild(cmpBtn);
  }

  // Act Finale Blueprint shortcut pill
  const bpForMission = state.blueprints.find((bp) => bp.unlockMissionId === m.id);
  if (bpForMission) {
    const bpBtn = document.createElement('button');
    bpBtn.type = 'button';
    bpBtn.className = 'try-btn' + (state.completed[m.id] ? ' next-btn' : '');
    bpBtn.textContent = `Act ${bpForMission.act} Blueprints`;
    bpBtn.addEventListener('click', () => {
      openBlueprintsDrawer(bpForMission.act);
    });
    row.appendChild(bpBtn);
  }

  // Next Mission button (highlighted once passed)
  const idx = state.missions.findIndex((x) => x.id === m.id);
  if (idx >= 0 && idx < state.missions.length - 1) {
    const nextM = state.missions[idx + 1];
    const nextBtn = document.createElement('button');
    nextBtn.type = 'button';
    nextBtn.className = 'try-btn' + (state.completed[m.id] ? ' next-btn' : '');
    nextBtn.textContent = `Next: M${nextM.number} →`;
    nextBtn.addEventListener('click', () => {
      selectMission(nextM.id);
      audio.click();
    });
    row.appendChild(nextBtn);
  }
}

/* ==================== MISSION SWITCHING & REAL ODIN EXECUTION ==================== */

function selectMission(missionId) {
  const m = state.missions.find((x) => x.id === missionId);
  if (!m) return;
  state.missionId = m.id;
  state.selectedLine = -1;
  state.diagnostics = [];
  state.lastRun = null;
  persist();

  const cleanTitle = (m.title || '').replace(/`/g, '');
  $('topbar-mission-label').textContent = `M${m.number} · ${cleanTitle}`;
  $('stage-title').textContent = `M${m.number} · ${cleanTitle}`;
  $('file-name').textContent = m.fileName;
  $('quirk-counter').textContent = `Quirks ${state.quirks.length}`;

  const isPlayable = m.id === 'm8-physics';
  $('play-pad').classList.toggle('show', isPlayable);
  $('stage-wrap').classList.toggle('has-pad', isPlayable);

  if (m.stageHint) {
    $('stage-hint').textContent = m.stageHint;
  } else {
    $('stage-hint').textContent = `${m.subtitle.replace(/`/g, '')} — pull RUN!`;
  }

  // Context-aware fixed-width Topbar CTA (CLS = 0 across Acts I-V)
  const launchBtn = $('btn-launch-raylib');
  const launchLbl = $('launch-cta-label');
  if (m.act === 1) {
    launchBtn.classList.add('locked');
    if (launchLbl) launchLbl.textContent = 'Launch Raylib';
    launchBtn.title = 'Unlocks in Act II (M7-M12)';
  } else if (m.act === 2) {
    launchBtn.classList.remove('locked');
    if (launchLbl) launchLbl.textContent = 'Launch Raylib';
    launchBtn.title = 'Build & open the real native desktop Catbot \'86 Raylib platformer';
  } else if (m.act === 3) {
    launchBtn.classList.remove('locked');
    if (launchLbl) launchLbl.textContent = 'Launch Tower Defense';
    launchBtn.title = 'Build & open the native Brass Bastion Tower Defense desktop game with your tuned settings';
  } else {
    launchBtn.classList.remove('locked');
    if (launchLbl) launchLbl.textContent = 'Run Starters';
    launchBtn.title = `Open Act ${m.act} Build-It-Yourself Blueprints & starter project commands`;
  }

  const diveBtn = $('btn-source-dive');
  const hasDive = !!(m.sourceDive && m.sourceDive.excerpt) || !!RAYLIB_FALLBACK_DIVES[m.id];
  diveBtn.classList.toggle('dimmed', !hasDive);

  stage.setMission(m.id);
  closeTermOverlay();
  toggleTypesOverlay(false);
  updateTypesButtonVisibility();
  toggleOutputOverlay(false);
  renderOutputOverlay(null);

  refreshLiveAlignment();
  renderObjectiveBar();
  renderMissionTerms();
  renderExperimentPills();
  renderEditorLayer();
  setTab('discover');
  if ((state.liveAlign.steps || []).length > 0) {
    showWalkthroughStep(0, false);
  } else {
    showMissionGoal(false);
  }
}

async function runCode(mode = 'run') {
  const m = activeMission();
  if (!m || state.running) return;

  if (state.tab === 'edit') {
    state.codes[m.id] = $('code-editor').value;
    persist();
    refreshLiveAlignment();
  }
  const code = currentCode();
  state.running = true;
  $('btn-run').disabled = true;
  setStatus('busy', mode === 'check' ? 'Checking with Odin...' : 'Compiling & running with Odin...');
  audio.lever();

  try {
    const resp = await fetch('/_ga-runner/odin', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ missionId: m.id, code, mode }),
    });
    const res = await resp.json();
    state.lastRun = res;
    state.diagnostics = res.diagnostics || [];

    // Record discovered quirks persistently
    if (Array.isArray(res.discoveredReactionIds)) {
      let changed = false;
      for (const qid of res.discoveredReactionIds) {
        if (qid && qid !== 'clean_pass' && !state.quirks.includes(qid)) {
          state.quirks.push(qid);
          changed = true;
        }
      }
      if (changed) {
        $('quirk-counter').textContent = `Quirks ${state.quirks.length}`;
        persist();
      }
    }

    // Track M8 tuned physics for Launch Raylib & M14/M16 tuned stats for Launch Tower Defense
    if (m.id === 'm8-physics' && res.telemetry) {
      if (typeof res.telemetry.jumpVel === 'number' && Number.isFinite(res.telemetry.jumpVel)) {
        state.tunedJumpVel = res.telemetry.jumpVel;
      }
      if (typeof res.telemetry.gravity === 'number' && Number.isFinite(res.telemetry.gravity)) {
        state.tunedGravity = res.telemetry.gravity;
      }
    }
    if (m.id === 'm14-aseprite-towers' && res.telemetry) {
      if (typeof res.telemetry.towerRange === 'number' && Number.isFinite(res.telemetry.towerRange) && res.telemetry.towerRange >= 60 && res.telemetry.towerRange <= 400) {
        state.tunedTowerRange = res.telemetry.towerRange;
      }
    }
    if (m.id === 'm16-economy-upgrades' && res.telemetry) {
      if (typeof res.telemetry.startGold === 'number' && Number.isFinite(res.telemetry.startGold) && res.telemetry.startGold > 0) {
        state.tunedStartGold = Math.round(Math.max(40, Math.min(2000, res.telemetry.startGold)));
      }
      if (typeof res.telemetry.speedMult === 'number' && Number.isFinite(res.telemetry.speedMult) && res.telemetry.speedMult > 0) {
        state.tunedWaveSpeed = Math.max(0.5, Math.min(4.0, res.telemetry.speedMult));
      }
      if (typeof res.telemetry.towerRange === 'number' && Number.isFinite(res.telemetry.towerRange) && res.telemetry.towerRange > 0) {
        state.tunedTowerRange = Math.max(60, Math.min(400, res.telemetry.towerRange));
      }
    }

    const wasCompleted = !!state.completed[m.id];
    const isCheckMode = mode === 'check' || res.phase === 'check';
    if (!isCheckMode && res.passed) {
      state.completed[m.id] = true;
      persist();
      const actBp = state.blueprints.find((bp) => bp.unlockMissionId === m.id);
      if (actBp && !wasCompleted) {
        showActCompleteToast(actBp);
      }
    }

    if (!isCheckMode) {
      const primaryAnim = stage.applyRunResult(m.id, res);
      audio.playForReaction(primaryAnim, !!res.passed);
    } else if (res.diagnostics && res.diagnostics.length > 0) {
      const primaryAnim = stage.applyRunResult(m.id, res);
      audio.playForReaction(primaryAnim, false);
    }

    renderOutputOverlay(res);
    renderDiscoverLines();
    renderEditorLayer();
    renderObjectiveBar();
    renderExperimentPills();

    if (res.phase === 'compile' && (!res.ok || !res.passed)) {
      setStatus('err', `Odin found ${state.diagnostics.length || 1} compile issue(s)`);
      const firstDiag = state.diagnostics[0];
      const msg = firstDiag && firstDiag.tip ? firstDiag.tip : res.kenjiSummary;
      setKenjiSpeech(msg, 'Compiler Tip');
      toggleOutputOverlay(true);
    } else if (res.timedOut) {
      setStatus('err', 'Steam governor tripped at 2.5s');
      setKenjiSpeech(res.kenjiSummary, '2.5s Guard');
      toggleOutputOverlay(true);
    } else if (isCheckMode && res.ok) {
      setStatus('ok', `Odin check clean (${res.compileMs}ms)`);
      setKenjiSpeech('Syntax and types look solid! Pull RUN to execute on the workbench.', 'Check OK');
    } else if (isCheckMode) {
      setStatus('err', `Odin found ${state.diagnostics.length || 1} check issue(s)`);
      const firstDiag = state.diagnostics[0];
      const msg = firstDiag && firstDiag.tip ? firstDiag.tip : res.kenjiSummary;
      setKenjiSpeech(msg, 'Compiler Tip');
      toggleOutputOverlay(true);
    } else if (res.passed) {
      setStatus('ok', `Passed · ${res.compileMs + res.runMs}ms`);
      const bark = res.reactions && res.reactions[0] ? res.reactions[0].kenjiLine : res.kenjiSummary;
      setKenjiSpeech(bark, 'Mission Clear');
    } else {
      const firstR = res.reactions && res.reactions[0];
      setStatus('err', firstR ? firstR.title : 'Not quite yet — inspect & tweak');
      setKenjiSpeech(firstR ? firstR.kenjiLine : res.kenjiSummary, firstR ? firstR.title : 'Workshop Note');
      if (res.diagnostics && res.diagnostics.length > 0) toggleOutputOverlay(true);
    }
  } catch (err) {
    setStatus('err', 'Could not reach Odin server');
    setKenjiSpeech(`Connection snag: ${err.message}`, 'Server');
  } finally {
    state.running = false;
    $('btn-run').disabled = false;
  }
}

async function handleTopbarCtaClick() {
  const m = activeMission();
  if (!m) return;
  if (m.act === 1) {
    setKenjiSpeech('Native desktop launches unlock in Act II (Raylib Platformer) and Act III (Brass Bastion Tower Defense). Jump there anytime via Mission Map (M)!', 'Acts II-III');
    audio.click();
    return;
  }
  if (m.act >= 4) {
    openBlueprintsDrawer(m.act);
    return;
  }
  if (m.act === 3) {
    await launchNativeTowerDefense(m);
    return;
  }
  await launchNativeRaylib(m);
}

async function launchNativeRaylib(m) {
  setStatus('busy', 'Compiling native Raylib cartridge...');
  audio.lever();
  try {
    const resp = await fetch('/api/launch-raylib', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        missionId: m.id,
        jumpVel: state.tunedJumpVel,
        gravity: state.tunedGravity,
      }),
    });
    const data = await resp.json();
    if (data.ok) {
      setStatus('ok', `Raylib launched (PID ${data.pid})`);
      setKenjiSpeech(
        `Native desktop cartridge launched with JUMP_VEL=${Math.round(data.jumpVel)} and GRAVITY=${Math.round(data.gravity)}!`,
        'Native Raylib'
      );
      audio.chirp();
    } else {
      setStatus('err', 'Raylib launch failed');
      setKenjiSpeech(data.message || data.error || 'Could not launch native Raylib window.', 'Launch Error');
      audio.buzz();
    }
  } catch (err) {
    setStatus('err', 'Launch request failed');
    setKenjiSpeech(`Launch request failed: ${err.message}`, 'Error');
  }
}

async function launchNativeTowerDefense(m) {
  setStatus('busy', 'Compiling Brass Bastion Tower Defense...');
  audio.lever();
  try {
    const resp = await fetch('/api/launch-tower-defense', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        missionId: m.id,
        startGold: state.tunedStartGold,
        waveSpeed: state.tunedWaveSpeed,
        towerRange: state.tunedTowerRange,
      }),
    });
    const data = await resp.json();
    if (data.ok) {
      setStatus('ok', `Tower Defense launched (PID ${data.pid})`);
      setKenjiSpeech(
        `Brass Bastion Tower Defense launched with START_GOLD=${data.startGold}g, WAVE_SPEED=${Number(data.waveSpeed).toFixed(1)}x, TOWER_RANGE=${Math.round(data.towerRange)}px!`,
        'Tower Defense'
      );
      audio.chirp();
    } else {
      setStatus('err', 'Tower Defense launch failed');
      setKenjiSpeech(data.message || data.error || 'Could not launch native Tower Defense window.', 'Launch Error');
      audio.buzz();
    }
  } catch (err) {
    setStatus('err', 'Launch request failed');
    setKenjiSpeech(`Launch request failed: ${err.message}`, 'Error');
  }
}

function showActCompleteToast(bp) {
  const toast = $('act-complete-toast');
  if (!toast || !bp) return;
  state.toastAct = bp.act;
  $('act-toast-kicker').textContent = `ACT ${bp.act} COMPLETE · BUILD IT YOURSELF`;
  $('act-toast-msg').textContent = bp.kenjiCongrats || `You cleared ${bp.actTitle}! Ready for 3 standalone extension projects?`;
  toast.classList.add('open');
  toast.setAttribute('aria-hidden', 'false');
}

function hideActCompleteToast() {
  const toast = $('act-complete-toast');
  if (!toast) return;
  toast.classList.remove('open');
  toast.setAttribute('aria-hidden', 'true');
}

/* ==================== SLIDE-OVER DRAWERS (M, G, S, D) ==================== */

function closeDrawers() {
  const activeEl = document.activeElement;
  if (activeEl && typeof activeEl.closest === 'function' && activeEl.closest('.drawer')) {
    activeEl.blur();
  }
  state.activeDrawer = null;
  $('drawer-backdrop').classList.remove('open');
  ['drawer-missions', 'drawer-blueprints', 'drawer-manual', 'drawer-server', 'drawer-dive'].forEach((id) => {
    const el = $(id);
    if (!el) return;
    el.classList.remove('open');
    el.setAttribute('aria-hidden', 'true');
  });
  $('btn-mission-map').classList.remove('active');
  $('btn-manual').classList.remove('active');
  $('btn-server-source').classList.remove('active');
  $('btn-source-dive').classList.remove('active');
}

function openBlueprintsDrawer(actFilter = null) {
  if (actFilter !== null) {
    state.blueprintActFilter = actFilter;
  } else {
    const m = activeMission();
    state.blueprintActFilter = m ? m.act : 1;
  }
  hideActCompleteToast();
  openDrawer('blueprints');
}

function openDrawer(kind, focusTermId = null) {
  if (state.activeDrawer === kind && !focusTermId && kind !== 'blueprints') {
    closeDrawers();
    return;
  }
  closeDrawers();
  closeTermOverlay();
  toggleTypesOverlay(false);
  state.activeDrawer = kind;
  $('drawer-backdrop').classList.add('open');

  if (kind === 'missions') {
    renderMissionActTabs();
    renderMissionMap();
    $('drawer-missions').classList.add('open');
    $('drawer-missions').setAttribute('aria-hidden', 'false');
    $('btn-mission-map').classList.add('active');
    requestAnimationFrame(() => updateActTabIndicator('mission-act-list', 'mission-act-indicator'));
  } else if (kind === 'blueprints') {
    renderBlueprintActTabs();
    renderBlueprintsBody();
    $('drawer-blueprints').classList.add('open');
    $('drawer-blueprints').setAttribute('aria-hidden', 'false');
    requestAnimationFrame(() => updateActTabIndicator('blueprint-act-list', 'blueprint-act-indicator'));
  } else if (kind === 'manual') {
    if (focusTermId) {
      state.manualCategory = 'All';
      state.manualQuery = '';
      state.manualHighlightId = focusTermId;
      $('manual-search').value = '';
    } else {
      state.manualHighlightId = null;
    }
    renderManualCategories();
    renderManualEntries();
    $('drawer-manual').classList.add('open');
    $('drawer-manual').setAttribute('aria-hidden', 'false');
    $('btn-manual').classList.add('active');
    requestAnimationFrame(() => {
      updateManualCatIndicator();
      if (focusTermId) {
        const card = $('manual-body').querySelector(`[data-manual-term="${focusTermId}"]`);
        if (card) card.scrollIntoView({ behavior: 'auto', block: 'start' });
      } else {
        $('manual-search').focus();
      }
    });
  } else if (kind === 'server') {
    $('drawer-server').classList.add('open');
    $('drawer-server').setAttribute('aria-hidden', 'false');
    $('btn-server-source').classList.add('active');
    loadServerSourceList();
  } else if (kind === 'dive') {
    renderSourceDive();
    $('drawer-dive').classList.add('open');
    $('drawer-dive').setAttribute('aria-hidden', 'false');
    $('btn-source-dive').classList.add('active');
  }
  audio.click();
}

function updateManualCatIndicator() {
  const list = $('manual-cat-list');
  const ind = $('manual-cat-indicator');
  const activeBtn = list && list.querySelector('.manual-cat-btn.active');
  if (!ind || !activeBtn) return;
  ind.style.width = `${activeBtn.offsetWidth}px`;
  ind.style.transform = `translate3d(${activeBtn.offsetLeft}px, 0, 0)`;
}

function renderManualCategories() {
  const list = $('manual-cat-list');
  if (!list) return;
  if (list.children.length === 0) {
    GLOSSARY_CATEGORIES.forEach((cat) => {
      const btn = document.createElement('button');
      btn.type = 'button';
      btn.role = 'tab';
      btn.className = 'manual-cat-btn';
      btn.dataset.cat = cat;
      btn.textContent = cat;
      btn.addEventListener('click', () => {
        state.manualCategory = cat;
        state.manualHighlightId = null;
        renderManualCategories();
        renderManualEntries(true);
        updateManualCatIndicator();
        audio.click();
      });
      list.appendChild(btn);
    });
  }
  list.querySelectorAll('.manual-cat-btn').forEach((btn) => {
    const active = btn.dataset.cat === state.manualCategory;
    btn.classList.toggle('active', active);
    btn.setAttribute('aria-selected', active ? 'true' : 'false');
  });
  updateManualCatIndicator();
}

function scoreManualEntry(entry, q) {
  if (!q) return 0;
  const term = entry.term.toLowerCase();
  const title = entry.title.toLowerCase();
  const aliases = (entry.aliases || []).map((a) => a.toLowerCase());
  if (term === q) return 100;
  if (aliases.includes(q)) return 90;
  if (term.startsWith(q)) return 80;
  if (term.includes(q)) return 70;
  if (title.includes(q)) return 55;
  if ((entry.missions || []).some((m) => m.toLowerCase() === q)) return 50;
  if (entry.meaning.toLowerCase().includes(q) || entry.validInputs.toLowerCase().includes(q)) return 30;
  return 10;
}

function renderManualEntries(resetScroll = false) {
  const body = $('manual-body');
  const countEl = $('manual-count');
  if (!body) return;
  const q = state.manualQuery.trim().toLowerCase();

  const matches = GLOSSARY_TERMS.filter((entry) => {
    if (state.manualCategory !== 'All' && entry.category !== state.manualCategory) {
      return false;
    }
    if (!q) return true;
    const haystack = [
      entry.term,
      entry.title,
      entry.category,
      entry.meaning,
      entry.validInputs,
      entry.example,
      entry.gotcha,
      ...(entry.missions || []),
      ...(entry.aliases || []),
    ]
      .join(' ')
      .toLowerCase();
    return haystack.includes(q);
  });

  if (q) {
    matches.sort((a, b) => scoreManualEntry(b, q) - scoreManualEntry(a, q));
  }

  if (countEl) {
    countEl.textContent = `${matches.length} ${matches.length === 1 ? 'term' : 'terms'}`;
  }

  if (matches.length === 0) {
    body.innerHTML =
      `<div class="manual-empty">No Odin terms matched <strong>${escapeHtml(state.manualQuery)}</strong> in ${escapeHtml(state.manualCategory)}. Try switching to <strong>All</strong> or searching <code>proc</code>, <code>f32</code>, or <code>defer</code>.</div>`;
    if (resetScroll) body.scrollTop = 0;
    return;
  }

  body.innerHTML = matches
    .map((entry) => {
      const hl = state.manualHighlightId === entry.id ? ' highlighted' : '';
      return (
        `<article class="manual-entry${hl}" data-manual-term="${entry.id}">` +
          `<div class="manual-entry-head">` +
            `<div class="manual-entry-title-group">` +
              `<span class="term-code-pill">${escapeHtml(entry.term)}</span>` +
              `<span class="term-cat-tag">${escapeHtml(entry.category)}</span>` +
              `<h3 class="manual-entry-title">${formatInlineCode(entry.title, false)}</h3>` +
            `</div>` +
            `<button type="button" class="mini-btn" data-copy-term="${entry.id}">Copy</button>` +
          `</div>` +
          `<p class="manual-entry-copy">${formatInlineCode(entry.meaning, false)}</p>` +
          `<p class="manual-entry-copy"><strong>Valid inputs:</strong> ${formatInlineCode(entry.validInputs, false)}</p>` +
          `<pre class="term-code-pre">${highlightOdinBlock(entry.example)}</pre>` +
          `<div class="term-gotcha"><strong>Gotcha:</strong> ${formatInlineCode(entry.gotcha, false)}</div>` +
          `<div class="manual-entry-meta">` +
            `<span class="term-missions">Missions: ${escapeHtml((entry.missions || []).join(', '))}</span>` +
            `<a class="mini-btn term-docs-link" href="${escapeHtml(safeDocsUrl(entry.docsUrl))}" target="_blank" rel="noopener noreferrer">` +
              `<span>Official Odin Docs</span>` +
              `<svg width="12" height="12" viewBox="0 0 16 16" fill="none" aria-hidden="true"><path d="M6 3h7v7M13 3L6.5 9.5" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/></svg>` +
            `</a>` +
          `</div>` +
        `</article>`
      );
    })
    .join('');

  if (resetScroll) body.scrollTop = 0;

  body.querySelectorAll('[data-copy-term]').forEach((btn) => {
    btn.addEventListener('click', () => {
      const entry = getTermById(btn.dataset.copyTerm);
      if (!entry) return;
      copyTextWithFeedback(entry.example, btn);
    });
  });
}

function copyTextWithFeedback(text, btn) {
  if (!btn.dataset.origLabel) {
    btn.dataset.origLabel = btn.textContent;
  }
  const original = btn.dataset.origLabel;
  const done = () => {
    if (btn._copyTimer) clearTimeout(btn._copyTimer);
    btn.textContent = 'Copied';
    btn._copyTimer = setTimeout(() => {
      btn.textContent = original;
      btn._copyTimer = null;
    }, 1200);
  };
  if (navigator.clipboard && navigator.clipboard.writeText) {
    navigator.clipboard.writeText(text).then(done, done);
  } else {
    done();
  }
}

const ACT_GROUPS = [
  { act: 1, short: 'Act I', title: 'Act I · Pure Odin From Line 0', sub: 'M1-M6 · Packages, types, loops, pointers, slices & zero-leak memory' },
  { act: 2, short: 'Act II', title: 'Act II · Raylib Game Dev & Native Cartridge', sub: 'M7-M12 · 60 FPS loop, physics, sprites, Camera2D, arenas & #soa' },
  { act: 3, short: 'Act III', title: 'Act III · Brass Bastion Tower Defense', sub: 'M13-M17 · Flow-field BFS, Aseprite JSON, {idx,gen}, upgrades & OOM tests' },
  { act: 4, short: 'Act IV', title: 'Act IV · Concurrency: Basic to Advanced', sub: 'M18-M22 · Threads, sync.guard, channels, worker pool, CAS & 503 backpressure' },
  { act: 5, short: 'Act V', title: 'Act V · Production REST API Server', sub: 'M23-M27 · HTTP framing, router arena, JSON contracts, HMAC, rate limit & :0 ops' },
];

function updateActTabIndicator(listId, indicatorId) {
  const list = $(listId);
  const ind = $(indicatorId);
  const activeBtn = list && list.querySelector('.act-tab-btn.active');
  if (!ind || !activeBtn) return;
  ind.style.width = `${activeBtn.offsetWidth}px`;
  ind.style.transform = `translate3d(${activeBtn.offsetLeft}px, 0, 0)`;
}

function renderMissionActTabs() {
  const list = $('mission-act-list');
  if (!list) return;
  if (list.children.length === 0) {
    const items = [{ value: 'all', label: 'All (27)' }, ...ACT_GROUPS.map((g) => ({ value: g.act, label: g.short }))];
    items.forEach((it) => {
      const btn = document.createElement('button');
      btn.type = 'button';
      btn.role = 'tab';
      btn.className = 'act-tab-btn';
      btn.dataset.act = String(it.value);
      btn.textContent = it.label;
      btn.addEventListener('click', () => {
        state.missionActFilter = it.value;
        renderMissionActTabs();
        renderMissionMap();
        updateActTabIndicator('mission-act-list', 'mission-act-indicator');
        audio.click();
      });
      list.appendChild(btn);
    });
  }
  const activeVal = String(state.missionActFilter);
  list.querySelectorAll('.act-tab-btn').forEach((btn) => {
    const active = btn.dataset.act === activeVal;
    btn.classList.toggle('active', active);
    btn.setAttribute('aria-selected', active ? 'true' : 'false');
  });
  updateActTabIndicator('mission-act-list', 'mission-act-indicator');
}

function renderMissionMap() {
  const body = $('mission-map-body');
  const totalCount = state.missions.length || 27;
  const doneCount = state.missions.filter((m) => state.completed[m.id]).length;
  $('drawer-missions-sub').textContent = `${doneCount}/${totalCount} completed · ${state.quirks.length} Workshop Quirks discovered · Auto-saved locally`;

  const visibleActs = state.missionActFilter === 'all'
    ? ACT_GROUPS
    : ACT_GROUPS.filter((g) => g.act === state.missionActFilter);

  body.innerHTML = '';
  visibleActs.forEach((group) => {
    const sec = document.createElement('section');
    const head = document.createElement('div');
    head.className = 'act-heading';
    head.innerHTML = `<div><h3>${escapeHtml(group.title)}</h3><span>${escapeHtml(group.sub)}</span></div>`;

    const bpForAct = state.blueprints.find((b) => b.act === group.act);
    if (bpForAct) {
      const right = document.createElement('div');
      right.className = 'act-heading-right';
      const bpBtn = document.createElement('button');
      bpBtn.type = 'button';
      bpBtn.className = 'mini-btn';
      bpBtn.textContent = `Blueprints (${(bpForAct.projects || []).length})`;
      bpBtn.addEventListener('click', () => openBlueprintsDrawer(group.act));
      right.appendChild(bpBtn);
      head.appendChild(right);
    }
    sec.appendChild(head);

    const grid = document.createElement('div');
    grid.className = 'mission-list';

    state.missions
      .filter((m) => m.act === group.act)
      .forEach((m) => {
        const btn = document.createElement('button');
        btn.type = 'button';
        btn.className = 'mission-item' + (m.id === state.missionId ? ' current' : '');
        const done = !!state.completed[m.id];
        const statusMarkup = done
          ? '<span class="stamp-done"><svg width="12" height="12" viewBox="0 0 16 16" fill="none"><path d="M3 8.5l3.2 3.2L13 4.8" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/></svg>Cleared</span>'
          : `<span>${m.minutes} min</span>`;
        btn.innerHTML =
          `<div class="mission-item-top"><span>M${m.number} · ${escapeHtml(m.fileName)}</span>${statusMarkup}</div>` +
          `<div class="mission-item-title">${escapeHtml((m.title || '').replace(/`/g, ''))}</div>` +
          `<div class="mission-item-sub">${escapeHtml(m.subtitle.replace(/`/g, ''))}</div>`;
        btn.addEventListener('click', () => {
          selectMission(m.id);
          closeDrawers();
          audio.click();
        });
        grid.appendChild(btn);
      });

    sec.appendChild(grid);
    body.appendChild(sec);
  });
}

function renderBlueprintActTabs() {
  const list = $('blueprint-act-list');
  if (!list) return;
  const totalProjects = state.blueprints.reduce((sum, bp) => sum + ((bp.projects || []).length), 0);
  if (list.children.length === 0) {
    const items = [
      ...ACT_GROUPS.map((g) => ({ value: g.act, label: g.short })),
      { value: 'all', label: `All (${totalProjects || 15})` },
    ];
    items.forEach((it) => {
      const btn = document.createElement('button');
      btn.type = 'button';
      btn.role = 'tab';
      btn.className = 'act-tab-btn';
      btn.dataset.bpAct = String(it.value);
      btn.textContent = it.label;
      btn.addEventListener('click', () => {
        state.blueprintActFilter = it.value;
        renderBlueprintActTabs();
        renderBlueprintsBody();
        updateActTabIndicator('blueprint-act-list', 'blueprint-act-indicator');
        audio.click();
      });
      list.appendChild(btn);
    });
  } else {
    const allBtn = list.querySelector('.act-tab-btn[data-bp-act="all"]');
    if (allBtn) allBtn.textContent = `All (${totalProjects || 15})`;
  }
  const activeVal = String(state.blueprintActFilter);
  list.querySelectorAll('.act-tab-btn').forEach((btn) => {
    const active = btn.dataset.bpAct === activeVal;
    btn.classList.toggle('active', active);
    btn.setAttribute('aria-selected', active ? 'true' : 'false');
  });
  updateActTabIndicator('blueprint-act-list', 'blueprint-act-indicator');
}

function renderBlueprintsBody() {
  const body = $('blueprints-body');
  if (!body) return;
  const visible = state.blueprintActFilter === 'all'
    ? state.blueprints
    : state.blueprints.filter((bp) => bp.act === state.blueprintActFilter);

  const totalProjects = state.blueprints.reduce((sum, bp) => sum + ((bp.projects || []).length), 0);
  $('drawer-blueprints-sub').textContent = `${totalProjects} hands-on projects across Acts I-V · 20-45 min each`;

  body.innerHTML = '';
  visible.forEach((bp) => {
    const sec = document.createElement('section');
    const unlocked = !!state.completed[bp.unlockMissionId];
    const banner = document.createElement('div');
    banner.className = 'bp-congrats' + (unlocked ? ' unlocked' : '');
    banner.innerHTML =
      `<div class="bp-congrats-title">${escapeHtml(bp.actTitle)}${unlocked ? ' · Act Complete' : ''}</div>` +
      `<p class="bp-congrats-copy">${formatInlineCode(bp.kenjiCongrats || '', false)}</p>`;
    sec.appendChild(banner);

    const grid = document.createElement('div');
    grid.className = 'bp-grid';
    grid.style.marginTop = '12px';

    (bp.projects || []).forEach((proj) => {
      const diffCls = 'diff-' + String(proj.difficulty || 'warmup').toLowerCase();
      const card = document.createElement('article');
      card.className = 'bp-card';
      card.dataset.blueprintId = proj.id;

      const stepsHtml = (proj.steps || []).map((st) => `<li>${formatInlineCode(st, false)}</li>`).join('');
      card.innerHTML =
        `<div class="bp-card-head">` +
          `<h3 class="bp-card-title">${escapeHtml(proj.title)}</h3>` +
          `<div class="bp-badges">` +
            `<span class="bp-badge ${diffCls}">${escapeHtml(proj.difficulty)}</span>` +
            `<span class="bp-badge">${proj.minutes} min</span>` +
            `<span class="bp-badge">${escapeHtml(proj.starterDir)}</span>` +
          `</div>` +
        `</div>` +
        `<p class="bp-pitch">${formatInlineCode(proj.pitch || '', false)}</p>` +
        `<ol class="bp-steps">${stepsHtml}</ol>` +
        `<div class="bp-cmd-row">` +
          `<code class="bp-cmd">${escapeHtml(proj.verifyCmd || '')}</code>` +
          `<button type="button" class="mini-btn" data-copy-cmd="${escapeHtml(proj.verifyCmd || '')}">Copy Cmd</button>` +
        `</div>`;
      grid.appendChild(card);
    });

    sec.appendChild(grid);
    body.appendChild(sec);
  });

  body.querySelectorAll('[data-copy-cmd]').forEach((btn) => {
    btn.addEventListener('click', () => {
      copyTextWithFeedback(btn.dataset.copyCmd || '', btn);
      audio.click();
    });
  });
}

async function loadServerSourceList() {
  const tabsEl = $('server-source-tabs');
  if (!state.serverFiles) {
    $('server-source-code').textContent = 'Loading Odin server files...';
    const resp = await fetch('/api/server-source');
    const data = await resp.json();
    state.serverFiles = data.files || [];
  }

  tabsEl.innerHTML = '';
  state.serverFiles.forEach((f) => {
    const btn = document.createElement('button');
    btn.type = 'button';
    btn.role = 'tab';
    btn.className = 'source-tab' + (f.name === state.activeServerFile ? ' active' : '');
    btn.textContent = f.name;
    btn.addEventListener('click', () => loadServerSourceFile(f.name));
    tabsEl.appendChild(btn);
  });

  await loadServerSourceFile(state.activeServerFile || (state.serverFiles[0] && state.serverFiles[0].name));
}

async function loadServerSourceFile(name) {
  if (!name) return;
  state.activeServerFile = name;
  $('server-source-tabs')
    .querySelectorAll('.source-tab')
    .forEach((b) => b.classList.toggle('active', b.textContent === name));

  let fileData = state.serverCache[name];
  if (!fileData) {
    $('server-source-code').textContent = `Fetching server/${name}...`;
    const resp = await fetch(`/api/server-source?file=${encodeURIComponent(name)}`);
    fileData = await resp.json();
    state.serverCache[name] = fileData;
  }

  $('server-source-meta').textContent = `server/${fileData.name} · ${fileData.title || ''} (${fileData.lineCount || 0} lines)`;
  $('server-source-concept').textContent = fileData.conceptTag || '';
  $('server-source-code').innerHTML = highlightOdinBlock(fileData.content || '');
  $('server-source-code').scrollTop = 0;
}

function renderSourceDive() {
  const m = activeMission();
  const body = $('source-dive-body');
  const dive = (m && m.sourceDive && m.sourceDive.excerpt ? m.sourceDive : null) || (m && RAYLIB_FALLBACK_DIVES[m.id]);

  if (!dive) {
    body.innerHTML =
      `<div class="dive-note">Raylib vendor declarations activate on Act II missions (M7-M12). Jump to <strong>M9 · Zoetrope Sprite Slicing</strong> or open <strong>Server Odin (S)</strong> to read the live Odin HTTP server right now!</div>`;
    return;
  }

  body.innerHTML =
    `<div class="dive-note"><strong>${formatInlineCode(dive.title)}</strong><br/>${formatInlineCode(dive.note || '')}</div>` +
    `<div><div class="dive-path">${escapeHtml(dive.path)}</div><pre class="dive-code">${highlightOdinBlock(dive.excerpt)}</pre></div>`;
}

/* ==================== AUDIO TOGGLE & KEYBOARD BINDINGS ==================== */

function syncAudioButton() {
  const btn = $('btn-audio');
  btn.setAttribute('aria-pressed', state.muted ? 'true' : 'false');
  $('icon-audio-on').style.display = state.muted ? 'none' : 'block';
  $('icon-audio-off').style.display = state.muted ? 'block' : 'none';
}

function initEvents() {
  $('btn-mission-map').addEventListener('click', () => openDrawer('missions'));
  $('btn-open-blueprints-from-map').addEventListener('click', () => openBlueprintsDrawer('all'));
  $('btn-back-to-map').addEventListener('click', () => openDrawer('missions'));
  $('btn-act-toast-open').addEventListener('click', () => openBlueprintsDrawer(state.toastAct || 1));
  $('btn-act-toast-dismiss').addEventListener('click', () => {
    hideActCompleteToast();
    audio.click();
  });
  $('btn-manual').addEventListener('click', () => openDrawer('manual'));
  $('btn-server-source').addEventListener('click', () => openDrawer('server'));
  $('btn-source-dive').addEventListener('click', () => openDrawer('dive'));
  $('btn-launch-raylib').addEventListener('click', handleTopbarCtaClick);
  $('drawer-backdrop').addEventListener('click', closeDrawers);
  document.querySelectorAll('[data-close-drawer]').forEach((b) => b.addEventListener('click', closeDrawers));

  // Kenji guided line walkthrough stepper
  $('btn-step-prev').addEventListener('click', () => {
    const steps = (state.liveAlign && state.liveAlign.steps) || [];
    if (steps.length === 0) return;
    if (state.walkthroughMode === 'goal') {
      showWalkthroughStep(steps.length - 1, true);
    } else if (state.walkthroughMode === 'custom') {
      let prevStep = null;
      for (let i = steps.length - 1; i >= 0; i--) {
        if (steps[i].currentLineNum < state.selectedLine) {
          prevStep = steps[i];
          break;
        }
      }
      if (prevStep) showWalkthroughStep(prevStep.stepIndex, true);
      else showWalkthroughStep(0, true);
    } else if (state.walkthroughIndex > 0) {
      showWalkthroughStep(state.walkthroughIndex - 1, true);
    }
  });
  $('btn-step-next').addEventListener('click', () => {
    const steps = (state.liveAlign && state.liveAlign.steps) || [];
    if (steps.length === 0) return;
    if (state.walkthroughMode === 'goal') {
      showWalkthroughStep(0, true);
    } else if (state.walkthroughMode === 'custom') {
      const nextStep = steps.find((st) => st.currentLineNum > state.selectedLine);
      if (nextStep) {
        showWalkthroughStep(nextStep.stepIndex, true);
      } else if (state.tab === 'edit') {
        runCode('run');
      } else {
        setTab('edit', true);
        audio.click();
      }
    } else if (state.walkthroughIndex < steps.length - 1) {
      showWalkthroughStep(state.walkthroughIndex + 1, true);
    } else if (state.tab === 'edit') {
      runCode('run');
    } else {
      setTab('edit', true);
      audio.click();
    }
  });
  $('btn-step-goal').addEventListener('click', () => {
    if (state.walkthroughMode === 'goal') {
      showWalkthroughStep(0, true);
    } else {
      showMissionGoal(true);
    }
  });

  // Clickable inline Odin terms, Harness/Types viewer & Brass Term Explainer controls
  bindInlineTermClicks($('objective-text'));
  bindInlineTermClicks($('kenji-text'));
  bindInlineTermClicks($('compare-note'));
  bindInlineTermClicks($('output-body'));
  bindInlineTermClicks($('types-overlay-note'));
  $('btn-types').addEventListener('click', () => {
    toggleTypesOverlay();
    audio.click();
  });
  $('btn-close-types').addEventListener('click', () => {
    toggleTypesOverlay(false);
    audio.click();
  });
  $('btn-copy-types').addEventListener('click', () => {
    const m = activeMission();
    if (!m) return;
    const combined = [m.providedTypes, m.harnessEntry]
      .filter((part) => typeof part === 'string' && part.trim().length > 0)
      .join('\n\n');
    if (!combined) return;
    copyTextWithFeedback(combined, $('btn-copy-types'));
    audio.click();
  });
  $('btn-close-term').addEventListener('click', () => {
    closeTermOverlay();
    audio.click();
  });
  $('btn-copy-term-example').addEventListener('click', () => {
    const entry = getTermById(state.activeTermId);
    if (!entry) return;
    copyTextWithFeedback(entry.example, $('btn-copy-term-example'));
    audio.click();
  });
  $('btn-open-term-manual').addEventListener('click', () => {
    const termId = state.activeTermId;
    openDrawer('manual', termId);
  });

  // Searchable Field Manual drawer input
  $('manual-search').addEventListener('input', (ev) => {
    state.manualQuery = ev.target.value || '';
    state.manualHighlightId = null;
    renderManualEntries(true);
  });

  $('btn-audio').addEventListener('click', () => {
    state.muted = !state.muted;
    audio.setMuted(state.muted);
    syncAudioButton();
    persist();
    if (!state.muted) audio.click();
  });

  $('btn-expand').addEventListener('click', toggleExpandCode);
  $('btn-check').addEventListener('click', () => runCode('check'));
  $('btn-run').addEventListener('click', () => runCode('run'));
  $('btn-output').addEventListener('click', () => {
    toggleOutputOverlay();
    audio.click();
  });
  $('btn-close-output').addEventListener('click', () => toggleOutputOverlay(false));

  $('btn-reset').addEventListener('click', () => {
    const m = activeMission();
    if (!m) return;
    delete state.codes[m.id];
    delete state.preDareCodes[m.id];
    state.diagnostics = [];
    persist();
    refreshLiveAlignment();
    renderDiscoverLines();
    if (state.tab === 'edit') setEditorCodePreservingUndo(m.starterCode);
    renderEditorLayer();
    if (state.tab === 'edit') {
      syncEditorCursorExplanation(false);
    } else if ((state.liveAlign.steps || []).length > 0) {
      showWalkthroughStep(0, false);
    } else {
      showMissionGoal(false);
    }
    renderExperimentPills();
    setStatus('idle', 'Restored starter code');
    audio.click();
  });

  $('tab-discover').addEventListener('click', () => {
    setTab('discover');
    audio.click();
  });
  $('tab-edit').addEventListener('click', () => {
    setTab('edit', true);
    audio.click();
  });

  const ta = $('code-editor');
  ta.addEventListener('input', () => {
    const m = activeMission();
    if (!m) return;
    state.diagnostics = [];
    state.codes[m.id] = ta.value;
    persist();
    refreshLiveAlignment();
    renderEditorLayer();
    syncEditorCursorExplanation(false);
  });
  ta.addEventListener('click', () => {
    syncEditorCursorExplanation(false);
  });
  ta.addEventListener('keyup', (ev) => {
    if (ev.metaKey || ev.ctrlKey || state.running) return;
    syncEditorCursorExplanation(false);
  });
  ta.addEventListener('scroll', syncEditorScroll);
  ta.addEventListener('keydown', (ev) => {
    if ((ev.metaKey || ev.ctrlKey) && ev.key === 'Enter') {
      ev.preventDefault();
      runCode('run');
      return;
    }
    if ((ev.metaKey || ev.ctrlKey) && ev.key.toLowerCase() === 'e') {
      ev.preventDefault();
      toggleExpandCode();
      return;
    }
    if (ev.key === 'Tab') {
      ev.preventDefault();
      const start = ta.selectionStart;
      const end = ta.selectionEnd;
      const val = ta.value;
      if (ev.shiftKey) {
        const lineStart = val.lastIndexOf('\n', start - 1) + 1;
        if (val[lineStart] === '\t') {
          ta.value = val.slice(0, lineStart) + val.slice(lineStart + 1);
          ta.setSelectionRange(Math.max(lineStart, start - 1), Math.max(lineStart, end - 1));
        }
      } else {
        ta.value = val.slice(0, start) + '\t' + val.slice(end);
        ta.setSelectionRange(start + 1, start + 1);
      }
      ta.dispatchEvent(new Event('input'));
    }
  });

  $('editor-gutter').addEventListener('click', (ev) => {
    const gline = ev.target.closest('.gline');
    if (!gline) return;
    const ln = Number(gline.dataset.line || 0);
    if (ln > 0) {
      jumpEditorToLine(ln);
      syncEditorCursorExplanation(true);
    }
    if (gline.classList.contains('gerr')) {
      toggleOutputOverlay(true);
    }
  });

  // Playable M8 on-stage brass buttons
  const bindHold = (id, dir) => {
    const btn = $(id);
    const on = (ev) => {
      ev.preventDefault();
      stage.setMoveKey(dir, true);
    };
    const off = () => stage.setMoveKey(dir, false);
    btn.addEventListener('pointerdown', on);
    btn.addEventListener('pointerup', off);
    btn.addEventListener('pointerleave', off);
    btn.addEventListener('pointercancel', off);
  };
  bindHold('btn-pad-left', 'left');
  bindHold('btn-pad-right', 'right');
  $('btn-pad-jump').addEventListener('pointerdown', (ev) => {
    ev.preventDefault();
    stage.triggerJump();
  });

  // Global keyboard shortcuts (never steal keys while typing in textarea or search input)
  window.addEventListener('keydown', (ev) => {
    if (ev.key === 'Escape') {
      if (state.activeTermId) {
        closeTermOverlay();
        return;
      }
      if (state.typesOpen) {
        toggleTypesOverlay(false);
        return;
      }
      if (state.activeDrawer) {
        closeDrawers();
        return;
      }
      if (state.outputOpen) {
        toggleOutputOverlay(false);
        return;
      }
      const toast = $('act-complete-toast');
      if (toast && toast.classList.contains('open')) {
        hideActCompleteToast();
        return;
      }
    }

    if ((ev.metaKey || ev.ctrlKey) && ev.key === 'Enter') {
      ev.preventDefault();
      runCode('run');
      return;
    }
    if ((ev.metaKey || ev.ctrlKey) && ev.key.toLowerCase() === 'e') {
      ev.preventDefault();
      toggleExpandCode();
      return;
    }

    const activeTag = document.activeElement ? document.activeElement.tagName : '';
    if (document.activeElement === ta || activeTag === 'INPUT' || activeTag === 'TEXTAREA') return;

    if (ev.metaKey || ev.ctrlKey || ev.altKey) return;

    const k = ev.key.toLowerCase();
    if (k === 'm') {
      ev.preventDefault();
      openDrawer('missions');
      return;
    }
    if (k === 'g') {
      ev.preventDefault();
      openDrawer('manual');
      return;
    }
    if (k === 's') {
      ev.preventDefault();
      openDrawer('server');
      return;
    }
    if (k === 'd') {
      ev.preventDefault();
      openDrawer('dive');
      return;
    }
    if (k === 't') {
      if (hasMissionHarness(activeMission())) {
        ev.preventDefault();
        toggleTypesOverlay();
        audio.click();
      }
      return;
    }

    if (state.missionId === 'm8-physics' && !state.activeDrawer && !state.activeTermId && !state.typesOpen) {
      if (ev.key === 'ArrowLeft' || k === 'a') stage.setMoveKey('left', true);
      if (ev.key === 'ArrowRight' || k === 'd') stage.setMoveKey('right', true);
      if (ev.key === ' ' || ev.key === 'ArrowUp' || k === 'w') {
        ev.preventDefault();
        stage.triggerJump();
      }
    }
  });

  window.addEventListener('keyup', (ev) => {
    const k = ev.key.toLowerCase();
    if (ev.key === 'ArrowLeft' || k === 'a') stage.setMoveKey('left', false);
    if (ev.key === 'ArrowRight' || k === 'd') stage.setMoveKey('right', false);
  });

  window.addEventListener('resize', () => {
    applySplitLayout(state.splitPct);
    if (state.activeDrawer === 'missions') {
      updateActTabIndicator('mission-act-list', 'mission-act-indicator');
    } else if (state.activeDrawer === 'blueprints') {
      updateActTabIndicator('blueprint-act-list', 'blueprint-act-indicator');
    } else if (state.activeDrawer === 'manual') {
      updateManualCatIndicator();
    }
  });
}

/* ==================== BOOTSTRAP ==================== */

async function boot() {
  if (!/Mac|iPhone|iPad/.test(navigator.platform || '')) {
    $('run-kbd').textContent = 'Ctrl↵';
  }
  $('quirk-counter').textContent = `Quirks ${state.quirks.length}`;
  syncAudioButton();
  initSplitter();
  initEvents();

  stage = new BrassDioramaStage($('stage'), {
    onToyClick: (toyId) => {
      const m = activeMission();
      if (!m) return;
      const steps = (state.liveAlign && state.liveAlign.steps) || [];
      const bound = steps.find((st) => st.note && st.note.toyId === toyId);
      if (bound) {
        if (state.tab === 'edit') {
          showWalkthroughStep(bound.stepIndex, true);
        } else {
          setTab('discover');
          showWalkthroughStep(bound.stepIndex, true);
        }
      } else {
        stage.highlightToy(toyId);
        audio.click();
      }
    },
    onStageAudio: (sound) => {
      if (typeof audio[sound] === 'function') audio[sound]();
    },
  });

  applySplitLayout(state.splitPct);

  try {
    const resp = await fetch('/api/missions');
    const payload = await resp.json();
    state.missions = payload.missions || [];
    state.blueprints = payload.blueprints || [];
    if (state.missions.length === 0) {
      setStatus('err', 'No missions returned by server');
      return;
    }
    const targetId = state.missions.some((m) => m.id === state.missionId) ? state.missionId : state.missions[0].id;
    selectMission(targetId);
  } catch (err) {
    setStatus('err', 'Failed to load missions');
    setKenjiSpeech(`Could not load missions from Odin server: ${err.message}`, 'Error');
  }
}

boot();
