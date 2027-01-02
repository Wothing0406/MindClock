import React, { useRef, useState } from 'react';
import { soundEngine } from '../lib/soundEngine';
import { CommitmentGroupDetailWire } from '../types';
import { MamPetView } from './AvatarBadgeView';

interface FloatingMiniPetOverlayProps {
  primaryGroup: CommitmentGroupDetailWire | null;
  groupCount: number;
  collapsed: boolean;
  onToggleCollapsed: (next: boolean) => void;
  onOpenGroupsModal: () => void;
}

export const FloatingMiniPetOverlay: React.FC<FloatingMiniPetOverlayProps> = ({
  primaryGroup,
  groupCount,
  collapsed,
  onToggleCollapsed,
  onOpenGroupsModal,
}) => {
  const [pos, setPos] = useState<{ right: number; bottom: number }>({ right: 8, bottom: 84 });
  const [showQuickPopup, setShowQuickPopup] = useState(false);
  const dragStateRef = useRef<{
    pointerId: number;
    startX: number;
    startY: number;
    origRight: number;
    origBottom: number;
    moved: boolean;
  } | null>(null);

  const pet = primaryGroup?.pet || null;

  const handlePointerDown = (e: React.PointerEvent<HTMLDivElement>) => {
    if ((e.target as HTMLElement).closest('button[data-collapse-btn="1"]')) return;
    e.currentTarget.setPointerCapture(e.pointerId);
    dragStateRef.current = {
      pointerId: e.pointerId,
      startX: e.clientX,
      startY: e.clientY,
      origRight: pos.right,
      origBottom: pos.bottom,
      moved: false,
    };
  };

  const handlePointerMove = (e: React.PointerEvent<HTMLDivElement>) => {
    const st = dragStateRef.current;
    if (!st || st.pointerId !== e.pointerId) return;
    const dx = e.clientX - st.startX;
    const dy = e.clientY - st.startY;
    if (Math.abs(dx) > 6 || Math.abs(dy) > 6) {
      st.moved = true;
    }
    if (!st.moved) return;
    const maxR = typeof window !== 'undefined' ? Math.max(24, window.innerWidth - 180) : 320;
    const maxB = typeof window !== 'undefined' ? Math.max(90, window.innerHeight - 130) : 640;
    setPos({
      right: Math.min(maxR, Math.max(8, st.origRight - dx)),
      bottom: Math.min(maxB, Math.max(76, st.origBottom - dy)),
    });
  };

  const handlePointerUp = (e: React.PointerEvent<HTMLDivElement>) => {
    const st = dragStateRef.current;
    if (!st || st.pointerId !== e.pointerId) return;
    dragStateRef.current = null;
    if (!st.moved) {
      soundEngine.playUiTap();
      setShowQuickPopup((v) => !v);
    }
  };

  if (collapsed) {
    return (
      <div
        className="mc-pet-collapsed-dock"
        style={{
          position: 'fixed',
          right: 8,
          bottom: 84,
          zIndex: 35,
        }}
      >
        <button
          type="button"
          className="btn btn-primary btn-compact pet-toggle-btn"
          aria-label="Mở Mầm Sáng"
          style={{
            minHeight: 44,
            minWidth: 44,
            padding: '8px 14px',
            borderRadius: 999,
            boxShadow: 'var(--shadow-lift)',
            whiteSpace: 'nowrap',
          }}
          onClick={() => {
            soundEngine.playUiTap();
            onToggleCollapsed(false);
          }}
        >
          Mầm Sáng
        </button>
      </div>
    );
  }

  return (
    <>
      <div
        onPointerDown={handlePointerDown}
        onPointerMove={handlePointerMove}
        onPointerUp={handlePointerUp}
        role="button"
        tabIndex={0}
        aria-label="Thú cưng Mầm Sáng nhóm"
        onKeyDown={(e) => {
          if (e.key === 'Enter' || e.key === ' ') {
            e.preventDefault();
            setShowQuickPopup((v) => !v);
          }
        }}
        className="card"
        style={{
          position: 'fixed',
          right: pos.right,
          bottom: pos.bottom,
          zIndex: 35,
          margin: 0,
          padding: '7px 10px',
          display: 'flex',
          alignItems: 'center',
          gap: 8,
          cursor: 'grab',
          userSelect: 'none',
          touchAction: 'none',
          boxShadow: 'var(--shadow-lift)',
          borderColor: pet?.allMembersDoneToday ? 'var(--sunrise-accent)' : 'var(--green-main)',
        }}
      >
        <MamPetView
          stage={pet?.stage ?? 1}
          allDoneToday={Boolean(pet?.allMembersDoneToday)}
          size={40}
        />
        <div style={{ textAlign: 'left', lineHeight: 1.22 }}>
          <div style={{ fontSize: '0.81rem', fontWeight: 800 }}>
            {primaryGroup ? pet?.name || 'Mầm Sáng' : 'Nhóm Mầm Sáng'}
          </div>
          <div style={{ fontSize: '0.73rem', color: 'var(--ink-muted)', fontWeight: 700 }}>
            {primaryGroup && pet
              ? `${pet.streakMilestoneLabelVi} · ${pet.todayCareCount}/${pet.memberCount}`
              : 'Tạo / Vào'}
          </div>
        </div>
        <button
          type="button"
          data-collapse-btn="1"
          className="btn btn-ghost btn-compact"
          aria-label="Thu gọn Mầm Sáng"
          style={{ minHeight: 44, minWidth: 44, padding: '6px 12px', fontSize: '0.84rem', whiteSpace: 'nowrap' }}
          onClick={(e) => {
            e.stopPropagation();
            setShowQuickPopup(false);
            onToggleCollapsed(true);
          }}
        >
          Thu gọn
        </button>
      </div>

      {showQuickPopup && (
        <div
          className="card mc-enter"
          role="dialog"
          aria-label="Xem nhanh thú cưng Mầm Sáng"
          style={{
            position: 'fixed',
            right: Math.min(pos.right, 24),
            bottom: pos.bottom + 66,
            width: 286,
            zIndex: 36,
            margin: 0,
            boxShadow: 'var(--shadow-lift)',
            borderColor: 'var(--green-main)',
          }}
        >
          <div style={{ display: 'flex', alignItems: 'center', gap: 12, marginBottom: 10 }}>
            <MamPetView
              stage={pet?.stage ?? 1}
              allDoneToday={Boolean(pet?.allMembersDoneToday)}
              size={76}
            />
            <div style={{ minWidth: 0 }}>
              <strong style={{ fontSize: '0.98rem', display: 'block' }}>
                {primaryGroup ? `${primaryGroup.name}` : 'Giữ chuỗi cùng bạn bè'}
              </strong>
              <span className="pill pill-green" style={{ marginTop: 4 }}>
                {primaryGroup && pet
                  ? `${pet.stageLabelVi} · ${pet.currentStreakDays} ngày`
                  : `${groupCount}/3 nhóm`}
              </span>
              <div style={{ fontSize: '0.79rem', color: 'var(--ink-muted)', marginTop: 4 }}>
                {primaryGroup && pet
                  ? `Hôm nay ${pet.todayCareCount}/${pet.memberCount} bạn hoàn thành`
                  : 'Lập nhóm tối đa 4 bạn cùng nuôi Mầm Sáng'}
              </div>
            </div>
          </div>

          <div className="grid-2">
            <button
              type="button"
              className="btn btn-primary btn-compact"
              onClick={() => {
                setShowQuickPopup(false);
                onOpenGroupsModal();
              }}
            >
              {primaryGroup ? 'Mở nhóm' : 'Tạo nhóm'}
            </button>
            <button
              type="button"
              className="btn btn-secondary btn-compact"
              onClick={() => setShowQuickPopup(false)}
            >
              Đóng
            </button>
          </div>
        </div>
      )}
    </>
  );
};
