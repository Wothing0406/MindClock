import React, { useEffect, useState } from 'react';
import { iosApi } from '../lib/apiClient';
import {
  enqueuePendingCompletion,
  gradeQuestionLocally,
  loadOfflineDeck,
} from '../lib/offlineStore';
import { ChallengeQuestion } from '../types';

interface WakeChallengeScreenProps {
  alarmId: string;
  onFinishedAndBack: () => void;
}

const OPTION_LETTERS = ['A', 'B', 'C', 'D'];

export const WakeChallengeScreen: React.FC<WakeChallengeScreenProps> = ({
  alarmId,
  onFinishedAndBack,
}) => {
  const [question, setQuestion] = useState<ChallengeQuestion | null>(null);
  const [backupPool, setBackupPool] = useState<ChallengeQuestion[]>([]);
  const [loading, setLoading] = useState(true);
  const [usingOfflineDeck, setUsingOfflineDeck] = useState(false);

  const [selectedOption, setSelectedOption] = useState<number | null>(null);
  const [tfChoices, setTfChoices] = useState<Array<boolean | null>>([null, null, null, null]);
  const [shortInput, setShortInput] = useState('');

  const [submitting, setSubmitting] = useState(false);
  const [wrongCount, setWrongCount] = useState(0);
  const [feedbackVi, setFeedbackVi] = useState<string | null>(null);
  const [hintVi, setHintVi] = useState<string | null>(null);
  const [completedInfo, setCompletedInfo] = useState<{
    messageVi: string;
    explanationVi: string;
    savedOffline: boolean;
  } | null>(null);

  const resetInputs = (q: ChallengeQuestion | null) => {
    setSelectedOption(null);
    const len = q?.statements?.length || 4;
    setTfChoices(Array(len).fill(null));
    setShortInput('');
    setFeedbackVi(null);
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

  const canSubmit = (() => {
    if (!question || submitting || completedInfo) return false;
    if (question.questionFormat === 'multiple_choice') {
      return selectedOption !== null;
    }
    if (question.questionFormat === 'true_false') {
      return tfChoices.every((c) => c !== null);
    }
    return shortInput.trim().length > 0;
  })();

  const handleSubmitAnswer = async () => {
    if (!question || !canSubmit) return;
    setSubmitting(true);
    setFeedbackVi(null);

    const attemptId = `ios_att_${Date.now()}_${Math.random().toString(36).slice(2, 8)}`;
    const idempKey = `wake_submit_${alarmId}_${question.questionId}_${attemptId}`;
    const finalizedTf =
      question.questionFormat === 'true_false'
        ? tfChoices.map((c) => Boolean(c))
        : undefined;

    try {
      const res = await iosApi.submitChallenge(
        {
          alarmId,
          questionId: question.questionId,
          clientAttemptId: attemptId,
          chosenOptionIndex:
            question.questionFormat === 'multiple_choice' ? (selectedOption ?? 0) : undefined,
          trueFalseChoices: finalizedTf,
          shortAnswerText:
            question.questionFormat === 'short_answer' ? shortInput.trim() : undefined,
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
        if (res.hintVi) {
          setHintVi(res.hintVi);
        }
      }
    } catch {
      // Mất mạng lúc đang làm bài sáng -> chấm bằng bộ đề lưu sẵn trên máy & xếp hàng chờ gửi bù
      const localDeck = loadOfflineDeck();
      const matchedWithKey =
        localDeck.find((item) => item.questionId === question.questionId) || question;
      const localGrade = gradeQuestionLocally(matchedWithKey, {
        chosenOptionIndex: selectedOption ?? undefined,
        trueFalseChoices: finalizedTf,
        shortAnswerText: shortInput.trim(),
      });
      setUsingOfflineDeck(true);

      if (localGrade.isCorrect) {
        enqueuePendingCompletion({
          idempotencyKey: idempKey,
          alarmId,
          questionId: matchedWithKey.questionId,
          clientAttemptId: attemptId,
          chosenOptionIndex:
            matchedWithKey.questionFormat === 'multiple_choice'
              ? (selectedOption ?? 0)
              : undefined,
          trueFalseChoices: finalizedTf,
          shortAnswerText:
            matchedWithKey.questionFormat === 'short_answer' ? shortInput.trim() : undefined,
          completedAtIso: new Date().toISOString(),
        });
        setCompletedInfo({
          messageVi:
            'Đã ghi nhận hoàn thành trên máy! Ngay khi có mạng trở lại, kết quả sẽ tự báo cho nhóm học của bạn.',
          explanationVi: matchedWithKey.explanationVi || '',
          savedOffline: true,
        });
      } else {
        const nextWrong = wrongCount + 1;
        setWrongCount(nextWrong);
        setFeedbackVi(localGrade.messageVi);
        if (nextWrong >= 3 && matchedWithKey.hintVi) {
          setHintVi(matchedWithKey.hintVi);
        }
      }
    } finally {
      setSubmitting(false);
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
      {usingOfflineDeck && (
        <div className="notice-banner notice-warn">
          <span>Mạng đang yếu · Vẫn làm bài bình thường trên máy</span>
          <button type="button" className="btn btn-secondary btn-compact" onClick={loadQuestion}>
            Thử lại
          </button>
        </div>
      )}

      <div className="card card-green">
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: 8, marginBottom: 10 }}>
          <span className="pill pill-green">
            Môn {question.subjectLabelVi} · {question.gradeBand}
          </span>
          <span className="pill pill-amber">{question.formatLabelVi}</span>
        </div>

        <div style={{ fontSize: '0.88rem', fontWeight: 700, color: 'var(--ink-muted)', marginBottom: 6 }}>
          {question.topicTitleVi}
        </div>

        <p
          style={{
            fontSize: '1.14rem',
            fontWeight: 700,
            lineHeight: 1.48,
            margin: '0 0 16px 0',
          }}
        >
          {question.prompt}
        </p>

        {/* Dạng 1: Trắc nghiệm 4 lựa chọn */}
        {question.questionFormat === 'multiple_choice' &&
          (question.options || []).map((opt, idx) => {
            const active = selectedOption === idx;
            return (
              <button
                key={`${question.questionId}-opt-${idx}`}
                type="button"
                className={`option-btn ${active ? 'option-btn-selected' : ''}`}
                disabled={Boolean(completedInfo)}
                onClick={() => setSelectedOption(idx)}
              >
                <span
                  style={{
                    width: 34,
                    height: 34,
                    borderRadius: 10,
                    background: active ? 'var(--green-main)' : 'var(--bg-soft)',
                    color: active ? '#FFFFFF' : 'var(--ink-main)',
                    display: 'inline-flex',
                    alignItems: 'center',
                    justifyContent: 'center',
                    fontWeight: 800,
                    flexShrink: 0,
                  }}
                >
                  {OPTION_LETTERS[idx] || idx + 1}
                </span>
                <span>{opt}</span>
              </button>
            );
          })}

        {/* Dạng 2: Đúng / Sai 4 ý */}
        {question.questionFormat === 'true_false' &&
          (question.statements || []).map((st, idx) => (
            <div
              key={`${question.questionId}-tf-${st.key}`}
              style={{
                padding: 12,
                borderRadius: 14,
                border: '1.5px solid var(--border-warm)',
                marginBottom: 10,
                background: '#FFFFFF',
              }}
            >
              <div style={{ fontWeight: 600, lineHeight: 1.42, marginBottom: 10 }}>
                <strong>{st.key})</strong> {st.textVi}
              </div>
              <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 8 }}>
                <button
                  type="button"
                  className={`btn btn-compact ${
                    tfChoices[idx] === true ? 'btn-primary' : 'btn-secondary'
                  }`}
                  disabled={Boolean(completedInfo)}
                  onClick={() =>
                    setTfChoices((prev) => prev.map((v, i) => (i === idx ? true : v)))
                  }
                >
                  Đúng
                </button>
                <button
                  type="button"
                  className={`btn btn-compact ${
                    tfChoices[idx] === false ? 'btn-amber' : 'btn-secondary'
                  }`}
                  disabled={Boolean(completedInfo)}
                  onClick={() =>
                    setTfChoices((prev) => prev.map((v, i) => (i === idx ? false : v)))
                  }
                >
                  Sai
                </button>
              </div>
            </div>
          ))}

        {/* Dạng 3: Điền đáp số ngắn */}
        {question.questionFormat === 'short_answer' && (
          <div style={{ marginBottom: 12 }}>
            {question.unitHintVi && (
              <div style={{ fontSize: '0.88rem', color: 'var(--green-main)', fontWeight: 700, marginBottom: 6 }}>
                {question.unitHintVi}
              </div>
            )}
            <input
              className="input-field"
              style={{ fontSize: '1.3rem', fontWeight: 800, textAlign: 'center', minHeight: 58 }}
              inputMode="decimal"
              placeholder="Nhập đáp số (VD: 3 hoặc 8,2)"
              value={shortInput}
              disabled={Boolean(completedInfo)}
              onChange={(e) => setShortInput(e.target.value)}
            />
            <div style={{ display: 'flex', gap: 8, marginTop: 8 }}>
              <button
                type="button"
                className="btn btn-secondary btn-compact"
                disabled={Boolean(completedInfo)}
                onClick={() => setShortInput((s) => (s.startsWith('-') ? s.slice(1) : `-${s}`))}
              >
                Dấu trừ (-)
              </button>
              <button
                type="button"
                className="btn btn-secondary btn-compact"
                disabled={Boolean(completedInfo)}
                onClick={() => setShortInput((s) => (s.includes(',') ? s : `${s},`))}
              >
                Dấu phẩy (,)
              </button>
            </div>
          </div>
        )}

        {feedbackVi && !completedInfo && (
          <div className="notice-banner notice-error" style={{ marginTop: 8 }}>
            <span>{feedbackVi}</span>
          </div>
        )}

        {hintVi && !completedInfo && (
          <div className="notice-banner notice-warn" style={{ marginTop: 8 }}>
            <span>Gợi ý 1 bước: {hintVi}</span>
          </div>
        )}

        {completedInfo ? (
          <div
            style={{
              marginTop: 12,
              padding: 14,
              borderRadius: 14,
              background: 'var(--green-soft)',
              border: '1.5px solid var(--green-main)',
            }}
          >
            <div style={{ fontWeight: 800, color: 'var(--green-main)', fontSize: '1.05rem', marginBottom: 6 }}>
              Đã dậy &amp; hoàn thành!
            </div>
            <p style={{ margin: '0 0 8px 0', lineHeight: 1.45 }}>{completedInfo.messageVi}</p>
            {completedInfo.explanationVi && (
              <p style={{ margin: '0 0 12px 0', fontSize: '0.9rem', color: 'var(--ink-main)', lineHeight: 1.45 }}>
                <strong>Giải thích nhanh:</strong> {completedInfo.explanationVi}
              </p>
            )}
            <button
              type="button"
              className="btn btn-primary btn-full"
              onClick={onFinishedAndBack}
            >
              Về màn hình nhóm học
            </button>
          </div>
        ) : (
          <div style={{ marginTop: 14, display: 'grid', gap: 8 }}>
            <button
              type="button"
              className="btn btn-primary btn-full"
              style={{ minHeight: 56, fontSize: '1.06rem' }}
              disabled={!canSubmit}
              onClick={handleSubmitAnswer}
            >
              {submitting ? 'Đang kiểm tra...' : 'Chốt đáp án'}
            </button>
            <div style={{ display: 'flex', justifyContent: 'space-between', gap: 8 }}>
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
                  className="btn btn-ghost btn-compact"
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
