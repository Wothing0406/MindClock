import React, { useEffect, useMemo, useRef, useState } from 'react';
import { iosApi } from '../lib/apiClient';
import {
  ALL_THPT_SUBJECTS,
  ConfirmedStudyPlan,
  getSubjectLabelVi,
  saveConfirmedStudyPlan,
} from '../lib/catalog';
import {
  detectIosEnvironment,
  launchShortcutWithPermissionGuard,
} from '../lib/iosBridge';
import {
  isSignedIcloudShortcutUrl,
  openIosCalendarSync,
  ShortcutQuickAction,
} from '../lib/shortcutCatalog';
import { soundEngine } from '../lib/soundEngine';
import { MathText } from './MathText';
import {
  AdaptiveProfileResponse,
  AlarmChallengeMode,
  AlarmItem,
  ExamMatrixItem,
  HubData,
  LearningSummaryView,
  ProgressSummarySnapshot,
  SharedWalletSnapshot,
  StudentUser,
  TimetableSlotItem,
} from '../types';
import { loadStoredMistakes } from '../lib/offlineStore';
import { MasteryReadinessCard } from './MasteryReadinessCard';
import { NpcCompanionStrip } from './NpcCompanionStrip';
import { ShortcutHubCard } from './ShortcutHubCard';
import { ShareMilestoneCardModal } from './ShareMilestoneCardModal';
import { StreakFlameBanner } from './StreakFlameBanner';
import { TodayFocusRoadmapCard } from './TodayFocusRoadmapCard';
import { TodayMiniWidgetCard } from './TodayMiniWidgetCard';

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
  groupCount?: number;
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
    subTab?: 'exam' | 'matrix' | 'tutor' | 'advisors';
    subjectCode?: string;
    questionCount?: number;
    timedExam?: boolean;
    repairMistakes?: boolean;
  }) => void;
  onOpenGroupsModal: () => void;
  onOpenOnboardingPlan: () => void;
  onSwitchToCafeTab: () => void;
  onTriggerQuickAction?: (action: ShortcutQuickAction) => void;
  onPreviewAlarmRing?: (alarm: AlarmItem) => void;
  wakeGraceEndsAt?: number | null;
  onMorningMicroQuizSolved?: () => void;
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
const LIGHT_DAY_KEY_PREFIX = 'mc_light_day_v1_';

const LiveClockDisplay: React.FC<{ alarms: AlarmItem[] }> = ({ alarms }) => {
  const [tickNow, setTickNow] = useState<Date>(() => new Date());
  useEffect(() => {
    const t = window.setInterval(() => setTickNow(new Date()), 1000);
    return () => window.clearInterval(t);
  }, []);
  const hh = String(tickNow.getHours()).padStart(2, '0');
  const mm = String(tickNow.getMinutes()).padStart(2, '0');
  const ss = String(tickNow.getSeconds()).padStart(2, '0');
  const dateLabelVi = `${WEEKDAY_FULL_VI[tickNow.getDay()]}, ${String(tickNow.getDate()).padStart(2, '0')}/${String(tickNow.getMonth() + 1).padStart(2, '0')}`;
  return (
    <div>
      <div style={{ fontSize: '0.84rem', color: 'var(--ink-muted)', fontWeight: 700 }}>
        {dateLabelVi}
      </div>
      <div style={{ display: 'flex', alignItems: 'baseline', gap: 4 }}>
        <span className="alarm-time-large" style={{ fontSize: '2.35rem' }}>
          {hh}:{mm}
        </span>
        <span style={{ fontSize: '1.1rem', fontWeight: 700, color: 'var(--green-main)' }}>
          :{ss}
        </span>
      </div>
      <div style={{ fontSize: '0.84rem', color: 'var(--green-main)', fontWeight: 700 }}>
        {computeNextAlarmCountdownVi(alarms, tickNow)}
      </div>
    </div>
  );
};

interface LocalDailyTodo {
  id: string;
  weekday: number;
  timeHhMm: string;
  title: string;
  done: boolean;
}

function inferSubjectCodeFromText(rawText: string): string {
  const lower = rawText.toLowerCase();
  if (lower.includes('toán') || lower.includes('toan')) return 'TOAN';
  if (lower.includes('lý') || lower.includes('lí') || lower.includes('vat_ly')) return 'VAT_LY';
  if (lower.includes('hóa') || lower.includes('hoá') || lower.includes('hoa')) return 'HOA_HOC';
  if (lower.includes('anh') || lower.includes('english')) return 'TIENG_ANH';
  if (lower.includes('văn') || lower.includes('van')) return 'NGU_VAN';
  if (lower.includes('sinh')) return 'SINH_HOC';
  if (lower.includes('sử') || lower.includes('su')) return 'LICH_SU';
  if (lower.includes('địa') || lower.includes('dia')) return 'DIA_LY';
  if (lower.includes('tin')) return 'TIN_HOC';
  if (
    lower.includes('nông nghiệp') ||
    lower.includes('trồng trọt') ||
    lower.includes('chăn nuôi') ||
    lower.includes('lâm nghiệp') ||
    lower.includes('thủy sản')
  ) {
    return 'CONG_NGHE_NN';
  }
  if (lower.includes('công nghệ') || lower.includes('cơ khí') || lower.includes('điện tử')) {
    return 'CONG_NGHE_CN';
  }
  if (lower.includes('kinh tế') || lower.includes('pháp luật') || lower.includes('gdkt')) {
    return 'GDKT_PL';
  }
  return 'TOAN';
}

export function parseMultiLineScheduleText(
  rawText: string,
  defaultWeekday: number
): Array<{ weekday: number; timeHhMm: string; subjectCode: string; title: string }> {
  const results: Array<{ weekday: number; timeHhMm: string; subjectCode: string; title: string }> = [];
  const trimmed = rawText.trim();
  if (!trimmed) return results;

  if (trimmed.startsWith('[') || trimmed.startsWith('{')) {
    try {
      const parsed = JSON.parse(trimmed) as
        | Array<Record<string, unknown>>
        | { slots?: Array<Record<string, unknown>> };
      const arr = Array.isArray(parsed) ? parsed : Array.isArray(parsed.slots) ? parsed.slots : [];
      for (const item of arr) {
        const w = Math.min(7, Math.max(1, Number(item.weekday ?? defaultWeekday)));
        const pos = Math.min(12, Math.max(1, Number(item.position ?? 1)));
        const mins = 420 + (pos - 1) * 50;
        const hh = String(Math.floor(mins / 60)).padStart(2, '0');
        const mm = String(mins % 60).padStart(2, '0');
        const rawTitle = String(item.title || item.subjectCode || 'Toán');
        const code = inferSubjectCodeFromText(rawTitle);
        results.push({
          weekday: w,
          timeHhMm: `${hh}:${mm}`,
          subjectCode: code,
          title: getSubjectLabelVi(code),
        });
      }
      if (results.length > 0) return results;
    } catch {
      // fall through to line parser
    }
  }

  let activeDay = Math.min(7, Math.max(1, defaultWeekday));
  const lines = trimmed.split(/[\r\n;]+/);
  for (const line of lines) {
    let clean = line.trim();
    if (!clean) continue;
    const dayMatch = clean.match(/^(?:thứ\s*([2-7])|t([2-7])|chủ\s*nhật|cn)\s*[:\-–,]?\s*(.*)$/i);
    if (dayMatch) {
      const numStr = dayMatch[1] || dayMatch[2];
      activeDay = numStr ? Number(numStr) : 7;
      clean = (dayMatch[3] || '').trim();
      if (!clean) continue;
    }
    const chunks = clean.split(',');
    chunks.forEach((rawChunk, idx) => {
      const item = rawChunk.trim();
      if (!item) return;
      const tm = item.match(/^(\d{1,2})[:hH](\d{0,2})\s*[-–:]?\s*(.+)$/);
      let hhmm = `${String(7 + idx).padStart(2, '0')}:00`;
      let title = item;
      if (tm && tm[3]?.trim()) {
        const h = Math.min(23, Math.max(0, Number(tm[1])));
        const m = Math.min(59, Math.max(0, Number(tm[2] || '0')));
        hhmm = `${String(h).padStart(2, '0')}:${String(m).padStart(2, '0')}`;
        title = tm[3].trim();
      }
      results.push({
        weekday: activeDay,
        timeHhMm: hhmm,
        subjectCode: inferSubjectCodeFromText(title),
        title,
      });
    });
  }
  return results;
}

const SCHOOL_SLOT_TIMES: Record<number, { session: 'Sáng' | 'Chiều'; label: string; start: string; end: string }> = {
  1: { session: 'Sáng', label: 'S1', start: '07:00', end: '07:45' },
  2: { session: 'Sáng', label: 'S2', start: '07:50', end: '08:35' },
  3: { session: 'Sáng', label: 'S3', start: '08:40', end: '09:25' },
  4: { session: 'Sáng', label: 'S4', start: '09:40', end: '10:25' },
  5: { session: 'Sáng', label: 'S5', start: '10:30', end: '11:15' },
  6: { session: 'Chiều', label: 'C1', start: '13:00', end: '13:45' },
  7: { session: 'Chiều', label: 'C2', start: '13:50', end: '14:35' },
  8: { session: 'Chiều', label: 'C3', start: '14:40', end: '15:25' },
  9: { session: 'Chiều', label: 'C4', start: '15:40', end: '16:25' },
  10: { session: 'Chiều', label: 'C5', start: '16:30', end: '17:15' },
};

function getSchoolSlotMeta(position: number) {
  const p = Math.max(1, Math.min(10, Math.round(position || 1)));
  return SCHOOL_SLOT_TIMES[p] || { session: p >= 6 ? 'Chiều' : 'Sáng', label: `T${p}`, start: p >= 6 ? '13:00' : '07:00', end: p >= 6 ? '13:45' : '07:45' };
}

function formatWeekdaysCompact(days: number[]): string {
  if (!days || days.length === 7) return 'Mỗi ngày';
  if (days.length === 5 && [1, 2, 3, 4, 5].every((d) => days.includes(d))) return 'Thứ 2 – Thứ 6';
  return days.map((d) => WEEKDAY_SHORT[d] || `T${d}`).join(', ');
}

function computeNextAlarmCountdownVi(alarms: AlarmItem[], now: Date): string {
  const enabled = alarms.filter((a) => a.enabled);
  if (enabled.length === 0) return 'Chưa bật báo thức';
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
  groupCount,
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
  onTriggerQuickAction,
  onPreviewAlarmRing,
  wakeGraceEndsAt,
  onMorningMicroQuizSolved,
  onRefreshHub,
}) => {
  const env = detectIosEnvironment();
  const [now] = useState<Date>(() => new Date());
  const weeklyScheduleSectionRef = useRef<HTMLElement | null>(null);
  const [scrollScheduleNonce, setScrollScheduleNonce] = useState<number>(0);
  useEffect(() => {
    if (scrollScheduleNonce === 0) return;
    weeklyScheduleSectionRef.current?.scrollIntoView({ behavior: 'smooth', block: 'start' });
  }, [scrollScheduleNonce]);
  const [buyingKey, setBuyingKey] = useState<string | null>(null);
  const [activeMatrixCard, setActiveMatrixCard] = useState<ExamMatrixItem | null>(null);

  useEffect(() => {
    if (isGuestLocalMode) {
      setActiveMatrixCard(null);
      return;
    }
    let cancelled = false;
    const pick = (list: ExamMatrixItem[]) =>
      list.find((m) => m.status === 'active' && m.cells.length > 0) || null;
    iosApi
      .fetchExamMatricesVault('personal')
      .then(async (pList) => {
        const hit = pick(pList);
        if (hit) {
          if (!cancelled) setActiveMatrixCard(hit);
          return;
        }
        const gList = await iosApi.fetchExamMatricesVault('group').catch(() => []);
        if (!cancelled) setActiveMatrixCard(pick(gList));
      })
      .catch(() => undefined);
    return () => {
      cancelled = true;
    };
  }, [isGuestLocalMode, user.userId]);
  const [recoveringStreak, setRecoveringStreak] = useState<boolean>(false);
  const [questModal, setQuestModal] = useState<{
    questToken: string;
    restoredDate: string;
    questions: Array<{
      questionId: string;
      subjectCode: string;
      prompt: string;
      hintVi?: string;
      questionFormat: string;
      options: string[];
    }>;
  } | null>(null);
  const [questAnswers, setQuestAnswers] = useState<Record<string, string>>({});
  const [questErrorVi, setQuestErrorVi] = useState<string | null>(null);
  const [showAllShortcuts, setShowAllShortcuts] = useState<boolean>(false);
  const [showWeeklySchedule, setShowWeeklySchedule] = useState<boolean>(false);
  const [walletNoticeVi, setWalletNoticeVi] = useState<string | null>(null);
  const todayKeyStr = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}-${String(now.getDate()).padStart(2, '0')}`;
  const [isLightDay, setIsLightDay] = useState<boolean>(() => {
    try {
      return localStorage.getItem(`${LIGHT_DAY_KEY_PREFIX}${user.userId}`) === todayKeyStr;
    } catch {
      return false;
    }
  });
  const [learningStat, setLearningStat] = useState<LearningSummaryView>({
    totalQuestions: 0,
    accuracyPercent: 0,
  });
  const [weakTopics, setWeakTopics] = useState<string[]>([]);
  const [microQuiz, setMicroQuiz] = useState<{
    questionId: string;
    subjectCode: string;
    tier: number;
    tierLabelVi: string;
    knowledgeKind?: string;
    knowledgeKindLabelVi?: string;
    completedToday: boolean;
    prompt: string;
    options: string[];
    hintVi: string;
  } | null>(null);
  const [microQuizFeedbackVi, setMicroQuizFeedbackVi] = useState<string | null>(null);
  const [microQuizBusy, setMicroQuizBusy] = useState<boolean>(false);
  const [shareCardOpen, setShareCardOpen] = useState<boolean>(false);
  const [adaptiveProfile, setAdaptiveProfile] = useState<AdaptiveProfileResponse | null>(null);

  // Lịch tuần & Việc hôm nay
  const todayIsoWeekday = now.getDay() === 0 ? 7 : now.getDay();
  const [selectedDay, setSelectedDay] = useState<number>(todayIsoWeekday);
  const [slots, setSlots] = useState<TimetableSlotItem[]>([]);
  const [previewOcrSlots, setPreviewOcrSlots] = useState<TimetableSlotItem[] | null>(null);
  const [scanningTkb, setScanningTkb] = useState(false);
  const [showBulkPasteBox, setShowBulkPasteBox] = useState(false);
  const [showImportTools, setShowImportTools] = useState(false);
  const [quickPickTime, setQuickPickTime] = useState('19:30');
  const [bulkScheduleText, setBulkScheduleText] = useState('');
  const [quickTaskInput, setQuickTaskInput] = useState('');
  const [autoRingOnTask, setAutoRingOnTask] = useState(false);
  const [dailyTodos, setDailyTodos] = useState<LocalDailyTodo[]>(() => {
    try {
      const raw = localStorage.getItem(`${DAILY_TASKS_KEY_PREFIX}${user.userId}`);
      return raw ? (JSON.parse(raw) as LocalDailyTodo[]) : [];
    } catch {
      return [];
    }
  });

  const toggleLightDayMode = () => {
    const next = !isLightDay;
    setIsLightDay(next);
    try {
      if (next) {
        localStorage.setItem(`${LIGHT_DAY_KEY_PREFIX}${user.userId}`, todayKeyStr);
      } else {
        localStorage.removeItem(`${LIGHT_DAY_KEY_PREFIX}${user.userId}`);
      }
    } catch {
      // ignore
    }
    setWalletNoticeVi(
      next
        ? 'Đã bật Ngày nhẹ 2 phút — hôm nay chỉ cần giải 1 câu giữ lửa, không ép ngồi lâu.'
        : 'Đã tắt Ngày nhẹ — quay lại lộ trình 3 bước đầy đủ.'
    );
  };

  const handleRecoverStreak = async (mode: 'shield' | 'quest') => {
    if (isGuestLocalMode || recoveringStreak) return;
    if (mode === 'quest') {
      setRecoveringStreak(true);
      setQuestErrorVi(null);
      try {
        const quest = await iosApi.startStreakRecoverQuest();
        setQuestAnswers({});
        setQuestModal(quest);
      } catch (err) {
        setWalletNoticeVi(err instanceof Error ? err.message : 'Chưa mở được 3 câu cứu chuỗi lúc này.');
      } finally {
        setRecoveringStreak(false);
      }
      return;
    }
    setRecoveringStreak(true);
    try {
      const res = await iosApi.recoverYesterdayStreak('shield');
      soundEngine.playRewardChime('correct');
      if (res.wallet) onWalletUpdated(res.wallet);
      setWalletNoticeVi(res.messageVi || 'Đã dùng 1 Khiên nối lại chuỗi hôm qua!');
      await onRefreshHub();
    } catch (err) {
      setWalletNoticeVi(err instanceof Error ? err.message : 'Chưa dùng được Khiên lúc này.');
    } finally {
      setRecoveringStreak(false);
    }
  };

  const handleSubmitRecoverQuest = async () => {
    if (!questModal || recoveringStreak) return;
    const missing = questModal.questions.some((q) => !(questAnswers[q.questionId] || '').trim());
    if (missing) {
      setQuestErrorVi('Vui lòng trả lời đủ 3 câu trước khi nộp.');
      return;
    }
    setRecoveringStreak(true);
    setQuestErrorVi(null);
    try {
      const res = await iosApi.recoverYesterdayStreak('quest', {
        questToken: questModal.questToken,
        answers: questModal.questions.map((q) => ({
          questionId: q.questionId,
          answer: (questAnswers[q.questionId] || '').trim(),
        })),
      });
      soundEngine.playRewardChime('correct');
      if (res.wallet) onWalletUpdated(res.wallet);
      setQuestModal(null);
      setWalletNoticeVi(res.messageVi || 'Đã nối lại chuỗi ngày thành công!');
      await onRefreshHub();
    } catch (err) {
      setQuestErrorVi(err instanceof Error ? err.message : 'Chưa đúng hết 3 câu, kiểm tra lại nhé.');
    } finally {
      setRecoveringStreak(false);
    }
  };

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
    iosApi
      .fetchMorningMicroQuiz()
      .then((q) => setMicroQuiz(q))
      .catch(() => undefined);
  }, [isGuestLocalMode, user.userId]);

  const allAlarms = isGuestLocalMode ? localAlarms : hub?.alarms || [];

  const { primaryMorningAlarm, secondaryAlarms } = useMemo(() => {
    const sorted = allAlarms.toSorted((a, b) => a.localTime.localeCompare(b.localTime));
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
  const bestStreakDays = progress?.bestStreak ?? 0;
  const todaySparkDone = Boolean(progress?.todayCompleted);
  const focusSubjectCode =
    confirmedPlan?.items.find((it) => !it.completedToday)?.subjectCode ||
    slots.find((s) => s.weekday === todayIsoWeekday)?.subjectCode ||
    primaryMorningAlarm?.subjectCode ||
    user.selectedSubjects?.[0] ||
    'TOAN';

  useEffect(() => {
    if (isGuestLocalMode) return;
    let cancelled = false;
    iosApi
      .fetchSubjectLearningProfile(focusSubjectCode, user.gradeBand || 'Lớp 12')
      .then((prof) => {
        if (!cancelled) {
          setWeakTopics(Array.isArray(prof.weakTopics) ? prof.weakTopics : []);
        }
      })
      .catch(() => undefined);
    return () => {
      cancelled = true;
    };
  }, [isGuestLocalMode, user.userId, focusSubjectCode]);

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

  const applyImportedScheduleItems = async (
    items: Array<{ weekday: number; timeHhMm: string; subjectCode: string; title: string }>
  ) => {
    if (items.length === 0) return;
    const addedTodos: LocalDailyTodo[] = items.map((it, idx) => ({
      id: `todo_${Date.now()}_${idx}`,
      weekday: it.weekday,
      timeHhMm: it.timeHhMm,
      title: it.title,
      done: false,
    }));
    persistTodos([...dailyTodos, ...addedTodos]);

    if (!isGuestLocalMode) {
      // KHÔNG ghi đúp lịch học ở nhà (19:30 Ôn Vật lí) vào PUT /v1/timetable (thời khóa biểu theo tiết trường),
      // tránh biến buổi tối thành "Tiết 1" lúc 07:00 và làm sai gợi ý giờ báo thức sáng.
      if (autoRingOnTask) {
        for (const it of items.slice(0, 4)) {
          await iosApi
            .createAlarm(
              {
                localTime: it.timeHhMm,
                weekdays: [it.weekday],
                enabled: true,
                label: `Hẹn học: ${it.title}`,
                subjectCode: it.subjectCode,
                challengeMode: 'short_review',
              },
              `todo_alarm_${Date.now()}_${Math.random().toString(36).slice(2, 6)}`
            )
            .catch(() => undefined);
        }
        await onRefreshHub();
      }
    }
    soundEngine.playSuccessChime();
    setWalletNoticeVi(`Đã thêm ${items.length} lịch học vào tuần của bạn.`);
  };

  const handleAddQuickSchedule = async (e: React.FormEvent) => {
    e.preventDefault();
    const raw = quickTaskInput.trim();
    if (!raw) return;
    soundEngine.playUiTap();
    setQuickTaskInput('');
    if (raw.includes(',') || /^(thứ|t[2-7]|cn)/i.test(raw)) {
      const batch = parseMultiLineScheduleText(raw, selectedDay);
      await applyImportedScheduleItems(batch);
      return;
    }
    const matchTime = raw.match(/^([01]?\d|2[0-3])[:h]([0-5]\d)\s+(.+)$/i);
    const parsedTime = matchTime
      ? `${String(Number(matchTime[1])).padStart(2, '0')}:${matchTime[2]}`
      : '19:30';
    const parsedTitle = matchTime ? matchTime[3].trim() : raw;
    await applyImportedScheduleItems([
      {
        weekday: selectedDay,
        timeHhMm: parsedTime,
        subjectCode: inferSubjectCodeFromText(parsedTitle),
        title: parsedTitle,
      },
    ]);
  };

  const handleImportScheduleFile = (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (!file) return;
    const reader = new FileReader();
    reader.onload = async () => {
      const content = String(reader.result || '');
      const parsed = parseMultiLineScheduleText(content, selectedDay);
      if (parsed.length > 0) {
        await applyImportedScheduleItems(parsed);
      } else {
        setWalletNoticeVi('Chưa đọc được dòng lịch nào trong tệp.');
      }
    };
    reader.readAsText(file);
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
          setWalletNoticeVi('Chưa nhận diện được tiết học trong ảnh.');
        }
      } catch (err) {
        setWalletNoticeVi(err instanceof Error ? err.message : 'Chưa đọc được ảnh lịch học.');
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
  const effectiveGroupCount = groupCount ?? hub?.groups?.length ?? 0;
  const planTotalCount = confirmedPlan?.items?.length ?? 0;
  const planDoneCount = confirmedPlan?.items?.filter((it) => it.completedToday).length ?? 0;
  const todayTodoList = dailyTodos.filter((t) => t.weekday === todayIsoWeekday);
  const totalTodayTasks = planTotalCount + todayTodoList.length;
  const completedTodayTasks =
    planDoneCount + todayTodoList.filter((t) => t.done).length;

  return (
    <div style={{ display: 'grid', gap: 14, paddingBottom: 28 }}>
      {actionBannerVi && (
        <div className="notice-banner notice-ok">
          <span>{actionBannerVi}</span>
        </div>
      )}
      {walletNoticeVi && (
        <div className="notice-banner notice-ok mc-reward-pop">
          <span>{walletNoticeVi}</span>
        </div>
      )}

      {/* 0. Bảng nhanh hôm nay (gọn gàng, 1 chạm vào bàn học & Thẻ 9:16) */}
      <TodayMiniWidgetCard
        alarms={allAlarms}
        streakDays={streakDays}
        todayCompleted={todaySparkDone}
        completedTasks={completedTodayTasks}
        totalTasks={totalTodayTasks}
        onEnterStudyDesk={onSwitchToCafeTab}
        onOpenShareCard={() => setShareCardOpen(true)}
      />

      {/* 0b. Nhân vật đồng hành quán học (1 nhân vật duy nhất nói mỗi lượt) */}
      <NpcCompanionStrip
        subjectCode={focusSubjectCode}
        trigger="today_open"
        isGuestLocalMode={isGuestLocalMode}
        onAction={(actionKey) => {
          if (actionKey === 'open_groups') {
            onOpenGroupsModal();
          } else if (actionKey === 'open_weak_topic') {
            onOpenPracticeModal({
              subTab: 'exam',
              subjectCode: focusSubjectCode,
              repairMistakes: mistakes.length > 0,
              questionCount: 6,
            });
          } else if (actionKey === 'open_practice') {
            onOpenPracticeModal({
              subTab: 'exam',
              subjectCode: focusSubjectCode,
              questionCount: 6,
            });
          } else {
            onSwitchToCafeTab();
          }
        }}
      />

      {/* 0c. Độ vững kiến thức & mức thử thách */}
      <MasteryReadinessCard
        subjectCode={focusSubjectCode}
        isGuestLocalMode={isGuestLocalMode}
        onProfileLoaded={setAdaptiveProfile}
        onPracticeWeakTopic={(subj) =>
          onOpenPracticeModal({
            subTab: 'exam',
            subjectCode: subj,
            repairMistakes: mistakes.length > 0,
            questionCount: 6,
          })
        }
      />

      {/* 1. Lời mời hẹn học nhóm đang chờ nhận */}
      {(hub?.incomingStudyPacts?.length || 0) > 0 && (
        <section className="card" style={{ borderColor: 'var(--amber-main)', borderWidth: 2, marginBottom: 0 }}>
          <div className="row-between" style={{ flexWrap: 'wrap', gap: 8 }}>
            <div>
              <span className="pill pill-amber">Bạn bè rủ học chung</span>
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
              Nhận kèo ngay
            </button>
          </div>
        </section>
      )}

      {/* 2. Thẻ Ngọn Lửa Giữ Chuỗi 4 trạng thái cảm xúc + Cứu chuỗi 24h */}
      <StreakFlameBanner
        streakDays={streakDays}
        bestStreakDays={bestStreakDays}
        streakShields={shields}
        shieldCostCoins={shieldCost}
        cafeCoins={coins}
        buying={buyingKey === 'streak_shield'}
        recovering={recoveringStreak}
        isGuestLocalMode={isGuestLocalMode}
        todayCompleted={progress?.todayCompleted}
        streakState={progress?.streakState}
        lostStreakDays={progress?.lostStreakDays}
        canRecoverWithShield={progress?.canRecoverWithShield}
        canRecoverWithQuest={progress?.canRecoverWithQuest}
        recentDays={progress?.recentDays}
        onBuyShield={() => void handleBuyItem('streak_shield')}
        onRecoverStreak={(mode) => void handleRecoverStreak(mode)}
        onSparkToday={() => {
          if (primaryMorningAlarm) {
            onStartWakeChallengeNow(primaryMorningAlarm.alarmId, primaryMorningAlarm.subjectCode);
          } else {
            onOpenAlarmEditor({
              defaultMode: 'short_review',
              defaultTime: '06:00',
              defaultLabel: 'Báo thức Sáng Chính',
            });
          }
        }}
      />

      {activeMatrixCard && (
        <section className="card" style={{ marginBottom: 0 }} aria-label="Ma trận đang ôn">
          <div className="row-between" style={{ gap: 8, flexWrap: 'wrap', marginBottom: 6 }}>
            <div style={{ minWidth: 0 }}>
              <div style={{ fontSize: '0.78rem', color: 'var(--ink-muted)', fontWeight: 700 }}>
                Ma trận đang ôn · {activeMatrixCard.subjectLabelVi}
              </div>
              <strong
                style={{
                  display: 'block',
                  overflow: 'hidden',
                  textOverflow: 'ellipsis',
                  whiteSpace: 'nowrap',
                }}
              >
                {activeMatrixCard.titleVi}
              </strong>
            </div>
            <button
              type="button"
              className="btn btn-primary btn-compact"
              onClick={() =>
                onOpenPracticeModal({
                  subTab: 'matrix',
                  subjectCode: activeMatrixCard.subjectCode,
                })
              }
            >
              Ôn tiếp
            </button>
          </div>
          {activeMatrixCard.bossTotalHp > 0 && (
            <>
              <div
                style={{
                  height: 8,
                  borderRadius: 6,
                  background: '#e5e7eb',
                  overflow: 'hidden',
                  marginBottom: 4,
                }}
              >
                <div
                  style={{
                    width: `${Math.max(0, Math.min(100, Math.round((activeMatrixCard.bossRemainingHp / activeMatrixCard.bossTotalHp) * 100)))}%`,
                    height: '100%',
                    background: activeMatrixCard.bossRemainingHp > 0 ? '#126f73' : '#15803d',
                  }}
                />
              </div>
              <div className="muted-sm" style={{ fontSize: '0.8rem' }}>
                Giáp còn: {activeMatrixCard.bossRemainingHp}/{activeMatrixCard.bossTotalHp}
                {activeMatrixCard.examDate ? ` · Thi: ${activeMatrixCard.examDate}` : ''}
              </div>
            </>
          )}
        </section>
      )}

      {/* 2a. Khung Đầu Trang: Hôm nay Sáng / Chiều / Tối (đồng bộ sau reload) */}
      <section className="card mc-enter" aria-label="Lịch hôm nay Sáng Chiều Tối" style={{ marginBottom: 0 }}>
        <div className="row-between" style={{ marginBottom: 8, flexWrap: 'wrap', gap: 6 }}>
          <strong style={{ fontSize: '0.98rem' }}>
            Hôm nay ({WEEKDAY_SHORT[todayIsoWeekday]}) · Sáng / Chiều / Tối
          </strong>
          <button
            type="button"
            className="btn btn-secondary btn-compact"
            onClick={() => {
              setShowWeeklySchedule(true);
              setScrollScheduleNonce((n) => n + 1);
            }}
          >
            Thêm lịch
          </button>
        </div>
        {(() => {
          const todayAlarms = allAlarms.filter((a) => a.enabled && (!a.weekdays?.length || a.weekdays.includes(todayIsoWeekday)));
          const todayTodos = dailyTodos.filter((t) => t.weekday === todayIsoWeekday);
          const todaySchool = slots.filter((s) => s.weekday === todayIsoWeekday);
          const buckets: Array<{ label: string; items: string[] }> = [
            { label: 'Sáng', items: [] },
            { label: 'Chiều', items: [] },
            { label: 'Tối', items: [] },
          ];
          const putTime = (hhmm: string, text: string) => {
            const h = Number((hhmm || '07:00').split(':')[0] || 7);
            const idx = h < 12 ? 0 : h < 18 ? 1 : 2;
            buckets[idx].items.push(`${hhmm} · ${text}`);
          };
          todayAlarms.forEach((a) => putTime(a.localTime, `[Báo thức] ${a.label || getSubjectLabelVi(a.subjectCode)}`));
          todayTodos.forEach((td) => putTime(td.timeHhMm, td.title));
          todaySchool.forEach((sl) => {
            const meta = getSchoolSlotMeta(sl.position);
            const bucketIdx = meta.session === 'Chiều' ? 1 : 0;
            buckets[bucketIdx].items.push(`${meta.start} (${meta.label}) · ${getSubjectLabelVi(sl.subjectCode)}`);
          });
          buckets.forEach((b) => b.items.sort((x, y) => x.localeCompare(y)));
          const total = buckets.reduce((acc, b) => acc + b.items.length, 0);
          if (total === 0) {
            return (
              <div style={{ fontSize: '0.84rem', color: 'var(--ink-muted)' }}>
                Chưa có lịch hôm nay. Bấm <strong>Thêm lịch</strong> hoặc gửi ảnh TKB để chia rõ Sáng · Chiều · Tối nhé.
              </div>
            );
          }
          return (
            <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(160px, 1fr))', gap: 8 }}>
              {buckets.map((b) => (
                <div key={b.label} className="sub-box-soft" style={{ marginBottom: 0 }}>
                  <div style={{ fontWeight: 700, fontSize: '0.92rem', color: 'var(--green-main)', marginBottom: 6 }}>
                    {b.label} ({b.items.length})
                  </div>
                  {b.items.length === 0 ? (
                    <div style={{ fontSize: '0.86rem', color: 'var(--ink-muted)' }}>Trống</div>
                  ) : (
                    <div style={{ display: 'grid', gap: 5, fontSize: '0.88rem', lineHeight: 1.38 }}>
                      {b.items.slice(0, 6).map((line, i) => (
                        <div key={i}>{line}</div>
                      ))}
                    </div>
                  )}
                </div>
              ))}
            </div>
          );
        })()}
      </section>

      {/* 2b. Lộ trình Việc Hôm Nay (3 bước gọn nhẹ + Ngày nhẹ 2 phút không ép buộc) */}
      <TodayFocusRoadmapCard
        hasPrimaryAlarm={Boolean(primaryMorningAlarm)}
        todaySparkDone={todaySparkDone}
        focusSubjectCode={focusSubjectCode}
        todayFocusMinutes={hub?.todayFocusMinutes ?? progress?.totalFocusMinutes ?? 0}
        hasActiveFocusShift={hub?.activeFocusShift?.state === 'running'}
        mistakeCount={mistakes.length}
        weakTopics={weakTopics}
        isLightDay={isLightDay}
        onToggleLightDay={toggleLightDayMode}
        onStep1Action={() => {
          if (primaryMorningAlarm) {
            onStartWakeChallengeNow(primaryMorningAlarm.alarmId, primaryMorningAlarm.subjectCode);
          } else {
            onOpenAlarmEditor({
              defaultMode: 'short_review',
              defaultTime: '06:00',
              defaultLabel: 'Báo thức Sáng Chính',
            });
          }
        }}
        onStep2FocusAction={onSwitchToCafeTab}
        onStep3PracticeAction={() => {
          if (mistakes.length > 0) {
            onOpenPracticeModal({
              subTab: 'exam',
              subjectCode: mistakes[0]?.subjectCode,
              repairMistakes: true,
            });
          } else {
            onOpenPracticeModal({
              subTab: 'exam',
              subjectCode: focusSubjectCode,
              questionCount: 6,
              timedExam: false,
            });
          }
        }}
      />

      {/* 2c. Câu sáng theo TKB (chỉ hiện khi người dùng đã đặt báo thức hoặc lịch học) */}
      {!isGuestLocalMode && microQuiz && (Boolean(primaryMorningAlarm) || slots.length > 0) && (
        <section className="card mc-enter" aria-label="Câu sáng theo TKB" style={{ marginBottom: 0 }}>
          <div className="row-between" style={{ marginBottom: 8, flexWrap: 'wrap', gap: 6 }}>
            <span className="pill pill-green">
              Môn đầu hôm nay · {getSubjectLabelVi(microQuiz.subjectCode)}
            </span>
            <div style={{ display: 'flex', gap: 6, alignItems: 'center', flexWrap: 'wrap' }}>
              {microQuiz.knowledgeKindLabelVi && (
                <span
                  className={`pill ${
                    microQuiz.knowledgeKind === 'theory'
                      ? 'pill-green'
                      : microQuiz.knowledgeKind === 'concept_trap'
                        ? 'pill-amber'
                        : 'pill-neutral'
                  }`}
                >
                  {microQuiz.knowledgeKindLabelVi}
                </span>
              )}
              <span className="pill pill-neutral">{microQuiz.tierLabelVi}</span>
              {wakeGraceEndsAt && !microQuiz.completedToday && (
                <span className="pill pill-amber">Đang tạm im 5p</span>
              )}
            </div>
          </div>

          {!microQuiz.completedToday ? (
            <>
              <div style={{ fontWeight: 700, fontSize: '0.95rem', marginBottom: 10 }}>
                <MathText text={microQuiz.prompt} />
              </div>
              <div style={{ display: 'grid', gap: 6 }}>
                {microQuiz.options.map((opt, idx) => (
                  <button
                    key={idx}
                    type="button"
                    className="btn btn-secondary btn-compact"
                    style={{ justifyContent: 'flex-start', textAlign: 'left' }}
                    disabled={microQuizBusy}
                    onClick={async () => {
                      setMicroQuizBusy(true);
                      setMicroQuizFeedbackVi(null);
                      try {
                        const res = await iosApi.submitMorningMicroQuiz(microQuiz.questionId, idx);
                        if (res.correct) {
                          soundEngine.playRewardChime('correct');
                          setMicroQuiz({ ...microQuiz, completedToday: true });
                          setMicroQuizFeedbackVi(res.messageVi);
                          onMorningMicroQuizSolved?.();
                        } else {
                          setMicroQuizFeedbackVi(res.hintVi || res.messageVi);
                        }
                      } catch (err) {
                        setMicroQuizFeedbackVi(
                          err instanceof Error ? err.message : 'Chưa gửi được đáp án lúc này.'
                        );
                      } finally {
                        setMicroQuizBusy(false);
                      }
                    }}
                  >
                    <MathText text={opt} />
                  </button>
                ))}
              </div>
              {microQuizFeedbackVi && (
                <div
                  className="mc-feedback-wrong"
                  style={{ marginTop: 8, fontSize: '0.85rem', color: 'var(--amber-main)', fontWeight: 700, borderRadius: 8, padding: '6px 10px' }}
                >
                  {microQuizFeedbackVi}
                </div>
              )}
            </>
          ) : (
            <div className="mc-feedback-correct" style={{ display: 'grid', gap: 10, borderRadius: 12 }}>
              <div className="row-between" style={{ flexWrap: 'wrap', gap: 8 }}>
                <span className="mc-reward-pop" style={{ fontWeight: 700, color: 'var(--green-main)' }}>
                  {microQuizFeedbackVi || 'Đã chốt câu sáng hôm nay (+5 XP)'}
                </span>
                <button
                  type="button"
                  className="btn btn-primary btn-compact"
                  onClick={() => setShareCardOpen(true)}
                >
                  Khoe thẻ
                </button>
              </div>
              <div className="sub-box-soft" style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', flexWrap: 'wrap', gap: 8, padding: '8px 10px' }}>
                <span style={{ fontSize: '0.84rem', fontWeight: 700 }}>Tối nay mấy giờ vào bàn?</span>
                <div style={{ display: 'flex', gap: 6 }}>
                  {['19:30', '20:00', '21:00'].map((t) => (
                    <button
                      key={t}
                      type="button"
                      className="btn btn-secondary btn-compact"
                      onClick={() =>
                        onOpenAlarmEditor({
                          defaultMode: 'normal',
                          defaultTime: t,
                          defaultLabel: 'Hẹn giờ vào bàn học tối',
                        })
                      }
                    >
                      {t}
                    </button>
                  ))}
                </div>
              </div>
            </div>
          )}
        </section>
      )}

      {/* 3. Đồng hồ sống (component lá độc lập 0 re-render cây cha), Vé Phá Chuông & Nút tắt vào Cafe */}
      <section className="card card-green mc-enter" aria-label="Giờ hiện tại" style={{ marginBottom: 0 }}>
        <div className="row-between" style={{ flexWrap: 'wrap', gap: 10 }}>
          <LiveClockDisplay alarms={allAlarms} />

          <div style={{ display: 'flex', flexWrap: 'wrap', gap: 8, alignItems: 'center' }}>
            {!isGuestLocalMode && (
              <>
                <span className="pill pill-neutral">
                  Vé Phá Chuông: {tickets}/{maxTickets}
                </span>
                {tickets < maxTickets && (
                  <button
                    type="button"
                    className="btn btn-secondary btn-compact"
                    disabled={buyingKey !== null || coins < ticketCost}
                    onClick={() => void handleBuyItem('break_ticket')}
                  >
                    Mua vé
                  </button>
                )}
              </>
            )}
            <button
              type="button"
              className="btn btn-secondary btn-compact"
              onClick={() => {
                soundEngine.playUiTap();
                setShowAllShortcuts((v) => !v);
              }}
            >
              {showAllShortcuts ? 'Ẩn phím tắt' : 'Phím tắt'}
            </button>
            <button
              type="button"
              className="btn btn-primary btn-compact"
              onClick={onSwitchToCafeTab}
            >
              {hub?.activeFocusShift?.state === 'running' ? 'Đang học tập trung' : 'Vào phòng học'}
            </button>
          </div>
        </div>

        {showAllShortcuts && (
          <div style={{ marginTop: 12 }}>
            <ShortcutHubCard
              env={env}
              shortcutConfig={hub?.shortcutConfig}
              userId={user.userId}
              onTriggerQuickAction={onTriggerQuickAction}
            />
          </div>
        )}
      </section>

      {/* 4. Kế hoạch học hôm nay đã xác nhận */}
      {confirmedPlan && confirmedPlan.items.length > 0 && (
        <section className="card" aria-label="Kế hoạch học tập hôm nay" style={{ marginBottom: 0 }}>
          <div className="row-between" style={{ marginBottom: 8 }}>
            <strong style={{ fontSize: '1rem' }}>Kế hoạch hôm nay</strong>
            <button
              type="button"
              className="btn btn-ghost btn-compact"
              onClick={onOpenOnboardingPlan}
            >
              Sửa lộ trình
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
                    <div style={{ fontSize: '0.86rem', color: 'var(--ink-muted)' }}>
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

      {/* 5. Báo thức Sáng Chính */}
      <section className="card card-green" aria-label="Báo thức Sáng Chính" style={{ marginBottom: 0 }}>
        <div className="row-between" style={{ marginBottom: 8, flexWrap: 'wrap', gap: 6 }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: 8, flexWrap: 'wrap' }}>
            <strong style={{ fontSize: '1.02rem' }}>Báo thức Sáng Chính</strong>
            <span className="pill pill-amber">Giữ Chuỗi · +30 Xu</span>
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
          <div className="row-between" style={{ flexWrap: 'wrap', gap: 12 }}>
            <div>
              <div className="alarm-time-large">{primaryMorningAlarm.localTime}</div>
              <div style={{ fontWeight: 700, fontSize: '0.94rem' }}>
                {primaryMorningAlarm.label}
              </div>
              <div style={{ fontSize: '0.82rem', color: 'var(--ink-muted)', marginTop: 2 }}>
                {formatWeekdaysCompact(primaryMorningAlarm.weekdays)}
                {env.isIos && !isGuestLocalMode ? ` · ${primaryMorningAlarm.iosSyncLabelVi}` : ''}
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
                    onClick={() => {
                      soundEngine.unlockAlarmAudioAndWakeLock();
                      launchShortcutWithPermissionGuard(primaryMorningAlarm.shortcutUrl, () => {
                        const icloudUrl = (hub?.shortcutConfig?.icloudInstallUrl || '').trim();
                        if (isSignedIcloudShortcutUrl(icloudUrl)) {
                          setWalletNoticeVi('Đang mở liên kết nhận Phím tắt đặt chuông iPhone...');
                          window.open(icloudUrl, '_blank', 'noopener,noreferrer');
                          return;
                        }
                        setWalletNoticeVi(
                          'Máy chưa có Phím tắt báo thức MindClock — đang mở Lịch chuông để nhắc đúng giờ!'
                        );
                        openIosCalendarSync(hub?.shortcutConfig?.httpsFeedUrl, [
                          {
                            localTime: primaryMorningAlarm.localTime,
                            label: primaryMorningAlarm.label,
                            weekdays: primaryMorningAlarm.weekdays,
                            alarmId: primaryMorningAlarm.alarmId,
                          },
                        ]);
                      });
                    }}
                  >
                    Cài chuông iPhone
                  </button>
                )}
              {onPreviewAlarmRing && (
                <button
                  type="button"
                  className="btn btn-secondary btn-compact"
                  onClick={() => onPreviewAlarmRing(primaryMorningAlarm)}
                >
                  Kêu thử chuông
                </button>
              )}
              <button
                type="button"
                className="btn btn-secondary btn-compact"
                onClick={() => onOpenAlarmEditor({ existing: primaryMorningAlarm })}
              >
                Đổi giờ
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
        ) : (
          <div className="row-between" style={{ flexWrap: 'wrap', gap: 10 }}>
            <div style={{ fontSize: '0.9rem', color: 'var(--ink-muted)' }}>
              Đặt 1 giờ dậy cố định để giải 1 câu khởi động và giữ Chuỗi ngày.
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
              Đặt báo thức
            </button>
          </div>
        )}
      </section>

      {/* 6. Luyện đề 10 môn & Sổ tay lỗi sai */}
      {!isGuestLocalMode && (
        <section className="card" aria-label="Luyện đề và sửa lỗi" style={{ marginBottom: 0 }}>
          <div className="row-between" style={{ marginBottom: 10, flexWrap: 'wrap', gap: 6 }}>
            <strong style={{ fontSize: '1.02rem' }}>Luyện đề &amp; Sổ lỗi sai</strong>
            <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
              <span className="pill pill-green">
                {learningStat.totalQuestions} câu · {learningStat.accuracyPercent}% đúng
              </span>
              {mistakes.length > 0 && (
                <span className="pill pill-amber">{mistakes.length} câu cần sửa</span>
              )}
            </div>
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
              Sửa lỗi sai
            </button>
            <button
              type="button"
              className="btn btn-secondary btn-compact"
              onClick={onSwitchToCafeTab}
            >
              Hỏi thầy cô
            </button>
          </div>
        </section>
      )}

      {/* 7. Lịch hẹn giờ học & Báo thức phụ */}
      <section className="card" aria-label="Lịch hẹn giờ học và báo thức phụ" style={{ marginBottom: 0 }}>
        <div className="row-between" style={{ marginBottom: 10, flexWrap: 'wrap', gap: 8 }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: 8, flexWrap: 'wrap' }}>
            <strong style={{ fontSize: '1.02rem' }}>Lịch hẹn giờ học</strong>
            {!isGuestLocalMode && (
              <span className="pill pill-green">{effectiveGroupCount}/3 nhóm</span>
            )}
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
              Đặt hẹn học
            </button>
            {!isGuestLocalMode && (
              <button
                type="button"
                className="btn btn-secondary btn-compact"
                onClick={onOpenGroupsModal}
              >
                Nhóm giữ chuỗi
              </button>
            )}
          </div>
        </div>

        {secondaryAlarms.length === 0 ? (
          <div
            className="sub-box-soft"
            style={{ fontSize: '0.86rem', color: 'var(--ink-muted)', marginBottom: 0 }}
          >
            Chưa có chuông hẹn giờ học buổi chiều/tối hoặc báo thức phụ.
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
                  <div style={{ fontSize: '0.9rem', fontWeight: 600 }}>{al.label}</div>
                  <div style={{ fontSize: '0.85rem', color: 'var(--ink-muted)' }}>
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
                  {onPreviewAlarmRing && (
                    <button
                      type="button"
                      className="btn btn-ghost btn-compact"
                      onClick={() => onPreviewAlarmRing(al)}
                    >
                      Kêu thử
                    </button>
                  )}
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

      {/* 8. Lịch tuần 7 ngày & Việc hôm nay (Thu gọn gọn gàng mặc định, mở khi cần chỉnh TKB) */}
      <section ref={weeklyScheduleSectionRef} className="card" aria-label="Thời khóa biểu tuần và việc hôm nay" style={{ marginBottom: 0 }}>
        <div className="row-between" style={{ marginBottom: showWeeklySchedule || showImportTools ? 10 : 0, flexWrap: 'wrap', gap: 8 }}>
          <div>
            <strong style={{ fontSize: '1.02rem' }}>Lịch tuần &amp; Việc hôm nay</strong>
            {!showWeeklySchedule && !showImportTools && (
              <div style={{ fontSize: '0.86rem', color: 'var(--ink-muted)', marginTop: 2 }}>
                {daySlots.length + dayTodos.length > 0
                  ? `Hôm nay có ${daySlots.length + dayTodos.length} mục đã lên lịch`
                  : 'Chạm mở để xem hoặc thêm nhanh thời khóa biểu 7 ngày'}
              </div>
            )}
          </div>
          <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
            <button
              type="button"
              className="btn btn-secondary btn-compact"
              onClick={() => setShowWeeklySchedule((v) => !v)}
            >
              {showWeeklySchedule ? 'Thu gọn lịch' : 'Mở lịch tuần'}
            </button>
            <button
              type="button"
              className="btn btn-secondary btn-compact"
              onClick={() => {
                setShowImportTools((v) => !v);
                setShowWeeklySchedule(true);
              }}
            >
              {showImportTools ? 'Thu gọn' : 'Nhập nhanh TKB'}
            </button>
          </div>
        </div>

        {showImportTools && (
          <div className="sub-box-soft" style={{ marginBottom: 10, display: 'flex', gap: 6, flexWrap: 'wrap' }}>
            <button
              type="button"
              className="btn btn-secondary btn-compact"
              onClick={() => setShowBulkPasteBox((v) => !v)}
            >
              {showBulkPasteBox ? 'Đóng khung dán' : 'Dán lịch chữ'}
            </button>
            <label className="btn btn-secondary btn-compact" style={{ cursor: 'pointer' }}>
              Nhập tệp lịch
              <input
                type="file"
                accept=".txt,.csv,.json,.ics"
                style={{ display: 'none' }}
                onChange={handleImportScheduleFile}
              />
            </label>
            {!isGuestLocalMode && (
              <label className="btn btn-secondary btn-compact" style={{ cursor: 'pointer' }}>
                {scanningTkb ? 'Đang đọc ảnh' : 'Đọc ảnh lịch'}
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
        )}

        {showBulkPasteBox && (
          <div className="sub-box-soft" style={{ marginBottom: 10 }}>
            <textarea
              className="input-field"
              rows={3}
              placeholder={'VD:\nT2: 07:00 Toán, 19:30 Vật lí\nT4: 20:00 Hóa học'}
              value={bulkScheduleText}
              onChange={(e) => setBulkScheduleText(e.target.value)}
            />
            <div style={{ display: 'flex', gap: 8, marginTop: 8 }}>
              <button
                type="button"
                className="btn btn-primary btn-compact"
                onClick={async () => {
                  const parsed = parseMultiLineScheduleText(bulkScheduleText, selectedDay);
                  await applyImportedScheduleItems(parsed);
                  setBulkScheduleText('');
                  setShowBulkPasteBox(false);
                }}
              >
                Lưu lịch học
              </button>
              <button
                type="button"
                className="btn btn-ghost btn-compact"
                onClick={() => setShowBulkPasteBox(false)}
              >
                Hủy
              </button>
            </div>
          </div>
        )}

        {previewOcrSlots && (
          <div className="sub-box-amber" style={{ marginBottom: 10 }}>
            <strong>Nhận diện {previewOcrSlots.length} tiết học từ ảnh (Sáng / Chiều):</strong>
            <div style={{ fontSize: '0.88rem', margin: '6px 0', lineHeight: 1.45 }}>
              {previewOcrSlots
                .slice(0, 12)
                .map((s) => {
                  const meta = getSchoolSlotMeta(s.position);
                  return `${WEEKDAY_SHORT[s.weekday]} ${meta.session} ${meta.label} (${meta.start}): ${getSubjectLabelVi(s.subjectCode)}`;
                })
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
                Lưu lịch học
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

        {(showWeeklySchedule || showImportTools) && (
          <>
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

        <div style={{ marginBottom: 10 }}>
          <div className="weekday-row" style={{ marginBottom: 6 }}>
            {['07:00', '14:00', '19:30', '20:30'].map((t) => (
              <button
                key={t}
                type="button"
                className={`day-chip ${quickPickTime === t ? 'day-chip-active' : ''}`}
                onClick={() => setQuickPickTime(t)}
              >
                {t}
              </button>
            ))}
          </div>
          <div style={{ display: 'flex', flexWrap: 'wrap', gap: 6 }}>
            {(user.selectedSubjects?.length
              ? ALL_THPT_SUBJECTS.filter((s) => user.selectedSubjects.includes(s.code))
              : ALL_THPT_SUBJECTS.slice(0, 6)
            ).map((s) => (
              <button
                key={s.code}
                type="button"
                className="btn btn-ghost btn-compact"
                style={{ minHeight: 36, padding: '4px 10px', fontSize: '0.82rem' }}
                onClick={() =>
                  void applyImportedScheduleItems([
                    {
                      weekday: selectedDay,
                      timeHhMm: quickPickTime,
                      subjectCode: s.code,
                      title: s.labelVi,
                    },
                  ])
                }
              >
                + {s.shortVi}
              </button>
            ))}
          </div>
        </div>

        <form onSubmit={handleAddQuickSchedule} style={{ marginBottom: 10 }}>
          <div style={{ display: 'flex', gap: 8, marginBottom: 6 }}>
            <input
              type="text"
              className="input-field"
              placeholder="Hoặc gõ nhanh: 19:30 Ôn Vật lí"
              value={quickTaskInput}
              onChange={(e) => setQuickTaskInput(e.target.value)}
            />
            <button type="submit" className="btn btn-primary btn-compact">
              Thêm lịch
            </button>
          </div>
          {!isGuestLocalMode && (
            <label
              style={{
                display: 'inline-flex',
                alignItems: 'center',
                gap: 6,
                fontSize: '0.8rem',
                color: 'var(--ink-muted)',
              }}
            >
              <input
                type="checkbox"
                checked={autoRingOnTask}
                onChange={(e) => setAutoRingOnTask(e.target.checked)}
              />
              <span>Tự bật chuông khi đến giờ học</span>
            </label>
          )}
        </form>

        {daySlots.length === 0 && dayTodos.length === 0 ? (
          <div
            className="sub-box-soft"
            style={{ fontSize: '0.85rem', color: 'var(--ink-muted)', marginBottom: 0 }}
          >
            Chưa có tiết học hoặc việc cần làm trong ngày {WEEKDAY_SHORT[selectedDay]}.
          </div>
        ) : (
          <div style={{ display: 'grid', gap: 6 }}>
            {daySlots.length > 0 && (
              <div style={{ fontSize: '0.86rem', fontWeight: 700, color: 'var(--ink-muted)', marginTop: 2 }}>
                Lịch trên trường (theo tiết)
              </div>
            )}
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
                  {(() => {
                    const meta = getSchoolSlotMeta(sl.position);
                    return (
                      <>
                        <strong>{meta.session} {meta.label} ({meta.start}–{meta.end}):</strong>{' '}
                        {getSubjectLabelVi(sl.subjectCode)}
                      </>
                    );
                  })()}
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

            {dayTodos.length > 0 && (
              <div style={{ fontSize: '0.86rem', fontWeight: 700, color: 'var(--ink-muted)', marginTop: daySlots.length > 0 ? 8 : 2 }}>
                Hẹn giờ học ở nhà (theo giờ)
              </div>
            )}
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
                  onClick={async () => {
                    persistTodos(dailyTodos.filter((x) => x.id !== td.id));
                    if (!isGuestLocalMode) {
                      const linked = allAlarms.filter(
                        (a) => a.localTime === td.timeHhMm && a.label.includes(td.title)
                      );
                      if (linked.length > 0) {
                        for (const al of linked) {
                          await iosApi.deleteAlarm(al.alarmId).catch(() => undefined);
                        }
                        await onRefreshHub();
                      }
                    }
                  }}
                >
                  Xóa
                </button>
              </div>
            ))}
          </div>
        )}
          </>
        )}
      </section>

      {questModal && (
        <div className="modal-backdrop" style={{ zIndex: 200, alignItems: 'center' }} role="dialog" aria-modal="true" aria-label="Cày 3 câu cứu chuỗi">
          <div className="modal-sheet" style={{ maxWidth: 520, width: '92vw', maxHeight: '85vh', overflowY: 'auto', display: 'grid', gap: 12 }}>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: 8 }}>
              <h3 style={{ margin: 0 }}>Cày 3 câu cứu chuỗi</h3>
              <button
                type="button"
                className="btn btn-ghost btn-compact"
                onClick={() => setQuestModal(null)}
                disabled={recoveringStreak}
              >
                Đóng
              </button>
            </div>
            {questModal.questions.map((q, idx) => (
              <div key={q.questionId} style={{ padding: 12, borderRadius: 10, border: '1px solid var(--border-warm)', display: 'grid', gap: 8 }}>
                <div style={{ fontWeight: 600 }}>Câu {idx + 1}/3 · {q.subjectCode}</div>
                <div style={{ whiteSpace: 'pre-wrap' }}><MathText text={q.prompt} /></div>
                {q.options && q.options.length > 0 ? (
                  <div style={{ display: 'grid', gap: 6 }}>
                    {q.options.map((opt, optIdx) => {
                      const val = String(optIdx);
                      const checked = questAnswers[q.questionId] === val;
                      return (
                        <button
                          key={val}
                          type="button"
                          className={`btn btn-compact ${checked ? 'btn-primary' : 'btn-secondary'}`}
                          style={{ justifyContent: 'flex-start', textAlign: 'left' }}
                          onClick={() => setQuestAnswers((prev) => ({ ...prev, [q.questionId]: val }))}
                        >
                          <MathText text={opt} />
                        </button>
                      );
                    })}
                  </div>
                ) : (
                  <input
                    className="input-field"
                    placeholder="Nhập đáp án ngắn..."
                    value={questAnswers[q.questionId] || ''}
                    onChange={(e) => setQuestAnswers((prev) => ({ ...prev, [q.questionId]: e.target.value }))}
                  />
                )}
              </div>
            ))}
            {questErrorVi && (
              <div style={{ color: 'var(--danger, #c62828)', fontSize: 13 }}>{questErrorVi}</div>
            )}
            <div style={{ display: 'flex', gap: 8, justifyContent: 'flex-end' }}>
              <button
                type="button"
                className="btn btn-primary"
                disabled={recoveringStreak}
                onClick={() => void handleSubmitRecoverQuest()}
              >
                {recoveringStreak ? 'Đang kiểm tra...' : 'Nộp cứu chuỗi'}
              </button>
            </div>
          </div>
        </div>
      )}
      <ShareMilestoneCardModal
        open={shareCardOpen}
        alias={user.alias}
        streakDays={streakDays}
        subjectCode={microQuiz?.subjectCode || focusSubjectCode}
        headlineVi={todaySparkDone ? 'Đã thắng cái giường!' : 'Hoàn thành ca học!'}
        sublineVi={microQuiz?.tierLabelVi || 'Giữ vững nhịp học mỗi ngày'}
        masteryBandVi={adaptiveProfile?.masteryBandVi}
        suggestedDrinkVi={adaptiveProfile?.suggestedDrinkVi}
        onClose={() => setShareCardOpen(false)}
      />
    </div>
  );
};
