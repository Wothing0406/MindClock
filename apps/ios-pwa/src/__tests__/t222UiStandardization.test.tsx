import { act, fireEvent, render, screen, waitFor } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { AuthScreen } from '../components/AuthScreen';
import { FloatingMiniPetOverlay } from '../components/FloatingMiniPetOverlay';
import { MasteryReadinessCard } from '../components/MasteryReadinessCard';
import {
  NotificationBellButton,
  NotificationCenterDrawer,
} from '../components/NotificationCenterDrawer';
import { NpcCompanionStrip } from '../components/NpcCompanionStrip';
import { ShareMilestoneCardModal } from '../components/ShareMilestoneCardModal';
import { ToastStack } from '../components/ToastStack';
import { TodayMiniWidgetCard } from '../components/TodayMiniWidgetCard';
import { WellbeingAndReviewPanel } from '../components/WellbeingAndReviewPanel';
import * as apiModule from '../lib/apiClient';
import { AlarmItem, NotificationInboxItem } from '../types';

const BANNED_JARGON_RE =
  /\b(?:API|LLM|JSON|RAG|Elo|FSRS|LaTeX|Prompt|Token|Debug|Mock|Fallback|Schema|Fine-tune)\b/i;

function assertAllButtonsT222Valid(container: HTMLElement): void {
  const buttons = Array.from(
    container.querySelectorAll(
      'button.btn, button.segmented-btn, a.btn, .mc-filter-pill, .mc-npc-chip, .mc-toast-close, .pet-toggle-btn'
    )
  );
  for (const btn of buttons) {
    const label = (btn.textContent || '').replace(/\s+/g, ' ').trim();
    if (label) {
      const words = label.split(/\s+/).filter(Boolean);
      expect(words.length, `Button "${label}" exceeds 4 words`).toBeLessThanOrEqual(4);
      expect(label, `Button "${label}" leaked banned jargon`).not.toMatch(BANNED_JARGON_RE);
    }
    const inlineMinH = (btn as HTMLElement).style?.minHeight;
    if (inlineMinH && inlineMinH.endsWith('px')) {
      expect(
        parseInt(inlineMinH, 10),
        `Button "${label}" minHeight ${inlineMinH} < 44px`
      ).toBeGreaterThanOrEqual(44);
    }
  }
}

const SAMPLE_ALARM: AlarmItem = {
  alarmId: 'alm_t222',
  localTime: '05:45',
  timeZone: 'Asia/Ho_Chi_Minh',
  weekdays: [1, 2, 3, 4, 5, 6, 7],
  enabled: true,
  label: 'Báo thức Sáng Chính',
  subjectCode: 'TOAN',
  challengeMode: 'short_review',
  revision: 1,
  iosSyncStatus: 'synced',
  iosSyncLabelVi: 'Đã đồng bộ',
  shortcutUrl: '',
  wakeChallengeUrl: '',
};

const SAMPLE_NOTIFS: NotificationInboxItem[] = [
  {
    notificationId: 'n_1',
    category: 'alarm',
    titleVi: 'Nhắc chuông sáng 05:45',
    bodyVi: 'Đặt điện thoại xa giường để sáng dậy đúng giờ.',
    actionRoute: '/today',
    isRead: false,
    createdAtIso: new Date().toISOString(),
  },
  {
    notificationId: 'n_2',
    category: 'group',
    titleVi: 'Nhóm Sáng 12A1 vừa giữ lửa',
    bodyVi: 'Minh Anh đã hoàn thành câu sáng hôm nay.',
    actionRoute: '/groups',
    isRead: true,
    createdAtIso: new Date().toISOString(),
  },
];

describe('T222 S3-WEB-DESIGN-SYSTEM-POPUPS-WIDGETS', () => {
  beforeEach(() => {
    vi.restoreAllMocks();
    vi.useRealTimers();
  });

  it('ToastStack caps at 3 items, auto-dismisses after 4.5s, and has >=44x44 close button', () => {
    vi.useFakeTimers();
    const onDismiss = vi.fn();
    const items = [
      { id: 't1', messageVi: 'Thông báo 1', tone: 'ok' as const },
      { id: 't2', messageVi: 'Thông báo 2', tone: 'info' as const },
      { id: 't3', messageVi: 'Thông báo 3', tone: 'warn' as const },
      { id: 't4', messageVi: 'Thông báo 4', tone: 'error' as const },
    ];

    const { container } = render(<ToastStack items={items} onDismiss={onDismiss} />);
    expect(container.querySelectorAll('.mc-toast-item').length).toBe(3);
    expect(container.textContent).not.toContain('Thông báo 1');
    expect(container.textContent).toContain('Thông báo 4');
    expect(container.textContent).not.toMatch(BANNED_JARGON_RE);

    const closeBtn = container.querySelector('.mc-toast-close') as HTMLButtonElement;
    expect(closeBtn.style.minWidth).toBe('44px');
    expect(closeBtn.style.minHeight).toBe('44px');
    fireEvent.click(closeBtn);
    expect(onDismiss).toHaveBeenCalledWith('t2');

    act(() => {
      vi.advanceTimersByTime(4500);
    });
    expect(onDismiss).toHaveBeenCalledWith('t3');
    expect(onDismiss).toHaveBeenCalledWith('t4');
  });

  it('NotificationCenterDrawer supports bell badge, filters, mark-all, and all 4 states', () => {
    const onRetry = vi.fn();
    const onMarkRead = vi.fn();
    const onMarkAllRead = vi.fn();

    const { container: bellWrap } = render(
      <NotificationBellButton unreadCount={3} onClick={() => undefined} />
    );
    expect(screen.getByTestId('notif-unread-badge').textContent).toBe('3');
    assertAllButtonsT222Valid(bellWrap);

    // Loading state
    const { rerender, container } = render(
      <NotificationCenterDrawer
        open
        items={[]}
        unreadCount={0}
        loading
        errorVi={null}
        onClose={() => undefined}
        onRetry={onRetry}
        onMarkRead={onMarkRead}
        onMarkAllRead={onMarkAllRead}
      />
    );
    expect(screen.getByTestId('notif-loading')).toBeTruthy();

    // Error state + Retry
    rerender(
      <NotificationCenterDrawer
        open
        items={[]}
        unreadCount={0}
        loading={false}
        errorVi="Chưa tải được hộp thông báo."
        onClose={() => undefined}
        onRetry={onRetry}
        onMarkRead={onMarkRead}
        onMarkAllRead={onMarkAllRead}
      />
    );
    expect(screen.getByTestId('notif-error')).toBeTruthy();
    fireEvent.click(screen.getByText('Thử lại'));
    expect(onRetry).toHaveBeenCalledTimes(1);

    // Empty state
    rerender(
      <NotificationCenterDrawer
        open
        items={[]}
        unreadCount={0}
        loading={false}
        errorVi={null}
        onClose={() => undefined}
        onRetry={onRetry}
        onMarkRead={onMarkRead}
        onMarkAllRead={onMarkAllRead}
      />
    );
    expect(screen.getByTestId('notif-empty')).toBeTruthy();

    // Success state + Filters + Read-all
    rerender(
      <NotificationCenterDrawer
        open
        items={SAMPLE_NOTIFS}
        unreadCount={1}
        loading={false}
        errorVi={null}
        onClose={() => undefined}
        onRetry={onRetry}
        onMarkRead={onMarkRead}
        onMarkAllRead={onMarkAllRead}
      />
    );
    expect(container.textContent).toContain('Nhắc chuông sáng 05:45');
    expect(container.textContent).toContain('Nhóm Sáng 12A1 vừa giữ lửa');
    expect(container.textContent).not.toMatch(BANNED_JARGON_RE);
    assertAllButtonsT222Valid(container);

    fireEvent.click(screen.getByRole('tab', { name: 'Lịch học' }));
    expect(container.textContent).toContain('Nhắc chuông sáng 05:45');
    expect(container.textContent).not.toContain('Nhóm Sáng 12A1 vừa giữ lửa');

    fireEvent.click(screen.getByRole('tab', { name: 'Nhóm học' }));
    expect(container.textContent).toContain('Nhóm Sáng 12A1 vừa giữ lửa');
    expect(container.textContent).not.toContain('Nhắc chuông sáng 05:45');

    fireEvent.click(screen.getByText('Đọc hết'));
    expect(onMarkAllRead).toHaveBeenCalledTimes(1);
  });

  it('TodayMiniWidgetCard renders clock, streak, task ratio, Vào bàn học, and Thẻ 9:16', () => {
    const onEnter = vi.fn();
    const onShare = vi.fn();
    const { container } = render(
      <TodayMiniWidgetCard
        alarms={[SAMPLE_ALARM]}
        streakDays={12}
        todayCompleted
        completedTasks={2}
        totalTasks={4}
        onEnterStudyDesk={onEnter}
        onOpenShareCard={onShare}
      />
    );
    expect(container.textContent).toContain('Bảng nhanh hôm nay');
    expect(container.textContent).toContain('12 ngày');
    expect(container.textContent).toContain('2/4 việc');
    expect(container.textContent).not.toMatch(BANNED_JARGON_RE);
    assertAllButtonsT222Valid(container);

    fireEvent.click(screen.getByText('Vào bàn học'));
    expect(onEnter).toHaveBeenCalledTimes(1);
    fireEvent.click(screen.getByText('Thẻ 9:16'));
    expect(onShare).toHaveBeenCalledTimes(1);
  });

  it('MasteryReadinessCard shows adaptive mastery, Minh/Linh/Khôi guidance, and error retry', async () => {
    const fetchSpy = vi
      .spyOn(apiModule.iosApi, 'fetchAdaptiveProfile')
      .mockRejectedValueOnce(new Error('network'))
      .mockResolvedValueOnce({
        overallMasteryPercent: 72,
        masteryBandVi: 'Vững kiến thức',
        challengeTier: 3,
        challengeLabelVi: 'Nâng cao',
        topics: [
          {
            topicCode: 'ham_so',
            topicTitleVi: 'Khảo sát hàm số',
            masteryPercent: 60,
            masteryBandVi: 'Đang lên tay',
            retrievabilityPercent: 74,
            isDue: true,
          },
        ],
        bossRecommendation: {
          topicCode: 'ham_so',
          topicTitleVi: 'Khảo sát hàm số',
          reasonVi: 'Bạn hay nhầm dấu đạo hàm cấp một.',
        },
        linhHintMode: 'guided_nudge',
        khoiPaceTipVi: 'Học 25 phút rồi nghỉ mắt 5 phút nhé.',
        suggestedDrinkVi: 'Trà hoa cúc ấm',
      });

    const onPractice = vi.fn();
    const onLoaded = vi.fn();
    const { container } = render(
      <MasteryReadinessCard
        subjectCode="TOAN"
        onPracticeWeakTopic={onPractice}
        onProfileLoaded={onLoaded}
      />
    );

    await waitFor(() => expect(screen.getByText('Thử lại')).toBeTruthy());
    fireEvent.click(screen.getByText('Thử lại'));

    await waitFor(() => {
      expect(container.textContent).toContain('72%');
      expect(container.textContent).toContain('Vững kiến thức');
      expect(container.textContent).toContain('Nâng cao');
      expect(container.textContent).toContain('Khảo sát hàm số');
      expect(container.textContent).toContain('Gợi mở ngắn gọn');
      expect(container.textContent).toContain('Trà hoa cúc ấm');
    });
    expect(fetchSpy).toHaveBeenCalledTimes(2);
    expect(onLoaded).toHaveBeenCalledTimes(1);
    expect(container.textContent).not.toMatch(BANNED_JARGON_RE);
    assertAllButtonsT222Valid(container);

    fireEvent.click(screen.getByText('Ôn ý yếu'));
    expect(onPractice).toHaveBeenCalledWith('TOAN', 'ham_so');
  });

  it('NpcCompanionStrip keeps strictly 1 active speaker and switches via arbiter API', async () => {
    const turnSpy = vi
      .spyOn(apiModule.iosApi, 'requestNpcArbiterTurn')
      .mockResolvedValueOnce({
        activeNpcId: 'khoi',
        displayNameVi: 'Khôi',
        roleLabelVi: 'Giữ nhịp học',
        state: 'ACTIVE_TURN',
        messageVi: 'Uống ngụm nước ấm rồi bắt đầu ca 20 phút nhé.',
        ctaLabelVi: 'Vào bàn học',
        ctaAction: 'open_cafe',
      })
      .mockResolvedValueOnce({
        activeNpcId: 'minh',
        displayNameVi: 'Minh',
        roleLabelVi: 'Soi ý còn yếu',
        state: 'ACTIVE_TURN',
        messageVi: 'Phần hàm số đang cần gỡ 1 ý nhỏ thôi.',
        ctaLabelVi: 'Ôn ý yếu',
        ctaAction: 'open_weak_topic',
      });

    const onAction = vi.fn();
    const { container } = render(
      <NpcCompanionStrip subjectCode="TOAN" onAction={onAction} />
    );

    await waitFor(() => {
      expect(screen.getByTestId('npc-active-speaker').getAttribute('data-active-npc')).toBe('khoi');
    });
    expect(container.querySelectorAll('[data-testid="npc-active-speaker"]').length).toBe(1);

    fireEvent.click(screen.getByRole('tab', { name: 'Minh' }));
    await waitFor(() => {
      expect(screen.getByTestId('npc-active-speaker').getAttribute('data-active-npc')).toBe('minh');
      expect(container.textContent).toContain('Phần hàm số đang cần gỡ 1 ý nhỏ thôi.');
    });
    expect(container.querySelectorAll('[data-testid="npc-active-speaker"]').length).toBe(1);
    expect(turnSpy).toHaveBeenCalledTimes(2);
    expect(container.textContent).not.toMatch(BANNED_JARGON_RE);
    assertAllButtonsT222Valid(container);

    fireEvent.click(screen.getByText('Ôn ý yếu'));
    expect(onAction).toHaveBeenCalledWith('open_weak_topic', 'minh');
  });

  it('ShareMilestoneCardModal renders mastery band and drink badge with >=44px controls', () => {
    render(
      <ShareMilestoneCardModal
        open
        alias="Minh Anh"
        streakDays={14}
        subjectCode="TOAN"
        headlineVi="Đã thắng cái giường!"
        sublineVi="Giữ vững nhịp mỗi sáng"
        masteryBandVi="Vững kiến thức"
        suggestedDrinkVi="Trà sen ấm"
        onClose={() => undefined}
      />
    );
    expect(document.body.textContent).toContain('Vững kiến thức');
    expect(document.body.textContent).toContain('Trà sen ấm');
    assertAllButtonsT222Valid(document.body);
  });

  it('fixes QA-007 (MiniPet collapsed dock + safe padding) and QA-009 (>=44px secondary buttons)', async () => {
    const { container: petCollapsed } = render(
      <FloatingMiniPetOverlay
        primaryGroup={null}
        groupCount={0}
        collapsed
        onToggleCollapsed={() => undefined}
        onOpenGroupsModal={() => undefined}
      />
    );
    const dock = petCollapsed.querySelector('.mc-pet-collapsed-dock') as HTMLElement;
    expect(dock).toBeTruthy();
    expect(dock.style.bottom).toBe('84px');
    expect(dock.style.right).toBe('8px');
    assertAllButtonsT222Valid(petCollapsed);

    const { container: petExpanded } = render(
      <FloatingMiniPetOverlay
        primaryGroup={null}
        groupCount={0}
        collapsed={false}
        onToggleCollapsed={() => undefined}
        onOpenGroupsModal={() => undefined}
      />
    );
    const collapseBtn = screen.getByRole('button', { name: 'Thu gọn Mầm Sáng' });
    expect(collapseBtn.style.minHeight).toBe('44px');
    assertAllButtonsT222Valid(petExpanded);

    const { container: authContainer } = render(
      <AuthScreen onAuthenticated={() => undefined} onEnterLocalAlarmOnly={() => undefined} />
    );
    expect((screen.getByText('Hiện mật khẩu') as HTMLElement).style.minHeight).toBe('44px');
    expect((screen.getByText('Quên mật khẩu?') as HTMLElement).style.minHeight).toBe('44px');

    const { container: wellbeingContainer } = render(
      <WellbeingAndReviewPanel isGuestLocalMode />
    );
    expect((screen.getByText('Chi tiết nhịp ngủ') as HTMLElement).style.minHeight).toBe('44px');
    expect(authContainer.textContent).not.toMatch(BANNED_JARGON_RE);
    expect(wellbeingContainer.textContent).not.toMatch(BANNED_JARGON_RE);

    const fsMod = (await import(/* @vite-ignore */ 'node:' + 'fs')) as {
      readFileSync: (p: string, enc: string) => string;
    };
    const pathMod = (await import(/* @vite-ignore */ 'node:' + 'path')) as {
      resolve: (...parts: string[]) => string;
    };
    const g = globalThis as unknown as { process: { cwd: () => string } };
    const appCssRaw = fsMod.readFileSync(
      pathMod.resolve(g.process.cwd(), 'src/styles.css'),
      'utf-8'
    );
    expect(appCssRaw).toContain('.main-content');
    expect(appCssRaw).toContain('@media (max-width: 768px)');
    expect(appCssRaw).toContain('@media (prefers-reduced-motion: reduce)');
    expect(appCssRaw).toContain('.mc-toast-stack');
    expect(appCssRaw).toContain('.mc-drawer-panel');
  });
});
