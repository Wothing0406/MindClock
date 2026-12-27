import React, { useEffect, useState } from 'react';
import { FriendlyPvpMatchWire, iosApi } from '../lib/apiClient';
import { ALL_THPT_SUBJECTS, getSubjectLabelVi, loadCafePreferences } from '../lib/catalog';
import { soundEngine } from '../lib/soundEngine';
import { StudentUser, SuggestedRivalItem } from '../types';
import { MathText } from './MathText';

export const FriendlyPvpPanel: React.FC<{ user: StudentUser }> = ({ user }) => {
  const [subjectCode, setSubjectCode] = useState(user.selectedSubjects?.[0] || 'TOAN');
  const [formatMode, setFormatMode] = useState<'1v1' | '2v2'>('1v1');
  const [joinCode, setJoinCode] = useState('');
  const [match, setMatch] = useState<FriendlyPvpMatchWire | null>(null);
  const [qIdx, setQIdx] = useState(0);
  const [shortInput, setShortInput] = useState('');
  const [tfDraft, setTfDraft] = useState<Array<boolean | null>>([null, null, null, null]);
  const [busy, setBusy] = useState(false);
  const [noticeVi, setNoticeVi] = useState<string | null>(null);
  const [roundStartMs, setRoundStartMs] = useState<number>(Date.now());
  const [rivals, setRivals] = useState<SuggestedRivalItem[]>([]);
  const [rivalsLoading, setRivalsLoading] = useState(false);

  useEffect(() => {
    let active = true;
    setRivalsLoading(true);
    iosApi
      .fetchSuggestedRivals(subjectCode, 4)
      .then((res) => {
        if (active) setRivals(res.suggestions || []);
      })
      .catch(() => {
        if (active) setRivals([]);
      })
      .finally(() => {
        if (active) setRivalsLoading(false);
      });
    return () => {
      active = false;
    };
  }, [subjectCode]);

  useEffect(() => {
    if (!match || match.status === 'FINISHED') return;
    const poll = window.setInterval(() => {
      iosApi
        .getFriendlyPvpMatch(match.matchId)
        .then((next) => setMatch(next))
        .catch(() => undefined);
    }, 3500);
    return () => window.clearInterval(poll);
  }, [match?.matchId, match?.status]);

  const heroId = loadCafePreferences().heroId || 'an-nhien';

  const handleOpenDuel = async (withBots: boolean) => {
    setBusy(true);
    setNoticeVi(null);
    try {
      let created = await iosApi.createFriendlyPvpMatch({
        formatMode,
        subjectCode,
        gradeLevel: user.gradeBand || 'Lớp 12',
        heroId,
        autoFillBots: withBots,
      });
      if (withBots) {
        created = await iosApi.startFriendlyPvpMatch(created.matchId);
      }
      setMatch(created);
      setQIdx(0);
      setRoundStartMs(Date.now());
      soundEngine.playSuccessChime();
    } catch (err) {
      setNoticeVi(err instanceof Error ? err.message : 'Chưa mở được trận giao hữu.');
    } finally {
      setBusy(false);
    }
  };

  const handleJoinCode = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!joinCode.trim() || busy) return;
    setBusy(true);
    setNoticeVi(null);
    try {
      const joined = await iosApi.joinFriendlyPvpMatch(joinCode.trim().toUpperCase(), {
        heroId,
      });
      setMatch(joined);
      setQIdx(0);
    } catch (err) {
      setNoticeVi(err instanceof Error ? err.message : 'Mã phòng không tồn tại.');
    } finally {
      setBusy(false);
    }
  };

  const handleAnswer = async (opts: {
    selectedIndex?: number;
    tfChoices?: boolean[];
    shortAnswerText?: string;
  }) => {
    if (!match || busy) return;
    setBusy(true);
    setNoticeVi(null);
    try {
      const res = await iosApi.submitFriendlyPvpAnswer(match.matchId, {
        questionIndex: qIdx,
        selectedIndex: opts.selectedIndex,
        tfChoices: opts.tfChoices,
        shortAnswerText: opts.shortAnswerText,
        elapsedMs: Math.max(800, Date.now() - roundStartMs),
      });
      if (res.match) {
        setMatch(res.match);
      } else {
        const refreshed = await iosApi.getFriendlyPvpMatch(match.matchId);
        setMatch(refreshed);
      }
      if (res.gradeNoteVi) {
        setNoticeVi(res.gradeNoteVi);
      }
      if (qIdx + 1 < (match.questions?.length || 0)) {
        setQIdx((i) => i + 1);
        setShortInput('');
        setTfDraft([null, null, null, null]);
        setRoundStartMs(Date.now());
      }
    } catch (err) {
      setNoticeVi(err instanceof Error ? err.message : 'Chưa gửi được đáp án.');
    } finally {
      setBusy(false);
    }
  };

  if (!match) {
    return (
      <section className="card card-green mc-enter" aria-label="Đấu giao hữu kiến thức">
        <div className="row-between" style={{ flexWrap: 'wrap', gap: 8, marginBottom: 10 }}>
          <strong style={{ fontSize: '1.06rem' }}>Đấu giao hữu cùng khối</strong>
          <span className="pill pill-green">Cùng đề · Công bằng</span>
        </div>

        {noticeVi && (
          <div className="notice-banner notice-warn">
            <span>{noticeVi}</span>
          </div>
        )}

        <div style={{ marginBottom: 10 }}>
          <span className="field-label">Môn thi đấu</span>
          <div className="weekday-row">
            {ALL_THPT_SUBJECTS.map((s) => (
              <button
                key={s.code}
                type="button"
                className={`day-chip ${subjectCode === s.code ? 'day-chip-active' : ''}`}
                onClick={() => setSubjectCode(s.code)}
              >
                {s.labelVi}
              </button>
            ))}
          </div>
        </div>

        <div style={{ marginBottom: 12 }}>
          <span className="field-label">Thể thức</span>
          <div className="weekday-row">
            <button
              type="button"
              className={`day-chip ${formatMode === '1v1' ? 'day-chip-active' : ''}`}
              onClick={() => setFormatMode('1v1')}
            >
              1 đấu 1
            </button>
            <button
              type="button"
              className={`day-chip ${formatMode === '2v2' ? 'day-chip-active' : ''}`}
              onClick={() => setFormatMode('2v2')}
            >
              2 đấu 2
            </button>
          </div>
        </div>

        <div style={{ display: 'flex', flexWrap: 'wrap', gap: 8, marginBottom: 12 }}>
          <button
            type="button"
            className="btn btn-primary"
            style={{ flex: 1 }}
            disabled={busy}
            onClick={() => void handleOpenDuel(true)}
          >
            {busy ? 'Đang ghép đề' : 'Đấu tập nhanh'}
          </button>
          <button
            type="button"
            className="btn btn-amber"
            style={{ flex: 1 }}
            disabled={busy}
            onClick={() => void handleOpenDuel(false)}
          >
            Tạo phòng đấu
          </button>
        </div>

        <form onSubmit={handleJoinCode} style={{ display: 'flex', gap: 8 }}>
          <input
            type="text"
            className="input-field"
            placeholder="Nhập mã trận hoặc PIN 6 số..."
            value={joinCode}
            onChange={(e) => setJoinCode(e.target.value)}
          />
          <button type="submit" className="btn btn-secondary btn-compact" disabled={busy}>
            Vào trận
          </button>
        </form>

        <div style={{ marginTop: 14, paddingTop: 12, borderTop: '1px solid var(--border)' }}>
          <strong style={{ display: 'block', marginBottom: 6, fontSize: '0.94rem' }}>
            Đối thủ ngang năng lực ({getSubjectLabelVi(subjectCode)})
          </strong>
          {rivalsLoading ? (
            <p className="muted-sm" style={{ margin: 0 }}>Đang tìm bạn cùng năng lực...</p>
          ) : rivals.length === 0 ? (
            <p className="muted-sm" style={{ margin: 0 }}>
              Chưa có bạn nào cùng môn bật tham gia bảng thi đua. Bạn có thể tạo phòng rồi gửi mã PIN 6 số cho bạn bè.
            </p>
          ) : (
            <div style={{ display: 'grid', gap: 8 }}>
              {rivals.map((rv) => (
                <div
                  key={rv.userId}
                  className="sub-box-soft"
                  style={{
                    marginBottom: 0,
                    display: 'flex',
                    justifyContent: 'space-between',
                    alignItems: 'center',
                    gap: 8,
                  }}
                >
                  <div style={{ minWidth: 0 }}>
                    <strong>{rv.alias}</strong>
                    <div className="muted-sm">
                      {rv.gradeLevel} · {rv.matchLabelVi} · {rv.suggestedGameModeVi}
                    </div>
                  </div>
                  <button
                    type="button"
                    className="btn btn-primary btn-compact"
                    disabled={busy}
                    onClick={() => void handleOpenDuel(false)}
                  >
                    Thách đấu
                  </button>
                </div>
              ))}
            </div>
          )}
        </div>
      </section>
    );
  }

  const curQ = match.questions?.[qIdx];
  const qFmt = (curQ?.questionFormat || '').toUpperCase();

  return (
    <section className="card card-green mc-enter">
      <div className="row-between" style={{ flexWrap: 'wrap', gap: 8, marginBottom: 10 }}>
        <span className="pill pill-green">
          Mã trận: {match.matchCode} · {getSubjectLabelVi(match.subjectCode)} ·{' '}
          {qFmt.includes('TRUE_FALSE')
            ? 'Đúng / Sai 4 ý'
            : qFmt.includes('SHORT')
              ? 'Điền đáp số'
              : 'Chọn 1 đáp án'}
        </span>
        <button
          type="button"
          className="btn btn-ghost btn-compact"
          onClick={() => setMatch(null)}
        >
          Thoát phòng
        </button>
      </div>

      <div className="grid-2" style={{ marginBottom: 12 }}>
        <div className="sub-box-soft" style={{ marginBottom: 0 }}>
          <strong>{match.teamAlpha.labelVi}</strong>
          <div style={{ fontSize: '1.2rem', fontWeight: 800, color: 'var(--green-main)' }}>
            {match.teamAlpha.totalScore} điểm ({match.teamAlpha.correctCount} đúng)
          </div>
          <div style={{ fontSize: '0.8rem', color: 'var(--ink-muted)' }}>
            {match.teamAlpha.members.map((m) => m.alias).join(', ') || 'Đang chờ bạn vào'}
          </div>
        </div>

        <div className="sub-box-soft" style={{ marginBottom: 0 }}>
          <strong>{match.teamOmega.labelVi}</strong>
          <div style={{ fontSize: '1.2rem', fontWeight: 800, color: 'var(--amber-main)' }}>
            {match.teamOmega.totalScore} điểm ({match.teamOmega.correctCount} đúng)
          </div>
          <div style={{ fontSize: '0.8rem', color: 'var(--ink-muted)' }}>
            {match.teamOmega.members.map((m) => m.alias).join(', ') || 'Đang chờ đối thủ'}
          </div>
        </div>
      </div>

      {noticeVi && (
        <div className="notice-banner notice-ok">
          <span>{noticeVi}</span>
        </div>
      )}

      {match.status === 'LOBBY' && (
        <div className="sub-box-soft" style={{ textAlign: 'center' }}>
          <p style={{ margin: '0 0 10px 0' }}>
            Gửi mã <strong>{match.matchCode}</strong> cho bạn bè cùng vào rồi bắt đầu.
          </p>
          <button
            type="button"
            className="btn btn-primary"
            disabled={busy}
            onClick={async () => {
              setBusy(true);
              try {
                const started = await iosApi.startFriendlyPvpMatch(match.matchId);
                setMatch(started);
                setRoundStartMs(Date.now());
              } catch (err) {
                setNoticeVi(err instanceof Error ? err.message : 'Chưa thể bắt đầu trận.');
              } finally {
                setBusy(false);
              }
            }}
          >
            Bắt đầu trận
          </button>
        </div>
      )}

      {match.status === 'IN_PROGRESS' && curQ && (
        <div className="sub-box">
          <div className="row-between" style={{ marginBottom: 8 }}>
            <span className="pill pill-amber">
              Hiệp {qIdx + 1}/{match.questions.length}
            </span>
            <span style={{ fontSize: '0.82rem', color: 'var(--ink-muted)' }}>
              {curQ.topicTitleVi}
            </span>
          </div>
          <div style={{ fontWeight: 700, fontSize: '1.02rem', lineHeight: 1.5, marginBottom: 12 }}>
            <MathText text={curQ.stem} />
          </div>

          {qFmt.includes('TRUE_FALSE') ? (
            <div style={{ display: 'grid', gap: 8 }}>
              {(curQ.statements || []).slice(0, 4).map((st, idx) => (
                <div key={idx} className="sub-box-soft" style={{ marginBottom: 0 }}>
                  <div style={{ marginBottom: 6 }}>
                    <strong>{['a', 'b', 'c', 'd'][idx]})</strong>{' '}
                    <MathText text={st.textVi || st.text || ''} />
                  </div>
                  <div className="grid-2">
                    <button
                      type="button"
                      className={`btn btn-compact ${tfDraft[idx] === true ? 'btn-primary' : 'btn-secondary'}`}
                      onClick={() => {
                        const cp = [...tfDraft];
                        cp[idx] = true;
                        setTfDraft(cp);
                      }}
                    >
                      Đúng
                    </button>
                    <button
                      type="button"
                      className={`btn btn-compact ${tfDraft[idx] === false ? 'btn-amber' : 'btn-secondary'}`}
                      onClick={() => {
                        const cp = [...tfDraft];
                        cp[idx] = false;
                        setTfDraft(cp);
                      }}
                    >
                      Sai
                    </button>
                  </div>
                </div>
              ))}
              <button
                type="button"
                className="btn btn-primary btn-full"
                disabled={busy || tfDraft.some((v) => v === null)}
                onClick={() => void handleAnswer({ tfChoices: tfDraft.map((v) => Boolean(v)) })}
              >
                Chốt đáp án
              </button>
            </div>
          ) : qFmt.includes('SHORT') ? (
            <div style={{ display: 'flex', gap: 8 }}>
              <input
                type="text"
                className="input-field"
                value={shortInput}
                onChange={(e) => setShortInput(e.target.value)}
                placeholder="Nhập đáp số..."
              />
              <button
                type="button"
                className="btn btn-primary btn-compact"
                disabled={busy || !shortInput.trim()}
                onClick={() => void handleAnswer({ shortAnswerText: shortInput.trim() })}
              >
                Gửi đáp số
              </button>
            </div>
          ) : (
            <div style={{ display: 'grid', gap: 8 }}>
              {(curQ.options || []).map((opt, idx) => (
                <button
                  key={idx}
                  type="button"
                  className="option-btn"
                  disabled={busy}
                  onClick={() => void handleAnswer({ selectedIndex: idx })}
                >
                  <span className="option-badge">{['A', 'B', 'C', 'D'][idx]}</span>
                  <span>
                    <MathText text={opt} />
                  </span>
                </button>
              ))}
            </div>
          )}
        </div>
      )}

      {match.status === 'FINISHED' && (
        <div className="sub-box-amber" style={{ textAlign: 'center' }}>
          <strong style={{ fontSize: '1.12rem', display: 'block', marginBottom: 6 }}>
            Trận giao hữu kết thúc
          </strong>
          <div style={{ marginBottom: 12 }}>
            Tỉ số: <strong>{match.teamAlpha.totalScore}</strong> –{' '}
            <strong>{match.teamOmega.totalScore}</strong>
          </div>
          <button type="button" className="btn btn-primary" onClick={() => setMatch(null)}>
            Đấu trận mới
          </button>
        </div>
      )}
    </section>
  );
};
