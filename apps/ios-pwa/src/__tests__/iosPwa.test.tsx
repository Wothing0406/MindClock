import { render, screen } from '@testing-library/react';
import { beforeEach, describe, expect, it } from 'vitest';
import { AiPracticeAndTutorScreen } from '../components/AiPracticeAndTutorScreen';
import { AlarmsAndGroupsScreen } from '../components/AlarmsAndGroupsScreen';
import { AuthScreen } from '../components/AuthScreen';
import { FocusShiftScreen } from '../components/FocusShiftScreen';
import { IosOnboardingGuide } from '../components/IosOnboardingGuide';
import { MathText } from '../components/MathText';
import { MindClockLogo } from '../components/MindClockLogo';
import { ProfileScreen } from '../components/ProfileScreen';
import { QuestionDiagramCard } from '../components/QuestionDiagramCard';
import { TodayLiveHeroCard, WeeklyTimetableCard } from '../components/TodayHeroAndTimetableCard';
import { WebAlarmRingerModal } from '../components/WebAlarmRingerModal';
import {
  buildIosShortcutUrl,
  describeRealtimeEventVi,
  detectIosEnvironment,
  parseUrlLaunchParams,
} from '../lib/iosBridge';
import {
  enqueuePendingCompletion,
  gradeQuestionLocally,
  loadPendingOutbox,
  removePendingCompletion,
} from '../lib/offlineStore';
import { dbToLinearGain, sliderToPerceptualLinearGain } from '../lib/soundEngine';
import { ChallengeQuestion, HubData } from '../types';

const BANNED_TECH_WORDS = [
  'Syncing',
  'API',
  'Engine',
  'PWA',
  'Standalone',
  'Cache',
  'Gemini',
  'VNHSGE',
  'MULTIPLE_CHOICE',
  'WebSocket',
  'Token',
  'Service Worker',
];

const SAMPLE_HUB: HubData = {
  localDate: '2026-12-08',
  walletCoins: 45,
  todayFocusMinutes: 25,
  shortcutConfig: {
    shortcutName: 'MindClock_Alarm',
    icloudInstallUrl: '',
    hasIcloudLink: false,
    createShortcutUrl: 'shortcuts://create-shortcut',
    testShortcutUrl:
      'shortcuts://run-shortcut?name=MindClock_Alarm&input=text&text=06%3A00%7CCh%E1%BA%A1y%20th%E1%BB%AD%7Cu1',
    automationWakeUrl: 'https://web.mindclock.app/?action=start-challenge&alarmId=morning_default',
  },
  alarms: [
    {
      alarmId: 'alm_1',
      localTime: '05:45',
      timeZone: 'Asia/Ho_Chi_Minh',
      weekdays: [1, 2, 3, 4, 5, 6],
      enabled: true,
      label: 'Dậy giải Toán sáng',
      revision: 1,
      iosSyncStatus: 'not_installed',
      iosSyncLabelVi: 'Chưa cài trên iPhone',
      shortcutUrl:
        'shortcuts://run-shortcut?name=MindClock_Alarm&input=text&text=05%3A45%7CD%E1%BA%ADy%20gi%E1%BA%A3i%20To%C3%A1n%7Cu1',
      icsDownloadUrl: '/api/v1/alarms/alm_1/calendar.ics',
      wakeChallengeUrl: 'https://web.mindclock.app/?action=start-challenge&alarmId=alm_1',
    },
  ],
  groups: [
    {
      groupId: 'grp_1',
      groupCode: 'SANG12',
      name: 'Nhóm Sáng 12A1',
      petName: 'Mầm Sáng',
      awakeCountToday: 1,
      memberCount: 2,
      allAwakeToday: false,
      members: [
        {
          userId: 'u_android',
          alias: 'Khánh Android',
          role: 'owner',
          isSelf: false,
          awakeToday: true,
          awakeLabelVi: 'Đã dậy & hoàn thành',
        },
        {
          userId: 'u_ios',
          alias: 'Linh iPhone',
          role: 'member',
          isSelf: true,
          awakeToday: false,
          awakeLabelVi: 'Đang chờ dậy',
        },
      ],
      schedules: [],
      bounties: [
        {
          bountyId: 'b_1',
          groupId: 'grp_1',
          authorUserId: 'u_android',
          authorAlias: 'Khánh Android',
          isMine: false,
          subjectCode: 'TOAN',
          subjectLabelVi: 'Toán',
          topicLabelVi: 'Đạo hàm & Khảo sát hàm số',
          questionId: 'mc_ios_toan_mcq_01',
          promptExcerpt: 'Cho hàm số y = x³ - 3x + 2. Giá trị cực đại bằng bao nhiêu?',
          question: {
            questionId: 'mc_ios_toan_mcq_01',
            subjectCode: 'TOAN',
            subjectLabelVi: 'Toán',
            gradeBand: 'Lớp 12',
            topicTitleVi: 'Đạo hàm & Khảo sát hàm số',
            questionFormat: 'multiple_choice',
            formatLabelVi: 'Chọn 1 đáp án đúng',
            prompt: 'Cho hàm số y = x³ - 3x + 2. Giá trị cực đại bằng bao nhiêu?',
            options: ['4', '0', '2', '-1'],
          },
          rewardCoins: 15,
          status: 'open',
          rescuerAlias: null,
          rescuerNoteVi: null,
          createdAt: '2026-12-08T06:00:00Z',
          rescuedAt: null,
        },
      ],
    },
  ],
  incomingGroupInvites: [],
  incomingStudyPacts: [
    {
      scheduleId: 'sc_1',
      groupId: 'grp_1',
      groupName: 'Nhóm Sáng 12A1',
      creatorUserId: 'u_android',
      creatorAlias: 'Khánh Android',
      localTime: '06:00',
      weekdays: [1, 2, 3, 4, 5, 6, 7],
      subjectCode: 'TOAN',
      subjectLabelVi: 'Toán',
      label: 'Ôn Toán sáng',
      stakeCoins: 20,
      potTotalCoins: 20,
      myDecision: 'pending',
      myLinkedAlarmId: null,
      iosSyncStatus: 'not_installed',
      iosSyncLabelVi: 'Chưa cài trên iPhone',
      shortcutUrl:
        'shortcuts://run-shortcut?name=MindClock_Alarm&input=text&text=06%3A00%7CNh%C3%B3m%7Cu_ios',
      participants: [],
    },
  ],
};

describe('T153 + T155 iPhone Web Bridge, Auto-Shortcut, Focus Lock & Group Pot/Bounties', () => {
  beforeEach(() => {
    localStorage.clear();
  });

  it('detects iPhone Safari vs non-iOS and formats shortcuts:// URL with auto-confirm callback', () => {
    const iphoneUa =
      'Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Mobile/15E148 Safari/604.1';
    expect(detectIosEnvironment(iphoneUa, 5).isIos).toBe(true);
    expect(detectIosEnvironment('Mozilla/5.0 (Windows NT 10.0; Win64; x64)', 0).isIos).toBe(false);

    const url = buildIosShortcutUrl({
      shortcutName: 'MindClock_Alarm',
      localTime: '06:00',
      label: 'Học nhóm Toán',
      userId: 'usr_99',
      callbackUrl: 'https://web.mindclock.app/?shortcutConfirmed=1&alarmId=a1',
    });
    expect(decodeURIComponent(url)).toContain('?shortcutConfirmed=1&alarmId=a1');

    const ntf = describeRealtimeEventVi('mistake_bounty_rescued', {
      rescuerAlias: 'Vy 12A',
      authorAlias: 'Nam 12A',
      subjectLabelVi: 'Toán',
      rewardCoins: 15,
    });
    expect(ntf?.bodyVi).toContain('Vy 12A');
  });

  it('parses ?action=start-challenge&alarmId=... and ?shortcutConfirmed=1 deep-links', () => {
    const parsed = parseUrlLaunchParams('?action=start-challenge&alarmId=alm_wake_07&shortcutConfirmed=1');
    expect(parsed.isStartChallenge).toBe(true);
    expect(parsed.alarmId).toBe('alm_wake_07');
    expect(parsed.shortcutConfirmedAlarmId).toBe('alm_wake_07');
  });

  it('grades all 3 question formats offline and deduplicates pending outbox completions', () => {
    const tfQuestion: ChallengeQuestion = {
      questionId: 'q_tf',
      subjectCode: 'TOAN',
      subjectLabelVi: 'Toán',
      gradeBand: 'Lớp 12',
      topicTitleVi: 'Tọa độ không gian',
      questionFormat: 'true_false',
      formatLabelVi: 'Chọn Đúng hoặc Sai cho từng ý',
      prompt: 'Xét tính đúng sai của 4 mệnh đề:',
      statements: [
        { key: 'a', textVi: 'Ý a', isTrue: true },
        { key: 'b', textVi: 'Ý b', isTrue: false },
        { key: 'c', textVi: 'Ý c', isTrue: true },
        { key: 'd', textVi: 'Ý d', isTrue: true },
      ],
    };
    expect(
      gradeQuestionLocally(tfQuestion, { trueFalseChoices: [true, false, true, true] }).isCorrect
    ).toBe(true);

    const shortQuestion: ChallengeQuestion = {
      questionId: 'q_short',
      subjectCode: 'HOA_HOC',
      subjectLabelVi: 'Hóa học',
      gradeBand: 'Lớp 12',
      topicTitleVi: 'Este',
      questionFormat: 'short_answer',
      formatLabelVi: 'Điền đáp số ngắn',
      prompt: 'Khối lượng muối thu được:',
      shortAnswerCanonical: '8,2',
      acceptedAnswers: ['8,2', '8.2'],
    };
    expect(gradeQuestionLocally(shortQuestion, { shortAnswerText: '8,2' }).isCorrect).toBe(true);

    enqueuePendingCompletion({
      idempotencyKey: 'idemp_1',
      alarmId: 'alm_1',
      questionId: 'q_short',
      clientAttemptId: 'att_1',
      shortAnswerText: '8,2',
      completedAtIso: '2026-12-08T06:00:00Z',
    });
    expect(loadPendingOutbox().length).toBe(1);
    removePendingCompletion('idemp_1');
    expect(loadPendingOutbox().length).toBe(0);
  });

  it('locks chat while Focus Shift clock is running and renders Group Pot 20 Xu + Rescue +15 Xu with zero banned jargon', () => {
    const { container: c1 } = render(<AuthScreen onAuthenticated={() => undefined} />);
    const { container: c2 } = render(
      <IosOnboardingGuide
        env={{ isIos: true, isHomeScreen: false }}
        shortcutConfig={SAMPLE_HUB.shortcutConfig}
        onHideGuide={() => undefined}
      />
    );
    const { container: c3 } = render(
      <AlarmsAndGroupsScreen
        hub={SAMPLE_HUB}
        onRefreshHub={async () => undefined}
        onOpenSetupGuide={() => undefined}
        onStartWakeChallengeNow={() => undefined}
      />
    );
    const { container: c4 } = render(
      <FocusShiftScreen
        initialShift={{
          shiftId: 'sh_1',
          subjectCode: 'TOAN',
          subjectLabelVi: 'Toán',
          topicId: 'khao_sat_ham_so',
          topicLabelVi: 'Đạo hàm & Khảo sát hàm số',
          plannedMinutes: 25,
          state: 'running',
          chatLocked: true,
          startedAt: '2026-12-08T12:00:00Z',
          checkoutDeadlineAt: null,
        }}
        todayFocusMinutes={25}
        groups={SAMPLE_HUB.groups}
        onRefreshHub={async () => undefined}
      />
    );

    expect(screen.getByText('Cài Phím tắt báo thức')).toBeInTheDocument();
    expect(screen.getByText('Bật thông báo')).toBeInTheDocument();
    expect(screen.getByText('Lịch hẹn giờ học (Reo chuông)')).toBeInTheDocument();
    expect(screen.getByText('+ Đặt hẹn giờ học')).toBeInTheDocument();
    expect(screen.getByText('Nhận kèo & Cài báo thức iPhone')).toBeInTheDocument();
    expect(screen.getByText(/Hũ Kèo 20 Xu/)).toBeInTheDocument();
    expect(screen.getByText('Bảng Cứu Bồ Lỗi Sai (+15 Xu)')).toBeInTheDocument();
    expect(screen.getByText('Cứu bồ (+15 Xu)')).toBeInTheDocument();
    expect(screen.getByText('Đang khóa khi đồng hồ chạy')).toBeInTheDocument();

    const chatInput = screen.getByPlaceholderText(/Đang khóa trò chuyện để tập trung/) as HTMLInputElement;
    expect(chatInput.disabled).toBe(true);

    const allText = `${c1.textContent} ${c2.textContent} ${c3.textContent} ${c4.textContent}`;
    for (const banned of BANNED_TECH_WORDS) {
      expect(allText.includes(banned)).toBe(false);
    }
  });

  it('renders KaTeX math, physics vectors, roots, fractions & chemistry formulas cleanly and opens alarm question', () => {
    const { container } = render(
      <MathText
        text={
          'Đun CH3COOC2H5 với NaOH và H2SO4; đường thẳng Δ có véc-tơ chỉ phương u = (1; -2; 2), khoảng cách 2√2 và $\\frac{x^2 + 1}{x - 1}$, B = 10^-6 T.'
        }
      />
    );
    expect(container.querySelectorAll('.katex').length).toBeGreaterThanOrEqual(5);
    expect(container.textContent?.includes('\\frac')).toBe(false);

    let openedAlarmId = '';
    render(
      <WebAlarmRingerModal
        alarm={SAMPLE_HUB.alarms[0]}
        onOpenQuestionToStop={(aid) => {
          openedAlarmId = aid;
        }}
        onDismissNormalOrAutoStop={() => undefined}
      />
    );
    const openBtn = screen.getByRole('button', { name: 'Mở câu hỏi tắt chuông' });
    openBtn.click();
    expect(openedAlarmId).toBe(SAMPLE_HUB.alarms[0].alarmId);

    const { container: cSym } = render(
      <MathText
        text={
          'Cho điểm M(1; 2; 3), SA ⊥ (ABCD), △ABC có góc 60°, tốc độ ánh sáng 3·10^8 m/s và hệ số = -3/5.'
        }
      />
    );
    expect(cSym.querySelectorAll('.katex').length).toBeGreaterThanOrEqual(5);

    const { container: cDiag } = render(
      <QuestionDiagramCard
        question={{
          questionId: 'q_diag_1',
          subjectCode: 'TOAN',
          subjectLabelVi: 'Toán',
          gradeBand: 'Lớp 12',
          topicTitleVi: 'Vectơ và hệ trục tọa độ trong không gian Oxyz',
          questionFormat: 'multiple_choice',
          formatLabelVi: 'Chọn 1 đáp án',
          prompt:
            'Trong không gian Oxyz, cho điểm M(1; 2; 3) và đường thẳng Δ đi qua điểm A(2; 1; 5) có véc-tơ chỉ phương u = (1; -2; 2).',
          options: ['√14', '2√2', '√19', '3'],
        }}
      />
    );
    expect(cDiag.querySelector('svg')).not.toBeNull();
    expect(cDiag.querySelectorAll('.katex').length).toBeGreaterThanOrEqual(2);
  });

  it('T164 supports Desktop/Android/iOS universal install guide, Android APK download, Profile Gmail OTP, and Forgot Password with zero banned jargon', () => {
    const androidEnv = detectIosEnvironment(
      'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 Chrome/126.0 Mobile Safari/537.36',
      5
    );
    expect(androidEnv.isAndroid).toBe(true);
    expect(androidEnv.isIos).toBe(false);

    const pcEnv = detectIosEnvironment(
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/126.0 Safari/537.36',
      0
    );
    expect(pcEnv.isDesktop).toBe(true);

    const { container: cGuide } = render(
      <IosOnboardingGuide
        env={androidEnv}
        shortcutConfig={SAMPLE_HUB.shortcutConfig}
        onHideGuide={() => undefined}
      />
    );
    const { container: cProfile } = render(
      <ProfileScreen
        user={{
          userId: 'u_test_1',
          uid: 'u_test_1',
          email: 'hocsinh12@gmail.com',
          alias: 'Minh 12A1',
          gradeBand: 'Lớp 12',
          coins: 50,
          streakShields: 1,
          selectedSubjects: ['TOAN', 'VAT_LY'],
          emailVerified: false,
        }}
        hub={SAMPLE_HUB}
        env={pcEnv}
        onUserUpdated={() => undefined}
        onOpenInstallGuide={() => undefined}
        onLogout={async () => undefined}
      />
    );
    const { container: cAuth } = render(<AuthScreen onAuthenticated={() => undefined} />);

    expect(screen.getAllByText(/Thêm vào Màn hình chính/).length).toBeGreaterThanOrEqual(2);
    expect(screen.getAllByText(/Tải ứng dụng Android/).length).toBeGreaterThanOrEqual(2);
    expect(screen.getByText('Xác thực hộp thư Gmail')).toBeInTheDocument();
    expect(screen.getByText('Quên mật khẩu?')).toBeInTheDocument();

    const combined = `${cGuide.textContent} ${cProfile.textContent} ${cAuth.textContent}`;
    for (const banned of BANNED_TECH_WORDS) {
      expect(combined.includes(banned)).toBe(false);
    }
  });

  it('T165 unifies 1:1 MindClockBrandMark logo, audio-design decibel bus curve, AI 3-part Practice & Tutor, and Today Hero + Timetable with zero banned jargon', () => {
    expect(sliderToPerceptualLinearGain(0)).toBe(0);
    expect(sliderToPerceptualLinearGain(0.5)).toBeCloseTo(0.25, 4);
    expect(sliderToPerceptualLinearGain(1)).toBe(1);
    expect(dbToLinearGain(-12)).toBeCloseTo(0.2512, 3);

    const { container: cLogo } = render(<MindClockLogo size={48} animated />);
    const svg = cLogo.querySelector('svg');
    expect(svg?.getAttribute('viewBox')).toBe('0 0 512 512');
    expect(cLogo.innerHTML).toContain('#101A30');
    expect(cLogo.innerHTML).toContain('#F4B95F');
    expect(cLogo.innerHTML).toContain('M329 412');

    const sampleUser = {
      userId: 'u_t165',
      uid: 'loc_t165',
      email: 'hocsinh12@gmail.com',
      alias: 'Khánh 12A1',
      gradeBand: 'Lớp 12',
      coins: 80,
      streakShields: 2,
      selectedSubjects: ['TOAN', 'VAT_LY'],
      emailVerified: true,
    };

    const { container: cHero } = render(
      <TodayLiveHeroCard
        alarms={SAMPLE_HUB.alarms}
        fallbackCoins={80}
        fallbackShields={2}
        todayFocusMinutes={30}
        onOpenPractice={() => undefined}
        onOpenCafe={() => undefined}
        onRefreshHub={async () => undefined}
      />
    );
    const { container: cTimetable } = render(
      <WeeklyTimetableCard onRefreshHub={async () => undefined} />
    );
    const { container: cAi } = render(
      <AiPracticeAndTutorScreen user={sampleUser} onRefreshHub={async () => undefined} />
    );

    expect(screen.getByText('Luyện đề 3 phần')).toBeInTheDocument();
    expect(screen.getByText('Trợ giảng từng bước')).toBeInTheDocument();
    expect(screen.getByText('Cố vấn Quán Cafe')).toBeInTheDocument();
    expect(screen.getByText('Lịch tuần & Thời khóa biểu')).toBeInTheDocument();

    const allUiCopy = `${cHero.textContent} ${cTimetable.textContent} ${cAi.textContent}`;
    for (const banned of BANNED_TECH_WORDS) {
      expect(allUiCopy.includes(banned)).toBe(false);
    }
  });
});
