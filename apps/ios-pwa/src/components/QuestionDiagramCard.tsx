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

const PHYSICS_ONLY_DIAGRAM_KINDS = new Set([
  'pv_diagram',
  'heating_curve',
  'magnetic_loop',
  'wave_circuit',
]);

const CHEM_ONLY_DIAGRAM_KINDS = new Set(['electrochem_cell', 'chem_reaction_card']);

const MATH_ONLY_DIAGRAM_KINDS = new Set([
  'cylinder_cone',
  'space_pyramid',
  'space_oxyz',
  'function_graph',
  'variation_table',
  'integral_area',
  'solid_cross_section',
]);

function isDiagramAllowedForSubject(kind: string, subjectCode?: string): boolean {
  const subj = (subjectCode || '').trim().toUpperCase();
  if (!subj) return true;
  if (PHYSICS_ONLY_DIAGRAM_KINDS.has(kind)) return subj === 'VAT_LY';
  if (CHEM_ONLY_DIAGRAM_KINDS.has(kind)) return subj === 'HOA_HOC';
  if (MATH_ONLY_DIAGRAM_KINDS.has(kind)) return subj === 'TOAN';
  if (kind === 'three_phase_circuit') return subj === 'CONG_NGHE_CN' || subj === 'VAT_LY';
  if (kind === 'ph_scale_bar') return subj === 'CONG_NGHE_NN' || subj === 'HOA_HOC' || subj === 'SINH_HOC';
  return true;
}

function extractVerifiedSpecFromPromptOnly(
  promptRaw: string,
  subjectCode?: string
): QuestionDiagramSpec | null {
  const raw = (promptRaw || '').trim();
  if (!raw) return null;
  const low = raw.toLowerCase();
  const subj = (subjectCode || '').trim().toUpperCase();
  const allowSubject = (...allowed: string[]) => !subj || allowed.includes(subj);

  // 0. Mạch điện 3 pha (CONG_NGHE_CN) & Thang pH (CONG_NGHE_NN) (T187)
  if (
    allowSubject('CONG_NGHE_CN', 'VAT_LY') &&
    (low.includes('3 pha') || low.includes('ba pha')) &&
    (low.includes('sao') || low.includes('tam giác'))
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
    (low.includes('đất') || low.includes('chua') || low.includes('ao nuôi') || low.includes('vôi'))
  ) {
    const phVal = Number(phM[1].replace(',', '.'));
    if (Number.isFinite(phVal) && phVal >= 0 && phVal <= 14) {
      return {
        kind: 'ph_scale_bar',
        titleVi: `Thang pH môi trường (mốc $${phVal}$)`,
        params: {
          phValue: phVal,
          zoneLabelVi: phVal < 5.5 ? 'Chua' : phVal <= 7.5 ? 'Trung tính' : 'Kiềm',
          markerTex: `$\\text{pH} = ${phVal}$`,
        },
      };
    }
  }

  // 0b. Vật lí 12 — pv_diagram, heating_curve, magnetic_loop & Hóa học 12 — electrochem_cell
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
    if (pMatches.length > 0 || vMatches.length > 0 || tCMatches.length > 0 || tKMatches.length > 0) {
      const p1 = pMatches[0] ? Number(pMatches[0][1].replace(',', '.')) : 1;
      const p2 = pMatches[1] ? Number(pMatches[1][1].replace(',', '.')) : null;
      const v1 = vMatches[0] ? Number(vMatches[0][1].replace(',', '.')) : 4;
      const v2 = vMatches[1] ? Number(vMatches[1][1].replace(',', '.')) : null;
      const t1K = tCMatches[0]
        ? Number(tCMatches[0][1].replace(',', '.')) + 273
        : tKMatches[0]
          ? Number(tKMatches[0][1].replace(',', '.'))
          : 300;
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
          t1K: Math.round(t1K),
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
    if (tMs.length >= 2 || (tMs.length >= 1 && (low.includes('nhiệt dung riêng') || low.includes('nhiệt hóa hơi') || low.includes('nhiệt nóng chảy')))) {
      const tStart = tMs[0] ?? 20;
      const hasBoil = low.includes('hóa hơi') || low.includes('sôi') || (tMs[1] !== undefined && tMs[1] >= 100);
      const tEnd = tMs[1] ?? (hasBoil ? 100 : Math.min(100, tStart + 50));
      let mKg = 1;
      if (mMs[0]) {
        const mv = Number(mMs[0][1].replace(',', '.'));
        mKg = mMs[0][2].toLowerCase().startsWith('g') ? mv / 1000 : mv;
      }
      return {
        kind: 'heating_curve',
        titleVi: 'Đường cong nhiệt độ theo nhiệt lượng (T–Q)',
        params: {
          tStart,
          tEnd,
          mKg: Number(mKg.toFixed(3)),
          hasBoiling: hasBoil,
          phaseLabel: hasBoil ? 'Hóa hơi (Lm)' : low.includes('nóng chảy') ? 'Nóng chảy (λm)' : '',
        },
      };
    }
  }

  if (allowSubject('VAT_LY') && low.includes('từ thông') && low.includes('khung')) {
    const bM = raw.match(/\bB\s*=\s*(\d+(?:[.,]\d+)?)\s*T\b/i);
    const sM = raw.match(/\bS\s*=\s*(\d+(?:[.,]\d+)?)\s*(m²|m2|cm²|cm2)/i);
    const aM = raw.match(/(\d+(?:[.,]\d+)?)\s*°/);
    if (bM || sM || aM) {
      const bVal = bM ? Number(bM[1].replace(',', '.')) : 0.5;
      const sVal = sM ? Number(sM[1].replace(',', '.')) : 0.04;
      const givenDeg = aM ? Number(aM[1].replace(',', '.')) : 60;
      const refPlane = low.includes('mặt phẳng');
      const alphaDeg = refPlane ? 90 - givenDeg : givenDeg;
      return {
        kind: 'magnetic_loop',
        titleVi: `Khung dây trong từ trường đều B = ${String(bVal).replace('.', ',')} T`,
        params: {
          bVal,
          sVal,
          sUnit: sM ? sM[2] : 'm²',
          givenDeg,
          alphaDeg: Math.max(0, Math.min(90, alphaDeg)),
          angleRef: refPlane ? 'plane' : 'normal',
        },
      };
    }
  }

  if (allowSubject('HOA_HOC') && (low.includes('pin điện') || low.includes('suất điện động') || low.includes('điện cực chuẩn'))) {
    const pairs = [...raw.matchAll(/E°?\s*\(\s*([A-Z][a-z]?)[^)]*\)\s*=\s*([+\-−]?\d+(?:[.,]\d+)?)\s*V/g)];
    if (pairs.length >= 2) {
      const m1 = pairs[0][1];
      const v1 = Number(pairs[0][2].replace('−', '-').replace(',', '.'));
      const m2 = pairs[1][1];
      const v2 = Number(pairs[1][2].replace('−', '-').replace(',', '.'));
      const [anodeMetal, anodePot, cathodeMetal, cathodePot] = v1 <= v2 ? [m1, v1, m2, v2] : [m2, v2, m1, v1];
      const hideEmf = low.includes('bằng:') || low.includes('bao nhiêu v') || low.includes('tính suất điện động') || low.includes('e°_pin');
      return {
        kind: 'electrochem_cell',
        titleVi: `Pin điện hóa ${anodeMetal}–${cathodeMetal}`,
        params: {
          anodeMetal,
          anodePot,
          cathodeMetal,
          cathodePot,
          hideEmf,
          hidePolarity: low.includes('cực dương') || low.includes('cực âm'),
        },
      };
    }
  }

  // 1. Khối trụ / khối nón
  const hasCyl = allowSubject('TOAN') && (low.includes('hình trụ') || low.includes('khối trụ'));
  const hasCone = allowSubject('TOAN') && (low.includes('hình nón') || low.includes('khối nón'));
  if (hasCyl || hasCone) {
    const rM = raw.match(/bán\s+kính(?:\s+đáy)?\s*(?:là\s*)?([rR](?:\s*=\s*\d+(?:[.,]\d+)?\s*(?:m|cm)?)?)/i);
    const hM = raw.match(/chiều\s+cao(?:\s+phần\s+hình\s+trụ)?\s*(?:là\s*)?([hH](?:\s*=\s*\d+(?:[.,]\d+)?\s*(?:m|cm)?)?)/i);
    const cM = raw.match(/(\d+\s*π\s*(?:m²|cm²|mét\s*vuông)|[HhSsVv]\s*=\s*\d+(?:[.,]\d+)?\s*π?\s*(?:m²|m³|m)?)/i);
    const rLbl = rM ? rM[1].trim() : 'r';
    const hLbl = hM ? hM[1].trim() : 'h';
    const coneLbl = low.includes('cao bằng r') ? 'r' : 'h_1';
    const cLbl = cM ? cM[1].replace(/mét\s*vuông/i, 'm²').trim() : '';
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

  // 2. Hình chóp / Tứ diện có đỉnh và chân đường cao chuẩn
  if (allowSubject('TOAN') && (low.includes('hình chóp') || low.includes('khối chóp') || low.includes('tứ diện'))) {
    const pyrM = raw.match(/\b([A-Z])\.([A-Z]{3,4})\b/);
    const apex = pyrM ? pyrM[1] : 'S';
    const baseStr = pyrM ? pyrM[2] : low.includes('abcd') ? 'ABCD' : 'ABC';
    const isRegularOrSO =
      low.includes('chóp đều') ||
      low.includes('chóp tứ giác đều') ||
      new RegExp(`\\b${apex}O\\s*(?:⊥|vuông\\s+góc)`, 'i').test(raw);
    const isSH = new RegExp(`\\b${apex}H\\s*(?:⊥|vuông\\s+góc)`, 'i').test(raw);
    const perpTarget = isRegularOrSO ? 'O' : isSH ? 'H' : 'A';
    const altM = raw.match(/\b(S[AHO]\s*=\s*[0-9a-zA-Z√.,]+)/);
    const altLbl = altM ? altM[1] : `${apex}${perpTarget}`;
    return {
      kind: 'space_pyramid',
      titleVi: `Hình không gian $${apex}.${baseStr}$`,
      params: {
        apex,
        baseVertices: baseStr.split(''),
        perpTarget,
        altitudeLabel: altLbl,
        altitudeTex: toInlineTex(altLbl),
      },
    };
  }

  // 3. Hệ trục Oxyz CHỈ KHI câu chữ có "Oxyz" và tọa độ / mặt cầu thật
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
      const sph = raw.match(/\(\s*x\s*([+-]\s*\d+)\s*\)²\s*\+\s*\(\s*y\s*([+-]\s*\d+)\s*\)²\s*\+\s*\(\s*z\s*([+-]\s*\d+)\s*\)²\s*=\s*(\d+)/);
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

  // 4. Đồ thị hàm phân thức y = (ax + b)/(x + d) hoặc Parabol
  if (low.includes('đồ thị') || low.includes('tiệm cận') || low.includes('parabol')) {
    const compact = raw.replace(/\s+/g, '');
    const ratM = compact.match(
      /y=(?:\\frac\{([-+]?\d*)x([+-]\d+)\}\{([-+]?\d*)x([+-]\d+)\}|\(?([-+]?\d*)x([+-]\d+)\)?\/\(([-+]?\d*)x([+-]\d+)\))/
    );
    if (ratM) {
      const aRaw = ratM[1] !== undefined ? ratM[1] : ratM[5];
      const bRaw = ratM[2] !== undefined ? ratM[2] : ratM[6];
      const cRaw = ratM[3] !== undefined ? ratM[3] : ratM[7];
      const dRaw = ratM[4] !== undefined ? ratM[4] : ratM[8];
      const a = aRaw === '-' ? -1 : aRaw === '' || aRaw === '+' ? 1 : Number(aRaw);
      const b = Number(bRaw);
      const c = cRaw === '-' ? -1 : cRaw === '' || cRaw === '+' ? 1 : Number(cRaw);
      const d = Number(dRaw);
      if (Math.abs(c) > 1e-6 && Math.abs(a * d - b * c) > 1e-6) {
        const xAsym = Number((-d / c).toFixed(2));
        const yAsym = Number((a / c).toFixed(2));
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
  }

  if (
    allowSubject('VAT_LY') &&
    (low.includes('mạch rlc') ||
      low.includes('rlc nối tiếp') ||
      (low.includes('điện áp xoay chiều') && (low.includes('cuộn cảm') || low.includes('tụ điện'))))
  ) {
    return {
      kind: 'wave_circuit',
      titleVi: 'Sơ đồ đoạn mạch điện xoay chiều $R - L - C$ nối tiếp',
      params: {
        rTex: '$R$',
        lTex: '$L$',
        cTex: '$C$',
        uTex: '$u_{AB} = U_0\\cos(\\omega t + \\varphi)$',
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
    if (!isDiagramAllowedForSubject(spec.kind, question.subjectCode)) {
      return null;
    }
    const params = spec.params && typeof spec.params === 'object' ? spec.params : null;
    if (params && Object.keys(params).length > 0) {
      return spec;
    }
  }
  const inferred = extractVerifiedSpecFromPromptOnly(question.prompt || '', question.subjectCode);
  if (inferred && !isDiagramAllowedForSubject(inferred.kind, question.subjectCode)) {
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
      <MathText text={toInlineTex(tex)} />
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
      <div style={boxStyle} aria-label="Mô hình khối tròn xoay chuẩn LaTeX" data-diagram-kind="cylinder_cone">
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
      <div style={boxStyle} aria-label="Hệ trục Oxyz chuẩn LaTeX theo đề" data-diagram-kind="space_oxyz">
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
    const perpTarget = String(params.perpTarget || 'A');
    const altTex = String(params.altitudeTex || params.altitudeLabel || '');
    const baseEdgesRaw = Array.isArray(params.baseEdgesTex)
      ? params.baseEdgesTex.map(String)
      : Array.isArray(params.baseEdges)
        ? params.baseEdges.map(String)
        : [];
    const isQuad = baseVerts.length >= 4;
    const centeredApex = perpTarget === 'O' || perpTarget === 'H';

    return (
      <div style={boxStyle} aria-label="Hình không gian khối chóp chuẩn LaTeX" data-diagram-kind="space_pyramid">
        {titleEl}
        <div style={stageWrapStyle(170)}>
          <svg viewBox="0 0 300 170" width="100%" height="100%" role="img">
            {!isQuad && !centeredApex && (
              <>
                {/* SA ⊥ (ABC): đỉnh S thẳng đứng ngay trên A(86, 118) */}
                <line x1="86" y1="24" x2="86" y2="118" stroke="#1A6B54" strokeWidth="1.9" />
                <line x1="86" y1="24" x2="154" y2="148" stroke="#1A6B54" strokeWidth="1.8" />
                <line x1="86" y1="24" x2="232" y2="118" stroke="#1A6B54" strokeWidth="1.8" />
                <line x1="86" y1="118" x2="154" y2="148" stroke="#1F2421" strokeWidth="1.8" />
                <line x1="154" y1="148" x2="232" y2="118" stroke="#1F2421" strokeWidth="1.8" />
                <line x1="86" y1="118" x2="232" y2="118" stroke="#7A8681" strokeDasharray="4 3" strokeWidth="1.3" />
                <polyline points="86,108 96,108 96,118" fill="none" stroke="#C84B31" strokeWidth="1.3" />
              </>
            )}
            {!isQuad && centeredApex && (
              <>
                {/* Chóp đều S.ABC: SO ⊥ (ABC) tại trọng tâm O(152, 126) */}
                <line x1="152" y1="22" x2="76" y2="122" stroke="#1A6B54" strokeWidth="1.8" />
                <line x1="152" y1="22" x2="154" y2="150" stroke="#1A6B54" strokeWidth="1.8" />
                <line x1="152" y1="22" x2="230" y2="122" stroke="#1A6B54" strokeWidth="1.8" />
                <line x1="76" y1="122" x2="154" y2="150" stroke="#1F2421" strokeWidth="1.8" />
                <line x1="154" y1="150" x2="230" y2="122" stroke="#1F2421" strokeWidth="1.8" />
                <line x1="76" y1="122" x2="230" y2="122" stroke="#7A8681" strokeDasharray="4 3" strokeWidth="1.3" />
                <line x1="152" y1="22" x2="152" y2="128" stroke="#C84B31" strokeDasharray="3 3" strokeWidth="1.5" />
                <polyline points="152,119 160,119 160,128" fill="none" stroke="#C84B31" strokeWidth="1.2" />
              </>
            )}
            {isQuad && !centeredApex && (
              <>
                {/* S.ABCD có SA ⊥ (ABCD): S(92, 22) thẳng đứng trên A(92, 110) */}
                <line x1="92" y1="22" x2="92" y2="110" stroke="#1A6B54" strokeWidth="1.7" strokeDasharray="4 3" />
                <line x1="92" y1="22" x2="56" y2="144" stroke="#1A6B54" strokeWidth="1.8" />
                <line x1="92" y1="22" x2="190" y2="144" stroke="#1A6B54" strokeWidth="1.8" />
                <line x1="92" y1="22" x2="226" y2="110" stroke="#1A6B54" strokeWidth="1.8" />
                <line x1="92" y1="110" x2="56" y2="144" stroke="#7A8681" strokeDasharray="4 3" strokeWidth="1.3" />
                <line x1="92" y1="110" x2="226" y2="110" stroke="#7A8681" strokeDasharray="4 3" strokeWidth="1.3" />
                <line x1="56" y1="144" x2="190" y2="144" stroke="#1F2421" strokeWidth="1.8" />
                <line x1="190" y1="144" x2="226" y2="110" stroke="#1F2421" strokeWidth="1.8" />
                <polyline points="92,101 101,101 101,110" fill="none" stroke="#C84B31" strokeWidth="1.3" />
              </>
            )}
            {isQuad && centeredApex && (
              <>
                {/* Chóp tứ giác đều S.ABCD: SO ⊥ (ABCD) tại giao hai đường chéo O(141, 127) */}
                <line x1="92" y1="110" x2="190" y2="144" stroke="#9AA5A0" strokeDasharray="3 3" strokeWidth="1.1" />
                <line x1="56" y1="144" x2="226" y2="110" stroke="#9AA5A0" strokeDasharray="3 3" strokeWidth="1.1" />
                <line x1="141" y1="20" x2="141" y2="127" stroke="#C84B31" strokeDasharray="3 3" strokeWidth="1.5" />
                <line x1="141" y1="20" x2="92" y2="110" stroke="#1A6B54" strokeDasharray="4 3" strokeWidth="1.4" />
                <line x1="141" y1="20" x2="56" y2="144" stroke="#1A6B54" strokeWidth="1.8" />
                <line x1="141" y1="20" x2="190" y2="144" stroke="#1A6B54" strokeWidth="1.8" />
                <line x1="141" y1="20" x2="226" y2="110" stroke="#1A6B54" strokeWidth="1.8" />
                <line x1="92" y1="110" x2="56" y2="144" stroke="#7A8681" strokeDasharray="4 3" strokeWidth="1.3" />
                <line x1="92" y1="110" x2="226" y2="110" stroke="#7A8681" strokeDasharray="4 3" strokeWidth="1.3" />
                <line x1="56" y1="144" x2="190" y2="144" stroke="#1F2421" strokeWidth="1.8" />
                <line x1="190" y1="144" x2="226" y2="110" stroke="#1F2421" strokeWidth="1.8" />
                <polyline points="141,118 149,118 149,127" fill="none" stroke="#C84B31" strokeWidth="1.2" />
              </>
            )}
          </svg>

          <TexPin
            x={!isQuad ? (centeredApex ? 152 : 86) : centeredApex ? 141 : 92}
            y={12}
            tex={`$${apex}$`}
            color="#1A6B54"
          />
          {!isQuad ? (
            <>
              <TexPin x={centeredApex ? 64 : 74} y={120} tex={`$${baseVerts[0] || 'A'}$`} />
              <TexPin x={154} y={158} tex={`$${baseVerts[1] || 'B'}$`} />
              <TexPin x={241} y={120} tex={`$${baseVerts[2] || 'C'}$`} />
              {centeredApex && <TexPin x={144} y={133} tex={`$${perpTarget}$`} color="#C84B31" />}
            </>
          ) : (
            <>
              <TexPin x={82} y={106} tex={`$${baseVerts[0]}$`} />
              <TexPin x={44} y={148} tex={`$${baseVerts[1]}$`} />
              <TexPin x={198} y={152} tex={`$${baseVerts[2]}$`} />
              <TexPin x={238} y={110} tex={`$${baseVerts[3]}$`} />
              {centeredApex && <TexPin x={135} y={134} tex={`$${perpTarget}$`} color="#C84B31" />}
            </>
          )}
          {altTex && (
            <TexPin x={10} y={70} tex={altTex} color="#C84B31" align="left" bg />
          )}
          {baseEdgesRaw.length > 0 && (
            <TexPin
              x={290}
              y={18}
              tex={baseEdgesRaw.map((e) => toInlineTex(e)).join(' \\cdot ')}
              color="#3D4F49"
              align="right"
              bg
            />
          )}
        </div>
      </div>
    );
  }

  if (kind === 'function_graph') {
    const graphType = String(params.graphType || 'rational');
    const ox = 148;
    const oy = 92;
    const unitPx = 18;

    let pathBranch1 = '';
    let pathBranch2 = '';
    const xAsym = Number(params.xAsym ?? 1);
    const yAsym = Number(params.yAsym ?? 2);

    if (graphType === 'rational') {
      const a = Number(params.a ?? 2);
      const b = Number(params.b ?? 1);
      const c = Number(params.c ?? 1);
      const d = Number(params.d ?? -1);
      const evalY = (x: number) => (a * x + b) / (c * x + d);
      const buildBranch = (xStart: number, xEnd: number) => {
        const pts: string[] = [];
        const steps = 42;
        for (let i = 0; i <= steps; i += 1) {
          const x = xStart + ((xEnd - xStart) * i) / steps;
          const y = evalY(x);
          const sx = ox + (x - xAsym) * unitPx + xAsym * 10;
          const sy = oy - (y - yAsym) * unitPx - yAsym * 8;
          if (sx >= 18 && sx <= 282 && sy >= 14 && sy <= 158) {
            pts.push(`${pts.length === 0 ? 'M' : 'L'} ${sx.toFixed(1)} ${sy.toFixed(1)}`);
          }
        }
        return pts.join(' ');
      };
      pathBranch1 = buildBranch(xAsym - 6.5, xAsym - 0.22);
      pathBranch2 = buildBranch(xAsym + 0.22, xAsym + 6.5);
    } else {
      const coeffs = Array.isArray(params.coeffs) ? params.coeffs.map(Number) : [0, 1, -4, 3];
      const [c3, c2, c1, c0] = coeffs;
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

    const asymScreenX = ox + xAsym * 10;
    const asymScreenY = oy - yAsym * 8;

    return (
      <div style={boxStyle} aria-label="Đồ thị hàm số chuẩn LaTeX theo phương trình đề" data-diagram-kind="function_graph">
        {titleEl}
        <div style={stageWrapStyle(170)}>
          <svg viewBox="0 0 300 170" width="100%" height="100%" role="img">
            <line x1="18" y1={oy} x2="282" y2={oy} stroke="#1F2421" strokeWidth="1.4" />
            <line x1={ox} y1="158" x2={ox} y2="14" stroke="#1F2421" strokeWidth="1.4" />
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
          <TexPin x={ox - 9} y={oy + 10} tex="$O$" />
          <TexPin x={288} y={oy} tex="$x$" />
          <TexPin x={ox + 10} y={14} tex="$y$" />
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
          {graphType !== 'rational' && Boolean(params.vertexTex) && (
            <TexPin x={ox + 8} y={oy + 12} tex={String(params.vertexTex)} color="#C84B31" align="left" bg />
          )}
        </div>
      </div>
    );
  }

  if (kind === 'variation_table') {
    const x1 = String(params.x1Tex ?? params.x1 ?? 'x_1');
    const x2 = String(params.x2Tex ?? params.x2 ?? 'x_2');
    const y1 = String(params.y1Tex ?? params.y1 ?? 'y_{\\mathrm{CĐ}}');
    const y2 = String(params.y2Tex ?? params.y2 ?? 'y_{\\mathrm{CT}}');
    return (
      <div style={boxStyle} aria-label="Bảng biến thiên chuẩn LaTeX" data-diagram-kind="variation_table">
        {titleEl}
        <div style={stageWrapStyle(136)}>
          <svg viewBox="0 0 300 136" width="100%" height="100%" role="img">
            <rect x="10" y="8" width="280" height="118" rx="6" fill="#FFFFFF" stroke="#B9B0A2" strokeWidth="1.3" />
            <line x1="48" y1="8" x2="48" y2="126" stroke="#B9B0A2" strokeWidth="1.2" />
            <line x1="10" y1="36" x2="290" y2="36" stroke="#B9B0A2" strokeWidth="1.2" />
            <line x1="10" y1="64" x2="290" y2="64" stroke="#B9B0A2" strokeWidth="1.2" />
            <line x1="78" y1="110" x2="116" y2="80" stroke="#1A6B54" strokeWidth="1.6" />
            <line x1="144" y1="80" x2="188" y2="110" stroke="#C84B31" strokeWidth="1.6" />
            <line x1="220" y1="110" x2="258" y2="80" stroke="#1A6B54" strokeWidth="1.6" />
          </svg>
          <TexPin x={29} y={22} vbH={136} tex="$x$" />
          <TexPin x={29} y={50} vbH={136} tex="$y'$" />
          <TexPin x={29} y={95} vbH={136} tex="$y$" />
          <TexPin x={66} y={22} vbH={136} tex="$-\infty$" />
          <TexPin x={130} y={22} vbH={136} tex={x1} />
          <TexPin x={204} y={22} vbH={136} tex={x2} />
          <TexPin x={270} y={22} vbH={136} tex="$+\infty$" />
          <TexPin x={96} y={50} vbH={136} tex="$+$" color="#1A6B54" />
          <TexPin x={130} y={50} vbH={136} tex="$0$" />
          <TexPin x={167} y={50} vbH={136} tex="$-$" color="#C84B31" />
          <TexPin x={204} y={50} vbH={136} tex="$0$" />
          <TexPin x={240} y={50} vbH={136} tex="$+$" color="#1A6B54" />
          <TexPin x={64} y={114} vbH={136} tex="$-\infty$" fontSize="0.72rem" />
          <TexPin x={130} y={76} vbH={136} tex={y1} color="#1A6B54" />
          <TexPin x={204} y={114} vbH={136} tex={y2} color="#C84B31" />
          <TexPin x={272} y={76} vbH={136} tex="$+\infty$" fontSize="0.72rem" />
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
    return (
      <div style={boxStyle} aria-label="Đồ thị dao động điều hòa chuẩn LaTeX" data-diagram-kind="harmonic_wave">
        {titleEl}
        <div style={stageWrapStyle(138)}>
          <svg viewBox="0 0 300 138" width="100%" height="100%" role="img">
            <line x1="48" y1="70" x2="280" y2="70" stroke="#1F2421" strokeWidth="1.4" />
            <line x1="56" y1="14" x2="56" y2="124" stroke="#1F2421" strokeWidth="1.4" />
            <line x1="56" y1="28" x2="268" y2="28" stroke="#B9B0A2" strokeDasharray="3 3" strokeWidth="1" />
            <line x1="56" y1="112" x2="268" y2="112" stroke="#B9B0A2" strokeDasharray="3 3" strokeWidth="1" />
            <path
              d="M 56 28 Q 84 28, 100 70 T 144 112 T 188 70 T 232 28 T 268 70"
              fill="none"
              stroke="#1A6B54"
              strokeWidth="2.3"
            />
          </svg>
          <TexPin x={50} y={28} vbH={138} tex={posA} color="#1A6B54" align="right" />
          <TexPin x={48} y={79} vbH={138} tex="$O$" align="right" />
          <TexPin x={50} y={112} vbH={138} tex={negA} color="#C84B31" align="right" />
          <TexPin x={286} y={70} vbH={138} tex="$t$" />
          {formulaTex && (
            <TexPin x={276} y={16} vbH={138} tex={formulaTex} color="#3D4F49" align="right" bg />
          )}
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
      <div style={boxStyle} aria-label="Biểu đồ số liệu thực chuẩn LaTeX" data-diagram-kind="bar_chart">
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
    const p1 = Number(params.p1 ?? 1);
    const p2Raw = params.p2 !== null && params.p2 !== undefined ? Number(params.p2) : null;
    const v1 = Number(params.v1 ?? 4);
    const v2Raw = params.v2 !== null && params.v2 !== undefined ? Number(params.v2) : null;
    const askP2 = Boolean(params.askP2);
    const askV2 = Boolean(params.askV2);
    const fmt = (n: number) => String(Number(n.toFixed(2))).replace('.', ',');
    const p1Lbl = fmt(p1);
    const p2Lbl = proc === 'isobaric' ? p1Lbl : askP2 || p2Raw === null ? 'p₂ = ?' : fmt(p2Raw);
    const v1Lbl = fmt(v1);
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
      if (v2Raw !== null && v2Raw < v1) { x1 = 226; y1 = 108; x2 = 112; y2 = 50; }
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
    const t1K = Number(params.t1K || 0);
    const t2K = params.t2K ? Number(params.t2K) : null;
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
    const tStart = Number(params.tStart ?? 20);
    const tEnd = Number(params.tEnd ?? 100);
    const hasBoil = Boolean(params.hasBoiling ?? true);
    const mKg = Number(params.mKg ?? 1);
    const phaseLbl = String(params.phaseLabel || 'Hóa hơi (Lm)');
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
                <text x={(x1 + x2) / 2} y={yH - 10} fontSize="10" fill="#C8553D" textAnchor="middle" fontWeight="700">{`Q₂ · ${phaseLbl}`}</text>
                <text x={x1 + 5} y="122" fontSize="9.5" fill="#1F2421">{`m = ${fmt(mKg)} kg`}</text>
              </>
            )}
            <circle cx={x0} cy={yL} r="4" fill="#126F73" />
            <circle cx={x1} cy={yH} r="4" fill="#C8553D" />
            <text x="61" y="28" fontSize="10.5" fill="#1F2421" fontWeight="700">T (°C)</text>
            <text x="278" y="144" fontSize="10.5" fill="#1F2421" textAnchor="end" fontWeight="700">Q (t)</text>
            <text x="48" y={yL + 4} fontSize="10" fill="#1F2421" textAnchor="end">{`${fmt(tStart)}°C`}</text>
            <text x="48" y={yH + 4} fontSize="10" fill="#C8553D" textAnchor="end" fontWeight="700">{`${fmt(hasBoil ? 100 : tEnd)}°C`}</text>
            <text x={(x0 + x1) / 2 - 4} y={(yL + yH) / 2 - 10} fontSize="10" fill="#126F73" textAnchor="middle" fontWeight="700">Q₁ = mcΔT</text>
          </svg>
        </div>
      </div>
    );
  }

  if (kind === 'magnetic_loop') {
    const bVal = Number(params.bVal ?? 0.5);
    const sVal = Number(params.sVal ?? 0.04);
    const sUnit = String(params.sUnit || 'm²');
    const alphaDeg = Number(params.alphaDeg ?? 60);
    const givenDeg = Number(params.givenDeg ?? 30);
    const refPlane = String(params.angleRef || 'plane') === 'plane';
    const cx = 116;
    const cy = 84;
    const planeRad = ((90 - alphaDeg) * Math.PI) / 180;
    const dx = Math.cos(planeRad) * 42;
    const dy = -Math.sin(planeRad) * 42;
    const px = 12;
    const py = 10;
    const normRad = (-alphaDeg * Math.PI) / 180;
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
            <path d={`M ${cx + 22} ${cy} A 22 22 0 0 0 ${cx + Math.cos(normRad) * 22} ${cy + Math.sin(normRad) * 22}`} fill="none" stroke="#C8553D" strokeWidth="1.5" />
            <rect x={cx + 24} y={cy - 19} width="46" height="14" rx="3" fill="rgba(250,246,238,0.92)" />
            <text x={cx + 27} y={cy - 9} fontSize="10" fill="#C8553D" fontWeight="700">{`α=${fmt(alphaDeg)}°`}</text>
            <text x="208" y={cy - 8} fontSize="11" fill="#1D72B8" fontWeight="700">B⃗</text>
            <text x={nx + 5} y={ny - 2} fontSize="11" fill="#C8553D" fontWeight="700">n⃗</text>
            <text x="220" y="42" fontSize="10.5" fill="#1D72B8" fontWeight="700">{`B = ${fmt(bVal)} T`}</text>
            <text x="220" y="60" fontSize="10.5" fill="#1F2421">{`S = ${fmt(sVal)} ${sUnit}`}</text>
            {refPlane && (
              <>
                <text x="220" y="78" fontSize="10" fill="#1F2421">{`β(mp) = ${fmt(givenDeg)}°`}</text>
                <text x="220" y="95" fontSize="10" fill="#C8553D" fontWeight="700">{`α = 90°−β = ${fmt(alphaDeg)}°`}</text>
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
