// Catbot's Odin Workshop — Act IV Concurrency & Act V Production REST API Stage Scenes (M18-M27)
const PI = Math.PI;
const TAU = PI * 2;
const { sin, cos, min, max, round, floor, random } = Math;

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
  ivory: '#F5ECD9',
  inkMuted: '#D4C2AB',
};

export function createAct45State() {
  return {
    m18: { expected: 8000, actual: 5412, race: true, lockUsed: false, earlyJoin: false, passed: false, speech: '', speechT: 0 },
    m19: { sent: 8, recv: 8, closed: false, stalled: false, burst: false, passed: false, speech: '', speechT: 0 },
    m20: { workers: 4, jobsDone: 24, arenaLeaks: 0, zeroStall: false, overdrive: false, passed: false, speech: '', speechT: 0 },
    m21: { peak: 0, expected: 9000, casSwaps: 0, drained: false, clobbered: false, hardKill: false, passed: false, speech: '', speechT: 0 },
    m22: { deadlockAvoided: false, accepted: 4, rejected503: 0, freeze: false, flood: false, passed: false, speech: '', speechT: 0 },
    m23: { status: 200, smugglingBlocked: false, bodyCap: true, alert: false, overflow: false, passed: false, speech: '', speechT: 0 },
    m24: { route: ':game', reqId: 'req-001', arenaDestroyed: false, arenaLeaks: 1, csrfBlocked: false, passed: false, speech: '', speechT: 0 },
    m25: { status: 200, errorCode: 'ok', malformed: false, cheat422: false, passed: false, speech: '', speechT: 0 },
    m26: { hmacValid: false, constTime: false, rateLimited: 0, retryAfter: 1, timingWarn: false, burst: false, passed: false, speech: '', speechT: 0 },
    m27: { port: 0, healthOk: true, drained: false, metricsReqs: 0, hazard502: false, flatline: false, passed: false, speech: '', speechT: 0 },
  };
}

export function applyAct45Result(stage, missionId, res, t, hasAnim) {
  const s45 = stage.act45;
  switch (missionId) {
    case 'm18-threads-mutex': {
      const s = s45.m18;
      s.expected = t.expectedCount ?? 8000;
      s.actual = t.actualCount ?? 0;
      s.lockUsed = !!t.lockUsed;
      s.race = hasAnim('data_race_corrupt') || !!t.raceDetected || !s.lockUsed;
      s.earlyJoin = hasAnim('forgotten_join');
      s.passed = !!res.passed;
      if (s.race) {
        s.speech = `Race! ${s.actual}/${s.expected}`;
        stage._triggerShake(0.3, 6);
      } else if (s.earlyJoin) {
        s.speech = `Read Early: ${s.actual}/${s.expected}`;
      } else if (s.passed) {
        s.speech = `sync.guard: ${s.actual}/${s.expected}!`;
        stage._spawnBurst(stage.w * 0.5, stage.h * 0.46, 18, [P.emerald, P.tungsten, P.brassHi]);
      } else {
        s.speech = `Count ${s.actual}/${s.expected}`;
      }
      s.speechT = 5.5;
      return true;
    }

    case 'm19-channels': {
      const s = s45.m19;
      s.sent = t.sentCount ?? 8;
      s.recv = t.recvCount ?? 0;
      s.closed = !!t.chanClosed;
      s.stalled = hasAnim('tube_stall') || !s.closed;
      s.burst = hasAnim('tiny_buffer_burst');
      s.passed = !!res.passed;
      if (s.stalled) {
        s.speech = 'Tube Jam! Call chan.close(ch)';
        stage._triggerShake(0.26, 4);
      } else if (s.burst) {
        s.speech = `1-Slot Burst: ${s.recv} Capsules!`;
        stage._spawnBurst(stage.w * 0.72, stage.h * 0.45, 16, [P.tungsten, P.brassHi]);
      } else if (s.passed) {
        s.speech = `${s.recv}/${s.sent} Parcels Delivered!`;
        stage._spawnBurst(stage.w * 0.74, stage.h * 0.46, 16, [P.emerald, P.tungsten]);
      } else {
        s.speech = `Delivered ${s.recv}/${s.sent}`;
      }
      s.speechT = 5.5;
      return true;
    }

    case 'm20-worker-pool': {
      const s = s45.m20;
      s.workers = t.workerCount ?? 0;
      s.jobsDone = t.jobsDone ?? 0;
      s.arenaLeaks = t.arenaLeaks ?? 0;
      s.zeroStall = hasAnim('pool_zero_stall') || s.workers <= 0;
      s.overdrive = hasAnim('pool_overdrive');
      s.passed = !!res.passed;
      stage.tubeLeakAlert = s.arenaLeaks > 0 ? 1 : 0;
      if (s.zeroStall) {
        s.speech = '0 Workers Seated — Locked!';
      } else if (s.arenaLeaks > 0) {
        s.speech = `${s.arenaLeaks} Worker Arena(s) Leaked!`;
        stage._triggerShake(0.28, 5);
      } else if (s.overdrive) {
        s.speech = `${s.workers}-Piston Overdrive!`;
        stage.gearSpeed = 7.5;
      } else if (s.passed) {
        s.speech = `${s.workers} Workers · ${s.jobsDone} Jobs · 0 Leaks`;
        stage._spawnBurst(stage.w * 0.52, stage.h * 0.48, 18, [P.emerald, P.tungsten]);
      } else {
        s.speech = `${s.workers} Workers · ${s.jobsDone} Jobs`;
      }
      s.speechT = 5.5;
      return true;
    }

    case 'm21-atomics-shutdown': {
      const s = s45.m21;
      s.peak = t.actualCount ?? 0;
      s.expected = t.expectedCount ?? 9000;
      s.casSwaps = t.casSwaps ?? 0;
      s.drained = !!t.drainedCleanly;
      s.clobbered = hasAnim('cas_starvation_storm');
      s.hardKill = hasAnim('hard_kill_leak');
      s.passed = !!res.passed;
      if (s.clobbered) {
        s.speech = `Peak Clobbered (${s.peak})!`;
        stage._triggerShake(0.26, 5);
      } else if (s.hardKill) {
        s.speech = 'SIGTERM Ignored — Arenas Open!';
      } else if (s.passed) {
        s.speech = `CAS Peak ${s.peak} · SIGTERM Drained!`;
        stage._spawnBurst(stage.w * 0.45, stage.h * 0.44, 18, [P.emerald, P.tungsten]);
      } else {
        s.speech = `Peak ${s.peak}/${s.expected}`;
      }
      s.speechT = 5.5;
      return true;
    }

    case 'm22-deadlock-backpressure': {
      const s = s45.m22;
      s.deadlockAvoided = !!t.deadlockAvoided;
      s.accepted = t.acceptedJobs ?? 4;
      s.rejected503 = t.rejected503 ?? 0;
      s.freeze = hasAnim('deadlock_freeze') || !s.deadlockAvoided;
      s.flood = hasAnim('queue_backpressure');
      s.passed = !!res.passed;
      if (s.freeze) {
        s.speech = 'AB/BA Vault Deadlock Freeze!';
        stage._triggerShake(0.32, 6);
      } else if (s.flood) {
        s.speech = `${s.rejected503} Shed to 503 BUSY!`;
        stage._spawnBurst(stage.w * 0.76, stage.h * 0.56, 16, [P.tungsten, P.brassHi]);
      } else if (s.passed) {
        s.speech = `Lock #1->#2 · ${s.rejected503}x 503 Shed!`;
        stage._spawnBurst(stage.w * 0.5, stage.h * 0.42, 22, [P.emerald, P.tungsten, P.brassHi]);
      } else {
        s.speech = `Accepted ${s.accepted} · Shed ${s.rejected503}`;
      }
      s.speechT = 6;
      return true;
    }

    case 'm23-http-framing': {
      const s = s45.m23;
      s.status = t.httpStatus ?? 200;
      s.smugglingBlocked = !!t.smugglingBlocked;
      s.bodyCap = !!t.bodyCapEnforced;
      s.alert = hasAnim('smuggling_alert') || !s.smugglingBlocked;
      s.overflow = hasAnim('payload_overflow') || s.status === 413;
      s.passed = !!res.passed;
      if (s.alert) {
        s.speech = '400 CL+TE Smuggling Alert!';
        stage._triggerShake(0.3, 6);
      } else if (s.overflow) {
        s.speech = '413 Payload Too Large!';
        stage._triggerShake(0.25, 5);
      } else if (s.passed) {
        s.speech = '431/413/400 Gates Armed!';
        stage._spawnBurst(stage.w * 0.52, stage.h * 0.45, 18, [P.emerald, P.tungsten]);
      } else {
        s.speech = `HTTP ${s.status} · Check Framing`;
      }
      s.speechT = 5.5;
      return true;
    }

    case 'm24-router-arena': {
      const s = s45.m24;
      s.route = t.routeMatched || ':game';
      s.reqId = t.requestId || 'req-001';
      s.arenaDestroyed = !!t.arenaDestroyed;
      s.arenaLeaks = t.arenaLeaks ?? 0;
      s.csrfBlocked = hasAnim('csrf_blocked') || t.httpStatus === 403;
      s.passed = !!res.passed;
      stage.tubeLeakAlert = (!s.arenaDestroyed || s.arenaLeaks > 0) ? 1 : 0;
      if (!s.arenaDestroyed || s.arenaLeaks > 0) {
        s.speech = `Arena Sight-Glass Flood (${s.arenaLeaks})!`;
        stage._triggerShake(0.28, 5);
      } else if (s.csrfBlocked) {
        s.speech = '403 Cross-Site Drawbridge Lifted!';
      } else if (s.passed) {
        s.speech = `Routed ${s.route} · 0 B Arena!`;
        stage._spawnBurst(stage.w * 0.5, stage.h * 0.45, 18, [P.emerald, P.tungsten]);
      } else {
        s.speech = `Routed ${s.route} · Check CSRF/Arena`;
      }
      s.speechT = 5.5;
      return true;
    }

    case 'm25-json-contracts': {
      const s = s45.m25;
      s.status = t.httpStatus ?? 200;
      s.errorCode = t.errorCode || 'ok';
      s.malformed = hasAnim('malformed_json_jam') || s.status === 400;
      s.cheat422 = hasAnim('cheat_score_422') || s.status === 422;
      s.passed = !!res.passed;
      if (s.malformed) {
        s.speech = '400 INVALID_JSON Stamp!';
        stage._triggerShake(0.24, 4);
      } else if (s.cheat422) {
        s.speech = '422 Validation Calipers Snapped!';
      } else if (s.passed) {
        s.speech = '200 / 400 / 422 Contracts Clean!';
        stage._spawnBurst(stage.w * 0.5, stage.h * 0.45, 18, [P.emerald, P.tungsten]);
      } else {
        s.speech = `HTTP ${s.status} · ${s.errorCode}`;
      }
      s.speechT = 5.5;
      return true;
    }

    case 'm26-auth-ratelimit': {
      const s = s45.m26;
      s.hmacValid = !!t.hmacValid;
      s.constTime = !!t.constantTimeOk;
      s.rateLimited = t.rateLimited ?? 0;
      s.retryAfter = t.retryAfterSec ?? 1;
      s.timingWarn = hasAnim('timing_leak_warn') || !s.constTime;
      s.burst = hasAnim('rate_limit_burst');
      s.passed = !!res.passed;
      if (s.timingWarn) {
        s.speech = '401 HMAC / Constant-Time Guard!';
        stage._triggerShake(0.25, 4);
      } else if (s.burst) {
        s.speech = `429 Retry-After: ${s.retryAfter}s (${s.rateLimited}x)`;
        stage._spawnBurst(stage.w * 0.72, stage.h * 0.46, 16, [P.tungsten, P.brassHi]);
      } else if (s.passed) {
        s.speech = 'HMAC Constant-Time + Bucket Armed!';
        stage._spawnBurst(stage.w * 0.5, stage.h * 0.45, 18, [P.emerald, P.tungsten]);
      } else {
        s.speech = 'Check HMAC & Rate Limit';
      }
      s.speechT = 5.5;
      return true;
    }

    case 'm27-prod-ops': {
      const s = s45.m27;
      s.port = t.ephemeralPort ?? 0;
      s.healthOk = t.healthOk !== false;
      s.drained = !!t.drainedCleanly;
      s.metricsReqs = t.metricsRequests ?? 0;
      s.hazard502 = hasAnim('drain_502_hazard') || !s.drained;
      s.flatline = hasAnim('metrics_flatline') || s.metricsReqs === 0;
      s.passed = !!res.passed;
      if (s.hazard502 && !s.passed) {
        s.speech = '502 Hazard: /readyz Must Be 503!';
        stage._triggerShake(0.32, 6);
      } else if (s.flatline && !s.passed) {
        s.speech = '/metrics Flatline (0 Reqs)!';
      } else if (s.passed) {
        s.speech = `:${s.port} Drained · ${s.metricsReqs} Reqs · 0 B!`;
        stage._spawnBurst(stage.w * 0.5, stage.h * 0.4, 26, [P.emerald, P.tungsten, P.brassHi]);
      } else {
        s.speech = `:${s.port} · ${s.metricsReqs} Reqs`;
      }
      s.speechT = 6;
      return true;
    }
  }
  return false;
}

export function drawAct45Scene(stage, missionId, nowS, dt) {
  switch (missionId) {
    case 'm18-threads-mutex': drawM18(stage, nowS, dt); return true;
    case 'm19-channels': drawM19(stage, nowS, dt); return true;
    case 'm20-worker-pool': drawM20(stage, nowS, dt); return true;
    case 'm21-atomics-shutdown': drawM21(stage, nowS, dt); return true;
    case 'm22-deadlock-backpressure': drawM22(stage, nowS, dt); return true;
    case 'm23-http-framing': drawM23(stage, nowS, dt); return true;
    case 'm24-router-arena': drawM24(stage, nowS, dt); return true;
    case 'm25-json-contracts': drawM25(stage, nowS, dt); return true;
    case 'm26-auth-ratelimit': drawM26(stage, nowS, dt); return true;
    case 'm27-prod-ops': drawM27(stage, nowS, dt); return true;
    default: return false;
  }
}

/* ==================== M18: TWIN ROBOT ARMS & MUTEX INTERLOCK ==================== */

function drawM18(stage, nowS, dt) {
  const wallH = (stage.h * 0.48) | 0;
  const benchBot = (stage.h * 0.86) | 0;
  const floorY = (stage.h * 0.74) | 0;
  const sc = max(0.72, min(1.12, min(stage.w / 620, stage.h / 400)));
  stage._drawBrassBackdrop(nowS, wallH, benchBot);
  const s = stage.act45.m18;
  if (s.speechT > 0) s.speechT = max(0, s.speechT - dt);
  const e = stage.ctx;
  const animT = stage.reducedMotion ? 0 : nowS;

  const cx = stage.w * 0.5;
  const cy = floorY - 56 * sc;

  // Twin articulated brass robot arms
  const phaseA = s.race ? sin(animT * 9) : sin(animT * 3.5);
  const phaseB = s.race ? sin(animT * 9.4) : -sin(animT * 3.5);
  [
    { base: cx - 155 * sc, reach: cx - 44 * sc + phaseA * 22 * sc, label: 'Arm A' },
    { base: cx + 155 * sc, reach: cx + 44 * sc - phaseB * 22 * sc, label: 'Arm B' },
  ].forEach((arm) => {
    const elbowX = (arm.base + arm.reach) / 2;
    const elbowY = cy - 48 * sc;
    stage._box(arm.base - 18 * sc, floorY - 22 * sc, 36 * sc, 22 * sc, 5, '#4A3123', P.brass, 2);
    stage._line(arm.base, floorY - 22 * sc, elbowX, elbowY, P.brass, 8 * sc);
    stage._line(elbowX, elbowY, arm.reach, cy - 10 * sc, P.brassHi, 6 * sc);
    stage._circ(elbowX, elbowY, 7 * sc, P.tungsten, P.outline, 1.6);
    stage._circ(arm.reach, cy - 10 * sc, 8 * sc, s.race ? P.ruby : P.emerald, P.outline, 1.6);
  });

  // Central Counter Hopper + sync.guard Interlock Gate
  stage._shadow(cx, floorY + 6 * sc, 58 * sc, 8 * sc);
  stage._box(cx - 64 * sc, cy - 30 * sc, 128 * sc, 88 * sc, 10, P.walnut, s.passed ? P.emerald : (s.race ? P.ruby : P.brass), 2.4);
  stage._box(cx - 48 * sc, cy - 42 * sc, 96 * sc, 16 * sc, 5, s.lockUsed ? P.emerald : P.ruby, P.outline, 1.6);
  e.fillStyle = '#18120F';
  e.font = `800 ${max(9, round(9.5 * sc))}px monospace`;
  e.textAlign = 'center';
  e.textBaseline = 'middle';
  e.fillText(s.lockUsed ? 'SYNC.GUARD ON' : 'NO MUTEX!', cx, cy - 34 * sc);

  e.fillStyle = s.passed ? P.emerald : P.tungsten;
  e.font = `800 ${max(15, round(18 * sc))}px monospace`;
  e.fillText(`${s.actual.toLocaleString()}`, cx, cy + 6 * sc);
  e.fillStyle = P.inkMuted;
  e.font = `700 ${max(9.5, round(10 * sc))}px monospace`;
  e.fillText(`/ ${s.expected.toLocaleString()} gears`, cx, cy + 32 * sc);

  const tagY = floorY + 18 * sc;
  stage._tag(stage.w * 0.22, tagY, 'Twin Robot Arms', stage.activeToyId === 'robot_arms', sc * 0.86);
  stage._tag(cx, tagY, 'sync.guard(&mu)', stage.activeToyId === 'mutex_gate' || s.passed, sc * 0.86);
  stage._tag(stage.w * 0.78, tagY, 'thread.join', stage.activeToyId === 'join_latch', sc * 0.86);

  stage.hits.push(
    { id: 'robot_arms', x: cx - 180 * sc, y: cy - 60 * sc, w: 110 * sc, h: 120 * sc, fn: () => stage.onToyClick('robot_arms') },
    { id: 'mutex_gate', x: cx - 66 * sc, y: cy - 46 * sc, w: 132 * sc, h: 108 * sc, fn: () => stage.onToyClick('mutex_gate') },
    { id: 'join_latch', x: cx + 70 * sc, y: cy - 60 * sc, w: 110 * sc, h: 120 * sc, fn: () => stage.onToyClick('join_latch') }
  );
  if (s.speech && s.speechT > 0) stage._bubble(cx, cy - 58 * sc, s.speech, sc);
}

/* ==================== M19: GLASS PNEUMATIC TUBE CHANNELS ==================== */

function drawM19(stage, nowS, dt) {
  const wallH = (stage.h * 0.48) | 0;
  const benchBot = (stage.h * 0.86) | 0;
  const floorY = (stage.h * 0.74) | 0;
  const sc = max(0.72, min(1.12, min(stage.w / 620, stage.h / 400)));
  stage._drawBrassBackdrop(nowS, wallH, benchBot);
  const s = stage.act45.m19;
  if (s.speechT > 0) s.speechT = max(0, s.speechT - dt);
  const e = stage.ctx;
  const animT = stage.reducedMotion ? 0 : nowS;

  const leftX = stage.w * 0.16;
  const rightX = stage.w * 0.84;
  const tubeY = floorY - 64 * sc;

  // Glass Pneumatic Tube
  stage._box(leftX + 26 * sc, tubeY - 18 * sc, rightX - leftX - 52 * sc, 36 * sc, 16 * sc, 'rgba(142, 216, 248, 0.14)', s.stalled ? P.ruby : P.brassHi, 2.2);

  // Sliding Brass Capsules inside tube
  const capCount = s.burst ? 6 : 4;
  const span = rightX - leftX - 96 * sc;
  for (let i = 0; i < capCount; i++) {
    const frac = s.stalled ? (0.35 + i * 0.11 + sin(animT * 18) * 0.015) : ((animT * (s.burst ? 0.9 : 0.45) + i / capCount) % 1);
    const px = leftX + 46 * sc + frac * span;
    stage._box(px - 14 * sc, tubeY - 10 * sc, 28 * sc, 20 * sc, 8 * sc, P.brass, P.outline, 1.5);
    e.fillStyle = '#1B120C';
    e.font = `800 ${max(8.5, round(9 * sc))}px monospace`;
    e.textAlign = 'center';
    e.textBaseline = 'middle';
    e.fillText(`#${i + 1}`, px, tubeY + 0.5);
  }

  // Left Producer Hopper & Right Consumer Gauge
  stage._box(leftX - 38 * sc, tubeY - 40 * sc, 76 * sc, 88 * sc, 10, P.walnut, P.brass, 2.2);
  e.fillStyle = P.brassHi;
  e.font = `700 ${max(9.5, round(10 * sc))}px monospace`;
  e.fillText('as_send', leftX, tubeY - 20 * sc);
  e.fillStyle = P.tungsten;
  e.font = `800 ${max(14, round(16 * sc))}px monospace`;
  e.fillText(`${s.sent}`, leftX, tubeY + 10 * sc);

  stage._box(rightX - 38 * sc, tubeY - 40 * sc, 76 * sc, 88 * sc, 10, P.walnut, s.passed ? P.emerald : P.brass, 2.2);
  e.fillStyle = P.brassHi;
  e.font = `700 ${max(9.5, round(10 * sc))}px monospace`;
  e.fillText('as_recv', rightX, tubeY - 20 * sc);
  e.fillStyle = s.passed ? P.emerald : P.tungsten;
  e.font = `800 ${max(14, round(16 * sc))}px monospace`;
  e.fillText(`${s.recv}`, rightX, tubeY + 10 * sc);

  // End-of-stream chan.close(ch) rotary valve
  const vx = stage.w * 0.5;
  const vy = tubeY - 42 * sc;
  stage._circ(vx, vy, 18 * sc, s.closed ? P.emerald : P.ruby, P.outline, 2);
  stage._line(vx - 11 * sc, vy, vx + 11 * sc, vy, '#18120F', 3);
  e.fillStyle = P.ivory;
  e.font = `700 ${max(9, round(9.5 * sc))}px monospace`;
  e.fillText(s.closed ? 'chan.close OK' : 'UNCLOSED!', vx, vy - 26 * sc);

  const tagY = floorY + 18 * sc;
  stage._tag(stage.w * 0.24, tagY, 'Pneumatic Tube', stage.activeToyId === 'pneumatic_tube', sc * 0.86);
  stage._tag(vx, tagY, 'chan.close(ch)', stage.activeToyId === 'tube_valve' || s.closed, sc * 0.86);
  stage._tag(stage.w * 0.78, tagY, 'Consumer Gauge', stage.activeToyId === 'consumer_gauge', sc * 0.86);

  stage.hits.push(
    { id: 'pneumatic_tube', x: leftX + 26 * sc, y: tubeY - 20 * sc, w: rightX - leftX - 52 * sc, h: 40 * sc, fn: () => stage.onToyClick('pneumatic_tube') },
    { id: 'tube_valve', x: vx - 24 * sc, y: vy - 24 * sc, w: 48 * sc, h: 48 * sc, fn: () => stage.onToyClick('tube_valve') },
    { id: 'consumer_gauge', x: rightX - 40 * sc, y: tubeY - 42 * sc, w: 80 * sc, h: 92 * sc, fn: () => stage.onToyClick('consumer_gauge') }
  );
  if (s.speech && s.speechT > 0) stage._bubble(vx, vy - 38 * sc, s.speech, sc);
}

/* ==================== M20: 4-LANE SORTING MANIFOLD WORKER POOL ==================== */

function drawM20(stage, nowS, dt) {
  const wallH = (stage.h * 0.48) | 0;
  const benchBot = (stage.h * 0.86) | 0;
  const floorY = (stage.h * 0.75) | 0;
  const sc = max(0.72, min(1.12, min(stage.w / 620, stage.h / 400)));
  stage._drawBrassBackdrop(nowS, wallH, benchBot);
  const s = stage.act45.m20;
  if (s.speechT > 0) s.speechT = max(0, s.speechT - dt);
  const e = stage.ctx;
  const animT = stage.reducedMotion ? 0 : nowS;

  const bx = stage.w * 0.12;
  const bw = stage.w * 0.76;
  const by = 78;
  const bh = floorY - by - 12 * sc;
  stage._box(bx, by, bw, bh, 11, P.walnut, P.brass, 2.2);

  // 4 parallel worker lanes with pistons & per-worker Arena lamps
  const laneH = (bh - 28) / 4;
  for (let i = 0; i < 4; i++) {
    const ly = by + 14 + i * laneH;
    const active = !s.zeroStall;
    const speed = s.overdrive ? 18 : 4.5;
    const pistonX = bx + bw * 0.24 + (active ? (sin(animT * speed + i * 1.3) * 0.5 + 0.5) * bw * 0.34 : 0);
    stage._line(bx + bw * 0.20, ly + laneH / 2, bx + bw * 0.74, ly + laneH / 2, '#4A3628', 4);
    stage._box(pistonX - 16 * sc, ly + 4, 32 * sc, laneH - 8, 5, active ? P.brass : '#4E413B', P.outline, 1.4);

    // Per-worker mini Arena lamp
    const lampColor = s.arenaLeaks > 0 ? P.ruby : (s.passed ? P.emerald : P.tungsten);
    stage._circ(bx + bw * 0.79, ly + laneH / 2, 7.5 * sc, lampColor, P.outline, 1.4);
    e.fillStyle = P.inkMuted;
    e.font = `700 ${max(8.5, round(9 * sc))}px monospace`;
    e.textAlign = 'left';
    e.textBaseline = 'middle';
    e.fillText(`W${i + 1}`, bx + 14, ly + laneH / 2);
  }

  // Right fan-in conveyor readout
  e.fillStyle = s.passed ? P.emerald : P.tungsten;
  e.font = `800 ${max(11, round(12 * sc))}px monospace`;
  e.textAlign = 'center';
  e.fillText(`${s.jobsDone}`, bx + bw * 0.91, by + bh * 0.42);
  e.fillStyle = P.inkMuted;
  e.font = `700 ${max(8.5, round(9 * sc))}px monospace`;
  e.fillText('FAN-IN', bx + bw * 0.91, by + bh * 0.58);

  const tagY = floorY + 16 * sc;
  stage._tag(stage.w * 0.18, tagY, `Workers: ${s.workers}`, stage.activeToyId === 'manifold_lever', sc * 0.84);
  stage._tag(stage.w * 0.44, tagY, '4-Lane Pistons', stage.activeToyId === 'piston_bank', sc * 0.84);
  stage._tag(stage.w * 0.68, tagY, `Arena Leaks: ${s.arenaLeaks}`, stage.activeToyId === 'arena_lamp' || s.passed, sc * 0.84);
  stage._tag(stage.w * 0.88, tagY, 'Fan-In', stage.activeToyId === 'fan_in_belt', sc * 0.84);

  stage.hits.push(
    { id: 'manifold_lever', x: bx, y: by, w: bw * 0.22, h: bh, fn: () => stage.onToyClick('manifold_lever') },
    { id: 'piston_bank', x: bx + bw * 0.22, y: by, w: bw * 0.48, h: bh, fn: () => stage.onToyClick('piston_bank') },
    { id: 'arena_lamp', x: bx + bw * 0.70, y: by, w: bw * 0.15, h: bh, fn: () => stage.onToyClick('arena_lamp') },
    { id: 'fan_in_belt', x: bx + bw * 0.85, y: by, w: bw * 0.15, h: bh, fn: () => stage.onToyClick('fan_in_belt') }
  );
  if (s.speech && s.speechT > 0) stage._bubble(stage.w * 0.5, by - 8, s.speech, sc);
}

/* ==================== M21: ATOMIC CAS DIAL & SIGTERM DRAIN SWITCH ==================== */

function drawM21(stage, nowS, dt) {
  const wallH = (stage.h * 0.48) | 0;
  const benchBot = (stage.h * 0.86) | 0;
  const floorY = (stage.h * 0.74) | 0;
  const sc = max(0.72, min(1.12, min(stage.w / 620, stage.h / 400)));
  stage._drawBrassBackdrop(nowS, wallH, benchBot);
  const s = stage.act45.m21;
  if (s.speechT > 0) s.speechT = max(0, s.speechT - dt);
  const e = stage.ctx;

  // Left: Precision CAS Pressure Dial
  const dx = stage.w * 0.34;
  const dy = floorY - 76 * sc;
  const dr = 62 * sc;
  stage._shadow(dx, floorY + 6 * sc, 54 * sc, 8 * sc);
  stage._circ(dx, dy, dr, P.walnut, stage.activeToyId === 'pressure_dial' ? P.tungsten : P.brassHi, 3);
  stage._circ(dx, dy, dr - 9 * sc, '#1A1415', '#5C432D', 1.4);

  const ratio = min(1, max(0, s.peak / max(1, s.expected)));
  const jitter = s.clobbered && !stage.reducedMotion ? sin(nowS * 28) * 0.18 : 0;
  const ang = -PI * 0.82 + ratio * PI * 1.15 + jitter;
  stage._line(dx, dy, dx + cos(ang) * (dr - 18 * sc), dy + sin(ang) * (dr - 18 * sc), s.clobbered ? P.ruby : P.tungsten, 3.2);
  stage._circ(dx, dy, 6.5 * sc, P.brassHi, P.outline, 1.4);

  e.fillStyle = s.passed ? P.emerald : P.ivory;
  e.font = `800 ${max(12, round(13 * sc))}px monospace`;
  e.textAlign = 'center';
  e.textBaseline = 'middle';
  e.fillText(`PEAK ${s.peak}`, dx, dy + 28 * sc);
  e.fillStyle = P.inkMuted;
  e.font = `700 ${max(9, round(9.5 * sc))}px monospace`;
  e.fillText(`CAS swaps: ${s.casSwaps}`, dx, dy + 44 * sc);

  // Right: Physical SIGTERM Brass Switch + 3 Worker Lamps
  const sx = stage.w * 0.72;
  const sy = floorY - 74 * sc;
  stage._box(sx - 66 * sc, sy - 54 * sc, 132 * sc, 114 * sc, 10, P.walnut, stage.activeToyId === 'sigterm_switch' ? P.tungsten : P.brass, 2.2);
  e.fillStyle = P.brassHi;
  e.font = `800 ${max(10, round(10.5 * sc))}px monospace`;
  e.fillText('SIGTERM DRAIN', sx, sy - 34 * sc);
  const switchCol = s.drained ? P.emerald : (s.hardKill ? P.ruby : P.brass);
  stage._box(sx - 34 * sc, sy - 16 * sc, 68 * sc, 28 * sc, 6, switchCol, P.outline, 1.8);
  e.fillStyle = '#18120F';
  e.font = `800 ${max(10, round(10.5 * sc))}px monospace`;
  e.fillText(s.drained ? 'DRAINED' : 'STOP', sx, sy - 2 * sc);

  for (let i = 0; i < 3; i++) {
    const lx = sx - 32 * sc + i * 32 * sc;
    const col = s.drained ? '#2C3F34' : (s.hardKill ? P.ruby : P.tungsten);
    stage._circ(lx, sy + 34 * sc, 8 * sc, col, P.outline, 1.4);
  }

  const tagY = floorY + 18 * sc;
  stage._tag(dx, tagY, 'CAS Pressure Dial', stage.activeToyId === 'pressure_dial' || s.passed, sc * 0.86);
  stage._tag(sx, tagY, 'SIGTERM Toggle', stage.activeToyId === 'sigterm_switch', sc * 0.86);

  stage.hits.push(
    { id: 'pressure_dial', x: dx - dr, y: dy - dr, w: dr * 2, h: dr * 2, fn: () => stage.onToyClick('pressure_dial') },
    { id: 'tick_counter', x: dx - 44 * sc, y: dy + 18 * sc, w: 88 * sc, h: 36 * sc, fn: () => stage.onToyClick('tick_counter') },
    { id: 'sigterm_switch', x: sx - 68 * sc, y: sy - 56 * sc, w: 136 * sc, h: 118 * sc, fn: () => stage.onToyClick('sigterm_switch') }
  );
  if (s.speech && s.speechT > 0) stage._bubble(stage.w * 0.5, dy - dr - 6, s.speech, sc);
}

/* ==================== M22: VAULT LOCK ORDERING & 503 BACKPRESSURE ==================== */

function drawM22(stage, nowS, dt) {
  const wallH = (stage.h * 0.48) | 0;
  const benchBot = (stage.h * 0.86) | 0;
  const floorY = (stage.h * 0.74) | 0;
  const sc = max(0.72, min(1.12, min(stage.w / 620, stage.h / 400)));
  stage._drawBrassBackdrop(nowS, wallH, benchBot);
  const s = stage.act45.m22;
  if (s.speechT > 0) s.speechT = max(0, s.speechT - dt);
  const e = stage.ctx;
  const rot = (stage.reducedMotion || s.freeze) ? 0 : nowS * 1.4;

  // Left: Twin Numbered Brass Vault Locks (#1 -> #2)
  const v1x = stage.w * 0.22;
  const v2x = stage.w * 0.40;
  const vy = floorY - 68 * sc;
  [
    { x: v1x, label: 'LOCK #1', dir: 1 },
    { x: v2x, label: 'LOCK #2', dir: -1 },
  ].forEach((v) => {
    e.save();
    e.translate(v.x, vy);
    e.rotate(rot * v.dir);
    stage._circ(0, 0, 34 * sc, P.walnut, s.freeze ? P.frost : (s.passed ? P.emerald : P.brassHi), 2.8);
    for (let k = 0; k < 8; k++) {
      const a = (k / 8) * TAU;
      stage._line(cos(a) * 28 * sc, sin(a) * 28 * sc, cos(a) * 38 * sc, sin(a) * 38 * sc, s.freeze ? P.frost : P.brass, 3);
    }
    e.restore();
    e.fillStyle = s.freeze ? P.frost : P.tungsten;
    e.font = `800 ${max(9.5, round(10 * sc))}px monospace`;
    e.textAlign = 'center';
    e.textBaseline = 'middle';
    e.fillText(v.label, v.x, vy);
  });

  // Right: 4-Slot Intake Chute & 503 BUSY Overflow Tray
  const cx = stage.w * 0.68;
  const cy = floorY - 122 * sc;
  stage._box(cx - 28 * sc, cy, 56 * sc, 94 * sc, 8, 'rgba(142, 216, 248, 0.12)', P.brassHi, 2);
  for (let i = 0; i < 4; i++) {
    const filled = i < s.accepted;
    stage._box(cx - 20 * sc, cy + 72 * sc - i * 21 * sc, 40 * sc, 16 * sc, 4, filled ? P.emerald : '#261D1A', P.outline, 1.3);
  }
  const tx = stage.w * 0.85;
  const ty = floorY - 46 * sc;
  stage._box(tx - 44 * sc, ty - 22 * sc, 88 * sc, 46 * sc, 8, s.rejected503 > 0 ? '#4B1F1C' : P.walnut, s.rejected503 > 0 ? P.ruby : '#6E5238', 2);
  e.fillStyle = '#FFD2C9';
  e.font = `800 ${max(10, round(10.5 * sc))}px monospace`;
  e.fillText(`503 BUSY`, tx, ty - 6 * sc);
  e.fillStyle = P.tungsten;
  e.fillText(`Shed: ${s.rejected503}`, tx, ty + 12 * sc);

  if (s.passed) {
    const rw = min(stage.w - 40, 320);
    stage._box(stage.w / 2 - rw / 2, 52, rw, 28, 7, P.brass, P.brassHi, 2);
    e.fillStyle = '#1B120C';
    e.font = '800 11.5px Georgia, serif';
    e.fillText('ACT IV COMPLETE · CONCURRENCY MASTERED', stage.w / 2, 66.5);
  }

  const tagY = floorY + 18 * sc;
  stage._tag((v1x + v2x) / 2, tagY, s.freeze ? 'AB/BA DEADLOCK' : 'Lock Order #1->#2', stage.activeToyId === 'vault_locks' || s.passed, sc * 0.86);
  stage._tag(cx, tagY, 'Cap-4 Chute', stage.activeToyId === 'intake_chute', sc * 0.86);
  stage._tag(tx, tagY, '503 Tray', stage.activeToyId === 'overflow_tray', sc * 0.86);

  stage.hits.push(
    { id: 'vault_locks', x: v1x - 40 * sc, y: vy - 40 * sc, w: v2x - v1x + 80 * sc, h: 82 * sc, fn: () => stage.onToyClick('vault_locks') },
    { id: 'intake_chute', x: cx - 32 * sc, y: cy, w: 64 * sc, h: 98 * sc, fn: () => stage.onToyClick('intake_chute') },
    { id: 'overflow_tray', x: tx - 46 * sc, y: ty - 24 * sc, w: 92 * sc, h: 50 * sc, fn: () => stage.onToyClick('overflow_tray') }
  );
  if (s.speech && s.speechT > 0) stage._bubble(stage.w * 0.5, cy - 12, s.speech, sc);
}

/* ==================== M23: BRASS TELEGRAPH HTTP/1.1 PACKET INSPECTOR ==================== */

function drawM23(stage, nowS, dt) {
  const wallH = (stage.h * 0.48) | 0;
  const benchBot = (stage.h * 0.86) | 0;
  const floorY = (stage.h * 0.74) | 0;
  const sc = max(0.72, min(1.12, min(stage.w / 620, stage.h / 400)));
  stage._drawBrassBackdrop(nowS, wallH, benchBot);
  const s = stage.act45.m23;
  if (s.speechT > 0) s.speechT = max(0, s.speechT - dt);
  const e = stage.ctx;

  const gates = [
    { id: 'header_gate', title: '16K HDR', code: '431', ok: true },
    { id: 'smuggle_gate', title: 'NO TE', code: '400', ok: s.smugglingBlocked },
    { id: 'cl_gate', title: '1x CL', code: '400', ok: s.smugglingBlocked },
    { id: 'body_scale', title: '64K BODY', code: '413', ok: s.bodyCap && !s.overflow },
  ];
  const gw = min(106 * sc, (stage.w - 64) / 4);
  const startX = (stage.w - (gw * 4 + 24)) / 2;
  const gy = floorY - 122 * sc;

  // Conveyor rail
  stage._box(startX - 10, gy + 74 * sc, gw * 4 + 44, 14 * sc, 5, '#3E2B20', P.brass, 1.6);

  gates.forEach((g, i) => {
    const gx = startX + i * (gw + 8);
    const active = stage.activeToyId === g.id;
    stage._box(gx, gy, gw, 82 * sc, 9, g.ok ? '#1E2D25' : '#4B1F1C', active ? P.tungsten : (g.ok ? P.emerald : P.ruby), 2);
    e.fillStyle = P.ivory;
    e.font = `800 ${max(10, round(10.5 * sc))}px monospace`;
    e.textAlign = 'center';
    e.textBaseline = 'middle';
    e.fillText(g.title, gx + gw / 2, gy + 24 * sc);
    e.fillStyle = g.ok ? P.emerald : '#FFD2C9';
    e.font = `800 ${max(12, round(13 * sc))}px monospace`;
    e.fillText(g.ok ? 'ARMED' : g.code, gx + gw / 2, gy + 52 * sc);
    stage.hits.push({ id: g.id, x: gx, y: gy, w: gw, h: 86 * sc, fn: () => stage.onToyClick(g.id) });
  });

  // Sliding HTTP/1.1 Packet Card
  const travel = stage.reducedMotion ? 0.5 : (nowS * 0.35) % 1;
  const px = startX + travel * (gw * 3.4);
  stage._box(px, gy + 94 * sc, 78 * sc, 26 * sc, 5, P.ivory, P.outline, 1.6);
  e.fillStyle = '#241811';
  e.font = `800 ${max(9.5, round(10 * sc))}px monospace`;
  e.fillText(`HTTP ${s.status}`, px + 39 * sc, gy + 107 * sc);

  const tagY = floorY + 18 * sc;
  stage._tag(stage.w * 0.5, tagY, s.passed ? 'All 4 Framing Gates Locked' : 'Inspect CL + TE & 64K Body Cap', s.passed, sc * 0.88);
  if (s.speech && s.speechT > 0) stage._bubble(stage.w * 0.5, gy - 12, s.speech, sc);
}

/* ==================== M24: TELEPHONE SWITCHBOARD & PER-REQUEST ARENA ==================== */

function drawM24(stage, nowS, dt) {
  const wallH = (stage.h * 0.48) | 0;
  const benchBot = (stage.h * 0.86) | 0;
  const floorY = (stage.h * 0.74) | 0;
  const sc = max(0.72, min(1.12, min(stage.w / 620, stage.h / 400)));
  stage._drawBrassBackdrop(nowS, wallH, benchBot, { hideWallTubes: true });
  const s = stage.act45.m24;
  if (s.speechT > 0) s.speechT = max(0, s.speechT - dt);
  const e = stage.ctx;

  // Left: Brass Switchboard
  const swX = stage.w * 0.28;
  const swY = floorY - 78 * sc;
  stage._box(swX - 96 * sc, swY - 58 * sc, 192 * sc, 128 * sc, 10, P.walnut, stage.activeToyId === 'switchboard' ? P.tungsten : P.brass, 2.2);
  const routes = ['/healthz', `/api/v1/scores/${s.route}`, '/metrics'];
  routes.forEach((rt, i) => {
    const ry = swY - 32 * sc + i * 34 * sc;
    const hit = i === 1;
    stage._box(swX - 82 * sc, ry - 12 * sc, 164 * sc, 24 * sc, 5, hit ? '#3B2C20' : '#1E1715', hit ? P.tungsten : '#5A4331', 1.4);
    e.fillStyle = hit ? P.tungsten : P.inkMuted;
    e.font = `700 ${max(9, round(9.5 * sc))}px monospace`;
    e.textAlign = 'center';
    e.textBaseline = 'middle';
    e.fillText(rt, swX, ry);
  });

  // Middle: CSRF Drawbridge
  const bx = stage.w * 0.60;
  const by = floorY - 40 * sc;
  stage._box(bx - 38 * sc, by - 40 * sc, 76 * sc, 80 * sc, 8, s.csrfBlocked ? '#4B1F1C' : P.walnut, stage.activeToyId === 'csrf_bridge' ? P.tungsten : (s.csrfBlocked ? P.ruby : P.brass), 2);
  e.fillStyle = s.csrfBlocked ? '#FFD2C9' : P.emerald;
  e.font = `800 ${max(9.5, round(10 * sc))}px monospace`;
  e.fillText(s.csrfBlocked ? '403 CSRF' : 'SAME-ORIGIN', bx, by - 8 * sc);
  e.fillStyle = P.inkMuted;
  e.font = `700 ${max(8.5, round(9 * sc))}px monospace`;
  e.fillText(s.reqId, bx, by + 16 * sc);

  // Right: Per-Request virtual.Arena Vacuum Tube
  const ax = stage.w * 0.82;
  const ay = floorY - 124 * sc;
  const leak = !s.arenaDestroyed || s.arenaLeaks > 0;
  stage._box(ax - 26 * sc, ay, 52 * sc, 108 * sc, 22 * sc, leak ? 'rgba(224, 82, 66, 0.25)' : 'rgba(89, 199, 137, 0.16)', stage.activeToyId === 'arena_tube' ? P.tungsten : (leak ? P.ruby : P.emerald), 2.2);
  stage._box(ax - 32 * sc, floorY - 18 * sc, 64 * sc, 18 * sc, 5, '#4A3123', P.brass, 2);
  e.fillStyle = leak ? '#FFD2C9' : P.emerald;
  e.font = `800 ${max(10, round(11 * sc))}px monospace`;
  e.fillText(leak ? `LEAK ${s.arenaLeaks}` : '0 B', ax, ay + 54 * sc);

  const tagY = floorY + 18 * sc;
  stage._tag(swX, tagY, 'Route Switchboard', stage.activeToyId === 'switchboard', sc * 0.86);
  stage._tag(bx, tagY, 'CSRF Gate', stage.activeToyId === 'csrf_bridge', sc * 0.86);
  stage._tag(ax, tagY, 'Req Arena', stage.activeToyId === 'arena_tube' || s.passed, sc * 0.86);

  stage.hits.push(
    { id: 'switchboard', x: swX - 96 * sc, y: swY - 58 * sc, w: 192 * sc, h: 128 * sc, fn: () => stage.onToyClick('switchboard') },
    { id: 'csrf_bridge', x: bx - 40 * sc, y: by - 42 * sc, w: 80 * sc, h: 84 * sc, fn: () => stage.onToyClick('csrf_bridge') },
    { id: 'arena_tube', x: ax - 32 * sc, y: ay, w: 64 * sc, h: 126 * sc, fn: () => stage.onToyClick('arena_tube') }
  );
  if (s.speech && s.speechT > 0) stage._bubble(stage.w * 0.5, swY - 68 * sc, s.speech, sc);
}

/* ==================== M25: BRASS ASSAY SCALES FOR TYPED JSON ==================== */

function drawM25(stage, nowS, dt) {
  const wallH = (stage.h * 0.48) | 0;
  const benchBot = (stage.h * 0.86) | 0;
  const floorY = (stage.h * 0.74) | 0;
  const sc = max(0.72, min(1.12, min(stage.w / 620, stage.h / 400)));
  stage._drawBrassBackdrop(nowS, wallH, benchBot);
  const s = stage.act45.m25;
  if (s.speechT > 0) s.speechT = max(0, s.speechT - dt);
  const e = stage.ctx;

  const cx = stage.w * 0.40;
  const cy = floorY - 98 * sc;
  const tilt = s.malformed ? -0.26 : s.cheat422 ? 0.28 : 0;

  // Balance Pillar + Tilting Beam
  stage._box(cx - 10 * sc, cy, 20 * sc, 96 * sc, 4, P.brass, P.outline, 1.8);
  stage._box(cx - 46 * sc, floorY - 12 * sc, 92 * sc, 14 * sc, 5, '#4A3123', P.brass, 1.8);
  e.save();
  e.translate(cx, cy + 8 * sc);
  e.rotate(tilt);
  stage._line(-86 * sc, 0, 86 * sc, 0, P.brassHi, 5 * sc);
  stage._box(-112 * sc, 18 * sc, 62 * sc, 28 * sc, 6, P.ivory, P.outline, 1.6);
  stage._box(50 * sc, 18 * sc, 62 * sc, 28 * sc, 6, '#2A1F1B', P.brassHi, 1.6);
  e.fillStyle = '#241811';
  e.font = `800 ${max(9, round(9.5 * sc))}px monospace`;
  e.textAlign = 'center';
  e.textBaseline = 'middle';
  e.fillText('JSON', -81 * sc, 32 * sc);
  e.fillStyle = P.tungsten;
  e.fillText('SCHEMA', 81 * sc, 32 * sc);
  e.restore();

  // Right: Brass Receipt Stamper (200 / 400 / 422)
  const rx = stage.w * 0.76;
  const ry = floorY - 64 * sc;
  const isErr = s.status >= 400 || (!s.passed && s.errorCode === 'cheat_unblocked');
  stage._box(rx - 62 * sc, ry - 48 * sc, 124 * sc, 102 * sc, 10, isErr ? '#4B1F1C' : '#1E2D25', stage.activeToyId === 'receipt_stamp' ? P.tungsten : (isErr ? P.ruby : P.emerald), 2.2);
  e.fillStyle = isErr ? '#FFD2C9' : P.emerald;
  e.font = `800 ${max(18, round(22 * sc))}px monospace`;
  e.textAlign = 'center';
  e.textBaseline = 'middle';
  e.fillText(`${s.status}`, rx, ry - 12 * sc);
  e.fillStyle = P.ivory;
  e.font = `700 ${max(9.5, round(10 * sc))}px monospace`;
  e.fillText(s.errorCode, rx, ry + 22 * sc);

  const tagY = floorY + 18 * sc;
  stage._tag(cx, tagY, 'Assay Scales', stage.activeToyId === 'assay_scales', sc * 0.86);
  stage._tag(stage.w * 0.58, tagY, 'union #shared_nil', stage.activeToyId === 'error_union', sc * 0.86);
  stage._tag(rx, tagY, `Envelope ${s.status}`, stage.activeToyId === 'receipt_stamp' || s.passed, sc * 0.86);

  stage.hits.push(
    { id: 'assay_scales', x: cx - 108 * sc, y: cy - 12 * sc, w: 216 * sc, h: 112 * sc, fn: () => stage.onToyClick('assay_scales') },
    { id: 'error_union', x: stage.w * 0.48, y: tagY - 6, w: 120, h: 30, fn: () => stage.onToyClick('error_union') },
    { id: 'receipt_stamp', x: rx - 64 * sc, y: ry - 50 * sc, w: 128 * sc, h: 106 * sc, fn: () => stage.onToyClick('receipt_stamp') }
  );
  if (s.speech && s.speechT > 0) stage._bubble(stage.w * 0.5, cy - 22 * sc, s.speech, sc);
}

/* ==================== M26: HMAC TUMBLER & TOKEN BUCKET ==================== */

function drawM26(stage, nowS, dt) {
  const wallH = (stage.h * 0.48) | 0;
  const benchBot = (stage.h * 0.86) | 0;
  const floorY = (stage.h * 0.74) | 0;
  const sc = max(0.72, min(1.12, min(stage.w / 620, stage.h / 400)));
  stage._drawBrassBackdrop(nowS, wallH, benchBot);
  const s = stage.act45.m26;
  if (s.speechT > 0) s.speechT = max(0, s.speechT - dt);
  const e = stage.ctx;

  // Left: HMAC-SHA256 Constant-Time Tumbler & Timing Oscilloscope
  const hx = stage.w * 0.30;
  const hy = floorY - 74 * sc;
  stage._box(hx - 96 * sc, hy - 54 * sc, 192 * sc, 118 * sc, 10, P.walnut, stage.activeToyId === 'hmac_tumbler' ? P.tungsten : (s.constTime && s.hmacValid ? P.emerald : P.brass), 2.2);
  e.fillStyle = s.constTime && s.hmacValid ? P.emerald : P.ruby;
  e.font = `800 ${max(10.5, round(11 * sc))}px monospace`;
  e.textAlign = 'center';
  e.textBaseline = 'middle';
  e.fillText(s.constTime && s.hmacValid ? 'HMAC-SHA256 · CONST-TIME' : '401 / TIMING CHECK', hx, hy - 32 * sc, 176 * sc);

  // Constant-time oscilloscope flat bar vs jagged leak
  stage._box(hx - 82 * sc, hy - 14 * sc, 164 * sc, 54 * sc, 6, '#141B18', '#4A6B5C', 1.4);
  const scopePhase = stage.reducedMotion ? 0 : nowS * 8;
  e.beginPath();
  for (let x = 0; x <= 148; x += 4) {
    const px = hx - 74 * sc + x * sc;
    const py = hy + 13 * sc + (s.constTime ? 0 : sin(x * 0.4 + scopePhase) * 14 * sc);
    if (x === 0) e.moveTo(px, py);
    else e.lineTo(px, py);
  }
  e.strokeStyle = s.constTime ? P.emerald : P.ruby;
  e.lineWidth = 2.4;
  e.stroke();

  // Right: Dripping Brass Token Bucket
  const bx = stage.w * 0.74;
  const by = floorY - 74 * sc;
  const bucketW = 164 * sc;
  stage._box(bx - bucketW / 2, by - 54 * sc, bucketW, 118 * sc, 10, P.walnut, stage.activeToyId === 'token_bucket' ? P.tungsten : P.brass, 2.2);
  e.fillStyle = P.brassHi;
  e.font = `800 ${max(10, round(10.5 * sc))}px monospace`;
  e.fillText('TOKEN BUCKET (CAP 5)', bx, by - 34 * sc, bucketW - 14 * sc);
  const rem = (s.burst || s.rateLimited > 0) ? 0 : 5;
  for (let i = 0; i < 5; i++) {
    stage._circ(bx - 44 * sc + i * 22 * sc, by + 2 * sc, 8 * sc, i < rem ? P.tungsten : '#322620', P.outline, 1.4);
  }
  e.fillStyle = s.rateLimited > 0 ? '#FFD2C9' : P.emerald;
  e.font = `800 ${max(9.5, round(10 * sc))}px monospace`;
  e.fillText(s.rateLimited > 0 ? `429 Retry: ${s.retryAfter}s (${s.rateLimited}x)` : '200 OK', bx, by + 36 * sc, bucketW - 14 * sc);

  const tagY = floorY + 18 * sc;
  stage._tag(hx - 30 * sc, tagY, 'HMAC Tumbler', stage.activeToyId === 'hmac_tumbler', sc * 0.84);
  stage._tag(hx + 52 * sc, tagY, 'Const-Time', stage.activeToyId === 'timing_scope' || s.constTime, sc * 0.84);
  stage._tag(bx, tagY, 'Token Bucket', stage.activeToyId === 'token_bucket' || s.passed, sc * 0.84);

  stage.hits.push(
    { id: 'hmac_tumbler', x: hx - 96 * sc, y: hy - 54 * sc, w: 192 * sc, h: 40 * sc, fn: () => stage.onToyClick('hmac_tumbler') },
    { id: 'timing_scope', x: hx - 96 * sc, y: hy - 14 * sc, w: 192 * sc, h: 78 * sc, fn: () => stage.onToyClick('timing_scope') },
    { id: 'token_bucket', x: bx - bucketW / 2 - 2 * sc, y: by - 56 * sc, w: bucketW + 4 * sc, h: 122 * sc, fn: () => stage.onToyClick('token_bucket') }
  );
  if (s.speech && s.speechT > 0) stage._bubble(stage.w * 0.5, hy - 68 * sc, s.speech, sc);
}

/* ==================== M27: PRODUCTION OPS BRASS CONTROL ROOM ==================== */

function drawM27(stage, nowS, dt) {
  const wallH = (stage.h * 0.48) | 0;
  const benchBot = (stage.h * 0.86) | 0;
  const floorY = (stage.h * 0.74) | 0;
  const sc = max(0.72, min(1.12, min(stage.w / 620, stage.h / 400)));
  stage._drawBrassBackdrop(nowS, wallH, benchBot, { hideWallTubes: true });
  const s = stage.act45.m27;
  if (s.speechT > 0) s.speechT = max(0, s.speechT - dt);
  const e = stage.ctx;

  const bw = min(stage.w - 36, 476 * sc);
  const bh = 188 * sc;
  const bx = (stage.w - bw) / 2;
  const by = floorY - bh + 8 * sc;
  stage._box(bx, by, bw, bh, 11, P.walnut, stage.activeToyId === 'ops_console' ? P.tungsten : P.brass, 2.4);

  // Top: Ephemeral :port Nixie Readout
  stage._box(bx + 16, by + 14 * sc, bw - 32, 40 * sc, 7, '#181213', P.brassHi, 1.8);
  e.fillStyle = P.tungsten;
  e.font = `800 ${max(13, round(15 * sc))}px monospace`;
  e.textAlign = 'center';
  e.textBaseline = 'middle';
  e.fillText(`127.0.0.1:${s.port || '0 (ephemeral)'}`, bx + bw / 2, by + 34 * sc);

  // Bottom Left: /healthz & /readyz Traffic Lamps
  const lx = bx + 16;
  const ly = by + 68 * sc;
  const lw = bw * 0.45;
  stage._box(lx, ly, lw, 102 * sc, 8, '#1C1514', stage.activeToyId === 'readyz_lamp' ? P.tungsten : '#6E5238', 1.8);
  stage._circ(lx + 28 * sc, ly + 32 * sc, 10 * sc, s.healthOk ? P.emerald : P.ruby, P.outline, 1.4);
  stage._circ(lx + 28 * sc, ly + 72 * sc, 10 * sc, s.drained ? P.tungsten : (s.hazard502 ? P.ruby : P.emerald), P.outline, 1.4);
  e.fillStyle = P.ivory;
  e.font = `700 ${max(10, round(10.5 * sc))}px monospace`;
  e.textAlign = 'left';
  e.fillText('/healthz -> 200 OK', lx + 48 * sc, ly + 32 * sc);
  e.fillStyle = s.drained ? P.tungsten : (s.hazard502 ? '#FFD2C9' : P.emerald);
  e.fillText(s.drained ? '/readyz -> 503 DRAIN' : '/readyz -> 200', lx + 48 * sc, ly + 72 * sc);

  // Bottom Right: Prometheus /metrics Counter Dial
  const mx = bx + bw * 0.74;
  const my = by + 118 * sc;
  stage._box(bx + bw * 0.51, ly, bw * 0.45, 102 * sc, 8, '#1C1514', stage.activeToyId === 'metrics_dial' ? P.tungsten : '#6E5238', 1.8);
  e.beginPath();
  e.arc(mx, my + 8 * sc, 34 * sc, PI, 0);
  e.strokeStyle = s.metricsReqs > 0 ? P.emerald : P.ruby;
  e.lineWidth = 4;
  e.stroke();
  const mAng = -PI + min(1, s.metricsReqs / 6) * PI * 0.85 + 0.08;
  stage._line(mx, my + 8 * sc, mx + cos(mAng) * 26 * sc, my + 8 * sc + sin(mAng) * 26 * sc, P.tungsten, 2.8);
  e.fillStyle = P.ivory;
  e.font = `800 ${max(10, round(10.5 * sc))}px monospace`;
  e.textAlign = 'center';
  e.fillText(`/metrics: ${s.metricsReqs} reqs`, mx, ly + 86 * sc);

  if (s.passed) {
    const rw = min(stage.w - 40, 336);
    stage._box(stage.w / 2 - rw / 2, 52, rw, 28, 7, P.brass, P.brassHi, 2);
    e.fillStyle = '#1B120C';
    e.font = '800 11.5px Georgia, serif';
    e.fillText('ACT V COMPLETE · ODIN PRODUCTION API MASTER', stage.w / 2, 66.5);
  }

  const tagY = floorY + 18 * sc;
  stage._tag(stage.w * 0.22, tagY, ':0 Control Room', stage.activeToyId === 'ops_console', sc * 0.86);
  stage._tag(stage.w * 0.52, tagY, '/healthz & /readyz', stage.activeToyId === 'readyz_lamp' || s.passed, sc * 0.86);
  stage._tag(stage.w * 0.82, tagY, 'Prometheus /metrics', stage.activeToyId === 'metrics_dial', sc * 0.86);

  stage.hits.push(
    { id: 'ops_console', x: bx + 16, y: by + 14 * sc, w: bw - 32, h: 44 * sc, fn: () => stage.onToyClick('ops_console') },
    { id: 'readyz_lamp', x: lx, y: ly, w: lw, h: 102 * sc, fn: () => stage.onToyClick('readyz_lamp') },
    { id: 'metrics_dial', x: bx + bw * 0.51, y: ly, w: bw * 0.45, h: 102 * sc, fn: () => stage.onToyClick('metrics_dial') }
  );
  if (s.speech && s.speechT > 0) stage._bubble(stage.w * 0.5, by - 12, s.speech, sc);
}
