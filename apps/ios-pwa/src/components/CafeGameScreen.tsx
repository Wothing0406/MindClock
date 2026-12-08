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
          MindClockGodotReceive?: (json: string) => void;
          MindClockHost?: { postMessage?: (raw: string) => void };
        })
      | null;
    if (!win) return;

    win.MindClockHost = {
      postMessage: (raw: string) => {
        try {
          const evt = JSON.parse(raw) as { event?: string };
          if (
            evt.event === 'burnClockClaim' ||
            evt.event === 'orderDrink' ||
            evt.event === 'buyOrToggleDecor' ||
            evt.event === 'buyStreakShield' ||
            evt.event === 'bossVictory'
          ) {
            void onRefreshHub();
          }
        } catch {
          return;
        }
      },
    };

    if (typeof win.MindClockGodotReceive === 'function') {
      win.MindClockGodotReceive(
        JSON.stringify({
          alias: user.alias,
          gradeLevel: user.gradeBand || 'Lớp 12',
          coins,
          todayFocusMinutes,
          audioMuted: false,
          bgmVolume: 0.65,
          sfxVolume: 0.8,
          voiceVolume: 0.85,
          reduceMotion: false,
        })
      );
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
          src="/godot-cafe/index.html?v=t158"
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
