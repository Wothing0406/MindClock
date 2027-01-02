import React, { useEffect, useMemo, useRef, useState } from 'react';
import { createPortal } from 'react-dom';
import { iosApi, UserFacingError } from '../lib/apiClient';
import {
  formatRemainingWaitVi,
  loadLocalAiBackups,
  mergeServerAndLocalBackups,
  removeLocalAiBackup,
  saveLocalAiBackup,
} from '../lib/aiBackupStore';
import { ALL_THPT_SUBJECTS, GRADE_LEVELS_VI } from '../lib/catalog';
import { splitExplanationSteps } from '../lib/mathChemFormatter';
import { soundEngine } from '../lib/soundEngine';
import {
  AiQuotaStatus,
  AiWorkBackupItem,
  CafeNpcPublicItem,
  ChallengeQuestion,
  ExamReviewItem,
  ExamStatementReviewItem,
  GeneratedExamQuestion,
  PacingScope,
  StudentUser,
} from '../types';
import { ExamMatrixVaultPanel } from './ExamMatrixVaultPanel';
import { MathInputKeypad } from './MathInputKeypad';
import { MathText, StepExplanationList } from './MathText';
import { QuestionDiagramCard } from './QuestionDiagramCard';

export interface StoredMistakeItem {
  questionId: string;
  subjectCode: string;
  topicTitleVi: string;
  stem: string;
  whereWentWrongVi: string;
  howToFixVi: string;
  savedAtIso: string;
}

interface AiPracticeAndTutorScreenProps {
  user: StudentUser;
  initialSubTab?: 'exam' | 'matrix' | 'tutor' | 'advisors';
  initialSubjectCode?: string;
  initialQuestionCount?: number;
  initialTimedExam?: boolean;
  repairMistakesMode?: boolean;
  activeGroupId?: string | null;
  onClose?: () => void;
  onRefreshHub: () => Promise<void>;
}

interface SingleQuestionCheckResult {
  isCorrect: boolean;
  earnedPoints: number;
  maxPoints: number;
  answerVi: string;
  whereWentWrongVi?: string;
  stepLines: string[];
  formulaVi?: string;
  statementReviews?: ExamStatementReviewItem[];
}

const MISTAKE_BOOK_KEY = 'mc_mistake_notebook_v1';

const SUBJECT_LIST: Array<{ code: string; label: string }> = ALL_THPT_SUBJECTS.map((s) => ({
  code: s.code,
  label: s.labelVi,
}));

const DEFAULT_ROLE_RULES_VI = [
  {
    id: 'tutor_socratic',
    titleVi: 'Trợ giảng gợi mở từng bước',
    ruleVi: 'Chỉ gợi ý đúng 1 bước tiếp theo, không chép hộ đáp số cuối để bạn tự hiểu bài.',
  },
  {
    id: 'exam_generator',
    titleVi: 'Bộ đề bám sát tuần học trên lớp',
    ruleVi: 'Đủ 12 môn gồm Công nghệ (Công nghiệp) và Công nghệ (Nông nghiệp), không ra bài chưa học.',
  },
  {
    id: 'vision_grader',
    titleVi: 'Chấm bài viết tay an toàn',
    ruleVi: 'Ảnh mờ hoặc thiếu chữ sẽ ghi nhận chưa chắc chắn để bạn kiểm tra lại, không chấm sai oan.',
  },
];

const PACING_SCOPE_OPTIONS: Array<{ value: PacingScope; label: string; hintVi: string }> = [
  {
    value: 'auto',
    label: 'Theo tuần học',
    hintVi: 'Tự khớp tiến độ tuần học hiện tại trên lớp, không ra trước bài chưa học.',
  },
  {
    value: 'hk1',
    label: 'Học kì 1',
    hintVi: 'Chỉ ra các chương Học kì 1 để ôn kiểm tra giữa kì & cuối kì 1.',
  },
  {
    value: 'hk2',
    label: 'Học kì 2',
    hintVi: 'Tập trung trọng tâm Học kì 2 kết hợp nền tảng cốt lõi.',
  },
  {
    value: 'full_year',
    label: 'Tổng ôn năm',
    hintVi: 'Bao quát toàn bộ chương trình cả năm để luyện đề tổng hợp.',
  },
];

const FALLBACK_NPCS: CafeNpcPublicItem[] = [
  { npcId: 'thay-kien-toan', name: 'Thầy Kiên Toán', roleVi: 'Cố vấn Toán THPT', subjectCode: 'TOAN' },
  { npcId: 'anh-hai-ly', name: 'Anh Hải Lý', roleVi: 'Cố vấn Vật lí', subjectCode: 'VAT_LY' },
  { npcId: 'chi-trang-hoa', name: 'Chị Trang Hóa', roleVi: 'Cố vấn Hóa học', subjectCode: 'HOA_HOC' },
  { npcId: 'ms-vy-anh', name: 'Ms Vy Anh', roleVi: 'Cố vấn Tiếng Anh', subjectCode: 'TIENG_ANH' },
  { npcId: 'minh-barista', name: 'Minh Barista', roleVi: 'Chủ Quán Cafe Học Tập', subjectCode: null },
  { npcId: 'linh-ban-hoc', name: 'Linh Bạn Học', roleVi: 'Bạn cùng bàn giữ nhịp', subjectCode: null },
];

function randomUuidV4(): string {
  if (typeof crypto !== 'undefined' && 'randomUUID' in crypto) {
    return crypto.randomUUID();
  }
  return 'xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx'.replace(/[xy]/g, (c) => {
    const r = (Math.random() * 16) | 0;
    const v = c === 'x' ? r : (r & 0x3) | 0x8;
    return v.toString(16);
  });
}

function loadMistakes(): StoredMistakeItem[] {
  try {
    const raw = localStorage.getItem(MISTAKE_BOOK_KEY);
    if (!raw) return [];
    const parsed = JSON.parse(raw) as StoredMistakeItem[];
    return Array.isArray(parsed) ? parsed : [];
  } catch {
    return [];
  }
}

function saveMistakes(items: StoredMistakeItem[]): void {
  try {
    localStorage.setItem(MISTAKE_BOOK_KEY, JSON.stringify(items.slice(0, 30)));
  } catch {
    return;
  }
}

interface ExamDraftAnswer {
  chosenOptionIndex?: number;
  trueFalseChoices: Array<boolean | null>;
  shortAnswerText: string;
  handwrittenImageBase64?: string;
  handwrittenMimeType?: string;
  handwrittenFileName?: string;
  elapsedMs: number;
}

function normalizeFormat(fmt: string): 'multiple_choice' | 'true_false' | 'short_answer' {
  const upper = (fmt || '').toUpperCase();
  if (upper.includes('TRUE_FALSE')) return 'true_false';
  if (upper.includes('SHORT')) return 'short_answer';
  return 'multiple_choice';
}

function toDiagramQuestion(q: GeneratedExamQuestion): ChallengeQuestion {
  const fmt = normalizeFormat(q.questionFormat);
  const subjObj = SUBJECT_LIST.find((s) => s.code === q.subject) || SUBJECT_LIST[0];
  return {
    questionId: q.id,
    subjectCode: q.subject || 'TOAN',
    subjectLabelVi: subjObj.label,
    gradeBand: q.grade || 'Lớp 12',
    topicTitleVi: q.topicTitleVi || subjObj.label,
    questionFormat: fmt,
    formatLabelVi:
      fmt === 'true_false'
        ? 'Đúng / Sai 4 ý'
        : fmt === 'short_answer'
          ? 'Điền đáp số ngắn'
          : 'Chọn 1 đáp án',
    prompt: [q.contextPassageVi, q.stem].filter(Boolean).join('\n\n'),
    diagramSpec: q.diagramSpec ?? null,
    options: q.options,
  };
}

export function loadStoredMistakes(): StoredMistakeItem[] {
  return loadMistakes();
}

export const AiPracticeAndTutorScreen: React.FC<AiPracticeAndTutorScreenProps> = ({
  user,
  initialSubTab = 'exam',
  initialSubjectCode,
  initialQuestionCount,
  initialTimedExam,
  repairMistakesMode = false,
  activeGroupId = null,
  onClose,
  onRefreshHub,
}) => {
  const [subTab, setSubTab] = useState<'exam' | 'matrix' | 'tutor' | 'advisors'>(initialSubTab);
  const [subjectCode, setSubjectCode] = useState<string>(
    initialSubjectCode || user.selectedSubjects?.[0] || 'TOAN'
  );
  const [gradeLevel, setGradeLevel] = useState<string>(user.gradeBand || 'Lớp 12');
  const [pacingScope, setPacingScope] = useState<PacingScope>('auto');
  const [topicId, setTopicId] = useState<string>('');
  const [questionCount, setQuestionCount] = useState<number>(initialQuestionCount || 12);
  const [timedExam, setTimedExam] = useState<boolean>(Boolean(initialTimedExam));
  const [examDeadline, setExamDeadline] = useState<string | undefined>();
  const [showSetupPopup, setShowSetupPopup] = useState<boolean>(false);
  useEffect(() => {
    if (subjectCode !== 'TIENG_ANH' && questionCount > 28) setQuestionCount(28);
  }, [subjectCode, questionCount]);
  const [instantChecked, setInstantChecked] = useState<Record<string, SingleQuestionCheckResult>>({});
  const [checkingSingleId, setCheckingSingleId] = useState<string | null>(null);
  const [expandedCorrectIds, setExpandedCorrectIds] = useState<Record<string, boolean>>({});
  const [confirmSubmitIncomplete, setConfirmSubmitIncomplete] = useState<boolean>(false);
  const [showKeypad, setShowKeypad] = useState<boolean>(false);
  const [readingLockSec, setReadingLockSec] = useState<number>(0);
  const [totalExamSec, setTotalExamSec] = useState<number>(0);
  const [remainingExamSec, setRemainingExamSec] = useState<number>(0);
  const [currentQuestionSec, setCurrentQuestionSec] = useState<number>(0);
  const [burnPausedIdle, setBurnPausedIdle] = useState<boolean>(false);
  const [showPaletteDrawer, setShowPaletteDrawer] = useState<boolean>(false);
  const [confirmExitArena, setConfirmExitArena] = useState<boolean>(false);
  const [inExamRoom, setInExamRoom] = useState<boolean>(false);
  const [flaggedQuestionIds, setFlaggedQuestionIds] = useState<Record<string, boolean>>({});
  const lastInteractionEpochRef = useRef<number>(Date.now());
  const [masteryBeforeAfter, setMasteryBeforeAfter] = useState<{
    before: number;
    after: number;
  } | null>(null);

  const [questions, setQuestions] = useState<GeneratedExamQuestion[]>([]);
  const [currentIdx, setCurrentIdx] = useState<number>(0);
  const [drafts, setDrafts] = useState<Record<string, ExamDraftAnswer>>({});
  const [loadingExam, setLoadingExam] = useState<boolean>(false);
  const [gradingExam, setGradingExam] = useState<boolean>(false);
  const [examErrorVi, setExamErrorVi] = useState<string | null>(null);
  const [burnSeconds, setBurnSeconds] = useState<number>(0);
  const [blurCount, setBlurCount] = useState<number>(0);
  const [gradeSummary, setGradeSummary] = useState<{
    totalQuestions: number;
    correctCount: number;
    scaledTenPointScore: number;
    burnedMinutes: number;
    earnedCoins: number;
    reviews: ExamReviewItem[];
  } | null>(null);
  const [mistakes, setMistakes] = useState<StoredMistakeItem[]>(() => loadMistakes());
  const questionEnterEpochRef = useRef<number>(Date.now());

  // Trợ giảng từng bước + Giọng đọc
  const [tutorInput, setTutorInput] = useState<string>('');
  const [tutorTurns, setTutorTurns] = useState<
    Array<{ role: 'student' | 'assistant'; text: string; followUp?: string }>
  >([]);
  const [tutorBusy, setTutorBusy] = useState<boolean>(false);
  const [speakingIdx, setSpeakingIdx] = useState<number | null>(null);
  const speechSessionIdRef = useRef<string>('');
  const clientTutorSessionRef = useRef<string>(randomUuidV4());

  // 6 Cố vấn Quán Cafe
  const [npcs, setNpcs] = useState<CafeNpcPublicItem[]>(FALLBACK_NPCS);
  const [selectedNpcId, setSelectedNpcId] = useState<string>('thay-kien-toan');
  const [npcInput, setNpcInput] = useState<string>('');
  const [npcBusy, setNpcBusy] = useState<boolean>(false);
  const [npcReply, setNpcReply] = useState<{
    npcName: string;
    replyTextVi: string;
    followUpHintVi: string;
  } | null>(null);

  // Trạng thái lượt trợ lý, Nguyên tắc sử dụng & Sao lưu tự động khi gần hết lượt
  const [aiQuota, setAiQuota] = useState<AiQuotaStatus | null>(null);
  const [aiBackups, setAiBackups] = useState<AiWorkBackupItem[]>(() => loadLocalAiBackups());
  const [showRoleGuide, setShowRoleGuide] = useState<boolean>(false);
  const [autoResumeNotice, setAutoResumeNotice] = useState<string | null>(null);
  const [resumingBackupId, setResumingBackupId] = useState<string | null>(null);
  const [quotaTickEpoch, setQuotaTickEpoch] = useState<number>(() => Date.now());
  const resumingLockRef = useRef<boolean>(false);

  const syncAiQuotaAndBackups = () => {
    const fetchFn = iosApi.fetchAiQuotaStatus;
    if (typeof fetchFn !== 'function') {
      setAiBackups(loadLocalAiBackups());
      return;
    }
    Promise.resolve(fetchFn())
      .then((snap) => {
        if (!snap) return;
        setAiQuota(snap);
        setAiBackups(mergeServerAndLocalBackups(snap.activeBackups || []));
      })
      .catch(() => {
        setAiBackups(loadLocalAiBackups());
      });
  };

  useEffect(() => {
    syncAiQuotaAndBackups();
    iosApi
      .fetchCafeNpcs()
      .then((list) => {
        if (list.length > 0) {
          setNpcs(list);
          setSelectedNpcId(list[0].npcId);
        }
      })
      .catch(() => undefined);
  }, []);

  useEffect(() => {
    if (subTab !== 'exam' || questions.length === 0 || gradeSummary !== null) {
      return;
    }
    const markActive = () => {
      lastInteractionEpochRef.current = Date.now();
      setBurnPausedIdle(false);
    };
    const timer = window.setInterval(() => {
      const idleSec = Math.floor((Date.now() - lastInteractionEpochRef.current) / 1000);
      if (document.visibilityState === 'visible') {
        setCurrentQuestionSec((prev) => prev + 1);
        if (idleSec <= 45) {
          setBurnPausedIdle(false);
          setBurnSeconds((prev) => prev + 1);
        } else {
          setBurnPausedIdle(true);
        }
      } else {
        setBurnPausedIdle(true);
      }
      setReadingLockSec((prev) => (prev > 0 ? prev - 1 : 0));
      setRemainingExamSec((prev) => {
        if (timedExam && examDeadline) {
          const deadline = Date.parse(examDeadline);
          if (Number.isFinite(deadline)) return Math.max(0, Math.ceil((deadline - Date.now()) / 1000));
        }
        return prev <= 1 ? 0 : prev - 1;
      });
    }, 1000);

    const onVis = () => {
      if (document.visibilityState === 'hidden') {
        setBlurCount((prev) => prev + 1);
        setBurnPausedIdle(true);
      } else {
        lastInteractionEpochRef.current = Date.now();
        setBurnPausedIdle(false);
      }
    };
    const onWindowBlur = () => {
      if (timedExam && document.visibilityState === 'visible') {
        setBlurCount((prev) => prev + 1);
      }
    };
    window.addEventListener('pointerdown', markActive, { passive: true });
    window.addEventListener('keydown', markActive);
    document.addEventListener('visibilitychange', onVis);
    window.addEventListener('blur', onWindowBlur);
    return () => {
      window.clearInterval(timer);
      window.removeEventListener('pointerdown', markActive);
      window.removeEventListener('keydown', markActive);
      document.removeEventListener('visibilitychange', onVis);
      window.removeEventListener('blur', onWindowBlur);
    };
  }, [subTab, questions.length, gradeSummary, timedExam, examDeadline]);

  useEffect(() => {
    setCurrentQuestionSec(0);
    setConfirmSubmitIncomplete(false);
    lastInteractionEpochRef.current = Date.now();
    if (!timedExam || subTab !== 'exam' || questions.length === 0 || gradeSummary !== null) {
      setReadingLockSec(0);
      return;
    }
    const q = questions[currentIdx];
    const d = q ? drafts[q.id] : undefined;
    const alreadyAnswered = q ? isQuestionAnswered(q, d) : false;
    setReadingLockSec(alreadyAnswered ? 0 : 2);
  }, [currentIdx, timedExam, subTab, questions.length, gradeSummary]);

  useEffect(() => {
    if (
      timedExam &&
      subTab === 'exam' &&
      questions.length > 0 &&
      gradeSummary === null &&
      remainingExamSec === 0 &&
      burnSeconds >= 3 &&
      !gradingExam
    ) {
      void handleSubmitExam(true);
    }
  }, [timedExam, subTab, questions.length, gradeSummary, remainingExamSec, burnSeconds, gradingExam]);

  const availableTopics = useMemo(() => {
    const found = ALL_THPT_SUBJECTS.find((s) => s.code === subjectCode);
    return found?.defaultTopics || [];
  }, [subjectCode]);

  const handleGenerateExam = async () => {
    if (loadingExam) return;
    soundEngine.playUiTap();
    setShowSetupPopup(false);
    setInExamRoom(true);
    setLoadingExam(true);
    setExamErrorVi(null);
    setGradeSummary(null);
    setInstantChecked({});
    setExpandedCorrectIds({});
    setConfirmSubmitIncomplete(false);
    try {
      const weakFromBook = mistakes
        .filter((m) => m.subjectCode === subjectCode)
        .map((m) => m.topicTitleVi)
        .slice(0, 4);
      const beforeProf = await iosApi
        .fetchSubjectLearningProfile(subjectCode, gradeLevel)
        .catch(() => null);
      const prevQuestionIds = questions.map((q) => q.id).filter(Boolean).slice(0, 40);
      const res = await iosApi.generateAiPracticeExam({
        subjectCode,
        gradeLevel,
        topicId: topicId || undefined,
        questionCount,
        timedExam,
        pacingScope,
        excludeQuestionIds: prevQuestionIds.length > 0 ? prevQuestionIds : undefined,
        weakTopics: repairMistakesMode || weakFromBook.length > 0 ? weakFromBook : undefined,
      });
      if (res.aiQuota) {
        setAiQuota(res.aiQuota);
      }
      if (beforeProf) {
        setMasteryBeforeAfter({ before: beforeProf.masteryPercent, after: beforeProf.masteryPercent });
      }
      if (!res.questions.length) {
        setExamErrorVi('Chưa lấy được bộ câu hỏi mới. Bạn bấm thử lại nhé.');
        return;
      }
      const nextDrafts: Record<string, ExamDraftAnswer> = {};
      for (const q of res.questions) {
        nextDrafts[q.id] = {
          trueFalseChoices: [null, null, null, null],
          shortAnswerText: '',
          elapsedMs: 0,
        };
      }
      const durationMins =
        res.questions.length >= 20
          ? subjectCode === 'TOAN'
            ? 90
            : 50
          : Math.max(6, Math.round(res.questions.length * 3.5));
      const totalSec = durationMins * 60;
      const serverDeadline = res.examEndsAt ? Date.parse(res.examEndsAt) : NaN;
      const remainingSec = Number.isFinite(serverDeadline)
        ? Math.max(0, Math.min(totalSec, Math.ceil((serverDeadline - Date.now()) / 1000)))
        : totalSec;
      setExamDeadline(res.examEndsAt);
      setQuestions(res.questions);
      setDrafts(nextDrafts);
      setFlaggedQuestionIds({});
      setShowPaletteDrawer(false);
      setConfirmExitArena(false);
      setCurrentIdx(0);
      setBurnSeconds(0);
      setBurnPausedIdle(false);
      setBlurCount(0);
      setTotalExamSec(totalSec);
      setRemainingExamSec(remainingSec);
      setCurrentQuestionSec(0);
      setReadingLockSec(timedExam ? 2 : 0);
      lastInteractionEpochRef.current = Date.now();
      questionEnterEpochRef.current = Date.now();
    } catch (err) {
      if (err instanceof UserFacingError && (err.code === 'AI_QUOTA_BACKED_UP' || err.status === 429)) {
        const det = err.details || {};
        const qs = det.quotaStatus as AiQuotaStatus | undefined;
        const bk = det.backup as AiWorkBackupItem | undefined;
        if (qs) setAiQuota(qs);
        if (bk) {
          setAiBackups(saveLocalAiBackup(bk));
        } else {
          const fallbackBk: AiWorkBackupItem = {
            id: `local_examgen_${Date.now()}`,
            clientBackupId: `examgen_${subjectCode}_${questionCount}_${pacingScope}`,
            taskType: 'exam_generate',
            subjectCode,
            titleVi: `Tạo đề ${questionCount} câu (${subjectCode})`,
            payload: { subjectCode, gradeLevel, topicId, questionCount, timedExam, pacingScope },
            status: 'pending_resume',
            reason: 'exhausted',
            resumeAfterIso: qs?.resetAtIso || new Date(Date.now() + 60_000).toISOString(),
          };
          setAiBackups(saveLocalAiBackup(fallbackBk));
        }
        setInExamRoom(false);
        setAutoResumeNotice('Yêu cầu tạo đề đã được lưu lại. Hệ thống sẽ tự tạo tiếp ngay khi hồi lượt.');
        return;
      }
      setExamErrorVi(err instanceof Error ? err.message : 'Chưa tải được đề luyện lúc này.');
    } finally {
      setLoadingExam(false);
    }
  };

  const updateCurrentElapsed = () => {
    const curQ = questions[currentIdx];
    if (!curQ) return;
    const delta = Math.max(0, Date.now() - questionEnterEpochRef.current);
    questionEnterEpochRef.current = Date.now();
    setDrafts((prev) => {
      const existing = prev[curQ.id];
      if (!existing) return prev;
      return {
        ...prev,
        [curQ.id]: {
          ...existing,
          elapsedMs: existing.elapsedMs + delta,
        },
      };
    });
  };

  const isQuestionAnswered = (q: GeneratedExamQuestion, d?: ExamDraftAnswer): boolean => {
    if (!d) return false;
    if (d.handwrittenImageBase64) return true;
    const fmt = normalizeFormat(q.questionFormat);
    if (fmt === 'multiple_choice') return typeof d.chosenOptionIndex === 'number';
    if (fmt === 'true_false') return d.trueFalseChoices.every((v) => v !== null);
    return d.shortAnswerText.trim().length > 0;
  };

  const handleAttachWorkPhoto = (qId: string, file: File | null) => {
    if (!file) return;
    const reader = new FileReader();
    reader.onload = () => {
      const result = String(reader.result || '');
      const commaIdx = result.indexOf(',');
      const b64 = commaIdx >= 0 ? result.slice(commaIdx + 1) : result;
      setDrafts((prev) => ({
        ...prev,
        [qId]: {
          ...(prev[qId] || {
            trueFalseChoices: [null, null, null, null],
            shortAnswerText: '',
            elapsedMs: 0,
          }),
          handwrittenImageBase64: b64,
          handwrittenMimeType: file.type || 'image/jpeg',
          handwrittenFileName: file.name,
        },
      }));
      soundEngine.playUiTap();
    };
    reader.readAsDataURL(file);
  };

  const evaluateQuestionLocallyFallback = (
    q: GeneratedExamQuestion,
    d: ExamDraftAnswer
  ): SingleQuestionCheckResult => {
    const fmt = normalizeFormat(q.questionFormat);
    let isCorrect = false;
    let earnedPoints = 0;
    let maxPoints = fmt === 'true_false' ? 1.0 : q.subject === 'TOAN' && fmt === 'short_answer' ? 0.5 : 0.25;
    let answerVi = q.solution?.correctAnswerVi || '';
    let whereWentWrongVi: string | undefined;
    let statementReviews: ExamStatementReviewItem[] | undefined;

    if (fmt === 'multiple_choice') {
      const cIdx = typeof q.correctIndex === 'number' ? q.correctIndex : 0;
      isCorrect = d.chosenOptionIndex === cIdx;
      earnedPoints = isCorrect ? 0.25 : 0;
      const opts = q.options || [];
      if (!answerVi) {
        const letter = ['A', 'B', 'C', 'D'][cIdx] || 'A';
        answerVi = opts[cIdx] ? `${letter}. ${opts[cIdx].replace(/^[A-D][.:)]\s*/i, '')}` : letter;
      }
    } else if (fmt === 'true_false') {
      const stmts = (q.statements || []).slice(0, 4);
      let matched = 0;
      const wrongLines: string[] = [];
      statementReviews = stmts.map((s, idx) => {
        const key = s.key || s.label || ['a', 'b', 'c', 'd'][idx];
        const truth = Boolean(s.isTrue);
        const picked = d.trueFalseChoices[idx] ?? null;
        const ok = picked !== null && picked === truth;
        if (ok) matched += 1;
        else if (s.explanationVi) wrongLines.push(s.explanationVi);
        return {
          key,
          textVi: s.textVi || s.text || '',
          studentChoice: picked,
          correctChoice: truth,
          isCorrect: ok,
          explanationVi: s.explanationVi || '',
        };
      });
      const ptTable: Record<number, number> = { 4: 1.0, 3: 0.5, 2: 0.25, 1: 0.1, 0: 0 };
      earnedPoints = ptTable[matched] ?? 0;
      isCorrect = stmts.length === 4 && matched === 4;
      if (!answerVi) {
        answerVi = stmts
          .map((s, idx) => `${s.key || ['a', 'b', 'c', 'd'][idx]}) ${s.isTrue ? 'Đúng' : 'Sai'}`)
          .join(' · ');
      }
      if (!isCorrect && wrongLines.length > 0) {
        whereWentWrongVi = `Đúng ${matched}/4 ý (${earnedPoints.toFixed(2)}đ):\n${wrongLines.join('\n')}`;
      }
    } else {
      const stripUnit = (v: string) =>
        v
          .trim()
          .toLowerCase()
          .replace(/\s*(?:m|cm|mm|km|km\/h|m\/s|s|v|a|gam|g|kg|phút|giờ|m²|m³|atm)$/i, '')
          .replace(/\s+/g, '')
          .replace(',', '.');
      const cleanIn = stripUnit(d.shortAnswerText);
      const numIn = Number(cleanIn);
      const acc = [q.shortAnswer?.canonical || '', ...(q.shortAnswer?.acceptedAnswers || [])]
        .map(stripUnit)
        .filter(Boolean);
      const numericMatch =
        cleanIn.length > 0 &&
        Number.isFinite(numIn) &&
        acc.some((target) => {
          const tNum = Number(target);
          return Number.isFinite(tNum) && Math.abs(tNum - numIn) <= 1e-6;
        });
      isCorrect = cleanIn.length > 0 && (acc.includes(cleanIn) || numericMatch);
      earnedPoints = isCorrect ? maxPoints : 0;
      if (!answerVi) {
        answerVi = q.shortAnswer?.canonical || 'Xem lời giải bên dưới';
      }
    }

    const rawSol = q.solution?.stepByStepSolutionVi || q.explanationVi || '';
    const stepLines = splitExplanationSteps(rawSol);
    return {
      isCorrect,
      earnedPoints,
      maxPoints,
      answerVi,
      whereWentWrongVi,
      stepLines:
        stepLines.length > 0
          ? stepLines
          : ['Đối chiếu lại giả thiết đề bài và công thức cốt lõi của chương này.'],
      formulaVi: q.solution?.keyFormulaVi || undefined,
      statementReviews,
    };
  };

  const handleGradeSingleQuestion = async () => {
    if (!curQuestion || !curDraft || timedExam || checkingSingleId) return;
    if (!isQuestionAnswered(curQuestion, curDraft)) return;
    updateCurrentElapsed();
    soundEngine.playUiTap();
    setCheckingSingleId(curQuestion.id);

    const fmt = normalizeFormat(curQuestion.questionFormat);
    let checkRes: SingleQuestionCheckResult | null = null;
    try {
      const serverGrade = await iosApi.gradeAiPracticeExam({
        submissions: [
          {
            questionId: curQuestion.id,
            chosenOptionIndex: fmt === 'multiple_choice' ? curDraft.chosenOptionIndex : undefined,
            trueFalseChoices: fmt === 'true_false' ? curDraft.trueFalseChoices.slice(0, 4) : undefined,
            shortAnswerText: fmt === 'short_answer' ? curDraft.shortAnswerText.trim() : undefined,
            handwrittenImageBase64: curDraft.handwrittenImageBase64,
            handwrittenMimeType: curDraft.handwrittenMimeType,
            elapsedMs: Math.max(2500, curDraft.elapsedMs || currentQuestionSec * 1000),
          },
        ],
        blurCount,
        totalElapsedMs: Math.max(2500, burnSeconds * 1000),
      });
      const rev = serverGrade.reviews[0];
      if (rev) {
        const lines =
          rev.stepLines && rev.stepLines.length > 0
            ? rev.stepLines
            : splitExplanationSteps(rev.explanationVi);
        checkRes = {
          isCorrect: rev.isCorrect,
          earnedPoints: rev.earnedPoints,
          maxPoints: rev.maxPoints,
          answerVi: rev.correctAnswerDisplayVi,
          whereWentWrongVi: rev.whereWentWrongVi,
          stepLines:
            lines.length > 0
              ? lines
              : ['Đối chiếu các bước tính với đáp án chuẩn bên trên.'],
          formulaVi: rev.keyFormulaVi,
          statementReviews: rev.statementReviews,
        };
      }
    } catch (err) {
      if (curQuestion.id.startsWith('vne1_')) {
        setExamErrorVi(err instanceof Error ? err.message : 'Chưa chấm được câu này. Bạn hãy thử lại.');
        setCheckingSingleId(null);
        return;
      }
      checkRes = null;
    }

    if (!checkRes) {
      if (curQuestion.id.startsWith('vne1_')) {
        setExamErrorVi('Chưa nhận được kết quả chấm. Bạn hãy thử lại.');
        setCheckingSingleId(null);
        return;
      }
      checkRes = evaluateQuestionLocallyFallback(curQuestion, curDraft);
    }

    if (checkRes.isCorrect) {
      soundEngine.playRewardChime('correct');
    }
    setInstantChecked((prev) => ({
      ...prev,
      [curQuestion.id]: checkRes!,
    }));

    // Ghi nhận tiến độ học câu này ngay lập tức để học sinh rời phòng giữa chừng vẫn không mất kết quả
    if (!curQuestion.id.startsWith('vne1_')) void iosApi
      .recordLearningAttempt({
        questionId: curQuestion.id,
        subjectCode,
        gradeBand: gradeLevel,
        topicId: curQuestion.topic || 'tong_hop',
        topicTitleVi: curQuestion.topicTitleVi || 'Ôn tập',
        isCorrect: checkRes.isCorrect,
        focusMinutesDelta: 0,
      })
      .catch(() => undefined);

    setCheckingSingleId(null);
  };

  const handleSubmitExam = async (forceSubmit = false) => {
    if (gradingExam || !questions.length) return;
    const answeredCount = questions.filter((q) => isQuestionAnswered(q, drafts[q.id])).length;
    const unansweredCount = questions.length - answeredCount;
    if (!forceSubmit && unansweredCount > 0 && remainingExamSec > 0 && !confirmSubmitIncomplete) {
      soundEngine.playUiTap();
      setConfirmSubmitIncomplete(true);
      return;
    }
    setConfirmSubmitIncomplete(false);
    updateCurrentElapsed();
    soundEngine.playUiTap();
    setGradingExam(true);
    setExamErrorVi(null);
    try {
      const submissions = questions.map((q) => {
        const d = drafts[q.id] || {
          trueFalseChoices: [null, null, null, null],
          shortAnswerText: '',
          elapsedMs: 4000,
        };
        const fmt = normalizeFormat(q.questionFormat);
        return {
          questionId: q.id,
          chosenOptionIndex: fmt === 'multiple_choice' ? d.chosenOptionIndex : undefined,
          trueFalseChoices: fmt === 'true_false' ? d.trueFalseChoices.slice(0, 4) : undefined,
          shortAnswerText: fmt === 'short_answer' ? d.shortAnswerText.trim() : undefined,
          handwrittenImageBase64: d.handwrittenImageBase64,
          handwrittenMimeType: d.handwrittenMimeType,
          elapsedMs: Math.max(2600, d.elapsedMs || Math.floor((burnSeconds * 1000) / questions.length)),
        };
      });

      const res = await iosApi.gradeAiPracticeExam({
        submissions,
        blurCount,
        totalElapsedMs: burnSeconds * 1000,
      });

      const burnedMinutes = answeredCount > 0 ? Math.max(1, Math.round(burnSeconds / 60)) : 0;
      let earnedCoins = 0;
      const isReviewedEnglishSession = questions.every((q) => q.id.startsWith('vne1_'));

      // Chỉ ghi bổ sung những câu chưa được ghi lúc bấm "Chấm câu này" + cộng số phút đốt giờ thật
      if (!isReviewedEnglishSession) await Promise.all(
        res.reviews.map((rev, idx) => {
          const alreadyRecordedSingle = Boolean(instantChecked[rev.questionId]);
          if (alreadyRecordedSingle && idx !== 0) return Promise.resolve();
          return iosApi
            .recordLearningAttempt({
              questionId: rev.questionId,
              subjectCode,
              gradeBand: gradeLevel,
              topicId: questions[idx]?.topic || 'tong_hop',
              topicTitleVi: rev.topicTitleVi || questions[idx]?.topicTitleVi || 'Ôn tập',
              isCorrect: rev.isCorrect,
              focusMinutesDelta: idx === 0 ? burnedMinutes : 0,
            })
            .catch(() => undefined);
        })
      );

      if (!isReviewedEnglishSession && res.correctCount > 0 && burnedMinutes >= 1) {
        try {
          const reward = await iosApi.earnWalletReward({
            sourceType: 'burn_clock',
            sourceId: `web_exam_${Date.now()}`,
            durationMinutes: Math.max(5, burnedMinutes),
            idempotencyKey: `exam_earn_${randomUuidV4()}`,
          });
          earnedCoins = reward.earnedCoins;
        } catch {
          earnedCoins = 0;
        }
      }

      const afterProf = await iosApi
        .fetchSubjectLearningProfile(subjectCode, gradeLevel)
        .catch(() => null);
      if (res.effectivenessDelta && typeof res.effectivenessDelta.postMasteryPercent === 'number') {
        setMasteryBeforeAfter({
          before: res.effectivenessDelta.preMasteryPercent ?? 50,
          after: res.effectivenessDelta.postMasteryPercent,
        });
      } else if (afterProf) {
        setMasteryBeforeAfter((prev) => ({
          before: prev ? prev.before : afterProf.masteryPercent,
          after: afterProf.masteryPercent,
        }));
      }

      const nextMistakes = [...mistakes];
      for (const rev of res.reviews) {
        if (!rev.isCorrect) {
          const existsIdx = nextMistakes.findIndex((m) => m.questionId === rev.questionId);
          const entry: StoredMistakeItem = {
            questionId: rev.questionId,
            subjectCode,
            topicTitleVi: rev.topicTitleVi || 'Chuyên đề cần củng cố',
            stem: rev.stem || '',
            whereWentWrongVi: rev.whereWentWrongVi || 'Nhầm bước biến đổi hoặc điều kiện xác định.',
            howToFixVi: rev.howToFixVi || rev.explanationVi || 'Xem lại các bước giải ngắn gọn.',
            savedAtIso: new Date().toISOString(),
          };
          if (existsIdx >= 0) {
            nextMistakes[existsIdx] = entry;
          } else {
            nextMistakes.unshift(entry);
          }
        } else {
          const solvedIdx = nextMistakes.findIndex((m) => m.questionId === rev.questionId);
          if (solvedIdx >= 0) {
            nextMistakes.splice(solvedIdx, 1);
          }
        }
      }
      setMistakes(nextMistakes);
      saveMistakes(nextMistakes);

      setGradeSummary({
        totalQuestions: res.totalQuestions,
        correctCount: res.correctCount,
        scaledTenPointScore: res.scaledTenPointScore,
        burnedMinutes,
        earnedCoins,
        reviews: res.reviews,
      });
      soundEngine.playRewardChime(res.correctCount === res.totalQuestions ? 'streak' : 'correct');
      await onRefreshHub();
    } catch (err) {
      setExamErrorVi(err instanceof Error ? err.message : 'Chưa chấm được bài làm lúc này.');
    } finally {
      setGradingExam(false);
    }
  };

  const handleAskTutor = async (e: React.FormEvent) => {
    e.preventDefault();
    const qText = tutorInput.trim();
    if (!qText || tutorBusy) return;
    soundEngine.playUiTap();
    setTutorBusy(true);
    const nextStudentTurn = { role: 'student' as const, text: qText };
    const historyForApi = [...tutorTurns, nextStudentTurn].map((t) => ({
      role: t.role,
      text: t.text,
    }));
    setTutorTurns((prev) => [...prev, nextStudentTurn]);
    setTutorInput('');
    try {
      const subjLabel = SUBJECT_LIST.find((s) => s.code === subjectCode)?.label || 'Toán';
      const reply = await iosApi.askAiStudyTutor({
        clientSessionId: clientTutorSessionRef.current,
        subjectCode,
        gradeLevel: user.gradeBand || 'Lớp 12',
        taskTitle: `Ôn tập môn ${subjLabel}`,
        questionText: qText,
        recentTurns: historyForApi,
      });
      if (reply.aiQuota) {
        setAiQuota(reply.aiQuota);
      }
      setTutorTurns((prev) => [
        ...prev,
        {
          role: 'assistant',
          text: reply.messageVi,
          followUp: reply.nextQuestionVi,
        },
      ]);
      soundEngine.playRewardChime('correct');
    } catch (err) {
      if (err instanceof UserFacingError && (err.code === 'AI_QUOTA_BACKED_UP' || err.status === 429)) {
        const det = err.details || {};
        const qs = det.quotaStatus as AiQuotaStatus | undefined;
        const bk = det.backup as AiWorkBackupItem | undefined;
        if (qs) setAiQuota(qs);
        const savedEntry: AiWorkBackupItem = bk || {
          id: `local_tutor_${Date.now()}`,
          clientBackupId: `tutor_${clientTutorSessionRef.current}_${tutorTurns.length}`,
          taskType: 'tutor_ask',
          subjectCode,
          titleVi: `Hỏi trợ giảng: ${qText.slice(0, 60)}`,
          payload: {
            clientSessionId: clientTutorSessionRef.current,
            subject: subjectCode,
            grade: user.gradeBand || 'Lớp 12',
            task: `Ôn tập môn ${SUBJECT_LIST.find((s) => s.code === subjectCode)?.label || 'Toán'}`,
            questionText: qText,
            recentTurns: historyForApi,
          },
          status: 'pending_resume',
          reason: 'exhausted',
          resumeAfterIso: qs?.resetAtIso || new Date(Date.now() + 60_000).toISOString(),
        };
        setAiBackups(saveLocalAiBackup(savedEntry));
        setAutoResumeNotice('Câu hỏi trợ giảng đã được sao lưu. Sẽ tự gửi lại ngay khi hồi lượt.');
        setTutorTurns((prev) => [
          ...prev,
          {
            role: 'assistant',
            text: 'Trợ giảng vừa tạm nghỉ ít phút để hồi lượt. Câu hỏi của bạn đã được lưu an toàn và sẽ tự trả lời tiếp ngay khi hồi.',
          },
        ]);
        return;
      }
      setTutorTurns((prev) => [
        ...prev,
        {
          role: 'assistant',
          text:
            err instanceof Error
              ? err.message
              : 'Mình chưa phản hồi kịp. Bạn gửi lại bước đang vướng nhé.',
        },
      ]);
    } finally {
      setTutorBusy(false);
    }
  };

  const handleSpeakTurn = async (turnIdx: number, textVi: string) => {
    if (speakingIdx === turnIdx) {
      soundEngine.stopVoice();
      setSpeakingIdx(null);
      return;
    }
    setSpeakingIdx(turnIdx);
    try {
      if (!speechSessionIdRef.current) {
        const subjLabel = SUBJECT_LIST.find((s) => s.code === subjectCode)?.label || 'Toán';
        speechSessionIdRef.current = await iosApi.createStudySpeechSession({
          clientSessionId: randomUuidV4(),
          subjectCode,
          taskTitle: `Trợ giảng môn ${subjLabel}`,
        });
      }
      const wav = await iosApi.synthesizeStudySpeech({
        sessionId: speechSessionIdRef.current,
        text: textVi.slice(0, 650),
        nonceUuid: randomUuidV4(),
      });
      await soundEngine.playVoiceWavBase64(wav.audioBase64, textVi);
    } catch {
      await soundEngine.playVoiceWavBase64('', textVi);
    } finally {
      setSpeakingIdx((cur) => (cur === turnIdx ? null : cur));
    }
  };

  const handleAskNpc = async (e: React.FormEvent) => {
    e.preventDefault();
    const qText = npcInput.trim();
    if (!qText || npcBusy) return;
    soundEngine.playUiTap();
    setNpcBusy(true);
    try {
      const currentNpc = npcs.find((n) => n.npcId === selectedNpcId);
      const res = await iosApi.askCafeNpc({
        npcId: selectedNpcId,
        subjectCode: currentNpc?.subjectCode || subjectCode,
        gradeLevel: user.gradeBand || 'Lớp 12',
        questionText: qText,
        includeAudio: false,
      });
      if (res.aiQuota) {
        setAiQuota(res.aiQuota);
      }
      setNpcReply({
        npcName: res.npcName,
        replyTextVi: res.replyTextVi,
        followUpHintVi: res.followUpHintVi,
      });
      setNpcInput('');
      soundEngine.playRewardChime('correct');
    } catch (err) {
      if (err instanceof UserFacingError && (err.code === 'AI_QUOTA_BACKED_UP' || err.status === 429)) {
        const det = err.details || {};
        const qs = det.quotaStatus as AiQuotaStatus | undefined;
        const bk = det.backup as AiWorkBackupItem | undefined;
        if (qs) setAiQuota(qs);
        if (bk) {
          setAiBackups(saveLocalAiBackup(bk));
        }
        setAutoResumeNotice('Câu hỏi cho cố vấn đã được lưu an toàn để tự đáp lại khi hồi lượt.');
        setNpcReply({
          npcName: 'Cố vấn Quán Cafe',
          replyTextVi: 'Quán vừa chạm giới hạn lượt nhanh. Câu hỏi của bạn đã được sao lưu để tự tiếp tục sau ít phút.',
          followUpHintVi: '',
        });
        return;
      }
      setNpcReply({
        npcName: 'Cố vấn Quán Cafe',
        replyTextVi: err instanceof Error ? err.message : 'Quầy đang đông khách, bạn hỏi lại nhé.',
        followUpHintVi: '',
      });
    } finally {
      setNpcBusy(false);
    }
  };

  // Tự động lưu bản nháp bài đang làm khi sắp hết lượt hoặc khi người dùng đang làm bài
  useEffect(() => {
    if (questions.length === 0 || gradeSummary !== null) {
      return;
    }
    const timer = window.setTimeout(() => {
      const cleanDrafts: Record<string, Record<string, unknown>> = {};
      for (const [qid, d] of Object.entries(drafts)) {
        cleanDrafts[qid] = {
          chosenOptionIndex: d.chosenOptionIndex,
          trueFalseChoices: d.trueFalseChoices,
          shortAnswerText: d.shortAnswerText,
          elapsedMs: d.elapsedMs,
        };
      }
      const clientId = `exam_draft_${questions[0]?.id || subjectCode}`;
      const localEntry: AiWorkBackupItem = {
        id: clientId,
        clientBackupId: clientId,
        taskType: 'exam_draft',
        subjectCode,
        titleVi: `Bài đang làm · ${SUBJECT_LIST.find((s) => s.code === subjectCode)?.label || subjectCode} (${questions.length} câu)`,
        payload: {
          subjectCode,
          gradeLevel,
          questions,
          drafts: cleanDrafts,
          currentIdx,
          burnSeconds,
          timedExam,
          examDeadline,
          instantChecked,
          pacingScope,
        },
        status: 'saved',
        reason: aiQuota?.status === 'near_limit' ? 'near_limit' : 'manual_safe',
        updatedAtIso: new Date().toISOString(),
      };
      setAiBackups(saveLocalAiBackup(localEntry));
      if (aiQuota?.status === 'near_limit' || aiQuota?.status === 'exhausted') {
        iosApi
          .upsertAiWorkBackup({
            clientBackupId: clientId,
            taskType: 'exam_draft',
            subjectCode,
            titleVi: localEntry.titleVi,
            payload: localEntry.payload,
            status: 'saved',
            reason: aiQuota.status === 'exhausted' ? 'exhausted' : 'near_limit',
          })
          .then((res) => {
            setAiBackups(saveLocalAiBackup(res.backup));
          })
          .catch(() => undefined);
      }
    }, 1200);
    return () => window.clearTimeout(timer);
  }, [questions, drafts, currentIdx, burnSeconds, gradeSummary, aiQuota?.status, subjectCode, gradeLevel, timedExam, examDeadline, instantChecked, pacingScope]);

  const handleResumeBackup = async (backup: AiWorkBackupItem) => {
    if (resumingLockRef.current) return;
    resumingLockRef.current = true;
    setResumingBackupId(backup.id);
    try {
      if (backup.taskType === 'exam_draft') {
        const p = backup.payload || {};
        const restoredQuestions = Array.isArray(p.questions)
          ? (p.questions as GeneratedExamQuestion[])
          : [];
        if (restoredQuestions.length > 0) {
          const restoredDrafts = (p.drafts || {}) as Record<string, ExamDraftAnswer>;
          setSubjectCode(String(p.subjectCode || backup.subjectCode || subjectCode));
          setQuestions(restoredQuestions);
          setDrafts(restoredDrafts);
          setCurrentIdx(Math.max(0, Math.min(restoredQuestions.length - 1, Number(p.currentIdx || 0))));
          setBurnSeconds(Number(p.burnSeconds || 0));
          setTimedExam(Boolean(p.timedExam));
          setGradeLevel(String(p.gradeLevel || 'Lớp 12'));
          setQuestionCount(restoredQuestions.length);
          setPacingScope(p.pacingScope === 'full_year' ? 'full_year' : 'auto');
          setInstantChecked((p.instantChecked || {}) as Record<string, SingleQuestionCheckResult>);
          const deadline = typeof p.examDeadline === 'string' ? p.examDeadline : undefined;
          setExamDeadline(deadline);
          if (restoredQuestions[0].id.startsWith('vne1_') && p.timedExam) {
            const durationSec =
              (restoredQuestions.length === 40
                ? 50
                : Math.max(5, Math.round((restoredQuestions.length * 50) / 40))) * 60;
            const remaining = deadline ? Math.ceil((Date.parse(deadline) - Date.now()) / 1000) : 0;
            setTotalExamSec(durationSec);
            setRemainingExamSec(
              Number.isFinite(remaining) ? Math.max(0, Math.min(durationSec, remaining)) : 0
            );
          }
          setSubTab('exam');
          setInExamRoom(true);
          setAutoResumeNotice('Đã khôi phục đúng bài làm trước khi tạm nghỉ.');
          soundEngine.playRewardChime('correct');
          if (!backup.id.startsWith('local_') && !backup.id.startsWith('exam_draft_')) {
            await iosApi.resumeAiWorkBackup(backup.id).catch(() => undefined);
          }
          setAiBackups(removeLocalAiBackup(backup.id));
          return;
        }
      }

      if (backup.id.startsWith('local_')) {
        setAiBackups(removeLocalAiBackup(backup.id));
        return;
      }

      const res = await iosApi.resumeAiWorkBackup(backup.id);
      if (res.quotaStatus) {
        setAiQuota(res.quotaStatus);
      }
      if (!res.resumed) {
        setAiBackups(saveLocalAiBackup(res.backup));
        setAutoResumeNotice(`Chưa hết thời gian chờ hồi lượt (${res.retryAfterSeconds || 30}s).`);
        return;
      }

      if (backup.taskType === 'tutor_ask' && res.result) {
        const msg = String(res.result.message_vi || res.result.messageVi || '');
        const nxt = String(res.result.next_question_vi || res.result.nextQuestionVi || '');
        setSubTab('tutor');
        setTutorTurns((prev) => [
          ...prev,
          { role: 'assistant', text: msg || 'Đã xử lý tiếp câu hỏi vừa lưu.', followUp: nxt },
        ]);
      } else if (backup.taskType === 'exam_generate' && res.result) {
        const genList = Array.isArray(res.result.questions)
          ? (res.result.questions as Array<Record<string, unknown>>)
              .map(
                (raw) =>
                  ({
                    ...raw,
                    id: String(raw.id || raw.questionId || ''),
                  }) as GeneratedExamQuestion
              )
              .filter((q) => q.id)
          : [];
        if (genList.length > 0) {
          const restoredDrafts: Record<string, ExamDraftAnswer> = {};
          const restoredChecks: Record<string, SingleQuestionCheckResult> = {};
          for (const q of genList) {
            restoredDrafts[q.id] = {
              trueFalseChoices: [null, null, null, null],
              shortAnswerText: '',
              elapsedMs: 0,
            };
          }
          const restoredAnswers = Array.isArray(res.result.restoredAnswers) ? res.result.restoredAnswers : [];
          for (const entry of restoredAnswers as Array<Record<string, unknown>>) {
            const id = String(entry.questionId || '');
            if (!restoredDrafts[id] || !entry.review || typeof entry.review !== 'object') continue;
            const review = entry.review as Record<string, unknown>;
            if (typeof entry.chosenOptionIndex === 'number') {
              restoredDrafts[id].chosenOptionIndex = entry.chosenOptionIndex;
            }
            const explanation = String(review.explanationVi || '');
            restoredChecks[id] = {
              isCorrect: review.isCorrect === true,
              earnedPoints: Number(review.earnedPoints || 0),
              maxPoints: Number(review.maxPoints || 0),
              answerVi: String(review.correctAnswerVi || ''),
              whereWentWrongVi: String(review.whereWentWrongVi || ''),
              stepLines: splitExplanationSteps(explanation),
            };
          }
          const saved = backup.payload || {};
          const timed = Boolean(saved.timedExam);
          const deadline = typeof res.result.examEndsAt === 'string' ? res.result.examEndsAt : undefined;
          const durationSec = Number(res.result.examDurationMinutes || 50) * 60;
          const remaining = deadline ? Math.ceil((Date.parse(deadline) - Date.now()) / 1000) : 0;
          setSubjectCode(String(saved.subjectCode || backup.subjectCode || subjectCode));
          setGradeLevel(String(saved.gradeLevel || 'Lớp 12'));
          setQuestionCount(genList.length);
          setPacingScope(saved.pacingScope === 'full_year' ? 'full_year' : 'auto');
          setTimedExam(timed);
          setExamDeadline(deadline);
          setTotalExamSec(durationSec);
          setRemainingExamSec(
            timed && Number.isFinite(remaining) ? Math.max(0, Math.min(durationSec, remaining)) : durationSec
          );
          setQuestions(genList);
          setDrafts(restoredDrafts);
          setInstantChecked(restoredChecks);
          setGradeSummary(null);
          setBurnSeconds(0);
          setCurrentIdx(0);
          setSubTab('exam');
          setInExamRoom(true);
        }
      } else if (backup.taskType === 'cafe_npc_ask' && res.result) {
        setSubTab('advisors');
        setNpcReply({
          npcName: String(res.result.npcName || 'Cố vấn Quán Cafe'),
          replyTextVi: String(res.result.replyTextVi || ''),
          followUpHintVi: String(res.result.followUpHintVi || ''),
        });
      }

      setAiBackups(removeLocalAiBackup(backup.id));
      setAutoResumeNotice('Lượt trợ lý đã hồi — hệ thống vừa tự làm tiếp phần bạn đã lưu!');
      soundEngine.playRewardChime('correct');
    } catch (err) {
      setAutoResumeNotice(err instanceof Error ? err.message : 'Chưa thể làm tiếp lúc này, bản lưu vẫn an toàn.');
    } finally {
      resumingLockRef.current = false;
      setResumingBackupId(null);
    }
  };

  // Tự động kiểm tra hồi lượt mỗi 10s khi còn bản lưu đang chờ tiếp tục
  useEffect(() => {
    const pendingList = aiBackups.filter((b) => b.status === 'pending_resume');
    if (pendingList.length === 0) return;

    const timer = window.setInterval(() => {
      setQuotaTickEpoch(Date.now());
      const firstPending = pendingList[0];
      const resetMs = firstPending.resumeAfterIso
        ? Date.parse(firstPending.resumeAfterIso)
        : aiQuota?.resetAtIso
          ? Date.parse(aiQuota.resetAtIso)
          : NaN;
      if (Number.isFinite(resetMs) && Date.now() >= resetMs && !resumingLockRef.current) {
        iosApi
          .fetchAiQuotaStatus()
          .then((snap) => {
            setAiQuota(snap);
            if (snap.status !== 'exhausted') {
              void handleResumeBackup(firstPending);
            }
          })
          .catch(() => undefined);
      }
    }, 5000);
    return () => window.clearInterval(timer);
  }, [aiBackups, aiQuota?.resetAtIso]);

  const curQuestion = questions[currentIdx];
  const curDraft = curQuestion ? drafts[curQuestion.id] : undefined;
  const curFormat = curQuestion ? normalizeFormat(curQuestion.questionFormat) : 'multiple_choice';
  const curChecked = curQuestion ? instantChecked[curQuestion.id] : undefined;
  const curAnswered = curQuestion ? isQuestionAnswered(curQuestion, curDraft) : false;
  const tfPickedCount = curDraft
    ? curDraft.trueFalseChoices.filter((v) => v !== null).length
    : 0;

  const burnMm = String(Math.floor(burnSeconds / 60)).padStart(2, '0');
  const burnSs = String(burnSeconds % 60).padStart(2, '0');
  const remMm = String(Math.floor(remainingExamSec / 60)).padStart(2, '0');
  const remSs = String(remainingExamSec % 60).padStart(2, '0');
  const qMm = String(Math.floor(currentQuestionSec / 60)).padStart(2, '0');
  const qSs = String(currentQuestionSec % 60).padStart(2, '0');
  const effTotalSec = Math.max(60, totalExamSec || questions.length * 180 || 600);
  const targetPaceSec = Math.max(45, Math.round(effTotalSec / Math.max(1, questions.length)));
  const paceMm = String(Math.floor(targetPaceSec / 60)).padStart(2, '0');
  const paceSs = String(targetPaceSec % 60).padStart(2, '0');
  const timeLeftPct = Math.max(0, Math.min(100, Math.round((remainingExamSec / effTotalSec) * 100)));
  const burnCycleSec = burnSeconds % 300;
  const burnMilestonePct = Math.min(100, Math.round((burnCycleSec / 300) * 100));
  const answeredTotalCount = questions.filter((q) => isQuestionAnswered(q, drafts[q.id])).length;
  const unansweredTotalCount = Math.max(0, questions.length - answeredTotalCount);
  const currentSubjectLabel =
    SUBJECT_LIST.find((s) => s.code === subjectCode)?.label || 'Toán';
  const currentPacingOption =
    PACING_SCOPE_OPTIONS.find((p) => p.value === pacingScope) || PACING_SCOPE_OPTIONS[0];

  const handleRequestExitArena = () => {
    soundEngine.playUiTap();
    if (!gradeSummary && !loadingExam && answeredTotalCount > 0 && !confirmExitArena) {
      setConfirmExitArena(true);
      return;
    }
    setConfirmExitArena(false);
    setConfirmSubmitIncomplete(false);
    setShowPaletteDrawer(false);
    setInExamRoom(false);
    setLoadingExam(false);
    setGradeSummary(null);
    setQuestions([]);
    setDrafts({});
    setInstantChecked({});
  };

  const renderPortalRoom = (node: React.ReactNode) => {
    if (typeof document !== 'undefined' && document.body) {
      return createPortal(node, document.body);
    }
    return <>{node}</>;
  };

  if (subTab === 'exam' && inExamRoom) {
    if (loadingExam) {
      return renderPortalRoom(
        <div
          className="exam-arena-fullscreen"
          data-testid="exam-arena-fullscreen"
          role="region"
          aria-label="Phòng làm đề tập trung"
        >
          <header className="exam-arena-hud">
            <div className="exam-arena-hud-inner row-between">
              <strong>
                {currentSubjectLabel} · Đang vào phòng đề ({questionCount} câu · {currentPacingOption.label})
              </strong>
              <button
                type="button"
                className="btn btn-secondary btn-compact"
                style={{ minHeight: 36, padding: '6px 10px', fontSize: '0.82rem' }}
                onClick={handleRequestExitArena}
              >
                Rời phòng
              </button>
            </div>
          </header>
          <div className="exam-arena-body" style={{ display: 'flex', alignItems: 'center' }}>
            <div className="exam-arena-sheet" style={{ width: '100%', textAlign: 'center', padding: 24 }}>
              <div style={{ fontWeight: 800, fontSize: '1.08rem', marginBottom: 8 }}>
                Đang soạn bộ đề {questionCount} câu {currentSubjectLabel} ({gradeLevel} · {currentPacingOption.label})
              </div>
              <div style={{ fontSize: '0.88rem', color: 'var(--ink-muted)', marginBottom: 14 }}>
                Đang chọn câu đúng tiến độ học, đối chiếu đáp số và dựng hình công thức...
              </div>
              <div className="skeleton-box" />
              <div className="skeleton-box" />
            </div>
          </div>
        </div>
      );
    }

    if (gradeSummary) {
      return renderPortalRoom(
        <div
          className="exam-arena-fullscreen"
          data-testid="exam-arena-fullscreen"
          role="region"
          aria-label="Bảng kết quả và lời giải phòng đề"
        >
          <header className="exam-arena-hud">
            <div className="exam-arena-hud-inner row-between" style={{ flexWrap: 'wrap', gap: 8 }}>
              <div>
                <strong style={{ fontSize: '1rem' }}>
                  Kết quả {currentSubjectLabel}: {gradeSummary.correctCount}/{gradeSummary.totalQuestions} câu đúng ({gradeSummary.scaledTenPointScore} điểm)
                </strong>
                <div style={{ fontSize: '0.8rem', color: '#A7F3D0', fontWeight: 700 }}>
                  Thời gian tập trung thật: {gradeSummary.burnedMinutes} phút
                  {gradeSummary.earnedCoins > 0 ? ` · +${gradeSummary.earnedCoins} Xu thưởng` : ''}
                  {masteryBeforeAfter
                    ? ` · Vững chuyên đề: ${Math.round(masteryBeforeAfter.before)}% → ${Math.round(masteryBeforeAfter.after)}%`
                    : ''}
                </div>
              </div>
              <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
                {gradeSummary.correctCount < gradeSummary.totalQuestions && (
                  <button
                    type="button"
                    className="btn btn-amber btn-compact"
                    style={{ minHeight: 36, padding: '6px 10px', fontSize: '0.82rem' }}
                    onClick={() => {
                      const wrongIds = new Set(
                        gradeSummary.reviews.filter((r) => !r.isCorrect).map((r) => r.questionId)
                      );
                      const wrongQs = questions.filter((q) => wrongIds.has(q.id));
                      if (wrongQs.length > 0) {
                        const resetDrafts: Record<string, ExamDraftAnswer> = {};
                        for (const q of wrongQs) {
                          resetDrafts[q.id] = {
                            trueFalseChoices: [null, null, null, null],
                            shortAnswerText: '',
                            elapsedMs: 0,
                          };
                        }
                        setQuestions(wrongQs);
                        setDrafts(resetDrafts);
                        setInstantChecked({});
                        setCurrentIdx(0);
                        setGradeSummary(null);
                      }
                    }}
                  >
                    Làm lại câu sai
                  </button>
                )}
                <button
                  type="button"
                  className="btn btn-primary btn-compact"
                  style={{ minHeight: 36, padding: '6px 10px', fontSize: '0.82rem' }}
                  onClick={handleGenerateExam}
                >
                  Luyện đề tiếp
                </button>
                <button
                  type="button"
                  className="btn btn-secondary btn-compact"
                  style={{ minHeight: 36, padding: '6px 10px', fontSize: '0.82rem' }}
                  onClick={handleRequestExitArena}
                >
                  Rời phòng
                </button>
              </div>
            </div>
          </header>

          <div className="exam-arena-body">
            <div className="exam-arena-sheet">
              {gradeSummary.reviews.map((rev, idx) => {
                const showDetail = !rev.isCorrect || Boolean(expandedCorrectIds[rev.questionId]);
                return (
                  <div key={rev.questionId} className="sub-box" style={{ marginBottom: 12 }}>
                    <div className="row-between" style={{ marginBottom: 6, flexWrap: 'wrap', gap: 6 }}>
                      <strong>
                        Câu {idx + 1} · {rev.earnedPoints}/{rev.maxPoints}đ
                      </strong>
                      <div style={{ display: 'flex', alignItems: 'center', gap: 6 }}>
                        <span className={`pill ${rev.isCorrect ? 'pill-green' : 'pill-amber'}`}>
                          {rev.isCorrect ? (
                            'Chính xác'
                          ) : (
                            <span>
                              Đáp án: <MathText text={rev.correctAnswerDisplayVi} />
                            </span>
                          )}
                        </span>
                        {rev.isCorrect && (
                          <button
                            type="button"
                            className="btn btn-ghost btn-compact"
                            style={{ minHeight: 36, padding: '4px 10px', fontSize: '0.85rem' }}
                            onClick={() =>
                              setExpandedCorrectIds((prev) => ({
                                ...prev,
                                [rev.questionId]: !prev[rev.questionId],
                              }))
                            }
                          >
                            {showDetail ? 'Thu gọn' : 'Xem giải'}
                          </button>
                        )}
                      </div>
                    </div>

                    {rev.stem && (
                      <div style={{ fontWeight: 600, marginBottom: 6 }}>
                        <MathText text={rev.stem} />
                      </div>
                    )}

                    {rev.studentAnswerDisplayVi && !rev.isCorrect && (
                      <div style={{ fontSize: '0.85rem', color: 'var(--ink-muted)', marginBottom: 4 }}>
                        Bài bạn chọn: <MathText text={rev.studentAnswerDisplayVi} />
                      </div>
                    )}

                    {showDetail && (
                      <>
                        {rev.statementReviews && rev.statementReviews.length > 0 && (
                          <div style={{ display: 'grid', gap: 4, marginBottom: 6 }}>
                            {rev.statementReviews.map((sr) => (
                              <div
                                key={`sr_${rev.questionId}_${sr.key}`}
                                style={{
                                  fontSize: '0.84rem',
                                  padding: '4px 8px',
                                  borderRadius: 6,
                                  background: sr.isCorrect
                                    ? 'rgba(20, 83, 45, 0.07)'
                                    : 'rgba(180, 83, 9, 0.09)',
                                }}
                              >
                                <strong>
                                  {sr.key}) {sr.isCorrect ? 'Đúng ý' : `Chuẩn: ${sr.correctChoice ? 'Đúng' : 'Sai'}`}
                                </strong>
                                {sr.explanationVi ? (
                                  <>
                                    {' — '}
                                    <MathText text={sr.explanationVi.replace(/^[a-d]\)\s*(?:Đúng|Sai)\s*[:.-]?\s*/i, '')} />
                                  </>
                                ) : null}
                              </div>
                            ))}
                          </div>
                        )}

                        {!rev.isCorrect &&
                          rev.whereWentWrongVi &&
                          (!rev.statementReviews || rev.statementReviews.length === 0) && (
                            <div
                              style={{
                                fontSize: '0.87rem',
                                color: 'var(--danger-main)',
                                marginBottom: 6,
                              }}
                            >
                              <strong>Điểm cần sửa:</strong>{' '}
                              <MathText text={rev.whereWentWrongVi} />
                            </div>
                          )}

                        {rev.keyFormulaVi && (
                          <div
                            style={{
                              fontSize: '0.86rem',
                              color: 'var(--green-main)',
                              marginBottom: 4,
                            }}
                          >
                            <strong>Công thức chốt:</strong> <MathText text={rev.keyFormulaVi} />
                          </div>
                        )}

                        {(rev.stepLines?.length || rev.explanationVi) && (
                          <div style={{ marginTop: 4 }}>
                            <strong style={{ fontSize: '0.87rem' }}>Các bước giải ngắn gọn:</strong>
                            <StepExplanationList
                              steps={rev.stepLines}
                              text={rev.explanationVi}
                            />
                          </div>
                        )}
                      </>
                    )}
                  </div>
                );
              })}
            </div>
          </div>
        </div>
      );
    }

    if (!curQuestion || !curDraft) {
      return renderPortalRoom(
        <div
          className="exam-arena-fullscreen"
          data-testid="exam-arena-fullscreen"
          role="region"
          aria-label="Thông báo phòng làm đề"
        >
          <header className="exam-arena-hud">
            <div className="exam-arena-hud-inner row-between">
              <strong>{currentSubjectLabel} · Phòng làm đề</strong>
              <button
                type="button"
                className="btn btn-secondary btn-compact"
                style={{ minHeight: 36, padding: '6px 10px', fontSize: '0.82rem' }}
                onClick={handleRequestExitArena}
              >
                Rời phòng
              </button>
            </div>
          </header>
          <div className="exam-arena-body" style={{ display: 'flex', alignItems: 'center' }}>
            <div className="exam-arena-sheet" style={{ width: '100%', textAlign: 'center', padding: 24 }}>
              <div className="notice-banner notice-error" style={{ justifyContent: 'center' }}>
                {examErrorVi || 'Chưa tải được bộ câu hỏi mới. Bạn bấm thử lại ngay nhé.'}
              </div>
              <div style={{ display: 'flex', justifyContent: 'center', gap: 8 }}>
                <button type="button" className="btn btn-primary btn-compact" onClick={handleGenerateExam}>
                  Thử lại đề
                </button>
                <button type="button" className="btn btn-secondary btn-compact" onClick={handleRequestExitArena}>
                  Rời phòng
                </button>
              </div>
            </div>
          </div>
        </div>
      );
    }

    const isCurFlagged = Boolean(flaggedQuestionIds[curQuestion.id]);
    const isLockedAfterSingleGrade = !timedExam && Boolean(curChecked);
    const overQuestionPace = currentQuestionSec > targetPaceSec;
    const timeBarColor =
      timeLeftPct <= 12 ? '#EF4444' : timeLeftPct <= 30 ? '#F4B95F' : '#34D399';

    return renderPortalRoom(
      <div
        className="exam-arena-fullscreen"
        data-testid="exam-arena-fullscreen"
        role="region"
        aria-label="Phòng làm đề tập trung"
      >
        <header className="exam-arena-hud">
          <div className="exam-arena-hud-inner">
            <div className="row-between" style={{ flexWrap: 'wrap', gap: 8 }}>
              <div style={{ display: 'flex', alignItems: 'center', gap: 8, flexWrap: 'wrap' }}>
                <strong style={{ fontSize: '0.98rem' }}>
                  {currentSubjectLabel} · Câu {currentIdx + 1}/{questions.length}
                </strong>
                <span
                  style={{
                    fontSize: '0.85rem',
                    padding: '3px 9px',
                    borderRadius: 999,
                    background: 'rgba(255,255,255,0.14)',
                    fontWeight: 700,
                  }}
                >
                  {timedExam
                    ? `Đã lưu ${answeredTotalCount}/${questions.length}`
                    : `Đã chấm ${Object.keys(instantChecked).length}/${questions.length}`}
                </span>
                <span
                  style={{
                    fontSize: '0.85rem',
                    padding: '3px 9px',
                    borderRadius: 999,
                    background: timedExam ? 'rgba(244,185,95,0.24)' : 'rgba(52,211,153,0.22)',
                    color: timedExam ? '#FDE68A' : '#A7F3D0',
                    fontWeight: 700,
                  }}
                >
                  {timedExam
                    ? blurCount === 0
                      ? 'Thi bấm giờ'
                      : `Rời phòng ${blurCount} lần`
                    : 'Luyện từng câu'}
                </span>
              </div>

              <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
                <button
                  type="button"
                  className="btn btn-secondary btn-compact"
                  style={{ minHeight: 36, padding: '6px 10px', fontSize: '0.82rem' }}
                  onClick={() => {
                    soundEngine.playUiTap();
                    setShowPaletteDrawer((v) => !v);
                  }}
                >
                  {showPaletteDrawer ? 'Đóng bảng' : 'Bảng câu'}
                </button>
                <button
                  type="button"
                  className="btn btn-amber btn-compact"
                  style={{ minHeight: 36, padding: '6px 12px', fontSize: '0.82rem' }}
                  disabled={gradingExam}
                  onClick={() => void handleSubmitExam(false)}
                >
                  {gradingExam
                    ? 'Đang chấm bài'
                    : timedExam
                      ? 'Nộp bài'
                      : 'Tổng kết đề'}
                </button>
                <button
                  type="button"
                  className="btn btn-secondary btn-compact"
                  style={{ minHeight: 36, padding: '6px 10px', fontSize: '0.82rem' }}
                  onClick={handleRequestExitArena}
                >
                  Rời phòng
                </button>
              </div>
            </div>

            {confirmSubmitIncomplete && (
              <div
                className="exam-palette-drawer"
                style={{
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'space-between',
                  gap: 8,
                  flexWrap: 'wrap',
                }}
              >
                <span style={{ fontSize: '0.84rem', fontWeight: 700 }}>
                  Còn {unansweredTotalCount}/{questions.length} câu chưa làm. Bạn muốn chấm điểm toàn bộ đề ngay?
                </span>
                <div style={{ display: 'flex', gap: 6 }}>
                  <button
                    type="button"
                    className="btn btn-secondary btn-compact"
                    style={{ minHeight: 36, padding: '5px 10px', fontSize: '0.8rem' }}
                    onClick={() => setConfirmSubmitIncomplete(false)}
                  >
                    Làm tiếp
                  </button>
                  <button
                    type="button"
                    className="btn btn-amber btn-compact"
                    style={{ minHeight: 36, padding: '5px 10px', fontSize: '0.8rem' }}
                    onClick={() => void handleSubmitExam(true)}
                  >
                    Chấm điểm ngay
                  </button>
                </div>
              </div>
            )}

            {confirmExitArena && (
              <div
                className="exam-palette-drawer"
                style={{
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'space-between',
                  gap: 8,
                  flexWrap: 'wrap',
                }}
              >
                <span style={{ fontSize: '0.84rem', fontWeight: 700 }}>
                  Bạn đã làm {answeredTotalCount}/{questions.length} câu. Rời phòng ngay bây giờ?
                </span>
                <div style={{ display: 'flex', gap: 6 }}>
                  <button
                    type="button"
                    className="btn btn-secondary btn-compact"
                    style={{ minHeight: 36, padding: '5px 10px', fontSize: '0.8rem' }}
                    onClick={() => setConfirmExitArena(false)}
                  >
                    Ở lại làm
                  </button>
                  <button
                    type="button"
                    className="btn btn-amber btn-compact"
                    style={{ minHeight: 36, padding: '5px 10px', fontSize: '0.8rem' }}
                    onClick={() => {
                      setConfirmExitArena(false);
                      setShowPaletteDrawer(false);
                      setInExamRoom(false);
                      setQuestions([]);
                      setDrafts({});
                      setInstantChecked({});
                    }}
                  >
                    Xác nhận rời
                  </button>
                </div>
              </div>
            )}

            <div className="exam-pressure-grid">
              <div className="exam-meter-box" data-testid="exam-pressure-clock">
                <div className="row-between" style={{ fontSize: '0.8rem', fontWeight: 700 }}>
                  <span>
                    {timedExam
                      ? `Giờ phòng thi: Còn ${remMm}:${remSs}`
                      : `Tiến độ: ${currentPacingOption.label}`}
                  </span>
                  <span style={{ color: overQuestionPace ? '#FDE68A' : '#D1FAE5' }}>
                    Câu này {qMm}:{qSs} / {paceMm}:{paceSs}
                  </span>
                </div>
                <div className="exam-meter-track">
                  <div
                    className="exam-meter-fill"
                    style={{
                      transform: `scaleX(${Math.max(0, Math.min(1, (timedExam ? timeLeftPct : Math.round(((currentIdx + 1) / Math.max(1, questions.length)) * 100)) / 100))})`,
                      background: timedExam ? timeBarColor : '#34D399',
                    }}
                  />
                </div>
              </div>

              <div className="exam-meter-box" data-testid="exam-focus-burn-meter">
                <div className="row-between" style={{ fontSize: '0.8rem', fontWeight: 700 }}>
                  <span>
                    <span className="live-pulse-dot" />
                    Thời gian tập trung: {burnMm}:{burnSs}
                  </span>
                  <span style={{ color: burnPausedIdle ? '#FDE68A' : '#A7F3D0' }}>
                    {burnPausedIdle
                      ? 'Đang tạm dừng vì ngưng thao tác'
                      : `Tiến tới +15 Xu (${burnMilestonePct}%)`}
                  </span>
                </div>
                <div className="exam-meter-track">
                  <div
                    className="exam-meter-fill"
                    style={{
                      transform: `scaleX(${Math.max(0.06, Math.min(1, burnMilestonePct / 100))})`,
                      background: burnPausedIdle ? '#D97706' : '#F4B95F',
                    }}
                  />
                </div>
              </div>
            </div>

            {showPaletteDrawer && (
              <div className="exam-palette-drawer" aria-label="Bảng chuyển nhanh câu hỏi">
                <div className="exam-palette-grid">
                  {questions.map((q, idx) => {
                    const done = timedExam
                      ? isQuestionAnswered(q, drafts[q.id])
                      : Boolean(instantChecked[q.id]);
                    const flagged = Boolean(flaggedQuestionIds[q.id]);
                    const cls = [
                      'exam-q-cell',
                      idx === currentIdx ? 'exam-q-cell-active' : '',
                      idx !== currentIdx && done ? 'exam-q-cell-done' : '',
                      flagged ? 'exam-q-cell-flagged' : '',
                    ]
                      .filter(Boolean)
                      .join(' ');
                    return (
                      <button
                        key={`pal_${q.id}`}
                        type="button"
                        className={cls}
                        onClick={() => {
                          updateCurrentElapsed();
                          setCurrentIdx(idx);
                          setShowPaletteDrawer(false);
                        }}
                      >
                        {idx + 1}
                        {done ? ' ✓' : ''}
                        {flagged ? ' ★' : ''}
                      </button>
                    );
                  })}
                </div>
              </div>
            )}
          </div>
        </header>

        <div className="exam-arena-body">
          <div
            className={`exam-arena-sheet mc-question-calm-card ${
              curFormat === 'true_false'
                ? 'mc-question-part-tf'
                : curFormat === 'short_answer'
                  ? 'mc-question-part-sa'
                  : ''
            }`}
            style={{ userSelect: timedExam ? 'none' : 'auto' }}
            onCopy={(e) => {
              if (timedExam) e.preventDefault();
            }}
            onCut={(e) => {
              if (timedExam) e.preventDefault();
            }}
            onContextMenu={(e) => {
              if (timedExam) e.preventDefault();
            }}
          >
            {examErrorVi && <div className="notice-banner notice-error">{examErrorVi}</div>}

            <div className="row-between" style={{ marginBottom: 12, flexWrap: 'wrap', gap: 6 }}>
              <div style={{ display: 'flex', alignItems: 'center', gap: 6, flexWrap: 'wrap' }}>
                <span className="pill pill-green">
                  {curFormat === 'true_false'
                    ? 'Phần II · Đúng / Sai 4 ý'
                    : curFormat === 'short_answer'
                      ? 'Phần III · Trả lời ngắn'
                      : 'Phần I · Chọn 1 đáp án'}
                </span>
                {curQuestion.cognitiveLabelVi && (
                  <span
                    className={`mc-cog-pill mc-cog-${(curQuestion.cognitiveLevel || 'TH').toLowerCase()}`}
                  >
                    {curQuestion.cognitiveLabelVi}
                  </span>
                )}
                {curQuestion.knowledgeKindLabelVi && (
                  <span
                    className={`pill ${
                      curQuestion.knowledgeKind === 'theory'
                        ? 'pill-green'
                        : curQuestion.knowledgeKind === 'concept_trap'
                          ? 'pill-amber'
                          : 'pill-neutral'
                    }`}
                  >
                    {curQuestion.knowledgeKindLabelVi}
                  </span>
                )}
              </div>
              <span style={{ fontSize: '0.86rem', fontWeight: 700, color: 'var(--ink-muted)' }}>
                {curQuestion.topicTitleVi}
              </span>
            </div>

            {curQuestion.contextPassageVi && (
              <div className="mc-question-context">
                <MathText text={curQuestion.contextPassageVi} />
              </div>
            )}

            <div className="mc-question-stem">
              <MathText text={curQuestion.stem} />
            </div>

            <QuestionDiagramCard question={toDiagramQuestion(curQuestion)} />

            {timedExam && readingLockSec > 0 && (
              <div
                className="sub-box-soft"
                data-testid="exam-auto-reading-guard"
                style={{
                  padding: '8px 12px',
                  marginBottom: 8,
                  fontSize: '0.84rem',
                  fontWeight: 700,
                  color: 'var(--green-main)',
                }}
              >
                Đang mở khóa chọn đáp án sau {readingLockSec} giây đọc đề...
              </div>
            )}

            {curFormat === 'multiple_choice' && (curQuestion.options || []).length > 0 && (
              <div style={{ marginTop: 10 }}>
                {(curQuestion.options || []).map((opt, oIdx) => {
                  const letter = ['A', 'B', 'C', 'D'][oIdx] || String(oIdx + 1);
                  const cleanOpt = opt.replace(/^[A-D][.:)]\s*/i, '');
                  const selected = curDraft.chosenOptionIndex === oIdx;
                  return (
                    <button
                      key={`${curQuestion.id}_opt_${oIdx}`}
                      type="button"
                      disabled={(timedExam && readingLockSec > 0) || isLockedAfterSingleGrade}
                      className={`option-btn ${selected ? 'option-btn-selected' : ''}`}
                      onClick={() => {
                        if ((timedExam && readingLockSec > 0) || isLockedAfterSingleGrade) return;
                        soundEngine.playUiTap();
                        setDrafts((prev) => ({
                          ...prev,
                          [curQuestion.id]: {
                            ...curDraft,
                            chosenOptionIndex: oIdx,
                          },
                        }));
                      }}
                    >
                      <span className="option-badge">{letter}</span>
                      <span style={{ flex: 1 }}>
                        <MathText text={cleanOpt} />
                      </span>
                    </button>
                  );
                })}
              </div>
            )}

            {curFormat === 'true_false' && (
              <div style={{ marginTop: 10, display: 'grid', gap: 10 }}>
                {(curQuestion.statements || []).slice(0, 4).map((st, sIdx) => {
                  const keyLbl = st.key || st.label || ['a', 'b', 'c', 'd'][sIdx];
                  const content = st.textVi || st.text || '';
                  const chosen = curDraft.trueFalseChoices[sIdx];
                  const stmtRev = curChecked?.statementReviews?.[sIdx];
                  return (
                    <div key={`${curQuestion.id}_tf_${sIdx}`} className="sub-box-soft">
                      <div className="row-between" style={{ marginBottom: 8, gap: 8 }}>
                        <div style={{ fontWeight: 600, lineHeight: 1.45, flex: 1 }}>
                          <strong>{keyLbl})</strong> <MathText text={content} />
                        </div>
                        {stmtRev && (
                          <span className={`pill ${stmtRev.isCorrect ? 'pill-green' : 'pill-amber'}`}>
                            {stmtRev.isCorrect
                              ? 'Đúng'
                              : `Chuẩn: ${stmtRev.correctChoice ? 'Đúng' : 'Sai'}`}
                          </span>
                        )}
                      </div>
                      <div className="grid-2">
                        <button
                          type="button"
                          disabled={isLockedAfterSingleGrade}
                          className={`btn btn-compact ${
                            chosen === true ? 'btn-primary' : 'btn-secondary'
                          }`}
                          onClick={() => {
                            if (isLockedAfterSingleGrade) return;
                            soundEngine.playUiTap();
                            const next = [...curDraft.trueFalseChoices];
                            next[sIdx] = true;
                            setDrafts((prev) => ({
                              ...prev,
                              [curQuestion.id]: { ...curDraft, trueFalseChoices: next },
                            }));
                          }}
                        >
                          Đúng
                        </button>
                        <button
                          type="button"
                          disabled={isLockedAfterSingleGrade}
                          className={`btn btn-compact ${
                            chosen === false ? 'btn-amber' : 'btn-secondary'
                          }`}
                          onClick={() => {
                            if (isLockedAfterSingleGrade) return;
                            soundEngine.playUiTap();
                            const next = [...curDraft.trueFalseChoices];
                            next[sIdx] = false;
                            setDrafts((prev) => ({
                              ...prev,
                              [curQuestion.id]: { ...curDraft, trueFalseChoices: next },
                            }));
                          }}
                        >
                          Sai
                        </button>
                      </div>
                      {stmtRev && (
                        <div
                          data-testid={`tf-inline-explain-${keyLbl}`}
                          style={{
                            marginTop: 8,
                            padding: '8px 10px',
                            borderRadius: 8,
                            fontSize: '0.85rem',
                            lineHeight: 1.45,
                            background: stmtRev.isCorrect
                              ? 'rgba(20, 83, 45, 0.08)'
                              : 'rgba(180, 45, 58, 0.09)',
                            border: stmtRev.isCorrect
                              ? '1px solid rgba(20, 83, 45, 0.22)'
                              : '1px solid rgba(180, 45, 58, 0.26)',
                            color: stmtRev.isCorrect ? '#14532d' : '#7f1d1d',
                          }}
                        >
                          <strong>
                            {stmtRev.isCorrect
                              ? '✓ Đúng ý'
                              : `✕ Bạn chọn ${chosen === true ? 'Đúng' : 'Sai'} · Đáp án chuẩn: ${stmtRev.correctChoice ? 'Đúng' : 'Sai'}`}
                          </strong>
                          {stmtRev.explanationVi ? (
                            <>
                              {' — '}
                              <MathText
                                text={stmtRev.explanationVi.replace(
                                  /^[a-d]\)\s*(?:Đúng|Sai)\s*[:.-]?\s*/i,
                                  ''
                                )}
                              />
                            </>
                          ) : null}
                        </div>
                      )}
                    </div>
                  );
                })}
              </div>
            )}

            {curFormat === 'short_answer' && (
              <div style={{ marginTop: 10 }}>
                <div className="row-between">
                  <label className="field-label" htmlFor="exam-short-ans">
                    Nhập đáp số {curQuestion.unitHintVi ? `(${curQuestion.unitHintVi})` : ''}
                  </label>
                  <button
                    type="button"
                    className="btn btn-ghost btn-compact"
                    disabled={isLockedAfterSingleGrade}
                    onClick={() => setShowKeypad((v) => !v)}
                  >
                    {showKeypad ? 'Ẩn ký hiệu' : 'Bàn phím Toán'}
                  </button>
                </div>
                <input
                  id="exam-short-ans"
                  className="input-field"
                  placeholder="VD: 8,2 hoặc -3/5"
                  disabled={isLockedAfterSingleGrade}
                  value={curDraft.shortAnswerText}
                  onKeyDown={(e) => {
                    if (
                      e.key === 'Enter' &&
                      !e.nativeEvent.isComposing &&
                      e.nativeEvent.keyCode !== 229 &&
                      !timedExam &&
                      curAnswered &&
                      !curChecked
                    ) {
                      e.preventDefault();
                      void handleGradeSingleQuestion();
                    }
                  }}
                  onChange={(e) =>
                    setDrafts((prev) => ({
                      ...prev,
                      [curQuestion.id]: { ...curDraft, shortAnswerText: e.target.value },
                    }))
                  }
                />
                {showKeypad && !isLockedAfterSingleGrade && (
                  <MathInputKeypad
                    value={curDraft.shortAnswerText}
                    onChange={(next) =>
                      setDrafts((prev) => ({
                        ...prev,
                        [curQuestion.id]: { ...curDraft, shortAnswerText: next },
                      }))
                    }
                  />
                )}
              </div>
            )}

            {curFormat === 'short_answer' && !isLockedAfterSingleGrade && (
              <div className="sub-box-soft" style={{ marginTop: 10 }}>
                <div className="row-between" style={{ flexWrap: 'wrap', gap: 8 }}>
                  <span style={{ fontSize: '0.84rem', fontWeight: 700 }}>
                    {curDraft.handwrittenFileName
                      ? `Đã đính kèm ảnh vở: ${curDraft.handwrittenFileName}`
                      : 'Hoặc đính kèm ảnh bài làm viết tay để chấm'}
                  </span>
                  <label className="btn btn-secondary btn-compact" style={{ cursor: 'pointer' }}>
                    Chọn ảnh vở
                    <input
                      type="file"
                      accept="image/*"
                      style={{ display: 'none' }}
                      onChange={(e) =>
                        handleAttachWorkPhoto(curQuestion.id, e.target.files?.[0] || null)
                      }
                    />
                  </label>
                </div>
              </div>
            )}

            {/* KHU VỰC CHẤM BÀI RÕ RÀNG NGAY DƯỚI CÂU HỎI */}
            {!timedExam ? (
              !curChecked ? (
                <div style={{ marginTop: 14 }}>
                  {curFormat === 'true_false' && tfPickedCount < 4 && (
                    <div
                      style={{
                        fontSize: '0.82rem',
                        color: 'var(--ink-muted)',
                        fontWeight: 700,
                        marginBottom: 6,
                      }}
                    >
                      Đã chọn {tfPickedCount}/4 mệnh đề — chọn đủ 4 ý a, b, c, d để chấm điểm.
                    </div>
                  )}
                  <button
                    type="button"
                    data-testid="grade-current-question-btn"
                    className="btn btn-primary btn-full"
                    disabled={!curAnswered || checkingSingleId === curQuestion.id}
                    onClick={() => void handleGradeSingleQuestion()}
                  >
                    {checkingSingleId === curQuestion.id
                      ? 'Đang chấm câu'
                      : curFormat === 'true_false' && tfPickedCount < 4
                        ? 'Chọn đủ 4 ý'
                        : 'Chấm câu này'}
                  </button>
                </div>
              ) : (
                <div
                  data-testid="single-question-grade-card"
                  className={`sub-box ${curChecked.isCorrect ? 'mc-feedback-correct' : 'sub-box-amber mc-feedback-wrong'}`}
                  style={{ marginTop: 14, marginBottom: 0 }}
                >
                  <div className="row-between" style={{ marginBottom: 6, flexWrap: 'wrap', gap: 6 }}>
                    <strong className={curChecked.isCorrect ? 'mc-reward-pop' : undefined} style={{ fontSize: '0.96rem' }}>
                      {curChecked.isCorrect
                        ? `Chính xác (+${curChecked.earnedPoints}đ)`
                        : `Đạt ${curChecked.earnedPoints}/${curChecked.maxPoints}đ`}
                    </strong>
                    {!curChecked.isCorrect && (
                      <span className="pill pill-amber">
                        Đáp án: <MathText text={curChecked.answerVi} />
                      </span>
                    )}
                  </div>

                  {!curChecked.isCorrect && curChecked.whereWentWrongVi && (
                    <div
                      style={{
                        fontSize: '0.87rem',
                        color: 'var(--danger-main)',
                        marginBottom: 6,
                      }}
                    >
                      <MathText text={curChecked.whereWentWrongVi} />
                    </div>
                  )}

                  {curChecked.formulaVi && (
                    <div
                      style={{
                        fontSize: '0.86rem',
                        color: 'var(--green-main)',
                        marginBottom: 6,
                      }}
                    >
                      <strong>Công thức chốt:</strong> <MathText text={curChecked.formulaVi} />
                    </div>
                  )}

                  <div>
                    <strong style={{ fontSize: '0.87rem' }}>Các bước giải ngắn gọn:</strong>
                    <StepExplanationList steps={curChecked.stepLines} />
                  </div>

                  <div style={{ marginTop: 12 }}>
                    {currentIdx < questions.length - 1 ? (
                      <button
                        type="button"
                        className="btn btn-primary btn-full"
                        onClick={() => {
                          updateCurrentElapsed();
                          setCurrentIdx((i) => Math.min(questions.length - 1, i + 1));
                        }}
                      >
                        Câu tiếp theo
                      </button>
                    ) : (
                      <button
                        type="button"
                        className="btn btn-amber btn-full"
                        disabled={gradingExam}
                        onClick={() => void handleSubmitExam(true)}
                      >
                        {gradingExam ? 'Đang tổng kết' : 'Tổng kết đề'}
                      </button>
                    )}
                  </div>
                </div>
              )
            ) : (
              <div
                className="sub-box-soft"
                style={{
                  marginTop: 12,
                  padding: '8px 12px',
                  fontSize: '0.83rem',
                  fontWeight: 700,
                  color: curAnswered ? 'var(--green-main)' : 'var(--ink-muted)',
                }}
              >
                {curAnswered
                  ? 'Đã lưu bài làm câu này — bạn được đổi đáp án tự do cho tới khi bấm Nộp bài.'
                  : 'Chế độ Phòng thi bấm giờ: chọn đáp án các câu rồi bấm Nộp bài để chấm thang 10.'}
              </div>
            )}
          </div>
        </div>

        <footer className="exam-arena-footer">
          <div className="exam-arena-footer-inner">
            <div style={{ display: 'flex', gap: 8 }}>
              <button
                type="button"
                className="btn btn-secondary btn-compact"
                disabled={currentIdx === 0}
                onClick={() => {
                  updateCurrentElapsed();
                  setCurrentIdx((i) => Math.max(0, i - 1));
                }}
              >
                Câu trước
              </button>
              <button
                type="button"
                className={`btn btn-compact ${isCurFlagged ? 'btn-amber' : 'btn-secondary'}`}
                onClick={() => {
                  soundEngine.playUiTap();
                  setFlaggedQuestionIds((prev) => ({
                    ...prev,
                    [curQuestion.id]: !prev[curQuestion.id],
                  }));
                }}
              >
                {isCurFlagged ? 'Bỏ đánh dấu' : 'Đánh dấu câu'}
              </button>
            </div>

            <div style={{ display: 'flex', gap: 8 }}>
              {currentIdx < questions.length - 1 ? (
                <button
                  type="button"
                  className="btn btn-primary btn-compact"
                  onClick={() => {
                    updateCurrentElapsed();
                    setCurrentIdx((i) => Math.min(questions.length - 1, i + 1));
                  }}
                >
                  Câu tiếp theo
                </button>
              ) : (
                <button
                  type="button"
                  className="btn btn-amber btn-compact"
                  disabled={gradingExam}
                  onClick={() => void handleSubmitExam(false)}
                >
                  {gradingExam
                    ? 'Đang chấm bài'
                    : timedExam
                      ? 'Nộp bài ngay'
                      : 'Tổng kết đề'}
                </button>
              )}
            </div>
          </div>
        </footer>
      </div>
    );
  }

  return (
    <div className="mc-enter">
      <section className="card card-green" aria-label="Luyện đề & Trợ giảng theo môn">
        <div className="row-between" style={{ marginBottom: 12, flexWrap: 'wrap', gap: 8 }}>
          <h2 className="section-heading" style={{ marginBottom: 0 }}>
            Luyện đề &amp; Trợ giảng
          </h2>
          <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap', alignItems: 'center' }}>
            <button
              type="button"
              className="btn btn-secondary btn-compact"
              onClick={() => setShowRoleGuide((v) => !v)}
            >
              {showRoleGuide ? 'Ẩn nguyên tắc' : 'Nguyên tắc'}
            </button>
            {onClose && (
              <button type="button" className="btn btn-secondary btn-compact" onClick={onClose}>
                Đóng
              </button>
            )}
          </div>
        </div>

        {(aiQuota || aiBackups.length > 0 || showRoleGuide || autoResumeNotice) && (
          <div style={{ display: 'grid', gap: 8, marginBottom: 12 }}>
            {aiQuota && (
              <div
                className={aiQuota.status === 'ok' ? 'sub-box-soft' : 'sub-box-amber'}
                data-testid="ai-quota-banner"
                style={{ fontSize: '0.84rem', padding: '8px 12px' }}
              >
                <div className="row-between" style={{ gap: 8, flexWrap: 'wrap' }}>
                  <span>{aiQuota.statusLabelVi}</span>
                  <strong>
                    {aiQuota.status === 'exhausted'
                      ? formatRemainingWaitVi(aiQuota, quotaTickEpoch)
                      : `Còn ${aiQuota.remaining}/${aiQuota.dailyLimit} lượt`}
                  </strong>
                </div>
              </div>
            )}

            {autoResumeNotice && (
              <div
                className="sub-box"
                style={{
                  background: 'var(--green-soft)',
                  fontSize: '0.85rem',
                  padding: '8px 12px',
                  display: 'flex',
                  justifyContent: 'space-between',
                  alignItems: 'center',
                  gap: 8,
                }}
              >
                <span>{autoResumeNotice}</span>
                <button
                  type="button"
                  className="btn btn-ghost btn-compact"
                  onClick={() => setAutoResumeNotice(null)}
                >
                  Đóng
                </button>
              </div>
            )}

            {showRoleGuide && (
              <div className="sub-box-soft" data-testid="ai-roles-guide" style={{ fontSize: '0.84rem' }}>
                <strong style={{ display: 'block', marginBottom: 6 }}>
                  Nguyên tắc hỗ trợ học tập
                </strong>
                {(aiQuota?.rolesSummaryVi?.length ? aiQuota.rolesSummaryVi : DEFAULT_ROLE_RULES_VI).map(
                  (r) => (
                    <div key={r.id} style={{ marginBottom: 4 }}>
                      <strong>{r.titleVi}:</strong> {r.ruleVi}
                    </div>
                  )
                )}
              </div>
            )}

            {aiBackups.length > 0 && (
              <div className="sub-box-amber" data-testid="ai-backups-panel" style={{ fontSize: '0.84rem' }}>
                <div className="row-between" style={{ marginBottom: 6 }}>
                  <strong>Bài đã lưu an toàn ({aiBackups.length})</strong>
                  <span style={{ color: 'var(--ink-muted)', fontSize: '0.85rem' }}>
                    Tự làm tiếp khi hồi lượt
                  </span>
                </div>
                {aiBackups.slice(0, 3).map((bk) => (
                  <div
                    key={bk.id}
                    className="row-between"
                    style={{
                      padding: '6px 8px',
                      background: 'var(--bg-card)',
                      borderRadius: 8,
                      marginBottom: 4,
                      gap: 8,
                      flexWrap: 'wrap',
                    }}
                  >
                    <div style={{ flex: 1, minWidth: 160 }}>
                      <div style={{ fontWeight: 700 }}>{bk.titleVi.slice(0, 90)}</div>
                      <div style={{ fontSize: '0.85rem', color: 'var(--ink-muted)' }}>
                        {bk.status === 'pending_resume' ? 'Đang chờ hồi lượt để tiếp tục' : 'Đã sao lưu tiến độ'}
                      </div>
                    </div>
                    <div style={{ display: 'flex', gap: 6 }}>
                      <button
                        type="button"
                        className="btn btn-primary btn-compact"
                        disabled={resumingBackupId === bk.id}
                        onClick={() => void handleResumeBackup(bk)}
                      >
                        {resumingBackupId === bk.id
                          ? 'Đang mở...'
                          : bk.taskType === 'exam_draft'
                            ? 'Mở lại bài'
                            : 'Làm tiếp ngay'}
                      </button>
                      <button
                        type="button"
                        className="btn btn-ghost btn-compact"
                        onClick={() => {
                          setAiBackups(removeLocalAiBackup(bk.id));
                          if (!bk.id.startsWith('local_') && !bk.id.startsWith('exam_draft_')) {
                            void iosApi.deleteAiWorkBackup(bk.id).catch(() => undefined);
                          }
                        }}
                      >
                        Xóa
                      </button>
                    </div>
                  </div>
                ))}
              </div>
            )}
          </div>
        )}

        <div className="segmented-control" style={{ marginBottom: 14 }}>
          <button
            type="button"
            className={`segmented-btn ${subTab === 'exam' ? 'segmented-btn-active' : ''}`}
            onClick={() => {
              soundEngine.playUiTap();
              setSubTab('exam');
            }}
          >
            Luyện đề 3 phần
          </button>
          <button
            type="button"
            className={`segmented-btn ${subTab === 'matrix' ? 'segmented-btn-active' : ''}`}
            onClick={() => {
              soundEngine.playUiTap();
              setSubTab('matrix');
            }}
          >
            Ma trận
          </button>
        </div>

        <div style={{ marginBottom: 12 }}>
          <span className="field-label">Chọn môn học</span>
          <div className="weekday-row">
            {SUBJECT_LIST.map((s) => (
              <button
                key={s.code}
                type="button"
                className={`day-chip ${subjectCode === s.code ? 'day-chip-active' : ''}`}
                onClick={() => {
                  soundEngine.playUiTap();
                  setSubjectCode(s.code);
                  setTopicId('');
                }}
              >
                {s.label}
              </button>
            ))}
          </div>
        </div>

        {subTab === 'exam' && (
          <div>
            <div style={{ marginBottom: 10 }}>
              <span className="field-label">Tiến độ kiến thức</span>
              <div className="weekday-row">
                {PACING_SCOPE_OPTIONS.map((p) => (
                  <button
                    key={p.value}
                    type="button"
                    data-testid={`pacing-scope-${p.value}`}
                    className={`day-chip ${pacingScope === p.value ? 'day-chip-active' : ''}`}
                    onClick={() => {
                      soundEngine.playUiTap();
                      setPacingScope(p.value);
                    }}
                  >
                    {p.label}
                  </button>
                ))}
              </div>
              <div style={{ fontSize: '0.8rem', color: 'var(--ink-muted)', marginTop: 4 }}>
                {currentPacingOption.hintVi}
              </div>
            </div>

            <div className="row-between" style={{ flexWrap: 'wrap', marginBottom: 12, gap: 8 }}>
              <div className="weekday-row">
                {[
                  { cnt: 6, label: '6 câu' },
                  { cnt: 12, label: '12 câu chuẩn' },
                  { cnt: 22, label: '22 câu' },
                  { cnt: 28, label: subjectCode === 'TIENG_ANH' ? '28 câu' : '28 câu trọn đề' },
                ].map((opt) => (
                  <button
                    key={opt.cnt}
                    type="button"
                    className={`day-chip ${questionCount === opt.cnt ? 'day-chip-active' : ''}`}
                    onClick={() => setQuestionCount(opt.cnt)}
                  >
                    {opt.label}
                  </button>
                ))}
                {subjectCode === 'TIENG_ANH' && (
                  <button
                    type="button"
                    className={`day-chip ${questionCount === 40 ? 'day-chip-active' : ''}`}
                    onClick={() => {
                      setQuestionCount(40);
                      setPacingScope('full_year');
                    }}
                  >
                    40 câu
                  </button>
                )}
                <button
                  type="button"
                  className={`day-chip ${timedExam ? 'day-chip-active' : ''}`}
                  onClick={() => setTimedExam((v) => !v)}
                >
                  {timedExam ? 'Phòng thi chuẩn' : 'Luyện từng câu'}
                </button>
              </div>
              <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
                <button
                  type="button"
                  className="btn btn-secondary btn-compact"
                  onClick={() => {
                    soundEngine.playUiTap();
                    setShowSetupPopup(true);
                  }}
                >
                  Tùy chỉnh đề
                </button>
                <button
                  type="button"
                  className="btn btn-primary btn-compact"
                  disabled={loadingExam}
                  onClick={handleGenerateExam}
                >
                  {repairMistakesMode ? 'Làm đề sửa lỗi' : 'Tạo đề ngay'}
                </button>
              </div>
            </div>

            {showSetupPopup && (
              <div
                className="modal-backdrop"
                role="dialog"
                aria-modal="true"
                aria-label="Cấu hình tạo đề"
              >
                <div className="modal-sheet" style={{ maxWidth: 540 }}>
                  <div className="row-between" style={{ marginBottom: 10 }}>
                    <strong style={{ fontSize: '1.1rem' }}>Cấu hình bộ đề luyện tập</strong>
                    <button
                      type="button"
                      className="btn btn-ghost btn-compact"
                      onClick={() => setShowSetupPopup(false)}
                    >
                      Đóng
                    </button>
                  </div>

                  <div style={{ marginBottom: 10 }}>
                    <span className="field-label">Môn học</span>
                    <div className="weekday-row">
                      {SUBJECT_LIST.map((s) => (
                        <button
                          key={`popup_subj_${s.code}`}
                          type="button"
                          className={`day-chip ${subjectCode === s.code ? 'day-chip-active' : ''}`}
                          onClick={() => {
                            setSubjectCode(s.code);
                            setTopicId('');
                          }}
                        >
                          {s.label}
                        </button>
                      ))}
                    </div>
                  </div>

                  <div style={{ marginBottom: 10 }}>
                    <span className="field-label">Khối lớp</span>
                    <div className="weekday-row">
                      {GRADE_LEVELS_VI.map((gl) => (
                        <button
                          key={gl}
                          type="button"
                          className={`day-chip ${gradeLevel === gl ? 'day-chip-active' : ''}`}
                          onClick={() => setGradeLevel(gl)}
                        >
                          {gl}
                        </button>
                      ))}
                    </div>
                  </div>

                  <div style={{ marginBottom: 10 }}>
                    <span className="field-label">Tiến độ kiến thức</span>
                    <div className="weekday-row">
                      {PACING_SCOPE_OPTIONS.map((p) => (
                        <button
                          key={`popup_pacing_${p.value}`}
                          type="button"
                          className={`day-chip ${pacingScope === p.value ? 'day-chip-active' : ''}`}
                          onClick={() => setPacingScope(p.value)}
                        >
                          {p.label}
                        </button>
                      ))}
                    </div>
                  </div>

                  <div style={{ marginBottom: 10 }}>
                    <label className="field-label" htmlFor="exam-popup-topic">
                      Chuyên đề riêng (tùy chọn)
                    </label>
                    <select
                      id="exam-popup-topic"
                      className="input-field"
                      value={topicId}
                      onChange={(e) => setTopicId(e.target.value)}
                    >
                      <option value="">Theo tiến độ đã chọn ({currentPacingOption.label})</option>
                      {availableTopics.map((tp) => (
                        <option key={tp.topicId} value={tp.topicId}>
                          {tp.titleVi}
                        </option>
                      ))}
                    </select>
                  </div>

                  <div style={{ marginBottom: 10 }}>
                    <span className="field-label">Quy mô đề</span>
                    <div className="weekday-row">
                      {[
                        { cnt: 6, label: '6 câu nhanh' },
                        { cnt: 12, label: '12 câu chuẩn' },
                        { cnt: 22, label: '22 câu đề thi' },
                        { cnt: 28, label: subjectCode === 'TIENG_ANH' ? '28 câu' : '28 câu đầy đủ' },
                      ].map((opt) => (
                        <button
                          key={`popup_cnt_${opt.cnt}`}
                          type="button"
                          className={`day-chip ${questionCount === opt.cnt ? 'day-chip-active' : ''}`}
                          onClick={() => setQuestionCount(opt.cnt)}
                        >
                          {opt.label}
                        </button>
                      ))}
                      {subjectCode === 'TIENG_ANH' && (
                        <button
                          type="button"
                          className={`day-chip ${questionCount === 40 ? 'day-chip-active' : ''}`}
                          onClick={() => {
                            setQuestionCount(40);
                            setPacingScope('full_year');
                          }}
                        >
                          40 câu
                        </button>
                      )}
                    </div>
                  </div>

                  <div style={{ marginBottom: 14 }}>
                    <span className="field-label">Chế độ làm bài</span>
                    <div className="segmented-control">
                      <button
                        type="button"
                        className={`segmented-btn ${!timedExam ? 'segmented-btn-active' : ''}`}
                        onClick={() => setTimedExam(false)}
                      >
                        Luyện từng câu
                      </button>
                      <button
                        type="button"
                        className={`segmented-btn ${timedExam ? 'segmented-btn-active' : ''}`}
                        onClick={() => setTimedExam(true)}
                      >
                        Phòng thi bấm giờ
                      </button>
                    </div>
                  </div>

                  <button
                    type="button"
                    className="btn btn-primary btn-full"
                    disabled={loadingExam}
                    onClick={handleGenerateExam}
                  >
                    Tạo đề ngay
                  </button>
                </div>
              </div>
            )}

            {examErrorVi && <div className="notice-banner notice-error">{examErrorVi}</div>}

            <div className="sub-box-soft" style={{ textAlign: 'center', padding: '18px 14px' }}>
              <div style={{ fontWeight: 800, fontSize: '1.04rem', marginBottom: 6 }}>
                Bộ đề {questionCount} câu · {currentSubjectLabel} · {gradeLevel} ({currentPacingOption.label})
              </div>
              <div style={{ fontSize: '0.87rem', color: 'var(--ink-muted)', marginBottom: 12 }}>
                {timedExam
                  ? 'Phòng thi bấm giờ: làm tự do toàn bộ câu, nộp bài một lần để chấm thang 10.'
                  : 'Luyện từng câu: làm câu nào bấm Chấm câu này ngay dưới câu đó để xem lời giải từng dòng.'}
              </div>
              <div style={{ display: 'flex', justifyContent: 'center', gap: 8, flexWrap: 'wrap' }}>
                <button
                  type="button"
                  className="btn btn-secondary btn-compact"
                  onClick={() => setShowSetupPopup(true)}
                >
                  Tùy chỉnh đề
                </button>
                <button
                  type="button"
                  className="btn btn-primary btn-compact"
                  onClick={handleGenerateExam}
                >
                  Bắt đầu làm đề
                </button>
              </div>
            </div>
          </div>
        )}

        {subTab === 'matrix' && (
          <ExamMatrixVaultPanel
            defaultGradeLevel={gradeLevel}
            defaultSubjectCode={subjectCode}
            activeGroupId={activeGroupId}
            onSelectActiveMatrix={(m) => {
              setSubjectCode(m.subjectCode);
              setGradeLevel(m.gradeLevel);
              setSubTab('exam');
            }}
          />
        )}

        {subTab === 'tutor' && (
          <div>
            <div className="sub-box-soft" style={{ maxHeight: 340, overflowY: 'auto', marginBottom: 12 }}>
              {tutorTurns.length === 0 ? (
                <div style={{ fontSize: '0.9rem', color: 'var(--ink-muted)' }}>
                  Gõ đề bài hoặc bước biến đổi bạn đang bí — Trợ giảng sẽ gợi mở từng bước rõ ràng mà không chép hộ đáp án cuối, kèm nút <strong>Nghe giảng</strong>.
                </div>
              ) : (
                tutorTurns.map((t, idx) => (
                  <div
                    key={`turn_${idx}`}
                    className="sub-box"
                    style={{
                      background: t.role === 'assistant' ? 'var(--green-soft)' : 'var(--bg-card)',
                      marginBottom: 8,
                    }}
                  >
                    <div className="row-between" style={{ marginBottom: 4 }}>
                      <strong style={{ fontSize: '0.85rem' }}>
                        {t.role === 'assistant' ? 'Trợ giảng gợi mở' : user.alias}
                      </strong>
                      {t.role === 'assistant' && (
                        <button
                          type="button"
                          className="btn btn-secondary btn-compact"
                          style={{ minHeight: 36, padding: '5px 10px', fontSize: '0.8rem' }}
                          onClick={() => handleSpeakTurn(idx, `${t.text} ${t.followUp || ''}`)}
                        >
                          {speakingIdx === idx ? 'Dừng đọc' : 'Nghe giảng'}
                        </button>
                      )}
                    </div>
                    <div style={{ fontSize: '0.95rem', lineHeight: 1.5 }}>
                      <MathText text={t.text} />
                    </div>
                    {t.followUp && (
                      <div style={{ marginTop: 6, fontSize: '0.88rem', fontWeight: 700, color: 'var(--green-main)' }}>
                        Bước thử tiếp: <MathText text={t.followUp} />
                      </div>
                    )}
                  </div>
                ))
              )}
            </div>

            <form onSubmit={handleAskTutor} style={{ display: 'flex', gap: 8 }}>
              <input
                className="input-field"
                placeholder="Nhập câu hỏi hoặc bước bạn đang vướng..."
                value={tutorInput}
                onChange={(e) => setTutorInput(e.target.value)}
              />
              <button type="submit" className="btn btn-primary btn-compact" disabled={tutorBusy}>
                {tutorBusy ? 'Đang nghĩ...' : 'Hỏi bài'}
              </button>
            </form>
          </div>
        )}

        {subTab === 'advisors' && (
          <div>
            <div className="weekday-row" style={{ marginBottom: 12 }}>
              {npcs.map((n) => (
                <button
                  key={n.npcId}
                  type="button"
                  className={`day-chip ${selectedNpcId === n.npcId ? 'day-chip-active' : ''}`}
                  onClick={() => {
                    soundEngine.playUiTap();
                    setSelectedNpcId(n.npcId);
                  }}
                >
                  {n.name}
                </button>
              ))}
            </div>

            {npcReply && (
              <div className="sub-box-amber mc-enter" style={{ marginBottom: 12 }}>
                <div className="row-between" style={{ marginBottom: 6 }}>
                  <strong>{npcReply.npcName}</strong>
                  <span className="pill pill-green">Quán Cafe Học Tập</span>
                </div>
                <div style={{ fontSize: '0.96rem', lineHeight: 1.5 }}>
                  <MathText text={npcReply.replyTextVi} />
                </div>
                {npcReply.followUpHintVi && (
                  <div style={{ marginTop: 6, fontSize: '0.86rem', color: 'var(--green-main)', fontWeight: 700 }}>
                    Gợi ý hỏi tiếp: <MathText text={npcReply.followUpHintVi} />
                  </div>
                )}
              </div>
            )}

            <form onSubmit={handleAskNpc} style={{ display: 'flex', gap: 8 }}>
              <input
                className="input-field"
                placeholder="Trò chuyện hoặc hỏi bài cố vấn trong quán..."
                value={npcInput}
                onChange={(e) => setNpcInput(e.target.value)}
              />
              <button type="submit" className="btn btn-primary btn-compact" disabled={npcBusy}>
                {npcBusy ? 'Đang đáp...' : 'Gửi'}
              </button>
            </form>
          </div>
        )}
      </section>

      {mistakes.length > 0 && (
        <section className="card card-highlight" aria-label="Sổ tay lỗi sai cần sửa">
          <div className="section-heading">
            <span>Sổ tay lỗi sai cần ôn lại ({mistakes.length})</span>
            <button
              type="button"
              className="btn btn-amber btn-compact"
              onClick={() => {
                setSubTab('exam');
                void handleGenerateExam();
              }}
            >
              Luyện sửa lỗi
            </button>
          </div>
          {mistakes.slice(0, 4).map((m) => (
            <div key={m.questionId} className="sub-box" style={{ marginBottom: 8 }}>
              <div className="row-between" style={{ marginBottom: 4 }}>
                <span className="pill pill-amber">{m.topicTitleVi}</span>
                <button
                  type="button"
                  className="btn btn-ghost btn-compact"
                  style={{ minHeight: 36, padding: '4px 10px', fontSize: '0.8rem' }}
                  onClick={() => {
                    const next = mistakes.filter((x) => x.questionId !== m.questionId);
                    setMistakes(next);
                    saveMistakes(next);
                  }}
                >
                  Đã nắm vững
                </button>
              </div>
              {m.stem && (
                <div style={{ fontWeight: 600, fontSize: '0.92rem', marginBottom: 4 }}>
                  <MathText text={m.stem} />
                </div>
              )}
              <div style={{ fontSize: '0.85rem', color: 'var(--green-main)' }}>
                <strong>Cách khắc phục:</strong>
                <StepExplanationList text={m.howToFixVi} maxLines={3} />
              </div>
            </div>
          ))}
        </section>
      )}
    </div>
  );
};
