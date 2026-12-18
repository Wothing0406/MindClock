import React, { useEffect, useRef, useState } from 'react';
import { iosApi } from '../lib/apiClient';
import { CAFE_PLAYABLE_HEROES, loadCafePreferences } from '../lib/catalog';
import { IosEnvironment, detectIosEnvironment } from '../lib/iosBridge';
import { loadStoredSession } from '../lib/offlineStore';
import { soundEngine } from '../lib/soundEngine';
import {
  ActiveFocusShift,
  CafeWorldChannelItem,
  GroupItem,
  SharedWalletSnapshot,
  StudentUser,
  TopicOption,
} from '../types';
import { FocusShiftScreen } from './FocusShiftScreen';
import { FriendlyPvpPanel, StudyRoomsPanel } from './StudyRoomsAndPvpPanel';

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
  autoEnterNonce?: number;
  onWalletUpdated?: (wallet: SharedWalletSnapshot) => void;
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
  topicCatalog,
  initialShift,
  groups,
  wallet,
  initialChannelId,
  autoEnterNonce = 0,
  onWalletUpdated,
  onRefreshHub,
}) => {
  const env = envProp || detectIosEnvironment();
  const [spaceTab, setSpaceTab] = useState<'world2d' | 'burn_desk' | 'rooms' | 'duel'>('world2d');
  const iframeRef = useRef<HTMLIFrameElement | null>(null);
  const [loaded, setLoaded] = useState(false);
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
  const [shouldAutoEnter, setShouldAutoEnter] = useState<boolean>(() =>
    Boolean(initialChannelId || user.cafeHeroId || loadCafePreferences().heroId)
  );
  const [showBaristaDrawer, setShowBaristaDrawer] = useState(false);
  const [shopNoticeVi, setShopNoticeVi] = useState<string | null>(null);
  const [buyingItem, setBuyingItem] = useState(false);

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
    if (!initialChannelId) return;
    setSelectedChannel(initialChannelId);
    setShouldAutoEnter(true);
    setSpaceTab('world2d');
  }, [initialChannelId, autoEnterNonce]);

  useEffect(() => {
    iosApi
      .fetchCafeChannels()
      .then((list) => {
        if (list.length > 0) setChannels(list);
      })
      .catch(() => undefined);
  }, []);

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
        const evt = JSON.parse(raw) as { event?: string };
        if (evt.event === 'godotReady') {
          if (typeof win._godotReceiveHostState === 'function') {
            win._godotReceiveHostState(JSON.stringify(hostPayload));
          }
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

  useEffect(() => {
    const onMessage = (ev: MessageEvent) => {
      if (ev.data?.source === 'mindclock_godot' && typeof ev.data.payload === 'string') {
        try {
          const evt = JSON.parse(ev.data.payload) as { event?: string };
          if (evt.event === 'godotReady') {
            pushStateIntoGodot();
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
      }
    };
    window.addEventListener('message', onMessage);
    return () => window.removeEventListener('message', onMessage);
  });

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

  const cafeStepIndex =
    initialShift?.state === 'running'
      ? 2
      : initialShift?.state === 'checkout_pending' ||
          initialShift?.state === 'completed' ||
          todayFocusMinutes >= 15
        ? 3
        : 1;

  return (
    <div style={{ paddingBottom: 24 }}>
      {/* Thanh trật tự 3 bước rõ ràng khi vào Quán học */}
      <div
        className="sub-box-soft"
        aria-label="Trật tự 3 bước tại Quán học"
        style={{
          marginBottom: 10,
          display: 'flex',
          flexWrap: 'wrap',
          alignItems: 'center',
          justifyContent: 'space-between',
          gap: 6,
        }}
      >
        <div style={{ display: 'flex', flexWrap: 'wrap', gap: 6, alignItems: 'center' }}>
          <span className={`pill ${cafeStepIndex === 1 ? 'pill-amber' : 'pill-green'}`}>
            {cafeStepIndex > 1 ? '✓ ' : ''}1. Chọn bàn
          </span>
          <span className={`pill ${cafeStepIndex === 2 ? 'pill-amber' : cafeStepIndex > 2 ? 'pill-green' : 'pill-neutral'}`}>
            {cafeStepIndex > 2 ? '✓ ' : ''}2. Đốt ca 15p
          </span>
          <span className={`pill ${cafeStepIndex === 3 ? 'pill-amber' : 'pill-neutral'}`}>
            3. Chốt 3 câu · Xả hơi
          </span>
        </div>
        {spaceTab !== 'burn_desk' && cafeStepIndex <= 2 && (
          <button
            type="button"
            className="btn btn-primary btn-compact"
            onClick={() => {
              soundEngine.playUiTap();
              setSpaceTab('burn_desk');
            }}
          >
            {initialShift?.state === 'running' ? 'Về ca học' : 'Đốt 15 phút'}
          </button>
        )}
      </div>

      <div className="segmented-control" style={{ marginBottom: 12 }}>
        <button
          type="button"
          className={`segmented-btn ${spaceTab === 'world2d' ? 'segmented-btn-active' : ''}`}
          onClick={() => {
            soundEngine.playUiTap();
            setSpaceTab('world2d');
          }}
        >
          Quán Cafe 2D
        </button>
        <button
          type="button"
          className={`segmented-btn ${spaceTab === 'burn_desk' ? 'segmented-btn-active' : ''}`}
          onClick={() => {
            soundEngine.playUiTap();
            setSpaceTab('burn_desk');
          }}
        >
          Bàn Đốt Giờ
        </button>
        <button
          type="button"
          className={`segmented-btn ${spaceTab === 'rooms' ? 'segmented-btn-active' : ''}`}
          onClick={() => {
            soundEngine.playUiTap();
            setSpaceTab('rooms');
          }}
        >
          Phòng Bạn Bè
        </button>
        <button
          type="button"
          className={`segmented-btn ${spaceTab === 'duel' ? 'segmented-btn-active' : ''}`}
          onClick={() => {
            soundEngine.playUiTap();
            setSpaceTab('duel');
          }}
        >
          Giao Hữu 1v1
        </button>
      </div>

      {spaceTab === 'burn_desk' ? (
        <FocusShiftScreen
          topicCatalog={topicCatalog}
          initialShift={initialShift}
          todayFocusMinutes={todayFocusMinutes}
          groups={groups}
          onRefreshHub={onRefreshHub}
        />
      ) : spaceTab === 'rooms' ? (
        <StudyRoomsPanel
          user={user}
          onOpenCafeChannel={(chId) => {
            setSelectedChannel(chId);
            setShouldAutoEnter(true);
            setSpaceTab('world2d');
          }}
        />
      ) : spaceTab === 'duel' ? (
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
          aria-label="Quán Cafe học tập 2D"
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
                aria-label="Chọn kênh Quán Cafe"
                className="input-field"
                style={{ width: 'auto', minHeight: 32, padding: '3px 8px', fontSize: '0.82rem' }}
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
                            color: lg.delta >= 0 ? 'var(--green-main)' : 'var(--amber-ink)',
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

          {!loaded && (
            <div className="sub-box-soft" style={{ textAlign: 'center', marginBottom: 10 }}>
              Đang mở Quán Cafe học tập...
            </div>
          )}

          <div className="cafe-iframe-wrap">
            <iframe
              ref={iframeRef}
              src="/godot-cafe/index.html?v=t177"
              title="Quán Cafe Học Tập MindClock"
              className="cafe-iframe"
              allow="microphone; autoplay; fullscreen"
              onLoad={() => {
                setLoaded(true);
                window.setTimeout(pushStateIntoGodot, 550);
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
