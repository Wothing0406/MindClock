import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { CommitmentGroupsModal } from '../components/CommitmentGroupsModal';
import { WellbeingAndReviewPanel } from '../components/WellbeingAndReviewPanel';
import { iosApi } from '../lib/apiClient';
import * as iosBridge from '../lib/iosBridge';
import { HubData } from '../types';

function makeMinimalHub(): HubData {
  return {
    me: {
      userId: 'u-self',
      alias: 'Quang',
      gradeLevel: '12',
      selectedSubjects: ['TOAN'],
      avatarId: 'avatar_sunrise',
      streak: 3,
      coins: 50,
      xp: 120,
    },
    alarms: [],
    groups: [],
    incomingInvites: [],
    dailyPlan: null,
  } as unknown as HubData;
}

describe('T217 P1: Sleep reminder, FSRS-6 urgency sort & direct friend search', () => {
  beforeEach(() => {
    window.localStorage.clear();
    vi.restoreAllMocks();
  });

  it('sorts stored mistakes oldest-first with Ôn hôm nay / Sắp quên / Mới nhầm pills', () => {
    const now = Date.now();
    window.localStorage.setItem(
      'mc_mistake_notebook_v1',
      JSON.stringify([
        {
          questionId: 'q-new',
          subjectCode: 'TOAN',
          topicTitleVi: 'Tích phân mới nhầm',
          stem: 'Tính tích phân...',
          whereWentWrongVi: 'Nhầm dấu cận',
          howToFixVi: 'Kiểm tra lại cận trên dưới',
          savedAtIso: new Date(now - 2 * 3_600_000).toISOString(),
        },
        {
          questionId: 'q-old',
          subjectCode: 'VAT_LY',
          topicTitleVi: 'Nhiệt học đã quá 24h',
          stem: 'Tính nhiệt lượng...',
          whereWentWrongVi: 'Quên đổi đơn vị',
          howToFixVi: 'Đổi sang kg trước khi nhân',
          savedAtIso: new Date(now - 30 * 3_600_000).toISOString(),
        },
        {
          questionId: 'q-mid',
          subjectCode: 'HOA_HOC',
          topicTitleVi: 'Este sắp quên',
          stem: 'Thủy phân este...',
          whereWentWrongVi: 'Nhầm tỷ lệ mol',
          howToFixVi: 'Viết phương trình cân bằng',
          savedAtIso: new Date(now - 10 * 3_600_000).toISOString(),
        },
      ])
    );

    const { container } = render(
      <WellbeingAndReviewPanel isGuestLocalMode wakeTimeFromAlarm="05:45" />
    );

    expect(screen.getByText('Ôn hôm nay')).toBeTruthy();
    expect(screen.getByText('Sắp quên')).toBeTruthy();
    expect(screen.getByText('Mới nhầm')).toBeTruthy();

    const textOrder = container.textContent || '';
    expect(textOrder.indexOf('Nhiệt học đã quá 24h')).toBeLessThan(
      textOrder.indexOf('Este sắp quên')
    );
    expect(textOrder.indexOf('Este sắp quên')).toBeLessThan(
      textOrder.indexOf('Tích phân mới nhầm')
    );
  });

  it('toggles sleep reminder with Web Notification permission and falls back when unsupported', async () => {
    const permSpy = vi
      .spyOn(iosBridge, 'requestWebNotificationPermission')
      .mockResolvedValueOnce('granted')
      .mockResolvedValueOnce('unsupported');

    const { container } = render(
      <WellbeingAndReviewPanel isGuestLocalMode wakeTimeFromAlarm="05:45" />
    );

    fireEvent.click(screen.getByRole('button', { name: 'Bật nhắc ngủ' }));

    await waitFor(() => {
      expect(screen.getByRole('button', { name: 'Tắt nhắc ngủ' })).toBeTruthy();
    });
    expect(screen.getByText(/22:25/)).toBeTruthy();
    expect(JSON.parse(window.localStorage.getItem('mc_sleep_reminder_v1') || '{}').enabled).toBe(
      true
    );

    fireEvent.click(screen.getByRole('button', { name: 'Tắt nhắc ngủ' }));
    expect(screen.getByRole('button', { name: 'Bật nhắc ngủ' })).toBeTruthy();

    fireEvent.click(screen.getByRole('button', { name: 'Bật nhắc ngủ' }));
    await waitFor(() => {
      expect(screen.getByText(/chưa hỗ trợ nhắc giờ/i)).toBeTruthy();
    });
    expect(permSpy).toHaveBeenCalledTimes(2);

    const buttons = Array.from(container.querySelectorAll('button'));
    for (const btn of buttons) {
      const words = (btn.textContent || '').trim().split(/\s+/).filter(Boolean);
      expect(words.length).toBeLessThanOrEqual(4);
    }
  });

  it('searches students directly inside CommitmentGroupsModal and sends friend request', async () => {
    vi.spyOn(iosApi, 'fetchCommitmentGroupHub').mockResolvedValue({
      membershipLimit: 3,
      groups: [],
      group: null,
      incomingInvites: [],
    });
    vi.spyOn(iosApi, 'fetchGroupWakeupFeed').mockResolvedValue([]);
    vi.spyOn(iosApi, 'fetchFriends').mockResolvedValue([]);
    vi.spyOn(iosApi, 'fetchFriendRequests').mockResolvedValue({ incoming: [], outgoing: [] });
    const searchSpy = vi.spyOn(iosApi, 'searchStudents').mockResolvedValue([
      {
        userId: 'u-minh',
        alias: 'Minh Khôi 12A',
        avatarId: 'avatar_sunrise',
        gradeLevel: 'Lớp 12',
        studyLevel: 'Khá',
        selectedSubjects: ['TOAN'],
        friendshipStatus: 'none',
      },
    ]);
    const sendSpy = vi.spyOn(iosApi, 'sendFriendRequest').mockResolvedValue(undefined);

    const { container } = render(
      <CommitmentGroupsModal
        hub={makeMinimalHub()}
        onRefreshHub={async () => undefined}
        onClose={() => undefined}
      />
    );

    const input = screen.getByPlaceholderText('Tìm bạn theo tên để kết bạn...');
    fireEvent.change(input, { target: { value: 'Minh' } });
    fireEvent.click(screen.getByRole('button', { name: 'Tìm bạn' }));

    await waitFor(() => {
      expect(screen.getByText('Minh Khôi 12A')).toBeTruthy();
    });
    expect(searchSpy).toHaveBeenCalledWith({ q: 'Minh' });

    fireEvent.click(screen.getByRole('button', { name: 'Kết bạn' }));
    await waitFor(() => {
      expect(sendSpy).toHaveBeenCalledWith('u-minh');
      expect(screen.getByRole('button', { name: 'Đã gửi' })).toBeTruthy();
    });

    const buttons = Array.from(container.querySelectorAll('button'));
    for (const btn of buttons) {
      const words = (btn.textContent || '').trim().split(/\s+/).filter(Boolean);
      expect(words.length).toBeLessThanOrEqual(4);
    }
  });
});
