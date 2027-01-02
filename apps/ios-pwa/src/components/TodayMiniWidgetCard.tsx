import React, { useEffect, useState } from 'react';
import { AlarmItem } from '../types';

interface TodayMiniWidgetCardProps {
  alarms: AlarmItem[];
  streakDays: number;
  todayCompleted: boolean;
  completedTasks: number;
  totalTasks: number;
  onEnterStudyDesk: () => void;
  onOpenShareCard?: () => void;
}

function getNextAlarmSummaryVi(alarms: AlarmItem[], now: Date): string {
  const enabled = alarms.filter((a) => a.enabled);
  if (enabled.length === 0) return 'Chưa bật chuông';
  const nowDay = now.getDay() === 0 ? 7 : now.getDay();
  const nowMins = now.getHours() * 60 + now.getMinutes();

  let bestDiff = Number.POSITIVE_INFINITY;
  let bestTime = '';

  for (const a of enabled) {
    const [rawH, rawM] = (a.localTime || '06:00').split(':');
    const targetMins = Number(rawH) * 60 + Number(rawM);
    if (!Number.isFinite(targetMins)) continue;
    const days = a.weekdays?.length ? a.weekdays : [1, 2, 3, 4, 5, 6, 7];
    for (let offset = 0; offset < 8; offset += 1) {
      const checkDay = ((nowDay - 1 + offset) % 7) + 1;
      if (!days.includes(checkDay)) continue;
      const diff = offset * 1440 + (targetMins - nowMins);
      if (diff > 0 && diff < bestDiff) {
        bestDiff = diff;
        bestTime = a.localTime;
        break;
      }
    }
  }

  return bestTime ? `Chuông ${bestTime}` : 'Đã hẹn chuông';
}

export const TodayMiniWidgetCard: React.FC<TodayMiniWidgetCardProps> = ({
  alarms,
  streakDays,
  todayCompleted,
  completedTasks,
  totalTasks,
  onEnterStudyDesk,
  onOpenShareCard,
}) => {
  const [now, setNow] = useState<Date>(() => new Date());

  useEffect(() => {
    const timer = window.setInterval(() => setNow(new Date()), 1000);
    return () => window.clearInterval(timer);
  }, []);

  const hh = String(now.getHours()).padStart(2, '0');
  const mm = String(now.getMinutes()).padStart(2, '0');
  const nextAlarmLabel = getNextAlarmSummaryVi(alarms, now);
  const ratioLabel =
    totalTasks > 0 ? `${completedTasks}/${totalTasks} việc` : 'Chưa thêm việc';

  return (
    <section
      className="card mc-mini-widget mc-enter"
      aria-label="Bảng nhanh hôm nay"
      data-testid="today-mini-widget"
    >
      <div className="mc-mini-widget-head">
        <strong style={{ fontSize: '0.94rem' }}>Bảng nhanh hôm nay</strong>
        <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
          {onOpenShareCard && (
            <button
              type="button"
              className="btn btn-secondary btn-compact"
              style={{ minHeight: 44, whiteSpace: 'nowrap' }}
              onClick={onOpenShareCard}
            >
              Thẻ 9:16
            </button>
          )}
          <button
            type="button"
            className="btn btn-primary btn-compact"
            style={{ minHeight: 44, whiteSpace: 'nowrap' }}
            onClick={onEnterStudyDesk}
          >
            Vào bàn học
          </button>
        </div>
      </div>

      <div className="mc-mini-widget-grid">
        <div className="mc-mini-stat">
          <div className="mc-mini-stat-val">{hh}:{mm}</div>
          <div className="mc-mini-stat-lbl">{nextAlarmLabel}</div>
        </div>

        <div className="mc-mini-stat">
          <div className="mc-mini-stat-val mc-mini-flame">
            <svg
              width="16"
              height="16"
              viewBox="0 0 24 24"
              fill={todayCompleted ? '#F4B95F' : 'none'}
              stroke={todayCompleted ? '#C77B10' : 'currentColor'}
              strokeWidth="2.1"
              strokeLinecap="round"
              strokeLinejoin="round"
              aria-hidden="true"
            >
              <path d="M12 2c1 4-2 6-2 9a4 4 0 0 0 8 0c0-2-1-4-3-6 0 2-1 3-2 3 0-3-1-5-1-6z" />
              <path d="M12 22a7 7 0 0 0 7-7c0-2.5-1.5-5-3-6.5" />
            </svg>
            <span>{streakDays} ngày</span>
          </div>
          <div className="mc-mini-stat-lbl">
            {todayCompleted ? 'Đã giữ lửa' : 'Chưa giữ lửa'}
          </div>
        </div>

        <div className="mc-mini-stat">
          <div className="mc-mini-stat-val">{ratioLabel}</div>
          <div className="mc-mini-stat-lbl">Hoàn thành</div>
        </div>
      </div>
    </section>
  );
};
