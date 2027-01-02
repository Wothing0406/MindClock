import { fireEvent, render, screen } from '@testing-library/react';
import { describe, expect, it, vi } from 'vitest';
import { CafeGameScreen } from '../components/CafeGameScreen';
import { StreakFlameBanner } from '../components/StreakFlameBanner';
import { TodayFocusRoadmapCard } from '../components/TodayFocusRoadmapCard';
import { StudentUser } from '../types';

const DEMO_USER: StudentUser = {
  userId: 'u_t177',
  uid: 'loc_t177',
  email: 'hocsinh@gmail.com',
  alias: 'Minh Anh',
  gradeBand: 'Lớp 12',
  coins: 90,
  streakShields: 1,
  selectedSubjects: ['TOAN', 'VAT_LY'],
  cafeHeroId: 'gia-huy',
};

describe('T177: Emotional Streak Recovery, 3-Step Today Roadmap & Ordered Cafe', () => {
  it('renders broken_recoverable streak state with 7-day strip and <= 4-word recovery buttons', () => {
    const onRecover = vi.fn();
    render(
      <StreakFlameBanner
        streakDays={0}
        bestStreakDays={7}
        lostStreakDays={7}
        streakState="broken_recoverable"
        canRecoverWithShield
        canRecoverWithQuest
        streakShields={1}
        shieldCostCoins={45}
        cafeCoins={90}
        onBuyShield={() => undefined}
        onRecoverStreak={onRecover}
      />
    );

    expect(screen.getByText(/Chuỗi 7 ngày vừa tắt/)).toBeInTheDocument();
    expect(screen.getByText('Than hồng 24h')).toBeInTheDocument();
    expect(screen.getByLabelText('Nhịp 7 ngày gần nhất')).toBeInTheDocument();

    fireEvent.click(screen.getByRole('button', { name: 'Dùng Khiên cứu' }));
    expect(onRecover).toHaveBeenCalledWith('shield');

    fireEvent.click(screen.getByRole('button', { name: 'Cày 3 câu cứu' }));
    expect(onRecover).toHaveBeenCalledWith('quest');
  });

  it('renders TodayFocusRoadmapCard with 3 clear steps and Light Day toggle', () => {
    const onLight = vi.fn();
    const onStep1 = vi.fn();
    render(
      <TodayFocusRoadmapCard
        hasPrimaryAlarm
        todaySparkDone={false}
        focusSubjectCode="TOAN"
        todayFocusMinutes={0}
        hasActiveFocusShift={false}
        mistakeCount={2}
        isLightDay={false}
        onToggleLightDay={onLight}
        onStep1Action={onStep1}
        onStep2FocusAction={() => undefined}
        onStep3PracticeAction={() => undefined}
      />
    );

    expect(screen.getByText('Việc hôm nay (3 bước)')).toBeInTheDocument();
    expect(screen.getByText(/Khởi động giữ lửa/)).toBeInTheDocument();
    expect(screen.getByText(/Tập trung môn Toán/)).toBeInTheDocument();
    expect(screen.getByText(/Gỡ 2 câu từng sai/)).toBeInTheDocument();

    fireEvent.click(screen.getByRole('button', { name: 'Hôm nay bận' }));
    expect(onLight).toHaveBeenCalledTimes(1);

    fireEvent.click(screen.getByRole('button', { name: 'Giải câu sáng' }));
    expect(onStep1).toHaveBeenCalledTimes(1);
  });

  it('renders de-bloated CafeGameScreen centered on unified study room', () => {
    render(
      <CafeGameScreen
        user={DEMO_USER}
        coins={90}
        todayFocusMinutes={0}
        onRefreshHub={async () => undefined}
      />
    );
    expect(screen.getByRole('tab', { name: 'Quán học' })).toBeInTheDocument();
    expect(screen.getByRole('tab', { name: 'Săn Boss' })).toBeInTheDocument();
    expect(screen.getByRole('tab', { name: 'Đấu 1v1' })).toBeInTheDocument();
    expect(screen.getByRole('tab', { name: 'Bảng vàng' })).toBeInTheDocument();
    expect(screen.queryByRole('button', { name: 'Bàn Đốt Giờ' })).not.toBeInTheDocument();
    expect(screen.queryByRole('button', { name: 'Phòng Bạn Bè' })).not.toBeInTheDocument();
    expect(screen.queryByLabelText('Trật tự 3 bước tại Quán học')).not.toBeInTheDocument();
  });
});
