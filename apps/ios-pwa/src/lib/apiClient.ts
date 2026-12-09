import {
  ActiveFocusShift,
  AlarmItem,
  CafeNpcPublicItem,
  ChallengeQuestion,
  ExamReviewItem,
  GeneratedExamQuestion,
  GroupMistakeBountyItem,
  HubData,
  IosSyncStatus,
  LeaderboardEntryItem,
  PendingOfflineCompletion,
  ProfileShowcaseSnapshot,
  ScheduleConflictInfo,
  SharedWalletSnapshot,
  StudentUser,
  TimetableSlotItem,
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

  constructor(message: string, code = 'ERROR', status = 400) {
    super(message);
    this.code = code;
    this.status = status;
  }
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
  if (session?.idToken) {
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

  if (res.status === 401 && allowRefresh && session?.refreshToken) {
    const refreshed = await tryRefreshSession(session.refreshToken);
    if (refreshed) {
      return requestJson<T>(path, init, false);
    }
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

  const extractErrorMessage = (obj: Record<string, unknown> | null): { code: string; message: string } => {
    if (!obj) {
      return {
        code: `HTTP_${res.status}`,
        message:
          res.status >= 500
            ? 'Máy chủ đang bận xử lý trong giây lát. Bạn thử lại ngay nhé.'
            : 'Chưa kết nối được thao tác này. Bạn tải lại trang rồi thử lại nhé.',
      };
    }
    const topErr = obj.error as { code?: string; message?: string } | undefined;
    if (topErr && typeof topErr === 'object' && topErr.message) {
      return { code: topErr.code || 'APP_ERROR', message: String(topErr.message) };
    }
    const detail = obj.detail as
      | string
      | { code?: string; message?: string; error?: { code?: string; message?: string } }
      | undefined;
    if (typeof detail === 'string' && detail.trim()) {
      return { code: 'DETAIL_ERROR', message: detail.trim() };
    }
    if (detail && typeof detail === 'object') {
      if (detail.error?.message) {
        return { code: detail.error.code || 'API_ERROR', message: String(detail.error.message) };
      }
      if (detail.message) {
        return { code: detail.code || 'API_ERROR', message: String(detail.message) };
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
    throw new UserFacingError(errInfo.message, errInfo.code, res.status);
  }

  if (parsedJson && 'success' in parsedJson && typeof parsedJson.success === 'boolean') {
    const env = parsedJson as unknown as ApiEnvelope<T>;
    if (!env.success) {
      const errInfo = extractErrorMessage(parsedJson);
      throw new UserFacingError(errInfo.message, errInfo.code, res.status);
    }
    return env.data;
  }

  return (parsedJson ?? ({} as Record<string, unknown>)) as unknown as T;
}

async function tryRefreshSession(refreshToken: string): Promise<boolean> {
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
  }
}

export const iosApi = {
  async fetchAuthProviders(): Promise<{
    googleEnabled: boolean;
    googleClientId: string;
  }> {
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
      {
        method: 'POST',
        body: JSON.stringify(params),
      },
      false
    );
    saveStoredSession(data);
    return data;
  },

  async login(params: { email: string; password: string }): Promise<StoredAuthSession> {
    const data = await requestJson<StoredAuthSession>(
      '/api/v1/auth/login',
      {
        method: 'POST',
        body: JSON.stringify(params),
      },
      false
    );
    saveStoredSession(data);
    return data;
  },

  async loginWithGoogle(params: { idToken: string; alias?: string }): Promise<StoredAuthSession> {
    const data = await requestJson<StoredAuthSession>(
      '/api/v1/auth/google',
      {
        method: 'POST',
        body: JSON.stringify(params),
      },
      false
    );
    saveStoredSession(data);
    return data;
  },

  async sendEmailVerification(): Promise<{
    sent: boolean;
    alreadyVerified?: boolean;
    email: string;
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
    messageVi: string;
  }> {
    return requestJson(
      '/api/v1/auth/password/forgot',
      {
        method: 'POST',
        body: JSON.stringify({ email }),
      },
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
      {
        method: 'POST',
        body: JSON.stringify(params),
      },
      false
    );
    saveStoredSession(data);
    return data;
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

  async fetchMe(): Promise<StudentUser> {
    const data = await requestJson<{ user: StudentUser }>('/api/v1/auth/me');
    const cur = loadStoredSession();
    if (cur) {
      saveStoredSession({ ...cur, user: data.user });
    }
    return data.user;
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
      {
        method: 'POST',
        body: JSON.stringify(params),
      },
      false
    );
    saveStoredSession(data);
    return data;
  },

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

  getAlarmIcsHref(alarmId: string): string {
    const tok = loadStoredSession()?.idToken || '';
    const qs = tok ? `?token=${encodeURIComponent(tok)}` : '';
    return `${API_BASE}/api/v1/alarms/${encodeURIComponent(alarmId)}/calendar.ics${qs}`;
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

  async fetchWakeChallenge(alarmId: string, subjectCode?: string): Promise<{
    alarmId: string;
    localDate: string;
    question: ChallengeQuestion;
    backupQuestions: ChallengeQuestion[];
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

  async fetchSharedWallet(): Promise<SharedWalletSnapshot> {
    const raw = await requestJson<Record<string, unknown>>('/v1/wallet');
    return {
      coins: Number(raw.coins ?? 0),
      stars: Number(raw.stars ?? 0),
      breakTickets: Number(raw.breakTickets ?? 0),
      maxBreakTickets: Number(raw.maxBreakTickets ?? 1),
      streakShields: Number(raw.streakShields ?? 0),
    };
  },

  async buyWalletItem(
    itemType: 'streak_shield' | 'break_ticket',
    idempotencyKey: string
  ): Promise<SharedWalletSnapshot> {
    const raw = await requestJson<{ wallet?: Record<string, unknown> }>('/v1/wallet/buy-item', {
      method: 'POST',
      headers: { 'Idempotency-Key': idempotencyKey },
      body: JSON.stringify({
        itemType,
        payWith: 'coins',
        idempotencyKey,
      }),
    });
    const w = raw.wallet || (raw as unknown as Record<string, unknown>);
    return {
      coins: Number(w.coins ?? 0),
      stars: Number(w.stars ?? 0),
      breakTickets: Number(w.breakTickets ?? 0),
      maxBreakTickets: Number(w.maxBreakTickets ?? 1),
      streakShields: Number(w.streakShields ?? 0),
    };
  },

  async earnWalletReward(params: {
    sourceType: string;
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
        durationMinutes: params.durationMinutes ?? 10,
        idempotencyKey: params.idempotencyKey,
      }),
    });
    const w = raw.wallet || {};
    return {
      earnedCoins: Number(raw.earnedCoins ?? 0),
      wallet: {
        coins: Number(w.coins ?? 0),
        stars: Number(w.stars ?? 0),
        breakTickets: Number(w.breakTickets ?? 0),
        maxBreakTickets: Number(w.maxBreakTickets ?? 1),
        streakShields: Number(w.streakShields ?? 0),
      },
    };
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
      {
        method: 'POST',
        body: JSON.stringify(params),
      }
    );
    return {
      slots: Array.isArray(raw.slots) ? raw.slots : [],
      noteVi: raw.noteVi,
    };
  },

  async generateAiPracticeExam(params: {
    subjectCode: string;
    gradeLevel: string;
    topicId?: string;
    questionCount?: number;
    timedExam?: boolean;
  }): Promise<{ questions: GeneratedExamQuestion[] }> {
    const raw = await requestJson<{ questions?: GeneratedExamQuestion[] }>(
      '/v1/exams/generate-practice',
      {
        method: 'POST',
        body: JSON.stringify({
          subjectCode: params.subjectCode,
          gradeLevel: params.gradeLevel,
          topicId: params.topicId || '',
          questionCount: params.questionCount ?? 3,
          preferLiveGemini: true,
          adaptiveMode: true,
          timedExam: Boolean(params.timedExam),
          includeSolutionForPractice: !params.timedExam,
        }),
      }
    );
    return {
      questions: Array.isArray(raw.questions) ? raw.questions : [],
    };
  },

  async gradeAiPracticeExam(params: {
    submissions: Array<{
      questionId: string;
      chosenOptionIndex?: number;
      trueFalseChoices?: boolean[];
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
    reviews: ExamReviewItem[];
  }> {
    return requestJson('/v1/exams/grade-and-review', {
      method: 'POST',
      body: JSON.stringify(params),
    });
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
  }> {
    const raw = await requestJson<{
      message_vi?: string;
      messageVi?: string;
      next_question_vi?: string;
      nextQuestionVi?: string;
    }>('/v1/study/help', {
      method: 'POST',
      body: JSON.stringify({
        clientSessionId: params.clientSessionId,
        subject: params.subjectCode,
        grade: params.gradeLevel,
        task: params.taskTitle,
        questionText: params.questionText,
        recentTurns: params.recentTurns,
      }),
    });
    return {
      messageVi: raw.messageVi || raw.message_vi || 'Bạn viết lại bước đang làm để mình gỡ cùng nhé.',
      nextQuestionVi: raw.nextQuestionVi || raw.next_question_vi || '',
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
        text: params.text,
        consentGranted: true,
      }),
    });
  },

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
  }): Promise<{
    npcId: string;
    npcName: string;
    replyTextVi: string;
    vietsubLines: string[];
    followUpHintVi: string;
    audioWavBase64?: string | null;
  }> {
    const raw = await requestJson<Record<string, unknown>>('/v1/cafe/npc/ask', {
      method: 'POST',
      body: JSON.stringify({
        npcId: params.npcId,
        subjectCode: params.subjectCode || 'TOAN',
        gradeLevel: params.gradeLevel || 'Lớp 12',
        questionText: params.questionText,
        includeAudio: Boolean(params.includeAudio),
        recentTurns: [],
      }),
    });
    return {
      npcId: String(raw.npcId || params.npcId),
      npcName: String(raw.npcName || 'Cố vấn'),
      replyTextVi: String(raw.replyTextVi || ''),
      vietsubLines: Array.isArray(raw.vietsubLines)
        ? raw.vietsubLines.map((x) => String(x))
        : [],
      followUpHintVi: String(raw.followUpHintVi || ''),
      audioWavBase64: (raw.audioWavBase64 as string | null | undefined) ?? null,
    };
  },

  async fetchProfileShowcase(): Promise<ProfileShowcaseSnapshot> {
    return requestJson<ProfileShowcaseSnapshot>('/v1/profile/showcase');
  },

  async fetchWeeklyLeaderboard(subjectCode: string): Promise<LeaderboardEntryItem[]> {
    const raw = await requestJson<{ entries?: Array<Record<string, unknown>> }>(
      `/v1/leaderboard/weekly?subject=${encodeURIComponent(subjectCode)}&limit=10`
    );
    if (!Array.isArray(raw.entries)) return [];
    return raw.entries.map((item, idx) => ({
      rank: Number(item.rank ?? idx + 1),
      userId: String(item.userId ?? idx),
      alias: String(item.alias ?? 'Bạn học'),
      gradeBand: String(item.gradeBand ?? item.gradeLevel ?? 'THPT'),
      weeklyXp: Number(item.weeklyXp ?? item.xp ?? 0),
      accuracyPercent: Number(item.accuracyPercent ?? 0),
      isSelf: Boolean(item.isSelf),
    }));
  },
};

export function connectRealtimeUpdates(
  onEvent: (event: string, data: Record<string, unknown>) => void
): () => void {
  const session = loadStoredSession();
  if (!session?.idToken || typeof WebSocket === 'undefined') {
    return () => undefined;
  }

  let closedByCaller = false;
  let ws: WebSocket | null = null;
  let retryTimer: number | undefined;

  const openSocket = () => {
    if (closedByCaller) return;
    const baseWs = API_BASE
      ? API_BASE.replace(/^http/, 'ws')
      : `${window.location.protocol === 'https:' ? 'wss:' : 'ws:'}//${window.location.host}`;
    try {
      ws = new WebSocket(`${baseWs}/ws/realtime?token=${encodeURIComponent(session.idToken)}`);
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
      ws.onclose = () => {
        if (!closedByCaller) {
          retryTimer = window.setTimeout(openSocket, 4000);
        }
      };
    } catch {
      if (!closedByCaller) {
        retryTimer = window.setTimeout(openSocket, 5000);
      }
    }
  };

  openSocket();

  return () => {
    closedByCaller = true;
    if (retryTimer) window.clearTimeout(retryTimer);
    if (ws && ws.readyState <= WebSocket.OPEN) {
      ws.close();
    }
  };
}
