export interface StudentUser {
  userId: string;
  uid: string;
  email: string;
  emailVerified?: boolean;
  alias: string;
  avatarId?: string;
  customAvatarUrl?: string;
  cafeHeroId?: string;
  confirmedPlan?: unknown;
  studyLevel?: string;
  goalLabel?: string;
  gradeBand: string;
  selectedSubjects: string[];
  coins: number;
  streakShields: number;
}

export type IosSyncStatus = 'not_installed' | 'pending_confirm' | 'synced';
export type AlarmChallengeMode = 'short_review' | 'mini_quiz' | 'normal';

export interface ShortcutCatalogItem {
  key: 'alarm_sync' | 'wake_challenge' | 'focus_desk' | 'exam_room' | 'streak_group';
  shortcutName: string;
  titleVi: string;
  actionLabelVi: string;
  installLabelVi: string;
  summaryVi: string;
  actionParam: string;
  directLaunchUrl: string;
  runShortcutUrl: string;
  installFileUrl: string;
  webcalUrl?: string;
}

export interface ShortcutConfig {
  shortcutName: string;
  icloudInstallUrl: string;
  hasIcloudLink: boolean;
  mobileconfigUrl?: string;
  createShortcutUrl?: string;
  testShortcutUrl: string;
  automationWakeUrl: string;
  webcalFeedUrl?: string;
  httpsFeedUrl?: string;
  shortcutsCatalog?: ShortcutCatalogItem[];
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
  challengeMode?: AlarmChallengeMode;
  snoozeMinutes?: number | null;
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
  avatarId?: string;
  customAvatarUrl?: string;
  role: string;
  isSelf: boolean;
  awakeToday: boolean;
  awakeLabelVi: string;
}

export interface CommitmentJoinRequestWire {
  requestId: string;
  userId: string;
  alias: string;
  avatarId: string;
}

export interface CommitmentPetSummaryWire {
  key?: string;
  name: string;
  stage: number;
  stageLabelVi: string;
  totalCareDays: number;
  currentStreakDays: number;
  bestStreakDays: number;
  todayCareCount: number;
  memberCount: number;
  allMembersDoneToday: boolean;
  streakMilestoneLabelVi: string;
  busyCountToday: number;
  streakPreservedToday: boolean;
  shieldsAvailable: number;
  myBusyQuotaUsed: number;
  myBusyQuotaLimit: number;
  busyTodayByMe: boolean;
  totalXp: number;
  nextStageXp: number;
}

export interface CommitmentGroupDetailWire {
  groupId: string;
  groupCode: string;
  name: string;
  ownerId: string;
  isOwner: boolean;
  isPrimary: boolean;
  maxMembers: number;
  members: Array<{
    userId: string;
    alias: string;
    avatarId: string;
    customAvatarUrl?: string;
    role: 'owner' | 'member' | string;
    isSelf: boolean;
    awakeToday?: boolean;
    awakeLabelVi?: string;
  }>;
  pendingRequests: CommitmentJoinRequestWire[];
  pet: CommitmentPetSummaryWire;
  schedules: GroupSchedulePact[];
  bounties: GroupMistakeBountyItem[];
}

export interface CommitmentGroupHubWire {
  group: CommitmentGroupDetailWire | null;
  groups: CommitmentGroupDetailWire[];
  incomingInvites: IncomingGroupInvite[];
  membershipLimit: number;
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

export interface GroupWakeupFeedItem {
  id: string;
  groupId: string;
  groupName: string;
  userId: string;
  alias: string;
  localDate: string;
  statusLabelVi: string;
  createdAt: string;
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
  user?: StudentUser;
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

export interface QuestionDiagramSpec {
  kind: string;
  titleVi?: string;
  params?: Record<string, unknown>;
  labels?: string[];
}

export interface ChallengeQuestion {
  questionId: string;
  subjectCode: string;
  subjectLabelVi: string;
  gradeBand: string;
  topicTitleVi: string;
  questionFormat: QuestionFormat;
  formatLabelVi: string;
  prompt: string;
  diagramSpec?: QuestionDiagramSpec | null;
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

export interface WalletLedgerItem {
  id: number | string;
  currency: 'coins' | 'stars' | string;
  delta: number;
  reasonVi: string;
  sourceType: string;
  createdAt: string;
}

export interface SharedWalletSnapshot {
  coins: number;
  stars: number;
  breakTickets: number;
  maxBreakTickets: number;
  streakShields: number;
  prices?: {
    breakTicketCoins: number;
    breakTicketStars: number;
    streakShieldCoins: number;
    streakShieldStars: number;
  };
  recentLedger?: WalletLedgerItem[];
}

export interface TimetableSlotItem {
  weekday: number;
  subjectCode: string;
  topicId: string;
  position: number;
}

export interface GeneratedExamQuestion {
  id: string;
  questionId?: string;
  subject: string;
  grade: string;
  topic: string;
  topicTitleVi: string;
  examPartLabelVi?: string;
  cognitiveLevel?: 'NB' | 'TH' | 'VD' | 'VDC' | string;
  cognitiveLabelVi?: string;
  knowledgeKind?: 'theory' | 'concept_trap' | 'calculation' | string;
  knowledgeKindLabelVi?: string;
  archetypeKey?: string;
  questionFormat: 'MULTIPLE_CHOICE' | 'TRUE_FALSE_4' | 'SHORT_ANSWER' | string;
  diagramSpec?: QuestionDiagramSpec | null;
  contextPassageVi?: string;
  stem: string;
  options?: string[];
  correctIndex?: number;
  statements?: Array<{
    key?: string;
    label?: string;
    textVi?: string;
    text?: string;
    isTrue?: boolean;
    explanationVi?: string;
  }>;
  shortAnswer?: {
    canonical?: string;
    acceptedAnswers?: string[];
  };
  solution?: {
    stepByStepSolutionVi?: string;
    correctAnswerVi?: string;
    keyFormulaVi?: string;
  };
  unitHintVi?: string;
  hintVi?: string;
  explanationVi?: string;
}

export type PacingScope = 'auto' | 'hk1' | 'hk2' | 'full_year';

export interface ExamStatementReviewItem {
  key: string;
  textVi: string;
  studentChoice: boolean | null;
  correctChoice: boolean;
  isCorrect: boolean;
  explanationVi: string;
}

export interface ExamReviewItem {
  questionId: string;
  isCorrect: boolean;
  earnedPoints: number;
  maxPoints: number;
  studentAnswerDisplayVi?: string;
  correctAnswerDisplayVi: string;
  explanationVi: string;
  stepLines?: string[];
  statementReviews?: ExamStatementReviewItem[];
  keyFormulaVi?: string;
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

export interface CosmeticItem {
  id: string;
  labelVi: string;
  unlocked: boolean;
  unlockRuleVi: string;
}

export interface CoreUserProfile {
  id: string;
  email?: string;
  emailVerified?: boolean;
  alias: string;
  avatarId: string;
  customAvatarUrl?: string;
  cafeHeroId?: string;
  confirmedPlan?: unknown;
  subjectLevels?: Record<string, string>;
  studyLevel: string;
  gradeLevel: string;
  selectedSubjects: string[];
  goalLabel: string;
  timeZone: string;
  liveConsentGranted: boolean;
  equippedTitleId: string;
  equippedTitleVi: string;
  equippedBadgeId: string;
  availableTitles: CosmeticItem[];
  availableBadges: CosmeticItem[];
}

export interface CurriculumMemoryItem {
  subjectCode: string;
  gradeLevel: string;
  currentWeek: number;
  currentChapter: string;
  currentTopic: string;
  masteryScore: number;
  attemptsCount: number;
  correctCount: number;
}

export type StreakEmotionalState =
  | 'lit_today'
  | 'at_risk_today'
  | 'broken_recoverable'
  | 'cold_start';

export interface StreakRecentDayItem {
  date: string;
  weekdayLabel: string;
  isToday: boolean;
  completed: boolean;
  hasChallenge?: boolean;
  xpEarned?: number;
}

export interface ProgressSummarySnapshot {
  streak: number;
  bestStreak: number;
  totalXp: number;
  level: number;
  completedSessionsCount: number;
  totalFocusMinutes: number;
  todayCompleted?: boolean;
  streakState?: StreakEmotionalState;
  lostStreakDays?: number;
  canBridgeYesterday?: boolean;
  canRecoverWithShield?: boolean;
  canRecoverWithQuest?: boolean;
  recentDays?: StreakRecentDayItem[];
}

export interface DailyReportItem {
  id: string;
  localDate: string;
  tasksCompleted: number;
  feeling: 'focused' | 'steady' | 'tired' | string;
  reflectionNote: string;
  createdAt?: string;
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
  arenaBadges?: Array<{
    id: string;
    nameVi: string;
    unlockRuleVi: string;
    unlocked: boolean;
  }>;
}

export interface SuggestedRivalItem {
  userId: string;
  alias: string;
  avatarId: string;
  gradeLevel: string;
  sameGrade: boolean;
  seasonRank: {
    tier: string;
    labelVi: string;
    frameColor: string;
  };
  abilityScore: number;
  abilityDelta: number;
  accuracyPct: number;
  masteryScore: number;
  suggestedGameModeVi: string;
  matchLabelVi: string;
}

export interface SuggestedRivalsResponse {
  subjectCode: string;
  subjectNameVi: string;
  viewerAbilityScore: number;
  viewerOptedIn: boolean;
  suggestions: SuggestedRivalItem[];
}

export interface MctqResult {
  tstWorkMinutes: number;
  tstWorkHours: number;
  tstFreeHours: number;
  sdWeekHours: number;
  mswTime: string;
  msfTime: string;
  msfScTime: string;
  socialJetlagMinutes: number;
  socialJetlagHours: number;
  sleepBandVi: string;
  guidanceVi: string;
  disclaimerVi: string;
  sri?: {
    sriScore: number | null;
    daysCompared: number;
    noteVi: string;
  };
}

export interface IfThenPlanResult {
  triggerCue: string;
  actionResponse: string;
  targetBedTime: string;
  planStatementVi: string;
  reminderNoteVi: string;
}

export interface Fsrs6SubItemAdvice {
  key: string;
  stability: number;
  elapsedDays: number;
  retrievability: number;
  desiredRetention: number;
  cliffBoost: boolean;
  recommendedIntervalDays: number;
}

export interface Fsrs6Part2OptimizeResult {
  subItems: Fsrs6SubItemAdvice[];
  expectedScoreQd764: number;
  randomGuessBaselineEv: number;
  cliffBoostActive: boolean;
  fourthItemCertaintyEvGain: number;
  noteVi: string;
}

export interface LeaderboardEntryItem {
  rank: number;
  userId: string;
  alias: string;
  gradeBand: string;
  weeklyXp: number;
  accuracyPercent: number;
  earlyBirdDays?: number;
  equippedTitleVi?: string;
  isSelf: boolean;
}

export interface StudyRoomSummary {
  roomId: string;
  roomCode: string;
  title: string;
  subjectCode: string;
  gradeLevel: string;
  targetLevel: string;
  visibility: 'public' | 'invite_only' | string;
  memberCount: number;
  maxMembers: number;
  aiCompanionEnabled: boolean;
  hostAlias: string;
  isOpen: boolean;
}

export interface StudyRoomMemberItem {
  userId: string;
  alias: string;
  avatarId?: string;
  isHost: boolean;
  isSelf: boolean;
  micEnabled: boolean;
  camEnabled: boolean;
  statusNote: string;
}

export interface StudyRoomDetail {
  summary: StudyRoomSummary;
  members: StudyRoomMemberItem[];
}

export interface CommunityStudentCard {
  userId: string;
  alias: string;
  avatarId: string;
  gradeLevel: string;
  studyLevel: string;
  selectedSubjects: string[];
  goalLabel?: string;
  equippedTitleVi?: string;
  friendshipStatus?: string;
}

export interface FriendRequestItem {
  requestId: string;
  senderUserId: string;
  senderAlias: string;
  receiverUserId: string;
  receiverAlias: string;
  messageVi: string;
  status: string;
  direction: 'incoming' | 'outgoing';
}

export interface CafeWorldChannelItem {
  channelId: string;
  labelVi: string;
  onlineCount: number;
  capacity: number;
  friendCount: number;
}

export interface PvpMatchSnapshot {
  matchId: string;
  status: string;
  subjectCode: string;
  gradeBand: string;
  currentRound: number;
  totalRounds: number;
  myHp: number;
  opponentHp: number;
  opponentAlias: string;
  winnerUserId?: string | null;
  resultLabelVi?: string;
  currentQuestion?: {
    prompt: string;
    options?: string[];
    topicTitleVi?: string;
  } | null;
}

export type AiQuotaHealthState = 'ok' | 'near_limit' | 'exhausted';

export interface AiRoleOverviewItem {
  id: string;
  titleVi: string;
  ruleVi: string;
}

export type AiBackupTaskType =
  | 'exam_draft'
  | 'exam_generate'
  | 'tutor_ask'
  | 'cafe_npc_ask'
  | 'study_plan';

export interface AiWorkBackupItem {
  id: string;
  clientBackupId: string;
  taskType: AiBackupTaskType | string;
  subjectCode: string;
  titleVi: string;
  payload: Record<string, unknown>;
  result?: Record<string, unknown>;
  status: 'saved' | 'pending_resume' | 'resumed' | 'discarded' | string;
  reason: 'near_limit' | 'exhausted' | 'manual_safe' | string;
  resumeAfterIso?: string | null;
  errorMessageVi?: string;
  createdAtIso?: string | null;
  updatedAtIso?: string | null;
}

export interface AiQuotaStatus {
  status: AiQuotaHealthState;
  usedToday: number;
  dailyLimit: number;
  remaining: number;
  usageRatio: number;
  nearLimitThreshold?: number;
  resetAtIso: string;
  retryAfterSeconds: number;
  statusLabelVi: string;
  rolesSummaryVi: AiRoleOverviewItem[];
  activeBackups: AiWorkBackupItem[];
}

export interface ExamMatrixCellItem {
  id: string;
  orderIndex: number;
  topicId: string;
  topicTitleVi: string;
  weightPoints: number;
  questionQuota: number;
  difficultyBand: 'easy' | 'medium' | 'hard' | string;
  verifyState: 'matched' | 'needs_review' | string;
  userConfirmed: boolean;
  armorHp: number;
  armorRemaining: number;
  attemptsCount: number;
  correctCount: number;
}

export interface ExamMatrixItem {
  id: string;
  ownerUserId: string;
  groupId?: string | null;
  scope: 'personal' | 'group' | 'community_template' | string;
  trackKey: string;
  subjectCode: string;
  subjectLabelVi: string;
  gradeLevel: string;
  titleVi: string;
  examDate?: string | null;
  sourceKind: string;
  sourceFileName?: string;
  sourceCleaned: boolean;
  alignmentScore: number;
  status: 'draft' | 'active' | 'archived' | string;
  bossTotalHp: number;
  bossRemainingHp: number;
  confirmedAtIso?: string | null;
  updatedAtIso?: string | null;
  cells: ExamMatrixCellItem[];
}

export interface ExamMatrixForecast {
  matrixId: string;
  status: 'estimated' | 'insufficient_data' | string;
  summaryVi: string;
  estimatedScoreMin: number | null;
  estimatedScoreMax: number | null;
  coveredWeightRatio?: number;
  cells: Array<{
    cellId: string;
    topicId: string;
    topicTitleVi: string;
    attemptsCount: number;
    correctCount: number;
    status: string;
    statusLabelVi: string;
    accuracyRatio: number | null;
  }>;
}

export interface StudySprintDayItem {
  id?: string;
  dayIndex: number;
  localDate: string;
  phase: 'focus' | 'review_mix' | string;
  cellId?: string | null;
  topicTitleVi: string;
  subjectCode: string;
  alarmTime: string;
  rescheduledFromTime?: string | null;
  status?: string;
}

export interface StudySprintItem {
  id: string;
  groupId: string;
  matrixId: string;
  trackKey: string;
  subjectCode: string;
  titleVi: string;
  startDate: string;
  examDate: string;
  alarmTime: string;
  timeZone: string;
  durationMinutes: number;
  rescheduleCountWeek: number;
  reschedulesRemainingWeek: number;
  streakEligible: boolean;
  lateNightNoticeVi: string;
  status: string;
  days: StudySprintDayItem[];
  enrollmentSummary?: {
    enrolledCount: number;
    activeCompletedCount: number;
    completionRatio: number;
    groupTargetMet: boolean;
  };
}

export type NotificationCategory =
  | 'alarm'
  | 'study'
  | 'group'
  | 'achievement'
  | 'sleep'
  | string;

export interface NotificationInboxItem {
  notificationId: string;
  category: NotificationCategory;
  titleVi: string;
  bodyVi: string;
  actionRoute?: string | null;
  isRead: boolean;
  createdAtIso: string;
}

export interface NotificationInboxResponse {
  items: NotificationInboxItem[];
  unreadCount: number;
}

export interface AdaptiveTopicReadiness {
  topicCode: string;
  topicTitleVi: string;
  masteryPercent: number;
  masteryBandVi: string;
  retrievabilityPercent: number;
  isDue: boolean;
}

export interface AdaptiveBossRecommendation {
  topicCode: string;
  topicTitleVi: string;
  reasonVi: string;
}

export interface AdaptiveProfileResponse {
  overallMasteryPercent: number;
  masteryBandVi: string;
  challengeTier: number;
  challengeLabelVi: string;
  topics: AdaptiveTopicReadiness[];
  bossRecommendation: AdaptiveBossRecommendation | null;
  linhHintMode: 'step_by_step' | 'guided_nudge' | 'concise_check' | string;
  khoiPaceTipVi: string;
  suggestedDrinkVi: string;
}

export type NpcCompanionId = 'khoi' | 'linh' | 'minh' | 'bao';

export interface NpcArbiterTurnRequest {
  trigger: string;
  subjectCode?: string;
  hourLocal?: number;
  directNpcId?: NpcCompanionId;
}

export interface NpcArbiterTurnResponse {
  activeNpcId: NpcCompanionId | string;
  displayNameVi: string;
  roleLabelVi: string;
  state: string;
  messageVi: string;
  ctaLabelVi: string;
  ctaAction: string;
  cooldownUntilIso?: string | null;
  suppressedCandidates?: string[];
}

export interface ToastItem {
  id: string;
  messageVi: string;
  tone?: 'ok' | 'info' | 'warn' | 'error';
}

// ---------------- T223: Game Cafe Overhaul, Boss AI FSM, Story & Leaderboards ----------------
export interface CurriculumTopicOption {
  topicId: string;
  titleVi: string;
  masteryPercent: number;
  isRecommendedWeak: boolean;
  questionCount: number;
}

export interface CafeStoryChapter {
  chapterId: string;
  order: number;
  titleVi: string;
  summaryVi: string;
  speakerId: string;
  quoteVi: string;
  unlocked: boolean;
  progressPercent: number;
  requirementVi: string;
}

export interface CafeQuestItem {
  questId: string;
  period: 'daily' | 'weekly' | string;
  titleVi: string;
  progress: number;
  target: number;
  rewardCoins: number;
  rewardTitleId?: string | null;
  claimed: boolean;
}

export interface EquippedTitleInfo {
  titleId: string;
  nameVi: string;
  period: 'weekly' | 'monthly' | string;
}

export interface CafeStoryProgressResponse {
  chapters: CafeStoryChapter[];
  quests: CafeQuestItem[];
  equippedTitle: EquippedTitleInfo | null;
  coins: number;
  bossWins: number;
  bestCombo?: number;
}

export interface BossBattleItem {
  itemId: string;
  nameVi: string;
  effectVi: string;
  count: number;
}

export interface BossStateWire {
  bossId: string;
  nameVi: string;
  subjectCode: string;
  hp: number;
  maxHp: number;
  phase: 'PROBE' | 'PRESSURE' | 'COUNTER_WEAKNESS' | 'FINAL_OVERDRIVE' | 'STAGGERED' | 'DEFEATED' | string;
  phaseLabelVi: string;
  intentVi: string;
  intentTargetTopicVi: string;
  isStaggered: boolean;
}

export interface BossPlayerWire {
  hp: number;
  maxHp: number;
  combo: number;
  shieldActive: boolean;
  boostActive: boolean;
  items: BossBattleItem[];
}

export interface BossQuestionWire {
  questionId: string;
  questionFormat: 'multiple_choice' | 'true_false' | 'short_answer' | string;
  stem: string;
  options?: string[];
  statements?: Array<{ key: string; textVi: string }>;
  shortAnswerHint?: string;
  topicTitleVi: string;
  difficultyLabelVi: string;
  diagramSpec?: ChallengeQuestion['diagramSpec'];
}

export interface BossStartResponse {
  battleId: string;
  boss: BossStateWire;
  player: BossPlayerWire;
  question: BossQuestionWire;
  turnIndex: number;
}

export interface BossAnswerResponse {
  isCorrect: boolean;
  damageToBoss: number;
  damageToPlayer: number;
  explanationVi: string;
  nextBoss: BossStateWire;
  nextPlayer: BossPlayerWire;
  nextQuestion: BossQuestionWire | null;
  status: 'active' | 'victory' | 'defeat' | string;
  rewardSummary?: {
    coins: number;
    xp: number;
    unlockedTitleVi?: string | null;
  } | null;
}

export interface LeaderboardHubEntry {
  rank: number;
  userId: string;
  alias: string;
  score: number;
  badgeLabelVi: string;
  isSelf: boolean;
  equippedTitleVi?: string | null;
}

export interface TitleBadgeDefinition {
  titleId: string;
  nameVi: string;
  period: 'weekly' | 'monthly' | string;
  conditionVi: string;
  unlocked: boolean;
  equipped: boolean;
}

export type LeaderboardPeriodTab = 'weekly' | 'monthly' | 'streak' | 'boss' | 'subject';

export interface LeaderboardHubResponse {
  period: LeaderboardPeriodTab | string;
  subjectCode?: string;
  entries: LeaderboardHubEntry[];
  weeklyTitles: TitleBadgeDefinition[];
  monthlyTitles: TitleBadgeDefinition[];
  equippedTitleId: string | null;
  communityNoteVi?: string;
}

