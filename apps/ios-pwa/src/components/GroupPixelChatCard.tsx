import React, { useCallback, useEffect, useState } from 'react';
import { iosApi } from '../lib/apiClient';

interface PixelChatMessage {
  id: string;
  senderAlias: string;
  phase: string;
  signalKey?: string | null;
  textVi: string;
  isOneTap: boolean;
  sentAtIso: string;
}

interface GroupPixelChatCardProps {
  groupId: string;
}

const WOOD_STYLE: React.CSSProperties = {
  background: '#f7eed6',
  color: '#2b1e16',
  border: '3px solid #5c3d28',
  borderRadius: 6,
  padding: 12,
  boxShadow: '3px 3px 0 #3a2618',
};

export const GroupPixelChatCard: React.FC<GroupPixelChatCardProps> = ({ groupId }) => {
  const [phase, setPhase] = useState<'pre_shift' | 'focus_running' | 'tea_break'>('pre_shift');
  const [items, setItems] = useState<PixelChatMessage[]>([]);
  const [draft, setDraft] = useState('');
  const [busy, setBusy] = useState(false);
  const [errorVi, setErrorVi] = useState<string | null>(null);

  const loadMessages = useCallback(async () => {
    try {
      const res = await iosApi.fetchGroupPixelChat(groupId);
      setItems(Array.isArray(res.items) ? (res.items as unknown as PixelChatMessage[]) : []);
    } catch {
      // ignore transient network error
    }
  }, [groupId]);

  useEffect(() => {
    void loadMessages();
  }, [loadMessages]);

  const sendSignal = async (signalKey: 'focusing' | 'cheer' | 'break5') => {
    setBusy(true);
    setErrorVi(null);
    try {
      await iosApi.sendGroupPixelChat(groupId, { phase, signalKey });
      await loadMessages();
    } catch (err) {
      setErrorVi(err instanceof Error ? err.message : 'Chưa gửi được tín hiệu.');
    } finally {
      setBusy(false);
    }
  };

  const sendText = async () => {
    const clean = draft.trim();
    if (!clean) return;
    setBusy(true);
    setErrorVi(null);
    try {
      await iosApi.sendGroupPixelChat(groupId, { phase, textVi: clean });
      setDraft('');
      await loadMessages();
    } catch (err) {
      setErrorVi(err instanceof Error ? err.message : 'Chưa gửi được tin nhắn.');
    } finally {
      setBusy(false);
    }
  };

  const locked = phase === 'focus_running';

  return (
    <section style={WOOD_STYLE} data-testid="group-pixel-chat" aria-label="Chat nhóm 3 pha">
      <div
        style={{
          display: 'flex',
          justifyContent: 'space-between',
          alignItems: 'center',
          gap: 6,
          flexWrap: 'wrap',
          marginBottom: 8,
          borderBottom: '2px dashed #8c6443',
          paddingBottom: 6,
        }}
      >
        <strong>BÀN TRÀ NHÓM</strong>
        <div style={{ display: 'flex', gap: 4, flexWrap: 'wrap' }}>
          {(
            [
              { id: 'pre_shift', label: 'Trước ca' },
              { id: 'focus_running', label: 'Đang đốt' },
              { id: 'tea_break', label: 'Giải lao' },
            ] as const
          ).map((p) => (
            <button
              key={p.id}
              type="button"
              className={`day-chip ${phase === p.id ? 'day-chip-active' : ''}`}
              style={{ fontSize: '0.75rem', padding: '0 8px', minHeight: 28 }}
              onClick={() => setPhase(p.id)}
            >
              {p.label}
            </button>
          ))}
        </div>
      </div>

      <div
        style={{
          maxHeight: 140,
          overflowY: 'auto',
          display: 'grid',
          gap: 4,
          marginBottom: 8,
          fontSize: '0.83rem',
        }}
      >
        {items.length === 0 ? (
          <div style={{ color: '#6b5340' }}>
            Chưa có tin nhắn nào. Bấm tín hiệu nhanh để giữ nhịp cùng nhóm.
          </div>
        ) : (
          items.slice(-12).map((m) => (
            <div key={m.id}>
              <strong>{m.senderAlias}:</strong> {m.textVi}
            </div>
          ))
        )}
      </div>

      {errorVi && (
        <div style={{ fontSize: '0.8rem', color: '#991b1b', marginBottom: 6 }}>{errorVi}</div>
      )}

      <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap', marginBottom: 8 }}>
        <button type="button" className="btn btn-secondary btn-compact" disabled={busy} onClick={() => void sendSignal('focusing')}>
          Đang tập trung
        </button>
        <button type="button" className="btn btn-secondary btn-compact" disabled={busy} onClick={() => void sendSignal('cheer')}>
          Cố lên
        </button>
        <button type="button" className="btn btn-secondary btn-compact" disabled={busy} onClick={() => void sendSignal('break5')}>
          Nghỉ 5p
        </button>
      </div>

      {locked ? (
        <div style={{ fontSize: '0.8rem', color: '#7c2d12', fontWeight: 700 }}>
          Đang khóa chat tự do trong giờ đốt — chỉ dùng 3 tín hiệu nhanh ở trên.
        </div>
      ) : (
        <div style={{ display: 'flex', gap: 6 }}>
          <input
            type="text"
            className="input-field"
            placeholder="Nhắn nhanh với nhóm..."
            value={draft}
            onChange={(e) => setDraft(e.target.value)}
            onKeyDown={(e) => {
              if (e.key === 'Enter' && !e.nativeEvent.isComposing) void sendText();
            }}
            style={{ flex: 1, minHeight: 38, fontSize: '0.86rem' }}
          />
          <button
            type="button"
            className="btn btn-primary btn-compact"
            disabled={busy || !draft.trim()}
            onClick={() => void sendText()}
          >
            Gửi
          </button>
        </div>
      )}
    </section>
  );
};
