import React, { useEffect, useState } from 'react';
import { iosApi } from '../lib/apiClient';
import {
  enqueuePendingCompletion,
  gradeQuestionLocally,
  loadOfflineDeck,
} from '../lib/offlineStore';
import { ChallengeQuestion, GroupItem, QuestionAnswerDraft } from '../types';
import {
  QuestionFields,
  createEmptyAnswerDraft,
  isAnswerDraftComplete,
} from './QuestionFields';
import { MathText } from './MathText';

interface WakeChallengeScreenProps {
  alarmId: string;
  groups?: GroupItem[];
  fromRingingAlarm?: boolean;
  onSolveWindowExpired?: () => void;
  onFinishedAndBack: () => void;
}

export const WakeChallengeScreen: React.FC<WakeChallengeScreenProps> = ({
  alarmId,
  groups = [],
  fromRingingAlarm = false,
  onSolveWindowExpired,
  onFinishedAndBack,
}) => {
  const [question, setQuestion] = useState<ChallengeQuestion | null>(null);
  const [backupPool, setBackupPool] = useState<ChallengeQuestion[]>([]);
  const [loading, setLoading] = useState(true);
  const [usingOfflineDeck, setUsingOfflineDeck] = useState(false);

  const [draft, setDraft] = useState<QuestionAnswerDraft>(() => createEmptyAnswerDraft(null));
  const [submitting, setSubmitting] = useState(false);
  const [postingBounty, setPostingBounty] = useState(false);
  const [bountyNoticeVi, setBountyNoticeVi] = useState<string | null>(null);
  const [wrongCount, setWrongCount] = useState(0);
  const [feedbackVi, setFeedbackVi] = useState<string | null>(null);
  const [hintVi, setHintVi] = useState<string | null>(null);
  const [completedInfo, setCompletedInfo] = useState<{
    messageVi: string;
    explanationVi: string;
    savedOffline: boolean;
  } | null>(null);
  const [muteSecLeft, setMuteSecLeft] = useState<number>(120);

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
  }, [fromRingingAlarm, completedInfo, alarmId]);

  const resetInputs = (q: ChallengeQuestion | null) => {
    setDraft(createEmptyAnswerDraft(q));
    setFeedbackVi(null);
    setBountyNoticeVi(null);
  };

  const loadQuestion = async () => {
    setLoading(true);
    try {
      const data = await iosApi.fetchWakeChallenge(alarmId);
      setQuestion(data.question);
      setBackupPool(data.backupQuestions || []);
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
    if (backupPool.length === 0) {
      void loadQuestion();
      return;
    }
    const [next, ...rest] = backupPool;
    const rotated = question ? [...rest, question] : rest;
    setQuestion(next);
    setBackupPool(rotated);
    setWrongCount(0);
    setHintVi(null);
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
            question.questionFormat === 'short_answer' ? draft.shortAnswerText.trim() : undefined,
        },
        idempKey
      );

      if (res.completed && res.isCorrect) {
        setCompletedInfo({
          messageVi: res.messageVi,
          explanationVi: res.explanationVi || '',
          savedOffline: false,
        });
      } else {
        setWrongCount(res.wrongAttempts || wrongCount + 1);
        setFeedbackVi(res.messageVi);
        if (res.hintVi) setHintVi(res.hintVi);
      }
    } catch {
      // Mất mạng lúc tắt chuông sáng -> chấm bằng bộ đề lưu sẵn trên máy & xếp hàng gửi bù
      const localDeck = loadOfflineDeck();
      const matched = localDeck.find((item) => item.questionId === question.questionId) || question;
      const localGrade = gradeQuestionLocally(matched, {
        chosenOptionIndex: draft.chosenOptionIndex ?? undefined,
        trueFalseChoices: finalizedTf,
        shortAnswerText: draft.shortAnswerText.trim(),
      });
      setUsingOfflineDeck(true);

      if (localGrade.isCorrect) {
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
            matched.questionFormat === 'short_answer' ? draft.shortAnswerText.trim() : undefined,
          completedAtIso: new Date().toISOString(),
        });
        setCompletedInfo({
          messageVi:
            'Đã ghi nhận hoàn thành trên máy! Ngay khi có mạng, kết quả sẽ tự báo cho nhóm học của bạn.',
          explanationVi: matched.explanationVi || '',
          savedOffline: true,
        });
      } else {
        const nextWrong = wrongCount + 1;
        setWrongCount(nextWrong);
        setFeedbackVi(localGrade.messageVi);
        if (nextWrong >= 3 && matched.hintVi) setHintVi(matched.hintVi);
      }
    } finally {
      setSubmitting(false);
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

      {usingOfflineDeck && (
        <div className="notice-banner notice-warn">
          <span>Mạng đang yếu · Vẫn làm bài bình thường trên máy</span>
          <button type="button" className="btn btn-secondary btn-compact" onClick={loadQuestion}>
            Thử lại
          </button>
        </div>
      )}

      <div className="card card-green">
        <div className="row-between" style={{ marginBottom: 10 }}>
          <span className="pill pill-green">
            Môn {question.subjectLabelVi} · {question.gradeBand}
          </span>
          <span className="pill pill-amber">{question.formatLabelVi}</span>
        </div>

        <div style={{ fontSize: '0.88rem', fontWeight: 700, color: 'var(--ink-muted)', marginBottom: 6 }}>
          {question.topicTitleVi}
        </div>

        <MathText
          as="p"
          text={question.prompt}
          style={{ fontSize: '1.14rem', fontWeight: 700, lineHeight: 1.54, margin: '0 0 16px 0' }}
        />

        <QuestionFields
          question={question}
          draft={draft}
          disabled={Boolean(completedInfo)}
          onChange={setDraft}
        />

        {feedbackVi && !completedInfo && (
          <div className="notice-banner notice-warn" style={{ marginTop: 8 }}>
            <span>{feedbackVi}</span>
          </div>
        )}

        {hintVi && !completedInfo && (
          <div className="sub-box-soft" style={{ fontSize: '0.9rem', lineHeight: 1.45 }}>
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
            <div className="notice-banner notice-ok">
              <span>{completedInfo.messageVi}</span>
            </div>
            {completedInfo.explanationVi && (
              <div className="sub-box-soft" style={{ fontSize: '0.9rem', lineHeight: 1.48 }}>
                <strong>Giải thích nhanh:</strong> <MathText text={completedInfo.explanationVi} />
              </div>
            )}
            <button type="button" className="btn btn-primary btn-full" onClick={onFinishedAndBack}>
              Về lịch học nhóm
            </button>
          </div>
        ) : (
          <div style={{ marginTop: 10, display: 'flex', flexDirection: 'column', gap: 10 }}>
            <button
              type="button"
              className="btn btn-primary btn-full"
              disabled={!canSubmit}
              onClick={handleSubmitAnswer}
            >
              {submitting ? 'Đang kiểm tra...' : 'Nộp đáp án'}
            </button>

            {wrongCount >= 1 && groups.length > 0 && (
              <button
                type="button"
                className="btn btn-amber btn-compact btn-full"
                disabled={postingBounty}
                onClick={handleAskGroupRescue}
              >
                {postingBounty ? 'Đang gửi nhóm...' : 'Nhờ nhóm cứu bồ (+15 Xu)'}
              </button>
            )}

            <div className="row-between">
              <button
                type="button"
                className="btn btn-ghost btn-compact"
                onClick={handleSwitchAnotherQuestion}
              >
                Đổi câu khác
              </button>

              {wrongCount >= 5 && (
                <button
                  type="button"
                  className="btn btn-secondary btn-compact"
                  onClick={onFinishedAndBack}
                >
                  Bỏ lượt (0 thưởng)
                </button>
              )}
            </div>
          </div>
        )}
      </div>
    </div>
  );
};
