import {
  ActiveFocusShift,
  AlarmItem,
  ChallengeQuestion,
  GroupMistakeBountyItem,
  HubData,
  IosSyncStatus,
  PendingOfflineCompletion,
  ScheduleConflictInfo,
  StudentUser,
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

  let body: ApiEnvelope<T> | null = null;
  try {
    body = (await res.json()) as ApiEnvelope<T>;
  } catch {
    body = null;
  }

  if (!res.ok || !body?.success) {
    const msg =
      body?.error?.message || 'Chưa thực hiện được thao tác này. Bạn thử lại sau ít giây nhé.';
    const code = body?.error?.code || 'HTTP_ERROR';
    throw new UserFacingError(msg, code, res.status);
  }

  return body.data;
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
