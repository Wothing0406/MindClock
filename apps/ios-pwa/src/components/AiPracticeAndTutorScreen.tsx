import React, { useEffect, useMemo, useRef, useState } from 'react';
import { createPortal } from 'react-dom';
import { iosApi } from '../lib/apiClient';
import { ALL_THPT_SUBJECTS, GRADE_LEVELS_VI } from '../lib/catalog';
import { soundEngine } from '../lib/soundEngine';
import {
  CafeNpcPublicItem,
  ChallengeQuestion,
  ExamReviewItem,
  GeneratedExamQuestion,
  StudentUser,
} from '../types';
import { MathInputKeypad } from './MathInputKeypad';
import { MathText } from './MathText';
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
  initialSubTab?: 'exam' | 'tutor' | 'advisors';
  initialSubjectCode?: string;
  initialQuestionCount?: number;
  initialTimedExam?: boolean;
  repairMistakesMode?: boolean;
  onClose?: () => void;
  onRefreshHub: () => Promise<void>;
}

const MISTAKE_BOOK_KEY = 'mc_mistake_notebook_v1';

const SUBJECT_LIST: Array<{ code: string; label: string }> = [
  { code: 'TOAN', label: 'Toán' },
  { code: 'VAT_LY', label: 'Vật lí' },
  { code: 'HOA_HOC', label: 'Hóa học' },
  { code: 'SINH_HOC', label: 'Sinh học' },
  { code: 'NGU_VAN', label: 'Ngữ văn' },
  { code: 'TIENG_ANH', label: 'Tiếng Anh' },
  { code: 'LICH_SU', label: 'Lịch sử' },
  { code: 'DIA_LY', label: 'Địa lí' },
  { code: 'TIN_HOC', label: 'Tin học' },
  { code: 'GDKT_PL', label: 'Kinh tế & Pháp luật' },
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
    prompt: q.stem,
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
  onClose,
  onRefreshHub,
}) => {
  const [subTab, setSubTab] = useState<'exam' | 'tutor' | 'advisors'>(initialSubTab);
  const [subjectCode, setSubjectCode] = useState<string>(
    initialSubjectCode || user.selectedSubjects?.[0] || 'TOAN'
  );
  const [gradeLevel, setGradeLevel] = useState<string>(user.gradeBand || 'Lớp 12');
  const [topicId, setTopicId] = useState<string>('');
  const [questionCount, setQuestionCount] = useState<number>(initialQuestionCount || 12);
  const [timedExam, setTimedExam] = useState<boolean>(Boolean(initialTimedExam));
  const [showSetupPopup, setShowSetupPopup] = useState<boolean>(false);
  const [instantChecked, setInstantChecked] = useState<
    Record<string, { isCorrect: boolean; answerVi: string; explanationVi: string; formulaVi?: string }>
  >({});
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

  // Luyện đề 3 phần + Đếm giờ đốt giờ thật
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

  // Trợ giảng từng bước + Giọng đọc auto-ducking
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

  useEffect(() => {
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

  // Đồng hồ Đốt Giờ Học Thật + Áp lực Phòng thi (theo dõi nhịp từng câu, tạm dừng đốt giờ nếu ngưng thao tác > 45s)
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
      setRemainingExamSec((prev) => (prev <= 1 ? 0 : prev - 1));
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
  }, [subTab, questions.length, gradeSummary, timedExam]);

  // Đặt lại đồng hồ nhịp câu & khóa đọc đề 2 giây đầu mỗi câu mới chưa làm trong Phòng thi bấm giờ
  useEffect(() => {
    setCurrentQuestionSec(0);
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

  // Tự động nộp bài khi đồng hồ Phòng thi đếm ngược chạm 00:00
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
      void handleSubmitExam();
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
    try {
      const weakFromBook = mistakes
        .filter((m) => m.subjectCode === subjectCode)
        .map((m) => m.topicTitleVi)
        .slice(0, 4);
      const beforeProf = await iosApi
        .fetchSubjectLearningProfile(subjectCode, gradeLevel)
        .catch(() => null);
      const res = await iosApi.generateAiPracticeExam({
        subjectCode,
        gradeLevel,
        topicId: topicId || undefined,
        questionCount,
        timedExam,
        weakTopics: repairMistakesMode || weakFromBook.length > 0 ? weakFromBook : undefined,
      });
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
      setRemainingExamSec(totalSec);
      setCurrentQuestionSec(0);
      setReadingLockSec(timedExam ? 2 : 0);
      lastInteractionEpochRef.current = Date.now();
      questionEnterEpochRef.current = Date.now();
    } catch (err) {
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

  const handleSubmitExam = async () => {
    if (gradingExam || !questions.length) return;
    updateCurrentElapsed();
    soundEngine.playUiTap();
    setGradingExam(true);
    setExamErrorVi(null);
    try {
      const answeredCount = questions.filter((q) => isQuestionAnswered(q, drafts[q.id])).length;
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
          trueFalseChoices:
            fmt === 'true_false'
              ? d.trueFalseChoices.slice(0, 4)
              : undefined,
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

      // Ghi nhận từng câu làm vào sổ tiến độ học tập trên máy chủ
      await Promise.all(
        res.reviews.map((rev, idx) =>
          iosApi
            .recordLearningAttempt({
              questionId: rev.questionId,
              subjectCode,
              gradeBand: user.gradeBand || 'Lớp 12',
              topicId: questions[idx]?.topic || 'tong_hop',
              topicTitleVi: rev.topicTitleVi || questions[idx]?.topicTitleVi || 'Ôn tập',
              isCorrect: rev.isCorrect,
              focusMinutesDelta: idx === 0 ? burnedMinutes : 0,
            })
            .catch(() => undefined)
        )
      );

      if (res.correctCount > 0 && burnedMinutes >= 1) {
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

      // Lưu các câu làm sai vào Sổ tay lỗi sai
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
            howToFixVi: rev.howToFixVi || rev.explanationVi || 'Đọc kỹ lời giải từng bước bên dưới.',
            savedAtIso: new Date().toISOString(),
          };
          if (existsIdx >= 0) {
            nextMistakes[existsIdx] = entry;
          } else {
            nextMistakes.unshift(entry);
          }
        } else {
          // Làm đúng lại câu từng sai -> xóa khỏi sổ lỗi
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
      setNpcReply({
        npcName: res.npcName,
        replyTextVi: res.replyTextVi,
        followUpHintVi: res.followUpHintVi,
      });
      setNpcInput('');
      soundEngine.playRewardChime('correct');
    } catch (err) {
      setNpcReply({
        npcName: 'Cố vấn Quán Cafe',
        replyTextVi: err instanceof Error ? err.message : 'Quầy đang đông khách, bạn hỏi lại nhé.',
        followUpHintVi: '',
      });
    } finally {
      setNpcBusy(false);
    }
  };

  const handleInstantCheckCurrent = () => {
    if (!curQuestion || !curDraft || timedExam) return;
    soundEngine.playUiTap();
    const fmt = normalizeFormat(curQuestion.questionFormat);
    let isCorrect = false;
    let answerVi = curQuestion.solution?.correctAnswerVi || '';

    if (fmt === 'multiple_choice') {
      const cIdx = typeof curQuestion.correctIndex === 'number' ? curQuestion.correctIndex : 0;
      isCorrect = curDraft.chosenOptionIndex === cIdx;
      if (!answerVi) {
        answerVi = ['A', 'B', 'C', 'D'][cIdx] || 'A';
      }
    } else if (fmt === 'true_false') {
      const stmts = (curQuestion.statements || []).slice(0, 4);
      isCorrect =
        stmts.length > 0 &&
        stmts.every((s, idx) =>
          typeof s.isTrue === 'boolean' && curDraft.trueFalseChoices[idx] !== null
            ? curDraft.trueFalseChoices[idx] === s.isTrue
            : false
        );
      if (!answerVi) {
        answerVi = stmts
          .map((s, idx) => `${s.key || ['a', 'b', 'c', 'd'][idx]}: ${s.isTrue ? 'Đúng' : 'Sai'}`)
          .join(' · ');
      }
    } else {
      const stripUnit = (v: string) =>
        v
          .trim()
          .toLowerCase()
          .replace(/\s*(?:m|cm|mm|km|km\/h|m\/s|s|v|a|gam|g|kg|phút|giờ|m²|m³|atm)$/i, '')
          .replace(/\s+/g, '')
          .replace(',', '.');
      const cleanIn = stripUnit(curDraft.shortAnswerText);
      const numIn = Number(cleanIn);
      const acc = [
        curQuestion.shortAnswer?.canonical || '',
        ...(curQuestion.shortAnswer?.acceptedAnswers || []),
      ]
        .map(stripUnit)
        .filter(Boolean);
      const numericMatch =
        Number.isFinite(numIn) &&
        acc.some((target) => {
          const tNum = Number(target);
          return Number.isFinite(tNum) && Math.abs(tNum - numIn) <= 1e-6;
        });
      isCorrect = cleanIn.length > 0 && (acc.includes(cleanIn) || numericMatch);
      if (!answerVi) {
        answerVi = curQuestion.shortAnswer?.canonical || 'Xem lời giải bên dưới';
      }
    }

    if (isCorrect) {
      soundEngine.playRewardChime('correct');
    }
    setInstantChecked((prev) => ({
      ...prev,
      [curQuestion.id]: {
        isCorrect,
        answerVi,
        explanationVi:
          curQuestion.solution?.stepByStepSolutionVi ||
          curQuestion.explanationVi ||
          'Kiểm tra lại điều kiện đề bài và công thức trọng tâm của chuyên đề.',
        formulaVi: curQuestion.solution?.keyFormulaVi || undefined,
      },
    }));
  };

  const curQuestion = questions[currentIdx];
  const curDraft = curQuestion ? drafts[curQuestion.id] : undefined;
  const curFormat = curQuestion ? normalizeFormat(curQuestion.questionFormat) : 'multiple_choice';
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
  const currentSubjectLabel =
    SUBJECT_LIST.find((s) => s.code === subjectCode)?.label || 'Toán';

  const handleRequestExitArena = () => {
    soundEngine.playUiTap();
    if (!gradeSummary && !loadingExam && answeredTotalCount > 0 && !confirmExitArena) {
      setConfirmExitArena(true);
      return;
    }
    setConfirmExitArena(false);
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

  // Ngay khi bấm Tạo đề: mở thẳng vào Không gian Phòng làm đề độc lập gắn lên document.body (thoát hoàn toàn mọi modal/card setup bên ngoài)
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
                {currentSubjectLabel} · Đang chuẩn bị phòng đề ({questionCount} câu)
              </strong>
              <button
                type="button"
                className="btn btn-secondary btn-compact"
                style={{ minHeight: 34, padding: '5px 10px', fontSize: '0.82rem' }}
                onClick={handleRequestExitArena}
              >
                Rời phòng
              </button>
            </div>
          </header>
          <div className="exam-arena-body" style={{ display: 'flex', alignItems: 'center' }}>
            <div className="exam-arena-sheet" style={{ width: '100%', textAlign: 'center', padding: 24 }}>
              <div style={{ fontWeight: 800, fontSize: '1.08rem', marginBottom: 8 }}>
                Đang soạn &amp; kiểm chứng bộ đề {questionCount} câu {currentSubjectLabel} ({gradeLevel})
              </div>
              <div style={{ fontSize: '0.88rem', color: 'var(--ink-muted)', marginBottom: 14 }}>
                Đang kiểm tra dữ liệu câu hỏi, đáp án và hình minh họa chuẩn công thức trước khi phát đề...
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
                  Đã đốt {gradeSummary.burnedMinutes} phút học thật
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
                    style={{ minHeight: 34, padding: '5px 10px', fontSize: '0.82rem' }}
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
                  style={{ minHeight: 34, padding: '5px 10px', fontSize: '0.82rem' }}
                  onClick={handleGenerateExam}
                >
                  Luyện đề tiếp
                </button>
                <button
                  type="button"
                  className="btn btn-secondary btn-compact"
                  style={{ minHeight: 34, padding: '5px 10px', fontSize: '0.82rem' }}
                  onClick={handleRequestExitArena}
                >
                  Rời phòng
                </button>
              </div>
            </div>
          </header>

          <div className="exam-arena-body">
            <div className="exam-arena-sheet">
              {gradeSummary.reviews.map((rev, idx) => (
                <div key={rev.questionId} className="sub-box" style={{ marginBottom: 12 }}>
                  <div className="row-between" style={{ marginBottom: 6, flexWrap: 'wrap', gap: 6 }}>
                    <strong>Câu {idx + 1}</strong>
                    <span className={`pill ${rev.isCorrect ? 'pill-green' : 'pill-amber'}`}>
                      {rev.isCorrect ? (
                        'Chính xác'
                      ) : (
                        <span>
                          Cần lưu ý · Đáp án: <MathText text={rev.correctAnswerDisplayVi} />
                        </span>
                      )}
                    </span>
                  </div>
                  {rev.stem && (
                    <div style={{ fontWeight: 600, marginBottom: 6 }}>
                      <MathText text={rev.stem} />
                    </div>
                  )}
                  {!rev.isCorrect && rev.whereWentWrongVi && (
                    <div style={{ fontSize: '0.88rem', color: 'var(--danger-main)', marginBottom: 4 }}>
                      <strong>Chỗ dễ nhầm:</strong> <MathText text={rev.whereWentWrongVi} />
                    </div>
                  )}
                  {rev.keyFormulaVi && (
                    <div style={{ fontSize: '0.88rem', color: 'var(--green-main)', marginBottom: 4 }}>
                      <strong>Công thức nhớ nhanh:</strong> <MathText text={rev.keyFormulaVi} />
                    </div>
                  )}
                  {rev.explanationVi && (
                    <div style={{ fontSize: '0.9rem', lineHeight: 1.56 }}>
                      <strong>Hướng giải:</strong>
                      <div style={{ marginTop: 4 }}>
                        <MathText text={rev.explanationVi} />
                      </div>
                    </div>
                  )}
                </div>
              ))}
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
                style={{ minHeight: 34, padding: '5px 10px', fontSize: '0.82rem' }}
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
                    fontSize: '0.78rem',
                    padding: '3px 8px',
                    borderRadius: 999,
                    background: 'rgba(255,255,255,0.14)',
                    fontWeight: 700,
                  }}
                >
                  Đã làm {answeredTotalCount}/{questions.length}
                </span>
                {timedExam && (
                  <span
                    style={{
                      fontSize: '0.76rem',
                      padding: '3px 8px',
                      borderRadius: 999,
                      background:
                        blurCount === 0 ? 'rgba(52,211,153,0.22)' : 'rgba(244,185,95,0.28)',
                      color: blurCount === 0 ? '#A7F3D0' : '#FDE68A',
                      fontWeight: 700,
                    }}
                  >
                    {blurCount === 0 ? 'Phòng thi chuẩn' : `Rời phòng ${blurCount} lần`}
                  </span>
                )}
              </div>

              <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
                <button
                  type="button"
                  className="btn btn-secondary btn-compact"
                  style={{ minHeight: 34, padding: '5px 10px', fontSize: '0.82rem' }}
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
                  style={{ minHeight: 34, padding: '5px 12px', fontSize: '0.82rem' }}
                  disabled={gradingExam}
                  onClick={handleSubmitExam}
                >
                  {gradingExam ? 'Đang chấm bài' : 'Nộp bài'}
                </button>
                <button
                  type="button"
                  className="btn btn-secondary btn-compact"
                  style={{ minHeight: 34, padding: '5px 10px', fontSize: '0.82rem' }}
                  onClick={handleRequestExitArena}
                >
                  Rời phòng
                </button>
              </div>
            </div>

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
                  Bạn đã làm {answeredTotalCount}/{questions.length} câu. Rời phòng sẽ bỏ lượt đang làm?
                </span>
                <div style={{ display: 'flex', gap: 6 }}>
                  <button
                    type="button"
                    className="btn btn-secondary btn-compact"
                    style={{ minHeight: 32, padding: '4px 10px', fontSize: '0.8rem' }}
                    onClick={() => setConfirmExitArena(false)}
                  >
                    Ở lại làm
                  </button>
                  <button
                    type="button"
                    className="btn btn-amber btn-compact"
                    style={{ minHeight: 32, padding: '4px 10px', fontSize: '0.8rem' }}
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
                    {timedExam ? 'Giờ phòng thi' : 'Nhịp giữ tốc độ'}: Còn {remMm}:{remSs}
                  </span>
                  <span style={{ color: overQuestionPace ? '#FDE68A' : '#D1FAE5' }}>
                    Câu này {qMm}:{qSs} / {paceMm}:{paceSs}
                  </span>
                </div>
                <div className="exam-meter-track">
                  <div
                    className="exam-meter-fill"
                    style={{ width: `${timeLeftPct}%`, background: timeBarColor }}
                  />
                </div>
              </div>

              <div className="exam-meter-box" data-testid="exam-focus-burn-meter">
                <div className="row-between" style={{ fontSize: '0.8rem', fontWeight: 700 }}>
                  <span>
                    <span className="live-pulse-dot" />
                    Đốt giờ thật: {burnMm}:{burnSs}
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
                      width: `${Math.max(6, burnMilestonePct)}%`,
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
                    const done = isQuestionAnswered(q, drafts[q.id]);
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
            className="exam-arena-sheet"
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

            <div className="row-between" style={{ marginBottom: 10, flexWrap: 'wrap', gap: 6 }}>
              <span className="pill pill-green">
                {curFormat === 'true_false'
                  ? 'Phần II · Đúng / Sai 4 ý'
                  : curFormat === 'short_answer'
                    ? 'Phần III · Trả lời ngắn'
                    : 'Phần I · Chọn 1 đáp án'}
              </span>
              <span style={{ fontSize: '0.82rem', fontWeight: 700, color: 'var(--ink-muted)' }}>
                {curQuestion.topicTitleVi}
              </span>
            </div>

            {overQuestionPace && (
              <div
                className="sub-box-soft"
                style={{
                  padding: '6px 10px',
                  marginBottom: 10,
                  fontSize: '0.81rem',
                  fontWeight: 700,
                  color: '#B56314',
                }}
              >
                Câu này đã vượt nhịp chuẩn {paceMm}:{paceSs}. Nếu còn phân vân, bạn có thể đánh dấu rồi làm câu tiếp trước.
              </div>
            )}

            {curQuestion.contextPassageVi && (
              <div className="sub-box-soft" style={{ fontSize: '0.94rem', lineHeight: 1.55, marginBottom: 10 }}>
                <MathText text={curQuestion.contextPassageVi} />
              </div>
            )}

            <div style={{ fontSize: '1.06rem', fontWeight: 700, lineHeight: 1.58, marginBottom: 12 }}>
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
                      disabled={timedExam && readingLockSec > 0}
                      className={`option-btn ${selected ? 'option-btn-selected' : ''}`}
                      onClick={() => {
                        if (timedExam && readingLockSec > 0) return;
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
                  return (
                    <div key={`${curQuestion.id}_tf_${sIdx}`} className="sub-box-soft">
                      <div style={{ fontWeight: 600, marginBottom: 8, lineHeight: 1.45 }}>
                        <strong>{keyLbl})</strong> <MathText text={content} />
                      </div>
                      <div className="grid-2">
                        <button
                          type="button"
                          className={`btn btn-compact ${
                            chosen === true ? 'btn-primary' : 'btn-secondary'
                          }`}
                          onClick={() => {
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
                          className={`btn btn-compact ${
                            chosen === false ? 'btn-amber' : 'btn-secondary'
                          }`}
                          onClick={() => {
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
                    onClick={() => setShowKeypad((v) => !v)}
                  >
                    {showKeypad ? 'Ẩn ký hiệu' : 'Bàn phím Toán'}
                  </button>
                </div>
                <input
                  id="exam-short-ans"
                  className="input-field"
                  placeholder="VD: 8,2 hoặc -3/5"
                  value={curDraft.shortAnswerText}
                  onChange={(e) =>
                    setDrafts((prev) => ({
                      ...prev,
                      [curQuestion.id]: { ...curDraft, shortAnswerText: e.target.value },
                    }))
                  }
                />
                {showKeypad && (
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

            <div className="sub-box-soft" style={{ marginTop: 12 }}>
              <div className="row-between" style={{ flexWrap: 'wrap', gap: 8 }}>
                <span style={{ fontSize: '0.85rem', fontWeight: 700 }}>
                  {curDraft.handwrittenFileName
                    ? `Đã đính kèm ảnh vở: ${curDraft.handwrittenFileName}`
                    : 'Hoặc chụp ảnh bài giải trong vở để chấm từng bước'}
                </span>
                <label className="btn btn-secondary btn-compact" style={{ cursor: 'pointer' }}>
                  Chọn ảnh bài làm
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

            {!timedExam && isQuestionAnswered(curQuestion, curDraft) && instantChecked[curQuestion.id] && (
              <div
                className={`sub-box ${
                  instantChecked[curQuestion.id].isCorrect ? '' : 'sub-box-amber'
                }`}
                style={{ marginTop: 12, marginBottom: 0, fontSize: '0.9rem', lineHeight: 1.55 }}
              >
                <div style={{ fontWeight: 800, marginBottom: 4 }}>
                  {instantChecked[curQuestion.id].isCorrect
                    ? 'Chính xác!'
                    : `Cần xem lại · Đáp án đúng: ${instantChecked[curQuestion.id].answerVi}`}
                </div>
                {instantChecked[curQuestion.id].formulaVi && (
                  <div style={{ marginBottom: 4, color: 'var(--green-main)' }}>
                    <strong>Công thức:</strong>{' '}
                    <MathText text={instantChecked[curQuestion.id].formulaVi || ''} />
                  </div>
                )}
                <div>
                  <strong>Hướng giải:</strong>
                  <div style={{ marginTop: 4 }}>
                    <MathText text={instantChecked[curQuestion.id].explanationVi} />
                  </div>
                </div>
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
              {!timedExam &&
                isQuestionAnswered(curQuestion, curDraft) &&
                !instantChecked[curQuestion.id] && (
                  <button
                    type="button"
                    className="btn btn-secondary btn-compact"
                    onClick={handleInstantCheckCurrent}
                  >
                    Kiểm tra câu
                  </button>
                )}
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
                  onClick={handleSubmitExam}
                >
                  {gradingExam ? 'Đang chấm bài' : 'Nộp bài ngay'}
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
          {subTab === 'exam' && questions.length > 0 && !gradeSummary && (
            <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap', alignItems: 'center' }}>
              <span className="pill pill-amber">
                <span className="live-pulse-dot" />
                {timedExam ? `Còn ${remMm}:${remSs}` : `Đốt giờ ${burnMm}:${burnSs}`}
              </span>
              {timedExam && (
                <span className={`pill ${blurCount === 0 ? 'pill-green' : 'pill-amber'}`}>
                  {blurCount === 0 ? 'Phòng thi chuẩn' : `Rời phòng ${blurCount} lần`}
                </span>
              )}
            </div>
          )}
          {onClose && (
            <button type="button" className="btn btn-secondary btn-compact" onClick={onClose}>
              Đóng
            </button>
          )}
        </div>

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
            className={`segmented-btn ${subTab === 'tutor' ? 'segmented-btn-active' : ''}`}
            onClick={() => {
              soundEngine.playUiTap();
              setSubTab('tutor');
            }}
          >
            Trợ giảng từng bước
          </button>
          <button
            type="button"
            className={`segmented-btn ${subTab === 'advisors' ? 'segmented-btn-active' : ''}`}
            onClick={() => {
              soundEngine.playUiTap();
              setSubTab('advisors');
            }}
          >
            Cố vấn Quán Cafe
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
            <div className="row-between" style={{ flexWrap: 'wrap', marginBottom: 12, gap: 8 }}>
              <div className="weekday-row">
                {[
                  { cnt: 6, label: '6 câu' },
                  { cnt: 12, label: '12 câu chuẩn' },
                  { cnt: 22, label: '22 câu' },
                  { cnt: 28, label: '28 câu trọn đề' },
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
                <button
                  type="button"
                  className={`day-chip ${timedExam ? 'day-chip-active' : ''}`}
                  onClick={() => {
                    const nextTimed = !timedExam;
                    setTimedExam(nextTimed);
                    if (nextTimed && questions.length > 0 && remainingExamSec === 0) {
                      setRemainingExamSec(Math.max(6, Math.round(questions.length * 3.5)) * 60);
                    }
                  }}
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
                  {loadingExam
                    ? 'Đang soạn đề'
                    : repairMistakesMode && !questions.length
                      ? 'Làm đề sửa lỗi'
                      : questions.length
                        ? 'Đổi đề mới'
                        : 'Tạo đề ngay'}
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
                    <label className="field-label" htmlFor="exam-popup-topic">
                      Chuyên đề trọng tâm
                    </label>
                    <select
                      id="exam-popup-topic"
                      className="input-field"
                      value={topicId}
                      onChange={(e) => setTopicId(e.target.value)}
                    >
                      <option value="">Tổng hợp cả môn ({gradeLevel})</option>
                      {availableTopics.map((tp) => (
                        <option key={tp.topicId} value={tp.topicId}>
                          {tp.titleVi}
                        </option>
                      ))}
                    </select>
                  </div>

                  <div style={{ marginBottom: 10 }}>
                    <span className="field-label">Quy mô đề (đủ 3 phần câu hỏi)</span>
                    <div className="weekday-row">
                      {[
                        { cnt: 6, label: '6 câu nhanh' },
                        { cnt: 12, label: '12 câu chuẩn' },
                        { cnt: 22, label: '22 câu đề thi' },
                        { cnt: 28, label: '28 câu đầy đủ' },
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
                    </div>
                  </div>

                  <div style={{ marginBottom: 14 }}>
                    <span className="field-label">Hình thức làm bài</span>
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

            {loadingExam && (
              <div>
                <div className="skeleton-box" />
                <div className="skeleton-box" />
              </div>
            )}

            {!loadingExam && questions.length === 0 && !gradeSummary && (
              <div className="sub-box-soft" style={{ textAlign: 'center', padding: '18px 14px' }}>
                <div style={{ fontWeight: 800, fontSize: '1.04rem', marginBottom: 6 }}>
                  Bộ đề {questionCount} câu · {SUBJECT_LIST.find((s) => s.code === subjectCode)?.label} · {gradeLevel}
                </div>
                <div style={{ fontSize: '0.88rem', color: 'var(--ink-muted)', marginBottom: 12 }}>
                  Đủ 3 phần: Trắc nghiệm 4 lựa chọn, Đúng/Sai 4 ý và Điền đáp số ngắn (hoặc chụp ảnh bài giải trong vở).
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
            )}

            {!loadingExam && curQuestion && curDraft && !gradeSummary && (
              <div
                className="sub-box"
                style={{
                  borderWidth: 1.5,
                  userSelect: timedExam ? 'none' : 'auto',
                }}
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
                <div className="row-between" style={{ marginBottom: 10, flexWrap: 'wrap' }}>
                  <div className="weekday-row">
                    {questions.map((q, idx) => {
                      const done = isQuestionAnswered(q, drafts[q.id]);
                      return (
                        <button
                          key={q.id}
                          type="button"
                          className={`day-chip ${
                            idx === currentIdx ? 'day-chip-active' : ''
                          }`}
                          style={{
                            borderColor: done ? 'var(--green-main)' : undefined,
                          }}
                          onClick={() => {
                            updateCurrentElapsed();
                            setCurrentIdx(idx);
                          }}
                        >
                          Câu {idx + 1} {done ? '✓' : ''}
                        </button>
                      );
                    })}
                  </div>
                  <span className="pill pill-green">
                    {curFormat === 'true_false'
                      ? 'Phần II · Đúng / Sai 4 ý'
                      : curFormat === 'short_answer'
                        ? 'Phần III · Trả lời ngắn'
                        : 'Phần I · Chọn 1 đáp án'}
                  </span>
                </div>

                {curQuestion.contextPassageVi && (
                  <div className="sub-box-soft" style={{ fontSize: '0.92rem', lineHeight: 1.5 }}>
                    <MathText text={curQuestion.contextPassageVi} />
                  </div>
                )}

                <div style={{ fontSize: '1.04rem', fontWeight: 700, lineHeight: 1.55, marginBottom: 12 }}>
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
                          disabled={timedExam && readingLockSec > 0}
                          className={`option-btn ${selected ? 'option-btn-selected' : ''}`}
                          onClick={() => {
                            if (timedExam && readingLockSec > 0) return;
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
                      return (
                        <div key={`${curQuestion.id}_tf_${sIdx}`} className="sub-box-soft">
                          <div style={{ fontWeight: 600, marginBottom: 8, lineHeight: 1.45 }}>
                            <strong>{keyLbl})</strong> <MathText text={content} />
                          </div>
                          <div className="grid-2">
                            <button
                              type="button"
                              className={`btn btn-compact ${
                                chosen === true ? 'btn-primary' : 'btn-secondary'
                              }`}
                              onClick={() => {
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
                              className={`btn btn-compact ${
                                chosen === false ? 'btn-amber' : 'btn-secondary'
                              }`}
                              onClick={() => {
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
                        onClick={() => setShowKeypad((v) => !v)}
                      >
                        {showKeypad ? 'Ẩn ký hiệu' : 'Bàn phím Toán'}
                      </button>
                    </div>
                    <input
                      id="exam-short-ans"
                      className="input-field"
                      placeholder="VD: 8,2 hoặc -3/5"
                      value={curDraft.shortAnswerText}
                      onChange={(e) =>
                        setDrafts((prev) => ({
                          ...prev,
                          [curQuestion.id]: { ...curDraft, shortAnswerText: e.target.value },
                        }))
                      }
                    />
                    {showKeypad && (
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

                <div className="sub-box-soft" style={{ marginTop: 12 }}>
                  <div className="row-between" style={{ flexWrap: 'wrap', gap: 8 }}>
                    <span style={{ fontSize: '0.85rem', fontWeight: 700 }}>
                      {curDraft.handwrittenFileName
                        ? `Đã đính kèm ảnh vở: ${curDraft.handwrittenFileName}`
                        : 'Hoặc chụp ảnh bài giải trong vở để chấm từng bước'}
                    </span>
                    <label className="btn btn-secondary btn-compact" style={{ cursor: 'pointer' }}>
                      Chọn ảnh bài làm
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

                {!timedExam && isQuestionAnswered(curQuestion, curDraft) && (
                  <div style={{ marginTop: 10 }}>
                    {!instantChecked[curQuestion.id] ? (
                      <button
                        type="button"
                        className="btn btn-secondary btn-compact"
                        onClick={handleInstantCheckCurrent}
                      >
                        Kiểm tra câu này
                      </button>
                    ) : (
                      <div
                        className={`sub-box ${
                          instantChecked[curQuestion.id].isCorrect ? '' : 'sub-box-amber'
                        }`}
                        style={{ marginBottom: 0, fontSize: '0.89rem', lineHeight: 1.48 }}
                      >
                        <div style={{ fontWeight: 800, marginBottom: 4 }}>
                          {instantChecked[curQuestion.id].isCorrect
                            ? 'Chính xác!'
                            : `Cần xem lại · Đáp án đúng: ${instantChecked[curQuestion.id].answerVi}`}
                        </div>
                        {instantChecked[curQuestion.id].formulaVi && (
                          <div style={{ marginBottom: 4, color: 'var(--green-main)' }}>
                            <strong>Công thức:</strong>{' '}
                            <MathText text={instantChecked[curQuestion.id].formulaVi || ''} />
                          </div>
                        )}
                        <div>
                          <strong>Hướng giải:</strong>{' '}
                          <MathText text={instantChecked[curQuestion.id].explanationVi} />
                        </div>
                      </div>
                    )}
                  </div>
                )}

                <div className="row-between" style={{ marginTop: 14, flexWrap: 'wrap', gap: 8 }}>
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

                  <div style={{ display: 'flex', gap: 8 }}>
                    {currentIdx < questions.length - 1 && (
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
                    )}
                    <button
                      type="button"
                      className="btn btn-amber btn-compact"
                      disabled={gradingExam}
                      onClick={handleSubmitExam}
                    >
                      {gradingExam ? 'Đang chấm bài' : 'Nộp bài ngay'}
                    </button>
                  </div>
                </div>
              </div>
            )}

            {gradeSummary && (
              <div className="sub-box-amber mc-enter">
                <div className="row-between" style={{ marginBottom: 10, flexWrap: 'wrap' }}>
                  <div>
                    <div style={{ fontWeight: 800, fontSize: '1.12rem' }}>
                      Kết quả: {gradeSummary.correctCount}/{gradeSummary.totalQuestions} câu đúng ({gradeSummary.scaledTenPointScore} điểm)
                    </div>
                    <div style={{ fontSize: '0.86rem', color: 'var(--green-main)', fontWeight: 700 }}>
                      Đã đốt {gradeSummary.burnedMinutes} phút học thật
                      {gradeSummary.earnedCoins > 0 ? ` · +${gradeSummary.earnedCoins} Xu thưởng` : ''}
                      {masteryBeforeAfter
                        ? ` · Vững chuyên đề: ${Math.round(masteryBeforeAfter.before)}% → ${Math.round(masteryBeforeAfter.after)}%`
                        : ''}
                    </div>
                  </div>
                  <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
                    {gradeSummary.correctCount < gradeSummary.totalQuestions && (
                      <button
                        type="button"
                        className="btn btn-amber btn-compact"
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
                      onClick={handleGenerateExam}
                    >
                      Luyện đề tiếp
                    </button>
                  </div>
                </div>

                {gradeSummary.reviews.map((rev, idx) => (
                  <div key={rev.questionId} className="sub-box" style={{ marginBottom: 10 }}>
                    <div className="row-between" style={{ marginBottom: 6 }}>
                      <strong>Câu {idx + 1}</strong>
                      <span className={`pill ${rev.isCorrect ? 'pill-green' : 'pill-amber'}`}>
                        {rev.isCorrect ? (
                          'Chính xác'
                        ) : (
                          <span>
                            Cần lưu ý · Đáp án: <MathText text={rev.correctAnswerDisplayVi} />
                          </span>
                        )}
                      </span>
                    </div>
                    {rev.stem && (
                      <div style={{ fontWeight: 600, marginBottom: 6 }}>
                        <MathText text={rev.stem} />
                      </div>
                    )}
                    {!rev.isCorrect && rev.whereWentWrongVi && (
                      <div style={{ fontSize: '0.88rem', color: 'var(--danger-main)', marginBottom: 4 }}>
                        <strong>Chỗ dễ nhầm:</strong> <MathText text={rev.whereWentWrongVi} />
                      </div>
                    )}
                    {rev.keyFormulaVi && (
                      <div style={{ fontSize: '0.88rem', color: 'var(--green-main)', marginBottom: 4 }}>
                        <strong>Công thức nhớ nhanh:</strong> <MathText text={rev.keyFormulaVi} />
                      </div>
                    )}
                    {rev.explanationVi && (
                      <div style={{ fontSize: '0.9rem', lineHeight: 1.56 }}>
                        <strong>Hướng giải:</strong>
                        <div style={{ marginTop: 4 }}>
                          <MathText text={rev.explanationVi} />
                        </div>
                      </div>
                    )}
                  </div>
                ))}
              </div>
            )}
          </div>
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
                          style={{ minHeight: 34, padding: '4px 10px', fontSize: '0.8rem' }}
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
                  style={{ minHeight: 30, padding: '2px 8px', fontSize: '0.8rem' }}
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
                <strong>Cách khắc phục:</strong> <MathText text={m.howToFixVi} />
              </div>
            </div>
          ))}
        </section>
      )}
    </div>
  );
};
