import React from 'react';
import { loadCafePreferences } from '../lib/catalog';

interface StreakFlameBannerProps {
  streakDays: number;
  streakShields: number;
  shieldCostCoins: number;
  cafeCoins: number;
  buying?: boolean;
  isGuestLocalMode?: boolean;
  onBuyShield: () => void;
}

function resolveStreakTierTitle(days: number): string {
  if (days >= 14) return 'Ngọn lửa Bất Bại';
  if (days >= 7) return 'Hào quang Tuần Vàng (+5 Sao)';
  if (days >= 3) return 'Đang Bùng Nhịp Sáng';
  if (days >= 1) return 'Khởi Động Sáng Tươi';
  return 'Chưa Thắp Lửa Hôm Nay';
}

function resolveNextMilestone(days: number): number {
  if (days < 3) return 3;
  if (days < 7) return 7;
  if (days < 14) return 14;
  return 30;
}

export const StreakFlameBanner: React.FC<StreakFlameBannerProps> = ({
  streakDays,
  streakShields,
  shieldCostCoins,
  cafeCoins,
  buying = false,
  isGuestLocalMode = false,
  onBuyShield,
}) => {
  const reduceMotion =
    loadCafePreferences().reduceMotion ||
    (typeof window !== 'undefined' &&
      typeof window.matchMedia === 'function' &&
      window.matchMedia('(prefers-reduced-motion: reduce)').matches);

  const tierTitle = resolveStreakTierTitle(streakDays);
  const nextMilestone = resolveNextMilestone(streakDays);
  const ratio = Math.min(1, Math.max(0, streakDays / nextMilestone));
  const remain = Math.max(0, nextMilestone - streakDays);

  return (
    <section
      className="card card-highlight mc-enter"
      aria-label="Chuỗi ngày dậy đúng giờ"
      style={{ marginBottom: 0 }}
    >
      <div className="row-between" style={{ flexWrap: 'wrap', gap: 12 }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: 12, flex: 1, minWidth: 210 }}>
          <div
            className={streakDays > 0 && !reduceMotion ? 'mc-flame-pulse' : undefined}
            style={{
              width: 48,
              height: 48,
              borderRadius: 15,
              background: streakDays > 0 ? 'var(--amber-soft)' : 'var(--bg-soft)',
              border: `1.5px solid ${streakDays > 0 ? 'var(--sunrise-accent)' : 'var(--border-warm)'}`,
              display: 'inline-flex',
              alignItems: 'center',
              justifyContent: 'center',
              flexShrink: 0,
            }}
          >
            <svg width="26" height="26" viewBox="0 0 24 24" aria-hidden="true">
              <path
                d="M12.5 2.5C12.9 6.2 10 7.9 10 10.7C10 12.2 11.1 13.3 12.5 13.3C14.1 13.3 15.1 12 15.2 10.2C17.4 11.7 18.5 13.9 18.5 16.2C18.5 19.7 15.7 22 12 22C8.3 22 5.5 19.5 5.5 15.9C5.5 11.6 8.6 8.3 12.5 2.5Z"
                fill={streakDays > 0 ? '#D4891C' : '#7B879D'}
              />
              {streakDays > 0 && (
                <path
                  d="M12 14.2C13.3 15.4 14 16.7 14 17.9C14 19.3 13.1 20.2 12 20.2C10.9 20.2 10 19.3 10 17.9C10 16.7 10.7 15.4 12 14.2Z"
                  fill="#FCE6BC"
                />
              )}
            </svg>
          </div>

          <div style={{ flex: 1, minWidth: 0 }}>
            <div style={{ display: 'flex', flexWrap: 'wrap', gap: 6, alignItems: 'center' }}>
              <strong style={{ fontSize: '1.06rem' }}>Chuỗi {streakDays} ngày</strong>
              <span className="pill pill-green">Khiên: {streakShields}</span>
            </div>
            <div style={{ fontSize: '0.86rem', fontWeight: 700, color: 'var(--amber-main)', marginTop: 2 }}>
              {tierTitle}
            </div>
          </div>
        </div>

        {!isGuestLocalMode && (
          <div style={{ display: 'flex', alignItems: 'center', gap: 6 }}>
            <span className="pill pill-neutral">{shieldCostCoins} Xu</span>
            <button
              type="button"
              className="btn btn-secondary btn-compact"
              disabled={buying || cafeCoins < shieldCostCoins}
              onClick={onBuyShield}
            >
              {buying ? 'Đang mua' : 'Mua Khiên'}
            </button>
          </div>
        )}
      </div>

      <div style={{ marginTop: 10 }}>
        <div
          className="row-between"
          style={{ fontSize: '0.79rem', color: 'var(--ink-muted)', marginBottom: 4 }}
        >
          <span>
            {streakDays >= 30
              ? 'Đã chinh phục mốc 30 ngày'
              : `Còn ${remain} ngày đạt mốc ${nextMilestone} ngày`}
          </span>
          <strong>
            {Math.min(streakDays, nextMilestone)}/{nextMilestone}
          </strong>
        </div>
        <div
          style={{
            height: 7,
            borderRadius: 999,
            background: 'var(--bg-soft)',
            overflow: 'hidden',
            border: '1px solid var(--border-warm)',
          }}
        >
          <div
            style={{
              width: `${Math.round(ratio * 100)}%`,
              height: '100%',
              borderRadius: 999,
              background: 'linear-gradient(90deg, #126F73 0%, #F4B95F 100%)',
              transition: 'width 240ms ease',
            }}
          />
        </div>
      </div>
    </section>
  );
};
