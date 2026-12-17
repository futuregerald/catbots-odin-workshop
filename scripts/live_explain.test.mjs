import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import {
  normalizeLine,
  lineFingerprint,
  alignAnnotationsToBuffer,
  buildLiveEnglish,
  wrapInlineCode,
} from '../web/live_explain.js';

const M2_STARTER = [
  'package main',
  '',
  'BASE_BOOST :: f32(25.0)',
  '',
  'compute_charge :: proc() -> (fuel: int, coins: int, charge: f32) {',
  '\tempty_cubby: int',
  '\tfuel = 8 + empty_cubby',
  '\tcoins = 6',
  '\ttotal := fuel + coins',
  '\tscale: f32 = 4.5',
  '\tcharge = BASE_BOOST + f32(total) * scale',
  '\treturn fuel, coins, charge',
  '}',
  '',
].join('\n');

const M2_LINES = [
  {
    lineNum: 1,
    text: 'package main',
    toyId: 'brass_tag',
    plainEnglish: '`package main` compiles `cubbies.odin` together with sibling `bench_main.odin`.',
    compareBridge: 'Shared folder package.',
  },
  {
    lineNum: 3,
    text: 'BASE_BOOST :: f32(25.0)',
    toyId: 'brass_tag',
    plainEnglish: 'Binding form #1: `::` defines a permanent compile-time constant `25.0`.',
    compareBridge: 'All 4 Odin binding forms.',
  },
  {
    lineNum: 5,
    text: 'compute_charge :: proc() -> (fuel: int, coins: int, charge: f32) {',
    toyId: 'brass_tag',
    plainEnglish: '`proc` defines a procedure with named multi-return outputs.',
    compareBridge: 'Named return outputs.',
  },
  {
    lineNum: 6,
    text: '\tempty_cubby: int',
    toyId: 'zero_cubby',
    plainEnglish: 'Binding form #3: `empty_cubby: int` starts zero-initialized at `0`.',
    compareBridge: 'Zero initialization.',
  },
  {
    lineNum: 7,
    text: '\tfuel = 8 + empty_cubby',
    toyId: 'zero_cubby',
    plainEnglish:
      'Binding form #4: assigns `8 + 0` into `fuel` using plain `=` because `fuel` is a named return variable. Try raising `8` to `14` in 2 Edit & Run.',
    compareBridge: 'Plain = updates named return.',
  },
  {
    lineNum: 8,
    text: '\tcoins = 6',
    toyId: 'zero_cubby',
    plainEnglish:
      'Assigns `6` into named return variable `coins` with plain `=`. Raise `coins` to clear `100.0`!',
    compareBridge: 'Any non-negative int passes.',
  },
  {
    lineNum: 9,
    text: '\ttotal := fuel + coins',
    toyId: 'zero_cubby',
    plainEnglish: 'Binding form #2: `:=` declares a new runtime variable and infers `int`.',
    compareBridge: 'Short declaration.',
  },
  {
    lineNum: 10,
    text: '\tscale: f32 = 4.5',
    toyId: 'float_cubby',
    plainEnglish:
      'Uses `: Type = val` to declare `scale` with exact type `f32` and starting value `4.5`. You can also raise `scale` to clear `100.0`.',
    compareBridge: 'Explicit f32 beats default f64.',
  },
  {
    lineNum: 11,
    text: '\tcharge = BASE_BOOST + f32(total) * scale',
    toyId: 'caliper_gauge',
    plainEnglish: 'Explicit `f32(...)` cast converts `total` before multiplying by `scale`.',
    compareBridge: 'No implicit int/float mixing.',
  },
  {
    lineNum: 12,
    text: '\treturn fuel, coins, charge',
    toyId: 'caliper_gauge',
    plainEnglish: '`return` hands all 3 values back to `bench_main.odin`.',
    compareBridge: 'Native multi-return.',
  },
];

describe('live_explain: exact M2 alignment & insertions', () => {
  it('matches all 10 annotations exactly on the 12-line M2 starter', () => {
    const aligned = alignAnnotationsToBuffer(M2_STARTER, M2_STARTER, M2_LINES);
    assert.equal(aligned.steps.length, 10);
    const expectedLines = [1, 3, 5, 6, 7, 8, 9, 10, 11, 12];
    assert.deepEqual(
      aligned.steps.map((s) => s.currentLineNum),
      expectedLines
    );
    for (const step of aligned.steps) {
      assert.equal(step.matchKind, 'exact');
      assert.equal(step.currentLineNum, step.starterLineNum);
      assert.equal(step.renderedEnglish, step.note.plainEnglish);
      assert.equal(aligned.byCurrentLine.get(step.currentLineNum), step);
    }
    assert.equal(aligned.byCurrentLine.has(2), false);
    assert.equal(aligned.byCurrentLine.has(4), false);
    assert.equal(aligned.byCurrentLine.has(13), false);
  });

  it('inserting bonus := 99 on L9 shifts total/scale/charge/return to L10..L13 and excludes L9', () => {
    const edited = M2_STARTER.replace(
      '\ttotal := fuel + coins\n',
      '\tbonus := 99\n\ttotal := fuel + coins\n'
    );
    const aligned = alignAnnotationsToBuffer(M2_STARTER, edited, M2_LINES);

    assert.equal(aligned.steps.length, 10);
    assert.equal(aligned.byCurrentLine.has(9), false, 'L9 user-added bonus := 99 must NOT be in byCurrentLine');
    assert.equal(
      aligned.steps.some((s) => s.currentLineNum === 9),
      false,
      'L9 user-added bonus := 99 must NOT be in steps'
    );

    assert.equal(aligned.byCurrentLine.get(7)?.starterLineNum, 7);
    assert.equal(aligned.byCurrentLine.get(8)?.starterLineNum, 8);
    assert.equal(aligned.byCurrentLine.get(10)?.starterLineNum, 9);
    assert.equal(aligned.byCurrentLine.get(11)?.starterLineNum, 10);
    assert.equal(aligned.byCurrentLine.get(12)?.starterLineNum, 11);
    assert.equal(aligned.byCurrentLine.get(13)?.starterLineNum, 12);

    for (const lineNum of [10, 11, 12, 13]) {
      assert.equal(aligned.byCurrentLine.get(lineNum).matchKind, 'exact');
    }
  });
});

describe('live_explain: value edits & stale starter literal suppression', () => {
  it('matches edited fuel, coins, and scale (: f32 = and :=) and drops stale starter numbers', () => {
    const edited = M2_STARTER
      .replace('\tfuel = 8 + empty_cubby', '\tfuel = 14 + empty_cubby')
      .replace('\tcoins = 6', '\tcoins = 8')
      .replace('\tscale: f32 = 4.5', '\tscale: f32 = 6.0');

    const aligned = alignAnnotationsToBuffer(M2_STARTER, edited, M2_LINES);
    assert.equal(aligned.steps.length, 10);

    const fuelStep = aligned.byCurrentLine.get(7);
    assert.equal(fuelStep.matchKind, 'edited');
    assert.match(fuelStep.renderedEnglish, /fuel = 14 \+ empty_cubby/);
    assert.doesNotMatch(fuelStep.renderedEnglish, /\b8\b/);

    const coinsStep = aligned.byCurrentLine.get(8);
    assert.equal(coinsStep.matchKind, 'edited');
    assert.match(coinsStep.renderedEnglish, /coins = 8/);
    assert.doesNotMatch(coinsStep.renderedEnglish, /\b6\b/);

    const scaleStep = aligned.byCurrentLine.get(10);
    assert.equal(scaleStep.matchKind, 'edited');
    assert.match(scaleStep.renderedEnglish, /scale: f32 = 6\.0/);
    assert.doesNotMatch(scaleStep.renderedEnglish, /4\.5/);

    // Also test changing `: f32 = 4.5` to `:= f32(6.0)` (unified decl:<ident>)
    const editedShortDecl = M2_STARTER.replace('\tscale: f32 = 4.5', '\tscale := f32(6.0)');
    const alignedShort = alignAnnotationsToBuffer(M2_STARTER, editedShortDecl, M2_LINES);
    const shortScaleStep = alignedShort.byCurrentLine.get(10);
    assert.ok(shortScaleStep, 'scale := f32(6.0) should match decl:scale');
    assert.equal(shortScaleStep.matchKind, 'edited');
    assert.match(shortScaleStep.renderedEnglish, /scale := f32\(6\.0\)/);
    assert.doesNotMatch(shortScaleStep.renderedEnglish, /4\.5/);
  });

  it('buildLiveEnglish returns untouched plainEnglish for exact matches', () => {
    const note = M2_LINES[4];
    assert.equal(buildLiveEnglish(note, '\tfuel = 8 + empty_cubby', 7, 'exact'), note.plainEnglish);
  });
});

describe('live_explain: deletions, duplicates, blank lines & LHS non-stealing', () => {
  it('deleting a starter line removes it cleanly without misaligning later lines', () => {
    const deleted = M2_STARTER.replace('\tcoins = 6\n', '');
    const aligned = alignAnnotationsToBuffer(M2_STARTER, deleted, M2_LINES);

    assert.equal(aligned.steps.length, 9);
    assert.equal(
      aligned.steps.some((s) => s.starterLineNum === 8),
      false,
      'Deleted starter line 8 must not appear in steps'
    );
    assert.equal(aligned.byCurrentLine.get(7)?.starterLineNum, 7);
    assert.equal(aligned.byCurrentLine.get(8)?.starterLineNum, 9);
    assert.equal(aligned.byCurrentLine.get(9)?.starterLineNum, 10);
    assert.equal(aligned.byCurrentLine.get(10)?.starterLineNum, 11);
    assert.equal(aligned.byCurrentLine.get(11)?.starterLineNum, 12);
  });

  it('disambiguates duplicate return/continue/} and blank lines inside inserted blocks monotonically', () => {
    const starter = [
      'package main',
      'scan :: proc(items: []int) -> int {',
      '\tfor item in items {',
      '\t\tif item < 0 {',
      '\t\t\tcontinue',
      '\t\t}',
      '\t\tif item == 0 {',
      '\t\t\treturn 0',
      '\t\t}',
      '\t\tif item > 100 {',
      '\t\t\tcontinue',
      '\t\t}',
      '\t}',
      '\treturn 0',
      '}',
    ].join('\n');

    const notes = [
      { lineNum: 5, text: '\t\t\tcontinue', plainEnglish: 'Skip negative item.' },
      { lineNum: 8, text: '\t\t\treturn 0', plainEnglish: 'Early exit on zero.' },
      { lineNum: 11, text: '\t\t\tcontinue', plainEnglish: 'Skip oversized item.' },
      { lineNum: 14, text: '\treturn 0', plainEnglish: 'Fallback return zero.' },
    ];

    // Insert a custom block with blank lines, a lone `}`, and a custom return/continue between L6 and L7
    const edited = [
      'package main',
      'scan :: proc(items: []int) -> int {',
      '\tfor item in items {',
      '\t\tif item < 0 {',
      '\t\t\tcontinue',
      '\t\t}',
      '',
      '\t\tif item == 42 {',
      '\t\t\tcustom := 1',
      '',
      '\t\t}',
      '\t\tif item == 0 {',
      '\t\t\treturn 0',
      '\t\t}',
      '\t\tif item > 100 {',
      '\t\t\tcontinue',
      '\t\t}',
      '\t}',
      '\treturn 0',
      '}',
    ].join('\n');

    const aligned = alignAnnotationsToBuffer(starter, edited, notes);
    assert.equal(aligned.steps.length, 4);
    assert.deepEqual(
      aligned.steps.map((s) => [s.starterLineNum, s.currentLineNum, s.matchKind]),
      [
        [5, 5, 'exact'],
        [8, 13, 'exact'],
        [11, 16, 'exact'],
        [14, 19, 'exact'],
      ]
    );
    // Custom inserted lines (7..11) must not claim any annotation
    for (const c of [7, 8, 9, 10, 11]) {
      assert.equal(aligned.byCurrentLine.has(c), false);
    }
  });

  it('non-stealing LHS guard: my_var := 42 never steals total := fuel + coins', () => {
    // Case A: inserted right above total
    const insertedNear = M2_STARTER.replace(
      '\ttotal := fuel + coins\n',
      '\tmy_var := 42\n\ttotal := fuel + coins\n'
    );
    const alignedNear = alignAnnotationsToBuffer(M2_STARTER, insertedNear, M2_LINES);
    assert.equal(alignedNear.byCurrentLine.has(9), false);
    assert.equal(alignedNear.byCurrentLine.get(10)?.starterLineNum, 9);

    // Case B: even if total is replaced by my_var := 42, my_var must NOT steal total's annotation
    const replacedWithDifferentLhs = M2_STARTER.replace(
      '\ttotal := fuel + coins',
      '\tmy_var := 42'
    );
    const alignedReplaced = alignAnnotationsToBuffer(M2_STARTER, replacedWithDifferentLhs, M2_LINES);
    assert.equal(alignedReplaced.byCurrentLine.has(9), false);
    assert.equal(alignedReplaced.steps.length, 9);
    assert.equal(alignedReplaced.byCurrentLine.get(10)?.starterLineNum, 10);
  });
});

describe('live_explain: real mission edits & comment/string edge cases', () => {
  it('handles M5 for-in pointer edit: for coin in coins -> for &coin in coins', () => {
    const starter = [
      'collect_coins :: proc(cat_x: f32, coins: []Coin) -> int {',
      '\tfor coin in coins {',
      '\t\tcopy_coin := coin',
      '\t}',
      '\treturn 0',
      '}',
    ].join('\n');
    const edited = [
      'collect_coins :: proc(cat_x: f32, coins: []Coin) -> int {',
      '\tfor &coin in coins {',
      '\t\tcoin.collected = true',
      '\t}',
      '\treturn 0',
      '}',
    ].join('\n');
    const notes = [
      { lineNum: 2, text: '\tfor coin in coins {', plainEnglish: 'Switch to `for &coin in coins`.' },
    ];
    const aligned = alignAnnotationsToBuffer(starter, edited, notes);
    assert.equal(aligned.steps.length, 1);
    assert.equal(aligned.byCurrentLine.get(2)?.matchKind, 'edited');
    assert.equal(aligned.byCurrentLine.has(3), false);
  });

  it('handles M12/M15 compound condition edit: if !slot.alive -> if !slot.alive || slot.gen != h.gen', () => {
    const starter = [
      'resolve :: proc(slots: []Slot, h: Handle) -> bool {',
      '\tslot := slots[h.idx]',
      '\tif !slot.alive {',
      '\t\treturn false',
      '\t}',
      '\treturn true',
      '}',
    ].join('\n');
    const edited = starter.replace('\tif !slot.alive {', '\tif !slot.alive || slot.gen != h.gen {');
    const notes = [
      { lineNum: 3, text: '\tif !slot.alive {', plainEnglish: 'Reject dead or stale generation slots.' },
    ];
    const aligned = alignAnnotationsToBuffer(starter, edited, notes);
    assert.equal(aligned.steps.length, 1);
    assert.equal(aligned.byCurrentLine.get(3)?.matchKind, 'edited');
    assert.equal(lineFingerprint('\tif !slot.alive {'), lineFingerprint('\tif !slot.alive || slot.gen != h.gen {'));
  });

  it('handles M17 multi-return to or_return edit: hp_buf, err1 := make(...) -> hp_buf := make(...) or_return', () => {
    const starter = [
      'spawn_wave :: proc(count: int, alloc: mem.Allocator) -> (ok: bool, err: mem.Allocator_Error) {',
      '\thp_buf, err1 := make([]int, count, alloc)',
      '\treturn true, err1',
      '}',
    ].join('\n');
    const edited = [
      'spawn_wave :: proc(count: int, alloc: mem.Allocator) -> (ok: bool, err: mem.Allocator_Error) {',
      '\thp_buf := make([]int, count, alloc) or_return',
      '\treturn true, nil',
      '}',
    ].join('\n');
    const notes = [
      { lineNum: 2, text: '\thp_buf, err1 := make([]int, count, alloc)', plainEnglish: 'Allocate the HP buffer.' },
    ];
    const aligned = alignAnnotationsToBuffer(starter, edited, notes);
    assert.equal(aligned.steps.length, 1);
    assert.equal(aligned.byCurrentLine.get(2)?.matchKind, 'edited');
    assert.equal(
      lineFingerprint('\thp_buf, err1 := make([]int, count, alloc)'),
      lineFingerprint('\thp_buf := make([]int, count, alloc) or_return')
    );
  });

  it('normalizeLine handles escaped quotes, raw backticks, rune literals, nested block comments, and URLs', () => {
    assert.equal(
      normalizeLine('\tmsg := "say \\"hi\\" // not comment" // real comment'),
      'msg := "say \\"hi\\" // not comment"'
    );
    assert.equal(
      normalizeLine('\traw := `{"url":"http://127.0.0.1:8686//keep"}` // strip me'),
      'raw := `{"url":"http://127.0.0.1:8686//keep"}`'
    );
    assert.equal(
      normalizeLine("\tsep := ':' // colon rune"),
      "sep := ':'"
    );
    assert.equal(
      normalizeLine("\tslash := '/' /* block */ + '\\'' // end"),
      "slash := '/'  + '\\''"
    );
    assert.equal(
      normalizeLine('\tx := /* outer /* inner */ outer */ 42 // trailing'),
      'x :=  42'
    );
    assert.equal(
      normalizeLine('\turl := "http://example.com/a//b"'),
      'url := "http://example.com/a//b"'
    );
  });
});

describe('live_explain: starterLines, wrapInlineCode, swapped edits, >2000 cap & ReDoS guard', () => {
  it('starterLines distinguishes untouched unannotated starter lines from custom user-added lines', () => {
    // Drop the annotation for L6 (empty_cubby: int) so it is an untouched unannotated starter line
    const partialNotes = M2_LINES.filter((ln) => ln.lineNum !== 6);
    const edited = M2_STARTER.replace(
      '\ttotal := fuel + coins\n',
      '\tbonus := 99\n\ttotal := fuel + coins\n'
    );
    const aligned = alignAnnotationsToBuffer(M2_STARTER, edited, partialNotes);

    assert.equal(aligned.byCurrentLine.has(6), false, 'L6 is unannotated');
    assert.equal(aligned.starterLines.has(6), true, 'L6 untouched unannotated starter line must be in starterLines');
    assert.equal(aligned.byCurrentLine.has(9), false, 'L9 custom bonus := 99 must not be annotated');
    assert.equal(aligned.starterLines.has(9), false, 'L9 custom bonus := 99 must NOT be in starterLines');
    // Shifted untouched annotated starter line L10 (total := fuel + coins) is in both
    assert.equal(aligned.starterLines.has(10), true);
    assert.equal(aligned.byCurrentLine.get(10)?.starterLineNum, 9);
  });

  it('wrapInlineCode safely wraps Odin raw backtick strings and caps snippets at 160 chars', () => {
    const rawLine = 'return 503, "application/json", `{"status":"draining"}`';
    const wrapped = wrapInlineCode(rawLine);
    assert.equal(wrapped, '`` return 503, "application/json", `{"status":"draining"}` ``');

    const withDoubleBackticks = 'msg := ``raw`` + `ok`';
    const safeDouble = wrapInlineCode(withDoubleBackticks);
    assert.ok(safeDouble.startsWith('`` ') && safeDouble.endsWith(' ``'));
    const inner = safeDouble.slice(3, -3);
    assert.equal(inner.includes('``'), false, 'embedded double-backticks must be neutralized');

    const longLine = 'x := "' + 'a'.repeat(240) + '"';
    const capped = wrapInlineCode(longLine);
    assert.equal(capped.startsWith('`') && capped.endsWith('`'), true);
    assert.equal(capped.slice(1, -1).length, 163, '160 chars + "..."');
    assert.equal(capped.slice(1, -1).endsWith('...'), true);

    const note = {
      lineNum: 1,
      text: '\tresp := `{"status":"ok"}`',
      plainEnglish: 'Returns `{"status":"ok"}` on ready.',
    };
    const live = buildLiveEnglish(note, '\tresp := `{"status":"draining"}`', 1, 'edited');
    assert.ok(live.startsWith('Edited L1 (`` resp := `{"status":"draining"}` ``): '));
    // Fallback should also wrap raw backticks cleanly
    assert.ok(live.includes('`` `{"status":"draining"}` ``'));
  });

  it('does not drop unrelated sentences when starter literal is a short string like "" or "a"', () => {
    const note = {
      lineNum: 1,
      text: '\tlabel := ""',
      plainEnglish: 'Declares a reusable label string for the HUD. Starts empty.',
    };
    const live = buildLiveEnglish(note, '\tlabel := "READY"', 1, 'edited');
    assert.ok(live.includes('Declares a reusable label string for the HUD.'));
  });

  it('aligns swapped edited fuel and coins lines in M2 via unique gap fingerprints', () => {
    const swapped = M2_STARTER.replace(
      '\tfuel = 8 + empty_cubby\n\tcoins = 6\n',
      '\tcoins = 8\n\tfuel = 14 + empty_cubby\n'
    );
    const aligned = alignAnnotationsToBuffer(M2_STARTER, swapped, M2_LINES);

    assert.equal(aligned.steps.length, 10);
    const l7 = aligned.byCurrentLine.get(7);
    const l8 = aligned.byCurrentLine.get(8);
    assert.equal(l7?.starterLineNum, 8, 'L7 (coins = 8) should match starter L8 (coins)');
    assert.equal(l7?.matchKind, 'edited');
    assert.match(l7.renderedEnglish, /coins = 8/);

    assert.equal(l8?.starterLineNum, 7, 'L8 (fuel = 14 + empty_cubby) should match starter L7 (fuel)');
    assert.equal(l8?.matchKind, 'edited');
    assert.match(l8.renderedEnglish, /fuel = 14 \+ empty_cubby/);

    assert.deepEqual(
      aligned.steps.map((s) => s.currentLineNum),
      [1, 3, 5, 6, 7, 8, 9, 10, 11, 12]
    );
  });

  it('short-circuits alignAnnotationsToBuffer when currentCode exceeds 2000 lines', () => {
    const huge = Array.from({ length: 2001 }, (_, i) => `\tx_${i} := ${i}`).join('\n');
    const t0 = performance.now();
    const aligned = alignAnnotationsToBuffer(M2_STARTER, huge, M2_LINES);
    const elapsedMs = performance.now() - t0;

    assert.equal(aligned.byCurrentLine.size, 0);
    assert.equal(aligned.steps.length, 0);
    assert.equal(aligned.starterLines.size, 0);
    assert.equal(aligned.totalLines, 2001);
    assert.ok(elapsedMs < 100, `Expected fast short-circuit, took ${elapsedMs.toFixed(2)}ms`);
  });

  it('buildEditedFallback handles pathological whitespace without ReDoS (O(N))', () => {
    const note = {
      lineNum: 1,
      text: '\tx: int = 1',
      plainEnglish: 'Sets `1`.',
    };
    const pathological = 'x :' + ' '.repeat(2000);
    const t0 = performance.now();
    const live = buildLiveEnglish(note, pathological, 1, 'edited');
    const elapsedMs = performance.now() - t0;

    assert.ok(live.startsWith('Edited L1 ('));
    assert.ok(elapsedMs < 50, `Expected O(N) non-blocking fallback, took ${elapsedMs.toFixed(2)}ms`);
  });
});
