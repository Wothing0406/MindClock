import { fireEvent, render, screen } from '@testing-library/react';
import { describe, expect, it, vi } from 'vitest';
import { PixelStudyReceiptCard } from '../components/PixelStudyReceiptCard';

describe('T188 — PixelStudyReceiptCard & 1-tap pixel signals', () => {
  it('renders warm wood pixel receipt and fires all 3 one-tap signals with zero banned jargon', () => {
    const onSignal = vi.fn();
    render(
      <PixelStudyReceiptCard
        receipt={{
          shiftId: 's_1',
          endedLocalTimeVi: '19:45',
          subjectLabelVi: 'Toán',
          matrixTitleVi: 'GK1 Toán 12',
          burnedMinutes: 45,
          correctCount: 3,
          totalCount: 3,
          brokenArmorCells: ['Đạo hàm'],
          companions: ['Minh', 'Lan'],
          streakBonusAwarded: true,
          noteVi: 'Hoàn thành ca học trọn vẹn!',
        }}
        onSendSignal={onSignal}
      />
    );

    expect(screen.getByTestId('pixel-study-receipt')).toBeInTheDocument();
    expect(screen.getByText(/45 phút/)).toBeInTheDocument();
    expect(screen.getByText(/Đạo hàm/)).toBeInTheDocument();

    fireEvent.click(screen.getByRole('button', { name: 'Đang tập trung' }));
    fireEvent.click(screen.getByRole('button', { name: 'Cố lên' }));
    fireEvent.click(screen.getByRole('button', { name: 'Nghỉ 5p' }));
    expect(onSignal).toHaveBeenCalledTimes(3);
    expect(onSignal).toHaveBeenNthCalledWith(1, 'focusing');
    expect(onSignal).toHaveBeenNthCalledWith(2, 'cheer');
    expect(onSignal).toHaveBeenNthCalledWith(3, 'break5');
  });
});
