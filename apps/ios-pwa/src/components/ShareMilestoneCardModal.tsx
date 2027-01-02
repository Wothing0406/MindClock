import React, { useEffect, useRef, useState } from 'react';
import { createPortal } from 'react-dom';
import { getSubjectLabelVi } from '../lib/catalog';

interface ShareMilestoneCardModalProps {
  open: boolean;
  alias: string;
  streakDays: number;
  subjectCode: string;
  headlineVi: string;
  sublineVi: string;
  masteryBandVi?: string;
  suggestedDrinkVi?: string;
  onClose: () => void;
}

export const ShareMilestoneCardModal: React.FC<ShareMilestoneCardModalProps> = ({
  open,
  alias,
  streakDays,
  subjectCode,
  headlineVi,
  sublineVi,
  masteryBandVi,
  suggestedDrinkVi,
  onClose,
}) => {
  const canvasRef = useRef<HTMLCanvasElement | null>(null);
  const [statusVi, setStatusVi] = useState<string | null>(null);
  const subjLabel = getSubjectLabelVi(subjectCode || 'TOAN');

  useEffect(() => {
    if (!open || !canvasRef.current) return;
    const canvas = canvasRef.current;
    const ctx = canvas.getContext('2d');
    if (!ctx) return;

    const w = 540;
    const h = 960;
    canvas.width = w;
    canvas.height = h;

    // Warm cozy cafe pixel-inspired gradient background
    const grad = ctx.createLinearGradient(0, 0, 0, h);
    grad.addColorStop(0, '#134e4a');
    grad.addColorStop(0.55, '#0f3d39');
    grad.addColorStop(1, '#1e293b');
    ctx.fillStyle = grad;
    ctx.fillRect(0, 0, w, h);

    // Subtle border frame
    ctx.strokeStyle = '#f59e0b';
    ctx.lineWidth = 6;
    ctx.strokeRect(24, 24, w - 48, h - 48);

    // Brand badge
    ctx.fillStyle = '#fef3c7';
    ctx.font = 'bold 28px system-ui, sans-serif';
    ctx.fillText('MindClock · Quán Cafe Học Tập', 56, 92);

    // Time stamp
    const now = new Date();
    const hhmm = `${String(now.getHours()).padStart(2, '0')}:${String(now.getMinutes()).padStart(2, '0')}`;
    ctx.fillStyle = '#fcd34d';
    ctx.font = 'bold 84px system-ui, sans-serif';
    ctx.fillText(hhmm, 56, 220);

    // Headline
    ctx.fillStyle = '#ffffff';
    ctx.font = 'bold 38px system-ui, sans-serif';
    ctx.fillText(headlineVi, 56, 290);

    // Streak & Subject Card
    ctx.fillStyle = 'rgba(255, 255, 255, 0.1)';
    ctx.fillRect(56, 350, w - 112, 260);
    ctx.strokeStyle = 'rgba(252, 211, 77, 0.45)';
    ctx.lineWidth = 2;
    ctx.strokeRect(56, 350, w - 112, 260);

    ctx.fillStyle = '#fde68a';
    ctx.font = 'bold 48px system-ui, sans-serif';
    ctx.fillText(`Chuỗi ${streakDays} ngày`, 84, 430);

    ctx.fillStyle = '#e2e8f0';
    ctx.font = 'bold 28px system-ui, sans-serif';
    ctx.fillText(`Môn: ${subjLabel}`, 84, 495);

    ctx.fillStyle = '#cbd5e1';
    ctx.font = '24px system-ui, sans-serif';
    ctx.fillText(sublineVi.slice(0, 42), 84, 555);

    // Mastery band & Khôi's drink badge
    let badgeY = 650;
    if (masteryBandVi && masteryBandVi.trim()) {
      ctx.fillStyle = 'rgba(18, 111, 115, 0.55)';
      ctx.fillRect(56, badgeY, w - 112, 74);
      ctx.strokeStyle = 'rgba(94, 234, 212, 0.65)';
      ctx.lineWidth = 2;
      ctx.strokeRect(56, badgeY, w - 112, 74);
      ctx.fillStyle = '#ccfbf1';
      ctx.font = 'bold 25px system-ui, sans-serif';
      ctx.fillText(`Độ vững: ${masteryBandVi.trim().slice(0, 28)}`, 84, badgeY + 46);
      badgeY += 94;
    }

    if (suggestedDrinkVi && suggestedDrinkVi.trim()) {
      ctx.fillStyle = 'rgba(199, 123, 16, 0.32)';
      ctx.fillRect(56, badgeY, w - 112, 74);
      ctx.strokeStyle = 'rgba(252, 211, 77, 0.55)';
      ctx.lineWidth = 2;
      ctx.strokeRect(56, badgeY, w - 112, 74);
      ctx.fillStyle = '#fef3c7';
      ctx.font = 'bold 24px system-ui, sans-serif';
      ctx.fillText(`Khôi mời: ${suggestedDrinkVi.trim().slice(0, 28)}`, 84, badgeY + 46);
    }

    // Footer
    ctx.fillStyle = '#94a3b8';
    ctx.font = '24px system-ui, sans-serif';
    ctx.fillText(`${alias || 'Học sinh'} · mindclock.online`, 56, h - 72);
  }, [open, alias, streakDays, subjLabel, headlineVi, sublineVi, masteryBandVi, suggestedDrinkVi]);

  if (!open) return null;

  const handleDownload = () => {
    const canvas = canvasRef.current;
    if (!canvas) return;
    const url = canvas.toDataURL('image/png');
    const a = document.createElement('a');
    a.href = url;
    a.download = `mindclock-story-${Date.now()}.png`;
    a.click();
    setStatusVi('Đã tải ảnh Story 9:16 về máy!');
  };

  const handleShare = async () => {
    const canvas = canvasRef.current;
    if (!canvas) return;
    try {
      const blob = await new Promise<Blob | null>((resolve) => canvas.toBlob(resolve, 'image/png'));
      if (blob && typeof navigator !== 'undefined' && navigator.share) {
        const file = new File([blob], 'mindclock-story.png', { type: 'image/png' });
        if (!navigator.canShare || navigator.canShare({ files: [file] })) {
          await navigator.share({
            title: 'MindClock · Thành tích hôm nay',
            text: `${headlineVi} · Chuỗi ${streakDays} ngày (${subjLabel})`,
            files: [file],
          });
          return;
        }
      }
      handleDownload();
    } catch {
      handleDownload();
    }
  };

  const modalNode = (
    <div className="modal-backdrop" role="dialog" aria-modal="true" aria-label="Thẻ khoe thành tích 9:16">
      <div className="modal-sheet" style={{ maxWidth: 400, display: 'grid', gap: 12 }}>
        <div className="row-between">
          <h3 style={{ margin: 0 }}>Thẻ khoe thành tích</h3>
          <button
            type="button"
            className="btn btn-ghost btn-compact"
            style={{ minHeight: 44, minWidth: 44 }}
            onClick={onClose}
          >
            Đóng
          </button>
        </div>
        {(masteryBandVi || suggestedDrinkVi) && (
          <div style={{ display: 'flex', flexWrap: 'wrap', gap: 6, justifyContent: 'center' }}>
            {masteryBandVi && <span className="pill pill-green">{masteryBandVi}</span>}
            {suggestedDrinkVi && <span className="pill pill-amber">{suggestedDrinkVi}</span>}
          </div>
        )}
        <div style={{ display: 'flex', justifyContent: 'center' }}>
          <canvas
            ref={canvasRef}
            style={{
              width: 225,
              height: 400,
              borderRadius: 16,
              border: '1px solid var(--border-warm)',
            }}
          />
        </div>
        {statusVi && (
          <div style={{ fontSize: '0.84rem', color: 'var(--green-main)', textAlign: 'center', fontWeight: 700 }}>
            {statusVi}
          </div>
        )}
        <div style={{ display: 'flex', gap: 8 }}>
          <button type="button" className="btn btn-secondary" style={{ flex: 1 }} onClick={handleDownload}>
            Tải ảnh 9:16
          </button>
          <button type="button" className="btn btn-primary" style={{ flex: 1 }} onClick={() => void handleShare()}>
            Chia sẻ ngay
          </button>
        </div>
      </div>
    </div>
  );

  return typeof document !== 'undefined' ? createPortal(modalNode, document.body) : modalNode;
};
