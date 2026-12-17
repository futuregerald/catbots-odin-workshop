// Catbot's Odin Workshop — 60 FPS Brass Diorama Canvas Engine (All 27 Missions · Acts I-V)
import { applyAct3Result, createAct3State, drawAct3Scene, handleAct3Highlight } from '/stage_act3.js';
import { applyAct45Result, createAct45State, drawAct45Scene } from '/stage_act4_5.js';

const PI = Math.PI;
const TAU = PI * 2;
const { sin, cos, min, max, abs, round, hypot, random, sqrt, pow } = Math;

// Locked Direction 3 · Brass Diorama Canvas Palette
const PAL = {
  outline: '#18120F',
  lw: 2,
  wallTop: '#1D1824',
  wallBot: '#2A212E',
  benchTop: '#4F3324',
  benchFront: '#311D14',
  benchLip: '#8C6639',
  shadow: 'rgba(10, 6, 5, 0.46)',
  botBody: '#D8A657',
  botAccent: '#485566',
  trim: '#EBC47D',
  cheek: '#D67C4D',
  eye: '#FFD275',
  crate: '#8E6238',
  tape: '#4B7E7E',
  key: '#E8B85F',
  speaker: '#BA5D3A',
  copier: '#948675',
  basket: '#6E523A',
  wire: '#EBB354',
  wireGlow: '#FFE8A3',
  heart: '#E25E4A',
  bubbleBg: '#F6ECD8',
  bubbleInk: '#241811',
  tagBg: 'rgba(34, 24, 20, 0.94)',
  tagInk: '#F4DEB6',
  platTop: '#C58B3B',
  platBody: '#432F24',
  coin: '#F2BC57',
  ruby: '#E05242',
  emerald: '#59C789',
  frost: '#8ED8F8',
};

export class BrassDioramaStage {
  constructor(canvas, callbacks = {}) {
    this.canvas = canvas;
    this.ctx = canvas.getContext('2d');
    this.onToyClick = callbacks.onToyClick || (() => {});
    this.onStageAudio = callbacks.onStageAudio || (() => {});

    this.w = 640;
    this.h = 460;
    this.dpr = 1;
    this.reducedMotion = window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches;

    this.missionId = 'm1-wake';
    this.activeToyId = null;
    this.hoverId = null;
    this.hits = [];
    this.pointer = { x: 0, y: 0, inside: false };

    // Shared physical diorama dynamics
    this.lampAngle = 0;
    this.lampVel = 0;
    this.lampSparks = [];
    this.shakeT = 0;
    this.shakeMag = 0;
    this.gearSpeed = 1;
    this.tubeLeakAlert = 0; // 0 = calm amber, >0 = ruby leak pulse
    this.particles = [];
    this.dust = Array.from({ length: 14 }, (_, i) => ({
      x: (i * 0.173) % 1,
      y: (i * 0.291) % 0.65,
      r: 1.3 + (i % 3) * 0.65,
      sp: 0.009 + (i % 4) * 0.004,
      ph: i * 1.4,
    }));

    // Per-mission rich state
    this.m1 = { awake: false, speech: '', speechT: 0, bounce: {}, tapeSlide: 0, keySpin: 0, spkRing: 0, mood: 'sleep', jmp: 0, megaT: 0 };
    this.m2 = { fuel: 8, coins: 6, charge: 88, passed: false, frost: false, overflow: false, gears: [], speech: '', speechT: 0 };
    this.m3 = { steps: 4, slow: 1, cruise: 3, turbo: 0, sortedOk: false, overdrive: false, quiet: false, reverse: false, stutter: false, beltPos: 0, steamPuffs: [], speech: '', speechT: 0 };
    this.m4 = { hp: 1, maxHp: 3, phase: 'idle', t: 0, tossed: false, wired: false, supercharged: false, snooze: false, speech: '', hearts: [] };
    this.m5 = { collected: 0, score: 0, hudLabel: 'SCORE: 0', ghostT: 0, passed: false, shower: false, speech: '', speechT: 0 };
    this.m6 = { leaks: 2, leakedBytes: 256, tempLeakedBytes: 128, badFrees: 0, crateCount: 0, trapdoorT: 0, clean: false, speech: '', speechT: 0 };
    this.m7 = { opened: false, closed: false, frames: 0, warnUnclosed: false, stuck: false, fast: false, snapT: 0, speech: '', speechT: 0 };
    this.m8 = {
      jumpVel: -220,
      gravity: 980,
      apex: 0,
      px: 0.22,
      py: 0,
      vx: 0,
      vy: 0,
      grounded: true,
      facing: 1,
      sq: 1,
      keys: { l: false, r: false },
      coins: [
        { rx: 0.27, ry: 0.56, got: false },
        { rx: 0.49, ry: 0.39, got: false },
        { rx: 0.57, ry: 0.39, got: false },
        { rx: 0.77, ry: 0.52, got: false },
        { rx: 0.86, ry: 0.71, got: false },
      ],
      mode: 'normal', // normal | lamp_bonk | desk_squash | zero_g | lead_brick | passed
      modeT: 0,
      rot: 0,
      speech: '',
      speechT: 0,
    };
    this.m9 = { mirrored: false, spriteW: 48, spriteH: 48, facingLeft: true, runX: 0.5, runDir: -1, frameIdx: 0, frameAcc: 0, mode: 'idle', speech: '', speechT: 0 };
    this.m10 = {
      zoom: 1.0,
      worldX: 120,
      worldY: 112,
      removed: 0,
      remaining: 3,
      mode: 'idle', // idle | pass | skip | microscope | telescope
      sweepT: 0,
      bricks: [
        { x: 0.24, y: 0.52, w: 0.14, h: 0.06, target: true, erased: false },
        { x: 0.27, y: 0.55, w: 0.14, h: 0.06, target: true, erased: false },
        { x: 0.68, y: 0.62, w: 0.14, h: 0.06, target: false, erased: false },
      ],
      speech: '',
      speechT: 0,
    };
    this.m11 = { builtTiles: 24, leaks: 1, leakedBytes: 192, tempLeakedBytes: 128, badFrees: 0, clean: false, flushT: 0, speech: '', speechT: 0 };
    this.m12 = { screen: 'PLAYING', staleRejected: false, liveResolved: true, sparkCount: 0, mode: 'idle', beamT: 0, fireworks: [], speech: '', speechT: 0 };
    this.act3 = createAct3State();
    this.act45 = createAct45State();
    this._m2LayoutBounds = null;
    this._resizeObserver = null;

    this._bindEvents();
    this._initResizeObserver();
    this.resize();
    this._lastNow = performance.now();
    this._raf = requestAnimationFrame((now) => this._loop(now));
  }

  _initResizeObserver() {
    const parent = this.canvas.parentElement;
    if (!parent || typeof ResizeObserver === 'undefined') return;
    this._resizeObserver = new ResizeObserver(() => {
      this.resize();
    });
    this._resizeObserver.observe(parent);
  }

  getM2LayoutBounds() {
    return this._m2LayoutBounds;
  }

  _bindEvents() {
    const getPos = (ev) => {
      const rect = this.canvas.getBoundingClientRect();
      return { x: ev.clientX - rect.left, y: ev.clientY - rect.top };
    };

    this.canvas.addEventListener('mousemove', (ev) => {
      const p = getPos(ev);
      this.pointer = { ...p, inside: true };
      let found = null;
      for (let i = this.hits.length - 1; i >= 0; i--) {
        const h = this.hits[i];
        if (p.x >= h.x && p.x <= h.x + h.w && p.y >= h.y && p.y <= h.y + h.h) {
          found = h.id;
          break;
        }
      }
      this.hoverId = found;
      this.canvas.style.cursor = found || this.missionId === 'm10-camera' ? 'pointer' : 'default';
    });

    this.canvas.addEventListener('mouseleave', () => {
      this.pointer.inside = false;
      this.hoverId = null;
      this.canvas.style.cursor = 'default';
    });

    this.canvas.addEventListener('click', (ev) => {
      const p = getPos(ev);
      for (let i = this.hits.length - 1; i >= 0; i--) {
        const h = this.hits[i];
        if (p.x >= h.x && p.x <= h.x + h.w && p.y >= h.y && p.y <= h.y + h.h) {
          h.fn(ev);
          return;
        }
      }
      // Interactive M10 level builder click-to-place / shift-click-to-erase
      if (this.missionId === 'm10-camera') {
        const rx = p.x / this.w;
        const ry = p.y / this.h;
        if (ry > 0.24 && ry < 0.78 && rx > 0.08 && rx < 0.92) {
          const hitIdx = this.m10.bricks.findIndex(
            (b) => !b.erased && rx >= b.x && rx <= b.x + b.w && ry >= b.y && ry <= b.y + b.h
          );
          if (hitIdx >= 0) {
            this.m10.bricks.splice(hitIdx, 1);
            this.onStageAudio('click');
          } else {
            this.m10.bricks.push({ x: rx - 0.065, y: ry - 0.03, w: 0.13, h: 0.06, target: false, erased: false });
            this.onStageAudio('click');
          }
        }
      }
    });
  }

  resize() {
    const parent = this.canvas.parentElement;
    if (!parent) return;
    const rect = parent.getBoundingClientRect();
    const nextDpr = min(window.devicePixelRatio || 1, 2);
    const nextW = max(240, Math.floor(rect.width));
    const nextH = max(200, Math.floor(rect.height));
    const nextCanvasW = Math.floor(nextW * nextDpr);
    const nextCanvasH = Math.floor(nextH * nextDpr);
    if (
      this.w === nextW &&
      this.h === nextH &&
      this.dpr === nextDpr &&
      this.canvas.width === nextCanvasW &&
      this.canvas.height === nextCanvasH
    ) {
      return;
    }
    this.dpr = nextDpr;
    this.w = nextW;
    this.h = nextH;
    this.canvas.width = nextCanvasW;
    this.canvas.height = nextCanvasH;
    this.ctx.setTransform(this.dpr, 0, 0, this.dpr, 0, 0);
  }

  setMission(missionId) {
    this.missionId = missionId;
    this.activeToyId = null;
    this.tubeLeakAlert = 0;
    this.gearSpeed = 1;
    this.particles = [];
    this.m8.keys.l = false;
    this.m8.keys.r = false;
  }

  highlightToy(toyId) {
    this.activeToyId = toyId;
    if (!toyId) return;
    this.m1.bounce[toyId] = 1;
    if (toyId === 'cassette_deck') this.m1.tapeSlide = 1;
    if (toyId === 'windup_key') this.m1.keySpin = 1;
    if (toyId === 'desk_speaker') this.m1.spkRing = 1;
    if (toyId === 'trapdoor') this.m6.trapdoorT = 1.4;
    if (toyId === 'zoetrope_drum') this.m9.facingLeft = !this.m9.facingLeft;
    if (toyId === 'switchboard' && this.missionId === 'm12-finale') this._cycleM12Screen();
    handleAct3Highlight(this, toyId);
  }

  setMoveKey(dir, down) {
    if (dir === 'left') this.m8.keys.l = down;
    if (dir === 'right') this.m8.keys.r = down;
  }

  triggerJump() {
    if (this.missionId !== 'm8-physics') return;
    const s = this.m8;
    if (s.gravity <= 0) {
      s.vy = -120;
      s.grounded = false;
      this.onStageAudio('jump');
      return;
    }
    if (s.jumpVel > 0) {
      s.mode = 'desk_squash';
      s.modeT = 1.8;
      s.sq = 0.34;
      this._triggerShake(0.25, 5);
      this._spawnDust(s.px * this.w, this.h * 0.82, 10);
      this.onStageAudio('thud');
      return;
    }
    if (s.grounded) {
      s.vy = s.jumpVel;
      s.grounded = false;
      s.sq = 1.28;
      this._spawnDust(s.px * this.w, this.h * 0.82 + s.py, 7);
      this.onStageAudio('jump');
    }
  }

  _cycleM12Screen() {
    const order = ['TITLE', 'PLAYING', 'VICTORY'];
    const idx = order.indexOf(this.m12.screen);
    this.m12.screen = order[(idx + 1) % order.length];
  }

  _bonkLamp(impulse = 7.4) {
    this.lampVel = impulse;
    this._triggerShake(0.32, 7);
    const lx = this.w * 0.56;
    const ly = 58;
    for (let i = 0; i < 16; i++) {
      const ang = (i / 16) * TAU + random() * 0.3;
      const spd = 70 + random() * 140;
      this.lampSparks.push({ x: lx, y: ly, vx: cos(ang) * spd, vy: sin(ang) * spd, life: 1 });
    }
  }

  _triggerShake(dur, mag) {
    if (this.reducedMotion) return;
    this.shakeT = max(this.shakeT, dur);
    this.shakeMag = max(this.shakeMag, mag);
  }

  _spawnBurst(x, y, count, colors) {
    for (let i = 0; i < count; i++) {
      const ang = random() * TAU;
      const spd = 55 + random() * 150;
      this.particles.push({
        x,
        y,
        vx: cos(ang) * spd,
        vy: sin(ang) * spd - 65,
        life: 1,
        size: 3 + random() * 3.5,
        color: colors[i % colors.length],
        grav: 230,
      });
    }
  }

  _spawnDust(x, y, count) {
    for (let i = 0; i < count; i++) {
      this.particles.push({
        x: x + (random() - 0.5) * 20,
        y: y - 4,
        vx: (random() - 0.5) * 110,
        vy: -20 - random() * 48,
        life: 0.9,
        size: 3.5 + random() * 3.5,
        color: '#DFC59C',
        grav: 40,
      });
    }
  }

  applyRunResult(missionId, res) {
    const t = res.telemetry || {};
    const anims = (res.reactions || []).map((r) => r.animation);
    const primaryAnim = anims[0] || '';
    const hasAnim = (name) => anims.includes(name);

    // Compile error sparks across all missions
    if (res.phase === 'compile' && (!res.ok || !res.passed)) {
      this._triggerShake(0.2, 4);
      this._spawnBurst(this.w * 0.5, this.h * 0.55, 10, ['#FF7058', '#FFD275']);
      if (missionId === 'm1-wake') {
        this.m1.mood = 'spark';
        this.m1.awake = false;
        this.m1.speech = 'Bzzt?! Check Odin!';
        this.m1.speechT = 4;
      }
      return primaryAnim;
    }

    // Timeout steam governor anywhere
    if (res.timedOut || hasAnim('steam_overdrive')) {
      this.gearSpeed = 8.5;
      this._triggerShake(0.45, 6);
      this.m3.overdrive = true;
      this.m3.speech = 'HISS! 2.5s Governor!';
      this.m3.speechT = 5;
      for (let i = 0; i < 14; i++) {
        this.m3.steamPuffs.push({ x: 0, y: 0, vx: (random() - 0.5) * 70, vy: -50 - random() * 75, life: 1, r: 6 + random() * 8 });
      }
      return primaryAnim;
    }

    switch (missionId) {
      case 'm1-wake': {
        const s = this.m1;
        const msg = (res.stdout || '').trim().split('\n')[0] || '';
        if (hasAnim('shy_whisper')) {
          s.awake = false;
          s.mood = 'sleep';
          s.speech = '...';
          s.speechT = 4.5;
        } else {
          s.awake = true;
          s.mood = 'happy';
          s.jmp = 1;
          s.tapeSlide = 1;
          s.keySpin = 1;
          s.spkRing = 1;
          s.speech = msg || 'Meow!';
          s.speechT = 7;
          this._spawnBurst(this.w * 0.5, this.h * 0.45, 18, [PAL.key, PAL.speaker, PAL.tape, PAL.tungsten || '#FFD275']);
          if (hasAnim('megaphone_blast')) {
            s.megaT = 2.6;
            this._bonkLamp(5.2);
          }
        }
        break;
      }

      case 'm2-cubbies': {
        const s = this.m2;
        s.fuel = t.fuel ?? 0;
        s.coins = t.coins ?? 0;
        s.charge = t.charge ?? 0;
        s.passed = !!res.passed;
        s.frost = hasAnim('cubby_frost');
        s.overflow = hasAnim('cubby_overflow');
        s.gears = [];
        if (s.overflow) {
          this._triggerShake(0.35, 6);
          for (let i = 0; i < 16; i++) {
            s.gears.push({ x: this.w * 0.48, y: this.h * 0.54, vx: (random() - 0.5) * 260, vy: -120 - random() * 140, rot: random() * TAU, vr: (random() - 0.5) * 10 });
          }
          s.speech = 'Cubby Overflow!';
        } else if (s.frost) {
          s.speech = 'Brrr! Sub-zero RAM!';
        } else if (s.passed) {
          s.speech = `Charged ${s.charge.toFixed(0)}%!`;
          this._spawnBurst(this.w * 0.72, this.h * 0.45, 16, [PAL.key, PAL.emerald, '#FFD275']);
        } else {
          s.speech = `Charge ${s.charge.toFixed(0)} / 100`;
        }
        s.speechT = 5;
        break;
      }

      case 'm3-conveyor': {
        const s = this.m3;
        s.steps = t.steps ?? 0;
        s.slow = t.slowCount ?? 0;
        s.cruise = t.cruiseCount ?? 0;
        s.turbo = t.turboCount ?? 0;
        s.sortedOk = !!t.sortedOk;
        s.overdrive = hasAnim('steam_overdrive');
        s.quiet = hasAnim('quiet_belt');
        s.reverse = hasAnim('reverse_belt');
        s.stutter = hasAnim('belt_stutter');
        this.gearSpeed = s.overdrive ? 8 : s.quiet ? 0.05 : s.reverse ? -2.2 : 1.6;
        s.speech = s.sortedOk ? '5/5 Gears Sorted!' : s.quiet ? 'Belt Idle (0 steps)' : s.reverse ? 'Reverse Chute!' : `Stray Gear (${s.steps}/5)`;
        s.speechT = 5;
        if (s.sortedOk) this._spawnBurst(this.w * 0.55, this.h * 0.5, 16, [PAL.key, PAL.emerald, '#FFD275']);
        break;
      }

      case 'm4-wire': {
        const s = this.m4;
        s.t = 0;
        s.maxHp = t.maxHp || 3;
        s.tossed = false;
        s.hearts = [];
        s.supercharged = hasAnim('supercharged_cat');
        s.snooze = hasAnim('dizzy_snooze');
        if (s.snooze) {
          s.hp = t.hp ?? 0;
          s.phase = 'snooze';
          s.wired = false;
          s.speech = 'Zzz... 0 HP';
        } else if (hasAnim('photocopy_trap')) {
          s.hp = t.hp ?? 1;
          s.phase = 'copy';
          s.wired = false;
          s.speech = '';
        } else if (res.passed || hasAnim('brass_wire_heal') || s.supercharged) {
          s.hp = t.hp ?? 3;
          s.phase = 'wire';
          s.wired = true;
          s.speech = s.supercharged ? `OVERCHARGED ${s.hp} HP!` : `Healed ${s.hp}/${s.maxHp}!`;
          this._spawnBurst(this.w * 0.22, this.h * 0.48, s.supercharged ? 26 : 14, [PAL.wireGlow, PAL.key, PAL.heart]);
        } else {
          s.hp = t.hp ?? 1;
          s.phase = 'idle';
          s.speech = `HP ${s.hp}/${s.maxHp}`;
        }
        break;
      }

      case 'm5-slices': {
        const s = this.m5;
        s.collected = t.collected ?? 0;
        s.score = t.score ?? 0;
        s.hudLabel = t.hudLabel || `SCORE: ${s.score}`;
        s.passed = !!res.passed;
        s.shower = hasAnim('coin_shower');
        s.ghostT = hasAnim('ghost_coins') ? 4.5 : 0;
        s.speech = hasAnim('ghost_coins') ? 'Ghost Copies Only!' : s.passed ? s.hudLabel : `Collected ${s.collected}`;
        s.speechT = 5;
        if (s.passed) this._spawnBurst(this.w * 0.5, this.h * 0.52, 18, [PAL.coin, '#FFF2BA', PAL.emerald]);
        break;
      }

      case 'm6-tubes': {
        const s = this.m6;
        s.leaks = t.leaks ?? 0;
        s.leakedBytes = t.leakedBytes ?? 0;
        s.tempLeakedBytes = t.tempLeakedBytes ?? 0;
        s.badFrees = t.badFrees ?? 0;
        s.crateCount = t.crateCount ?? 0;
        s.clean = !!res.passed;
        if (hasAnim('trapdoor_early') || t.deferTag === 'inner_first') s.trapdoorT = 2.6;
        this.tubeLeakAlert = s.leaks > 0 || s.leakedBytes > 0 || s.tempLeakedBytes > 0 || s.badFrees > 0 ? 1 : 0;
        s.speech = s.clean ? '0 B Leaked!' : `${s.leakedBytes + s.tempLeakedBytes} B Leaked!`;
        s.speechT = 5;
        if (s.badFrees > 0) this._triggerShake(0.3, 6);
        if (s.clean) this._spawnBurst(this.w * 0.55, this.h * 0.45, 18, ['#FFD275', PAL.emerald]);
        break;
      }

      case 'm7-window': {
        const s = this.m7;
        s.opened = !!t.windowOpened;
        s.closed = !!t.windowClosed;
        s.frames = t.frames ?? 0;
        s.warnUnclosed = hasAnim('window_latch_warn');
        s.stuck = hasAnim('shutter_stuck');
        s.fast = hasAnim('shutter_fast');
        s.snapT = 1.4;
        s.speech = res.passed ? `60 FPS · ${s.frames} frames!` : s.warnUnclosed ? 'Forgot CloseWindow!' : 'Check game loop!';
        s.speechT = 5;
        if (res.passed) this._spawnBurst(this.w * 0.52, this.h * 0.48, 16, [PAL.key, PAL.emerald]);
        break;
      }

      case 'm8-physics': {
        const s = this.m8;
        s.jumpVel = t.jumpVel ?? -380;
        s.gravity = t.gravity ?? 980;
        s.apex = t.apexHeight ?? 0;
        s.modeT = 3.2;
        s.rot = 0;
        if (hasAnim('lamp_bonk')) {
          s.mode = 'lamp_bonk';
          s.px = 0.54;
          s.py = -this.h * 0.56;
          s.vy = 110;
          s.grounded = false;
          s.speech = 'CLANG!! My head!';
          s.speechT = 4.6;
          this._bonkLamp(8.2);
        } else if (hasAnim('desk_squash')) {
          s.mode = 'desk_squash';
          s.py = 0;
          s.vy = 0;
          s.grounded = true;
          s.sq = 0.3;
          s.speech = 'SPLAT! Screen Y goes down!';
          s.speechT = 4.5;
          this._triggerShake(0.32, 6);
          this._spawnDust(s.px * this.w, this.h * 0.82, 12);
        } else if (hasAnim('zero_g')) {
          s.mode = 'zero_g';
          s.py = -40;
          s.vy = -45;
          s.grounded = false;
          s.speech = 'Wheee! Zero-G!';
          s.speechT = 5;
        } else if (hasAnim('lead_brick')) {
          s.mode = 'lead_brick';
          s.py = 0;
          s.vy = 0;
          s.grounded = true;
          s.sq = 0.56;
          s.speech = 'THUD!! Lead Brick!';
          s.speechT = 4.5;
          this._triggerShake(0.45, 9);
          this._spawnDust(s.px * this.w, this.h * 0.82, 16);
        } else {
          s.mode = res.passed ? 'passed' : 'normal';
          s.vy = s.jumpVel;
          s.grounded = false;
          s.sq = 1.28;
          s.speech = res.passed ? `Apex ${round(s.apex)}px!` : `Apex ${round(s.apex)}px`;
          s.speechT = 3.5;
          if (res.passed) this._spawnBurst(s.px * this.w, this.h * 0.55, 14, [PAL.coin, '#FFD275']);
        }
        break;
      }

      case 'm9-sprites': {
        const s = this.m9;
        s.mirrored = !!t.mirrored;
        s.spriteW = t.spriteW || 48;
        s.spriteH = t.spriteH || 48;
        s.facingLeft = true;
        if (hasAnim('giant_sprite')) {
          s.mode = 'giant';
          s.speech = 'KAIJU CATBOT!';
        } else if (hasAnim('blueprint_twist')) {
          s.mode = 'twist';
          s.speech = 'Inside-out dstrec!';
        } else if (hasAnim('unflipped_sprite')) {
          s.mode = 'moonwalk';
          s.speech = 'Moonwalking left!';
        } else {
          s.mode = 'pass';
          s.speech = 'Mirrored cleanly!';
          this._spawnBurst(this.w * 0.7, this.h * 0.55, 14, [PAL.key, PAL.emerald]);
        }
        s.speechT = 5;
        break;
      }

      case 'm10-camera': {
        const s = this.m10;
        s.zoom = t.cameraZoom || 1.0;
        s.worldX = t.worldX ?? 120;
        s.worldY = t.worldY ?? 112;
        s.removed = t.removed ?? 0;
        s.remaining = t.remaining ?? 1;
        s.sweepT = 2.0;
        // Reset demo bricks to visualize exact erase result
        s.bricks = [
          { x: 0.24, y: 0.52, w: 0.14, h: 0.06, target: true, erased: true },
          { x: 0.27, y: 0.55, w: 0.14, h: 0.06, target: true, erased: !hasAnim('forward_skip') && res.passed },
          { x: 0.68, y: 0.62, w: 0.14, h: 0.06, target: false, erased: false },
        ];
        if (hasAnim('zoom_microscope')) {
          s.mode = 'microscope';
          s.speech = `Microscope ${s.zoom.toFixed(1)}x!`;
        } else if (hasAnim('zoom_telescope')) {
          s.mode = 'telescope';
          s.speech = `Telescope ${s.zoom.toFixed(2)}x!`;
        } else if (hasAnim('forward_skip')) {
          s.mode = 'skip';
          s.speech = 'SKIPPED brick #2!';
        } else if (res.passed) {
          s.mode = 'pass';
          s.speech = '#reverse erased all!';
          this._spawnBurst(this.w * 0.34, this.h * 0.54, 14, [PAL.key, PAL.emerald]);
        }
        s.speechT = 5;
        break;
      }

      case 'm11-arena': {
        const s = this.m11;
        s.builtTiles = t.builtTiles ?? 24;
        s.leaks = t.leaks ?? 0;
        s.leakedBytes = t.leakedBytes ?? 0;
        s.tempLeakedBytes = t.tempLeakedBytes ?? 0;
        s.badFrees = t.badFrees ?? 0;
        s.clean = !!res.passed;
        s.flushT = s.clean ? 2.2 : 0;
        this.tubeLeakAlert = s.leaks > 0 || s.leakedBytes > 0 || s.tempLeakedBytes > 0 || s.badFrees > 0 ? 1 : 0;
        s.speech = s.clean ? '0 B Heap · 0 B Temp!' : `Leak: ${s.leakedBytes}B + ${s.tempLeakedBytes}B`;
        s.speechT = 5;
        if (s.clean) this._spawnBurst(this.w * 0.5, this.h * 0.48, 20, ['#FFD275', PAL.emerald]);
        break;
      }

      case 'm12-finale': {
        const s = this.m12;
        s.screen = t.screenLabel || 'PLAYING';
        s.staleRejected = !!t.staleRejected;
        s.liveResolved = !!t.liveResolved;
        s.sparkCount = t.sparkCount ?? 0;
        s.beamT = 2.6;
        if (hasAnim('aba_hijack')) {
          s.mode = 'aba';
          s.speech = 'ABA Hijack on Slot 0!';
          this._triggerShake(0.35, 7);
        } else if (res.passed || hasAnim('firework_finale')) {
          s.mode = 'pass';
          s.speech = 'Master Clockmaker!';
          for (let f = 0; f < 3; f++) {
            this._spawnBurst(this.w * (0.24 + f * 0.26), this.h * (0.3 + (f % 2) * 0.12), 20, ['#FFD275', PAL.key, PAL.emerald, '#F58E6C']);
          }
        }
        s.speechT = 6;
        break;
      }

      default: {
        if (!applyAct3Result(this, missionId, res, t, hasAnim)) {
          applyAct45Result(this, missionId, res, t, hasAnim);
        }
        break;
      }
    }

    // Return primary animation tag if caller wants audio cue
    return primaryAnim;
  }

  /* ==================== DRAWING PRIMITIVES ==================== */

  _rr(x, y, w, h, r) {
    const e = this.ctx;
    r = min(r, w / 2, h / 2);
    e.beginPath();
    e.moveTo(x + r, y);
    e.arcTo(x + w, y, x + w, y + h, r);
    e.arcTo(x + w, y + h, x, y + h, r);
    e.arcTo(x, y + h, x, y, r);
    e.arcTo(x, y, x + w, y, r);
    e.closePath();
  }

  _box(x, y, w, h, r, fill, stroke = PAL.outline, lw = PAL.lw) {
    const e = this.ctx;
    this._rr(x, y, w, h, r);
    e.fillStyle = fill;
    e.fill();
    if (lw > 0) {
      e.lineWidth = lw;
      e.strokeStyle = stroke;
      e.lineJoin = e.lineCap = 'round';
      e.stroke();
    }
  }

  _circ(x, y, r, fill, stroke = null, lw = PAL.lw) {
    const e = this.ctx;
    e.beginPath();
    e.arc(x, y, max(0.5, r), 0, TAU);
    e.fillStyle = fill;
    e.fill();
    if (stroke) {
      e.lineWidth = lw;
      e.strokeStyle = stroke;
      e.stroke();
    }
  }

  _line(x1, y1, x2, y2, color, lw = 2) {
    const e = this.ctx;
    e.strokeStyle = color;
    e.lineWidth = lw;
    e.lineCap = 'round';
    e.beginPath();
    e.moveTo(x1, y1);
    e.lineTo(x2, y2);
    e.stroke();
  }

  _shadow(x, y, rx, ry) {
    const e = this.ctx;
    e.beginPath();
    e.ellipse(x, y, max(4, rx), max(2, ry), 0, 0, TAU);
    e.fillStyle = PAL.shadow;
    e.fill();
  }

  _tag(cx, y, label, active, sc = 1) {
    const e = this.ctx;
    e.save();
    e.font = `700 ${max(10, round(10.8 * sc))}px ui-monospace, "SF Mono", Menlo, monospace`;
    const tw = e.measureText(label).width + 14 * sc;
    const th = 21 * sc;
    const x = max(8, min(this.w - tw - 8, cx - tw / 2));
    this._rr(x, y, tw, th, 5);
    e.fillStyle = active ? '#C88D3D' : PAL.tagBg;
    e.fill();
    e.lineWidth = active ? 1.8 : 1.2;
    e.strokeStyle = active ? '#ECC078' : '#725439';
    e.stroke();
    e.fillStyle = active ? '#1B120C' : PAL.tagInk;
    e.textAlign = 'center';
    e.textBaseline = 'middle';
    e.fillText(label, x + tw / 2, y + th / 2 + 0.5);
    e.restore();
  }

  _bubble(cx, topY, text, sc = 1) {
    if (!text) return;
    const e = this.ctx;
    e.save();
    e.font = `700 ${max(11.5, round(12.5 * sc))}px Georgia, serif`;
    const maxW = max(90, min(this.w - 28, 270 * sc));
    let shown = text;
    if (e.measureText(shown).width > maxW - 22) {
      let cut = text.length;
      while (cut > 4 && e.measureText(text.slice(0, cut) + '...').width > maxW - 22) {
        cut -= 1;
      }
      shown = text.slice(0, cut) + '...';
    }
    const bw = max(70, e.measureText(shown).width + 24);
    const bh = 30 * sc;
    const x = max(10, min(this.w - bw - 10, cx - bw / 2));
    const y = max(46, topY - bh);
    const tx = max(x + 14, min(x + bw - 14, cx));

    e.shadowColor = 'rgba(0,0,0,0.32)';
    e.shadowBlur = 10;
    e.shadowOffsetY = 3;
    this._box(x, y, bw, bh, 9, PAL.bubbleBg, PAL.outline, 1.8);
    e.shadowColor = 'transparent';

    e.beginPath();
    e.moveTo(tx - 6, y + bh - 1);
    e.lineTo(tx, y + bh + 8);
    e.lineTo(tx + 6, y + bh - 1);
    e.closePath();
    e.fillStyle = PAL.bubbleBg;
    e.fill();
    e.beginPath();
    e.moveTo(tx - 6, y + bh);
    e.lineTo(tx, y + bh + 8);
    e.lineTo(tx + 6, y + bh);
    e.strokeStyle = PAL.outline;
    e.lineWidth = 1.8;
    e.stroke();

    e.fillStyle = PAL.bubbleInk;
    e.textAlign = 'center';
    e.textBaseline = 'middle';
    e.fillText(shown, x + bw / 2, y + bh / 2 + 0.5);
    e.restore();
  }

  _heart(cx, cy, r, filled) {
    const e = this.ctx;
    e.save();
    e.translate(cx, cy);
    e.beginPath();
    e.moveTo(0, r * 0.72);
    e.bezierCurveTo(-r * 1.15, r * 0.05, -r * 1.15, -r * 0.9, 0, -r * 0.3);
    e.bezierCurveTo(r * 1.15, -r * 0.9, r * 1.15, r * 0.05, 0, r * 0.72);
    e.closePath();
    e.fillStyle = filled ? PAL.heart : 'rgba(245, 220, 175, 0.16)';
    e.fill();
    e.lineWidth = 1.7;
    e.strokeStyle = filled ? PAL.outline : '#9C7E5C';
    e.stroke();
    if (filled) this._circ(-r * 0.34, -r * 0.25, r * 0.16, 'rgba(255,255,255,0.55)');
    e.restore();
  }

  _drawBrassBackdrop(nowS, wallH, benchBot, opts = {}) {
    const e = this.ctx;
    const h = this.w;
    const P = this.h;

    // Twilight walnut backdrop
    const grad = e.createLinearGradient(0, 0, 0, wallH);
    grad.addColorStop(0, PAL.wallTop);
    grad.addColorStop(1, PAL.wallBot);
    e.fillStyle = grad;
    e.fillRect(0, 0, h, wallH);

    // Subtle paneling ribs
    for (let x = 36; x < h; x += 58) {
      this._line(x, 0, x, wallH, 'rgba(235, 185, 110, 0.05)', 1);
    }

    // Slowly turning interlocked brass gears
    const gPhase = this.reducedMotion ? 0 : nowS * 0.36 * this.gearSpeed;
    [[h * 0.25, wallH * 0.62, 23, 1], [h * 0.25 + 34, wallH * 0.62 - 13, 15, -1.5]].forEach(([gx, gy, gr, dir]) => {
      e.save();
      e.translate(gx, gy);
      e.rotate(gPhase * dir);
      e.strokeStyle = 'rgba(200, 141, 61, 0.32)';
      e.lineWidth = 2.4;
      e.beginPath();
      e.arc(0, 0, gr, 0, TAU);
      e.stroke();
      for (let k = 0; k < 8; k++) {
        const a = (k / 8) * TAU;
        this._line(cos(a) * (gr - 3), sin(a) * (gr - 3), cos(a) * (gr + 5), sin(a) * (gr + 5), 'rgba(200, 141, 61, 0.32)', 2.4);
      }
      e.beginPath();
      e.arc(0, 0, gr * 0.32, 0, TAU);
      e.stroke();
      e.restore();
    });

    // Wall Vacuum Tube Shelf (skipped only when M6/M11 render big foreground vacuum tubes)
    if (!opts.hideWallTubes) {
      const sx = 22;
      const sy = min(116, wallH - 40);
      this._box(sx, sy, 138, 9, 2, '#3B261C', '#6E5238', 1.4);
      [30, 69, 108].forEach((tx, idx) => {
        const pulse = this.reducedMotion ? 0.85 : 0.78 + sin(nowS * 2.1 + idx * 1.7) * 0.14;
        const alert = this.tubeLeakAlert > 0;
        const rg = e.createRadialGradient(sx + tx, sy - 16, 2, sx + tx, sy - 16, 26);
        rg.addColorStop(0, alert ? `rgba(226, 82, 66, ${0.42 * pulse})` : `rgba(255, 196, 94, ${0.34 * pulse})`);
        rg.addColorStop(1, 'rgba(255, 196, 94, 0)');
        this._circ(sx + tx, sy - 16, 26, rg);
        this._box(sx + tx - 8, sy - 30, 16, 24, 8, alert ? 'rgba(226,82,66,0.22)' : 'rgba(255,214,142,0.14)', '#8F6F4A', 1.4);
        e.strokeStyle = alert ? `rgba(255, 120, 96, ${pulse})` : `rgba(255, 204, 102, ${pulse})`;
        e.lineWidth = 1.9;
        e.beginPath();
        e.moveTo(sx + tx - 3, sy - 10);
        e.lineTo(sx + tx, sy - 22);
        e.lineTo(sx + tx + 3, sy - 10);
        e.stroke();
        this._box(sx + tx - 9, sy - 7, 18, 7, 2, '#B8843B', PAL.outline, 1.2);
      });
    }

    // Articulated Swinging Brass Desk Lamp
    const pivotX = h * 0.56;
    const pivotY = 46;
    e.save();
    e.strokeStyle = '#B8843B';
    e.lineWidth = 4;
    e.lineCap = 'round';
    e.beginPath();
    e.moveTo(h + 8, 114);
    e.lineTo(h - 42, 28);
    e.lineTo(pivotX + 18, pivotY - 8);
    e.stroke();
    this._circ(h - 42, 28, 6, '#E8B85F', PAL.outline, 1.5);

    e.translate(pivotX, pivotY);
    e.rotate(this.lampAngle);

    // Warm tungsten light cone
    const cone = e.createLinearGradient(0, 6, 0, benchBot - pivotY + 30);
    cone.addColorStop(0, 'rgba(255, 206, 118, 0.30)');
    cone.addColorStop(0.65, 'rgba(255, 186, 88, 0.11)');
    cone.addColorStop(1, 'rgba(255, 186, 88, 0)');
    e.fillStyle = cone;
    e.beginPath();
    e.moveTo(-22, 8);
    e.lineTo(24, 8);
    e.lineTo(h * 0.44, benchBot - pivotY + 24);
    e.lineTo(-h * 0.46, benchBot - pivotY + 24);
    e.closePath();
    e.fill();

    // Brass shade + bulb glow
    e.beginPath();
    e.moveTo(-32, 10);
    e.quadraticCurveTo(0, -17, 32, 10);
    e.closePath();
    e.fillStyle = '#C88D3D';
    e.fill();
    e.lineWidth = 2;
    e.strokeStyle = PAL.outline;
    e.stroke();
    e.fillStyle = '#FFE49E';
    e.beginPath();
    e.ellipse(0, 10, 23, 5, 0, 0, TAU);
    e.fill();
    e.restore();

    // Clickable lampshade hitbox
    this.hits.push({
      id: 'desk_lamp',
      x: pivotX - 36,
      y: pivotY - 20,
      w: 72,
      h: 36,
      fn: () => {
        this._bonkLamp((random() > 0.5 ? 1 : -1) * 4.5);
        this.onStageAudio('clang');
      },
    });

    // Subtle warm dust motes in the light cone
    if (!this.reducedMotion) {
      this.dust.forEach((d) => {
        const dx = ((d.x + nowS * d.sp) % 1) * h;
        const dy = d.y * wallH + sin(nowS * 1.1 + d.ph) * 4;
        this._circ(dx, dy, d.r, 'rgba(255, 210, 130, 0.25)');
      });
    }

    if (opts.skipBench) return;

    // Walnut workbench top & front trim
    e.fillStyle = PAL.benchTop;
    e.fillRect(0, wallH, h, benchBot - wallH);
    const pool = e.createRadialGradient(h * 0.54 + sin(this.lampAngle) * 90, (wallH + benchBot) * 0.5, 14, h * 0.54, (wallH + benchBot) * 0.5, h * 0.46);
    pool.addColorStop(0, 'rgba(255, 198, 104, 0.24)');
    pool.addColorStop(1, 'rgba(255, 198, 104, 0)');
    e.fillStyle = pool;
    e.fillRect(0, wallH, h, benchBot - wallH);
    this._line(0, wallH, h, wallH, PAL.outline, 2);

    e.fillStyle = PAL.benchFront;
    e.fillRect(0, benchBot, h, P - benchBot);
    e.fillStyle = PAL.benchLip;
    e.fillRect(0, benchBot, h, 5);
    this._line(0, benchBot, h, benchBot, PAL.outline, 2);
    for (let x = 18; x < h - 18; x += 14) {
      this._line(x, benchBot + 5, x, benchBot + (x % 28 ? 9 : 13), 'rgba(255, 222, 150, 0.42)', 1);
    }
  }

  _drawCatbot(x, y, sc, nowS, opts = {}) {
    const e = this.ctx;
    const mood = opts.mood || 'happy';
    const jY = opts.jY || 0;
    const facing = opts.facing || 1;
    const run = opts.run || 0;
    const breathe = this.reducedMotion ? 0 : (mood === 'sleep' ? sin(nowS * 2.2) * 0.04 : sin(nowS * 3.5) * 0.024);
    const sy = (opts.sq || 1) + breathe + (jY > 3 ? 0.07 : 0);
    const sx = 1 / sqrt(max(0.32, sy));

    if (!opts.noShadow) {
      this._shadow(x, y + 3 * sc, max(16, (36 - jY * 0.28) * sc), 8.5 * sc);
    }

    e.save();
    e.translate(x, y - jY);
    const tilt = (opts.tilt || 0) + (mood === 'dizzy' ? sin(nowS * 3.2) * 0.07 : 0) + (mood === 'spark' ? sin(nowS * 44) * 0.08 : 0);
    e.rotate(tilt);
    e.scale(sx * facing, sy);

    // Supercharged golden aura & orbiting halo hearts
    if (mood === 'supercharged') {
      const aura = e.createRadialGradient(0, -45 * sc, 10 * sc, 0, -45 * sc, 64 * sc);
      aura.addColorStop(0, 'rgba(255, 218, 102, 0.46)');
      aura.addColorStop(1, 'rgba(255, 218, 102, 0)');
      this._circ(0, -45 * sc, 64 * sc, aura);
    }

    // Feet
    const step = sin(run) * 6 * sc;
    [-15 * sc, 15 * sc].forEach((fx, idx) => {
      this._box(fx - 10 * sc, -12 * sc + min(0, (idx ? -step : step) * 0.4), 20 * sc, 13 * sc, 5 * sc, PAL.botAccent, PAL.outline, 2);
    });

    // Tail
    const wag = mood === 'happy' || mood === 'supercharged' ? sin(nowS * 8) * 10 : sin(nowS * 2) * 3;
    e.lineCap = 'round';
    e.beginPath();
    e.moveTo(-26 * sc, -22 * sc);
    e.quadraticCurveTo(-48 * sc, -26 * sc + wag * 0.5, -44 * sc, -44 * sc + wag);
    e.strokeStyle = PAL.outline;
    e.lineWidth = 6 * sc;
    e.stroke();
    e.strokeStyle = PAL.botAccent;
    e.lineWidth = 3.8 * sc;
    e.stroke();

    // Antenna
    const antX = mood === 'spark' ? sin(nowS * 40) * 8 : sin(nowS * 3) * 3;
    this._line(0, -76 * sc, antX * sc, -93 * sc, PAL.outline, 2.4 * sc);
    this._circ(antX * sc, -96 * sc, 5.5 * sc, mood === 'spark' ? '#FF5E45' : mood === 'happy' || mood === 'supercharged' ? PAL.wireGlow : PAL.trim, PAL.outline, 1.8);

    // Brass Ears
    const earLift = mood === 'happy' || mood === 'supercharged' ? sin(nowS * 6) * 2.5 : mood === 'sleep' ? -4 : 0;
    [[-1, -22], [1, 22]].forEach(([dir, ex]) => {
      e.beginPath();
      e.moveTo(ex * sc - dir * 10 * sc, -68 * sc);
      e.lineTo((ex + dir * 4) * sc, (-90 - earLift) * sc);
      e.lineTo(ex * sc + dir * 10 * sc, -68 * sc);
      e.closePath();
      e.fillStyle = PAL.botBody;
      e.fill();
      e.lineWidth = 2;
      e.strokeStyle = PAL.outline;
      e.stroke();

      e.beginPath();
      e.moveTo(ex * sc - dir * 5 * sc, -71 * sc);
      e.lineTo((ex + dir * 2.5) * sc, (-83 - earLift) * sc);
      e.lineTo(ex * sc + dir * 5 * sc, -71 * sc);
      e.closePath();
      e.fillStyle = PAL.cheek;
      e.fill();
    });

    // Main Chassis
    this._box(-32 * sc, -77 * sc, 64 * sc, 67 * sc, 21 * sc, PAL.botBody, PAL.outline, 2);
    this._box(-20 * sc, -34 * sc, 40 * sc, 19 * sc, 6 * sc, PAL.botAccent, PAL.outline, 1.8);

    if (opts.port) {
      this._circ(0, -24.5 * sc, 6.8 * sc, PAL.wire, PAL.outline, 1.8);
      this._circ(0, -24.5 * sc, 2.8 * sc, '#241811');
    } else {
      this._box(-13 * sc, -30 * sc, 26 * sc, 11 * sc, 3 * sc, '#241914', PAL.outline, 1.5);
      this._circ(-6 * sc, -24.5 * sc, 2.6 * sc, PAL.trim);
      this._circ(6 * sc, -24.5 * sc, 2.6 * sc, PAL.trim);
    }

    // Eyes
    const blink = (mood === 'happy' || mood === 'supercharged') && nowS % 3.9 > 3.76;
    const eyeCol = mood === 'sleep' ? '#8E6733' : '#FFD478';
    e.strokeStyle = e.fillStyle = eyeCol;
    e.lineWidth = 2.6 * sc;
    [-11 * sc, 11 * sc].forEach((ex) => {
      const ey = -55 * sc;
      if (mood === 'sleep' || blink) {
        e.beginPath();
        e.arc(ex, ey + 2 * sc, 4.8 * sc, PI * 1.12, PI * 1.88, true);
        e.stroke();
      } else if (mood === 'happy' || mood === 'supercharged') {
        this._circ(ex, ey, 4.5 * sc, eyeCol);
      } else if (mood === 'dizzy') {
        this._line(ex - 4 * sc, ey - 3.5 * sc, ex + 4 * sc, ey + 3.5 * sc, eyeCol, 2.5 * sc);
        this._line(ex + 4 * sc, ey - 3.5 * sc, ex - 4 * sc, ey + 3.5 * sc, eyeCol, 2.5 * sc);
      } else {
        e.beginPath();
        e.arc(ex, ey, 4.2 * sc, 0, TAU);
        e.stroke();
      }
    });

    // Mouth
    e.strokeStyle = PAL.outline;
    e.lineWidth = 1.9 * sc;
    e.beginPath();
    if (mood === 'dizzy' || mood === 'spark') {
      e.arc(0, -45 * sc, 3 * sc, 0, TAU);
    } else {
      e.moveTo(-4.5 * sc, -46 * sc);
      e.quadraticCurveTo(-2 * sc, -42.5 * sc, 0, -45.5 * sc);
      e.quadraticCurveTo(2 * sc, -42.5 * sc, 4.5 * sc, -46 * sc);
    }
    e.stroke();

    // Cheeks & whiskers
    e.fillStyle = PAL.cheek;
    e.globalAlpha = 0.55;
    e.beginPath();
    e.ellipse(-19 * sc, -48 * sc, 4.5 * sc, 2.8 * sc, 0, 0, TAU);
    e.ellipse(19 * sc, -48 * sc, 4.5 * sc, 2.8 * sc, 0, 0, TAU);
    e.fill();
    e.globalAlpha = 1;
    [-1, 1].forEach((dir) => {
      this._line(dir * 27 * sc, -52 * sc, dir * 36 * sc, -54 * sc, PAL.outline, 1.5 * sc);
      this._line(dir * 27 * sc, -47 * sc, dir * 36 * sc, -46 * sc, PAL.outline, 1.5 * sc);
    });

    // Sleep Zzz
    if (mood === 'sleep') {
      e.fillStyle = '#F3D28B';
      e.textAlign = 'left';
      e.textBaseline = 'alphabetic';
      for (let b = 0; b < 3; b++) {
        const p = (nowS * 0.45 + b * 0.33) % 1;
        e.globalAlpha = sin(p * PI) * 0.85;
        e.font = `800 ${round((11 + p * 7) * sc)}px Georgia, serif`;
        e.fillText('Z', (18 + p * 26) * sc, (-78 - p * 40) * sc);
      }
      e.globalAlpha = 1;
    }

    // Dizzy stars
    if (mood === 'dizzy') {
      for (let b = 0; b < 3; b++) {
        const a = nowS * 3.4 + b * (TAU / 3);
        this._circ(cos(a) * 24 * sc, -98 * sc + sin(a) * 6 * sc, 3.8 * sc, '#F5C43D', PAL.outline, 1.4);
      }
    }

    // Supercharged orbiting halo hearts
    if (mood === 'supercharged') {
      for (let b = 0; b < 5; b++) {
        const a = nowS * 3.0 + b * (TAU / 5);
        this._heart(cos(a) * 34 * sc, -104 * sc + sin(a) * 9 * sc, 6.2 * sc, true);
      }
    }

    e.restore();
  }

  /* ==================== SCENE 1: M1 WAKE UP CATBOT ==================== */

  _drawM1(nowS, dt) {
    const wallH = (this.h * 0.52) | 0;
    const benchBot = (this.h * 0.85) | 0;
    const floorY = (this.h * 0.71) | 0;
    const sc = max(0.75, min(1.22, min(this.w / 580, this.h / 380)));

    this._drawBrassBackdrop(nowS, wallH, benchBot);
    const s = this.m1;
    for (const k of Object.keys(s.bounce)) s.bounce[k] = max(0, s.bounce[k] - dt * 2.4);
    s.tapeSlide = max(0, s.tapeSlide - dt * 1.0);
    s.keySpin = max(0, s.keySpin - dt * 1.2);
    s.spkRing = max(0, s.spkRing - dt * 1.1);
    s.jmp = max(0, s.jmp - dt * 1.45);
    s.megaT = max(0, s.megaT - dt);
    if (s.speechT > 0) s.speechT = max(0, s.speechT - dt);

    const cx = this.w * 0.5;
    const xs = [this.w * 0.13, this.w * 0.31, this.w * 0.69, this.w * 0.87];
    const toyIds = ['folder_crate', 'cassette_deck', 'windup_key', 'desk_speaker'];

    // Spotlight rings on active/hovered toy
    toyIds.forEach((id, idx) => {
      if (this.activeToyId === id || this.hoverId === id) {
        this.ctx.beginPath();
        this.ctx.ellipse(xs[idx], floorY + 4 * sc, 38 * sc, 11 * sc, 0, 0, TAU);
        this.ctx.fillStyle = 'rgba(255, 204, 102, 0.36)';
        this.ctx.fill();
      }
    });

    // 1. Folder Crate (package main)
    {
      const x = xs[0];
      const y = floorY - sin((s.bounce.folder_crate || 0) * PI) * 16 * sc - (this.hoverId === 'folder_crate' ? 4 * sc : 0);
      this._shadow(x, floorY + 4 * sc, 28 * sc, 7 * sc);
      this._box(x - 19 * sc, y - 42 * sc, 20 * sc, 13 * sc, 3 * sc, '#F8EFE0', PAL.outline, 1.8);
      this._box(x - 26 * sc, y - 34 * sc, 52 * sc, 34 * sc, 5 * sc, PAL.crate, PAL.outline, 2);
      this._line(x - 24 * sc, y - 22 * sc, x + 24 * sc, y - 22 * sc, PAL.outline, 1.4);
      this._box(x - 15 * sc, y - 18 * sc, 30 * sc, 11 * sc, 2.5 * sc, '#FFFBF2', PAL.outline, 1.4);
      this.ctx.fillStyle = PAL.outline;
      this.ctx.font = `800 ${round(8.5 * sc)}px monospace`;
      this.ctx.textAlign = 'center';
      this.ctx.textBaseline = 'middle';
      this.ctx.fillText('main', x, y - 12.5 * sc);
      this._tag(x, floorY + 13 * sc, 'package main', this.activeToyId === 'folder_crate' || this.hoverId === 'folder_crate', sc);
      this.hits.push({ id: 'folder_crate', x: x - 34 * sc, y: y - 48 * sc, w: 68 * sc, h: 86 * sc, fn: () => this.onToyClick('folder_crate') });
    }

    // 2. Cassette Deck (import "core:fmt")
    {
      const slide = sin(s.tapeSlide * PI);
      const x = xs[1] + (cx - xs[1]) * slide * 0.54;
      const y = floorY - sin((s.bounce.cassette_deck || 0) * PI) * 14 * sc - slide * 16 * sc - (this.hoverId === 'cassette_deck' ? 4 * sc : 0);
      this._shadow(xs[1], floorY + 4 * sc, 27 * sc, 6.5 * sc);
      this._box(x - 27 * sc, y - 33 * sc, 54 * sc, 33 * sc, 5 * sc, PAL.tape, PAL.outline, 2);
      this._box(x - 23 * sc, y - 29 * sc, 46 * sc, 13 * sc, 2.5 * sc, '#FFFDF5', PAL.outline, 1.4);
      this.ctx.fillStyle = PAL.outline;
      this.ctx.font = `800 ${round(7.6 * sc)}px monospace`;
      this.ctx.textAlign = 'center';
      this.ctx.textBaseline = 'middle';
      this.ctx.fillText('core:fmt', x, y - 22.5 * sc);
      [-9 * sc, 9 * sc].forEach((rx) => {
        this._circ(x + rx, y - 10 * sc, 5 * sc, '#24201E');
        const ang = nowS * (slide > 0.05 ? 10 : 1.5);
        this._line(x + rx - cos(ang) * 3 * sc, y - 10 * sc - sin(ang) * 3 * sc, x + rx + cos(ang) * 3 * sc, y - 10 * sc + sin(ang) * 3 * sc, '#FFFDF5', 1.4);
      });
      this._tag(xs[1], floorY + 13 * sc, 'import fmt', this.activeToyId === 'cassette_deck' || this.hoverId === 'cassette_deck', sc);
      this.hits.push({ id: 'cassette_deck', x: xs[1] - 32 * sc, y: floorY - 44 * sc, w: 64 * sc, h: 80 * sc, fn: () => this.onToyClick('cassette_deck') });
    }

    // Center: Catbot
    const jY = sin(s.jmp * PI) * 32 * sc;
    this._drawCatbot(cx, floorY, sc * 1.08, nowS, { mood: s.mood, jY });
    this.hits.push({
      id: 'catbot',
      x: cx - 44 * sc,
      y: floorY - 108 * sc,
      w: 88 * sc,
      h: 112 * sc,
      fn: () => {
        s.jmp = s.awake ? 1 : 0.35;
        s.speech = s.awake ? 'Purr... ready to code!' : 'Zzz... pull RUN!';
        s.speechT = 3.0;
        this.onStageAudio(s.awake ? 'chirp' : 'click');
      },
    });

    // 3. Brass Wind-up Key (main :: proc)
    {
      const x = xs[2];
      const y = floorY - sin((s.bounce.windup_key || 0) * PI) * 14 * sc - (this.hoverId === 'windup_key' ? 4 * sc : 0);
      this._shadow(x, floorY + 4 * sc, 24 * sc, 6.5 * sc);
      this._box(x - 18 * sc, y - 14 * sc, 36 * sc, 14 * sc, 4 * sc, PAL.benchFront, PAL.outline, 1.8);
      this.ctx.save();
      this.ctx.translate(x, y - 32 * sc);
      this.ctx.rotate(sin(s.keySpin * PI) * PI);
      this._box(-4 * sc, -4 * sc, 8 * sc, 24 * sc, 3 * sc, PAL.key, PAL.outline, 1.8);
      this._circ(-9 * sc, -8 * sc, 9 * sc, PAL.key, PAL.outline, 1.8);
      this._circ(9 * sc, -8 * sc, 9 * sc, PAL.key, PAL.outline, 1.8);
      this._circ(-9 * sc, -8 * sc, 4 * sc, PAL.wallBot);
      this._circ(9 * sc, -8 * sc, 4 * sc, PAL.wallBot);
      this.ctx.restore();
      this._tag(x, floorY + 13 * sc, 'main :: proc', this.activeToyId === 'windup_key' || this.hoverId === 'windup_key', sc);
      this.hits.push({ id: 'windup_key', x: x - 32 * sc, y: y - 54 * sc, w: 64 * sc, h: 88 * sc, fn: () => this.onToyClick('windup_key') });
    }

    // 4. Brass Desk Speaker (fmt.println)
    {
      const x = xs[3];
      const y = floorY - sin((s.bounce.desk_speaker || 0) * PI) * 14 * sc - (this.hoverId === 'desk_speaker' ? 4 * sc : 0);
      const pulse = 1 + sin(s.spkRing * PI * 3) * 0.07;
      this._shadow(x, floorY + 4 * sc, 25 * sc, 6.5 * sc);
      this.ctx.save();
      this.ctx.translate(x, y - 22 * sc);
      this.ctx.scale(pulse, pulse);
      this._box(-22 * sc, -22 * sc, 44 * sc, 44 * sc, 9 * sc, PAL.speaker, PAL.outline, 2);
      this._circ(0, 0, 14 * sc, '#2B231E', PAL.outline, 1.6);
      this._circ(0, 0, 5.5 * sc, PAL.key);
      this.ctx.restore();
      if (s.spkRing > 0.02 || s.megaT > 0) {
        const ringCount = s.megaT > 0 ? 5 : 3;
        for (let r = 0; r < ringCount; r++) {
          const p = ((nowS * 1.4) + r * 0.24) % 1;
          this.ctx.save();
          this.ctx.globalAlpha = (1 - p) * 0.85;
          this.ctx.strokeStyle = '#FFD275';
          this.ctx.lineWidth = s.megaT > 0 ? 3.2 : 2.2;
          this.ctx.beginPath();
          this.ctx.arc(x - 6 * sc, y - 24 * sc, (16 + p * (s.megaT > 0 ? 78 : 38)) * sc, PI * 0.7, PI * 1.3);
          this.ctx.stroke();
          this.ctx.restore();
        }
      }
      this._tag(x, floorY + 13 * sc, 'fmt.println', this.activeToyId === 'desk_speaker' || this.hoverId === 'desk_speaker', sc);
      this.hits.push({ id: 'desk_speaker', x: x - 32 * sc, y: y - 50 * sc, w: 64 * sc, h: 86 * sc, fn: () => this.onToyClick('desk_speaker') });
    }

    if (s.speech && s.speechT > 0) {
      this._bubble(cx, floorY - jY - 118 * sc, s.speech, sc);
    }
  }

  /* ==================== SCENE 2: M2 WOODEN RAM CUBBIES ==================== */

  _drawM2(nowS, dt) {
    const wallH = (this.h * 0.5) | 0;
    const benchBot = (this.h * 0.85) | 0;
    const floorY = (this.h * 0.72) | 0;
    const pad = max(10, round(this.w * 0.025));
    const gap = max(10, round(this.w * 0.022));
    const usableW = this.w - pad * 2;
    const sc = max(0.55, min(1.15, min(this.w / 620, this.h / 390)));

    this._drawBrassBackdrop(nowS, wallH, benchBot);
    const s = this.m2;
    if (s.speechT > 0) s.speechT = max(0, s.speechT - dt);

    // Non-overlapping horizontal zones inside [pad, this.w - pad]:
    // 1. Asymmetric Catbot zone on far right (tail left = 52 * catSc, whiskers right = 38 * catSc -> 90 * catSc)
    const catZoneW = min(100 * sc, usableW * 0.19);
    const catSc = min(sc * 0.74, catZoneW / 90);
    const catX = this.w - pad - 38 * catSc;

    // 2. Brass Charge Dial Gauge zone to the left of Catbot
    const gaugeZoneW = min(116 * sc, usableW * 0.25);
    const gx = this.w - pad - catZoneW - gap - gaugeZoneW * 0.5;
    const gr = min(44 * sc, gaugeZoneW * 0.46, (floorY - wallH * 0.35) * 0.48);
    const gy = floorY - gr - 12 * sc;

    // 3. 4 Wooden RAM Cubbies Shelf on the left
    const shelfX = pad;
    const shelfW = max(110, gx - gr - gap - shelfX);
    const shelfH = round(122 * sc);
    const shelfY = floorY - shelfH;
    this._shadow(shelfX + shelfW / 2, floorY + 5 * sc, shelfW * 0.48, 8 * sc);
    this._box(shelfX, shelfY, shelfW, shelfH, 7, '#583A26', PAL.outline, 2.2);

    const cubbies = [
      { id: 'brass_tag', label: 'BASE_BOOST', val: '25.0', kind: 'const', color: PAL.key },
      { id: 'zero_cubby', label: 'empty_cubby', val: '0', kind: 'zero', color: PAL.tape },
      { id: 'float_cubby', label: 'fuel', val: `${s.fuel}`, kind: 'var', color: s.frost ? PAL.frost : PAL.speaker },
      { id: 'caliper_gauge', label: 'coins', val: `${s.coins}`, kind: 'var', color: PAL.coin },
    ];
    const cellPad = max(6, round(8 * sc));
    const cw = (shelfW - cellPad * 3) / 2;
    const ch = (shelfH - cellPad * 3) / 2;
    const cubbyBounds = [];
    cubbies.forEach((cb, i) => {
      const col = i % 2;
      const row = (i / 2) | 0;
      const cx = shelfX + cellPad + col * (cw + cellPad);
      const cy = shelfY + cellPad + row * (ch + cellPad);
      const active = this.activeToyId === cb.id || this.hoverId === cb.id;
      this._box(cx, cy, cw, ch, 5, '#271A15', active ? '#ECC078' : '#7C5A3B', active ? 2 : 1.4);

      const textMaxW = max(20, cw - 12);
      this.ctx.fillStyle = '#D5BC94';
      this.ctx.font = `700 ${round(max(8.5, 9.5 * sc))}px monospace`;
      this.ctx.textAlign = 'left';
      this.ctx.textBaseline = 'top';
      this.ctx.fillText(cb.label, cx + 6, cy + 5, textMaxW);

      this.ctx.fillStyle = cb.color;
      this.ctx.font = `800 ${round(max(12, 16 * sc))}px monospace`;
      this.ctx.textBaseline = 'bottom';
      this.ctx.fillText(cb.val, cx + 6, cy + ch - 5, textMaxW);

      if (s.frost && (cb.label === 'fuel' || cb.label === 'coins')) {
        // Frost icicles
        this.ctx.fillStyle = 'rgba(142, 216, 248, 0.72)';
        for (let k = 0; k < 5; k++) {
          const ix = cx + 6 + k * ((cw - 16) / 5);
          this.ctx.beginPath();
          this.ctx.moveTo(ix, cy);
          this.ctx.lineTo(ix + 4, cy + 10 + (k % 2) * 5);
          this.ctx.lineTo(ix + 8, cy);
          this.ctx.closePath();
          this.ctx.fill();
        }
      }
      cubbyBounds.push({ id: cb.id, label: cb.label, x: cx, y: cy, w: cw, h: ch });
      this.hits.push({ id: cb.id, x: cx, y: cy, w: cw, h: ch, fn: () => this.onToyClick(cb.id) });
    });

    // Brass Charge Dial Gauge
    const pedW = min(44 * sc, gr);
    this._shadow(gx, floorY + 4 * sc, min(40 * sc, gr * 0.92), 7 * sc);
    this._box(gx - pedW / 2, floorY - 22 * sc, pedW, 22 * sc, 4, PAL.benchFront, PAL.outline, 2);
    this._circ(gx, gy, gr, '#251B18', PAL.key, 3.5);
    this._circ(gx, gy, max(4, gr - 6 * sc), '#1A1312', '#6E5238', 1.4);

    // Dial arc
    const pct = max(0, min(1.25, s.charge / 100));
    this.ctx.beginPath();
    this.ctx.arc(gx, gy, max(4, gr - 11 * sc), PI * 0.78, PI * 0.78 + PI * 1.44 * min(1, pct));
    this.ctx.strokeStyle = s.frost ? PAL.frost : s.charge >= 100 ? PAL.emerald : PAL.key;
    this.ctx.lineWidth = max(3, 5.5 * sc);
    this.ctx.lineCap = 'round';
    this.ctx.stroke();

    // Needle
    const nang = PI * 0.78 + PI * 1.44 * pct;
    const needleLen = max(6, gr - 15 * sc);
    this._line(gx, gy, gx + cos(nang) * needleLen, gy + sin(nang) * needleLen, '#FFE49E', 2.6);
    this._circ(gx, gy, max(3, 4.8 * sc), PAL.key, PAL.outline, 1.5);

    this.ctx.fillStyle = '#F5DFB8';
    this.ctx.font = `800 ${round(max(9, 11 * sc))}px monospace`;
    this.ctx.textAlign = 'center';
    this.ctx.textBaseline = 'middle';
    this.ctx.fillText(`${s.charge.toFixed(0)} / 100`, gx, gy + min(24 * sc, gr * 0.52), gr * 1.45);
    this._tag(gx, floorY + 12 * sc, 'f32(charge)', this.activeToyId === 'caliper_gauge', sc);

    // Catbot in its dedicated right-hand zone
    this._drawCatbot(catX, floorY, catSc, nowS, { mood: s.frost ? 'dizzy' : 'happy' });

    this._m2LayoutBounds = {
      stageW: this.w,
      shelf: { x: shelfX, w: shelfW },
      cubbies: cubbyBounds,
      gauge: { x: gx - gr, w: gr * 2 },
      catbot: { x: catX - 52 * catSc, w: 90 * catSc },
    };

    // Spilled golden overflow gears
    s.gears.forEach((g) => {
      g.x += g.vx * dt;
      g.y += g.vy * dt;
      g.vy += 460 * dt;
      g.rot += g.vr * dt;
      if (g.y > floorY - 6) {
        g.y = floorY - 6;
        g.vy *= -0.45;
        g.vx *= 0.78;
      }
      this.ctx.save();
      this.ctx.translate(g.x, g.y);
      this.ctx.rotate(g.rot);
      this._circ(0, 0, 8 * sc, PAL.coin, PAL.outline, 1.6);
      this._circ(0, 0, 3 * sc, PAL.benchFront);
      this.ctx.restore();
    });

    if (s.speech && s.speechT > 0) this._bubble(gx, gy - gr - 10, s.speech, sc);
  }

  /* ==================== SCENE 3: M3 BRASS GEAR CONVEYOR ==================== */

  _drawM3(nowS, dt) {
    const wallH = (this.h * 0.5) | 0;
    const benchBot = (this.h * 0.85) | 0;
    const floorY = (this.h * 0.72) | 0;
    const sc = max(0.75, min(1.15, min(this.w / 600, this.h / 390)));

    this._drawBrassBackdrop(nowS, wallH, benchBot);
    const s = this.m3;
    if (s.speechT > 0) s.speechT = max(0, s.speechT - dt);
    if (!this.reducedMotion) {
      const spd = s.overdrive ? 260 : s.quiet ? 0 : s.reverse ? -90 : 48;
      s.beltPos = (s.beltPos + dt * spd + 1000) % 24;
    }

    // Conveyor Belt Frame
    const bx = this.w * 0.08;
    const bw = this.w * 0.56;
    const by = floorY - 46 * sc;
    this._shadow(bx + bw / 2, floorY + 5 * sc, bw * 0.5, 8 * sc);
    this._box(bx, by, bw, 28 * sc, 14 * sc, '#33241D', PAL.key, 2.2);

    // Belt slats
    for (let x = bx + 16 + (s.beltPos % 24); x < bx + bw - 16; x += 24) {
      this._line(x, by + 4 * sc, x, by + 24 * sc, '#8C6639', 2);
    }
    this._circ(bx + 14 * sc, by + 14 * sc, 9 * sc, PAL.key, PAL.outline, 1.8);
    this._circ(bx + bw - 14 * sc, by + 14 * sc, 9 * sc, PAL.key, PAL.outline, 1.8);
    this.hits.push({ id: 'belt_gear', x: bx, y: by - 16, w: bw, h: 52, fn: () => this.onToyClick('belt_gear') });

    // 5 Gears on the belt
    const speeds = [15, 40, 95, 140, 210];
    speeds.forEach((sp, i) => {
      const gx = bx + 28 * sc + i * ((bw - 56 * sc) / 4);
      const sorted = i < s.steps;
      const gy = by - (sorted ? 14 * sc : 22 * sc) + (s.stutter && i === 4 ? sin(nowS * 20) * 3 : 0);
      const col = sp < 40 ? PAL.tape : sp <= 140 ? PAL.key : PAL.speaker;
      this._circ(gx, gy, 13 * sc, sorted ? col : '#6E5A4C', PAL.outline, 1.8);
      this.ctx.fillStyle = sorted ? '#1A120D' : '#F4DFB8';
      this.ctx.font = `800 ${round(8.8 * sc)}px monospace`;
      this.ctx.textAlign = 'center';
      this.ctx.textBaseline = 'middle';
      this.ctx.fillText(String(sp), gx, gy + 0.5);
    });
    this._tag(bx + bw / 2, floorY + 12 * sc, `0 ..< len(speeds) (${s.steps}/5)`, this.activeToyId === 'belt_gear', sc);

    // 3 Sorting Bins on Right
    const bins = [
      { id: 'slow_bin', label: 'Slow', range: '<40', count: s.slow, col: PAL.tape },
      { id: 'cruise_bin', label: 'Cruise', range: '40..=140', count: s.cruise, col: PAL.key },
      { id: 'bin_gate', label: 'Turbo', range: '>140', count: s.turbo, col: PAL.speaker },
    ];
    const startX = this.w * 0.67;
    const binW = (this.w * 0.28) / 3 - 4;
    bins.forEach((b, i) => {
      const x = startX + i * (binW + 6);
      const active = this.activeToyId === b.id || this.hoverId === b.id;
      this._box(x, floorY - 62 * sc, binW, 62 * sc, 6, '#2A1F1B', active ? '#FFD275' : b.col, active ? 2.2 : 1.6);
      this.ctx.fillStyle = b.col;
      this.ctx.font = `800 ${round(18 * sc)}px monospace`;
      this.ctx.textAlign = 'center';
      this.ctx.textBaseline = 'middle';
      this.ctx.fillText(String(b.count), x + binW / 2, floorY - 36 * sc);
      this.ctx.fillStyle = '#E5CBA4';
      this.ctx.font = `700 ${round(8.5 * sc)}px monospace`;
      this.ctx.fillText(b.label, x + binW / 2, floorY - 12 * sc);
      this.hits.push({ id: b.id, x, y: floorY - 64 * sc, w: binW, h: 66 * sc, fn: () => this.onToyClick(b.id) });
    });

    // Brass Steam Relief Governor Valve
    const vx = bx + bw * 0.2;
    const vy = by - 54 * sc;
    this._box(vx - 8 * sc, vy, 16 * sc, 24 * sc, 3, PAL.key, PAL.outline, 1.8);
    this._box(vx - 16 * sc, vy - 6 * sc, 32 * sc, 8 * sc, 3, s.overdrive ? PAL.ruby : '#C88D3D', PAL.outline, 1.6);
    if (s.overdrive && !this.reducedMotion && random() < 0.35) {
      s.steamPuffs.push({ x: vx, y: vy - 10 * sc, vx: (random() - 0.5) * 45, vy: -55 - random() * 55, life: 1, r: 6 + random() * 6 });
    }
    s.steamPuffs.forEach((p) => {
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.r += 14 * dt;
      p.life -= dt * 1.1;
      if (p.life > 0) {
        this.ctx.save();
        this.ctx.globalAlpha = p.life * 0.6;
        this._circ(p.x, p.y, p.r, '#F2E8D8');
        this.ctx.restore();
      }
    });
    s.steamPuffs = s.steamPuffs.filter((p) => p.life > 0);

    if (s.speech && s.speechT > 0) this._bubble(bx + bw * 0.5, by - 58 * sc, s.speech, sc);
  }

  /* ==================== SCENE 4: M4 PHOTOCOPY VS BRASS WIRE ==================== */

  _drawM4(nowS, dt) {
    const wallH = (this.h * 0.52) | 0;
    const benchBot = (this.h * 0.85) | 0;
    const floorY = (this.h * 0.71) | 0;
    const sc = max(0.74, min(1.2, min(this.w / 590, this.h / 380)));

    this._drawBrassBackdrop(nowS, wallH, benchBot);
    const s = this.m4;
    if (s.phase === 'copy' || s.phase === 'wire') s.t += dt;

    const catX = this.w * 0.21;
    const copX = this.w * 0.53;
    const binX = this.w * 0.71;
    const jackX = this.w * 0.87;

    if (s.phase === 'copy' && s.t >= 2.7) {
      s.tossed = true;
      s.speech = 'Still 1/3 HP?!';
    }
    const bounce = s.phase === 'wire' && s.t > 0.8 && s.t < 1.6 ? sin(((s.t - 0.8) / 0.8) * PI) * 28 * sc : 0;

    // Real Catbot
    const mood = s.snooze ? 'sleep' : s.supercharged ? 'supercharged' : s.hp >= s.maxHp ? 'happy' : 'dizzy';
    this._drawCatbot(catX, floorY, sc * 1.04, nowS, { mood, jY: bounce, port: true });
    for (let i = 0; i < 3; i++) {
      this._heart(catX + (i - 1) * 21 * sc, floorY - bounce - 118 * sc, 8 * sc, i < s.hp);
    }
    const catLabel = s.supercharged ? `Real cat (${s.hp}/${s.maxHp} HP!)` : `Real cat (${s.hp}/${s.maxHp})`;
    this._tag(catX, floorY + 13 * sc, catLabel, s.hp >= s.maxHp || this.activeToyId === 'heart_meter', sc);
    this.hits.push({ id: 'heart_meter', x: catX - 42 * sc, y: floorY - 126 * sc, w: 84 * sc, h: 138 * sc, fn: () => this.onToyClick('heart_meter') });

    // Photocopier (heal(cat))
    const shake = s.phase === 'copy' && s.t < 0.7 ? sin(s.t * 55) * 2.5 : 0;
    const cx = copX + shake;
    this._shadow(copX, floorY + 4 * sc, 38 * sc, 8 * sc);
    this._box(cx - 35 * sc, floorY - 56 * sc, 70 * sc, 56 * sc, 7 * sc, PAL.copier, PAL.outline, 2);
    this._box(cx - 37 * sc, floorY - 64 * sc, 74 * sc, 10 * sc, 4 * sc, PAL.botAccent, PAL.outline, 1.8);
    if (s.phase === 'copy' && s.t < 0.85) {
      this.ctx.fillStyle = '#5BE89B';
      this.ctx.fillRect(cx - 28 * sc + (s.t / 0.85) * 52 * sc, floorY - 55 * sc, 7 * sc, 5 * sc);
    }
    this._box(cx - 25 * sc, floorY - 44 * sc, 32 * sc, 14 * sc, 3 * sc, '#232930', PAL.outline, 1.2);
    this.ctx.fillStyle = '#91F2B5';
    this.ctx.font = `800 ${round(9 * sc)}px monospace`;
    this.ctx.textAlign = 'center';
    this.ctx.textBaseline = 'middle';
    this.ctx.fillText('COPY', cx - 9 * sc, floorY - 37 * sc);
    this._circ(cx + 20 * sc, floorY - 37 * sc, 5 * sc, '#45B874', PAL.outline, 1.4);
    this._box(cx - 24 * sc, floorY - 20 * sc, 48 * sc, 8 * sc, 3 * sc, '#2A231E', PAL.outline, 1);
    this._tag(copX, floorY + 13 * sc, 'heal(cat) Copy', this.activeToyId === 'photocopier' || this.hoverId === 'photocopier', sc);
    this.hits.push({ id: 'photocopier', x: copX - 40 * sc, y: floorY - 70 * sc, w: 80 * sc, h: 104 * sc, fn: () => this.onToyClick('photocopier') });

    // Wastebasket
    this._shadow(binX, floorY + 4 * sc, 21 * sc, 6 * sc);
    if (s.tossed) {
      this._circ(binX - 3 * sc, floorY - 36 * sc, 9 * sc, '#FFFDF7', PAL.outline, 1.5);
      this._circ(binX + 6 * sc, floorY - 33 * sc, 7 * sc, '#F3EBDC', PAL.outline, 1.5);
    }
    this.ctx.beginPath();
    this.ctx.moveTo(binX - 19 * sc, floorY - 34 * sc);
    this.ctx.lineTo(binX + 19 * sc, floorY - 34 * sc);
    this.ctx.lineTo(binX + 14 * sc, floorY);
    this.ctx.lineTo(binX - 14 * sc, floorY);
    this.ctx.closePath();
    this.ctx.fillStyle = PAL.basket;
    this.ctx.fill();
    this.ctx.strokeStyle = PAL.outline;
    this.ctx.lineWidth = 2;
    this.ctx.stroke();
    [-8, 0, 8].forEach((dx) => this._line(binX + dx * sc, floorY - 32 * sc, binX + dx * 0.72 * sc, floorY - 2 * sc, 'rgba(255,252,244,0.3)', 1.2));
    if (s.tossed) this._tag(binX, floorY + 13 * sc, 'Tossed!', false, sc);

    // Animated paper photocopy -> stamp -> toss
    if (s.phase === 'copy' && s.t > 0.5 && s.t < 2.75) {
      const d = s.t - 0.5;
      if (d < 1.45) {
        const py = floorY - (40 + min(1, d / 0.45) * 62) * sc;
        this._box(copX - 26 * sc, py - 32 * sc, 52 * sc, 44 * sc, 3 * sc, '#FFFDF9', PAL.outline, 1.8);
        for (let w = 0; w < 3; w++) this._heart(copX + (w - 1) * 12 * sc, py - 21 * sc, 4.4 * sc, d >= 0.82 || w === 0);
        if (d > 0.62 && d < 1.25) {
          const sy = d < 0.82 ? py - 66 * sc + ((d - 0.62) / 0.2) * 30 * sc : py - 36 * sc - ((d - 0.82) / 0.43) * 26 * sc;
          this._box(copX - 18 * sc, sy, 36 * sc, 11 * sc, 3 * sc, '#C94C38', PAL.outline, 1.6);
          this._box(copX - 6 * sc, sy - 14 * sc, 12 * sc, 15 * sc, 4 * sc, '#8A5833', PAL.outline, 1.6);
        }
      } else {
        const k = min(1, (d - 1.45) / 0.72);
        const px = copX + (binX - copX) * k;
        const py = (floorY - 102 * sc) * (1 - k) + (floorY - 36 * sc) * k - sin(k * PI) * 52 * sc;
        this._circ(px, py, 10 * sc, '#FFFDF7', PAL.outline, 1.6);
      }
    }

    // Brass Pointer Wire Jack (heal(&cat))
    this._shadow(jackX, floorY + 4 * sc, 24 * sc, 6.5 * sc);
    this._box(jackX - 21 * sc, floorY - 48 * sc, 42 * sc, 48 * sc, 7 * sc, '#4C3628', PAL.outline, 2);
    this._circ(jackX, floorY - 28 * sc, 10 * sc, PAL.wire, PAL.outline, 1.8);
    this._circ(jackX, floorY - 28 * sc, 4 * sc, '#241811');
    this._tag(jackX, floorY + 13 * sc, 'heal(&cat)', s.wired || this.activeToyId === 'wire_jack' || this.hoverId === 'wire_jack', sc);
    this.hits.push({ id: 'wire_jack', x: jackX - 30 * sc, y: floorY - 56 * sc, w: 60 * sc, h: 92 * sc, fn: () => this.onToyClick('wire_jack') });

    // Coiled Golden Brass Wire connecting socket -> Catbot chest port
    if (s.wired || this.activeToyId === 'wire_jack') {
      const prog = s.phase === 'wire' ? min(1, s.t / 0.62) : 0.22;
      const sx = jackX;
      const sy = floorY - 28 * sc;
      const ex = catX;
      const ey = floorY - bounce - 25.5 * sc;
      const tx = sx + (ex - sx) * prog;
      const ty = sy + (ey - sy) * prog;
      const mx = (sx + tx) * 0.5;
      const my = max(sy, ty) + (s.wired ? 28 : 12) * sc;
      this.ctx.save();
      this.ctx.beginPath();
      this.ctx.moveTo(sx, sy);
      this.ctx.quadraticCurveTo(mx, my, tx, ty);
      this.ctx.lineCap = 'round';
      this.ctx.strokeStyle = PAL.outline;
      this.ctx.lineWidth = 8.5 * sc;
      this.ctx.stroke();
      this.ctx.strokeStyle = PAL.wire;
      this.ctx.lineWidth = 4.5 * sc;
      this.ctx.stroke();
      if (s.wired && prog >= 0.85) {
        for (let k = 0; k < 3; k++) {
          const u = (nowS * 1.15 + k * 0.33) % 1;
          const bx = (1 - u) * (1 - u) * sx + 2 * (1 - u) * u * mx + u * u * tx;
          const by = (1 - u) * (1 - u) * sy + 2 * (1 - u) * u * my + u * u * ty;
          this._circ(bx, by, 5 * sc, PAL.wireGlow);
        }
      }
      this._circ(tx, ty, 6 * sc, PAL.wireGlow, PAL.outline, 1.6);
      this.ctx.restore();
    }

    if (s.speech) this._bubble(catX, floorY - bounce - 140 * sc, s.speech, sc);
  }

  /* ==================== SCENE 5: M5 COIN TRAY & POINTER LOOPS ==================== */

  _drawM5(nowS, dt) {
    const wallH = (this.h * 0.5) | 0;
    const benchBot = (this.h * 0.85) | 0;
    const floorY = (this.h * 0.72) | 0;
    const sc = max(0.74, min(1.18, min(this.w / 600, this.h / 380)));

    this._drawBrassBackdrop(nowS, wallH, benchBot);
    const s = this.m5;
    if (s.ghostT > 0) s.ghostT = max(0, s.ghostT - dt);
    if (s.speechT > 0) s.speechT = max(0, s.speechT - dt);

    // HUD Stamp Plaque
    const px = this.w * 0.68;
    const py = wallH - 72 * sc;
    this._box(px, py, 148 * sc, 42 * sc, 7, '#2A1F1B', this.activeToyId === 'hud_stamp' ? '#FFD275' : PAL.key, 2);
    this.ctx.fillStyle = '#FFD275';
    this.ctx.font = `800 ${round(13 * sc)}px monospace`;
    this.ctx.textAlign = 'center';
    this.ctx.textBaseline = 'middle';
    this.ctx.fillText(s.hudLabel, px + 74 * sc, py + 21 * sc);
    this.hits.push({ id: 'hud_stamp', x: px, y: py, w: 148 * sc, h: 44 * sc, fn: () => this.onToyClick('hud_stamp') });

    // Coin Tray
    const tx = this.w * 0.14;
    const tw = this.w * 0.72;
    this._shadow(tx + tw / 2, floorY + 5 * sc, tw * 0.5, 8 * sc);
    this._box(tx, floorY - 18 * sc, tw, 18 * sc, 5, '#3C271B', PAL.key, 2);
    this.hits.push({ id: 'coin_tray', x: tx, y: floorY - 36 * sc, w: tw, h: 48 * sc, fn: () => this.onToyClick('coin_tray') });

    const coins = [
      { label: 'Copper · 1', rx: 0.24, col: '#D07A48', inRange: true },
      { label: 'Brass · 5', rx: 0.42, col: '#D8A657', inRange: true },
      { label: 'Gold · 10', rx: 0.60, col: '#FFD275', inRange: true },
      { label: 'Far · 10', rx: 0.80, col: '#7A6855', inRange: false },
    ];
    coins.forEach((c, idx) => {
      const cx = this.w * c.rx;
      const collected = c.inRange && idx < s.collected;
      const bob = sin(nowS * 3 + idx) * 3 * sc;
      if (!collected) {
        this._circ(cx, floorY - 34 * sc + bob, 14 * sc, c.col, PAL.outline, 2);
        this._circ(cx, floorY - 34 * sc + bob, 7 * sc, 'rgba(255,252,240,0.28)');
      } else {
        this._circ(cx, floorY - 26 * sc, 11 * sc, 'rgba(255,210,117,0.16)', '#7C5D3B', 1.5);
      }
      if (s.ghostT > 0 && c.inRange) {
        const rise = ((4.5 - s.ghostT) * 22 + idx * 8) % 52;
        this.ctx.save();
        this.ctx.globalAlpha = 0.45 * (1 - rise / 52);
        this._circ(cx, floorY - 40 * sc - rise, 13 * sc, '#E8F4FA', '#9BC5D8', 1.5);
        this.ctx.restore();
      }
      this._tag(cx, floorY + 12 * sc, c.label, collected, sc * 0.92);
    });

    this._drawCatbot(this.w * 0.12, floorY, sc * 0.9, nowS, { mood: s.passed ? 'happy' : s.ghostT > 0 ? 'dizzy' : 'happy' });
    if (s.speech && s.speechT > 0) this._bubble(this.w * 0.48, floorY - 96 * sc, s.speech, sc);
  }

  /* ==================== SCENE 6: M6 VACUUM TUBES & ZERO LEAKS ==================== */

  _drawM6(nowS, dt) {
    const wallH = (this.h * 0.5) | 0;
    const benchBot = (this.h * 0.85) | 0;
    const floorY = (this.h * 0.72) | 0;
    const sc = max(0.75, min(1.18, min(this.w / 600, this.h / 390)));

    this._drawBrassBackdrop(nowS, wallH, benchBot, { hideWallTubes: true });
    const s = this.m6;
    if (s.trapdoorT > 0) s.trapdoorT = max(0, s.trapdoorT - dt);
    if (s.speechT > 0) s.speechT = max(0, s.speechT - dt);

    // 3 Large Bench Vacuum Tubes wired to Tracking_Allocator
    const tubes = [
      { id: 'tube_heap', title: 'HEAP LEAKS', val: `${s.leaks}`, alert: s.leaks > 0, pct: min(1, s.leaks / 4) },
      { id: 'tube_map', title: 'HEAP BYTES', val: `${s.leakedBytes} B`, alert: s.leakedBytes > 0, pct: min(1, s.leakedBytes / 256) },
      { id: 'json_tube', title: 'TEMP BYTES', val: `${s.tempLeakedBytes} B`, alert: s.tempLeakedBytes > 0, pct: min(1, s.tempLeakedBytes / 192) },
    ];
    tubes.forEach((tb, i) => {
      const tx = this.w * (0.2 + i * 0.22);
      const active = this.activeToyId === tb.id || this.hoverId === tb.id;
      const tw = 50 * sc;
      const th = 104 * sc;
      const ty = floorY - th - 16 * sc;

      this._shadow(tx, floorY + 4 * sc, 30 * sc, 7 * sc);
      // Pedestal
      this._box(tx - 28 * sc, floorY - 18 * sc, 56 * sc, 18 * sc, 4, '#4B3224', active ? '#FFD275' : PAL.key, 2);
      // Glass dome
      const pulse = this.reducedMotion ? 0.85 : 0.78 + sin(nowS * 4 + i) * 0.16;
      this._box(tx - tw / 2, ty, tw, th, 24 * sc, tb.alert ? 'rgba(224, 82, 66, 0.2)' : 'rgba(255, 214, 140, 0.14)', active ? '#FFD275' : '#9B7850', 2);
      // Rising meniscus inside tube when leaking
      if (tb.alert) {
        const fh = max(18 * sc, th * 0.72 * max(0.3, tb.pct));
        this._box(tx - tw / 2 + 4, ty + th - fh, tw - 8, fh - 2, 12 * sc, `rgba(224, 82, 66, ${0.58 * pulse})`, 'transparent', 0);
      } else {
        // Serene amber filament
        this.ctx.strokeStyle = `rgba(255, 206, 108, ${pulse})`;
        this.ctx.lineWidth = 2.6;
        this.ctx.beginPath();
        this.ctx.moveTo(tx - 9 * sc, ty + th - 16 * sc);
        this.ctx.lineTo(tx, ty + 28 * sc);
        this.ctx.lineTo(tx + 9 * sc, ty + th - 16 * sc);
        this.ctx.stroke();
      }
      // Value readout
      this.ctx.fillStyle = tb.alert ? '#FFD2C9' : '#FFE4A3';
      this.ctx.font = `800 ${round(11.5 * sc)}px monospace`;
      this.ctx.textAlign = 'center';
      this.ctx.textBaseline = 'middle';
      this.ctx.fillText(tb.val, tx, ty + th * 0.56);
      this._tag(tx, floorY + 12 * sc, tb.title, active || !tb.alert, sc * 0.9);
      this.hits.push({ id: tb.id, x: tx - 32 * sc, y: ty, w: 64 * sc, h: th + 34 * sc, fn: () => this.onToyClick(tb.id) });
    });

    // Right: Hinged Brass Scope Trapdoor ({ defer })
    const dx = this.w * 0.84;
    const dy = floorY - 52 * sc;
    const flapAngle = s.trapdoorT > 0 ? sin(min(1, s.trapdoorT) * PI) * 1.15 : 0;
    this._box(dx - 38 * sc, dy - 10 * sc, 76 * sc, 10 * sc, 3, '#3B281E', PAL.key, 1.8);
    this.ctx.save();
    this.ctx.translate(dx - 28 * sc, dy);
    this.ctx.rotate(flapAngle);
    this._box(0, 0, 56 * sc, 8 * sc, 3, PAL.key, PAL.outline, 1.8);
    this.ctx.restore();
    // Crate falling through lexical scope trapdoor
    const crateY = s.trapdoorT > 0 ? dy + (2.6 - s.trapdoorT) * 28 : dy - 26 * sc;
    this._box(dx - 13 * sc, min(floorY - 22 * sc, crateY), 26 * sc, 22 * sc, 4, PAL.crate, PAL.outline, 1.8);
    this._tag(dx, floorY + 12 * sc, '{ defer } trapdoor', this.activeToyId === 'trapdoor', sc * 0.9);
    this.hits.push({ id: 'trapdoor', x: dx - 40 * sc, y: dy - 38 * sc, w: 80 * sc, h: 98 * sc, fn: () => this.onToyClick('trapdoor') });

    if (s.speech && s.speechT > 0) this._bubble(this.w * 0.42, floorY - 136 * sc, s.speech, sc);
  }

  /* ==================== SCENE 7: M7 RAYLIB CARTRIDGE WINDOW ==================== */

  _drawM7(nowS, dt) {
    const wallH = (this.h * 0.5) | 0;
    const benchBot = (this.h * 0.85) | 0;
    const floorY = (this.h * 0.72) | 0;
    const sc = max(0.75, min(1.16, min(this.w / 600, this.h / 390)));

    this._drawBrassBackdrop(nowS, wallH, benchBot);
    const s = this.m7;
    if (s.snapT > 0) s.snapT = max(0, s.snapT - dt * 1.4);
    if (s.speechT > 0) s.speechT = max(0, s.speechT - dt);

    // Brass Raylib Cartridge on Left
    const cx = this.w * 0.2;
    const cy = floorY - 56 * sc - sin(s.snapT * PI) * 20 * sc;
    this._shadow(cx, floorY + 4 * sc, 36 * sc, 7 * sc);
    this._box(cx - 32 * sc, cy, 64 * sc, 56 * sc, 7, '#B8843B', PAL.outline, 2.2);
    this._box(cx - 24 * sc, cy + 10 * sc, 48 * sc, 24 * sc, 4, '#241916', '#6E5238', 1.4);
    this.ctx.fillStyle = '#FFD275';
    this.ctx.font = `800 ${round(9.5 * sc)}px monospace`;
    this.ctx.textAlign = 'center';
    this.ctx.textBaseline = 'middle';
    this.ctx.fillText('RAYLIB', cx, cy + 22 * sc);
    this._tag(cx, floorY + 12 * sc, 'vendor:raylib', this.activeToyId === 'cartridge_slot', sc);
    this.hits.push({ id: 'cartridge_slot', x: cx - 36 * sc, y: cy, w: 72 * sc, h: 74 * sc, fn: () => this.onToyClick('cartridge_slot') });

    // Brass Desktop Viewport Monitor on Right
    const vx = this.w * 0.36;
    const vw = this.w * 0.54;
    const vh = 152 * sc;
    const vy = floorY - vh;
    this._shadow(vx + vw / 2, floorY + 5 * sc, vw * 0.5, 9 * sc);
    this._box(vx, vy, vw, vh, 10, '#37261E', s.warnUnclosed ? PAL.ruby : PAL.key, 2.5);
    this._box(vx + 10, vy + 24, vw - 20, vh - 34, 6, s.opened ? '#1D1824' : '#120E14', '#6E5238', 1.5);

    // Title bar inside viewport
    this.ctx.fillStyle = '#F5DFB8';
    this.ctx.font = `700 ${round(9.5 * sc)}px monospace`;
    this.ctx.textAlign = 'left';
    this.ctx.textBaseline = 'middle';
    this.ctx.fillText('Catbot\'s Brass Workshop · 960x540', vx + 14, vy + 12);
    // Close latch indicator
    this._circ(vx + vw - 16, vy + 12, 5, s.closed ? PAL.emerald : s.warnUnclosed ? PAL.ruby : '#6E5238', PAL.outline, 1.2);

    // Mini Catbot inside viewport when opened
    if (s.opened) {
      this._drawCatbot(vx + vw * 0.5, vy + vh - 20, sc * 0.65, nowS, { mood: s.warnUnclosed ? 'dizzy' : 'happy', jY: s.frames > 0 ? abs(sin(nowS * (s.fast ? 9 : 3.5))) * 14 * sc : 0 });
    } else {
      this.ctx.fillStyle = '#8F7A66';
      this.ctx.font = `700 ${round(11 * sc)}px monospace`;
      this.ctx.textAlign = 'center';
      this.ctx.fillText('Click RUN to boot 60 FPS window', vx + vw / 2, vy + vh / 2 + 8);
    }
    this._tag(vx + vw / 2, floorY + 12 * sc, s.closed ? `60 FPS · ${s.frames} frames` : 'defer rl.CloseWindow()', s.closed, sc);
    this.hits.push({ id: 'viewport_frame', x: vx, y: vy, w: vw, h: vh, fn: () => this.onToyClick('viewport_frame') });

    if (s.speech && s.speechT > 0) this._bubble(vx + vw / 2, vy - 8, s.speech, sc);
  }

  /* ==================== SCENE 8: M8 PLAYABLE 60 FPS PLATFORMER ==================== */

  _drawM8(nowS, dt) {
    const s = this.m8;
    const sc = max(0.7, min(1.12, min(this.w / 620, this.h / 400)));
    const floorY = (this.h * 0.82) | 0;

    // Brass Diorama Arena Wall + Swinging Overhead Brass Lamp!
    this._drawBrassBackdrop(nowS, floorY, floorY + 26, { skipBench: true });
    if (s.speechT > 0) s.speechT = max(0, s.speechT - dt);
    if (s.modeT > 0) s.modeT = max(0, s.modeT - dt);

    // Subtle brass arches on back wall
    this.ctx.strokeStyle = 'rgba(200, 141, 61, 0.16)';
    this.ctx.lineWidth = 2;
    [this.w * 0.25, this.w * 0.75].forEach((ax) => {
      this.ctx.beginPath();
      this.ctx.arc(ax, floorY, 82 * sc, PI, 0);
      this.ctx.stroke();
    });

    const plats = [
      { x: this.w * 0.15, y: this.h * 0.63, w: this.w * 0.21, h: 15 * sc },
      { x: this.w * 0.42, y: this.h * 0.46, w: this.w * 0.22, h: 15 * sc },
      { x: this.w * 0.68, y: this.h * 0.59, w: this.w * 0.2, h: 15 * sc },
    ];

    // Physics integration driven by REAL compiled JUMP_VEL & GRAVITY!
    const moveSpd = 240 / this.w;
    if (s.keys.l) {
      s.vx = -moveSpd;
      s.facing = -1;
    } else if (s.keys.r) {
      s.vx = moveSpd;
      s.facing = 1;
    } else {
      s.vx *= pow(0.001, dt);
    }

    const prevY = floorY + s.py;
    s.px = max(0.07, min(0.93, s.px + s.vx * dt));

    if (s.mode === 'zero_g' && s.gravity <= 0) {
      s.vy = max(-110, min(60, s.vy + (s.gravity * 0.15 - 12) * dt));
      s.py = max(-this.h * 0.58, min(0, s.py + s.vy * dt));
      s.rot += dt * 1.4;
      s.grounded = false;
    } else {
      const clampedGrav = max(120, min(3600, s.gravity));
      s.vy += clampedGrav * dt;
      s.py += s.vy * dt;
      s.rot *= pow(0.01, dt);

      // Overhead brass lamp collision if rocketing upward!
      const lampHitY = -(floorY - 96);
      if (s.py < lampHitY && s.vy < 0) {
        s.py = lampHitY;
        s.vy = 140;
        this._bonkLamp(7.8);
        this.onStageAudio('clang');
        s.speech = 'CLANG!! Lamp Bonk!';
        s.speechT = 3.5;
      }

      const curY = floorY + s.py;
      const cx = s.px * this.w;
      let landed = false;
      if (s.vy >= 0) {
        for (const p of plats) {
          if (cx > p.x - 14 * sc && cx < p.x + p.w + 14 * sc && prevY <= p.y + 6 && curY >= p.y) {
            s.py = p.y - floorY;
            if (!s.grounded && s.vy > 130) {
              s.sq = s.gravity > 2200 ? 0.55 : 0.78;
              this._spawnDust(cx, p.y, s.gravity > 2200 ? 12 : 6);
              if (s.gravity > 2200) {
                this._triggerShake(0.3, 7);
                this.onStageAudio('thud');
              }
            }
            s.vy = 0;
            s.grounded = landed = true;
            break;
          }
        }
      }
      if (!landed && s.py >= 0) {
        if (!s.grounded && s.vy > 130) {
          s.sq = s.gravity > 2200 ? 0.52 : 0.78;
          this._spawnDust(s.px * this.w, floorY, s.gravity > 2200 ? 14 : 6);
          if (s.gravity > 2200) {
            this._triggerShake(0.35, 8);
            this.onStageAudio('thud');
          }
        }
        s.py = 0;
        s.vy = 0;
        s.grounded = true;
      } else if (!landed) {
        s.grounded = false;
      }
    }
    s.sq += (1 - s.sq) * min(1, dt * 10);

    // Floor & Brass Platforms
    this.ctx.fillStyle = PAL.platBody;
    this.ctx.fillRect(0, floorY, this.w, this.h - floorY);
    this.ctx.fillStyle = PAL.platTop;
    this.ctx.fillRect(0, floorY, this.w, 10 * sc);
    this._line(0, floorY, this.w, floorY, PAL.outline, 2);

    plats.forEach((p) => {
      this._box(p.x, p.y, p.w, p.h, 6, PAL.platBody, PAL.outline, 2);
      this._box(p.x + 1, p.y + 1, p.w - 2, 6 * sc, 4, PAL.platTop, 'transparent', 0);
    });

    // Spinning brass coins
    const catX = s.px * this.w;
    const catY = floorY + s.py;
    let gotCount = 0;
    s.coins.forEach((c, idx) => {
      if (c.got) {
        gotCount++;
        return;
      }
      const bx = c.rx * this.w;
      const by = c.ry * this.h + sin(nowS * 3.6 + idx) * 4 * sc;
      if (hypot(catX - bx, catY - 26 * sc - by) < 30 * sc) {
        c.got = true;
        gotCount++;
        this._spawnBurst(bx, by, 8, [PAL.coin, '#FFF2BA']);
        this.onStageAudio('coin');
        return;
      }
      this.ctx.save();
      this.ctx.translate(bx, by);
      this.ctx.scale(max(0.28, abs(cos(nowS * 3.2 + idx))), 1);
      this._circ(0, 0, 9.5 * sc, PAL.coin, PAL.outline, 1.8);
      this.ctx.beginPath();
      this.ctx.arc(0, 0, 4.5 * sc, 0, TAU);
      this.ctx.strokeStyle = '#FFFDF5';
      this.ctx.lineWidth = 1.4;
      this.ctx.stroke();
      this.ctx.restore();
    });
    if (gotCount === s.coins.length) {
      s.coins.forEach((c) => (c.got = false));
    }

    // Catbot Player
    const mood = s.mode === 'lamp_bonk' && s.modeT > 0 ? 'dizzy' : 'happy';
    this._drawCatbot(catX, catY, sc * 0.62, nowS, {
      mood,
      facing: s.facing,
      sq: s.sq,
      run: abs(s.vx) > 0.02 && s.grounded ? nowS * 18 : 0,
      tilt: s.rot || s.vx * 0.28,
      noShadow: s.mode === 'zero_g',
    });

    // Corner Physics Readout Badge (compact, non-overlapping)
    const bw = 186;
    const bx = this.w - bw - 10;
    const by = 10;
    this._box(bx, by, bw, 28, 7, PAL.tagBg, '#725439', 1.4);
    this._circ(bx + 15, by + 14, 5.5, PAL.coin, PAL.outline, 1.2);
    this.ctx.fillStyle = PAL.tagInk;
    this.ctx.font = '700 10.8px ui-monospace, Menlo, monospace';
    this.ctx.textAlign = 'left';
    this.ctx.textBaseline = 'middle';
    this.ctx.fillText(`${gotCount}/5 · JV ${round(s.jumpVel)} · G ${round(s.gravity)}`, bx + 26, by + 14.5);

    if (s.speech && s.speechT > 0) this._bubble(catX, catY - 72 * sc, s.speech, sc);
  }

  /* ==================== SCENE 9: M9 ZOETROPE SPRITE SLICER ==================== */

  _drawM9(nowS, dt) {
    const wallH = (this.h * 0.5) | 0;
    const benchBot = (this.h * 0.85) | 0;
    const floorY = (this.h * 0.72) | 0;
    const sc = max(0.74, min(1.16, min(this.w / 600, this.h / 390)));

    this._drawBrassBackdrop(nowS, wallH, benchBot);
    const s = this.m9;
    if (s.speechT > 0) s.speechT = max(0, s.speechT - dt);
    if (!this.reducedMotion) {
      s.frameAcc += dt;
      if (s.frameAcc >= 0.22) {
        s.frameAcc = 0;
        s.frameIdx = (s.frameIdx + 1) % 4;
      }
      s.runX += s.runDir * dt * 0.14;
      if (s.runX < 0.58) {
        s.runX = 0.58;
        s.runDir = 1;
        s.facingLeft = false;
      }
      if (s.runX > 0.86) {
        s.runX = 0.86;
        s.runDir = -1;
        s.facingLeft = true;
      }
    }

    // Left: 4x3 Sprite Sheet Grid + sliding srcrec brass caliper
    const sx = this.w * 0.08;
    const sy = floorY - 126 * sc;
    const cell = 38 * sc;
    this._box(sx - 6, sy - 6, cell * 4 + 12, cell * 3 + 12, 8, '#261C19', PAL.key, 2);
    for (let r = 0; r < 3; r++) {
      for (let c = 0; c < 4; c++) {
        const cx = sx + c * cell;
        const cy = sy + r * cell;
        const activeCell = r === 1 && c === s.frameIdx;
        this._box(cx + 2, cy + 2, cell - 4, cell - 4, 4, activeCell ? '#3F3024' : '#1B1418', activeCell ? '#FFD275' : '#574130', activeCell ? 2 : 1);
        this._drawCatbot(cx + cell * 0.5, cy + cell - 4, sc * 0.3, nowS, { mood: 'happy', facing: activeCell && s.facingLeft && s.mirrored ? -1 : 1, noShadow: true });
      }
    }
    this._tag(sx + cell * 2, floorY + 12 * sc, s.mirrored && s.facingLeft ? 'srcrec.width = -32' : 'srcrec.width = +32', s.mirrored, sc);
    this.hits.push({ id: 'zoetrope_drum', x: sx - 6, y: sy - 6, w: cell * 4 + 12, h: cell * 3 + 12, fn: () => this.onToyClick('zoetrope_drum') });

    // Right: Live Stage Frame + Foot Pivot Crosshair
    const catX = this.w * s.runX;
    const drawScale = s.mode === 'giant' ? sc * 1.9 : sc * 0.95;
    const renderFacing = s.facingLeft ? (s.mirrored ? -1 : 1) : 1;
    this._drawCatbot(catX, floorY, drawScale, nowS, {
      mood: s.mode === 'twist' ? 'dizzy' : 'happy',
      facing: renderFacing,
      run: nowS * 16,
    });
    // Foot pivot origin marker
    this._line(catX - 10, floorY, catX + 10, floorY, '#FFD275', 2);
    this._line(catX, floorY - 10, catX, floorY + 10, '#FFD275', 2);
    this._tag(this.w * 0.73, floorY + 12 * sc, s.mode === 'moonwalk' ? 'Moonwalking!' : 'origin = {w/2, h}', s.mode === 'pass', sc);
    this.hits.push({ id: 'stage_frame', x: this.w * 0.52, y: floorY - 130 * sc, w: this.w * 0.42, h: 145 * sc, fn: () => this.onToyClick('stage_frame') });

    if (s.speech && s.speechT > 0) this._bubble(catX, floorY - 115 * sc, s.speech, sc);
  }

  /* ==================== SCENE 10: M10 CAMERA2D LEVEL EDITOR ==================== */

  _drawM10(nowS, dt) {
    const wallH = (this.h * 0.5) | 0;
    const benchBot = (this.h * 0.85) | 0;
    const sc = max(0.74, min(1.15, min(this.w / 600, this.h / 390)));

    this._drawBrassBackdrop(nowS, wallH, benchBot);
    const s = this.m10;
    if (s.sweepT > 0) s.sweepT = max(0, s.sweepT - dt);
    if (s.speechT > 0) s.speechT = max(0, s.speechT - dt);

    // Blueprint Drafting Mat
    const mx = this.w * 0.08;
    const my = this.h * 0.22;
    const mw = this.w * 0.84;
    const mh = this.h * 0.58;
    this._box(mx, my, mw, mh, 9, '#1A2633', PAL.key, 2.2);

    this.ctx.save();
    this._rr(mx + 2, my + 2, mw - 4, mh - 4, 7);
    this.ctx.clip();

    const visualZoom = s.mode === 'microscope' ? 2.1 : s.mode === 'telescope' ? 0.5 : 1.0;
    this.ctx.translate(mx + mw / 2, my + mh / 2);
    this.ctx.scale(visualZoom, visualZoom);
    this.ctx.translate(-(mx + mw / 2), -(my + mh / 2));

    // Blueprint grid
    this.ctx.strokeStyle = 'rgba(130, 185, 224, 0.14)';
    this.ctx.lineWidth = 1;
    for (let x = mx; x < mx + mw; x += 24) this._line(x, my, x, my + mh, 'rgba(130, 185, 224, 0.12)', 1);
    for (let y = my; y < my + mh; y += 24) this._line(mx, y, mx + mw, y, 'rgba(130, 185, 224, 0.12)', 1);

    // Bricks
    s.bricks.forEach((b, idx) => {
      const bx = b.x * this.w;
      const by = b.y * this.h;
      const bw = b.w * this.w;
      const bh = b.h * this.h;
      if (b.erased) {
        this.ctx.setLineDash([4, 4]);
        this._box(bx, by, bw, bh, 5, 'rgba(90, 200, 138, 0.12)', PAL.emerald, 1.4);
        this.ctx.setLineDash([]);
      } else {
        const skippedWarn = s.mode === 'skip' && b.target;
        this._box(bx, by, bw, bh, 5, skippedWarn ? '#6E2B25' : PAL.platBody, skippedWarn ? PAL.ruby : PAL.platTop, 2);
        if (skippedWarn) {
          this.ctx.fillStyle = '#FFD0C8';
          this.ctx.font = '800 10px monospace';
          this.ctx.textAlign = 'center';
          this.ctx.textBaseline = 'middle';
          this.ctx.fillText('SKIPPED!', bx + bw / 2, by + bh / 2);
        }
      }
      if (idx === 0) {
        this._drawCatbot(bx + bw * 0.5, by, sc * 0.45, nowS, { mood: s.mode === 'skip' ? 'dizzy' : 'happy', noShadow: true });
      }
    });

    // Sweeper Arm Animation
    if (s.sweepT > 0) {
      const prog = 1 - s.sweepT / 2.0;
      const armX = s.mode === 'pass' ? mx + mw * (0.8 - prog * 0.65) : mx + mw * (0.15 + prog * 0.65);
      this._line(armX, my, armX, my + mh, s.mode === 'pass' ? '#FFD275' : PAL.ruby, 2.5);
    }

    // Live World Crosshair
    const cx = this.pointer.inside ? this.pointer.x : mx + mw * 0.32;
    const cy = this.pointer.inside ? this.pointer.y : my + mh * 0.54;
    this._line(cx - 12, cy, cx + 12, cy, '#FFD275', 1.6);
    this._line(cx, cy - 12, cx, cy + 12, '#FFD275', 1.6);
    this._circ(cx, cy, 4, 'transparent', '#FFD275', 1.4);

    this.ctx.restore();

    this._tag(mx + mw * 0.28, my + mh + 10, `zoom ${s.zoom.toFixed(2)}x · Click blueprint to add/erase`, s.mode === 'pass', sc * 0.92);
    this._tag(mx + mw * 0.78, my + mh + 10, `world (${round(s.worldX)}, ${round(s.worldY)})`, false, sc * 0.92);
    if (s.speech && s.speechT > 0) this._bubble(mx + mw * 0.5, my + 24, s.speech, sc);
  }

  /* ==================== SCENE 11: M11 ARENA & TEMP ALLOCATOR TUBES ==================== */

  _drawM11(nowS, dt) {
    const wallH = (this.h * 0.5) | 0;
    const benchBot = (this.h * 0.85) | 0;
    const floorY = (this.h * 0.73) | 0;
    const sc = max(0.75, min(1.16, min(this.w / 600, this.h / 390)));

    this._drawBrassBackdrop(nowS, wallH, benchBot, { hideWallTubes: true });
    const s = this.m11;
    if (s.flushT > 0) s.flushT = max(0, s.flushT - dt);
    if (s.speechT > 0) s.speechT = max(0, s.speechT - dt);

    // Twin Giant Glass Vacuum Tubes
    const gauges = [
      { id: 'heap_tube', label: 'virtual.Arena (Heap)', bytes: s.leakedBytes, alert: s.leakedBytes > 0 || s.leaks > 0, x: this.w * 0.24 },
      { id: 'temp_tube', label: 'context.temp_allocator', bytes: s.tempLeakedBytes, alert: s.tempLeakedBytes > 0, x: this.w * 0.50 },
    ];
    gauges.forEach((g, idx) => {
      const tw = 66 * sc;
      const th = 122 * sc;
      const ty = floorY - th - 16 * sc;
      const active = this.activeToyId === g.id || this.hoverId === g.id;

      this._shadow(g.x, floorY + 4 * sc, 38 * sc, 8 * sc);
      this._box(g.x - 38 * sc, floorY - 18 * sc, 76 * sc, 18 * sc, 5, '#4A3123', active ? '#FFD275' : PAL.key, 2);
      this._box(g.x - tw / 2, ty, tw, th, 28 * sc, g.alert ? 'rgba(224, 82, 66, 0.2)' : 'rgba(255, 214, 140, 0.14)', active ? '#FFD275' : '#9B7850', 2.2);

      if (g.alert) {
        const fh = max(24 * sc, th * 0.68);
        this._box(g.x - tw / 2 + 5, ty + th - fh, tw - 10, fh - 2, 14 * sc, 'rgba(224, 82, 66, 0.58)', 'transparent', 0);
      } else {
        const glow = s.flushT > 0 ? 1 : 0.78 + sin(nowS * 3 + idx) * 0.12;
        this.ctx.strokeStyle = `rgba(255, 212, 118, ${glow})`;
        this.ctx.lineWidth = 3;
        this.ctx.beginPath();
        this.ctx.moveTo(g.x - 11 * sc, ty + th - 18 * sc);
        this.ctx.lineTo(g.x, ty + 30 * sc);
        this.ctx.lineTo(g.x + 11 * sc, ty + th - 18 * sc);
        this.ctx.stroke();
      }

      this.ctx.fillStyle = g.alert ? '#FFD2C9' : '#FFE6A8';
      this.ctx.font = `800 ${round(13 * sc)}px monospace`;
      this.ctx.textAlign = 'center';
      this.ctx.textBaseline = 'middle';
      this.ctx.fillText(`${g.bytes} B`, g.x, ty + th * 0.56);
      this._tag(g.x, floorY + 12 * sc, g.label, active || !g.alert, sc * 0.9);
      this.hits.push({ id: g.id, x: g.x - 40 * sc, y: ty, w: 80 * sc, h: th + 34 * sc, fn: () => this.onToyClick(g.id) });
    });

    // Right: 24-Tile Brass Arena Mosaic (6x4)
    const mx = this.w * 0.67;
    const my = floorY - 114 * sc;
    const tile = 22 * sc;
    this._box(mx - 8, my - 8, tile * 6 + 16, tile * 4 + 16, 8, '#281E1A', PAL.key, 2);
    for (let i = 0; i < 24; i++) {
      const col = i % 6;
      const row = (i / 6) | 0;
      const lit = i < s.builtTiles;
      this._box(mx + col * tile + 2, my + row * tile + 2, tile - 4, tile - 4, 3, lit ? (s.clean ? '#C88D3D' : '#85583B') : '#1A1315', PAL.outline, 1.2);
    }
    this._tag(mx + tile * 3, floorY + 12 * sc, `${s.builtTiles} Arena Tiles`, s.clean, sc * 0.9);

    if (s.speech && s.speechT > 0) this._bubble(this.w * 0.37, floorY - 152 * sc, s.speech, sc);
  }

  /* ==================== SCENE 12: M12 GRAND BRASS FINALE ==================== */

  _drawM12(nowS, dt) {
    const wallH = (this.h * 0.5) | 0;
    const benchBot = (this.h * 0.85) | 0;
    const floorY = (this.h * 0.72) | 0;
    const sc = max(0.74, min(1.16, min(this.w / 600, this.h / 390)));

    this._drawBrassBackdrop(nowS, wallH, benchBot);
    const s = this.m12;
    if (s.beamT > 0) s.beamT = max(0, s.beamT - dt);
    if (s.speechT > 0) s.speechT = max(0, s.speechT - dt);

    // 1. State Machine Brass Rotary Dial
    const dx = this.w * 0.18;
    const dy = floorY - 56 * sc;
    const dr = 38 * sc;
    this._shadow(dx, floorY + 4 * sc, 36 * sc, 7 * sc);
    this._circ(dx, dy, dr, '#2A1F1B', this.activeToyId === 'switchboard' ? '#FFD275' : PAL.key, 2.8);
    const screenAngles = { TITLE: -PI * 0.75, PLAYING: -PI * 0.5, VICTORY: -PI * 0.25 };
    const ang = screenAngles[s.screen] ?? -PI * 0.5;
    this._line(dx, dy, dx + cos(ang) * (dr - 10 * sc), dy + sin(ang) * (dr - 10 * sc), '#FFD275', 3.5);
    this._circ(dx, dy, 6 * sc, PAL.key, PAL.outline, 1.5);
    this._tag(dx, floorY + 12 * sc, `Screen: ${s.screen}`, this.activeToyId === 'switchboard', sc * 0.92);
    this.hits.push({ id: 'switchboard', x: dx - dr, y: dy - dr, w: dr * 2, h: dr * 2 + 24, fn: () => this.onToyClick('switchboard') });

    // 2. Generational Slot Pool {idx:0, gen:3} vs Stale Handle {idx:0, gen:1}
    const sx = this.w * 0.50;
    const sy = floorY - 56 * sc;
    this._box(sx - 44 * sc, sy - 38 * sc, 88 * sc, 86 * sc, 9, '#2A1F1B', s.mode === 'aba' ? PAL.ruby : PAL.key, 2.2);
    this.ctx.fillStyle = '#E5CBA4';
    this.ctx.font = `700 ${round(9.5 * sc)}px monospace`;
    this.ctx.textAlign = 'center';
    this.ctx.textBaseline = 'middle';
    this.ctx.fillText('SLOT 0 · gen:3', sx, sy - 24 * sc);
    this._drawCatbot(sx, sy + 36 * sc, sc * 0.48, nowS, { mood: s.mode === 'aba' ? 'spark' : 'happy', noShadow: true });

    // Protective Generational Brass Shield
    if (s.staleRejected || s.mode === 'pass') {
      this.ctx.beginPath();
      this.ctx.arc(sx - 38 * sc, sy + 4 * sc, 36 * sc, PI * 0.65, PI * 1.35);
      this.ctx.strokeStyle = '#FFD275';
      this.ctx.lineWidth = 4.5 * sc;
      this.ctx.stroke();
    }
    if (s.beamT > 0) {
      const startX = dx + dr + 8;
      const stopX = s.mode === 'aba' ? sx - 6 : sx - 68 * sc;
      this._line(startX, sy + 4 * sc, stopX, sy + 4 * sc, s.mode === 'aba' ? PAL.ruby : '#FFD275', 3.5);
    }
    this._tag(sx, floorY + 12 * sc, s.mode === 'aba' ? 'ABA Hijack (gen:1)' : '{idx, gen} Guarded', s.staleRejected, sc * 0.92);
    this.hits.push({ id: 'slot_shield', x: sx - 46 * sc, y: sy - 40 * sc, w: 92 * sc, h: 96 * sc, fn: () => this.onToyClick('slot_shield') });

    // 3. #soa[64]Spark Brass Emitter
    const ex = this.w * 0.82;
    this._shadow(ex, floorY + 4 * sc, 30 * sc, 7 * sc);
    this._box(ex - 26 * sc, floorY - 46 * sc, 52 * sc, 46 * sc, 8, '#3B281E', PAL.key, 2);
    this._box(ex - 16 * sc, floorY - 62 * sc, 32 * sc, 18 * sc, 5, PAL.key, PAL.outline, 1.8);
    this.ctx.fillStyle = '#FFD275';
    this.ctx.font = `800 ${round(11 * sc)}px monospace`;
    this.ctx.textAlign = 'center';
    this.ctx.textBaseline = 'middle';
    this.ctx.fillText(`${s.sparkCount || 36}`, ex, floorY - 22 * sc);
    this._tag(ex, floorY + 12 * sc, '#soa Sparks', this.activeToyId === 'soa_emitter' || s.mode === 'pass', sc * 0.92);
    this.hits.push({ id: 'soa_emitter', x: ex - 32 * sc, y: floorY - 66 * sc, w: 64 * sc, h: 82 * sc, fn: () => this.onToyClick('soa_emitter') });

    // Graduation Brass Ribbon when passed
    if (s.mode === 'pass') {
      const rw = min(this.w - 40, 320);
      this._box(this.w / 2 - rw / 2, 56, rw, 30, 8, '#C88D3D', '#FFE49E', 2);
      this.ctx.fillStyle = '#1B120C';
      this.ctx.font = '800 12px Georgia, serif';
      this.ctx.textAlign = 'center';
      this.ctx.textBaseline = 'middle';
      this.ctx.fillText('MASTER CLOCKMAKER OF ODIN', this.w / 2, 71.5);
    }

    if (s.speech && s.speechT > 0) this._bubble(sx, sy - 54 * sc, s.speech, sc);
  }

  /* ==================== MAIN 60 FPS RENDER LOOP ==================== */

  _loop(now) {
    const dt = min(0.05, max(0.001, (now - this._lastNow) / 1000));
    this._lastNow = now;
    const nowS = now / 1000;

    // Update swinging brass lamp spring-damper physics
    const kSpring = 24;
    const damping = 2.4;
    this.lampVel += (-kSpring * this.lampAngle - damping * this.lampVel) * dt;
    this.lampAngle += this.lampVel * dt;
    if (abs(this.lampAngle) < 0.001 && abs(this.lampVel) < 0.001) {
      this.lampAngle = 0;
      this.lampVel = 0;
    }

    // Gentle gear speed recovery
    this.gearSpeed += (1 - this.gearSpeed) * min(1, dt * 0.55);

    this.hits = [];
    const e = this.ctx;
    e.save();

    if (this.shakeT > 0) {
      this.shakeT = max(0, this.shakeT - dt);
      const sx = (random() - 0.5) * 2 * this.shakeMag * (this.shakeT / 0.4);
      const sy = (random() - 0.5) * 2 * this.shakeMag * (this.shakeT / 0.4);
      e.translate(sx, sy);
    }

    switch (this.missionId) {
      case 'm1-wake': this._drawM1(nowS, dt); break;
      case 'm2-cubbies': this._drawM2(nowS, dt); break;
      case 'm3-conveyor': this._drawM3(nowS, dt); break;
      case 'm4-wire': this._drawM4(nowS, dt); break;
      case 'm5-slices': this._drawM5(nowS, dt); break;
      case 'm6-tubes': this._drawM6(nowS, dt); break;
      case 'm7-window': this._drawM7(nowS, dt); break;
      case 'm8-physics': this._drawM8(nowS, dt); break;
      case 'm9-sprites': this._drawM9(nowS, dt); break;
      case 'm10-camera': this._drawM10(nowS, dt); break;
      case 'm11-arena': this._drawM11(nowS, dt); break;
      case 'm12-finale': this._drawM12(nowS, dt); break;
      default: {
        if (!drawAct3Scene(this, this.missionId, nowS, dt) && !drawAct45Scene(this, this.missionId, nowS, dt)) {
          this._drawM1(nowS, dt);
        }
        break;
      }
    }

    // Shared brass particles & lamp sparks
    this.lampSparks.forEach((sp) => {
      sp.x += sp.vx * dt;
      sp.y += sp.vy * dt;
      sp.vy += 280 * dt;
      sp.life -= dt * 1.6;
      if (sp.life > 0) {
        e.save();
        e.globalAlpha = sp.life;
        this._circ(sp.x, sp.y, 3.4 * sp.life, '#FFE68C', PAL.outline, 0.8);
        e.restore();
      }
    });
    this.lampSparks = this.lampSparks.filter((sp) => sp.life > 0);

    this.particles.forEach((p) => {
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.vy += p.grav * dt;
      p.life -= dt * 1.1;
      if (p.life > 0) {
        e.save();
        e.globalAlpha = min(1, p.life * 1.3);
        e.fillStyle = p.color;
        e.fillRect(p.x, p.y, p.size, p.size);
        e.restore();
      }
    });
    this.particles = this.particles.filter((p) => p.life > 0);

    e.restore();
    this._raf = requestAnimationFrame((t) => this._loop(t));
  }
}
