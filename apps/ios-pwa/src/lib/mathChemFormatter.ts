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
  if (/^pH$/i.test(clean)) return true;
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

const GREEK_TO_TEX: Record<string, string> = {
  'Δ': '\\Delta',
  'π': '\\pi',
  'Ω': '\\Omega',
  'α': '\\alpha',
  'β': '\\beta',
  'γ': '\\gamma',
  'ω': '\\omega',
  'φ': '\\varphi',
  'λ': '\\lambda',
  'μ': '\\mu',
  'θ': '\\theta',
};

export function repairCorruptedLatex(raw: string): string {
  if (!raw) return '';
  let s = String(raw);
  // 1. Khôi phục lệnh LaTeX bị JSON decode thành ký tự điều khiển (\f, \t, \b, \r)
  s = s
    .replace(/\f(rac|orall|lat)/g, '\\f$1')
    .replace(/\t(ext|imes|o\b|an\b|heta|au|riangle|frac|extbf|extrm|op)/g, '\\t$1')
    .replace(/\x08(eta|inom|egin|ar|oldsymbol|igg?)/g, '\\b$1')
    .replace(/\r(ightarrow|ightleftharpoons|ight|ho|floor|ceil)/g, '\\r$1');

  // 2. Ghép lại trường hợp \f đã bị chuyển thành xuống dòng giữa biểu thức $...$ trước "rac{"
  s = s.replace(/(\$[^$\n]*?)\s*\r?\n\s*(rac\s*\{)/g, '$1 \\f$2');

  // 3. Khôi phục backslash bị nuốt trong DB cũ (rac{, ext{, imes, ightarrow...)
  s = s
    .replace(/(^|[^\\A-Za-z])rac(?=\s*\{)/g, '$1\\frac')
    .replace(/(^|[^\\A-Za-z])ext(?=\s*\{)/g, '$1\\text')
    .replace(/(^|[^\\A-Za-z])imes(?=\s*[\dA-Za-z(\\-])/g, '$1\\times ')
    .replace(/(\d)\s*imes(?=\s*\d)/g, '$1 \\times ')
    .replace(/(^|[^\\A-Za-z])ightarrow\b/g, '$1\\rightarrow')
    .replace(/(^|[^\\A-Za-z])ightleftharpoons\b/g, '$1\\rightleftharpoons');

  return s;
}

export function splitExplanationSteps(rawVal: unknown): string[] {
  const source = Array.isArray(rawVal) ? rawVal : [rawVal];
  const lines: string[] = [];
  for (const item of source) {
    let s = repairCorruptedLatex(String(item ?? '')).trim();
    if (!s) continue;
    s = s
      .replace(/([.!?;])\s*,?\s*(?=Bước\s*\d+\s*[:.)])/gi, '$1\n')
      .replace(/\s+\|\s+(?=(?:Mệnh\s*đề\s*)?[a-d]\)|Bước\s*\d+)/gi, '\n')
      .replace(/([.!?])\s+(?=[a-d]\)\s*(?:Đúng|Sai|\[))/gi, '$1\n');
    for (const ln of s.split(/\r?\n/)) {
      const clean = ln.replace(/[^\S\n]{2,}/g, ' ').trim().replace(/^,\s*/, '');
      if (clean) lines.push(clean);
    }
  }
  return lines;
}

function preprocessSingleLineAutoMath(prose: string): string {
  if (!prose) return prose;
  const trimmed = prose.trim();
  const optFrac = trimmed.match(
    /^([A-E]\.\s*)?(-?(?:[0-9]+|[0-9]*[a-zA-Z]))\s*\/\s*([0-9]+|[0-9]*[a-zA-Z])$/
  );
  if (optFrac) {
    const prefix = optFrac[1] || '';
    const rawNum = optFrac[2];
    const rawDen = optFrac[3];
    const sign = rawNum.startsWith('-') ? '-' : '';
    const cleanNum = rawNum.startsWith('-') ? rawNum.slice(1) : rawNum;
    return `${prefix}$${sign}\\frac{${cleanNum}}{${rawDen}}$`;
  }

  let s = prose;

  const protectedBlocks: string[] = [];
  const protect = (tex: string): string => {
    const idx = protectedBlocks.length;
    protectedBlocks.push(tex);
    return `\uE000${idx}\uE001`;
  };

  // Chuẩn hóa ký tự mũi tên kết hợp U+20D7 (n⃗) sang lệnh LaTeX \vec{n} để KaTeX không vẽ ô vuông.
  s = s.replace(/([A-Za-z])\u20D7/g, (_m, sym: string) => protect(`\\vec{${sym}}`));
  // Chuẩn hóa chữ Hy Lạp viết bằng ASCII (alpha, beta, gamma, omega) trong ngữ cảnh toán/lý.
  s = s.replace(/\b(alpha|beta|gamma|omega)\b/g, (_m, name: string) => protect(`\\${name}`));

  s = s.replace(
    /(\\(?:frac|dfrac|tfrac|sqrt|vec|overrightarrow|int|sum|lim|log|ln|sin|cos|tan|Delta|delta|alpha|beta|gamma|omega|varphi|theta|pi|lambda|mu|Omega|leq|le|geq|ge|neq|ne|approx|pm|times|cdot|rightarrow|Rightarrow|Leftrightarrow|to|rightleftharpoons|perp|parallel|triangle|angle|widehat|infty|in|notin|forall|exists|mathbb|text|mathrm|mathbf|lfloor|rfloor)(?:\s*\[[^\]]*\])?(?:\s*\{[^{}]*(?:\{[^{}]*\}[^{}]*)*\})*)/g,
    (_m, expr: string) => protect(expr)
  );

  // Số viết chuẩn khoa học: 3.10^8, 3·10^8, 2,5.10^-4, 6,02·10^{23}
  s = s.replace(
    /(\d+(?:[.,]\d+)?)\s*[.·×]\s*10\s*\^\s*(?:\{([^{}]+)\}|(-?\d+))/g,
    (_m, mantissa: string, bracedExp: string | undefined, plainExp: string | undefined) => {
      const mClean = mantissa.replace(',', '{,}');
      const eClean = bracedExp ?? plainExp ?? '0';
      return protect(`${mClean} \\cdot 10^{${eClean}}`);
    }
  );

  // Véc-tơ kèm hoặc không kèm tọa độ: "véc-tơ chỉ phương u = (1; -2; 2)"
  s = s.replace(
    /\b(véc-tơ|vectơ)(\s+(?:chỉ phương|pháp tuyến|đơn vị|vận tốc|gia tốc|lực|cảm ứng từ|điện trường|độ dịch chuyển))?\s+([A-Z]{2}|[a-zA-Z])(\s*=\s*\(\s*-?\d+(?:[.,]\d+)?(?:\s*;\s*-?\d+(?:[.,]\d+)?){1,2}\s*\))?(?=\s*(?:=|\(|,|;|\.|\s|$))/gi,
    (_m, kw: string, role: string | undefined, sym: string, rawTuple: string | undefined) => {
      const cmd =
        sym.length === 2 && sym === sym.toUpperCase()
          ? `\\overrightarrow{${sym}}`
          : `\\vec{${sym}}`;
      if (rawTuple && rawTuple.trim()) {
        const inner = rawTuple
          .slice(rawTuple.indexOf('(') + 1, rawTuple.lastIndexOf(')'))
          .split(';')
          .map((c) => c.trim().replace(',', '{,}'))
          .join(';\\,');
        return `${kw}${role || ''} ${protect(`${cmd} = (${inner})`)}`;
      }
      return `${kw}${role || ''} ${protect(cmd)}`;
    }
  );

  // Tọa độ điểm M(1; 2; 3), A(2; 1; 5), I(-2; 3) & hệ mặt phẳng (Oxy), (Oyz), (Oxz)
  s = s.replace(
    /\b([A-Z])\s*\(\s*(-?\d+(?:[.,]\d+)?(?:\s*;\s*-?\d+(?:[.,]\d+)?){1,2})\s*\)/g,
    (_m, pt: string, coordsRaw: string) => {
      const coords = coordsRaw
        .split(';')
        .map((c) => c.trim().replace(',', '{,}'))
        .join(';\\,');
      return protect(`${pt}(${coords})`);
    }
  );
  s = s.replace(/\((Oxy|Oyz|Oxz|Oxyz)\)/g, (_m, pl: string) => protect(`(${pl})`));

  // Ký hiệu hình học: △ABC, ∠ABC, SA ⊥ (ABCD), d ∥ (P), 60°, |v|
  s = s.replace(/[△∆]\s*([A-Z]{3})\b/g, (_m, tri: string) => protect(`\\triangle ${tri}`));
  s = s.replace(/∠\s*([A-Z]{3})\b/g, (_m, ang: string) => protect(`\\widehat{${ang}}`));
  s = s.replace(
    /\b([A-Z]{1,2}|\([A-Z]{3,4}\))\s*([⊥∥])\s*([A-Z]{1,2}|\([A-Z]{3,4}\))/g,
    (_m, lhs: string, op: string, rhs: string) =>
      protect(`${lhs} ${op === '⊥' ? '\\perp' : '\\parallel'} ${rhs}`)
  );
  s = s.replace(/(\d+(?:[.,]\d+)?)\s*°(?!\s*[CFK]\b)/g, (_m, deg: string) =>
    protect(`${deg.replace(',', '{,}')}^{\\circ}`)
  );
  s = s.replace(/(^|[\s(=+\-])\|([A-Za-z0-9+\-*/^ ]{1,12})\|(?=$|[\s).,;=+\-?!])/g, (_m, lead: string, inner: string) =>
    `${lead}${protect(`|${inner.trim()}|`)}`
  );

  // Phân số sau dấu "=" (không phải số đếm đời thường): "= -3/5"
  s = s.replace(
    /(=\s*)(-?\d+)\s*\/\s*(\d+)(?!\s*(?:câu|ý|ngày|sáng|người|vé|điểm|vững|lỗi|phút|giờ|thành|bạn)\b)/g,
    (_m, eq: string, rawNum: string, rawDen: string) => {
      const sign = rawNum.startsWith('-') ? '-' : '';
      const cleanNum = rawNum.startsWith('-') ? rawNum.slice(1) : rawNum;
      return `${eq}${protect(`${sign}\\frac{${cleanNum}}{${rawDen}}`)}`;
    }
  );

  const normalizeInnerToTex = (expr: string): string => {
    const supMap: Record<string, string> = {
      '⁰': '0', '¹': '1', '²': '2', '³': '3', '⁴': '4',
      '⁵': '5', '⁶': '6', '⁷': '7', '⁸': '8', '⁹': '9',
      '⁺': '+', '⁻': '-', 'ⁿ': 'n',
    };
    const subMap: Record<string, string> = {
      '₀': '0', '₁': '1', '₂': '2', '₃': '3', '₄': '4',
      '₅': '5', '₆': '6', '₇': '7', '₈': '8', '₉': '9',
      'ₙ': 'n', 'ₓ': 'x',
    };
    let out = expr.trim();
    out = out.replace(/[⁰¹²³⁴⁵⁶⁷⁸⁹⁺⁻ⁿ]+/g, (seq) => {
      const mapped = Array.from(seq).map((ch) => supMap[ch] ?? ch).join('');
      return `^{${mapped}}`;
    });
    out = out.replace(/[₀₁₂₃₄₅₆₇₈₉ₙₓ]+/g, (seq) => {
      const mapped = Array.from(seq).map((ch) => subMap[ch] ?? ch).join('');
      return `_{${mapped}}`;
    });
    out = out.replace(/(\d*)\s*\*?\s*(?:√|\bcăn|\bsqrt)\(([^()\n]+)\)/gi, (_m, c: string, inn: string) =>
      `${c}\\sqrt{${inn.trim()}}`
    );
    out = out.replace(/(\d*)\s*√(\d+[A-Za-z0-9]*)/g, (_m, c: string, rad: string) =>
      `${c}\\sqrt{${rad}}`
    );
    out = out.replace(
      /\blog(?:_?\{([0-9A-Za-z]+)\}|_?([0-9A-Za-z]+))\(([^()\n]+)\)/g,
      (_m, b1: string | undefined, b2: string | undefined, a: string) =>
        `\\log_{${b1 || b2}}(${a})`
    );
    return out
      .replace(/\+∞/g, '+\\infty')
      .replace(/-∞/g, '-\\infty')
      .replace(/∞/g, '\\infty');
  };

  s = s.replace(
    /\blim\s*\(\s*([A-Za-z])\s*(?:→|->)\s*([^()\n]+)\)/gi,
    (_m, v: string, target: string) => protect(`\\lim_{${v} \\to ${normalizeInnerToTex(target)}}`)
  );

  s = s.replace(
    /\[([^\[\]\n]{2,56})\]\s*\/\s*\(([^()\n]{2,44})\)/g,
    (_m, num: string, den: string) =>
      protect(`\\frac{${normalizeInnerToTex(num)}}{${normalizeInnerToTex(den)}}`)
  );

  s = s.replace(/⌊([^⌊⌋\n]+)⌋/g, (_m, inn: string) =>
    protect(`\\lfloor ${normalizeInnerToTex(inn)} \\rfloor`)
  );
  s = s.replace(/\bfloor\(([^()\n]+(?:\([^()\n]*\)[^()\n]*)*)\)/gi, (_m, inn: string) =>
    protect(`\\lfloor ${normalizeInnerToTex(inn)} \\rfloor`)
  );

  s = s.replace(/(\d*)\s*\*?\s*(?:√|\bcăn|\bsqrt)\(([^()\n]+)\)/gi, (_m, coef: string, inner: string) =>
    protect(`${coef}\\sqrt{${normalizeInnerToTex(inner)}}`)
  );
  s = s.replace(/(\d*)\s*√(\d+[A-Za-z0-9]*)/g, (_m, coef: string, rad: string) =>
    protect(`${coef}\\sqrt{${rad}}`)
  );

  s = s.replace(
    /\(([0-9A-Za-z+\-*/^\s⁰¹²³⁴⁵⁶⁷⁸⁹]+)\)\s*\/\s*\(([0-9A-Za-z+\-*/^\s⁰¹²³⁴⁵⁶⁷⁸⁹]+)\)/g,
    (full, num: string, den: string) => {
      if (!/[xyztmnabRr]/i.test(num + den)) return full;
      return protect(`\\frac{${normalizeInnerToTex(num)}}{${normalizeInnerToTex(den)}}`);
    }
  );

  // Hệ số phân số đứng trước biểu thức Toán/Hy Lạp: (1/3)πR²h, (1/2)·AB·BC, (π/2)
  s = s.replace(
    /\(\s*(\d+|π)\s*\/\s*(\d+)\s*\)(?=\s*[·×*πΔA-Za-z(])/g,
    (_m, num: string, den: string) =>
      protect(`\\frac{${num === 'π' ? '\\pi' : num}}{${den}}`)
  );

  // Chỉ số dưới tiếng Việt hoặc nhiều ký tự: V_trụ, V_nón, y_CT, S_ABC, S_đáy, E°_pin
  s = s.replace(
    /(^|[\s(,;:=+\-*/])([A-Za-zΔ])(°?)_([A-Za-zÀ-ỹ0-9]{2,12})(?=$|[\s).,;:=+\-*/?!])/g,
    (_m, lead: string, sym: string, deg: string, sub: string) => {
      const baseTex = sym === 'Δ' ? '\\Delta' : sym;
      const supPart = deg ? '^{\\circ}' : '';
      const subTex = /^[A-Z0-9]+$/.test(sub) ? `\\mathrm{${sub}}` : `\\text{${sub}}`;
      return `${lead}${protect(`${baseTex}${supPart}_{${subTex}}`)}`;
    }
  );

  // Chuỗi biến kèm số mũ/chỉ số Unicode & chữ Hy Lạp dính liền: πR²h, 3x², u₁, Q₃, s²
  s = s.replace(
    /(^|[\s(,;:=+\-*/])(\d*π?[A-Za-z][A-Za-z0-9⁰¹²³⁴⁵⁶⁷⁸⁹₀₁₂₃₄₅₆₇₈₉]*[⁰¹²³⁴⁵⁶⁷⁸⁹₀₁₂₃₄₅₆₇₈₉][A-Za-z0-9⁰¹²³⁴⁵⁶⁷⁸⁹₀₁₂₃₄₅₆₇₈₉]*)(?=$|[\s).,;:=+\-*/?!])/g,
    (full, lead: string, tok: string) => {
      if (isValidChemicalFormula(tok)) return full;
      const texTok = normalizeInnerToTex(tok).replace(/π/g, '\\pi ');
      return `${lead}${protect(texTok)}`;
    }
  );

  s = s.replace(
    /\blog(?:_?([0-9A-Za-z]+)|([₀₁₂₃₄₅₆₇₈₉]))\(([^()\n]+)\)/g,
    (_m, b1: string | undefined, b2: string | undefined, arg: string) => {
      const base = b1 ?? normalizeInnerToTex(b2 || '2').replace(/[_^{}]/g, '');
      return protect(`\\log_{${base}}(${normalizeInnerToTex(arg)})`);
    }
  );

  s = s.replace(
    /(^|[\s(,;:])([A-Z][A-Za-z0-9()[\]₀-₉⁰-⁹⁺⁻^+-]{1,28})(?=$|[\s).,;:?!])/g,
    (full, lead: string, candidate: string) => {
      if (isValidChemicalFormula(candidate)) {
        return `${lead}${protect(chemicalTokenToLatex(candidate))}`;
      }
      return full;
    }
  );

  // Đạo hàm dạng P'(x), f''(x)
  s = s.replace(
    /(^|[\s(,;:=+\-*/])([A-Za-z]['′]{1,2}\s*\([a-zA-Z0-9,\s]+\))(?=$|[\s).,;:=+\-*/?!])/g,
    (_m, lead: string, expr: string) => `${lead}${protect(expr.replace(/′/g, "'"))}`
  );

  s = s.replace(
    /(^|[\s(,;:=+\-*/])((?:[0-9]*[A-Za-z)\]]|[0-9]+)(?:\s*[\^_]\s*(?:\{[^{}]+\}|-?\d+|[A-Za-z]))+)(?=$|[\s).,;:=+\-*/?!])/g,
    (_m, lead: string, expr: string) => {
      const latexExpr = expr
        .replace(/\^\s*(-?\d+|[A-Za-z])/g, '^{$1}')
        .replace(/_\s*(-?\d+|[A-Za-z])/g, '_{$1}');
      return `${lead}${protect(latexExpr)}`;
    }
  );

  // Chữ cái Hy Lạp độc lập: Δ, π, Ω, α, β, γ, ω, φ, λ, μ, θ
  s = s.replace(
    /(^|[\s(,;:=+\-*/0-9])([ΔπΩαβγωφλμθ])(?=$|[\s).,;:=+\-*/?!])/g,
    (full, lead: string, gr: string) => {
      const texSym = GREEK_TO_TEX[gr];
      return texSym ? `${lead}${protect(texSym)}` : full;
    }
  );

  return s.replace(/\uE000(\d+)\uE001/g, (_m, idxStr: string) => `$${protectedBlocks[Number(idxStr)]}$`);
}

export function preprocessProseAutoMath(prose: string): string {
  if (!prose) return prose;
  if (!prose.includes('\n')) return preprocessSingleLineAutoMath(prose);
  return prose
    .split('\n')
    .map((line) => preprocessSingleLineAutoMath(line))
    .join('\n');
}

export function splitIntoMathSegments(rawText: string): MathSegment[] {
  if (!rawText) return [];
  const repaired = repairCorruptedLatex(rawText);
  const explicitRegex = /(\$\$[\s\S]+?\$\$|\\\[[\s\S]+?\\\]|\\\([\s\S]+?\\\)|\$(?!\s)[^$\n]+?(?<!\s)\$|\$[A-Za-z0-9\\][^\n$]*\$)/g;

  const firstPass: MathSegment[] = [];
  let lastIdx = 0;
  for (const match of repaired.matchAll(explicitRegex)) {
    const idx = match.index ?? 0;
    if (idx > lastIdx) {
      firstPass.push({ kind: 'text', content: repaired.slice(lastIdx, idx) });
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
  if (lastIdx < repaired.length) {
    firstPass.push({ kind: 'text', content: repaired.slice(lastIdx) });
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
