import React, { useEffect, useState } from 'react';
import { iosApi } from '../lib/apiClient';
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

const SUBJECTS: Array<{ code: string; name: string }> = [
  { code: 'TOAN', name: 'Toán' },
  { code: 'VAT_LY', name: 'Vật lí' },
  { code: 'HOA_HOC', name: 'Hóa học' },
  { code: 'TIENG_ANH', name: 'Tiếng Anh' },
  { code: 'NGU_VAN', name: 'Ngữ văn' },
];

const DEFAULT_TOPICS: Record<string, TopicOption[]> = {
  TOAN: [
    { topicId: 'khao_sat_ham_so', titleVi: 'Đạo hàm & Khảo sát hàm số' },
    { topicId: 'nguyen_ham_tich_phan', titleVi: 'Nguyên hàm & Tích phân ứng dụng' },
    { topicId: 'vecto_khong_gian_oxyz', titleVi: 'Vectơ & Tọa độ không gian Oxyz' },
  ],
  VAT_LY: [
    { topicId: 'vat_ly_nhiet', titleVi: 'Vật lí nhiệt & Khí lí tưởng' },
    { topicId: 'tu_truong', titleVi: 'Từ trường & Cảm ứng điện từ' },
  ],
  HOA_HOC: [
    { topicId: 'este_lipid', titleVi: 'Este - Lipit & Xà phòng hóa' },
    { topicId: 'carbohydrate_amine', titleVi: 'Carbohydrate, Amine & Protein' },
  ],
  TIENG_ANH: [
    { topicId: 'grammar_habit_focus', titleVi: 'Cấu trúc câu & Từ vựng học thuật' },
    { topicId: 'reading_comprehension', titleVi: 'Đọc hiểu điền khuyết & Sắp xếp đoạn' },
  ],
  NGU_VAN: [
    { topicId: 'doc_hieu_van_ban', titleVi: 'Đọc hiểu văn bản & Biện pháp tu từ' },
    { topicId: 'nghi_luan_xa_hoi', titleVi: 'Viết đoạn nghị luận xã hội 200 chữ' },
  ],
};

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
  const catalog = topicCatalog && Object.keys(topicCatalog).length > 0 ? topicCatalog : DEFAULT_TOPICS;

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

  const [deskNoteInput, setDeskNoteInput] = useState('');
  const [deskMessages, setDeskMessages] = useState<string[]>([]);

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

  const chatLocked = Boolean(activeShift && activeShift.state === 'running' && !pausedForBreak);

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
          elapsedSeconds: checkoutElapsedSec,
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

  const handleSendDeskNote = (e: React.FormEvent) => {
    e.preventDefault();
    if (chatLocked || !deskNoteInput.trim()) return;
    setDeskMessages((prev) => [deskNoteInput.trim(), ...prev].slice(0, 5));
    setDeskNoteInput('');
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
          <div className="sub-box" style={{ borderColor: 'var(--green-main)' }}>
            <div style={{ fontWeight: 800, marginBottom: 6 }}>
              Kết quả chốt ca: {summaryResult.correctCount}/3 câu đúng
            </div>
            <div style={{ fontSize: '0.92rem', marginBottom: 8 }}>{summaryResult.messageVi}</div>
            {summaryResult.wrongQuestionIds.length > 0 && groups.length > 0 && (
              <button
                type="button"
                className="btn btn-amber btn-compact btn-full"
                onClick={() => handlePostWrongToGroup(summaryResult.wrongQuestionIds[0])}
              >
                Gửi câu sai lên nhóm nhờ cứu bồ (+15 Xu)
              </button>
            )}
            {bountyNoticeVi && (
              <div style={{ marginTop: 8, fontSize: '0.86rem', color: 'var(--green-main)', fontWeight: 700 }}>
                {bountyNoticeVi}
              </div>
            )}
          </div>
        )}

        {!activeShift && (
          <div>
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
              <label className="field-label" htmlFor="focus-topic-select">
                2. Chọn chuyên đề trọng tâm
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
              <div className="weekday-row">
                {[15, 25, 45].map((mins) => (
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
              <div key={q.questionId} className="sub-box">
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
              {busy ? 'Đang chấm chốt ca...' : 'Nộp 3 câu chốt ca'}
            </button>
          </div>
        )}
      </section>

      <section className="card" aria-label="Trò chuyện bàn học">
        <div className="section-heading">
          <span>Trò chuyện bàn học</span>
          <span className={`pill ${chatLocked ? 'pill-amber' : 'pill-green'}`}>
            {chatLocked ? 'Đang khóa khi đồng hồ chạy' : 'Đang mở trao đổi'}
          </span>
        </div>

        <form onSubmit={handleSendDeskNote} style={{ display: 'flex', gap: 8 }}>
          <input
            className="input-field"
            disabled={chatLocked}
            value={deskNoteInput}
            onChange={(e) => setDeskNoteInput(e.target.value)}
            placeholder={
              chatLocked
                ? 'Đang khóa trò chuyện để tập trung · mở lại khi giải lao'
                : 'Nhắn ghi chú hoặc hỏi bài bạn cùng bàn...'
            }
          />
          <button
            type="submit"
            className="btn btn-secondary btn-compact"
            disabled={chatLocked || !deskNoteInput.trim()}
          >
            Gửi
          </button>
        </form>

        {deskMessages.length > 0 && (
          <div style={{ marginTop: 10, display: 'grid', gap: 6 }}>
            {deskMessages.map((msg, i) => (
              <div key={i} className="sub-box-soft" style={{ marginBottom: 0, fontSize: '0.88rem' }}>
                {msg}
              </div>
            ))}
          </div>
        )}
      </section>
    </div>
  );
};
