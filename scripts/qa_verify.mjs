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
      return {
        slotHeight: slot.height,
        leftPct: (pane.width / shell.width) * 100,
        ga,
        hasEmoji,
        smallButtons,
        fingernails,
        hOverflow,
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
    assert(m2Guided.stepPos === 'Line 1/9', `Expected Line 1/9 on M2 load, got: ${m2Guided.stepPos}`);
    assert(m2Guided.objectiveBadge === 'GOAL', `Expected visible GOAL badge, got: ${m2Guided.objectiveBadge}`);
    assert(m2Guided.objectiveText.includes('88/100') && m2Guided.objectiveText.includes('Edit & Run'), `Expected actionable M2 objective bar, got: ${m2Guided.objectiveText}`);
    assert(m2Guided.stageHint.includes('88/100'), `Expected actionable M2 stage hint, got: ${m2Guided.stageHint}`);
    assert(m2Guided.slotHeight >= 520, `M2 code-slot height ${m2Guided.slotHeight} < 520`);
    assert(m2Guided.termPills.includes('f32') && m2Guided.termPills.includes('proc'), `Missing f32/proc pills: ${m2Guided.termPills.join(', ')}`);
    assert(!m2Guided.hOverflow, 'Horizontal overflow on M2 at 1280x800');

    // Stepper check: Next -> Line 2/9 (BASE_BOOST :: f32(25.0)) -> Line 3/9 (proc), line 7 (named return var), Goal, then back to Line 2/9
    await page.click('#btn-step-next');
    await page.waitForTimeout(140);
    const step2Pos = await page.textContent('#step-pos');
    const step2Inline = await page.locator('#kenji-text .term-inline').count();
    assert(step2Pos.trim() === 'Line 2/9' && step2Inline >= 2, `Expected Line 2/9 with inline terms, got ${step2Pos} (${step2Inline})`);

    await page.click('#btn-step-next');
    await page.waitForTimeout(140);
    const step3Pos = await page.textContent('#step-pos');
    const step3Text = await page.textContent('#kenji-text');
    assert(step3Pos.trim() === 'Line 3/9' && step3Text.includes('proc'), `Expected Line 3/9 proc walkthrough, got ${step3Pos}: ${step3Text}`);

    // Click line 7 directly (named return variable fuel = 8 + empty_cubby)
    await page.click('#code-lines .cline:nth-child(7)');
    await page.waitForTimeout(140);
    const line7Text = await page.textContent('#kenji-text');
    assert(line7Text.includes('named return'), `Expected line 7 named return explanation, got: ${line7Text}`);

    // Click last annotated line (line 11 -> Line 9/9) -> verify Next button flips to "Edit Code →" and jumps to 2 Edit & Run!
    await page.click('#code-lines .cline:nth-child(11)');
    await page.waitForTimeout(140);
    const handoffLabel = (await page.textContent('#btn-step-next')).trim();
    assert(handoffLabel === 'Edit Code →', `Expected Edit Code → handoff button on last line, got: ${handoffLabel}`);
    await page.click('#btn-step-next');
    await page.waitForTimeout(160);
    const switchedToEdit = await page.evaluate(() => document.getElementById('code-slot').classList.contains('editing'));
    assert(switchedToEdit, 'Clicking Edit Code → did not switch to 2 Edit & Run');

    // Switch back to Discover, test Goal toggle and return to Line 1/9 for clean Shot 10!
    await page.click('#tab-discover');
    await page.waitForTimeout(140);
    await page.click('#btn-step-goal');
    await page.waitForTimeout(140);
    assert((await page.textContent('#step-pos')).trim() === 'Goal', 'Expected Goal view');
    await page.click('#btn-step-next');
    await page.waitForTimeout(160);
    assert((await page.textContent('#step-pos')).trim() === 'Line 1/9', 'Expected return to Line 1/9');

    // Shot 10: M2 Guided Learning (Always-Visible Objective Bar + Line 1/9 + Key Terms strip)
    await page.screenshot({ path: path.join(OUT_DIR, '10-m2-guided-learning.png') });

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

    // Verify expanded Act III-V Field Manual terms ("flow_field" & "hmac_sha256")
    await page.fill('#manual-search', 'hmac_sha256');
    await page.waitForTimeout(160);
    const hmacFound = await page.locator('#manual-body .manual-entry[data-manual-term="hmac_sha256"]').count();
    assert(hmacFound === 1, 'Expected hmac_sha256 entry in expanded Field Manual');
    await page.fill('#manual-search', 'flow_field');
    await page.waitForTimeout(160);
    const flowFound = await page.locator('#manual-body .manual-entry[data-manual-term="flow_field"]').count();
    assert(flowFound === 1, 'Expected flow_field entry in expanded Field Manual');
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

    // Spot-check M14 (Aseprite Sheets & Targeting AI)
    await page.keyboard.press('m');
    await page.waitForTimeout(220);
    await page.locator('#mission-map-body .mission-item', { hasText: 'Aseprite Sheets' }).click();
    await page.waitForTimeout(300);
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
