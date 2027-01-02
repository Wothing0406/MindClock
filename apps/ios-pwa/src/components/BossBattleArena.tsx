import React, { useState } from 'react';
import { t223CafeApi } from '../lib/apiClient';
import { getSubjectLabelVi } from '../lib/catalog';
import {
  BossAnswerResponse,
  BossStartResponse,
} from '../types';
import { MathText } from './MathText';
import { QuestionDiagramCard } from './QuestionDiagramCard';

interface BossBattleArenaProps {
  grade: string;
  subjectCode: string;
  topicId: string;
  onBattleFinished?: () => void;
}

const PHASE_TONE: Record<string, string> = {
  PROBE: 'pill-green',
  PRESSURE: 'pill-amber',
  COUNTER_WEAKNESS: 'pill-amber',
  FINAL_OVERDRIVE: 'pill-danger',
  STAGGERED: 'pill-green',
  DEFEATED: 'pill-green',
};

export const BossBattleArena: React.FC<BossBattleArenaProps> = ({
  grade,
  subjectCode,
  topicId,
  onBattleFinished,
}) => {
  const [battle, setBattle] = useState<BossStartResponse | null>(null);
  const [loading, setLoading] = useState(false);
  const [busy, setBusy] = useState(false);
  const [errorVi, setErrorVi] = useState<string | null>(null);
  const [feedback, setFeedback] = useState<BossAnswerResponse | null>(null);
  const [itemNoticeVi, setItemNoticeVi] = useState<string | null>(null);
  const [tfChoices, setTfChoices] = useState<boolean[]>([true, true, true, true]);
  const [shortText, setShortText] = useState('');

  const subjLabel = getSubjectLabelVi(subjectCode);

  const handleStart = async () => {
    setLoading(true);
    setErrorVi(null);
    setFeedback(null);
    setItemNoticeVi(null);
    setShortText('');
    setTfChoices([true, true, true, true]);
    try {
      const started = await t223CafeApi.startCafeBossBattle({
        grade: grade.includes('10') ? 10 : grade.includes('11') ? 11 : 12,
        subjectCode,
        topicId: topicId || undefined,
      });
      setBattle(started);
    } catch {
      setErrorVi('Chưa mở được trận Boss lúc này. Bạn thử bấm lại nhé.');
    } finally {
      setLoading(false);
    }
  };

  const handleUseItem = async (itemId: string) => {
    if (!battle || busy) return;
    setBusy(true);
    try {
      const res = await t223CafeApi.useCafeBossItem(battle.battleId, itemId);
      setItemNoticeVi(res.messageVi);
      if (res.ok) {
        setBattle({ ...battle, boss: res.boss, player: res.player });
      }
    } catch {
      setItemNoticeVi('Chưa dùng được vật phẩm lúc này.');
    } finally {
      setBusy(false);
    }
  };

  const submitAnswer = async (payload: {
    chosenOptionIndex?: number;
    trueFalseChoices?: boolean[];
    shortAnswerText?: string;
  }) => {
    if (!battle || busy) return;
    setBusy(true);
    setErrorVi(null);
    setItemNoticeVi(null);
    try {
      const res = await t223CafeApi.answerCafeBoss(battle.battleId, {
        questionId: battle.question.questionId,
        ...payload,
      });
      setFeedback(res);
      setBattle((prev) =>
        prev
          ? {
              ...prev,
              boss: res.nextBoss,
              player: res.nextPlayer,
              question: res.nextQuestion || prev.question,
              turnIndex: prev.turnIndex + 1,
            }
          : prev
      );
      setShortText('');
      setTfChoices([true, true, true, true]);
      if (res.status !== 'active') {
        onBattleFinished?.();
      }
    } catch {
      setErrorVi('Chưa chấm được câu trả lời. Bạn thử lại nhé.');
    } finally {
      setBusy(false);
    }
  };

  if (!battle) {
    return (
      <section className="card mc-boss-entry mc-enter" aria-label="Đấu trường Săn Boss">
        <div className="mc-boss-crest" aria-hidden="true">BOSS</div>
        <h3 style={{ margin: '8px 0 4px' }}>Săn Boss · {subjLabel}</h3>
        <p style={{ margin: 0, fontSize: '0.9rem', color: 'var(--ink-muted)' }}>
          Boss thay đổi chiến thuật theo lượng máu: Thăm dò → Gây áp lực → Đánh điểm yếu → Cuồng nộ.
          Trả lời đúng 3 câu liên tiếp để làm Boss choáng và gây sát thương x1,5!
        </p>
        {errorVi && <div className="notice-banner notice-warn" style={{ marginTop: 10 }}>{errorVi}</div>}
        <button
          type="button"
          className="btn btn-primary"
          style={{ minHeight: 44, marginTop: 12 }}
          disabled={loading}
          onClick={() => void handleStart()}
        >
          {loading ? 'Đang gọi Boss...' : 'Vào trận Boss'}
        </button>
      </section>
    );
  }

  const bossPct = Math.max(0, Math.min(100, Math.round((battle.boss.hp / Math.max(1, battle.boss.maxHp)) * 100)));
  const playerPct = Math.max(0, Math.min(100, Math.round((battle.player.hp / Math.max(1, battle.player.maxHp)) * 100)));
  const isFinished = feedback && feedback.status !== 'active';

  return (
    <section className="card mc-boss-arena mc-enter" aria-label="Trận đấu Boss">
      {/* Thanh trạng thái Boss & Học sinh */}
      <div className="mc-boss-hud">
        <div className="mc-boss-panel">
          <div className="row-between" style={{ gap: 6, flexWrap: 'wrap' }}>
            <strong style={{ fontSize: '0.96rem' }}>{battle.boss.nameVi}</strong>
            <span className={`pill ${PHASE_TONE[battle.boss.phase] || 'pill-amber'}`}>
              {battle.boss.phaseLabelVi}
            </span>
          </div>
          <div className="mc-hp-bar" aria-label="Máu Boss">
            <div className="mc-hp-fill mc-hp-boss" style={{ width: `${bossPct}%` }} />
          </div>
          <div style={{ fontSize: '0.78rem', color: 'var(--ink-muted)', fontWeight: 700 }}>
            HP Boss: {battle.boss.hp}/{battle.boss.maxHp}
          </div>
        </div>

        <div className="mc-boss-panel">
          <div className="row-between" style={{ gap: 6, flexWrap: 'wrap' }}>
            <strong style={{ fontSize: '0.92rem' }}>Năng lượng của bạn</strong>
            <span className="pill pill-green">
              Chuỗi {battle.player.combo}
              {battle.player.shieldActive ? ' · Khiên' : ''}
              {battle.player.boostActive ? ' · x1,5' : ''}
            </span>
          </div>
          <div className="mc-hp-bar" aria-label="Năng lượng học sinh">
            <div className="mc-hp-fill mc-hp-player" style={{ width: `${playerPct}%` }} />
          </div>
          <div style={{ fontSize: '0.78rem', color: 'var(--ink-muted)', fontWeight: 700 }}>
            HP bạn: {battle.player.hp}/{battle.player.maxHp}
          </div>
        </div>
      </div>

      {/* Hộp báo trước ý đồ chiến thuật của Boss */}
      <div className="mc-boss-intent" role="status">
        <strong>Đòn kế tiếp:</strong> {battle.boss.intentVi}
      </div>

      {/* 4 vật phẩm Cafe */}
      <div className="mc-boss-items" aria-label="Vật phẩm hỗ trợ">
        {battle.player.items.map((it) => (
          <button
            key={it.itemId}
            type="button"
            className="btn btn-secondary btn-compact"
            style={{ minHeight: 44, whiteSpace: 'nowrap' }}
            disabled={busy || Boolean(isFinished) || it.count <= 0}
            title={it.effectVi}
            onClick={() => void handleUseItem(it.itemId)}
          >
            {it.nameVi.split(' ').slice(0, 2).join(' ')} ({it.count})
          </button>
        ))}
      </div>

      {itemNoticeVi && (
        <div className="notice-banner notice-info">{itemNoticeVi}</div>
      )}

      {feedback && (
        <div
          className={`notice-banner ${feedback.isCorrect ? 'notice-info' : 'notice-warn'}`}
          role="status"
        >
          <div style={{ display: 'grid', gap: 4 }}>
            <strong>
              {feedback.isCorrect
                ? `Chính xác! Gây -${feedback.damageToBoss} HP lên Boss.`
                : `Chưa đúng! Boss phản đòn -${feedback.damageToPlayer} HP.`}
            </strong>
            <span style={{ fontSize: '0.86rem' }}>{feedback.explanationVi}</span>
          </div>
        </div>
      )}

      {isFinished ? (
        <div className="mc-boss-result">
          <h3 style={{ margin: '0 0 6px' }}>
            {feedback.status === 'victory' ? 'Chiến thắng Boss!' : 'Hết năng lượng rồi!'}
          </h3>
          {feedback.rewardSummary && (
            <p style={{ margin: '0 0 10px', fontWeight: 700, color: 'var(--green-main)' }}>
              Nhận +{feedback.rewardSummary.coins} Xu · +{feedback.rewardSummary.xp} điểm học
              {feedback.rewardSummary.unlockedTitleVi
                ? ` · Mở danh hiệu "${feedback.rewardSummary.unlockedTitleVi}"!`
                : ''}
            </p>
          )}
          <button
            type="button"
            className="btn btn-primary"
            style={{ minHeight: 44 }}
            onClick={() => void handleStart()}
          >
            Đánh trận mới
          </button>
        </div>
      ) : (
        <div className="mc-boss-question">
          <div className="row-between" style={{ gap: 6, flexWrap: 'wrap', marginBottom: 6 }}>
            <span className="pill pill-green">{battle.question.topicTitleVi}</span>
            <span className="pill pill-amber">{battle.question.difficultyLabelVi}</span>
          </div>

          <div style={{ fontSize: '0.96rem', lineHeight: 1.55, marginBottom: 10 }}>
            <MathText text={battle.question.stem} />
          </div>

          {battle.question.diagramSpec && (
            <QuestionDiagramCard
              question={{
                questionId: battle.question.questionId,
                subjectCode,
                subjectLabelVi: subjLabel,
                gradeBand: grade,
                topicTitleVi: battle.question.topicTitleVi,
                questionFormat:
                  battle.question.questionFormat === 'true_false'
                    ? 'true_false'
                    : battle.question.questionFormat === 'short_answer'
                    ? 'short_answer'
                    : 'multiple_choice',
                formatLabelVi:
                  battle.question.questionFormat === 'true_false'
                    ? 'Đúng / Sai'
                    : battle.question.questionFormat === 'short_answer'
                    ? 'Trả lời ngắn'
                    : 'Trắc nghiệm',
                prompt: battle.question.stem,
                options: battle.question.options || [],
                diagramSpec: battle.question.diagramSpec,
              }}
              diagramSpec={battle.question.diagramSpec}
            />
          )}

          {battle.question.questionFormat === 'multiple_choice' && (
            <div className="mc-boss-options">
              {(battle.question.options || []).map((opt, idx) => (
                <button
                  key={`${battle.question.questionId}-${idx}`}
                  type="button"
                  className="btn btn-secondary mc-boss-opt-btn"
                  style={{ minHeight: 48, justifyContent: 'flex-start', textAlign: 'left' }}
                  disabled={busy}
                  onClick={() => void submitAnswer({ chosenOptionIndex: idx })}
                >
                  <MathText text={opt} />
                </button>
              ))}
            </div>
          )}

          {battle.question.questionFormat === 'true_false' && (
            <div style={{ display: 'grid', gap: 8 }}>
              {(battle.question.statements || []).map((st, idx) => (
                <div key={st.key} className="mc-tf-row">
                  <div style={{ fontSize: '0.9rem', flex: 1 }}>
                    <strong>{st.key}) </strong>
                    <MathText text={st.textVi} />
                  </div>
                  <div style={{ display: 'flex', gap: 6 }}>
                    <button
                      type="button"
                      className={`btn btn-compact ${tfChoices[idx] ? 'btn-primary' : 'btn-secondary'}`}
                      style={{ minHeight: 44, minWidth: 56 }}
                      onClick={() => {
                        const next = [...tfChoices];
                        next[idx] = true;
                        setTfChoices(next);
                      }}
                    >
                      Đúng
                    </button>
                    <button
                      type="button"
                      className={`btn btn-compact ${!tfChoices[idx] ? 'btn-amber' : 'btn-secondary'}`}
                      style={{ minHeight: 44, minWidth: 56 }}
                      onClick={() => {
                        const next = [...tfChoices];
                        next[idx] = false;
                        setTfChoices(next);
                      }}
                    >
                      Sai
                    </button>
                  </div>
                </div>
              ))}
              <button
                type="button"
                className="btn btn-primary"
                style={{ minHeight: 44 }}
                disabled={busy}
                onClick={() => void submitAnswer({ trueFalseChoices: tfChoices })}
              >
                Gửi đáp án
              </button>
            </div>
          )}

          {battle.question.questionFormat === 'short_answer' && (
            <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
              <input
                type="text"
                className="input"
                maxLength={8}
                placeholder={battle.question.shortAnswerHint || 'Nhập đáp số'}
                value={shortText}
                onChange={(e) => setShortText(e.target.value)}
                style={{ flex: '1 1 160px', minHeight: 44 }}
              />
              <button
                type="button"
                className="btn btn-primary"
                style={{ minHeight: 44 }}
                disabled={busy || !shortText.trim()}
                onClick={() => void submitAnswer({ shortAnswerText: shortText.trim() })}
              >
                Gửi đáp án
              </button>
            </div>
          )}

          {errorVi && <div className="notice-banner notice-warn" style={{ marginTop: 8 }}>{errorVi}</div>}
        </div>
      )}
    </section>
  );
};
