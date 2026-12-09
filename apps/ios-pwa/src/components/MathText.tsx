import React, { useMemo } from 'react';
import { renderLatexSegmentHtml, splitIntoMathSegments } from '../lib/mathChemFormatter';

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
  const segments = useMemo(() => splitIntoMathSegments(text || ''), [text]);
  const Tag = as;

  return (
    <Tag className={className} style={style}>
      {segments.map((seg, idx) => {
        if (seg.kind === 'text') {
          if (!seg.content.includes('\n')) {
            return <React.Fragment key={idx}>{seg.content}</React.Fragment>;
          }
          const lines = seg.content.split('\n');
          return (
            <React.Fragment key={idx}>
              {lines.map((ln, lIdx) => (
                <React.Fragment key={`${idx}_${lIdx}`}>
                  {lIdx > 0 && <br />}
                  {ln}
                </React.Fragment>
              ))}
            </React.Fragment>
          );
        }
        const html = renderLatexSegmentHtml(seg.content, Boolean(seg.displayMode));
        return (
          <span
            key={idx}
            className={seg.displayMode ? 'mc-math-block' : 'mc-math-inline'}
            dangerouslySetInnerHTML={{ __html: html }}
          />
        );
      })}
    </Tag>
  );
};
