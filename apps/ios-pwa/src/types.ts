export interface StudentUser {
  userId: string;
  uid: string;
  email: string;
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
  testShortcutUrl: string;
  automationWakeUrl: string;
}

export interface AlarmItem {
  alarmId: string;
  localTime: string;
  timeZone: string;
  weekdays: number[];
  enabled: boolean;
  label: string;
  revision: number;
  iosSyncStatus: IosSyncStatus;
  iosSyncLabelVi: string;
  shortcutUrl: string;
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
  myDecision: 'pending' | 'accepted' | 'declined';
  myLinkedAlarmId: string | null;
  iosSyncStatus: IosSyncStatus;
  iosSyncLabelVi: string;
  shortcutUrl: string;
  participants: ScheduleParticipant[];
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
}

export interface IncomingGroupInvite {
  inviteId: string;
  groupId: string;
  groupName: string;
  groupCode: string;
  inviterAlias: string;
  expiresAt: string;
}

export interface HubData {
  localDate: string;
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
