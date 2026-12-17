// Catbot's Odin Workshop — Pure Content-Aware Live Explanation Engine (zero DOM access)
// Aligns mission starter annotations to the learner's edited buffer via LCS + structural fingerprints.

/**
 * Normalize an Odin source line for exact comparison:
 * - strips inline // comments and /* ... *\/ block comments
 * - respects double-quoted strings (with \" escapes), raw backtick strings, and rune literals
 * - trims leading/trailing whitespace and collapses outer runs of whitespace outside literals
 */
export function normalizeLine(s) {
  const str = String(s || '');
  let out = '';
  let inDouble = false;
  let inBacktick = false;
  let inRune = false;
  let blockDepth = 0;
  let esc = false;

  for (let i = 0; i < str.length; i++) {
    const ch = str[i];
    const next = i + 1 < str.length ? str[i + 1] : '';

    if (blockDepth > 0) {
      if (ch === '/' && next === '*') {
        blockDepth += 1;
        i += 1;
      } else if (ch === '*' && next === '/') {
        blockDepth -= 1;
        i += 1;
      }
      continue;
    }

    if (inDouble) {
      out += ch;
      if (esc) {
        esc = false;
      } else if (ch === '\\') {
        esc = true;
      } else if (ch === '"') {
        inDouble = false;
      }
      continue;
    }

    if (inBacktick) {
      out += ch;
      if (ch === '`') {
        inBacktick = false;
      }
      continue;
    }

    if (inRune) {
      out += ch;
      if (esc) {
        esc = false;
      } else if (ch === '\\') {
        esc = true;
      } else if (ch === '\'') {
        inRune = false;
      }
      continue;
    }

    if (ch === '/' && next === '/') {
      break;
    }
    if (ch === '/' && next === '*') {
      blockDepth = 1;
      i += 1;
      continue;
    }
    if (ch === '"') {
      inDouble = true;
      out += ch;
      continue;
    }
    if (ch === '`') {
      inBacktick = true;
      out += ch;
      continue;
    }
    if (ch === '\'') {
      inRune = true;
      out += ch;
      continue;
    }
    out += ch;
  }

  return out.trim();
}

function isLcsAnchorable(normLine) {
  if (!normLine) return false;
  if (normLine === '{' || normLine === '}' || normLine === '},' || normLine === ')' || normLine === '),') {
    return false;
  }
  return true;
}

function splitTopLevelByLogicalOp(expr) {
  let depth = 0;
  let inDouble = false;
  let inBacktick = false;
  let inRune = false;
  let esc = false;
  for (let i = 0; i < expr.length; i++) {
    const ch = expr[i];
    const next = i + 1 < expr.length ? expr[i + 1] : '';
    if (inDouble) {
      if (esc) esc = false;
      else if (ch === '\\') esc = true;
      else if (ch === '"') inDouble = false;
      continue;
    }
    if (inBacktick) {
      if (ch === '`') inBacktick = false;
      continue;
    }
    if (inRune) {
      if (esc) esc = false;
      else if (ch === '\\') esc = true;
      else if (ch === '\'') inRune = false;
      continue;
    }
    if (ch === '"') inDouble = true;
    else if (ch === '`') inBacktick = true;
    else if (ch === '\'') inRune = true;
    else if (ch === '(' || ch === '[' || ch === '{') depth += 1;
    else if (ch === ')' || ch === ']' || ch === '}') depth = Math.max(0, depth - 1);
    else if (depth === 0 && ((ch === '&' && next === '&') || (ch === '|' && next === '|'))) {
      return expr.slice(0, i).trim();
    }
  }
  return expr.trim();
}

function stripTrailingBraceBlock(expr) {
  let depth = 0;
  let inDouble = false;
  let inBacktick = false;
  let inRune = false;
  let esc = false;
  for (let i = 0; i < expr.length; i++) {
    const ch = expr[i];
    if (inDouble) {
      if (esc) esc = false;
      else if (ch === '\\') esc = true;
      else if (ch === '"') inDouble = false;
      continue;
    }
    if (inBacktick) {
      if (ch === '`') inBacktick = false;
      continue;
    }
    if (inRune) {
      if (esc) esc = false;
      else if (ch === '\\') esc = true;
      else if (ch === '\'') inRune = false;
      continue;
    }
    if (ch === '"') inDouble = true;
    else if (ch === '`') inBacktick = true;
    else if (ch === '\'') inRune = true;
    else if (ch === '(' || ch === '[') depth += 1;
    else if (ch === ')' || ch === ']') depth = Math.max(0, depth - 1);
    else if (depth === 0 && ch === '{') {
      return expr.slice(0, i).trim();
    }
  }
  return expr.trim();
}

function normalizeForIterable(iterable) {
  const clean = iterable.replace(/\s+/g, ' ').trim();
  if (clean.includes('..<') || clean.includes('..=')) {
    const lenMatch = clean.match(/\blen\s*\(\s*([A-Za-z_][\w.^\[\]]*)\s*\)/);
    if (lenMatch) return `range:${lenMatch[1]}`;
    const rangeMatch = clean.match(/^([^\s.]+)\s*\.\.[<=]\s*([A-Za-z_]\w*|\d+)/);
    if (rangeMatch) return `range:${rangeMatch[1]}..${rangeMatch[2]}`;
    return 'range';
  }
  return clean;
}

/**
 * Extracts a structural anchor fingerprint for an Odin line so value/type tweaks
 * on an existing starter line still match while newly added unrelated lines do not.
 */
export function lineFingerprint(s) {
  const norm = normalizeLine(s);
  if (!isLcsAnchorable(norm)) return '';

  // 1. package <name>
  let m = norm.match(/^package\s+([A-Za-z_]\w*)/);
  if (m) return `package:${m[1]}`;

  // 2. import [alias] "<path>"
  m = norm.match(/^import\s+(?:[A-Za-z_]\w*\s+)?"([^"]+)"/);
  if (m) return `import:${m[1]}`;

  // 3. Constant / proc / struct / enum / union declaration (::)
  m = norm.match(/^([A-Za-z_]\w*)\s*::\s*(.*)$/);
  if (m) {
    const ident = m[1];
    const rhs = m[2].trim();
    if (/^proc\b/.test(rhs)) return `proc:${ident}`;
    if (/^struct\b/.test(rhs)) return `struct:${ident}`;
    if (/^enum\b/.test(rhs)) return `enum:${ident}`;
    if (/^union\b/.test(rhs)) return `union:${ident}`;
    return `const:${ident}`;
  }

  // 4. defer <callee_or_block>
  m = norm.match(/^defer\s+(.*)$/);
  if (m) {
    const rhs = m[1].trim();
    if (rhs.startsWith('{')) return 'defer:block';
    const callM = rhs.match(/^([A-Za-z_]\w*(?:\.[A-Za-z_]\w*)*)\s*\(/);
    if (callM) return `defer:${callM[1]}`;
    const assignM = rhs.match(/^([A-Za-z_][\w.^\[\]]*)\s*(?:\+=|-=|\*=|\/=|=(?!=))/);
    if (assignM) return `defer:${assignM[1]}`;
    return `defer:${rhs.split(/\s+/)[0]}`;
  }

  // 5. return
  if (/^return(?:\s|$)/.test(norm)) return 'return';

  // 6. switch
  m = norm.match(/^(?:#partial\s+)?switch\b(.*)$/);
  if (m) {
    const body = stripTrailingBraceBlock(m[1]).trim();
    const inM = body.match(/^[A-Za-z_]\w*\s+in\s+(.+)$/);
    const expr = (inM ? inM[1] : body).replace(/\s+/g, ' ').trim();
    return `switch:${expr}`;
  }

  // 7. case
  m = norm.match(/^case\b([^:]*):/);
  if (m) {
    const label = m[1].replace(/\s+/g, ' ').trim();
    return `case:${label || 'default'}`;
  }

  // 8. for loops
  m = norm.match(/^(?:#reverse\s+)?for\b(.*)$/);
  if (m) {
    const head = stripTrailingBraceBlock(m[1]).trim();
    if (!head) return 'for-cond:';
    if (head.includes(';')) return 'for-3:';
    const inM = head.match(/^&?\s*[A-Za-z_]\w*(?:\s*,\s*&?\s*[A-Za-z_]\w*)?\s+in\s+(.+)$/);
    if (inM) return `for-in:${normalizeForIterable(inM[1])}`;
    return 'for-cond:';
  }

  // 9. if / when
  m = norm.match(/^(?:else\s+)?(if|when)\s+(.*)$/);
  if (m) {
    const kw = m[1];
    const head = stripTrailingBraceBlock(m[2]).trim();
    const primary = splitTopLevelByLogicalOp(head).replace(/\s+/g, ' ').trim();
    return `${kw}:${primary}`;
  }

  // 10. Unified variable declarations (:= and : Type / : Type =) -> decl:<first_lhs_ident>
  m = norm.match(/^([A-Za-z_]\w*)(?:\s*,\s*[A-Za-z_]\w*)*\s*:=/);
  if (m) return `decl:${m[1]}`;

  m = norm.match(/^([A-Za-z_]\w*)(?:\s*,\s*[A-Za-z_]\w*)*\s*:\s*[^=:]/);
  if (m) return `decl:${m[1]}`;

  // 11. Assignment / compound assignment (=, +=, -=, *=, /=)
  m = norm.match(/^([A-Za-z_][\w.^\[\]]*(?:\s*,\s*[A-Za-z_][\w.^\[\]]*)*)\s*(?:\+=|-=|\*=|\/=|=(?!=))/);
  if (m) return `assign:${m[1].replace(/\s+/g, '')}`;

  // 12. Call statement
  m = norm.match(/^([A-Za-z_]\w*(?:\.[A-Za-z_]\w*)*)\s*\(/);
  if (m) return `call:${m[1]}`;

  return '';
}

function extractRhsLiterals(line) {
  const norm = normalizeLine(line);
  if (!norm) return [];
  // Extract RHS after ::, :=, =, +=, -=, *=, /=, or whole line for calls
  let rhs = norm;
  const opMatch = norm.match(/(?:::=|::|:=|\+=|-=|\*=|\/=|=(?!=))\s*(.+)$/);
  if (opMatch) rhs = opMatch[1];

  const literals = new Set();
  const numRe = /-?\b\d+(?:_\d+)*(?:\.\d+)?\b/g;
  let nm;
  while ((nm = numRe.exec(rhs)) !== null) {
    literals.add(nm[0]);
  }
  const strRe = /"(?:[^"\\]|\\.)*"|`[^`]*`/g;
  let sm;
  while ((sm = strRe.exec(rhs)) !== null) {
    literals.add(sm[0]);
  }
  return Array.from(literals);
}

function escapeRegExp(s) {
  return s.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

function containsLiteral(text, lit) {
  if (!lit) return false;
  if (lit.startsWith('"') || lit.startsWith('`')) {
    const unquoted = lit.slice(1, -1);
    return text.includes(lit) || (unquoted.length >= 3 && text.includes(unquoted));
  }
  const re = new RegExp(`(?<![\\w.])${escapeRegExp(lit)}(?![\\w.])`);
  return re.test(text);
}

/**
 * Safely wraps a learner code snippet in inline Markdown backticks.
 * - Truncates snippets longer than maxLen (default 160) with "..."
 * - Uses double-backticks whenever the snippet contains backticks (Odin raw strings)
 * - Breaks up any embedded double-backtick runs so they cannot close the span early
 */
export function wrapInlineCode(s, maxLen = 160) {
  let raw = String(s || '').trim();
  if (raw.length > maxLen) {
    raw = raw.slice(0, maxLen) + '...';
  }
  if (!raw.includes('`')) {
    return '`' + raw + '`';
  }
  const safe = raw.replace(/`{2,}/g, (run) => Array.from(run).join(' '));
  return '`` ' + safe + ' ``';
}

function splitSentences(text) {
  const clean = String(text || '').trim();
  if (!clean) return [];
  return clean.split(/(?<=[.!?])\s+(?=[A-Z`"(0-9])/);
}

function buildEditedFallback(liveLineText) {
  const norm = normalizeLine(liveLineText);
  let m = norm.match(/^([A-Za-z_]\w*)\s*::\s*(.+)$/);
  if (m) {
    if (/^proc\b/.test(m[2])) {
      return `Defines procedure ${wrapInlineCode(m[1])} with your updated signature. Press RUN to test it with Odin.`;
    }
    return `Binds compile-time constant ${wrapInlineCode(m[1])} to ${wrapInlineCode(m[2])}.`;
  }
  m = norm.match(/^([A-Za-z_]\w*(?:\s*,\s*[A-Za-z_]\w*)*)\s*(?::=|:\s*[^=\s][^=]*=)\s*(.+)$/);
  if (m) {
    return `Declares ${wrapInlineCode(m[1])} with your updated value ${wrapInlineCode(m[2])}.`;
  }
  m = norm.match(/^([A-Za-z_][\w.^\[\]]*)\s*(\+=|-=|\*=|\/=|=)\s*(.+)$/);
  if (m) {
    const verb = m[2] === '=' ? 'Sets' : 'Updates';
    return `${verb} ${wrapInlineCode(m[1])} using ${wrapInlineCode(`${m[2]} ${m[3].trim()}`)} (reusing the existing variable without redeclaring it).`;
  }
  return 'Runs your edited version of this lesson step. Press RUN to verify with the real Odin compiler.';
}

/**
 * Builds the live Kenji explanation text for an aligned annotation.
 * Exact matches return note.plainEnglish untouched.
 * Edited matches prefix `Edited L<N> (<wrapped>): ` and drop stale starter RHS literal sentences.
 */
export function buildLiveEnglish(note, liveLineText, currentLineNum, matchKind) {
  const base = (note && note.plainEnglish) || '';
  if (matchKind === 'exact') return base;

  const prefix = `Edited L${currentLineNum} (${wrapInlineCode(liveLineText)}): `;

  const starterText = (note && note.text) || '';
  const starterLits = extractRhsLiterals(starterText);
  const liveNorm = normalizeLine(liveLineText);
  const staleLits = starterLits.filter((lit) => !containsLiteral(liveNorm, lit));

  const starterTrimmed = starterText.trim();
  const sentences = splitSentences(base);
  const kept = sentences.filter((sent) => {
    if (starterTrimmed && starterTrimmed.length >= 6 && sent.includes(starterTrimmed)) {
      return false;
    }
    for (const lit of staleLits) {
      if (containsLiteral(sent, lit)) return false;
    }
    return true;
  });

  if (kept.length > 0) {
    return prefix + kept.join(' ');
  }
  return prefix + buildEditedFallback(liveLineText);
}

/**
 * Aligns starter missionLines to the learner's current buffer.
 * Pass 1: Exact normalized LCS anchors (excluding blank lines and lone `{`/`}`).
 * Pass 2: Bounded-gap structural fingerprint matching for edited lines.
 * Strict non-match guarantee: unclaimed user-added lines are never added to byCurrentLine or steps.
 */
export function alignAnnotationsToBuffer(starterCode, currentCode, missionLines) {
  const starterLines = String(starterCode || '').replace(/\r\n/g, '\n').split('\n');
  const currentLines = String(currentCode || '').replace(/\r\n/g, '\n').split('\n');
  if (currentLines.length > 2000) {
    return {
      byCurrentLine: new Map(),
      steps: [],
      starterLines: new Set(),
      totalLines: currentLines.length,
    };
  }
  const starterNorm = starterLines.map(normalizeLine);
  const currentNorm = currentLines.map(normalizeLine);

  // Collect anchorable indices (0-based)
  const sAnchorIdx = [];
  for (let i = 0; i < starterNorm.length; i++) {
    if (isLcsAnchorable(starterNorm[i])) sAnchorIdx.push(i);
  }
  const cAnchorIdx = [];
  for (let j = 0; j < currentNorm.length; j++) {
    if (isLcsAnchorable(currentNorm[j])) cAnchorIdx.push(j);
  }

  // Pass 1: LCS DP over anchorable lines
  const m = sAnchorIdx.length;
  const n = cAnchorIdx.length;
  const cols = n + 1;
  const dp = new Uint16Array((m + 1) * cols);

  for (let i = m - 1; i >= 0; i--) {
    const sVal = starterNorm[sAnchorIdx[i]];
    const rowOff = i * cols;
    const nextRowOff = (i + 1) * cols;
    for (let j = n - 1; j >= 0; j--) {
      if (sVal === currentNorm[cAnchorIdx[j]]) {
        dp[rowOff + j] = dp[nextRowOff + j + 1] + 1;
      } else {
        const down = dp[nextRowOff + j];
        const right = dp[rowOff + j + 1];
        dp[rowOff + j] = down >= right ? down : right;
      }
    }
  }

  // Reconstruct LCS anchors forward (1-based line numbers)
  const anchorMap = new Map(); // starterLineNum -> currentLineNum
  const anchors = [];
  const usedCurrent = new Set();
  let ai = 0;
  let aj = 0;
  while (ai < m && aj < n) {
    if (starterNorm[sAnchorIdx[ai]] === currentNorm[cAnchorIdx[aj]]) {
      const sLine = sAnchorIdx[ai] + 1;
      const cLine = cAnchorIdx[aj] + 1;
      anchorMap.set(sLine, cLine);
      anchors.push({ s: sLine, c: cLine });
      usedCurrent.add(cLine);
      ai += 1;
      aj += 1;
    } else if (dp[(ai + 1) * cols + aj] >= dp[ai * cols + aj + 1]) {
      ai += 1;
    } else {
      aj += 1;
    }
  }

  // Snapshot Pass-1 exact LCS matched starter line numbers BEFORE Pass-2 mutates usedCurrent
  const starterLinesSet = new Set(usedCurrent);

  // Sort missionLines by starter lineNum ascending without mutating input
  const sortedNotes = Array.isArray(missionLines)
    ? [...missionLines].filter((ln) => ln && ln.lineNum > 0).sort((a, b) => a.lineNum - b.lineNum)
    : [];

  const starterFps = starterLines.map(lineFingerprint);
  const currentFps = currentLines.map(lineFingerprint);
  const matched = [];
  const lastAssignedByGapFp = new Map();

  // Pass 2: Map each missionLine via exact anchor or bounded-gap structural fingerprint
  for (const note of sortedNotes) {
    const sLine = note.lineNum;
    if (anchorMap.has(sLine)) {
      const cLine = anchorMap.get(sLine);
      matched.push({ note, currentLineNum: cLine, matchKind: 'exact' });
      continue;
    }

    // Bounded gap between nearest surrounding LCS anchors
    let prevS = 0;
    let nextS = starterLines.length + 1;
    let prevC = 0;
    let nextC = currentLines.length + 1;
    for (let k = 0; k < anchors.length; k++) {
      if (anchors[k].s < sLine) {
        prevS = anchors[k].s;
        prevC = anchors[k].c;
      } else if (anchors[k].s > sLine) {
        nextS = anchors[k].s;
        nextC = anchors[k].c;
        break;
      }
    }

    const starterRaw = starterLines[sLine - 1] !== undefined ? starterLines[sLine - 1] : note.text || '';
    const targetFp = starterLines[sLine - 1] !== undefined ? starterFps[sLine - 1] : lineFingerprint(starterRaw);
    if (!targetFp) continue;

    // Count unmapped starter lines sharing targetFp inside (prevS, nextS)
    let gapFpCount = 0;
    for (let s = prevS + 1; s < nextS; s++) {
      if (anchorMap.has(s)) continue;
      if (starterFps[s - 1] === targetFp) {
        gapFpCount += 1;
      }
    }
    const isUniqueInGap = gapFpCount <= 1;
    const gapFpKey = `${prevC}:${nextC}:${targetFp}`;
    const prevAssignedForFp = lastAssignedByGapFp.get(gapFpKey) || 0;

    // Allow swapped edited lines when targetFp is unique in the gap; keep duplicate fingerprints monotonic
    const searchStart = isUniqueInGap ? prevC + 1 : Math.max(prevC + 1, prevAssignedForFp + 1);
    const searchEnd = nextC - 1;
    for (let c = searchStart; c <= searchEnd; c++) {
      if (usedCurrent.has(c)) continue;
      if (currentFps[c - 1] === targetFp) {
        usedCurrent.add(c);
        const matchKind = currentNorm[c - 1] === normalizeLine(starterRaw) ? 'exact' : 'edited';
        matched.push({ note, currentLineNum: c, matchKind });
        if (!isUniqueInGap) {
          lastAssignedByGapFp.set(gapFpKey, c);
        }
        break;
      }
    }
  }

  matched.sort((a, b) => a.currentLineNum - b.currentLineNum);

  const byCurrentLine = new Map();
  const steps = matched.map((item, stepIndex) => {
    const liveLineText = currentLines[item.currentLineNum - 1] ?? '';
    const bound = {
      stepIndex,
      currentLineNum: item.currentLineNum,
      starterLineNum: item.note.lineNum,
      matchKind: item.matchKind,
      liveLineText,
      note: item.note,
      renderedEnglish: buildLiveEnglish(item.note, liveLineText, item.currentLineNum, item.matchKind),
      compareBridge: item.note.compareBridge || '',
    };
    byCurrentLine.set(item.currentLineNum, bound);
    return bound;
  });

  return {
    byCurrentLine,
    steps,
    starterLines: starterLinesSet,
    totalLines: currentLines.length,
  };
}
