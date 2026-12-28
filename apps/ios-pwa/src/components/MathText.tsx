import React, { useMemo } from 'react';
import {
  renderLatexSegmentHtml,
  repairCorruptedLatex,
  splitExplanationSteps,
  splitIntoMathSegments,
} from '../lib/mathChemFormatter';

interface MathTextProps {
  text: string;
  className?: string;
  style?: React.CSSProperties;
  as?: 'span' | 'div' | 'p';
}

export const MathText: React.FC<MathTextProps> = ({
  text,
  className,
  style,
  as = 'span',
}) => {
  const raw = useMemo(() => repairCorruptedLatex(text || ''), [text]);
  const multiLine = raw.includes('\n');
  const lines = useMemo(
    () => (multiLine ? raw.split('\n').filter((l) => l.trim().length > 0) : [raw]),
    [raw, multiLine]
  );
  const Tag = as;

  const renderSingleLine = (lineText: string, keyPrefix: string) => {
    const segments = splitIntoMathSegments(lineText);
    return segments.map((seg, idx) => {
      if (seg.kind === 'text') {
        return <React.Fragment key={`${keyPrefix}_${idx}`}>{seg.content}</React.Fragment>;
      }
      const html = renderLatexSegmentHtml(seg.content, Boolean(seg.displayMode));
      return (
        <span
          key={`${keyPrefix}_${idx}`}
          className={seg.displayMode ? 'mc-math-block' : 'mc-math-inline'}
          dangerouslySetInnerHTML={{ __html: html }}
        />
      );
    });
  };

  if (!multiLine) {
    return (
      <Tag className={className} style={style}>
        {renderSingleLine(raw, 's')}
      </Tag>
    );
  }

  return (
    <Tag className={className} style={style}>
      {lines.map((ln, lIdx) => (
        <React.Fragment key={`ln_${lIdx}`}>
          {lIdx > 0 && <br />}
          <span
            style={{
              display: 'inline-block',
              marginTop: lIdx === 0 ? 0 : 4,
              lineHeight: 1.55,
            }}
          >
            {renderSingleLine(ln, `l${lIdx}`)}
          </span>
        </React.Fragment>
      ))}
    </Tag>
  );
};

interface StepExplanationListProps {
  steps?: string[];
  text?: string;
  maxLines?: number;
}

export const StepExplanationList: React.FC<StepExplanationListProps> = ({
  steps,
  text,
  maxLines = 6,
}) => {
  const lines = useMemo(() => {
    const parsed = splitExplanationSteps(steps && steps.length > 0 ? steps : text || '');
    return parsed.slice(0, maxLines);
  }, [steps, text, maxLines]);

  if (lines.length === 0) return null;

  return (
    <div
      data-testid="step-explanation-list"
      style={{ display: 'grid', gap: 6, marginTop: 4 }}
    >
      {lines.map((line, idx) => (
        <div
          key={`step_ln_${idx}`}
          data-testid="step-explanation-line"
          style={{
            padding: '5px 9px',
            borderRadius: 8,
            background: 'rgba(20, 54, 43, 0.045)',
            borderLeft: '3px solid var(--green-main)',
            fontSize: '0.89rem',
            lineHeight: 1.52,
          }}
        >
          <MathText text={line} />
        </div>
      ))}
    </div>
  );
};
