import React, { useEffect, useRef, useState } from 'react';
import { iosApi } from '../lib/apiClient';
import { ALL_THPT_SUBJECTS, CAFE_PLAYABLE_HEROES, loadCafePreferences } from '../lib/catalog';
import { IosEnvironment, detectIosEnvironment } from '../lib/iosBridge';
import { loadStoredSession } from '../lib/offlineStore';
import { soundEngine } from '../lib/soundEngine';
import { CURRENT_WEB_BUILD_ID } from '../lib/updateChecker';
import {
  ActiveFocusShift,
  CafeWorldChannelItem,
  ExamMatrixItem,
  GroupItem,
  SharedWalletSnapshot,
  StudentUser,
  TopicOption,
} from '../types';
import { FriendlyPvpPanel } from './StudyRoomsAndPvpPanel';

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
  const [spaceTab, setSpaceTab] = useState<'world2d' | 'duel'>('world2d');
  const iframeRef = useRef<HTMLIFrameElement | null>(null);
  const [loaded, setLoaded] = useState(false);
  const [godotUnavailable, setGodotUnavailable] = useState(false);
  const [fullscreen, setFullscreen] = useState(false);
  const [forceLandscapeRotate, setForceLandscapeRotate] = useState(true);
  const [isPortraitViewport, setIsPortraitViewport] = useState<boolean>(() =>
    typeof window !== 'undefined' ? window.innerHeight > window.innerWidth : false
  );
  const [showTouchJoy, setShowTouchJoy] = useState<boolean>(() =>
    Boolean(env.isIos || env.isAndroid)
  );
  const [joyKnob, setJoyKnob] = useState<{ x: number; y: number }>({ x: 0, y: 0 });
  const joyOriginRef = useRef<{ pointerId: number; startX: number; startY: number } | null>(null);

  const [channels, setChannels] = useState<CafeWorldChannelItem[]>([]);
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
    iosApi
      .fetchCafeChannels()
      .then((list) => {
        if (list.length > 0) setChannels(list);
      })
      .catch(() => undefined);
  }, []);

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

  const triggerGodotAction = (act: 'interact' | 'sit' | 'enter_cafe' | 'dodge') => {
    soundEngine.playUiTap();
    const win = iframeRef.current?.contentWindow as
      | (Window & { _godotTriggerAction?: (a: string) => void })
      | null;
    if (win && typeof win._godotTriggerAction === 'function') {
      win._godotTriggerAction(act);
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

  return (
    <div style={{ paddingBottom: 24 }}>
      <div style={{ display: 'flex', gap: 8, alignItems: 'center', marginBottom: 10 }}>
        <div className="segmented-control" style={{ flex: 1, marginBottom: 0 }}>
          <button
            type="button"
            className={`segmented-btn ${spaceTab === 'world2d' ? 'segmented-btn-active' : ''}`}
            onClick={() => {
              soundEngine.playUiTap();
              setSpaceTab('world2d');
            }}
          >
            Phòng học
          </button>
          <button
            type="button"
            className={`segmented-btn ${spaceTab === 'duel' ? 'segmented-btn-active' : ''}`}
            onClick={() => {
              soundEngine.playUiTap();
              setSpaceTab('duel');
            }}
          >
            Giao hữu 1v1
          </button>
        </div>
        <button
          type="button"
          className="btn btn-amber btn-compact"
          onClick={() => void handleInviteFriend()}
        >
          Mời bạn
        </button>
      </div>

      {spaceTab === 'duel' ? (
        <FriendlyPvpPanel user={user} />
      ) : (
        <section
          className={
            fullscreen
              ? forceLandscapeRotate && isPortraitViewport
                ? 'cafe-fullscreen-rotated-90'
                : 'cafe-fullscreen-stage'
              : 'card card-green'
          }
          aria-label="Quán Cafe học tập"
        >
          <div
            className="row-between"
            style={{
              marginBottom: fullscreen ? 6 : 10,
              flexWrap: 'wrap',
              gap: 6,
              color: fullscreen ? '#F7FAFF' : undefined,
            }}
          >
            <div style={{ display: 'flex', alignItems: 'center', gap: 6, flexWrap: 'wrap' }}>
              <span className="pill pill-green">Nhân vật: {curHero.nameVi}</span>
              <select
                aria-label="Chọn môn học tại bàn"
                className="input-field"
                style={{ width: 'auto', minHeight: 36, padding: '4px 10px', fontSize: '0.84rem', fontWeight: 700 }}
                value={selectedSubject}
                onChange={(e) => {
                  const nextSubj = e.target.value;
                  setSelectedSubject(nextSubj);
                  setShouldAutoEnter(true);
                }}
              >
                {ALL_THPT_SUBJECTS.map((sub) => (
                  <option key={sub.code} value={sub.code}>
                    Môn: {sub.labelVi}
                  </option>
                ))}
              </select>
              <select
                aria-label="Chọn kênh Quán Cafe"
                className="input-field"
                style={{ width: 'auto', minHeight: 36, padding: '4px 10px', fontSize: '0.84rem' }}
                value={selectedChannel}
                onChange={(e) => {
                  setSelectedChannel(e.target.value);
                  setShouldAutoEnter(true);
                }}
              >
                {selectedChannel.startsWith('room_') &&
                  !channels.some((c) => c.channelId === selectedChannel) && (
                    <option value={selectedChannel}>
                      Bàn nhóm #{selectedChannel.replace(/^room_/i, '')}
                    </option>
                  )}
                {(channels.length > 0
                  ? channels
                  : [
                      { channelId: 'channel_01', labelVi: 'Kênh #01 · Sôi nổi', onlineCount: 1, capacity: 24, friendCount: 0 },
                      { channelId: 'channel_02', labelVi: 'Kênh #02 · Yên tĩnh', onlineCount: 0, capacity: 24, friendCount: 0 },
                    ]
                ).map((ch) => (
                  <option key={ch.channelId} value={ch.channelId}>
                    {ch.labelVi} ({ch.onlineCount}/{ch.capacity})
                  </option>
                ))}
              </select>
            </div>

            <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
              {!fullscreen && (
                <button
                  type="button"
                  className="btn btn-amber btn-compact"
                  onClick={() => setShowBaristaDrawer((v) => !v)}
                >
                  {showBaristaDrawer ? 'Đóng quầy nước' : 'Mở quầy nước'}
                </button>
              )}
              <button
                type="button"
                className={`btn btn-compact ${showTouchJoy ? 'btn-primary' : 'btn-secondary'}`}
                onClick={() => {
                  setShowTouchJoy((v) => !v);
                  sendJoyToGodot(0, 0);
                  setJoyKnob({ x: 0, y: 0 });
                }}
              >
                {showTouchJoy ? 'Ẩn cần lái' : 'Hiện cần lái'}
              </button>
              {fullscreen && isPortraitViewport && (
                <button
                  type="button"
                  className="btn btn-secondary btn-compact"
                  onClick={() => setForceLandscapeRotate((v) => !v)}
                >
                  {forceLandscapeRotate ? 'Khung dọc' : 'Xoay ngang'}
                </button>
              )}
              <button
                type="button"
                className="btn btn-amber btn-compact"
                onClick={() => {
                  const nextFs = !fullscreen;
                  setFullscreen(nextFs);
                  if (nextFs) {
                    setForceLandscapeRotate(true);
                    setShowTouchJoy(true);
                    const scr = window.screen as Screen & {
                      orientation?: { lock?: (mode: string) => Promise<void>; unlock?: () => void };
                    };
                    scr?.orientation?.lock?.('landscape').catch(() => undefined);
                  } else {
                    sendJoyToGodot(0, 0);
                    setJoyKnob({ x: 0, y: 0 });
                    const scr = window.screen as Screen & {
                      orientation?: { unlock?: () => void };
                    };
                    try {
                      scr?.orientation?.unlock?.();
                    } catch {
                      // ignore
                    }
                  }
                }}
              >
                {fullscreen ? 'Thu gọn' : 'Xoay ngang'}
              </button>
              {onExitGame && (
                <button
                  type="button"
                  className="btn btn-secondary btn-compact"
                  onClick={() => {
                    sendJoyToGodot(0, 0);
                    setJoyKnob({ x: 0, y: 0 });
                    setFullscreen(false);
                    try {
                      const scr = window.screen as Screen & {
                        orientation?: { unlock?: () => void };
                      };
                      scr?.orientation?.unlock?.();
                    } catch {
                      // ignore
                    }
                    onExitGame();
                  }}
                >
                  Thoát game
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
                      disabled={buyingItem}
                      onClick={() => void handleBuyBarista(dr.name, dr.cost)}
                    >
                      Gọi món
                    </button>
                  </div>
                ))}
              </div>
              {wallet?.recentLedger && wallet.recentLedger.length > 0 && (
                <div>
                  <div style={{ fontSize: '0.82rem', fontWeight: 700, marginBottom: 4 }}>
                    Biến động Xu &amp; Sao gần đây:
                  </div>
                  <div style={{ display: 'grid', gap: 4, maxHeight: 140, overflowY: 'auto' }}>
                    {wallet.recentLedger.slice(0, 6).map((lg) => (
                      <div
                        key={String(lg.id)}
                        className="row-between"
                        style={{ fontSize: '0.8rem', padding: '4px 6px' }}
                      >
                        <span>{lg.reasonVi}</span>
                        <strong
                          style={{
                            color: lg.delta >= 0 ? 'var(--green-main)' : 'var(--amber-main)',
                          }}
                        >
                          {lg.delta >= 0 ? `+${lg.delta}` : lg.delta}{' '}
                          {lg.currency === 'stars' ? 'Sao' : 'Xu'}
                        </strong>
                      </div>
                    ))}
                  </div>
                </div>
              )}
            </div>
          )}

          {!loaded && !godotUnavailable && (
            <div className="sub-box-soft" style={{ textAlign: 'center', marginBottom: 10 }}>
              Khôi đang pha tách nước ấm, chờ chút nhé...
            </div>
          )}

          <div className="cafe-iframe-wrap">
            {godotUnavailable ? (
              <div
                className="cafe-fallback-card mc-enter"
                data-testid="cafe-godot-fallback"
                role="status"
                aria-label="Không gian 2D đang tạm nghỉ"
              >
                <span className="pill pill-amber">Quán Học Bình Minh</span>
                <h3 style={{ margin: 0, fontSize: '1.16rem', color: '#F7FAFF' }}>
                  Không gian 2D đang chuẩn bị
                </h3>
                <p style={{ margin: 0, maxWidth: 420, fontSize: '0.92rem', color: '#C7D3E8', lineHeight: 1.5 }}>
                  Bạn có thể mở Quầy pha chế, vào Giao hữu 1v1 hoặc quay lại luyện đề ngay nhé.
                </p>
                <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap', justifyContent: 'center', marginTop: 6 }}>
                  <button
                    type="button"
                    className="btn btn-amber btn-compact"
                    onClick={() => setSpaceTab('duel')}
                  >
                    Giao hữu 1v1
                  </button>
                  {onExitGame ? (
                    <button
                      type="button"
                      className="btn btn-secondary btn-compact"
                      onClick={onExitGame}
                    >
                      Quay lại
                    </button>
                  ) : null}
                </div>
              </div>
            ) : (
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
            )}

            {showTouchJoy && !godotUnavailable && (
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

                <div className="cafe-touch-actions" style={{ display: 'flex', gap: 8 }}>
                  <button
                    type="button"
                    className="btn btn-secondary btn-compact"
                    style={{ boxShadow: '0 4px 12px rgba(0,0,0,0.35)' }}
                    onClick={() => triggerGodotAction('dodge')}
                  >
                    Né đòn
                  </button>
                  <button
                    type="button"
                    className="btn btn-amber btn-compact"
                    style={{ boxShadow: '0 4px 12px rgba(0,0,0,0.35)' }}
                    onClick={() => triggerGodotAction('interact')}
                  >
                    Tương tác
                  </button>
                </div>
              </>
            )}
          </div>
        </section>
      )}
    </div>
  );
};
