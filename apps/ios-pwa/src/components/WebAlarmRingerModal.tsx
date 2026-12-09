import React, { useEffect, useRef, useState } from 'react';
import { AlarmItem } from '../types';
import { loadPreferredAlarmTone } from './AlarmEditorModal';

interface WebAlarmRingerModalProps {
  alarm: AlarmItem;
  onOpenQuestionToStop: (alarmId: string) => void;
  onDismissNormalOrAutoStop: (alarmId: string) => void;
  onSnoozeNormal?: (alarm: AlarmItem, snoozeMinutes: number) => void;
}

const MAX_RING_SECONDS = 15 * 60;

export const WebAlarmRingerModal: React.FC<WebAlarmRingerModalProps> = ({
  alarm,
  onOpenQuestionToStop,
  onDismissNormalOrAutoStop,
  onSnoozeNormal,
}) => {
  const [elapsedSec, setElapsedSec] = useState(0);
  const [soundMutedByBrowser, setSoundMutedByBrowser] = useState(false);
  const audioCtxRef = useRef<AudioContext | null>(null);

  const isNormalMode = alarm.challengeMode === 'normal';
  const snoozeMins = alarm.snoozeMinutes || 5;

  const playChimePulse = (progressRatio: number) => {
    if (typeof window === 'undefined') return;
    const AudioCtx =
      window.AudioContext ||
      (window as unknown as { webkitAudioContext?: typeof AudioContext }).webkitAudioContext;
    if (!AudioCtx) return;

    try {
      if (!audioCtxRef.current) {
        audioCtxRef.current = new AudioCtx();
      }
      const ctx = audioCtxRef.current;
      if (ctx.state === 'suspended') {
        setSoundMutedByBrowser(true);
        void ctx
          .resume()
          .then(() => setSoundMutedByBrowser(false))
          .catch(() => undefined);
        return;
      }
      setSoundMutedByBrowser(false);
      const tone = loadPreferredAlarmTone();
      const gainVal = Math.min(0.5, 0.08 + progressRatio * 0.42);
      const now = ctx.currentTime;
      const osc1 = ctx.createOscillator();
      const osc2 = ctx.createOscillator();
      const gain = ctx.createGain();

      osc1.type = tone === 'warm_marimba' ? 'triangle' : 'sine';
      osc2.type = 'triangle';
      const [f1, f2, f3] =
        tone === 'warm_marimba'
          ? [523.25, 659.25, 987.77]
          : tone === 'clear_chime'
            ? [659.25, 987.77, 1318.5]
            : [587.33, 880.0, 1174.66];
      osc1.frequency.setValueAtTime(f1, now);
      osc1.frequency.setValueAtTime(f2, now + 0.18);
      osc2.frequency.setValueAtTime(f3, now + 0.18);

      gain.gain.setValueAtTime(0.001, now);
      gain.gain.exponentialRampToValueAtTime(gainVal, now + 0.04);
      gain.gain.exponentialRampToValueAtTime(0.001, now + 0.65);

      osc1.connect(gain);
      osc2.connect(gain);
      gain.connect(ctx.destination);
      osc1.start(now);
      osc2.start(now + 0.18);
      osc1.stop(now + 0.68);
      osc2.stop(now + 0.68);
    } catch {
      return;
    }
  };

  useEffect(() => {
    playChimePulse(0);
    if (typeof navigator !== 'undefined' && typeof navigator.vibrate === 'function') {
      try {
        navigator.vibrate([240, 120, 240]);
      } catch {
        // ignore
      }
    }
    const interval = window.setInterval(() => {
      setElapsedSec((prev) => {
        const next = prev + 1;
        if (next >= MAX_RING_SECONDS) {
          onDismissNormalOrAutoStop(alarm.alarmId);
          return next;
        }
        if (next % 2 === 0) {
          playChimePulse(Math.min(1, next / 45));
          if (typeof navigator !== 'undefined' && typeof navigator.vibrate === 'function') {
            try {
              navigator.vibrate([180, 90, 180]);
            } catch {
              // ignore
            }
          }
        }
        return next;
      });
    }, 1000);

    return () => {
      window.clearInterval(interval);
      if (audioCtxRef.current) {
        void audioCtxRef.current.close().catch(() => undefined);
        audioCtxRef.current = null;
      }
    };
  }, [alarm.alarmId]);

  const minsLeft = Math.max(0, Math.ceil((MAX_RING_SECONDS - elapsedSec) / 60));
  const isStudySchedule = /hẹn học|học cùng|giờ học|nhóm/i.test(alarm.label || '');

    return (
    <div
      className="modal-backdrop"
      role="dialog"
      aria-modal="true"
      aria-label="Chuông báo thức đang kêu"
      onPointerDown={() => {
        if (soundMutedByBrowser) {
          playChimePulse(Math.min(1, elapsedSec / 60));
        }
      }}
    >
      <div className="modal-sheet" style={{ borderColor: 'var(--amber-main)', borderWidth: 2 }}>
        <div className="row-between" style={{ marginBottom: 8 }}>
          <span className="pill pill-amber">
            {isNormalMode
              ? 'Báo thức phụ'
              : isStudySchedule
                ? 'Đến giờ hẹn học!'
                : 'Báo thức Sáng Chính'}
          </span>
          <span className="pill pill-green">Tự tắt sau {minsLeft} phút</span>
        </div>

        <div
          className="alarm-time-large"
          style={{ fontSize: '3.1rem', textAlign: 'center', margin: '8px 0' }}
        >
          {alarm.localTime}
        </div>
        <div style={{ textAlign: 'center', fontWeight: 800, fontSize: '1.08rem', marginBottom: 12 }}>
          {alarm.label || (isStudySchedule ? 'Đến giờ vào bàn học bài' : 'Đến giờ dậy ôn bài')}
        </div>

        {soundMutedByBrowser && (
          <button
            type="button"
            className="btn btn-secondary btn-compact btn-full"
            style={{ marginBottom: 10 }}
            onClick={() => playChimePulse(0.5)}
          >
            Bật tiếng chuông
          </button>
        )}

        {isNormalMode ? (
          <div style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
            <button
              type="button"
              className="btn btn-primary btn-full"
              onClick={() => onDismissNormalOrAutoStop(alarm.alarmId)}
            >
              Tắt chuông
            </button>
            <button
              type="button"
              className="btn btn-secondary btn-full"
              onClick={() => {
                if (onSnoozeNormal) {
                  onSnoozeNormal(alarm, snoozeMins);
                } else {
                  onDismissNormalOrAutoStop(alarm.alarmId);
                }
              }}
            >
              Hoãn {snoozeMins} phút
            </button>
          </div>
        ) : (
          <>
            <div
              className="sub-box-soft"
              style={{ fontSize: '0.9rem', lineHeight: 1.45, marginBottom: 14 }}
            >
              Bấm <strong>Mở câu hỏi</strong> để tạm im chuông trong <strong>02:00</strong> và giải đúng 1 câu để tắt hẳn chuông, giữ Chuỗi &amp; nhận +30 Xu.
            </div>
            <button
              type="button"
              className="btn btn-primary btn-full"
              onClick={() => onOpenQuestionToStop(alarm.alarmId)}
            >
              Mở câu hỏi
            </button>
          </>
        )}
      </div>
    </div>
  );
};
