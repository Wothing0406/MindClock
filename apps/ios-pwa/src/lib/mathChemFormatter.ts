import katex from 'katex';

export interface MathSegment {
  kind: 'text' | 'math';
  content: string;
  displayMode?: boolean;
}

const VALID_ELEMENTS = new Set([
  'H', 'He', 'Li', 'Be', 'B', 'C', 'N', 'O', 'F', 'Ne',
  'Na', 'Mg', 'Al', 'Si', 'P', 'S', 'Cl', 'Ar', 'K', 'Ca',
  'Sc', 'Ti', 'V', 'Cr', 'Mn', 'Fe', 'Co', 'Ni', 'Cu', 'Zn',
  'Ga', 'Ge', 'As', 'Se', 'Br', 'Kr', 'Rb', 'Sr', 'Ag', 'Cd',
  'Sn', 'Sb', 'Te', 'I', 'Xe', 'Cs', 'Ba', 'Pt', 'Au', 'Hg', 'Pb',
]);

const UNICODE_SUB_MAP: Record<string, string> = {
  '₀': '0', '₁': '1', '₂': '2', '₃': '3', '₄': '4',
  '₅': '5', '₆': '6', '₇': '7', '₈': '8', '₉': '9',
};

const UNICODE_SUP_MAP: Record<string, string> = {
  '⁰': '^0', '¹': '^1', '²': '^2', '³': '^3', '⁴': '^4',
  '⁵': '^5', '⁶': '^6', '⁷': '^7', '⁸': '^8', '⁹': '^9',
  '⁺': '^+', '⁻': '^-',
};

function normalizeUnicodeSubSupInToken(raw: string): string {
  let out = '';
  for (const ch of raw) {
    if (UNICODE_SUB_MAP[ch]) {
      out += UNICODE_SUB_MAP[ch];
    } else if (UNICODE_SUP_MAP[ch]) {
      out += UNICODE_SUP_MAP[ch];
    } else {
      out += ch;
    }
  }
  return out;
}

export function isValidChemicalFormula(token: string): boolean {
  const clean = normalizeUnicodeSubSupInToken(token.trim());
  if (clean.length < 2 || clean.length > 32) return false;
  if (!/[0-9]/.test(clean) && !/\^[+-]/.test(clean)) return false;
  if (/^[0-9]+$/.test(clean)) return false;

  const core = clean.replace(/(?:\^?\{?[0-9]*[+-]\}?)$/, '');
  if (!core || !/^[A-Z(\[]/.test(core)) return false;

  let i = 0;
  let elementCount = 0;
  while (i < core.length) {
    const ch = core[i];
    if (ch === '(' || ch === ')' || ch === '[' || ch === ']' || ch === '·' || ch === '.') {
      i += 1;
      continue;
    }
    if (ch >= '0' && ch <= '9') {
      i += 1;
      continue;
    }
    if (ch >= 'A' && ch <= 'Z') {
      const two = core.slice(i, i + 2);
      if (two.length === 2 && two[1] >= 'a' && two[1] <= 'z' && VALID_ELEMENTS.has(two)) {
        elementCount += 1;
        i += 2;
        continue;
      }
      if (VALID_ELEMENTS.has(ch)) {
        elementCount += 1;
        i += 1;
        continue;
      }
      return false;
    }
    return false;
  }
  return elementCount >= 1;
}

export function chemicalTokenToLatex(token: string): string {
  const clean = normalizeUnicodeSubSupInToken(token.trim());
  const ionMatch = clean.match(/^([A-Za-z0-9()[\].·]+?)(?:\^\{?([0-9]*[+-])\}?|([2-9][+-]))$/);
  const body = ionMatch ? ionMatch[1] : clean;
  const charge = ionMatch ? (ionMatch[2] || ionMatch[3] || '') : '';

  const formattedBody = body.replace(/([A-Za-z)\]])([0-9]+)/g, '$1_{$2}');
  if (charge) {
    return `\\mathrm{${formattedBody}}^{${charge}}`;
  }
  return `\\mathrm{${formattedBody}}`;
}

function preprocessProseAutoMath(prose: string): string {
  if (!prose) return prose;
  let s = prose;

  s = s.replace(
    /\b(véc-tơ|vectơ)(\s+(?:chỉ phương|pháp tuyến|đơn vị|vận tốc|gia tốc|lực|cảm ứng từ|điện trường|độ dịch chuyển))?\s+([A-Z]{2}|[a-zA-Z])(?=\s*(?:=|\(|,|;|\.|\s|$))/gi,
    (_m, kw: string, role: string | undefined, sym: string) => {
      const cmd = sym.length === 2 && sym === sym.toUpperCase() ? `\\overrightarrow{${sym}}` : `\\vec{${sym}}`;
      return `${kw}${role || ''} $${cmd}$`;
    }
  );

  s = s.replace(/(\d*)\s*√\(([^()]+)\)/g, (_m, coef: string, inner: string) => {
    return `$${coef}\\sqrt{${inner}}$`;
  });
  s = s.replace(/(\d*)\s*√(\d+[A-Za-z0-9]*)/g, (_m, coef: string, rad: string) => {
    return `$${coef}\\sqrt{${rad}}$`;
  });

  s = s.replace(
    /\(([0-9A-Za-z+\-*/^\s]+)\)\s*\/\s*\(([0-9A-Za-z+\-*/^\s]+)\)/g,
    (full, num: string, den: string) => {
      if (!/[xyztmnabRr]/i.test(num + den)) return full;
      return `$\\frac{${num.trim()}}{${den.trim()}}$`;
    }
  );

  s = s.replace(
    /(^|[\s(,;:])([A-Z][A-Za-z0-9()[\]₀-₉⁰-⁹⁺⁻^+-]{1,28})(?=$|[\s).,;:?!])/g,
    (full, lead: string, candidate: string) => {
      if (isValidChemicalFormula(candidate)) {
        return `${lead}$${chemicalTokenToLatex(candidate)}$`;
      }
      return full;
    }
  );

  s = s.replace(
    /(^|[\s(,;:=+\-*/])((?:[0-9]*[A-Za-z)\]]|[0-9]+)(?:\s*[\^_]\s*(?:\{[^{}]+\}|-?\d+|[A-Za-z]))+)(?=$|[\s).,;:=+\-*/?!])/g,
    (_m, lead: string, expr: string) => {
      const latexExpr = expr
        .replace(/\^\s*(-?\d+|[A-Za-z])/g, '^{$1}')
        .replace(/_\s*(-?\d+|[A-Za-z])/g, '_{$1}');
      return `${lead}$${latexExpr}$`;
    }
  );

  s = s.replace(
    /(\\(?:frac|sqrt|vec|overrightarrow|int|sum|lim|log|ln|sin|cos|tan|Delta|alpha|beta|gamma|omega|varphi|pi|lambda|mu|Omega|leq|geq|neq|pm|times|cdot|rightarrow|rightleftharpoons)(?:\s*\[[^\]]*\])?(?:\s*\{[^{}]*(?:\{[^{}]*\}[^{}]*)*\})*)/g,
    '$$$1$$'
  );

  return s;
}

export function splitIntoMathSegments(rawText: string): MathSegment[] {
  if (!rawText) return [];
  const explicitRegex = /(\$\$[\s\S]+?\$\$|\\\[[\s\S]+?\\\]|\\\([\s\S]+?\\\)|\$(?!\s)[^$\n]+?(?<!\s)\$|\$[A-Za-z0-9\\][^\n$]*\$)/g;

  const firstPass: MathSegment[] = [];
  let lastIdx = 0;
  for (const match of rawText.matchAll(explicitRegex)) {
    const idx = match.index ?? 0;
    if (idx > lastIdx) {
      firstPass.push({ kind: 'text', content: rawText.slice(lastIdx, idx) });
    }
    const token = match[0];
    if (token.startsWith('$$') && token.endsWith('$$')) {
      firstPass.push({ kind: 'math', content: token.slice(2, -2).trim(), displayMode: true });
    } else if (token.startsWith('\\[') && token.endsWith('\\]')) {
      firstPass.push({ kind: 'math', content: token.slice(2, -2).trim(), displayMode: true });
    } else if (token.startsWith('\\(') && token.endsWith('\\)')) {
      firstPass.push({ kind: 'math', content: token.slice(2, -2).trim(), displayMode: false });
    } else {
      firstPass.push({ kind: 'math', content: token.slice(1, -1).trim(), displayMode: false });
    }
    lastIdx = idx + token.length;
  }
  if (lastIdx < rawText.length) {
    firstPass.push({ kind: 'text', content: rawText.slice(lastIdx) });
  }

  const finalSegments: MathSegment[] = [];
  const inlineDollarRegex = /\$([^$\n]+)\$/g;
  for (const seg of firstPass) {
    if (seg.kind === 'math') {
      finalSegments.push(seg);
      continue;
    }
    const upgraded = preprocessProseAutoMath(seg.content);
    let cursor = 0;
    for (const m of upgraded.matchAll(inlineDollarRegex)) {
      const mIdx = m.index ?? 0;
      if (mIdx > cursor) {
        finalSegments.push({ kind: 'text', content: upgraded.slice(cursor, mIdx) });
      }
      finalSegments.push({ kind: 'math', content: m[1].trim(), displayMode: false });
      cursor = mIdx + m[0].length;
    }
    if (cursor < upgraded.length) {
      finalSegments.push({ kind: 'text', content: upgraded.slice(cursor) });
    }
  }
  return finalSegments;
}

export function renderLatexSegmentHtml(latex: string, displayMode = false): string {
  return katex.renderToString(latex, {
    displayMode,
    throwOnError: false,
    strict: false,
    trust: false,
    output: 'html',
  });
}
