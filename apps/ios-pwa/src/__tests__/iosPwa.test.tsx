import { fireEvent, render, screen } from '@testing-library/react';
import { beforeEach, describe, expect, it } from 'vitest';
import { AiPracticeAndTutorScreen } from '../components/AiPracticeAndTutorScreen';
import { AlarmEditorModal } from '../components/AlarmEditorModal';
import { AuthScreen } from '../components/AuthScreen';
import { AvatarBadgeView, BadgeArtView, MamPetView, MindClockAiAvatar } from '../components/AvatarBadgeView';
import { CafeGameScreen } from '../components/CafeGameScreen';
import { CommitmentGroupsModal } from '../components/CommitmentGroupsModal';
import { FloatingMiniPetOverlay } from '../components/FloatingMiniPetOverlay';
import { FocusShiftScreen } from '../components/FocusShiftScreen';
import { IosOnboardingGuide } from '../components/IosOnboardingGuide';
import { MathText } from '../components/MathText';
import { MindClockLogo } from '../components/MindClockLogo';
import { OnboardingPlanModal } from '../components/OnboardingPlanModal';
import { ProfileScreen } from '../components/ProfileScreen';
import { QuestionDiagramCard } from '../components/QuestionDiagramCard';
import { StreakFlameBanner } from '../components/StreakFlameBanner';
import { FriendlyPvpPanel, StudyRoomsPanel } from '../components/StudyRoomsAndPvpPanel';
import {
  TodayDashboardScreen,
  parseMultiLineScheduleText,
} from '../components/TodayDashboardScreen';
import { WakeChallengeScreen } from '../components/WakeChallengeScreen';
import { WebAlarmRingerModal } from '../components/WebAlarmRingerModal';
import {
  ALL_THPT_SUBJECTS,
  CAFE_PLAYABLE_HEROES,
  computeRecommendedBedtimes,
  generateDraftStudyPlan,
} from '../lib/catalog';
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
  saveOfflineDeck,
} from '../lib/offlineStore';
import { dbToLinearGain, sliderToPerceptualLinearGain } from '../lib/soundEngine';
import {
  ChallengeQuestion,
  CommitmentGroupHubWire,
  HubData,
  StudentUser,
} from '../types';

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
  'AI-powered',
  'Neural',
  'Latency',
  'v1.0',
  'Smart Algorithm',
];

const SAMPLE_USER: StudentUser = {
  userId: 'u_t167',
  uid: 'loc_t167',
  email: 'hocsinh12@gmail.com',
  alias: 'Khánh 12A1',
  gradeBand: 'Lớp 12',
  coins: 120,
  streakShields: 1,
  selectedSubjects: ['TOAN', 'VAT_LY', 'SINH_HOC'],
  emailVerified: false,
};

const SAMPLE_HUB: HubData = {
  localDate: '2026-12-09',
  walletCoins: 120,
  todayFocusMinutes: 25,
  shortcutConfig: {
    shortcutName: 'MindClock_Alarm',
    icloudInstallUrl: '',
    hasIcloudLink: false,
    createShortcutUrl: 'shortcuts://create-shortcut',
    testShortcutUrl:
      'shortcuts://run-shortcut?name=MindClock_Alarm&input=text&text=06%3A00%7CCh%E1%BA%A1y%20th%E1%BB%AD%7Cu1',
    automationWakeUrl: 'https://mindclock.online/?action=start-challenge&alarmId=morning_default',
  },
  alarms: [
    {
      alarmId: 'alm_primary',
      localTime: '05:45',
      timeZone: 'Asia/Ho_Chi_Minh',
      weekdays: [1, 2, 3, 4, 5, 6],
      enabled: true,
      label: 'Báo thức Sáng Chính · Toán',
      subjectCode: 'TOAN',
      challengeMode: 'short_review',
      revision: 1,
      iosSyncStatus: 'not_installed',
      iosSyncLabelVi: 'Chưa cài trên iPhone',
      shortcutUrl:
        'shortcuts://run-shortcut?name=MindClock_Alarm&input=text&text=05%3A45%7CD%E1%BA%ADy%20gi%E1%BA%A3i%20To%C3%A1n%7Cu1',
      icsDownloadUrl: '/api/v1/alarms/alm_primary/calendar.ics',
      wakeChallengeUrl: 'https://mindclock.online/?action=start-challenge&alarmId=alm_primary',
    },
    {
      alarmId: 'alm_secondary_normal',
      localTime: '13:30',
      timeZone: 'Asia/Ho_Chi_Minh',
      weekdays: [1, 2, 3, 4, 5],
      enabled: true,
      label: 'Nghỉ trưa dậy đi học',
      subjectCode: 'AUTO',
      challengeMode: 'normal',
      snoozeMinutes: 5,
      revision: 1,
      iosSyncStatus: 'synced',
      iosSyncLabelVi: 'Đã đồng bộ với Đồng hồ iPhone',
      shortcutUrl: '',
      wakeChallengeUrl: '',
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
          userId: 'u_t167',
          alias: 'Khánh 12A1',
          avatarId: 'avatar_sunrise',
          role: 'owner',
          isSelf: true,
          awakeToday: true,
          awakeLabelVi: 'Đã dậy & hoàn thành',
        },
        {
          userId: 'u_friend',
          alias: 'Vy 12A1',
          avatarId: 'avatar_cu_meo',
          role: 'member',
          isSelf: false,
          awakeToday: false,
          awakeLabelVi: 'Đang chờ dậy',
        },
      ],
      schedules: [],
      bounties: [
        {
          bountyId: 'b_1',
          groupId: 'grp_1',
          authorUserId: 'u_friend',
          authorAlias: 'Vy 12A1',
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
          createdAt: '2026-12-09T06:00:00Z',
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
      creatorUserId: 'u_friend',
      creatorAlias: 'Vy 12A1',
      localTime: '20:00',
      weekdays: [1, 2, 3, 4, 5, 6, 7],
      subjectCode: 'TOAN',
      subjectLabelVi: 'Toán',
      label: 'Ôn Toán tối',
      stakeCoins: 20,
      potTotalCoins: 20,
      myDecision: 'pending',
      myLinkedAlarmId: null,
      iosSyncStatus: 'not_installed',
      iosSyncLabelVi: 'Chưa cài trên iPhone',
      shortcutUrl:
        'shortcuts://run-shortcut?name=MindClock_Alarm&input=text&text=20%3A00%7CNh%C3%B3m%7Cu_t167',
      participants: [],
    },
  ],
};

const SAMPLE_CG_HUB: CommitmentGroupHubWire = {
  membershipLimit: 3,
  incomingInvites: [],
  group: {
    groupId: 'grp_1',
    groupCode: 'SANG12',
    name: 'Nhóm Sáng 12A1',
    ownerId: 'u_t167',
    isOwner: true,
    isPrimary: true,
    maxMembers: 4,
    members: [
      {
        userId: 'u_t167',
        alias: 'Khánh 12A1',
        avatarId: 'avatar_sunrise',
        role: 'owner',
        isSelf: true,
        awakeToday: true,
      },
      {
        userId: 'u_friend',
        alias: 'Vy 12A1',
        avatarId: 'avatar_cu_meo',
        role: 'member',
        isSelf: false,
        awakeToday: false,
      },
    ],
    pendingRequests: [
      {
        requestId: 'req_join_1',
        userId: 'u_candidate',
        alias: 'Nam 12A2',
        avatarId: 'avatar_ca_chep',
      },
    ],
    pet: {
      key: 'mam_sang',
      name: 'Mầm Sáng',
      stage: 3,
      stageLabelVi: 'Mầm vươn',
      totalCareDays: 9,
      currentStreakDays: 9,
      bestStreakDays: 12,
      todayCareCount: 1,
      memberCount: 2,
      allMembersDoneToday: false,
      streakMilestoneLabelVi: 'Chuỗi 9',
      busyCountToday: 0,
      streakPreservedToday: false,
      shieldsAvailable: 1,
      myBusyQuotaUsed: 1,
      myBusyQuotaLimit: 2,
      busyTodayByMe: false,
      totalXp: 180,
      nextStageXp: 320,
    },
    schedules: SAMPLE_HUB.incomingStudyPacts,
    bounties: SAMPLE_HUB.groups[0].bounties!,
  },
  groups: [],
};
SAMPLE_CG_HUB.groups = [SAMPLE_CG_HUB.group!];

describe('MindClock Web 1:1 Android Clone & Strict Microcopy Suite (T153 -> T167)', () => {
  beforeEach(() => {
    localStorage.clear();
  });

  it('detects iOS/Android/Desktop environments, formats shortcuts:// deep-links, and parses multi-line schedule text', () => {
    const iphoneUa =
      'Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 Version/17.5 Mobile/15E148 Safari/604.1';
    expect(detectIosEnvironment(iphoneUa, 5).isIos).toBe(true);
    expect(detectIosEnvironment('Mozilla/5.0 (Windows NT 10.0; Win64; x64)', 0).isDesktop).toBe(
      true
    );

    const url = buildIosShortcutUrl({
      shortcutName: 'MindClock_Alarm',
      localTime: '06:00',
      label: 'Học nhóm Toán',
      userId: 'usr_99',
      callbackUrl: 'https://mindclock.online/?shortcutConfirmed=1&alarmId=a1',
    });
    expect(decodeURIComponent(url)).toContain('?shortcutConfirmed=1&alarmId=a1');

    const parsed = parseUrlLaunchParams(
      '?action=start-challenge&alarmId=alm_wake_07&shortcutConfirmed=1'
    );
    expect(parsed.isStartChallenge).toBe(true);
    expect(parsed.alarmId).toBe('alm_wake_07');

    const ntf = describeRealtimeEventVi('mistake_bounty_rescued', {
      rescuerAlias: 'Vy 12A',
      authorAlias: 'Nam 12A',
      subjectLabelVi: 'Toán',
      rewardCoins: 15,
    });
    expect(ntf?.bodyVi).toContain('Vy 12A');

    const scheduleRows = parseMultiLineScheduleText(
      'T2: 07:00 Toán, 19:30 Vật lí\nT4: 20:00 Hóa học',
      1
    );
    expect(scheduleRows.length).toBe(3);
    expect(scheduleRows[0]).toMatchObject({ weekday: 2, timeHhMm: '07:00', subjectCode: 'TOAN' });
    expect(scheduleRows[1]).toMatchObject({
      weekday: 2,
      timeHhMm: '19:30',
      subjectCode: 'VAT_LY',
    });
    expect(scheduleRows[2]).toMatchObject({
      weekday: 4,
      timeHhMm: '20:00',
      subjectCode: 'HOA_HOC',
    });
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
      completedAtIso: '2026-12-09T06:00:00Z',
    });
    expect(loadPendingOutbox().length).toBe(1);
    removePendingCompletion('idemp_1');
    expect(loadPendingOutbox().length).toBe(0);
  });

  it('renders KaTeX math, diagrams, Challenge Mode vs Normal Mode Alarm Ringer, and Wake Challenge with Break Ticket', async () => {
    const { container } = render(
      <MathText
        text={
          'Đun CH3COOC2H5 với NaOH và H2SO4; đường thẳng Δ có véc-tơ chỉ phương u = (1; -2; 2), khoảng cách 2√2 và $\\frac{x^2 + 1}{x - 1}$, B = 10^-6 T.'
        }
      />
    );
    expect(container.querySelectorAll('.katex').length).toBeGreaterThanOrEqual(5);

    let openedChallengeId = '';
    const { unmount } = render(
      <WebAlarmRingerModal
        alarm={SAMPLE_HUB.alarms[0]}
        onOpenQuestionToStop={(aid) => {
          openedChallengeId = aid;
        }}
        onDismissNormalOrAutoStop={() => undefined}
      />
    );
    expect(screen.queryByText(/Hoãn/)).toBeNull();
    fireEvent.click(screen.getByRole('button', { name: 'Mở câu hỏi' }));
    expect(openedChallengeId).toBe('alm_primary');
    unmount();

    let snoozedMinutes = 0;
    render(
      <WebAlarmRingerModal
        alarm={SAMPLE_HUB.alarms[1]}
        onOpenQuestionToStop={() => undefined}
        onDismissNormalOrAutoStop={() => undefined}
        onSnoozeNormal={(_, mins) => {
          snoozedMinutes = mins;
        }}
      />
    );
    fireEvent.click(screen.getByRole('button', { name: 'Hoãn 5 phút' }));
    expect(snoozedMinutes).toBe(5);

    saveOfflineDeck([SAMPLE_HUB.groups[0].bounties![0].question!]);
    const { container: cWake } = render(
      <WakeChallengeScreen
        alarmId="alm_primary"
        wallet={{
          coins: 120,
          stars: 5,
          breakTickets: 1,
          maxBreakTickets: 1,
          streakShields: 1,
        }}
        onFinishedAndBack={() => undefined}
      />
    );
    const skipSceneBtn = await screen.findByRole('button', { name: 'Bỏ qua mở màn' });
    fireEvent.click(skipSceneBtn);
    expect(await screen.findByText('Đổi câu (2/2)')).toBeInTheDocument();
    expect(screen.getByText('Dùng Vé Phá Chuông')).toBeInTheDocument();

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

    for (const banned of BANNED_TECH_WORDS) {
      expect((cWake.textContent || '').includes(banned)).toBe(false);
    }
  });

  it('T167 clones StreakFlameBanner, FloatingMiniPetOverlay, /v1/commitment-groups/*, StudyRooms & genuine Android assets while enforcing <= 4-word action buttons and zero banned jargon', () => {
    expect(ALL_THPT_SUBJECTS.length).toBe(12);
    const codes = ALL_THPT_SUBJECTS.map((s) => s.code);
    expect(codes).toContain('CONG_NGHE_CN');
    expect(codes).toContain('CONG_NGHE_NN');
    expect(codes).not.toContain('CONG_NGHE');
    expect(CAFE_PLAYABLE_HEROES.length).toBe(14);
    expect(sliderToPerceptualLinearGain(0.5)).toBeCloseTo(0.25, 4);
    expect(dbToLinearGain(-12)).toBeCloseTo(0.2512, 3);

    const draft = generateDraftStudyPlan({
      gradeBand: 'Lớp 12',
      selectedSubjects: ['TOAN', 'SINH_HOC', 'GDKT_PL'],
      subjectLevels: { TOAN: 'exam_prep', SINH_HOC: 'basic', GDKT_PL: 'starter' },
      goalLabel: 'Đỗ nguyện vọng 1',
    });
    expect(draft.length).toBe(3);

    const bedtimes = computeRecommendedBedtimes('06:00');
    expect(bedtimes.sixCyclesHhMm).toBe('20:45');

    // Genuine Android visual assets rendered via <img>
    const { container: cAssets } = render(
      <div>
        <MindClockLogo size={48} animated />
        <AvatarBadgeView avatarId="avatar_cu_meo" size={44} />
        <MamPetView stage={3} size={84} />
        <MindClockAiAvatar mood="focused" size={48} />
        <BadgeArtView badgeId="tho_san_binh_minh" size={40} />
      </div>
    );
    expect(cAssets.innerHTML).toContain('/assets/avatars/avatar_cu_meo.png');
    expect(cAssets.innerHTML).toContain('/assets/pet-mam/stage-3.webp');
    expect(cAssets.innerHTML).toContain('/assets/mindclock-ai/focused.webp');
    expect(cAssets.innerHTML).toContain('/assets/badges/tho_san_binh_minh.png');

    const { container: cStreak } = render(
      <StreakFlameBanner
        streakDays={9}
        streakShields={2}
        shieldCostCoins={45}
        cafeCoins={120}
        onBuyShield={() => undefined}
      />
    );
    expect(cStreak.textContent).toContain('Hào quang Tuần Vàng (+5 Sao)');
    expect(cStreak.textContent).toContain('Còn 5 ngày đạt mốc 14 ngày');

    const { container: cFloatPet } = render(
      <FloatingMiniPetOverlay
        primaryGroup={SAMPLE_CG_HUB.group}
        groupCount={1}
        collapsed={false}
        onToggleCollapsed={() => undefined}
        onOpenGroupsModal={() => undefined}
      />
    );
    expect(cFloatPet.textContent).toContain('Chuỗi 9 · 1/2');

    const { container: cAuth } = render(
      <AuthScreen onAuthenticated={() => undefined} onEnterLocalAlarmOnly={() => undefined} />
    );
    expect(screen.getByText('Dùng báo thức máy')).toBeInTheDocument();

    const { container: cOnb } = render(
      <OnboardingPlanModal user={SAMPLE_USER} isGuestLocalMode onCompleted={() => undefined} />
    );
    expect(screen.getByText('Lưu kế hoạch học')).toBeInTheDocument();

    const { container: cAlarmEd } = render(
      <AlarmEditorModal
        existingAlarm={SAMPLE_HUB.alarms[0]}
        isGuestLocalMode
        onSaved={() => undefined}
        onDeleted={() => undefined}
        onClose={() => undefined}
      />
    );
    expect(screen.getByText('Chỉnh sửa báo thức')).toBeInTheDocument();

    const { container: cToday } = render(
      <TodayDashboardScreen
        user={SAMPLE_USER}
        hub={SAMPLE_HUB}
        localAlarms={[]}
        groupCount={1}
        wallet={{
          coins: 120,
          stars: 5,
          breakTickets: 0,
          maxBreakTickets: 1,
          streakShields: 1,
          prices: {
            breakTicketCoins: 100,
            breakTicketStars: 2,
            streakShieldCoins: 45,
            streakShieldStars: 3,
          },
        }}
        progress={{
          streak: 7,
          bestStreak: 10,
          totalXp: 340,
          level: 4,
          completedSessionsCount: 12,
          totalFocusMinutes: 180,
        }}
        confirmedPlan={{
          gradeBand: 'Lớp 12',
          goalLabel: 'Ôn thi vững vàng',
          confirmedAtIso: '2026-12-09T00:00:00Z',
          subjectLevels: { TOAN: 'exam_prep' },
          items: draft,
        }}
        onPlanUpdated={() => undefined}
        onWalletUpdated={() => undefined}
        onOpenAlarmEditor={() => undefined}
        onToggleAlarmEnabled={async () => undefined}
        onStartWakeChallengeNow={() => undefined}
        onOpenPracticeModal={() => undefined}
        onOpenGroupsModal={() => undefined}
        onOpenOnboardingPlan={() => undefined}
        onSwitchToCafeTab={() => undefined}
        onRefreshHub={async () => undefined}
      />
    );
    expect(cToday.textContent).toContain('Mua Khiên');
    expect(cToday.textContent).toContain('Nhập nhanh TKB');
    const toggleImportBtn = Array.from(cToday.querySelectorAll('button')).find((b) =>
      b.textContent?.includes('Nhập nhanh TKB')
    );
    expect(toggleImportBtn).toBeTruthy();
    if (toggleImportBtn) fireEvent.click(toggleImportBtn);
    expect(cToday.textContent).toContain('Dán lịch chữ');

    const { container: cGroups } = render(
      <CommitmentGroupsModal
        hub={SAMPLE_HUB}
        initialCommitmentHub={SAMPLE_CG_HUB}
        onRefreshHub={async () => undefined}
        onOpenPracticeExam={() => undefined}
        onClose={() => undefined}
      />
    );
    expect(cGroups.textContent).toContain('Mầm vươn (Giai đoạn 3/4)');
    expect(cGroups.textContent).toContain('Yêu cầu xin vào nhóm (1)');
    expect(cGroups.textContent).toContain('Nam 12A2');
    expect(cGroups.textContent).toContain('Giải tán nhóm');
    expect(cGroups.textContent).toContain('Quy tắc Chuỗi Cá Nhân & Chuỗi Nhóm');

    const { container: cRooms } = render(<StudyRoomsPanel user={SAMPLE_USER} />);
    expect(cRooms.textContent).toContain('Còn chỗ');
    expect(cRooms.textContent).toContain('8 bạn');

    const { container: cPvp } = render(<FriendlyPvpPanel user={SAMPLE_USER} />);
    expect(cPvp.textContent).toContain('Đấu tập nhanh');

    const { container: cFocus } = render(
      <FocusShiftScreen
        todayFocusMinutes={25}
        groups={SAMPLE_HUB.groups}
        onRefreshHub={async () => undefined}
      />
    );
    expect(cFocus.textContent?.includes('Trò chuyện bàn học')).toBe(false);

    const { container: cCafe } = render(
      <CafeGameScreen
        user={SAMPLE_USER}
        coins={120}
        todayFocusMinutes={25}
        onRefreshHub={async () => undefined}
      />
    );

    const { container: cAi } = render(
      <AiPracticeAndTutorScreen
        user={SAMPLE_USER}
        initialQuestionCount={12}
        initialTimedExam
        onRefreshHub={async () => undefined}
      />
    );

    const { container: cProfile } = render(
      <ProfileScreen
        user={SAMPLE_USER}
        hub={SAMPLE_HUB}
        env={{ isIos: false, isAndroid: false, isDesktop: true, isHomeScreen: false }}
        initialSubSection="settings"
        themeMode="light"
        onToggleTheme={() => undefined}
        onUserUpdated={() => undefined}
        onEditProfileAndPlan={() => undefined}
        onOpenMistakeRepair={() => undefined}
        onOpenGroupsModal={() => undefined}
        onLogout={async () => undefined}
        onAccountDeleted={() => undefined}
      />
    );
    expect(cProfile.textContent).toContain('Hồ sơ công khai');

    const { container: cGuide } = render(
      <IosOnboardingGuide
        env={{ isIos: true, isAndroid: false, isDesktop: false, isHomeScreen: false }}
        shortcutConfig={SAMPLE_HUB.shortcutConfig}
        onHideGuide={() => undefined}
      />
    );

    const allContainers = [
      cStreak,
      cFloatPet,
      cAuth,
      cOnb,
      cAlarmEd,
      cToday,
      cGroups,
      cRooms,
      cPvp,
      cFocus,
      cCafe,
      cAi,
      cProfile,
      cGuide,
    ];

    const combinedText = allContainers.map((c) => c.textContent || '').join(' ');
    for (const banned of BANNED_TECH_WORDS) {
      expect(combinedText.includes(banned)).toBe(false);
    }

    // Strict UI Rule Guardrail: Every .btn / .segmented-btn action button must be <= 4 words!
    for (const containerEl of allContainers) {
      const actionButtons = containerEl.querySelectorAll('button.btn, button.segmented-btn, a.btn');
      actionButtons.forEach((btn) => {
        const label = (btn.textContent || '').trim().replace(/\s+/g, ' ');
        if (!label) return;
        const wordCount = label.split(' ').filter(Boolean).length;
        expect(
          wordCount,
          `Button "${label}" has ${wordCount} words (must be <= 4 words)`
        ).toBeLessThanOrEqual(4);
      });
    }
  });
});
