import React, { useMemo, useState } from 'react';
import { iosApi } from '../lib/apiClient';
import {
  ALL_THPT_SUBJECTS,
  computeRecommendedBedtimes,
  getSubjectLabelVi,
} from '../lib/catalog';
import { detectIosEnvironment, triggerIosShortcutUrl } from '../lib/iosBridge';
import { soundEngine } from '../lib/soundEngine';
import { AlarmChallengeMode, AlarmItem } from '../types';

interface AlarmEditorModalProps {
  existingAlarm?: AlarmItem | null;
  defaultMode?: AlarmChallengeMode;
  defaultTime?: string;
  defaultLabel?: string;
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
    existingAlarm?.weekdays?.length ? existingAlarm.weekdays : [1, 2, 3, 4, 5, 6, 7]
  );
  const [enabled, setEnabled] = useState(existingAlarm ? existingAlarm.enabled : true);
  const [saving, setSaving] = useState(false);
  const [deleting, setDeleting] = useState(false);
  const [errorVi, setErrorVi] = useState<string | null>(null);

  const bedtimeAdvice = useMemo(() => computeRecommendedBedtimes(localTime), [localTime]);

  const toggleDay = (d: number) => {
    soundEngine.playUiTap();
    setWeekdays((prev) =>
      prev.includes(d) ? (prev.length > 1 ? prev.filter((x) => x !== d) : prev) : [...prev, d].sort()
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
      if (installOnIphoneAfterSave && saved.shortcutUrl) {
        triggerIosShortcutUrl(saved.shortcutUrl);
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

          <div style={{ marginTop: 8, fontSize: '0.82rem', color: 'var(--ink-muted)', lineHeight: 1.45 }}>
            <strong>Nhịp ngủ khỏe mạnh:</strong> {bedtimeAdvice.noteVi}
          </div>
        </div>

        <div style={{ marginBottom: 12 }}>
          <span className="field-label">Lặp lại các thứ trong tuần</span>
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
              onClick={() => soundEngine.playSuccessChime()}
            >
              Nghe thử chuông
            </button>
            {existingAlarm && onPreviewRing && (
              <button
                type="button"
                className="btn btn-secondary btn-compact"
                onClick={() => {
                  onClose();
                  onPreviewRing(existingAlarm);
                }}
              >
                Kêu thử ngay
              </button>
            )}
          </div>
        </div>

        {existingAlarm && !isGuestLocalMode && (
          <div className="sub-box-soft" style={{ marginBottom: 14, fontSize: '0.84rem' }}>
            <div className="row-between" style={{ flexWrap: 'wrap', gap: 8 }}>
              <span>
                {env.isIos ? existingAlarm.iosSyncLabelVi : 'Tải tệp nhắc lịch cho điện thoại / máy tính'}
              </span>
              <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
                {env.isIos && existingAlarm.shortcutUrl && (
                  <button
                    type="button"
                    className="btn btn-amber btn-compact"
                    onClick={() => triggerIosShortcutUrl(existingAlarm.shortcutUrl)}
                  >
                    Cài chuông iPhone
                  </button>
                )}
                <a
                  href={iosApi.getAlarmIcsHref(existingAlarm.alarmId)}
                  className="btn btn-secondary btn-compact"
                >
                  Tải tệp lịch
                </a>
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
          {env.isIos && !isGuestLocalMode && (
            <button
              type="button"
              className="btn btn-amber"
              style={{ flex: 2 }}
              disabled={saving || deleting}
              onClick={() => void handleSave(true)}
            >
              Cài Đồng hồ iPhone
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
