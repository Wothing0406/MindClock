import React from 'react';
import { getSubjectLabelVi } from '../lib/catalog';

interface TodayFocusRoadmapCardProps {
  hasPrimaryAlarm: boolean;
  todaySparkDone: boolean;
  focusSubjectCode: string;
  todayFocusMinutes: number;
  hasActiveFocusShift: boolean;
  mistakeCount: number;
  weakTopics?: string[];
  isLightDay: boolean;
  onToggleLightDay: () => void;
  onStep1Action: () => void;
  onStep2FocusAction: () => void;
  onStep3PracticeAction: () => void;
}

export const TodayFocusRoadmapCard: React.FC<TodayFocusRoadmapCardProps> = ({
  hasPrimaryAlarm,
  todaySparkDone,
  focusSubjectCode,
  todayFocusMinutes,
  hasActiveFocusShift,
  mistakeCount,
  weakTopics = [],
  isLightDay,
  onToggleLightDay,
  onStep1Action,
  onStep2FocusAction,
  onStep3PracticeAction,
}) => {
  const subjLabel = getSubjectLabelVi(focusSubjectCode || 'TOAN');
  const step1Done = todaySparkDone;
  const step2Done = isLightDay || todayFocusMinutes >= 15;
  const step3Done = isLightDay ? step1Done : todayFocusMinutes >= 15 && mistakeCount === 0;

  const activeStep = !step1Done ? 1 : !step2Done ? 2 : !step3Done ? 3 : 0;

  const rowStyle = (stepNo: number, done: boolean): React.CSSProperties => ({
    display: 'flex',
    alignItems: 'center',
    justifyContent: 'space-between',
    gap: 10,
    flexWrap: 'wrap',
    padding: '10px 12px',
    borderRadius: 12,
    background: done
      ? 'rgba(26, 107, 84, 0.08)'
      : activeStep === stepNo
        ? 'var(--amber-soft)'
        : 'var(--bg-soft)',
    border: `1.5px solid ${
      done
        ? 'var(--green-main)'
        : activeStep === stepNo
          ? 'var(--sunrise-accent)'
          : 'var(--border-warm)'
    }`,
  });

  return (
    <section
      className="card card-green mc-enter"
      aria-label="Lộ trình 3 bước hôm nay"
      style={{ marginBottom: 0 }}
    >
      <div className="row-between" style={{ flexWrap: 'wrap', gap: 8, marginBottom: 10 }}>
        <div>
          <strong style={{ fontSize: '1.05rem' }}>Việc hôm nay (3 bước)</strong>
          <div style={{ fontSize: '0.82rem', color: 'var(--ink-muted)', marginTop: 2 }}>
            {activeStep === 0
              ? 'Bạn đã hoàn thành trọn vẹn nhịp học hôm nay — nghỉ ngơi sớm nhé!'
              : isLightDay
                ? 'Đang bật Ngày nhẹ 2 phút — chỉ cần giải 1 câu giữ lửa, không áp lực.'
                : 'Làm lần lượt từ trên xuống dưới, xong bước nào nhẹ đầu bước đó.'}
          </div>
        </div>

        <button
          type="button"
          className={`btn btn-compact ${isLightDay ? 'btn-amber' : 'btn-secondary'}`}
          onClick={onToggleLightDay}
        >
          {isLightDay ? 'Tắt ngày nhẹ' : 'Hôm nay bận'}
        </button>
      </div>

      <div style={{ display: 'grid', gap: 8 }}>
        {/* Bước 1: Thắp lửa sáng */}
        <div style={rowStyle(1, step1Done)}>
          <div style={{ flex: 1, minWidth: 180 }}>
            <div style={{ fontWeight: 800, fontSize: '0.92rem' }}>
              {step1Done ? '✓ ' : '1. '}Khởi động giữ lửa (2 phút)
            </div>
            <div style={{ fontSize: '0.8rem', color: 'var(--ink-muted)' }}>
              {step1Done
                ? 'Đã giải câu sáng & giữ vững Chuỗi hôm nay'
                : hasPrimaryAlarm
                  ? 'Giải 1 câu ngắn để tỉnh táo và giữ Chuỗi (+30 Xu)'
                  : 'Đặt 1 giờ dậy cố định để bắt đầu nhịp sáng'}
            </div>
          </div>
          {!step1Done ? (
            <button
              type="button"
              className="btn btn-primary btn-compact"
              onClick={onStep1Action}
            >
              {hasPrimaryAlarm ? 'Giải câu sáng' : 'Đặt báo thức'}
            </button>
          ) : (
            <span className="pill pill-green">Đã xong</span>
          )}
        </div>

        {/* Bước 2: Đốt 1 ca trọng tâm 15 phút */}
        <div style={rowStyle(2, step2Done)}>
          <div style={{ flex: 1, minWidth: 180 }}>
            <div style={{ fontWeight: 800, fontSize: '0.92rem' }}>
              {step2Done ? '✓ ' : '2. '}Tập trung môn {subjLabel} (15 phút)
            </div>
            <div style={{ fontSize: '0.8rem', color: 'var(--ink-muted)' }}>
              {isLightDay
                ? 'Được miễn trong Ngày nhẹ hôm nay'
                : todayFocusMinutes >= 15
                  ? `Đã tập trung ${todayFocusMinutes} phút hôm nay`
                  : hasActiveFocusShift
                    ? 'Đang có ca học dở tại Bàn tập trung'
                    : 'Ngồi Bàn tập trung tại Phòng học, tắt xao nhãng rồi chốt 3 câu'}
            </div>
          </div>
          {!step2Done ? (
            <button
              type="button"
              className={activeStep === 2 ? 'btn btn-primary btn-compact' : 'btn btn-secondary btn-compact'}
              onClick={onStep2FocusAction}
            >
              {hasActiveFocusShift ? 'Tiếp tục ca' : 'Vào bàn học'}
            </button>
          ) : (
            <span className="pill pill-green">{isLightDay ? 'Ngày nhẹ' : `${todayFocusMinutes} phút`}</span>
          )}
        </div>

        {/* Bước 3: Khóa sổ lỗi sai / Ôn nhanh 3 câu */}
        <div style={rowStyle(3, step3Done)}>
          <div style={{ flex: 1, minWidth: 180 }}>
            <div style={{ fontWeight: 800, fontSize: '0.92rem' }}>
              {step3Done ? '✓ ' : '3. '}
              {mistakeCount > 0 ? `Gỡ ${mistakeCount} câu từng sai (3 phút)` : 'Ôn nhanh 3 câu giữ nhịp'}
            </div>
            <div style={{ fontSize: '0.8rem', color: 'var(--ink-muted)' }}>
              {mistakeCount > 0
                ? 'Làm lại đúng chỗ vừa vấp hiệu quả gấp đôi làm đề tràn lan'
                : weakTopics.length > 0
                  ? `Ưu tiên vá: ${weakTopics.slice(0, 2).join(', ')}`
                  : 'Làm gọn 3 câu bám tuần học hiện tại trên lớp'}
            </div>
          </div>
          <button
            type="button"
            className={
              mistakeCount > 0
                ? 'btn btn-amber btn-compact'
                : activeStep === 3
                  ? 'btn btn-primary btn-compact'
                  : 'btn btn-secondary btn-compact'
            }
            onClick={onStep3PracticeAction}
          >
            {mistakeCount > 0 ? 'Sửa lỗi sai' : 'Làm 3 câu'}
          </button>
        </div>
      </div>
    </section>
  );
};
