import React, { useEffect, useMemo, useRef, useState } from 'react';
import { iosApi } from '../lib/apiClient';
import { getSubjectLabelVi } from '../lib/catalog';
import {
  requestWebNotificationPermission,
  showSystemNotification,
} from '../lib/iosBridge';
import { loadStoredMistakes } from '../lib/offlineStore';
import { IfThenPlanResult, MctqResult } from '../types';
import { MathText } from './MathText';

const STORAGE_PLAN_KEY = 'mc_private_if_then_plan_v1';
const STORAGE_SLEEP_LOGS_KEY = 'mc_private_sleep_logs_v1';
const STORAGE_SLEEP_REMINDER_KEY = 'mc_sleep_reminder_v1';

interface SleepReminderPrefs {
  enabled: boolean;
  bedTime: string;
}

function readSleepReminderPrefs(): SleepReminderPrefs {
  try {
    const raw = window.localStorage.getItem(STORAGE_SLEEP_REMINDER_KEY);
    if (!raw) return { enabled: false, bedTime: '22:45' };
    const parsed = JSON.parse(raw) as Partial<SleepReminderPrefs>;
    return {
      enabled: Boolean(parsed.enabled),
      bedTime: typeof parsed.bedTime === 'string' ? parsed.bedTime : '22:45',
    };
  } catch {
    return { enabled: false, bedTime: '22:45' };
  }
}

function computeMistakeUrgency(createdAtIso: string, nowMs: number): {
  elapsedHours: number;
  labelVi: string;
  pillClass: string;
} {
  const ts = Date.parse(createdAtIso);
  const elapsedHours = Number.isFinite(ts) ? Math.max(0, (nowMs - ts) / 3_600_000) : 0;
  if (elapsedHours >= 24) {
    return { elapsedHours, labelVi: 'Ôn hôm nay', pillClass: 'pill-amber' };
  }
  if (elapsedHours >= 6) {
    return { elapsedHours, labelVi: 'Sắp quên', pillClass: 'pill-green' };
  }
  return { elapsedHours, labelVi: 'Mới nhầm', pillClass: 'pill-neutral' };
}

const QUICK_IF_THEN_PRESETS: Array<{ label: string; cue: string; action: string }> = [
  {
    label: 'Đặt máy xa giường',
    cue: 'đến 22h45 vẫn cầm điện thoại',
    action: 'đặt máy xa giường và đi ngủ',
  },
  {
    label: '22h30 tắt thông báo',
    cue: 'tới 22h30 học xong',
    action: 'tắt thông báo mạng xã hội tới sáng',
  },
  {
    label: 'Sạc ngoài bàn học',
    cue: 'chuẩn bị lên giường ngủ',
    action: 'cắm sạc máy ngoài bàn học',
  },
];

function readSavedPlan(): IfThenPlanResult | null {
  try {
    const raw = window.localStorage.getItem(STORAGE_PLAN_KEY);
    return raw ? (JSON.parse(raw) as IfThenPlanResult) : null;
  } catch {
    return null;
  }
}

function readSleepLogs(): Array<{ bedTime: string; wakeTime: string }> {
  try {
    const raw = window.localStorage.getItem(STORAGE_SLEEP_LOGS_KEY);
    const parsed = raw ? JSON.parse(raw) : [];
    return Array.isArray(parsed) ? parsed.slice(-14) : [];
  } catch {
    return [];
  }
}

function parseHhmm(raw: string): number {
  const [h, m] = raw.split(':').map((n) => Number(n) || 0);
  return (((h * 60 + m) % 1440) + 1440) % 1440;
}

function forwardDiffMin(start: number, end: number): number {
  return (((end - start) % 1440) + 1440) % 1440;
}

function circularDiffMin(a: number, b: number): number {
  const d = Math.abs((((a - b) % 1440) + 1440) % 1440);
  return Math.min(d, 1440 - d);
}

function formatClock(totalMin: number): string {
  const w = ((Math.round(totalMin) % 1440) + 1440) % 1440;
  return `${String(Math.floor(w / 60)).padStart(2, '0')}:${String(w % 60).padStart(2, '0')}`;
}

function computeLocalMctq(
  schoolBed: string,
  schoolWake: string,
  freeBed: string,
  freeWake: string,
  solMin: number,
  logs: Array<{ bedTime: string; wakeTime: string }>
): MctqResult {
  const sOnset = (parseHhmm(schoolBed) + solMin) % 1440;
  const sdWork = forwardDiffMin(sOnset, parseHhmm(schoolWake));
  const msw = (sOnset + sdWork / 2) % 1440;
  const fOnset = (parseHhmm(freeBed) + solMin) % 1440;
  const sdFree = forwardDiffMin(fOnset, parseHhmm(freeWake));
  const msf = (fOnset + sdFree / 2) % 1440;
  const sdWeek = (sdWork * 5 + sdFree * 2) / 7;
  const msfSc = sdFree > sdWork ? (msf - 0.5 * (sdFree - sdWeek)) % 1440 : msf;
  const jetlagMin = circularDiffMin(msf, msw);
  const workH = sdWork / 60;

  let sriScore: number | null = null;
  let sriNote = 'Cần ít nhất 2 ngày ghi nhận để tính độ đều đặn.';
  if (logs.length >= 2) {
    const masks = logs.map((d) => {
      const b = parseHhmm(d.bedTime);
      const w = parseHhmm(d.wakeTime);
      return Array.from({ length: 96 }, (_, i) => {
        const cur = i * 15;
        return b <= w ? (cur >= b && cur < w ? 1 : 0) : cur >= b || cur < w ? 1 : 0;
      });
    });
    let match = 0;
    let total = 0;
    for (let i = 0; i < masks.length - 1; i++) {
      for (let s = 0; s < 96; s++) {
        if (masks[i][s] === masks[i + 1][s]) match += 1;
        total += 1;
      }
    }
    sriScore = Math.round(Math.max(0, Math.min(100, 200 * (match / Math.max(1, total) - 0.5))) * 10) / 10;
    sriNote =
      sriScore >= 80
        ? 'Nhịp ngủ rất đều đặn.'
        : sriScore >= 60
          ? 'Nhịp ngủ tương đối ổn.'
          : 'Giờ ngủ/thức còn dao động mạnh.';
  }

  return {
    tstWorkMinutes: Math.round(sdWork * 10) / 10,
    tstWorkHours: Math.round((sdWork / 60) * 100) / 100,
    tstFreeHours: Math.round((sdFree / 60) * 100) / 100,
    sdWeekHours: Math.round((sdWeek / 60) * 100) / 100,
    mswTime: formatClock(msw),
    msfTime: formatClock(msf),
    msfScTime: formatClock(msfSc),
    socialJetlagMinutes: Math.round(jetlagMin * 10) / 10,
    socialJetlagHours: Math.round((jetlagMin / 60) * 100) / 100,
    sleepBandVi:
      workH < 6.5
        ? 'Đang thiếu ngủ ngày học (<6,5h)'
        : workH < 8.0
          ? 'Tạm đủ, có thể tối ưu (6,5–8h)'
          : 'Ổn định lành mạnh (≥8h)',
    guidanceVi:
      workH < 6.5
        ? 'Ưu tiên dời giờ đi ngủ sớm hơn 20–30 phút và giảm màn hình trước khi ngủ; không cắt giấc ngủ để giữ chuỗi.'
        : 'Cố gắng giữ giờ đi ngủ và thức dậy ổn định giữa ngày học và cuối tuần.',
    disclaimerVi: 'Số liệu nhịp ngủ chỉ mang tính tự theo dõi thói quen, không thay thế tư vấn y khoa.',
    sri: { sriScore, daysCompared: logs.length, noteVi: sriNote },
  };
}

interface WellbeingAndReviewPanelProps {
  isGuestLocalMode?: boolean;
  wakeTimeFromAlarm?: string | null;
  onStartMistakeReview?: (subjectCode: string) => void;
}

export const WellbeingAndReviewPanel: React.FC<WellbeingAndReviewPanelProps> = ({
  isGuestLocalMode = false,
  wakeTimeFromAlarm,
  onStartMistakeReview,
}) => {
  const [schoolBed, setSchoolBed] = useState(() => readSleepReminderPrefs().bedTime || '22:45');
  const [schoolWake, setSchoolWake] = useState(wakeTimeFromAlarm || '05:45');
  const [freeBed, setFreeBed] = useState('23:30');
  const [freeWake, setFreeWake] = useState('08:00');
  const [solMin, setSolMin] = useState(15);
  const [showSleepDetails, setShowSleepDetails] = useState(false);
  const [mctq, setMctq] = useState<MctqResult | null>(null);
  const [mctqBusy, setMctqBusy] = useState(false);
  const [sleepReminderEnabled, setSleepReminderEnabled] = useState(
    () => readSleepReminderPrefs().enabled
  );
  const [sleepReminderNote, setSleepReminderNote] = useState<string | null>(null);
  const [sleepReminderBusy, setSleepReminderBusy] = useState(false);
  const reminderTimerRef = useRef<number | null>(null);

  const [cue, setCue] = useState('');
  const [action, setAction] = useState('');
  const [savedPlan, setSavedPlan] = useState<IfThenPlanResult | null>(() => readSavedPlan());
  const [planBusy, setPlanBusy] = useState(false);
  const [planErr, setPlanErr] = useState<string | null>(null);

  useEffect(() => {
    if (wakeTimeFromAlarm && /^\d{2}:\d{2}$/.test(wakeTimeFromAlarm)) {
      setSchoolWake(wakeTimeFromAlarm);
    }
  }, [wakeTimeFromAlarm]);

  const estimatedSleepHours = useMemo(() => {
    const onset = (parseHhmm(schoolBed) + solMin) % 1440;
    const diffMin = forwardDiffMin(onset, parseHhmm(schoolWake));
    return Math.round((diffMin / 60) * 10) / 10;
  }, [schoolBed, schoolWake, solMin]);

  const suggestedBedTime = useMemo(
    () => formatClock(parseHhmm(schoolWake) - 8 * 60 - solMin),
    [schoolWake, solMin]
  );

  const reminderClock = useMemo(
    () => formatClock((parseHhmm(schoolBed) - 20 + 1440) % 1440),
    [schoolBed]
  );

  useEffect(() => {
    try {
      window.localStorage.setItem(
        STORAGE_SLEEP_REMINDER_KEY,
        JSON.stringify({ enabled: sleepReminderEnabled, bedTime: schoolBed })
      );
    } catch {
      // ignore storage quota errors
    }

    if (reminderTimerRef.current !== null) {
      window.clearTimeout(reminderTimerRef.current);
      reminderTimerRef.current = null;
    }

    if (!sleepReminderEnabled) return;

    const now = new Date();
    const nowMin = now.getHours() * 60 + now.getMinutes();
    const targetMin = (parseHhmm(schoolBed) - 20 + 1440) % 1440;
    let deltaMin = targetMin - nowMin;
    if (deltaMin <= 0) deltaMin += 1440;
    const delayMs = Math.max(1000, deltaMin * 60_000 - now.getSeconds() * 1000);

    reminderTimerRef.current = window.setTimeout(() => {
      void showSystemNotification(
        'Sắp đến giờ ngủ rồi',
        savedPlan?.planStatementVi || `Chuẩn bị đi ngủ trước ${schoolBed} để sáng mai tỉnh táo.`,
        '/'
      );
    }, delayMs);

    return () => {
      if (reminderTimerRef.current !== null) {
        window.clearTimeout(reminderTimerRef.current);
        reminderTimerRef.current = null;
      }
    };
  }, [sleepReminderEnabled, schoolBed, savedPlan]);

  const handleToggleSleepReminder = async () => {
    if (sleepReminderEnabled) {
      setSleepReminderEnabled(false);
      setSleepReminderNote('Đã tắt nhắc đi ngủ.');
      return;
    }
    setSleepReminderBusy(true);
    try {
      const perm = await requestWebNotificationPermission();
      if (perm === 'granted') {
        setSleepReminderEnabled(true);
        setSleepReminderNote(`Sẽ nhắc lúc ${reminderClock} (trước giờ ngủ 20 phút).`);
      } else if (perm === 'unsupported') {
        setSleepReminderEnabled(false);
        setSleepReminderNote('Thiết bị chưa hỗ trợ nhắc giờ trên trình duyệt này.');
      } else {
        setSleepReminderEnabled(false);
        setSleepReminderNote('Hãy cho phép thông báo trên trình duyệt để bật nhắc ngủ.');
      }
    } finally {
      setSleepReminderBusy(false);
    }
  };

  const realMistakes = useMemo(() => {
    const nowMs = Date.now();
    return loadStoredMistakes()
      .map((m) => ({
        ...m,
        urgency: computeMistakeUrgency(m.savedAtIso, nowMs),
      }))
      .sort((a, b) => b.urgency.elapsedHours - a.urgency.elapsedHours)
      .slice(0, 4);
  }, []);

  const handleCheckSleep = async () => {
    setMctqBusy(true);
    const nextLogs = [...readSleepLogs(), { bedTime: schoolBed, wakeTime: schoolWake }].slice(-14);
    try {
      window.localStorage.setItem(STORAGE_SLEEP_LOGS_KEY, JSON.stringify(nextLogs));
    } catch {
      // ignore storage quota errors
    }
    const localFallback = () =>
      computeLocalMctq(schoolBed, schoolWake, freeBed, freeWake, solMin, nextLogs);
    if (isGuestLocalMode) {
      setMctq(localFallback());
      setMctqBusy(false);
      return;
    }
    try {
      const res = await iosApi.assessMctqSleep({
        schoolBedTime: schoolBed,
        schoolSleepOnsetLatencyMin: solMin,
        schoolWakeTime: schoolWake,
        freeBedTime: freeBed,
        freeSleepOnsetLatencyMin: solMin,
        freeWakeTime: freeWake,
        schoolDaysPerWeek: 5,
        recentSleepLogs: nextLogs,
      });
      setMctq(res);
    } catch {
      setMctq(localFallback());
    } finally {
      setMctqBusy(false);
    }
  };

  const savePlanValues = async (nextCue: string, nextAction: string) => {
    const cleanCue = nextCue.trim();
    const cleanAction = nextAction.trim();
    if (cleanCue.length < 3 || cleanAction.length < 3) {
      setPlanErr('Nhập ngắn tình huống và việc sẽ làm (ít nhất 3 ký tự).');
      return;
    }
    setPlanBusy(true);
    setPlanErr(null);
    const localPlan: IfThenPlanResult = {
      triggerCue: cleanCue,
      actionResponse: cleanAction,
      targetBedTime: schoolBed,
      planStatementVi: `Nếu ${cleanCue}, thì mình sẽ ${cleanAction}.`,
      reminderNoteVi: `Gợi ý nhắc nhẹ lúc ${formatClock((parseHhmm(schoolBed) - 20 + 1440) % 1440)} (trước giờ ngủ 20 phút).`,
    };
    const commitLocal = (plan: IfThenPlanResult) => {
      setSavedPlan(plan);
      try {
        window.localStorage.setItem(STORAGE_PLAN_KEY, JSON.stringify(plan));
      } catch {
        // ignore storage quota errors
      }
      setCue('');
      setAction('');
    };
    if (isGuestLocalMode) {
      commitLocal(localPlan);
      setPlanBusy(false);
      return;
    }
    try {
      const plan = await iosApi.createIfThenSleepPlan({
        triggerCue: cleanCue,
        actionResponse: cleanAction,
        targetBedTime: schoolBed,
      });
      commitLocal(plan);
    } catch {
      commitLocal(localPlan);
    } finally {
      setPlanBusy(false);
    }
  };

  const handleSavePlan = async (e: React.FormEvent) => {
    e.preventDefault();
    await savePlanValues(cue, action);
  };

  return (
    <div style={{ display: 'grid', gap: 12 }}>
      <section className="card" style={{ marginBottom: 0 }} aria-label="Nhịp ngủ và giờ đi ngủ">
        <div className="row-between" style={{ flexWrap: 'wrap', gap: 8, marginBottom: 8 }}>
          <h3 className="section-heading" style={{ margin: 0 }}>
            Giờ đi ngủ &amp; kế hoạch tối
          </h3>
          <span
            className={`pill ${estimatedSleepHours < 6.5 ? 'pill-amber' : 'pill-green'}`}
          >
            Dự kiến {String(estimatedSleepHours).replace('.', ',')}h · Dậy {schoolWake}
          </span>
        </div>

        <div
          style={{
            display: 'flex',
            flexWrap: 'wrap',
            alignItems: 'center',
            gap: 8,
            marginBottom: 10,
          }}
        >
          <label
            className="field-label"
            style={{ margin: 0, display: 'flex', alignItems: 'center', gap: 6 }}
          >
            Giờ ngủ tối nay
            <input
              type="time"
              className="input-field"
              style={{ width: 120 }}
              value={schoolBed}
              onChange={(e) => setSchoolBed(e.target.value)}
            />
          </label>
          <span className="muted-sm">
            Đủ 8 tiếng: ngủ trước <strong>{suggestedBedTime}</strong>
          </span>
          <button
            type="button"
            className={`btn btn-compact ${sleepReminderEnabled ? 'btn-primary' : 'btn-secondary'}`}
            disabled={sleepReminderBusy}
            onClick={() => void handleToggleSleepReminder()}
          >
            {sleepReminderBusy
              ? 'Đang bật...'
              : sleepReminderEnabled
                ? 'Tắt nhắc ngủ'
                : 'Bật nhắc ngủ'}
          </button>
          <button
            type="button"
            className="btn btn-ghost btn-compact"
            style={{ minHeight: 44, minWidth: 44, whiteSpace: 'nowrap' }}
            onClick={() => setShowSleepDetails((v) => !v)}
          >
            {showSleepDetails ? 'Thu gọn' : 'Chi tiết nhịp ngủ'}
          </button>
        </div>
        {(sleepReminderEnabled || sleepReminderNote) && (
          <p className="muted-sm" style={{ margin: '0 0 10px' }}>
            {sleepReminderNote || `Đang bật nhắc lúc ${reminderClock} (trước giờ ngủ 20 phút).`}
          </p>
        )}

        {showSleepDetails && (
          <div className="sub-box-soft" style={{ marginBottom: 10, display: 'grid', gap: 8 }}>
            <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 8 }}>
              <label className="field-label" style={{ display: 'grid', gap: 4 }}>
                Dậy ngày học
                <input
                  type="time"
                  className="input-field"
                  value={schoolWake}
                  onChange={(e) => setSchoolWake(e.target.value)}
                />
              </label>
              <label className="field-label" style={{ display: 'grid', gap: 4 }}>
                Phút dễ ngủ
                <input
                  type="number"
                  min={0}
                  max={180}
                  className="input-field"
                  value={solMin}
                  onChange={(e) =>
                    setSolMin(Math.max(0, Math.min(180, Number(e.target.value) || 0)))
                  }
                />
              </label>
              <label className="field-label" style={{ display: 'grid', gap: 4 }}>
                Ngủ cuối tuần
                <input
                  type="time"
                  className="input-field"
                  value={freeBed}
                  onChange={(e) => setFreeBed(e.target.value)}
                />
              </label>
              <label className="field-label" style={{ display: 'grid', gap: 4 }}>
                Dậy cuối tuần
                <input
                  type="time"
                  className="input-field"
                  value={freeWake}
                  onChange={(e) => setFreeWake(e.target.value)}
                />
              </label>
            </div>
            <div>
              <button
                type="button"
                className="btn btn-primary btn-compact"
                disabled={mctqBusy}
                onClick={() => void handleCheckSleep()}
              >
                {mctqBusy ? 'Đang tính...' : 'Xem nhịp ngủ'}
              </button>
            </div>
            {mctq && (
              <div style={{ display: 'grid', gap: 4 }}>
                <div style={{ display: 'flex', flexWrap: 'wrap', gap: 6 }}>
                  <span className="pill pill-green">
                    Ngày học: {String(mctq.tstWorkHours).replace('.', ',')}h
                  </span>
                  <span className="pill pill-neutral">
                    Cuối tuần: {String(mctq.tstFreeHours).replace('.', ',')}h
                  </span>
                  <span className="pill pill-neutral">
                    Lệch giờ: {String(mctq.socialJetlagHours).replace('.', ',')}h
                  </span>
                  {mctq.sri?.sriScore != null && (
                    <span className="pill pill-green">
                      Đều đặn: {String(mctq.sri.sriScore).replace('.', ',')}/100
                    </span>
                  )}
                </div>
                <strong>{mctq.sleepBandVi}</strong>
                <p className="muted-sm" style={{ margin: 0 }}>
                  {mctq.guidanceVi}
                </p>
              </div>
            )}
          </div>
        )}

        <div style={{ paddingTop: 10, borderTop: '1px solid var(--border)', display: 'grid', gap: 8 }}>
          <strong style={{ fontSize: '0.9rem' }}>Chọn nhanh thói quen trước khi ngủ</strong>
          <div style={{ display: 'flex', flexWrap: 'wrap', gap: 6 }}>
            {QUICK_IF_THEN_PRESETS.map((p) => (
              <button
                key={p.label}
                type="button"
                className="btn btn-secondary btn-compact"
                disabled={planBusy}
                onClick={() => void savePlanValues(p.cue, p.action)}
              >
                {p.label}
              </button>
            ))}
          </div>

          {savedPlan ? (
            <div className="sub-box-soft" style={{ marginBottom: 0 }}>
              <strong>{savedPlan.planStatementVi}</strong>
              <div className="muted-sm">{savedPlan.reminderNoteVi}</div>
            </div>
          ) : (
            <form onSubmit={handleSavePlan} style={{ display: 'grid', gap: 6 }}>
              <input
                type="text"
                className="input-field"
                placeholder="Hoặc tự nhập: Nếu... (vd: lướt điện thoại lúc 22h45)"
                value={cue}
                onChange={(e) => setCue(e.target.value)}
              />
              <input
                type="text"
                className="input-field"
                placeholder="Thì mình sẽ... (vd: đặt máy xa giường)"
                value={action}
                onChange={(e) => setAction(e.target.value)}
              />
              <div>
                <button type="submit" className="btn btn-secondary btn-compact" disabled={planBusy}>
                  {planBusy ? 'Đang lưu...' : 'Lưu kế hoạch'}
                </button>
              </div>
            </form>
          )}
          {planErr && (
            <p className="muted-sm" style={{ color: 'var(--coral)', margin: 0 }}>
              {planErr}
            </p>
          )}
        </div>
      </section>

      <section className="card" style={{ marginBottom: 0 }} aria-label="Hàng đợi ôn câu sai">
        <div className="row-between" style={{ flexWrap: 'wrap', gap: 8, marginBottom: 6 }}>
          <h3 className="section-heading" style={{ margin: 0 }}>
            Câu sai cần ôn lại
          </h3>
          <span className="pill pill-green">{realMistakes.length} câu gần đây</span>
        </div>

        {realMistakes.length === 0 ? (
          <p className="muted-sm" style={{ margin: 0 }}>
            Chưa có câu sai nào cần ôn. Khi làm bài ở Báo thức, Quán học hoặc Luyện đề, câu làm nhầm sẽ tự gom về đây để nhắc ôn đúng lúc.
          </p>
        ) : (
          <div style={{ display: 'grid', gap: 8 }}>
            {realMistakes.map((m) => (
              <div key={m.questionId} className="sub-box-soft" style={{ marginBottom: 0 }}>
                <div className="row-between" style={{ gap: 8 }}>
                  <div style={{ minWidth: 0 }}>
                    <div style={{ display: 'flex', alignItems: 'center', gap: 6, flexWrap: 'wrap' }}>
                      <strong style={{ fontSize: '0.88rem' }}>
                        {getSubjectLabelVi(m.subjectCode)} · {m.topicTitleVi}
                      </strong>
                      <span className={`pill ${m.urgency.pillClass}`}>{m.urgency.labelVi}</span>
                    </div>
                    <div
                      className="muted-sm"
                      style={{
                        overflow: 'hidden',
                        textOverflow: 'ellipsis',
                        whiteSpace: 'nowrap',
                      }}
                    >
                      <MathText text={m.whereWentWrongVi || m.stem} />
                    </div>
                  </div>
                  {onStartMistakeReview && (
                    <button
                      type="button"
                      className="btn btn-primary btn-compact"
                      style={{ flexShrink: 0 }}
                      onClick={() => onStartMistakeReview(m.subjectCode)}
                    >
                      Ôn ngay
                    </button>
                  )}
                </div>
              </div>
            ))}
          </div>
        )}
      </section>
    </div>
  );
};
