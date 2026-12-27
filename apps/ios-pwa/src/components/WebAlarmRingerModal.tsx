import React, { useEffect, useState } from 'react';
import { soundEngine } from '../lib/soundEngine';
import { AlarmItem } from '../types';
import { loadPreferredAlarmTone } from './AlarmEditorModal';

interface WebAlarmRingerModalProps {
  alarm: AlarmItem;
  onOpenQuestionToStop: (alarmId: string) => void;
  onWakeGrace5m?: (alarm: AlarmItem) => void;
  onDismissNormalOrAutoStop: (alarmId: string) => void;
  onSnoozeNormal?: (alarm: AlarmItem, snoozeMinutes: number) => void;
}

const MAX_RING_SECONDS = 15 * 60;
const FULL_VOLUME_RAMP_SECONDS = 45;

export const WebAlarmRingerModal: React.FC<WebAlarmRingerModalProps> = ({
  alarm,
  onOpenQuestionToStop,
  onWakeGrace5m,
  onDismissNormalOrAutoStop,
  onSnoozeNormal,
}) => {
  const [elapsedSec, setElapsedSec] = useState(0);
  const [soundMutedByBrowser, setSoundMutedByBrowser] = useState(false);

  const isNormalMode = alarm.challengeMode === 'normal';
  const snoozeMins = alarm.snoozeMinutes || 5;
  const rampProgress = Math.min(1, elapsedSec / FULL_VOLUME_RAMP_SECONDS);
  const currentVolumePct = Math.min(100, Math.round(22 + rampProgress * 78));

  const triggerRingBurst = (sec: number) => {
    const ratio = Math.min(1, sec / FULL_VOLUME_RAMP_SECONDS);
    const ok = soundEngine.playEscalatingAlarmPulse(ratio, loadPreferredAlarmTone());
    setSoundMutedByBrowser(!ok);
    if (typeof navigator !== 'undefined' && typeof navigator.vibrate === 'function') {
      try {
        navigator.vibrate([280, 120, 280, 120, 360]);
      } catch {
        // ignore
      }
    }
  };

  useEffect(() => {
    triggerRingBurst(0);
    const interval = window.setInterval(() => {
      setElapsedSec((prev) => {
        const next = prev + 1;
        if (next >= MAX_RING_SECONDS) {
          soundEngine.stopAlarmAudio();
          onDismissNormalOrAutoStop(alarm.alarmId);
          return next;
        }
        if (next % 2 === 0) {
          triggerRingBurst(next);
        }
        return next;
      });
    }, 1000);

    return () => {
      window.clearInterval(interval);
      soundEngine.stopAlarmAudio();
    };
  }, [alarm.alarmId]);

  const minsLeft = Math.max(0, Math.ceil((MAX_RING_SECONDS - elapsedSec) / 60));
  const isStudySchedule = /hẹn học|học cùng|giờ học|nhóm/i.test(alarm.label || '');

  return (
    <div
      className="modal-backdrop"
      style={{ zIndex: 9000 }}
      role="dialog"
      aria-modal="true"
      aria-label="Chuông báo thức đang kêu"
      onPointerDown={() => {
        soundEngine.unlockAlarmAudioAndWakeLock();
        if (soundMutedByBrowser) {
          triggerRingBurst(elapsedSec);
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
        <div style={{ textAlign: 'center', fontWeight: 800, fontSize: '1.08rem', marginBottom: 10 }}>
          {alarm.label || (isStudySchedule ? 'Đến giờ vào bàn học bài' : 'Đến giờ dậy ôn bài')}
        </div>

        <div
          className="sub-box-amber"
          data-testid="alarm-volume-ramp-meter"
          style={{ marginBottom: 12, padding: '8px 12px' }}
        >
          <div className="row-between" style={{ fontSize: '0.82rem', fontWeight: 800, marginBottom: 4 }}>
            <span>Âm lượng chuông tăng dần</span>
            <span>{currentVolumePct}% / 100%</span>
          </div>
          <div
            style={{
              height: 8,
              borderRadius: 999,
              background: 'rgba(18, 111, 115, 0.14)',
              overflow: 'hidden',
            }}
          >
            <div
              style={{
                width: '100%',
                transform: `scaleX(${Math.max(0, Math.min(1, currentVolumePct / 100))})`,
                transformOrigin: 'left center',
                height: '100%',
                borderRadius: 999,
                background: 'linear-gradient(90deg, #126F73, #E08E26)',
                transition: 'transform 0.4s ease',
              }}
            />
          </div>
        </div>

        {soundMutedByBrowser && (
          <button
            type="button"
            className="btn btn-amber btn-compact btn-full"
            style={{ marginBottom: 10 }}
            onClick={() => {
              soundEngine.unlockAlarmAudioAndWakeLock();
              triggerRingBurst(Math.max(15, elapsedSec));
            }}
          >
            Bật tiếng chuông
          </button>
        )}

        {isNormalMode ? (
          <div style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
            <button
              type="button"
              className="btn btn-primary btn-full"
              onClick={() => {
                soundEngine.stopAlarmAudio();
                onDismissNormalOrAutoStop(alarm.alarmId);
              }}
            >
              Tắt chuông
            </button>
            <button
              type="button"
              className="btn btn-secondary btn-full"
              onClick={() => {
                soundEngine.stopAlarmAudio();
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
          <div style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
            <div
              className="sub-box-soft"
              style={{ fontSize: '0.9rem', lineHeight: 1.45, marginBottom: 4 }}
            >
              {isStudySchedule
                ? 'Đến giờ vào bàn rồi. Mở phiên học ngay hoặc làm câu chốt ca khi xong nhé.'
                : 'Tạm im 5 phút để rửa mặt cho tỉnh. Giải xong 1 câu 15 giây mới đóng hẳn chuông.'}
            </div>
            {!isStudySchedule && onWakeGrace5m && (
              <button
                type="button"
                className="btn btn-primary btn-full"
                onClick={() => {
                  soundEngine.stopAlarmAudio();
                  onWakeGrace5m(alarm);
                }}
              >
                Đã dậy (Tạm im 5p)
              </button>
            )}
            <button
              type="button"
              className={`btn ${!isStudySchedule && onWakeGrace5m ? 'btn-secondary' : 'btn-primary'} btn-full`}
              onClick={() => {
                soundEngine.stopAlarmAudio();
                onOpenQuestionToStop(alarm.alarmId);
              }}
            >
              {isStudySchedule ? 'Vào bàn ngay' : 'Mở câu hỏi'}
            </button>
          </div>
        )}
      </div>
    </div>
  );
};
