import React, { useMemo, useState } from 'react';
import { iosApi } from '../lib/apiClient';
import {
  ALL_THPT_SUBJECTS,
  computeRecommendedBedtimes,
  computeTimetableWakeSuggestion,
  getSubjectLabelVi,
} from '../lib/catalog';
import { detectIosEnvironment, launchShortcutWithPermissionGuard } from '../lib/iosBridge';
import { openIosCalendarSync } from '../lib/shortcutCatalog';
import { soundEngine } from '../lib/soundEngine';
import { AlarmChallengeMode, AlarmItem, TimetableSlotItem } from '../types';

export type AlarmToneId = 'sunrise_bell' | 'warm_marimba' | 'clear_chime';

const ALARM_TONE_KEY = 'mc_alarm_tone_v1';

export function loadPreferredAlarmTone(): AlarmToneId {
  try {
    const raw = localStorage.getItem(ALARM_TONE_KEY);
    if (raw === 'warm_marimba' || raw === 'clear_chime') return raw;
  } catch {
    // ignore
  }
  return 'sunrise_bell';
}

export function playAlarmToneSample(tone: AlarmToneId): void {
  if (typeof window === 'undefined') return;
  const AudioCtx =
    window.AudioContext ||
    (window as unknown as { webkitAudioContext?: typeof AudioContext }).webkitAudioContext;
  if (!AudioCtx) {
    soundEngine.playSuccessChime();
    return;
  }
  try {
    const ctx = new AudioCtx();
    const notes =
      tone === 'warm_marimba'
        ? [523.25, 659.25, 783.99]
        : tone === 'clear_chime'
          ? [659.25, 880, 1046.5]
          : [587.33, 739.99, 880];
    const now = ctx.currentTime;
    notes.forEach((freq, idx) => {
      const osc = ctx.createOscillator();
      const gain = ctx.createGain();
      osc.type = tone === 'warm_marimba' ? 'triangle' : 'sine';
      osc.frequency.setValueAtTime(freq, now + idx * 0.16);
      gain.gain.setValueAtTime(0.001, now + idx * 0.16);
      gain.gain.exponentialRampToValueAtTime(0.24, now + idx * 0.16 + 0.03);
      gain.gain.exponentialRampToValueAtTime(0.001, now + idx * 0.16 + 0.42);
      osc.connect(gain);
      gain.connect(ctx.destination);
      osc.start(now + idx * 0.16);
      osc.stop(now + idx * 0.16 + 0.45);
    });
    window.setTimeout(() => {
      void ctx.close().catch(() => undefined);
    }, 1100);
  } catch {
    soundEngine.playSuccessChime();
  }
}

interface AlarmEditorModalProps {
  existingAlarm?: AlarmItem | null;
  defaultMode?: AlarmChallengeMode;
  defaultTime?: string;
  defaultLabel?: string;
  timetableSlots?: TimetableSlotItem[];
  isGuestLocalMode?: boolean;
  onSaved: (saved: AlarmItem) => void;
  onDeleted?: (alarmId: string) => void;
  onPreviewRing?: (alarm: AlarmItem) => void;
  onClose: () => void;
}

const WEEKDAY_ITEMS = [
  { day: 1, label: 'T2' },
  { day: 2, label: 'T3' },
  { day: 3, label: 'T4' },
  { day: 4, label: 'T5' },
  { day: 5, label: 'T6' },
  { day: 6, label: 'T7' },
  { day: 7, label: 'CN' },
];

function shiftTimeMinutes(hhmm: string, deltaMins: number): string {
  const [rawH, rawM] = (hhmm || '06:00').split(':');
  const h = Number.isFinite(Number(rawH)) ? Number(rawH) : 6;
  const m = Number.isFinite(Number(rawM)) ? Number(rawM) : 0;
  const wrapped = (((h * 60 + m + deltaMins) % 1440) + 1440) % 1440;
  return `${String(Math.floor(wrapped / 60)).padStart(2, '0')}:${String(wrapped % 60).padStart(2, '0')}`;
}

export const AlarmEditorModal: React.FC<AlarmEditorModalProps> = ({
  existingAlarm,
  defaultMode = 'short_review',
  defaultTime = '06:00',
  defaultLabel = 'Báo thức Sáng Chính',
  timetableSlots = [],
  isGuestLocalMode = false,
  onSaved,
  onDeleted,
  onPreviewRing,
  onClose,
}) => {
  const env = detectIosEnvironment();
  const initialBaseLabel = existingAlarm?.label
    ? existingAlarm.label.split(' · ')[0]
    : defaultLabel;

  const [localTime, setLocalTime] = useState(existingAlarm?.localTime || defaultTime);
  const [challengeMode, setChallengeMode] = useState<AlarmChallengeMode>(
    existingAlarm?.challengeMode || defaultMode
  );
  const [subjectCode, setSubjectCode] = useState(existingAlarm?.subjectCode || 'AUTO');
  const [label, setLabel] = useState(initialBaseLabel);
  const [weekdays, setWeekdays] = useState<number[]>(
    existingAlarm ? existingAlarm.weekdays : [1, 2, 3, 4, 5, 6, 7]
  );
  const [toneId, setToneId] = useState<AlarmToneId>(() => loadPreferredAlarmTone());
  const [enabled, setEnabled] = useState(existingAlarm ? existingAlarm.enabled : true);
  const [saving, setSaving] = useState(false);
  const [deleting, setDeleting] = useState(false);
  const [errorVi, setErrorVi] = useState<string | null>(null);

  const isMorningWindow = useMemo(() => {
    const [hRaw, mRaw] = (localTime || '06:00').split(':');
    const mins = (Number(hRaw) || 0) * 60 + (Number(mRaw) || 0);
    return mins >= 4 * 60 && mins <= 9 * 60 + 45;
  }, [localTime]);

  const bedtimeAdvice = useMemo(() => computeRecommendedBedtimes(localTime), [localTime]);
  const wakeSuggestion = useMemo(
    () => computeTimetableWakeSuggestion(timetableSlots),
    [timetableSlots]
  );

  const toggleDay = (d: number) => {
    soundEngine.playUiTap();
    setWeekdays((prev) =>
      prev.includes(d) ? prev.filter((x) => x !== d) : [...prev, d].sort()
    );
  };

  const handleSave = async (installOnIphoneAfterSave = false) => {
    setSaving(true);
    setErrorVi(null);
    const cleanLabel =
      label.trim() ||
      (challengeMode === 'normal' ? 'Chuông nhắc học bài' : 'Báo thức Sáng Chính');

    try {
      let saved: AlarmItem;
      if (isGuestLocalMode) {
        saved = {
          alarmId: existingAlarm?.alarmId || `local_alarm_${Date.now()}`,
          localTime,
          timeZone: 'Asia/Ho_Chi_Minh',
          weekdays,
          enabled,
          label:
            challengeMode === 'normal'
              ? cleanLabel
              : `${cleanLabel} · ${getSubjectLabelVi(subjectCode)}`,
          subjectCode,
          challengeMode,
          snoozeMinutes: challengeMode === 'normal' ? 5 : null,
          revision: (existingAlarm?.revision || 0) + 1,
          iosSyncStatus: 'not_installed',
          iosSyncLabelVi: 'Báo thức lưu trên máy',
          shortcutUrl: '',
          wakeChallengeUrl: '',
        };
      } else if (existingAlarm) {
        saved = await iosApi.updateAlarm(existingAlarm.alarmId, {
          localTime,
          weekdays,
          enabled,
          label: cleanLabel,
          subjectCode,
          challengeMode,
          snoozeMinutes: challengeMode === 'normal' ? 5 : null,
        });
      } else {
        saved = await iosApi.createAlarm(
          {
            localTime,
            weekdays,
            enabled,
            label: cleanLabel,
            subjectCode,
            challengeMode,
            snoozeMinutes: challengeMode === 'normal' ? 5 : null,
          },
          `alarm_upsert_${Date.now()}_${Math.random().toString(36).slice(2, 7)}`
        );
      }
      soundEngine.playSuccessChime();
      if (installOnIphoneAfterSave) {
        if (saved.shortcutUrl) {
          launchShortcutWithPermissionGuard(saved.shortcutUrl, () => {
            openIosCalendarSync(undefined, [
              {
                localTime: saved.localTime,
                label: saved.label,
                weekdays: saved.weekdays,
                alarmId: saved.alarmId,
              },
            ]);
          });
        } else {
          openIosCalendarSync(undefined, [
            {
              localTime: saved.localTime,
              label: saved.label,
              weekdays: saved.weekdays,
              alarmId: saved.alarmId,
            },
          ]);
        }
      }
      onSaved(saved);
    } catch (err) {
      setErrorVi(err instanceof Error ? err.message : 'Chưa lưu được báo thức. Bạn thử lại nhé.');
    } finally {
      setSaving(false);
    }
  };

  const handleDelete = async () => {
    if (!existingAlarm || !onDeleted) return;
    setDeleting(true);
    setErrorVi(null);
    try {
      if (!isGuestLocalMode) {
        await iosApi.deleteAlarm(existingAlarm.alarmId);
      }
      onDeleted(existingAlarm.alarmId);
    } catch (err) {
      setErrorVi(err instanceof Error ? err.message : 'Chưa xóa được báo thức.');
    } finally {
      setDeleting(false);
    }
  };

  return (
    <div className="modal-backdrop" role="dialog" aria-modal="true" aria-label="Cấu hình báo thức">
      <div className="modal-sheet" style={{ maxWidth: 560 }}>
        <div className="row-between" style={{ marginBottom: 10 }}>
          <strong style={{ fontSize: '1.12rem' }}>
            {existingAlarm ? 'Chỉnh sửa báo thức' : 'Đặt báo thức & hẹn giờ học'}
          </strong>
          <button type="button" className="btn btn-ghost btn-compact" onClick={onClose}>
            Đóng
          </button>
        </div>

        {errorVi && (
          <div className="notice-banner notice-warn">
            <span>{errorVi}</span>
          </div>
        )}

        <span className="field-label">Chế độ chuông</span>
        <div className="segmented-control" style={{ marginBottom: 12 }}>
          <button
            type="button"
            className={`segmented-btn ${challengeMode !== 'normal' ? 'segmented-btn-active' : ''}`}
            onClick={() => {
              soundEngine.playUiTap();
              setChallengeMode('short_review');
            }}
          >
            Chuông thử thách
          </button>
          <button
            type="button"
            className={`segmented-btn ${challengeMode === 'normal' ? 'segmented-btn-active' : ''}`}
            onClick={() => {
              soundEngine.playUiTap();
              setChallengeMode('normal');
            }}
          >
            Báo thức phụ
          </button>
        </div>

        <div className="sub-box-soft" style={{ marginBottom: 12 }}>
          <div className="row-between" style={{ gap: 10, flexWrap: 'wrap' }}>
            <div style={{ flex: 1, minWidth: 140 }}>
              <label className="field-label" htmlFor="alarm-editor-time">
                Giờ reo chuông
              </label>
              <input
                id="alarm-editor-time"
                type="time"
                className="input-field"
                style={{ fontSize: '1.35rem', fontWeight: 800 }}
                value={localTime}
                onChange={(e) => setLocalTime(e.target.value)}
              />
            </div>
            <div style={{ display: 'flex', flexWrap: 'wrap', gap: 6 }}>
              {[
                { label: '-1g', delta: -60 },
                { label: '+1g', delta: 60 },
                { label: '-5p', delta: -5 },
                { label: '+5p', delta: 5 },
              ].map((st) => (
                <button
                  key={st.label}
                  type="button"
                  className="btn btn-secondary btn-compact"
                  onClick={() => {
                    soundEngine.playUiTap();
                    setLocalTime((cur) => shiftTimeMinutes(cur, st.delta));
                  }}
                >
                  {st.label}
                </button>
              ))}
            </div>
          </div>

          <div className="weekday-row" style={{ marginTop: 8 }}>
            {['05:30', '06:00', '14:00', '19:30', '20:00', '20:30', '21:00'].map((preset) => (
              <button
                key={preset}
                type="button"
                className={`day-chip ${localTime === preset ? 'day-chip-active' : ''}`}
                onClick={() => {
                  soundEngine.playUiTap();
                  setLocalTime(preset);
                }}
              >
                {preset}
              </button>
            ))}
          </div>

          {wakeSuggestion && wakeSuggestion.suggestedTime !== localTime && (
            <div
              className="row-between"
              style={{
                marginTop: 8,
                padding: '6px 10px',
                borderRadius: 10,
                background: 'var(--green-soft)',
                fontSize: '0.81rem',
                gap: 8,
                flexWrap: 'wrap',
              }}
            >
              <span>
                <strong>Gợi ý theo lịch học:</strong> {wakeSuggestion.suggestedTime} ({wakeSuggestion.reasonVi})
              </span>
              <button
                type="button"
                className="btn btn-secondary btn-compact"
                onClick={() => {
                  soundEngine.playUiTap();
                  setLocalTime(wakeSuggestion.suggestedTime);
                  setSubjectCode(wakeSuggestion.firstSubjectCode || 'AUTO');
                }}
              >
                Dùng giờ này
              </button>
            </div>
          )}

          <div style={{ marginTop: 8, fontSize: '0.82rem', color: 'var(--ink-muted)', lineHeight: 1.45 }}>
            {isMorningWindow ? (
              <>
                <strong>Nhịp ngủ khỏe mạnh:</strong> {bedtimeAdvice.noteVi}
              </>
            ) : (
              <>
                <strong>Nhắc lịch học bài:</strong> Chuông sẽ reo đúng giờ hẹn học mà không ảnh hưởng giờ ngủ tối.
              </>
            )}
          </div>
        </div>

        <div style={{ marginBottom: 12 }}>
          <div className="row-between" style={{ marginBottom: 6, flexWrap: 'wrap', gap: 6 }}>
            <span className="field-label" style={{ marginBottom: 0 }}>
              {weekdays.length === 0 ? 'Chế độ: Reo một lần' : 'Lặp lại trong tuần'}
            </span>
            <div style={{ display: 'flex', gap: 6 }}>
              <button
                type="button"
                className="btn btn-ghost btn-compact"
                style={{ minHeight: 28, padding: '2px 8px', fontSize: '0.76rem' }}
                onClick={() => setWeekdays([1, 2, 3, 4, 5, 6, 7])}
              >
                Mỗi ngày
              </button>
              <button
                type="button"
                className="btn btn-ghost btn-compact"
                style={{ minHeight: 28, padding: '2px 8px', fontSize: '0.76rem' }}
                onClick={() => setWeekdays([1, 2, 3, 4, 5])}
              >
                Thứ 2–6
              </button>
              <button
                type="button"
                className="btn btn-ghost btn-compact"
                style={{ minHeight: 28, padding: '2px 8px', fontSize: '0.76rem' }}
                onClick={() => setWeekdays([])}
              >
                Một lần
              </button>
            </div>
          </div>
          <div className="weekday-row">
            {WEEKDAY_ITEMS.map((w) => (
              <button
                key={w.day}
                type="button"
                className={`day-chip ${weekdays.includes(w.day) ? 'day-chip-active' : ''}`}
                onClick={() => toggleDay(w.day)}
              >
                {w.label}
              </button>
            ))}
          </div>
        </div>

        {challengeMode !== 'normal' ? (
          <>
            <div style={{ marginBottom: 12 }}>
              <span className="field-label">Môn câu hỏi đánh thức</span>
              <div className="weekday-row">
                <button
                  type="button"
                  className={`day-chip ${subjectCode === 'AUTO' ? 'day-chip-active' : ''}`}
                  style={{ padding: '0 10px' }}
                  onClick={() => {
                    soundEngine.playUiTap();
                    setSubjectCode('AUTO');
                  }}
                >
                  Theo lịch học
                </button>
                {ALL_THPT_SUBJECTS.map((s) => (
                  <button
                    key={s.code}
                    type="button"
                    className={`day-chip ${subjectCode === s.code ? 'day-chip-active' : ''}`}
                    style={{ padding: '0 10px' }}
                    onClick={() => {
                      soundEngine.playUiTap();
                      setSubjectCode(s.code);
                    }}
                  >
                    {s.labelVi}
                  </button>
                ))}
              </div>
            </div>

            <div style={{ marginBottom: 12 }}>
              <span className="field-label">Kiểu câu hỏi tắt chuông</span>
              <div className="weekday-row">
                <button
                  type="button"
                  className={`day-chip ${challengeMode === 'short_review' ? 'day-chip-active' : ''}`}
                  style={{ flex: 1, padding: '0 10px' }}
                  onClick={() => setChallengeMode('short_review')}
                >
                  1 câu trọng tâm
                </button>
                <button
                  type="button"
                  className={`day-chip ${challengeMode === 'mini_quiz' ? 'day-chip-active' : ''}`}
                  style={{ flex: 1, padding: '0 10px' }}
                  onClick={() => setChallengeMode('mini_quiz')}
                >
                  4 ý Đúng/Sai
                </button>
              </div>
              <div style={{ fontSize: '0.8rem', color: 'var(--ink-muted)', marginTop: 4 }}>
                Chế độ Thử thách không có nút Hoãn và không có nút dừng miễn phí (tự tắt sau tối đa 15 phút reo).
              </div>
            </div>
          </>
        ) : (
          <div className="sub-box-soft" style={{ marginBottom: 12, fontSize: '0.84rem' }}>
            Báo thức phụ cho phép <strong>Tắt chuông 1 chạm</strong> hoặc <strong>Hoãn 5 phút</strong> khi chuông kêu.
          </div>
        )}

        <div style={{ marginBottom: 12 }}>
          <label className="field-label" htmlFor="alarm-editor-label">
            Nhãn ghi chú báo thức
          </label>
          <input
            id="alarm-editor-label"
            type="text"
            className="input-field"
            value={label}
            onChange={(e) => setLabel(e.target.value)}
            maxLength={64}
            placeholder="VD: Dậy sáng ôn bài / Đến giờ học Lý"
          />
        </div>

        <div style={{ marginBottom: 12 }}>
          <span className="field-label">Âm sắc chuông tăng dần</span>
          <div className="weekday-row">
            {(
              [
                { id: 'sunrise_bell', label: 'Chuông ban mai' },
                { id: 'warm_marimba', label: 'Gỗ ấm dịu' },
                { id: 'clear_chime', label: 'Hồi chuông sáng' },
              ] as const
            ).map((t) => (
              <button
                key={t.id}
                type="button"
                className={`day-chip ${toneId === t.id ? 'day-chip-active' : ''}`}
                style={{ padding: '0 10px' }}
                onClick={() => {
                  setToneId(t.id);
                  try {
                    localStorage.setItem(ALARM_TONE_KEY, t.id);
                  } catch {
                    // ignore
                  }
                  playAlarmToneSample(t.id);
                }}
              >
                {t.label}
              </button>
            ))}
          </div>
        </div>

        <div className="row-between" style={{ marginBottom: 14, flexWrap: 'wrap', gap: 8 }}>
          <label style={{ display: 'inline-flex', alignItems: 'center', gap: 8, fontWeight: 700, cursor: 'pointer' }}>
            <input
              type="checkbox"
              checked={enabled}
              onChange={(e) => setEnabled(e.target.checked)}
            />
            <span>Đang bật chuông</span>
          </label>
          <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
            <button
              type="button"
              className="btn btn-secondary btn-compact"
              onClick={() => playAlarmToneSample(toneId)}
            >
              Nghe thử chuông
            </button>
            {onPreviewRing && (
              <button
                type="button"
                className="btn btn-secondary btn-compact"
                onClick={() => {
                  const previewItem: AlarmItem = existingAlarm
                    ? {
                        ...existingAlarm,
                        localTime,
                        weekdays,
                        challengeMode,
                        subjectCode,
                        label: label.trim() || existingAlarm.label,
                      }
                    : {
                        alarmId: 'preview_draft_alarm',
                        localTime,
                        timeZone: 'Asia/Ho_Chi_Minh',
                        weekdays,
                        enabled: true,
                        label:
                          label.trim() ||
                          (challengeMode === 'normal'
                            ? 'Chuông nhắc học bài'
                            : 'Báo thức Sáng Chính'),
                        subjectCode,
                        challengeMode,
                        snoozeMinutes: challengeMode === 'normal' ? 5 : null,
                        revision: 1,
                        iosSyncStatus: 'not_installed',
                        iosSyncLabelVi: 'Bản xem thử chuông',
                        shortcutUrl: '',
                        wakeChallengeUrl: '',
                      };
                  onClose();
                  onPreviewRing(previewItem);
                }}
              >
                Kêu thử ngay
              </button>
            )}
          </div>
        </div>

        {existingAlarm && (
          <div className="sub-box-soft" style={{ marginBottom: 14, fontSize: '0.84rem' }}>
            <div className="row-between" style={{ flexWrap: 'wrap', gap: 8 }}>
              <span>
                {env.isIos ? existingAlarm.iosSyncLabelVi : 'Tải lịch nhắc chuông cho thiết bị'}
              </span>
              <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
                <button
                  type="button"
                  className="btn btn-secondary btn-compact"
                  onClick={() =>
                    openIosCalendarSync(
                      !isGuestLocalMode ? iosApi.getAlarmIcsHref(existingAlarm.alarmId) : undefined,
                      [
                        {
                          localTime,
                          label: label.trim() || existingAlarm.label,
                          weekdays,
                          alarmId: existingAlarm.alarmId,
                        },
                      ]
                    )
                  }
                >
                  Thêm lịch chuông
                </button>
              </div>
            </div>
          </div>
        )}

        <div style={{ display: 'flex', flexWrap: 'wrap', gap: 8 }}>
          <button
            type="button"
            className="btn btn-primary"
            style={{ flex: 2 }}
            disabled={saving || deleting}
            onClick={() => void handleSave(false)}
          >
            {saving ? 'Đang lưu' : existingAlarm ? 'Lưu thay đổi' : 'Lưu báo thức'}
          </button>
          {env.isIos && (
            <button
              type="button"
              className="btn btn-amber"
              style={{ flex: 2 }}
              disabled={saving || deleting}
              onClick={() => void handleSave(true)}
            >
              Lưu &amp; hẹn Lịch
            </button>
          )}
          {existingAlarm && onDeleted && (
            <button
              type="button"
              className="btn btn-ghost"
              style={{ color: 'var(--danger-main)' }}
              disabled={saving || deleting}
              onClick={() => void handleDelete()}
            >
              {deleting ? 'Đang xóa' : 'Xóa báo thức'}
            </button>
          )}
        </div>
      </div>
    </div>
  );
};
