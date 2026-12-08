import React, { useEffect, useRef, useState } from 'react';
import { StudentUser } from '../types';

interface CafeGameScreenProps {
  user: StudentUser;
  coins: number;
  todayFocusMinutes: number;
  onRefreshHub: () => Promise<void>;
}

export const CafeGameScreen: React.FC<CafeGameScreenProps> = ({
  user,
  coins,
  todayFocusMinutes,
  onRefreshHub,
}) => {
  const iframeRef = useRef<HTMLIFrameElement | null>(null);
  const [loaded, setLoaded] = useState(false);
  const [fullscreen, setFullscreen] = useState(false);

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

    let token = '';
    try {
      const rawSession = localStorage.getItem('mindclock.ios.auth_session.v1');
      if (rawSession) {
        const parsed = JSON.parse(rawSession) as { accessToken?: string };
        token = parsed.accessToken || '';
      }
    } catch {
      token = '';
    }

    const hostPayload = {
      alias: user.alias,
      userId: user.userId,
      gradeLevel: user.gradeBand || 'Lớp 12',
      coins,
      todayFocusMinutes,
      apiBaseUrl: typeof window !== 'undefined' ? window.location.origin : '',
      authToken: token,
      audioMuted: false,
      bgmVolume: 0.65,
      sfxVolume: 0.8,
      voiceVolume: 0.85,
      reduceMotion: false,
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
    if (loaded) {
      pushStateIntoGodot();
    }
  }, [loaded, coins, todayFocusMinutes, user.alias, user.gradeBand]);

  return (
    <section
      className={fullscreen ? 'cafe-fullscreen-stage' : 'card card-green'}
      aria-label="Quán Cafe học tập 2D"
    >
      <div className="row-between" style={{ marginBottom: 10 }}>
        <div>
          <strong style={{ fontSize: '1.02rem' }}>Quán Cafe Học Tập</strong>
          <div style={{ fontSize: '0.82rem', color: 'var(--ink-muted)' }}>
            {coins} Xu · {todayFocusMinutes} phút thật hôm nay
          </div>
        </div>
        <button
          type="button"
          className="btn btn-secondary btn-compact"
          onClick={() => setFullscreen((v) => !v)}
        >
          {fullscreen ? 'Thu gọn' : 'Toàn màn hình'}
        </button>
      </div>

      {!loaded && (
        <div className="sub-box-soft" style={{ textAlign: 'center', marginBottom: 10 }}>
          Đang mở Quán Cafe học tập...
        </div>
      )}

      <div className="cafe-iframe-wrap">
        <iframe
          ref={iframeRef}
          src="/godot-cafe/index.html?v=t159"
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
  );
};
