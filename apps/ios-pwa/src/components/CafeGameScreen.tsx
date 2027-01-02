import React, { useEffect, useRef, useState } from 'react';
import { CAFE_PLAYABLE_HEROES, loadCafePreferences } from '../lib/catalog';
import { IosEnvironment, detectIosEnvironment } from '../lib/iosBridge';
import { loadStoredSession } from '../lib/offlineStore';
import { soundEngine } from '../lib/soundEngine';
import { CURRENT_WEB_BUILD_ID } from '../lib/updateChecker';
import {
  ActiveFocusShift,
  GroupItem,
  SharedWalletSnapshot,
  StudentUser,
  TopicOption,
} from '../types';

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

/**
 * T224 — Game ra Game, App ra App:
 * Màn hình Game Cafe mở TRỰC TIẾP thế giới Godot 2D nằm ngang (không nhồi dashboard / tab luyện đề / bảng vàng).
 * Mọi bảng vàng, danh hiệu và lộ trình ôn tập nằm ở phía App (Hồ sơ & Luyện đề).
 */
export const CafeGameScreen: React.FC<CafeGameScreenProps> = ({
  user,
  env: envProp,
  coins,
  todayFocusMinutes,
  wallet,
  initialChannelId,
  initialSubjectCode,
  initialZone,
  onExitGame,
}) => {
  const env = envProp || detectIosEnvironment();
  const iframeRef = useRef<HTMLIFrameElement | null>(null);
  const [loaded, setLoaded] = useState(false);
  const [godotUnavailable, setGodotUnavailable] = useState(false);
  const [fullscreen, setFullscreen] = useState(false);
  const [isPortraitViewport, setIsPortraitViewport] = useState<boolean>(() =>
    typeof window !== 'undefined' ? window.innerHeight > window.innerWidth : false
  );
  const [showTouchJoy, setShowTouchJoy] = useState<boolean>(() =>
    Boolean(env.isIos || env.isAndroid)
  );
  const [joyKnob, setJoyKnob] = useState<{ x: number; y: number }>({ x: 0, y: 0 });
  const joyOriginRef = useRef<{ pointerId: number; startX: number; startY: number } | null>(null);
  const loadTimerRef = useRef<number | null>(null);
  const [selectedSubject] = useState<string>(
    () => (initialSubjectCode || user.selectedSubjects?.[0] || 'TOAN').toUpperCase()
  );
  const selectedChannel = initialChannelId || 'channel_01';

  const curHero =
    CAFE_PLAYABLE_HEROES.find((h) => h.id === (user.cafeHeroId || loadCafePreferences().heroId)) ||
    CAFE_PLAYABLE_HEROES[0];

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
        // Keep loading frame offline unless proven invalid
      });
    return () => {
      cancelled = true;
      if (loadTimerRef.current !== null) {
        window.clearTimeout(loadTimerRef.current);
      }
    };
  }, []);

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
      heroId: curHero.id,
      channelId: selectedChannel,
      subjectCode: selectedSubject,
      initialZone: initialZone || 'cafe-main',
      autoEnterCafe: true,
      gradeLevel: user.gradeBand || 'Lớp 12',
      coins: wallet?.coins ?? coins,
      stars: wallet?.stars ?? 0,
      todayFocusMinutes,
      apiBaseUrl: typeof window !== 'undefined' ? window.location.origin : '',
      authToken: token,
      audioMuted:
        audioCfg.ambienceSlider <= 0.001 && audioCfg.sfxSlider <= 0.001,
      reduceMotion: prefersReduced,
    };
    const json = JSON.stringify(hostPayload);
    const existingHost = win.MindClockHost as
      | (Record<string, unknown> & { receiveFromNative?: (state: unknown) => void })
      | undefined;
    if (existingHost && typeof existingHost.receiveFromNative === 'function') {
      existingHost.receiveFromNative(hostPayload);
    } else {
      win.MindClockHost = { ...(existingHost || {}), pendingState: hostPayload };
    }
    if (typeof win._godotReceiveHostState === 'function') {
      win._godotReceiveHostState(json);
    } else if (typeof win.MindClockGodotReceive === 'function') {
      win.MindClockGodotReceive(json);
    }
  };

  const pushStateRef = useRef(pushStateIntoGodot);
  pushStateRef.current = pushStateIntoGodot;

  return (
    <div
      className={
        fullscreen
          ? isPortraitViewport
            ? 'cafe-fullscreen-rotated-90'
            : 'cafe-fullscreen-stage'
          : 'cafe-game-shell'
      }
      data-testid="cafe-game-2d-shell"
      style={{ display: 'grid', gap: 8 }}
    >
      {/* Thanh điều khiển tối giản duy nhất phía trên khung Game 2D */}
      <div
        className="card"
        style={{
          marginBottom: 0,
          padding: '8px 12px',
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'space-between',
          flexWrap: 'wrap',
          gap: 8,
        }}
      >
        <div style={{ display: 'flex', alignItems: 'center', gap: 8, flexWrap: 'wrap' }}>
          <strong style={{ fontSize: '0.96rem' }}>Quán Học Bình Minh</strong>
          <span className="pill pill-green">{wallet?.coins ?? coins} Xu</span>
        </div>

        <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
          {!godotUnavailable && (
            <>
              <button
                type="button"
                className="btn btn-secondary btn-compact"
                style={{ minHeight: 44, whiteSpace: 'nowrap' }}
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
                style={{ minHeight: 44, whiteSpace: 'nowrap' }}
                onClick={() => setFullscreen((v) => !v)}
              >
                {fullscreen ? 'Thu gọn' : 'Toàn màn'}
              </button>
            </>
          )}
          {onExitGame && (
            <button
              type="button"
              className="btn btn-secondary btn-compact"
              style={{ minHeight: 44, whiteSpace: 'nowrap' }}
              onClick={onExitGame}
            >
              Thoát game
            </button>
          )}
        </div>
      </div>

      {godotUnavailable ? (
        <section
          className="card"
          data-testid="cafe-godot-fallback"
          style={{ textAlign: 'center', padding: '28px 16px', display: 'grid', gap: 10 }}
        >
          <strong style={{ fontSize: '1.05rem' }}>
            Không gian 2D đang tạm nghỉ trên thiết bị này
          </strong>
          <p style={{ margin: 0, fontSize: '0.9rem', color: 'var(--ink-muted)' }}>
            Trình duyệt chưa tải được bản 2D. Bạn có thể quay về màn hình học chính hoặc thử mở lại sau.
          </p>
          {onExitGame && (
            <div style={{ display: 'flex', justifyContent: 'center' }}>
              <button
                type="button"
                className="btn btn-primary"
                style={{ minHeight: 44 }}
                onClick={onExitGame}
              >
                Quay về học
              </button>
            </div>
          )}
        </section>
      ) : (
        <div
          className="cafe-iframe-wrap"
          style={{
            position: 'relative',
            width: '100%',
            aspectRatio: fullscreen ? undefined : '16 / 9',
            minHeight: fullscreen ? '85vh' : 300,
            borderRadius: fullscreen ? 0 : 16,
            overflow: 'hidden',
            background: '#101a30',
          }}
        >
          {!loaded && (
            <div
              style={{
                position: 'absolute',
                inset: 0,
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                color: '#f7faff',
                fontWeight: 700,
                padding: 16,
                textAlign: 'center',
                pointerEvents: 'none',
              }}
            >
              Khôi đang mở cửa Quán Học Bình Minh, chờ chút nhé...
            </div>
          )}
          <iframe
            ref={iframeRef}
            src={`/godot-cafe/index.html?v=${encodeURIComponent(CURRENT_WEB_BUILD_ID)}`}
            title="Quán Học Bình Minh 2D"
            className="cafe-iframe"
            style={{ width: '100%', height: '100%', border: 0, display: 'block' }}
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
                const isRotated90 = fullscreen && isPortraitViewport;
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
          )}
        </div>
      )}
    </div>
  );
};
