import { ChallengeQuestion, PendingOfflineCompletion, StudentUser } from '../types';

const AUTH_KEY = 'mc_ios_session_v1';
const GUIDE_HIDDEN_KEY = 'mc_ios_guide_hidden_v1';
const OFFLINE_DECK_KEY = 'mc_ios_offline_deck_v1';
const OUTBOX_KEY = 'mc_ios_pending_outbox_v1';

export interface StoredAuthSession {
  user: StudentUser;
  idToken: string;
  refreshToken: string;
}

export function loadStoredSession(): StoredAuthSession | null {
  try {
    const raw = localStorage.getItem(AUTH_KEY);
    if (!raw) return null;
    const parsed = JSON.parse(raw) as StoredAuthSession;
    if (!parsed?.idToken || !parsed?.user?.userId) return null;
    return parsed;
  } catch {
    return null;
  }
}

export function saveStoredSession(session: StoredAuthSession | null): void {
  try {
    if (!session) {
      localStorage.removeItem(AUTH_KEY);
      return;
    }
    localStorage.setItem(AUTH_KEY, JSON.stringify(session));
  } catch {
    // Safari Private Mode fallback
  }
}

export function isOnboardingHidden(): boolean {
  try {
    return localStorage.getItem(GUIDE_HIDDEN_KEY) === '1';
  } catch {
    return false;
  }
}

export function setOnboardingHidden(hidden: boolean): void {
  try {
    if (hidden) {
      localStorage.setItem(GUIDE_HIDDEN_KEY, '1');
    } else {
      localStorage.removeItem(GUIDE_HIDDEN_KEY);
    }
  } catch {
    // ignore
  }
}

export function saveOfflineDeck(items: ChallengeQuestion[]): void {
  try {
    if (!items.length) return;
    localStorage.setItem(OFFLINE_DECK_KEY, JSON.stringify(items));
  } catch {
    // ignore
  }
}

export function loadOfflineDeck(): ChallengeQuestion[] {
  try {
    const raw = localStorage.getItem(OFFLINE_DECK_KEY);
    if (!raw) return FALLBACK_LOCAL_QUESTIONS;
    const parsed = JSON.parse(raw) as ChallengeQuestion[];
    return Array.isArray(parsed) && parsed.length > 0 ? parsed : FALLBACK_LOCAL_QUESTIONS;
  } catch {
    return FALLBACK_LOCAL_QUESTIONS;
  }
}

export function loadPendingOutbox(): PendingOfflineCompletion[] {
  try {
    const raw = localStorage.getItem(OUTBOX_KEY);
    if (!raw) return [];
    const parsed = JSON.parse(raw) as PendingOfflineCompletion[];
    return Array.isArray(parsed) ? parsed : [];
  } catch {
    return [];
  }
}

export function enqueuePendingCompletion(item: PendingOfflineCompletion): void {
  const current = loadPendingOutbox();
  if (current.some((x) => x.idempotencyKey === item.idempotencyKey)) {
    return;
  }
  try {
    localStorage.setItem(OUTBOX_KEY, JSON.stringify([...current, item]));
  } catch {
    // ignore
  }
}

export function removePendingCompletion(idempotencyKey: string): void {
  const next = loadPendingOutbox().filter((x) => x.idempotencyKey !== idempotencyKey);
  try {
    localStorage.setItem(OUTBOX_KEY, JSON.stringify(next));
  } catch {
    // ignore
  }
}

function normalizeShortText(val: string): string {
  const clean = val.trim().toLowerCase().replace(/\s+/g, '').replace(',', '.');
  const num = Number(clean);
  if (!Number.isNaN(num) && clean !== '') {
    return Number.isInteger(num) ? String(num) : String(Number(num.toFixed(4)));
  }
  return clean;
}

export function gradeQuestionLocally(
  q: ChallengeQuestion,
  submission: {
    chosenOptionIndex?: number;
    trueFalseChoices?: boolean[];
    shortAnswerText?: string;
  }
): { isCorrect: boolean; messageVi: string } {
  if (q.questionFormat === 'multiple_choice') {
    const ok = submission.chosenOptionIndex === (q.correctIndex ?? 0);
    return {
      isCorrect: ok,
      messageVi: ok
        ? 'Đáp án chính xác! Đã lưu kết quả trên máy.'
        : 'Chưa đúng rồi, bạn đọc kỹ lại đề và chọn lại nhé.',
    };
  }

  if (q.questionFormat === 'true_false') {
    const stmts = q.statements || [];
    const choices = submission.trueFalseChoices || [];
    if (choices.length !== stmts.length) {
      return { isCorrect: false, messageVi: 'Bạn hãy chọn đủ Đúng hoặc Sai cho cả 4 ý.' };
    }
    const wrong = stmts
      .filter((s, idx) => Boolean(choices[idx]) !== Boolean(s.isTrue))
      .map((s) => s.key);
    if (wrong.length === 0) {
      return { isCorrect: true, messageVi: 'Cả 4 ý đều đúng! Đã lưu kết quả trên máy.' };
    }
    return {
      isCorrect: false,
      messageVi: `Còn nhầm ở ý ${wrong.join(', ')}. Bạn kiểm tra lại nhé.`,
    };
  }

  const raw = (submission.shortAnswerText || '').trim();
  const accepted = q.acceptedAnswers?.length
    ? q.acceptedAnswers
    : q.shortAnswerCanonical
      ? [q.shortAnswerCanonical]
      : [];
  const normSet = new Set(accepted.map((a) => normalizeShortText(a)));
  const ok = raw.length > 0 && normSet.has(normalizeShortText(raw));
  return {
    isCorrect: ok,
    messageVi: ok
      ? 'Đáp số chính xác! Đã lưu kết quả trên máy.'
      : 'Đáp số chưa khớp, bạn kiểm tra lại phép tính nhé.',
  };
}

export const FALLBACK_LOCAL_QUESTIONS: ChallengeQuestion[] = [
  {
    questionId: 'mc_ios_toan_mcq_01',
    subjectCode: 'TOAN',
    subjectLabelVi: 'Toán',
    gradeBand: 'Lớp 12',
    topicTitleVi: 'Đạo hàm và cực trị của hàm số',
    questionFormat: 'multiple_choice',
    formatLabelVi: 'Chọn 1 đáp án đúng',
    prompt: 'Cho hàm số y = x³ - 3x + 2. Giá trị cực đại của hàm số đã cho bằng bao nhiêu?',
    options: ['4', '0', '2', '-1'],
    correctIndex: 0,
    hintVi: 'Tính y\' = 3x² - 3 = 0 tìm hai nghiệm x = -1, x = 1 rồi thay x = -1 vào hàm số.',
    explanationVi: 'Tại x = -1 đạo hàm đổi dấu từ dương sang âm nên y(-1) = 4 là giá trị cực đại.',
  },
  {
    questionId: 'mc_ios_vatly_short_03',
    subjectCode: 'VAT_LY',
    subjectLabelVi: 'Vật lí',
    gradeBand: 'Lớp 12',
    topicTitleVi: 'Định luật Boyle về quá trình đẳng nhiệt',
    questionFormat: 'short_answer',
    formatLabelVi: 'Điền đáp số ngắn',
    prompt:
      'Một lượng khí lí tưởng có thể tích 6 lít ở áp suất 1,5 atm. Nếu nén đẳng nhiệt để áp suất tăng lên 3 atm thì thể tích khí còn lại bao nhiêu lít?',
    shortAnswerCanonical: '3',
    acceptedAnswers: ['3', '3,0', '3.0'],
    unitHintVi: 'Đơn vị: lít (chỉ điền số)',
    hintVi: 'Áp dụng công thức đẳng nhiệt: p₁ · V₁ = p₂ · V₂.',
    explanationVi: 'V₂ = (1,5 × 6) / 3 = 3 lít.',
  },
];
