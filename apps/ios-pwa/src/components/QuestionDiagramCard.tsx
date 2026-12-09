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
  label: string;
}

interface BarDatum {
  label: string;
  value: number;
}

function extractVerifiedSpecFromPromptOnly(promptRaw: string): QuestionDiagramSpec | null {
  const raw = (promptRaw || '').trim();
  if (!raw) return null;
  const low = raw.toLowerCase();

  // 1. Khối trụ / khối nón (kiểm tra trước để bài bồn chứa không bao giờ bị nhầm sang Oxyz!)
  const hasCyl = low.includes('hình trụ') || low.includes('khối trụ');
  const hasCone = low.includes('hình nón') || low.includes('khối nón');
  if (hasCyl || hasCone) {
    const rM = raw.match(/bán\s+kính(?:\s+đáy)?\s*(?:là\s*)?([rR](?:\s*=\s*\d+(?:[.,]\d+)?\s*(?:m|cm)?)?)/i);
    const hM = raw.match(/chiều\s+cao(?:\s+phần\s+hình\s+trụ)?\s*(?:là\s*)?([hH](?:\s*=\s*\d+(?:[.,]\d+)?\s*(?:m|cm)?)?)/i);
    const cM = raw.match(/(\d+\s*π\s*(?:m²|cm²|mét\s*vuông)|[HhSsVv]\s*=\s*\d+(?:[.,]\d+)?\s*π?\s*(?:m²|m³|m)?)/i);
    const cLbl = cM ? cM[1].replace(/mét\s*vuông/i, 'm²').trim() : '';
    return {
      kind: 'cylinder_cone',
      titleVi: hasCyl && hasCone ? 'Mô hình bồn chứa trụ – nón ghép' : hasCyl ? 'Mô hình hình trụ tròn xoay' : 'Mô hình hình nón tròn xoay',
      params: {
        hasCylinder: hasCyl,
        hasCone,
        radiusLabel: rM ? rM[1].trim() : 'r',
        cylinderHeightLabel: hM ? hM[1].trim() : 'h',
        coneHeightLabel: low.includes('cao bằng r') ? 'r' : 'h₁',
        constraintLabel: cLbl,
      },
    };
  }

  // 2. Hình chóp / Tứ diện có đỉnh cụ thể
  if (low.includes('hình chóp') || low.includes('khối chóp') || low.includes('tứ diện')) {
    const pyrM = raw.match(/\b([A-Z])\.([A-Z]{3,4})\b/);
    const apex = pyrM ? pyrM[1] : 'S';
    const baseStr = pyrM ? pyrM[2] : low.includes('abcd') ? 'ABCD' : 'ABC';
    const altM = raw.match(/\b(S[AHO]\s*=\s*[0-9a-zA-Z√.,]+)/);
    return {
      kind: 'space_pyramid',
      titleVi: `Hình không gian ${apex}.${baseStr}`,
      params: {
        apex,
        baseVertices: baseStr.split(''),
        altitudeLabel: altM ? altM[1] : `${apex}A`,
      },
    };
  }

  // 3. Hệ trục Oxyz CHỈ KHI câu chữ có "Oxyz" và trích được tọa độ 3D thật
  if (low.includes('oxyz')) {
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
      });
      if (pts.length >= 3) break;
    }
    if (pts.length > 0) {
      return {
        kind: 'space_oxyz',
        titleVi: `Hệ trục Oxyz · ${pts.map((p) => p.label).slice(0, 2).join(', ')}`,
        params: { points: pts },
      };
    }
  }

  return null;
}

function resolveVerifiedSpec(
  question: ChallengeQuestion,
  explicitSpec?: QuestionDiagramSpec | null
): QuestionDiagramSpec | null {
  const spec = explicitSpec ?? question.diagramSpec ?? null;
  if (spec && typeof spec === 'object' && spec.kind) {
    const params = spec.params && typeof spec.params === 'object' ? spec.params : null;
    if (params && Object.keys(params).length > 0) {
      return spec;
    }
  }
  // Nếu không có params chuẩn (hoặc câu thử thách báo thức chỉ gửi prompt), chỉ trích từ chính câu chữ prompt (TUYỆT ĐỐI KHÔNG đọc topicTitleVi!)
  return extractVerifiedSpecFromPromptOnly(question.prompt || '');
}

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

  const titleEl = titleVi ? (
    <div
      style={{
        fontSize: '0.8rem',
        fontWeight: 700,
        color: '#4E5D58',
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
    const rLbl = String(params.radiusLabel || 'r');
    const hCylLbl = String(params.cylinderHeightLabel || 'h');
    const hConeLbl = String(params.coneHeightLabel || 'h₁');
    const constraintLbl = String(params.constraintLabel || '');

    return (
      <div style={boxStyle} aria-label="Mô hình khối tròn xoay của đề bài" data-diagram-kind="cylinder_cone">
        {titleEl}
        <svg viewBox="0 0 300 175" width="100%" height="162" role="img">
          {hasCylinder && hasCone && (
            <>
              {/* Phần nón phía trên */}
              <polygon
                points="135,20 85,72 185,72"
                fill="rgba(26,107,84,0.08)"
                stroke="#1A6B54"
                strokeWidth="1.8"
              />
              <line x1="135" y1="20" x2="135" y2="72" stroke="#D9822B" strokeWidth="1.3" strokeDasharray="3 3" />
              <text x="140" y="50" fontSize="11" fontWeight="700" fill="#B56314">
                {hConeLbl}
              </text>
              {/* Elip giao tuyến trụ - nón */}
              <ellipse
                cx="135"
                cy="72"
                rx="50"
                ry="12"
                fill="rgba(26,107,84,0.06)"
                stroke="#1A6B54"
                strokeWidth="1.4"
                strokeDasharray="4 3"
              />
              {/* Thân hình trụ */}
              <line x1="85" y1="72" x2="85" y2="142" stroke="#1A6B54" strokeWidth="1.8" />
              <line x1="185" y1="72" x2="185" y2="142" stroke="#1A6B54" strokeWidth="1.8" />
              <ellipse
                cx="135"
                cy="142"
                rx="50"
                ry="12"
                fill="rgba(26,107,84,0.10)"
                stroke="#1A6B54"
                strokeWidth="1.8"
              />
              {/* Bán kính đáy r */}
              <line x1="135" y1="142" x2="185" y2="142" stroke="#C84B31" strokeWidth="1.6" />
              <circle cx="135" cy="142" r="2.6" fill="#C84B31" />
              <text x="154" y="137" fontSize="11.5" fontWeight="700" fill="#C84B31">
                {rLbl}
              </text>
              {/* Kích thước chiều cao trụ h */}
              <line x1="204" y1="72" x2="204" y2="142" stroke="#1F2421" strokeWidth="1.3" />
              <line x1="199" y1="72" x2="209" y2="72" stroke="#1F2421" strokeWidth="1.3" />
              <line x1="199" y1="142" x2="209" y2="142" stroke="#1F2421" strokeWidth="1.3" />
              <text x="213" y="111" fontSize="11.5" fontWeight="700" fill="#1F2421">
                {hCylLbl}
              </text>
            </>
          )}

          {hasCylinder && !hasCone && (
            <>
              <ellipse
                cx="135"
                cy="42"
                rx="54"
                ry="13"
                fill="rgba(217,130,43,0.08)"
                stroke="#1A6B54"
                strokeWidth="1.7"
              />
              <line x1="81" y1="42" x2="81" y2="138" stroke="#1A6B54" strokeWidth="1.8" />
              <line x1="189" y1="42" x2="189" y2="138" stroke="#1A6B54" strokeWidth="1.8" />
              <ellipse
                cx="135"
                cy="138"
                rx="54"
                ry="13"
                fill="rgba(26,107,84,0.12)"
                stroke="#1A6B54"
                strokeWidth="1.8"
              />
              <line x1="135" y1="42" x2="135" y2="138" stroke="#9AA5A0" strokeWidth="1.2" strokeDasharray="3 3" />
              <line x1="135" y1="138" x2="189" y2="138" stroke="#C84B31" strokeWidth="1.7" />
              <circle cx="135" cy="138" r="2.6" fill="#C84B31" />
              <text x="156" y="133" fontSize="11.5" fontWeight="700" fill="#C84B31">
                {rLbl}
              </text>
              <line x1="208" y1="42" x2="208" y2="138" stroke="#1F2421" strokeWidth="1.3" />
              <line x1="203" y1="42" x2="213" y2="42" stroke="#1F2421" strokeWidth="1.3" />
              <line x1="203" y1="138" x2="213" y2="138" stroke="#1F2421" strokeWidth="1.3" />
              <text x="217" y="94" fontSize="11.5" fontWeight="700" fill="#1F2421">
                {hCylLbl}
              </text>
            </>
          )}

          {!hasCylinder && hasCone && (
            <>
              <polygon
                points="135,26 81,136 189,136"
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
              <line x1="135" y1="26" x2="135" y2="136" stroke="#D9822B" strokeWidth="1.4" strokeDasharray="3 3" />
              <line x1="135" y1="136" x2="189" y2="136" stroke="#C84B31" strokeWidth="1.7" />
              <text x="140" y="88" fontSize="11.5" fontWeight="700" fill="#B56314">
                {hCylLbl}
              </text>
              <text x="157" y="131" fontSize="11.5" fontWeight="700" fill="#C84B31">
                {rLbl}
              </text>
            </>
          )}

          {constraintLbl && (
            <text x="14" y="22" fontSize="11" fontWeight="700" fill="#1A6B54">
              {constraintLbl}
            </text>
          )}
        </svg>
      </div>
    );
  }

  if (kind === 'space_oxyz') {
    const rawPts = Array.isArray(params.points) ? (params.points as OxyzPoint[]) : [];
    if (rawPts.length === 0) return null;

    const maxAbs = Math.max(
      2,
      ...rawPts.flatMap((p) => [Math.abs(Number(p.x) || 0), Math.abs(Number(p.y) || 0), Math.abs(Number(p.z) || 0)])
    );
    const scale = 42 / maxAbs;
    const ox = 115;
    const oy = 112;
    const project = (x: number, y: number, z: number) => ({
      sx: ox - x * scale * 0.72 + y * scale * 1.05,
      sy: oy + x * scale * 0.38 - z * scale * 1.02,
      px: ox - x * scale * 0.72 + y * scale * 1.05,
      py: oy + x * scale * 0.38,
    });

    return (
      <div style={boxStyle} aria-label="Hệ trục tọa độ Oxyz theo điểm của đề" data-diagram-kind="space_oxyz">
        {titleEl}
        <svg viewBox="0 0 300 165" width="100%" height="154" role="img">
          <defs>
            <marker id="mc-arr" markerWidth="6" markerHeight="6" refX="5" refY="3" orient="auto">
              <path d="M0,0 L6,3 L0,6 Z" fill="#1F2421" />
            </marker>
          </defs>
          <line x1={ox} y1={oy} x2={ox} y2={16} stroke="#1F2421" strokeWidth="1.6" markerEnd="url(#mc-arr)" />
          <line x1={ox} y1={oy} x2={250} y2={oy} stroke="#1F2421" strokeWidth="1.6" markerEnd="url(#mc-arr)" />
          <line x1={ox} y1={oy} x2={42} y2={150} stroke="#1F2421" strokeWidth="1.6" markerEnd="url(#mc-arr)" />
          <text x={ox - 13} y={oy - 4} fontSize="11" fontWeight="700" fill="#1F2421">O</text>
          <text x={ox + 6} y={20} fontSize="11.5" fontWeight="700" fontStyle="italic" fill="#1F2421">z</text>
          <text x={255} y={oy + 4} fontSize="11.5" fontWeight="700" fontStyle="italic" fill="#1F2421">y</text>
          <text x={30} y={154} fontSize="11.5" fontWeight="700" fontStyle="italic" fill="#1F2421">x</text>

          {rawPts.slice(0, 3).map((pt, idx) => {
            const c = project(Number(pt.x) || 0, Number(pt.y) || 0, Number(pt.z) || 0);
            const sx = Math.max(24, Math.min(240, c.sx));
            const sy = Math.max(20, Math.min(148, c.sy));
            const px = Math.max(24, Math.min(240, c.px));
            const py = Math.max(24, Math.min(152, c.py));
            const color = idx === 0 ? '#C84B31' : idx === 1 ? '#1A6B54' : '#B56314';
            return (
              <g key={`${pt.name}_${idx}`}>
                <line x1={ox} y1={oy} x2={px} y2={py} stroke="#9AA5A0" strokeDasharray="3 3" strokeWidth="1.1" />
                <line x1={px} y1={py} x2={sx} y2={sy} stroke="#9AA5A0" strokeDasharray="3 3" strokeWidth="1.1" />
                <circle cx={sx} cy={sy} r="3.8" fill={color} />
                <text
                  x={Math.min(205, sx + 6)}
                  y={Math.max(16, sy - 5 + idx * 4)}
                  fontSize="10.8"
                  fontWeight="700"
                  fill={color}
                >
                  {pt.label || pt.name}
                </text>
              </g>
            );
          })}
        </svg>
      </div>
    );
  }

  if (kind === 'space_pyramid') {
    const apex = String(params.apex || 'S');
    const baseVerts = Array.isArray(params.baseVertices)
      ? params.baseVertices.map(String)
      : ['A', 'B', 'C'];
    const altLbl = String(params.altitudeLabel || '');
    const baseEdges = Array.isArray(params.baseEdges) ? params.baseEdges.map(String) : [];
    const isQuad = baseVerts.length >= 4;

    return (
      <div style={boxStyle} aria-label="Hình không gian khối chóp của đề bài" data-diagram-kind="space_pyramid">
        {titleEl}
        <svg viewBox="0 0 300 165" width="100%" height="154" role="img">
          {!isQuad ? (
            <>
              <line x1="90" y1="24" x2="90" y2="116" stroke="#1A6B54" strokeWidth="1.8" />
              <line x1="90" y1="24" x2="152" y2="146" stroke="#1A6B54" strokeWidth="1.8" />
              <line x1="90" y1="24" x2="232" y2="116" stroke="#1A6B54" strokeWidth="1.8" />
              <line x1="90" y1="116" x2="152" y2="146" stroke="#1F2421" strokeWidth="1.7" />
              <line x1="152" y1="146" x2="232" y2="116" stroke="#1F2421" strokeWidth="1.7" />
              <line x1="90" y1="116" x2="232" y2="116" stroke="#7A8681" strokeDasharray="4 3" strokeWidth="1.3" />
              <polyline points="90,106 100,106 100,116" fill="none" stroke="#C84B31" strokeWidth="1.2" />
              <text x="84" y="18" fontSize="12" fontWeight="700" fill="#1A6B54">{apex}</text>
              <text x="74" y="120" fontSize="11.5" fontWeight="700" fill="#1F2421">{baseVerts[0] || 'A'}</text>
              <text x="148" y="158" fontSize="11.5" fontWeight="700" fill="#1F2421">{baseVerts[1] || 'B'}</text>
              <text x="238" y="120" fontSize="11.5" fontWeight="700" fill="#1F2421">{baseVerts[2] || 'C'}</text>
            </>
          ) : (
            <>
              {/* S.ABCD có SA ⊥ đáy (SA, AB, AD khuất nét đứt hoặc SA biên trái rõ) */}
              <line x1="96" y1="22" x2="96" y2="108" stroke="#1A6B54" strokeWidth="1.6" strokeDasharray="4 3" />
              <line x1="96" y1="22" x2="58" y2="142" stroke="#1A6B54" strokeWidth="1.8" />
              <line x1="96" y1="22" x2="188" y2="142" stroke="#1A6B54" strokeWidth="1.8" />
              <line x1="96" y1="22" x2="226" y2="108" stroke="#1A6B54" strokeWidth="1.8" />
              <line x1="96" y1="108" x2="58" y2="142" stroke="#7A8681" strokeDasharray="4 3" strokeWidth="1.3" />
              <line x1="96" y1="108" x2="226" y2="108" stroke="#7A8681" strokeDasharray="4 3" strokeWidth="1.3" />
              <line x1="58" y1="142" x2="188" y2="142" stroke="#1F2421" strokeWidth="1.8" />
              <line x1="188" y1="142" x2="226" y2="108" stroke="#1F2421" strokeWidth="1.8" />
              <text x="91" y="16" fontSize="12" fontWeight="700" fill="#1A6B54">{apex}</text>
              <text x="82" y="106" fontSize="11" fontWeight="700" fill="#1F2421">{baseVerts[0]}</text>
              <text x="44" y="148" fontSize="11" fontWeight="700" fill="#1F2421">{baseVerts[1]}</text>
              <text x="192" y="152" fontSize="11" fontWeight="700" fill="#1F2421">{baseVerts[2]}</text>
              <text x="232" y="111" fontSize="11" fontWeight="700" fill="#1F2421">{baseVerts[3]}</text>
            </>
          )}
          {altLbl && (
            <text x="16" y="72" fontSize="10.8" fontWeight="700" fill="#C84B31">{altLbl}</text>
          )}
          {baseEdges.length > 0 && (
            <text x="172" y="24" fontSize="10.5" fontWeight="700" fill="#4E5D58">
              {baseEdges.join(' · ')}
            </text>
          )}
        </svg>
      </div>
    );
  }

  if (kind === 'variation_table') {
    const x1 = String(params.x1 ?? 'x₁');
    const x2 = String(params.x2 ?? 'x₂');
    const y1 = String(params.y1 ?? 'y_CĐ');
    const y2 = String(params.y2 ?? 'y_CT');
    return (
      <div style={boxStyle} aria-label="Bảng biến thiên của hàm số" data-diagram-kind="variation_table">
        {titleEl}
        <svg viewBox="0 0 300 130" width="100%" height="122" role="img">
          <rect x="10" y="8" width="280" height="112" rx="6" fill="#FFFFFF" stroke="#B9B0A2" strokeWidth="1.3" />
          <line x1="48" y1="8" x2="48" y2="120" stroke="#B9B0A2" strokeWidth="1.2" />
          <line x1="10" y1="36" x2="290" y2="36" stroke="#B9B0A2" strokeWidth="1.2" />
          <line x1="10" y1="64" x2="290" y2="64" stroke="#B9B0A2" strokeWidth="1.2" />
          <text x="25" y="27" fontSize="12" fontWeight="700" fontStyle="italic">x</text>
          <text x="22" y="54" fontSize="12" fontWeight="700" fontStyle="italic">y&apos;</text>
          <text x="25" y="96" fontSize="12" fontWeight="700" fontStyle="italic">y</text>

          <text x="58" y="27" fontSize="11">-∞</text>
          <text x="124" y="27" fontSize="11.5" fontWeight="700">{x1}</text>
          <text x="200" y="27" fontSize="11.5" fontWeight="700">{x2}</text>
          <text x="262" y="27" fontSize="11">+∞</text>

          <text x="90" y="54" fontSize="12" fontWeight="700" fill="#1A6B54">+</text>
          <text x="126" y="54" fontSize="11.5" fontWeight="700">0</text>
          <text x="164" y="54" fontSize="12" fontWeight="700" fill="#C84B31">-</text>
          <text x="202" y="54" fontSize="11.5" fontWeight="700">0</text>
          <text x="238" y="54" fontSize="12" fontWeight="700" fill="#1A6B54">+</text>

          <text x="56" y="112" fontSize="10.5">-∞</text>
          <line x1="76" y1="106" x2="116" y2="78" stroke="#1A6B54" strokeWidth="1.6" />
          <text x="120" y="79" fontSize="11" fontWeight="700" fill="#1A6B54">{y1}</text>
          <line x1="142" y1="79" x2="190" y2="107" stroke="#C84B31" strokeWidth="1.6" />
          <text x="195" y="112" fontSize="11" fontWeight="700" fill="#C84B31">{y2}</text>
          <line x1="220" y1="106" x2="258" y2="78" stroke="#1A6B54" strokeWidth="1.6" />
          <text x="262" y="79" fontSize="10.5">+∞</text>
        </svg>
      </div>
    );
  }

  if (kind === 'harmonic_wave') {
    const posA = String(params.amplitudeLabel || '+A');
    const negA = String(params.negAmplitudeLabel || '-A');
    const omegaLbl = String(params.omegaLabel || '');
    return (
      <div style={boxStyle} aria-label="Đồ thị dao động điều hòa của đề bài" data-diagram-kind="harmonic_wave">
        {titleEl}
        <svg viewBox="0 0 300 132" width="100%" height="124" role="img">
          <line x1="36" y1="68" x2="280" y2="68" stroke="#1F2421" strokeWidth="1.4" />
          <line x1="48" y1="14" x2="48" y2="120" stroke="#1F2421" strokeWidth="1.4" />
          <line x1="48" y1="28" x2="268" y2="28" stroke="#B9B0A2" strokeDasharray="3 3" strokeWidth="1" />
          <line x1="48" y1="108" x2="268" y2="108" stroke="#B9B0A2" strokeDasharray="3 3" strokeWidth="1" />
          <path
            d="M 48 28 Q 76 28, 92 68 T 136 108 T 180 68 T 224 28 T 268 68"
            fill="none"
            stroke="#1A6B54"
            strokeWidth="2.3"
          />
          <text x="6" y="32" fontSize="10.5" fontWeight="700" fill="#1A6B54">{posA}</text>
          <text x="34" y="81" fontSize="10.5" fontWeight="700">O</text>
          <text x="6" y="112" fontSize="10.5" fontWeight="700" fill="#C84B31">{negA}</text>
          <text x="276" y="82" fontSize="11" fontStyle="italic" fontWeight="700">t</text>
          {omegaLbl && (
            <text x="172" y="20" fontSize="10.5" fontWeight="700" fill="#4E5D58">{omegaLbl}</text>
          )}
        </svg>
      </div>
    );
  }

  if (kind === 'bar_chart') {
    const bars = Array.isArray(params.bars) ? (params.bars as BarDatum[]) : [];
    if (bars.length === 0) return null;
    const maxVal = Math.max(1, ...bars.map((b) => Number(b.value) || 0));
    const slotW = Math.min(54, Math.floor(220 / bars.length));

    return (
      <div style={boxStyle} aria-label="Biểu đồ số liệu thực của đề bài" data-diagram-kind="bar_chart">
        {titleEl}
        <svg viewBox="0 0 300 142" width="100%" height="132" role="img">
          <line x1="36" y1="114" x2="276" y2="114" stroke="#1F2421" strokeWidth="1.5" />
          <line x1="36" y1="18" x2="36" y2="114" stroke="#1F2421" strokeWidth="1.5" />
          {bars.map((b, i) => {
            const val = Number(b.value) || 0;
            const barH = Math.max(8, Math.round((val / maxVal) * 78));
            const x = 48 + i * slotW;
            const y = 114 - barH;
            const w = Math.max(20, slotW - 14);
            return (
              <g key={`${b.label}_${i}`}>
                <rect
                  x={x}
                  y={y}
                  width={w}
                  height={barH}
                  rx="4"
                  fill={i % 2 === 0 ? '#1A6B54' : '#D9822B'}
                />
                <text
                  x={x + w / 2}
                  y={y - 4}
                  fontSize="10.5"
                  fontWeight="700"
                  textAnchor="middle"
                  fill="#1F2421"
                >
                  {val}
                </text>
                <text
                  x={x + w / 2}
                  y={128}
                  fontSize="9.8"
                  fontWeight="600"
                  textAnchor="middle"
                  fill="#4E5D58"
                >
                  {b.label}
                </text>
              </g>
            );
          })}
        </svg>
      </div>
    );
  }

  return null;
};
