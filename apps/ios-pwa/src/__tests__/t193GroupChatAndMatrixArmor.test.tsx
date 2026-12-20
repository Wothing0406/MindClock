import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { GroupPixelChatCard } from '../components/GroupPixelChatCard';
import { iosApi } from '../lib/apiClient';

describe('T193 — GroupPixelChatCard 3-phase lock & 1-tap pixel signals', () => {
  beforeEach(() => {
    vi.restoreAllMocks();
  });

  it('locks free-text input during Đang đốt while allowing 3 one-tap signals', async () => {
    vi.spyOn(iosApi, 'fetchGroupPixelChat').mockResolvedValue({
      items: [
        {
          id: 'm1',
          senderAlias: 'Minh',
          phase: 'pre_shift',
          textVi: 'Vào bàn thôi!',
          isOneTap: false,
          sentAtIso: '2026-12-19T12:00:00Z',
        },
      ],
      signals: { focusing: 'Đang tập trung', cheer: 'Cố lên', break5: 'Nghỉ 5p' },
    });
    const sendSpy = vi.spyOn(iosApi, 'sendGroupPixelChat').mockResolvedValue({
      message: { id: 'm2' },
    });

    render(<GroupPixelChatCard groupId="grp_1" />);
    await waitFor(() => expect(screen.getByText(/Vào bàn thôi/)).toBeInTheDocument());

    // Pre-shift allows text input
    expect(screen.getByPlaceholderText('Nhắn nhanh với nhóm...')).toBeInTheDocument();

    // Switch to focus_running -> locks free text
    fireEvent.click(screen.getByRole('button', { name: 'Đang đốt' }));
    expect(screen.queryByPlaceholderText('Nhắn nhanh với nhóm...')).toBeNull();
    expect(screen.getByText(/Đang khóa chat tự do/)).toBeInTheDocument();

    // One-tap signals still work
    fireEvent.click(screen.getByRole('button', { name: 'Cố lên' }));
    await waitFor(() =>
      expect(sendSpy).toHaveBeenCalledWith('grp_1', { phase: 'focus_running', signalKey: 'cheer' })
    );
  });
});
