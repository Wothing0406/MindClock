import React, { useEffect, useState } from 'react';
import { UserFacingError, iosApi } from '../lib/apiClient';
import { getSubjectMeta, loadCafePreferences } from '../lib/catalog';
import {
  enqueuePendingCompletion,
  gradeQuestionLocally,
  loadOfflineDeck,
} from '../lib/offlineStore';
import { soundEngine } from '../lib/soundEngine';
import {
  ChallengeQuestion,
  GroupItem,
  QuestionAnswerDraft,
  SharedWalletSnapshot,
} from '../types';
import { MathInputKeypad } from './MathInputKeypad';
import { MathText, StepExplanationList } from './MathText';
import {
  QuestionFields,
  createEmptyAnswerDraft,
  isAnswerDraftComplete,
} from './QuestionFields';

function getLocalPeriodLabelVi(): string {
  const h = new Date().getHours();
  if (h >= 4 && h < 11) return 'buổi sáng';
  if (h >= 11 && h < 14) return 'buổi trưa';
  if (h >= 14 && h < 18) return 'buổi chiều';
  return 'buổi tối';
}

interface WakeChallengeScreenProps {
  alarmId: string;
  subjectCodeHint?: string;
  groups?: GroupItem[];
  wallet?: SharedWalletSnapshot | null;
  isGuestLocalMode?: boolean;
  fromRingingAlarm?: boolean;
  skipOpeningScene?: boolean;
  ringNonce?: number;
  onWalletUpdated?: (wallet: SharedWalletSnapshot) => void;
  onSolveWindowExpired?: () => void;
  onEnterStudyDesk?: (subjectCode: string) => void;
  onFinishedAndBack: (bannerNoticeVi?: string) => void;
}

const MAX_QUESTION_SWAPS = 2;

export const WakeChallengeScreen: React.FC<WakeChallengeScreenProps> = ({
  alarmId,
  subjectCodeHint,
  groups = [],
  wallet,
  isGuestLocalMode = false,
  fromRingingAlarm = false,
  skipOpeningScene = false,
  ringNonce = 0,
  onWalletUpdated,
  onSolveWindowExpired,
  onEnterStudyDesk,
  onFinishedAndBack,
}) => {
  const reduceMotion =
    loadCafePreferences().reduceMotion ||
    (typeof window !== 'undefined' &&
      typeof window.matchMedia === 'function' &&
      window.matchMedia('(prefers-reduced-motion: reduce)').matches);

  const [openingSceneLeft, setOpeningSceneLeft] = useState<number>(
    !skipOpeningScene && !reduceMotion ? 8 : 0
  );
  const [question, setQuestion] = useState<ChallengeQuestion | null>(null);
  const [backupPool, setBackupPool] = useState<ChallengeQuestion[]>([]);
  const [swapsRemaining, setSwapsRemaining] = useState<number>(MAX_QUESTION_SWAPS);
  const [loading, setLoading] = useState(true);
  const [usingOfflineDeck, setUsingOfflineDeck] = useState(false);
  const [activeMatrixInfo, setActiveMatrixInfo] = useState<{
    matrixId: string;
    titleVi: string;
    scope: string;
    subjectCode: string;
    topicTitleVi: string;
  } | null>(null);

  const [draft, setDraft] = useState<QuestionAnswerDraft>(() => createEmptyAnswerDraft(null));
  const [showMathKeypad, setShowMathKeypad] = useState(false);
  const [submitting, setSubmitting] = useState(false);
  const [usingBreak, setUsingBreak] = useState(false);
  const [postingBounty, setPostingBounty] = useState(false);
  const [bountyNoticeVi, setBountyNoticeVi] = useState<string | null>(null);
  const [wrongCount, setWrongCount] = useState(0);
  const [feedbackVi, setFeedbackVi] = useState<string | null>(null);
  const [hintVi, setHintVi] = useState<string | null>(null);
  const [completedInfo, setCompletedInfo] = useState<{
    messageVi: string;
    explanationVi: string;
    savedOffline: boolean;
    skippedZeroReward?: boolean;
  } | null>(null);
  const [muteSecLeft, setMuteSecLeft] = useState<number>(120);

  useEffect(() => {
    if (loading || openingSceneLeft <= 0) return;
    const t = window.setInterval(() => {
      setOpeningSceneLeft((cur) => (cur <= 1 ? 0 : cur - 1));
    }, 1000);
    return () => window.clearInterval(t);
  }, [loading, openingSceneLeft]);

  useEffect(() => {
    if (!fromRingingAlarm || completedInfo) return;
    setMuteSecLeft(120);
    const id = window.setInterval(() => {
      setMuteSecLeft((prev) => {
        if (prev <= 1) {
          window.clearInterval(id);
          onSolveWindowExpired?.();
          return 0;
        }
        return prev - 1;
      });
    }, 1000);
    return () => window.clearInterval(id);
  }, [fromRingingAlarm, completedInfo, alarmId, ringNonce]);

  const resetInputs = (q: ChallengeQuestion | null) => {
    setDraft(createEmptyAnswerDraft(q));
    setFeedbackVi(null);
    setBountyNoticeVi(null);
  };

  const loadQuestion = async () => {
    setLoading(true);
    if (isGuestLocalMode) {
      const localDeck = loadOfflineDeck();
      const first = localDeck[0] || null;
      setQuestion(first);
      setBackupPool(localDeck.slice(1));
      setUsingOfflineDeck(true);
      resetInputs(first);
      setLoading(false);
      return;
    }
    try {
      const data = await iosApi.fetchWakeChallenge(alarmId, subjectCodeHint);
      setQuestion(data.question);
      setBackupPool(data.backupQuestions || []);
      setActiveMatrixInfo(data.activeMatrix || null);
      setUsingOfflineDeck(false);
      resetInputs(data.question);
    } catch {
      const localDeck = loadOfflineDeck();
      const first = localDeck[0] || null;
      setQuestion(first);
      setBackupPool(localDeck.slice(1));
      setUsingOfflineDeck(true);
      resetInputs(first);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    void loadQuestion();
  }, [alarmId]);

  const handleSwitchAnotherQuestion = () => {
    if (swapsRemaining <= 0) return;
    soundEngine.playUiTap();
    setSwapsRemaining((cur) => Math.max(0, cur - 1));
    if (fromRingingAlarm) {
      setMuteSecLeft(120);
    }
    if (backupPool.length === 0) {
      void loadQuestion();
      return;
    }
    const [next, ...rest] = backupPool;
    const rotated = question ? [...rest, question] : rest;
    setQuestion(next);
    setBackupPool(rotated);
    setHintVi(wrongCount >= 3 && next.hintVi ? next.hintVi : null);
    resetInputs(next);
  };

  const canSubmit = !submitting && !completedInfo && isAnswerDraftComplete(question, draft);

  const handleSubmitAnswer = async () => {
    if (!question || !canSubmit) return;
    setSubmitting(true);
    setFeedbackVi(null);

    const attemptId = `ios_att_${Date.now()}_${Math.random().toString(36).slice(2, 8)}`;
    const idempKey = `wake_submit_${alarmId}_${question.questionId}_${attemptId}`;
    const finalizedTf =
      question.questionFormat === 'true_false'
        ? draft.trueFalseChoices.map((c) => Boolean(c))
        : undefined;

    if (!isGuestLocalMode) {
      try {
        const res = await iosApi.submitChallenge(
          {
            alarmId,
            questionId: question.questionId,
            clientAttemptId: attemptId,
            chosenOptionIndex:
              question.questionFormat === 'multiple_choice'
                ? (draft.chosenOptionIndex ?? 0)
                : undefined,
            trueFalseChoices: finalizedTf,
            shortAnswerText:
              question.questionFormat === 'short_answer'
                ? draft.shortAnswerText.trim()
                : undefined,
          },
          idempKey
        );

        if (res.completed && res.isCorrect) {
          soundEngine.playRewardChime('streak');
          setCompletedInfo({
            messageVi: res.messageVi,
            explanationVi: res.explanationVi || '',
            savedOffline: false,
          });
        } else {
          const nextW = res.wrongAttempts || wrongCount + 1;
          setWrongCount(nextW);
          setFeedbackVi(res.messageVi);
          if (res.hintVi || (nextW >= 3 && question.hintVi)) {
            setHintVi(res.hintVi || question.hintVi || null);
          }
        }
        setSubmitting(false);
        return;
      } catch (err) {
        // Nếu lỗi kết nối hoặc hệ thống tạm bận (uncertain), chấm cục bộ hoặc không tăng sai oan
        if (err instanceof UserFacingError && err.status >= 500) {
          setFeedbackVi(
            'Hệ thống đang kiểm tra chậm một nhịp (không tính là lần trả lời sai). Bạn bấm Nộp lại nhé.'
          );
          setSubmitting(false);
          return;
        }
      }
    }

    const localDeck = loadOfflineDeck();
    const matched = localDeck.find((item) => item.questionId === question.questionId) || question;
    const hasLocalAnswerKey =
      typeof matched.correctIndex === 'number' ||
      Boolean(matched.shortAnswerCanonical) ||
      Boolean(matched.acceptedAnswers && matched.acceptedAnswers.length > 0) ||
      Boolean((matched.statements || []).some((s) => typeof s.isTrue === 'boolean'));

    if (!hasLocalAnswerKey) {
      setFeedbackVi(
        'Mạng tạm chập chờn nên chưa kiểm tra được đáp án (không tính là lần trả lời sai). Bạn bấm Nộp đáp án lại nhé.'
      );
      setSubmitting(false);
      return;
    }

    const localGrade = gradeQuestionLocally(matched, {
      chosenOptionIndex: draft.chosenOptionIndex ?? undefined,
      trueFalseChoices: finalizedTf,
      shortAnswerText: draft.shortAnswerText.trim(),
    });
    setUsingOfflineDeck(true);

    if (localGrade.isCorrect) {
      if (!isGuestLocalMode) {
        enqueuePendingCompletion({
          idempotencyKey: idempKey,
          alarmId,
          questionId: matched.questionId,
          clientAttemptId: attemptId,
          chosenOptionIndex:
            matched.questionFormat === 'multiple_choice'
              ? (draft.chosenOptionIndex ?? 0)
              : undefined,
          trueFalseChoices: finalizedTf,
          shortAnswerText:
            matched.questionFormat === 'short_answer'
              ? draft.shortAnswerText.trim()
              : undefined,
          completedAtIso: new Date().toISOString(),
        });
      }
      soundEngine.playRewardChime('correct');
      const periodVi = getLocalPeriodLabelVi();
      setCompletedInfo({
        messageVi: isGuestLocalMode
          ? `Chính xác! Bạn đã hoàn thành câu khởi động ${periodVi}.`
          : `Đã ghi nhận hoàn thành ${periodVi} trên máy! Ngay khi có mạng, kết quả sẽ tự báo cho nhóm.`,
        explanationVi: matched.explanationVi || '',
        savedOffline: true,
      });
    } else {
      const nextWrong = wrongCount + 1;
      setWrongCount(nextWrong);
      setFeedbackVi(localGrade.messageVi);
      if (nextWrong >= 3 && matched.hintVi) setHintVi(matched.hintVi);
    }
    setSubmitting(false);
  };

  const handleUseBreakTicketOrCoins = async () => {
    if (usingBreak || isGuestLocalMode) return;
    const hasTicket = (wallet?.breakTickets || 0) > 0;
    const hasCoins = (wallet?.coins || 0) >= 100;
    if (!hasTicket && !hasCoins) return;
    setUsingBreak(true);
    setFeedbackVi(null);
    try {
      const updated = await iosApi.useBreakTicket({
        sessionId: `${alarmId}_${Date.now()}`,
        useCoinsDirectly: !hasTicket,
        idempotencyKey: `break_wake_${alarmId}_${Date.now()}`,
      });
      onWalletUpdated?.(updated);
      onFinishedAndBack(
        hasTicket
          ? 'Đã dùng 1 Vé Phá Chuông để dừng báo thức (0 Chuỗi · 0 EXP hôm nay).'
          : 'Đã dùng 100 Xu để dừng báo thức khẩn cấp (0 Chuỗi · 0 EXP hôm nay).'
      );
    } catch (err) {
      setFeedbackVi(
        err instanceof Error ? err.message : 'Chưa sử dụng được Vé Phá Chuông lúc này.'
      );
    } finally {
      setUsingBreak(false);
    }
  };

  const handleAskGroupRescue = async () => {
    if (!question || groups.length === 0 || postingBounty) return;
    setPostingBounty(true);
    try {
      const targetGroup = groups[0];
      await iosApi.createGroupBounty(targetGroup.groupId, { questionId: question.questionId });
      setBountyNoticeVi(
        `Đã đăng câu hỏi lên Bảng Cứu Bồ nhóm "${targetGroup.name}" (bạn giải đúng nhận +15 Xu).`
      );
    } catch (err) {
      setBountyNoticeVi(err instanceof Error ? err.message : 'Chưa gửi được câu lên nhóm.');
    } finally {
      setPostingBounty(false);
    }
  };

  if (loading) {
    return (
      <div>
        <div className="skeleton-box" />
        <div className="skeleton-box" style={{ height: 220 }} />
      </div>
    );
  }

  if (!question) {
    return (
      <div className="card">
        <h2 className="section-heading">Chưa có câu hỏi</h2>
        <p>Bộ câu hỏi đang trống. Bạn bấm tải lại để bắt đầu nhé.</p>
        <button type="button" className="btn btn-primary btn-full" onClick={loadQuestion}>
          Tải lại câu hỏi
        </button>
      </div>
    );
  }

  const subjectMeta = getSubjectMeta(question.subjectCode);
  const hasTicket = (wallet?.breakTickets || 0) > 0;
  const canBreakWithCoins = !hasTicket && (wallet?.coins || 0) >= 100;

  return (
    <div style={{ paddingBottom: 24 }}>
      {fromRingingAlarm && !completedInfo && (
        <div className="notice-banner notice-warn">
          <span>
            Đang tạm im chuông để giải câu hỏi · Còn{' '}
            <strong>
              {String(Math.floor(muteSecLeft / 60)).padStart(2, '0')}:
              {String(muteSecLeft % 60).padStart(2, '0')}
            </strong>
          </span>
        </div>
      )}

      {usingOfflineDeck && !isGuestLocalMode && (
        <div className="notice-banner notice-warn">
          <span>Mạng đang yếu · Vẫn làm bài bình thường từ bộ đề lưu sẵn trên máy</span>
          <button type="button" className="btn btn-secondary btn-compact" onClick={loadQuestion}>
            Thử lại
          </button>
        </div>
      )}

      {openingSceneLeft > 0 && !completedInfo ? (
        <section
          className="card"
          aria-label="Cảnh mở màn buổi sáng"
          style={{
            background: 'linear-gradient(155deg, #101A30 0%, #1C2944 100%)',
            color: '#F7FAFF',
            borderColor: '#2D3C5E',
          }}
        >
          <div className="row-between" style={{ marginBottom: 10 }}>
            <span className="pill" style={{ background: '#126F73', color: '#FFFFFF', border: 'none' }}>
              Khởi động {question.subjectLabelVi} · {openingSceneLeft}s
            </span>
            <button
              type="button"
              className="btn btn-secondary btn-compact"
              onClick={() => setOpeningSceneLeft(0)}
            >
              Bỏ qua mở màn
            </button>
          </div>
          <h2 style={{ margin: '0 0 8px 0', fontSize: '1.22rem', color: '#F4B95F' }}>
            {subjectMeta.morningSceneVi.titleVi}
          </h2>
          <p style={{ margin: '0 0 12px 0', fontSize: '0.96rem', lineHeight: 1.55, color: '#E2E8F4' }}>
            {subjectMeta.morningSceneVi.storyVi}
          </p>
          <div style={{ fontSize: '0.84rem', color: '#A5B4CE' }}>
            Chủ đề sáng nay: <strong>{question.topicTitleVi}</strong>
          </div>
        </section>
      ) : (
        <div
          className={`card card-green${
            completedInfo && !completedInfo.skippedZeroReward
              ? ' mc-feedback-correct'
              : ''
          }`}
        >
          <div className="row-between" style={{ marginBottom: 10, flexWrap: 'wrap', gap: 6 }}>
            <span className="pill pill-green">
              Môn {question.subjectLabelVi} · {question.gradeBand}
            </span>
            <span className="pill pill-amber">{question.formatLabelVi}</span>
          </div>

          <div
            style={{
              fontSize: '0.88rem',
              fontWeight: 700,
              color: 'var(--ink-muted)',
              marginBottom: 6,
            }}
          >
            {question.topicTitleVi}
            {activeMatrixInfo && activeMatrixInfo.subjectCode === question.subjectCode ? (
              <span
                className="pill pill-green"
                style={{ marginLeft: 8, fontSize: '0.74rem', padding: '2px 8px' }}
              >
                Theo ma trận: {activeMatrixInfo.titleVi}
              </span>
            ) : null}
          </div>

          <MathText
            as="p"
            text={question.prompt}
            style={{ fontSize: '1.12rem', fontWeight: 700, lineHeight: 1.55, margin: '0 0 16px 0' }}
          />

          <QuestionFields
            question={question}
            draft={draft}
            disabled={Boolean(completedInfo)}
            onChange={setDraft}
          />

          {question.questionFormat === 'short_answer' && !completedInfo && (
            <div style={{ marginTop: 6 }}>
              <button
                type="button"
                className="btn btn-ghost btn-compact"
                onClick={() => setShowMathKeypad((v) => !v)}
              >
                {showMathKeypad ? 'Ẩn bàn phím' : 'Bàn phím ký hiệu'}
              </button>
              {showMathKeypad && (
                <MathInputKeypad
                  value={draft.shortAnswerText}
                  onChange={(next) => setDraft({ ...draft, shortAnswerText: next })}
                />
              )}
            </div>
          )}

          {feedbackVi && !completedInfo && (
            <div key={`wk_fb_${wrongCount}_${feedbackVi.length}`} className="notice-banner notice-warn mc-feedback-wrong" style={{ marginTop: 10 }}>
              <span>
                {feedbackVi}{' '}
                {wrongCount > 0 && wrongCount < 3 && (
                  <em>(Gợi ý 1 bước sẽ mở khi sai rõ lần thứ 3 · hiện tại {wrongCount}/3)</em>
                )}
              </span>
            </div>
          )}

          {wrongCount >= 3 && hintVi && !completedInfo && (
            <div className="sub-box-soft" style={{ fontSize: '0.9rem', lineHeight: 1.45, marginTop: 8 }}>
              <strong>Gợi ý 1 bước:</strong> <MathText text={hintVi} />
            </div>
          )}

          {bountyNoticeVi && (
            <div className="notice-banner notice-ok" style={{ marginTop: 8 }}>
              <span>{bountyNoticeVi}</span>
            </div>
          )}

          {completedInfo ? (
            <div style={{ marginTop: 12 }}>
              <div className="notice-banner notice-ok mc-reward-pop">
                <span>{completedInfo.messageVi}</span>
              </div>
              {completedInfo.explanationVi && (
                <div className="sub-box-soft" style={{ fontSize: '0.9rem', lineHeight: 1.5, marginBottom: 12 }}>
                  <strong style={{ display: 'block', marginBottom: 4 }}>Giải thích từng ý &amp; các bước:</strong>
                  <StepExplanationList text={completedInfo.explanationVi} maxLines={10} />
                </div>
              )}
              <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
                {onEnterStudyDesk && !completedInfo.skippedZeroReward ? (
                  <button
                    type="button"
                    className="btn btn-primary btn-full"
                    onClick={() => onEnterStudyDesk(question.subjectCode)}
                  >
                    Vào bàn học
                  </button>
                ) : null}
                <button
                  type="button"
                  className={`btn ${onEnterStudyDesk && !completedInfo.skippedZeroReward ? 'btn-secondary' : 'btn-primary'} btn-full`}
                  onClick={() =>
                    onFinishedAndBack(
                      completedInfo.skippedZeroReward
                        ? `Đã bỏ lượt câu hỏi ${getLocalPeriodLabelVi()} hôm nay (0 Chuỗi · 0 EXP).`
                        : undefined
                    )
                  }
                >
                  {onEnterStudyDesk && !completedInfo.skippedZeroReward ? 'Đóng' : 'Về trang Báo thức'}
                </button>
              </div>
            </div>
          ) : (
            <div style={{ marginTop: 12, display: 'flex', flexDirection: 'column', gap: 10 }}>
              <button
                type="button"
                className="btn btn-primary btn-full"
                disabled={!canSubmit}
                onClick={handleSubmitAnswer}
              >
                {submitting ? 'Đang kiểm tra...' : 'Nộp đáp án'}
              </button>

              {wrongCount >= 1 && groups.length > 0 && !isGuestLocalMode && (
                <button
                  type="button"
                  className="btn btn-amber btn-compact btn-full"
                  disabled={postingBounty}
                  onClick={handleAskGroupRescue}
                >
                  {postingBounty ? 'Đang gửi nhóm' : 'Nhờ nhóm cứu bồ'}
                </button>
              )}

              <div className="row-between" style={{ flexWrap: 'wrap', gap: 8 }}>
                <button
                  type="button"
                  className="btn btn-secondary btn-compact"
                  disabled={swapsRemaining <= 0}
                  onClick={handleSwitchAnotherQuestion}
                >
                  Đổi câu ({swapsRemaining}/{MAX_QUESTION_SWAPS})
                </button>

                {!isGuestLocalMode && (hasTicket || canBreakWithCoins) ? (
                  <button
                    type="button"
                    className="btn btn-ghost btn-compact"
                    disabled={usingBreak}
                    onClick={handleUseBreakTicketOrCoins}
                  >
                    {usingBreak
                      ? 'Đang xử lý'
                      : hasTicket
                        ? 'Dùng Vé Phá Chuông'
                        : 'Tắt bằng 100 Xu'}
                  </button>
                ) : (
                  <span style={{ fontSize: '0.78rem', color: 'var(--ink-muted)' }}>
                    Không có nút bỏ qua miễn phí
                  </span>
                )}

                {wrongCount >= 5 && (
                  <button
                    type="button"
                    className="btn btn-secondary btn-compact"
                    onClick={() => {
                      const localMatch = loadOfflineDeck().find(
                        (x) => x.questionId === question.questionId
                      );
                      setCompletedInfo({
                        messageVi: `Đã bỏ lượt câu hỏi ${getLocalPeriodLabelVi()} hôm nay (0 Chuỗi · 0 EXP).`,
                        explanationVi:
                          question.explanationVi ||
                          localMatch?.explanationVi ||
                          hintVi ||
                          'Bạn xem lại gợi ý trên và ôn kỹ chuyên đề này vào buổi học tới nhé.',
                        savedOffline: false,
                        skippedZeroReward: true,
                      });
                    }}
                  >
                    Bỏ lượt hôm nay
                  </button>
                )}
              </div>
            </div>
          )}
        </div>
      )}
    </div>
  );
};
