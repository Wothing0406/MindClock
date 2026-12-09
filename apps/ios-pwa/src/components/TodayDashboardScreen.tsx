import React, { useEffect, useMemo, useState } from 'react';
import { iosApi } from '../lib/apiClient';
import {
  ALL_THPT_SUBJECTS,
  ConfirmedStudyPlan,
  getSubjectLabelVi,
  saveConfirmedStudyPlan,
} from '../lib/catalog';
import { detectIosEnvironment, triggerIosShortcutUrl } from '../lib/iosBridge';
import { soundEngine } from '../lib/soundEngine';
import {
  AlarmChallengeMode,
  AlarmItem,
  HubData,
  LearningSummaryView,
  ProgressSummarySnapshot,
  SharedWalletSnapshot,
  StudentUser,
  TimetableSlotItem,
} from '../types';
import { loadStoredMistakes } from './AiPracticeAndTutorScreen';

declare module '../types' {
  interface LearningSummaryView {
    totalQuestions: number;
    accuracyPercent: number;
  }
}

interface TodayDashboardScreenProps {
  user: StudentUser;
  hub: HubData | null;
  localAlarms: AlarmItem[];
  isGuestLocalMode?: boolean;
  wallet: SharedWalletSnapshot | null;
  progress: ProgressSummarySnapshot | null;
  confirmedPlan: ConfirmedStudyPlan | null;
  actionBannerVi?: string | null;
  onPlanUpdated: (next: ConfirmedStudyPlan | null) => void;
  onWalletUpdated: (next: SharedWalletSnapshot) => void;
  onOpenAlarmEditor: (opts: {
    existing?: AlarmItem | null;
    defaultMode?: AlarmChallengeMode;
    defaultTime?: string;
    defaultLabel?: string;
  }) => void;
  onToggleAlarmEnabled: (alarm: AlarmItem, nextEnabled: boolean) => Promise<void>;
  onStartWakeChallengeNow: (alarmId: string, subjectHint?: string) => void;
  onOpenPracticeModal: (opts?: {
    subTab?: 'exam' | 'tutor' | 'advisors';
    subjectCode?: string;
    repairMistakes?: boolean;
  }) => void;
  onOpenGroupsModal: () => void;
  onOpenOnboardingPlan: () => void;
  onSwitchToCafeTab: () => void;
  onRefreshHub: () => Promise<void>;
}

const WEEKDAY_SHORT: Record<number, string> = {
  1: 'T2',
  2: 'T3',
  3: 'T4',
  4: 'T5',
  5: 'T6',
  6: 'T7',
  7: 'CN',
};

const WEEKDAY_FULL_VI = [
  'Chủ nhật',
  'Thứ Hai',
  'Thứ Ba',
  'Thứ Tư',
  'Thứ Năm',
  'Thứ Sáu',
  'Thứ Bảy',
];

const DAILY_TASKS_KEY_PREFIX = 'mc_daily_tasks_v1_';

interface LocalDailyTodo {
  id: string;
  weekday: number;
  timeHhMm: string;
  title: string;
  done: boolean;
}

function formatWeekdaysCompact(days: number[]): string {
  if (!days || days.length === 7) return 'Mỗi ngày';
  if (days.length === 5 && [1, 2, 3, 4, 5].every((d) => days.includes(d))) return 'Thứ 2 – Thứ 6';
  return days.map((d) => WEEKDAY_SHORT[d] || `T${d}`).join(', ');
}

function computeNextAlarmCountdownVi(alarms: AlarmItem[], now: Date): string {
  const enabled = alarms.filter((a) => a.enabled);
  if (enabled.length === 0) return 'Chưa bật chuông báo thức nào';
  const nowDay = now.getDay() === 0 ? 7 : now.getDay();
  const nowMins = now.getHours() * 60 + now.getMinutes();

  let bestDiff = Number.POSITIVE_INFINITY;
  let bestHhMm = '';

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
        bestHhMm = a.localTime;
        break;
      }
    }
  }

  if (!Number.isFinite(bestDiff)) return 'Đã lên lịch chuông';
  const hrs = Math.floor(bestDiff / 60);
  const mins = bestDiff % 60;
  return hrs > 0
    ? `Chuông kế tiếp sau ${hrs} giờ ${mins} phút (${bestHhMm})`
    : `Chuông kế tiếp sau ${mins} phút (${bestHhMm})`;
}

export const TodayDashboardScreen: React.FC<TodayDashboardScreenProps> = ({
  user,
  hub,
  localAlarms,
  isGuestLocalMode = false,
  wallet,
  progress,
  confirmedPlan,
  actionBannerVi,
  onPlanUpdated,
  onWalletUpdated,
  onOpenAlarmEditor,
  onToggleAlarmEnabled,
  onStartWakeChallengeNow,
  onOpenPracticeModal,
  onOpenGroupsModal,
  onOpenOnboardingPlan,
  onSwitchToCafeTab,
  onRefreshHub,
}) => {
  const env = detectIosEnvironment();
  const [now, setNow] = useState<Date>(() => new Date());
  const [buyingKey, setBuyingKey] = useState<string | null>(null);
  const [walletNoticeVi, setWalletNoticeVi] = useState<string | null>(null);
  const [learningStat, setLearningStat] = useState<LearningSummaryView>({
    totalQuestions: 0,
    accuracyPercent: 0,
  });

  // Lịch tuần & Việc hôm nay
  const todayIsoWeekday = now.getDay() === 0 ? 7 : now.getDay();
  const [selectedDay, setSelectedDay] = useState<number>(todayIsoWeekday);
  const [slots, setSlots] = useState<TimetableSlotItem[]>([]);
  const [previewOcrSlots, setPreviewOcrSlots] = useState<TimetableSlotItem[] | null>(null);
  const [scanningTkb, setScanningTkb] = useState(false);
  const [quickTaskInput, setQuickTaskInput] = useState('');
  const [autoRingOnTask, setAutoRingOnTask] = useState(true);
  const [dailyTodos, setDailyTodos] = useState<LocalDailyTodo[]>(() => {
    try {
      const raw = localStorage.getItem(`${DAILY_TASKS_KEY_PREFIX}${user.userId}`);
      return raw ? (JSON.parse(raw) as LocalDailyTodo[]) : [];
    } catch {
      return [];
    }
  });

  useEffect(() => {
    const t = window.setInterval(() => setNow(new Date()), 1000);
    return () => window.clearInterval(t);
  }, []);

  useEffect(() => {
    if (isGuestLocalMode) return;
    iosApi
      .fetchTimetable()
      .then((s) => setSlots(s))
      .catch(() => undefined);
    iosApi
      .fetchLearningSummary()
      .then((sum) =>
        setLearningStat({
          totalQuestions: sum.totalQuestions,
          accuracyPercent: sum.accuracyPercent,
        })
      )
      .catch(() => undefined);
  }, [isGuestLocalMode, user.userId]);

  const allAlarms = isGuestLocalMode ? localAlarms : hub?.alarms || [];

  // Phân tách chuẩn 2 tầng: 1 Báo thức Sáng Chính (challenge mode buổi sáng đầu tiên) & các Báo thức phụ / Hẹn giờ học
  const { primaryMorningAlarm, secondaryAlarms } = useMemo(() => {
    const sorted = [...allAlarms].sort((a, b) => a.localTime.localeCompare(b.localTime));
    const primaryIdx = sorted.findIndex((a) => {
      const h = Number((a.localTime || '06:00').split(':')[0]);
      return a.challengeMode !== 'normal' && h < 11 && !/hẹn học|nhóm/i.test(a.label || '');
    });
    if (primaryIdx >= 0) {
      const primary = sorted[primaryIdx];
      const rest = sorted.filter((_, idx) => idx !== primaryIdx);
      return { primaryMorningAlarm: primary, secondaryAlarms: rest };
    }
    return { primaryMorningAlarm: null, secondaryAlarms: sorted };
  }, [allAlarms]);

  const mistakes = loadStoredMistakes();
  const coins = wallet?.coins ?? hub?.walletCoins ?? user.coins;
  const shields = wallet?.streakShields ?? user.streakShields;
  const tickets = wallet?.breakTickets ?? 0;
  const maxTickets = wallet?.maxBreakTickets ?? 1;
  const shieldCost = wallet?.prices?.streakShieldCoins ?? 45;
  const ticketCost = wallet?.prices?.breakTicketCoins ?? 100;
  const streakDays = progress?.streak ?? 0;
  const nextMilestone = streakDays < 3 ? 3 : streakDays < 7 ? 7 : streakDays < 14 ? 14 : 30;

  const hh = String(now.getHours()).padStart(2, '0');
  const mm = String(now.getMinutes()).padStart(2, '0');
  const ss = String(now.getSeconds()).padStart(2, '0');
  const dateLabelVi = `${WEEKDAY_FULL_VI[now.getDay()]}, ${String(now.getDate()).padStart(2, '0')}/${String(now.getMonth() + 1).padStart(2, '0')}`;

  const handleBuyItem = async (itemType: 'streak_shield' | 'break_ticket') => {
    if (isGuestLocalMode || buyingKey) return;
    setBuyingKey(itemType);
    setWalletNoticeVi(null);
    try {
      const updated = await iosApi.buyWalletItem(
        itemType,
        `today_buy_${itemType}_${Date.now()}`
      );
      soundEngine.playRewardChime('correct');
      onWalletUpdated(updated);
      setWalletNoticeVi(
        itemType === 'streak_shield'
          ? `Đã mua 1 Khiên Bảo Lưu Chuỗi (-${shieldCost} Xu).`
          : `Đã mua 1 Vé Phá Chuông (-${ticketCost} Xu).`
      );
    } catch (err) {
      setWalletNoticeVi(err instanceof Error ? err.message : 'Chưa mua được vật phẩm lúc này.');
    } finally {
      setBuyingKey(null);
    }
  };

  const persistTodos = (next: LocalDailyTodo[]) => {
    setDailyTodos(next);
    try {
      localStorage.setItem(`${DAILY_TASKS_KEY_PREFIX}${user.userId}`, JSON.stringify(next));
    } catch {
      // ignore
    }
  };

  const handleAddQuickSchedule = async (e: React.FormEvent) => {
    e.preventDefault();
    const raw = quickTaskInput.trim();
    if (!raw) return;
    soundEngine.playUiTap();
    const matchTime = raw.match(/^([01]?\d|2[0-3])[:h]([0-5]\d)\s+(.+)$/i);
    const parsedTime = matchTime
      ? `${String(Number(matchTime[1])).padStart(2, '0')}:${matchTime[2]}`
      : '19:30';
    const parsedTitle = matchTime ? matchTime[3].trim() : raw;

    const newItem: LocalDailyTodo = {
      id: `todo_${Date.now()}`,
      weekday: selectedDay,
      timeHhMm: parsedTime,
      title: parsedTitle,
      done: false,
    };
    persistTodos([...dailyTodos, newItem]);
    setQuickTaskInput('');

    if (autoRingOnTask && !isGuestLocalMode) {
      await iosApi
        .createAlarm(
          {
            localTime: parsedTime,
            weekdays: [selectedDay],
            enabled: true,
            label: `Hẹn học: ${parsedTitle}`,
            subjectCode: user.selectedSubjects?.[0] || 'TOAN',
            challengeMode: 'short_review',
          },
          `todo_alarm_${Date.now()}`
        )
        .then(() => onRefreshHub())
        .catch(() => undefined);
    }
  };

  const handleScanTkbPhoto = (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (!file || isGuestLocalMode) return;
    setScanningTkb(true);
    const reader = new FileReader();
    reader.onload = async () => {
      try {
        const rawUrl = String(reader.result || '');
        const b64 = rawUrl.includes(',') ? rawUrl.split(',')[1] : rawUrl;
        const parsed = await iosApi.parseTimetableImage({
          imageBase64: b64,
          mimeType: file.type || 'image/jpeg',
        });
        if (parsed.slots.length > 0) {
          setPreviewOcrSlots(parsed.slots);
        } else {
          setWalletNoticeVi('Chưa nhận diện được tiết học trong ảnh. Bạn chụp rõ bảng TKB hơn nhé.');
        }
      } catch (err) {
        setWalletNoticeVi(err instanceof Error ? err.message : 'Chưa đọc được ảnh TKB.');
      } finally {
        setScanningTkb(false);
      }
    };
    reader.readAsDataURL(file);
  };

  const daySlots = slots
    .filter((s) => s.weekday === selectedDay)
    .sort((a, b) => a.position - b.position);
  const dayTodos = dailyTodos.filter((t) => t.weekday === selectedDay);

  return (
    <div style={{ display: 'grid', gap: 14, paddingBottom: 28 }}>
      {actionBannerVi && (
        <div className="notice-banner notice-ok">
          <span>{actionBannerVi}</span>
        </div>
      )}
      {walletNoticeVi && (
        <div className="notice-banner notice-ok">
          <span>{walletNoticeVi}</span>
        </div>
      )}

      {/* 1. Lời mời hẹn học nhóm đang chờ nhận (chỉ hiện khi có lời mời mới) */}
      {(hub?.incomingStudyPacts?.length || 0) > 0 && (
        <section className="card" style={{ borderColor: 'var(--amber-main)', borderWidth: 2 }}>
          <div className="row-between" style={{ flexWrap: 'wrap', gap: 8 }}>
            <div>
              <span className="pill pill-amber">Bạn bè đang rủ học chung</span>
              {hub!.incomingStudyPacts.slice(0, 2).map((pact) => (
                <div key={pact.scheduleId} style={{ marginTop: 6, fontSize: '0.92rem' }}>
                  <strong>{pact.creatorAlias}</strong> hẹn nhóm <strong>{pact.groupName}</strong> học{' '}
                  <strong>{pact.subjectLabelVi}</strong> lúc <strong>{pact.localTime}</strong>
                  {pact.stakeCoins ? ` (Hũ kèo ${pact.stakeCoins} Xu)` : ''}
                </div>
              ))}
            </div>
            <button
              type="button"
              className="btn btn-amber btn-compact"
              onClick={onOpenGroupsModal}
            >
              Xem &amp; Nhận kèo
            </button>
          </div>
        </section>
      )}

      {/* 2. Đồng hồ sống, Chuỗi ngày, Khiên Bảo Lưu (45 Xu) & Vé Phá Chuông (100 Xu) */}
      <section className="card card-green mc-enter" aria-label="Tổng quan hôm nay">
        <div className="row-between" style={{ flexWrap: 'wrap', gap: 10, marginBottom: 10 }}>
          <div>
            <div style={{ fontSize: '0.84rem', color: 'var(--ink-muted)', fontWeight: 700 }}>
              {dateLabelVi}
            </div>
            <div style={{ display: 'flex', alignItems: 'baseline', gap: 4 }}>
              <span className="alarm-time-large" style={{ fontSize: '2.35rem' }}>
                {hh}:{mm}
              </span>
              <span style={{ fontSize: '1.1rem', fontWeight: 700, color: 'var(--ink-muted)' }}>
                :{ss}
              </span>
            </div>
            <div style={{ fontSize: '0.84rem', color: 'var(--green-main)', fontWeight: 700 }}>
              {computeNextAlarmCountdownVi(allAlarms, now)}
            </div>
          </div>

          <button
            type="button"
            className="btn btn-secondary btn-compact"
            onClick={onSwitchToCafeTab}
          >
            {hub?.activeFocusShift?.state === 'running'
              ? `Đang đốt giờ (${hub.activeFocusShift.subjectLabelVi})`
              : 'Vào Quán Cafe'}
          </button>
        </div>

        <div className="sub-box-soft" style={{ marginBottom: 0 }}>
          <div className="row-between" style={{ flexWrap: 'wrap', gap: 8 }}>
            <div style={{ display: 'flex', flexWrap: 'wrap', gap: 6, alignItems: 'center' }}>
              <span className="pill pill-amber">
                Chuỗi {streakDays} ngày (Mốc {nextMilestone} ngày: +5 Sao)
              </span>
              <span className="pill pill-green">Khiên bảo lưu: {shields}</span>
              <span className="pill pill-neutral">
                Vé Phá Chuông: {tickets}/{maxTickets}
              </span>
            </div>

            {!isGuestLocalMode && (
              <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
                <button
                  type="button"
                  className="btn btn-secondary btn-compact"
                  disabled={buyingKey !== null || coins < shieldCost}
                  onClick={() => void handleBuyItem('streak_shield')}
                >
                  {buyingKey === 'streak_shield' ? 'Đang mua...' : `+ Khiên (${shieldCost} Xu)`}
                </button>
                <button
                  type="button"
                  className="btn btn-secondary btn-compact"
                  disabled={buyingKey !== null || tickets >= maxTickets || coins < ticketCost}
                  onClick={() => void handleBuyItem('break_ticket')}
                >
                  {tickets >= maxTickets ? 'Đã có vé' : `+ Vé (${ticketCost} Xu)`}
                </button>
              </div>
            )}
          </div>
        </div>
      </section>

      {/* 3. Kế hoạch học hôm nay đã xác nhận */}
      {confirmedPlan && confirmedPlan.items.length > 0 && (
        <section className="card" aria-label="Kế hoạch học tập hôm nay">
          <div className="row-between" style={{ marginBottom: 8 }}>
            <strong style={{ fontSize: '1rem' }}>Kế hoạch học hôm nay của bạn</strong>
            <button
              type="button"
              className="btn btn-ghost btn-compact"
              onClick={onOpenOnboardingPlan}
            >
              Điều chỉnh lộ trình
            </button>
          </div>
          <div style={{ display: 'grid', gap: 8 }}>
            {confirmedPlan.items.map((item) => (
              <div
                key={item.id}
                className="sub-box-soft"
                style={{
                  marginBottom: 0,
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'space-between',
                  gap: 10,
                }}
              >
                <label
                  style={{
                    display: 'flex',
                    alignItems: 'center',
                    gap: 8,
                    cursor: 'pointer',
                    flex: 1,
                  }}
                >
                  <input
                    type="checkbox"
                    checked={Boolean(item.completedToday)}
                    onChange={() => {
                      const nextPlan: ConfirmedStudyPlan = {
                        ...confirmedPlan,
                        items: confirmedPlan.items.map((it) =>
                          it.id === item.id ? { ...it, completedToday: !it.completedToday } : it
                        ),
                      };
                      saveConfirmedStudyPlan(user.userId, nextPlan);
                      onPlanUpdated(nextPlan);
                    }}
                  />
                  <div>
                    <div
                      style={{
                        fontWeight: 700,
                        fontSize: '0.91rem',
                        textDecoration: item.completedToday ? 'line-through' : 'none',
                      }}
                    >
                      {item.titleVi}
                    </div>
                    <div style={{ fontSize: '0.78rem', color: 'var(--ink-muted)' }}>
                      {item.durationMinutes} phút · {item.reasonVi}
                    </div>
                  </div>
                </label>
                <button
                  type="button"
                  className="btn btn-secondary btn-compact"
                  onClick={() =>
                    onOpenPracticeModal({ subTab: 'exam', subjectCode: item.subjectCode })
                  }
                >
                  Luyện ngay
                </button>
              </div>
            ))}
          </div>
        </section>
      )}

      {/* 4. Báo thức Sáng Chính (1 thẻ duy nhất, rõ ràng) */}
      <section className="card card-green" aria-label="Báo thức Sáng Chính">
        <div className="row-between" style={{ marginBottom: 8, flexWrap: 'wrap', gap: 6 }}>
          <div>
            <span className="pill pill-green">Báo thức Sáng Chính · Giữ Chuỗi +30 Xu</span>
          </div>
          {primaryMorningAlarm && (
            <label
              style={{
                display: 'inline-flex',
                alignItems: 'center',
                gap: 6,
                fontWeight: 700,
                fontSize: '0.88rem',
                cursor: 'pointer',
              }}
            >
              <input
                type="checkbox"
                checked={primaryMorningAlarm.enabled}
                onChange={(e) => void onToggleAlarmEnabled(primaryMorningAlarm, e.target.checked)}
              />
              <span>{primaryMorningAlarm.enabled ? 'Đang bật' : 'Đang tắt'}</span>
            </label>
          )}
        </div>

        {primaryMorningAlarm ? (
          <div>
            <div className="row-between" style={{ flexWrap: 'wrap', gap: 12 }}>
              <div>
                <div className="alarm-time-large">{primaryMorningAlarm.localTime}</div>
                <div style={{ fontWeight: 700, fontSize: '0.94rem' }}>
                  {primaryMorningAlarm.label}
                </div>
                <div style={{ fontSize: '0.82rem', color: 'var(--ink-muted)', marginTop: 2 }}>
                  {formatWeekdaysCompact(primaryMorningAlarm.weekdays)}
                  {env.isIos && !isGuestLocalMode
                    ? ` · ${primaryMorningAlarm.iosSyncLabelVi}`
                    : ''}
                </div>
              </div>

              <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
                {env.isIos &&
                  !isGuestLocalMode &&
                  primaryMorningAlarm.iosSyncStatus !== 'synced' &&
                  primaryMorningAlarm.shortcutUrl && (
                    <button
                      type="button"
                      className="btn btn-amber btn-compact"
                      onClick={() => triggerIosShortcutUrl(primaryMorningAlarm.shortcutUrl)}
                    >
                      Cài vào Đồng hồ iPhone
                    </button>
                  )}
                <button
                  type="button"
                  className="btn btn-secondary btn-compact"
                  onClick={() => onOpenAlarmEditor({ existing: primaryMorningAlarm })}
                >
                  Đổi giờ / Sửa
                </button>
                <button
                  type="button"
                  className="btn btn-primary btn-compact"
                  onClick={() =>
                    onStartWakeChallengeNow(
                      primaryMorningAlarm.alarmId,
                      primaryMorningAlarm.subjectCode
                    )
                  }
                >
                  Giải câu sáng
                </button>
              </div>
            </div>
          </div>
        ) : (
          <div className="row-between" style={{ flexWrap: 'wrap', gap: 10 }}>
            <div style={{ fontSize: '0.9rem', color: 'var(--ink-muted)' }}>
              Đặt 1 báo thức sáng cố định để giải 1 câu khởi động, giữ Chuỗi ngày và nhận +30 Xu.
            </div>
            <button
              type="button"
              className="btn btn-primary btn-compact"
              onClick={() =>
                onOpenAlarmEditor({
                  defaultMode: 'short_review',
                  defaultTime: '06:00',
                  defaultLabel: 'Báo thức Sáng Chính',
                })
              }
            >
              Đặt Báo thức Sáng Chính
            </button>
          </div>
        )}
      </section>

      {/* 5. Thẻ Luyện đề & Sửa lỗi (khớp TodayScreen của App) */}
      {!isGuestLocalMode && (
        <section className="card" aria-label="Luyện đề và sửa lỗi">
          <div className="row-between" style={{ marginBottom: 8, flexWrap: 'wrap', gap: 6 }}>
            <div>
              <strong style={{ fontSize: '1.02rem' }}>Luyện đề 10 môn &amp; Sổ tay lỗi sai</strong>
              <div style={{ fontSize: '0.84rem', color: 'var(--ink-muted)' }}>
                Đã rèn {learningStat.totalQuestions} câu · Chính xác {learningStat.accuracyPercent}% ·{' '}
                {mistakes.length} lỗi cần sửa
              </div>
            </div>
            {mistakes.length > 0 && (
              <span className="pill pill-amber">Cần sửa {mistakes.length} câu</span>
            )}
          </div>

          <div style={{ display: 'flex', flexWrap: 'wrap', gap: 8 }}>
            <button
              type="button"
              className="btn btn-primary btn-compact"
              onClick={() => onOpenPracticeModal({ subTab: 'exam' })}
            >
              Làm đề mới
            </button>
            <button
              type="button"
              className="btn btn-amber btn-compact"
              onClick={() =>
                onOpenPracticeModal({
                  subTab: 'exam',
                  subjectCode: mistakes[0]?.subjectCode,
                  repairMistakes: true,
                })
              }
            >
              Sửa lỗi sai (+Xu)
            </button>
            <button
              type="button"
              className="btn btn-secondary btn-compact"
              onClick={() => onOpenPracticeModal({ subTab: 'tutor' })}
            >
              Hỏi Trợ giảng từng bước
            </button>
          </div>
        </section>
      )}

      {/* 6. Lịch hẹn giờ học & Báo thức phụ (1 danh sách gọn duy nhất, bấm Sửa mở đầy đủ) */}
      <section className="card" aria-label="Lịch hẹn giờ học và báo thức phụ">
        <div className="row-between" style={{ marginBottom: 10, flexWrap: 'wrap', gap: 8 }}>
          <div>
            <strong style={{ fontSize: '1.02rem' }}>Lịch hẹn giờ học &amp; Báo thức phụ</strong>
            <div style={{ fontSize: '0.82rem', color: 'var(--ink-muted)' }}>
              Đến giờ tự reo chuông nhắc vào bàn học hoặc chuông phụ tắt 1 chạm
            </div>
          </div>
          <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
            <button
              type="button"
              className="btn btn-primary btn-compact"
              onClick={() =>
                onOpenAlarmEditor({
                  defaultMode: 'short_review',
                  defaultTime: '19:30',
                  defaultLabel: 'Đến giờ hẹn học',
                })
              }
            >
              + Đặt hẹn học
            </button>
            {!isGuestLocalMode && (
              <button
                type="button"
                className="btn btn-secondary btn-compact"
                onClick={onOpenGroupsModal}
              >
                Nhóm giữ chuỗi ({hub?.groups?.length || 0})
              </button>
            )}
          </div>
        </div>

        {secondaryAlarms.length === 0 ? (
          <div className="sub-box-soft" style={{ fontSize: '0.86rem', color: 'var(--ink-muted)', marginBottom: 0 }}>
            Chưa có lịch hẹn học buổi chiều/tối hoặc báo thức phụ. Bấm <strong>+ Đặt hẹn học</strong> để đặt giờ ôn bài nhé.
          </div>
        ) : (
          <div style={{ display: 'grid', gap: 8 }}>
            {secondaryAlarms.map((al) => (
              <div
                key={al.alarmId}
                className="sub-box-soft"
                style={{
                  marginBottom: 0,
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'space-between',
                  gap: 10,
                  flexWrap: 'wrap',
                }}
              >
                <div>
                  <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
                    <strong style={{ fontSize: '1.22rem' }}>{al.localTime}</strong>
                    <span
                      className={`pill ${
                        al.challengeMode === 'normal' ? 'pill-neutral' : 'pill-green'
                      }`}
                    >
                      {al.challengeMode === 'normal' ? 'Tắt 1 chạm · Hoãn 5p' : 'Giải câu tắt chuông'}
                    </span>
                  </div>
                  <div style={{ fontSize: '0.88rem', fontWeight: 600 }}>{al.label}</div>
                  <div style={{ fontSize: '0.78rem', color: 'var(--ink-muted)' }}>
                    {formatWeekdaysCompact(al.weekdays)}
                  </div>
                </div>

                <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
                  <input
                    type="checkbox"
                    aria-label={`Bật tắt chuông ${al.localTime}`}
                    checked={al.enabled}
                    onChange={(e) => void onToggleAlarmEnabled(al, e.target.checked)}
                  />
                  <button
                    type="button"
                    className="btn btn-secondary btn-compact"
                    onClick={() => onOpenAlarmEditor({ existing: al })}
                  >
                    Sửa
                  </button>
                </div>
              </div>
            ))}
          </div>
        )}
      </section>

      {/* 7. Lịch tuần 7 ngày & Việc hôm nay */}
      <section className="card" aria-label="Thời khóa biểu tuần và việc hôm nay">
        <div className="row-between" style={{ marginBottom: 10, flexWrap: 'wrap', gap: 8 }}>
          <strong style={{ fontSize: '1.02rem' }}>Lịch tuần &amp; Việc học hôm nay</strong>
          {!isGuestLocalMode && (
            <label className="btn btn-secondary btn-compact" style={{ cursor: 'pointer' }}>
              {scanningTkb ? 'Đang đọc ảnh TKB...' : 'Đọc ảnh TKB'}
              <input
                type="file"
                accept="image/*"
                style={{ display: 'none' }}
                disabled={scanningTkb}
                onChange={handleScanTkbPhoto}
              />
            </label>
          )}
        </div>

        {previewOcrSlots && (
          <div className="sub-box-amber" style={{ marginBottom: 10 }}>
            <strong>Đã nhận diện {previewOcrSlots.length} tiết học từ ảnh:</strong>
            <div style={{ fontSize: '0.84rem', margin: '6px 0' }}>
              {previewOcrSlots
                .slice(0, 6)
                .map((s) => `${WEEKDAY_SHORT[s.weekday]}: ${getSubjectLabelVi(s.subjectCode)}`)
                .join(' · ')}
            </div>
            <div style={{ display: 'flex', gap: 8 }}>
              <button
                type="button"
                className="btn btn-primary btn-compact"
                onClick={async () => {
                  const saved = await iosApi.saveTimetable(previewOcrSlots);
                  setSlots(saved);
                  setPreviewOcrSlots(null);
                  soundEngine.playSuccessChime();
                }}
              >
                Xác nhận &amp; Lưu TKB
              </button>
              <button
                type="button"
                className="btn btn-ghost btn-compact"
                onClick={() => setPreviewOcrSlots(null)}
              >
                Hủy
              </button>
            </div>
          </div>
        )}

        <div className="weekday-row" style={{ marginBottom: 10 }}>
          {[1, 2, 3, 4, 5, 6, 7].map((d) => (
            <button
              key={d}
              type="button"
              className={`day-chip ${selectedDay === d ? 'day-chip-active' : ''}`}
              onClick={() => setSelectedDay(d)}
            >
              {WEEKDAY_SHORT[d]}
            </button>
          ))}
        </div>

        <form onSubmit={handleAddQuickSchedule} style={{ marginBottom: 10 }}>
          <div style={{ display: 'flex', gap: 8, marginBottom: 6 }}>
            <input
              type="text"
              className="input-field"
              placeholder="Thêm nhanh (VD: 19:30 Học thêm Vật lí)"
              value={quickTaskInput}
              onChange={(e) => setQuickTaskInput(e.target.value)}
            />
            <button type="submit" className="btn btn-primary btn-compact">
              Thêm
            </button>
          </div>
          {!isGuestLocalMode && (
            <label style={{ display: 'inline-flex', alignItems: 'center', gap: 6, fontSize: '0.8rem', color: 'var(--ink-muted)' }}>
              <input
                type="checkbox"
                checked={autoRingOnTask}
                onChange={(e) => setAutoRingOnTask(e.target.checked)}
              />
              <span>Tự bật chuông khi đến giờ học vừa nhập</span>
            </label>
          )}
        </form>

        {!isGuestLocalMode && (
          <div style={{ display: 'flex', flexWrap: 'wrap', gap: 6, marginBottom: 10 }}>
            {ALL_THPT_SUBJECTS.map((s) => (
              <button
                key={s.code}
                type="button"
                className="btn btn-ghost btn-compact"
                style={{ minHeight: 28, padding: '2px 8px', fontSize: '0.8rem' }}
                onClick={async () => {
                  const nextPos = daySlots.length + 1;
                  const nextSlots = [
                    ...slots,
                    {
                      weekday: selectedDay,
                      subjectCode: s.code,
                      topicId: s.defaultTopics[0]?.topicId || '',
                      position: nextPos,
                    },
                  ];
                  setSlots(nextSlots);
                  await iosApi.saveTimetable(nextSlots).catch(() => undefined);
                }}
              >
                + Tiết {s.shortVi}
              </button>
            ))}
          </div>
        )}

        {daySlots.length === 0 && dayTodos.length === 0 ? (
          <div className="sub-box-soft" style={{ fontSize: '0.85rem', color: 'var(--ink-muted)', marginBottom: 0 }}>
            Chưa có tiết học hoặc việc cần làm trong ngày {WEEKDAY_SHORT[selectedDay]}.
          </div>
        ) : (
          <div style={{ display: 'grid', gap: 6 }}>
            {daySlots.map((sl, idx) => (
              <div
                key={`slot_${sl.weekday}_${sl.position}_${idx}`}
                className="sub-box-soft"
                style={{
                  marginBottom: 0,
                  display: 'flex',
                  justifyContent: 'space-between',
                  alignItems: 'center',
                }}
              >
                <span>
                  <strong>Tiết {sl.position}:</strong> {getSubjectLabelVi(sl.subjectCode)}
                </span>
                <button
                  type="button"
                  className="btn btn-ghost btn-compact"
                  onClick={async () => {
                    const filtered = slots.filter((x) => x !== sl);
                    setSlots(filtered);
                    await iosApi.saveTimetable(filtered).catch(() => undefined);
                  }}
                >
                  Xóa
                </button>
              </div>
            ))}

            {dayTodos.map((td) => (
              <div
                key={td.id}
                className="sub-box-soft"
                style={{
                  marginBottom: 0,
                  display: 'flex',
                  justifyContent: 'space-between',
                  alignItems: 'center',
                }}
              >
                <label style={{ display: 'flex', alignItems: 'center', gap: 8, cursor: 'pointer' }}>
                  <input
                    type="checkbox"
                    checked={td.done}
                    onChange={() =>
                      persistTodos(
                        dailyTodos.map((x) => (x.id === td.id ? { ...x, done: !x.done } : x))
                      )
                    }
                  />
                  <span style={{ textDecoration: td.done ? 'line-through' : 'none' }}>
                    <strong>{td.timeHhMm}</strong> · {td.title}
                  </span>
                </label>
                <button
                  type="button"
                  className="btn btn-ghost btn-compact"
                  onClick={() => persistTodos(dailyTodos.filter((x) => x.id !== td.id))}
                >
                  Xóa
                </button>
              </div>
            ))}
          </div>
        )}
      </section>
    </div>
  );
};
