import React, { Component, ErrorInfo, ReactNode, Suspense, lazy, useCallback, useEffect, useState } from 'react';
import { AuthScreen } from './components/AuthScreen';
import { AvatarBadgeView } from './components/AvatarBadgeView';
import { FloatingMiniPetOverlay } from './components/FloatingMiniPetOverlay';
import { MindClockLogo } from './components/MindClockLogo';
import {
  NotificationBellButton,
  NotificationCenterDrawer,
} from './components/NotificationCenterDrawer';
import { ToastStack } from './components/ToastStack';
import { TodayDashboardScreen } from './components/TodayDashboardScreen';
import { WakeChallengeScreen } from './components/WakeChallengeScreen';
import { WebAlarmRingerModal } from './components/WebAlarmRingerModal';

interface ChunkErrorBoundaryState {
  hasError: boolean;
}

class ChunkErrorBoundary extends Component<{ children: ReactNode }, ChunkErrorBoundaryState> {
  state: ChunkErrorBoundaryState = { hasError: false };

  static getDerivedStateFromError(): ChunkErrorBoundaryState {
    return { hasError: true };
  }

  componentDidCatch(_err: Error, _info: ErrorInfo): void {
    // Graceful recovery card handles chunk offline errors cleanly
  }

  render() {
    if (this.state.hasError) {
      return (
        <section className="card" style={{ textAlign: 'center', display: 'grid', gap: 10 }}>
          <h3 style={{ margin: 0 }}>Mạng vừa chập chờn khi mở màn này</h3>
          <p style={{ margin: 0, fontSize: '0.88rem', color: 'var(--ink-muted)' }}>
            Kiểm tra kết nối rồi bấm tải lại để mở tiếp nhé.
          </p>
          <button
            type="button"
            className="btn btn-primary btn-compact"
            style={{ justifySelf: 'center' }}
            onClick={() => this.setState({ hasError: false })}
          >
            Thử lại
          </button>
        </section>
      );
    }
    return this.props.children;
  }
}

const AiPracticeAndTutorScreen = lazy(() =>
  import('./components/AiPracticeAndTutorScreen').then((m) => ({
    default: m.AiPracticeAndTutorScreen,
  }))
);
const AlarmEditorModal = lazy(() =>
  import('./components/AlarmEditorModal').then((m) => ({ default: m.AlarmEditorModal }))
);
const CafeGameScreen = lazy(() =>
  import('./components/CafeGameScreen').then((m) => ({ default: m.CafeGameScreen }))
);
const CommitmentGroupsModal = lazy(() =>
  import('./components/CommitmentGroupsModal').then((m) => ({
    default: m.CommitmentGroupsModal,
  }))
);
const OnboardingPlanModal = lazy(() =>
  import('./components/OnboardingPlanModal').then((m) => ({ default: m.OnboardingPlanModal }))
);
const ProfileScreen = lazy(() =>
  import('./components/ProfileScreen').then((m) => ({ default: m.ProfileScreen }))
);
const SettingsModal = lazy(() =>
  import('./components/SettingsModal').then((m) => ({ default: m.SettingsModal }))
);
import {
  buildFallbackCommitmentHubFromHubData,
  connectRealtimeUpdates,
  iosApi,
} from './lib/apiClient';
import {
  ConfirmedStudyPlan,
  loadCafePreferences,
  loadConfirmedStudyPlan,
  loadCustomAvatarDataUrl,
  saveCafePreferences,
  saveConfirmedStudyPlan,
  saveCustomAvatarDataUrl,
} from './lib/catalog';
import {
  describeRealtimeEventVi,
  detectIosEnvironment,
  parseUrlLaunchParams,
  showSystemNotification,
  subscribeBrowserWebPush,
} from './lib/iosBridge';
import { ShortcutQuickAction } from './lib/shortcutCatalog';
import {
  StoredAuthSession,
  loadPendingOutbox,
  loadStoredSession,
  saveStoredSession,
} from './lib/offlineStore';
import { soundEngine } from './lib/soundEngine';
import {
  WebUpdateStatus,
  applyWebAppUpdate,
  checkWebAppUpdate,
  restorePreUpdateBackupIfNeeded,
} from './lib/updateChecker';
import {
  AlarmChallengeMode,
  AlarmItem,
  AppNotificationItem,
  CommitmentGroupHubWire,
  HubData,
  NotificationInboxItem,
  ProgressSummarySnapshot,
  SharedWalletSnapshot,
  TimetableSlotItem,
  ToastItem,
} from './types';

const THEME_STORAGE_KEY = 'mc_theme_mode_v1';
const LOCAL_ALARMS_KEY = 'mc_guest_local_alarms_v1';

const TECH_JARGON_RE =
  /\b(?:LaTeX|API|LLM|JSON|RAG|Elo|Prompt|Token|Debug|Mock|Fallback|Schema|Fine-tune)\b/gi;

export function sanitizeUserFacingNoticeVi(raw?: string | null): string {
  const clean = String(raw || '').replace(TECH_JARGON_RE, '').replace(/\s{2,}/g, ' ').trim();
  return clean || 'Đã có bản nâng cấp mới, bạn tải lại nhé.';
}

function loadLocalGuestAlarms(): AlarmItem[] {
  try {
    const raw = localStorage.getItem(LOCAL_ALARMS_KEY);
    return raw ? (JSON.parse(raw) as AlarmItem[]) : [];
  } catch {
    return [];
  }
}

function saveLocalGuestAlarms(items: AlarmItem[]): void {
  try {
    localStorage.setItem(LOCAL_ALARMS_KEY, JSON.stringify(items));
  } catch {
    // ignore
  }
}

export const App: React.FC = () => {
  const launchParams = parseUrlLaunchParams(
    typeof window !== 'undefined' ? window.location.search : ''
  );
  const [session, setSession] = useState<StoredAuthSession | null>(() => loadStoredSession());
  const [bootstrapping, setBootstrapping] = useState<boolean>(Boolean(launchParams.handoffToken));

  // Đúng chuẩn 3 Tab của App Android: Báo thức (today) | Game Cafe (cafe) | Hồ sơ (profile)
  const [activeTab, setActiveTab] = useState<'today' | 'cafe' | 'profile'>(
    launchParams.isStartFocus || launchParams.isOpenCafe ? 'cafe' : 'today'
  );
  const [profileInitialSection, setProfileInitialSection] = useState<
    'overview' | 'cosmetics' | 'community' | 'settings'
  >('overview');

  // Các màn hình chuyên sâu / hộp thoại
  const [challengeOpen, setChallengeOpen] = useState<boolean>(launchParams.isStartChallenge);
  const [activeAlarmId, setActiveAlarmId] = useState<string>(launchParams.alarmId);
  const [challengeSubjectHint, setChallengeSubjectHint] = useState<string | undefined>(undefined);
  const [activeStudySubject, setActiveStudySubject] = useState<string | undefined>(undefined);
  const [fromRingingAlarm, setFromRingingAlarm] = useState<boolean>(launchParams.isStartChallenge);
  const [challengeMinimized, setChallengeMinimized] = useState<boolean>(false);

  const [ringingAlarm, setRingingAlarm] = useState<AlarmItem | null>(null);
  const [ringNonce, setRingNonce] = useState<number>(0);
  const [snoozedTarget, setSnoozedTarget] = useState<{
    alarm: AlarmItem;
    ringAtMs: number;
  } | null>(null);
  const [wakeGraceTarget, setWakeGraceTarget] = useState<{
    alarm: AlarmItem;
    ringAtMs: number;
    remindersLeft: number;
  } | null>(null);
  const [showGlobalSettings, setShowGlobalSettings] = useState<
    'display' | 'device' | 'account' | null
  >(null);
  const [cafeChannelTarget, setCafeChannelTarget] = useState<{
    channelId: string;
    nonce: number;
  } | null>(null);
  const [timetableSlots, setTimetableSlots] = useState<TimetableSlotItem[]>([]);

  const [showFloatingPet, setShowFloatingPet] = useState<boolean>(() =>
    typeof window === 'undefined' ? true : window.innerWidth > 768 || window.scrollY > 80
  );

  useEffect(() => {
    const syncPetVisibility = () => {
      setShowFloatingPet(window.innerWidth > 768 || window.scrollY > 80);
    };
    syncPetVisibility();
    window.addEventListener('scroll', syncPetVisibility, { passive: true });
    window.addEventListener('resize', syncPetVisibility, { passive: true });
    return () => {
      window.removeEventListener('scroll', syncPetVisibility);
      window.removeEventListener('resize', syncPetVisibility);
    };
  }, []);

  const [showOnboardingPlan, setShowOnboardingPlan] = useState<boolean>(false);
  const [webUpdateInfo, setWebUpdateInfo] = useState<WebUpdateStatus | null>(null);
  const [applyingWebUpdate, setApplyingWebUpdate] = useState<boolean>(false);

  useEffect(() => {
    restorePreUpdateBackupIfNeeded();
    if (typeof window !== 'undefined' && window.location.search.includes('v=')) {
      try {
        const u = new URL(window.location.href);
        if (u.searchParams.has('v')) {
          u.searchParams.delete('v');
          window.history.replaceState({}, '', `${u.pathname}${u.search}${u.hash}`);
        }
      } catch {
        // ignore URL rewrite errors
      }
    }
    let active = true;
    const runCheck = () => {
      void checkWebAppUpdate().then((res) => {
        if (active && res.hasUpdate) {
          setWebUpdateInfo(res);
        }
      });
    };
    const onSwReady = () => {
      if (!active) return;
      setWebUpdateInfo((prev) => ({
        hasUpdate: true,
        isRequired: Boolean(prev?.isRequired),
        latestWebBuildId: prev?.latestWebBuildId || 'new',
        minWebBuildId: prev?.minWebBuildId || '',
        backupRequired: Boolean(prev?.backupRequired),
        releaseNotesVi: prev?.releaseNotesVi || 'Đã có bản sửa lỗi và nâng cấp mới.',
        swWaiting: true,
      }));
    };
    const onVisible = () => {
      if (document.visibilityState === 'visible') runCheck();
    };
    runCheck();
    window.addEventListener('mc:sw-update-ready', onSwReady);
    document.addEventListener('visibilitychange', onVisible);
    window.addEventListener('focus', runCheck);
    const poll = window.setInterval(runCheck, 5 * 60 * 1000);
    return () => {
      active = false;
      window.removeEventListener('mc:sw-update-ready', onSwReady);
      document.removeEventListener('visibilitychange', onVisible);
      window.removeEventListener('focus', runCheck);
      window.clearInterval(poll);
    };
  }, []);
  const [alarmEditorTarget, setAlarmEditorTarget] = useState<{
    existing?: AlarmItem | null;
    defaultMode?: AlarmChallengeMode;
    defaultTime?: string;
    defaultLabel?: string;
  } | null>(null);
  const [practiceModalOpts, setPracticeModalOpts] = useState<{
    subTab?: 'exam' | 'matrix' | 'tutor' | 'advisors';
    subjectCode?: string;
    questionCount?: number;
    timedExam?: boolean;
    repairMistakes?: boolean;
  } | null>(launchParams.isStartExam ? { subTab: 'exam', timedExam: true } : null);
  const [showGroupsModal, setShowGroupsModal] = useState<boolean>(launchParams.isOpenGroup);
  const [petCollapsed, setPetCollapsed] = useState<boolean>(true);

  const [themeMode, setThemeMode] = useState<'light' | 'dark'>(() => {
    try {
      return localStorage.getItem(THEME_STORAGE_KEY) === 'dark' ? 'dark' : 'light';
    } catch {
      return 'light';
    }
  });

  useEffect(() => {
    if (typeof document !== 'undefined') {
      document.documentElement.dataset.theme = themeMode;
      const meta = document.getElementById('mc-theme-color-meta');
      if (meta) {
        meta.setAttribute('content', themeMode === 'dark' ? '#101A30' : '#EFF3F1');
      }
    }
    try {
      localStorage.setItem(THEME_STORAGE_KEY, themeMode);
    } catch {
      // ignore
    }
  }, [themeMode]);

  const [hub, setHub] = useState<HubData | null>(null);
  const [commitmentHub, setCommitmentHub] = useState<CommitmentGroupHubWire | null>(null);
  const [localAlarms, setLocalAlarms] = useState<AlarmItem[]>(() => loadLocalGuestAlarms());
  const [wallet, setWallet] = useState<SharedWalletSnapshot | null>(null);
  const [progress, setProgress] = useState<ProgressSummarySnapshot | null>(null);
  const [confirmedPlan, setConfirmedPlan] = useState<ConfirmedStudyPlan | null>(() =>
    session ? loadConfirmedStudyPlan(session.user.userId) : null
  );
  const [loadingHub, setLoadingHub] = useState<boolean>(false);
  const [hubErrorVi, setHubErrorVi] = useState<string | null>(null);
  const [actionBannerVi, setActionBannerVi] = useState<string | null>(null);
  const [toasts, setToasts] = useState<ToastItem[]>([]);
  const [pendingSyncCount, setPendingSyncCount] = useState<number>(
    () => loadPendingOutbox().length
  );
  const [notifications, setNotifications] = useState<AppNotificationItem[]>([]);
  const [inboxItems, setInboxItems] = useState<NotificationInboxItem[]>([]);
  const [inboxUnreadCount, setInboxUnreadCount] = useState<number>(0);
  const [inboxLoading, setInboxLoading] = useState<boolean>(false);
  const [inboxErrorVi, setInboxErrorVi] = useState<string | null>(null);
  const [inboxBusyReadAll, setInboxBusyReadAll] = useState<boolean>(false);
  const [showNotifTray, setShowNotifTray] = useState<boolean>(false);

  const pushToast = useCallback(
    (messageVi: string, tone: ToastItem['tone'] = 'ok') => {
      const clean = sanitizeUserFacingNoticeVi(messageVi);
      setToasts((prev) =>
        [
          ...prev,
          {
            id: `tst_${Date.now()}_${Math.random().toString(36).slice(2, 6)}`,
            messageVi: clean,
            tone,
          },
        ].slice(-3)
      );
    },
    []
  );

  const dismissToast = useCallback((id: string) => {
    setToasts((prev) => prev.filter((t) => t.id !== id));
  }, []);

  useEffect(() => {
    if (!actionBannerVi) return;
    pushToast(actionBannerVi, 'ok');
  }, [actionBannerVi, pushToast]);

  const iosEnv = detectIosEnvironment();
  const isGuestLocalMode = session?.idToken === 'local_guest_alarm_only';

  useEffect(() => {
    const unlockOnce = () => {
      soundEngine.unlockAlarmAudioAndWakeLock();
    };
    window.addEventListener('pointerdown', unlockOnce, { passive: true });
    window.addEventListener('touchstart', unlockOnce, { passive: true });
    window.addEventListener('keydown', unlockOnce);
    return () => {
      window.removeEventListener('pointerdown', unlockOnce);
      window.removeEventListener('touchstart', unlockOnce);
      window.removeEventListener('keydown', unlockOnce);
    };
  }, []);

  useEffect(() => {
    setConfirmedPlan(session ? loadConfirmedStudyPlan(session.user.userId) : null);
  }, [session?.user.userId]);

  const pushAppNotification = useCallback((titleVi: string, bodyVi: string) => {
    const newId = `ntf_${Date.now()}_${Math.random().toString(36).slice(2, 6)}`;
    const nowIso = new Date().toISOString();
    setNotifications((prev) =>
      [
        {
          id: newId,
          titleVi,
          bodyVi,
          createdAtIso: nowIso,
          unread: true,
        },
        ...prev,
      ].slice(0, 12)
    );
    setInboxItems((prev) => [
      {
        notificationId: newId,
        category: 'group',
        titleVi,
        bodyVi,
        actionRoute: '/today',
        isRead: false,
        createdAtIso: nowIso,
      },
      ...prev,
    ]);
    setInboxUnreadCount((c) => c + 1);
  }, []);

  const loadInbox = useCallback(async () => {
    if (!session || isGuestLocalMode) {
      setInboxItems(
        notifications.map((n) => ({
          notificationId: n.id,
          category: 'study',
          titleVi: n.titleVi,
          bodyVi: n.bodyVi,
          isRead: !n.unread,
          createdAtIso: n.createdAtIso,
        }))
      );
      setInboxUnreadCount(notifications.filter((n) => n.unread).length);
      setInboxLoading(false);
      setInboxErrorVi(null);
      return;
    }
    setInboxLoading(true);
    setInboxErrorVi(null);
    try {
      const res = await iosApi.fetchNotificationsInbox();
      setInboxItems(res.items);
      setInboxUnreadCount(res.unreadCount);
    } catch {
      setInboxItems((prev) =>
        prev.length > 0
          ? prev
          : notifications.map((n) => ({
              notificationId: n.id,
              category: 'study',
              titleVi: n.titleVi,
              bodyVi: n.bodyVi,
              isRead: !n.unread,
              createdAtIso: n.createdAtIso,
            }))
      );
      setInboxErrorVi('Chưa tải được hộp thông báo. Bạn thử lại nhé.');
    } finally {
      setInboxLoading(false);
    }
  }, [session, isGuestLocalMode, notifications]);

  useEffect(() => {
    if (!session || isGuestLocalMode) return;
    void loadInbox();
  }, [session?.user.userId, isGuestLocalMode]);

  useEffect(() => {
    if (!launchParams.handoffToken) return;
    let active = true;
    (async () => {
      try {
        const redeemed = await iosApi.redeemSafariHandoff({ token: launchParams.handoffToken });
        if (!active) return;
        setSession(redeemed);
      } catch {
        return;
      } finally {
        if (active) {
          const cleanUrl = new URL(window.location.href);
          cleanUrl.searchParams.delete('handoff');
          window.history.replaceState({}, '', cleanUrl.pathname + cleanUrl.search);
          setBootstrapping(false);
        }
      }
    })();
    return () => {
      active = false;
    };
  }, [launchParams.handoffToken]);

  const loadHubData = useCallback(async () => {
    if (!session || isGuestLocalMode) return;
    setLoadingHub(true);
    setHubErrorVi(null);
    try {
      await iosApi.flushOfflineOutbox();
      setPendingSyncCount(loadPendingOutbox().length);
      if (launchParams.shortcutConfirmedAlarmId) {
        await iosApi
          .setAlarmIosStatus(launchParams.shortcutConfirmedAlarmId, 'synced')
          .catch(() => undefined);
        pushAppNotification(
          'Đã nối với Đồng hồ iPhone',
          'Phím tắt báo thức vừa tự động xác nhận tạo chuông thành công!'
        );
        const cleanUrl = new URL(window.location.href);
        cleanUrl.searchParams.delete('shortcutConfirmed');
        window.history.replaceState({}, '', cleanUrl.pathname + cleanUrl.search);
      }
      const [hubData, walletData, progressData, cgData, coreProf, ttSlots] = await Promise.all([
        iosApi.fetchHub(),
        iosApi.fetchSharedWallet().catch(() => null),
        iosApi.fetchProgressSummary().catch(() => null),
        iosApi.fetchCommitmentGroupHub().catch(() => null),
        iosApi.fetchCoreProfile().catch(() => null),
        iosApi.fetchTimetable().catch(() => [] as TimetableSlotItem[]),
      ]);
      setHub(hubData);
      setTimetableSlots(ttSlots);
      setCommitmentHub(cgData || buildFallbackCommitmentHubFromHubData(hubData));
      if (walletData) setWallet(walletData);
      if (progressData) setProgress(progressData);
      if (coreProf) {
        if (coreProf.customAvatarUrl) {
          saveCustomAvatarDataUrl(session.user.userId, coreProf.customAvatarUrl);
        }
        if (coreProf.confirmedPlan && typeof coreProf.confirmedPlan === 'object') {
          const syncedPlan = coreProf.confirmedPlan as ConfirmedStudyPlan;
          saveConfirmedStudyPlan(session.user.userId, syncedPlan);
          setConfirmedPlan(syncedPlan);
        }
        if (coreProf.cafeHeroId) {
          const curPrefs = loadCafePreferences();
          if (curPrefs.heroId !== coreProf.cafeHeroId) {
            saveCafePreferences({ ...curPrefs, heroId: coreProf.cafeHeroId });
          }
        }
        const mergedUser = {
          ...session.user,
          alias: coreProf.alias || session.user.alias,
          avatarId: coreProf.avatarId || session.user.avatarId,
          customAvatarUrl:
            coreProf.customAvatarUrl !== undefined
              ? coreProf.customAvatarUrl
              : session.user.customAvatarUrl,
          cafeHeroId: coreProf.cafeHeroId || session.user.cafeHeroId,
          confirmedPlan: coreProf.confirmedPlan ?? session.user.confirmedPlan,
          emailVerified:
            coreProf.emailVerified !== undefined
              ? coreProf.emailVerified
              : session.user.emailVerified,
          gradeBand: coreProf.gradeLevel || session.user.gradeBand,
          selectedSubjects:
            coreProf.selectedSubjects?.length > 0
              ? coreProf.selectedSubjects
              : session.user.selectedSubjects,
        };
        if (
          mergedUser.avatarId !== session.user.avatarId ||
          mergedUser.customAvatarUrl !== session.user.customAvatarUrl ||
          mergedUser.alias !== session.user.alias ||
          mergedUser.emailVerified !== session.user.emailVerified
        ) {
          const nextSess = { ...session, user: mergedUser };
          saveStoredSession(nextSess);
          setSession(nextSess);
        }
      }
    } catch (err) {
      setHubErrorVi(
        err instanceof Error ? err.message : 'Chưa tải được lịch học. Bạn kiểm tra mạng nhé.'
      );
    } finally {
      setLoadingHub(false);
    }
  }, [session, isGuestLocalMode, launchParams.shortcutConfirmedAlarmId, pushAppNotification]);

  useEffect(() => {
    if (!session || isGuestLocalMode) return;
    void loadHubData();
    void iosApi.refreshOfflineDeck();
    void iosApi
      .fetchVapidPublicKey()
      .then(async (cfg) => {
        if (!cfg.enabled || !cfg.publicKey) return;
        const sub = await subscribeBrowserWebPush(cfg.publicKey);
        if (sub) {
          await iosApi.subscribeWebPush(sub).catch(() => undefined);
        }
      })
      .catch(() => undefined);

    const disconnectWs = connectRealtimeUpdates((event, payload) => {
      const described = describeRealtimeEventVi(event, payload);
      if (described) {
        pushAppNotification(described.titleVi, described.bodyVi);
        void showSystemNotification(described.titleVi, described.bodyVi, '/');
      }
      void loadHubData();
    });

    const onOnline = () => {
      void loadHubData();
    };
    window.addEventListener('online', onOnline);
    return () => {
      disconnectWs();
      window.removeEventListener('online', onOnline);
    };
  }, [session, isGuestLocalMode, loadHubData, pushAppNotification]);

  // Kiểm tra báo thức đến giờ reo & báo thức phụ đang hoãn 5 phút
  useEffect(() => {
    if (!session) return;
    const checkDueAlarms = () => {
      if (ringingAlarm || (challengeOpen && !challengeMinimized)) return;

      if (snoozedTarget && Date.now() >= snoozedTarget.ringAtMs) {
        const dueSnooze = snoozedTarget.alarm;
        setSnoozedTarget(null);
        setRingingAlarm(dueSnooze);
        return;
      }

      if (wakeGraceTarget && Date.now() >= wakeGraceTarget.ringAtMs) {
        if (progress?.todayCompleted) {
          setWakeGraceTarget(null);
          return;
        }
        if (wakeGraceTarget.remindersLeft > 0) {
          const dueAlarm = wakeGraceTarget.alarm;
          setWakeGraceTarget({
            alarm: dueAlarm,
            ringAtMs: Date.now() + 5 * 60 * 1000,
            remindersLeft: wakeGraceTarget.remindersLeft - 1,
          });
          setRingingAlarm(dueAlarm);
          return;
        }
        setWakeGraceTarget(null);
        setActionBannerVi(
          'Sáng nay bạn bỏ qua câu khởi động · Hoàn thành 1 ca học tối nay (15p) để giữ chuỗi.'
        );
        return;
      }

      const now = new Date();
      const jsDay = now.getDay();
      const isoDay = jsDay === 0 ? 7 : jsDay;
      const nowMins = now.getHours() * 60 + now.getMinutes();
      const ymd = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}-${String(now.getDate()).padStart(2, '0')}`;

      const candidates: AlarmItem[] = isGuestLocalMode
        ? [...localAlarms]
        : [...(hub?.alarms || [])];

      if (!isGuestLocalMode && hub) {
        for (const grp of hub.groups || []) {
          for (const sc of grp.schedules || []) {
            if (sc.myDecision !== 'accepted') continue;
            if (sc.myLinkedAlarmId && candidates.some((a) => a.alarmId === sc.myLinkedAlarmId)) {
              continue;
            }
            candidates.push({
              alarmId: sc.myLinkedAlarmId || `group_sched_${sc.scheduleId}`,
              localTime: sc.localTime,
              timeZone: 'Asia/Ho_Chi_Minh',
              weekdays: sc.weekdays,
              enabled: true,
              label: `Hẹn học nhóm ${grp.name} · Môn ${sc.subjectLabelVi}`,
              subjectCode: sc.subjectCode,
              challengeMode: 'short_review',
              revision: 1,
              iosSyncStatus: sc.iosSyncStatus,
              iosSyncLabelVi: sc.iosSyncLabelVi,
              shortcutUrl: sc.shortcutUrl,
              wakeChallengeUrl: '',
            });
          }
        }
      }

      const prevDayDate = new Date(now.getTime() - 86400000);
      const prevIsoDay = prevDayDate.getDay() === 0 ? 7 : prevDayDate.getDay();
      const prevYmd = `${prevDayDate.getFullYear()}-${String(prevDayDate.getMonth() + 1).padStart(2, '0')}-${String(prevDayDate.getDate()).padStart(2, '0')}`;

      for (const alarm of candidates) {
        if (!alarm.enabled) continue;
        const [rawH, rawM] = (alarm.localTime || '').split(':');
        const schedH = Number(rawH);
        const schedM = Number(rawM);
        if (!Number.isFinite(schedH) || !Number.isFinite(schedM)) continue;
        const schedMins = schedH * 60 + schedM;
        const wrappedFromYesterday = nowMins < 2 && schedMins >= 1438;
        const diffMins = wrappedFromYesterday ? nowMins + 1440 - schedMins : nowMins - schedMins;
        if (diffMins < 0 || diffMins > 2) continue;
        const matchIsoDay = wrappedFromYesterday ? prevIsoDay : isoDay;
        const matchYmd = wrappedFromYesterday ? prevYmd : ymd;
        if (alarm.weekdays?.length && !alarm.weekdays.includes(matchIsoDay)) continue;

        const firedKey = `mindclock.web.rang.${alarm.alarmId}.rev${alarm.revision || 1}.${matchYmd}.${alarm.localTime}`;
        try {
          if (localStorage.getItem(firedKey) === '1') continue;
          localStorage.setItem(firedKey, '1');
        } catch {
          return;
        }
        setRingingAlarm(alarm);
        const isStudy = /hẹn học|học cùng|giờ học|nhóm/i.test(alarm.label || '');
        void showSystemNotification(
          isStudy ? `Đến giờ hẹn học ${alarm.localTime}!` : `Chuông báo thức ${alarm.localTime}`,
          alarm.challengeMode === 'normal'
            ? `${alarm.label || 'Báo thức phụ'} — Chạm để tắt hoặc hoãn 5 phút.`
            : `${alarm.label || 'Đến giờ học bài'} — Chạm để mở câu hỏi tắt chuông!`,
          alarm.challengeMode === 'normal'
            ? '/'
            : `/?action=start-challenge&alarmId=${encodeURIComponent(alarm.alarmId)}`
        );
        break;
      }
    };

    checkDueAlarms();
    const timer = window.setInterval(checkDueAlarms, 1000);
    const onVis = () => {
      if (document.visibilityState === 'visible') {
        checkDueAlarms();
      }
    };
    document.addEventListener('visibilitychange', onVis);
    return () => {
      window.clearInterval(timer);
      document.removeEventListener('visibilitychange', onVis);
    };
  }, [session, isGuestLocalMode, localAlarms, hub, ringingAlarm, challengeOpen, challengeMinimized, snoozedTarget, wakeGraceTarget, progress?.todayCompleted]);

  if (bootstrapping) {
    return (
      <div className="app-shell">
        <div className="skeleton-box" />
        <div className="skeleton-box" />
      </div>
    );
  }

  if (!session) {
    return (
      <>
        {webUpdateInfo ? (
          <div className="notice-banner notice-info mc-enter" role="status" style={{ margin: '10px auto', maxWidth: 680, width: 'calc(100% - 24px)' }}>
            <span>
              {sanitizeUserFacingNoticeVi(
                webUpdateInfo.releaseNotesVi || `Có bản mới (${webUpdateInfo.latestWebBuildId}).`
              )}
            </span>
            <button
              type="button"
              className="btn btn-primary btn-compact"
              disabled={applyingWebUpdate}
              onClick={() => {
                setApplyingWebUpdate(true);
                void applyWebAppUpdate(undefined, webUpdateInfo.latestWebBuildId);
              }}
            >
              {applyingWebUpdate ? 'Đang tải...' : 'Cập nhật ngay'}
            </button>
            <button
              type="button"
              className="btn btn-ghost btn-compact"
              style={{ minHeight: 44 }}
              onClick={() => setWebUpdateInfo(null)}
            >
              Để sau
            </button>
          </div>
        ) : null}
        <AuthScreen
          onAuthenticated={(next, isNewSignup) => {
            setSession(next);
            if (launchParams.isStartChallenge) {
              setChallengeOpen(true);
            } else if (isNewSignup || !loadConfirmedStudyPlan(next.user.userId)) {
              setShowOnboardingPlan(true);
            }
          }}
          onEnterLocalAlarmOnly={() => {
            const guestSession: StoredAuthSession = {
              idToken: 'local_guest_alarm_only',
              refreshToken: 'local_guest_alarm_only',
              user: {
                userId: 'local_guest_device',
                uid: 'local_guest_device',
                email: 'Chế độ báo thức trên máy',
                emailVerified: true,
                alias: 'Học sinh',
                gradeBand: 'Lớp 12',
                selectedSubjects: ['TOAN', 'VAT_LY', 'HOA_HOC'],
                coins: 0,
                streakShields: 0,
              },
            };
            saveStoredSession(guestSession);
            setSession(guestSession);
          }}
        />
      </>
    );
  }

  const liveCoins = wallet?.coins ?? hub?.walletCoins ?? session.user.coins;
  const liveStars = wallet?.stars ?? 0;
  const focusMins = hub?.todayFocusMinutes ?? 0;
  const unreadCount = inboxUnreadCount || notifications.filter((n) => n.unread).length;
  const customAvatar =
    session.user.customAvatarUrl || loadCustomAvatarDataUrl(session.user.userId);
  const effectiveCgHub = commitmentHub || buildFallbackCommitmentHubFromHubData(hub);
  const primaryGroup = effectiveCgHub.group || effectiveCgHub.groups[0] || null;

  const handleTriggerShortcutAction = (action: ShortcutQuickAction) => {
    soundEngine.playUiTap();
    if (action === 'start-challenge') {
      setActiveAlarmId('morning_default');
      setFromRingingAlarm(false);
      setChallengeMinimized(false);
      setChallengeOpen(true);
      return;
    }
    if (action === 'start-focus' || action === 'open-cafe') {
      setActiveTab('cafe');
      return;
    }
    if (action === 'start-exam') {
      setPracticeModalOpts({ subTab: 'exam', timedExam: true });
      return;
    }
    if (action === 'open-group') {
      setShowGroupsModal(true);
      return;
    }
    setActiveTab('today');
    setAlarmEditorTarget({ defaultMode: 'short_review' });
  };

  const handleToggleAlarm = async (alarm: AlarmItem, nextEnabled: boolean) => {
    soundEngine.playUiTap();
    if (isGuestLocalMode) {
      const next = localAlarms.map((a) =>
        a.alarmId === alarm.alarmId ? { ...a, enabled: nextEnabled } : a
      );
      setLocalAlarms(next);
      saveLocalGuestAlarms(next);
      return;
    }
    await iosApi.updateAlarm(alarm.alarmId, {
      localTime: alarm.localTime,
      weekdays: alarm.weekdays,
      enabled: nextEnabled,
      label: alarm.label.split(' · ')[0],
      subjectCode: alarm.subjectCode || 'TOAN',
      challengeMode: alarm.challengeMode || 'short_review',
      snoozeMinutes: alarm.snoozeMinutes,
    });
    await loadHubData();
  };

  return (
    <div className="app-shell">
      {/* Thanh đỉnh tối giản chuẩn App: Logo + Người học | 3 Tab trên máy tính | Ví Xu + Báo tin */}
      <header className="top-bar">
        <div className="brand-group">
          <MindClockLogo size={36} animated />
          <div className="top-bar-avatar">
            <AvatarBadgeView
              avatarId={session.user.avatarId}
              customDataUrl={customAvatar}
              size={34}
            />
          </div>
          <div style={{ minWidth: 0 }}>
            <h1 className="brand-title">{session.user.alias}</h1>
            <p className="brand-sub">
              {isGuestLocalMode
                ? 'Báo thức máy'
                : `${session.user.gradeBand} · ${focusMins}p học hôm nay`}
            </p>
          </div>
        </div>

        <nav className="desktop-nav-tabs" aria-label="Điều hướng máy tính">
          <button
            type="button"
            className={`btn btn-compact ${activeTab === 'today' ? 'btn-primary' : 'btn-secondary'}`}
            onClick={() => {
              soundEngine.playUiTap();
              setActiveTab('today');
            }}
          >
            Báo thức
          </button>
          <button
            type="button"
            className={`btn btn-compact ${activeTab === 'cafe' ? 'btn-primary' : 'btn-secondary'}`}
            onClick={() => {
              soundEngine.playUiTap();
              setActiveTab('cafe');
            }}
          >
            Game Cafe
          </button>
          <button
            type="button"
            className={`btn btn-compact ${activeTab === 'profile' ? 'btn-primary' : 'btn-secondary'}`}
            onClick={() => {
              soundEngine.playUiTap();
              setProfileInitialSection('overview');
              setActiveTab('profile');
            }}
          >
            Hồ sơ
          </button>
        </nav>

        <div className="top-bar-actions" style={{ display: 'flex', gap: 6, alignItems: 'center', flexShrink: 0 }}>
          {!isGuestLocalMode && (
            <span className="pill pill-amber">
              {liveCoins} Xu{liveStars > 0 ? ` · ${liveStars} Sao` : ''}
            </span>
          )}
          <NotificationBellButton
            unreadCount={unreadCount}
            onClick={() => {
              soundEngine.playUiTap();
              const nextOpen = !showNotifTray;
              setShowNotifTray(nextOpen);
              if (nextOpen) {
                void loadInbox();
              }
            }}
          />
          <button
            type="button"
            className="btn btn-ghost btn-compact"
            style={{ minHeight: 44, minWidth: 44, whiteSpace: 'nowrap' }}
            onClick={() => {
              soundEngine.playUiTap();
              setShowGlobalSettings('display');
            }}
          >
            Cài đặt
          </button>
        </div>
      </header>

      {webUpdateInfo && webUpdateInfo.isRequired ? (
        <div
          className="modal-backdrop"
          role="dialog"
          aria-modal="true"
          aria-label="Cần cập nhật bản mới"
          data-testid="force-update-modal"
          style={{ zIndex: 9999 }}
        >
          <div className="card" style={{ maxWidth: 420, margin: 'auto', display: 'grid', gap: 10 }}>
            <h2 style={{ margin: 0, fontSize: '1.12rem' }}>Cần cập nhật bản mới</h2>
            <p style={{ margin: 0, fontSize: '0.9rem', lineHeight: 1.55 }}>
              {sanitizeUserFacingNoticeVi(
                webUpdateInfo.releaseNotesVi ||
                  'Đã có bản cập nhật quan trọng. Ứng dụng sẽ tự sao lưu dữ liệu học của bạn trước khi tải bản mới.'
              )}
            </p>
            <div style={{ display: 'flex', gap: 8 }}>
              <button
                type="button"
                className="btn btn-secondary"
                style={{ flex: 1, minHeight: 44 }}
                disabled={applyingWebUpdate}
                onClick={() => setWebUpdateInfo(null)}
              >
                Để sau
              </button>
              <button
                type="button"
                className="btn btn-primary"
                style={{ flex: 1, minHeight: 44 }}
                disabled={applyingWebUpdate}
                onClick={() => {
                  setApplyingWebUpdate(true);
                  void applyWebAppUpdate(session?.idToken, webUpdateInfo.latestWebBuildId);
                }}
              >
                {applyingWebUpdate ? 'Đang lưu...' : 'Cập nhật ngay'}
              </button>
            </div>
          </div>
        </div>
      ) : null}

      {webUpdateInfo && !webUpdateInfo.isRequired ? (
        <div className="notice-banner notice-info mc-enter" role="status">
          <span>
            {sanitizeUserFacingNoticeVi(
              webUpdateInfo.releaseNotesVi || `Có bản mới (${webUpdateInfo.latestWebBuildId}).`
            )}
          </span>
          <button
            type="button"
            className="btn btn-primary btn-compact"
            style={{ minHeight: 44 }}
            disabled={applyingWebUpdate}
            onClick={() => {
              setApplyingWebUpdate(true);
              void applyWebAppUpdate(session?.idToken, webUpdateInfo.latestWebBuildId);
            }}
          >
            {applyingWebUpdate ? 'Đang lưu...' : 'Cập nhật ngay'}
          </button>
          <button
            type="button"
            className="btn btn-ghost btn-compact"
            style={{ minHeight: 44 }}
            onClick={() => setWebUpdateInfo(null)}
          >
            Để sau
          </button>
        </div>
      ) : null}

      {/* Thanh nhắc câu hỏi sáng đang mở nếu thu gọn (khớp shell-reopen-morning-question-bar của App) */}
      {challengeOpen && challengeMinimized && (
        <div className="notice-banner notice-warn">
          <span>
            Câu hỏi Báo thức Sáng Chính đang mở — giải xong để tắt hẳn chuông và +1 Chuỗi.
          </span>
          <button
            type="button"
            className="btn btn-primary btn-compact"
            onClick={() => setChallengeMinimized(false)}
          >
            Mở lại câu hỏi
          </button>
        </div>
      )}

      {!isGuestLocalMode &&
        session.user.emailVerified === false &&
        activeTab !== 'profile' && (
          <div className="notice-banner notice-warn" style={{ flexWrap: 'wrap', gap: 8 }}>
            <span style={{ minWidth: 0, overflowWrap: 'anywhere', flex: '1 1 200px' }}>
              Hộp thư <strong>{session.user.email}</strong> chưa xác thực mã 6 số.
            </span>
            <button
              type="button"
              className="btn btn-amber btn-compact"
              style={{ minHeight: 44, whiteSpace: 'nowrap' }}
              onClick={() => {
                setShowGlobalSettings('account');
              }}
            >
              Xác thực ngay
            </button>
          </div>
        )}

      <ToastStack items={toasts} onDismiss={dismissToast} />
      {actionBannerVi && (
        <span className="sr-only" role="status" aria-live="polite">
          {actionBannerVi}
        </span>
      )}

      <NotificationCenterDrawer
        open={showNotifTray}
        items={inboxItems}
        unreadCount={unreadCount}
        loading={inboxLoading}
        errorVi={inboxErrorVi}
        busyReadAll={inboxBusyReadAll}
        onClose={() => setShowNotifTray(false)}
        onRetry={() => void loadInbox()}
        onMarkRead={(item) => {
          if (!item.isRead) {
            setInboxItems((prev) =>
              prev.map((it) =>
                it.notificationId === item.notificationId ? { ...it, isRead: true } : it
              )
            );
            setInboxUnreadCount((c) => Math.max(0, c - 1));
            setNotifications((prev) =>
              prev.map((n) =>
                n.id === item.notificationId ? { ...n, unread: false } : n
              )
            );
            if (!isGuestLocalMode) {
              void iosApi.markNotificationRead(item.notificationId).catch(() => undefined);
            }
          }
          if (item.actionRoute?.includes('cafe')) {
            setShowNotifTray(false);
            setActiveTab('cafe');
          } else if (item.actionRoute?.includes('group')) {
            setShowNotifTray(false);
            setShowGroupsModal(true);
          } else if (item.actionRoute?.includes('profile')) {
            setShowNotifTray(false);
            setActiveTab('profile');
          }
        }}
        onMarkAllRead={() => {
          if (inboxBusyReadAll) return;
          setInboxBusyReadAll(true);
          setInboxItems((prev) => prev.map((it) => ({ ...it, isRead: true })));
          setNotifications((prev) => prev.map((n) => ({ ...n, unread: false })));
          setInboxUnreadCount(0);
          if (isGuestLocalMode) {
            setInboxBusyReadAll(false);
            pushToast('Đã đánh dấu đọc hết thông báo.', 'ok');
            return;
          }
          void iosApi
            .markAllNotificationsRead()
            .then(() => {
              pushToast('Đã đánh dấu đọc hết thông báo.', 'ok');
            })
            .catch(() => {
              pushToast('Đã cập nhật tạm thời, sẽ đồng bộ lại sau.', 'info');
            })
            .finally(() => {
              setInboxBusyReadAll(false);
            });
        }}
      />

      {pendingSyncCount > 0 && !isGuestLocalMode && (
        <div className="notice-banner notice-warn">
          <span>Còn {pendingSyncCount} bài vừa giải sẽ tự gửi lên nhóm ngay khi có mạng.</span>
          <button type="button" className="btn btn-secondary btn-compact" onClick={loadHubData}>
            Gửi ngay
          </button>
        </div>
      )}

      {/* Modal Chuông đang reo (Thử thách vs Báo thức phụ Hoãn 5p) */}
      {ringingAlarm && (
        <WebAlarmRingerModal
          alarm={ringingAlarm}
          onOpenQuestionToStop={(aid) => {
            const subj = ringingAlarm.subjectCode;
            setRingingAlarm(null);
            setWakeGraceTarget(null);
            setActiveAlarmId(aid);
            setChallengeSubjectHint(subj);
            setFromRingingAlarm(true);
            setRingNonce((n) => n + 1);
            setChallengeMinimized(false);
            setChallengeOpen(true);
          }}
          onWakeGrace5m={(alarm) => {
            setRingingAlarm(null);
            setWakeGraceTarget((prev) => ({
              alarm,
              ringAtMs: Date.now() + 5 * 60 * 1000,
              remindersLeft: prev && prev.alarm.alarmId === alarm.alarmId ? prev.remindersLeft : 2,
            }));
            setActionBannerVi(
              'Đã tạm im chuông 5 phút. Làm 1 câu 15 giây bên dưới để đóng hẳn chuông nhé!'
            );
          }}
          onDismissNormalOrAutoStop={() => {
            setRingingAlarm(null);
            setFromRingingAlarm(false);
          }}
          onSnoozeNormal={(alarm, mins) => {
            setRingingAlarm(null);
            setSnoozedTarget({
              alarm,
              ringAtMs: Date.now() + mins * 60 * 1000,
            });
            setActionBannerVi(`Đã hoãn báo thức "${alarm.label}" thêm ${mins} phút.`);
          }}
        />
      )}

      {/* Màn Giải câu hỏi báo thức — luôn mở dạng Popup khóa toàn màn hình (z-index cao nhất), không có nút bỏ qua */}
      {challengeOpen && !challengeMinimized ? (
        <div
          style={{
            position: 'fixed',
            inset: 0,
            zIndex: 9100,
            background: 'var(--bg-paper)',
            overflowY: 'auto',
            padding: '16px 12px calc(env(safe-area-inset-bottom, 0px) + 24px)',
          }}
          role="dialog"
          aria-modal={true}
          aria-label="Thử thách mở khóa báo thức"
        >
          <div style={{ maxWidth: 680, margin: '0 auto' }}>
            <WakeChallengeScreen
              alarmId={activeAlarmId}
              subjectCodeHint={challengeSubjectHint}
              groups={hub?.groups}
              wallet={wallet}
              isGuestLocalMode={isGuestLocalMode}
              fromRingingAlarm={fromRingingAlarm}
              skipOpeningScene={true}
              ringNonce={ringNonce}
              onWalletUpdated={(w) => setWallet(w)}
              onSolveWindowExpired={() => {
                const allList = isGuestLocalMode ? localAlarms : hub?.alarms || [];
                const matched =
                  allList.find((a) => a.alarmId === activeAlarmId) ||
                  (activeAlarmId
                    ? {
                        alarmId: activeAlarmId,
                        localTime: '06:00',
                        timeZone: 'Asia/Ho_Chi_Minh',
                        weekdays: [1, 2, 3, 4, 5, 6, 7],
                        enabled: true,
                        label: 'Báo thức chưa hoàn thành',
                        subjectCode: challengeSubjectHint || 'TOAN',
                        challengeMode: 'short_review' as const,
                        revision: 1,
                        iosSyncStatus: 'synced' as const,
                        iosSyncLabelVi: 'Đã đồng bộ',
                        shortcutUrl: '',
                        wakeChallengeUrl: '',
                      }
                    : null);
                if (matched) {
                  setRingingAlarm(matched);
                }
              }}
              onEnterStudyDesk={(solvedSubjectCode) => {
                const cleanUrl = new URL(window.location.href);
                cleanUrl.searchParams.delete('action');
                cleanUrl.searchParams.delete('alarmId');
                window.history.replaceState({}, '', cleanUrl.pathname + cleanUrl.search);
                const targetSubj =
                  (solvedSubjectCode || challengeSubjectHint || '').trim().toUpperCase() || undefined;
                if (targetSubj && targetSubj !== 'AUTO') {
                  setActiveStudySubject(targetSubj);
                }
                setFromRingingAlarm(false);
                setChallengeOpen(false);
                setChallengeMinimized(false);
                setActiveTab('cafe');
                void loadHubData();
              }}
              onFinishedAndBack={(bannerMsg) => {
                const cleanUrl = new URL(window.location.href);
                cleanUrl.searchParams.delete('action');
                cleanUrl.searchParams.delete('alarmId');
                window.history.replaceState({}, '', cleanUrl.pathname + cleanUrl.search);
                setFromRingingAlarm(false);
                setChallengeOpen(false);
                setChallengeMinimized(false);
                if (bannerMsg) setActionBannerVi(bannerMsg);
                void loadHubData();
              }}
            />
          </div>
        </div>
      ) : null}

      <main key={activeTab} className="main-content mc-tab-enter" style={{ flex: 1 }}>
      {activeTab === 'cafe' ? (
        isGuestLocalMode ? (
          <section className="card card-green" style={{ textAlign: 'center', padding: '24px 16px' }}>
            <h2 className="section-heading" style={{ justifyContent: 'center' }}>
              Đăng nhập để bước vào Quán Cafe Học Tập
            </h2>
            <p style={{ color: 'var(--ink-muted)', marginBottom: 14 }}>
              Phòng học 2D và Đấu giao hữu cần tài khoản để đồng bộ Xu &amp; tiến độ.
            </p>
            <button
              type="button"
              className="btn btn-primary"
              onClick={() => {
                saveStoredSession(null);
                setSession(null);
              }}
            >
              Đăng nhập ngay
            </button>
          </section>
        ) : (
          <ChunkErrorBoundary>
            <Suspense fallback={<div className="skeleton-box" aria-label="Đang mở Quán học" />}>
              <CafeGameScreen
                user={session.user}
                env={iosEnv}
                coins={liveCoins}
                todayFocusMinutes={focusMins}
                topicCatalog={hub?.topicCatalog}
                initialShift={hub?.activeFocusShift}
                groups={hub?.groups}
                wallet={wallet}
                initialChannelId={cafeChannelTarget?.channelId}
                initialZone="solo-study-room"
                initialSubjectCode={
                  activeStudySubject ||
                  hub?.activeFocusShift?.subjectCode ||
                  hub?.alarms?.[0]?.subjectCode ||
                  session.user.selectedSubjects?.[0]
                }
                autoEnterNonce={cafeChannelTarget?.nonce}
                onWalletUpdated={(w) => setWallet(w)}
                onExitGame={() => setActiveTab('today')}
                onRefreshHub={loadHubData}
              />
            </Suspense>
          </ChunkErrorBoundary>
        )
      ) : activeTab === 'profile' ? (
        <ChunkErrorBoundary>
          <Suspense fallback={<div className="skeleton-box" aria-label="Đang mở Hồ sơ" />}>
            <ProfileScreen
            user={session.user}
            hub={hub}
            env={iosEnv}
            isGuestLocalMode={isGuestLocalMode}
            initialSubSection={profileInitialSection}
            themeMode={themeMode}
            onToggleTheme={(next) => setThemeMode(next)}
            onUserUpdated={(nextUser) => {
              const nextSession: StoredAuthSession = {
                ...session,
                user: nextUser,
              };
              saveStoredSession(nextSession);
              setSession(nextSession);
            }}
            onEditProfileAndPlan={() => setShowOnboardingPlan(true)}
            onOpenMistakeRepair={(subj) =>
              setPracticeModalOpts({
                subTab: 'exam',
                subjectCode: subj,
                repairMistakes: true,
              })
            }
            onOpenGroupsModal={() => setShowGroupsModal(true)}
            onTriggerQuickAction={handleTriggerShortcutAction}
            onRequireLogin={() => {
              saveStoredSession(null);
              setSession(null);
            }}
            onLogout={async () => {
              await iosApi.logout();
              setSession(null);
              setHub(null);
              setWallet(null);
            }}
            onAccountDeleted={() => {
              setSession(null);
              setHub(null);
              setWallet(null);
            }}
          />
          </Suspense>
        </ChunkErrorBoundary>
      ) : (
        <>
          {loadingHub && !hub && !isGuestLocalMode && (
            <div>
              <div className="skeleton-box" />
              <div className="skeleton-box" />
            </div>
          )}

          {hubErrorVi && !hub && !isGuestLocalMode && (
            <div className="card">
              <h2 className="section-heading">Chưa tải được dữ liệu</h2>
              <p style={{ marginTop: 0 }}>{hubErrorVi}</p>
              <button type="button" className="btn btn-primary btn-full" onClick={loadHubData}>
                Thử lại
              </button>
            </div>
          )}

          {(hub || isGuestLocalMode) && (
            <TodayDashboardScreen
              user={session.user}
              hub={hub}
              localAlarms={localAlarms}
              groupCount={effectiveCgHub.groups.length}
              isGuestLocalMode={isGuestLocalMode}
              wallet={wallet}
              progress={progress}
              confirmedPlan={confirmedPlan}
              actionBannerVi={null}
              onPlanUpdated={(nextPlan) => setConfirmedPlan(nextPlan)}
              onWalletUpdated={(nextWallet) => setWallet(nextWallet)}
              onOpenAlarmEditor={(opts) => setAlarmEditorTarget(opts)}
              onToggleAlarmEnabled={handleToggleAlarm}
              onPreviewAlarmRing={(al) => {
                soundEngine.unlockAlarmAudioAndWakeLock();
                setRingingAlarm(al);
              }}
              onStartWakeChallengeNow={(aid, subj) => {
                setActiveAlarmId(aid);
                setChallengeSubjectHint(subj);
                setFromRingingAlarm(false);
                setChallengeMinimized(false);
                setChallengeOpen(true);
              }}
              onOpenPracticeModal={(opts) => setPracticeModalOpts(opts || { subTab: 'exam' })}
              onOpenGroupsModal={() => setShowGroupsModal(true)}
              onOpenOnboardingPlan={() => setShowOnboardingPlan(true)}
              onSwitchToCafeTab={() => setActiveTab('cafe')}
              onTriggerQuickAction={handleTriggerShortcutAction}
              wakeGraceEndsAt={wakeGraceTarget?.ringAtMs ?? null}
              onMorningMicroQuizSolved={() => {
                setWakeGraceTarget(null);
                void loadHubData();
              }}
              onRefreshHub={loadHubData}
            />
          )}
        </>
      )}
      </main>

      {/* Nút nổi Thú cưng Mầm Sáng kéo thả tự do trên Tab Báo thức (khớp 1:1 FloatingMiniPetOverlay của App Android) */}
      {activeTab === 'today' && !challengeOpen && !isGuestLocalMode && hub && (showFloatingPet || !petCollapsed) && (
        <FloatingMiniPetOverlay
          primaryGroup={primaryGroup}
          groupCount={effectiveCgHub.groups.length}
          collapsed={petCollapsed}
          onToggleCollapsed={setPetCollapsed}
          onOpenGroupsModal={() => setShowGroupsModal(true)}
        />
      )}

      <ChunkErrorBoundary>
        <Suspense fallback={<div className="skeleton-box" aria-label="Đang mở..." />}>
        {/* Modal Khởi tạo Hồ sơ & Xác nhận Kế hoạch học tập */}
        {showOnboardingPlan && (
          <OnboardingPlanModal
            user={session.user}
            isGuestLocalMode={isGuestLocalMode}
            onCompleted={(updatedUser, nextPlan) => {
              const nextSess = { ...session, user: updatedUser };
              saveStoredSession(nextSess);
              setSession(nextSess);
              setConfirmedPlan(nextPlan);
              setShowOnboardingPlan(false);
              void loadHubData();
            }}
            onClose={() => setShowOnboardingPlan(false)}
          />
        )}

        {/* Modal Tạo / Sửa Báo thức 2 chế độ */}
        {alarmEditorTarget && (
          <AlarmEditorModal
            existingAlarm={alarmEditorTarget.existing}
            defaultMode={alarmEditorTarget.defaultMode}
            defaultTime={alarmEditorTarget.defaultTime}
            defaultLabel={alarmEditorTarget.defaultLabel}
            timetableSlots={timetableSlots}
            isGuestLocalMode={isGuestLocalMode}
            onSaved={(saved) => {
              soundEngine.unlockAlarmAudioAndWakeLock();
              if (isGuestLocalMode) {
                const exists = localAlarms.some((a) => a.alarmId === saved.alarmId);
                const next = exists
                  ? localAlarms.map((a) => (a.alarmId === saved.alarmId ? saved : a))
                  : [...localAlarms, saved];
                setLocalAlarms(next);
                saveLocalGuestAlarms(next);
              } else {
                setHub((prev) => {
                  if (!prev) return prev;
                  const exists = prev.alarms.some((a) => a.alarmId === saved.alarmId);
                  const nextAlarms = exists
                    ? prev.alarms.map((a) => (a.alarmId === saved.alarmId ? saved : a))
                    : [...prev.alarms, saved];
                  return { ...prev, alarms: nextAlarms };
                });
                void loadHubData();
              }
              setAlarmEditorTarget(null);
              setActionBannerVi(`Đã lưu báo thức ${saved.localTime} (${saved.label}) — loa chuông tăng dần âm lượng đã sẵn sàng.`);
            }}
            onDeleted={(deletedId) => {
              if (isGuestLocalMode) {
                const next = localAlarms.filter((a) => a.alarmId !== deletedId);
                setLocalAlarms(next);
                saveLocalGuestAlarms(next);
              } else {
                void loadHubData();
              }
              setAlarmEditorTarget(null);
              setActionBannerVi('Đã xóa báo thức.');
            }}
            onPreviewRing={(al) => setRingingAlarm(al)}
            onClose={() => setAlarmEditorTarget(null)}
          />
        )}

        {/* Modal Không gian Luyện đề 10 môn & Trợ giảng */}
        {practiceModalOpts && (
          <div
            className="modal-backdrop"
            role="dialog"
            aria-modal="true"
            aria-label="Không gian Luyện đề và Trợ giảng"
          >
            <div className="modal-sheet" style={{ maxWidth: 820, width: '100%' }}>
              <AiPracticeAndTutorScreen
                user={session.user}
                initialSubTab={practiceModalOpts.subTab}
                initialSubjectCode={practiceModalOpts.subjectCode}
                initialQuestionCount={practiceModalOpts.questionCount}
                initialTimedExam={practiceModalOpts.timedExam}
                repairMistakesMode={practiceModalOpts.repairMistakes}
                activeGroupId={hub?.groups?.[0]?.groupId || null}
                onClose={() => setPracticeModalOpts(null)}
                onRefreshHub={loadHubData}
              />
            </div>
          </div>
        )}

        {/* Modal Nhóm Giữ Chuỗi & Mầm Sáng */}
        {showGroupsModal && hub && (
          <CommitmentGroupsModal
            hub={hub}
            initialCommitmentHub={effectiveCgHub}
            onCommitmentHubUpdated={(next) => setCommitmentHub(next)}
            onRefreshHub={loadHubData}
            onOpenPracticeExam={(opts) =>
              setPracticeModalOpts({
                subTab: 'exam',
                subjectCode: opts.subjectCode,
                questionCount: opts.questionCount,
                timedExam: opts.timedExam,
              })
            }
            onOpenGroupCafeRoom={(opts) => {
              if (opts.subjectCode) {
                setActiveStudySubject(opts.subjectCode.toUpperCase());
              }
              setCafeChannelTarget({
                channelId: opts.channelId,
                nonce: Date.now(),
              });
              setActiveTab('cafe');
            }}
            onClose={() => setShowGroupsModal(false)}
          />
        )}

        {showGlobalSettings && (
          <SettingsModal
            user={session.user}
            hub={hub}
            env={iosEnv}
            isGuestLocalMode={isGuestLocalMode}
            initialTab={showGlobalSettings}
            themeMode={themeMode}
            onToggleTheme={(next) => setThemeMode(next)}
            onUserUpdated={(nextUser) => {
              const nextSession: StoredAuthSession = {
                ...session,
                user: nextUser,
              };
              saveStoredSession(nextSession);
              setSession(nextSession);
            }}
            onTriggerQuickAction={handleTriggerShortcutAction}
            onRefreshHub={loadHubData}
            onRequireLogin={() => {
              saveStoredSession(null);
              setSession(null);
            }}
            onLogout={async () => {
              await iosApi.logout();
              setShowGlobalSettings(null);
              setSession(null);
              setHub(null);
              setWallet(null);
            }}
            onAccountDeleted={() => {
              setShowGlobalSettings(null);
              setSession(null);
              setHub(null);
              setWallet(null);
            }}
            onClose={() => setShowGlobalSettings(null)}
          />
        )}
        </Suspense>
      </ChunkErrorBoundary>

      {/* Thanh điều hướng đáy đúng 3 Tab chuẩn App Android: Báo thức | Game Cafe | Hồ sơ */}
      <nav className="bottom-nav" aria-label="Điều hướng chính">
        <div className="bottom-nav-inner">
          <button
            type="button"
            className={`btn btn-compact ${activeTab === 'today' ? 'btn-primary' : 'btn-secondary'}`}
            onClick={() => {
              soundEngine.playUiTap();
              setActiveTab('today');
            }}
          >
            Báo thức
          </button>
          <button
            type="button"
            className={`btn btn-compact ${activeTab === 'cafe' ? 'btn-primary' : 'btn-secondary'}`}
            onClick={() => {
              soundEngine.playUiTap();
              setActiveTab('cafe');
            }}
          >
            Game Cafe
          </button>
          <button
            type="button"
            className={`btn btn-compact ${activeTab === 'profile' ? 'btn-primary' : 'btn-secondary'}`}
            onClick={() => {
              soundEngine.playUiTap();
              setProfileInitialSection('overview');
              setActiveTab('profile');
            }}
          >
            Hồ sơ
          </button>
        </div>
      </nav>
    </div>
  );
};
