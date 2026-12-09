import React, { useEffect, useRef, useState } from 'react';
import { iosApi } from '../lib/apiClient';
import { CAFE_PLAYABLE_HEROES, loadCafePreferences } from '../lib/catalog';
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

interface CafeGameScreenProps {
  user: StudentUser;
  coins: number;
  todayFocusMinutes: number;
  topicCatalog?: Record<string, TopicOption[]>;
  initialShift?: ActiveFocusShift | null;
  groups?: GroupItem[];
  wallet?: SharedWalletSnapshot | null;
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
  coins,
  todayFocusMinutes,
  topicCatalog,
  initialShift,
  groups,
  wallet,
  onWalletUpdated,
  onRefreshHub,
}) => {
  const [spaceTab, setSpaceTab] = useState<'world2d' | 'burn_desk' | 'rooms' | 'duel'>('world2d');
  const iframeRef = useRef<HTMLIFrameElement | null>(null);
  const [loaded, setLoaded] = useState(false);
  const [fullscreen, setFullscreen] = useState(false);
  const [channels, setChannels] = useState<CafeWorldChannelItem[]>([]);
  const [selectedChannel, setSelectedChannel] = useState<string>('channel_01');
  const [showBaristaDrawer, setShowBaristaDrawer] = useState(false);
  const [shopNoticeVi, setShopNoticeVi] = useState<string | null>(null);
  const [buyingItem, setBuyingItem] = useState(false);

  useEffect(() => {
    iosApi
      .fetchCafeChannels()
      .then((list) => {
        if (list.length > 0) setChannels(list);
      })
      .catch(() => undefined);
  }, []);

  const pushStateIntoGodot = () => {
    const win = iframeRef.current?.contentWindow as
      | (Window & {
          _godotReceiveHostState?: (json: string) => void;
          MindClockGodotReceive?: (json: string) => void;
          MindClockHost?: {
            emitToNative?: (raw: string) => void;
            postMessage?: (raw: string) => void;
            pendingState?: Record<string, unknown>;
          };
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
      heroId: cafePrefs.heroId,
      channelId: selectedChannel,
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
          evt.event === 'bossVictory'
        ) {
          window.setTimeout(() => {
            void onRefreshHub();
          }, 900);
        }
      } catch {
        return;
      }
    };

    win.MindClockHost = {
      emitToNative: handleGodotEvent,
      postMessage: handleGodotEvent,
      pendingState: hostPayload,
    };

    const jsonState = JSON.stringify(hostPayload);
    if (typeof win._godotReceiveHostState === 'function') {
      win._godotReceiveHostState(jsonState);
    } else if (typeof win.MindClockGodotReceive === 'function') {
      win.MindClockGodotReceive(jsonState);
    }
  };

  useEffect(() => {
    if (loaded && spaceTab === 'world2d') {
      pushStateIntoGodot();
    }
  }, [loaded, spaceTab, coins, wallet?.coins, todayFocusMinutes, user.alias, user.gradeBand, selectedChannel]);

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
    CAFE_PLAYABLE_HEROES.find((h) => h.id === loadCafePreferences().heroId) ||
    CAFE_PLAYABLE_HEROES[0];

  return (
    <div style={{ paddingBottom: 24 }}>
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
        <StudyRoomsPanel user={user} />
      ) : spaceTab === 'duel' ? (
        <FriendlyPvpPanel user={user} />
      ) : (
        <section
          className={fullscreen ? 'cafe-fullscreen-stage' : 'card card-green'}
          aria-label="Quán Cafe học tập 2D"
        >
          <div className="row-between" style={{ marginBottom: 10, flexWrap: 'wrap', gap: 8 }}>
            <div style={{ display: 'flex', alignItems: 'center', gap: 8, flexWrap: 'wrap' }}>
              <span className="pill pill-green">Nhân vật: {curHero.nameVi}</span>
              {channels.length > 0 && (
                <select
                  aria-label="Chọn kênh Quán Cafe"
                  className="input-field"
                  style={{ width: 'auto', minHeight: 34, padding: '4px 10px', fontSize: '0.84rem' }}
                  value={selectedChannel}
                  onChange={(e) => setSelectedChannel(e.target.value)}
                >
                  {channels.map((ch) => (
                    <option key={ch.channelId} value={ch.channelId}>
                      {ch.labelVi} ({ch.onlineCount}/{ch.capacity}
                      {ch.friendCount > 0 ? ` · ${ch.friendCount} bạn` : ''})
                    </option>
                  ))}
                </select>
              )}
            </div>

            <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
              <button
                type="button"
                className="btn btn-amber btn-compact"
                onClick={() => setShowBaristaDrawer((v) => !v)}
              >
                {showBaristaDrawer ? 'Đóng quầy nước' : 'Mở quầy nước'}
              </button>
              <button
                type="button"
                className="btn btn-secondary btn-compact"
                onClick={() => setFullscreen((v) => !v)}
              >
                {fullscreen ? 'Thu gọn' : 'Toàn màn hình'}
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
              src="/godot-cafe/index.html?v=t166"
              title="Quán Cafe Học Tập MindClock"
              className="cafe-iframe"
              allow="autoplay; fullscreen"
              onLoad={() => {
                setLoaded(true);
                window.setTimeout(pushStateIntoGodot, 600);
              }}
            />
          </div>
        </section>
      )}
    </div>
  );
};
