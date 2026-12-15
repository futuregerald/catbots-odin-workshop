// Procedural Brass Workshop Web Audio Foley (zero external audio files)
export class BrassAudio {
  constructor() {
    this.ctx = null;
    this.muted = false;
  }

  setMuted(flag) {
    this.muted = !!flag;
  }

  _ensure() {
    if (this.muted) return null;
    if (!this.ctx) {
      const AC = window.AudioContext || window.webkitAudioContext;
      if (!AC) return null;
      this.ctx = new AC();
    }
    if (this.ctx.state === 'suspended') {
      this.ctx.resume().catch(() => {});
    }
    return this.ctx;
  }

  _noiseBuffer(ctx, durationSec) {
    const len = Math.max(1, Math.floor(ctx.sampleRate * durationSec));
    const buf = ctx.createBuffer(1, len, ctx.sampleRate);
    const data = buf.getChannelData(0);
    for (let i = 0; i < len; i++) {
      data[i] = Math.random() * 2 - 1;
    }
    return buf;
  }

  click() {
    const ctx = this._ensure();
    if (!ctx) return;
    const t = ctx.currentTime;
    const osc = ctx.createOscillator();
    const gain = ctx.createGain();
    osc.type = 'triangle';
    osc.frequency.setValueAtTime(640, t);
    osc.frequency.exponentialRampToValueAtTime(220, t + 0.045);
    gain.gain.setValueAtTime(0.08, t);
    gain.gain.exponentialRampToValueAtTime(0.0001, t + 0.045);
    osc.connect(gain).connect(ctx.destination);
    osc.start(t);
    osc.stop(t + 0.05);
  }

  lever() {
    const ctx = this._ensure();
    if (!ctx) return;
    const t = ctx.currentTime;
    const osc = ctx.createOscillator();
    const gain = ctx.createGain();
    osc.type = 'sawtooth';
    osc.frequency.setValueAtTime(165, t);
    osc.frequency.exponentialRampToValueAtTime(72, t + 0.09);
    const filter = ctx.createBiquadFilter();
    filter.type = 'lowpass';
    filter.frequency.setValueAtTime(780, t);
    gain.gain.setValueAtTime(0.11, t);
    gain.gain.exponentialRampToValueAtTime(0.0001, t + 0.1);
    osc.connect(filter).connect(gain).connect(ctx.destination);
    osc.start(t);
    osc.stop(t + 0.11);

    const clack = ctx.createOscillator();
    const cg = ctx.createGain();
    clack.type = 'square';
    clack.frequency.setValueAtTime(920, t + 0.045);
    clack.frequency.exponentialRampToValueAtTime(340, t + 0.09);
    cg.gain.setValueAtTime(0.05, t + 0.045);
    cg.gain.exponentialRampToValueAtTime(0.0001, t + 0.095);
    clack.connect(cg).connect(ctx.destination);
    clack.start(t + 0.045);
    clack.stop(t + 0.1);
  }

  chirp() {
    const ctx = this._ensure();
    if (!ctx) return;
    const t = ctx.currentTime;
    [523.25, 659.25, 783.99, 1046.5].forEach((freq, i) => {
      const osc = ctx.createOscillator();
      const gain = ctx.createGain();
      osc.type = 'triangle';
      const st = t + i * 0.065;
      osc.frequency.setValueAtTime(freq * 0.94, st);
      osc.frequency.exponentialRampToValueAtTime(freq, st + 0.05);
      gain.gain.setValueAtTime(0.0001, st);
      gain.gain.linearRampToValueAtTime(0.085, st + 0.015);
      gain.gain.exponentialRampToValueAtTime(0.0001, st + 0.18);
      osc.connect(gain).connect(ctx.destination);
      osc.start(st);
      osc.stop(st + 0.19);
    });
  }

  coin() {
    const ctx = this._ensure();
    if (!ctx) return;
    const t = ctx.currentTime;
    [987.77, 1318.51].forEach((freq, i) => {
      const osc = ctx.createOscillator();
      const gain = ctx.createGain();
      osc.type = 'sine';
      const st = t + i * 0.055;
      osc.frequency.setValueAtTime(freq, st);
      gain.gain.setValueAtTime(0.08, st);
      gain.gain.exponentialRampToValueAtTime(0.0001, st + 0.16);
      osc.connect(gain).connect(ctx.destination);
      osc.start(st);
      osc.stop(st + 0.17);
    });
  }

  jump() {
    const ctx = this._ensure();
    if (!ctx) return;
    const t = ctx.currentTime;
    const osc = ctx.createOscillator();
    const gain = ctx.createGain();
    osc.type = 'triangle';
    osc.frequency.setValueAtTime(240, t);
    osc.frequency.exponentialRampToValueAtTime(560, t + 0.13);
    gain.gain.setValueAtTime(0.08, t);
    gain.gain.exponentialRampToValueAtTime(0.0001, t + 0.14);
    osc.connect(gain).connect(ctx.destination);
    osc.start(t);
    osc.stop(t + 0.15);
  }

  clang() {
    const ctx = this._ensure();
    if (!ctx) return;
    const t = ctx.currentTime;
    const ratios = [1, 1.47, 2.09, 2.86, 3.74];
    ratios.forEach((r, idx) => {
      const osc = ctx.createOscillator();
      const gain = ctx.createGain();
      osc.type = idx % 2 === 0 ? 'triangle' : 'square';
      osc.frequency.setValueAtTime(410 * r, t);
      osc.frequency.exponentialRampToValueAtTime(392 * r, t + 0.55);
      const amp = 0.09 / (idx + 1);
      gain.gain.setValueAtTime(amp, t);
      gain.gain.exponentialRampToValueAtTime(0.0001, t + 0.45 + idx * 0.04);
      osc.connect(gain).connect(ctx.destination);
      osc.start(t);
      osc.stop(t + 0.65);
    });
  }

  thud() {
    const ctx = this._ensure();
    if (!ctx) return;
    const t = ctx.currentTime;
    const osc = ctx.createOscillator();
    const gain = ctx.createGain();
    osc.type = 'sine';
    osc.frequency.setValueAtTime(128, t);
    osc.frequency.exponentialRampToValueAtTime(34, t + 0.24);
    gain.gain.setValueAtTime(0.22, t);
    gain.gain.exponentialRampToValueAtTime(0.0001, t + 0.26);
    osc.connect(gain).connect(ctx.destination);
    osc.start(t);
    osc.stop(t + 0.28);
  }

  steam() {
    const ctx = this._ensure();
    if (!ctx) return;
    const t = ctx.currentTime;
    const src = ctx.createBufferSource();
    src.buffer = this._noiseBuffer(ctx, 0.55);
    const bp = ctx.createBiquadFilter();
    bp.type = 'bandpass';
    bp.frequency.setValueAtTime(2200, t);
    bp.Q.setValueAtTime(1.6, t);
    const gain = ctx.createGain();
    gain.gain.setValueAtTime(0.001, t);
    gain.gain.linearRampToValueAtTime(0.11, t + 0.06);
    gain.gain.exponentialRampToValueAtTime(0.0001, t + 0.52);
    src.connect(bp).connect(gain).connect(ctx.destination);
    src.start(t);
    src.stop(t + 0.55);
  }

  whir() {
    const ctx = this._ensure();
    if (!ctx) return;
    const t = ctx.currentTime;
    const osc = ctx.createOscillator();
    const gain = ctx.createGain();
    osc.type = 'sawtooth';
    osc.frequency.setValueAtTime(180, t);
    osc.frequency.linearRampToValueAtTime(310, t + 0.2);
    osc.frequency.linearRampToValueAtTime(140, t + 0.36);
    const lp = ctx.createBiquadFilter();
    lp.type = 'lowpass';
    lp.frequency.setValueAtTime(900, t);
    gain.gain.setValueAtTime(0.055, t);
    gain.gain.exponentialRampToValueAtTime(0.0001, t + 0.38);
    osc.connect(lp).connect(gain).connect(ctx.destination);
    osc.start(t);
    osc.stop(t + 0.4);
  }

  buzz() {
    const ctx = this._ensure();
    if (!ctx) return;
    const t = ctx.currentTime;
    const osc = ctx.createOscillator();
    const gain = ctx.createGain();
    osc.type = 'sawtooth';
    osc.frequency.setValueAtTime(150, t);
    osc.frequency.setValueAtTime(118, t + 0.09);
    const lp = ctx.createBiquadFilter();
    lp.type = 'lowpass';
    lp.frequency.setValueAtTime(640, t);
    gain.gain.setValueAtTime(0.08, t);
    gain.gain.exponentialRampToValueAtTime(0.0001, t + 0.24);
    osc.connect(lp).connect(gain).connect(ctx.destination);
    osc.start(t);
    osc.stop(t + 0.25);
  }

  frost() {
    const ctx = this._ensure();
    if (!ctx) return;
    const t = ctx.currentTime;
    [1760, 2349, 2793].forEach((freq, i) => {
      const osc = ctx.createOscillator();
      const gain = ctx.createGain();
      osc.type = 'sine';
      const st = t + i * 0.045;
      osc.frequency.setValueAtTime(freq, st);
      gain.gain.setValueAtTime(0.05, st);
      gain.gain.exponentialRampToValueAtTime(0.0001, st + 0.22);
      osc.connect(gain).connect(ctx.destination);
      osc.start(st);
      osc.stop(st + 0.23);
    });
  }

  playForReaction(anim, passed) {
    switch (anim) {
      case 'lamp_bonk':
      case 'megaphone_blast':
      case 'sniper_globe':
      case 'nuke_bench':
      case 'csrf_blocked':
      case 'cheat_score_422':
        this.clang();
        break;
      case 'lead_brick':
      case 'desk_squash':
      case 'path_blocked':
      case 'tube_stall':
      case 'pool_zero_stall':
      case 'payload_overflow':
      case 'metrics_flatline':
        this.thud();
        break;
      case 'steam_overdrive':
      case 'ludicrous_speed':
      case 'pool_overdrive':
      case 'queue_backpressure':
      case 'rate_limit_burst':
        this.steam();
        break;
      case 'photocopy_trap':
      case 'ghost_coins':
      case 'turbo_path':
      case 'hyper_anim':
      case 'tiny_buffer_burst':
        this.whir();
        break;
      case 'cubby_frost':
      case 'deadlock_freeze':
        this.frost();
        break;
      case 'cubby_overflow':
      case 'coin_pass':
      case 'coin_shower':
      case 'supercharged_cat':
      case 'infinite_gold_glitch':
        this.coin();
        break;
      case 'leak_tubes':
      case 'bad_free_spark':
      case 'aba_hijack':
      case 'spark_pop':
      case 'aba_missile_hijack':
      case 'leak_alarm':
      case 'oom_crash':
      case 'data_race_corrupt':
      case 'forgotten_join':
      case 'cas_starvation_storm':
      case 'hard_kill_leak':
      case 'smuggling_alert':
      case 'arena_leak_flood':
      case 'malformed_json_jam':
      case 'timing_leak_warn':
      case 'drain_502_hazard':
        this.buzz();
        break;
      default:
        if (passed) this.chirp();
        else this.click();
    }
  }
}
