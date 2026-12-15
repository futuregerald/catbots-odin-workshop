// Catbot's Odin Workshop — Act III Brass Bastion Tower Defense Stage Scenes (M13-M17)
import { drawAsepriteFrameIndex, drawAsepriteTag, getSheet, resolveTagFrame } from '/assets_loader.js';

const PI = Math.PI;
const TAU = PI * 2;
const { sin, cos, min, max, abs, round, floor, random } = Math;

const P = {
  outline: '#18120F',
  brass: '#C88D3D',
  brassHi: '#ECC078',
  tungsten: '#FFD275',
  teal: '#4B7E7E',
  copper: '#BA5D3A',
  ruby: '#E05242',
  emerald: '#59C789',
  frost: '#8ED8F8',
  walnut: '#281E1A',
  walnutHi: '#3A2B23',
  ivory: '#F5ECD9',
  inkMuted: '#D4C2AB',
};

// Fixed 8x12 Brass Bastion tactical grid for M13
const M13_ROWS = 8;
const M13_COLS = 12;
const M13_WALLS = new Set([
  '3,0', '3,1', '3,2', '3,4', '3,5',
  '5,0', '5,1', '5,2', '5,4', '5,5', '5,6', '5,7',
  '8,2', '8,3', '8,4', '8,5', '8,6',
]);
const M13_CHOKE = { x: 5, y: 3 };
const M13_SPAWN = { x: 0, y: 3 };
const M13_EXIT = { x: 11, y: 3 };
const M13_CARDINAL_PATH = [
  [0, 3], [1, 3], [2, 3], [3, 3], [4, 3], [5, 3], [6, 3], [7, 3],
  [7, 2], [7, 1], [8, 1], [9, 1], [10, 1], [10, 2], [10, 3], [11, 3],
];

export function createAct3State() {
  return {
    m13: {
      pathLen: 17,
      blocked: false,
      turbo: false,
      passed: false,
      chokePreview: true,
      speech: '',
      speechT: 0,
    },
    m14: {
      frameMs: 110,
      towerRange: 140,
      targetMode: 'First',
      targetIdx: 0,
      hyper: false,
      sniper: false,
      passed: false,
      speech: '',
      speechT: 0,
    },
    m15: {
      abaHijacked: false,
      nukeBench: false,
      splashRadius: 48,
      splashHits: 2,
      sparkCount: 16,
      passed: false,
      shotT: 0,
      speech: '',
      speechT: 0,
    },
    m16: {
      goldLeft: 120,
      towerTier: 1,
      speedMult: 1.0,
      infiniteGold: false,
      ludicrous: false,
      passed: false,
      hoverTile: { c: 2, r: 1 },
      coins: [],
      speech: '',
      speechT: 0,
    },
    m17: {
      testsPassed: 2,
      waveLeaks: 1,
      leakedBytes: 256,
      oomHandled: false,
      leakAlarm: false,
      oomCrash: false,
      passed: false,
      speech: '',
      speechT: 0,
    },
  };
}

export function applyAct3Result(stage, missionId, res, t, hasAnim) {
  const a3 = stage.act3;
  switch (missionId) {
    case 'm13-pathfinding': {
      const s = a3.m13;
      s.pathLen = t.pathLen ?? 17;
      s.blocked = hasAnim('path_blocked') || !!t.pathBlocked;
      s.turbo = hasAnim('turbo_path');
      s.passed = !!res.passed;
      if (s.blocked) {
        s.chokePreview = true;
        s.speech = 'Choke Sealed! Creeps Bonk!';
        stage._triggerShake(0.28, 5);
      } else if (s.turbo) {
        s.speech = `Diagonal Zap (${s.pathLen} steps)!`;
        stage._spawnBurst(stage.w * 0.55, stage.h * 0.45, 16, [P.tungsten, P.frost]);
      } else if (s.passed) {
        s.chokePreview = false;
        s.speech = `Flow Field Locked (${s.pathLen} steps)!`;
        stage._spawnBurst(stage.w * 0.78, stage.h * 0.45, 18, [P.brassHi, P.emerald, P.tungsten]);
      } else {
        s.speech = 'Check defer restore on choke tile!';
      }
      s.speechT = 5.5;
      return true;
    }

    case 'm14-aseprite-towers': {
      const s = a3.m14;
      s.frameMs = t.frameMs ?? 110;
      s.towerRange = t.towerRange ?? 140;
      s.targetIdx = t.targetIdx ?? 0;
      s.hyper = hasAnim('hyper_anim');
      s.sniper = hasAnim('sniper_globe');
      s.passed = !!res.passed;
      if (s.hyper) {
        s.speech = `Hyper Blur (${s.frameMs}ms)!`;
        stage._triggerShake(0.25, 4);
      } else if (s.sniper) {
        s.speech = `Brass Telescope (${round(s.towerRange)}px)!`;
        stage._bonkLamp(4.2);
      } else if (s.passed) {
        s.speech = '.POINT + 3 Modes Locked!';
        stage._spawnBurst(stage.w * 0.48, stage.h * 0.42, 16, [P.tungsten, P.emerald, P.brass]);
      } else {
        s.speech = 'Check range & switch Target_Mode!';
      }
      s.speechT = 5.5;
      return true;
    }

    case 'm15-projectiles-handles': {
      const s = a3.m15;
      s.abaHijacked = hasAnim('aba_missile_hijack') || !!t.abaHijacked;
      s.nukeBench = hasAnim('nuke_bench');
      s.splashRadius = t.splashRadius ?? 48;
      s.splashHits = t.splashHits ?? 0;
      s.sparkCount = t.sparkCount ?? 0;
      s.passed = !!res.passed;
      s.shotT = 0;
      if (s.abaHijacked) {
        s.speech = 'ABA Hijack on Slot 0 gen:2!';
        stage._triggerShake(0.35, 7);
      } else if (s.nukeBench) {
        s.speech = `Mega Blast (${round(s.splashRadius)}px)!`;
        stage._bonkLamp(7.8);
        stage._spawnBurst(stage.w * 0.62, stage.h * 0.5, 28, [P.ruby, P.tungsten, P.brass]);
      } else if (s.passed) {
        s.speech = `Stale Fizzled · ${s.splashHits} Splash Hits!`;
        stage._spawnBurst(stage.w * 0.68, stage.h * 0.48, 20, [P.tungsten, P.emerald, P.brassHi]);
      } else {
        s.speech = `Splash hit ${s.splashHits}/2 creeps`;
      }
      s.speechT = 5.5;
      return true;
    }

    case 'm16-economy-upgrades': {
      const s = a3.m16;
      s.goldLeft = t.goldLeft ?? 120;
      s.towerTier = max(1, min(3, t.towerTier ?? 1));
      s.speedMult = t.speedMult ?? 1.0;
      s.infiniteGold = hasAnim('infinite_gold_glitch');
      s.ludicrous = hasAnim('ludicrous_speed');
      s.passed = !!res.passed;
      s.coins = [];
      if (s.infiniteGold) {
        s.speech = `Gold Overflow (${s.goldLeft}g)!`;
        stage._triggerShake(0.3, 6);
        for (let i = 0; i < 20; i++) {
          s.coins.push({
            x: stage.w * 0.24,
            y: stage.h * 0.44,
            vx: (random() - 0.3) * 240,
            vy: -90 - random() * 160,
            rot: random() * TAU,
            life: 3.5,
          });
        }
      } else if (s.ludicrous) {
        s.speech = `${s.speedMult.toFixed(0)}x Steam Speedlines!`;
        stage.gearSpeed = 7.5;
      } else if (s.passed) {
        s.speech = `Mk${s.towerTier} Overclock · Launch Ready!`;
        stage._spawnBurst(stage.w * 0.56, stage.h * 0.45, 22, [P.tungsten, P.emerald, P.brassHi]);
      } else {
        s.speech = `Gold ${s.goldLeft}g · Guard cost & speed!`;
      }
      s.speechT = 5.5;
      return true;
    }

    case 'm17-game-testing': {
      const s = a3.m17;
      s.testsPassed = t.testsPassed ?? 0;
      s.waveLeaks = t.waveLeaks ?? 0;
      s.leakedBytes = t.leakedBytes ?? 0;
      s.oomHandled = !!t.oomHandled;
      s.leakAlarm = hasAnim('leak_alarm') || s.waveLeaks > 0 || s.leakedBytes > 0;
      s.oomCrash = hasAnim('oom_crash') || !s.oomHandled;
      s.passed = !!res.passed;
      stage.tubeLeakAlert = s.leakAlarm ? 1 : 0;
      if (s.leakAlarm) {
        s.speech = `Leak Gauge: ${s.leakedBytes} B!`;
        stage._triggerShake(0.3, 5);
      } else if (s.oomCrash && !s.passed) {
        s.speech = 'OOM Fault Injection Tripped!';
      } else if (s.passed) {
        s.speech = '4/4 Nixie Green · 0 B Leaked!';
        stage._spawnBurst(stage.w * 0.5, stage.h * 0.4, 24, [P.emerald, P.tungsten, P.brassHi]);
      } else {
        s.speech = `${s.testsPassed}/4 Nixie Lamps Lit`;
      }
      s.speechT = 6;
      return true;
    }
  }
  return false;
}

export function handleAct3Highlight(stage, toyId) {
  if (toyId === 'choke_gate') stage.act3.m13.chokePreview = !stage.act3.m13.chokePreview;
  if (toyId === 'target_radar') {
    const modes = ['First', 'Closest', 'Strongest'];
    const i = modes.indexOf(stage.act3.m14.targetMode);
    stage.act3.m14.targetMode = modes[(i + 1) % modes.length];
  }
  if (toyId === 'upgrade_anvil') {
    stage.act3.m16.towerTier = (stage.act3.m16.towerTier % 3) + 1;
  }
  if (toyId === 'speed_lever') {
    stage.act3.m16.speedMult = stage.act3.m16.speedMult >= 2.0 ? 1.0 : 2.0;
  }
}

export function drawAct3Scene(stage, missionId, nowS, dt) {
  switch (missionId) {
    case 'm13-pathfinding': drawM13(stage, nowS, dt); return true;
    case 'm14-aseprite-towers': drawM14(stage, nowS, dt); return true;
    case 'm15-projectiles-handles': drawM15(stage, nowS, dt); return true;
    case 'm16-economy-upgrades': drawM16(stage, nowS, dt); return true;
    case 'm17-game-testing': drawM17(stage, nowS, dt); return true;
    default: return false;
  }
}

/* ==================== M13: LIVE 8x12 FLOW-FIELD GRID ==================== */

function drawM13(stage, nowS, dt) {
  const wallH = (stage.h * 0.46) | 0;
  const benchBot = (stage.h * 0.87) | 0;
  const sc = max(0.72, min(1.12, min(stage.w / 620, stage.h / 400)));
  stage._drawBrassBackdrop(nowS, wallH, benchBot);

  const s = stage.act3.m13;
  if (s.speechT > 0) s.speechT = max(0, s.speechT - dt);
  const e = stage.ctx;

  const padX = 24 * sc;
  const gridW = min(stage.w - padX * 2, 468 * sc);
  const cell = floor(min(gridW / M13_COLS, (stage.h * 0.56) / M13_ROWS));
  const totalW = cell * M13_COLS;
  const totalH = cell * M13_ROWS;
  const gx = round((stage.w - totalW) / 2);
  const gy = round(max(62, (stage.h - totalH) * 0.53));

  // Brass tactical board casing
  stage._shadow(gx + totalW / 2, gy + totalH + 10, totalW * 0.48, 9);
  stage._box(gx - 10, gy - 10, totalW + 20, totalH + 20, 10, P.walnut, stage.activeToyId === 'flow_grid' ? P.tungsten : P.brass, 2.4);

  for (let r = 0; r < M13_ROWS; r++) {
    for (let c = 0; c < M13_COLS; c++) {
      const tx = gx + c * cell;
      const ty = gy + r * cell;
      const key = `${c},${r}`;
      const isWall = M13_WALLS.has(key);
      const isChoke = c === M13_CHOKE.x && r === M13_CHOKE.y;
      const isSpawn = c === M13_SPAWN.x && r === M13_SPAWN.y;
      const isExit = c === M13_EXIT.x && r === M13_EXIT.y;

      let fill = (r + c) % 2 === 0 ? '#2D231F' : '#261D1A';
      if (isWall) fill = '#5C412B';
      if (isSpawn) fill = '#29403A';
      if (isExit) fill = '#4A341C';
      if (isChoke && (s.blocked || s.chokePreview)) fill = s.blocked ? '#4B1F1C' : '#3E2B20';

      e.fillStyle = fill;
      e.fillRect(tx + 1, ty + 1, cell - 2, cell - 2);
      e.strokeStyle = 'rgba(200, 141, 61, 0.2)';
      e.lineWidth = 1;
      e.strokeRect(tx + 1, ty + 1, cell - 2, cell - 2);

      if (isWall) {
        stage._box(tx + 3, ty + 3, cell - 6, cell - 6, 3, '#7C593A', P.outline, 1.3);
      } else if (!isExit && !s.blocked) {
        // Flow-field brass arrow pointing toward exit
        const ang = (c === 7 && r >= 2 && r <= 3) ? -PI / 2 : (c === 10 && r < 3) ? PI / 2 : 0;
        e.save();
        e.translate(tx + cell / 2, ty + cell / 2);
        e.rotate(ang);
        e.strokeStyle = s.passed ? 'rgba(89, 199, 137, 0.65)' : 'rgba(236, 192, 120, 0.36)';
        e.lineWidth = 1.6;
        e.beginPath();
        e.moveTo(-cell * 0.22, 0);
        e.lineTo(cell * 0.18, 0);
        e.lineTo(cell * 0.05, -cell * 0.14);
        e.moveTo(cell * 0.18, 0);
        e.lineTo(cell * 0.05, cell * 0.14);
        e.stroke();
        e.restore();
      }

      if (isChoke) {
        const cx = tx + cell / 2;
        const cy = ty + cell / 2;
        e.strokeStyle = s.blocked ? P.ruby : (s.passed ? P.emerald : P.ruby);
        e.lineWidth = 2.4;
        e.beginPath();
        e.moveTo(cx - cell * 0.26, cy - cell * 0.26);
        e.lineTo(cx + cell * 0.26, cy + cell * 0.26);
        e.moveTo(cx + cell * 0.26, cy - cell * 0.26);
        e.lineTo(cx - cell * 0.26, cy + cell * 0.26);
        e.stroke();
      }
    }
  }

  // Spawn & Exit badges
  e.fillStyle = P.emerald;
  e.font = `800 ${max(9, round(9.5 * sc))}px monospace`;
  e.textAlign = 'center';
  e.textBaseline = 'middle';
  e.fillText('IN', gx + M13_SPAWN.x * cell + cell / 2, gy + M13_SPAWN.y * cell + cell / 2);
  e.fillStyle = P.tungsten;
  e.fillText('OUT', gx + M13_EXIT.x * cell + cell / 2, gy + M13_EXIT.y * cell + cell / 2);

  // Animated clockwork_creep pixel sprites marching along BFS path
  const animT = stage.reducedMotion ? 0 : nowS;
  const timeMs = animT * 1000;
  for (let i = 0; i < 3; i++) {
    let cx, cy;
    let tag = 'walk';
    if (s.blocked) {
      const prog = ((animT * 0.65 + i * 0.32) % 1);
      const bounce = prog < 0.7 ? prog / 0.7 : 1 - (prog - 0.7) / 0.3;
      const col = 0.5 + bounce * 3.8;
      cx = gx + col * cell;
      cy = gy + 3.5 * cell;
      tag = prog > 0.65 ? 'hit' : 'walk';
      if (prog > 0.62) {
        e.fillStyle = P.ivory;
        e.font = `800 ${round(11 * sc)}px monospace`;
        e.fillText('?', cx, cy - cell * 0.58);
      }
    } else if (s.turbo) {
      const p = ((animT * 1.45 + i * 0.33) % 1);
      cx = gx + (0.5 + p * 11) * cell;
      cy = gy + (3.5 + sin(p * TAU) * 1.1) * cell;
      stage._line(cx - 26, cy, cx - 4, cy, P.tungsten, 2.4);
    } else {
      const p = ((animT * 0.22 + i * 0.33) % 1) * (M13_CARDINAL_PATH.length - 1);
      const idx = floor(p);
      const frac = p - idx;
      const a = M13_CARDINAL_PATH[idx];
      const b = M13_CARDINAL_PATH[min(M13_CARDINAL_PATH.length - 1, idx + 1)];
      cx = gx + (a[0] + (b[0] - a[0]) * frac + 0.5) * cell;
      cy = gy + (a[1] + (b[1] - a[1]) * frac + 0.5) * cell;
    }
    const spriteScale = max(0.85, (cell * 0.96) / 32);
    drawAsepriteTag(e, 'clockwork_creep', tag, timeMs + i * 140, cx, cy, spriteScale, { center: true });
  }

  // Hitboxes & Brass Tags
  const tagY = gy + totalH + 16;
  stage._tag(gx + totalW * 0.18, tagY, `BFS Queue · ${s.pathLen} steps`, stage.activeToyId === 'bfs_queue', sc * 0.88);
  stage._tag(gx + totalW * 0.52, tagY, s.blocked ? 'Choke BLOCKED' : 'Choke X Guard', stage.activeToyId === 'choke_gate' || s.passed, sc * 0.88);
  stage._tag(gx + totalW * 0.84, tagY, '8x12 Flow Grid', stage.activeToyId === 'flow_grid', sc * 0.88);

  stage.hits.push(
    { id: 'flow_grid', x: gx, y: gy, w: totalW, h: totalH, fn: () => stage.onToyClick('flow_grid') },
    { id: 'choke_gate', x: gx + M13_CHOKE.x * cell - 6, y: gy + M13_CHOKE.y * cell - 6, w: cell + 12, h: cell + 12, fn: () => stage.onToyClick('choke_gate') },
    { id: 'bfs_queue', x: gx, y: tagY - 4, w: totalW * 0.36, h: 28, fn: () => stage.onToyClick('bfs_queue') }
  );

  if (s.speech && s.speechT > 0) stage._bubble(stage.w * 0.5, gy - 12, s.speech, sc);
}

/* ==================== M14: ASEPRITE SHEETS & TARGETING AI ==================== */

function drawM14(stage, nowS, dt) {
  const wallH = (stage.h * 0.48) | 0;
  const benchBot = (stage.h * 0.86) | 0;
  const sc = max(0.72, min(1.12, min(stage.w / 620, stage.h / 400)));
  stage._drawBrassBackdrop(nowS, wallH, benchBot);

  const s = stage.act3.m14;
  if (s.speechT > 0) s.speechT = max(0, s.speechT - dt);
  const e = stage.ctx;

  const speedFactor = s.hyper ? 18 : 1;
  const timeMs = stage.reducedMotion ? 0 : nowS * 1000 * speedFactor;

  // Left: Brass Tower Stand + Range Ring + Targeting Laser
  const tx = stage.w * 0.30;
  const ty = stage.h * 0.42;
  const ringR = s.sniper ? stage.w * 0.95 : min(112 * sc, max(62 * sc, (s.towerRange / 140) * 86 * sc));

  e.save();
  e.beginPath();
  e.arc(tx, ty, ringR, 0, TAU);
  e.fillStyle = s.sniper ? 'rgba(224, 82, 66, 0.08)' : 'rgba(236, 192, 120, 0.08)';
  e.fill();
  e.setLineDash([6, 5]);
  e.strokeStyle = s.sniper ? P.ruby : (s.passed ? P.emerald : P.brassHi);
  e.lineWidth = 1.8;
  e.stroke();
  e.setLineDash([]);
  e.restore();

  // Turret pedestal + crisp brass_towers pixel sprite
  stage._box(tx - 34 * sc, ty - 34 * sc, 68 * sc, 68 * sc, 10, P.walnut, stage.activeToyId === 'tower_table' ? P.tungsten : P.brass, 2);
  if (s.hyper) {
    for (let k = 1; k <= 3; k++) {
      const jitterX = stage.reducedMotion ? 0 : sin(nowS * 28 + k) * 6;
      drawAsepriteTag(e, 'brass_towers', 'cannon_fire', timeMs - k * 55, tx + jitterX, ty, 1.7 * sc, { center: true, alpha: 0.28 });
    }
  }
  drawAsepriteTag(e, 'brass_towers', s.passed ? 'tesla_fire' : 'cannon_fire', timeMs, tx, ty, 1.75 * sc, { center: true });

  // Comical brass telescope if sniper_globe dare triggered
  if (s.sniper) {
    stage._box(tx + 12 * sc, ty - 7 * sc, stage.w - tx - 10, 14 * sc, 4, P.brass, P.outline, 1.8);
    stage._box(stage.w - 30, ty - 11 * sc, 20, 22 * sc, 4, P.brassHi, P.outline, 1.8);
  }

  // Creeps on right side for targeting AI
  const creeps = [
    { x: stage.w * 0.57, y: ty - 42 * sc, label: 'First', hp: 40, tag: 'walk' },
    { x: stage.w * 0.67, y: ty + 8 * sc, label: 'Closest', hp: 55, tag: 'walk' },
    { x: stage.w * 0.78, y: ty - 28 * sc, label: 'Strongest', hp: 120, tag: 'idle' },
  ];
  const lockIdx = s.targetMode === 'Closest' ? 1 : s.targetMode === 'Strongest' ? 2 : 0;
  const locked = creeps[lockIdx];

  // Laser line to active target
  stage._line(tx + 18 * sc, ty - 4 * sc, locked.x, locked.y, s.passed ? P.emerald : P.tungsten, 2.4);
  stage._circ(locked.x, locked.y, 18 * sc, 'rgba(255, 210, 117, 0.14)', P.tungsten, 1.6);

  creeps.forEach((c, idx) => {
    drawAsepriteTag(e, 'clockwork_creep', idx === lockIdx ? 'hit' : c.tag, timeMs + idx * 170, c.x, c.y, 1.45 * sc, { center: true });
    e.fillStyle = idx === lockIdx ? P.tungsten : P.inkMuted;
    e.font = `700 ${max(9, round(9.5 * sc))}px monospace`;
    e.textAlign = 'center';
    e.fillText(`.${c.label} (${c.hp}HP)`, c.x, c.y + 30 * sc);
  });

  // Bottom: Live Aseprite Frame-Strip Ticker
  const stripW = min(stage.w - 40, 420 * sc);
  const stripH = 66 * sc;
  const sx = (stage.w - stripW) / 2;
  const sy = stage.h * 0.67;
  stage._box(sx, sy, stripW, stripH, 9, P.walnut, stage.activeToyId === 'aseprite_strip' ? P.tungsten : P.brass, 2);

  const resolved = resolveTagFrame('clockwork_creep', 'walk', timeMs);
  const activeF = resolved ? resolved.frameIdx : 2;
  e.fillStyle = P.brassHi;
  e.font = `700 ${max(9.5, round(10 * sc))}px monospace`;
  e.textAlign = 'left';
  e.textBaseline = 'middle';
  e.fillText(`TAG: "walk" (pingpong) · ${s.frameMs}ms · .POINT`, sx + 12, sy + 14 * sc);

  const sheet = getSheet('clockwork_creep');
  const frameIds = [2, 3, 4, 5];
  const cellW = 46 * sc;
  const startFx = sx + (stripW - frameIds.length * cellW) / 2;
  frameIds.forEach((fIdx, i) => {
    const fx = startFx + i * cellW;
    const fy = sy + 24 * sc;
    const isCur = activeF === fIdx;
    stage._box(fx, fy, 36 * sc, 36 * sc, 5, isCur ? '#4A3623' : '#1E1715', isCur ? P.tungsten : '#5A4331', isCur ? 2 : 1.2);
    if (sheet && sheet.loaded) {
      drawAsepriteFrameIndex(e, 'clockwork_creep', fIdx, fx + 18 * sc, fy + 18 * sc, 0.95 * sc, { center: true });
    }
  });

  const tagY = sy + stripH + 10;
  stage._tag(stage.w * 0.20, tagY, '[Tower_Kind] Spec', stage.activeToyId === 'tower_table', sc * 0.86);
  stage._tag(stage.w * 0.50, tagY, 'Aseprite Strip', stage.activeToyId === 'aseprite_strip', sc * 0.86);
  stage._tag(stage.w * 0.80, tagY, `Mode: .${s.targetMode}`, stage.activeToyId === 'target_radar' || s.passed, sc * 0.86);

  stage.hits.push(
    { id: 'tower_table', x: tx - 38 * sc, y: ty - 38 * sc, w: 76 * sc, h: 76 * sc, fn: () => stage.onToyClick('tower_table') },
    { id: 'pixel_filter', x: sx, y: sy, w: stripW * 0.45, h: 24 * sc, fn: () => stage.onToyClick('pixel_filter') },
    { id: 'aseprite_strip', x: sx, y: sy + 20 * sc, w: stripW, h: stripH - 20 * sc, fn: () => stage.onToyClick('aseprite_strip') },
    { id: 'target_radar', x: stage.w * 0.50, y: ty - 60 * sc, w: stage.w * 0.42, h: 120 * sc, fn: () => stage.onToyClick('target_radar') }
  );

  if (s.speech && s.speechT > 0) stage._bubble(stage.w * 0.5, 86, s.speech, sc);
}

/* ==================== M15: PROJECTILES, SPLASH AOE & {idx, gen} ==================== */

function drawM15(stage, nowS, dt) {
  const wallH = (stage.h * 0.48) | 0;
  const benchBot = (stage.h * 0.86) | 0;
  const floorY = (stage.h * 0.72) | 0;
  const sc = max(0.72, min(1.12, min(stage.w / 620, stage.h / 400)));
  stage._drawBrassBackdrop(nowS, wallH, benchBot);

  const s = stage.act3.m15;
  if (s.speechT > 0) s.speechT = max(0, s.speechT - dt);
  if (!stage.reducedMotion) s.shotT = (s.shotT + dt * 0.65) % 1;
  const e = stage.ctx;
  const timeMs = stage.reducedMotion ? 0 : nowS * 1000;

  // Top: Generational Slot Pool Strip
  const poolW = min(stage.w - 40, 390 * sc);
  const px = (stage.w - poolW) / 2;
  const py = 58;
  stage._box(px, py, poolW, 44 * sc, 8, P.walnut, stage.activeToyId === 'slot_strip' ? P.tungsten : P.brass, 2);
  const slotLabels = [
    { txt: 'SLOT 0 · gen:1 -> gen:2', alert: s.abaHijacked },
    { txt: 'SLOT 1 · gen:1', alert: false },
    { txt: 'SLOT 2 · gen:1', alert: false },
  ];
  const sw = (poolW - 24) / 3;
  slotLabels.forEach((sl, i) => {
    const bx = px + 8 + i * (sw + 4);
    stage._box(bx, py + 7 * sc, sw, 30 * sc, 5, sl.alert ? '#4B1F1C' : '#1E1715', sl.alert ? P.ruby : '#6E5238', 1.4);
    e.fillStyle = sl.alert ? '#FFD2C9' : P.brassHi;
    e.font = `700 ${max(8.5, round(9 * sc))}px monospace`;
    e.textAlign = 'center';
    e.textBaseline = 'middle';
    e.fillText(sl.txt, bx + sw / 2, py + 22 * sc);
  });

  // Left: Brass Mortar Tower
  const towerX = stage.w * 0.18;
  const towerY = floorY - 34 * sc;
  stage._shadow(towerX, floorY + 6 * sc, 34 * sc, 7 * sc);
  stage._box(towerX - 32 * sc, towerY - 32 * sc, 64 * sc, 64 * sc, 9, P.walnut, P.brass, 2);
  drawAsepriteTag(e, 'brass_towers', 'cannon_fire', timeMs, towerX, towerY, 1.7 * sc, { center: true });

  // Target creeps on right (Slot 0 newborn + Slot 1/2 splash cluster)
  const newbornX = stage.w * 0.54;
  const newbornY = floorY - 76 * sc;
  const clusterX = stage.w * 0.74;
  const clusterY = floorY - 26 * sc;

  drawAsepriteTag(e, 'clockwork_creep', s.abaHijacked ? 'hit' : 'idle', timeMs, newbornX, newbornY, 1.5 * sc, { center: true });
  e.fillStyle = s.abaHijacked ? P.ruby : P.emerald;
  e.font = `700 ${max(9, round(9.5 * sc))}px monospace`;
  e.textAlign = 'center';
  e.fillText('Slot 0 (gen:2)', newbornX, newbornY + 28 * sc);

  // Splash AoE target cluster
  const blastR = s.nukeBench ? 145 * sc : max(36 * sc, min(72 * sc, (s.splashRadius / 48) * 52 * sc));
  e.beginPath();
  e.arc(clusterX, clusterY, blastR, 0, TAU);
  e.fillStyle = s.nukeBench ? 'rgba(224, 82, 66, 0.22)' : 'rgba(236, 192, 120, 0.14)';
  e.fill();
  e.strokeStyle = s.nukeBench ? P.ruby : P.brassHi;
  e.lineWidth = 2;
  e.stroke();

  drawAsepriteTag(e, 'clockwork_creep', 'walk', timeMs, clusterX - 18 * sc, clusterY, 1.4 * sc, { center: true });
  drawAsepriteTag(e, 'clockwork_creep', 'walk', timeMs + 180, clusterX + 20 * sc, clusterY + 6 * sc, 1.4 * sc, { center: true });

  // Animated Homing Missile Arc + Stale Fizzle / Splash FX
  const p = s.shotT;
  const destX = s.abaHijacked ? newbornX : clusterX;
  const destY = s.abaHijacked ? newbornY : clusterY;
  const mx = towerX + (destX - towerX) * p;
  const my = towerY + (destY - towerY) * p - sin(p * PI) * 70 * sc;

  if (p < 0.82) {
    stage._circ(mx, my, 6 * sc, s.abaHijacked ? P.ruby : P.tungsten, P.outline, 1.6);
  } else {
    drawAsepriteTag(e, 'fx_sparks', s.nukeBench ? 'splash' : 'spark', timeMs, destX, destY, (s.nukeBench ? 3.2 : 2.1) * sc, { center: true });
  }

  // Stale handle fizzle puff when guarded
  if (!s.abaHijacked) {
    const fx = towerX + (newbornX - towerX) * 0.65;
    const fy = newbornY - 6 * sc;
    stage._line(towerX + 22 * sc, towerY - 14 * sc, fx, fy, 'rgba(212, 194, 171, 0.45)', 1.6);
    stage._circ(fx, fy, 9 * sc, 'rgba(212, 194, 171, 0.25)', P.inkMuted, 1.2);
    e.fillStyle = P.inkMuted;
    e.font = `700 ${max(8.5, round(9 * sc))}px monospace`;
    e.fillText('gen:1 fizzle', fx, fy - 16 * sc);
  }

  const tagY = floorY + 24 * sc;
  stage._tag(stage.w * 0.20, tagY, 'Slot {idx, gen}', stage.activeToyId === 'slot_strip', sc * 0.86);
  stage._tag(stage.w * 0.52, tagY, `Splash r=${round(s.splashRadius)}px`, stage.activeToyId === 'splash_ring' || s.passed, sc * 0.86);
  stage._tag(stage.w * 0.82, tagY, `#soa Sparks (${s.sparkCount || 16})`, stage.activeToyId === 'soa_sparks', sc * 0.86);

  stage.hits.push(
    { id: 'slot_strip', x: px, y: py, w: poolW, h: 46 * sc, fn: () => stage.onToyClick('slot_strip') },
    { id: 'splash_ring', x: clusterX - blastR, y: clusterY - blastR, w: blastR * 2, h: blastR * 2, fn: () => stage.onToyClick('splash_ring') },
    { id: 'soa_sparks', x: stage.w * 0.70, y: tagY - 6, w: 130, h: 30, fn: () => stage.onToyClick('soa_sparks') }
  );

  if (s.speech && s.speechT > 0) stage._bubble(stage.w * 0.5, py + 62 * sc, s.speech, sc);
}

/* ==================== M16: PLACEMENT GHOST, ECONOMY & UPGRADES ==================== */

function drawM16(stage, nowS, dt) {
  const wallH = (stage.h * 0.48) | 0;
  const benchBot = (stage.h * 0.86) | 0;
  const floorY = (stage.h * 0.74) | 0;
  const sc = max(0.72, min(1.12, min(stage.w / 620, stage.h / 400)));
  stage._drawBrassBackdrop(nowS, wallH, benchBot);

  const s = stage.act3.m16;
  if (s.speechT > 0) s.speechT = max(0, s.speechT - dt);
  const e = stage.ctx;
  const timeMs = stage.reducedMotion ? 0 : nowS * 1000 * (s.ludicrous ? 5 : s.speedMult);

  // Left: Brass Coin Purse Gauge
  const purseX = stage.w * 0.17;
  const purseY = floorY - 58 * sc;
  stage._box(purseX - 52 * sc, purseY - 40 * sc, 104 * sc, 86 * sc, 10, P.walnut, stage.activeToyId === 'coin_purse' ? P.tungsten : P.brass, 2.2);
  e.fillStyle = P.brassHi;
  e.font = `800 ${max(10, round(10.5 * sc))}px monospace`;
  e.textAlign = 'center';
  e.textBaseline = 'middle';
  e.fillText('GOLD PURSE', purseX, purseY - 22 * sc);
  e.fillStyle = s.infiniteGold ? P.ruby : P.tungsten;
  e.font = `800 ${max(16, round(19 * sc))}px monospace`;
  e.fillText(`${s.goldLeft}g`, purseX, purseY + 6 * sc);
  e.fillStyle = P.inkMuted;
  e.font = `600 ${max(9, round(9.5 * sc))}px monospace`;
  e.fillText(s.infiniteGold ? 'OVERFLOW!' : 'cost > 0 guard', purseX, purseY + 30 * sc);

  // Center: Interactive 4x3 Tile-Snap Placement Ghost Pad + Turret Anvil
  const cols = 4;
  const rows = 3;
  const tile = round(42 * sc);
  const gx = round(stage.w * 0.50 - (cols * tile) / 2);
  const gy = round(floorY - rows * tile - 14 * sc);
  stage._box(gx - 8, gy - 8, cols * tile + 16, rows * tile + 16, 9, P.walnut, stage.activeToyId === 'ghost_tile' ? P.tungsten : P.brass, 2);

  if (stage.pointer.inside) {
    const hc = floor((stage.pointer.x - gx) / tile);
    const hr = floor((stage.pointer.y - gy) / tile);
    if (hc >= 0 && hc < cols && hr >= 0 && hr < rows) {
      s.hoverTile = { c: hc, r: hr };
    }
  }

  for (let r = 0; r < rows; r++) {
    for (let c = 0; c < cols; c++) {
      const tx = gx + c * tile;
      const ty = gy + r * tile;
      const isGhost = c === s.hoverTile.c && r === s.hoverTile.r;
      e.fillStyle = isGhost ? 'rgba(89, 199, 137, 0.24)' : ((r + c) % 2 === 0 ? '#2E241F' : '#261D1A');
      e.fillRect(tx + 1, ty + 1, tile - 2, tile - 2);
      e.strokeStyle = isGhost ? P.emerald : 'rgba(200, 141, 61, 0.24)';
      e.lineWidth = isGhost ? 2 : 1;
      e.strokeRect(tx + 1, ty + 1, tile - 2, tile - 2);
    }
  }

  // Upgrade evolution turret sprite on center tile
  const tierTag = s.towerTier >= 3 ? 'frost_fire' : s.towerTier === 2 ? 'tesla_fire' : 'cannon_fire';
  const tierLabel = s.towerTier >= 3 ? 'Mk3 OVERCLOCK' : s.towerTier === 2 ? 'Mk2 TESLA' : 'Mk1 BASE';
  const turretCx = gx + (s.hoverTile.c + 0.5) * tile;
  const turretCy = gy + (s.hoverTile.r + 0.5) * tile;
  drawAsepriteTag(e, 'brass_towers', tierTag, timeMs, turretCx, turretCy, (tile * 0.96) / 32, { center: true });

  // Ludicrous speed creeps zipping across bottom of grid
  if (s.ludicrous) {
    const animT = stage.reducedMotion ? 0 : nowS;
    const zx = gx + ((animT * 420) % (cols * tile));
    stage._line(gx + 4, gy + rows * tile - 10, zx, gy + rows * tile - 10, P.tungsten, 3.2);
    drawAsepriteTag(e, 'clockwork_creep', 'walk', timeMs, zx, gy + rows * tile - 10, 0.9 * sc, { center: true });
  }

  // Right: Brass Speed Throttle Lever (1x / 2x / 10x)
  const lx = stage.w * 0.84;
  const ly = floorY - 58 * sc;
  stage._box(lx - 42 * sc, ly - 40 * sc, 84 * sc, 86 * sc, 10, P.walnut, stage.activeToyId === 'speed_lever' ? P.tungsten : P.brass, 2.2);
  const leverAng = s.ludicrous ? -0.9 : s.speedMult >= 2 ? -0.45 : 0.45;
  stage._line(lx, ly + 18 * sc, lx + sin(leverAng) * 34 * sc, ly + 18 * sc - cos(leverAng) * 34 * sc, P.brassHi, 4.5);
  stage._circ(lx + sin(leverAng) * 34 * sc, ly + 18 * sc - cos(leverAng) * 34 * sc, 8 * sc, s.ludicrous ? P.ruby : P.tungsten, P.outline, 1.6);
  e.fillStyle = s.ludicrous ? P.ruby : P.tungsten;
  e.font = `800 ${max(11, round(12 * sc))}px monospace`;
  e.textAlign = 'center';
  e.fillText(`${s.speedMult.toFixed(1)}x`, lx, ly + 33 * sc);

  // Coin cascade animation on infinite_gold_glitch
  if (!stage.reducedMotion) {
    s.coins = s.coins.filter((cn) => {
      cn.x += cn.vx * dt;
      cn.y += cn.vy * dt;
      cn.vy += 320 * dt;
      cn.life = (cn.life ?? 3.5) - dt;
      if (cn.y > floorY) {
        cn.y = floorY;
        cn.vy *= -0.55;
      }
      return cn.x > -20 && cn.x < stage.w + 20 && cn.life > 0;
    });
  }
  s.coins.forEach((cn) => {
    stage._circ(cn.x, cn.y, 5.5 * sc, P.tungsten, P.outline, 1.3);
  });

  const tagY = floorY + 18 * sc;
  stage._tag(purseX, tagY, 'Coin Purse', stage.activeToyId === 'coin_purse', sc * 0.86);
  stage._tag(stage.w * 0.50, tagY, `${tierLabel} · Tile (${s.hoverTile.c},${s.hoverTile.r})`, stage.activeToyId === 'upgrade_anvil' || s.passed, sc * 0.86);
  stage._tag(lx, tagY, 'Throttle Lever', stage.activeToyId === 'speed_lever', sc * 0.86);

  stage.hits.push(
    { id: 'coin_purse', x: purseX - 54 * sc, y: purseY - 42 * sc, w: 108 * sc, h: 90 * sc, fn: () => stage.onToyClick('coin_purse') },
    { id: 'ghost_tile', x: gx, y: gy, w: cols * tile, h: rows * tile, fn: () => stage.onToyClick('ghost_tile') },
    { id: 'upgrade_anvil', x: stage.w * 0.36, y: tagY - 4, w: stage.w * 0.28, h: 28, fn: () => stage.onToyClick('upgrade_anvil') },
    { id: 'speed_lever', x: lx - 44 * sc, y: ly - 42 * sc, w: 88 * sc, h: 90 * sc, fn: () => stage.onToyClick('speed_lever') }
  );

  if (s.speech && s.speechT > 0) stage._bubble(stage.w * 0.5, gy - 16, s.speech, sc);
}

/* ==================== M17: BRASS OSCILLOSCOPE & NIXIE TEST BENCH ==================== */

function drawM17(stage, nowS, dt) {
  const wallH = (stage.h * 0.48) | 0;
  const benchBot = (stage.h * 0.86) | 0;
  const floorY = (stage.h * 0.74) | 0;
  const sc = max(0.72, min(1.12, min(stage.w / 620, stage.h / 400)));
  stage._drawBrassBackdrop(nowS, wallH, benchBot, { hideWallTubes: true });

  const s = stage.act3.m17;
  if (s.speechT > 0) s.speechT = max(0, s.speechT - dt);
  const e = stage.ctx;

  // Main Brass Test Bench Housing
  const bw = min(stage.w - 36, 470 * sc);
  const bh = 196 * sc;
  const bx = (stage.w - bw) / 2;
  const by = floorY - bh + 6 * sc;
  stage._shadow(stage.w / 2, floorY + 10 * sc, bw * 0.46, 8);
  stage._box(bx, by, bw, bh, 11, P.walnut, stage.activeToyId === 'nixie_bench' ? P.tungsten : P.brass, 2.4);

  // Top row: 4 Nixie Glass Test Lamps
  const tests = [
    { name: 'BFS Table', ok: s.testsPassed >= 1 },
    { name: 'Fixed dt', ok: s.testsPassed >= 2 },
    { name: '0-Leak Reset', ok: !s.leakAlarm && s.testsPassed >= 3 },
    { name: 'OOM Fault', ok: s.oomHandled },
  ];
  const lampW = (bw - 44) / 4;
  tests.forEach((tst, i) => {
    const lx = bx + 14 + i * (lampW + 5);
    const ly = by + 16 * sc;
    const fill = tst.ok ? 'rgba(89, 199, 137, 0.22)' : 'rgba(224, 82, 66, 0.22)';
    const border = tst.ok ? P.emerald : P.ruby;
    stage._box(lx, ly, lampW, 64 * sc, 9, fill, border, 1.8);
    stage._circ(lx + lampW / 2, ly + 22 * sc, 10 * sc, tst.ok ? P.emerald : P.ruby, P.outline, 1.4);
    e.fillStyle = P.ivory;
    e.font = `700 ${max(9, round(9.5 * sc))}px monospace`;
    e.textAlign = 'center';
    e.textBaseline = 'middle';
    e.fillText(tst.name, lx + lampW / 2, ly + 48 * sc);
  });

  // Bottom Left: Tracking_Allocator Byte Gauge
  const gx = bx + bw * 0.28;
  const gy = by + 142 * sc;
  stage._box(bx + 14, by + 94 * sc, bw * 0.48, 86 * sc, 8, '#1B1413', stage.activeToyId === 'leak_meter' ? P.tungsten : '#6E5238', 1.8);
  e.beginPath();
  e.arc(gx, gy + 10 * sc, 34 * sc, PI, 0);
  e.strokeStyle = s.leakAlarm ? P.ruby : P.emerald;
  e.lineWidth = 4;
  e.stroke();
  const needleAng = s.leakAlarm ? -0.35 : -PI + 0.28;
  stage._line(gx, gy + 10 * sc, gx + cos(needleAng) * 28 * sc, gy + 10 * sc + sin(needleAng) * 28 * sc, P.tungsten, 2.8);
  stage._circ(gx, gy + 10 * sc, 4.5 * sc, P.brassHi, P.outline, 1.2);
  e.fillStyle = s.leakAlarm ? '#FFD2C9' : P.emerald;
  e.font = `800 ${max(10, round(10.5 * sc))}px monospace`;
  e.textAlign = 'center';
  e.fillText(`Tracking_Allocator: ${s.leakedBytes} B`, gx, by + 168 * sc);

  // Bottom Right: Failing_Allocator OOM Vacuum Tube + Oscilloscope Wave
  const ox = bx + bw * 0.54;
  const ow = bw * 0.42;
  stage._box(ox, by + 94 * sc, ow, 86 * sc, 8, '#161C19', stage.activeToyId === 'oom_tube' ? P.tungsten : '#4A6B5C', 1.8);
  e.beginPath();
  for (let x = 0; x < ow - 16; x += 4) {
    const px = ox + 8 + x;
    const amp = s.oomCrash && !s.passed ? 4 : 14 * sc;
    const py = by + 132 * sc + sin((x * 0.12) + (stage.reducedMotion ? 0 : nowS * 5)) * amp;
    if (x === 0) e.moveTo(px, py);
    else e.lineTo(px, py);
  }
  e.strokeStyle = s.oomHandled ? P.emerald : P.ruby;
  e.lineWidth = 2;
  e.stroke();
  e.fillStyle = s.oomHandled ? P.emerald : '#FFD2C9';
  e.font = `700 ${max(9.5, round(10 * sc))}px monospace`;
  e.textAlign = 'center';
  e.fillText(s.oomHandled ? 'OOM Fault: Caught' : 'OOM Fault: Unhandled', ox + ow / 2, by + 168 * sc);

  if (s.passed) {
    const rw = min(stage.w - 40, 310);
    stage._box(stage.w / 2 - rw / 2, 52, rw, 28, 7, P.brass, P.brassHi, 2);
    e.fillStyle = '#1B120C';
    e.font = '800 11.5px Georgia, serif';
    e.fillText('ACT III COMPLETE · BRASS BASTION CLEAR', stage.w / 2, 66.5);
  }

  const tagY = floorY + 18 * sc;
  stage._tag(stage.w * 0.24, tagY, '4 Nixie Tests', stage.activeToyId === 'nixie_bench', sc * 0.86);
  stage._tag(stage.w * 0.52, tagY, `Leaks: ${s.leakedBytes} B`, stage.activeToyId === 'leak_meter' || s.passed, sc * 0.86);
  stage._tag(stage.w * 0.80, tagY, 'Failing_Allocator', stage.activeToyId === 'oom_tube', sc * 0.86);

  stage.hits.push(
    { id: 'nixie_bench', x: bx, y: by, w: bw, h: 86 * sc, fn: () => stage.onToyClick('nixie_bench') },
    { id: 'leak_meter', x: bx + 14, y: by + 94 * sc, w: bw * 0.48, h: 86 * sc, fn: () => stage.onToyClick('leak_meter') },
    { id: 'oom_tube', x: ox, y: by + 94 * sc, w: ow, h: 86 * sc, fn: () => stage.onToyClick('oom_tube') }
  );

  if (s.speech && s.speechT > 0) stage._bubble(stage.w * 0.5, by - 12, s.speech, sc);
}
