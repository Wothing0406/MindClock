export interface StudentUser {
  userId: string;
  uid: string;
  email: string;
  emailVerified?: boolean;
  alias: string;
  gradeBand: string;
  selectedSubjects: string[];
  coins: number;
  streakShields: number;
}

export type IosSyncStatus = 'not_installed' | 'pending_confirm' | 'synced';

export interface ShortcutConfig {
  shortcutName: string;
  icloudInstallUrl: string;
  hasIcloudLink: boolean;
  createShortcutUrl?: string;
  testShortcutUrl: string;
  automationWakeUrl: string;
  autoRecipeStepsVi?: string[];
}

export interface TopicOption {
  topicId: string;
  titleVi: string;
}

export interface AlarmItem {
  alarmId: string;
  localTime: string;
  timeZone: string;
  weekdays: number[];
  enabled: boolean;
  label: string;
  subjectCode?: string;
  revision: number;
  iosSyncStatus: IosSyncStatus;
  iosSyncLabelVi: string;
  shortcutUrl: string;
  icsDownloadUrl?: string;
  wakeChallengeUrl: string;
}

export interface GroupMemberStatus {
  userId: string;
  alias: string;
  role: string;
  isSelf: boolean;
  awakeToday: boolean;
  awakeLabelVi: string;
}

export interface ScheduleParticipant {
  userId: string;
  alias: string;
  decision: 'pending' | 'accepted' | 'declined';
  stakedCoins?: number;
  completedToday: boolean;
  statusLabelVi: string;
}

export interface GroupSchedulePact {
  scheduleId: string;
  groupId: string;
  groupName: string;
  creatorUserId: string;
  creatorAlias: string;
  localTime: string;
  weekdays: number[];
  subjectCode: string;
  subjectLabelVi: string;
  label: string;
  stakeCoins?: number;
  potTotalCoins?: number;
  stakedMemberCount?: number;
  myStakedCoins?: number;
  myDecision: 'pending' | 'accepted' | 'declined';
  myLinkedAlarmId: string | null;
  iosSyncStatus: IosSyncStatus;
  iosSyncLabelVi: string;
  shortcutUrl: string;
  participants: ScheduleParticipant[];
}

export interface GroupMistakeBountyItem {
  bountyId: string;
  groupId: string;
  authorUserId: string;
  authorAlias: string;
  isMine: boolean;
  subjectCode: string;
  subjectLabelVi: string;
  topicLabelVi: string;
  questionId: string;
  promptExcerpt: string;
  question: ChallengeQuestion | null;
  rewardCoins: number;
  status: 'open' | 'rescued';
  rescuerAlias: string | null;
  rescuerNoteVi: string | null;
  createdAt: string;
  rescuedAt: string | null;
}

export interface GroupItem {
  groupId: string;
  groupCode: string;
  name: string;
  petName: string;
  awakeCountToday: number;
  memberCount: number;
  allAwakeToday: boolean;
  members: GroupMemberStatus[];
  schedules: GroupSchedulePact[];
  bounties?: GroupMistakeBountyItem[];
}

export interface IncomingGroupInvite {
  inviteId: string;
  groupId: string;
  groupName: string;
  groupCode: string;
  inviterAlias: string;
  expiresAt: string;
}

export interface ActiveFocusShift {
  shiftId: string;
  subjectCode: string;
  subjectLabelVi: string;
  topicId: string;
  topicLabelVi: string;
  plannedMinutes: number;
  state: 'running' | 'checkout_pending' | 'completed' | 'expired';
  chatLocked: boolean;
  startedAt: string;
  checkoutDeadlineAt: string | null;
}

export interface HubData {
  localDate: string;
  walletCoins?: number;
  todayFocusMinutes?: number;
  topicCatalog?: Record<string, TopicOption[]>;
  activeFocusShift?: ActiveFocusShift | null;
  shortcutConfig: ShortcutConfig;
  alarms: AlarmItem[];
  groups: GroupItem[];
  incomingGroupInvites: IncomingGroupInvite[];
  incomingStudyPacts: GroupSchedulePact[];
}

export interface ScheduleConflictInfo {
  existingAlarmId: string;
  existingTime: string;
  existingLabel: string;
  incomingTime: string;
  shiftedTime: string;
  messageVi: string;
}

export interface TrueFalseStatement {
  key: string;
  textVi: string;
  isTrue?: boolean;
}

export type QuestionFormat = 'multiple_choice' | 'true_false' | 'short_answer';

export interface ChallengeQuestion {
  questionId: string;
  subjectCode: string;
  subjectLabelVi: string;
  gradeBand: string;
  topicTitleVi: string;
  questionFormat: QuestionFormat;
  formatLabelVi: string;
  prompt: string;
  options?: string[];
  correctIndex?: number;
  statements?: TrueFalseStatement[];
  unitHintVi?: string;
  shortAnswerCanonical?: string;
  acceptedAnswers?: string[];
  hintVi?: string;
  explanationVi?: string;
}

export interface QuestionAnswerDraft {
  chosenOptionIndex: number | null;
  trueFalseChoices: Array<boolean | null>;
  shortAnswerText: string;
}

export interface PendingOfflineCompletion {
  idempotencyKey: string;
  alarmId: string;
  questionId: string;
  clientAttemptId: string;
  chosenOptionIndex?: number;
  trueFalseChoices?: boolean[];
  shortAnswerText?: string;
  completedAtIso: string;
}

export interface AppNotificationItem {
  id: string;
  titleVi: string;
  bodyVi: string;
  createdAtIso: string;
  unread: boolean;
}

export interface SharedWalletSnapshot {
  coins: number;
  stars: number;
  breakTickets: number;
  maxBreakTickets: number;
  streakShields: number;
}

export interface TimetableSlotItem {
  weekday: number;
  subjectCode: string;
  topicId: string;
  position: number;
}

export interface GeneratedExamQuestion {
  id: string;
  subject: string;
  grade: string;
  topic: string;
  topicTitleVi: string;
  examPartLabelVi?: string;
  questionFormat: 'MULTIPLE_CHOICE' | 'TRUE_FALSE_4' | 'SHORT_ANSWER' | string;
  contextPassageVi?: string;
  stem: string;
  options?: string[];
  statements?: Array<{ key?: string; label?: string; textVi?: string; text?: string }>;
  unitHintVi?: string;
  hintVi?: string;
  explanationVi?: string;
}

export interface ExamReviewItem {
  questionId: string;
  isCorrect: boolean;
  earnedPoints: number;
  maxPoints: number;
  correctAnswerDisplayVi: string;
  explanationVi: string;
  whereWentWrongVi?: string;
  howToFixVi?: string;
  stem?: string;
  topicTitleVi?: string;
}

export interface CafeNpcPublicItem {
  npcId: string;
  name: string;
  roleVi: string;
  subjectCode: string | null;
  greetingVi?: string;
}

export interface ProfileShowcaseSnapshot {
  level: number;
  xp: number;
  streak: number;
  bestStreak: number;
  equippedTitleVi: string;
  equippedBadgeId: string;
  earlyBirdDaysThisWeek: number;
  seasonRank: {
    tierId: string;
    labelVi: string;
    frameColorHex: string;
    nextMinXp: number | null;
  };
  topSubject: {
    subjectCode: string;
    subjectNameVi: string;
  };
  stamps: Array<{
    id: string;
    titleVi: string;
    valueVi: string;
    subtitleVi: string;
    kind: string;
  }>;
}

export interface LeaderboardEntryItem {
  rank: number;
  userId: string;
  alias: string;
  gradeBand: string;
  weeklyXp: number;
  accuracyPercent: number;
  isSelf: boolean;
}
