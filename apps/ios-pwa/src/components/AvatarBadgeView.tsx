import React, { useEffect, useState } from 'react';
import { PRESET_AVATARS, loadCafePreferences, normalizeAvatarId } from '../lib/catalog';

interface AvatarViewProps {
  avatarId?: string | null;
  customDataUrl?: string | null;
  customAvatarUrl?: string | null;
  size?: number;
  ringColorHex?: string;
}

const VALID_AVATAR_PNGS = new Set([
  'avatar_sunrise',
  'avatar_cu_meo',
  'avatar_cao_giay',
  'avatar_ca_chep',
  'avatar_rua_xanh',
  'avatar_may_nho',
]);

export const AvatarBadgeView: React.FC<AvatarViewProps> = ({
  avatarId = 'avatar_sunrise',
  customDataUrl,
  customAvatarUrl,
  size = 44,
  ringColorHex,
}) => {
  const [imgFailed, setImgFailed] = useState(false);
  const effCustomUrl = customDataUrl || customAvatarUrl || null;
  const normId = normalizeAvatarId(avatarId);
  const meta = PRESET_AVATARS.find((a) => a.id === normId) || PRESET_AVATARS[0];
  const borderStyle = ringColorHex
    ? `2.5px solid ${ringColorHex}`
    : '1.5px solid var(--border-warm)';

  useEffect(() => {
    setImgFailed(false);
  }, [avatarId, effCustomUrl]);

  if (effCustomUrl) {
    return (
      <img
        src={effCustomUrl}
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
          display: 'block',
        }}
      />
    );
  }

  if (!imgFailed && VALID_AVATAR_PNGS.has(meta.id)) {
    return (
      <img
        src={`/assets/avatars/${meta.id}.png`}
        alt={meta.labelVi}
        width={size}
        height={size}
        onError={() => setImgFailed(true)}
        style={{
          width: size,
          height: size,
          borderRadius: Math.round(size * 0.3),
          objectFit: 'cover',
          background: meta.bgHex,
          border: borderStyle,
          flexShrink: 0,
          display: 'block',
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
      <circle cx="32" cy="34" r="11" fill={meta.accentHex} />
      <path
        d="M14 45H50"
        stroke="#F7F7F2"
        strokeWidth="3.5"
        strokeLinecap="round"
      />
    </svg>
  );
};

export type MamPetReaction =
  | 'stage'
  | 'idle'
  | 'happy'
  | 'celebrate'
  | 'reading'
  | 'sleep'
  | 'snack';

export interface MamPetViewProps {
  stage?: number;
  reaction?: MamPetReaction;
  allDoneToday?: boolean;
  size?: number;
  animated?: boolean;
  semanticLabel?: string;
}

export const MamPetView: React.FC<MamPetViewProps> = ({
  stage = 1,
  reaction = 'stage',
  allDoneToday = false,
  size = 84,
  animated = true,
  semanticLabel,
}) => {
  const [imgFailed, setImgFailed] = useState(false);
  const clampedStage = Math.min(4, Math.max(1, Math.round(stage)));
  const reduceMotion =
    loadCafePreferences().reduceMotion ||
    (typeof window !== 'undefined' &&
      typeof window.matchMedia === 'function' &&
      window.matchMedia('(prefers-reduced-motion: reduce)').matches);

  const assetFile =
    reaction !== 'stage'
      ? `${reaction}.webp`
      : allDoneToday
        ? 'celebrate.webp'
        : `stage-${clampedStage}.webp`;

  if (!imgFailed) {
    return (
      <div
        className={animated && !reduceMotion ? 'mc-pet-float' : undefined}
        style={{
          width: size,
          height: size,
          display: 'inline-flex',
          alignItems: 'center',
          justifyContent: 'center',
          flexShrink: 0,
        }}
      >
        <img
          src={`/assets/pet-mam/${assetFile}`}
          alt={semanticLabel || `Thú cưng Mầm giai đoạn ${clampedStage}`}
          width={size}
          height={size}
          onError={() => setImgFailed(true)}
          style={{
            width: size,
            height: size,
            objectFit: 'contain',
            display: 'block',
          }}
        />
      </div>
    );
  }

  const stageColor = allDoneToday ? '#F4B95F' : clampedStage >= 3 ? '#1FA6A0' : '#126F73';
  return (
    <svg
      width={size}
      height={size}
      viewBox="0 0 64 64"
      role="img"
      aria-label={semanticLabel || 'Thú cưng Mầm Sáng'}
      style={{ flexShrink: 0, display: 'block' }}
    >
      <rect width="64" height="64" rx="18" fill="#101A30" />
      <path d="M20 48H44" stroke="#9A5B13" strokeWidth="4" strokeLinecap="round" />
      <path d="M32 46V26" stroke={stageColor} strokeWidth="4" strokeLinecap="round" />
      <path d="M32 34C24 34 20 27 22 21C28 21 32 26 32 34Z" fill={stageColor} />
      <path d="M32 30C40 30 44 23 42 17C36 17 32 22 32 30Z" fill="#28B5AE" />
      {allDoneToday && <circle cx="32" cy="14" r="4.5" fill="#F4B95F" />}
    </svg>
  );
};

export const MamSangPetBadge: React.FC<{
  awakeCount: number;
  memberCount: number;
  stage?: number;
  size?: number;
}> = ({ awakeCount, memberCount, stage, size = 44 }) => {
  const ratio = memberCount > 0 ? awakeCount / memberCount : 0;
  const resolvedStage = stage ?? (ratio >= 1 ? 3 : ratio >= 0.5 ? 2 : 1);
  return (
    <MamPetView
      stage={resolvedStage}
      allDoneToday={memberCount > 0 && awakeCount >= memberCount}
      size={size}
      semanticLabel="Thú cưng Mầm Sáng nhóm"
    />
  );
};

export const MindClockAiAvatar: React.FC<{
  mood?: 'neutral' | 'encouraging' | 'focused' | 'listening' | 'thinking' | 'speaking';
  size?: number;
}> = ({ mood = 'focused', size = 48 }) => {
  const [blinking, setBlinking] = useState(false);
  const [imgFailed, setImgFailed] = useState(false);
  const reduceMotion =
    loadCafePreferences().reduceMotion ||
    (typeof window !== 'undefined' &&
      typeof window.matchMedia === 'function' &&
      window.matchMedia('(prefers-reduced-motion: reduce)').matches);

  useEffect(() => {
    if (reduceMotion || mood === 'speaking') return;
    const id = window.setInterval(() => {
      setBlinking(true);
      window.setTimeout(() => setBlinking(false), 180);
    }, 4200);
    return () => window.clearInterval(id);
  }, [reduceMotion, mood]);

  const file = blinking
    ? 'blink.webp'
    : mood === 'speaking'
      ? 'speaking-medium.webp'
      : `${mood}.webp`;

  if (imgFailed) {
    return <AvatarBadgeView avatarId="avatar_cu_meo" size={size} ringColorHex="#28B5AE" />;
  }

  return (
    <img
      src={`/assets/mindclock-ai/${file}`}
      alt="Bạn đồng hành AI"
      width={size}
      height={size}
      onError={() => setImgFailed(true)}
      style={{
        width: size,
        height: size,
        borderRadius: Math.round(size * 0.28),
        objectFit: 'cover',
        border: '2px solid #28B5AE',
        background: '#101A30',
        flexShrink: 0,
        display: 'block',
      }}
    />
  );
};

const KNOWN_BADGE_PNGS = new Set([
  'tan_binh',
  'tho_san_binh_minh',
  'chien_than_ngat_quang',
  'cao_thu_giai_de',
  'hoc_ba_chuyen_sau',
  'huyen_thoai_hoc_ba',
]);

export const BadgeArtView: React.FC<{
  badgeId?: string | null;
  labelVi?: string;
  size?: number;
}> = ({ badgeId = 'tan_binh', labelVi = 'Huy hiệu', size = 40 }) => {
  const [failed, setFailed] = useState(false);
  const cleanId = badgeId && KNOWN_BADGE_PNGS.has(badgeId) ? badgeId : 'tan_binh';

  if (!failed) {
    return (
      <img
        src={`/assets/badges/${cleanId}.png`}
        alt={labelVi}
        width={size}
        height={size}
        onError={() => setFailed(true)}
        style={{ width: size, height: size, objectFit: 'contain', flexShrink: 0 }}
      />
    );
  }

  return (
    <svg width={size} height={size} viewBox="0 0 40 40" aria-label={labelVi}>
      <circle cx="20" cy="20" r="17" fill="#FCE6BC" stroke="#D4891C" strokeWidth="2" />
      <polygon points="20,9 23,16 31,17 25,22 27,30 20,26 13,30 15,22 9,17 17,16" fill="#D4891C" />
    </svg>
  );
};

export const SeasonRankIcon: React.FC<{
  tierId?: string | null;
  labelVi?: string;
  size?: number;
}> = ({ tierId = 'dong', labelVi = 'Hạng mùa', size = 24 }) => {
  const [failed, setFailed] = useState(false);
  const lower = (tierId || 'dong').toLowerCase();
  const slug = lower.includes('kim') && lower.includes('cuong')
    ? 'kim-cuong'
    : lower.includes('tinh') || lower.includes('hoc_ba') || lower.includes('master')
      ? 'tinh-anh'
      : lower.includes('bach') || lower.includes('plat')
        ? 'bach-kim'
        : lower.includes('vang') || lower.includes('gold')
          ? 'vang'
          : lower.includes('bac') || lower.includes('silver')
            ? 'bac'
            : 'dong';

  if (failed) return null;
  return (
    <img
      src={`/assets/rank/${slug}.svg`}
      alt={labelVi}
      width={size}
      height={size}
      onError={() => setFailed(true)}
      style={{ width: size, height: size, objectFit: 'contain', flexShrink: 0 }}
    />
  );
};
