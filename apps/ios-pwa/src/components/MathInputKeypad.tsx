import React from 'react';
import { soundEngine } from '../lib/soundEngine';

interface MathInputKeypadProps {
  value: string;
  onChange: (next: string) => void;
  showTrueFalseTokens?: boolean;
}

const MATH_TOKENS: Array<{ label: string; insert: string }> = [
  { label: '-', insert: '-' },
  { label: ',', insert: ',' },
  { label: '/', insert: '/' },
  { label: 'x²', insert: '^2' },
  { label: '√', insert: '√(' },
  { label: 'π', insert: 'π' },
  { label: 'Δ', insert: 'Δ' },
  { label: '→', insert: ' → ' },
  { label: '±', insert: '±' },
  { label: '≤', insert: '≤' },
  { label: '≥', insert: '≥' },
];

export const MathInputKeypad: React.FC<MathInputKeypadProps> = ({
  value,
  onChange,
  showTrueFalseTokens = false,
}) => {
  const append = (tok: string) => {
    soundEngine.playUiTap();
    onChange(`${value}${tok}`);
  };

  return (
    <div
      aria-label="Bàn phím ký hiệu Toán Lý Hóa"
      style={{
        display: 'flex',
        flexWrap: 'wrap',
        gap: 6,
        marginTop: 8,
        padding: '8px 10px',
        borderRadius: 12,
        background: 'var(--bg-warm-soft)',
        border: '1px solid var(--border-soft)',
      }}
    >
      {showTrueFalseTokens && (
        <>
          <button
            type="button"
            className="btn btn-secondary btn-compact"
            style={{ minHeight: 32, padding: '2px 10px' }}
            onClick={() => append('Đ')}
          >
            + Đúng
          </button>
          <button
            type="button"
            className="btn btn-secondary btn-compact"
            style={{ minHeight: 32, padding: '2px 10px' }}
            onClick={() => append('S')}
          >
            + Sai
          </button>
        </>
      )}
      {MATH_TOKENS.map((t) => (
        <button
          key={t.label}
          type="button"
          className="btn btn-secondary btn-compact"
          style={{ minHeight: 32, padding: '2px 10px', fontFamily: 'monospace', fontWeight: 800 }}
          onClick={() => append(t.insert)}
        >
          {t.label}
        </button>
      ))}
      <button
        type="button"
        className="btn btn-ghost btn-compact"
        style={{ minHeight: 32, padding: '2px 10px' }}
        onClick={() => {
          soundEngine.playUiTap();
          onChange(value.slice(0, -1));
        }}
      >
        Lùi 1 ký tự
      </button>
    </div>
  );
};
