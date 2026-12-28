import React, { useState } from 'react';
import { iosApi } from '../lib/apiClient';
import { Fsrs6Part2OptimizeResult, IfThenPlanResult, MctqResult } from '../types';

const STORAGE_PLAN_KEY = 'mc_private_if_then_plan_v1';
const STORAGE_SLEEP_LOGS_KEY = 'mc_private_sleep_logs_v1';

type SubConfidence = 'strong' | 'shaky' | 'weak';

const CONF_TO_STATE: Record<SubConfidence, { stability: number; elapsedDays: number; label: string }> = {
  strong: { stability: 18, elapsedDays: 1, label: 'Chắc' },
  shaky: { stability: 6, elapsedDays: 3, label: 'Mơ hồ' },
  weak: { stability: 1.5, elapsedDays: 7, label: 'Hay quên' },
};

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
  return ((h * 60 + m) % 1440 + 1440) % 1440;
}

function forwardDiffMin(start: number, end: number): number {
  return ((end - start) % 1440 + 1440) % 1440;
}

function circularDiffMin(a: number, b: number): number {
  const d = Math.abs(((a - b) % 1440 + 1440) % 1440);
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
        return b <= w ? (cur >= b && cur < w ? 1 : 0) : (cur >= b || cur < w ? 1 : 0);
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
    sriNote = sriScore >= 80 ? 'Nhịp ngủ rất đều đặn.' : sriScore >= 60 ? 'Nhịp ngủ tương đối ổn.' : 'Giờ ngủ/thức còn dao động mạnh.';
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

function computeLocalFsrs6Part2(
  subItems: Array<{ key: string; stability: number; elapsedDays: number }>
): Fsrs6Part2OptimizeResult {
  const decay = 0.1542;
  const fac = Math.pow(0.9, -1 / decay) - 1;
  const scores = [0, 0.1, 0.25, 0.5, 1];
  const entries = subItems.map((it) => {
    const r = Math.max(0, Math.min(1, Math.pow(1 + fac * (it.elapsedDays / Math.max(0.05, it.stability)), -decay)));
    return { ...it, retrievability: Math.round(r * 10000) / 10000 };
  });
  let dist = [1, 0, 0, 0, 0];
  for (const e of entries) {
    const nd = [0, 0, 0, 0, 0];
    for (let k = 0; k < 5; k++) {
      nd[k] += dist[k] * (1 - e.retrievability);
      if (k + 1 <= 4) nd[k + 1] += dist[k] * e.retrievability;
    }
    dist = nd;
  }
  const expectedScore = dist.reduce((acc, p, k) => acc + p * scores[k], 0);
  const cliffBoostActive = entries.filter((e) => e.retrievability >= 0.8).length === 3;
  const out = entries
    .map((e) => {
      const cliffBoost = cliffBoostActive && e.retrievability < 0.8;
      const desiredRetention = cliffBoost ? 0.94 : 0.9;
      const rawT = (e.stability / fac) * (Math.pow(desiredRetention, -1 / decay) - 1);
      return {
        ...e,
        desiredRetention,
        cliffBoost,
        recommendedIntervalDays: Math.max(1, Math.min(365, Math.round(rawT))),
      };
    })
    .sort((a, b) => a.retrievability - b.retrievability || a.key.localeCompare(b.key));
  return {
    subItems: out,
    expectedScoreQd764: Math.round(expectedScore * 10000) / 10000,
    randomGuessBaselineEv: 0.30625,
    cliffBoostActive,
    fourthItemCertaintyEvGain: cliffBoostActive ? 0.25 : 0,
    noteVi: cliffBoostActive
      ? 'Phát hiện vùng vách điểm 3/4 → 4/4 (+0,50đ): chỉ nâng mức nhớ mục tiêu lên 94% cho đúng 1 ý yếu.'
      : 'Giữ mức nhớ mục tiêu chuẩn 90% cho từng tiểu ý để cân bằng khối lượng ôn.',
  };
}

export const WellbeingAndReviewPanel: React.FC<{ isGuestLocalMode?: boolean }> = ({
  isGuestLocalMode = false,
}) => {
  const [schoolBed, setSchoolBed] = useState('23:00');
  const [schoolWake, setSchoolWake] = useState('05:45');
  const [freeBed, setFreeBed] = useState('00:00');
  const [freeWake, setFreeWake] = useState('08:30');
  const [solMin, setSolMin] = useState(15);
  const [mctq, setMctq] = useState<MctqResult | null>(null);
  const [mctqBusy, setMctqBusy] = useState(false);
  const [mctqErr, setMctqErr] = useState<string | null>(null);

  const [cue, setCue] = useState('');
  const [action, setAction] = useState('');
  const [savedPlan, setSavedPlan] = useState<IfThenPlanResult | null>(() => readSavedPlan());
  const [planBusy, setPlanBusy] = useState(false);
  const [planErr, setPlanErr] = useState<string | null>(null);

  const [confs, setConfs] = useState<Record<'a' | 'b' | 'c' | 'd', SubConfidence>>({
    a: 'strong',
    b: 'strong',
    c: 'strong',
    d: 'weak',
  });
  const [optRes, setOptRes] = useState<Fsrs6Part2OptimizeResult | null>(null);
  const [optBusy, setOptBusy] = useState(false);
  const [optErr, setOptErr] = useState<string | null>(null);

  const handleCheckSleep = async () => {
    setMctqBusy(true);
    setMctqErr(null);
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

  const handleSavePlan = async (e: React.FormEvent) => {
    e.preventDefault();
    if (cue.trim().length < 3 || action.trim().length < 3) {
      setPlanErr('Nhập ngắn tình huống và việc sẽ làm (ít nhất 3 ký tự).');
      return;
    }
    setPlanBusy(true);
    setPlanErr(null);
    const localPlan: IfThenPlanResult = {
      triggerCue: cue.trim(),
      actionResponse: action.trim(),
      targetBedTime: schoolBed,
      planStatementVi: `Nếu ${cue.trim()}, thì mình sẽ ${action.trim()}.`,
      reminderNoteVi: `Gợi ý đặt nhắc nhẹ lúc ${formatClock((parseHhmm(schoolBed) - 20 + 1440) % 1440)} (trước giờ ngủ 20 phút).`,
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
        triggerCue: cue.trim(),
        actionResponse: action.trim(),
        targetBedTime: schoolBed,
      });
      commitLocal(plan);
    } catch {
      commitLocal(localPlan);
    } finally {
      setPlanBusy(false);
    }
  };

  const handleOptimizePart2 = async () => {
    setOptBusy(true);
    setOptErr(null);
    const subItems = (['a', 'b', 'c', 'd'] as const).map((k) => ({
      key: k,
      stability: CONF_TO_STATE[confs[k]].stability,
      elapsedDays: CONF_TO_STATE[confs[k]].elapsedDays,
    }));
    if (isGuestLocalMode) {
      setOptRes(computeLocalFsrs6Part2(subItems));
      setOptBusy(false);
      return;
    }
    try {
      const res = await iosApi.optimizePart2SubItems(subItems);
      setOptRes(res);
    } catch {
      setOptRes(computeLocalFsrs6Part2(subItems));
    } finally {
      setOptBusy(false);
    }
  };

  return (
    <div style={{ display: 'grid', gap: 12 }}>
      <section className="card" style={{ marginBottom: 0 }} aria-label="Nhịp ngủ cá nhân">
        <div className="row-between" style={{ flexWrap: 'wrap', gap: 8, marginBottom: 8 }}>
          <h3 className="section-heading" style={{ margin: 0 }}>Nhịp ngủ &amp; kế hoạch tối</h3>
          <span className="pill pill-neutral">Riêng tư · Tự quản lý</span>
        </div>

        <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 8, marginBottom: 8 }}>
          <label className="field-label" style={{ display: 'grid', gap: 4 }}>
            Ngủ ngày học
            <input type="time" className="input-field" value={schoolBed} onChange={(e) => setSchoolBed(e.target.value)} />
          </label>
          <label className="field-label" style={{ display: 'grid', gap: 4 }}>
            Dậy ngày học
            <input type="time" className="input-field" value={schoolWake} onChange={(e) => setSchoolWake(e.target.value)} />
          </label>
          <label className="field-label" style={{ display: 'grid', gap: 4 }}>
            Ngủ cuối tuần
            <input type="time" className="input-field" value={freeBed} onChange={(e) => setFreeBed(e.target.value)} />
          </label>
          <label className="field-label" style={{ display: 'grid', gap: 4 }}>
            Dậy cuối tuần
            <input type="time" className="input-field" value={freeWake} onChange={(e) => setFreeWake(e.target.value)} />
          </label>
        </div>

        <div style={{ display: 'flex', flexWrap: 'wrap', alignItems: 'center', gap: 8, marginBottom: 10 }}>
          <label className="field-label" style={{ margin: 0, whiteSpace: 'nowrap' }}>
            Phút dễ ngủ
          </label>
          <input
            type="number"
            min={0}
            max={180}
            className="input-field"
            style={{ width: 84, flexShrink: 0 }}
            value={solMin}
            onChange={(e) => setSolMin(Math.max(0, Math.min(180, Number(e.target.value) || 0)))}
          />
          <button
            type="button"
            className="btn btn-primary btn-compact"
            style={{ whiteSpace: 'nowrap', flexShrink: 0 }}
            disabled={mctqBusy}
            onClick={() => void handleCheckSleep()}
          >
            {mctqBusy ? 'Đang tính' : 'Xem nhịp ngủ'}
          </button>
        </div>

        {mctqErr && <p className="muted-sm" style={{ color: 'var(--coral)', margin: '4px 0' }}>{mctqErr}</p>}

        {mctq && (
          <div className="sub-box-soft" style={{ marginBottom: 10 }}>
            <div style={{ display: 'flex', flexWrap: 'wrap', gap: 8, marginBottom: 6 }}>
              <span className="pill pill-green">Ngày học: {String(mctq.tstWorkHours).replace('.', ',')}h</span>
              <span className="pill pill-neutral">Cuối tuần: {String(mctq.tstFreeHours).replace('.', ',')}h</span>
              <span className="pill pill-neutral">Lệch giờ: {String(mctq.socialJetlagHours).replace('.', ',')}h</span>
              {mctq.sri?.sriScore != null && (
                <span className="pill pill-green">Đều đặn: {String(mctq.sri.sriScore).replace('.', ',')}/100</span>
              )}
            </div>
            <strong style={{ display: 'block', marginBottom: 2 }}>{mctq.sleepBandVi}</strong>
            <p className="muted-sm" style={{ margin: 0 }}>{mctq.guidanceVi}</p>
            <p className="muted-sm" style={{ margin: '4px 0 0', fontSize: '0.76rem' }}>{mctq.disclaimerVi}</p>
          </div>
        )}

        <form onSubmit={handleSavePlan} style={{ display: 'grid', gap: 8, paddingTop: 10, borderTop: '1px solid var(--border)' }}>
          <strong style={{ fontSize: '0.92rem' }}>Kế hoạch Nếu–Thì buổi tối</strong>
          <input
            type="text"
            className="input-field"
            placeholder="Nếu... (vd: lướt điện thoại lúc 22h45)"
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
          <button type="submit" className="btn btn-secondary btn-compact" disabled={planBusy}>
            {planBusy ? 'Đang lưu' : 'Lưu kế hoạch'}
          </button>
          {planErr && <p className="muted-sm" style={{ color: 'var(--coral)', margin: 0 }}>{planErr}</p>}
          {savedPlan && (
            <div className="sub-box-soft" style={{ marginBottom: 0 }}>
              <strong>{savedPlan.planStatementVi}</strong>
              <div className="muted-sm">{savedPlan.reminderNoteVi}</div>
            </div>
          )}
        </form>
      </section>

      <section className="card" style={{ marginBottom: 0 }} aria-label="Ưu tiên ôn câu Đúng Sai 4 ý">
        <div className="row-between" style={{ flexWrap: 'wrap', gap: 8, marginBottom: 6 }}>
          <h3 className="section-heading" style={{ margin: 0 }}>Ưu tiên ôn ý yếu (Đúng/Sai 4 ý)</h3>
          <span className="pill pill-green">Giữ trọn 1,00đ</span>
        </div>
        <p className="muted-sm" style={{ margin: '0 0 10px' }}>
          Chọn mức độ nhớ của từng ý a–d để xếp thứ tự ôn lại trước (đúng 3/4 chỉ được 0,5đ, đúng cả 4 mới tròn 1,0đ).
        </p>

        <div style={{ display: 'grid', gap: 8, marginBottom: 10 }}>
          {(['a', 'b', 'c', 'd'] as const).map((k) => (
            <div key={k} style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: 8 }}>
              <strong style={{ minWidth: 44 }}>Ý {k})</strong>
              <div className="weekday-row" style={{ margin: 0 }}>
                {(['strong', 'shaky', 'weak'] as const).map((level) => (
                  <button
                    key={level}
                    type="button"
                    className={`day-chip ${confs[k] === level ? 'day-chip-active' : ''}`}
                    onClick={() => setConfs((prev) => ({ ...prev, [k]: level }))}
                  >
                    {CONF_TO_STATE[level].label}
                  </button>
                ))}
              </div>
            </div>
          ))}
        </div>

        <button type="button" className="btn btn-primary btn-compact" disabled={optBusy} onClick={() => void handleOptimizePart2()}>
          {optBusy ? 'Đang tính' : 'Xem thứ tự ôn'}
        </button>

        {optErr && <p className="muted-sm" style={{ color: 'var(--coral)', margin: '6px 0 0' }}>{optErr}</p>}

        {optRes && (
          <div className="sub-box-soft" style={{ marginTop: 10, marginBottom: 0 }}>
            <div style={{ display: 'flex', flexWrap: 'wrap', gap: 8, marginBottom: 6 }}>
              <span className="pill pill-green">
                Điểm kỳ vọng: {optRes.expectedScoreQd764.toFixed(2).replace('.', ',')}đ
              </span>
              {optRes.cliffBoostActive && (
                <span className="pill pill-amber">Ưu tiên ý quyết định (+0,25đ kỳ vọng)</span>
              )}
            </div>
            <div style={{ display: 'grid', gap: 4, marginBottom: 6 }}>
              {optRes.subItems.map((item, idx) => (
                <div key={item.key} style={{ display: 'flex', justifyContent: 'space-between', fontSize: '0.86rem' }}>
                  <span>
                    {idx + 1}. Ý {item.key}) {item.cliffBoost ? '· Ôn trước' : ''}
                  </span>
                  <span className="muted-sm">
                    Nhớ ~{Math.round(item.retrievability * 100)}% · ôn sau {item.recommendedIntervalDays} ngày
                  </span>
                </div>
              ))}
            </div>
            <p className="muted-sm" style={{ margin: 0 }}>{optRes.noteVi}</p>
          </div>
        )}
      </section>
    </div>
  );
};
