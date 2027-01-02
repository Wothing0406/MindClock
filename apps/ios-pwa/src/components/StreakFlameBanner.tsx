import React from 'react';
import { loadCafePreferences } from '../lib/catalog';
import { StreakEmotionalState, StreakRecentDayItem } from '../types';

interface StreakFlameBannerProps {
  streakDays: number;
  bestStreakDays?: number;
  streakShields: number;
  shieldCostCoins: number;
  cafeCoins: number;
  buying?: boolean;
  recovering?: boolean;
  isGuestLocalMode?: boolean;
  todayCompleted?: boolean;
  streakState?: StreakEmotionalState;
  lostStreakDays?: number;
  canRecoverWithShield?: boolean;
  canRecoverWithQuest?: boolean;
  recentDays?: StreakRecentDayItem[];
  onBuyShield: () => void;
  onRecoverStreak?: (mode: 'shield' | 'quest') => void;
  onSparkToday?: () => void;
}

function resolveStreakTierTitle(days: number, state: StreakEmotionalState, lostDays: number): string {
  if (state === 'broken_recoverable' && lostDays > 0) {
    return `Chuỗi ${lostDays} ngày vừa tắt — còn kịp nối lại hôm nay!`;
  }
  if (state === 'at_risk_today' && days > 0) {
    return `Chưa thắp lửa hôm nay — giải 1 câu để giữ chuỗi ${days} ngày`;
  }
  if (days >= 14) return 'Ngọn lửa Bất Bại · Đã giữ lửa hôm nay';
  if (days >= 7) return 'Hào quang Tuần Vàng (+5 Sao)';
  if (days >= 3) return 'Đang Bùng Nhịp Sáng';
  if (days >= 1) return 'Khởi Động Sáng Tươi · Đã giữ lửa';
  return 'Giải 1 câu sáng (2 phút) để thắp tia lửa đầu tiên';
}

function resolveNextMilestone(days: number): number {
  if (days < 3) return 3;
  if (days < 7) return 7;
  if (days < 14) return 14;
  return 30;
}

const DEFAULT_WEEK_LABELS = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

export const StreakFlameBanner: React.FC<StreakFlameBannerProps> = ({
  streakDays,
  bestStreakDays = 0,
  streakShields,
  shieldCostCoins,
  cafeCoins,
  buying = false,
  recovering = false,
  isGuestLocalMode = false,
  todayCompleted,
  streakState,
  lostStreakDays = 0,
  canRecoverWithShield,
  canRecoverWithQuest,
  recentDays,
  onBuyShield,
  onRecoverStreak,
  onSparkToday,
}) => {
  const reduceMotion =
    loadCafePreferences().reduceMotion ||
    (typeof window !== 'undefined' &&
      typeof window.matchMedia === 'function' &&
      window.matchMedia('(prefers-reduced-motion: reduce)').matches);

  const effectiveLost =
    lostStreakDays > 0
      ? lostStreakDays
      : streakDays === 0 && bestStreakDays >= 2
        ? bestStreakDays
        : 0;

  const resolvedState: StreakEmotionalState =
    streakState ||
    (effectiveLost > 0 && streakDays === 0
      ? 'broken_recoverable'
      : streakDays > 0
        ? todayCompleted === false
          ? 'at_risk_today'
          : 'lit_today'
        : 'cold_start');

  const isBroken = resolvedState === 'broken_recoverable' && effectiveLost > 0;
  const isAtRisk = resolvedState === 'at_risk_today';
  const isLit = resolvedState === 'lit_today' && streakDays > 0;
  const isMilestoneHit = isLit && (streakDays === 3 || streakDays === 7 || streakDays === 14 || streakDays === 30);

  const tierTitle = resolveStreakTierTitle(streakDays, resolvedState, effectiveLost);
  const nextMilestone = resolveNextMilestone(streakDays);
  const ratio = Math.min(1, Math.max(0, streakDays / nextMilestone));
  const remain = Math.max(0, nextMilestone - streakDays);

  const strip7: StreakRecentDayItem[] =
    recentDays && recentDays.length >= 7
      ? recentDays.slice(-7)
      : DEFAULT_WEEK_LABELS.map((lbl, idx) => ({
          date: `d_${idx}`,
          weekdayLabel: lbl,
          isToday: idx === 6,
          completed: idx >= 7 - Math.min(7, streakDays),
        }));

  const allowShieldRecover = Boolean(
    isBroken && onRecoverStreak && (canRecoverWithShield ?? streakShields > 0)
  );
  const allowQuestRecover = Boolean(
    isBroken && onRecoverStreak && (canRecoverWithQuest ?? Boolean(streakState === 'broken_recoverable'))
  );

  const flameFill = isBroken
    ? '#C84B31'
    : isLit
      ? '#D4891C'
      : isAtRisk
        ? '#E09F3E'
        : '#7B879D';

  const cardBorderStyle: React.CSSProperties = isBroken
    ? {
        marginBottom: 0,
        borderColor: '#C84B31',
        background: 'linear-gradient(135deg, rgba(200,75,49,0.10) 0%, var(--bg-card) 100%)',
      }
    : isAtRisk
      ? {
          marginBottom: 0,
          borderColor: '#D4891C',
        }
      : { marginBottom: 0 };

  return (
    <section
      className="card card-highlight mc-enter"
      aria-label="Chuỗi ngày dậy đúng giờ"
      data-streak-state={resolvedState}
      style={cardBorderStyle}
    >
      <div className="row-between" style={{ flexWrap: 'wrap', gap: 12 }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: 12, flex: 1, minWidth: 215 }}>
          <div
            className={(streakDays > 0 || isBroken) && !reduceMotion ? 'mc-flame-pulse' : undefined}
            style={{
              width: 48,
              height: 48,
              borderRadius: 15,
              background: isBroken
                ? 'rgba(200, 75, 49, 0.14)'
                : streakDays > 0
                  ? 'var(--amber-soft)'
                  : 'var(--bg-soft)',
              border: `1.5px solid ${
                isBroken
                  ? '#C84B31'
                  : streakDays > 0
                    ? 'var(--sunrise-accent)'
                    : 'var(--border-warm)'
              }`,
              display: 'inline-flex',
              alignItems: 'center',
              justifyContent: 'center',
              flexShrink: 0,
            }}
          >
            <svg width="26" height="26" viewBox="0 0 24 24" aria-hidden="true">
              <path
                d="M12.5 2.5C12.9 6.2 10 7.9 10 10.7C10 12.2 11.1 13.3 12.5 13.3C14.1 13.3 15.1 12 15.2 10.2C17.4 11.7 18.5 13.9 18.5 16.2C18.5 19.7 15.7 22 12 22C8.3 22 5.5 19.5 5.5 15.9C5.5 11.6 8.6 8.3 12.5 2.5Z"
                fill={flameFill}
              />
              {isBroken ? (
                <path
                  d="M9.5 12.5L13 15.5L10.8 18.2L14 21"
                  stroke="#FAF6EE"
                  strokeWidth="1.8"
                  strokeLinecap="round"
                  fill="none"
                />
              ) : (
                streakDays > 0 && (
                  <path
                    d="M12 14.2C13.3 15.4 14 16.7 14 17.9C14 19.3 13.1 20.2 12 20.2C10.9 20.2 10 19.3 10 17.9C10 16.7 10.7 15.4 12 14.2Z"
                    fill="#FCE6BC"
                  />
                )
              )}
            </svg>
          </div>

          <div style={{ flex: 1, minWidth: 0 }}>
            <div style={{ display: 'flex', flexWrap: 'wrap', gap: 6, alignItems: 'center' }}>
              <strong style={{ fontSize: '1.06rem' }}>Chuỗi {streakDays} ngày</strong>
              <span className="pill pill-green">Khiên: {streakShields}</span>
              {isBroken && <span className="pill pill-amber">Than hồng 24h</span>}
              {isAtRisk && <span className="pill pill-amber">Chưa thắp hôm nay</span>}
              {isLit && <span className={`pill pill-green${!reduceMotion ? ' mc-reward-pop' : ''}`}>Đã giữ lửa</span>}
              {isMilestoneHit && <span className={`pill pill-amber${!reduceMotion ? ' mc-reward-pop' : ''}`}>Đạt mốc {streakDays} ngày!</span>}
            </div>
            <div
              style={{
                fontSize: '0.86rem',
                fontWeight: 700,
                color: isBroken ? '#C84B31' : 'var(--amber-main)',
                marginTop: 3,
              }}
            >
              {tierTitle}
            </div>
          </div>
        </div>

        <div style={{ display: 'flex', alignItems: 'center', gap: 6, flexWrap: 'wrap' }}>
          {allowShieldRecover && onRecoverStreak && (
            <button
              type="button"
              className="btn btn-primary btn-compact"
              disabled={recovering}
              onClick={() => onRecoverStreak('shield')}
            >
              {recovering ? 'Đang nối...' : 'Dùng Khiên cứu'}
            </button>
          )}
          {allowQuestRecover && onRecoverStreak && (
            <button
              type="button"
              className="btn btn-amber btn-compact"
              disabled={recovering}
              onClick={() => onRecoverStreak('quest')}
            >
              Cày 3 câu cứu
            </button>
          )}
          {!isBroken && isAtRisk && onSparkToday && (
            <button
              type="button"
              className="btn btn-amber btn-compact"
              onClick={onSparkToday}
            >
              Thắp lửa ngay
            </button>
          )}
          {!isGuestLocalMode && (
            <>
              <span className="pill pill-neutral">{shieldCostCoins} Xu</span>
              <button
                type="button"
                className="btn btn-secondary btn-compact"
                disabled={buying || cafeCoins < shieldCostCoins}
                onClick={onBuyShield}
              >
                {buying ? 'Đang mua' : 'Mua Khiên'}
              </button>
            </>
          )}
        </div>
      </div>

      {/* Dải 7 ngày trực quan Thứ 2 -> Chủ Nhật */}
      <div
        aria-label="Nhịp 7 ngày gần nhất"
        style={{
          display: 'grid',
          gridTemplateColumns: 'repeat(7, minmax(0, 1fr))',
          gap: 6,
          marginTop: 10,
        }}
      >
        {strip7.map((d) => (
          <div
            key={d.date}
            style={{
              textAlign: 'center',
              padding: '4px 2px',
              borderRadius: 10,
              fontSize: '0.74rem',
              fontWeight: 700,
              background: d.completed
                ? 'rgba(26, 107, 84, 0.14)'
                : d.isToday
                  ? 'rgba(212, 137, 28, 0.12)'
                  : 'var(--bg-soft)',
              border: `1px solid ${
                d.completed
                  ? 'var(--green-main)'
                  : d.isToday
                    ? 'var(--sunrise-accent)'
                    : 'var(--border-warm)'
              }`,
              color: d.completed ? 'var(--green-main)' : 'var(--ink-main)',
            }}
          >
            <div>{d.weekdayLabel}</div>
            <div style={{ fontSize: '0.72rem', marginTop: 1 }}>
              {d.completed ? '●' : d.isToday ? '○' : '·'}
            </div>
          </div>
        ))}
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
              width: '100%',
              transform: `scaleX(${Math.max(0, Math.min(1, ratio))})`,
              transformOrigin: 'left center',
              height: '100%',
              borderRadius: 999,
              background: isBroken
                ? 'linear-gradient(90deg, #C84B31 0%, #E09F3E 100%)'
                : 'linear-gradient(90deg, #126F73 0%, #F4B95F 100%)',
              transition: 'transform 240ms ease',
            }}
          />
        </div>
      </div>
    </section>
  );
};
