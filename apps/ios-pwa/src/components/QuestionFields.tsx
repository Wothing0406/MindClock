import React from 'react';
import { ChallengeQuestion, QuestionAnswerDraft } from '../types';
import { MathText } from './MathText';
import { QuestionDiagramCard } from './QuestionDiagramCard';

const OPTION_LETTERS = ['A', 'B', 'C', 'D'];

export function createEmptyAnswerDraft(question: ChallengeQuestion | null): QuestionAnswerDraft {
  return {
    chosenOptionIndex: null,
    trueFalseChoices: Array(question?.statements?.length || 4).fill(null),
    shortAnswerText: '',
  };
}

export function isAnswerDraftComplete(
  question: ChallengeQuestion | null,
  draft: QuestionAnswerDraft
): boolean {
  if (!question) return false;
  if (question.questionFormat === 'multiple_choice') {
    return draft.chosenOptionIndex !== null;
  }
  if (question.questionFormat === 'true_false') {
    return draft.trueFalseChoices.every((v) => v !== null);
  }
  return draft.shortAnswerText.trim().length > 0;
}

interface QuestionFieldsProps {
  question: ChallengeQuestion;
  draft: QuestionAnswerDraft;
  disabled?: boolean;
  onChange: (next: QuestionAnswerDraft) => void;
}

export const QuestionFields: React.FC<QuestionFieldsProps> = ({
  question,
  draft,
  disabled = false,
  onChange,
}) => {
  if (question.questionFormat === 'multiple_choice') {
    return (
      <>
        <QuestionDiagramCard question={question} />
        {(question.options || []).map((opt, idx) => {
          const active = draft.chosenOptionIndex === idx;
          return (
            <button
              key={`${question.questionId}-opt-${idx}`}
              type="button"
              className={`option-btn ${active ? 'option-btn-selected' : ''}`}
              disabled={disabled}
              onClick={() => onChange({ ...draft, chosenOptionIndex: idx })}
            >
              <span className="option-badge">{OPTION_LETTERS[idx] || idx + 1}</span>
              <MathText text={opt} />
            </button>
          );
        })}
      </>
    );
  }

  if (question.questionFormat === 'true_false') {
    return (
      <>
        <QuestionDiagramCard question={question} />
        {(question.statements || []).map((st, idx) => (
          <div key={`${question.questionId}-tf-${st.key}`} className="sub-box">
            <div style={{ fontWeight: 600, lineHeight: 1.42, marginBottom: 10 }}>
              <strong>{st.key})</strong> <MathText text={st.textVi} />
            </div>
            <div className="grid-2">
              <button
                type="button"
                className={`btn btn-compact ${
                  draft.trueFalseChoices[idx] === true ? 'btn-primary' : 'btn-secondary'
                }`}
                disabled={disabled}
                onClick={() =>
                  onChange({
                    ...draft,
                    trueFalseChoices: draft.trueFalseChoices.map((v, i) => (i === idx ? true : v)),
                  })
                }
              >
                Đúng
              </button>
              <button
                type="button"
                className={`btn btn-compact ${
                  draft.trueFalseChoices[idx] === false ? 'btn-amber' : 'btn-secondary'
                }`}
                disabled={disabled}
                onClick={() =>
                  onChange({
                    ...draft,
                    trueFalseChoices: draft.trueFalseChoices.map((v, i) => (i === idx ? false : v)),
                  })
                }
              >
                Sai
              </button>
            </div>
          </div>
        ))}
      </>
    );
  }

  return (
    <div style={{ marginBottom: 12 }}>
      <QuestionDiagramCard question={question} />
      <label htmlFor={`short-${question.questionId}`} className="field-label">
        <MathText text={question.unitHintVi || 'Điền kết quả ngắn gọn'} />
      </label>
      <input
        id={`short-${question.questionId}`}
        type="text"
        inputMode="decimal"
        className="input-field"
        style={{ fontSize: '1.25rem', fontWeight: 800, textAlign: 'center' }}
        placeholder="Nhập đáp số..."
        value={draft.shortAnswerText}
        disabled={disabled}
        onChange={(e) => onChange({ ...draft, shortAnswerText: e.target.value })}
      />
    </div>
  );
};
