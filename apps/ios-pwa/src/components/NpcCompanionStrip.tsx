import React, { useCallback, useEffect, useState } from 'react';
import { iosApi } from '../lib/apiClient';
import { NpcArbiterTurnResponse, NpcCompanionId } from '../types';

interface NpcCompanionStripProps {
  subjectCode: string;
  trigger?: string;
  isGuestLocalMode?: boolean;
  onAction: (actionKey: string, npcId: string) => void;
}

const NPC_META: Array<{
  id: NpcCompanionId;
  nameVi: string;
  roleVi: string;
  accent: string;
}> = [
  { id: 'khoi', nameVi: 'Khôi', roleVi: 'Giữ nhịp học', accent: '#126F73' },
  { id: 'linh', nameVi: 'Linh', roleVi: 'Gợi ý bài khó', accent: '#3D4FB0' },
  { id: 'minh', nameVi: 'Minh', roleVi: 'Soi ý còn yếu', accent: '#C77B10' },
  { id: 'bao', nameVi: 'Bảo', roleVi: 'Giữ lửa nhóm', accent: '#2E7D32' },
];

const SAFE_JARGON_RE =
  /\b(?:API|LLM|JSON|RAG|Elo|FSRS|LaTeX|Prompt|Token|Debug|Mock|Fallback|Schema|Fine-tune)\b/gi;

function cleanTextVi(raw?: string | null): string {
  return String(raw || '').replace(SAFE_JARGON_RE, '').replace(/\s{2,}/g, ' ').trim();
}

function clampCtaLabel(raw?: string | null): string {
  const words = cleanTextVi(raw).split(/\s+/).filter(Boolean);
  if (words.length === 0) return 'Vào bàn học';
  return words.slice(0, 4).join(' ');
}

function buildLocalTurn(
  npcId: NpcCompanionId,
  hourLocal: number
): NpcArbiterTurnResponse {
  if (npcId === 'linh') {
    return {
      activeNpcId: 'linh',
      displayNameVi: 'Linh',
      roleLabelVi: 'Gợi ý bài khó',
      state: 'ACTIVE_TURN',
      messageVi: 'Gặp câu khó thì tách giả thiết từng dòng, mình gợi mở từng bước.',
      ctaLabelVi: 'Mở luyện tập',
      ctaAction: 'open_practice',
    };
  }
  if (npcId === 'minh') {
    return {
      activeNpcId: 'minh',
      displayNameVi: 'Minh',
      roleLabelVi: 'Soi ý còn yếu',
      state: 'ACTIVE_TURN',
      messageVi: 'Mở sổ tay xem lại các dạng bài hay nhầm để gỡ điểm chắc hơn.',
      ctaLabelVi: 'Ôn ý yếu',
      ctaAction: 'open_weak_topic',
    };
  }
  if (npcId === 'bao') {
    return {
      activeNpcId: 'bao',
      displayNameVi: 'Bảo',
      roleLabelVi: 'Giữ lửa nhóm',
      state: 'ACTIVE_TURN',
      messageVi: 'Hôm nay giữ trọn nhịp học nhỏ thôi cũng đủ giúp nhóm giữ chuỗi.',
      ctaLabelVi: 'Mở nhóm học',
      ctaAction: 'open_groups',
    };
  }
  const lateNight = hourLocal >= 20 || hourLocal < 5;
  return {
    activeNpcId: 'khoi',
    displayNameVi: 'Khôi',
    roleLabelVi: 'Giữ nhịp học',
    state: 'ACTIVE_TURN',
    messageVi: lateNight
      ? 'Tối rồi, pha cốc trà ấm hoặc nước lọc rồi ôn nhẹ trước giờ ngủ nhé.'
      : 'Chọn một phiên học ngắn 20 phút, xong rồi nghỉ mắt cho tỉnh táo.',
    ctaLabelVi: 'Vào bàn học',
    ctaAction: 'open_cafe',
  };
}

export const NpcCompanionStrip: React.FC<NpcCompanionStripProps> = ({
  subjectCode,
  trigger = 'today_open',
  isGuestLocalMode = false,
  onAction,
}) => {
  const [activeTurn, setActiveTurn] = useState<NpcArbiterTurnResponse | null>(() =>
    buildLocalTurn('khoi', new Date().getHours())
  );
  const [loading, setLoading] = useState<boolean>(false);

  const fetchTurn = useCallback(
    async (directNpcId?: NpcCompanionId) => {
      const hourLocal = new Date().getHours();
      if (isGuestLocalMode) {
        setActiveTurn(buildLocalTurn(directNpcId || 'khoi', hourLocal));
        return;
      }
      setLoading(true);
      try {
        const res = await iosApi.requestNpcArbiterTurn({
          trigger: directNpcId ? 'user_tap_npc' : trigger,
          subjectCode,
          hourLocal,
          directNpcId,
        });
        setActiveTurn({
          ...res,
          messageVi: cleanTextVi(res.messageVi) || buildLocalTurn(directNpcId || 'khoi', hourLocal).messageVi,
          ctaLabelVi: clampCtaLabel(res.ctaLabelVi),
          displayNameVi: cleanTextVi(res.displayNameVi) || 'Khôi',
          roleLabelVi: cleanTextVi(res.roleLabelVi) || 'Đồng hành',
        });
      } catch {
        setActiveTurn(buildLocalTurn(directNpcId || 'khoi', hourLocal));
      } finally {
        setLoading(false);
      }
    },
    [isGuestLocalMode, subjectCode, trigger]
  );

  useEffect(() => {
    void fetchTurn();
  }, [fetchTurn]);

  const currentId = (activeTurn?.activeNpcId || 'khoi') as NpcCompanionId;
  const meta = NPC_META.find((m) => m.id === currentId) || NPC_META[0];

  return (
    <section
      className="card mc-npc-strip mc-enter"
      aria-label="Bạn đồng hành quán học"
      data-testid="npc-companion-strip"
    >
      <div className="mc-npc-selector" role="tablist" aria-label="Chọn nhân vật">
        {NPC_META.map((npc) => {
          const isActive = npc.id === currentId;
          return (
            <button
              key={npc.id}
              type="button"
              role="tab"
              aria-selected={isActive}
              className={`mc-npc-chip ${isActive ? 'mc-npc-chip-active' : ''}`}
              style={{
                minHeight: 44,
                borderColor: isActive ? npc.accent : undefined,
              }}
              disabled={loading}
              onClick={() => void fetchTurn(npc.id)}
            >
              {npc.nameVi}
            </button>
          );
        })}
      </div>

      {activeTurn && (
        <div
          className="mc-npc-body"
          data-active-npc={currentId}
          data-testid="npc-active-speaker"
        >
          <div
            className="mc-npc-avatar"
            style={{ backgroundColor: meta.accent }}
            aria-hidden="true"
          >
            {activeTurn.displayNameVi.slice(0, 1).toUpperCase()}
          </div>
          <div className="mc-npc-content">
            <div style={{ display: 'flex', alignItems: 'center', gap: 6, flexWrap: 'wrap' }}>
              <strong style={{ fontSize: '0.94rem' }}>{activeTurn.displayNameVi}</strong>
              <span className="pill pill-neutral">{activeTurn.roleLabelVi}</span>
            </div>
            <p className="mc-npc-line">
              {loading ? 'Đang nghĩ lời nhắn...' : activeTurn.messageVi}
            </p>
          </div>
          <button
            type="button"
            className="btn btn-secondary btn-compact"
            style={{ minHeight: 44, whiteSpace: 'nowrap', flexShrink: 0 }}
            onClick={() => onAction(activeTurn.ctaAction, currentId)}
          >
            {clampCtaLabel(activeTurn.ctaLabelVi)}
          </button>
        </div>
      )}
    </section>
  );
};
