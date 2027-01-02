import {
  ActiveFocusShift,
  AdaptiveProfileResponse,
  AiQuotaStatus,
  AiWorkBackupItem,
  AlarmChallengeMode,
  AlarmItem,
  CafeNpcPublicItem,
  CafeWorldChannelItem,
  ChallengeQuestion,
  CommitmentGroupDetailWire,
  CommitmentGroupHubWire,
  CommitmentPetSummaryWire,
  CommunityStudentCard,
  CoreUserProfile,
  CurriculumMemoryItem,
  DailyReportItem,
  ExamMatrixForecast,
  ExamMatrixItem,
  ExamReviewItem,
  FriendRequestItem,
  GeneratedExamQuestion,
  GroupMistakeBountyItem,
  GroupWakeupFeedItem,
  HubData,
  IosSyncStatus,
  LeaderboardEntryItem,
  NotificationInboxItem,
  NotificationInboxResponse,
  NpcArbiterTurnRequest,
  NpcArbiterTurnResponse,
  PendingOfflineCompletion,
  Fsrs6Part2OptimizeResult,
  IfThenPlanResult,
  MctqResult,
  ProfileShowcaseSnapshot,
  SuggestedRivalsResponse,
  ProgressSummarySnapshot,
  ScheduleConflictInfo,
  SharedWalletSnapshot,
  StudentUser,
  StudyRoomMemberItem,
  StudyRoomSummary,
  StudySprintItem,
  TimetableSlotItem,
  WalletLedgerItem,
} from '../types';
import {
  StoredAuthSession,
  loadPendingOutbox,
  loadStoredSession,
  removePendingCompletion,
  saveOfflineDeck,
  saveStoredSession,
} from './offlineStore';

const API_BASE = (import.meta.env.VITE_IOS_API_BASE_URL || '').replace(/\/$/, '');

interface ApiEnvelope<T> {
  success: boolean;
  data: T;
  error: { code: string; message: string } | null;
}

export class UserFacingError extends Error {
  code: string;
  status: number;
  details?: Record<string, unknown>;

  constructor(
    message: string,
    code = 'ERROR',
    status = 400,
    details?: Record<string, unknown>
  ) {
    super(message);
    this.code = code;
    this.status = status;
    this.details = details;
  }
}

export interface StudyRoomLiveState extends StudyRoomSummary {
  ownerUserId?: string;
  ownerAlias?: string;
  targetLevelLabelVi?: string;
  status?: string;
  matchReasonVi?: string;
  members: StudyRoomMemberItem[];
}

export interface FriendlyPvpMatchWire {
  matchId: string;
  matchCode: string;
  hostUserId: string;
  formatMode: '1v1' | '2v2' | '3v3' | string;
  teamSize: number;
  isFriendlyMode: boolean;
  subjectCode: string;
  gradeLevel: string;
  status: 'LOBBY' | 'IN_PROGRESS' | 'FINISHED' | string;
  teamAlpha: {
    team: string;
    labelVi: string;
    memberCount: number;
    capacity: number;
    totalScore: number;
    correctCount: number;
    members: Array<{
      userId: string;
      alias: string;
      heroId: string;
      team: string;
      isReady: boolean;
      isBot: boolean;
      totalScore: number;
      answeredCount: number;
      correctCount: number;
    }>;
  };
  teamOmega: {
    team: string;
    labelVi: string;
    memberCount: number;
    capacity: number;
    totalScore: number;
    correctCount: number;
    members: Array<{
      userId: string;
      alias: string;
      heroId: string;
      team: string;
      isReady: boolean;
      isBot: boolean;
      totalScore: number;
      answeredCount: number;
      correctCount: number;
    }>;
  };
  allReady: boolean;
  questions: GeneratedExamQuestion[];
  winnerTeam?: string | null;
  mvpUserId?: string | null;
  eventFeed: string[];
}

function parseWalletWire(raw: Record<string, unknown>): SharedWalletSnapshot {
  const pricesRaw = (raw.prices || {}) as Record<string, unknown>;
  const ledgerRaw = Array.isArray(raw.recentLedger)
    ? (raw.recentLedger as Array<Record<string, unknown>>)
    : [];
  const recentLedger: WalletLedgerItem[] = ledgerRaw.map((item, idx) => ({
    id: (item.id as number | string) ?? idx,
    currency: String(item.currency || 'coins'),
    delta: Number(item.delta ?? 0),
    reasonVi: String(item.reasonVi || item.reason || ''),
    sourceType: String(item.sourceType || ''),
    createdAt: String(item.createdAt || ''),
  }));
  return {
    coins: Number(raw.coins ?? 0),
    stars: Number(raw.stars ?? 0),
    breakTickets: Number(raw.breakTickets ?? 0),
    maxBreakTickets: Number(raw.maxBreakTickets ?? 1),
    streakShields: Number(raw.streakShields ?? 0),
    prices: {
      breakTicketCoins: Number(pricesRaw.breakTicketCoins ?? 100),
      breakTicketStars: Number(pricesRaw.breakTicketStars ?? 2),
      streakShieldCoins: Number(pricesRaw.streakShieldCoins ?? 45),
      streakShieldStars: Number(pricesRaw.streakShieldStars ?? 3),
    },
    recentLedger,
  };
}

function parsePetWire(raw: Record<string, unknown>, fallbackCount = 1): CommitmentPetSummaryWire {
  return {
    key: String(raw.key || 'mam_sang'),
    name: String(raw.name || 'Mầm Sáng'),
    stage: Math.min(4, Math.max(1, Number(raw.stage ?? 1))),
    stageLabelVi: String(raw.stageLabelVi || 'Mầm non'),
    totalCareDays: Number(raw.totalCareDays ?? 0),
    currentStreakDays: Number(raw.currentStreakDays ?? 0),
    bestStreakDays: Number(raw.bestStreakDays ?? 0),
    todayCareCount: Number(raw.todayCareCount ?? 0),
    memberCount: Number(raw.memberCount ?? fallbackCount),
    allMembersDoneToday: Boolean(raw.allMembersDoneToday),
    streakMilestoneLabelVi: String(raw.streakMilestoneLabelVi || 'Chưa mở chuỗi'),
    busyCountToday: Number(raw.busyCountToday ?? 0),
    streakPreservedToday: Boolean(raw.streakPreservedToday),
    shieldsAvailable: Number(raw.shieldsAvailable ?? 0),
    myBusyQuotaUsed: Number(raw.myBusyQuotaUsed ?? 0),
    myBusyQuotaLimit: Number(raw.myBusyQuotaLimit ?? 2),
    busyTodayByMe: Boolean(raw.busyTodayByMe),
    totalXp: Number(raw.totalXp ?? 0),
    nextStageXp: Number(raw.nextStageXp ?? 60),
  };
}

function parseCommitmentGroupDetailWire(raw: Record<string, unknown>): CommitmentGroupDetailWire {
  const membersRaw = Array.isArray(raw.members)
    ? (raw.members as Array<Record<string, unknown>>)
    : [];
  const reqRaw = Array.isArray(raw.pendingRequests)
    ? (raw.pendingRequests as Array<Record<string, unknown>>)
    : [];
  const petRaw = (raw.pet || {}) as Record<string, unknown>;
  const schedulesRaw = Array.isArray(raw.schedules)
    ? (raw.schedules as unknown as CommitmentGroupDetailWire['schedules'])
    : [];
  const bountiesRaw = Array.isArray(raw.bounties)
    ? (raw.bounties as unknown as CommitmentGroupDetailWire['bounties'])
    : [];
  return {
    groupId: String(raw.groupId || ''),
    groupCode: String(raw.groupCode || ''),
    name: String(raw.name || 'Nhóm giữ chuỗi'),
    ownerId: String(raw.ownerId || ''),
    isOwner: Boolean(raw.isOwner),
    isPrimary: Boolean(raw.isPrimary),
    maxMembers: Number(raw.maxMembers ?? 4),
    members: membersRaw.map((m) => ({
      userId: String(m.userId || ''),
      alias: String(m.alias || 'Bạn học'),
      avatarId: String(m.avatarId || 'avatar_sunrise'),
      role: String(m.role || 'member'),
      isSelf: Boolean(m.isSelf),
      awakeToday: m.awakeToday !== undefined ? Boolean(m.awakeToday) : undefined,
      awakeLabelVi: m.awakeLabelVi ? String(m.awakeLabelVi) : undefined,
    })),
    pendingRequests: reqRaw.map((r) => ({
      requestId: String(r.requestId || ''),
      userId: String(r.userId || ''),
      alias: String(r.alias || 'Bạn học'),
      avatarId: String(r.avatarId || 'avatar_sunrise'),
    })),
    pet: parsePetWire(petRaw, membersRaw.length || 1),
    schedules: schedulesRaw,
    bounties: bountiesRaw,
  };
}

export function buildFallbackCommitmentHubFromHubData(hub: HubData | null): CommitmentGroupHubWire {
  if (!hub) {
    return { group: null, groups: [], incomingInvites: [], membershipLimit: 3 };
  }
  const groups: CommitmentGroupDetailWire[] = (hub.groups || []).map((g, idx) => {
    const selfMember = g.members.find((m) => m.isSelf);
    const ownerMember = g.members.find((m) => m.role === 'owner');
    return {
      groupId: g.groupId,
      groupCode: g.groupCode,
      name: g.name,
      ownerId: ownerMember?.userId || '',
      isOwner: selfMember?.role === 'owner',
      isPrimary: idx === 0,
      maxMembers: 4,
      members: g.members.map((m) => ({
        userId: m.userId,
        alias: m.alias,
        avatarId: m.avatarId || 'avatar_sunrise',
        role: m.role,
        isSelf: m.isSelf,
        awakeToday: m.awakeToday,
        awakeLabelVi: m.awakeLabelVi,
      })),
      pendingRequests: [],
      pet: {
        key: 'mam_sang',
        name: g.petName || 'Mầm Sáng',
        stage: g.allAwakeToday ? 2 : 1,
        stageLabelVi: g.allAwakeToday ? 'Mầm khỏe' : 'Mầm non',
        totalCareDays: g.awakeCountToday > 0 ? 1 : 0,
        currentStreakDays: g.allAwakeToday ? 1 : 0,
        bestStreakDays: g.allAwakeToday ? 1 : 0,
        todayCareCount: g.awakeCountToday,
        memberCount: g.memberCount,
        allMembersDoneToday: g.allAwakeToday,
        streakMilestoneLabelVi: g.allAwakeToday ? 'Chuỗi 1' : 'Chưa mở chuỗi',
        busyCountToday: 0,
        streakPreservedToday: false,
        shieldsAvailable: 0,
        myBusyQuotaUsed: 0,
        myBusyQuotaLimit: 2,
        busyTodayByMe: false,
        totalXp: g.awakeCountToday * 20,
        nextStageXp: 60,
      },
      schedules: g.schedules || [],
      bounties: g.bounties || [],
    };
  });
  return {
    group: groups.find((g) => g.isPrimary) || groups[0] || null,
    groups,
    incomingInvites: hub.incomingGroupInvites || [],
    membershipLimit: 3,
  };
}

function mapRoomWire(raw: Record<string, unknown>): StudyRoomLiveState {
  const membersRaw = Array.isArray(raw.members)
    ? (raw.members as Array<Record<string, unknown>>)
    : [];
  return {
    roomId: String(raw.roomId || raw.id || ''),
    roomCode: String(raw.roomCode || ''),
    ownerUserId: String(raw.ownerUserId || ''),
    title: String(raw.title || 'Phòng học tập trung'),
    subjectCode: String(raw.subjectCode || 'TOAN'),
    gradeLevel: String(raw.gradeLevel || 'Lớp 12'),
    targetLevel: String(raw.targetLevel || 'basic'),
    targetLevelLabelVi: String(raw.targetLevelLabelVi || 'Cơ bản'),
    visibility: String(raw.visibility || 'public'),
    memberCount: Number(raw.memberCount ?? membersRaw.length),
    maxMembers: Number(raw.maxMembers ?? 4),
    aiCompanionEnabled: Boolean(raw.aiCompanionEnabled),
    hostAlias: String(raw.ownerAlias || raw.hostAlias || 'Trưởng phòng'),
    ownerAlias: String(raw.ownerAlias || raw.hostAlias || 'Trưởng phòng'),
    status: String(raw.status || 'waiting'),
    isOpen: !['closed', 'expired'].includes(String(raw.status || 'waiting')),
    matchReasonVi: raw.matchReasonVi ? String(raw.matchReasonVi) : undefined,
    members: membersRaw.map((m) => ({
      userId: String(m.userId || ''),
      alias: String(m.alias || 'Bạn học'),
      avatarId: String(m.avatarId || 'avatar_sunrise'),
      isHost: m.role === 'host' || String(m.userId || '') === String(raw.ownerUserId || ''),
      isSelf: Boolean(m.isSelf),
      micEnabled: Boolean(m.micEnabled),
      camEnabled: Boolean(m.camEnabled),
      statusNote: String(m.statusNote || 'Đang tập trung'),
    })),
  };
}

async function requestJson<T>(
  path: string,
  init: RequestInit = {},
  allowRefresh = true
): Promise<T> {
  const session = loadStoredSession();
  const headers = new Headers(init.headers || {});
  if (!headers.has('Content-Type') && init.body) {
    headers.set('Content-Type', 'application/json');
  }
  if (session?.idToken && session.idToken !== 'local_guest_alarm_only') {
    headers.set('Authorization', `Bearer ${session.idToken}`);
  }

  let res: Response;
  try {
    res = await fetch(`${API_BASE}${path}`, {
      ...init,
      headers,
      credentials: 'include',
    });
  } catch {
    throw new UserFacingError(
      'Mạng đang chập chờn. Bạn kiểm tra kết nối rồi thử lại nhé.',
      'NETWORK_OFFLINE',
      0
    );
  }

  if (
    res.status === 401 &&
    allowRefresh &&
    session?.refreshToken &&
    session.refreshToken !== 'local_guest_alarm_only'
  ) {
    const refreshed = await tryRefreshSession(session.refreshToken);
    if (refreshed) {
      return requestJson<T>(path, init, false);
    }
  }

  if (res.status === 204) {
    return {} as T;
  }

  let rawText = '';
  try {
    rawText = await res.text();
  } catch {
    rawText = '';
  }

  let parsedJson: Record<string, unknown> | null = null;
  if (rawText.trim()) {
    try {
      parsedJson = JSON.parse(rawText) as Record<string, unknown>;
    } catch {
      parsedJson = null;
    }
  }

  if (!parsedJson && res.status === 403 && /__cf_chl|Just a moment/i.test(rawText)) {
    throw new UserFacingError(
      'Phiên bảo mật trình duyệt cần làm mới nhanh. Bạn bấm tải lại trang 1 lần rồi thử lại nhé.',
      'CF_BROWSER_CHECK',
      403
    );
  }

  const extractErrorMessage = (
    obj: Record<string, unknown> | null
  ): { code: string; message: string; details?: Record<string, unknown> } => {
    if (!obj) {
      return {
        code: `HTTP_${res.status}`,
        message:
          res.status >= 500
            ? 'Máy chủ đang bận xử lý trong giây lát. Bạn thử lại ngay nhé.'
            : 'Chưa kết nối được thao tác này. Bạn tải lại trang rồi thử lại nhé.',
      };
    }
    const topErr = obj.error as
      | { code?: string; message?: string; details?: Record<string, unknown> }
      | undefined;
    if (topErr && typeof topErr === 'object' && topErr.message) {
      return {
        code: topErr.code || 'APP_ERROR',
        message: String(topErr.message),
        details: topErr.details,
      };
    }
    const detail = obj.detail as
      | string
      | {
          code?: string;
          message?: string;
          details?: Record<string, unknown>;
          error?: { code?: string; message?: string; details?: Record<string, unknown> };
        }
      | undefined;
    if (typeof detail === 'string' && detail.trim()) {
      return { code: 'DETAIL_ERROR', message: detail.trim() };
    }
    if (detail && typeof detail === 'object') {
      if (detail.error?.message) {
        return {
          code: detail.error.code || 'API_ERROR',
          message: String(detail.error.message),
          details: detail.error.details,
        };
      }
      if (detail.message) {
        return {
          code: detail.code || 'API_ERROR',
          message: String(detail.message),
          details: detail.details,
        };
      }
    }
    if (typeof obj.messageVi === 'string' && obj.messageVi.trim()) {
      return { code: 'APP_NOTICE', message: obj.messageVi.trim() };
    }
    return {
      code: `HTTP_${res.status}`,
      message: 'Dữ liệu gửi đi chưa hoàn tất. Bạn kiểm tra lại thông tin rồi thử lại nhé.',
    };
  };

  if (!res.ok) {
    const errInfo = extractErrorMessage(parsedJson);
    throw new UserFacingError(errInfo.message, errInfo.code, res.status, errInfo.details);
  }

  if (parsedJson && 'success' in parsedJson && typeof parsedJson.success === 'boolean') {
    const env = parsedJson as unknown as ApiEnvelope<T>;
    if (!env.success) {
      const errInfo = extractErrorMessage(parsedJson);
      throw new UserFacingError(errInfo.message, errInfo.code, res.status, errInfo.details);
    }
    return env.data;
  }

  return (parsedJson ?? ({} as Record<string, unknown>)) as unknown as T;
}

let refreshInFlight: Promise<boolean> | null = null;

async function tryRefreshSession(refreshToken: string): Promise<boolean> {
  if (refreshInFlight) return refreshInFlight;
  refreshInFlight = (async () => {
    try {
      const res = await fetch(`${API_BASE}/api/v1/auth/refresh`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        credentials: 'include',
        body: JSON.stringify({ refreshToken }),
      });
      if (!res.ok) return false;
      const parsed = (await res.json()) as ApiEnvelope<StoredAuthSession>;
      if (!parsed.success || !parsed.data?.idToken) return false;
      saveStoredSession(parsed.data);
      return true;
    } catch {
      return false;
    } finally {
      refreshInFlight = null;
    }
  })();
  return refreshInFlight;
}

export const iosApi = {
  // ---------------- AUTH & ACCOUNT LIFECYCLE ----------------
  async fetchAuthProviders(): Promise<{ googleEnabled: boolean; googleClientId: string }> {
    return requestJson('/api/v1/auth/providers', {}, false);
  },

  async register(params: {
    email: string;
    password: string;
    alias: string;
    gradeBand: string;
    selectedSubjects?: string[];
  }): Promise<StoredAuthSession> {
    const data = await requestJson<StoredAuthSession>(
      '/api/v1/auth/register',
      { method: 'POST', body: JSON.stringify(params) },
      false
    );
    saveStoredSession(data);
    return data;
  },

  async login(params: { email: string; password: string }): Promise<StoredAuthSession> {
    const data = await requestJson<StoredAuthSession>(
      '/api/v1/auth/login',
      { method: 'POST', body: JSON.stringify(params) },
      false
    );
    saveStoredSession(data);
    return data;
  },

  async loginWithGoogle(params: { idToken: string; alias?: string }): Promise<StoredAuthSession> {
    const data = await requestJson<StoredAuthSession>(
      '/api/v1/auth/google',
      { method: 'POST', body: JSON.stringify(params) },
      false
    );
    saveStoredSession(data);
    return data;
  },

  async sendEmailVerification(): Promise<{
    sent: boolean;
    deliveredByEmail?: boolean;
    alreadyVerified?: boolean;
    email: string;
    expiresInSeconds?: number;
    instantVerifyCode?: string;
    devPreviewCode?: string;
    messageVi: string;
  }> {
    return requestJson('/api/v1/auth/email/send-verification', { method: 'POST' });
  },

  async verifyEmailCode(code: string): Promise<{
    emailVerified: boolean;
    user: StudentUser;
    messageVi: string;
  }> {
    const data = await requestJson<{
      emailVerified: boolean;
      user: StudentUser;
      messageVi: string;
    }>('/api/v1/auth/email/verify', {
      method: 'POST',
      body: JSON.stringify({ code }),
    });
    const cur = loadStoredSession();
    if (cur) {
      saveStoredSession({ ...cur, user: data.user });
    }
    return data;
  },

  async requestPasswordReset(email: string): Promise<{
    sent: boolean;
    email: string;
    devPreviewCode?: string;
    messageVi: string;
  }> {
    return requestJson(
      '/api/v1/auth/password/forgot',
      { method: 'POST', body: JSON.stringify({ email }) },
      false
    );
  },

  async resetPasswordWithCode(params: {
    email: string;
    code: string;
    newPassword: string;
  }): Promise<StoredAuthSession & { messageVi?: string }> {
    const data = await requestJson<StoredAuthSession & { messageVi?: string }>(
      '/api/v1/auth/password/reset',
      { method: 'POST', body: JSON.stringify(params) },
      false
    );
    saveStoredSession(data);
    return data;
  },

  async changePassword(params: {
    currentPassword: string;
    newPassword: string;
  }): Promise<{ changed: boolean; messageVi: string }> {
    return requestJson('/api/v1/auth/password/change', {
      method: 'POST',
      body: JSON.stringify(params),
    });
  },

  async logout(): Promise<void> {
    try {
      await requestJson('/api/v1/auth/logout', { method: 'POST' }, false);
    } catch {
      saveStoredSession(null);
      return;
    }
    saveStoredSession(null);
  },

  async deleteAccount(): Promise<void> {
    await requestJson('/v1/me', { method: 'DELETE' });
    saveStoredSession(null);
  },

  async fetchMe(): Promise<StudentUser> {
    const data = await requestJson<{ user: StudentUser }>('/api/v1/auth/me');
    const cur = loadStoredSession();
    if (cur) {
      saveStoredSession({ ...cur, user: data.user });
    }
    return data.user;
  },

  async fetchCoreProfile(): Promise<CoreUserProfile> {
    return requestJson<CoreUserProfile>('/v1/me');
  },

  async patchCoreProfile(params: {
    alias?: string;
    avatarId?: string;
    customAvatarUrl?: string;
    cafeHeroId?: string;
    confirmedPlan?: unknown;
    subjectLevels?: Record<string, string>;
    studyLevel?: string;
    gradeLevel?: string;
    selectedSubjects?: string[];
    goalLabel?: string;
    equippedTitleId?: string;
    equippedBadgeId?: string;
    liveConsentGranted?: boolean;
  }): Promise<CoreUserProfile> {
    const updated = await requestJson<CoreUserProfile>('/v1/me', {
      method: 'PATCH',
      body: JSON.stringify(params),
    });
    const cur = loadStoredSession();
    if (cur) {
      saveStoredSession({
        ...cur,
        user: {
          ...cur.user,
          alias: updated.alias || cur.user.alias,
          avatarId: updated.avatarId || cur.user.avatarId,
          customAvatarUrl:
            updated.customAvatarUrl !== undefined
              ? updated.customAvatarUrl
              : cur.user.customAvatarUrl,
          cafeHeroId: updated.cafeHeroId || cur.user.cafeHeroId,
          confirmedPlan:
            updated.confirmedPlan !== undefined
              ? updated.confirmedPlan
              : cur.user.confirmedPlan,
          studyLevel: updated.studyLevel || cur.user.studyLevel,
          goalLabel: updated.goalLabel || cur.user.goalLabel,
          gradeBand: updated.gradeLevel || cur.user.gradeBand,
          selectedSubjects:
            updated.selectedSubjects?.length > 0
              ? updated.selectedSubjects
              : cur.user.selectedSubjects,
        },
      });
    }
    return updated;
  },

  async recordConsent(scope: string, granted: boolean): Promise<void> {
    await requestJson('/v1/me/consent', {
      method: 'POST',
      body: JSON.stringify({ scope, granted, version: '2026-11' }),
    });
  },

  async createSafariHandoff(): Promise<{
    handoffCode: string;
    handoffToken: string;
    manifestPath: string;
    expiresAt: string;
  }> {
    return requestJson('/api/v1/auth/handoff', { method: 'POST' });
  },

  async redeemSafariHandoff(params: {
    code?: string;
    token?: string;
  }): Promise<StoredAuthSession> {
    const data = await requestJson<StoredAuthSession>(
      '/api/v1/auth/handoff/redeem',
      { method: 'POST', body: JSON.stringify(params) },
      false
    );
    saveStoredSession(data);
    return data;
  },

  // ---------------- CURRICULUM & TIMETABLE ----------------
  async fetchCurriculumMemory(): Promise<{
    gradeLevel: string;
    schoolWeek: number;
    items: CurriculumMemoryItem[];
  }> {
    const raw = await requestJson<{
      gradeLevel?: string;
      schoolWeek?: number;
      items?: CurriculumMemoryItem[];
    }>('/v1/curriculum/memory');
    return {
      gradeLevel: String(raw.gradeLevel || 'Lớp 12'),
      schoolWeek: Number(raw.schoolWeek ?? 1),
      items: Array.isArray(raw.items) ? raw.items : [],
    };
  },

  async patchCurriculumMemory(
    subjectCode: string,
    params: { currentWeek?: number; currentChapter?: string; currentTopic?: string }
  ): Promise<CurriculumMemoryItem> {
    return requestJson<CurriculumMemoryItem>(
      `/v1/curriculum/memory/${encodeURIComponent(subjectCode)}`,
      {
        method: 'PATCH',
        body: JSON.stringify(params),
      }
    );
  },

  async fetchTimetable(): Promise<TimetableSlotItem[]> {
    const raw = await requestJson<{ slots?: TimetableSlotItem[] }>('/v1/timetable');
    return Array.isArray(raw.slots) ? raw.slots : [];
  },

  async saveTimetable(slots: TimetableSlotItem[]): Promise<TimetableSlotItem[]> {
    const raw = await requestJson<{ slots?: TimetableSlotItem[] }>('/v1/timetable', {
      method: 'PUT',
      body: JSON.stringify({ slots }),
    });
    return Array.isArray(raw.slots) ? raw.slots : slots;
  },

  async parseTimetableImage(params: {
    imageBase64: string;
    mimeType: string;
  }): Promise<{ slots: TimetableSlotItem[]; noteVi?: string }> {
    const raw = await requestJson<{ slots?: TimetableSlotItem[]; noteVi?: string }>(
      '/v1/timetable/parse-image',
      { method: 'POST', body: JSON.stringify(params) }
    );
    return {
      slots: Array.isArray(raw.slots) ? raw.slots : [],
      noteVi: raw.noteVi,
    };
  },

  // ---------------- HUB & ALARMS ----------------
  async fetchHub(): Promise<HubData> {
    return requestJson<HubData>('/api/v1/hub');
  },

  async createAlarm(
    params: {
      localTime: string;
      weekdays: number[];
      enabled: boolean;
      label: string;
      subjectCode: string;
      challengeMode?: AlarmChallengeMode;
      snoozeMinutes?: number | null;
    },
    idempotencyKey: string
  ): Promise<AlarmItem> {
    return requestJson<AlarmItem>('/api/v1/alarms', {
      method: 'POST',
      headers: { 'Idempotency-Key': idempotencyKey },
      body: JSON.stringify(params),
    });
  },

  async updateAlarm(
    alarmId: string,
    params: {
      localTime: string;
      weekdays: number[];
      enabled: boolean;
      label: string;
      subjectCode?: string;
      challengeMode?: AlarmChallengeMode;
      snoozeMinutes?: number | null;
    }
  ): Promise<AlarmItem> {
    return requestJson<AlarmItem>(`/api/v1/alarms/${encodeURIComponent(alarmId)}`, {
      method: 'PATCH',
      body: JSON.stringify(params),
    });
  },

  async deleteAlarm(alarmId: string): Promise<void> {
    await requestJson(`/api/v1/alarms/${encodeURIComponent(alarmId)}`, {
      method: 'DELETE',
    });
  },

  async setAlarmIosStatus(alarmId: string, status: IosSyncStatus): Promise<AlarmItem> {
    return requestJson<AlarmItem>(`/api/v1/alarms/${encodeURIComponent(alarmId)}/ios-status`, {
      method: 'POST',
      body: JSON.stringify({ status }),
    });
  },

  getAlarmIcsHref(alarmId: string): string {
    const tok = loadStoredSession()?.idToken || '';
    const qs = tok ? `?token=${encodeURIComponent(tok)}` : '';
    return `${API_BASE}/api/v1/alarms/${encodeURIComponent(alarmId)}/calendar.ics${qs}`;
  },

  async saveSharedIcloudShortcutLink(params: {
    icloudUrl: string;
    shortcutKey?: string;
  }): Promise<{ icloudUrl: string; links: Record<string, string>; messageVi: string }> {
    return requestJson('/api/v1/shortcuts/icloud-link', {
      method: 'POST',
      body: JSON.stringify(params),
    });
  },

  // ---------------- WALLET & TICKETS ----------------
  async fetchSharedWallet(): Promise<SharedWalletSnapshot> {
    const raw = await requestJson<Record<string, unknown>>('/v1/wallet');
    return parseWalletWire(raw);
  },

  async buyWalletItem(
    itemType: 'streak_shield' | 'break_ticket' | 'cafe_item',
    idempotencyKey: string,
    extra?: { payWith?: 'coins' | 'stars'; costOverride?: number; itemName?: string }
  ): Promise<SharedWalletSnapshot> {
    const raw = await requestJson<{ wallet?: Record<string, unknown> }>('/v1/wallet/buy-item', {
      method: 'POST',
      headers: { 'Idempotency-Key': idempotencyKey },
      body: JSON.stringify({
        itemType,
        payWith: extra?.payWith || 'coins',
        costOverride: extra?.costOverride,
        itemName: extra?.itemName,
        idempotencyKey,
      }),
    });
    return parseWalletWire(raw.wallet || (raw as unknown as Record<string, unknown>));
  },

  async useBreakTicket(params: {
    sessionId?: string;
    useCoinsDirectly?: boolean;
    idempotencyKey: string;
  }): Promise<SharedWalletSnapshot> {
    const raw = await requestJson<{ wallet?: Record<string, unknown> }>(
      '/v1/wallet/use-break-ticket',
      {
        method: 'POST',
        headers: { 'Idempotency-Key': params.idempotencyKey },
        body: JSON.stringify({
          sessionId: params.sessionId,
          useCoinsDirectly: Boolean(params.useCoinsDirectly),
          idempotencyKey: params.idempotencyKey,
        }),
      }
    );
    return parseWalletWire(raw.wallet || (raw as unknown as Record<string, unknown>));
  },

  async earnWalletReward(params: {
    sourceType: 'burn_clock' | 'boss_victory' | 'group_study';
    sourceId: string;
    durationMinutes?: number;
    idempotencyKey: string;
  }): Promise<{ earnedCoins: number; wallet: SharedWalletSnapshot }> {
    const raw = await requestJson<{
      earnedCoins?: number;
      wallet?: Record<string, unknown>;
    }>('/v1/wallet/earn', {
      method: 'POST',
      headers: { 'Idempotency-Key': params.idempotencyKey },
      body: JSON.stringify({
        sourceType: params.sourceType,
        sourceId: params.sourceId,
        durationMinutes: params.durationMinutes ?? 15,
        idempotencyKey: params.idempotencyKey,
      }),
    });
    return {
      earnedCoins: Number(raw.earnedCoins ?? 0),
      wallet: parseWalletWire(raw.wallet || {}),
    };
  },

  // ---------------- WAKE CHALLENGE & FOCUS SHIFT ----------------
  async fetchWakeChallenge(alarmId: string, subjectCode?: string): Promise<{
    alarmId: string;
    localDate: string;
    question: ChallengeQuestion;
    backupQuestions: ChallengeQuestion[];
    activeMatrix?: {
      matrixId: string;
      titleVi: string;
      scope: string;
      subjectCode: string;
      topicTitleVi: string;
    } | null;
  }> {
    const qs = new URLSearchParams({ alarmId });
    if (subjectCode) qs.set('subjectCode', subjectCode);
    return requestJson(`/api/v1/challenges/wake?${qs.toString()}`);
  },

  async refreshOfflineDeck(): Promise<void> {
    try {
      const res = await requestJson<{ items: ChallengeQuestion[] }>(
        '/api/v1/challenges/offline-deck'
      );
      if (Array.isArray(res.items) && res.items.length > 0) {
        saveOfflineDeck(res.items);
      }
    } catch {
      return;
    }
  },

  async submitChallenge(
    params: {
      alarmId: string;
      questionId: string;
      clientAttemptId: string;
      chosenOptionIndex?: number;
      trueFalseChoices?: boolean[];
      shortAnswerText?: string;
    },
    idempotencyKey: string
  ): Promise<{
    isCorrect: boolean;
    completed: boolean;
    wrongAttempts?: number;
    messageVi: string;
    hintVi?: string | null;
    explanationVi?: string;
    xpAwarded?: number;
    coinsAwarded?: number;
    canSkipZeroReward?: boolean;
  }> {
    return requestJson('/api/v1/challenges/submit', {
      method: 'POST',
      headers: { 'Idempotency-Key': idempotencyKey },
      body: JSON.stringify(params),
    });
  },

  async flushOfflineOutbox(): Promise<number> {
    const pending: PendingOfflineCompletion[] = loadPendingOutbox();
    let flushed = 0;
    for (const item of pending) {
      try {
        await iosApi.submitChallenge(
          {
            alarmId: item.alarmId,
            questionId: item.questionId,
            clientAttemptId: item.clientAttemptId,
            chosenOptionIndex: item.chosenOptionIndex,
            trueFalseChoices: item.trueFalseChoices,
            shortAnswerText: item.shortAnswerText,
          },
          item.idempotencyKey
        );
        removePendingCompletion(item.idempotencyKey);
        flushed += 1;
      } catch {
        break;
      }
    }
    return flushed;
  },

  async startFocusShift(params: {
    subjectCode: string;
    topicId: string;
    topicLabelVi?: string;
    plannedMinutes: number;
  }): Promise<ActiveFocusShift> {
    return requestJson('/api/v1/focus-shifts/start', {
      method: 'POST',
      body: JSON.stringify(params),
    });
  },

  async openFocusShiftCheckout(shiftId: string): Promise<{
    shift: ActiveFocusShift;
    checkoutWindowSeconds: number;
    remainingSeconds: number;
    questions: ChallengeQuestion[];
  }> {
    return requestJson(`/api/v1/focus-shifts/${encodeURIComponent(shiftId)}/open-checkout`, {
      method: 'POST',
    });
  },

  async submitFocusShiftCheckout(
    shiftId: string,
    params: {
      elapsedSeconds: number;
      answers: Array<{
        questionId: string;
        chosenOptionIndex?: number;
        trueFalseChoices?: boolean[];
        shortAnswerText?: string;
      }>;
    },
    idempotencyKey: string
  ): Promise<{
    shiftId: string;
    timedOut: boolean;
    correctCount: number;
    totalQuestions: number;
    awardedMinutes: number;
    awardedCoins: number;
    walletCoins: number;
    wrongQuestionIds: string[];
    messageVi: string;
  }> {
    return requestJson(`/api/v1/focus-shifts/${encodeURIComponent(shiftId)}/submit`, {
      method: 'POST',
      headers: { 'Idempotency-Key': idempotencyKey },
      body: JSON.stringify(params),
    });
  },

  // ---------------- EXAMS, LEARNING LEDGER & AI TUTOR ----------------
  async generateAiPracticeExam(params: {
    subjectCode: string;
    gradeLevel: string;
    topicId?: string;
    questionCount?: number;
    timedExam?: boolean;
    pacingScope?: 'auto' | 'hk1' | 'hk2' | 'full_year';
    weakTopics?: string[];
    excludeQuestionIds?: string[];
  }): Promise<{ questions: GeneratedExamQuestion[]; aiQuota?: AiQuotaStatus; examEndsAt?: string }> {
    const formatStepExplanation = (rawVal: unknown): string => {
      const source = Array.isArray(rawVal) ? rawVal : [rawVal];
      const out: string[] = [];
      for (const entry of source) {
        const s = String(entry || '')
          .trim()
          .replace(/([.!?;])\s*,?\s*(?=Bước\s*\d+\s*[:.)])/gi, '$1\n')
          .replace(/\s+\|\s+(?=(?:Mệnh\s*đề\s*)?[a-d]\)|Bước\s*\d+)/gi, '\n')
          .replace(/([.!?])\s+(?=[a-d]\)\s*(?:Đúng|Sai|\[))/gi, '$1\n');
        for (const ln of s.split(/\r?\n/)) {
          const c = ln.trim().replace(/^,\s*/, '');
          if (c) out.push(c);
        }
      }
      return out.join('\n');
    };

    const normalizeExamQuestions = (
      items?: Array<Record<string, unknown>>
    ): GeneratedExamQuestion[] => {
      if (!Array.isArray(items)) return [];
      return items.map((item, idx) => {
        const rawId = String(item.id || item.questionId || `exam_q_${idx + 1}`);
        const sol =
          item.solution && typeof item.solution === 'object'
            ? (item.solution as Record<string, unknown>)
            : undefined;
        const shortAns =
          item.shortAnswer && typeof item.shortAnswer === 'object'
            ? (item.shortAnswer as Record<string, unknown>)
            : undefined;
        const diagSpec =
          item.diagramSpec && typeof item.diagramSpec === 'object'
            ? (item.diagramSpec as GeneratedExamQuestion['diagramSpec'])
            : null;
        return {
          ...(item as unknown as GeneratedExamQuestion),
          id: rawId,
          questionId: rawId,
          subject: String(item.subject || params.subjectCode || 'TOAN'),
          grade: String(item.grade || params.gradeLevel || 'Lớp 12'),
          topic: String(item.topic || params.topicId || 'tong_hop'),
          topicTitleVi: String(item.topicTitleVi || 'Chuyên đề trọng tâm'),
          questionFormat: String(item.questionFormat || 'MULTIPLE_CHOICE'),
          diagramSpec: diagSpec,
          stem: String(item.stem || ''),
          options: Array.isArray(item.options) ? item.options.map(String) : undefined,
          correctIndex:
            typeof item.correctIndex === 'number' ? item.correctIndex : undefined,
          shortAnswer: shortAns
            ? {
                canonical: String(shortAns.canonical || shortAns.value || ''),
                acceptedAnswers: Array.isArray(shortAns.acceptedAnswers)
                  ? shortAns.acceptedAnswers.map(String)
                  : Array.isArray(shortAns.acceptedVariants)
                    ? shortAns.acceptedVariants.map(String)
                    : undefined,
              }
            : undefined,
          solution: sol
            ? {
                stepByStepSolutionVi: formatStepExplanation(
                  sol.stepByStepSolutionVi || sol.stepByStepVi || sol.explanationVi || ''
                ),
                correctAnswerVi: String(sol.correctAnswerVi || ''),
                keyFormulaVi: String(sol.keyFormulaVi || ''),
              }
            : undefined,
        };
      });
    };

    const bodyPayload = {
      subjectCode: params.subjectCode,
      gradeLevel: params.gradeLevel,
      topicId: params.topicId || '',
      questionCount: params.questionCount ?? 12,
      weakTopics: params.weakTopics || [],
      preferLiveGemini: true,
      adaptiveMode: 'transition',
      pacingScope: params.pacingScope || 'auto',
      excludeQuestionIds: params.excludeQuestionIds || [],
      timedExam: Boolean(params.timedExam),
      includeSolutionForPractice: !params.timedExam,
    };
    const session = loadStoredSession();
    const endpoint =
      session?.idToken && session.idToken !== 'local_guest_alarm_only'
        ? '/v1/exams/generate'
        : '/v1/exams/generate-practice';
    try {
      const raw = await requestJson<{
        questions?: Array<Record<string, unknown>>;
        aiQuota?: AiQuotaStatus;
        examEndsAt?: string;
      }>(endpoint, {
        method: 'POST',
        body: JSON.stringify(bodyPayload),
      });
      const norm = normalizeExamQuestions(raw.questions);
      if (norm.length > 0) {
        return { questions: norm, aiQuota: raw.aiQuota, examEndsAt: raw.examEndsAt };
      }
    } catch (err) {
      if (
        err instanceof UserFacingError &&
        [
          'AI_QUOTA_BACKED_UP',
          'REVIEWED_EXAM_NOT_READY',
          'FULL_YEAR_REQUIRED',
          'AUTH_REQUIRED',
          'INVALID_EXAM_REQUEST',
          'AMBIGUOUS_OPTIONS',
          'QUESTION_NOT_APPROVED',
        ].includes(err.code)
      ) {
        throw err;
      }
      if (endpoint === '/v1/exams/generate-practice') {
        throw new UserFacingError('Chưa tạo được bộ đề lúc này. Bạn thử lại ngay nhé.');
      }
    }
    const fallback = await requestJson<{ questions?: Array<Record<string, unknown>> }>(
      '/v1/exams/generate-practice',
      {
        method: 'POST',
        body: JSON.stringify(bodyPayload),
      }
    );
    return {
      questions: normalizeExamQuestions(fallback.questions),
    };
  },

  async gradeAiPracticeExam(params: {
    submissions: Array<{
      questionId: string;
      chosenOptionIndex?: number;
      trueFalseChoices?: Array<boolean | null>;
      shortAnswerText?: string;
      handwrittenImageBase64?: string;
      handwrittenMimeType?: string;
      elapsedMs: number;
      reasoningNote?: string;
    }>;
    blurCount: number;
    totalElapsedMs: number;
  }): Promise<{
    totalQuestions: number;
    correctCount: number;
    wrongCount: number;
    scaledTenPointScore: number;
    effectivenessDelta?: {
      preMasteryPercent?: number;
      postMasteryPercent?: number;
      deltaPercent?: number;
    };
    reviews: ExamReviewItem[];
  }> {
    const raw = await requestJson<Record<string, unknown>>('/v1/exams/grade-and-review', {
      method: 'POST',
      body: JSON.stringify(params),
    });
    const rawReviews = Array.isArray(raw.reviews)
      ? (raw.reviews as Array<Record<string, unknown>>)
      : [];
    const effRaw =
      raw.effectivenessDelta && typeof raw.effectivenessDelta === 'object'
        ? (raw.effectivenessDelta as Record<string, unknown>)
        : undefined;
    return {
      totalQuestions: Number(raw.totalQuestions ?? rawReviews.length),
      correctCount: Number(raw.correctCount ?? 0),
      wrongCount: Number(raw.wrongCount ?? 0),
      scaledTenPointScore: Number(raw.scaledTenPointScore ?? 0),
      effectivenessDelta: effRaw
        ? {
            preMasteryPercent: Number(effRaw.preMastery ?? effRaw.preMasteryPercent ?? 0),
            postMasteryPercent: Number(effRaw.postMastery ?? effRaw.postMasteryPercent ?? 0),
            deltaPercent: Number(effRaw.delta ?? effRaw.deltaPercent ?? 0),
          }
        : undefined,
      reviews: rawReviews.map((r, i) => {
        const rawStepsSource =
          Array.isArray(r.stepByStepSolutionVi) && r.stepByStepSolutionVi.length > 0
            ? r.stepByStepSolutionVi
            : r.explanationVi || r.stepByStepSolutionVi || '';
        const stepLines: string[] = [];
        for (const item of Array.isArray(rawStepsSource) ? rawStepsSource : [rawStepsSource]) {
          const s = String(item || '')
            .trim()
            .replace(/([.!?;])\s*,?\s*(?=Bước\s*\d+\s*[:.)])/gi, '$1\n')
            .replace(/\s+\|\s+(?=(?:Mệnh\s*đề\s*)?[a-d]\)|Bước\s*\d+)/gi, '\n')
            .replace(/([.!?])\s+(?=[a-d]\)\s*(?:Đúng|Sai|\[))/gi, '$1\n');
          for (const ln of s.split(/\r?\n/)) {
            const c = ln.trim().replace(/^,\s*/, '');
            if (c) stepLines.push(c);
          }
        }
        const stmtRevs = Array.isArray(r.statementReviews)
          ? (r.statementReviews as Array<Record<string, unknown>>).map((sr, sIdx) => ({
              key: String(sr.key || ['a', 'b', 'c', 'd'][sIdx] || 'a'),
              textVi: String(sr.textVi || ''),
              studentChoice: typeof sr.studentChoice === 'boolean' ? sr.studentChoice : null,
              correctChoice: Boolean(sr.correctChoice),
              isCorrect: Boolean(sr.isCorrect),
              explanationVi: String(sr.explanationVi || ''),
            }))
          : undefined;
        return {
          questionId: String(r.questionId || params.submissions[i]?.questionId || ''),
          isCorrect: Boolean(r.isCorrect),
          earnedPoints: Number(r.earnedPoints ?? (r.isCorrect ? 0.25 : 0)),
          maxPoints: Number(r.maxPoints ?? 0.25),
          studentAnswerDisplayVi: r.studentAnswerVi ? String(r.studentAnswerVi) : undefined,
          correctAnswerDisplayVi: String(
            r.correctAnswerDisplayVi || r.correctAnswerVi || ''
          ),
          explanationVi: stepLines.join('\n'),
          stepLines,
          statementReviews: stmtRevs,
          keyFormulaVi: r.keyFormulaVi ? String(r.keyFormulaVi) : undefined,
          whereWentWrongVi: r.whereWentWrongVi
            ? String(r.whereWentWrongVi).replace(/\s+\|\s+/g, '\n')
            : undefined,
          howToFixVi: r.howToFixVi
            ? String(r.howToFixVi)
            : r.howToFixApproachVi
              ? String(r.howToFixApproachVi)
              : undefined,
          stem: r.stem ? String(r.stem) : undefined,
          topicTitleVi: r.topicTitleVi ? String(r.topicTitleVi) : undefined,
        };
      }),
    };
  },

  async recordLearningAttempt(params: {
    questionId: string;
    subjectCode: string;
    gradeBand: string;
    topicId: string;
    topicTitleVi: string;
    isCorrect: boolean;
    focusMinutesDelta?: number;
  }): Promise<void> {
    await requestJson('/v1/learning/record-attempt', {
      method: 'POST',
      body: JSON.stringify({
        questionId: params.questionId,
        subjectCode: params.subjectCode,
        gradeBand: params.gradeBand,
        topicId: params.topicId || 'tong_hop',
        topicTitleVi: params.topicTitleVi || 'Ôn tập chuyên đề',
        isCorrect: params.isCorrect,
        focusMinutesDelta: params.focusMinutesDelta ?? 0,
      }),
    });
  },

  async fetchSubjectLearningProfile(
    subjectCode: string,
    gradeLevel: string
  ): Promise<{
    masteryPercent: number;
    attemptsCount: number;
    correctCount: number;
    weakTopics: string[];
    strongTopics: string[];
  }> {
    const raw = await requestJson<Record<string, unknown>>(
      `/v1/learning/subject-profile?subject=${encodeURIComponent(subjectCode)}&grade=${encodeURIComponent(gradeLevel)}`
    );
    return {
      masteryPercent: Number(raw.masteryPercent ?? raw.masteryScore ?? 0),
      attemptsCount: Number(raw.attemptsCount ?? raw.totalAttempts ?? 0),
      correctCount: Number(raw.correctCount ?? 0),
      weakTopics: Array.isArray(raw.weakTopics) ? raw.weakTopics.map(String) : [],
      strongTopics: Array.isArray(raw.strongTopics) ? raw.strongTopics.map(String) : [],
    };
  },

  async fetchLearningSummary(): Promise<{
    totalQuestions: number;
    accuracyPercent: number;
    focusMinutes: number;
    resolvedMistakes: number;
    topics: Array<{ topicTitleVi: string; subjectCode: string; accuracyPercent: number; attempts: number }>;
  }> {
    const raw = await requestJson<Record<string, unknown>>('/v1/learning/summary');
    const topicsRaw = Array.isArray(raw.topics)
      ? (raw.topics as Array<Record<string, unknown>>)
      : [];
    return {
      totalQuestions: Number(raw.totalQuestions ?? raw.totalAttempts ?? 0),
      accuracyPercent: Number(raw.accuracyPercent ?? 0),
      focusMinutes: Number(raw.focusMinutes ?? raw.totalFocusMinutes ?? 0),
      resolvedMistakes: Number(raw.resolvedMistakes ?? 0),
      topics: topicsRaw.map((t) => ({
        topicTitleVi: String(t.topicTitleVi || t.topicId || 'Chuyên đề'),
        subjectCode: String(t.subjectCode || 'TOAN'),
        accuracyPercent: Number(t.accuracyPercent ?? 0),
        attempts: Number(t.attempts ?? t.attemptsCount ?? 0),
      })),
    };
  },

  async askAiStudyTutor(params: {
    clientSessionId: string;
    subjectCode: string;
    gradeLevel: string;
    taskTitle: string;
    questionText: string;
    recentTurns: Array<{ role: 'student' | 'assistant'; text: string }>;
  }): Promise<{
    messageVi: string;
    nextQuestionVi: string;
    aiQuota?: AiQuotaStatus;
  }> {
    const formattedTurns = params.recentTurns
      .filter((t) => t.text.trim().length > 0)
      .slice(-6)
      .map((t) => ({
        role: t.role === 'student' ? 'user' : 'assistant',
        contentVi: t.text.trim().slice(0, 400),
      }));
    const raw = await requestJson<{
      message_vi?: string;
      messageVi?: string;
      next_question_vi?: string;
      nextQuestionVi?: string;
      aiQuota?: AiQuotaStatus;
    }>('/v1/study/help', {
      method: 'POST',
      body: JSON.stringify({
        clientSessionId: params.clientSessionId,
        subject: params.subjectCode,
        grade: params.gradeLevel,
        task: params.taskTitle,
        questionText: params.questionText,
        recentTurns: formattedTurns,
      }),
    });
    return {
      messageVi:
        raw.messageVi || raw.message_vi || 'Bạn viết lại bước đang làm để mình gỡ cùng nhé.',
      nextQuestionVi: raw.nextQuestionVi || raw.next_question_vi || '',
      aiQuota: raw.aiQuota,
    };
  },

  async createStudySpeechSession(params: {
    clientSessionId: string;
    subjectCode: string;
    taskTitle: string;
  }): Promise<string> {
    const raw = await requestJson<{ sessionId?: string; id?: string }>('/v1/study/sessions', {
      method: 'POST',
      headers: { 'Idempotency-Key': params.clientSessionId },
      body: JSON.stringify({
        clientSessionId: params.clientSessionId,
        taskTitle: params.taskTitle,
        subjectCode: params.subjectCode,
        targetMinutes: 25,
        focusLevel: 'normal',
        roomMode: 'solo',
        cadence: 'pomodoro_25_5',
        startedAt: new Date().toISOString(),
      }),
    });
    return raw.sessionId || raw.id || params.clientSessionId;
  },

  async synthesizeStudySpeech(params: {
    sessionId: string;
    text: string;
    nonceUuid: string;
  }): Promise<{ audioBase64: string; mimeType: string }> {
    return requestJson(`/v1/study/sessions/${encodeURIComponent(params.sessionId)}/speech`, {
      method: 'POST',
      headers: { 'Idempotency-Key': params.nonceUuid },
      body: JSON.stringify({
        text: params.text.slice(0, 580),
        consentGranted: true,
      }),
    });
  },

  // ---------------- CAFE NPC, CHANNELS & FRIENDLY PVP ----------------
  async fetchCafeNpcs(): Promise<CafeNpcPublicItem[]> {
    const raw = await requestJson<{ npcs?: Array<Record<string, unknown>> }>('/v1/cafe/npcs');
    if (!Array.isArray(raw.npcs)) return [];
    return raw.npcs.map((n) => ({
      npcId: String(n.npcId || n.id || ''),
      name: String(n.name || n.displayNameVi || ''),
      roleVi: String(n.roleVi || n.titleVi || 'Cố vấn học tập'),
      subjectCode: n.subjectCode ? String(n.subjectCode) : null,
      greetingVi: n.greetingVi ? String(n.greetingVi) : undefined,
    }));
  },

  async askCafeNpc(params: {
    npcId: string;
    subjectCode?: string;
    gradeLevel?: string;
    questionText: string;
    includeAudio?: boolean;
    recentTurns?: Array<{ role: 'user' | 'npc'; contentVi: string }>;
  }): Promise<{
    npcId: string;
    npcName: string;
    replyTextVi: string;
    vietsubLines: string[];
    followUpHintVi: string;
    audioWavBase64?: string | null;
    aiQuota?: AiQuotaStatus | null;
  }> {
    const raw = await requestJson<Record<string, unknown>>('/v1/cafe/npc/ask', {
      method: 'POST',
      body: JSON.stringify({
        npcId: params.npcId,
        subjectCode: params.subjectCode || 'TOAN',
        gradeLevel: params.gradeLevel || 'Lớp 12',
        questionText: params.questionText,
        includeAudio: Boolean(params.includeAudio),
        recentTurns: (params.recentTurns || []).slice(-6),
      }),
    });
    return {
      npcId: String(raw.npcId || params.npcId),
      npcName: String(raw.npcName || 'Cố vấn'),
      replyTextVi: String(raw.replyTextVi || ''),
      vietsubLines: Array.isArray(raw.vietsubLines) ? raw.vietsubLines.map((x) => String(x)) : [],
      followUpHintVi: String(raw.followUpHintVi || ''),
      audioWavBase64: (raw.audioWavBase64 as string | null | undefined) ?? null,
      aiQuota: (raw.aiQuota as AiQuotaStatus | null | undefined) ?? null,
    };
  },

  async fetchAiQuotaStatus(): Promise<AiQuotaStatus> {
    return requestJson<AiQuotaStatus>('/v1/ai/quota-status');
  },

  async upsertAiWorkBackup(params: {
    clientBackupId: string;
    taskType: 'exam_draft' | 'exam_generate' | 'tutor_ask' | 'cafe_npc_ask' | 'study_plan';
    subjectCode: string;
    titleVi: string;
    payload: Record<string, unknown>;
    status?: 'saved' | 'pending_resume';
    reason?: 'near_limit' | 'exhausted' | 'manual_safe';
  }): Promise<{ backup: AiWorkBackupItem; quotaStatus: AiQuotaStatus }> {
    return requestJson<{ backup: AiWorkBackupItem; quotaStatus: AiQuotaStatus }>('/v1/ai/backups', {
      method: 'POST',
      body: JSON.stringify({
        clientBackupId: params.clientBackupId,
        taskType: params.taskType,
        subjectCode: params.subjectCode,
        titleVi: params.titleVi,
        payload: params.payload,
        status: params.status || 'saved',
        reason: params.reason || 'near_limit',
      }),
    });
  },

  async resumeAiWorkBackup(backupId: string): Promise<{
    resumed: boolean;
    status: string;
    taskType?: string;
    retryAfterSeconds?: number;
    result?: Record<string, unknown>;
    restoredPayload?: Record<string, unknown>;
    backup: AiWorkBackupItem;
    quotaStatus: AiQuotaStatus;
  }> {
    return requestJson(`/v1/ai/backups/${encodeURIComponent(backupId)}/resume`, {
      method: 'POST',
      body: JSON.stringify({}),
    });
  },

  async deleteAiWorkBackup(backupId: string): Promise<void> {
    await requestJson(`/v1/ai/backups/${encodeURIComponent(backupId)}`, {
      method: 'DELETE',
    });
  },

  async fetchCafeChannels(): Promise<CafeWorldChannelItem[]> {
    const raw = await requestJson<{ channels?: Array<Record<string, unknown>> }>(
      '/v1/cafe/channels'
    );
    if (!Array.isArray(raw.channels)) return [];
    return raw.channels.map((ch) => ({
      channelId: String(ch.channelId || ch.id || ''),
      labelVi: String(ch.labelVi || ch.titleVi || ch.channelId || 'Kênh Quán'),
      onlineCount: Number(ch.onlineCount ?? ch.peerCount ?? 0),
      capacity: Number(ch.capacity ?? 24),
      friendCount: Number(ch.friendCount ?? 0),
    }));
  },

  async createFriendlyPvpMatch(params: {
    formatMode: '1v1' | '2v2' | '3v3';
    subjectCode: string;
    gradeLevel: string;
    heroId: string;
    autoFillBots: boolean;
  }): Promise<FriendlyPvpMatchWire> {
    return requestJson<FriendlyPvpMatchWire>('/v1/rpg/team-pvp/matches', {
      method: 'POST',
      body: JSON.stringify(params),
    });
  },

  async getFriendlyPvpMatch(matchIdOrCode: string): Promise<FriendlyPvpMatchWire> {
    return requestJson<FriendlyPvpMatchWire>(
      `/v1/rpg/team-pvp/matches/${encodeURIComponent(matchIdOrCode)}`
    );
  },

  async joinFriendlyPvpMatch(
    matchIdOrCode: string,
    params: { heroId: string; preferredTeam?: 'ALPHA' | 'OMEGA' }
  ): Promise<FriendlyPvpMatchWire> {
    return requestJson<FriendlyPvpMatchWire>(
      `/v1/rpg/team-pvp/matches/${encodeURIComponent(matchIdOrCode)}/join`,
      {
        method: 'POST',
        body: JSON.stringify({
          heroId: params.heroId,
          preferredTeam: params.preferredTeam,
          isReady: true,
        }),
      }
    );
  },

  async startFriendlyPvpMatch(matchIdOrCode: string): Promise<FriendlyPvpMatchWire> {
    return requestJson<FriendlyPvpMatchWire>(
      `/v1/rpg/team-pvp/matches/${encodeURIComponent(matchIdOrCode)}/start`,
      {
        method: 'POST',
        body: JSON.stringify({ preferLiveGemini: true }),
      }
    );
  },

  async submitFriendlyPvpAnswer(
    matchIdOrCode: string,
    params: {
      questionIndex: number;
      selectedIndex?: number;
      tfChoices?: boolean[];
      shortAnswerText?: string;
      elapsedMs: number;
    }
  ): Promise<{
    isCorrect?: boolean;
    earnedScore?: number;
    gradeNoteVi?: string;
    match?: FriendlyPvpMatchWire;
  }> {
    return requestJson(
      `/v1/rpg/team-pvp/matches/${encodeURIComponent(matchIdOrCode)}/submit`,
      {
        method: 'POST',
        body: JSON.stringify(params),
      }
    );
  },

  // ---------------- STUDY ROOMS (/v1/study-rooms/*) ----------------
  async listPublicStudyRooms(params?: {
    gradeLevel?: string;
    subjectCode?: string;
  }): Promise<StudyRoomLiveState[]> {
    const qs = new URLSearchParams();
    if (params?.gradeLevel) qs.set('gradeLevel', params.gradeLevel);
    if (params?.subjectCode) qs.set('subjectCode', params.subjectCode);
    const suffix = qs.toString() ? `?${qs.toString()}` : '';
    const raw = await requestJson<{ rooms?: Array<Record<string, unknown>> }>(
      `/v1/study-rooms/public${suffix}`
    );
    return Array.isArray(raw.rooms) ? raw.rooms.map(mapRoomWire) : [];
  },

  async aiMatchStudyRooms(params: {
    subjectCode?: string;
    gradeLevel?: string;
    targetLevel?: string;
  }): Promise<{ rooms: StudyRoomLiveState[] }> {
    const raw = await requestJson<{
      rooms?: Array<Record<string, unknown>>;
      recommendedRooms?: Array<Record<string, unknown>>;
    }>('/v1/study-rooms/ai-match', {
      method: 'POST',
      body: JSON.stringify(params),
    });
    const arr = raw.rooms || raw.recommendedRooms || [];
    return { rooms: Array.isArray(arr) ? arr.map(mapRoomWire) : [] };
  },

  async createStudyRoom(params: {
    title: string;
    subjectCode: string;
    gradeLevel: string;
    targetLevel?: string;
    visibility: 'public' | 'invite_only';
    maxMembers: number;
    aiCompanionEnabled: boolean;
  }): Promise<StudyRoomLiveState> {
    const raw = await requestJson<Record<string, unknown>>('/v1/study-rooms', {
      method: 'POST',
      body: JSON.stringify({
        title: params.title,
        subjectCode: params.subjectCode,
        gradeLevel: params.gradeLevel,
        targetLevel: params.targetLevel || 'basic',
        visibility: params.visibility,
        maxMembers: params.maxMembers,
        aiCompanionEnabled: params.aiCompanionEnabled,
        ttlMinutes: 240,
      }),
    });
    return mapRoomWire(raw);
  },

  async fetchStudyRoom(roomId: string): Promise<StudyRoomLiveState> {
    const raw = await requestJson<Record<string, unknown>>(
      `/v1/study-rooms/${encodeURIComponent(roomId)}`
    );
    return mapRoomWire(raw);
  },

  async joinStudyRoom(
    roomId: string,
    params?: { roomCode?: string; statusNote?: string }
  ): Promise<StudyRoomLiveState> {
    const raw = await requestJson<Record<string, unknown>>(
      `/v1/study-rooms/${encodeURIComponent(roomId)}/join`,
      {
        method: 'POST',
        body: JSON.stringify({
          roomCode: params?.roomCode,
          micEnabled: false,
          camEnabled: false,
          statusNote: params?.statusNote || 'Đang tập trung',
        }),
      }
    );
    return mapRoomWire(raw);
  },

  async redeemStudyRoomInvite(inviteToken: string): Promise<StudyRoomLiveState> {
    const raw = await requestJson<Record<string, unknown>>('/v1/study-rooms/invites/redeem', {
      method: 'POST',
      body: JSON.stringify({
        inviteToken,
        statusNote: 'Đang tập trung',
      }),
    });
    return mapRoomWire(raw);
  },

  async createStudyRoomInvite(roomId: string): Promise<{ inviteToken: string; roomCode?: string }> {
    const raw = await requestJson<Record<string, unknown>>(
      `/v1/study-rooms/${encodeURIComponent(roomId)}/invites`,
      {
        method: 'POST',
        body: JSON.stringify({ ttlMinutes: 60, maxUses: 8 }),
      }
    );
    return {
      inviteToken: String(raw.inviteToken || raw.token || ''),
      roomCode: raw.roomCode ? String(raw.roomCode) : undefined,
    };
  },

  async heartbeatStudyRoom(roomId: string, statusNote?: string): Promise<StudyRoomLiveState> {
    const raw = await requestJson<Record<string, unknown>>(
      `/v1/study-rooms/${encodeURIComponent(roomId)}/heartbeat`,
      {
        method: 'POST',
        body: JSON.stringify(statusNote ? { statusNote } : {}),
      }
    );
    return mapRoomWire(raw);
  },

  async updateStudyRoomMedia(
    roomId: string,
    params: {
      micEnabled?: boolean;
      camEnabled?: boolean;
      aiCompanionEnabled?: boolean;
      statusNote?: string;
    }
  ): Promise<StudyRoomLiveState> {
    const raw = await requestJson<Record<string, unknown>>(
      `/v1/study-rooms/${encodeURIComponent(roomId)}/media`,
      {
        method: 'PATCH',
        body: JSON.stringify(params),
      }
    );
    return mapRoomWire(raw);
  },

  async leaveStudyRoom(roomId: string): Promise<void> {
    await requestJson(`/v1/study-rooms/${encodeURIComponent(roomId)}/leave`, {
      method: 'POST',
      body: JSON.stringify({ transferHost: true }),
    });
  },

  async closeStudyRoom(roomId: string): Promise<void> {
    await requestJson(`/v1/study-rooms/${encodeURIComponent(roomId)}/close`, {
      method: 'POST',
    });
  },

  async deleteStudyRoom(roomId: string): Promise<void> {
    await requestJson(`/v1/study-rooms/${encodeURIComponent(roomId)}`, {
      method: 'DELETE',
    });
  },

  async removeStudyRoomMember(roomId: string, memberUserId: string): Promise<StudyRoomLiveState> {
    const raw = await requestJson<Record<string, unknown>>(
      `/v1/study-rooms/${encodeURIComponent(roomId)}/members/${encodeURIComponent(memberUserId)}`,
      {
        method: 'DELETE',
      }
    );
    return mapRoomWire(raw);
  },

  async patchStudyRoomSettings(
    roomId: string,
    params: {
      title?: string;
      visibility?: 'public' | 'invite_only';
      maxMembers?: number;
      aiCompanionEnabled?: boolean;
    }
  ): Promise<StudyRoomLiveState> {
    const raw = await requestJson<Record<string, unknown>>(
      `/v1/study-rooms/${encodeURIComponent(roomId)}/settings`,
      {
        method: 'PATCH',
        body: JSON.stringify(params),
      }
    );
    return mapRoomWire(raw);
  },

  // ---------------- COMMITMENT GROUPS (/v1/commitment-groups/* & /api/v1/*) & FRIENDS ----------------
  async fetchCommitmentGroupHub(): Promise<CommitmentGroupHubWire> {
    const raw = await requestJson<Record<string, unknown>>('/v1/commitment-groups/me');
    const groupsRaw = Array.isArray(raw.groups)
      ? (raw.groups as Array<Record<string, unknown>>)
      : [];
    const groups = groupsRaw.map(parseCommitmentGroupDetailWire);
    const primary = raw.group
      ? parseCommitmentGroupDetailWire(raw.group as Record<string, unknown>)
      : groups.find((g) => g.isPrimary) || groups[0] || null;
    const invRaw = Array.isArray(raw.incomingInvites)
      ? (raw.incomingInvites as Array<Record<string, unknown>>)
      : [];
    return {
      group: primary,
      groups,
      incomingInvites: invRaw.map((inv) => ({
        inviteId: String(inv.inviteId || ''),
        groupId: String(inv.groupId || ''),
        groupName: String(inv.groupName || 'Nhóm giữ chuỗi'),
        groupCode: String(inv.groupCode || ''),
        inviterAlias: String(inv.inviterAlias || 'Bạn học'),
        expiresAt: String(inv.expiresAt || ''),
      })),
      membershipLimit: Number(raw.membershipLimit ?? 3),
    };
  },

  async createCommitmentGroupV1(
    params: { name: string; petName: string },
    idempotencyKey?: string
  ): Promise<CommitmentGroupDetailWire> {
    const key = idempotencyKey || `cg_create_${Date.now()}_${Math.random().toString(36).slice(2, 7)}`;
    const raw = await requestJson<Record<string, unknown>>('/v1/commitment-groups', {
      method: 'POST',
      headers: { 'Idempotency-Key': key },
      body: JSON.stringify(params),
    });
    return parseCommitmentGroupDetailWire(raw);
  },

  async requestCommitmentGroupJoin(groupCode: string): Promise<{
    requestId: string;
    status: string;
    groupName: string;
  }> {
    return requestJson('/v1/commitment-group-join-requests', {
      method: 'POST',
      body: JSON.stringify({ groupCode: groupCode.trim().toUpperCase() }),
    });
  },

  async respondCommitmentJoinRequest(
    groupId: string,
    requestId: string,
    decision: 'accept' | 'decline'
  ): Promise<CommitmentGroupDetailWire> {
    const raw = await requestJson<Record<string, unknown>>(
      `/v1/commitment-groups/${encodeURIComponent(groupId)}/join-requests/${encodeURIComponent(requestId)}/respond`,
      {
        method: 'POST',
        body: JSON.stringify({ decision }),
      }
    );
    return parseCommitmentGroupDetailWire(raw);
  },

  async respondCommitmentInviteV1(
    inviteId: string,
    decision: 'accept' | 'decline'
  ): Promise<void> {
    await requestJson(`/v1/commitment-group-invites/${encodeURIComponent(inviteId)}/respond`, {
      method: 'POST',
      body: JSON.stringify({ decision }),
    });
  },

  async removeCommitmentMember(
    groupId: string,
    memberUserId: string
  ): Promise<CommitmentGroupDetailWire> {
    const raw = await requestJson<Record<string, unknown>>(
      `/v1/commitment-groups/${encodeURIComponent(groupId)}/members/${encodeURIComponent(memberUserId)}`,
      {
        method: 'DELETE',
      }
    );
    return parseCommitmentGroupDetailWire(raw);
  },

  async deleteCommitmentGroup(groupId: string): Promise<void> {
    await requestJson(`/v1/commitment-groups/${encodeURIComponent(groupId)}`, {
      method: 'DELETE',
    });
  },
  async createGroup(params: { name: string; petName: string }): Promise<{
    groupId: string;
    groupCode: string;
    name: string;
  }> {
    return requestJson('/api/v1/groups', {
      method: 'POST',
      body: JSON.stringify(params),
    });
  },

  async joinGroupByCode(groupCode: string): Promise<{
    groupId: string;
    groupCode: string;
    name: string;
  }> {
    return requestJson('/api/v1/groups/join-code', {
      method: 'POST',
      body: JSON.stringify({ groupCode }),
    });
  },

  async respondGroupInvite(inviteId: string, decision: 'accept' | 'decline'): Promise<void> {
    await requestJson(`/api/v1/group-invites/${encodeURIComponent(inviteId)}/respond`, {
      method: 'POST',
      body: JSON.stringify({ decision }),
    });
  },

  async reportGroupBusyToday(groupId: string, reason: 'exam' | 'family' | 'sick'): Promise<void> {
    await requestJson(`/v1/commitment-groups/${encodeURIComponent(groupId)}/busy-today`, {
      method: 'POST',
      body: JSON.stringify({ reason }),
    });
  },

  async setPrimaryGroup(groupId: string): Promise<void> {
    await requestJson(`/v1/commitment-groups/${encodeURIComponent(groupId)}/primary`, {
      method: 'POST',
    });
  },

  async leaveCommitmentGroup(groupId: string): Promise<void> {
    await requestJson(`/v1/commitment-groups/${encodeURIComponent(groupId)}/leave`, {
      method: 'POST',
    });
  },

  async inviteFriendToGroup(groupId: string, recipientUserId: string): Promise<void> {
    await requestJson(`/v1/commitment-groups/${encodeURIComponent(groupId)}/invites`, {
      method: 'POST',
      body: JSON.stringify({ recipientUserId }),
    });
  },

  async fetchGroupWakeupFeed(): Promise<GroupWakeupFeedItem[]> {
    const raw = await requestJson<{ items?: GroupWakeupFeedItem[] }>(
      '/api/v1/groups/wakeup-feed?limit=15'
    );
    return Array.isArray(raw.items) ? raw.items : [];
  },

  async createGroupSchedule(
    groupId: string,
    params: {
      localTime: string;
      weekdays: number[];
      subjectCode: string;
      label: string;
      stakeCoins?: number;
    }
  ): Promise<{
    scheduleId: string;
    alarmId: string;
    localTime: string;
    stakeCoins?: number;
    potTotalCoins?: number;
    walletCoins?: number;
    shortcutUrl: string;
  }> {
    return requestJson(`/api/v1/groups/${encodeURIComponent(groupId)}/schedules`, {
      method: 'POST',
      body: JSON.stringify(params),
    });
  },

  async acceptGroupSchedule(
    scheduleId: string,
    conflictResolution: 'check' | 'merge' | 'shift_15m' | 'replace' = 'check'
  ): Promise<{
    status: 'accepted' | 'conflict_detected';
    conflict?: ScheduleConflictInfo;
    alarmId?: string;
    localTime?: string;
    stakeCoins?: number;
    potTotalCoins?: number;
    walletCoins?: number;
    shortcutUrl?: string;
  }> {
    return requestJson(`/api/v1/group-schedules/${encodeURIComponent(scheduleId)}/accept`, {
      method: 'POST',
      body: JSON.stringify({ conflictResolution }),
    });
  },

  async createGroupBounty(
    groupId: string,
    params: { questionId: string; noteVi?: string }
  ): Promise<GroupMistakeBountyItem> {
    return requestJson(`/api/v1/groups/${encodeURIComponent(groupId)}/bounties`, {
      method: 'POST',
      body: JSON.stringify(params),
    });
  },

  async rescueGroupBounty(
    groupId: string,
    bountyId: string,
    params: {
      chosenOptionIndex?: number;
      trueFalseChoices?: boolean[];
      shortAnswerText?: string;
      explanationVi: string;
    }
  ): Promise<{
    bounty: GroupMistakeBountyItem;
    rewardCoins: number;
    walletCoins: number;
    messageVi: string;
  }> {
    return requestJson(
      `/api/v1/groups/${encodeURIComponent(groupId)}/bounties/${encodeURIComponent(bountyId)}/rescue`,
      {
        method: 'POST',
        body: JSON.stringify(params),
      }
    );
  },

  async searchStudents(params: {
    q?: string;
    gradeLevel?: string;
    subjectCode?: string;
  }): Promise<CommunityStudentCard[]> {
    const qs = new URLSearchParams();
    if (params.q) qs.set('q', params.q);
    if (params.gradeLevel) qs.set('gradeLevel', params.gradeLevel);
    if (params.subjectCode) qs.set('subjectCode', params.subjectCode);
    const raw = await requestJson<{ users?: Array<Record<string, unknown>> }>(
      `/v1/users/search?${qs.toString()}`
    );
    if (!Array.isArray(raw.users)) return [];
    return raw.users.map((u) => ({
      userId: String(u.userId || ''),
      alias: String(u.alias || 'Học sinh'),
      avatarId: String(u.avatarId || 'avatar_sunrise'),
      gradeLevel: String(u.gradeLevel || 'THPT'),
      studyLevel: String(u.studyLevelLabelVi || u.studyLevel || 'Cơ bản'),
      selectedSubjects: Array.isArray(u.selectedSubjects) ? u.selectedSubjects.map(String) : [],
      goalLabel: u.goalLabel ? String(u.goalLabel) : undefined,
      friendshipStatus: String(u.friendStatus || 'none'),
    }));
  },

  async fetchPublicProfile(userId: string): Promise<CommunityStudentCard> {
    const u = await requestJson<Record<string, unknown>>(
      `/v1/profiles/${encodeURIComponent(userId)}`
    );
    return {
      userId: String(u.userId || userId),
      alias: String(u.alias || 'Học sinh'),
      avatarId: String(u.avatarId || 'avatar_sunrise'),
      gradeLevel: String(u.gradeLevel || 'THPT'),
      studyLevel: String(u.studyLevelLabelVi || u.studyLevel || 'Cơ bản'),
      selectedSubjects: Array.isArray(u.selectedSubjects) ? u.selectedSubjects.map(String) : [],
      goalLabel: u.goalLabel ? String(u.goalLabel) : undefined,
      friendshipStatus: String(u.friendStatus || 'none'),
    };
  },

  async fetchFriends(): Promise<CommunityStudentCard[]> {
    const raw = await requestJson<{ friends?: Array<Record<string, unknown>> }>('/v1/friends');
    if (!Array.isArray(raw.friends)) return [];
    return raw.friends.map((u) => ({
      userId: String(u.userId || ''),
      alias: String(u.alias || 'Bạn học'),
      avatarId: String(u.avatarId || 'avatar_sunrise'),
      gradeLevel: String(u.gradeLevel || 'THPT'),
      studyLevel: String(u.studyLevelLabelVi || u.studyLevel || 'Cơ bản'),
      selectedSubjects: Array.isArray(u.selectedSubjects) ? u.selectedSubjects.map(String) : [],
      goalLabel: u.goalLabel ? String(u.goalLabel) : undefined,
      friendshipStatus: 'friends',
    }));
  },

  async fetchFriendRequests(): Promise<{
    incoming: FriendRequestItem[];
    outgoing: FriendRequestItem[];
  }> {
    const raw = await requestJson<{
      incoming?: Array<Record<string, unknown>>;
      outgoing?: Array<Record<string, unknown>>;
    }>('/v1/friends/requests');
    const mapReq = (
      r: Record<string, unknown>,
      direction: 'incoming' | 'outgoing'
    ): FriendRequestItem => {
      const peer = (r.peer || {}) as Record<string, unknown>;
      return {
        requestId: String(r.requestId || r.id || ''),
        senderUserId: String(r.senderUserId || peer.userId || ''),
        senderAlias: String(r.senderAlias || peer.alias || 'Bạn học'),
        receiverUserId: String(r.receiverUserId || peer.userId || ''),
        receiverAlias: String(r.receiverAlias || peer.alias || 'Bạn học'),
        messageVi: String(r.messageVi || ''),
        status: String(r.status || 'pending'),
        direction,
      };
    };
    return {
      incoming: Array.isArray(raw.incoming) ? raw.incoming.map((x) => mapReq(x, 'incoming')) : [],
      outgoing: Array.isArray(raw.outgoing) ? raw.outgoing.map((x) => mapReq(x, 'outgoing')) : [],
    };
  },

  async sendFriendRequest(receiverUserId: string, messageVi = ''): Promise<void> {
    await requestJson('/v1/friends/request', {
      method: 'POST',
      body: JSON.stringify({ receiverUserId, messageVi }),
    });
  },

  async respondFriendRequest(
    requestId: string,
    decision: 'accept' | 'decline' | 'cancel'
  ): Promise<void> {
    await requestJson(`/v1/friends/requests/${encodeURIComponent(requestId)}/respond`, {
      method: 'POST',
      body: JSON.stringify({ decision }),
    });
  },

  async blockStudent(blockedUserId: string, reason = ''): Promise<void> {
    await requestJson('/v1/users/block', {
      method: 'POST',
      body: JSON.stringify({ blockedUserId, reason }),
    });
  },

  // ---------------- PROGRESS, REPORTS, SHOWCASE & LEADERBOARD ----------------
  async fetchProgressSummary(): Promise<ProgressSummarySnapshot> {
    const raw = await requestJson<Record<string, unknown>>('/v1/progress/summary');
    const rawRecent = Array.isArray(raw.recentDays) ? raw.recentDays : [];
    return {
      streak: Number(raw.streak ?? 0),
      bestStreak: Number(raw.bestStreak ?? 0),
      totalXp: Number(raw.totalXp ?? raw.xp ?? 0),
      level: Number(raw.level ?? 1),
      completedSessionsCount: Number(raw.completedSessionsCount ?? raw.completedSessions ?? 0),
      totalFocusMinutes: Number(raw.totalFocusMinutes ?? 0),
      todayCompleted: Boolean(raw.todayCompleted),
      streakState: (raw.streakState as ProgressSummarySnapshot['streakState']) || undefined,
      lostStreakDays: Number(raw.lostStreakDays ?? 0),
      canBridgeYesterday: Boolean(raw.canBridgeYesterday),
      canRecoverWithShield: Boolean(raw.canRecoverWithShield),
      canRecoverWithQuest: Boolean(raw.canRecoverWithQuest),
      recentDays: rawRecent.map((d) => {
        const item = (d || {}) as Record<string, unknown>;
        return {
          date: String(item.date || ''),
          weekdayLabel: String(item.weekdayLabel || ''),
          isToday: Boolean(item.isToday),
          completed: Boolean(item.completed),
          hasChallenge: Boolean(item.hasChallenge),
          xpEarned: Number(item.xpEarned ?? 0),
        };
      }),
    };
  },

  async fetchVapidPublicKey(): Promise<{ enabled: boolean; publicKey: string }> {
    return requestJson('/v1/push/vapid-public-key');
  },

  async subscribeWebPush(sub: {
    endpoint: string;
    keys: { p256dh: string; auth: string };
  }): Promise<{ subscribed: boolean; subscriptionId: string }> {
    return requestJson('/v1/push/subscribe', {
      method: 'POST',
      body: JSON.stringify(sub),
    });
  },

  async unsubscribeWebPush(endpoint: string): Promise<{ unsubscribed: boolean; removed: number }> {
    return requestJson('/v1/push/subscribe', {
      method: 'DELETE',
      body: JSON.stringify({ endpoint }),
    });
  },

  async fetchMorningMicroQuiz(): Promise<{
    questionId: string;
    date: string;
    weekday: number;
    fromTimetable: boolean;
    subjectCode: string;
    tier: number;
    tierLabelVi: string;
    knowledgeKind?: 'theory' | 'concept_trap' | 'calculation' | string;
    knowledgeKindLabelVi?: string;
    xp: number;
    streak: number;
    completedToday: boolean;
    prompt: string;
    options: string[];
    hintVi: string;
  }> {
    return requestJson('/v1/morning/micro-quiz');
  },

  async submitMorningMicroQuiz(
    questionId: string,
    selectedIndex: number
  ): Promise<{
    found: boolean;
    correct: boolean;
    xpDelta: number;
    completedToday: boolean;
    hintVi: string;
    messageVi: string;
    progress?: ProgressSummarySnapshot;
  }> {
    return requestJson('/v1/morning/micro-quiz/submit', {
      method: 'POST',
      body: JSON.stringify({ questionId, selectedIndex }),
    });
  },

  async startStreakRecoverQuest(): Promise<{
    questToken: string;
    restoredDate: string;
    questions: Array<{
      questionId: string;
      subjectCode: string;
      prompt: string;
      hintVi?: string;
      questionFormat: string;
      options: string[];
    }>;
  }> {
    return requestJson('/v1/streak/recover-quest/start', {
      method: 'POST',
      body: JSON.stringify({}),
    });
  },

  async recoverYesterdayStreak(
    mode: 'shield' | 'quest',
    questPayload?: {
      questToken: string;
      answers: Array<{ questionId: string; answer: string }>;
    }
  ): Promise<{
    recovered: boolean;
    restoredDate: string;
    messageVi: string;
    wallet?: SharedWalletSnapshot;
    progress?: ProgressSummarySnapshot;
  }> {
    return requestJson('/v1/streak/recover', {
      method: 'POST',
      body: JSON.stringify(
        mode === 'quest' && questPayload
          ? { mode, questToken: questPayload.questToken, answers: questPayload.answers }
          : { mode }
      ),
    });
  },

  async fetchDailyReports(): Promise<DailyReportItem[]> {
    const raw = await requestJson<{ items?: Array<Record<string, unknown>>; reports?: Array<Record<string, unknown>> }>(
      '/v1/progress/daily-reports?limit=7'
    );
    const list = raw.items || raw.reports || [];
    return Array.isArray(list)
      ? list.map((r, idx) => ({
          id: String(r.id ?? idx),
          localDate: String(r.localDate || r.date || ''),
          tasksCompleted: Number(r.tasksCompleted ?? 0),
          feeling: String(r.feeling || 'steady'),
          reflectionNote: String(r.reflectionNote || ''),
          createdAt: r.createdAt ? String(r.createdAt) : undefined,
        }))
      : [];
  },

  async submitDailyReport(params: {
    tasksCompleted: number;
    feeling: 'focused' | 'steady' | 'tired';
    reflectionNote: string;
  }): Promise<void> {
    await requestJson('/v1/progress/daily-report', {
      method: 'POST',
      body: JSON.stringify(params),
    });
  },

  async fetchProfileShowcase(): Promise<ProfileShowcaseSnapshot> {
    return requestJson<ProfileShowcaseSnapshot>('/v1/profile/showcase');
  },

  async fetchSuggestedRivals(subjectCode: string, limit = 5): Promise<SuggestedRivalsResponse> {
    return requestJson<SuggestedRivalsResponse>(
      `/v1/pvp/suggested-rivals?subject=${encodeURIComponent(subjectCode)}&limit=${limit}`
    );
  },

  async assessMctqSleep(params: {
    schoolBedTime: string;
    schoolSleepOnsetLatencyMin: number;
    schoolWakeTime: string;
    freeBedTime: string;
    freeSleepOnsetLatencyMin: number;
    freeWakeTime: string;
    schoolDaysPerWeek: number;
    recentSleepLogs?: Array<{ bedTime: string; wakeTime: string }>;
  }): Promise<MctqResult> {
    return requestJson<MctqResult>('/v1/wellbeing/mctq', {
      method: 'POST',
      body: JSON.stringify(params),
    });
  },

  async createIfThenSleepPlan(params: {
    triggerCue: string;
    actionResponse: string;
    targetBedTime: string;
  }): Promise<IfThenPlanResult> {
    return requestJson<IfThenPlanResult>('/v1/wellbeing/if-then-plan', {
      method: 'POST',
      body: JSON.stringify(params),
    });
  },

  async optimizePart2SubItems(
    subItems: Array<{ key: string; stability: number; elapsedDays: number }>
  ): Promise<Fsrs6Part2OptimizeResult> {
    return requestJson<Fsrs6Part2OptimizeResult>('/v1/fsrs6/part2-optimize', {
      method: 'POST',
      body: JSON.stringify({ subItems }),
    });
  },

  async fetchWeeklyLeaderboard(subjectCode: string): Promise<LeaderboardEntryItem[]> {
    const raw = await requestJson<{ entries?: Array<Record<string, unknown>> }>(
      `/v1/leaderboard/weekly?subject=${encodeURIComponent(subjectCode)}&limit=15`
    );
    if (!Array.isArray(raw.entries)) return [];
    return raw.entries.map((item, idx) => ({
      rank: Number(item.rank ?? idx + 1),
      userId: String(item.userId ?? idx),
      alias: String(item.alias ?? 'Bạn học'),
      gradeBand: String(item.gradeBand ?? item.gradeLevel ?? 'THPT'),
      weeklyXp: Number(item.weeklyScore ?? item.weeklyXp ?? item.xp ?? 0),
      accuracyPercent: Number(item.accuracyPct ?? item.accuracyPercent ?? 0),
      earlyBirdDays:
        item.earlyBirdDaysThisWeek !== undefined
          ? Number(item.earlyBirdDaysThisWeek)
          : item.earlyBirdDays !== undefined
            ? Number(item.earlyBirdDays)
            : undefined,
      equippedTitleVi: item.equippedTitleVi ? String(item.equippedTitleVi) : undefined,
      isSelf: Boolean(item.isCurrentUser ?? item.isSelf),
    }));
  },

  async fetchCurriculumCatalog(grade?: string, subject?: string): Promise<Record<string, Record<string, Array<{ topicId: string; titleVi: string; startWeek: number; endWeek: number; subtopicsVi: string[] }>>>> {
    const params = new URLSearchParams();
    if (grade) params.set('grade', grade);
    if (subject) params.set('subject', subject);
    const qs = params.toString() ? `?${params.toString()}` : '';
    const res = await requestJson<{ grades?: Record<string, Record<string, Array<{ topicId: string; titleVi: string; startWeek: number; endWeek: number; subtopicsVi: string[] }>>> }>(
      `/v1/catalog/curriculum${qs}`
    );
    return res.grades || {};
  },

  async parseExamMatrixText(params: {
    subjectCode: string;
    gradeLevel: string;
    titleVi: string;
    rawText: string;
    examDate?: string;
  }): Promise<{ matrix: ExamMatrixItem; audit: Record<string, unknown> }> {
    return requestJson('/v1/matrices/parse', {
      method: 'POST',
      body: JSON.stringify({
        subjectCode: params.subjectCode,
        gradeLevel: params.gradeLevel,
        titleVi: params.titleVi,
        rawText: params.rawText,
        sourceKind: 'text',
        examDate: params.examDate || null,
      }),
    });
  },

  async uploadExamMatrixFile(params: {
    subjectCode: string;
    gradeLevel: string;
    titleVi?: string;
    examDate?: string;
    file: File;
  }): Promise<{ matrix: ExamMatrixItem; audit: Record<string, unknown> }> {
    const session = loadStoredSession();
    const form = new FormData();
    form.append('subjectCode', params.subjectCode);
    form.append('gradeLevel', params.gradeLevel);
    form.append('titleVi', params.titleVi || params.file.name);
    if (params.examDate) form.append('examDate', params.examDate);
    form.append('file', params.file);
    const headers: Record<string, string> = {};
    if (session?.idToken) headers.Authorization = `Bearer ${session.idToken}`;
    const res = await fetch(`${API_BASE}/v1/matrices/upload`, {
      method: 'POST',
      headers,
      body: form,
    });
    const parsed = (await res.json().catch(() => null)) as Record<string, unknown> | null;
    if (!res.ok) {
      const errObj = (parsed?.error ||
        (parsed?.detail as Record<string, unknown> | undefined)?.error) as
        | { code?: string; message?: string; details?: Record<string, unknown> }
        | undefined;
      throw new UserFacingError(
        errObj?.message || 'Chưa đọc được file đề cương này.',
        errObj?.code || `HTTP_${res.status}`,
        res.status,
        errObj?.details
      );
    }
    const dataObj = (parsed?.data || parsed) as {
      matrix: ExamMatrixItem;
      audit: Record<string, unknown>;
    };
    return dataObj;
  },

  async confirmExamMatrix(
    matrixId: string,
    confirmedCellIds: string[]
  ): Promise<{ matrix: ExamMatrixItem }> {
    return requestJson(`/v1/matrices/${encodeURIComponent(matrixId)}/confirm`, {
      method: 'POST',
      body: JSON.stringify({ confirmedCellIds }),
    });
  },

  async shareExamMatrixToGroup(
    matrixId: string,
    groupId: string
  ): Promise<{ matrix: ExamMatrixItem }> {
    return requestJson(`/v1/matrices/${encodeURIComponent(matrixId)}/share-to-group`, {
      method: 'POST',
      body: JSON.stringify({ groupId }),
    });
  },

  async fetchExamMatricesVault(
    scope: 'personal' | 'group' | 'community',
    groupId?: string
  ): Promise<ExamMatrixItem[]> {
    const qs = new URLSearchParams({ scope });
    if (groupId) qs.set('groupId', groupId);
    const raw = await requestJson<{ items?: ExamMatrixItem[] }>(`/v1/matrices/vault?${qs.toString()}`);
    return Array.isArray(raw.items) ? raw.items : [];
  },

  async archiveAndCleanExamMatrix(matrixId: string): Promise<{ matrix: ExamMatrixItem }> {
    return requestJson(`/v1/matrices/${encodeURIComponent(matrixId)}/archive-and-clean`, {
      method: 'POST',
      body: JSON.stringify({}),
    });
  },

  async deleteExamMatrix(matrixId: string): Promise<{ deleted: boolean; matrixId: string }> {
    return requestJson(`/v1/matrices/${encodeURIComponent(matrixId)}`, {
      method: 'DELETE',
    });
  },

  async fetchExamMatrixForecast(matrixId: string): Promise<ExamMatrixForecast> {
    return requestJson(`/v1/matrices/${encodeURIComponent(matrixId)}/forecast`);
  },

  async createGroupSprint(
    groupId: string,
    payload: {
      matrixId: string;
      alarmTime: string;
      startDate?: string;
      examDate?: string;
      daysCount?: number;
      durationMinutes?: number;
      titleVi?: string;
    }
  ): Promise<{ sprint: StudySprintItem }> {
    return requestJson(`/v1/groups/${encodeURIComponent(groupId)}/sprints`, {
      method: 'POST',
      body: JSON.stringify(payload),
    });
  },

  async enrollGroupSprint(
    sprintId: string,
    overrideConflict = false
  ): Promise<{
    enrollmentId: string;
    sprintId: string;
    matrixId: string;
    subjectCode: string;
    alarmId: string;
    alarmTime: string;
    streakEligible: boolean;
    shortcutPayload: string;
  }> {
    return requestJson(`/v1/sprints/${encodeURIComponent(sprintId)}/enroll`, {
      method: 'POST',
      body: JSON.stringify({ overrideConflict }),
    });
  },

  async rescheduleGroupSprint(
    sprintId: string,
    dayIndex: number,
    newAlarmTime: string
  ): Promise<{ sprint: StudySprintItem }> {
    return requestJson(`/v1/sprints/${encodeURIComponent(sprintId)}/reschedule`, {
      method: 'POST',
      body: JSON.stringify({ dayIndex, newAlarmTime }),
    });
  },

  async fetchSprintBoard(sprintId: string): Promise<StudySprintItem> {
    return requestJson(`/v1/sprints/${encodeURIComponent(sprintId)}/board`);
  },

  async leaveGroupSprint(sprintId: string): Promise<{ sprintId: string; status: string }> {
    return requestJson(`/v1/sprints/${encodeURIComponent(sprintId)}/leave`, {
      method: 'POST',
      body: JSON.stringify({}),
    });
  },

  async fetchMatrixCheckpointQuestion(
    matrixId: string,
    payload: {
      phase: 'unlock' | 'mid_check' | 'end_test';
      shiftId?: string;
      cellId?: string;
      deferredPaper?: boolean;
    }
  ): Promise<Record<string, unknown>> {
    return requestJson(`/v1/matrices/${encodeURIComponent(matrixId)}/checkpoint-question`, {
      method: 'POST',
      body: JSON.stringify(payload),
    });
  },

  async submitMatrixCheckpointResult(
    matrixId: string,
    payload: { cellId: string; correctCount: number; totalCount: number }
  ): Promise<{
    matrixId: string;
    cellId: string;
    damageDealt: number;
    armorRemaining: number;
    attemptsCount: number;
    correctCount: number;
  }> {
    return requestJson(`/v1/matrices/${encodeURIComponent(matrixId)}/checkpoint-submit`, {
      method: 'POST',
      body: JSON.stringify(payload),
    });
  },

  async sendGroupPixelChat(
    groupId: string,
    payload: {
      phase: 'pre_shift' | 'focus_running' | 'tea_break';
      signalKey?: 'focusing' | 'cheer' | 'break5';
      textVi?: string;
    }
  ): Promise<Record<string, unknown>> {
    return requestJson(`/v1/groups/${encodeURIComponent(groupId)}/chat/messages`, {
      method: 'POST',
      body: JSON.stringify(payload),
    });
  },

  async fetchGroupPixelChat(groupId: string): Promise<{
    items: Array<Record<string, unknown>>;
    signals: Record<string, string>;
  }> {
    return requestJson(`/v1/groups/${encodeURIComponent(groupId)}/chat/messages`);
  },

  async listGroupSprints(groupId: string): Promise<StudySprintItem[]> {
    const raw = await requestJson<{ items?: StudySprintItem[] }>(
      `/v1/groups/${encodeURIComponent(groupId)}/sprints`
    );
    return Array.isArray(raw.items) ? raw.items : [];
  },

  async completeGroupSprintDay(
    sprintId: string,
    dayIndex: number
  ): Promise<Record<string, unknown>> {
    return requestJson(`/v1/sprints/${encodeURIComponent(sprintId)}/complete-day`, {
      method: 'POST',
      body: JSON.stringify({ dayIndex }),
    });
  },

  async fetchLobbyMatrixTemplates(): Promise<Array<Record<string, unknown>>> {
    const raw = await requestJson<{ items?: Array<Record<string, unknown>> }>('/v1/lobby/matrix-templates');
    return Array.isArray(raw.items) ? raw.items : [];
  },

  async buildStudyReceipt(payload: Record<string, unknown>): Promise<Record<string, unknown>> {
    return requestJson('/v1/shifts/receipt', {
      method: 'POST',
      body: JSON.stringify(payload),
    });
  },

  async fetchDailySubjectPick(yesterdaySubject?: string): Promise<{
    localDate: string;
    recommended: { subjectCode: string; subjectLabelVi: string; reasonVi: string };
    alternatives: Array<{ subjectCode: string; subjectLabelVi: string; reasonVi: string }>;
  }> {
    const qs = yesterdaySubject ? `?yesterdaySubject=${encodeURIComponent(yesterdaySubject)}` : '';
    return requestJson(`/v1/schedule/daily-pick${qs}`);
  },

  async fetchGroupDailySubject(groupId: string): Promise<{
    groupId: string;
    source: string;
    commonSubjects: string[];
    recommended: { subjectCode: string; subjectLabelVi: string; reasonVi: string } | null;
    messageVi?: string;
  }> {
    return requestJson(`/v1/groups/${encodeURIComponent(groupId)}/daily-subject`);
  },

  // ---------------- T222: NOTIFICATIONS, ADAPTIVE READINESS & 4-NPC ARBITER ----------------
  async fetchNotificationsInbox(): Promise<NotificationInboxResponse> {
    const raw = await requestJson<{
      items?: Array<Record<string, unknown>>;
      unreadCount?: number;
    }>('/api/v1/notifications');
    const items: NotificationInboxItem[] = (Array.isArray(raw.items) ? raw.items : []).map(
      (it, idx) => ({
        notificationId: String(it.notificationId || it.id || `ntf_${idx}`),
        category: String(it.category || 'study'),
        titleVi: String(it.titleVi || 'Thông báo'),
        bodyVi: String(it.bodyVi || ''),
        actionRoute: it.actionRoute ? String(it.actionRoute) : null,
        isRead: Boolean(it.isRead),
        createdAtIso: String(it.createdAtIso || new Date().toISOString()),
      })
    );
    const unreadCount =
      typeof raw.unreadCount === 'number'
        ? raw.unreadCount
        : items.filter((n) => !n.isRead).length;
    return { items, unreadCount };
  },

  async markNotificationRead(
    notificationId: string
  ): Promise<{ ok?: boolean; notificationId?: string; isRead?: boolean }> {
    return requestJson(
      `/api/v1/notifications/${encodeURIComponent(notificationId)}/read`,
      { method: 'POST', body: JSON.stringify({}) }
    );
  },

  async markAllNotificationsRead(): Promise<{ ok?: boolean; unreadCount?: number }> {
    return requestJson('/api/v1/notifications/read-all', {
      method: 'POST',
      body: JSON.stringify({}),
    });
  },

  async fetchAdaptiveProfile(subjectCode?: string): Promise<AdaptiveProfileResponse> {
    const qs = subjectCode ? `?subjectCode=${encodeURIComponent(subjectCode)}` : '';
    const raw = await requestJson<Record<string, unknown>>(`/api/v1/adaptive/profile${qs}`);
    const topicsRaw = Array.isArray(raw.topics)
      ? (raw.topics as Array<Record<string, unknown>>)
      : [];
    const bossRaw = (raw.bossRecommendation || null) as Record<string, unknown> | null;
    return {
      overallMasteryPercent: Number(raw.overallMasteryPercent ?? 0),
      masteryBandVi: String(raw.masteryBandVi || 'Cần củng cố'),
      challengeTier: Math.min(4, Math.max(1, Number(raw.challengeTier ?? 1))),
      challengeLabelVi: String(raw.challengeLabelVi || 'Khởi động'),
      topics: topicsRaw.map((tp) => ({
        topicCode: String(tp.topicCode || ''),
        topicTitleVi: String(tp.topicTitleVi || 'Chuyên đề'),
        masteryPercent: Number(tp.masteryPercent ?? 0),
        masteryBandVi: String(tp.masteryBandVi || 'Cần củng cố'),
        retrievabilityPercent: Number(tp.retrievabilityPercent ?? 0),
        isDue: Boolean(tp.isDue),
      })),
      bossRecommendation: bossRaw
        ? {
            topicCode: String(bossRaw.topicCode || ''),
            topicTitleVi: String(bossRaw.topicTitleVi || 'Chuyên đề cần ôn'),
            reasonVi: String(bossRaw.reasonVi || ''),
          }
        : null,
      linhHintMode: String(raw.linhHintMode || 'step_by_step'),
      khoiPaceTipVi: String(raw.khoiPaceTipVi || ''),
      suggestedDrinkVi: String(raw.suggestedDrinkVi || ''),
    };
  },

  async requestNpcArbiterTurn(
    body: NpcArbiterTurnRequest
  ): Promise<NpcArbiterTurnResponse> {
    const raw = await requestJson<Record<string, unknown>>('/api/v1/npc/arbiter/turn', {
      method: 'POST',
      body: JSON.stringify(body),
    });
    return {
      activeNpcId: String(raw.activeNpcId || 'khoi'),
      displayNameVi: String(raw.displayNameVi || 'Khôi'),
      roleLabelVi: String(raw.roleLabelVi || 'Giữ nhịp học'),
      state: String(raw.state || 'ACTIVE_TURN'),
      messageVi: String(raw.messageVi || ''),
      ctaLabelVi: String(raw.ctaLabelVi || 'Vào bàn học'),
      ctaAction: String(raw.ctaAction || 'open_cafe'),
      cooldownUntilIso: raw.cooldownUntilIso ? String(raw.cooldownUntilIso) : null,
      suppressedCandidates: Array.isArray(raw.suppressedCandidates)
        ? raw.suppressedCandidates.map(String)
        : [],
    };
  },
};

export function connectRealtimeUpdates(
  onEvent: (event: string, data: Record<string, unknown>) => void
): () => void {
  const session = loadStoredSession();
  if (
    !session?.idToken ||
    session.idToken === 'local_guest_alarm_only' ||
    typeof WebSocket === 'undefined'
  ) {
    return () => undefined;
  }

  let closedByCaller = false;
  let ws: WebSocket | null = null;
  let retryTimer: number | undefined;
  let pingTimer: number | undefined;
  let retryCount = 0;
  const MAX_RETRIES = 3;

  const stopPing = () => {
    if (pingTimer) {
      window.clearInterval(pingTimer);
      pingTimer = undefined;
    }
  };

  const openSocket = () => {
    if (closedByCaller) return;
    const latest = loadStoredSession();
    const token = latest?.idToken;
    if (!token || token === 'local_guest_alarm_only') return;
    const baseWs = API_BASE
      ? API_BASE.replace(/^http/, 'ws')
      : `${window.location.protocol === 'https:' ? 'wss:' : 'ws:'}//${window.location.host}`;
    try {
      ws = new WebSocket(`${baseWs}/ws/realtime?token=${encodeURIComponent(token)}`);
      ws.onopen = () => {
        retryCount = 0;
        stopPing();
        pingTimer = window.setInterval(() => {
          if (ws && ws.readyState === WebSocket.OPEN) {
            try {
              ws.send('ping');
            } catch {
              // ignore send errors on closing socket
            }
          }
        }, 25_000);
      };
      ws.onmessage = (ev) => {
        try {
          const parsed = JSON.parse(String(ev.data)) as {
            event?: string;
            data?: Record<string, unknown>;
          };
          if (parsed.event && parsed.event !== 'connected' && parsed.event !== 'pong') {
            onEvent(parsed.event, parsed.data || {});
          }
        } catch {
          return;
        }
      };
      ws.onclose = (ev) => {
        stopPing();
        if (closedByCaller) return;
        if (ev.code === 4401 || ev.code === 1008 || ev.code === 4001) {
          closedByCaller = true;
          return;
        }
        if (retryCount < MAX_RETRIES) {
          const delay = 3000 * Math.pow(2, retryCount);
          retryCount += 1;
          retryTimer = window.setTimeout(openSocket, delay);
        }
      };
    } catch {
      stopPing();
      if (!closedByCaller && retryCount < MAX_RETRIES) {
        const delay = 4000 * Math.pow(2, retryCount);
        retryCount += 1;
        retryTimer = window.setTimeout(openSocket, delay);
      }
    }
  };

  openSocket();

  return () => {
    closedByCaller = true;
    stopPing();
    if (retryTimer) window.clearTimeout(retryTimer);
    if (ws && ws.readyState <= WebSocket.OPEN) {
      ws.close();
    }
  };
}

// ---------------- T223 Game Cafe API helpers ----------------
export const t223CafeApi = {
  async fetchCurriculumTopics(grade: string, subjectCode: string) {
    const qs = new URLSearchParams({ grade, subjectCode });
    return requestJson<{
      grade: number;
      subjectCode: string;
      subjectLabelVi: string;
      topics: import('../types').CurriculumTopicOption[];
    }>(`/api/v1/curriculum/topics?${qs.toString()}`);
  },
  async fetchCafeStoryProgress() {
    return requestJson<import('../types').CafeStoryProgressResponse>('/api/v1/cafe/story-progress');
  },
  async claimCafeQuest(questId: string) {
    return requestJson<{
      claimed: boolean;
      rewardCoins: number;
      totalCoins: number;
      messageVi: string;
    }>(`/api/v1/cafe/quests/${encodeURIComponent(questId)}/claim`, { method: 'POST' });
  },
  async startCafeBossBattle(params: { grade: number; subjectCode: string; topicId?: string }) {
    return requestJson<import('../types').BossStartResponse>('/api/v1/cafe/boss/start', {
      method: 'POST',
      body: JSON.stringify(params),
    });
  },
  async answerCafeBoss(
    battleId: string,
    payload: {
      questionId: string;
      chosenOptionIndex?: number;
      trueFalseChoices?: boolean[];
      shortAnswerText?: string;
    }
  ) {
    return requestJson<import('../types').BossAnswerResponse>(
      `/api/v1/cafe/boss/${encodeURIComponent(battleId)}/answer`,
      { method: 'POST', body: JSON.stringify(payload) }
    );
  },
  async useCafeBossItem(battleId: string, itemId: string) {
    return requestJson<{
      ok: boolean;
      messageVi: string;
      hintVi?: string | null;
      boss: import('../types').BossStateWire;
      player: import('../types').BossPlayerWire;
    }>(`/api/v1/cafe/boss/${encodeURIComponent(battleId)}/use-item`, {
      method: 'POST',
      body: JSON.stringify({ itemId }),
    });
  },
  async fetchLeaderboardsHub(period: string, subjectCode: string) {
    const qs = new URLSearchParams({ period, subjectCode });
    return requestJson<import('../types').LeaderboardHubResponse>(
      `/api/v1/leaderboards/hub?${qs.toString()}`
    );
  },
  async equipTitle(titleId: string) {
    return requestJson<{
      equippedTitleId: string | null;
      equippedTitleVi: string | null;
      messageVi: string;
    }>('/api/v1/profile/equip-title', {
      method: 'POST',
      body: JSON.stringify({ titleId }),
    });
  },
};
