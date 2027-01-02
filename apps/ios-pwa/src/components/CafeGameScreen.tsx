import React, { useEffect, useRef, useState } from 'react';
import { iosApi, t223CafeApi } from '../lib/apiClient';
import { CAFE_PLAYABLE_HEROES, loadCafePreferences } from '../lib/catalog';
import { IosEnvironment, detectIosEnvironment } from '../lib/iosBridge';
import { loadStoredSession } from '../lib/offlineStore';
import { soundEngine } from '../lib/soundEngine';
import { CURRENT_WEB_BUILD_ID } from '../lib/updateChecker';
import {
  ActiveFocusShift,
  CafeStoryProgressResponse,
  ExamMatrixItem,
  GroupItem,
  SharedWalletSnapshot,
  StudentUser,
  TopicOption,
} from '../types';
import { BossBattleArena } from './BossBattleArena';
import { LeaderboardAndTitlesPanel } from './LeaderboardAndTitlesPanel';
import { FriendlyPvpPanel } from './StudyRoomsAndPvpPanel';
import { TopicSelectorBar } from './TopicSelectorBar';

export function computeLandscapeJoystickVector(
  rawDx: number,
  rawDy: number,
  maxRadius: number,
  isRotated90Cw: boolean
): { normX: number; normY: number; knobX: number; knobY: number } {
  const localDx = isRotated90Cw ? rawDy : rawDx;
  const localDy = isRotated90Cw ? -rawDx : rawDy;
  const dist = Math.hypot(localDx, localDy);
  const safeMax = Math.max(12, maxRadius);
  if (dist < 2) {
    return { normX: 0, normY: 0, knobX: 0, knobY: 0 };
  }
  const clamped = Math.min(dist, safeMax);
  const ratio = clamped / dist;
  const knobX = localDx * ratio;
  const knobY = localDy * ratio;
  return {
    normX: Number((knobX / safeMax).toFixed(3)),
    normY: Number((knobY / safeMax).toFixed(3)),
    knobX: Math.round(knobX),
    knobY: Math.round(knobY),
  };
}

export function isSpaSelfEmbedHtml(html: string): boolean {
  const lower = (html || '').toLowerCase();
  if (!lower) return false;
  const hasGodot =
    lower.includes('godot_config') ||
    lower.includes('godot_engine') ||
    lower.includes('new engine(') ||
    lower.includes('data-godot');
  if (hasGodot) return false;
  return (
    lower.includes('id="root"') ||
    lower.includes("id='root'") ||
    lower.includes('/src/main.tsx') ||
    lower.includes('mindclock-ios-pwa') ||
    lower.includes('/@vite/client')
  );
}

interface CafeGameScreenProps {
  user: StudentUser;
  env?: IosEnvironment;
  coins: number;
  todayFocusMinutes: number;
  topicCatalog?: Record<string, TopicOption[]>;
  initialShift?: ActiveFocusShift | null;
  groups?: GroupItem[];
  wallet?: SharedWalletSnapshot | null;
  initialChannelId?: string;
  initialSubjectCode?: string;
  initialZone?: 'cafe-main' | 'solo-study-room' | 'group-study-room' | 'boss-arena';
  autoEnterNonce?: number;
  onWalletUpdated?: (wallet: SharedWalletSnapshot) => void;
  onExitGame?: () => void;
  onRefreshHub: () => Promise<void>;
}

const CAFE_DRINKS = [
  { name: 'Cà phê sữa', cost: 10 },
  { name: 'Trà đào cam', cost: 12 },
  { name: 'Ca cao nóng', cost: 15 },
  { name: 'Đèn hoàng hôn', cost: 25 },
];

export const CafeGameScreen: React.FC<CafeGameScreenProps> = ({
  user,
  env: envProp,
  coins,
  todayFocusMinutes,
  wallet,
  initialChannelId,
  initialSubjectCode,
  initialZone,
  autoEnterNonce = 0,
  onWalletUpdated,
  onExitGame,
  onRefreshHub,
}) => {
  const env = envProp || detectIosEnvironment();
  const [spaceTab, setSpaceTab] = useState<'world2d' | 'boss' | 'duel' | 'leaderboard'>('world2d');
  const [selectedGrade, setSelectedGrade] = useState<string>(() =>
    String(user.gradeBand || '12').includes('10')
      ? '10'
      : String(user.gradeBand || '12').includes('11')
        ? '11'
        : '12'
  );
  const [selectedTopicId, setSelectedTopicId] = useState<string>('');
  const [show2dPanel, setShow2dPanel] = useState<boolean>(false);
  const [storyData, setStoryData] = useState<CafeStoryProgressResponse | null>(null);
  const [questNoticeVi, setQuestNoticeVi] = useState<string | null>(null);
  const [focusMinutes, setFocusMinutes] = useState<number>(25);
  const [focusSecondsLeft, setFocusSecondsLeft] = useState<number>(25 * 60);
  const [focusRunning, setFocusRunning] = useState<boolean>(false);
  const [focusNoticeVi, setFocusNoticeVi] = useState<string | null>(null);
  const iframeRef = useRef<HTMLIFrameElement | null>(null);
  const [loaded, setLoaded] = useState(false);
  const [godotUnavailable, setGodotUnavailable] = useState(false);
  const [fullscreen, setFullscreen] = useState(false);
  const forceLandscapeRotate = true;
  const [isPortraitViewport, setIsPortraitViewport] = useState<boolean>(() =>
    typeof window !== 'undefined' ? window.innerHeight > window.innerWidth : false
  );
  const [showTouchJoy, setShowTouchJoy] = useState<boolean>(() =>
    Boolean(env.isIos || env.isAndroid)
  );
  const [joyKnob, setJoyKnob] = useState<{ x: number; y: number }>({ x: 0, y: 0 });
  const joyOriginRef = useRef<{ pointerId: number; startX: number; startY: number } | null>(null);

  const [selectedChannel, setSelectedChannel] = useState<string>(initialChannelId || 'channel_01');
  const [selectedSubject, setSelectedSubject] = useState<string>(
    () => (initialSubjectCode || user.selectedSubjects?.[0] || 'TOAN').toUpperCase()
  );
  const [shouldAutoEnter, setShouldAutoEnter] = useState<boolean>(() =>
    Boolean(initialChannelId || user.cafeHeroId || loadCafePreferences().heroId)
  );
  const [showBaristaDrawer, setShowBaristaDrawer] = useState(false);
  const [shopNoticeVi, setShopNoticeVi] = useState<string | null>(null);
  const [buyingItem, setBuyingItem] = useState(false);
  const [activeMatrix, setActiveMatrix] = useState<ExamMatrixItem | null>(null);

  useEffect(() => {
    if (typeof window === 'undefined') return;
    const syncViewport = () => {
      setIsPortraitViewport(window.innerHeight > window.innerWidth);
    };
    window.addEventListener('resize', syncViewport);
    window.addEventListener('orientationchange', syncViewport);
    return () => {
      window.removeEventListener('resize', syncViewport);
      window.removeEventListener('orientationchange', syncViewport);
    };
  }, []);

  useEffect(() => {
    if (!initialSubjectCode) return;
    const norm = initialSubjectCode.trim().toUpperCase();
    if (norm && norm !== 'AUTO') {
      setSelectedSubject(norm);
    }
  }, [initialSubjectCode]);

  useEffect(() => {
    if (!initialChannelId) return;
    setSelectedChannel(initialChannelId);
    setShouldAutoEnter(true);
    setSpaceTab('world2d');
  }, [initialChannelId, autoEnterNonce]);

  useEffect(() => {
    if (spaceTab !== 'world2d') return;
    let cancelled = false;
    const probeUrl = `/godot-cafe/index.html?v=${encodeURIComponent(CURRENT_WEB_BUILD_ID)}`;
    if (typeof fetch !== 'function') return;
    fetch(probeUrl, { method: 'GET', cache: 'no-store' })
      .then(async (res) => {
        if (cancelled) return;
        if (!res.ok) {
          setGodotUnavailable(true);
          setLoaded(false);
          return;
        }
        const text = await res.text();
        if (cancelled) return;
        if (isSpaSelfEmbedHtml(text)) {
          setGodotUnavailable(true);
          setLoaded(false);
        }
      })
      .catch(() => {
        // Keep current state offline/unit tests unless frame proves invalid
      });
    return () => {
      cancelled = true;
    };
  }, [spaceTab]);

  useEffect(() => {
    let cancelled = false;
    const stored = loadStoredSession();
    if (!stored?.idToken || stored.idToken === 'local_guest_alarm_only') {
      setActiveMatrix(null);
      return;
    }
    const pickActive = (list: ExamMatrixItem[]): ExamMatrixItem | null => {
      const actives = list.filter((m) => m.status === 'active' && m.cells.length > 0);
      if (actives.length === 0) return null;
      const targetSubj = (selectedSubject || '').toUpperCase();
      return (
        actives.find((m) => m.subjectCode.toUpperCase() === targetSubj) || actives[0]
      );
    };
    iosApi
      .fetchExamMatricesVault('personal')
      .then(async (personalList) => {
        const picked = pickActive(personalList);
        if (picked) {
          if (!cancelled) setActiveMatrix(picked);
          return;
        }
        const groupList = await iosApi.fetchExamMatricesVault('group').catch(() => []);
        if (!cancelled) setActiveMatrix(pickActive(groupList));
      })
      .catch(() => undefined);
    return () => {
      cancelled = true;
    };
  }, [user.userId, selectedSubject]);

  const sendJoyToGodot = (jx: number, jy: number) => {
    const win = iframeRef.current?.contentWindow as
      | (Window & { _godotSetJoy?: (x: number, y: number) => void })
      | null;
    if (win && typeof win._godotSetJoy === 'function') {
      win._godotSetJoy(jx, jy);
    }
  };

  const pushStateIntoGodot = () => {
    const win = iframeRef.current?.contentWindow as
      | (Window & {
          _godotReceiveHostState?: (json: string) => void;
          MindClockGodotReceive?: (json: string) => void;
          MindClockHost?: Record<string, unknown>;
        })
      | null;
    if (!win) return;

    const stored = loadStoredSession();
    const token =
      stored?.idToken && stored.idToken !== 'local_guest_alarm_only' ? stored.idToken : '';
    const audioCfg = soundEngine.getSettings();
    const cafePrefs = loadCafePreferences();
    const prefersReduced =
      cafePrefs.reduceMotion ||
      (typeof window !== 'undefined' &&
        typeof window.matchMedia === 'function' &&
        window.matchMedia('(prefers-reduced-motion: reduce)').matches);

    const hostPayload = {
      alias: user.alias,
      userId: user.userId,
      heroId: user.cafeHeroId || cafePrefs.heroId,
      channelId: selectedChannel,
      subjectCode: selectedSubject || undefined,
      initialZone: initialZone || undefined,
      activeMatrixId: activeMatrix?.id || undefined,
      activeMatrixTitle: activeMatrix?.titleVi || undefined,
      activeMatrixSubject: activeMatrix?.subjectCode || undefined,
      activeMatrixTopics: activeMatrix
        ? [...activeMatrix.cells]
            .filter((c) => c.userConfirmed)
            .sort((a, b) => (b.armorRemaining > 0 ? 1 : 0) - (a.armorRemaining > 0 ? 1 : 0) || b.armorRemaining - a.armorRemaining)
            .map((c) => ({ cellId: c.id, topicId: c.topicId, topicTitleVi: c.topicTitleVi }))
        : undefined,
      autoEnterCafe: shouldAutoEnter,
      gradeLevel: user.gradeBand || 'Lớp 12',
      coins: wallet?.coins ?? coins,
      stars: wallet?.stars ?? 0,
      todayFocusMinutes,
      apiBaseUrl: typeof window !== 'undefined' ? window.location.origin : '',
      authToken: token,
      audioMuted:
        audioCfg.ambienceSlider <= 0.001 &&
        audioCfg.sfxSlider <= 0.001 &&
        audioCfg.voiceSlider <= 0.001,
      bgmVolume: audioCfg.ambienceSlider,
      sfxVolume: audioCfg.sfxSlider,
      voiceVolume: audioCfg.voiceSlider,
      fpsLimit: cafePrefs.fpsLimit,
      graphicsQuality: cafePrefs.graphicsQuality,
      reduceMotion: prefersReduced,
    };

    const handleGodotEvent = (raw: string) => {
      try {
        const evt = JSON.parse(raw) as { event?: string; inviteUrl?: string; roomCode?: string };
        if (evt.event === 'godotReady') {
          if (typeof win._godotReceiveHostState === 'function') {
            win._godotReceiveHostState(JSON.stringify(hostPayload));
          }
          return;
        }
        if (evt.event === 'shareRoomInvite') {
          const shareUrl = evt.inviteUrl || `${window.location.origin}/?room=${encodeURIComponent(evt.roomCode || selectedChannel)}`;
          if (navigator.share) {
            void navigator.share({ title: 'Học chung MindClock', text: 'Vào bàn học chung với mình nhé!', url: shareUrl }).catch(() => undefined);
          } else if (navigator.clipboard?.writeText) {
            void navigator.clipboard.writeText(shareUrl).catch(() => undefined);
          }
          setShopNoticeVi(`Đã sao chép link mời bạn: ${evt.roomCode || selectedChannel}`);
          return;
        }
        if (
          evt.event === 'burnClockClaim' ||
          evt.event === 'orderDrink' ||
          evt.event === 'buyOrToggleDecor' ||
          evt.event === 'buyStreakShield' ||
          evt.event === 'bossVictory' ||
          evt.event === 'awardStudyProgress' ||
          evt.event === 'awardBossVictory' ||
          evt.event === 'learningAttempt' ||
          evt.event === 'spendCafeCoins' ||
          evt.event === 'heroSelected'
        ) {
          window.setTimeout(() => {
            void onRefreshHub();
          }, 900);
        }
      } catch {
        return;
      }
    };

    win.MindClockHost = Object.assign(win.MindClockHost || {}, {
      emitToNative: handleGodotEvent,
      postMessage: handleGodotEvent,
      pendingState: hostPayload,
    });

    const jsonState = JSON.stringify(hostPayload);
    if (typeof win._godotReceiveHostState === 'function') {
      win._godotReceiveHostState(jsonState);
    } else if (typeof win.MindClockGodotReceive === 'function') {
      win.MindClockGodotReceive(jsonState);
    }
  };

  const pushStateRef = useRef<() => void>(() => undefined);
  pushStateRef.current = pushStateIntoGodot;
  const onRefreshHubRef = useRef(onRefreshHub);
  onRefreshHubRef.current = onRefreshHub;
  const loadTimerRef = useRef<number | null>(null);

  useEffect(() => {
    const onMessage = (ev: MessageEvent) => {
      if (ev.data?.source === 'mindclock_godot' && typeof ev.data.payload === 'string') {
        try {
          const evt = JSON.parse(ev.data.payload) as { event?: string };
          if (evt.event === 'godotReady') {
            pushStateRef.current();
            return;
          }
          if (
            evt.event === 'burnClockClaim' ||
            evt.event === 'orderDrink' ||
            evt.event === 'buyOrToggleDecor' ||
            evt.event === 'buyStreakShield' ||
            evt.event === 'bossVictory' ||
            evt.event === 'awardStudyProgress' ||
            evt.event === 'awardBossVictory' ||
            evt.event === 'learningAttempt' ||
            evt.event === 'spendCafeCoins' ||
            evt.event === 'heroSelected'
          ) {
            window.setTimeout(() => {
              void onRefreshHubRef.current();
            }, 900);
          }
        } catch {
          return;
        }
      }
    };
    window.addEventListener('message', onMessage);
    return () => {
      window.removeEventListener('message', onMessage);
      if (loadTimerRef.current !== null) {
        window.clearTimeout(loadTimerRef.current);
        loadTimerRef.current = null;
      }
    };
  }, []);

  useEffect(() => {
    if (loaded && spaceTab === 'world2d') {
      pushStateIntoGodot();
    }
  }, [
    loaded,
    spaceTab,
    coins,
    wallet?.coins,
    wallet?.stars,
    todayFocusMinutes,
    user.alias,
    user.gradeBand,
    user.cafeHeroId,
    shouldAutoEnter,
    selectedChannel,
    selectedSubject,
    activeMatrix,
  ]);

  const handleBuyBarista = async (itemName: string, cost: number) => {
    if (buyingItem) return;
    setBuyingItem(true);
    setShopNoticeVi(null);
    try {
      const updated = await iosApi.buyWalletItem(
        'cafe_item',
        `cafe_buy_${Date.now()}_${Math.random().toString(36).slice(2, 6)}`,
        { payWith: 'coins', costOverride: cost, itemName }
      );
      soundEngine.playRewardChime('correct');
      onWalletUpdated?.(updated);
      setShopNoticeVi(`Đã gọi "${itemName}" (-${cost} Xu)!`);
      await onRefreshHub();
    } catch (err) {
      setShopNoticeVi(err instanceof Error ? err.message : 'Chưa đủ Xu hoặc chưa gọi được món.');
    } finally {
      setBuyingItem(false);
    }
  };

  const curHero =
    CAFE_PLAYABLE_HEROES.find((h) => h.id === (user.cafeHeroId || loadCafePreferences().heroId)) ||
    CAFE_PLAYABLE_HEROES[0];

  const handleInviteFriend = async () => {
    soundEngine.playUiTap();
    const roomParam = selectedChannel && selectedChannel !== 'channel_01' ? selectedChannel : `MC-${(user.userId || '1234').slice(-4).toUpperCase()}`;
    const url = `${window.location.origin}/?room=${encodeURIComponent(roomParam)}`;
    try {
      if (typeof navigator !== 'undefined' && navigator.share) {
        await navigator.share({ title: 'Học chung MindClock', text: 'Vào bàn học chung nhé!', url });
      } else if (typeof navigator !== 'undefined' && navigator.clipboard?.writeText) {
        await navigator.clipboard.writeText(url);
      }
      setShopNoticeVi(`Đã sao chép link mời bạn (${roomParam})`);
    } catch {
      setShopNoticeVi(`Mã phòng học chung: ${roomParam}`);
    }
  };

  const loadStoryProgress = () => {
    t223CafeApi
      .fetchCafeStoryProgress()
      .then((res) => setStoryData(res))
      .catch(() => undefined);
  };

  useEffect(() => {
    loadStoryProgress();
  }, [user.userId]);

  useEffect(() => {
    if (!focusRunning) return;
    const t = window.setInterval(() => {
      setFocusSecondsLeft((prev) => {
        if (prev <= 1) {
          setFocusRunning(false);
          setFocusNoticeVi(`Hoàn thành ca học ${focusMinutes} phút! Nghỉ mắt 5 phút nhé.`);
          return 0;
        }
        return prev - 1;
      });
    }, 1000);
    return () => window.clearInterval(t);
  }, [focusRunning, focusMinutes]);

  const handleClaimQuest = async (questId: string) => {
    setQuestNoticeVi(null);
    try {
      const res = await t223CafeApi.claimCafeQuest(questId);
      setQuestNoticeVi(res.messageVi);
      loadStoryProgress();
      await onRefreshHub();
    } catch {
      setQuestNoticeVi('Chưa nhận được thưởng lúc này. Bạn thử lại nhé.');
    }
  };

  const focusMm = String(Math.floor(focusSecondsLeft / 60)).padStart(2, '0');
  const focusSs = String(focusSecondsLeft % 60).padStart(2, '0');

  return (
    <div style={{ paddingBottom: 24, display: 'grid', gap: 12 }}>
      {/* Thanh đầu Quán học gọn gàng: chống tràn & cắt chữ trên mobile 390px */}
      <div className="card" style={{ margin: 0, padding: '12px 14px', display: 'grid', gap: 10 }}>
        <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: 8, flexWrap: 'wrap' }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: 8, flexWrap: 'wrap', minWidth: 0 }}>
            <strong style={{ fontSize: '1.02rem' }}>Quán Học Bình Minh</strong>
            {storyData?.equippedTitle && (
              <span className="pill pill-amber">{storyData.equippedTitle.nameVi}</span>
            )}
            <span className="pill pill-green">{storyData?.coins ?? wallet?.coins ?? coins} Xu</span>
          </div>
          <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
            <button
              type="button"
              className="btn btn-amber btn-compact"
              style={{ minHeight: 44, whiteSpace: 'nowrap' }}
              onClick={() => void handleInviteFriend()}
            >
              Mời bạn
            </button>
            {onExitGame && (
              <button
                type="button"
                className="btn btn-secondary btn-compact"
                style={{ minHeight: 44, whiteSpace: 'nowrap' }}
                onClick={() => {
                  sendJoyToGodot(0, 0);
                  setJoyKnob({ x: 0, y: 0 });
                  setFullscreen(false);
                  onExitGame();
                }}
              >
                Thoát game
              </button>
            )}
          </div>
        </div>

        <div className="mc-tab-wrap" role="tablist" aria-label="Khu vực Quán Học">
          <button
            type="button"
            role="tab"
            aria-selected={spaceTab === 'world2d'}
            className={`btn btn-compact ${spaceTab === 'world2d' ? 'btn-primary' : 'btn-secondary'}`}
            style={{ minHeight: 44, flex: '1 1 82px', whiteSpace: 'nowrap' }}
            onClick={() => {
              soundEngine.playUiTap();
              setSpaceTab('world2d');
            }}
          >
            Quán học
          </button>
          <button
            type="button"
            role="tab"
            aria-selected={spaceTab === 'boss'}
            className={`btn btn-compact ${spaceTab === 'boss' ? 'btn-primary' : 'btn-secondary'}`}
            style={{ minHeight: 44, flex: '1 1 82px', whiteSpace: 'nowrap' }}
            onClick={() => {
              soundEngine.playUiTap();
              setSpaceTab('boss');
            }}
          >
            Săn Boss
          </button>
          <button
            type="button"
            role="tab"
            aria-selected={spaceTab === 'duel'}
            className={`btn btn-compact ${spaceTab === 'duel' ? 'btn-primary' : 'btn-secondary'}`}
            style={{ minHeight: 44, flex: '1 1 82px', whiteSpace: 'nowrap' }}
            onClick={() => {
              soundEngine.playUiTap();
              setSpaceTab('duel');
            }}
          >
            Đấu 1v1
          </button>
          <button
            type="button"
            role="tab"
            aria-selected={spaceTab === 'leaderboard'}
            className={`btn btn-compact ${spaceTab === 'leaderboard' ? 'btn-primary' : 'btn-secondary'}`}
            style={{ minHeight: 44, flex: '1 1 82px', whiteSpace: 'nowrap' }}
            onClick={() => {
              soundEngine.playUiTap();
              setSpaceTab('leaderboard');
            }}
          >
            Bảng vàng
          </button>
        </div>
      </div>

      {/* Bộ chọn Khối -> Môn -> Chuyên đề rõ ràng */}
      {(spaceTab === 'world2d' || spaceTab === 'boss') && (
        <TopicSelectorBar
          grade={selectedGrade}
          subjectCode={selectedSubject}
          topicId={selectedTopicId}
          onChangeGrade={setSelectedGrade}
          onChangeSubject={(nextSubj) => {
            setSelectedSubject(nextSubj);
            setShouldAutoEnter(true);
          }}
          onChangeTopic={(tid) => setSelectedTopicId(tid)}
          compact
        />
      )}

      {spaceTab === 'leaderboard' ? (
        <LeaderboardAndTitlesPanel
          defaultSubjectCode={selectedSubject}
          onTitleEquipped={() => loadStoryProgress()}
        />
      ) : spaceTab === 'boss' ? (
        <BossBattleArena
          grade={selectedGrade}
          subjectCode={selectedSubject}
          topicId={selectedTopicId}
          onBattleFinished={() => {
            loadStoryProgress();
            void onRefreshHub();
          }}
        />
      ) : spaceTab === 'duel' ? (
        <FriendlyPvpPanel user={user} />
      ) : (
        <>
          {/* Đồng hồ học tập tập trung (Mind + Clock) */}
          <section className="card mc-focus-ring-card" aria-label="Đồng hồ tập trung">
            <div className="row-between" style={{ flexWrap: 'wrap', gap: 6 }}>
              <strong>Đồng hồ tập trung</strong>
              <span className="pill pill-green">Hôm nay: {todayFocusMinutes} phút</span>
            </div>
            <div className="mc-focus-digits">{focusMm}:{focusSs}</div>
            <div style={{ display: 'flex', justifyContent: 'center', gap: 6, flexWrap: 'wrap' }}>
              {[15, 25, 45, 50].map((mins) => (
                <button
                  key={mins}
                  type="button"
                  className={`btn btn-compact ${focusMinutes === mins ? 'btn-primary' : 'btn-secondary'}`}
                  style={{ minHeight: 44, minWidth: 58 }}
                  disabled={focusRunning}
                  onClick={() => {
                    setFocusMinutes(mins);
                    setFocusSecondsLeft(mins * 60);
                    setFocusNoticeVi(null);
                  }}
                >
                  {mins}p
                </button>
              ))}
            </div>
            <div style={{ display: 'flex', justifyContent: 'center', gap: 8, flexWrap: 'wrap' }}>
              <button
                type="button"
                className="btn btn-primary"
                style={{ minHeight: 44, minWidth: 120 }}
                onClick={() => {
                  setFocusNoticeVi(null);
                  setFocusRunning((r) => !r);
                }}
              >
                {focusRunning ? 'Tạm dừng' : 'Bắt đầu học'}
              </button>
              <button
                type="button"
                className="btn btn-amber"
                style={{ minHeight: 44 }}
                onClick={() => setSpaceTab('boss')}
              >
                Thử sức Boss
              </button>
            </div>
            {focusNoticeVi && (
              <div className="notice-banner notice-info">{focusNoticeVi}</div>
            )}
          </section>

          {/* Cốt truyện 4 chương 4:59 sáng */}
          {Array.isArray(storyData?.chapters) && storyData.chapters.length > 0 && (
            <section className="card" style={{ display: 'grid', gap: 10 }}>
              <div className="row-between" style={{ flexWrap: 'wrap', gap: 6 }}>
                <h3 style={{ margin: 0 }}>Cốt truyện 4:59 sáng</h3>
                <span className="pill pill-amber">Đã hạ {storyData.bossWins ?? 0} Boss</span>
              </div>
              <div className="mc-story-grid">
                {storyData.chapters.map((ch) => (
                  <div
                    key={ch.chapterId}
                    className={`mc-story-card ${ch.unlocked ? 'mc-story-unlocked' : ''}`}
                  >
                    <div className="row-between" style={{ gap: 6 }}>
                      <strong style={{ fontSize: '0.9rem' }}>{ch.titleVi}</strong>
                      <span className={`pill ${ch.unlocked ? 'pill-green' : 'pill-muted'}`}>
                        {ch.unlocked ? 'Đã mở' : `${ch.progressPercent}%`}
                      </span>
                    </div>
                    <p style={{ margin: 0, fontSize: '0.82rem', color: 'var(--ink-muted)' }}>
                      {ch.unlocked ? `“${ch.quoteVi}”` : ch.requirementVi}
                    </p>
                  </div>
                ))}
              </div>
            </section>
          )}

          {/* Nhiệm vụ Ngày & Tuần */}
          {Array.isArray(storyData?.quests) && storyData.quests.length > 0 && (
            <section className="card" style={{ display: 'grid', gap: 8 }}>
              <h3 style={{ margin: 0 }}>Nhiệm vụ Ngày &amp; Tuần</h3>
              {questNoticeVi && <div className="notice-banner notice-info">{questNoticeVi}</div>}
              {storyData.quests.map((q) => {
                const ready = q.progress >= q.target && !q.claimed;
                return (
                  <div key={q.questId} className="mc-title-card">
                    <div style={{ minWidth: 0, flex: '1 1 180px' }}>
                      <div style={{ fontWeight: 800, fontSize: '0.9rem' }}>
                        {q.titleVi}
                      </div>
                      <div style={{ fontSize: '0.78rem', color: 'var(--ink-muted)' }}>
                        {q.period === 'daily' ? 'Hằng ngày' : 'Hằng tuần'} · {q.progress}/{q.target} · +{q.rewardCoins} Xu
                      </div>
                    </div>
                    {q.claimed ? (
                      <span className="pill pill-green">Đã nhận</span>
                    ) : ready ? (
                      <button
                        type="button"
                        className="btn btn-primary btn-compact"
                        style={{ minHeight: 44, whiteSpace: 'nowrap' }}
                        onClick={() => void handleClaimQuest(q.questId)}
                      >
                        Nhận thưởng
                      </button>
                    ) : (
                      <span className="pill pill-muted">{q.progress}/{q.target}</span>
                    )}
                  </div>
                );
              })}
            </section>
          )}

          {/* Quầy nước & Góc 2D tùy chọn (gọn gàng, không còn thanh 7 nút rối mắt) */}
          <section className="card card-green" aria-label="Quầy nước và không gian 2D">
            <div className="row-between" style={{ flexWrap: 'wrap', gap: 8, marginBottom: showBaristaDrawer || show2dPanel ? 10 : 0 }}>
              <span className="pill pill-green">Nhân vật: {curHero.nameVi}</span>
              <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
                <button
                  type="button"
                  className="btn btn-amber btn-compact"
                  style={{ minHeight: 44, whiteSpace: 'nowrap' }}
                  onClick={() => setShowBaristaDrawer((v) => !v)}
                >
                  {showBaristaDrawer ? 'Đóng quầy' : 'Quầy nước'}
                </button>
                {!godotUnavailable && (
                  <button
                    type="button"
                    className="btn btn-secondary btn-compact"
                    style={{ minHeight: 44, whiteSpace: 'nowrap' }}
                    onClick={() => setShow2dPanel((v) => !v)}
                  >
                    {show2dPanel ? 'Ẩn góc 2D' : 'Mở góc 2D'}
                  </button>
                )}
              </div>
            </div>

          {showBaristaDrawer && (
            <div className="sub-box-soft mc-enter" style={{ marginBottom: 12 }}>
              {shopNoticeVi && (
                <div className="notice-banner notice-ok">
                  <span>{shopNoticeVi}</span>
                </div>
              )}
              <div className="row-between" style={{ marginBottom: 8, flexWrap: 'wrap' }}>
                <strong>Quầy Pha Chế &amp; Trang Trí Bàn Học</strong>
                <span className="pill pill-amber">
                  {wallet?.coins ?? coins} Xu · {wallet?.stars ?? 0} Sao
                </span>
              </div>
              <div className="grid-2" style={{ marginBottom: 10 }}>
                {CAFE_DRINKS.map((dr) => (
                  <div
                    key={dr.name}
                    className="sub-box"
                    style={{
                      marginBottom: 0,
                      padding: '8px 10px',
                      display: 'flex',
                      justifyContent: 'space-between',
                      alignItems: 'center',
                      gap: 6,
                    }}
                  >
                    <div>
                      <strong style={{ fontSize: '0.86rem' }}>{dr.name}</strong>
                      <div style={{ fontSize: '0.76rem', color: 'var(--ink-muted)' }}>
                        {dr.cost} Xu
                      </div>
                    </div>
                    <button
                      type="button"
                      className="btn btn-secondary btn-compact"
                      style={{ minHeight: 44 }}
                      disabled={buyingItem}
                      onClick={() => void handleBuyBarista(dr.name, dr.cost)}
                    >
                      Gọi món
                    </button>
                  </div>
                ))}
              </div>
            </div>
          )}

          {show2dPanel && !godotUnavailable && (
            <div className={fullscreen ? (forceLandscapeRotate && isPortraitViewport ? 'cafe-fullscreen-rotated-90' : 'cafe-fullscreen-stage') : ''}>
              <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap', marginBottom: 8 }}>
                <button
                  type="button"
                  className="btn btn-secondary btn-compact"
                  style={{ minHeight: 44 }}
                  onClick={() => {
                    setShowTouchJoy((v) => !v);
                    sendJoyToGodot(0, 0);
                    setJoyKnob({ x: 0, y: 0 });
                  }}
                >
                  {showTouchJoy ? 'Ẩn cần lái' : 'Hiện cần lái'}
                </button>
                <button
                  type="button"
                  className="btn btn-amber btn-compact"
                  style={{ minHeight: 44 }}
                  onClick={() => setFullscreen((v) => !v)}
                >
                  {fullscreen ? 'Thu gọn' : 'Toàn màn'}
                </button>
              </div>
              {!loaded && (
                <div className="sub-box-soft" style={{ textAlign: 'center', marginBottom: 10 }}>
                  Khôi đang pha tách nước ấm, chờ chút nhé...
                </div>
              )}
              <div className="cafe-iframe-wrap">
                <iframe
                  ref={iframeRef}
                  src={`/godot-cafe/index.html?v=${encodeURIComponent(CURRENT_WEB_BUILD_ID)}`}
                  title="Phòng học MindClock"
                  className="cafe-iframe"
                  allow="microphone; autoplay; fullscreen"
                  onLoad={() => {
                    try {
                      const frameDoc = iframeRef.current?.contentDocument;
                      if (frameDoc) {
                        const hasRoot = Boolean(frameDoc.getElementById('root'));
                        const hasCanvas = Boolean(frameDoc.querySelector('canvas'));
                        if (hasRoot && !hasCanvas) {
                          setGodotUnavailable(true);
                          setLoaded(false);
                          return;
                        }
                      }
                    } catch {
                      // Cross-origin frame allowed
                    }
                    setLoaded(true);
                    if (loadTimerRef.current !== null) window.clearTimeout(loadTimerRef.current);
                    loadTimerRef.current = window.setTimeout(() => {
                      loadTimerRef.current = null;
                      pushStateRef.current();
                    }, 550);
                  }}
                />
                {showTouchJoy && (
                  <>
                    <div
                      className="cafe-touch-joy-pad"
                      role="application"
                      aria-label="Cần điều khiển di chuyển 4 hướng"
                      data-testid="cafe-touch-joystick"
                      onPointerDown={(e) => {
                        e.preventDefault();
                        e.currentTarget.setPointerCapture(e.pointerId);
                        joyOriginRef.current = {
                          pointerId: e.pointerId,
                          startX: e.clientX,
                          startY: e.clientY,
                        };
                        setJoyKnob({ x: 0, y: 0 });
                      }}
                      onPointerMove={(e) => {
                        const orig = joyOriginRef.current;
                        if (!orig || orig.pointerId !== e.pointerId) return;
                        e.preventDefault();
                        const isRotated90 = fullscreen && forceLandscapeRotate && isPortraitViewport;
                        const vec = computeLandscapeJoystickVector(
                          e.clientX - orig.startX,
                          e.clientY - orig.startY,
                          38,
                          isRotated90
                        );
                        setJoyKnob({ x: vec.knobX, y: vec.knobY });
                        sendJoyToGodot(vec.normX, vec.normY);
                      }}
                      onPointerUp={(e) => {
                        if (joyOriginRef.current?.pointerId === e.pointerId) {
                          joyOriginRef.current = null;
                          setJoyKnob({ x: 0, y: 0 });
                          sendJoyToGodot(0, 0);
                        }
                      }}
                      onPointerCancel={() => {
                        joyOriginRef.current = null;
                        setJoyKnob({ x: 0, y: 0 });
                        sendJoyToGodot(0, 0);
                      }}
                    >
                      <div
                        className="cafe-touch-joy-knob"
                        style={{
                          transform: `translate(${joyKnob.x}px, ${joyKnob.y}px)`,
                        }}
                      />
                    </div>
                  </>
                )}
              </div>
            </div>
          )}

          {godotUnavailable && (
            <div className="notice-banner notice-info" data-testid="cafe-godot-fallback" role="status">
              <span>Chế độ 2D đang tạm nghỉ — bạn vẫn học, săn Boss và đua Bảng vàng bình thường nhé.</span>
            </div>
          )}
        </section>
        </>
      )}
    </div>
  );
};
