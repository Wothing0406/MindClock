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

export const WellbeingAndReviewPanel: React.FC = () => {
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
    try {
      const nextLogs = [...readSleepLogs(), { bedTime: schoolBed, wakeTime: schoolWake }].slice(-14);
      window.localStorage.setItem(STORAGE_SLEEP_LOGS_KEY, JSON.stringify(nextLogs));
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
    } catch (err) {
      setMctqErr(err instanceof Error ? err.message : 'Chưa tính được nhịp ngủ lúc này.');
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
    try {
      const plan = await iosApi.createIfThenSleepPlan({
        triggerCue: cue.trim(),
        actionResponse: action.trim(),
        targetBedTime: schoolBed,
      });
      setSavedPlan(plan);
      window.localStorage.setItem(STORAGE_PLAN_KEY, JSON.stringify(plan));
      setCue('');
      setAction('');
    } catch (err) {
      setPlanErr(err instanceof Error ? err.message : 'Chưa lưu được kế hoạch.');
    } finally {
      setPlanBusy(false);
    }
  };

  const handleOptimizePart2 = async () => {
    setOptBusy(true);
    setOptErr(null);
    try {
      const subItems = (['a', 'b', 'c', 'd'] as const).map((k) => ({
        key: k,
        stability: CONF_TO_STATE[confs[k]].stability,
        elapsedDays: CONF_TO_STATE[confs[k]].elapsedDays,
      }));
      const res = await iosApi.optimizePart2SubItems(subItems);
      setOptRes(res);
    } catch (err) {
      setOptErr(err instanceof Error ? err.message : 'Chưa sắp xếp được thứ tự ôn.');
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

        <div style={{ display: 'flex', alignItems: 'center', gap: 8, marginBottom: 10 }}>
          <label className="field-label" style={{ margin: 0 }}>
            Phút dễ ngủ
          </label>
          <input
            type="number"
            min={0}
            max={180}
            className="input-field"
            style={{ width: 90 }}
            value={solMin}
            onChange={(e) => setSolMin(Math.max(0, Math.min(180, Number(e.target.value) || 0)))}
          />
          <button type="button" className="btn btn-primary btn-compact" disabled={mctqBusy} onClick={() => void handleCheckSleep()}>
            {mctqBusy ? 'Đang tính' : 'Xem nhịp ngủ'}
          </button>
        </div>

        {mctqErr && <p className="muted-sm" style={{ color: 'var(--coral)', margin: '4px 0' }}>{mctqErr}</p>}

        {mctq && (
          <div className="sub-box-soft" style={{ marginBottom: 10 }}>
            <div style={{ display: 'flex', flexWrap: 'wrap', gap: 8, marginBottom: 6 }}>
              <span className="pill pill-green">Ngày học: {mctq.tstWorkHours}h</span>
              <span className="pill pill-neutral">Cuối tuần: {mctq.tstFreeHours}h</span>
              <span className="pill pill-neutral">Lệch giờ: {mctq.socialJetlagHours}h</span>
              {mctq.sri?.sriScore != null && (
                <span className="pill pill-green">Đều đặn: {mctq.sri.sriScore}/100</span>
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
        <div className="row-between" style={{ flexWrap: 'wrap', gap: 8, marginBottom: 8 }}>
          <h3 className="section-heading" style={{ margin: 0 }}>Ưu tiên ôn ý yếu (Đúng/Sai 4 ý)</h3>
          <span className="pill pill-green">Giữ trọn 1,00đ</span>
        </div>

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
                Điểm kỳ vọng: {optRes.expectedScoreQd764.toFixed(2)}đ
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
