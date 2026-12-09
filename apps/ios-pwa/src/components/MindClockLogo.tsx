import React from 'react';

interface MindClockLogoProps {
  size?: number;
  animated?: boolean;
  showBackground?: boolean;
  className?: string;
}

export const MindClockLogo: React.FC<MindClockLogoProps> = ({
  size = 44,
  animated = false,
  showBackground = true,
  className = '',
}) => {
  return (
    <svg
      xmlns="http://www.w3.org/2000/svg"
      viewBox="0 0 512 512"
      width={size}
      height={size}
      role="img"
      aria-label="Biểu tượng MindClock"
      className={`mc-brand-mark ${animated ? 'mc-brand-mark-animated' : ''} ${className}`.trim()}
      style={{ flexShrink: 0, display: 'block' }}
    >
      {showBackground && <rect width="512" height="512" rx="112" fill="#101A30" />}
      <path
        d="M354 111 C322 92 286 82 249 82 C150 82 76 158 76 256 C76 352 154 430 251 430 C283 430 310 424 334 411"
        fill="none"
        stroke="#1FA6A0"
        strokeWidth="31"
        strokeLinecap="round"
      />
      <path
        d="M411 185 C435 234 436 289 413 337"
        fill="none"
        stroke="#1FA6A0"
        strokeWidth="31"
        strokeLinecap="round"
      />
      <circle className="mc-brand-sunrise" cx="385" cy="143" r="18" fill="#F4B95F" />
      <g className="mc-brand-hands">
        <path
          d="M171 257 L250 257 L226 322"
          fill="none"
          stroke="#F7F7F2"
          strokeWidth="24"
          strokeLinecap="round"
          strokeLinejoin="round"
        />
        <circle cx="250" cy="257" r="16" fill="#F7F7F2" />
      </g>
      <path
        d="M329 412 C346 365 372 351 415 335 C408 375 377 410 329 412 Z"
        fill="#F7F7F2"
      />
    </svg>
  );
};
