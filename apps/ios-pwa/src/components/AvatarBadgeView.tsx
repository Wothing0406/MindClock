import React from 'react';
import { PRESET_AVATARS } from '../lib/catalog';

interface AvatarViewProps {
  avatarId?: string | null;
  customDataUrl?: string | null;
  size?: number;
  ringColorHex?: string;
}

export const AvatarBadgeView: React.FC<AvatarViewProps> = ({
  avatarId = 'avatar_sunrise',
  customDataUrl,
  size = 44,
  ringColorHex,
}) => {
  const meta = PRESET_AVATARS.find((a) => a.id === avatarId) || PRESET_AVATARS[0];
  const borderStyle = ringColorHex ? `2.5px solid ${ringColorHex}` : '1.5px solid var(--border-soft)';

  if (customDataUrl) {
    return (
      <img
        src={customDataUrl}
        alt={meta.labelVi}
        width={size}
        height={size}
        style={{
          width: size,
          height: size,
          borderRadius: Math.round(size * 0.3),
          objectFit: 'cover',
          border: borderStyle,
          flexShrink: 0,
        }}
      />
    );
  }

  return (
    <svg
      width={size}
      height={size}
      viewBox="0 0 64 64"
      role="img"
      aria-label={meta.labelVi}
      style={{
        width: size,
        height: size,
        borderRadius: Math.round(size * 0.3),
        border: borderStyle,
        flexShrink: 0,
        display: 'block',
      }}
    >
      <rect width="64" height="64" rx="18" fill={meta.bgHex} />
      {meta.id === 'avatar_cu_meo' ? (
        <g fill="none" stroke={meta.accentHex} strokeWidth="3" strokeLinecap="round">
          <path d="M18 22L24 16L32 22L40 16L46 22V42C46 47 40 50 32 50C24 50 18 47 18 42V22Z" />
          <circle cx="25" cy="31" r="4" fill={meta.accentHex} />
          <circle cx="39" cy="31" r="4" fill={meta.accentHex} />
          <path d="M30 37L32 41L34 37Z" fill="#F4B95F" stroke="#F4B95F" />
        </g>
      ) : meta.id === 'avatar_cao_giay' ? (
        <g fill="none" stroke={meta.accentHex} strokeWidth="3" strokeLinejoin="round">
          <path d="M16 18L26 28H38L48 18L44 42L32 50L20 42L16 18Z" />
          <circle cx="26" cy="35" r="2.2" fill={meta.accentHex} />
          <circle cx="38" cy="35" r="2.2" fill={meta.accentHex} />
        </g>
      ) : meta.id === 'avatar_ca_chep' ? (
        <g fill="none" stroke={meta.accentHex} strokeWidth="3" strokeLinecap="round">
          <path d="M14 32C20 22 36 22 44 32C36 42 20 42 14 32Z" />
          <path d="M44 32L52 24V40L44 32Z" />
          <circle cx="23" cy="30" r="2.2" fill={meta.accentHex} />
        </g>
      ) : meta.id === 'avatar_rua_xanh' ? (
        <g fill="none" stroke={meta.accentHex} strokeWidth="3" strokeLinecap="round">
          <path d="M18 38C18 27 25 22 33 22C41 22 47 27 47 38H18Z" />
          <circle cx="15" cy="34" r="3" fill={meta.accentHex} />
          <path d="M24 38V44M40 38V44" />
        </g>
      ) : meta.id === 'avatar_may_nho' ? (
        <g fill={meta.accentHex}>
          <path d="M22 43H43C47.4 43 51 39.6 51 35.4C51 31.5 48 28.3 44.1 27.9C42.5 22.8 37.7 19 32 19C25.4 19 20 24.1 19.6 30.6C16.4 31.5 14 34.4 14 37.9C14 40.8 17.5 43 22 43Z" />
        </g>
      ) : (
        <g>
          <circle cx="32" cy="34" r="11" fill={meta.accentHex} />
          <path
            d="M14 45H50"
            stroke="#F7F7F2"
            strokeWidth="3.5"
            strokeLinecap="round"
          />
          <path
            d="M32 15V19M19 21L22 24M45 21L42 24"
            stroke={meta.accentHex}
            strokeWidth="3"
            strokeLinecap="round"
          />
        </g>
      )}
    </svg>
  );
};

export const MamSangPetBadge: React.FC<{
  awakeCount: number;
  memberCount: number;
  size?: number;
}> = ({ awakeCount, memberCount, size = 44 }) => {
  const ratio = memberCount > 0 ? awakeCount / memberCount : 0;
  const stageColor = ratio >= 1 ? '#F4B95F' : ratio >= 0.5 ? '#1FA6A0' : '#126F73';
  return (
    <svg
      width={size}
      height={size}
      viewBox="0 0 64 64"
      role="img"
      aria-label="Mầm Sáng nhóm"
      style={{ flexShrink: 0, display: 'block' }}
    >
      <rect width="64" height="64" rx="18" fill="#101A30" />
      <path d="M20 48H44" stroke="#9A5B13" strokeWidth="4" strokeLinecap="round" />
      <path d="M32 46V26" stroke={stageColor} strokeWidth="4" strokeLinecap="round" />
      <path
        d="M32 34C24 34 20 27 22 21C28 21 32 26 32 34Z"
        fill={stageColor}
      />
      <path
        d="M32 30C40 30 44 23 42 17C36 17 32 22 32 30Z"
        fill="#28B5AE"
      />
      {ratio >= 1 && <circle cx="32" cy="14" r="4.5" fill="#F4B95F" />}
    </svg>
  );
};
