import React, { useEffect, useState } from 'react';
import { iosApi } from '../lib/apiClient';
import { ALL_THPT_SUBJECTS } from '../lib/catalog';
import { loadOfflineDeck } from '../lib/offlineStore';
import { AmbientPresetId, soundEngine } from '../lib/soundEngine';
import {
  ActiveFocusShift,
  ChallengeQuestion,
  GroupItem,
  QuestionAnswerDraft,
  TopicOption,
} from '../types';
import {
  QuestionFields,
  createEmptyAnswerDraft,
  isAnswerDraftComplete,
} from './QuestionFields';
import { MathText } from './MathText';
import { PixelStudyReceiptCard } from './PixelStudyReceiptCard';

const SUBJECTS: Array<{ code: string; name: string }> = ALL_THPT_SUBJECTS.map((s) => ({
  code: s.code,
  name: s.labelVi,
}));

const DEFAULT_TOPICS: Record<string, TopicOption[]> = Object.fromEntries(
  ALL_THPT_SUBJECTS.map((s) => [s.code, s.defaultTopics])
);

interface FocusShiftScreenProps {
  topicCatalog?: Record<string, TopicOption[]>;
  initialShift?: ActiveFocusShift | null;
  todayFocusMinutes?: number;
  groups?: GroupItem[];
  onRefreshHub: () => Promise<void>;
}

function formatMmSs(totalSec: number): string {
  const safe = Math.max(0, totalSec);
  const mm = String(Math.floor(safe / 60)).padStart(2, '0');
  const ss = String(safe % 60).padStart(2, '0');
  return `${mm}:${ss}`;
}

export const FocusShiftScreen: React.FC<FocusShiftScreenProps> = ({
  topicCatalog,
  initialShift,
  todayFocusMinutes = 0,
  groups = [],
  onRefreshHub,
}) => {
  const [remoteTopicsByGrade, setRemoteTopicsByGrade] = useState<Record<string, Record<string, TopicOption[]>>>({});
  const [selectedGrade, setSelectedGrade] = useState<'10' | '11' | '12' | 'review_10_11'>('12');
  const remoteTopics: Record<string, TopicOption[]> = (() => {
    if (selectedGrade === 'review_10_11') {
      const merged: Record<string, TopicOption[]> = {};
      for (const g of ['10', '11']) {
        const gm = remoteTopicsByGrade[g] || {};
        for (const [subj, list] of Object.entries(gm)) {
          merged[subj] = [...(merged[subj] || []), ...list];
        }
      }
      return merged;
    }
    return remoteTopicsByGrade[selectedGrade] || remoteTopicsByGrade['12'] || {};
  })();
  const catalog =
    Object.keys(remoteTopics).length > 0
      ? remoteTopics
      : topicCatalog && Object.keys(topicCatalog).length > 0
        ? topicCatalog
        : DEFAULT_TOPICS;

  const [subjectCode, setSubjectCode] = useState(initialShift?.subjectCode || 'TOAN');
  const topicsForSubj = catalog[subjectCode] || DEFAULT_TOPICS.TOAN;
  const [topicId, setTopicId] = useState(
    initialShift?.topicId || topicsForSubj[0]?.topicId || ''
  );
  const [plannedMinutes, setPlannedMinutes] = useState<number>(initialShift?.plannedMinutes || 25);

  const [activeShift, setActiveShift] = useState<ActiveFocusShift | null>(initialShift || null);
  const [focusRemainingSec, setFocusRemainingSec] = useState<number>(() =>
    initialShift ? initialShift.plannedMinutes * 60 : 25 * 60
  );
  const [pausedForBreak, setPausedForBreak] = useState(false);
  const [midCheckDoneForShift, setMidCheckDoneForShift] = useState<string | null>(null);
  const [midCheckOpen, setMidCheckOpen] = useState(false);
  const [midCheckPaperNotice, setMidCheckPaperNotice] = useState<string | null>(null);

  const [checkoutQuestions, setCheckoutQuestions] = useState<ChallengeQuestion[]>([]);
  const [checkoutDrafts, setCheckoutDrafts] = useState<QuestionAnswerDraft[]>([]);
  const [checkoutSecLeft, setCheckoutSecLeft] = useState<number>(90);
  const [checkoutElapsedSec, setCheckoutElapsedSec] = useState<number>(0);

  const [busy, setBusy] = useState(false);
  const [ambientPreset, setAmbientPreset] = useState<AmbientPresetId>(
    () => soundEngine.getSettings().ambientPreset
  );
  const [ambienceVol, setAmbienceVol] = useState<number>(
    () => soundEngine.getSettings().ambienceSlider
  );
  const [errorVi, setErrorVi] = useState<string | null>(null);
  const [summaryResult, setSummaryResult] = useState<{
    messageVi: string;
    awardedMinutes: number;
    awardedCoins: number;
    correctCount: number;
    wrongQuestionIds: string[];
  } | null>(null);
  const [bountyNoticeVi, setBountyNoticeVi] = useState<string | null>(null);
  const [dailyPick, setDailyPick] = useState<{
    recommended: { subjectCode: string; subjectLabelVi: string; reasonVi: string };
    alternatives: Array<{ subjectCode: string; subjectLabelVi: string; reasonVi: string }>;
  } | null>(null);

  useEffect(() => {
    let mounted = true;
    iosApi
      .fetchCurriculumCatalog()
      .then((grades) => {
        if (!mounted || !grades) return;
        const parsedAll: Record<string, Record<string, TopicOption[]>> = {};
        for (const [gKey, subjMap] of Object.entries(grades)) {
          const gm: Record<string, TopicOption[]> = {};
          for (const [subj, list] of Object.entries(subjMap || {})) {
            if (Array.isArray(list) && list.length > 0) {
              gm[subj] = list.map((ch) => ({
                topicId: ch.topicId,
                titleVi: gKey !== '12' ? `[Lớp ${gKey}] ${ch.titleVi}` : ch.titleVi,
              }));
            }
          }
          parsedAll[gKey] = gm;
        }
        if (Object.keys(parsedAll).length > 0) {
          setRemoteTopicsByGrade(parsedAll);
        }
      })
      .catch(() => undefined);
    return () => {
      mounted = false;
    };
  }, []);

  useEffect(() => {
    if (activeShift) return;
    let mounted = true;
    iosApi
      .fetchDailySubjectPick()
      .then((res) => {
        if (!mounted) return;
        const rawRes = res as unknown as {
          hasSchedule?: boolean;
          reasonVi?: string;
          recommended?: { subjectCode: string; subjectLabelVi: string; reasonVi: string } | null;
          alternatives?: Array<{ subjectCode: string; subjectLabelVi: string; reasonVi: string }>;
        };
        if (rawRes?.hasSchedule === false || !rawRes?.recommended?.subjectCode) {
          setDailyPick(null);
          return;
        }
        setDailyPick({ recommended: rawRes.recommended, alternatives: rawRes.alternatives || [] });
      })
      .catch(() => undefined);
    return () => {
      mounted = false;
    };
  }, [activeShift]);

  useEffect(() => {
    const list = catalog[subjectCode] || DEFAULT_TOPICS.TOAN;
    if (!list.some((t) => t.topicId === topicId)) {
      setTopicId(list[0]?.topicId || '');
    }
  }, [subjectCode, catalog, topicId]);

  useEffect(() => {
    if (!activeShift || activeShift.state !== 'running' || pausedForBreak) return;
    const id = window.setInterval(() => {
      setFocusRemainingSec((prev) => (prev <= 1 ? 0 : prev - 1));
    }, 1000);
    return () => window.clearInterval(id);
  }, [activeShift, pausedForBreak]);

  useEffect(() => {
    if (!activeShift || activeShift.state !== 'checkout_pending') return;
    const id = window.setInterval(() => {
      setCheckoutSecLeft((prev) => (prev <= 1 ? 0 : prev - 1));
      setCheckoutElapsedSec((prev) => prev + 1);
    }, 1000);
    return () => window.clearInterval(id);
  }, [activeShift]);

  useEffect(() => {
    if (activeShift?.state === 'running' && focusRemainingSec === 0 && !busy) {
      void handleOpenCheckout();
    }
  }, [activeShift?.state, focusRemainingSec, busy]);

  useEffect(() => {
    if (
      activeShift?.state === 'checkout_pending' &&
      checkoutSecLeft === 0 &&
      checkoutQuestions.length > 0 &&
      !busy &&
      !summaryResult
    ) {
      void handleSubmitCheckout();
    }
  }, [activeShift?.state, checkoutSecLeft, checkoutQuestions.length, busy, summaryResult]);

  const handleStartShift = async () => {
    if (!topicId) {
      setErrorVi('Bạn hãy chọn 1 chuyên đề cụ thể trước khi bấm vào ca học.');
      return;
    }
    setBusy(true);
    setErrorVi(null);
    setSummaryResult(null);
    setBountyNoticeVi(null);
    const chosenTopic = topicsForSubj.find((t) => t.topicId === topicId);
    try {
      const created = await iosApi.startFocusShift({
        subjectCode,
        topicId,
        topicLabelVi: chosenTopic?.titleVi || '',
        plannedMinutes,
      });
      setActiveShift(created);
      setFocusRemainingSec(plannedMinutes * 60);
      setPausedForBreak(false);
    } catch (err) {
      setErrorVi(err instanceof Error ? err.message : 'Chưa mở được ca học.');
    } finally {
      setBusy(false);
    }
  };

  const handleOpenCheckout = async () => {
    if (!activeShift || busy) return;
    setBusy(true);
    setErrorVi(null);
    try {
      const opened = await iosApi.openFocusShiftCheckout(activeShift.shiftId);
      setActiveShift(opened.shift);
      setCheckoutQuestions(opened.questions);
      setCheckoutDrafts(opened.questions.map((q) => createEmptyAnswerDraft(q)));
      setCheckoutSecLeft(opened.remainingSeconds || 90);
      setCheckoutElapsedSec(0);
    } catch {
      const localThree = loadOfflineDeck().slice(0, 3);
      if (localThree.length > 0) {
        setActiveShift({ ...activeShift, state: 'checkout_pending', chatLocked: false });
        setCheckoutQuestions(localThree);
        setCheckoutDrafts(localThree.map((q) => createEmptyAnswerDraft(q)));
        setCheckoutSecLeft(90);
        setCheckoutElapsedSec(0);
      } else {
        setErrorVi('Chưa tải được 3 câu chốt ca. Bạn kiểm tra kết nối rồi bấm thử lại nhé.');
      }
    } finally {
      setBusy(false);
    }
  };

  const handleSubmitCheckout = async () => {
    if (!activeShift || busy) return;
    setBusy(true);
    setErrorVi(null);
    const idemp = `shift_sub_${activeShift.shiftId}`;
    try {
      const res = await iosApi.submitFocusShiftCheckout(
        activeShift.shiftId,
        {
          elapsedSeconds: Math.min(90, Math.max(1, checkoutElapsedSec)),
          answers: checkoutQuestions.map((q, idx) => {
            const d = checkoutDrafts[idx] || createEmptyAnswerDraft(q);
            return {
              questionId: q.questionId,
              chosenOptionIndex:
                q.questionFormat === 'multiple_choice'
                  ? (d.chosenOptionIndex ?? undefined)
                  : undefined,
              trueFalseChoices:
                q.questionFormat === 'true_false'
                  ? d.trueFalseChoices.map((v) => Boolean(v))
                  : undefined,
              shortAnswerText:
                q.questionFormat === 'short_answer' ? d.shortAnswerText.trim() : undefined,
            };
          }),
        },
        idemp
      );
      setSummaryResult({
        messageVi: res.messageVi,
        awardedMinutes: res.awardedMinutes,
        awardedCoins: res.awardedCoins,
        correctCount: res.correctCount,
        wrongQuestionIds: res.wrongQuestionIds,
      });
      setActiveShift(null);
      await onRefreshHub();
    } catch (err) {
      setErrorVi(err instanceof Error ? err.message : 'Chưa nộp được bài chốt ca.');
    } finally {
      setBusy(false);
    }
  };

  const handlePostWrongToGroup = async (qid: string) => {
    if (groups.length === 0) return;
    try {
      await iosApi.createGroupBounty(groups[0].groupId, { questionId: qid });
      setBountyNoticeVi(
        `Đã đăng câu sai lên Bảng Cứu Bồ nhóm "${groups[0].name}" (+15 Xu cho bạn giải đúng)!`
      );
      await onRefreshHub();
    } catch (err) {
      setBountyNoticeVi(err instanceof Error ? err.message : 'Chưa gửi được câu lên nhóm.');
    }
  };

  const allCheckoutAnswered =
    checkoutQuestions.length > 0 &&
    checkoutQuestions.every((q, idx) =>
      isAnswerDraftComplete(q, checkoutDrafts[idx] || createEmptyAnswerDraft(q))
    );

  const elapsedMin = activeShift
    ? Math.max(0, Math.floor((activeShift.plannedMinutes * 60 - focusRemainingSec) / 60))
    : 0;
  const midCheckEligible = Boolean(
    activeShift &&
      activeShift.state === 'running' &&
      activeShift.plannedMinutes >= 40 &&
      elapsedMin >= 18 &&
      elapsedMin <= 32 &&
      midCheckDoneForShift !== activeShift.shiftId
  );

  useEffect(() => {
    if (midCheckEligible && !pausedForBreak) {
      setMidCheckOpen(true);
    }
  }, [midCheckEligible, pausedForBreak]);

  const handleDeferMidCheckPaper = () => {
    if (!activeShift) return;
    setMidCheckDoneForShift(activeShift.shiftId);
    setMidCheckOpen(false);
    setPausedForBreak(true);
    setMidCheckPaperNotice(
      'Đã tạm dừng để bạn làm giấy. Khi rảnh quay lại nhé, không mất điểm hay chuỗi đâu.'
    );
  };

  return (
    <div style={{ paddingBottom: 24 }}>
      <section className="card card-green mc-enter" aria-label="Ca học tập trung chống giờ ảo">
        <div className="section-heading">
          <span>Ca học tập trung</span>
          <span className="pill pill-green">Hôm nay: {todayFocusMinutes} phút thật</span>
        </div>

        <div className="sub-box-soft" style={{ marginBottom: 14 }}>
          <div className="row-between" style={{ flexWrap: 'wrap', marginBottom: 8 }}>
            <strong style={{ fontSize: '0.88rem' }}>Âm nền góc học tập</strong>
            <span style={{ fontSize: '0.8rem', color: 'var(--ink-muted)' }}>
              Âm lượng {Math.round(ambienceVol * 100)}%
            </span>
          </div>
          <div className="weekday-row" style={{ marginBottom: 8 }}>
            {(
              [
                { id: 'off', label: 'Tắt âm nền' },
                { id: 'rain_porch', label: 'Mưa hiên quán' },
                { id: 'warm_cafe', label: 'Quán cafe ấm' },
                { id: 'deep_wave', label: 'Sóng tập trung' },
              ] as Array<{ id: AmbientPresetId; label: string }>
            ).map((p) => (
              <button
                key={p.id}
                type="button"
                className={`day-chip ${ambientPreset === p.id ? 'day-chip-active' : ''}`}
                onClick={() => {
                  soundEngine.playUiTap();
                  setAmbientPreset(p.id);
                  soundEngine.setAmbientPreset(p.id);
                }}
              >
                {p.label}
              </button>
            ))}
          </div>
          <input
            type="range"
            min={0}
            max={1}
            step={0.02}
            value={ambienceVol}
            aria-label="Âm lượng âm nền tập trung"
            className="audio-slider"
            onChange={(e) => {
              const v = Number(e.target.value);
              setAmbienceVol(v);
              soundEngine.updateSliders({ ambienceSlider: v });
            }}
          />
        </div>

        {errorVi && (
          <div className="notice-banner notice-warn">
            <span>{errorVi}</span>
          </div>
        )}

        {summaryResult && (
          <div style={{ display: 'grid', gap: 10, marginBottom: 12 }}>
            <PixelStudyReceiptCard
              receipt={{
                shiftId: `shift_${Date.now()}`,
                endedLocalTimeVi: new Date().toLocaleTimeString('vi-VN', {
                  hour: '2-digit',
                  minute: '2-digit',
                  hour12: false,
                }),
                subjectLabelVi:
                  SUBJECTS.find((s) => s.code === subjectCode)?.name || subjectCode,
                matrixTitleVi:
                  (catalog[subjectCode] || DEFAULT_TOPICS.TOAN).find((t) => t.topicId === topicId)
                    ?.titleVi || 'Ca học tập trung',
                burnedMinutes: summaryResult.awardedMinutes,
                correctCount: summaryResult.correctCount,
                totalCount: 3,
                brokenArmorCells: [],
                companions: groups.length > 0 ? [groups[0].name] : [],
                streakBonusAwarded:
                  summaryResult.awardedMinutes >= 15 &&
                  new Date().getHours() * 60 + new Date().getMinutes() <= 23 * 60 + 30,
                noteVi: summaryResult.messageVi,
              }}
              onSendSignal={
                groups.length > 0
                  ? (signalKey) => {
                      void iosApi
                        .sendGroupPixelChat(groups[0].groupId, {
                          phase: 'tea_break',
                          signalKey,
                        })
                        .then(() =>
                          setBountyNoticeVi('Đã gửi tín hiệu nhanh vào nhóm học chung!')
                        )
                        .catch(() =>
                          setBountyNoticeVi('Chưa gửi được tín hiệu lúc này.')
                        );
                    }
                  : undefined
              }
            />
            {summaryResult.wrongQuestionIds.length > 0 && groups.length > 0 && (
              <button
                type="button"
                className="btn btn-amber btn-compact btn-full"
                onClick={() => handlePostWrongToGroup(summaryResult.wrongQuestionIds[0])}
              >
                Nhờ nhóm cứu bồ
              </button>
            )}
            {bountyNoticeVi && (
              <div style={{ fontSize: '0.86rem', color: 'var(--green-main)', fontWeight: 700 }}>
                {bountyNoticeVi}
              </div>
            )}
          </div>
        )}

        {!activeShift && (
          <div>
            {dailyPick && (
              <div className="sub-box-soft" data-testid="daily-subject-pick" style={{ marginBottom: 10 }}>
                <div className="row-between" style={{ gap: 8, flexWrap: 'wrap' }}>
                  <div style={{ fontSize: '0.86rem' }}>
                    <strong>Gợi ý hôm nay:</strong> {dailyPick.recommended.subjectLabelVi}
                    <div style={{ fontSize: '0.78rem', color: 'var(--ink-muted)' }}>
                      {dailyPick.recommended.reasonVi}
                    </div>
                  </div>
                  <div style={{ display: 'flex', gap: 6 }}>
                    <button
                      type="button"
                      className="btn btn-primary btn-compact"
                      onClick={() => setSubjectCode(dailyPick.recommended.subjectCode)}
                    >
                      Chọn môn này
                    </button>
                    {dailyPick.alternatives[0] && (
                      <button
                        type="button"
                        className="btn btn-secondary btn-compact"
                        onClick={() => setSubjectCode(dailyPick.alternatives[0].subjectCode)}
                      >
                        Đổi môn
                      </button>
                    )}
                  </div>
                </div>
              </div>
            )}
            <div style={{ marginBottom: 10 }}>
              <span className="field-label">1. Chọn môn học đầu ca</span>
              <div className="weekday-row">
                {SUBJECTS.map((s) => (
                  <button
                    key={s.code}
                    type="button"
                    className={`day-chip ${subjectCode === s.code ? 'day-chip-active' : ''}`}
                    style={{ padding: '0 12px' }}
                    onClick={() => setSubjectCode(s.code)}
                  >
                    {s.name}
                  </button>
                ))}
              </div>
            </div>

            <div style={{ marginBottom: 10 }}>
              <div style={{ display: 'flex', flexWrap: 'wrap', gap: 6, marginBottom: 8 }}>
                {(
                  [
                    ['10', 'Lớp 10'],
                    ['11', 'Lớp 11'],
                    ['12', 'Lớp 12'],
                    ['review_10_11', 'Ôn nền 10–11'],
                  ] as const
                ).map(([gId, gLbl]) => (
                  <button
                    key={gId}
                    type="button"
                    className={`day-chip ${selectedGrade === gId ? 'day-chip-active' : ''}`}
                    style={{ padding: '0 10px' }}
                    onClick={() => setSelectedGrade(gId)}
                  >
                    {gLbl}
                  </button>
                ))}
              </div>
              <label className="field-label" htmlFor="focus-topic-select">
                2. Chọn chuyên đề trọng tâm ({topicsForSubj.length} chương)
              </label>
              <select
                id="focus-topic-select"
                className="input-field"
                value={topicId}
                onChange={(e) => setTopicId(e.target.value)}
              >
                {topicsForSubj.map((t) => (
                  <option key={t.topicId} value={t.topicId}>
                    {t.titleVi}
                  </option>
                ))}
              </select>
            </div>

            <div style={{ marginBottom: 14 }}>
              <span className="field-label">3. Thời lượng ca</span>
              <div className="weekday-row" style={{ flexWrap: 'wrap' }}>
                {[15, 25, 30, 45, 60, 90, 120].map((mins) => (
                  <button
                    key={mins}
                    type="button"
                    className={`day-chip ${plannedMinutes === mins ? 'day-chip-active' : ''}`}
                    style={{ padding: '0 14px' }}
                    onClick={() => setPlannedMinutes(mins)}
                  >
                    {mins} phút
                  </button>
                ))}
              </div>
            </div>

            <button
              type="button"
              className="btn btn-primary btn-full"
              disabled={busy}
              onClick={handleStartShift}
            >
              {busy ? 'Đang mở ca...' : 'Vào ca học'}
            </button>
          </div>
        )}

        {activeShift && activeShift.state === 'running' && (
          <div>
            <div className="sub-box-soft">
              <div style={{ fontSize: '0.86rem', color: 'var(--ink-muted)', fontWeight: 700 }}>
                {activeShift.subjectLabelVi} · {activeShift.topicLabelVi}
              </div>
              <div className="alarm-time-large" style={{ marginTop: 6 }}>
                {formatMmSs(focusRemainingSec)}
              </div>
              <div style={{ fontSize: '0.85rem', marginTop: 6 }}>
                Hết giờ bạn làm nhanh <strong>3 câu chốt ca trong 90 giây</strong> để nhận đủ {activeShift.plannedMinutes} phút học thật &amp; Xu.
              </div>
            </div>

            {midCheckPaperNotice && (
              <div className="notice-banner notice-info" style={{ marginBottom: 10 }}>
                <span>{midCheckPaperNotice}</span>
              </div>
            )}

            {midCheckOpen && (
              <div className="sub-box" data-testid="mid-check-prompt" style={{ marginBottom: 10 }}>
                <div style={{ fontWeight: 700, marginBottom: 4 }}>
                  Kiểm tra nhanh giữa giờ (phút 18–32)
                </div>
                <div style={{ fontSize: '0.84rem', marginBottom: 8 }}>
                  Bạn đang giải nháp trên giấy hay cần trả lời ngay? Chọn thoải mái, không trừ điểm.
                </div>
                <div className="grid-2">
                  <button
                    type="button"
                    className="btn btn-secondary btn-compact"
                    onClick={handleDeferMidCheckPaper}
                  >
                    Đang làm giấy, trả lời sau
                  </button>
                  <button
                    type="button"
                    className="btn btn-primary btn-compact"
                    onClick={() => {
                      if (activeShift) setMidCheckDoneForShift(activeShift.shiftId);
                      setMidCheckOpen(false);
                      setMidCheckPaperNotice('Tiếp tục tập trung tốt nhé!');
                    }}
                  >
                    Vẫn đang học
                  </button>
                </div>
              </div>
            )}

            <div className="grid-2" style={{ marginBottom: 10 }}>
              <button
                type="button"
                className="btn btn-secondary btn-compact"
                onClick={() => setPausedForBreak((v) => !v)}
              >
                {pausedForBreak ? 'Chạy tiếp' : 'Nghỉ giải lao'}
              </button>
              <button
                type="button"
                className="btn btn-amber btn-compact"
                disabled={busy}
                onClick={handleOpenCheckout}
              >
                {busy ? 'Đang mở đề...' : 'Chốt ca 3 câu'}
              </button>
            </div>
          </div>
        )}

        {activeShift && activeShift.state === 'checkout_pending' && (
          <div>
            <div className="notice-banner notice-warn">
              <span>Chốt ca 3 câu · Còn {checkoutSecLeft} giây</span>
              <span className="pill pill-amber">Đúng 2/3 nhận 100%</span>
            </div>

            {checkoutQuestions.map((q, idx) => (
              <div key={q.questionId} className="sub-box mc-question-calm-card">
                <div style={{ fontWeight: 800, marginBottom: 6 }}>
                  Câu {idx + 1}/3 · {q.formatLabelVi}
                </div>
                <MathText
                  as="p"
                  text={q.prompt}
                  style={{ marginTop: 0, fontWeight: 600, lineHeight: 1.5 }}
                />
                <QuestionFields
                  question={q}
                  draft={checkoutDrafts[idx] || createEmptyAnswerDraft(q)}
                  disabled={busy || checkoutSecLeft === 0}
                  onChange={(next) =>
                    setCheckoutDrafts((prev) => prev.map((item, i) => (i === idx ? next : item)))
                  }
                />
              </div>
            ))}

            <button
              type="button"
              className="btn btn-primary btn-full"
              disabled={busy || (!allCheckoutAnswered && checkoutSecLeft > 0)}
              onClick={handleSubmitCheckout}
            >
              {busy ? 'Đang chấm bài' : 'Nộp bài chốt ca'}
            </button>
          </div>
        )}
      </section>
    </div>
  );
};
