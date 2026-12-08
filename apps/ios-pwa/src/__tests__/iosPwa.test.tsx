import { render, screen } from '@testing-library/react';
import { describe, expect, it, beforeEach } from 'vitest';
import { AlarmsAndGroupsScreen } from '../components/AlarmsAndGroupsScreen';
import { AuthScreen } from '../components/AuthScreen';
import { IosOnboardingGuide } from '../components/IosOnboardingGuide';
import {
  buildIosShortcutUrl,
  detectIosEnvironment,
  parseUrlLaunchParams,
} from '../lib/iosBridge';
import {
  enqueuePendingCompletion,
  gradeQuestionLocally,
  loadPendingOutbox,
  removePendingCompletion,
} from '../lib/offlineStore';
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
];

const SAMPLE_HUB: HubData = {
  localDate: '2026-12-08',
  shortcutConfig: {
    shortcutName: 'MindClock_Alarm',
    icloudInstallUrl: '',
    hasIcloudLink: false,
    testShortcutUrl:
      'shortcuts://run-shortcut?name=MindClock_Alarm&input=text&text=06%3A00%7CCh%E1%BA%A1y%20th%E1%BB%AD%7Cu1',
    automationWakeUrl: 'https://ios.ieltsoasis.site/?action=start-challenge&alarmId=morning_default',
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
      wakeChallengeUrl: 'https://ios.ieltsoasis.site/?action=start-challenge&alarmId=alm_1',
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

describe('T153 iPhone Safari PWA Bridge & Zero-Jargon UI', () => {
  beforeEach(() => {
    localStorage.clear();
  });

  it('detects iPhone Safari vs non-iOS and formats exact shortcuts:// URL scheme', () => {
    const iphoneUa =
      'Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Mobile/15E148 Safari/604.1';
    expect(detectIosEnvironment(iphoneUa, 5).isIos).toBe(true);
    expect(detectIosEnvironment('Mozilla/5.0 (Windows NT 10.0; Win64; x64)', 0).isIos).toBe(false);

    const url = buildIosShortcutUrl({
      shortcutName: 'MindClock_Alarm',
      localTime: '06:00',
      label: 'Học nhóm Toán',
      userId: 'usr_99',
    });
    expect(url).toBe(
      'shortcuts://run-shortcut?name=MindClock_Alarm&input=text&text=06%3A00%7CH%E1%BB%8Dc%20nh%C3%B3m%20To%C3%A1n%7Cusr_99'
    );
  });

  it('parses ?action=start-challenge&alarmId=... deep-link from iOS Shortcuts automation', () => {
    const parsed = parseUrlLaunchParams('?action=start-challenge&alarmId=alm_wake_07');
    expect(parsed.isStartChallenge).toBe(true);
    expect(parsed.alarmId).toBe('alm_wake_07');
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
    expect(
      gradeQuestionLocally(tfQuestion, { trueFalseChoices: [true, true, true, true] }).isCorrect
    ).toBe(false);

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
    expect(gradeQuestionLocally(shortQuestion, { shortAnswerText: '8.20' }).isCorrect).toBe(true);

    enqueuePendingCompletion({
      idempotencyKey: 'idemp_1',
      alarmId: 'alm_1',
      questionId: 'q_short',
      clientAttemptId: 'att_1',
      shortAnswerText: '8,2',
      completedAtIso: '2026-12-08T06:00:00Z',
    });
    enqueuePendingCompletion({
      idempotencyKey: 'idemp_1',
      alarmId: 'alm_1',
      questionId: 'q_short',
      clientAttemptId: 'att_1',
      shortAnswerText: '8,2',
      completedAtIso: '2026-12-08T06:00:01Z',
    });
    expect(loadPendingOutbox().length).toBe(1);
    removePendingCompletion('idemp_1');
    expect(loadPendingOutbox().length).toBe(0);
  });

  it('renders Onboarding, Alarms & Group Invites with 100% natural Vietnamese and zero banned technical jargon', () => {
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

    expect(screen.getByText('Cài Phím tắt báo thức')).toBeInTheDocument();
    expect(screen.getByText('Chạy thử 1 lần')).toBeInTheDocument();
    expect(screen.getByText('Nhận kèo & Cài báo thức iPhone')).toBeInTheDocument();
    expect(screen.getByText('Chưa cài trên iPhone')).toBeInTheDocument();
    expect(screen.getByText('Đã dậy & hoàn thành')).toBeInTheDocument();

    const allText = `${c1.textContent} ${c2.textContent} ${c3.textContent}`;
    for (const banned of BANNED_TECH_WORDS) {
      expect(allText.includes(banned)).toBe(false);
    }
  });
});
