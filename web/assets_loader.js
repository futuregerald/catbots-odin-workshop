// Catbot's Odin Workshop — Aseprite Pixel-Art Sprite Sheet Loader & Tag Animator
// Loads /assets/{clockwork_creep,brass_towers,fx_sparks}.{png,json} with crisp nearest-neighbor rendering.

const SHEET_NAMES = ['clockwork_creep', 'brass_towers', 'fx_sparks'];

const sheets = {};
for (const name of SHEET_NAMES) {
  sheets[name] = {
    name,
    img: null,
    meta: null,
    frames: [],
    tagsByName: new Map(),
    loaded: false,
    error: null,
  };
}

let preloadPromise = null;

function buildTagSequence(tag, frameCount) {
  const from = Math.max(0, Math.min(frameCount - 1, tag.from | 0));
  const to = Math.max(from, Math.min(frameCount - 1, tag.to | 0));
  const seq = [];
  if (tag.direction === 'reverse') {
    for (let i = to; i >= from; i--) seq.push(i);
  } else if (tag.direction === 'pingpong' && to > from) {
    for (let i = from; i <= to; i++) seq.push(i);
    for (let i = to - 1; i > from; i--) seq.push(i);
  } else {
    for (let i = from; i <= to; i++) seq.push(i);
  }
  return seq.length > 0 ? seq : [from];
}

function loadImage(src) {
  return new Promise((resolve, reject) => {
    const img = new Image();
    img.decoding = 'async';
    img.onload = () => resolve(img);
    img.onerror = (err) => reject(err || new Error(`Failed to load ${src}`));
    img.src = src;
  });
}

async function loadOneSheet(name) {
  const entry = sheets[name];
  try {
    const [img, jsonResp] = await Promise.all([
      loadImage(`/assets/${name}.png`),
      fetch(`/assets/${name}.json`),
    ]);
    if (!jsonResp.ok) throw new Error(`HTTP ${jsonResp.status} for /assets/${name}.json`);
    const data = await jsonResp.json();
    entry.img = img;
    entry.frames = Array.isArray(data.frames) ? data.frames : [];
    entry.meta = data.meta || {};
    entry.tagsByName.clear();
    const frameTags = (entry.meta && Array.isArray(entry.meta.frameTags)) ? entry.meta.frameTags : [];
    for (const tag of frameTags) {
      const seq = buildTagSequence(tag, entry.frames.length);
      const totalMs = seq.reduce((sum, idx) => sum + Math.max(16, (entry.frames[idx] && entry.frames[idx].duration) || 100), 0);
      entry.tagsByName.set(tag.name, { ...tag, seq, totalMs: Math.max(16, totalMs) });
    }
    entry.loaded = img.complete && img.naturalWidth > 0 && entry.frames.length > 0;
  } catch (err) {
    entry.error = String(err && err.message ? err.message : err);
    entry.loaded = false;
  }
  return entry;
}

export function preloadAsepriteSheets() {
  if (!preloadPromise) {
    preloadPromise = Promise.all(SHEET_NAMES.map((n) => loadOneSheet(n))).then(() => getSheetState());
  }
  return preloadPromise;
}

export function getSheetState() {
  const out = {};
  let readyCount = 0;
  for (const name of SHEET_NAMES) {
    const s = sheets[name];
    const nw = s.img ? s.img.naturalWidth : 0;
    const nh = s.img ? s.img.naturalHeight : 0;
    if (s.loaded && nw > 0) readyCount++;
    out[name] = {
      loaded: s.loaded && nw > 0,
      naturalWidth: nw,
      naturalHeight: nh,
      frameCount: s.frames.length,
      tags: Array.from(s.tagsByName.keys()),
      error: s.error,
    };
  }
  return { readyCount, total: SHEET_NAMES.length, sheets: out };
}

export function getSheet(sheetName) {
  return sheets[sheetName] || null;
}

export function resolveTagFrame(sheetName, tagName, timeMs = 0) {
  const s = sheets[sheetName];
  if (!s || !s.loaded || s.frames.length === 0) return null;
  const tag = s.tagsByName.get(tagName) || Array.from(s.tagsByName.values())[0];
  if (!tag) {
    const f = s.frames[0];
    return { frameIdx: 0, rect: f.frame, duration: f.duration || 100, tagName, seqPos: 0, seqLen: 1 };
  }
  let rem = ((Math.max(0, timeMs) % tag.totalMs) + tag.totalMs) % tag.totalMs;
  for (let i = 0; i < tag.seq.length; i++) {
    const fIdx = tag.seq[i];
    const f = s.frames[fIdx];
    const dur = Math.max(16, (f && f.duration) || 100);
    if (rem < dur || i === tag.seq.length - 1) {
      return { frameIdx: fIdx, rect: f.frame, duration: dur, tagName: tag.name, seqPos: i, seqLen: tag.seq.length, direction: tag.direction };
    }
    rem -= dur;
  }
  const fallbackIdx = tag.seq[0] || 0;
  const ff = s.frames[fallbackIdx];
  return { frameIdx: fallbackIdx, rect: ff.frame, duration: ff.duration || 100, tagName: tag.name, seqPos: 0, seqLen: tag.seq.length, direction: tag.direction };
}

function drawVectorFallback(ctx, sheetName, dx, dy, size) {
  ctx.save();
  ctx.fillStyle = sheetName === 'fx_sparks' ? '#FFD275' : sheetName === 'brass_towers' ? '#4B7E7E' : '#D8A657';
  ctx.strokeStyle = '#18120F';
  ctx.lineWidth = 1.6;
  ctx.beginPath();
  ctx.roundRect(dx + size * 0.16, dy + size * 0.16, size * 0.68, size * 0.68, 5);
  ctx.fill();
  ctx.stroke();
  ctx.restore();
}

export function drawAsepriteTag(ctx, sheetName, tagName, timeMs, dx, dy, scale = 1, opts = {}) {
  const s = sheets[sheetName];
  const size = 32 * scale;
  const drawX = opts.center ? dx - size / 2 : dx;
  const drawY = opts.center ? dy - size / 2 : dy;

  if (!s || !s.loaded || !s.img || s.img.naturalWidth <= 0) {
    drawVectorFallback(ctx, sheetName, drawX, drawY, size);
    return null;
  }

  const resolved = typeof opts.frameOverride === 'number'
    ? { frameIdx: Math.max(0, Math.min(s.frames.length - 1, opts.frameOverride)), rect: s.frames[Math.max(0, Math.min(s.frames.length - 1, opts.frameOverride))].frame }
    : resolveTagFrame(sheetName, tagName, timeMs);
  if (!resolved || !resolved.rect) {
    drawVectorFallback(ctx, sheetName, drawX, drawY, size);
    return null;
  }

  const r = resolved.rect;
  ctx.save();
  ctx.imageSmoothingEnabled = false;
  if (typeof opts.alpha === 'number') ctx.globalAlpha = opts.alpha;
  if (opts.flipX) {
    ctx.translate(drawX + size, drawY);
    ctx.scale(-1, 1);
    ctx.drawImage(s.img, r.x, r.y, r.w, r.h, 0, 0, size, size);
  } else {
    ctx.drawImage(s.img, r.x, r.y, r.w, r.h, drawX, drawY, size, size);
  }
  ctx.restore();
  return resolved;
}

export function drawAsepriteFrameIndex(ctx, sheetName, frameIdx, dx, dy, scale = 1, opts = {}) {
  return drawAsepriteTag(ctx, sheetName, '', 0, dx, dy, scale, { ...opts, frameOverride: frameIdx });
}

if (typeof window !== 'undefined') {
  window.__ODIN_ASSETS__ = { getSheetState, preloadAsepriteSheets };
  preloadAsepriteSheets();
}
