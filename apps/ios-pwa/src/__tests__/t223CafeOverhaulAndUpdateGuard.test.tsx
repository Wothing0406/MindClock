import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { BossBattleArena } from '../components/BossBattleArena';
import { CafeGameScreen } from '../components/CafeGameScreen';
import { LeaderboardAndTitlesPanel } from '../components/LeaderboardAndTitlesPanel';
import { TopicSelectorBar } from '../components/TopicSelectorBar';
import { t223CafeApi } from '../lib/apiClient';
import { checkWebAppUpdate } from '../lib/updateChecker';
import { StudentUser } from '../types';

const BANNED_JARGON = /\b(API|LLM|JSON|RAG|Elo|FSRS|LaTeX|Prompt|Token|Debug|Mock|Fallback|Schema|Fine-tune)\b/i;

const SAMPLE_USER: StudentUser = {
  userId: 'u_t223_test',
  uid: 'u_t223_test',
  email: 'hocsinh@mindclock.local',
  alias: 'Minh Thư 12A',
  gradeBand: 'Lớp 12',
  selectedSubjects: ['TOAN', 'VAT_LY', 'HOA_HOC'],
  coins: 55,
  streakShields: 1,
};

describe('T223 Game Cafe Overhaul, Boss AI FSM, Leaderboards & Update Loop Guard', () => {
  beforeEach(() => {
    vi.restoreAllMocks();
    sessionStorage.clear();
    localStorage.clear();
  });

  afterEach(() => {
    vi.unstubAllGlobals();
  });

  it('TopicSelectorBar renders Grades 10-12, 12 subjects with separated CONG_NGHE_CN/CONG_NGHE_NN, and topic selector', async () => {
    vi.spyOn(t223CafeApi, 'fetchCurriculumTopics').mockResolvedValue({
      grade: 12,
      subjectCode: 'CONG_NGHE_CN',
      subjectLabelVi: 'Công nghệ Công nghiệp',
      topics: [
        { topicId: 'ky_thuat_dien_ba_pha', titleVi: 'Mạch điện ba pha', masteryPercent: 25, isRecommendedWeak: true, questionCount: 4 },
      ],
    });

    const onChangeTopic = vi.fn();
    render(
      <TopicSelectorBar
        grade="12"
        subjectCode="CONG_NGHE_CN"
        topicId=""
        onChangeGrade={vi.fn()}
        onChangeSubject={vi.fn()}
        onChangeTopic={onChangeTopic}
      />
    );

    const subjSelect = screen.getByLabelText('Chọn môn học') as HTMLSelectElement;
    const optionValues = Array.from(subjSelect.options).map((o) => o.value);
    expect(optionValues).toContain('CONG_NGHE_CN');
    expect(optionValues).toContain('CONG_NGHE_NN');
    expect(optionValues.length).toBeGreaterThanOrEqual(12);

    await waitFor(() => {
      expect(screen.getByText(/Mạch điện ba pha/)).toBeInTheDocument();
    });

    fireEvent.change(screen.getByLabelText('Chọn chuyên đề'), {
      target: { value: 'ky_thuat_dien_ba_pha' },
    });
    expect(onChangeTopic).toHaveBeenCalledWith('ky_thuat_dien_ba_pha', 'Mạch điện ba pha');
  });

  it('BossBattleArena starts Boss battle, shows phase & telegraph, uses item, and answers turn', async () => {
    vi.spyOn(t223CafeApi, 'startCafeBossBattle').mockResolvedValue({
      battleId: 'b_01',
      turnIndex: 0,
      boss: {
        bossId: 'boss_toan',
        nameVi: 'Hộ Vệ Đạo Hàm',
        subjectCode: 'TOAN',
        hp: 1000,
        maxHp: 1000,
        phase: 'PROBE',
        phaseLabelVi: 'Thăm dò',
        intentVi: 'Boss đang kiểm tra kiến thức cơ bản về đạo hàm.',
        intentTargetTopicVi: 'Đạo hàm',
        isStaggered: false,
      },
      player: {
        hp: 300,
        maxHp: 300,
        combo: 0,
        shieldActive: false,
        boostActive: false,
        items: [
          { itemId: 'tra_dao', nameVi: 'Trà đào', effectVi: 'Hồi 60 HP', count: 2 },
        ],
      },
      question: {
        questionId: 'q_boss_1',
        questionFormat: 'multiple_choice',
        stem: 'Đạo hàm của $x^2$ là?',
        options: ['$x$', '$2x$', '$x^2$', '$2$'],
        topicTitleVi: 'Đạo hàm',
        difficultyLabelVi: 'Cơ bản',
      },
    });

    vi.spyOn(t223CafeApi, 'useCafeBossItem').mockResolvedValue({
      ok: true,
      messageVi: 'Đã uống Trà đào · hồi năng lượng.',
      boss: {
        bossId: 'boss_toan',
        nameVi: 'Hộ Vệ Đạo Hàm',
        subjectCode: 'TOAN',
        hp: 1000,
        maxHp: 1000,
        phase: 'PROBE',
        phaseLabelVi: 'Thăm dò',
        intentVi: 'Boss đang kiểm tra kiến thức cơ bản về đạo hàm.',
        intentTargetTopicVi: 'Đạo hàm',
        isStaggered: false,
      },
      player: {
        hp: 300,
        maxHp: 300,
        combo: 0,
        shieldActive: false,
        boostActive: false,
        items: [
          { itemId: 'tra_dao', nameVi: 'Trà đào', effectVi: 'Hồi 60 HP', count: 1 },
        ],
      },
    });

    vi.spyOn(t223CafeApi, 'answerCafeBoss').mockResolvedValue({
      isCorrect: true,
      damageToBoss: 180,
      damageToPlayer: 0,
      explanationVi: 'Áp dụng quy tắc (x^n)\' = n·x^{n-1} ta được 2x.',
      status: 'active',
      nextBoss: {
        bossId: 'boss_toan',
        nameVi: 'Hộ Vệ Đạo Hàm',
        subjectCode: 'TOAN',
        hp: 820,
        maxHp: 1000,
        phase: 'PRESSURE',
        phaseLabelVi: 'Gây áp lực',
        intentVi: 'Boss chuẩn bị tăng tốc câu hỏi vận dụng.',
        intentTargetTopicVi: 'Đạo hàm',
        isStaggered: false,
      },
      nextPlayer: {
        hp: 300,
        maxHp: 300,
        combo: 1,
        shieldActive: false,
        boostActive: false,
        items: [
          { itemId: 'tra_dao', nameVi: 'Trà đào', effectVi: 'Hồi 60 HP', count: 1 },
        ],
      },
      nextQuestion: {
        questionId: 'q_boss_2',
        questionFormat: 'multiple_choice',
        stem: 'Đạo hàm của $3x^2$ là?',
        options: ['$3x$', '$6x$', '$9x$', '$6$'],
        topicTitleVi: 'Đạo hàm',
        difficultyLabelVi: 'Hiểu bài',
      },
    });

    const { container } = render(
      <BossBattleArena grade="12" subjectCode="TOAN" topicId="" />
    );

    fireEvent.click(screen.getByRole('button', { name: 'Vào trận Boss' }));

    await waitFor(() => {
      expect(screen.getByText('Hộ Vệ Đạo Hàm')).toBeInTheDocument();
      expect(screen.getByText('Thăm dò')).toBeInTheDocument();
      expect(screen.getByText(/Boss đang kiểm tra kiến thức cơ bản/)).toBeInTheDocument();
    });

    fireEvent.click(screen.getByRole('button', { name: /Trà đào/ }));
    await waitFor(() => {
      expect(screen.getByText(/Đã uống Trà đào/)).toBeInTheDocument();
    });

    const optBtns = Array.from(container.querySelectorAll('.mc-boss-opt-btn'));
    const pick2x = optBtns.find((b) => (b.textContent || '').replace(/\s+/g, '').includes('2x')) || optBtns[1];
    fireEvent.click(pick2x);
    await waitFor(() => {
      expect(screen.getByText(/Chính xác! Gây -180 HP/)).toBeInTheDocument();
      expect(screen.getByText('Gây áp lực')).toBeInTheDocument();
    });

    expect(container.textContent || '').not.toMatch(BANNED_JARGON);
  });

  it('LeaderboardAndTitlesPanel switches 5 tabs and equips a Weekly/Monthly title', async () => {
    const fetchSpy = vi.spyOn(t223CafeApi, 'fetchLeaderboardsHub').mockResolvedValue({
      period: 'weekly',
      entries: [
        { rank: 1, userId: 'u_t223_test', alias: 'Minh Thư 12A', score: 420, badgeLabelVi: '420 điểm', isSelf: true, equippedTitleVi: 'Sao Bình Minh' },
      ],
      weeklyTitles: [
        { titleId: 'sao_binh_minh', nameVi: 'Sao Bình Minh', period: 'weekly', conditionVi: 'Hoàn thành 3 phiên học', unlocked: true, equipped: false },
      ],
      monthlyTitles: [
        { titleId: 'chinh_phuc_459', nameVi: 'Chinh Phục 4:59', period: 'monthly', conditionVi: 'Hạ 3 Boss trong tháng', unlocked: false, equipped: false },
      ],
      equippedTitleId: null,
    });
    const equipSpy = vi.spyOn(t223CafeApi, 'equipTitle').mockResolvedValue({
      equippedTitleId: 'sao_binh_minh',
      equippedTitleVi: 'Sao Bình Minh',
      messageVi: 'Đã đeo danh hiệu "Sao Bình Minh"!',
    });

    const onEquipped = vi.fn();
    render(<LeaderboardAndTitlesPanel defaultSubjectCode="TOAN" onTitleEquipped={onEquipped} />);

    await waitFor(() => {
      expect(screen.getByText('Bảng vàng Quán Học')).toBeInTheDocument();
      expect(screen.getAllByText('Sao Bình Minh').length).toBeGreaterThanOrEqual(1);
    });

    for (const label of ['Tháng', 'Chuỗi', 'Hạ Boss', 'Theo môn', 'Tuần']) {
      fireEvent.click(screen.getByRole('tab', { name: label }));
    }
    await waitFor(() => {
      expect(fetchSpy).toHaveBeenCalledWith('subject', 'TOAN');
    });

    fireEvent.click(screen.getByRole('button', { name: 'Đeo danh hiệu' }));
    await waitFor(() => {
      expect(equipSpy).toHaveBeenCalledWith('sao_binh_minh');
      expect(onEquipped).toHaveBeenCalledWith('Sao Bình Minh');
    });
  });

  it('CafeGameScreen renders clean 4-tab layout with zero banned jargon and <= 4-word buttons', async () => {
    vi.spyOn(t223CafeApi, 'fetchCurriculumTopics').mockResolvedValue({
      grade: 12,
      subjectCode: 'TOAN',
      subjectLabelVi: 'Toán',
      topics: [],
    });
    vi.spyOn(t223CafeApi, 'fetchCafeStoryProgress').mockResolvedValue({
      chapters: [
        {
          chapterId: 'ch1',
          order: 1,
          titleVi: 'Ánh đèn đầu tiên lúc 4:59',
          summaryVi: 'Chiếc đồng hồ đứng ở 4:59 chờ bài học đầu tiên.',
          speakerId: 'khoi',
          quoteVi: 'Ngồi vào bàn thôi!',
          unlocked: true,
          progressPercent: 100,
          requirementVi: 'Mở sẵn',
        },
      ],
      quests: [
        {
          questId: 'q_daily_1',
          period: 'daily',
          titleVi: 'Học tập trung 1 phiên',
          progress: 1,
          target: 1,
          rewardCoins: 20,
          claimed: false,
        },
      ],
      equippedTitle: { titleId: 'sao_binh_minh', nameVi: 'Sao Bình Minh', period: 'weekly' },
      coins: 55,
      bossWins: 1,
    });

    const { container } = render(
      <CafeGameScreen
        user={SAMPLE_USER}
        coins={55}
        todayFocusMinutes={25}
        onRefreshHub={vi.fn().mockResolvedValue(undefined)}
      />
    );

    await waitFor(() => {
      expect(screen.getByText('Ánh đèn đầu tiên lúc 4:59')).toBeInTheDocument();
    });

    for (const label of ['Quán học', 'Săn Boss', 'Đấu 1v1', 'Bảng vàng']) {
      expect(screen.getByRole('tab', { name: label })).toBeInTheDocument();
    }

    const buttons = Array.from(container.querySelectorAll('button'));
    for (const btn of buttons) {
      const text = (btn.textContent || '').trim().replace(/\s+/g, ' ');
      if (!text) continue;
      const wordCount = text.split(' ').length;
      expect(wordCount, `Button too verbose: "${text}"`).toBeLessThanOrEqual(4);
      expect(text).not.toMatch(BANNED_JARGON);
    }
    expect(container.textContent || '').not.toMatch(BANNED_JARGON);
  });

  it('updateChecker breaks repeated update loop within 60s via sessionStorage', async () => {
    vi.stubGlobal(
      'fetch',
      vi.fn().mockResolvedValue({
        ok: true,
        json: async () => ({
          data: {
            webBuildId: '2027.01.99-future',
            minWebBuildId: '2027.01.99-future',
            forceWebUpdate: true,
          },
        }),
      })
    );

    sessionStorage.setItem(
      'mc_update_attempted_build_v1',
      JSON.stringify({ buildId: '2027.01.99-future', ts: Date.now() })
    );

    const status = await checkWebAppUpdate();
    expect(status.hasUpdate).toBe(false);
    expect(status.isRequired).toBe(false);
  });
});
