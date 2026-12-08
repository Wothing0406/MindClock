import React, { useMemo } from 'react';
import { ChallengeQuestion } from '../types';
import { MathText } from './MathText';

export type WebDiagramKind =
  | 'oxyz_axes'
  | 'space_pyramid'
  | 'variation_table'
  | 'harmonic_wave'
  | 'function_curve'
  | '';

export function detectWebDiagramKind(question: ChallengeQuestion): WebDiagramKind {
  const subj = (question.subjectCode || '').toUpperCase();
  const blob = `${question.topicTitleVi || ''} ${question.prompt || ''}`.toLowerCase();
  if (subj === 'TOAN') {
    if (
      blob.includes('oxyz') ||
      blob.includes('tọa độ trong không gian') ||
      blob.includes('mặt phẳng') ||
      blob.includes('véc-tơ') ||
      blob.includes('vectơ')
    ) {
      return 'oxyz_axes';
    }
    if (
      blob.includes('hình chóp') ||
      blob.includes('tứ diện') ||
      blob.includes('lăng trụ')
    ) {
      return 'space_pyramid';
    }
    if (blob.includes('bảng biến thiên') || blob.includes('cực trị')) {
      return 'variation_table';
    }
    if (
      blob.includes('đồ thị') ||
      blob.includes('tiệm cận') ||
      blob.includes('tiếp tuyến')
    ) {
      return 'function_curve';
    }
  }
  if (subj === 'VAT_LY') {
    if (
      blob.includes('dao động') ||
      blob.includes('con lắc') ||
      blob.includes('sóng')
    ) {
      return 'harmonic_wave';
    }
  }
  return '';
}

function extractMathBadges(stem: string): string[] {
  const out: string[] = [];
  const ptRegex =
    /\b([A-Z])\s*\(\s*(-?\d+(?:[.,]\d+)?(?:\s*;\s*-?\d+(?:[.,]\d+)?){1,2})\s*\)/g;
  for (const m of stem.matchAll(ptRegex)) {
    const coords = m[2]
      .split(';')
      .map((c) => c.trim().replace(',', '{,}'))
      .join(';\\,');
    const expr = `$${m[1]}(${coords})$`;
    if (!out.includes(expr)) out.push(expr);
    if (out.length >= 3) return out;
  }
  const vecRegex =
    /\b(?:véc-tơ|vectơ)(?:\s+(?:chỉ phương|pháp tuyến))?\s+([a-zA-Z])\s*=\s*\(([^()]+)\)/gi;
  for (const m of stem.matchAll(vecRegex)) {
    const coords = m[2]
      .split(';')
      .map((c) => c.trim().replace(',', '{,}'))
      .join(';\\,');
    const expr = `$\\vec{${m[1]}} = (${coords})$`;
    if (!out.includes(expr)) out.push(expr);
    if (out.length >= 3) return out;
  }
  return out;
}

export const QuestionDiagramCard: React.FC<{ question: ChallengeQuestion }> = ({
  question,
}) => {
  const kind = useMemo(() => detectWebDiagramKind(question), [question]);
  const badges = useMemo(() => extractMathBadges(question.prompt || ''), [question.prompt]);

  if (!kind) return null;

  return (
    <figure
      className="sub-box-soft"
      style={{ margin: '0 0 12px 0', padding: '10px 12px' }}
      aria-label="Hình minh họa câu hỏi"
    >
      <svg
        viewBox="0 0 320 120"
        width="100%"
        height="116"
        style={{ display: 'block', overflow: 'visible' }}
      >
        {kind === 'oxyz_axes' && (
          <>
            <line x1="115" y1="74" x2="115" y2="12" stroke="#1e293b" strokeWidth="1.8" />
            <polygon points="115,8 111,15 119,15" fill="#1e293b" />
            <line x1="115" y1="74" x2="262" y2="74" stroke="#1e293b" strokeWidth="1.8" />
            <polygon points="266,74 259,70 259,78" fill="#1e293b" />
            <line x1="115" y1="74" x2="38" y2="112" stroke="#1e293b" strokeWidth="1.8" />
            <polygon points="34,114 42,113 39,107" fill="#1e293b" />
            <line
              x1="186"
              y1="34"
              x2="186"
              y2="92"
              stroke="#94a3b8"
              strokeWidth="1.3"
              strokeDasharray="4 3"
            />
            <line
              x1="115"
              y1="74"
              x2="186"
              y2="92"
              stroke="#94a3b8"
              strokeWidth="1.3"
              strokeDasharray="4 3"
            />
            <line x1="115" y1="74" x2="186" y2="34" stroke="#0f766e" strokeWidth="2.2" />
            <circle cx="186" cy="34" r="4.2" fill="#dc2626" />
            <text x="122" y="16" fontSize="13" fontStyle="italic" fill="#0f172a">
              z
            </text>
            <text x="268" y="78" fontSize="13" fontStyle="italic" fill="#0f172a">
              y
            </text>
            <text x="24" y="114" fontSize="13" fontStyle="italic" fill="#0f172a">
              x
            </text>
            <text x="101" y="73" fontSize="12" fontStyle="italic" fill="#0f172a">
              O
            </text>
            <text x="193" y="34" fontSize="12" fontWeight="600" fill="#0f766e">
              M(x; y; z)
            </text>
          </>
        )}

        {kind === 'space_pyramid' && (
          <>
            <line
              x1="68"
              y1="90"
              x2="252"
              y2="82"
              stroke="#94a3b8"
              strokeWidth="1.4"
              strokeDasharray="5 4"
            />
            <line
              x1="148"
              y1="14"
              x2="148"
              y2="90"
              stroke="#d97706"
              strokeWidth="1.5"
              strokeDasharray="4 3"
            />
            <polyline
              points="148,83 155,83 155,90"
              fill="none"
              stroke="#d97706"
              strokeWidth="1.2"
            />
            <line x1="68" y1="90" x2="174" y2="108" stroke="#1e293b" strokeWidth="1.8" />
            <line x1="174" y1="108" x2="252" y2="82" stroke="#1e293b" strokeWidth="1.8" />
            <line x1="148" y1="14" x2="68" y2="90" stroke="#0f766e" strokeWidth="2" />
            <line x1="148" y1="14" x2="174" y2="108" stroke="#0f766e" strokeWidth="2" />
            <line x1="148" y1="14" x2="252" y2="82" stroke="#0f766e" strokeWidth="2" />
            <text x="154" y="16" fontSize="13" fontWeight="700" fill="#0f766e">
              S
            </text>
            <text x="53" y="94" fontSize="12" fill="#0f172a">
              A
            </text>
            <text x="178" y="114" fontSize="12" fill="#0f172a">
              B
            </text>
            <text x="257" y="85" fontSize="12" fill="#0f172a">
              C
            </text>
            <text x="153" y="88" fontSize="11" fill="#b45309">
              H
            </text>
          </>
        )}

        {kind === 'harmonic_wave' && (
          <>
            <line x1="28" y1="62" x2="296" y2="62" stroke="#1e293b" strokeWidth="1.5" />
            <line x1="42" y1="12" x2="42" y2="110" stroke="#1e293b" strokeWidth="1.5" />
            <path
              d="M 42 62 Q 74 10, 106 62 T 170 62 T 234 62 T 288 62"
              fill="none"
              stroke="#0f766e"
              strokeWidth="2.4"
            />
            <text x="12" y="24" fontSize="11" fontWeight="600" fill="#0f766e">
              +A
            </text>
            <text x="14" y="106" fontSize="11" fontWeight="600" fill="#0f766e">
              -A
            </text>
            <text x="300" y="66" fontSize="12" fontStyle="italic" fill="#0f172a">
              t
            </text>
          </>
        )}

        {(kind === 'variation_table' || kind === 'function_curve') && (
          <>
            <line x1="28" y1="68" x2="292" y2="68" stroke="#1e293b" strokeWidth="1.5" />
            <line x1="145" y1="12" x2="145" y2="112" stroke="#1e293b" strokeWidth="1.5" />
            <path
              d="M 65 104 C 102 18, 136 18, 155 68 C 174 112, 206 112, 242 20"
              fill="none"
              stroke="#0f766e"
              strokeWidth="2.4"
            />
            <text x="151" y="20" fontSize="12" fontStyle="italic" fill="#0f172a">
              y
            </text>
            <text x="295" y="72" fontSize="12" fontStyle="italic" fill="#0f172a">
              x
            </text>
          </>
        )}
      </svg>

      {badges.length > 0 && (
        <div
          style={{
            display: 'flex',
            flexWrap: 'wrap',
            gap: 6,
            marginTop: 6,
            paddingTop: 6,
            borderTop: '1px solid rgba(15, 118, 110, 0.16)',
          }}
        >
          {badges.map((b, idx) => (
            <span
              key={idx}
              style={{
                fontSize: '0.82rem',
                padding: '2px 8px',
                borderRadius: 6,
                background: 'rgba(255,255,255,0.85)',
                border: '1px solid rgba(15, 118, 110, 0.22)',
              }}
            >
              <MathText text={b} />
            </span>
          ))}
        </div>
      )}
    </figure>
  );
};
