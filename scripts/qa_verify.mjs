import { spawn, execFileSync } from 'node:child_process';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import fs from 'node:fs';
import path from 'node:path';

const require = createRequire(import.meta.url);
const { chromium } = require(process.env.PLAYWRIGHT_PATH || 'playwright');

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..');

function resolveOdinBin() {
  if (process.env.ODIN_BIN) return process.env.ODIN_BIN;
  try {
    const found = execFileSync('which', ['odin'], { encoding: 'utf8' }).trim();
    if (found) return found;
  } catch {}
  return '/opt/homebrew/bin/odin';
}

const ODIN_BIN = resolveOdinBin();
const PORT = 18687;
const BASE_URL = `http://127.0.0.1:${PORT}`;
const OUT_DIR = '/tmp/odin-lab-qa';
const SERVER_BIN = '/tmp/odin-lab-qa-server';

fs.mkdirSync(OUT_DIR, { recursive: true });

function assert(cond, msg) {
  if (!cond) throw new Error(`QA ASSERT FAILED: ${msg}`);
}

function assertM2BoundsClean(bounds, label) {
  assert(bounds && bounds.stageW > 0, `${label}: missing m2Bounds (${JSON.stringify(bounds)})`);
  assert(Array.isArray(bounds.cubbies) && bounds.cubbies.length === 4, `${label}: expected 4 cubbies, got ${JSON.stringify(bounds.cubbies)}`);
  for (const c of bounds.cubbies) {
    assert(
      c.x >= 0 && c.w > 0 && c.x + c.w <= bounds.stageW,
      `${label}: cubby ${c.label} clipped (x=${c.x}, w=${c.w}, stageW=${bounds.stageW})`
    );
  }
  assert(
    bounds.shelf.x >= 0 && bounds.shelf.w > 0 && bounds.shelf.x + bounds.shelf.w <= bounds.stageW,
    `${label}: shelf out of bounds (${JSON.stringify(bounds.shelf)}, stageW=${bounds.stageW})`
  );
  assert(
    bounds.gauge.x >= 0 && bounds.gauge.w > 0 && bounds.gauge.x + bounds.gauge.w <= bounds.stageW,
    `${label}: gauge out of bounds (${JSON.stringify(bounds.gauge)}, stageW=${bounds.stageW})`
  );
  assert(
    bounds.catbot.x >= 0 && bounds.catbot.w > 0 && bounds.catbot.x + bounds.catbot.w <= bounds.stageW,
    `${label}: catbot out of bounds (${JSON.stringify(bounds.catbot)}, stageW=${bounds.stageW})`
  );
  assert(
    bounds.shelf.x + bounds.shelf.w <= bounds.gauge.x,
    `${label}: shelf overlaps gauge (shelfRight=${bounds.shelf.x + bounds.shelf.w}, gaugeX=${bounds.gauge.x})`
  );
  assert(
    bounds.gauge.x + bounds.gauge.w <= bounds.catbot.x,
    `${label}: gauge overlaps catbot (gaugeRight=${bounds.gauge.x + bounds.gauge.w}, catbotX=${bounds.catbot.x})`
  );
  assert(
    bounds.catbot.x + bounds.catbot.w <= bounds.stageW,
    `${label}: catbot clips right edge (catbotRight=${bounds.catbot.x + bounds.catbot.w}, stageW=${bounds.stageW})`
  );
}

function runSync(cmd, args, cwd) {
  return new Promise((resolve, reject) => {
    const p = spawn(cmd, args, { cwd, stdio: ['ignore', 'pipe', 'pipe'] });
    let out = '';
    let err = '';
    p.stdout.on('data', (d) => (out += d));
    p.stderr.on('data', (d) => (err += d));
    p.on('close', (code) => {
      if (code === 0) resolve({ out, err });
      else reject(new Error(`${cmd} ${args.join(' ')} exited ${code}\n${out}\n${err}`));
    });
  });
}

async function waitForHealth(timeoutMs = 10000) {
  const start = Date.now();
  while (Date.now() - start < timeoutMs) {
    try {
      const res = await fetch(`${BASE_URL}/api/health`);
      if (res.ok) return await res.json();
    } catch {}
    await new Promise((r) => setTimeout(r, 120));
  }
  throw new Error('Server failed to become healthy within timeout');
}

async function waitForRunDone(page, timeoutMs = 15000) {
  await page.waitForFunction(() => {
    const btn = document.getElementById('btn-run');
    const txt = document.getElementById('status-txt')?.textContent || '';
    return btn && !btn.disabled && !txt.includes('Compiling') && !txt.includes('Checking');
  }, { timeout: timeoutMs });
  await page.waitForTimeout(260);
}

async function main() {
  console.log('1. Building Odin server binary...');
  await runSync(ODIN_BIN, ['build', 'server', `-out:${SERVER_BIN}`, '-strict-style', '-vet'], ROOT);

  console.log(`2. Starting Odin server on 127.0.0.1:${PORT}...`);
  const server = spawn(SERVER_BIN, ['--port', String(PORT), '--odin', ODIN_BIN, '--root', ROOT], {
    cwd: ROOT,
    stdio: ['ignore', 'pipe', 'pipe'],
  });
  let serverLog = '';
  server.stdout.on('data', (d) => (serverLog += d));
  server.stderr.on('data', (d) => (serverLog += d));

  let browser;
  try {
    const health = await waitForHealth();
    console.log('   Health OK:', JSON.stringify(health));

    browser = await chromium.launch({ headless: true });
    const context = await browser.newContext({ viewport: { width: 1280, height: 800 }, deviceScaleFactor: 2 });
    const page = await context.newPage();

    const consoleErrors = [];
    const pageErrors = [];
    const failedReqs = [];

    page.on('console', (msg) => {
      if (msg.type() === 'error') consoleErrors.push(msg.text());
    });
    page.on('pageerror', (err) => pageErrors.push(String(err)));
    page.on('response', (res) => {
      if (res.status() >= 400) failedReqs.push(`${res.status()} ${res.url()}`);
    });

    // Install CLS PerformanceObserver BEFORE navigation (with source node diagnostics)
    await page.addInitScript(() => {
      window.__QA_SHIFTS__ = [];
      try {
        const obs = new PerformanceObserver((list) => {
          for (const entry of list.getEntries()) {
            const srcs = (entry.sources || []).map((s) => s.node ? `${s.node.tagName}#${s.node.id}.${s.node.className}` : 'unknown');
            window.__QA_SHIFTS__.push({ value: entry.value, hadRecentInput: entry.hadRecentInput, srcs });
          }
        });
        obs.observe({ type: 'layout-shift', buffered: true });
      } catch {}
    });

    await page.goto(BASE_URL, { waitUntil: 'networkidle' });
    await page.waitForFunction(() => document.querySelectorAll('#code-lines .cline').length >= 4);
    await page.waitForTimeout(350);

    // Geometry, __GA__, a11y target size, emoji & fingernail checks at 1280x800
    const initialMetrics = await page.evaluate(() => {
      const slot = document.getElementById('code-slot').getBoundingClientRect();
      const pane = document.querySelector('.code-pane').getBoundingClientRect();
      const shell = document.getElementById('shell').getBoundingClientRect();
      const ga = window.__GA__ ? { version: window.__GA__.version, phase: window.__GA__.phase() } : null;

      // Check emoji characters in visible DOM text
      const emojiRe = /[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}]/u;
      const bodyText = document.body.innerText || '';
      const hasEmoji = emojiRe.test(bodyText);

      // Check interactive button touch targets >= 36px
      const smallButtons = [];
      document.querySelectorAll('button').forEach((b) => {
        const r = b.getBoundingClientRect();
        const st = getComputedStyle(b);
        if (r.width > 0 && r.height > 0 && st.visibility !== 'hidden' && r.height < 35.5) {
          smallButtons.push(`${b.id || b.textContent.trim()}(${r.height.toFixed(1)}px)`);
        }
      });

      // Check no fingernail thick left-accent borders on rounded containers
      const fingernails = [];
      document.querySelectorAll('section, aside, div, button').forEach((el) => {
        const st = getComputedStyle(el);
        const rad = parseFloat(st.borderTopLeftRadius) || 0;
        const bl = parseFloat(st.borderLeftWidth) || 0;
        const bt = parseFloat(st.borderTopWidth) || 0;
        if (rad >= 4 && bl >= 3 && bl > bt * 1.5) {
          fingernails.push(`${el.className}(bl=${bl},bt=${bt})`);
        }
      });

      const hOverflow = document.documentElement.scrollWidth > window.innerWidth;
      const m1TypesHidden = document.getElementById('btn-types')?.classList.contains('hidden-slot') ?? false;
      return {
        slotHeight: slot.height,
        leftPct: (pane.width / shell.width) * 100,
        ga,
        hasEmoji,
        smallButtons,
        fingernails,
        hOverflow,
        m1TypesHidden,
      };
    });
    console.log('   Initial 1280x800 metrics:', JSON.stringify(initialMetrics));
    assert(initialMetrics.slotHeight >= 520, `code-slot height ${initialMetrics.slotHeight} < 520`);
    assert(initialMetrics.leftPct >= 43 && initialMetrics.leftPct <= 49, `default leftPct ${initialMetrics.leftPct}`);
    assert(initialMetrics.ga && initialMetrics.ga.version === 1 && initialMetrics.ga.phase === 'm1-wake', 'window.__GA__ mismatch');
    assert(!initialMetrics.hasEmoji, 'Found emoji character in rendered DOM');
    assert(initialMetrics.smallButtons.length === 0, `Small buttons (<36px): ${initialMetrics.smallButtons.join(', ')}`);
    assert(initialMetrics.fingernails.length === 0, `Fingernail borders found: ${initialMetrics.fingernails.join(', ')}`);
    assert(!initialMetrics.hOverflow, 'Horizontal overflow detected at 1280x800');
    assert(initialMetrics.m1TypesHidden, 'Expected #btn-types to stay hidden (.hidden-slot) on M1');

    // Shot 01: M1 Initial 1280x800
    await page.screenshot({ path: path.join(OUT_DIR, '01-m1-initial-1280.png') });

    // Test Discover click on line 3 -> bounces windup_key & updates Kenji
    await page.click('#code-lines .cline:nth-child(5)');
    await page.waitForTimeout(160);
    const kenjiDiscover = await page.textContent('#kenji-text');
    assert(kenjiDiscover.includes('main'), `Expected Kenji line explanation, got: ${kenjiDiscover}`);

    // Test Go `func` bug -> real Odin compiler error + overlay tray (and code-slot MUST stay >=520px!)
    await page.locator('#try-row .try-btn', { hasText: 'Try Go func Bug' }).click();
    await waitForRunDone(page);
    const errCheck = await page.evaluate(() => ({
      overlayOpen: document.getElementById('output-overlay').classList.contains('open'),
      diagCount: document.querySelectorAll('#output-body .diag-item').length,
      slotHeight: document.getElementById('code-slot').getBoundingClientRect().height,
      gutterErrs: document.querySelectorAll('#editor-gutter .gerr').length,
    }));
    console.log('   M1 Go func error check:', JSON.stringify(errCheck));
    assert(errCheck.overlayOpen && errCheck.diagCount >= 1, 'Expected real Odin compiler error overlay');
    assert(errCheck.slotHeight >= 520, `code-slot shrank to ${errCheck.slotHeight} when output overlay opened!`);
    assert(errCheck.gutterErrs >= 1, 'Expected crimson gutter error marker');

    // Fix Go `func` bug into custom Odin greeting & run
    await page.fill(
      '#code-editor',
      'package main\n\nimport "core:fmt"\n\nmain :: proc() {\n\tfmt.println("Meow from Brass Workshop!")\n}\n'
    );
    await page.click('#btn-close-output');
    await page.click('#btn-run');
    await waitForRunDone(page);
    const m1PassStatus = await page.textContent('#status-txt');
    console.log('   M1 custom wake status:', m1PassStatus);
    assert(m1PassStatus.includes('Passed'), `Expected M1 pass, got: ${m1PassStatus}`);
    await page.waitForTimeout(300);
    await page.screenshot({ path: path.join(OUT_DIR, '02-m1-awake-custom.png') });

    // M4: Photocopy Trap -> Brass Wire -> Supercharged 99 HP
    await page.keyboard.press('m');
    await page.waitForTimeout(260);
    await page.locator('#mission-map-body .mission-item', { hasText: 'Photocopy vs. Brass Wire' }).click();
    await page.waitForTimeout(260);
    assert((await page.evaluate(() => window.__GA__.phase())) === 'm4-wire', '__GA__.phase not updated to m4-wire');

    await page.click('#btn-run');
    await waitForRunDone(page);
    await page.waitForTimeout(1150); // Capture photocopier paper + stamp mid-comedy!
    await page.screenshot({ path: path.join(OUT_DIR, '03-m4-photocopy.png') });

    // Edit M4 to real Brass Wire heal(&cat)
    await page.click('#tab-edit');
    await page.fill(
      '#code-editor',
      'package main\n\nheal :: proc(c: ^Cat) {\n\tc.hp = c.max_hp\n}\n\nmain :: proc() {\n\theal(&cat)\n}\n'
    );
    await page.click('#btn-run');
    await waitForRunDone(page);
    await page.waitForTimeout(850); // Let coiled wire & 3/3 hearts shine!
    const m4WireStatus = await page.textContent('#status-txt');
    console.log('   M4 Brass Wire status:', m4WireStatus);
    assert(m4WireStatus.includes('Passed'), `Expected M4 wire pass, got: ${m4WireStatus}`);
    await page.screenshot({ path: path.join(OUT_DIR, '04-m4-brass-wire.png') });

    // Test M4 Supercharged hp = 99 quirk!
    await page.locator('#try-row .try-btn', { hasText: 'Supercharged' }).click();
    await waitForRunDone(page);
    const superQuirkText = await page.textContent('#quirk-counter');
    console.log('   After M4 supercharged:', superQuirkText);
    assert(!superQuirkText.endsWith(' 0'), 'Expected quirk counter > 0 after photocopy + supercharged');

    // M8: JUMP_VEL :: -1500 real lamp_bonk!
    await page.click('#btn-mission-map');
    await page.waitForTimeout(260);
    await page.locator('#mission-map-body .mission-item', { hasText: 'Jump Arcs & The Desk Lamp' }).click();
    await page.waitForTimeout(260);
    await page.locator('#try-row .try-btn', { hasText: '-1500' }).click();
    await waitForRunDone(page);
    await page.waitForTimeout(180); // Catch lamp swinging + sparks!
    const m8Status = await page.textContent('#status-txt');
    console.log('   M8 Lamp Bonk status:', m8Status);
    assert(m8Status.toLowerCase().includes('lamp'), `Expected Lamp Bonk reaction, got: ${m8Status}`);
    await page.screenshot({ path: path.join(OUT_DIR, '05-m8-lamp-bonk.png') });

    // M11: Vacuum-Tube Dual Tracking_Allocator Leak Display
    await page.click('#btn-mission-map');
    await page.waitForTimeout(260);
    await page.locator('#mission-map-body .mission-item', { hasText: 'Arenas & The Implicit Context' }).click();
    await page.waitForTimeout(260);
    await page.click('#btn-run');
    await waitForRunDone(page);
    await page.waitForTimeout(220);
    const m11Kenji = await page.textContent('#kenji-text');
    console.log('   M11 Leak readout:', m11Kenji);
    assert(m11Kenji.includes('192') && m11Kenji.includes('128'), `Expected exact 192 B + 128 B leaks, got: ${m11Kenji}`);
    await page.screenshot({ path: path.join(OUT_DIR, '06-m11-vacuum-tubes.png') });

    // Test continuous >600ms splitter drag for CLS === 0
    const splitterBox = await page.locator('#splitter').boundingBox();
    await page.mouse.move(splitterBox.x + splitterBox.width / 2, splitterBox.y + 120);
    await page.mouse.down();
    await page.waitForTimeout(600); // Ensure >500ms past pointerdown (hadRecentInput = false!)
    await page.mouse.move(splitterBox.x + 80, splitterBox.y + 120, { steps: 10 });
    await page.waitForTimeout(120);
    await page.mouse.up();

    // Test Expand Code toggle + 1440x900 viewport + persistence across reload
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.waitForTimeout(600);
    await page.click('#btn-expand');
    await page.waitForTimeout(200);
    const expandedPct = await page.evaluate(() => {
      const pane = document.querySelector('.code-pane').getBoundingClientRect();
      const shell = document.getElementById('shell').getBoundingClientRect();
      return (pane.width / shell.width) * 100;
    });
    console.log('   Expanded code width % at 1440x900:', expandedPct.toFixed(1));
    assert(expandedPct >= 54 && expandedPct <= 60, `Expected expanded split ~58%, got ${expandedPct}`);
    await page.click('#tab-edit');
    await page.waitForTimeout(200);
    await page.screenshot({ path: path.join(OUT_DIR, '07-expand-code-1440.png') });

    // Check CLS BEFORE reload (initial load + M1/M4/M8/M11 + 600ms splitter drag + 1440x900 resize + Expand Code!)
    const preReloadCls = await page.evaluate(() => {
      const shifts = window.__QA_SHIFTS__ || [];
      const unexpected = shifts.filter((s) => !s.hadRecentInput && s.value > 0);
      return { total: unexpected.reduce((sum, s) => sum + s.value, 0), unexpected, allCount: shifts.length };
    });
    console.log('   CLS report (pre-reload + drag + resize):', JSON.stringify(preReloadCls));
    assert(preReloadCls.total === 0, `Pre-reload CLS non-zero: ${JSON.stringify(preReloadCls)}`);

    // Reload and verify localStorage persistence
    await page.reload({ waitUntil: 'networkidle' });
    await page.waitForFunction(() => document.querySelectorAll('#code-lines .cline').length >= 4);
    await page.waitForTimeout(260);
    const restoredPhase = await page.evaluate(() => window.__GA__.phase());
    assert(restoredPhase === 'm11-arena', `Expected reload to restore m11-arena, got ${restoredPhase}`);

    // Shot 08: Mission Map Drawer (M)
    await page.keyboard.press('m');
    await page.waitForTimeout(300);
    await page.screenshot({ path: path.join(OUT_DIR, '08-mission-map-drawer.png') });

    // Shot 09: Server Odin Code Drawer (S) -> inspect runner.odin
    await page.keyboard.press('Escape');
    await page.waitForTimeout(200);
    await page.keyboard.press('s');
    await page.waitForTimeout(300);
    await page.locator('#server-source-tabs .source-tab', { hasText: 'runner.odin' }).click();
    await page.waitForFunction(() => (document.getElementById('server-source-code')?.textContent || '').includes('run_command_with_timeout'));
    await page.waitForTimeout(250);
    await page.screenshot({ path: path.join(OUT_DIR, '09-server-odin-drawer.png') });

    // Close drawer, restore 1280x800 default split, and test M2 Guided Walkthrough + Term Explainer + Field Manual (G)
    await page.keyboard.press('Escape');
    await page.waitForTimeout(200);
    await page.setViewportSize({ width: 1280, height: 800 });
    await page.waitForTimeout(250);
    await page.click('#btn-expand'); // Compact back to default 46% split
    await page.waitForTimeout(250);

    await page.keyboard.press('m');
    await page.waitForTimeout(260);
    await page.locator('#mission-map-body .mission-item', { hasText: 'Wooden RAM Cubbies' }).click();
    await page.waitForTimeout(260);
    assert((await page.evaluate(() => window.__GA__.phase())) === 'm2-cubbies', 'Expected m2-cubbies phase');

    const m2Guided = await page.evaluate(() => ({
      stepPos: document.getElementById('step-pos')?.textContent?.trim(),
      objectiveBadge: document.getElementById('objective-badge-lbl')?.textContent?.trim(),
      objectiveText: document.getElementById('objective-text')?.textContent?.trim() || '',
      stageHint: document.getElementById('stage-hint')?.textContent?.trim() || '',
      kenjiText: document.getElementById('kenji-text')?.textContent || '',
      inlineTerms: document.querySelectorAll('#kenji-text .term-inline').length,
      termPills: Array.from(document.querySelectorAll('#terms-pills .term-pill')).map((b) => b.textContent.trim()),
      slotHeight: document.getElementById('code-slot').getBoundingClientRect().height,
      hOverflow: document.documentElement.scrollWidth > window.innerWidth,
    }));
    console.log('   M2 guided walkthrough:', JSON.stringify(m2Guided));
    assert(m2Guided.stepPos === 'Line 1/10', `Expected Line 1/10 on M2 load, got: ${m2Guided.stepPos}`);
    assert(m2Guided.objectiveBadge === 'GOAL', `Expected visible GOAL badge, got: ${m2Guided.objectiveBadge}`);
    assert(
      m2Guided.objectiveText.includes('88/100') &&
        m2Guided.objectiveText.includes('1 Discover') &&
        m2Guided.objectiveText.includes('Edit & Run'),
      `Expected actionable Discover-first M2 objective bar, got: ${m2Guided.objectiveText}`
    );
    assert(m2Guided.stageHint.includes('88/100'), `Expected actionable M2 stage hint, got: ${m2Guided.stageHint}`);
    assert(m2Guided.slotHeight >= 520, `M2 code-slot height ${m2Guided.slotHeight} < 520`);
    assert(
      m2Guided.termPills.includes('f32') && m2Guided.termPills.includes('proc') && m2Guided.termPills.includes(':='),
      `Missing f32/proc/:= pills: ${m2Guided.termPills.join(', ')}`
    );
    assert(!m2Guided.hOverflow, 'Horizontal overflow on M2 at 1280x800');

    // Stepper check: Next -> Line 2/10 (BASE_BOOST :: f32(25.0)) -> Line 3/10 (proc), line 7 (named return var), Goal, then back to Line 1/10
    await page.click('#btn-step-next');
    await page.waitForTimeout(140);
    const step2Pos = await page.textContent('#step-pos');
    const step2Inline = await page.locator('#kenji-text .term-inline').count();
    assert(step2Pos.trim() === 'Line 2/10' && step2Inline >= 2, `Expected Line 2/10 with inline terms, got ${step2Pos} (${step2Inline})`);

    await page.click('#btn-step-next');
    await page.waitForTimeout(140);
    const step3Pos = await page.textContent('#step-pos');
    const step3Text = await page.textContent('#kenji-text');
    assert(step3Pos.trim() === 'Line 3/10' && step3Text.includes('proc'), `Expected Line 3/10 proc walkthrough, got ${step3Pos}: ${step3Text}`);

    // Click line 7 directly (named return variable fuel = 8 + empty_cubby)
    await page.click('#code-lines .cline:nth-child(7)');
    await page.waitForTimeout(140);
    const line7Text = await page.textContent('#kenji-text');
    assert(line7Text.includes('named return'), `Expected line 7 named return explanation, got: ${line7Text}`);

    // Click last annotated line (line 12 -> Line 10/10) -> verify Next button flips to "Edit Code →" and jumps to 2 Edit & Run!
    await page.click('#code-lines .cline:nth-child(12)');
    await page.waitForTimeout(140);
    const handoffLabel = (await page.textContent('#btn-step-next')).trim();
    assert(handoffLabel === 'Edit Code →', `Expected Edit Code → handoff button on last line, got: ${handoffLabel}`);
    await page.click('#btn-step-next');
    await page.waitForTimeout(160);
    const switchedToEdit = await page.evaluate(() => document.getElementById('code-slot').classList.contains('editing'));
    assert(switchedToEdit, 'Clicking Edit Code → did not switch to 2 Edit & Run');

    // Switch back to Discover, test Goal toggle and return to Line 1/10 for clean Shot 10!
    await page.click('#tab-discover');
    await page.waitForTimeout(140);
    await page.click('#btn-step-goal');
    await page.waitForTimeout(140);
    assert((await page.textContent('#step-pos')).trim() === 'Goal', 'Expected Goal view');
    await page.click('#btn-step-next');
    await page.waitForTimeout(160);
    assert((await page.textContent('#step-pos')).trim() === 'Line 1/10', 'Expected return to Line 1/10');

    // Shot 10: M2 Guided Learning (Always-Visible Objective Bar + Line 1/10 + Key Terms strip)
    await page.screenshot({ path: path.join(OUT_DIR, '10-m2-guided-learning.png') });

    // M2 Harness Overlay (#btn-types / #types-overlay) — click & T hotkey + Escape close
    const m2TypesBtn = await page.evaluate(() => {
      const btn = document.getElementById('btn-types');
      const r = btn.getBoundingClientRect();
      return {
        hidden: btn.classList.contains('hidden-slot'),
        label: btn.textContent.trim(),
        height: r.height,
        width: r.width,
      };
    });
    console.log('   M2 Harness button:', JSON.stringify(m2TypesBtn));
    assert(!m2TypesBtn.hidden && m2TypesBtn.label === 'Harness' && m2TypesBtn.height >= 35.5, `M2 #btn-types invalid: ${JSON.stringify(m2TypesBtn)}`);

    await page.click('#btn-types');
    await page.waitForTimeout(200);
    const m2TypesOverlay = await page.evaluate(() => {
      const ov = document.getElementById('types-overlay');
      const smallBtns = [];
      ov.querySelectorAll('button').forEach((b) => {
        const r = b.getBoundingClientRect();
        if (r.width > 0 && r.height > 0 && r.height < 35.5) smallBtns.push(`${b.id || b.textContent.trim()}(${r.height.toFixed(1)}px)`);
      });
      const fingernails = [];
      ov.querySelectorAll('*').forEach((el) => {
        const st = getComputedStyle(el);
        const rad = parseFloat(st.borderTopLeftRadius) || 0;
        const bl = parseFloat(st.borderLeftWidth) || 0;
        const bt = parseFloat(st.borderTopWidth) || 0;
        if (rad >= 4 && bl >= 3 && bl > bt * 1.5) fingernails.push(`${el.className}(bl=${bl},bt=${bt})`);
      });
      return {
        open: ov.classList.contains('open'),
        entryText: document.getElementById('types-entry-code')?.textContent || '',
        entryVisible: !document.getElementById('types-section-entry')?.classList.contains('hidden'),
        slotHeight: document.getElementById('code-slot').getBoundingClientRect().height,
        smallBtns,
        fingernails,
      };
    });
    console.log('   M2 Harness overlay:', JSON.stringify({ open: m2TypesOverlay.open, entryVisible: m2TypesOverlay.entryVisible, hasMain: m2TypesOverlay.entryText.includes('main :: proc()'), slotHeight: m2TypesOverlay.slotHeight, smallBtns: m2TypesOverlay.smallBtns, fingernails: m2TypesOverlay.fingernails }));
    assert(m2TypesOverlay.open && m2TypesOverlay.entryVisible && m2TypesOverlay.entryText.includes('main :: proc()'), 'M2 #types-overlay missing bench_main.odin main :: proc()');
    assert(m2TypesOverlay.slotHeight >= 520, `M2 code-slot shrank to ${m2TypesOverlay.slotHeight} with #types-overlay open`);
    assert(m2TypesOverlay.smallBtns.length === 0, `Small buttons in #types-overlay: ${m2TypesOverlay.smallBtns.join(', ')}`);
    assert(m2TypesOverlay.fingernails.length === 0, `Fingernails in #types-overlay: ${m2TypesOverlay.fingernails.join(', ')}`);

    await page.keyboard.press('Escape');
    await page.waitForTimeout(160);
    assert(!(await page.evaluate(() => document.getElementById('types-overlay').classList.contains('open'))), 'Escape did not close M2 #types-overlay');

    // Verify 't' hotkey also opens #types-overlay and Escape closes it
    await page.keyboard.press('t');
    await page.waitForTimeout(160);
    assert(await page.evaluate(() => document.getElementById('types-overlay').classList.contains('open')), 'Hotkey T did not open M2 #types-overlay');
    await page.keyboard.press('Escape');
    await page.waitForTimeout(160);
    assert(!(await page.evaluate(() => document.getElementById('types-overlay').classList.contains('open'))), 'Escape did not close M2 #types-overlay after T hotkey');

    // M2 Canvas Zero-Clipping checks: 1280x800 default (46%), 1280x800 expanded (58%), and 1024x768 default
    await page.waitForTimeout(120);
    const m2Bounds1280Default = await page.evaluate(() => window.__GA__.m2Bounds());
    console.log('   M2 bounds (1280x800 default 46%):', JSON.stringify(m2Bounds1280Default));
    assertM2BoundsClean(m2Bounds1280Default, 'M2 1280x800 default');

    await page.click('#btn-expand');
    await page.waitForTimeout(260);
    const m2Bounds1280Expanded = await page.evaluate(() => window.__GA__.m2Bounds());
    console.log('   M2 bounds (1280x800 expanded 58%):', JSON.stringify(m2Bounds1280Expanded));
    assertM2BoundsClean(m2Bounds1280Expanded, 'M2 1280x800 expanded');
    await page.screenshot({ path: path.join(OUT_DIR, '10b-m2-expanded-1280.png') });

    await page.click('#btn-expand'); // Restore default 46% split
    await page.waitForTimeout(240);

    await page.setViewportSize({ width: 1024, height: 768 });
    await page.waitForTimeout(280);
    const m2Narrow = await page.evaluate(() => {
      const smallBtns = [];
      document.querySelectorAll('button').forEach((b) => {
        const r = b.getBoundingClientRect();
        const st = getComputedStyle(b);
        if (r.width > 0 && r.height > 0 && st.visibility !== 'hidden' && r.height < 35.5) {
          smallBtns.push(`${b.id || b.textContent.trim()}(${r.height.toFixed(1)}px)`);
        }
      });
      return {
        bounds: window.__GA__.m2Bounds(),
        hOverflow: document.documentElement.scrollWidth > window.innerWidth,
        smallBtns,
      };
    });
    console.log('   M2 bounds (1024x768 default):', JSON.stringify(m2Narrow));
    assertM2BoundsClean(m2Narrow.bounds, 'M2 1024x768 default');
    assert(!m2Narrow.hOverflow, 'Horizontal overflow detected on M2 at 1024x768');
    assert(m2Narrow.smallBtns.length === 0, `Small buttons (<36px) at 1024x768: ${m2Narrow.smallBtns.join(', ')}`);
    await page.screenshot({ path: path.join(OUT_DIR, '10c-m2-1024x768.png') });

    // Restore 1280x800 viewport before continuing
    await page.setViewportSize({ width: 1280, height: 800 });
    await page.waitForTimeout(240);

    // Live Explain + User-Added Line Exclusion + Edit-Mode Sync on M2
    await page.click('#tab-edit');
    await page.waitForTimeout(160);
    const m2EditedCode = [
      'package main',
      '',
      'BASE_BOOST :: f32(25.0)',
      '',
      'compute_charge :: proc() -> (fuel: int, coins: int, charge: f32) {',
      '\tempty_cubby: int',
      '\tfuel = 14 + empty_cubby',
      '\tcoins = 8',
      '\tbonus := 99',
      '\ttotal := fuel + coins',
      '\tscale: f32 = 4.5',
      '\tcharge = BASE_BOOST + f32(total) * scale',
      '\treturn fuel, coins, charge',
      '}',
      '',
    ].join('\n');
    await page.fill('#code-editor', m2EditedCode);
    await page.waitForTimeout(160);

    // Place cursor on line 9 (`bonus := 99`) and verify neutral custom-line guidance + Compare JS/Go empty + Goal NOT active
    await page.evaluate(() => {
      const ta = document.getElementById('code-editor');
      const idx = ta.value.indexOf('bonus := 99');
      ta.focus();
      ta.setSelectionRange(idx + 2, idx + 2);
      ta.click();
    });
    await page.waitForTimeout(140);
    const customLineEdit = await page.evaluate(() => ({
      kenjiText: document.getElementById('kenji-text')?.textContent || '',
      kenjiBadge: document.getElementById('kenji-badge')?.textContent?.trim() || '',
      stepPos: document.getElementById('step-pos')?.textContent?.trim() || '',
      goalActive: document.getElementById('btn-step-goal')?.classList.contains('active') ?? false,
      compareHidden: document.getElementById('compare-note')?.classList.contains('hidden') ?? true,
      compareBridge: document.getElementById('compare-note')?.dataset?.bridge || '',
      activeGutterLine: document.querySelector('#editor-gutter .gline.active')?.dataset?.line || '',
    }));
    console.log('   M2 Edit custom line L9 (bonus := 99):', JSON.stringify(customLineEdit));
    assert(
      customLineEdit.kenjiText.includes('Custom line (L9)') &&
        !customLineEdit.kenjiText.includes('Binding form') &&
        !customLineEdit.kenjiText.includes('total'),
      `Expected neutral custom-line prose on L9, got: ${customLineEdit.kenjiText}`
    );
    assert(customLineEdit.kenjiBadge === 'Custom L9', `Expected badge Custom L9, got: ${customLineEdit.kenjiBadge}`);
    assert(customLineEdit.stepPos === 'L9', `Expected #step-pos L9, got: ${customLineEdit.stepPos}`);
    assert(!customLineEdit.goalActive, 'Expected Goal button NOT active on custom line L9');
    assert(customLineEdit.compareHidden && customLineEdit.compareBridge === '', `Expected Compare JS/Go hidden/empty on custom line, got: ${JSON.stringify(customLineEdit)}`);
    assert(customLineEdit.activeGutterLine === '9', `Expected active gutter line 9, got: ${customLineEdit.activeGutterLine}`);

    // Toggle Compare JS/Go while on custom line -> must STILL stay hidden/empty!
    await page.locator('#try-row .try-btn', { hasText: 'Compare JS/Go' }).click();
    await page.waitForTimeout(120);
    const cmpOnCustom = await page.evaluate(() => ({
      hidden: document.getElementById('compare-note')?.classList.contains('hidden') ?? true,
      bridge: document.getElementById('compare-note')?.dataset?.bridge || '',
    }));
    assert(cmpOnCustom.hidden && cmpOnCustom.bridge === '', `Compare JS/Go leaked on custom line: ${JSON.stringify(cmpOnCustom)}`);
    await page.locator('#try-row .try-btn', { hasText: 'Compare JS/Go' }).click();
    await page.waitForTimeout(100);

    // Move cursor to line 7 (`fuel = 14 + empty_cubby`) -> verify live edited explanation without stale starter `8`
    await page.evaluate(() => {
      const ta = document.getElementById('code-editor');
      const idx = ta.value.indexOf('fuel = 14 + empty_cubby');
      ta.focus();
      ta.setSelectionRange(idx + 3, idx + 3);
      ta.click();
    });
    await page.waitForTimeout(140);
    const editedFuelCheck = await page.evaluate(() => ({
      kenjiText: document.getElementById('kenji-text')?.textContent || '',
      kenjiBadge: document.getElementById('kenji-badge')?.textContent?.trim() || '',
      stepPos: document.getElementById('step-pos')?.textContent?.trim() || '',
    }));
    console.log('   M2 Edit live L7 (fuel = 14 + empty_cubby):', JSON.stringify(editedFuelCheck));
    assert(
      editedFuelCheck.kenjiText.includes('Edited L7') &&
        editedFuelCheck.kenjiText.includes('fuel = 14 + empty_cubby') &&
        !/\b8\b/.test(editedFuelCheck.kenjiText),
      `Expected live edited L7 explanation without stale 8, got: ${editedFuelCheck.kenjiText}`
    );
    assert(editedFuelCheck.stepPos === 'Line 5/10', `Expected Line 5/10 on L7, got: ${editedFuelCheck.stepPos}`);

    // Click gutter .gline on shifted L10 (`total := fuel + coins`), press Next -> advances to L11, then click L13 (`return`) -> Run Code →
    await page.click('#editor-gutter .gline[data-line="10"]');
    await page.waitForTimeout(140);
    const gutterL10 = await page.evaluate(() => ({
      stepPos: document.getElementById('step-pos')?.textContent?.trim(),
      activeLine: document.querySelector('#editor-gutter .gline.active')?.dataset?.line,
      kenjiBadge: document.getElementById('kenji-badge')?.textContent?.trim(),
    }));
    assert(gutterL10.stepPos === 'Line 7/10' && gutterL10.activeLine === '10' && gutterL10.kenjiBadge.startsWith('L10 '), `Gutter L10 sync failed: ${JSON.stringify(gutterL10)}`);

    await page.click('#btn-step-next');
    await page.waitForTimeout(140);
    const nextInEdit = await page.evaluate(() => ({
      stepPos: document.getElementById('step-pos')?.textContent?.trim(),
      activeLine: document.querySelector('#editor-gutter .gline.active')?.dataset?.line,
    }));
    assert(nextInEdit.stepPos === 'Line 8/10' && nextInEdit.activeLine === '11', `Edit-mode Next failed: ${JSON.stringify(nextInEdit)}`);

    await page.click('#editor-gutter .gline[data-line="13"]');
    await page.waitForTimeout(140);
    const finalInEdit = await page.evaluate(() => ({
      stepPos: document.getElementById('step-pos')?.textContent?.trim(),
      nextLabel: document.getElementById('btn-step-next')?.textContent?.trim(),
    }));
    assert(finalInEdit.stepPos === 'Line 10/10' && finalInEdit.nextLabel === 'Run Code →', `Expected final step in Edit mode to show Run Code →, got: ${JSON.stringify(finalInEdit)}`);

    // Switch back to 1 Discover -> verify shifted line numbers & NO .note-dot on L9 (`bonus := 99`)
    await page.click('#tab-discover');
    await page.waitForTimeout(160);
    const discoverShifted = await page.evaluate(() => {
      const row9 = document.querySelector('#code-lines .cline:nth-child(9)');
      const row10 = document.querySelector('#code-lines .cline:nth-child(10)');
      const row13 = document.querySelector('#code-lines .cline:nth-child(13)');
      return {
        row9Text: row9?.textContent || '',
        row9HasNote: row9?.classList.contains('has-note') ?? false,
        row9HasDot: !!row9?.querySelector('.note-dot'),
        row9UserAdded: row9?.classList.contains('user-added') ?? false,
        row10Text: row10?.textContent || '',
        row10HasNote: row10?.classList.contains('has-note') ?? false,
        row10HasDot: !!row10?.querySelector('.note-dot'),
        row13Text: row13?.textContent || '',
        row13HasNote: row13?.classList.contains('has-note') ?? false,
      };
    });
    console.log('   M2 Discover after L9 insertion:', JSON.stringify(discoverShifted));
    assert(
      discoverShifted.row9Text.includes('bonus := 99') &&
        !discoverShifted.row9HasNote &&
        !discoverShifted.row9HasDot &&
        discoverShifted.row9UserAdded,
      `Expected L9 bonus := 99 unannotated without .note-dot, got: ${JSON.stringify(discoverShifted)}`
    );
    assert(
      discoverShifted.row10Text.includes('total := fuel + coins') && discoverShifted.row10HasNote && discoverShifted.row10HasDot,
      `Expected shifted L10 total to retain .has-note + .note-dot, got: ${JSON.stringify(discoverShifted)}`
    );
    assert(
      discoverShifted.row13Text.includes('return fuel, coins, charge') && discoverShifted.row13HasNote,
      `Expected shifted L13 return to retain .has-note, got: ${JSON.stringify(discoverShifted)}`
    );

    // Click L9 in Discover -> neutral custom-line guidance, Goal NOT active
    await page.click('#code-lines .cline:nth-child(9)');
    await page.waitForTimeout(140);
    const discoverL9Click = await page.evaluate(() => ({
      kenjiText: document.getElementById('kenji-text')?.textContent || '',
      goalActive: document.getElementById('btn-step-goal')?.classList.contains('active') ?? false,
    }));
    assert(discoverL9Click.kenjiText.includes('Custom line (L9)') && !discoverL9Click.goalActive, `Discover click on L9 failed: ${JSON.stringify(discoverL9Click)}`);

    // Reset M2 cleanly so later checks start fresh!
    await page.click('#btn-reset');
    await page.waitForTimeout(180);
    const m2AfterReset = await page.evaluate(() => ({
      stepPos: document.getElementById('step-pos')?.textContent?.trim(),
      resetHidden: document.getElementById('btn-reset')?.classList.contains('hidden-slot') ?? false,
      lineCount: document.querySelectorAll('#code-lines .cline').length,
    }));
    console.log('   M2 after Reset:', JSON.stringify(m2AfterReset));
    assert(m2AfterReset.stepPos === 'Line 1/10' && m2AfterReset.resetHidden, `M2 Reset did not restore clean starter: ${JSON.stringify(m2AfterReset)}`);

    // Click f32 Key Term pill -> Brass Term Explainer overlay card
    await page.locator('#terms-pills .term-pill', { hasText: /^f32$/ }).click();
    await page.waitForTimeout(240);
    const f32Card = await page.evaluate(() => {
      const ov = document.getElementById('term-overlay');
      const smallBtns = [];
      ov.querySelectorAll('button').forEach((b) => {
        const r = b.getBoundingClientRect();
        if (r.width > 0 && r.height > 0 && r.height < 35.5) smallBtns.push(`${b.id || b.textContent.trim()}(${r.height.toFixed(1)}px)`);
      });
      return {
        open: ov.classList.contains('open'),
        title: document.getElementById('term-overlay-title')?.textContent || '',
        meaning: document.getElementById('term-overlay-meaning')?.textContent || '',
        inputs: document.getElementById('term-overlay-inputs')?.textContent || '',
        example: document.getElementById('term-overlay-example')?.textContent || '',
        docsHref: document.getElementById('link-term-docs')?.getAttribute('href') || '',
        smallBtns,
      };
    });
    console.log('   M2 f32 explainer:', JSON.stringify({ open: f32Card.open, title: f32Card.title, docsHref: f32Card.docsHref, smallBtns: f32Card.smallBtns }));
    assert(f32Card.open && f32Card.title.includes('32-Bit'), `f32 explainer did not open cleanly: ${JSON.stringify(f32Card)}`);
    assert(f32Card.meaning.includes('floating-point') && f32Card.inputs.includes('4.5'), 'f32 explainer missing plain-English meaning or valid inputs');
    assert(f32Card.docsHref.startsWith('https://odin-lang.org/'), `Unexpected docs href: ${f32Card.docsHref}`);
    assert(f32Card.smallBtns.length === 0, `Small buttons in term overlay: ${f32Card.smallBtns.join(', ')}`);

    // Shot 11: M2 f32 Brass Term Explainer overlay
    await page.screenshot({ path: path.join(OUT_DIR, '11-m2-f32-explainer.png') });

    // Open Field Manual (G) from button and search "proc"
    await page.click('#btn-open-term-manual');
    await page.waitForTimeout(280);
    await page.fill('#manual-search', 'proc');
    await page.waitForTimeout(200);
    const manualCheck = await page.evaluate(() => {
      const dr = document.getElementById('drawer-manual');
      const cards = Array.from(document.querySelectorAll('#manual-body .manual-entry'));
      const firstCode = cards[0]?.querySelector('.term-code-pill')?.textContent?.trim() || '';
      const smallBtns = [];
      dr.querySelectorAll('button').forEach((b) => {
        const r = b.getBoundingClientRect();
        if (r.width > 0 && r.height > 0 && r.height < 35.5) smallBtns.push(`${b.textContent.trim()}(${r.height.toFixed(1)}px)`);
      });
      return {
        open: dr.classList.contains('open'),
        countText: document.getElementById('manual-count')?.textContent?.trim(),
        cardCount: cards.length,
        hasProc: cards.some((c) => c.dataset.manualTerm === 'proc'),
        firstCode,
        smallBtns,
      };
    });
    console.log('   Field Manual search "proc":', JSON.stringify(manualCheck));
    assert(manualCheck.open && manualCheck.hasProc && manualCheck.firstCode === 'proc' && manualCheck.cardCount >= 1, `Manual search failed: ${JSON.stringify(manualCheck)}`);
    assert(manualCheck.smallBtns.length === 0, `Small buttons in Field Manual: ${manualCheck.smallBtns.join(', ')}`);

    // Shot 12: Searchable Field Manual (G) filtered to "proc"
    await page.screenshot({ path: path.join(OUT_DIR, '12-field-manual-proc.png') });

    // Verify expanded Act III-V Field Manual terms ("hmac_sha256", "flow_field", & "transmute")
    await page.fill('#manual-search', 'hmac_sha256');
    await page.waitForTimeout(160);
    const hmacFound = await page.locator('#manual-body .manual-entry[data-manual-term="hmac_sha256"]').count();
    assert(hmacFound === 1, 'Expected hmac_sha256 entry in expanded Field Manual');
    await page.fill('#manual-search', 'flow_field');
    await page.waitForTimeout(160);
    const flowFound = await page.locator('#manual-body .manual-entry[data-manual-term="flow_field"]').count();
    assert(flowFound === 1, 'Expected flow_field entry in expanded Field Manual');
    await page.fill('#manual-search', 'transmute');
    await page.waitForTimeout(160);
    const transmuteFound = await page.locator('#manual-body .manual-entry[data-manual-term="transmute"]').count();
    assert(transmuteFound === 1, 'Expected transmute entry in Field Manual search');
    await page.fill('#manual-search', '');

    await page.keyboard.press('Escape');
    await page.waitForTimeout(220);

    // Verify all 12 whitelisted server .odin files appear in Server Odin Drawer (S)
    await page.keyboard.press('s');
    await page.waitForTimeout(240);
    const serverTabCount = await page.locator('#server-source-tabs .source-tab').count();
    console.log('   Server Odin drawer file tabs:', serverTabCount);
    assert(serverTabCount === 12, `Expected 12 server source tabs, got ${serverTabCount}`);
    await page.keyboard.press('Escape');
    await page.waitForTimeout(200);

    // Verify Aseprite sprite sheets loaded cleanly (naturalWidth > 0)
    const assetsState = await page.evaluate(async () => {
      if (!window.__ODIN_ASSETS__) return null;
      return await window.__ODIN_ASSETS__.preloadAsepriteSheets();
    });
    console.log('   Aseprite sheets state:', JSON.stringify(assetsState));
    assert(assetsState && assetsState.readyCount === 3, `Expected 3 loaded Aseprite sheets, got: ${JSON.stringify(assetsState)}`);
    for (const key of ['clockwork_creep', 'brass_towers', 'fx_sparks']) {
      assert(assetsState.sheets[key].naturalWidth > 0, `Aseprite sheet ${key} naturalWidth === 0`);
    }

    // Verify 5-Act Mission Map + GPU sliding .act-tab-indicator (27 missions total)
    await page.keyboard.press('m');
    await page.waitForTimeout(260);
    const allMissionsCount = await page.locator('#mission-map-body .mission-item').count();
    assert(allMissionsCount === 27, `Expected 27 missions in Mission Map, got ${allMissionsCount}`);

    // Verify M7 hides #btn-types (.hidden-slot)
    await page.locator('#mission-map-body .mission-item', { hasText: 'Raylib 60 FPS Cartridge Window' }).click();
    await page.waitForTimeout(220);
    const m7TypesHidden = await page.evaluate(() => ({
      phase: window.__GA__.phase(),
      hidden: document.getElementById('btn-types')?.classList.contains('hidden-slot') ?? false,
    }));
    console.log('   M7 Harness hidden check:', JSON.stringify(m7TypesHidden));
    assert(m7TypesHidden.phase === 'm7-window' && m7TypesHidden.hidden, `Expected #btn-types hidden on M7, got: ${JSON.stringify(m7TypesHidden)}`);

    await page.keyboard.press('m');
    await page.waitForTimeout(240);
    await page.locator('#mission-act-list .act-tab-btn[data-act="3"]').click();
    await page.waitForTimeout(240);
    const act3TabMetrics = await page.evaluate(() => {
      const ind = document.getElementById('mission-act-indicator');
      const items = document.querySelectorAll('#mission-map-body .mission-item').length;
      return {
        items,
        transform: ind ? ind.style.transform : '',
        width: ind ? parseFloat(ind.style.width) : 0,
      };
    });
    console.log('   5-Act Mission Map (Act III):', JSON.stringify(act3TabMetrics));
    assert(act3TabMetrics.items === 5 && act3TabMetrics.width > 30 && act3TabMetrics.transform.includes('translate3d('), `Act III tab filter/indicator failed: ${JSON.stringify(act3TabMetrics)}`);
    await page.screenshot({ path: path.join(OUT_DIR, '13-mission-map-5acts.png') });

    // Open Act III M13 (Flow-Field Pathfinding) -> verify GOAL strip, Launch Tower Defense CTA, & run dare
    await page.locator('#mission-map-body .mission-item', { hasText: 'Flow-Field Pathfinding AI' }).click();
    await page.waitForTimeout(300);
    const m13Check = await page.evaluate(() => ({
      phase: window.__GA__.phase(),
      ctaLabel: document.getElementById('launch-cta-label')?.textContent?.trim(),
      ctaLocked: document.getElementById('btn-launch-raylib')?.classList.contains('locked'),
      objectiveBadge: document.getElementById('objective-badge-lbl')?.textContent?.trim(),
      stepPos: document.getElementById('step-pos')?.textContent?.trim(),
    }));
    console.log('   M13 Act III checks:', JSON.stringify(m13Check));
    assert(m13Check.phase === 'm13-pathfinding', 'Expected m13-pathfinding phase');
    assert(m13Check.ctaLabel === 'Launch Tower Defense' && !m13Check.ctaLocked, `Expected unlocked Launch Tower Defense CTA, got: ${JSON.stringify(m13Check)}`);
    assert(m13Check.objectiveBadge === 'GOAL' && m13Check.stepPos.startsWith('Line 1/'), `Missing GOAL/walkthrough on M13: ${JSON.stringify(m13Check)}`);
    await page.click('#btn-run');
    await waitForRunDone(page);
    await page.waitForTimeout(300);
    await page.screenshot({ path: path.join(OUT_DIR, '14-m13-td-flow-grid.png') });

    // Spot-check M14 (Aseprite Sheets & Targeting AI) + Harness & Provided Types (Creep_View + bench_main.odin)
    await page.keyboard.press('m');
    await page.waitForTimeout(220);
    await page.locator('#mission-map-body .mission-item', { hasText: 'Aseprite Sheets' }).click();
    await page.waitForTimeout(300);
    await page.click('#btn-types');
    await page.waitForTimeout(200);
    const m14Types = await page.evaluate(() => {
      const ov = document.getElementById('types-overlay');
      const smallBtns = [];
      ov.querySelectorAll('button').forEach((b) => {
        const r = b.getBoundingClientRect();
        if (r.width > 0 && r.height > 0 && r.height < 35.5) smallBtns.push(`${b.id || b.textContent.trim()}(${r.height.toFixed(1)}px)`);
      });
      return {
        open: ov.classList.contains('open'),
        stateText: document.getElementById('types-state-code')?.textContent || '',
        entryText: document.getElementById('types-entry-code')?.textContent || '',
        slotHeight: document.getElementById('code-slot').getBoundingClientRect().height,
        smallBtns,
      };
    });
    console.log('   M14 Harness & Types:', JSON.stringify({ open: m14Types.open, hasCreepView: m14Types.stateText.includes('Creep_View'), hasMain: m14Types.entryText.includes('main :: proc()'), slotHeight: m14Types.slotHeight, smallBtns: m14Types.smallBtns }));
    assert(m14Types.open && m14Types.stateText.includes('Creep_View') && m14Types.entryText.includes('main :: proc()'), 'M14 #types-overlay missing Creep_View or bench_main.odin');
    assert(m14Types.slotHeight >= 520, `M14 code-slot height ${m14Types.slotHeight} < 520`);
    assert(m14Types.smallBtns.length === 0, `M14 #types-overlay small buttons: ${m14Types.smallBtns.join(', ')}`);
    await page.keyboard.press('Escape');
    await page.waitForTimeout(160);

    await page.click('#btn-run');
    await waitForRunDone(page);
    await page.waitForTimeout(260);
    await page.screenshot({ path: path.join(OUT_DIR, '15-m14-aseprite-towers.png') });

    // Spot-check M16 (Economy & Upgrades + Launch Tower Defense)
    await page.keyboard.press('m');
    await page.waitForTimeout(220);
    await page.locator('#mission-map-body .mission-item', { hasText: 'Economy' }).click();
    await page.waitForTimeout(300);
    await page.click('#btn-run');
    await waitForRunDone(page);
    await page.waitForTimeout(260);
    await page.screenshot({ path: path.join(OUT_DIR, '16-m16-td-economy.png') });

    // Spot-check Act IV M20 (Worker Pool & Fan-Out/Fan-In) + Run Starters CTA
    await page.keyboard.press('m');
    await page.waitForTimeout(220);
    await page.locator('#mission-act-list .act-tab-btn[data-act="4"]').click();
    await page.waitForTimeout(200);
    await page.locator('#mission-map-body .mission-item', { hasText: 'Worker Pool' }).click();
    await page.waitForTimeout(300);
    const m20Cta = await page.textContent('#launch-cta-label');
    assert(m20Cta.trim() === 'Run Starters', `Expected Run Starters CTA in Act IV, got: ${m20Cta}`);
    await page.click('#btn-run');
    await waitForRunDone(page);
    await page.waitForTimeout(260);
    await page.screenshot({ path: path.join(OUT_DIR, '17-m20-worker-pool.png') });

    // Spot-check Act V M26 (Auth & Rate Limit) -> verify transmute Key Term + #types-overlay (Token_Bucket + bench_main.odin) + CLS === 0
    await page.keyboard.press('m');
    await page.waitForTimeout(220);
    await page.locator('#mission-act-list .act-tab-btn[data-act="5"]').click();
    await page.waitForTimeout(200);
    await page.locator('#mission-map-body .mission-item', { hasText: 'Token-Bucket Limiter' }).click();
    await page.waitForTimeout(280);
    const m26Terms = await page.evaluate(() => ({
      phase: window.__GA__.phase(),
      pills: Array.from(document.querySelectorAll('#terms-pills .term-pill')).map((b) => b.textContent.trim()),
      btnTypesHidden: document.getElementById('btn-types')?.classList.contains('hidden-slot') ?? true,
    }));
    console.log('   M26 Key Terms & Harness btn:', JSON.stringify(m26Terms));
    assert(m26Terms.phase === 'm26-auth-ratelimit', `Expected m26-auth-ratelimit, got ${m26Terms.phase}`);
    assert(m26Terms.pills.includes('transmute'), `Expected transmute in M26 Key Terms, got: ${m26Terms.pills.join(', ')}`);
    assert(!m26Terms.btnTypesHidden, 'Expected #btn-types visible on M26');

    await page.keyboard.press('t');
    await page.waitForTimeout(200);
    const m26Types = await page.evaluate(() => {
      const ov = document.getElementById('types-overlay');
      const smallBtns = [];
      ov.querySelectorAll('button').forEach((b) => {
        const r = b.getBoundingClientRect();
        if (r.width > 0 && r.height > 0 && r.height < 35.5) smallBtns.push(`${b.id || b.textContent.trim()}(${r.height.toFixed(1)}px)`);
      });
      return {
        open: ov.classList.contains('open'),
        stateText: document.getElementById('types-state-code')?.textContent || '',
        entryText: document.getElementById('types-entry-code')?.textContent || '',
        slotHeight: document.getElementById('code-slot').getBoundingClientRect().height,
        smallBtns,
      };
    });
    console.log('   M26 Harness & Types:', JSON.stringify({ open: m26Types.open, hasTokenBucket: m26Types.stateText.includes('Token_Bucket'), hasMain: m26Types.entryText.includes('main :: proc()'), slotHeight: m26Types.slotHeight, smallBtns: m26Types.smallBtns }));
    assert(m26Types.open && m26Types.stateText.includes('Token_Bucket') && m26Types.entryText.includes('main :: proc()'), 'M26 #types-overlay missing Token_Bucket or bench_main.odin');
    assert(m26Types.slotHeight >= 520, `M26 code-slot height ${m26Types.slotHeight} < 520`);
    assert(m26Types.smallBtns.length === 0, `M26 #types-overlay small buttons: ${m26Types.smallBtns.join(', ')}`);
    await page.screenshot({ path: path.join(OUT_DIR, '17b-m26-types-overlay.png') });

    await page.keyboard.press('Escape');
    await page.waitForTimeout(180);
    const postTypesCls = await page.evaluate(() => {
      const shifts = window.__QA_SHIFTS__ || [];
      const unexpected = shifts.filter((s) => !s.hadRecentInput && s.value > 0);
      return { total: unexpected.reduce((sum, s) => sum + s.value, 0), unexpected };
    });
    console.log('   CLS after M14 & M26 #types-overlay open/close:', JSON.stringify(postTypesCls));
    assert(postTypesCls.total === 0, `CLS non-zero after opening/closing #types-overlay: ${JSON.stringify(postTypesCls)}`);

    // Spot-check Act V M27 (Production Ops) -> run solution -> verify PASSED + Act Complete Celebration Toast!
    const missionsResp = await fetch(`${BASE_URL}/api/missions`);
    const missionsJson = await missionsResp.json();
    const m27Spec = missionsJson.missions.find((m) => m.id === 'm27-prod-ops');
    assert(m27Spec && m27Spec.solutionCode, 'Missing m27-prod-ops solutionCode');

    await page.keyboard.press('m');
    await page.waitForTimeout(220);
    await page.locator('#mission-act-list .act-tab-btn[data-act="5"]').click();
    await page.waitForTimeout(200);
    await page.locator('#mission-map-body .mission-item', { hasText: 'Prod Ops' }).click();
    await page.waitForTimeout(300);
    await page.click('#btn-check');
    await waitForRunDone(page);
    const m27CheckOnly = await page.evaluate(() => ({
      badge: document.getElementById('objective-badge-lbl')?.textContent?.trim(),
      toastOpen: document.getElementById('act-complete-toast')?.classList.contains('open'),
      status: document.getElementById('status-txt')?.textContent?.trim(),
    }));
    console.log('   M27 Check-only regression:', JSON.stringify(m27CheckOnly));
    assert(m27CheckOnly.badge === 'GOAL', `Check button falsely passed M27: ${JSON.stringify(m27CheckOnly)}`);
    assert(!m27CheckOnly.toastOpen, `Check button falsely opened Act Complete toast: ${JSON.stringify(m27CheckOnly)}`);
    await page.click('#tab-edit');
    await page.fill('#code-editor', m27Spec.solutionCode);
    await page.click('#btn-run');
    await waitForRunDone(page);
    await page.waitForTimeout(300);
    const m27Result = await page.evaluate(() => ({
      badge: document.getElementById('objective-badge-lbl')?.textContent?.trim(),
      toastOpen: document.getElementById('act-complete-toast')?.classList.contains('open'),
      toastKicker: document.getElementById('act-toast-kicker')?.textContent?.trim(),
    }));
    console.log('   M27 Act V finale pass + celebration:', JSON.stringify(m27Result));
    assert(m27Result.badge === 'PASSED' && m27Result.toastOpen, `Expected M27 PASSED + Act Complete toast, got: ${JSON.stringify(m27Result)}`);
    await page.screenshot({ path: path.join(OUT_DIR, '18-m27-prod-ops-complete.png') });

    // Open Blueprints Drawer from celebration toast -> verify Act I-V tabs & all 15 Blueprint cards
    await page.click('#btn-act-toast-open');
    await page.waitForTimeout(280);
    const act5BpCount = await page.locator('#blueprints-body .bp-card').count();
    assert(act5BpCount === 3, `Expected 3 Act V blueprint cards, got ${act5BpCount}`);

    await page.locator('#blueprint-act-list .act-tab-btn[data-bp-act="all"]').click();
    await page.waitForTimeout(260);
    const bpMetrics = await page.evaluate(() => {
      const dr = document.getElementById('drawer-blueprints');
      const cards = dr.querySelectorAll('.bp-card').length;
      const ind = document.getElementById('blueprint-act-indicator');
      const smallBtns = [];
      dr.querySelectorAll('button').forEach((b) => {
        const r = b.getBoundingClientRect();
        if (r.width > 0 && r.height > 0 && r.height < 35.5) smallBtns.push(`${b.textContent.trim()}(${r.height.toFixed(1)}px)`);
      });
      return {
        open: dr.classList.contains('open'),
        cards,
        indTransform: ind ? ind.style.transform : '',
        smallBtns,
      };
    });
    console.log('   Blueprint Drawer (All 15 projects):', JSON.stringify(bpMetrics));
    assert(bpMetrics.open && bpMetrics.cards === 15, `Expected 15 blueprint cards, got: ${JSON.stringify(bpMetrics)}`);
    assert(bpMetrics.smallBtns.length === 0, `Small buttons in Blueprint Drawer: ${bpMetrics.smallBtns.join(', ')}`);
    await page.screenshot({ path: path.join(OUT_DIR, '19-blueprints-drawer.png') });

    await page.keyboard.press('Escape');
    await page.waitForTimeout(220);

    // Final post-reload CLS, console, pageerror, and HTTP 404 checks
    const clsData = await page.evaluate(() => {
      const shifts = window.__QA_SHIFTS__ || [];
      const unexpected = shifts.filter((s) => !s.hadRecentInput && s.value > 0);
      const total = unexpected.reduce((sum, s) => sum + s.value, 0);
      return { total, unexpected, allCount: shifts.length };
    });
    console.log('   CLS report (post-reload + drawers + Acts III-V):', JSON.stringify(clsData));
    assert(clsData.total === 0, `Post-reload CLS non-zero: ${JSON.stringify(clsData)}`);
    assert(consoleErrors.length === 0, `Console errors: ${consoleErrors.join('; ')}`);
    assert(pageErrors.length === 0, `Page errors: ${pageErrors.join('; ')}`);
    assert(failedReqs.length === 0, `Failed HTTP requests: ${failedReqs.join('; ')}`);

    console.log('ALL PLAYWRIGHT E2E + CLS=0 + ACTS I-V + VISUAL QA CHECKS PASSED!');
  } finally {
    if (browser) await browser.close();
    server.kill('SIGTERM');
    await new Promise((r) => setTimeout(r, 250));
    try {
      server.kill('SIGKILL');
    } catch {}
    fs.rmSync(SERVER_BIN, { force: true });
    if (serverLog.trim()) {
      console.log('   Server log tail:', serverLog.trim().split('\n').slice(-3).join(' | '));
    }
  }
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
