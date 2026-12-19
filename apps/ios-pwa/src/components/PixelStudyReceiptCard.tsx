import React from 'react';

export interface StudyReceiptViewData {
  shiftId: string;
  endedLocalTimeVi: string;
  subjectLabelVi: string;
  matrixTitleVi: string;
  burnedMinutes: number;
  correctCount: number;
  totalCount: number;
  brokenArmorCells: string[];
  companions: string[];
  streakBonusAwarded: boolean;
  noteVi: string;
}

interface PixelStudyReceiptCardProps {
  receipt: StudyReceiptViewData;
  onSendSignal?: (signalKey: 'focusing' | 'cheer' | 'break5') => void;
}

const PIXEL_BOX_STYLE: React.CSSProperties = {
  background: '#f7eed6',
  color: '#2b1e16',
  border: '3px solid #5c3d28',
  borderRadius: 6,
  padding: 14,
  boxShadow: '4px 4px 0 #3a2618',
};

export const PixelStudyReceiptCard: React.FC<PixelStudyReceiptCardProps> = ({
  receipt,
  onSendSignal,
}) => {
  return (
    <section
      style={PIXEL_BOX_STYLE}
      aria-label="Biên lai ca học"
      data-testid="pixel-study-receipt"
    >
      <div
        style={{
          display: 'flex',
          justifyContent: 'space-between',
          alignItems: 'center',
          borderBottom: '2px dashed #8c6443',
          paddingBottom: 8,
          marginBottom: 8,
          gap: 8,
          flexWrap: 'wrap',
        }}
      >
        <strong>BIÊN LAI CA HỌC</strong>
        <span>
          {receipt.endedLocalTimeVi} · {receipt.subjectLabelVi}
        </span>
      </div>

      <div style={{ display: 'grid', gap: 4, fontSize: '0.88rem' }}>
        <div>Mục tiêu: {receipt.matrixTitleVi}</div>
        <div>Giờ tập trung thật: {receipt.burnedMinutes} phút</div>
        <div>
          Kết quả chốt ca: {receipt.correctCount}/{receipt.totalCount} câu đúng
        </div>
        {receipt.brokenArmorCells.length > 0 && (
          <div>Ô đã phá giáp: {receipt.brokenArmorCells.join(', ')}</div>
        )}
        {receipt.companions.length > 0 && (
          <div>Ngồi cùng bàn: {receipt.companions.join(', ')}</div>
        )}
        <div
          style={{
            marginTop: 4,
            fontWeight: 700,
            color: receipt.streakBonusAwarded ? '#14532d' : '#9a5b00',
          }}
        >
          {receipt.noteVi}
        </div>
      </div>

      {onSendSignal && (
        <div style={{ display: 'flex', gap: 6, marginTop: 10, flexWrap: 'wrap' }}>
          <button
            type="button"
            className="btn btn-secondary btn-compact"
            onClick={() => onSendSignal('focusing')}
          >
            Đang tập trung
          </button>
          <button
            type="button"
            className="btn btn-secondary btn-compact"
            onClick={() => onSendSignal('cheer')}
          >
            Cố lên
          </button>
          <button
            type="button"
            className="btn btn-secondary btn-compact"
            onClick={() => onSendSignal('break5')}
          >
            Nghỉ 5p
          </button>
        </div>
      )}
    </section>
  );
};
