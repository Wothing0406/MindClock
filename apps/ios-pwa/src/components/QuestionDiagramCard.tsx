import React from 'react';
import { ChallengeQuestion, QuestionDiagramSpec } from '../types';
import { MathText } from './MathText';

interface QuestionDiagramCardProps {
  question: ChallengeQuestion;
  diagramSpec?: QuestionDiagramSpec | null;
}

interface OxyzPoint {
  name: string;
  x: number;
  y: number;
  z: number;
  label?: string;
  tex?: string;
}

interface BarDatum {
  label: string;
  labelTex?: string;
  value: number;
}

function toInlineTex(raw: string): string {
  const txt = String(raw || '').trim();
  if (!txt) return '';
  if (txt.startsWith('$') && txt.endsWith('$')) return txt;
  let tex = txt
    .replace(/(\d+(?:[.,]\d+)?)\s*√\s*\(([^)]+)\)/g, '$1\\sqrt{$2}')
    .replace(/([a-zA-Z0-9]*)\s*√\s*([a-zA-Z0-9]+)/g, '$1\\sqrt{$2}')
    .replace(/π/g, '\\pi ')
    .replace(/²/g, '^2')
    .replace(/³/g, '^3')
    .replace(/₀/g, '_0')
    .replace(/₁/g, '_1')
    .replace(/₂/g, '_2')
    .replace(/₃/g, '_3')
    .replace(/⊥/g, '\\perp ')
    .replace(/∞/g, '\\infty')
    .replace(/ω/g, '\\omega ')
    .replace(/;/g, ';\\,');
  tex = tex.replace(/\s*(m\^2|cm\^2|m\^3|cm\^3|m|cm|dm|rad\/s)\b/g, (_m, u: string) => {
    if (u.includes('^')) {
      const [base, exp] = u.split('^');
      return `\\text{ ${base}}^${exp}`;
    }
    return `\\text{ ${u}}`;
  });
  return `$${tex.trim()}$`;
}

function formatTexPinContent(raw: string): string {
  const txt = String(raw || '').trim();
  if (!txt) return '';
  if (txt.includes('$')) {
    const dollarCount = (txt.match(/(?<!\\)\$/g) || []).length;
    if (dollarCount >= 2 && dollarCount % 2 === 0) return txt;
  }
  return toInlineTex(txt);
}

function stripTrailingPunct(raw: string): string {
  return String(raw || '').trim().replace(/[,.;:!?]+$/g, '').trim();
}

function normalizeSubjectCode(subjectCode?: string): string {
  const s = (subjectCode || '').trim().toUpperCase();
  if (s === 'VAT_LI') return 'VAT_LY';
  if (s === 'DIA_LI') return 'DIA_LY';
  if (s === 'GDCD') return 'GDKT_PL';
  return s;
}

function parseCoeffValue(raw?: string | null, defaultOne = false): number {
  if (raw === undefined || raw === null) return defaultOne ? 1 : 0;
  let s = String(raw)
    .trim()
    .replace(/\s+/g, '')
    .replace(/−/g, '-')
    .replace(/,/g, '.')
    .replace(/\\dfrac/g, '\\frac');
  if (!s || s === '+') return defaultOne ? 1 : 0;
  if (s === '-') return defaultOne ? -1 : 0;
  const fracM = s.match(/^([-+]?)\\frac\{([-+]?\d+(?:\.\d+)?)\}\{([-+]?\d+(?:\.\d+)?)\}$/);
  if (fracM) {
    const sign = fracM[1] === '-' ? -1 : 1;
    const num = Number(fracM[2]);
    const den = Number(fracM[3]);
    if (Number.isFinite(num) && Number.isFinite(den) && Math.abs(den) > 1e-9) {
      return sign * (num / den);
    }
  }
  const slashM = s.match(/^([-+]?\d+(?:\.\d+)?)\/([-+]?\d+(?:\.\d+)?)$/);
  if (slashM) {
    const num = Number(slashM[1]);
    const den = Number(slashM[2]);
    if (Number.isFinite(num) && Number.isFinite(den) && Math.abs(den) > 1e-9) {
      return num / den;
    }
  }
  const v = Number(s);
  return Number.isFinite(v) ? v : defaultOne ? 1 : 0;
}

function parsePhaseRadians(argRaw: string): { phaseRad: number; phaseTex: string } {
  const compact = String(argRaw || '')
    .replace(/\s+/g, '')
    .replace(/\$/g, '')
    .replace(/−/g, '-')
    .replace(/\\dfrac/g, '\\frac')
    .replace(/π/g, '\\pi');
  // Match trailing phase term after t, e.g. 10\pit+\frac{\pi}{3} or 4\pit-\pi/6 or 2\pit+\pi
  const afterT = compact.match(/t([+-].+)$/i);
  if (!afterT) return { phaseRad: 0, phaseTex: '' };
  const p = afterT[1];
  const fPi = p.match(/^([-+])\\frac\{(\d*(?:\.\d+)?)\\pi\}\{(\d+(?:\.\d+)?)\}$/);
  if (fPi) {
    const sign = fPi[1] === '-' ? -1 : 1;
    const num = fPi[2] ? Number(fPi[2]) : 1;
    const den = Number(fPi[3]);
    if (den > 0) {
      const kStr = num === 1 ? '' : String(num);
      return {
        phaseRad: sign * (num / den) * Math.PI,
        phaseTex: `${fPi[1] === '-' ? '-' : ''}\\frac{${kStr}\\pi}{${den}}`,
      };
    }
  }
  const fPi2 = p.match(/^([-+])\\frac\{\\pi\}\{(\d+(?:\.\d+)?)\}$/);
  if (fPi2) {
    const sign = fPi2[1] === '-' ? -1 : 1;
    const den = Number(fPi2[2]);
    if (den > 0) {
      return {
        phaseRad: sign * (Math.PI / den),
        phaseTex: `${fPi2[1] === '-' ? '-' : ''}\\frac{\\pi}{${den}}`,
      };
    }
  }
  const sPi = p.match(/^([-+])(\d*(?:\.\d+)?)\\pi(?:\/(\d+(?:\.\d+)?))?$/);
  if (sPi) {
    const sign = sPi[1] === '-' ? -1 : 1;
    const num = sPi[2] ? Number(sPi[2]) : 1;
    const den = sPi[3] ? Number(sPi[3]) : 1;
    if (den > 0) {
      const kStr = num === 1 ? '' : String(num);
      const tex =
        den === 1
          ? `${fNumSign(sign)}${kStr}\\pi`
          : `${fNumSign(sign)}\\frac{${kStr}\\pi}{${den}}`;
      return { phaseRad: sign * (num / den) * Math.PI, phaseTex: tex };
    }
  }
  return { phaseRad: 0, phaseTex: '' };
}

function fNumSign(sign: number): string {
  return sign < 0 ? '-' : '';
}

function formatNumClean(n: number): string {
  const rounded = Math.round(n * 100) / 100;
  return Object.is(rounded, -0) ? '0' : String(rounded);
}

function parseElectrochemPairs(raw: string): Array<{ metal: string; potential: number }> {
  const cleaned = raw
    .replace(/−/g, '-')
    .replace(/\{,\}/g, '.')
    .replace(/\\text\{([^}]*)\}/g, '$1')
    .replace(/\\mathrm\{([^}]*)\}/g, '$1')
    .replace(/\^\{\s*\\circ\s*\}|\^\\circ|°/g, '°')
    .replace(/\$/g, '');
  const out: Array<{ metal: string; potential: number }> = [];
  const seen = new Set<string>();
  const pushPair = (metal: string, valRaw: string) => {
    const pot = Number(valRaw.replace(/,/g, '.'));
    if (!Number.isFinite(pot)) return;
    if (seen.has(metal)) return;
    seen.add(metal);
    out.push({ metal, potential: pot });
  };
  // Pattern 1: E°(Cu²⁺/Cu) = +0,34 V or E°(Zn^{2+}/Zn) = -0.76 V
  for (const m of cleaned.matchAll(/E°?\s*\(\s*([A-Z][a-z]?)[^)]*\/\s*[A-Z][a-z]?\s*\)\s*=\s*([+\-]?\d+(?:[.,]\d+)?)\s*V/g)) {
    pushPair(m[1], m[2]);
  }
  // Pattern 2: E°_Zn2+/Zn = -0,76 V or E°_{Zn²⁺/Zn} = -0.76 V
  for (const m of cleaned.matchAll(/E°?\s*_\{?\s*([A-Z][a-z]?)(?:\^?\{?\d*[+⁺]?\}?)?\s*\/\s*[A-Z][a-z]?\s*\}?\s*=\s*([+\-]?\d+(?:[.,]\d+)?)\s*V/g)) {
    pushPair(m[1], m[2]);
  }
  return out;
}

const PHYSICS_ONLY_DIAGRAM_KINDS = new Set([
  'pv_diagram',
  'heating_curve',
  'magnetic_loop',
  'wave_circuit',
  'harmonic_wave',
  'rlc_vector_diagram',
  'dc_circuit',
]);

const CHEM_ONLY_DIAGRAM_KINDS = new Set(['electrochem_cell', 'chem_reaction_card']);

const MATH_ONLY_DIAGRAM_KINDS = new Set([
  'cylinder_cone',
  'space_pyramid',
  'space_oxyz',
  'function_graph',
  'variation_table',
  'integral_area',
  'shaded_region',
  'solid_cross_section',
]);

const SUPPORTED_DIAGRAM_KINDS = new Set([
  ...PHYSICS_ONLY_DIAGRAM_KINDS,
  ...CHEM_ONLY_DIAGRAM_KINDS,
  ...MATH_ONLY_DIAGRAM_KINDS,
  'three_phase_circuit',
  'ph_scale_bar',
  'bar_chart',
]);

function isDiagramAllowedForSubject(kind: string, subjectCode?: string): boolean {
  if (!SUPPORTED_DIAGRAM_KINDS.has(kind)) return false;
  const subj = normalizeSubjectCode(subjectCode);
  if (!subj) return true;
  if (PHYSICS_ONLY_DIAGRAM_KINDS.has(kind)) return subj === 'VAT_LY';
  if (CHEM_ONLY_DIAGRAM_KINDS.has(kind)) return subj === 'HOA_HOC';
  if (MATH_ONLY_DIAGRAM_KINDS.has(kind)) return subj === 'TOAN';
  if (kind === 'three_phase_circuit') return subj === 'CONG_NGHE_CN' || subj === 'VAT_LY';
  if (kind === 'ph_scale_bar') return subj === 'CONG_NGHE_NN' || subj === 'HOA_HOC' || subj === 'SINH_HOC';
  if (kind === 'bar_chart') {
    return ['TOAN', 'DIA_LY', 'LICH_SU', 'GDKT_PL', 'SINH_HOC', 'CONG_NGHE_NN', 'CONG_NGHE_CN'].includes(subj);
  }
  return false;
}

function hasUsableDiagramParams(spec: QuestionDiagramSpec): boolean {
  const params = spec.params && typeof spec.params === 'object' ? (spec.params as Record<string, unknown>) : null;
  if (!params || Object.keys(params).length === 0) return false;
  switch (spec.kind) {
    case 'space_oxyz':
      return Array.isArray(params.points) && params.points.length > 0;
    case 'bar_chart':
      return Array.isArray(params.bars) && params.bars.length > 0;
    case 'chem_reaction_card':
      return Boolean(params.reactantsTex || params.productsTex);
    case 'ph_scale_bar': {
      const v = Number(params.phValue);
      return Number.isFinite(v) && v >= 0 && v <= 14;
    }
    case 'electrochem_cell':
      return Boolean(params.anodeMetal && params.cathodeMetal && Number.isFinite(Number(params.anodePot)) && Number.isFinite(Number(params.cathodePot)));
    default:
      return true;
  }
}

function extractVerifiedSpecFromPromptOnly(
  promptRaw: string,
  subjectCode?: string
): QuestionDiagramSpec | null {
  const raw = (promptRaw || '').trim();
  if (!raw) return null;
  const low = raw.toLowerCase();
  const subj = normalizeSubjectCode(subjectCode);
  const allowSubject = (...allowed: string[]) => !subj || allowed.includes(subj);

  // 0. Mạch điện 3 pha (CONG_NGHE_CN / VAT_LY) & Thang pH (CONG_NGHE_NN / HOA_HOC / SINH_HOC)
  if (
    allowSubject('CONG_NGHE_CN', 'VAT_LY') &&
    (low.includes('3 pha') || low.includes('ba pha')) &&
    (low.includes('sao') || low.includes('tam giác') || low.includes('điện áp dây') || low.includes('điện áp pha') || /\bu_?d\b/i.test(raw) || /\bu_?p\b/i.test(raw))
  ) {
    const conn = low.includes('tam giác') && !low.includes('nối sao') ? 'delta' : 'star';
    const uM = raw.match(/(?:U_?d|điện áp dây)\s*(?:=|bằng|là)?\s*(\d+(?:[.,]\d+)?)\s*V/i);
    const uVal = uM ? uM[1].replace(',', '.') : '';
    return {
      kind: 'three_phase_circuit',
      titleVi: conn === 'delta' ? 'Mạch điện 3 pha nối tam giác ($\\Delta$)' : 'Mạch điện 3 pha nối sao ($Y$)',
      params: {
        connection: conn,
        lineVoltageTex: uVal ? `$U_d = ${uVal}\\text{ V}$` : '$U_d$',
        phaseVoltageTex: conn === 'delta' ? '$U_p = U_d$' : '$U_p = U_d / \\sqrt{3}$',
      },
    };
  }
  const phM = raw.match(/\bpH\s*(?:=|≈|khoảng|là|ở\s*mức)?\s*(\d+(?:[.,]\d+)?)/i);
  if (
    allowSubject('CONG_NGHE_NN', 'HOA_HOC', 'SINH_HOC') &&
    phM &&
    (low.includes('đất') ||
      low.includes('chua') ||
      low.includes('ao nuôi') ||
      low.includes('thủy sản') ||
      low.includes('vôi') ||
      low.includes('dung dịch') ||
      low.includes('axit') ||
      low.includes('acid') ||
      low.includes('bazơ') ||
      low.includes('base') ||
      low.includes('chuẩn độ') ||
      low.includes('thang ph'))
  ) {
    const phVal = Number(phM[1].replace(',', '.'));
    if (Number.isFinite(phVal) && phVal >= 0 && phVal <= 14) {
      return {
        kind: 'ph_scale_bar',
        titleVi: `Thang pH môi trường (mốc $${formatNumClean(phVal)}$)`,
        params: {
          phValue: phVal,
          zoneLabelVi: phVal < 5.5 ? 'Chua' : phVal <= 7.5 ? 'Trung tính' : 'Kiềm',
          markerTex: `$\\text{pH} = ${formatNumClean(phVal)}$`,
        },
      };
    }
  }

  // 0b. Vật lí — pv_diagram, heating_curve, magnetic_loop, harmonic_wave, rlc_vector_diagram, dc_circuit, wave_circuit
  if (
    allowSubject('VAT_LY') &&
    (low.includes('đẳng nhiệt') || low.includes('đẳng tích') || low.includes('đẳng áp') || low.includes('boyle') || low.includes('charles')) &&
    (low.includes('khí') || low.includes('áp suất') || low.includes('thể tích'))
  ) {
    const proc =
      low.includes('đẳng nhiệt') || low.includes('boyle')
        ? 'isothermal'
        : low.includes('đẳng tích') || low.includes('charles')
          ? 'isochoric'
          : 'isobaric';
    const pMatches = [...raw.matchAll(/(\d+(?:[.,]\d+)?)\s*(atm|kPa|MPa|Pa)\b/gi)];
    const vMatches = [...raw.matchAll(/(\d+(?:[.,]\d+)?)\s*(L|lít|m³|m3)\b/gi)];
    const tCMatches = [...raw.matchAll(/(-?\d+(?:[.,]\d+)?)\s*°\s*C/g)];
    const tKMatches = [...raw.matchAll(/(\d+(?:[.,]\d+)?)\s*K\b/g)];
    const hasEnough =
      (pMatches.length > 0 && vMatches.length > 0) ||
      pMatches.length >= 2 ||
      vMatches.length >= 2 ||
      tCMatches.length >= 2 ||
      tKMatches.length >= 2 ||
      (tCMatches.length > 0 && tKMatches.length > 0);
    if (hasEnough) {
      const p1 = pMatches[0] ? Number(pMatches[0][1].replace(',', '.')) : null;
      const p2 = pMatches[1] ? Number(pMatches[1][1].replace(',', '.')) : null;
      const v1 = vMatches[0] ? Number(vMatches[0][1].replace(',', '.')) : null;
      const v2 = vMatches[1] ? Number(vMatches[1][1].replace(',', '.')) : null;
      const t1K = tCMatches[0]
        ? Number(tCMatches[0][1].replace(',', '.')) + 273
        : tKMatches[0]
          ? Number(tKMatches[0][1].replace(',', '.'))
          : null;
      const t2K = tCMatches[1]
        ? Number(tCMatches[1][1].replace(',', '.')) + 273
        : tKMatches.length >= 2 || (tCMatches.length > 0 && tKMatches.length > 0)
          ? Number(tKMatches[tKMatches.length - 1][1].replace(',', '.'))
          : null;
      const askP2 = low.includes('áp suất sau') || low.includes('áp suất p₂') || low.includes('p₂ bằng') || low.includes('p2 bằng');
      const askV2 = low.includes('thể tích sau') || low.includes('thể tích v₂') || low.includes('v₂ bằng') || low.includes('v2 bằng');
      const lbl = proc === 'isothermal' ? 'Đẳng nhiệt' : proc === 'isochoric' ? 'Đẳng tích' : 'Đẳng áp';
      return {
        kind: 'pv_diagram',
        titleVi: `Giản đồ p–V (${lbl})`,
        params: {
          process: proc,
          p1,
          p2,
          pUnit: pMatches[0] ? pMatches[0][2] : 'atm',
          v1,
          v2,
          vUnit: vMatches[0] && !vMatches[0][2].toLowerCase().startsWith('l') ? 'm³' : 'L',
          t1K: t1K !== null ? Math.round(t1K) : null,
          t2K: t2K !== null ? Math.round(t2K) : null,
          askP2,
          askV2,
        },
      };
    }
  }

  if (
    allowSubject('VAT_LY') &&
    (low.includes('nhiệt dung riêng') ||
      low.includes('nhiệt nóng chảy') ||
      low.includes('nhiệt hóa hơi') ||
      ((low.includes('đun nóng') || low.includes('hóa hơi') || low.includes('nóng chảy')) &&
        /°\s*C/i.test(raw)))
  ) {
    const tMs = [...raw.matchAll(/(-?\d+(?:[.,]\d+)?)\s*°\s*C/g)].map((m) => Number(m[1].replace(',', '.')));
    const mMs = [...raw.matchAll(/(\d+(?:[.,]\d+)?)\s*(kg|g|gam)\b/gi)];
    if (
      tMs.length >= 2 ||
      (tMs.length >= 1 && (low.includes('nhiệt dung riêng') || low.includes('nhiệt hóa hơi') || low.includes('nhiệt nóng chảy')))
    ) {
      const tStart = tMs[0];
      const hasBoil = low.includes('hóa hơi') || low.includes('sôi');
      const tEnd = tMs.length >= 2 ? tMs[1] : hasBoil ? 100 : null;
      let mKg: number | null = null;
      if (mMs[0]) {
        const mv = Number(mMs[0][1].replace(',', '.'));
        mKg = Number((mMs[0][2].toLowerCase().startsWith('g') ? mv / 1000 : mv).toFixed(3));
      }
      if (tEnd !== null) {
        return {
          kind: 'heating_curve',
          titleVi: 'Đường cong nhiệt độ theo nhiệt lượng (T–Q)',
          params: {
            tStart,
            tEnd,
            mKg,
            hasBoiling: hasBoil,
            phaseLabel: hasBoil ? 'Hóa hơi (Lm)' : low.includes('nóng chảy') ? 'Nóng chảy (λm)' : '',
          },
        };
      }
    }
  }

  if (allowSubject('VAT_LY') && low.includes('từ thông') && low.includes('khung')) {
    const bM = raw.match(/\bB\s*=\s*(\d+(?:[.,]\d+)?)\s*T\b/i);
    const sM = raw.match(/\bS\s*=\s*(\d+(?:[.,]\d+)?)\s*(m²|m2|cm²|cm2)/i);
    const aM = raw.match(/(\d+(?:[.,]\d+)?)\s*°/);
    if (bM || sM || aM) {
      const bVal = bM ? Number(bM[1].replace(',', '.')) : null;
      const sVal = sM ? Number(sM[1].replace(',', '.')) : null;
      const givenDeg = aM ? Number(aM[1].replace(',', '.')) : null;
      const refPlane = low.includes('mặt phẳng');
      const alphaDeg =
        givenDeg !== null ? Math.max(0, Math.min(90, refPlane ? 90 - givenDeg : givenDeg)) : null;
      return {
        kind: 'magnetic_loop',
        titleVi:
          bVal !== null
            ? `Khung dây trong từ trường đều B = ${String(bVal).replace('.', ',')} T`
            : 'Khung dây trong từ trường đều',
        params: {
          bVal,
          sVal,
          sUnit: sM ? sM[2] : 'm²',
          givenDeg,
          alphaDeg,
          angleRef: refPlane ? 'plane' : 'normal',
        },
      };
    }
  }

  // Dao động điều hòa (hỗ trợ cả \cos và cos LaTeX + pha ban đầu φ)
  if (
    allowSubject('VAT_LY') &&
    (low.includes('dao động điều hòa') || low.includes('phương trình li độ') || low.includes('sóng hình sin'))
  ) {
    const normHarm = raw
      .replace(/\\cos/gi, 'cos')
      .replace(/\\sin/gi, 'sin')
      .replace(/\\pi/g, 'π')
      .replace(/−/g, '-')
      .replace(/\$/g, '');
    const hm = normHarm.match(/\bx\s*=\s*(\d+(?:[.,]\d+)?)\s*(cos|sin)\s*\(\s*([^)]+)\)/i);
    if (hm) {
      const amp = Number(hm[1].replace(',', '.'));
      const trigFn = hm[2].toLowerCase();
      const argRaw = hm[3].trim();
      const { phaseRad, phaseTex } = parsePhaseRadians(argRaw);
      const isSin = trigFn === 'sin';
      const effectivePhaseRad = isSin ? phaseRad - Math.PI / 2 : phaseRad;
      const argTex = argRaw.replace(/π/g, '\\pi ');
      const unitM = raw.match(/\(\s*(cm|mm|m)\s*\)/i);
      const unit = unitM ? unitM[1] : 'cm';
      return {
        kind: 'harmonic_wave',
        titleVi: `Đồ thị li độ $x = ${hm[1]}\\${trigFn}(${argTex})\\text{ (${unit})}$`,
        params: {
          amplitudeNum: amp,
          posAmpTex: `$+${hm[1]}\\text{ ${unit}}$`,
          negAmpTex: `$-${hm[1]}\\text{ ${unit}}$`,
          formulaTex: `$x = ${hm[1]}\\${trigFn}(${argTex})$`,
          phaseRad: effectivePhaseRad,
          phaseTex: phaseTex ? `$\\varphi = ${phaseTex}$` : '$\\varphi = 0$',
        },
      };
    }
  }

  // Giản đồ vectơ RLC (R, Z_L, Z_C, độ lệch pha)
  if (allowSubject('VAT_LY')) {
    const rM = raw.match(/\bR\s*=\s*(\d+(?:[.,]\d+)?)\s*(?:Ω|\\Omega|ôm)?/i);
    const zlM = raw.match(/Z_?\{?L\}?\s*=\s*(\d+(?:[.,]\d+)?)\s*(?:Ω|\\Omega|ôm)?/i);
    const zcM = raw.match(/Z_?\{?C\}?\s*=\s*(\d+(?:[.,]\d+)?)\s*(?:Ω|\\Omega|ôm)?/i);
    const wantsVector =
      low.includes('giản đồ vectơ') ||
      low.includes('giản đồ véc tơ') ||
      low.includes('fresnel') ||
      ((zlM !== null || zcM !== null) && (low.includes('tổng trở') || low.includes('độ lệch pha') || low.includes('rlc')));
    if (wantsVector && (rM || zlM || zcM)) {
      const rVal = rM ? Number(rM[1].replace(',', '.')) : null;
      const zlVal = zlM ? Number(zlM[1].replace(',', '.')) : 0;
      const zcVal = zcM ? Number(zcM[1].replace(',', '.')) : 0;
      const hasR = rVal !== null && rVal > 0;
      const zVal = hasR ? Math.sqrt(rVal * rVal + (zlVal - zcVal) * (zlVal - zcVal)) : null;
      const phiDeg = hasR ? Math.round((Math.atan2(zlVal - zcVal, rVal) * 180) / Math.PI) : null;
      return {
        kind: 'rlc_vector_diagram',
        titleVi: 'Giản đồ vectơ tổng trở mạch $R-L-C$',
        params: {
          rVal,
          zlVal: zlM ? zlVal : null,
          zcVal: zcM ? zcVal : null,
          zVal: zVal !== null ? Number(zVal.toFixed(1)) : null,
          phiDeg,
        },
      };
    }
  }

  // Mạch điện một chiều (DC circuit)
  if (
    allowSubject('VAT_LY') &&
    !low.includes('xoay chiều') &&
    !low.includes('rlc') &&
    !low.includes('3 pha') &&
    !low.includes('ba pha') &&
    (low.includes('mạch điện một chiều') ||
      low.includes('mạch một chiều') ||
      low.includes('nguồn điện một chiều') ||
      (low.includes('suất điện động') && low.includes('điện trở trong')) ||
      ((low.includes('điện trở tương đương') || low.includes('mắc nối tiếp') || low.includes('mắc song song')) &&
        /R_?\{?1\}?\s*=|R_?\{?2\}?\s*=/i.test(raw)))
  ) {
    const emfM = raw.match(/(?:\\mathcal\{E\}|ℰ|E|suất điện động)\s*(?:=|là|bằng)?\s*(\d+(?:[.,]\d+)?)\s*V/i);
    const riM = raw.match(/\br\s*=\s*(\d+(?:[.,]\d+)?)\s*(?:Ω|\\Omega|ôm)/i);
    const r1M = raw.match(/\bR_?\{?1\}?\s*=\s*(\d+(?:[.,]\d+)?)\s*(?:Ω|\\Omega|ôm)/i);
    const r2M = raw.match(/\bR_?\{?2\}?\s*=\s*(\d+(?:[.,]\d+)?)\s*(?:Ω|\\Omega|ôm)/i);
    const rSingleM = raw.match(/\bR\s*=\s*(\d+(?:[.,]\d+)?)\s*(?:Ω|\\Omega|ôm)/i);
    if (emfM || riM || r1M || r2M || rSingleM) {
      const connection = low.includes('song song') ? 'parallel' : r1M && r2M ? 'series' : 'single';
      return {
        kind: 'dc_circuit',
        titleVi:
          connection === 'parallel'
            ? 'Sơ đồ mạch một chiều ($R_1 \\parallel R_2$)'
            : connection === 'series'
              ? 'Sơ đồ mạch một chiều ($R_1$ nt $R_2$)'
              : 'Sơ đồ mạch điện một chiều',
        params: {
          connection,
          emfVal: emfM ? Number(emfM[1].replace(',', '.')) : null,
          rInternal: riM ? Number(riM[1].replace(',', '.')) : null,
          r1Val: r1M ? Number(r1M[1].replace(',', '.')) : rSingleM ? Number(rSingleM[1].replace(',', '.')) : null,
          r2Val: r2M ? Number(r2M[1].replace(',', '.')) : null,
        },
      };
    }
  }

  // Hóa học — pin điện hóa Galvani (hỗ trợ cả E°(Cu²⁺/Cu) lẫn E°_Zn2+/Zn không ngoặc)
  if (allowSubject('HOA_HOC') && (low.includes('pin điện') || low.includes('suất điện động') || low.includes('điện cực chuẩn'))) {
    const pairs = parseElectrochemPairs(raw);
    if (pairs.length >= 2) {
      const [first, second] = pairs;
      const [anode, cathode] = first.potential <= second.potential ? [first, second] : [second, first];
      const hideEmf = low.includes('bằng:') || low.includes('bao nhiêu v') || low.includes('tính suất điện động') || low.includes('e°_pin');
      return {
        kind: 'electrochem_cell',
        titleVi: `Pin điện hóa ${anode.metal}–${cathode.metal}`,
        params: {
          anodeMetal: anode.metal,
          anodePot: anode.potential,
          cathodeMetal: cathode.metal,
          cathodePot: cathode.potential,
          hideEmf,
          hidePolarity: low.includes('cực dương') || low.includes('cực âm'),
        },
      };
    }
  }

  // 1. Khối trụ / khối nón (CHỈ TOAN)
  const hasCyl = allowSubject('TOAN') && (low.includes('hình trụ') || low.includes('khối trụ'));
  const hasCone = allowSubject('TOAN') && (low.includes('hình nón') || low.includes('khối nón'));
  if (hasCyl || hasCone) {
    const rM = raw.match(/bán\s+kính(?:\s+đáy)?\s*(?:là|bằng)?\s*([rR](?:\s*=\s*\d+(?:[.,]\d+)?\s*(?:m|cm|dm)?)?|\d+(?:[.,]\d+)?\s*(?:m|cm|dm)?)/i);
    const hM = raw.match(/chiều\s+cao(?:\s+phần\s+hình\s+trụ)?\s*(?:là|bằng)?\s*([hH](?:\s*=\s*\d+(?:[.,]\d+)?\s*(?:m|cm|dm)?)?|\d+(?:[.,]\d+)?\s*(?:m|cm|dm)?)/i);
    const cM = raw.match(/(\d+\s*π\s*(?:m²|cm²|mét\s*vuông)|[HhSsVv]\s*=\s*\d+(?:[.,]\d+)?\s*π?\s*(?:m²|m³|m|cm²|cm³)?)/i);
    const rLbl = rM ? stripTrailingPunct(rM[1]) : 'r';
    const hLbl = hM ? stripTrailingPunct(hM[1]) : 'h';
    const coneLbl = low.includes('cao bằng r') ? 'r' : 'h_1';
    const cLbl = cM ? stripTrailingPunct(cM[1].replace(/mét\s*vuông/i, 'm²')) : '';
    return {
      kind: 'cylinder_cone',
      titleVi:
        hasCyl && hasCone
          ? 'Mô hình bồn chứa trụ – nón ghép'
          : hasCyl
            ? 'Mô hình hình trụ tròn xoay'
            : 'Mô hình hình nón tròn xoay',
      params: {
        hasCylinder: hasCyl,
        hasCone,
        radiusLabel: rLbl,
        radiusTex: toInlineTex(rLbl),
        cylinderHeightLabel: hLbl,
        cylinderHeightTex: toInlineTex(hLbl),
        coneHeightLabel: coneLbl,
        coneHeightTex: toInlineTex(coneLbl),
        constraintLabel: cLbl,
        constraintTex: cLbl ? toInlineTex(cLbl) : '',
      },
    };
  }

  // 2. Hình chóp / Tứ diện (CHỈ TOAN) — hỗ trợ SA/SB/SC/SD/SO/SH ⊥ đáy & cắt dấu phẩy thừa
  if (allowSubject('TOAN') && (low.includes('hình chóp') || low.includes('khối chóp') || low.includes('tứ diện'))) {
    const pyrM = raw.match(/\b([A-Z])\.([A-Z]{3,4})\b/);
    const apex = pyrM ? pyrM[1] : 'S';
    const baseStr = pyrM ? pyrM[2] : low.includes('abcd') ? 'ABCD' : 'ABC';
    let perpTarget = 'A';
    const perpM = raw.match(new RegExp(`\\b${apex}([A-Z])\\s*(?:⊥|\\\\perp|vuông\\s+góc)`, 'i'));
    if (
      low.includes('chóp đều') ||
      low.includes('chóp tứ giác đều') ||
      new RegExp(`\\b${apex}O\\s*(?:⊥|\\\\perp|vuông\\s+góc)`, 'i').test(raw)
    ) {
      perpTarget = 'O';
    } else if (perpM) {
      const candidate = perpM[1].toUpperCase();
      if (candidate === 'O' || candidate === 'H' || baseStr.includes(candidate)) {
        perpTarget = candidate;
      }
    }
    const altM = raw.match(new RegExp(`\\b(${apex}${perpTarget}\\s*=\\s*[0-9a-zA-Z√.,]+)`))
      || raw.match(/\b(S[ABCDHO]\s*=\s*[0-9a-zA-Z√.,]+)/);
    const altLbl = stripTrailingPunct(altM ? altM[1] : `${apex}${perpTarget}`);
    const edges = [...raw.matchAll(/\b((?:AB|BC|CD|AD|AC|BD)\s*=\s*[0-9a-zA-Z√.,]+)/g)]
      .slice(0, 3)
      .map((m) => stripTrailingPunct(m[1]));
    return {
      kind: 'space_pyramid',
      titleVi: `Hình không gian $${apex}.${baseStr}$`,
      params: {
        apex,
        baseVertices: baseStr.split(''),
        perpTarget,
        altitudeLabel: altLbl,
        altitudeTex: toInlineTex(altLbl),
        ...(edges.length > 0 ? { baseEdges: edges, baseEdgesTex: edges.map((e) => toInlineTex(e)) } : {}),
      },
    };
  }

  // 3. Hệ trục Oxyz CHỈ TOAN và có tọa độ / mặt cầu thật
  if (allowSubject('TOAN') && low.includes('oxyz')) {
    const pts: OxyzPoint[] = [];
    const rePt = /\b([A-Z])\s*\(\s*([-+]?\d+(?:[.,]\d+)?)\s*[;,]\s*([-+]?\d+(?:[.,]\d+)?)\s*[;,]\s*([-+]?\d+(?:[.,]\d+)?)\s*\)/g;
    for (const m of raw.matchAll(rePt)) {
      const name = m[1];
      if (pts.some((p) => p.name === name)) continue;
      pts.push({
        name,
        x: Number(m[2].replace(',', '.')),
        y: Number(m[3].replace(',', '.')),
        z: Number(m[4].replace(',', '.')),
        label: `${name}(${m[2]}; ${m[3]}; ${m[4]})`,
        tex: `$${name}(${m[2]};\\,${m[3]};\\,${m[4]})$`,
      });
      if (pts.length >= 3) break;
    }
    let sphereRadius: number | undefined;
    if (low.includes('mặt cầu')) {
      const normSph = raw.replace(/²/g, '^2').replace(/−/g, '-');
      const sph = normSph.match(
        /\(\s*x\s*([+-]\s*\d+)\s*\)\^2\s*\+\s*\(\s*y\s*([+-]\s*\d+)\s*\)\^2\s*\+\s*\(\s*z\s*([+-]\s*\d+)\s*\)\^2\s*=\s*(\d+)/
      );
      if (sph) {
        const ix = -Number(sph[1].replace(/\s+/g, ''));
        const iy = -Number(sph[2].replace(/\s+/g, ''));
        const iz = -Number(sph[3].replace(/\s+/g, ''));
        sphereRadius = Math.round(Math.sqrt(Number(sph[4])) * 100) / 100;
        if (!pts.some((p) => p.name === 'I')) {
          pts.unshift({
            name: 'I',
            x: ix,
            y: iy,
            z: iz,
            label: `I(${ix}; ${iy}; ${iz})`,
            tex: `$I(${ix};\\,${iy};\\,${iz})$`,
          });
        }
      }
    }
    if (pts.length > 0) {
      return {
        kind: 'space_oxyz',
        titleVi: `Hệ trục $Oxyz$ · ${pts.map((p) => p.tex || p.label).slice(0, 2).join(', ')}`,
        params: {
          points: pts,
          ...(sphereRadius ? { sphereRadius, sphereRadiusTex: `$R = ${sphereRadius}$` } : {}),
        },
      };
    }
  }

  // 4. Bảng biến thiên & Đồ thị hàm số (CHỈ TOAN, hỗ trợ hệ số phân số \frac{1}{3} và BBT phân thức)
  if (allowSubject('TOAN')) {
    const compact = raw
      .replace(/\s+/g, '')
      .replace(/\$/g, '')
      .replace(/−/g, '-')
      .replace(/\\dfrac/g, '\\frac')
      .replace(/³/g, '^3')
      .replace(/²/g, '^2');

    const ratM = compact.match(
      /y=(?:\\frac\{([-+]?\d*)x([+-]\d+)\}\{([-+]?\d*)x([+-]\d+)\}|\(?([-+]?\d*)x([+-]\d+)\)?\/\(([-+]?\d*)x([+-]\d+)\))/
    );
    const wantsBBT =
      low.includes('bảng biến thiên') ||
      low.includes('cực trị') ||
      low.includes('đơn điệu') ||
      low.includes('đồng biến') ||
      low.includes('nghịch biến');
    const wantsGraph = low.includes('đồ thị') || low.includes('tiệm cận') || low.includes('parabol');

    if (ratM && (wantsBBT || wantsGraph)) {
      const aRaw = ratM[1] !== undefined ? ratM[1] : ratM[5];
      const bRaw = ratM[2] !== undefined ? ratM[2] : ratM[6];
      const cRaw = ratM[3] !== undefined ? ratM[3] : ratM[7];
      const dRaw = ratM[4] !== undefined ? ratM[4] : ratM[8];
      const a = parseCoeffValue(aRaw, true);
      const b = parseCoeffValue(bRaw, false);
      const c = parseCoeffValue(cRaw, true);
      const d = parseCoeffValue(dRaw, false);
      if (Math.abs(c) > 1e-6 && Math.abs(a * d - b * c) > 1e-6) {
        const xAsym = Number((-d / c).toFixed(2));
        const yAsym = Number((a / c).toFixed(2));
        if (wantsBBT && !low.includes('đồ thị')) {
          const adSign = a * d - b * c > 0 ? 1 : -1;
          return {
            kind: 'variation_table',
            titleVi: `Bảng biến thiên hàm phân thức (TCĐ $x = ${xAsym}$)`,
            params: {
              tableType: 'rational',
              hasAsymptote: true,
              xAsym,
              yAsym,
              xAsymTex: `$x = ${xAsym}$`,
              yAsymTex: `$y = ${yAsym}$`,
              adSign,
              aSign: adSign,
            },
          };
        }
        return {
          kind: 'function_graph',
          titleVi: `Đồ thị hàm phân thức & tiệm cận $x = ${xAsym}$, $y = ${yAsym}$`,
          params: {
            graphType: 'rational',
            a,
            b,
            c,
            d,
            xAsym,
            yAsym,
            xAsymTex: `$x = ${xAsym}$`,
            yAsymTex: `$y = ${yAsym}$`,
          },
        };
      }
    }

    // Hàm bậc ba: hỗ trợ hệ số phân số như \frac{1}{3}x^3 - x^2 + 2
    const coefToken = '(?:[-+]?\\\\frac\\{[-+]?\\d+(?:[.,]\\d+)?\\}\\{[-+]?\\d+(?:[.,]\\d+)?\\}|[-+]?\\d+(?:[.,]\\d+)?\\/\\d+(?:[.,]\\d+)?|[-+]?\\d*(?:[.,]\\d+)?)';
    const cubRe = new RegExp(
      `y=(${coefToken})x\\^3(${coefToken}x\\^2)?(${coefToken}x)?([-+]\\d+(?:[.,]\\d+)?)?`
    );
    const cubM = compact.match(cubRe);
    if (cubM && (wantsBBT || wantsGraph)) {
      const a3 = parseCoeffValue(cubM[1], true);
      const b3 = cubM[2] ? parseCoeffValue(cubM[2].replace(/x\^2$/, ''), true) : 0;
      const c3 = cubM[3] ? parseCoeffValue(cubM[3].replace(/x$/, ''), true) : 0;
      const d3 = cubM[4] ? parseCoeffValue(cubM[4], false) : 0;
      const disc = b3 * b3 - 3 * a3 * c3;
      if (Math.abs(a3) > 1e-9 && disc > 1e-9 && wantsBBT) {
        const sqrtD = Math.sqrt(disc);
        const rA = (-b3 - sqrtD) / (3 * a3);
        const rB = (-b3 + sqrtD) / (3 * a3);
        const [x1, x2] = rA < rB ? [rA, rB] : [rB, rA];
        const x1r = Number(x1.toFixed(2));
        const x2r = Number(x2.toFixed(2));
        const y1r = Number((a3 * x1r * x1r * x1r + b3 * x1r * x1r + c3 * x1r + d3).toFixed(2));
        const y2r = Number((a3 * x2r * x2r * x2r + b3 * x2r * x2r + c3 * x2r + d3).toFixed(2));
        return {
          kind: 'variation_table',
          titleVi: 'Bảng biến thiên hàm số bậc ba',
          params: {
            tableType: 'cubic',
            aSign: a3 > 0 ? 1 : -1,
            x1: formatNumClean(x1r),
            x2: formatNumClean(x2r),
            y1: formatNumClean(y1r),
            y2: formatNumClean(y2r),
            x1Tex: `$${formatNumClean(x1r)}$`,
            x2Tex: `$${formatNumClean(x2r)}$`,
            y1Tex: `$${formatNumClean(y1r)}$`,
            y2Tex: `$${formatNumClean(y2r)}$`,
          },
        };
      }
      if (Math.abs(a3) > 1e-9 && wantsGraph) {
        const vx = disc > 0 ? -b3 / (3 * a3) : 0;
        const vy = a3 * vx * vx * vx + b3 * vx * vx + c3 * vx + d3;
        return {
          kind: 'function_graph',
          titleVi: 'Đồ thị hàm số bậc ba',
          params: {
            graphType: 'polynomial',
            coeffs: [a3, b3, c3, d3],
            vertexX: Number(vx.toFixed(2)),
            vertexY: Number(vy.toFixed(2)),
          },
        };
      }
    }

    // Parabol: CHỈ khi có đồ thị / parabol
    const quadM = !compact.includes('x^3')
      ? compact.match(new RegExp(`y=(${coefToken})x\\^2(${coefToken}x)?([-+]\\d+(?:[.,]\\d+)?)?`))
      : null;
    if (quadM && wantsGraph) {
      const qa = parseCoeffValue(quadM[1], true);
      const qb = quadM[2] ? parseCoeffValue(quadM[2].replace(/x$/, ''), true) : 0;
      const qc = quadM[3] ? parseCoeffValue(quadM[3], false) : 0;
      if (Math.abs(qa) > 1e-9) {
        const xv = Number((-qb / (2 * qa)).toFixed(2));
        const yv = Number((qa * xv * xv + qb * xv + qc).toFixed(2));
        return {
          kind: 'function_graph',
          titleVi: `Đồ thị Parabol đỉnh $I(${formatNumClean(xv)};\\,${formatNumClean(yv)})$`,
          params: {
            graphType: 'polynomial',
            coeffs: [0, qa, qb, qc],
            vertexX: xv,
            vertexY: yv,
            vertexTex: `$I(${formatNumClean(xv)};\\,${formatNumClean(yv)})$`,
          },
        };
      }
    }
  }

  // 5. Biểu đồ cột / mẫu số liệu ghép nhóm (>= 3 cột thật)
  if (
    allowSubject('TOAN', 'DIA_LY', 'LICH_SU', 'GDKT_PL', 'SINH_HOC', 'CONG_NGHE_NN', 'CONG_NGHE_CN') &&
    (low.includes('ghép nhóm') || low.includes('biểu đồ') || low.includes('bảng số liệu'))
  ) {
    const bars: BarDatum[] = [];
    for (const bm of raw.matchAll(/(\[\s*\d+\s*;\s*\d+\s*\))\s*:\s*(\d+(?:[.,]\d+)?)/g)) {
      const cleanLbl = bm[1].replace(/\s+/g, '');
      bars.push({
        label: cleanLbl,
        labelTex: `$${cleanLbl.replace(';', ';\\,')}$`,
        value: Number(bm[2].replace(',', '.')),
      });
    }
    if (bars.length < 3) {
      bars.length = 0;
      for (const ym of raw.matchAll(/\b(20\d{2})\s*[:\-–]\s*(\d+(?:[.,]\d+)?)/g)) {
        bars.push({
          label: ym[1],
          labelTex: `$${ym[1]}$`,
          value: Number(ym[2].replace(',', '.')),
        });
      }
    }
    if (bars.length >= 3) {
      return {
        kind: 'bar_chart',
        titleVi: 'Biểu đồ số liệu của đề bài',
        params: { bars: bars.slice(0, 5) },
      };
    }
  }

  if (
    allowSubject('VAT_LY') &&
    (low.includes('mạch rlc') ||
      low.includes('rlc nối tiếp') ||
      (low.includes('điện áp xoay chiều') && (low.includes('cuộn cảm') || low.includes('tụ điện'))))
  ) {
    const rM = raw.match(/\bR\s*=\s*(\d+(?:[.,]\d+)?)\s*(?:Ω|\\Omega|ôm)/i);
    const uM = raw.match(/u\s*=\s*([0-9]+(?:[.,]\d+)?(?:\s*(?:√2|\\sqrt\{2\}))?)\s*(?:\\?cos)\s*\(\s*([^)]+)\)/i);
    return {
      kind: 'wave_circuit',
      titleVi: 'Sơ đồ đoạn mạch điện xoay chiều $R - L - C$ nối tiếp',
      params: {
        rTex: rM ? `$R = ${rM[1]}\\,\\Omega$` : '$R$',
        lTex: '$L$',
        cTex: '$C$',
        uTex: uM
          ? `$u = ${uM[1].replace('√2', '\\sqrt{2}')}\\cos(${uM[2].trim().replace(/π/g, '\\pi ')})$`
          : '$u_{AB} = U_0\\cos(\\omega t + \\varphi)$',
      },
    };
  }

  return null;
}

function resolveVerifiedSpec(
  question: ChallengeQuestion,
  explicitSpec?: QuestionDiagramSpec | null
): QuestionDiagramSpec | null {
  const spec = explicitSpec ?? question.diagramSpec ?? null;
  if (spec && typeof spec === 'object' && spec.kind) {
    if (isDiagramAllowedForSubject(spec.kind, question.subjectCode) && hasUsableDiagramParams(spec)) {
      return spec;
    }
    // If explicit spec was invalid/wrong-subject, reject it; only re-infer from prompt if subject-allowed.
    const subj = normalizeSubjectCode(question.subjectCode);
    if (spec.kind && !isDiagramAllowedForSubject(spec.kind, subj) && PHYSICS_ONLY_DIAGRAM_KINDS.has(spec.kind) && subj === 'HOA_HOC') {
      return null;
    }
  }
  const inferred = extractVerifiedSpecFromPromptOnly(question.prompt || '', question.subjectCode);
  if (inferred && (!isDiagramAllowedForSubject(inferred.kind, question.subjectCode) || !hasUsableDiagramParams(inferred))) {
    return null;
  }
  return inferred;
}

interface TexPinProps {
  x: number;
  y: number;
  vbW?: number;
  vbH?: number;
  tex: string;
  color?: string;
  align?: 'center' | 'left' | 'right';
  fontSize?: string;
  bg?: boolean;
}

const TexPin: React.FC<TexPinProps> = ({
  x,
  y,
  vbW = 300,
  vbH = 170,
  tex,
  color = '#1F2421',
  align = 'center',
  fontSize = '0.78rem',
  bg = false,
}) => {
  if (!tex) return null;
  const tx = align === 'left' ? '0%' : align === 'right' ? '-100%' : '-50%';
  return (
    <div
      data-diagram-latex-pin="true"
      style={{
        position: 'absolute',
        left: `${(x / vbW) * 100}%`,
        top: `${(y / vbH) * 100}%`,
        transform: `translate(${tx}, -50%)`,
        color,
        fontSize,
        fontWeight: 700,
        lineHeight: 1.1,
        whiteSpace: 'nowrap',
        pointerEvents: 'none',
        background: bg ? 'rgba(250, 246, 238, 0.88)' : undefined,
        padding: bg ? '1px 4px' : undefined,
        borderRadius: bg ? 4 : undefined,
      }}
    >
      <MathText text={formatTexPinContent(tex)} />
    </div>
  );
};

export const QuestionDiagramCard: React.FC<QuestionDiagramCardProps> = ({
  question,
  diagramSpec,
}) => {
  const spec = resolveVerifiedSpec(question, diagramSpec);
  if (!spec) return null;

  const kind = spec.kind;
  const params = (spec.params || {}) as Record<string, unknown>;
  const titleVi = spec.titleVi || '';

  const boxStyle: React.CSSProperties = {
    background: '#FAF6EE',
    border: '1px solid #DFD4C2',
    borderRadius: 12,
    padding: '10px 12px',
    marginBottom: 12,
  };

  const stageWrapStyle = (vbH = 170): React.CSSProperties => ({
    position: 'relative',
    width: '100%',
    maxWidth: 420,
    margin: '0 auto',
    aspectRatio: `300 / ${vbH}`,
  });

  const titleEl = titleVi ? (
    <div
      style={{
        fontSize: '0.82rem',
        fontWeight: 700,
        color: '#3D4F49',
        textAlign: 'center',
        marginBottom: 6,
      }}
    >
      <MathText text={titleVi} />
    </div>
  ) : null;

  if (kind === 'cylinder_cone') {
    const hasCylinder = params.hasCylinder !== false;
    const hasCone = Boolean(params.hasCone);
    const rTex = String(params.radiusTex || params.radiusLabel || 'r');
    const hCylTex = String(params.cylinderHeightTex || params.cylinderHeightLabel || 'h');
    const hConeTex = String(params.coneHeightTex || params.coneHeightLabel || 'h_1');
    const constraintTex = String(params.constraintTex || params.constraintLabel || '');

    return (
      <div style={boxStyle} aria-label="Mô hình khối tròn xoay" data-diagram-kind="cylinder_cone">
        {titleEl}
        <div style={stageWrapStyle(170)}>
          <svg viewBox="0 0 300 170" width="100%" height="100%" role="img">
            {hasCylinder && hasCone && (
              <>
                <polygon
                  points="135,18 85,70 185,70"
                  fill="rgba(26,107,84,0.08)"
                  stroke="#1A6B54"
                  strokeWidth="1.8"
                />
                <line x1="135" y1="18" x2="135" y2="70" stroke="#D9822B" strokeWidth="1.3" strokeDasharray="3 3" />
                <ellipse
                  cx="135"
                  cy="70"
                  rx="50"
                  ry="12"
                  fill="rgba(26,107,84,0.06)"
                  stroke="#1A6B54"
                  strokeWidth="1.4"
                  strokeDasharray="4 3"
                />
                <line x1="85" y1="70" x2="85" y2="142" stroke="#1A6B54" strokeWidth="1.8" />
                <line x1="185" y1="70" x2="185" y2="142" stroke="#1A6B54" strokeWidth="1.8" />
                <ellipse
                  cx="135"
                  cy="142"
                  rx="50"
                  ry="12"
                  fill="rgba(26,107,84,0.11)"
                  stroke="#1A6B54"
                  strokeWidth="1.8"
                />
                <line x1="135" y1="142" x2="185" y2="142" stroke="#C84B31" strokeWidth="1.7" />
                <circle cx="135" cy="142" r="2.6" fill="#C84B31" />
                <line x1="204" y1="70" x2="204" y2="142" stroke="#1F2421" strokeWidth="1.3" />
                <line x1="199" y1="70" x2="209" y2="70" stroke="#1F2421" strokeWidth="1.3" />
                <line x1="199" y1="142" x2="209" y2="142" stroke="#1F2421" strokeWidth="1.3" />
              </>
            )}

            {hasCylinder && !hasCone && (
              <>
                <ellipse
                  cx="135"
                  cy="38"
                  rx="54"
                  ry="13"
                  fill="rgba(217,130,43,0.08)"
                  stroke="#1A6B54"
                  strokeWidth="1.7"
                />
                <line x1="81" y1="38" x2="81" y2="138" stroke="#1A6B54" strokeWidth="1.8" />
                <line x1="189" y1="38" x2="189" y2="138" stroke="#1A6B54" strokeWidth="1.8" />
                <ellipse
                  cx="135"
                  cy="138"
                  rx="54"
                  ry="13"
                  fill="rgba(26,107,84,0.12)"
                  stroke="#1A6B54"
                  strokeWidth="1.8"
                />
                <line x1="135" y1="38" x2="135" y2="138" stroke="#9AA5A0" strokeWidth="1.2" strokeDasharray="3 3" />
                <line x1="135" y1="138" x2="189" y2="138" stroke="#C84B31" strokeWidth="1.7" />
                <circle cx="135" cy="138" r="2.6" fill="#C84B31" />
                <line x1="208" y1="38" x2="208" y2="138" stroke="#1F2421" strokeWidth="1.3" />
                <line x1="203" y1="38" x2="213" y2="38" stroke="#1F2421" strokeWidth="1.3" />
                <line x1="203" y1="138" x2="213" y2="138" stroke="#1F2421" strokeWidth="1.3" />
              </>
            )}

            {!hasCylinder && hasCone && (
              <>
                <polygon
                  points="135,24 81,136 189,136"
                  fill="rgba(26,107,84,0.08)"
                  stroke="#1A6B54"
                  strokeWidth="1.8"
                />
                <ellipse
                  cx="135"
                  cy="136"
                  rx="54"
                  ry="13"
                  fill="rgba(26,107,84,0.12)"
                  stroke="#1A6B54"
                  strokeWidth="1.8"
                />
                <line x1="135" y1="24" x2="135" y2="136" stroke="#D9822B" strokeWidth="1.4" strokeDasharray="3 3" />
                <line x1="135" y1="136" x2="189" y2="136" stroke="#C84B31" strokeWidth="1.7" />
              </>
            )}
          </svg>

          {hasCylinder && hasCone && (
            <>
              <TexPin x={143} y={46} tex={hConeTex} color="#B56314" align="left" bg />
              <TexPin x={160} y={131} tex={rTex} color="#C84B31" bg />
              <TexPin x={214} y={106} tex={hCylTex} color="#1F2421" align="left" />
            </>
          )}
          {hasCylinder && !hasCone && (
            <>
              <TexPin x={162} y={128} tex={rTex} color="#C84B31" bg />
              <TexPin x={218} y={88} tex={hCylTex} color="#1F2421" align="left" />
            </>
          )}
          {!hasCylinder && hasCone && (
            <>
              <TexPin x={142} y={84} tex={hCylTex} color="#B56314" align="left" bg />
              <TexPin x={162} y={127} tex={rTex} color="#C84B31" bg />
            </>
          )}
          {constraintTex && (
            <TexPin x={10} y={16} tex={constraintTex} color="#1A6B54" align="left" bg />
          )}
        </div>
      </div>
    );
  }

  if (kind === 'space_oxyz') {
    const rawPts = Array.isArray(params.points) ? (params.points as OxyzPoint[]) : [];
    if (rawPts.length === 0) return null;

    const sphereR = typeof params.sphereRadius === 'number' ? params.sphereRadius : null;
    const sphereRTex = String(params.sphereRadiusTex || '');
    const maxAbs = Math.max(
      2,
      sphereR ? sphereR * 1.2 : 0,
      ...rawPts.flatMap((p) => [
        Math.abs(Number(p.x) || 0),
        Math.abs(Number(p.y) || 0),
        Math.abs(Number(p.z) || 0),
      ])
    );
    const scale = 42 / maxAbs;
    const ox = 112;
    const oy = 114;
    const project = (x: number, y: number, z: number) => ({
      sx: Math.max(30, Math.min(232, ox - x * scale * 0.72 + y * scale * 1.05)),
      sy: Math.max(24, Math.min(148, oy + x * scale * 0.38 - z * scale * 1.02)),
      px: Math.max(30, Math.min(232, ox - x * scale * 0.72 + y * scale * 1.05)),
      py: Math.max(26, Math.min(152, oy + x * scale * 0.38)),
    });

    const firstProj = project(
      Number(rawPts[0].x) || 0,
      Number(rawPts[0].y) || 0,
      Number(rawPts[0].z) || 0
    );
    const spherePxR = sphereR ? Math.max(18, Math.min(34, sphereR * scale * 0.55)) : 0;

    return (
      <div style={boxStyle} aria-label="Hệ trục Oxyz theo đề" data-diagram-kind="space_oxyz">
        {titleEl}
        <div style={stageWrapStyle(170)}>
          <svg viewBox="0 0 300 170" width="100%" height="100%" role="img">
            <defs>
              <marker id="mc-arr" markerWidth="6" markerHeight="6" refX="5" refY="3" orient="auto">
                <path d="M0,0 L6,3 L0,6 Z" fill="#1F2421" />
              </marker>
            </defs>
            <line x1={ox} y1={oy} x2={ox} y2={16} stroke="#1F2421" strokeWidth="1.5" markerEnd="url(#mc-arr)" />
            <line x1={ox} y1={oy} x2={252} y2={oy} stroke="#1F2421" strokeWidth="1.5" markerEnd="url(#mc-arr)" />
            <line x1={ox} y1={oy} x2={42} y2={152} stroke="#1F2421" strokeWidth="1.5" markerEnd="url(#mc-arr)" />

            {sphereR && (
              <>
                <circle
                  cx={firstProj.sx}
                  cy={firstProj.sy}
                  r={spherePxR}
                  fill="rgba(26,107,84,0.09)"
                  stroke="#1A6B54"
                  strokeWidth="1.6"
                />
                <ellipse
                  cx={firstProj.sx}
                  cy={firstProj.sy}
                  rx={spherePxR}
                  ry={spherePxR * 0.32}
                  fill="none"
                  stroke="#1A6B54"
                  strokeDasharray="3 3"
                  strokeWidth="1.1"
                />
                <line
                  x1={firstProj.sx}
                  y1={firstProj.sy}
                  x2={firstProj.sx + spherePxR}
                  y2={firstProj.sy}
                  stroke="#D9822B"
                  strokeWidth="1.5"
                />
              </>
            )}

            {rawPts.slice(0, 3).map((pt, idx) => {
              const c = project(Number(pt.x) || 0, Number(pt.y) || 0, Number(pt.z) || 0);
              const color = idx === 0 ? '#C84B31' : idx === 1 ? '#1A6B54' : '#B56314';
              return (
                <g key={`${pt.name}_${idx}`}>
                  <line x1={ox} y1={oy} x2={c.px} y2={c.py} stroke="#9AA5A0" strokeDasharray="3 3" strokeWidth="1.1" />
                  <line x1={c.px} y1={c.py} x2={c.sx} y2={c.sy} stroke="#9AA5A0" strokeDasharray="3 3" strokeWidth="1.1" />
                  <circle cx={c.sx} cy={c.sy} r="3.6" fill={color} />
                </g>
              );
            })}
          </svg>

          <TexPin x={ox - 11} y={oy - 8} tex="$O$" />
          <TexPin x={ox + 10} y={16} tex="$z$" />
          <TexPin x={262} y={oy} tex="$y$" />
          <TexPin x={32} y={154} tex="$x$" />
          {rawPts.slice(0, 3).map((pt, idx) => {
            const c = project(Number(pt.x) || 0, Number(pt.y) || 0, Number(pt.z) || 0);
            const color = idx === 0 ? '#C84B31' : idx === 1 ? '#1A6B54' : '#B56314';
            return (
              <TexPin
                key={`pin_${pt.name}_${idx}`}
                x={Math.min(200, c.sx + 7)}
                y={Math.max(16, c.sy - 11 + idx * 14)}
                tex={pt.tex || pt.label || pt.name}
                color={color}
                align="left"
                bg
              />
            );
          })}
          {sphereRTex && (
            <TexPin
              x={Math.min(235, firstProj.sx + spherePxR * 0.5)}
              y={Math.min(155, firstProj.sy + spherePxR + 11)}
              tex={sphereRTex}
              color="#B56314"
              bg
            />
          )}
        </div>
      </div>
    );
  }

  if (kind === 'space_pyramid') {
    const apex = String(params.apex || 'S');
    const baseVerts = Array.isArray(params.baseVertices)
      ? params.baseVertices.map(String)
      : ['A', 'B', 'C'];
    const perpTarget = String(params.perpTarget || 'A').toUpperCase();
    const altRaw = stripTrailingPunct(String(params.altitudeTex || params.altitudeLabel || ''));
    const altTex = altRaw ? altRaw.replace(/([,;])\$$/, '$') : '';
    const baseEdgesRaw = (Array.isArray(params.baseEdgesTex)
      ? params.baseEdgesTex.map(String)
      : Array.isArray(params.baseEdges)
        ? params.baseEdges.map(String)
        : []
    )
      .map((e) => stripTrailingPunct(e).replace(/([,;])\$$/, '$'))
      .filter(Boolean);
    const isQuad = baseVerts.length >= 4;
    const centeredApex = perpTarget === 'O' || perpTarget === 'H';

    const triPts: Record<string, { x: number; y: number }> = centeredApex
      ? { A: { x: 76, y: 122 }, B: { x: 154, y: 150 }, C: { x: 230, y: 122 }, O: { x: 152, y: 128 }, H: { x: 152, y: 128 } }
      : { A: { x: 86, y: 118 }, B: { x: 154, y: 148 }, C: { x: 232, y: 118 } };
    const quadPts: Record<string, { x: number; y: number }> = {
      A: { x: 92, y: 110 },
      B: { x: 56, y: 144 },
      C: { x: 190, y: 144 },
      D: { x: 226, y: 110 },
      O: { x: 141, y: 127 },
      H: { x: 141, y: 127 },
    };
    const baseMap = isQuad ? quadPts : triPts;
    const resolveBaseKey = (target: string): string => {
      if (target === 'O' || target === 'H') return target;
      const idx = baseVerts.findIndex((v) => v.toUpperCase() === target);
      if (isQuad) return ['A', 'B', 'C', 'D'][idx >= 0 && idx < 4 ? idx : 0];
      return ['A', 'B', 'C'][idx >= 0 && idx < 3 ? idx : 0];
    };
    const footKey = resolveBaseKey(perpTarget);
    const footPt = baseMap[footKey] || baseMap.A;
    const apexPt = { x: footPt.x, y: centeredApex ? 20 : 22 };
    const raDirX = footPt.x > 180 ? -9 : 9;

    return (
      <div style={boxStyle} aria-label="Hình không gian khối chóp" data-diagram-kind="space_pyramid">
        {titleEl}
        <div style={stageWrapStyle(170)}>
          <svg viewBox="0 0 300 170" width="100%" height="100%" role="img">
            {!isQuad ? (
              <>
                {centeredApex && (
                  <line x1={apexPt.x} y1={apexPt.y} x2={footPt.x} y2={footPt.y} stroke="#C84B31" strokeDasharray="3 3" strokeWidth="1.5" />
                )}
                {(['A', 'B', 'C'] as const).map((k) => {
                  const p = triPts[k];
                  const isAlt = !centeredApex && k === footKey;
                  return (
                    <line
                      key={`edge_s_${k}`}
                      x1={apexPt.x}
                      y1={apexPt.y}
                      x2={p.x}
                      y2={p.y}
                      stroke={isAlt ? '#C84B31' : '#1A6B54'}
                      strokeWidth={isAlt ? '2.0' : '1.8'}
                    />
                  );
                })}
                <line x1={triPts.A.x} y1={triPts.A.y} x2={triPts.B.x} y2={triPts.B.y} stroke="#1F2421" strokeWidth="1.8" />
                <line x1={triPts.B.x} y1={triPts.B.y} x2={triPts.C.x} y2={triPts.C.y} stroke="#1F2421" strokeWidth="1.8" />
                <line x1={triPts.A.x} y1={triPts.A.y} x2={triPts.C.x} y2={triPts.C.y} stroke="#7A8681" strokeDasharray="4 3" strokeWidth="1.3" />
                <polyline
                  points={`${footPt.x},${footPt.y - 9} ${footPt.x + raDirX},${footPt.y - 9} ${footPt.x + raDirX},${footPt.y}`}
                  fill="none"
                  stroke="#C84B31"
                  strokeWidth="1.3"
                />
              </>
            ) : (
              <>
                {centeredApex && (
                  <>
                    <line x1={quadPts.A.x} y1={quadPts.A.y} x2={quadPts.C.x} y2={quadPts.C.y} stroke="#9AA5A0" strokeDasharray="3 3" strokeWidth="1.1" />
                    <line x1={quadPts.B.x} y1={quadPts.B.y} x2={quadPts.D.x} y2={quadPts.D.y} stroke="#9AA5A0" strokeDasharray="3 3" strokeWidth="1.1" />
                    <line x1={apexPt.x} y1={apexPt.y} x2={footPt.x} y2={footPt.y} stroke="#C84B31" strokeDasharray="3 3" strokeWidth="1.5" />
                  </>
                )}
                {(['A', 'B', 'C', 'D'] as const).map((k) => {
                  const p = quadPts[k];
                  const isAlt = !centeredApex && k === footKey;
                  const isHidden = k === 'A' && !isAlt;
                  return (
                    <line
                      key={`edge_q_${k}`}
                      x1={apexPt.x}
                      y1={apexPt.y}
                      x2={p.x}
                      y2={p.y}
                      stroke={isAlt ? '#C84B31' : '#1A6B54'}
                      strokeDasharray={isHidden ? '4 3' : undefined}
                      strokeWidth={isAlt ? '2.0' : '1.7'}
                    />
                  );
                })}
                <line x1={quadPts.A.x} y1={quadPts.A.y} x2={quadPts.B.x} y2={quadPts.B.y} stroke="#7A8681" strokeDasharray="4 3" strokeWidth="1.3" />
                <line x1={quadPts.A.x} y1={quadPts.A.y} x2={quadPts.D.x} y2={quadPts.D.y} stroke="#7A8681" strokeDasharray="4 3" strokeWidth="1.3" />
                <line x1={quadPts.B.x} y1={quadPts.B.y} x2={quadPts.C.x} y2={quadPts.C.y} stroke="#1F2421" strokeWidth="1.8" />
                <line x1={quadPts.C.x} y1={quadPts.C.y} x2={quadPts.D.x} y2={quadPts.D.y} stroke="#1F2421" strokeWidth="1.8" />
                <polyline
                  points={`${footPt.x},${footPt.y - 9} ${footPt.x + raDirX},${footPt.y - 9} ${footPt.x + raDirX},${footPt.y}`}
                  fill="none"
                  stroke="#C84B31"
                  strokeWidth="1.3"
                />
              </>
            )}
          </svg>

          <TexPin x={apexPt.x} y={11} tex={`$${apex}$`} color="#1A6B54" />
          {!isQuad ? (
            <>
              <TexPin x={triPts.A.x - 12} y={triPts.A.y + 2} tex={`$${baseVerts[0] || 'A'}$`} />
              <TexPin x={triPts.B.x} y={triPts.B.y + 10} tex={`$${baseVerts[1] || 'B'}$`} />
              <TexPin x={triPts.C.x + 10} y={triPts.C.y + 2} tex={`$${baseVerts[2] || 'C'}$`} />
              {centeredApex && <TexPin x={footPt.x - 8} y={footPt.y + 8} tex={`$${perpTarget}$`} color="#C84B31" />}
            </>
          ) : (
            <>
              <TexPin x={quadPts.A.x - 10} y={quadPts.A.y - 4} tex={`$${baseVerts[0]}$`} />
              <TexPin x={quadPts.B.x - 12} y={quadPts.B.y + 4} tex={`$${baseVerts[1]}$`} />
              <TexPin x={quadPts.C.x + 8} y={quadPts.C.y + 8} tex={`$${baseVerts[2]}$`} />
              <TexPin x={quadPts.D.x + 12} y={quadPts.D.y} tex={`$${baseVerts[3]}$`} />
              {centeredApex && <TexPin x={footPt.x - 6} y={footPt.y + 8} tex={`$${perpTarget}$`} color="#C84B31" />}
            </>
          )}
          {altTex && (
            <TexPin
              x={footPt.x > 165 ? 290 : 10}
              y={70}
              tex={altTex}
              color="#C84B31"
              align={footPt.x > 165 ? 'right' : 'left'}
              bg
            />
          )}
          {baseEdgesRaw.length > 0 && (
            <TexPin
              x={290}
              y={18}
              tex={baseEdgesRaw.map((e) => toInlineTex(e)).join(' · ')}
              color="#3D4F49"
              align="right"
              fontSize="0.7rem"
              bg
            />
          )}
        </div>
      </div>
    );
  }

  if (kind === 'function_graph') {
    const family = String(params.family || '').toLowerCase();
    const graphType = String(params.graphType || (family ? family : 'rational'));
    const ox = 148;
    const oy = 92;
    const unitPx = 18;

    let pathBranch1 = '';
    let pathBranch2 = '';
    const hasRationalParams =
      graphType === 'rational' &&
      params.a !== undefined &&
      params.b !== undefined &&
      params.c !== undefined &&
      params.d !== undefined;
    const xAsym = Number(params.xAsym ?? (hasRationalParams ? -Number(params.d) / Number(params.c) : 0));
    const yAsym = Number(params.yAsym ?? (hasRationalParams ? Number(params.a) / Number(params.c) : 0));
    const asymScreenX = Math.max(34, Math.min(266, ox + xAsym * 10));
    const asymScreenY = Math.max(26, Math.min(144, oy - yAsym * 8));

    if (graphType === 'rational') {
      if (!hasRationalParams) return null;
      const a = Number(params.a);
      const b = Number(params.b);
      const c = Number(params.c);
      const d = Number(params.d);
      if (!Number.isFinite(a) || !Number.isFinite(b) || !Number.isFinite(c) || !Number.isFinite(d) || Math.abs(c) < 1e-6 || Math.abs(a * d - b * c) < 1e-6) {
        return null;
      }
      const evalY = (x: number) => (a * x + b) / (c * x + d);
      const buildBranch = (xStart: number, xEnd: number) => {
        const pts: string[] = [];
        const steps = 42;
        for (let i = 0; i <= steps; i += 1) {
          const x = xStart + ((xEnd - xStart) * i) / steps;
          const y = evalY(x);
          const sx = asymScreenX + (x - xAsym) * unitPx;
          const sy = asymScreenY - (y - yAsym) * unitPx;
          if (sx >= 18 && sx <= 282 && sy >= 14 && sy <= 158) {
            pts.push(`${pts.length === 0 ? 'M' : 'L'} ${sx.toFixed(1)} ${sy.toFixed(1)}`);
          }
        }
        return pts.join(' ');
      };
      pathBranch1 = buildBranch(xAsym - 6.5, xAsym - 0.22);
      pathBranch2 = buildBranch(xAsym + 0.22, xAsym + 6.5);
    } else if (graphType === 'exponential' || family === 'exponential') {
      const base = Number(params.base ?? 2);
      if (!Number.isFinite(base) || base <= 0 || Math.abs(base - 1) < 1e-6) return null;
      const pts: string[] = [];
      for (let i = -36; i <= 36; i += 1) {
        const x = i * 0.12;
        const y = Math.pow(base, x);
        const sx = ox + x * 24;
        const sy = oy + 24 - y * 22;
        if (sx >= 18 && sx <= 282 && sy >= 14 && sy <= 158) {
          pts.push(`${pts.length === 0 ? 'M' : 'L'} ${sx.toFixed(1)} ${sy.toFixed(1)}`);
        }
      }
      pathBranch1 = pts.join(' ');
    } else if (graphType === 'logarithmic' || family === 'logarithmic') {
      const base = Number(params.base ?? Math.E);
      if (!Number.isFinite(base) || base <= 0 || Math.abs(base - 1) < 1e-6) return null;
      const pts: string[] = [];
      for (let i = 1; i <= 60; i += 1) {
        const x = i * 0.1;
        const y = Math.log(x) / Math.log(base);
        const sx = ox - 20 + x * 24;
        const sy = oy - y * 22;
        if (sx >= 18 && sx <= 282 && sy >= 14 && sy <= 158) {
          pts.push(`${pts.length === 0 ? 'M' : 'L'} ${sx.toFixed(1)} ${sy.toFixed(1)}`);
        }
      }
      pathBranch1 = pts.join(' ');
    } else if (graphType === 'trig' || family === 'trig') {
      const fn = String(params.trigFn || 'sin').toLowerCase();
      const pts: string[] = [];
      for (let i = -48; i <= 48; i += 1) {
        const x = i * 0.12;
        const y = fn === 'cos' ? Math.cos(x) : Math.sin(x);
        const sx = ox + x * 22;
        const sy = oy - y * 36;
        if (sx >= 18 && sx <= 282 && sy >= 14 && sy <= 158) {
          pts.push(`${pts.length === 0 ? 'M' : 'L'} ${sx.toFixed(1)} ${sy.toFixed(1)}`);
        }
      }
      pathBranch1 = pts.join(' ');
    } else {
      if (!Array.isArray(params.coeffs) || params.coeffs.length < 4) return null;
      const [c3, c2, c1, c0] = params.coeffs.map(Number);
      if (![c3, c2, c1, c0].every(Number.isFinite)) return null;
      const vx = Number(params.vertexX ?? 0);
      const vy = Number(params.vertexY ?? 0);
      const pts: string[] = [];
      for (let i = -36; i <= 36; i += 1) {
        const x = vx + i * 0.12;
        const y = c3 * x * x * x + c2 * x * x + c1 * x + c0;
        const sx = ox + (x - vx) * 24;
        const sy = oy - (y - vy) * 14;
        if (sx >= 18 && sx <= 282 && sy >= 14 && sy <= 158) {
          pts.push(`${pts.length === 0 ? 'M' : 'L'} ${sx.toFixed(1)} ${sy.toFixed(1)}`);
        }
      }
      pathBranch1 = pts.join(' ');
    }

    if (!pathBranch1 && !pathBranch2) return null;

    const axisX = graphType === 'logarithmic' || family === 'logarithmic' ? ox - 20 : ox;
    const axisY = graphType === 'exponential' || family === 'exponential' ? oy + 24 : oy;

    return (
      <div style={boxStyle} aria-label="Đồ thị hàm số theo phương trình đề" data-diagram-kind="function_graph">
        {titleEl}
        <div style={stageWrapStyle(170)}>
          <svg viewBox="0 0 300 170" width="100%" height="100%" role="img">
            <line x1="18" y1={axisY} x2="282" y2={axisY} stroke="#1F2421" strokeWidth="1.4" />
            <line x1={axisX} y1="158" x2={axisX} y2="14" stroke="#1F2421" strokeWidth="1.4" />
            {graphType === 'rational' && (
              <>
                <line
                  x1={asymScreenX}
                  y1="14"
                  x2={asymScreenX}
                  y2="158"
                  stroke="#C84B31"
                  strokeDasharray="4 3"
                  strokeWidth="1.3"
                />
                <line
                  x1="18"
                  y1={asymScreenY}
                  x2="282"
                  y2={asymScreenY}
                  stroke="#D9822B"
                  strokeDasharray="4 3"
                  strokeWidth="1.3"
                />
              </>
            )}
            {pathBranch1 && <path d={pathBranch1} fill="none" stroke="#1A6B54" strokeWidth="2.2" />}
            {pathBranch2 && <path d={pathBranch2} fill="none" stroke="#1A6B54" strokeWidth="2.2" />}
          </svg>
          <TexPin x={axisX - 9} y={axisY + 10} tex="$O$" />
          <TexPin x={288} y={axisY} tex="$x$" />
          <TexPin x={axisX + 10} y={14} tex="$y$" />
          {graphType === 'rational' && (
            <>
              <TexPin
                x={Math.min(255, asymScreenX + 6)}
                y={24}
                tex={String(params.xAsymTex || `x = ${xAsym}`)}
                color="#C84B31"
                align="left"
                bg
              />
              <TexPin
                x={24}
                y={Math.max(20, asymScreenY - 10)}
                tex={String(params.yAsymTex || `y = ${yAsym}`)}
                color="#B56314"
                align="left"
                bg
              />
            </>
          )}
          {Boolean(params.anchorTex) && (
            <TexPin x={axisX + 26} y={axisY - 22} tex={String(params.anchorTex)} color="#C84B31" align="left" bg />
          )}
          {graphType !== 'rational' && Boolean(params.vertexTex) && (
            <TexPin x={ox + 8} y={oy + 12} tex={String(params.vertexTex)} color="#C84B31" align="left" bg />
          )}
        </div>
      </div>
    );
  }

  if (kind === 'variation_table') {
    const isRational = params.tableType === 'rational' || params.hasAsymptote === true;
    const aSign = Number(params.adSign ?? params.aSign ?? 1) < 0 ? -1 : 1;

    if (isRational) {
      const xAsymTex = String(params.xAsymTex || `x = ${params.xAsym ?? 0}`);
      const yAsymTex = String(params.yAsymTex || `${params.yAsym ?? 0}`);
      const signTex = aSign > 0 ? '$+$' : '$-$';
      const signColor = aSign > 0 ? '#1A6B54' : '#C84B31';
      return (
        <div style={boxStyle} aria-label="Bảng biến thiên hàm phân thức" data-diagram-kind="variation_table" data-a-sign={String(aSign)} data-table-type="rational">
          {titleEl}
          <div style={stageWrapStyle(136)}>
            <svg viewBox="0 0 300 136" width="100%" height="100%" role="img">
              <rect x="10" y="8" width="280" height="118" rx="6" fill="#FFFFFF" stroke="#B9B0A2" strokeWidth="1.3" />
              <line x1="48" y1="8" x2="48" y2="126" stroke="#B9B0A2" strokeWidth="1.2" />
              <line x1="10" y1="36" x2="290" y2="36" stroke="#B9B0A2" strokeWidth="1.2" />
              <line x1="10" y1="64" x2="290" y2="64" stroke="#B9B0A2" strokeWidth="1.2" />
              {/* Vạch đôi tiệm cận đứng || */}
              <line x1="167" y1="36" x2="167" y2="126" stroke="#C84B31" strokeWidth="1.3" />
              <line x1="171" y1="36" x2="171" y2="126" stroke="#C84B31" strokeWidth="1.3" />
              {aSign > 0 ? (
                <>
                  <line x1="82" y1="110" x2="148" y2="78" stroke="#1A6B54" strokeWidth="1.7" />
                  <line x1="188" y1="110" x2="254" y2="78" stroke="#1A6B54" strokeWidth="1.7" />
                </>
              ) : (
                <>
                  <line x1="82" y1="78" x2="148" y2="110" stroke="#C84B31" strokeWidth="1.7" />
                  <line x1="188" y1="78" x2="254" y2="110" stroke="#C84B31" strokeWidth="1.7" />
                </>
              )}
            </svg>
            <TexPin x={29} y={22} vbH={136} tex="$x$" />
            <TexPin x={29} y={50} vbH={136} tex="$y'$" />
            <TexPin x={29} y={95} vbH={136} tex="$y$" />
            <TexPin x={66} y={22} vbH={136} tex="$-\infty$" />
            <TexPin x={169} y={22} vbH={136} tex={xAsymTex} color="#C84B31" fontSize="0.72rem" />
            <TexPin x={270} y={22} vbH={136} tex="$+\infty$" />
            <TexPin x={112} y={50} vbH={136} tex={signTex} color={signColor} />
            <TexPin x={228} y={50} vbH={136} tex={signTex} color={signColor} />
            {aSign > 0 ? (
              <>
                <TexPin x={66} y={114} vbH={136} tex={yAsymTex} fontSize="0.7rem" />
                <TexPin x={152} y={76} vbH={136} tex="$+\infty$" color="#1A6B54" fontSize="0.7rem" />
                <TexPin x={188} y={114} vbH={136} tex="$-\infty$" color="#C84B31" fontSize="0.7rem" />
                <TexPin x={270} y={76} vbH={136} tex={yAsymTex} fontSize="0.7rem" />
              </>
            ) : (
              <>
                <TexPin x={66} y={76} vbH={136} tex={yAsymTex} fontSize="0.7rem" />
                <TexPin x={152} y={114} vbH={136} tex="$-\infty$" color="#C84B31" fontSize="0.7rem" />
                <TexPin x={188} y={76} vbH={136} tex="$+\infty$" color="#1A6B54" fontSize="0.7rem" />
                <TexPin x={270} y={114} vbH={136} tex={yAsymTex} fontSize="0.7rem" />
              </>
            )}
          </div>
        </div>
      );
    }

    const x1 = String(params.x1Tex ?? params.x1 ?? 'x_1');
    const x2 = String(params.x2Tex ?? params.x2 ?? 'x_2');
    const y1 = String(params.y1Tex ?? params.y1 ?? (aSign > 0 ? 'y_{\\mathrm{CĐ}}' : 'y_{\\mathrm{CT}}'));
    const y2 = String(params.y2Tex ?? params.y2 ?? (aSign > 0 ? 'y_{\\mathrm{CT}}' : 'y_{\\mathrm{CĐ}}'));
    const s1 = aSign > 0 ? '$+$' : '$-$';
    const s2 = aSign > 0 ? '$-$' : '$+$';
    const s3 = aSign > 0 ? '$+$' : '$-$';
    const c1 = aSign > 0 ? '#1A6B54' : '#C84B31';
    const c2 = aSign > 0 ? '#C84B31' : '#1A6B54';

    return (
      <div style={boxStyle} aria-label="Bảng biến thiên hàm bậc ba" data-diagram-kind="variation_table" data-a-sign={String(aSign)} data-table-type="cubic">
        {titleEl}
        <div style={stageWrapStyle(136)}>
          <svg viewBox="0 0 300 136" width="100%" height="100%" role="img">
            <rect x="10" y="8" width="280" height="118" rx="6" fill="#FFFFFF" stroke="#B9B0A2" strokeWidth="1.3" />
            <line x1="48" y1="8" x2="48" y2="126" stroke="#B9B0A2" strokeWidth="1.2" />
            <line x1="10" y1="36" x2="290" y2="36" stroke="#B9B0A2" strokeWidth="1.2" />
            <line x1="10" y1="64" x2="290" y2="64" stroke="#B9B0A2" strokeWidth="1.2" />
            {aSign > 0 ? (
              <>
                <line x1="78" y1="110" x2="116" y2="80" stroke="#1A6B54" strokeWidth="1.6" />
                <line x1="144" y1="80" x2="188" y2="110" stroke="#C84B31" strokeWidth="1.6" />
                <line x1="220" y1="110" x2="258" y2="80" stroke="#1A6B54" strokeWidth="1.6" />
              </>
            ) : (
              <>
                <line x1="78" y1="80" x2="116" y2="110" stroke="#C84B31" strokeWidth="1.6" />
                <line x1="144" y1="110" x2="188" y2="80" stroke="#1A6B54" strokeWidth="1.6" />
                <line x1="220" y1="80" x2="258" y2="110" stroke="#C84B31" strokeWidth="1.6" />
              </>
            )}
          </svg>
          <TexPin x={29} y={22} vbH={136} tex="$x$" />
          <TexPin x={29} y={50} vbH={136} tex="$y'$" />
          <TexPin x={29} y={95} vbH={136} tex="$y$" />
          <TexPin x={66} y={22} vbH={136} tex="$-\infty$" />
          <TexPin x={130} y={22} vbH={136} tex={x1} />
          <TexPin x={204} y={22} vbH={136} tex={x2} />
          <TexPin x={270} y={22} vbH={136} tex="$+\infty$" />
          <TexPin x={96} y={50} vbH={136} tex={s1} color={c1} />
          <TexPin x={130} y={50} vbH={136} tex="$0$" />
          <TexPin x={167} y={50} vbH={136} tex={s2} color={c2} />
          <TexPin x={204} y={50} vbH={136} tex="$0$" />
          <TexPin x={240} y={50} vbH={136} tex={s3} color={c1} />
          {aSign > 0 ? (
            <>
              <TexPin x={64} y={114} vbH={136} tex="$-\infty$" fontSize="0.72rem" />
              <TexPin x={130} y={76} vbH={136} tex={y1} color="#1A6B54" />
              <TexPin x={204} y={114} vbH={136} tex={y2} color="#C84B31" />
              <TexPin x={272} y={76} vbH={136} tex="$+\infty$" fontSize="0.72rem" />
            </>
          ) : (
            <>
              <TexPin x={64} y={76} vbH={136} tex="$+\infty$" fontSize="0.72rem" />
              <TexPin x={130} y={114} vbH={136} tex={y1} color="#C84B31" />
              <TexPin x={204} y={76} vbH={136} tex={y2} color="#1A6B54" />
              <TexPin x={272} y={114} vbH={136} tex="$-\infty$" fontSize="0.72rem" />
            </>
          )}
        </div>
      </div>
    );
  }

  if (kind === 'wave_circuit') {
    const rTex = String(params.rTex || '$R$');
    const lTex = String(params.lTex || '$L$');
    const cTex = String(params.cTex || '$C$');
    const uTex = String(params.uTex || params.formulaTex || '$u_{AB} = U_0\\cos(\\omega t + \\varphi)$');
    return (
      <div style={boxStyle} aria-label="Sơ đồ mạch điện xoay chiều RLC nối tiếp" data-diagram-kind="wave_circuit">
        {titleEl}
        <div style={stageWrapStyle(122)}>
          <svg viewBox="0 0 300 122" width="100%" height="100%" role="img">
            {/* Dây dẫn nối tiếp A -> R -> L -> C -> B */}
            <line x1="26" y1="54" x2="66" y2="54" stroke="#1F2421" strokeWidth="1.8" />
            <rect x="66" y="42" width="46" height="24" rx="3" fill="#FFFFFF" stroke="#1A6B54" strokeWidth="1.8" />
            <line x1="112" y1="54" x2="136" y2="54" stroke="#1F2421" strokeWidth="1.8" />
            <path
              d="M 136 54 A 7 7 0 0 1 150 54 A 7 7 0 0 1 164 54 A 7 7 0 0 1 178 54 A 7 7 0 0 1 192 54"
              fill="none"
              stroke="#B56314"
              strokeWidth="1.9"
            />
            <line x1="192" y1="54" x2="222" y2="54" stroke="#1F2421" strokeWidth="1.8" />
            <line x1="222" y1="38" x2="222" y2="70" stroke="#C84B31" strokeWidth="2.2" />
            <line x1="232" y1="38" x2="232" y2="70" stroke="#C84B31" strokeWidth="2.2" />
            <line x1="232" y1="54" x2="274" y2="54" stroke="#1F2421" strokeWidth="1.8" />
            <circle cx="26" cy="54" r="3.4" fill="#1F2421" />
            <circle cx="274" cy="54" r="3.4" fill="#1F2421" />
            {/* Nhánh kí hiệu điện áp xoay chiều hai đầu A-B */}
            <path
              d="M 32 88 L 136 88 M 164 88 L 268 88"
              stroke="#8B7E6A"
              strokeDasharray="3 3"
              strokeWidth="1.2"
            />
            <circle cx="150" cy="88" r="11" fill="#FFFFFF" stroke="#1A6B54" strokeWidth="1.4" />
            <path d="M 143 88 Q 146.5 81, 150 88 T 157 88" fill="none" stroke="#1A6B54" strokeWidth="1.5" />
          </svg>
          <TexPin x={26} y={34} vbH={122} tex="$A$" />
          <TexPin x={89} y={26} vbH={122} tex={rTex} color="#1A6B54" />
          <TexPin x={164} y={26} vbH={122} tex={lTex} color="#B56314" />
          <TexPin x={227} y={24} vbH={122} tex={cTex} color="#C84B31" />
          <TexPin x={274} y={34} vbH={122} tex="$B$" />
          <TexPin x={150} y={110} vbH={122} tex={uTex} color="#3D4F49" fontSize="0.74rem" bg />
        </div>
      </div>
    );
  }

  if (kind === 'harmonic_wave') {
    const posA = String(params.posAmpTex || params.amplitudeLabel || '+A');
    const negA = String(params.negAmpTex || params.negAmplitudeLabel || '-A');
    const formulaTex = String(params.formulaTex || params.omegaLabel || '');
    const phaseRad = Number.isFinite(Number(params.phaseRad)) ? Number(params.phaseRad) : 0;
    const phaseTex = String(params.phaseTex || '');
    const wavePts: string[] = [];
    for (let i = 0; i <= 80; i += 1) {
      const t = i / 80;
      const sx = 56 + t * 212;
      const sy = 70 - 42 * Math.cos(t * Math.PI * 2.5 + phaseRad);
      wavePts.push(`${i === 0 ? 'M' : 'L'} ${sx.toFixed(1)} ${sy.toFixed(1)}`);
    }
    const y0 = 70 - 42 * Math.cos(phaseRad);
    return (
      <div style={boxStyle} aria-label="Đồ thị dao động điều hòa" data-diagram-kind="harmonic_wave" data-phase-rad={phaseRad.toFixed(3)}>
        {titleEl}
        <div style={stageWrapStyle(138)}>
          <svg viewBox="0 0 300 138" width="100%" height="100%" role="img">
            <line x1="48" y1="70" x2="280" y2="70" stroke="#1F2421" strokeWidth="1.4" />
            <line x1="56" y1="14" x2="56" y2="124" stroke="#1F2421" strokeWidth="1.4" />
            <line x1="56" y1="28" x2="268" y2="28" stroke="#B9B0A2" strokeDasharray="3 3" strokeWidth="1" />
            <line x1="56" y1="112" x2="268" y2="112" stroke="#B9B0A2" strokeDasharray="3 3" strokeWidth="1" />
            <path d={wavePts.join(' ')} fill="none" stroke="#1A6B54" strokeWidth="2.3" />
            <circle cx="56" cy={y0} r="3.6" fill="#C84B31" />
          </svg>
          <TexPin x={50} y={28} vbH={138} tex={posA} color="#1A6B54" align="right" />
          <TexPin x={48} y={79} vbH={138} tex="$O$" align="right" />
          <TexPin x={50} y={112} vbH={138} tex={negA} color="#C84B31" align="right" />
          <TexPin x={286} y={70} vbH={138} tex="$t$" />
          {phaseTex && (
            <TexPin x={64} y={16} vbH={138} tex={phaseTex} color="#C84B31" align="left" fontSize="0.7rem" bg />
          )}
          {formulaTex && (
            <TexPin x={276} y={16} vbH={138} tex={formulaTex} color="#3D4F49" align="right" fontSize="0.7rem" bg />
          )}
        </div>
      </div>
    );
  }

  if (kind === 'rlc_vector_diagram') {
    const rVal = params.rVal !== null && params.rVal !== undefined ? Number(params.rVal) : null;
    const zlVal = params.zlVal !== null && params.zlVal !== undefined ? Number(params.zlVal) : null;
    const zcVal = params.zcVal !== null && params.zcVal !== undefined ? Number(params.zcVal) : null;
    const zVal = params.zVal !== null && params.zVal !== undefined ? Number(params.zVal) : null;
    const phiDeg = params.phiDeg !== null && params.phiDeg !== undefined ? Number(params.phiDeg) : null;
    if (rVal === null && zlVal === null && zcVal === null) return null;
    const ox = 86;
    const oy = 86;
    const maxMag = Math.max(1, rVal ?? 40, zlVal ?? 30, zcVal ?? 20);
    const scale = 56 / maxMag;
    const rx = ox + (rVal !== null ? Math.max(24, rVal * scale * 1.4) : 64);
    const ly = oy - (zlVal !== null ? Math.max(18, zlVal * scale) : 0);
    const cy = oy + (zcVal !== null ? Math.max(18, zcVal * scale) : 0);
    const netY = oy - ((zlVal ?? 0) - (zcVal ?? 0)) * scale;
    const fmt = (n: number) => String(Number(n.toFixed(1))).replace('.', ',');
    return (
      <div style={boxStyle} aria-label="Giản đồ vectơ mạch R-L-C" data-diagram-kind="rlc_vector_diagram">
        {titleEl}
        <div style={stageWrapStyle(166)}>
          <svg viewBox="0 0 300 166" width="100%" height="100%" role="img">
            <defs>
              <marker id="mc-vec-teal" markerWidth="6" markerHeight="6" refX="5" refY="3" orient="auto">
                <path d="M0,0 L6,3 L0,6 Z" fill="#1A6B54" />
              </marker>
              <marker id="mc-vec-amb" markerWidth="6" markerHeight="6" refX="5" refY="3" orient="auto">
                <path d="M0,0 L6,3 L0,6 Z" fill="#B56314" />
              </marker>
              <marker id="mc-vec-red" markerWidth="6" markerHeight="6" refX="5" refY="3" orient="auto">
                <path d="M0,0 L6,3 L0,6 Z" fill="#C84B31" />
              </marker>
            </defs>
            {/* Trục dòng điện I */}
            <line x1="28" y1={oy} x2="278" y2={oy} stroke="#94A3B8" strokeWidth="1.2" strokeDasharray="3 3" />
            {/* R */}
            <line x1={ox} y1={oy} x2={rx} y2={oy} stroke="#1A6B54" strokeWidth="2.4" markerEnd="url(#mc-vec-teal)" />
            {/* Z_L */}
            {zlVal !== null && zlVal > 0 && (
              <line x1={ox} y1={oy} x2={ox} y2={ly} stroke="#B56314" strokeWidth="2.2" markerEnd="url(#mc-vec-amb)" />
            )}
            {/* Z_C */}
            {zcVal !== null && zcVal > 0 && (
              <line x1={ox} y1={oy} x2={ox} y2={cy} stroke="#1D72B8" strokeWidth="2.2" />
            )}
            {/* Net Z */}
            <line x1={ox} y1={oy} x2={rx} y2={netY} stroke="#C84B31" strokeWidth="2.5" markerEnd="url(#mc-vec-red)" />
            <line x1={rx} y1={oy} x2={rx} y2={netY} stroke="#94A3B8" strokeWidth="1.1" strokeDasharray="3 3" />
            <line x1={ox} y1={netY} x2={rx} y2={netY} stroke="#94A3B8" strokeWidth="1.1" strokeDasharray="3 3" />
            <circle cx={ox} cy={oy} r="3" fill="#1F2421" />
          </svg>
          <TexPin x={ox - 10} y={oy + 10} vbH={166} tex="$O$" fontSize="0.72rem" />
          <TexPin x={274} y={oy - 10} vbH={166} tex="$I$" color="#475569" fontSize="0.74rem" />
          <TexPin x={(ox + rx) / 2} y={oy + 14} vbH={166} tex={rVal !== null ? `$R=${fmt(rVal)}\\,\\Omega$` : '$R$'} color="#1A6B54" fontSize="0.72rem" bg />
          {zlVal !== null && zlVal > 0 && (
            <TexPin x={ox - 8} y={Math.max(18, ly)} vbH={166} tex={`$Z_L=${fmt(zlVal)}\\,\\Omega$`} color="#B56314" align="right" fontSize="0.7rem" bg />
          )}
          {zcVal !== null && zcVal > 0 && (
            <TexPin x={ox - 8} y={Math.min(152, cy)} vbH={166} tex={`$Z_C=${fmt(zcVal)}\\,\\Omega$`} color="#1D72B8" align="right" fontSize="0.7rem" bg />
          )}
          <TexPin
            x={Math.min(258, rx + 8)}
            y={Math.max(20, Math.min(144, netY - 4))}
            vbH={166}
            tex={zVal !== null ? `$Z=${fmt(zVal)}\\,\\Omega$` : '$Z$'}
            color="#C84B31"
            align="left"
            fontSize="0.72rem"
            bg
          />
          {phiDeg !== null && (
            <TexPin x={286} y={148} vbH={166} tex={`$\\varphi \\approx ${phiDeg}^{\\circ}$`} color="#C84B31" align="right" fontSize="0.72rem" bg />
          )}
        </div>
      </div>
    );
  }

  if (kind === 'dc_circuit') {
    const conn = String(params.connection || 'single');
    const emfVal = params.emfVal !== null && params.emfVal !== undefined ? Number(params.emfVal) : null;
    const rInternal = params.rInternal !== null && params.rInternal !== undefined ? Number(params.rInternal) : null;
    const r1Val = params.r1Val !== null && params.r1Val !== undefined ? Number(params.r1Val) : null;
    const r2Val = params.r2Val !== null && params.r2Val !== undefined ? Number(params.r2Val) : null;
    if (emfVal === null && rInternal === null && r1Val === null && r2Val === null) return null;
    const fmt = (n: number) => String(Number(n.toFixed(2))).replace('.', ',');
    const srcTex =
      emfVal !== null && rInternal !== null
        ? `$\\mathcal{E}=${fmt(emfVal)}\\text{ V},\\; r=${fmt(rInternal)}\\,\\Omega$`
        : emfVal !== null
          ? `$\\mathcal{E}=${fmt(emfVal)}\\text{ V}$`
          : rInternal !== null
            ? `$r=${fmt(rInternal)}\\,\\Omega$`
            : '$\\mathcal{E},\\,r$';
    const r1Tex = r1Val !== null ? `$R_1=${fmt(r1Val)}\\,\\Omega$` : '$R_1$';
    const r2Tex = r2Val !== null ? `$R_2=${fmt(r2Val)}\\,\\Omega$` : '$R_2$';
    const rSingleTex = r1Val !== null ? `$R=${fmt(r1Val)}\\,\\Omega$` : '$R$';
    return (
      <div style={boxStyle} aria-label="Sơ đồ mạch điện một chiều" data-diagram-kind="dc_circuit">
        {titleEl}
        <div style={stageWrapStyle(146)}>
          <svg viewBox="0 0 300 146" width="100%" height="100%" role="img">
            {/* Vòng dây chính */}
            <line x1="60" y1="108" x2="132" y2="108" stroke="#1F2421" strokeWidth="1.8" />
            <line x1="158" y1="108" x2="240" y2="108" stroke="#1F2421" strokeWidth="1.8" />
            {/* Nguồn điện một chiều */}
            <line x1="132" y1="90" x2="132" y2="126" stroke="#1A6B54" strokeWidth="2.8" />
            <line x1="142" y1="98" x2="142" y2="118" stroke="#C84B31" strokeWidth="2.2" />
            <line x1="148" y1="90" x2="148" y2="126" stroke="#1A6B54" strokeWidth="2.8" />
            <line x1="158" y1="98" x2="158" y2="118" stroke="#C84B31" strokeWidth="2.2" />
            <line x1="60" y1="108" x2="60" y2="48" stroke="#1F2421" strokeWidth="1.8" />
            <line x1="240" y1="108" x2="240" y2="48" stroke="#1F2421" strokeWidth="1.8" />
            {conn === 'parallel' ? (
              <>
                <line x1="60" y1="48" x2="96" y2="48" stroke="#1F2421" strokeWidth="1.8" />
                <line x1="204" y1="48" x2="240" y2="48" stroke="#1F2421" strokeWidth="1.8" />
                <line x1="96" y1="28" x2="96" y2="68" stroke="#1F2421" strokeWidth="1.6" />
                <line x1="204" y1="28" x2="204" y2="68" stroke="#1F2421" strokeWidth="1.6" />
                <line x1="96" y1="28" x2="126" y2="28" stroke="#1F2421" strokeWidth="1.6" />
                <line x1="174" y1="28" x2="204" y2="28" stroke="#1F2421" strokeWidth="1.6" />
                <rect x="126" y="18" width="48" height="20" rx="3" fill="#FFFFFF" stroke="#1A6B54" strokeWidth="1.8" />
                <line x1="96" y1="68" x2="126" y2="68" stroke="#1F2421" strokeWidth="1.6" />
                <line x1="174" y1="68" x2="204" y2="68" stroke="#1F2421" strokeWidth="1.6" />
                <rect x="126" y="58" width="48" height="20" rx="3" fill="#FFFFFF" stroke="#B56314" strokeWidth="1.8" />
              </>
            ) : conn === 'series' ? (
              <>
                <line x1="60" y1="48" x2="88" y2="48" stroke="#1F2421" strokeWidth="1.8" />
                <rect x="88" y="36" width="48" height="24" rx="3" fill="#FFFFFF" stroke="#1A6B54" strokeWidth="1.8" />
                <line x1="136" y1="48" x2="164" y2="48" stroke="#1F2421" strokeWidth="1.8" />
                <rect x="164" y="36" width="48" height="24" rx="3" fill="#FFFFFF" stroke="#B56314" strokeWidth="1.8" />
                <line x1="212" y1="48" x2="240" y2="48" stroke="#1F2421" strokeWidth="1.8" />
              </>
            ) : (
              <>
                <line x1="60" y1="48" x2="122" y2="48" stroke="#1F2421" strokeWidth="1.8" />
                <rect x="122" y="36" width="56" height="24" rx="3" fill="#FFFFFF" stroke="#1A6B54" strokeWidth="1.8" />
                <line x1="178" y1="48" x2="240" y2="48" stroke="#1F2421" strokeWidth="1.8" />
              </>
            )}
            <text x="122" y="90" fontSize="11" fill="#1A6B54" fontWeight="700">+</text>
            <text x="163" y="90" fontSize="12" fill="#C84B31" fontWeight="700">−</text>
          </svg>
          {conn === 'parallel' ? (
            <>
              <TexPin x={150} y={10} vbH={146} tex={r1Tex} color="#1A6B54" fontSize="0.7rem" bg />
              <TexPin x={150} y={84} vbH={146} tex={r2Tex} color="#B56314" fontSize="0.7rem" bg />
            </>
          ) : conn === 'series' ? (
            <>
              <TexPin x={112} y={24} vbH={146} tex={r1Tex} color="#1A6B54" fontSize="0.7rem" bg />
              <TexPin x={188} y={24} vbH={146} tex={r2Tex} color="#B56314" fontSize="0.7rem" bg />
            </>
          ) : (
            <TexPin x={150} y={24} vbH={146} tex={rSingleTex} color="#1A6B54" fontSize="0.72rem" bg />
          )}
          <TexPin x={150} y={134} vbH={146} tex={srcTex} color="#3D4F49" fontSize="0.72rem" bg />
        </div>
      </div>
    );
  }

  if (kind === 'bar_chart') {
    const bars = Array.isArray(params.bars) ? (params.bars as BarDatum[]) : [];
    if (bars.length === 0) return null;
    const maxVal = Math.max(1, ...bars.map((b) => Number(b.value) || 0));
    const slotW = Math.min(54, Math.floor(224 / bars.length));

    return (
      <div style={boxStyle} aria-label="Biểu đồ số liệu thực" data-diagram-kind="bar_chart">
        {titleEl}
        <div style={stageWrapStyle(148)}>
          <svg viewBox="0 0 300 148" width="100%" height="100%" role="img">
            <line x1="36" y1="116" x2="278" y2="116" stroke="#1F2421" strokeWidth="1.5" />
            <line x1="36" y1="16" x2="36" y2="116" stroke="#1F2421" strokeWidth="1.5" />
            {bars.map((b, i) => {
              const val = Number(b.value) || 0;
              const barH = Math.max(8, Math.round((val / maxVal) * 80));
              const x = 48 + i * slotW;
              const y = 116 - barH;
              const w = Math.max(20, slotW - 14);
              return (
                <rect
                  key={`rect_${b.label}_${i}`}
                  x={x}
                  y={y}
                  width={w}
                  height={barH}
                  rx="4"
                  fill={i % 2 === 0 ? '#1A6B54' : '#D9822B'}
                />
              );
            })}
          </svg>
          {bars.map((b, i) => {
            const val = Number(b.value) || 0;
            const barH = Math.max(8, Math.round((val / maxVal) * 80));
            const x = 48 + i * slotW;
            const y = 116 - barH;
            const w = Math.max(20, slotW - 14);
            return (
              <React.Fragment key={`bar_pin_${b.label}_${i}`}>
                <TexPin x={x + w / 2} y={y - 8} vbH={148} tex={`$${val}$`} fontSize="0.74rem" />
                <TexPin
                  x={x + w / 2}
                  y={131}
                  vbH={148}
                  tex={b.labelTex || `$${b.label.replace(';', ';\\,')}$`}
                  color="#3D4F49"
                  fontSize="0.7rem"
                />
              </React.Fragment>
            );
          })}
        </div>
      </div>
    );
  }

  if (kind === 'pv_diagram') {
    const proc = String(params.process || 'isothermal');
    const pUnit = String(params.pUnit || 'atm');
    const vUnit = String(params.vUnit || 'L');
    const p1 = params.p1 !== null && params.p1 !== undefined ? Number(params.p1) : null;
    const p2Raw = params.p2 !== null && params.p2 !== undefined ? Number(params.p2) : null;
    const v1 = params.v1 !== null && params.v1 !== undefined ? Number(params.v1) : null;
    const v2Raw = params.v2 !== null && params.v2 !== undefined ? Number(params.v2) : null;
    const askP2 = Boolean(params.askP2);
    const askV2 = Boolean(params.askV2);
    const fmt = (n: number) => String(Number(n.toFixed(2))).replace('.', ',');
    const p1Lbl = p1 !== null && Number.isFinite(p1) ? fmt(p1) : 'p₁';
    const p2Lbl = proc === 'isobaric' ? p1Lbl : askP2 || p2Raw === null ? 'p₂ = ?' : fmt(p2Raw);
    const v1Lbl = v1 !== null && Number.isFinite(v1) ? fmt(v1) : 'V₁';
    const v2Lbl = proc === 'isochoric' ? v1Lbl : askV2 || v2Raw === null ? 'V₂ = ?' : fmt(v2Raw);
    let x1 = 112;
    let y1 = 54;
    let x2 = 224;
    let y2 = 108;
    let pathEl: React.ReactNode = null;
    if (proc === 'isochoric') {
      x1 = 156; x2 = 156; y1 = 106; y2 = 44;
      pathEl = <line x1={x1} y1={y1} x2={x2} y2={y2} stroke="#126F73" strokeWidth="2.8" />;
    } else if (proc === 'isobaric') {
      x1 = 100; x2 = 236; y1 = 72; y2 = 72;
      pathEl = <line x1={x1} y1={y1} x2={x2} y2={y2} stroke="#126F73" strokeWidth="2.8" />;
    } else {
      if (v1 !== null && v2Raw !== null && v2Raw < v1) { x1 = 226; y1 = 108; x2 = 112; y2 = 50; }
      const pts: string[] = [];
      const u1 = Math.max(24, x1 - 56);
      const y1h = 132 - y1;
      for (let i = 0; i <= 24; i++) {
        const lx = x1 + ((x2 - x1) * i) / 24;
        const u = Math.max(24, lx - 56);
        const ly = 132 - Math.min(96, Math.max(12, y1h * (u1 / u)));
        pts.push(`${lx.toFixed(1)},${ly.toFixed(1)}`);
      }
      pathEl = <polyline points={pts.join(' ')} fill="none" stroke="#126F73" strokeWidth="2.8" />;
    }
    const t1K = params.t1K !== null && params.t1K !== undefined ? Number(params.t1K) : 0;
    const t2K = params.t2K !== null && params.t2K !== undefined ? Number(params.t2K) : null;
    return (
      <div style={boxStyle} aria-label="Giản đồ p–V khí lí tưởng" data-diagram-kind="pv_diagram">
        {titleEl}
        <div style={stageWrapStyle(160)}>
          <svg viewBox="0 0 300 160" width="100%" height="100%" role="img">
            <line x1="56" y1="132" x2="278" y2="132" stroke="#1F2421" strokeWidth="1.8" />
            <line x1="56" y1="132" x2="56" y2="20" stroke="#1F2421" strokeWidth="1.8" />
            <polygon points="278,132 271,128 271,136" fill="#1F2421" />
            <polygon points="56,20 52,27 60,27" fill="#1F2421" />
            <line x1="56" y1={y1} x2={x1} y2={y1} stroke="#64748B" strokeWidth="1.1" strokeDasharray="4 3" />
            <line x1={x1} y1={y1} x2={x1} y2="132" stroke="#64748B" strokeWidth="1.1" strokeDasharray="4 3" />
            <line x1="56" y1={y2} x2={x2} y2={y2} stroke="#64748B" strokeWidth="1.1" strokeDasharray="4 3" />
            <line x1={x2} y1={y2} x2={x2} y2="132" stroke="#64748B" strokeWidth="1.1" strokeDasharray="4 3" />
            {pathEl}
            <circle cx={x1} cy={y1} r="4.5" fill="#126F73" />
            <circle cx={x2} cy={y2} r="4.5" fill="#C8553D" />
            <text x="64" y="28" fontSize="11" fill="#1F2421" fontWeight="700">p ({pUnit})</text>
            <text x="276" y="149" fontSize="11" fill="#1F2421" textAnchor="end" fontWeight="700">V ({vUnit})</text>
            <text x="48" y="146" fontSize="10" fill="#475569" textAnchor="end">O</text>
            <text x="50" y={y1 + 4} fontSize="10.5" fill="#1F2421" textAnchor="end">{p1Lbl}</text>
            {proc !== 'isobaric' && <text x="50" y={y2 + 4} fontSize="10.5" fill={askP2 ? '#C8553D' : '#1F2421'} textAnchor="end" fontWeight={askP2 ? '700' : '400'}>{p2Lbl}</text>}
            <text x={x1} y="147" fontSize="10.5" fill="#1F2421" textAnchor="middle">{v1Lbl}</text>
            {proc !== 'isochoric' && <text x={x2} y="147" fontSize="10.5" fill={askV2 ? '#C8553D' : '#1F2421'} textAnchor="middle" fontWeight={askV2 ? '700' : '400'}>{v2Lbl}</text>}
            <text x={x1 + 8} y={y1 - 6} fontSize="10.5" fill="#126F73" fontWeight="700">(1)</text>
            <text x={x2 + 8} y={y2 - 6} fontSize="10.5" fill="#C8553D" fontWeight="700">(2)</text>
            {t1K > 0 && (
              <text x="272" y="28" fontSize="10" fill="#126F73" textAnchor="end" fontWeight="700">
                {`T₁ = ${t1K} K${t2K ? ` → T₂ = ${t2K} K` : ''}`}
              </text>
            )}
          </svg>
        </div>
      </div>
    );
  }

  if (kind === 'heating_curve') {
    const tStart = Number(params.tStart);
    const tEnd = Number(params.tEnd);
    if (!Number.isFinite(tStart) || !Number.isFinite(tEnd)) return null;
    const hasBoil = Boolean(params.hasBoiling);
    const mKg = params.mKg !== null && params.mKg !== undefined && Number.isFinite(Number(params.mKg)) ? Number(params.mKg) : null;
    const phaseLbl = String(params.phaseLabel || (hasBoil ? 'Hóa hơi (Lm)' : ''));
    const x0 = 66;
    const x1 = hasBoil ? 168 : 244;
    const x2 = 264;
    const yL = 108;
    const yH = 44;
    const fmt = (n: number) => String(Number(n.toFixed(2))).replace('.', ',');
    return (
      <div style={boxStyle} aria-label="Đường cong nhiệt độ theo nhiệt lượng" data-diagram-kind="heating_curve">
        {titleEl}
        <div style={stageWrapStyle(152)}>
          <svg viewBox="0 0 300 152" width="100%" height="100%" role="img">
            <line x1="54" y1="128" x2="282" y2="128" stroke="#1F2421" strokeWidth="1.8" />
            <line x1="54" y1="128" x2="54" y2="20" stroke="#1F2421" strokeWidth="1.8" />
            <polygon points="282,128 275,124 275,132" fill="#1F2421" />
            <polygon points="54,20 50,27 58,27" fill="#1F2421" />
            <line x1="54" y1={yL} x2={x0} y2={yL} stroke="#64748B" strokeWidth="1" strokeDasharray="3 3" />
            <line x1="54" y1={yH} x2={x1} y2={yH} stroke="#64748B" strokeWidth="1" strokeDasharray="3 3" />
            <line x1={x0} y1={yL} x2={x1} y2={yH} stroke="#126F73" strokeWidth="3" />
            {hasBoil && (
              <>
                <line x1={x1} y1={yH} x2={x2} y2={yH} stroke="#C8553D" strokeWidth="3" />
                <line x1={x1} y1={yH} x2={x1} y2="128" stroke="#64748B" strokeWidth="1" strokeDasharray="3 3" />
                <line x1={x2} y1={yH} x2={x2} y2="128" stroke="#64748B" strokeWidth="1" strokeDasharray="3 3" />
                <circle cx={x2} cy={yH} r="4" fill="#C8553D" />
                {phaseLbl && (
                  <text x={(x1 + x2) / 2} y={yH - 10} fontSize="10" fill="#C8553D" textAnchor="middle" fontWeight="700">{`Q₂ · ${phaseLbl}`}</text>
                )}
              </>
            )}
            {mKg !== null && (
              <text x={hasBoil ? x1 + 5 : 158} y="122" fontSize="9.5" fill="#1F2421">{`m = ${fmt(mKg)} kg`}</text>
            )}
            <circle cx={x0} cy={yL} r="4" fill="#126F73" />
            <circle cx={x1} cy={yH} r="4" fill="#C8553D" />
            <text x="61" y="28" fontSize="10.5" fill="#1F2421" fontWeight="700">T (°C)</text>
            <text x="278" y="144" fontSize="10.5" fill="#1F2421" textAnchor="end" fontWeight="700">Q (t)</text>
            <text x="48" y={yL + 4} fontSize="10" fill="#1F2421" textAnchor="end">{`${fmt(tStart)}°C`}</text>
            <text x="48" y={yH + 4} fontSize="10" fill="#C8553D" textAnchor="end" fontWeight="700">{`${fmt(tEnd)}°C`}</text>
            <text x={(x0 + x1) / 2 - 4} y={(yL + yH) / 2 - 10} fontSize="10" fill="#126F73" textAnchor="middle" fontWeight="700">Q₁ = mcΔT</text>
          </svg>
        </div>
      </div>
    );
  }

  if (kind === 'magnetic_loop') {
    const bVal = params.bVal !== null && params.bVal !== undefined && Number.isFinite(Number(params.bVal)) ? Number(params.bVal) : null;
    const sVal = params.sVal !== null && params.sVal !== undefined && Number.isFinite(Number(params.sVal)) ? Number(params.sVal) : null;
    const sUnit = String(params.sUnit || 'm²');
    const alphaRaw = params.alphaDeg !== null && params.alphaDeg !== undefined && Number.isFinite(Number(params.alphaDeg)) ? Number(params.alphaDeg) : null;
    const givenDeg = params.givenDeg !== null && params.givenDeg !== undefined && Number.isFinite(Number(params.givenDeg)) ? Number(params.givenDeg) : null;
    const drawAlpha = alphaRaw ?? 55;
    const refPlane = String(params.angleRef || 'normal') === 'plane';
    const cx = 116;
    const cy = 84;
    const planeRad = ((90 - drawAlpha) * Math.PI) / 180;
    const dx = Math.cos(planeRad) * 42;
    const dy = -Math.sin(planeRad) * 42;
    const px = 12;
    const py = 10;
    const normRad = (-drawAlpha * Math.PI) / 180;
    const nx = cx + Math.cos(normRad) * 58;
    const ny = cy + Math.sin(normRad) * 58;
    const fmt = (n: number) => String(Number(n.toFixed(3))).replace('.', ',');
    return (
      <div style={boxStyle} aria-label="Khung dây trong từ trường đều" data-diagram-kind="magnetic_loop">
        {titleEl}
        <div style={stageWrapStyle(154)}>
          <svg viewBox="0 0 300 154" width="100%" height="100%" role="img">
            {[-28, -14, 0, 14, 28].map((off) => (
              <g key={off}>
                <line x1="22" y1={cy + off} x2="204" y2={cy + off} stroke="#1D72B8" strokeWidth="1.3" />
                <polygon points={`204,${cy + off} 197,${cy + off - 3} 197,${cy + off + 3}`} fill="#1D72B8" />
              </g>
            ))}
            <polygon
              points={`${cx - dx - px},${cy - dy - py} ${cx + dx - px},${cy + dy - py} ${cx + dx + px},${cy + dy + py} ${cx - dx + px},${cy - dy + py}`}
              fill="rgba(242,174,56,0.22)"
              stroke="#B46910"
              strokeWidth="2.4"
            />
            <line x1={cx} y1={cy} x2={nx} y2={ny} stroke="#C8553D" strokeWidth="2.1" strokeDasharray="4 3" />
            <circle cx={nx} cy={ny} r="2.8" fill="#C8553D" />
            {alphaRaw !== null && (
              <>
                <path d={`M ${cx + 22} ${cy} A 22 22 0 0 0 ${cx + Math.cos(normRad) * 22} ${cy + Math.sin(normRad) * 22}`} fill="none" stroke="#C8553D" strokeWidth="1.5" />
                <rect x={cx + 24} y={cy - 19} width="46" height="14" rx="3" fill="rgba(250,246,238,0.92)" />
                <text x={cx + 27} y={cy - 9} fontSize="10" fill="#C8553D" fontWeight="700">{`α=${fmt(alphaRaw)}°`}</text>
              </>
            )}
            <text x="208" y={cy - 8} fontSize="11" fill="#1D72B8" fontWeight="700">B⃗</text>
            <text x={nx + 5} y={ny - 2} fontSize="11" fill="#C8553D" fontWeight="700">n⃗</text>
            {bVal !== null && <text x="220" y="42" fontSize="10.5" fill="#1D72B8" fontWeight="700">{`B = ${fmt(bVal)} T`}</text>}
            {sVal !== null && <text x="220" y="60" fontSize="10.5" fill="#1F2421">{`S = ${fmt(sVal)} ${sUnit}`}</text>}
            {refPlane && givenDeg !== null && alphaRaw !== null && (
              <>
                <text x="220" y="78" fontSize="10" fill="#1F2421">{`β(mp) = ${fmt(givenDeg)}°`}</text>
                <text x="220" y="95" fontSize="10" fill="#C8553D" fontWeight="700">{`α = 90°−β = ${fmt(alphaRaw)}°`}</text>
              </>
            )}
          </svg>
        </div>
      </div>
    );
  }

  if (kind === 'electrochem_cell') {
    const mL = String(params.anodeMetal || 'Zn');
    const pL = Number(params.anodePot ?? -0.76);
    const mR = String(params.cathodeMetal || 'Cu');
    const pR = Number(params.cathodePot ?? 0.34);
    const hideEmf = Boolean(params.hideEmf ?? true);
    const hidePol = Boolean(params.hidePolarity ?? false);
    const fmt = (n: number) => n.toFixed(2).replace('.', ',');
    return (
      <div style={boxStyle} aria-label="Sơ đồ pin điện hóa Galvani" data-diagram-kind="electrochem_cell">
        {titleEl}
        <div style={stageWrapStyle(156)}>
          <svg viewBox="0 0 300 156" width="100%" height="100%" role="img">
            <rect x="42" y="72" width="76" height="58" fill="rgba(46,158,173,0.16)" />
            <rect x="182" y="72" width="76" height="58" fill="rgba(36,112,216,0.18)" />
            <rect x="42" y="54" width="76" height="76" fill="none" stroke="#1F2421" strokeWidth="1.8" />
            <rect x="182" y="54" width="76" height="76" fill="none" stroke="#1F2421" strokeWidth="1.8" />
            <rect x="58" y="42" width="13" height="76" fill="#8D99A6" />
            <rect x="229" y="42" width="13" height="76" fill="#CC763D" />
            <polyline points="106,96 106,50 194,50 194,96" fill="none" stroke="#E0CC8F" strokeWidth="8" />
            <polyline points="106,96 106,50 194,50 194,96" fill="none" stroke="#1F2421" strokeWidth="1.4" />
            <polyline points="64.5,42 64.5,24 137,24" fill="none" stroke="#1F2421" strokeWidth="1.8" />
            <polyline points="163,24 235.5,24 235.5,42" fill="none" stroke="#1F2421" strokeWidth="1.8" />
            <circle cx="150" cy="24" r="13" fill="#FAF6EE" stroke="#126F73" strokeWidth="2" />
            <text x="150" y="28" fontSize="12" fill="#126F73" textAnchor="middle" fontWeight="700">V</text>
            <text x="248" y="28" fontSize="10" fill="#C8553D" fontWeight="700">
              {hideEmf ? 'E°pin=?' : `${fmt(pR - pL)}V`}
            </text>
            <text x="80" y="146" fontSize="9.8" fill="#1F2421" textAnchor="middle">
              {`${hidePol ? mL : `${mL} (−)`} · ${fmt(pL)}V`}
            </text>
            <text x="220" y="146" fontSize="9.8" fill="#1F2421" textAnchor="middle">
              {`${hidePol ? mR : `${mR} (+)`} · ${fmt(pR)}V`}
            </text>
          </svg>
        </div>
      </div>
    );
  }

  if (kind === 'three_phase_circuit') {
    const conn = String(params.connection || 'star');
    const lineVoltageTex = String(params.lineVoltageTex || '$U_d$');
    const phaseVoltageTex = String(params.phaseVoltageTex || (conn === 'delta' ? '$U_p = U_d$' : '$U_p = U_d / \\sqrt{3}$'));
    return (
      <div style={boxStyle} aria-label="Sơ đồ mạch điện 3 pha" data-diagram-kind="three_phase_circuit">
        {titleEl}
        <div style={stageWrapStyle(148)}>
          <svg viewBox="0 0 300 148" width="100%" height="100%" role="img">
            {conn === 'delta' ? (
              <>
                <polygon points="150,24 88,118 212,118" fill="none" stroke="#126F73" strokeWidth="2.4" />
                <line x1="150" y1="8" x2="150" y2="24" stroke="#1F2421" strokeWidth="1.8" />
                <line x1="56" y1="118" x2="88" y2="118" stroke="#1F2421" strokeWidth="1.8" />
                <line x1="212" y1="118" x2="244" y2="118" stroke="#1F2421" strokeWidth="1.8" />
                <circle cx="150" cy="24" r="3.5" fill="#D4891C" />
                <circle cx="88" cy="118" r="3.5" fill="#D4891C" />
                <circle cx="212" cy="118" r="3.5" fill="#D4891C" />
              </>
            ) : (
              <>
                <line x1="150" y1="82" x2="150" y2="24" stroke="#126F73" strokeWidth="2.4" />
                <line x1="150" y1="82" x2="88" y2="122" stroke="#126F73" strokeWidth="2.4" />
                <line x1="150" y1="82" x2="212" y2="122" stroke="#126F73" strokeWidth="2.4" />
                <line x1="150" y1="82" x2="246" y2="82" stroke="#64748B" strokeWidth="1.6" strokeDasharray="4 3" />
                <circle cx="150" cy="82" r="4" fill="#D4891C" />
                <circle cx="150" cy="24" r="3" fill="#1F2421" />
                <circle cx="88" cy="122" r="3" fill="#1F2421" />
                <circle cx="212" cy="122" r="3" fill="#1F2421" />
              </>
            )}
          </svg>
          <TexPin x={52} y={24} vbH={148} tex={lineVoltageTex} color="#126F73" bg fontSize="0.75rem" />
          <TexPin x={248} y={24} vbH={148} tex={phaseVoltageTex} color="#9A5B00" align="right" bg fontSize="0.75rem" />
        </div>
      </div>
    );
  }

  if (kind === 'ph_scale_bar') {
    const rawPh = Number(params.phValue ?? 7);
    const phVal = Math.max(0, Math.min(14, Number.isFinite(rawPh) ? rawPh : 7));
    const markerX = 24 + (phVal / 14) * 252;
    const zoneLabelVi = String(params.zoneLabelVi || (phVal < 5.5 ? 'Chua' : phVal <= 7.5 ? 'Trung tính' : 'Kiềm'));
    const markerTex = String(params.markerTex || `$\\text{pH} = ${phVal}$`);
    return (
      <div style={boxStyle} aria-label="Thang đo pH môi trường" data-diagram-kind="ph_scale_bar">
        {titleEl}
        <div style={stageWrapStyle(112)}>
          <svg viewBox="0 0 300 112" width="100%" height="100%" role="img">
            <rect x="24" y="48" width="99" height="18" rx="4" fill="#FDE6C4" stroke="#D4891C" strokeWidth="1" />
            <rect x="123" y="48" width="36" height="18" fill="#DCFCE7" stroke="#15803D" strokeWidth="1" />
            <rect x="159" y="48" width="117" height="18" rx="4" fill="#DBEAFE" stroke="#1D4ED8" strokeWidth="1" />
            <line x1={markerX} y1="30" x2={markerX} y2="76" stroke="#B91C1C" strokeWidth="2.6" />
            <circle cx={markerX} cy="30" r="4.5" fill="#B91C1C" />
            <text x="24" y="84" fontSize="10" fill="#475569">0</text>
            <text x="148" y="84" fontSize="10" fill="#15803D" textAnchor="middle">7</text>
            <text x="276" y="84" fontSize="10" fill="#475569" textAnchor="end">14</text>
            <text x="72" y="99" fontSize="10" fill="#9A5B00" textAnchor="middle">Chua</text>
            <text x="141" y="99" fontSize="10" fill="#15803D" textAnchor="middle">Trung tính</text>
            <text x="218" y="99" fontSize="10" fill="#1D4ED8" textAnchor="middle">Kiềm</text>
          </svg>
          <TexPin
            x={Math.min(252, Math.max(48, markerX))}
            y={14}
            vbH={112}
            tex={`${markerTex} (${zoneLabelVi})`}
            color="#991B1B"
            bg
            fontSize="0.72rem"
          />
        </div>
      </div>
    );
  }

  if (kind === 'shaded_region') {
    const shape = String(params.shape || 'dual_parabola_eye');
    const unit = String(params.unit || '');
    const uSuffix = unit ? ` ${unit}` : '';
    const hatchId = `mcHatch_${shape}`;
    if (shape === 'wall_semicircle_parabola') {
      const wVal = Number(params.width || 6);
      const hVal = Number(params.height || 3);
      const bVal = Number(params.halfSpan || wVal / 4);
      const hpVal = Number(params.parabolaHeight || hVal * 0.67);
      const rx = 104;
      const x0 = 150 - rx;
      const x1 = 150 + rx;
      const yBot = 148;
      const yTop = 148 - rx;
      const pxL = 150 - (bVal / (wVal / 2)) * rx;
      const pxR = 150 + (bVal / (wVal / 2)) * rx;
      const pCtrlY = yBot - 2 * (hpVal / hVal) * rx;
      const rectMinusSemiPath = `M ${x0},${yBot} L ${x0},${yTop} L ${x1},${yTop} L ${x1},${yBot} A ${rx},${rx} 0 0,0 ${x0},${yBot} Z`;
      const parabolPath = `M ${pxL},${yBot} Q 150,${pCtrlY} ${pxR},${yBot} Z`;
      return (
        <div style={boxStyle} aria-label="Hình minh họa tường nửa đường tròn và parabol" data-diagram-kind="shaded_region">
          {titleEl}
          <div style={stageWrapStyle(178)}>
            <svg viewBox="0 0 300 178" width="100%" height="100%" role="img">
              <defs>
                <pattern id={hatchId} width="6" height="6" patternTransform="rotate(45 0 0)" patternUnits="userSpaceOnUse">
                  <line x1="0" y1="0" x2="0" y2="6" stroke="#126F73" strokeWidth="1.4" strokeOpacity="0.55" />
                </pattern>
              </defs>
              <path d={rectMinusSemiPath} fill={`url(#${hatchId})`} stroke="#1B2741" strokeWidth="1.7" />
              <path d={`M ${x0},${yBot} A ${rx},${rx} 0 0,1 ${x1},${yBot}`} fill="#FFFFFF" stroke="#1B2741" strokeWidth="1.6" />
              <path d={parabolPath} fill="rgba(212,137,28,0.22)" stroke="#B45309" strokeWidth="2.1" />
              <line x1={x0} y1={yBot} x2={x1} y2={yBot} stroke="#1B2741" strokeWidth="1.8" />
              <line x1="150" y1={yBot} x2="150" y2={yBot - (hpVal / hVal) * rx} stroke="#B45309" strokeWidth="1.3" strokeDasharray="3 3" />
              <circle cx="150" cy={yBot - (hpVal / hVal) * rx} r="3" fill="#B45309" />
            </svg>
            <TexPin x={150} y={24} vbH={178} tex={`$${wVal}${uSuffix}$`} color="#1B2741" bg fontSize="0.8rem" />
            <TexPin x={274} y={96} vbH={178} tex={`$${hVal}${uSuffix}$`} color="#1B2741" fontSize="0.8rem" />
            <TexPin x={150} y={164} vbH={178} tex={`$h_p = ${hpVal}${uSuffix},\\; b = ${bVal}${uSuffix}$`} color="#9A5B00" bg fontSize="0.76rem" />
          </div>
        </div>
      );
    }

    if (shape === 'square_two_parabolas') {
      const side = Number(params.side || 6);
      const x0 = 96;
      const y0 = 148;
      const sz = 108;
      const pts1: string[] = [];
      const pts2: string[] = [];
      for (let i = 0; i <= 32; i += 1) {
        const t = i / 32;
        pts1.push(`${(x0 + t * sz).toFixed(1)},${(y0 - t * t * sz).toFixed(1)}`);
        pts2.unshift(`${(x0 + t * sz).toFixed(1)},${(y0 - Math.sqrt(t) * sz).toFixed(1)}`);
      }
      const leafPath = `M ${pts1.join(' L ')} L ${pts2.join(' L ')} Z`;
      return (
        <div style={boxStyle} aria-label="Hình vuông và hai đường cong đối xứng" data-diagram-kind="shaded_region">
          {titleEl}
          <div style={stageWrapStyle(178)}>
            <svg viewBox="0 0 300 178" width="100%" height="100%" role="img">
              <rect x={x0} y={y0 - sz} width={sz} height={sz} fill="#F8FAFC" stroke="#1B2741" strokeWidth="1.8" />
              <path d={leafPath} fill="rgba(18,111,115,0.28)" stroke="#126F73" strokeWidth="2.1" />
              <line x1={x0} y1={y0} x2={x0 + sz} y2={y0 - sz} stroke="#94A3B8" strokeWidth="1" strokeDasharray="3 3" />
              <circle cx={x0} cy={y0} r="3" fill="#1B2741" />
              <circle cx={x0 + sz} cy={y0 - sz} r="3" fill="#126F73" />
            </svg>
            <TexPin x={84} y={154} vbH={178} tex="$O$" color="#1B2741" fontSize="0.78rem" />
            <TexPin x={218} y={36} vbH={178} tex={`$B(${side};\\,${side})$`} color="#126F73" fontSize="0.76rem" />
            <TexPin x={150} y={165} vbH={178} tex={`$a = ${side}${uSuffix}$`} color="#1B2741" bg fontSize="0.78rem" />
          </div>
        </div>
      );
    }

    if (shape === 'two_cubic_ratio') {
      const roots = Array.isArray(params.roots) ? params.roots.map(Number) : [-4, -1, 4];
      const [r1, r2, r3] = roots.length >= 3 ? roots : [-4, -1, 4];
      const xMin = r1 - 0.6;
      const xMax = r3 + 0.6;
      const mapX = (xv: number) => 28 + ((xv - xMin) / (xMax - xMin)) * 244;
      const evalH = (xv: number) => (xv - r1) * (xv - r2) * (xv - r3);
      let maxAbs = 1;
      for (let i = 0; i <= 80; i += 1) {
        maxAbs = Math.max(maxAbs, Math.abs(evalH(xMin + ((xMax - xMin) * i) / 80)));
      }
      const mapY = (yv: number) => 88 - (yv / maxAbs) * 56;
      const seg = (a: number, b: number) => {
        const pts: string[] = [];
        for (let i = 0; i <= 32; i += 1) {
          const xv = a + ((b - a) * i) / 32;
          pts.push(`${mapX(xv).toFixed(1)},${mapY(evalH(xv)).toFixed(1)}`);
        }
        return pts;
      };
      const s1Path = `M ${mapX(r1).toFixed(1)},88 L ${seg(r1, r2).join(' L ')} L ${mapX(r2).toFixed(1)},88 Z`;
      const s2Path = `M ${mapX(r2).toFixed(1)},88 L ${seg(r2, r3).join(' L ')} L ${mapX(r3).toFixed(1)},88 Z`;
      return (
        <div style={boxStyle} aria-label="Hai đồ thị bậc ba cắt nhau tại 3 điểm" data-diagram-kind="shaded_region">
          {titleEl}
          <div style={stageWrapStyle(172)}>
            <svg viewBox="0 0 300 172" width="100%" height="100%" role="img">
              <line x1="20" y1="88" x2="282" y2="88" stroke="#334155" strokeWidth="1.5" />
              <line x1={mapX(0)} y1="16" x2={mapX(0)} y2="156" stroke="#94A3B8" strokeWidth="1.1" strokeDasharray="3 3" />
              <path d={s1Path} fill="rgba(18,111,115,0.28)" stroke="#126F73" strokeWidth="1.8" />
              <path d={s2Path} fill="rgba(212,137,28,0.26)" stroke="#B45309" strokeWidth="1.8" />
              <polyline fill="none" stroke="#1B2741" strokeWidth="2.1" points={seg(xMin, xMax).join(' ')} />
              {[r1, r2, r3].map((rv) => (
                <circle key={rv} cx={mapX(rv)} cy={88} r="3.2" fill="#B23A48" />
              ))}
            </svg>
            <TexPin x={(mapX(r1) + mapX(r2)) / 2} y={56} vbH={172} tex="$S_1$" color="#126F73" bg fontSize="0.82rem" />
            <TexPin x={(mapX(r2) + mapX(r3)) / 2} y={120} vbH={172} tex="$S_2$" color="#9A5B00" bg fontSize="0.82rem" />
            <TexPin x={150} y={156} vbH={172} tex={`$x_1=${r1},\\; x_2=${r2},\\; x_3=${r3}$`} color="#1B2741" bg fontSize="0.76rem" />
          </div>
        </div>
      );
    }

    // Default: dual_parabola_eye
    const cHalf = Number(params.halfSpan || 3);
    const topY = Number(params.topY || 2);
    const botY = Number(params.bottomY || -1);
    const yZero = 92;
    const scaleY = 48 / Math.max(Math.abs(topY), Math.abs(botY), 1);
    const xL = 52;
    const xR = 248;
    const eyePath = `M ${xL},${yZero} Q 150,${yZero - 2 * topY * scaleY} ${xR},${yZero} Q 150,${yZero - 2 * botY * scaleY} ${xL},${yZero} Z`;
    return (
      <div style={boxStyle} aria-label="Logo hai parabol đối xứng" data-diagram-kind="shaded_region">
        {titleEl}
        <div style={stageWrapStyle(172)}>
          <svg viewBox="0 0 300 172" width="100%" height="100%" role="img">
            <line x1="22" y1={yZero} x2="278" y2={yZero} stroke="#334155" strokeWidth="1.5" />
            <line x1="150" y1="18" x2="150" y2="156" stroke="#334155" strokeWidth="1.5" />
            <path d={eyePath} fill="rgba(18,111,115,0.26)" stroke="#126F73" strokeWidth="2.2" />
            <circle cx={xL} cy={yZero} r="3" fill="#B23A48" />
            <circle cx={xR} cy={yZero} r="3" fill="#B23A48" />
          </svg>
          <TexPin x={xL} y={yZero + 16} vbH={172} tex={`$-${cHalf}$`} color="#1B2741" fontSize="0.78rem" />
          <TexPin x={xR} y={yZero + 16} vbH={172} tex={`$${cHalf}$`} color="#1B2741" fontSize="0.78rem" />
          <TexPin x={150} y={24} vbH={172} tex={`$(0;\\,${topY})$`} color="#126F73" bg fontSize="0.76rem" />
          <TexPin x={150} y={154} vbH={172} tex={`$(0;\\,${botY})$`} color="#9A5B00" bg fontSize="0.76rem" />
        </div>
      </div>
    );
  }

  if (kind === 'solid_cross_section') {
    const shape = String(params.shape || 'paraboloid_cup');
    const unit = String(params.unit || '');
    const uSuffix = unit ? ` ${unit}` : '';
    if (shape === 'equilateral_cross_section') {
      const rVal = Number(params.radius || 1);
      return (
        <div style={boxStyle} aria-label="Vật thể đáy tròn thiết diện tam giác đều" data-diagram-kind="solid_cross_section">
          {titleEl}
          <div style={stageWrapStyle(172)}>
            <svg viewBox="0 0 300 172" width="100%" height="100%" role="img">
              <ellipse cx="150" cy="116" rx="92" ry="30" fill="rgba(18,111,115,0.12)" stroke="#126F73" strokeWidth="1.8" />
              <line x1="58" y1="116" x2="242" y2="116" stroke="#334155" strokeWidth="1.3" strokeDasharray="3 3" />
              <polygon points="108,136 192,96 150,28" fill="rgba(212,137,28,0.25)" stroke="#B45309" strokeWidth="2.1" />
              <line x1="150" y1="28" x2="150" y2="116" stroke="#B45309" strokeWidth="1.2" strokeDasharray="3 3" />
              <circle cx="150" cy="116" r="3" fill="#1B2741" />
            </svg>
            <TexPin x={150} y={158} vbH={172} tex={`$R = ${rVal}${uSuffix}$ · thiết diện tam giác đều`} color="#1B2741" bg fontSize="0.78rem" />
          </div>
        </div>
      );
    }
    const diam = Number(params.diameter || 8);
    const height = Number(params.height || 10);
    const fillFrac = Math.min(0.9, Math.max(0.1, Number(params.fillFraction || 0.25)));
    const hFrac = Math.sqrt(fillFrac);
    const yTop = 36;
    const yBot = 148;
    const rx = 56;
    const yWater = yBot - (yBot - yTop) * hFrac;
    const rWater = rx * hFrac;
    return (
      <div style={boxStyle} aria-label="Ly thủy tinh parabol tròn xoay có mực nước" data-diagram-kind="solid_cross_section">
        {titleEl}
        <div style={stageWrapStyle(176)}>
          <svg viewBox="0 0 300 176" width="100%" height="100%" role="img">
            <path d={`M ${150 - rx},${yTop} Q 150,${yBot + (yBot - yTop) * 0.98} ${150 + rx},${yTop}`} fill="#F8FAFC" stroke="#1B2741" strokeWidth="2.1" />
            <path d={`M ${150 - rWater},${yWater} Q 150,${yBot + (yBot - yWater) * 0.98} ${150 + rWater},${yWater} Z`} fill="rgba(18,111,115,0.28)" stroke="#126F73" strokeWidth="1.6" />
            <ellipse cx="150" cy={yTop} rx={rx} ry="11" fill="none" stroke="#1B2741" strokeWidth="1.7" />
            <ellipse cx="150" cy={yWater} rx={rWater} ry="6" fill="rgba(18,111,115,0.18)" stroke="#126F73" strokeWidth="1.4" />
            <line x1="224" y1={yTop} x2="224" y2={yBot} stroke="#64748B" strokeWidth="1.3" />
            <line x1="218" y1={yTop} x2="230" y2={yTop} stroke="#64748B" strokeWidth="1.3" />
            <line x1="218" y1={yBot} x2="230" y2={yBot} stroke="#64748B" strokeWidth="1.3" />
          </svg>
          <TexPin x={150} y={20} vbH={176} tex={`$D = ${diam}${uSuffix}$`} color="#1B2741" bg fontSize="0.78rem" />
          <TexPin x={262} y={92} vbH={176} tex={`$H = ${height}${uSuffix}$`} color="#1B2741" fontSize="0.78rem" />
          <TexPin x={64} y={yWater} vbH={176} tex={`$h_1$`} color="#126F73" bg fontSize="0.78rem" />
        </div>
      </div>
    );
  }

  if (kind === 'chem_reaction_card') {
    const reactantsTex = String(params.reactantsTex || '');
    const productsTex = String(params.productsTex || '');
    const conditionVi = String(params.conditionVi || '');
    const reversible = Boolean(params.reversible);
    if (!reactantsTex && !productsTex) return null;
    return (
      <div style={boxStyle} aria-label="Sơ đồ phương trình hóa học" data-diagram-kind="chem_reaction_card">
        {titleEl}
        <div
          style={{
            display: 'flex',
            flexWrap: 'wrap',
            alignItems: 'center',
            justifyContent: 'center',
            gap: 10,
            padding: '10px 8px',
            background: '#FFFFFF',
            borderRadius: 10,
            border: '1px solid #E2E8F0',
            fontSize: '1.02rem',
          }}
        >
          <span style={{ fontWeight: 700, color: '#126F73' }}>
            <MathText text={reactantsTex} />
          </span>
          <span style={{ display: 'inline-flex', flexDirection: 'column', alignItems: 'center', lineHeight: 1.05 }}>
            {conditionVi && (
              <span style={{ fontSize: '0.75rem', color: '#9A5B00', fontWeight: 600 }}>{conditionVi}</span>
            )}
            <span style={{ fontSize: '1.25rem', color: '#1B2741', fontWeight: 700 }}>
              {reversible ? '⇌' : '→'}
            </span>
          </span>
          <span style={{ fontWeight: 700, color: '#1D4ED8' }}>
            <MathText text={productsTex} />
          </span>
        </div>
      </div>
    );
  }

  return null;
};
