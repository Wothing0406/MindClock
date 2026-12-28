import { fireEvent, render, screen } from '@testing-library/react';
import { describe, expect, it, vi } from 'vitest';
import { WellbeingAndReviewPanel } from '../components/WellbeingAndReviewPanel';

describe('T216: WellbeingAndReviewPanel P0 UX cleanup', () => {
  it('removes orphan Ý a-d toy buttons, syncs wake time from alarm, and shows real mistake queue', () => {
    window.localStorage.clear();
    window.localStorage.setItem(
      'mc_mistake_notebook_v1',
      JSON.stringify([
        {
          questionId: 'q_err_1',
          subjectCode: 'TOAN',
          topicTitleVi: 'Nguyên hàm - Tích phân',
          stem: 'Tính tích phân cơ bản',
          whereWentWrongVi: 'Quên chia hệ số khi lấy nguyên hàm',
          createdAtIso: new Date().toISOString(),
        },
      ])
    );
    const onStartReview = vi.fn();

    render(
      <WellbeingAndReviewPanel
        isGuestLocalMode
        wakeTimeFromAlarm="06:15"
        onStartMistakeReview={onStartReview}
      />
    );

    expect(screen.queryByText('Xem thứ tự ôn')).toBeNull();
    expect(screen.queryByText('Ý a)')).toBeNull();
    expect(screen.getByText(/Dậy 06:15/)).toBeTruthy();
    expect(screen.getByText(/Nguyên hàm - Tích phân/)).toBeTruthy();

    fireEvent.click(screen.getByRole('button', { name: 'Ôn ngay' }));
    expect(onStartReview).toHaveBeenCalledWith('TOAN');

    fireEvent.click(screen.getByRole('button', { name: 'Đặt máy xa giường' }));
    expect(screen.getByText(/đặt máy xa giường và đi ngủ/)).toBeTruthy();
  });
});
