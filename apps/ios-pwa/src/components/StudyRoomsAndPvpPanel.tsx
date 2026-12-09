import React, { useEffect, useState } from 'react';
import { FriendlyPvpMatchWire, StudyRoomLiveState, iosApi } from '../lib/apiClient';
import { ALL_THPT_SUBJECTS, getSubjectLabelVi, loadCafePreferences } from '../lib/catalog';
import { soundEngine } from '../lib/soundEngine';
import { StudentUser } from '../types';
import { AvatarBadgeView } from './AvatarBadgeView';
import { MathText } from './MathText';

interface StudyRoomsPanelProps {
  user: StudentUser;
}

export const StudyRoomsPanel: React.FC<StudyRoomsPanelProps> = ({ user }) => {
  const [rooms, setRooms] = useState<StudyRoomLiveState[]>([]);
  const [activeRoom, setActiveRoom] = useState<StudyRoomLiveState | null>(null);
  const [loading, setLoading] = useState(false);
  const [busy, setBusy] = useState(false);
  const [noticeVi, setNoticeVi] = useState<string | null>(null);

  const [filterSubject, setFilterSubject] = useState<string>('');
  const [joinCodeInput, setJoinCodeInput] = useState('');
  const [newRoomTitle, setNewRoomTitle] = useState(`Bàn học ${user.alias}`);
  const [newRoomSubject, setNewRoomSubject] = useState(user.selectedSubjects?.[0] || 'TOAN');
  const [newRoomVisibility, setNewRoomVisibility] = useState<'public' | 'invite_only'>('public');
  const [newRoomAi, setNewRoomAi] = useState(true);
  const [statusNote, setStatusNote] = useState('Đang giải bài tập');

  const refreshPublicRooms = async (subj = filterSubject) => {
    setLoading(true);
    try {
      const list = await iosApi.listPublicStudyRooms({
        subjectCode: subj || undefined,
      });
      setRooms(list);
    } catch (err) {
      setNoticeVi(err instanceof Error ? err.message : 'Chưa tải được danh sách phòng học.');
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    void refreshPublicRooms();
  }, [filterSubject]);

  useEffect(() => {
    if (!activeRoom) return;
    const hb = window.setInterval(() => {
      iosApi
        .heartbeatStudyRoom(activeRoom.roomId, statusNote)
        .then((updated) => setActiveRoom(updated))
        .catch(() => undefined);
    }, 25000);
    return () => window.clearInterval(hb);
  }, [activeRoom?.roomId, statusNote]);

  const handleCreateRoom = async (e: React.FormEvent) => {
    e.preventDefault();
    if (busy || !newRoomTitle.trim()) return;
    setBusy(true);
    setNoticeVi(null);
    try {
      const created = await iosApi.createStudyRoom({
        title: newRoomTitle.trim(),
        subjectCode: newRoomSubject,
        gradeLevel: user.gradeBand || 'Lớp 12',
        visibility: newRoomVisibility,
        maxMembers: 4,
        aiCompanionEnabled: newRoomAi,
      });
      soundEngine.playSuccessChime();
      setActiveRoom(created);
    } catch (err) {
      setNoticeVi(err instanceof Error ? err.message : 'Chưa tạo được phòng học.');
    } finally {
      setBusy(false);
    }
  };

  const handleAiMatch = async () => {
    setBusy(true);
    setNoticeVi(null);
    try {
      const matched = await iosApi.aiMatchStudyRooms({
        subjectCode: filterSubject || user.selectedSubjects?.[0] || 'TOAN',
        gradeLevel: user.gradeBand || 'Lớp 12',
      });
      if (matched.rooms.length > 0) {
        setRooms(matched.rooms);
        setNoticeVi(`Tìm thấy ${matched.rooms.length} phòng hợp môn học của bạn.`);
      } else {
        setNoticeVi('Hiện chưa có phòng công khai trùng môn — bạn mở phòng mới để rủ bạn vào nhé!');
      }
    } catch (err) {
      setNoticeVi(err instanceof Error ? err.message : 'Chưa tìm được phòng gợi ý.');
    } finally {
      setBusy(false);
    }
  };

  const handleJoinByCodeOrToken = async (e: React.FormEvent) => {
    e.preventDefault();
    const raw = joinCodeInput.trim();
    if (!raw || busy) return;
    setBusy(true);
    setNoticeVi(null);
    try {
      let joined: StudyRoomLiveState;
      if (raw.length > 12) {
        joined = await iosApi.redeemStudyRoomInvite(raw);
      } else {
        const found = rooms.find((r) => r.roomCode.toUpperCase() === raw.toUpperCase());
        joined = await iosApi.joinStudyRoom(found ? found.roomId : raw, {
          roomCode: raw.toUpperCase(),
        });
      }
      soundEngine.playSuccessChime();
      setActiveRoom(joined);
      setJoinCodeInput('');
    } catch (err) {
      setNoticeVi(err instanceof Error ? err.message : 'Mã phòng chưa đúng hoặc phòng đã đóng.');
    } finally {
      setBusy(false);
    }
  };

  if (activeRoom) {
    const meMember = activeRoom.members.find((m) => m.isSelf);
    return (
      <section className="card card-green mc-enter" aria-label="Phòng học chung đang mở">
        <div className="row-between" style={{ flexWrap: 'wrap', gap: 8, marginBottom: 10 }}>
          <div>
            <span className="pill pill-green">
              Mã phòng: {activeRoom.roomCode} · {getSubjectLabelVi(activeRoom.subjectCode)}
            </span>
            <h3 style={{ margin: '6px 0 0 0', fontSize: '1.12rem' }}>{activeRoom.title}</h3>
          </div>
          <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
            <button
              type="button"
              className="btn btn-secondary btn-compact"
              onClick={async () => {
                try {
                  const inv = await iosApi.createStudyRoomInvite(activeRoom.roomId);
                  if (navigator.clipboard) {
                    await navigator.clipboard.writeText(inv.inviteToken || activeRoom.roomCode);
                  }
                  setNoticeVi(`Đã chép mã mời phòng: ${activeRoom.roomCode}`);
                } catch {
                  setNoticeVi(`Mã phòng của bạn: ${activeRoom.roomCode}`);
                }
              }}
            >
              Chép mã mời
            </button>
            <button
              type="button"
              className="btn btn-ghost btn-compact"
              onClick={async () => {
                await iosApi.leaveStudyRoom(activeRoom.roomId).catch(() => undefined);
                setActiveRoom(null);
                void refreshPublicRooms();
              }}
            >
              Rời phòng (Không trừ điểm)
            </button>
          </div>
        </div>

        {noticeVi && (
          <div className="notice-banner notice-ok">
            <span>{noticeVi}</span>
          </div>
        )}

        <div className="grid-2" style={{ marginBottom: 12 }}>
          {activeRoom.members.map((m) => (
            <div
              key={m.userId}
              className="sub-box-soft"
              style={{
                display: 'flex',
                alignItems: 'center',
                gap: 10,
                marginBottom: 0,
              }}
            >
              <AvatarBadgeView avatarId={m.avatarId} size={42} />
              <div style={{ minWidth: 0, flex: 1 }}>
                <div style={{ fontWeight: 800, fontSize: '0.93rem' }}>
                  {m.alias} {m.isHost ? '(Chủ phòng)' : ''}
                </div>
                <div style={{ fontSize: '0.8rem', color: 'var(--ink-muted)' }}>
                  {m.statusNote} · {m.micEnabled ? 'Đang bật mic' : 'Mic tắt'} ·{' '}
                  {m.camEnabled ? 'Đang bật cam' : 'Cam tắt'}
                </div>
              </div>
            </div>
          ))}

          {activeRoom.aiCompanionEnabled && (
            <div
              className="sub-box-soft"
              style={{
                display: 'flex',
                alignItems: 'center',
                gap: 10,
                marginBottom: 0,
                borderColor: 'var(--green-main)',
              }}
            >
              <AvatarBadgeView avatarId="avatar_cu_meo" size={42} ringColorHex="#126F73" />
              <div>
                <div style={{ display: 'flex', alignItems: 'center', gap: 6 }}>
                  <strong style={{ fontSize: '0.93rem' }}>Bạn đồng hành học tập</strong>
                  <span className="pill pill-green">AI</span>
                </div>
                <div style={{ fontSize: '0.8rem', color: 'var(--ink-muted)' }}>
                  Đồng hành giữ nhịp học · Không giám sát cá nhân
                </div>
              </div>
            </div>
          )}
        </div>

        <div className="sub-box-soft">
          <div className="row-between" style={{ flexWrap: 'wrap', gap: 8 }}>
            <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
              <button
                type="button"
                className={`btn btn-compact ${meMember?.micEnabled ? 'btn-amber' : 'btn-secondary'}`}
                onClick={async () => {
                  const updated = await iosApi.updateStudyRoomMedia(activeRoom.roomId, {
                    micEnabled: !meMember?.micEnabled,
                  });
                  setActiveRoom(updated);
                }}
              >
                {meMember?.micEnabled ? 'Tắt Mic' : 'Bật Mic (Mặc định tắt)'}
              </button>
              <button
                type="button"
                className={`btn btn-compact ${meMember?.camEnabled ? 'btn-amber' : 'btn-secondary'}`}
                onClick={async () => {
                  const updated = await iosApi.updateStudyRoomMedia(activeRoom.roomId, {
                    camEnabled: !meMember?.camEnabled,
                  });
                  setActiveRoom(updated);
                }}
              >
                {meMember?.camEnabled ? 'Tắt Camera' : 'Bật Camera (Mặc định tắt)'}
              </button>
            </div>
            <div style={{ display: 'flex', gap: 6, flex: 1, minWidth: 220 }}>
              <input
                type="text"
                className="input-field"
                value={statusNote}
                onChange={(e) => setStatusNote(e.target.value)}
                placeholder="Trạng thái: Đang làm đề Toán..."
                maxLength={60}
              />
              <button
                type="button"
                className="btn btn-primary btn-compact"
                onClick={async () => {
                  const updated = await iosApi.updateStudyRoomMedia(activeRoom.roomId, {
                    statusNote,
                  });
                  setActiveRoom(updated);
                }}
              >
                Cập nhật
              </button>
            </div>
          </div>
        </div>
      </section>
    );
  }

  return (
    <div style={{ display: 'grid', gap: 12 }}>
      {noticeVi && (
        <div className="notice-banner notice-ok">
          <span>{noticeVi}</span>
        </div>
      )}

      <section className="card card-green">
        <div className="row-between" style={{ flexWrap: 'wrap', gap: 8, marginBottom: 10 }}>
          <div>
            <strong style={{ fontSize: '1.05rem' }}>Phòng học cùng bạn bè &amp; Bạn đồng hành AI</strong>
            <div style={{ fontSize: '0.83rem', color: 'var(--ink-muted)' }}>
              Mic và Camera luôn tắt mặc định · Rời phòng tự do không trừ điểm
            </div>
          </div>
          <button
            type="button"
            className="btn btn-amber btn-compact"
            disabled={busy}
            onClick={handleAiMatch}
          >
            Tìm nhóm hợp môn
          </button>
        </div>

        <form
          onSubmit={handleJoinByCodeOrToken}
          style={{ display: 'flex', gap: 8, marginBottom: 12, flexWrap: 'wrap' }}
        >
          <input
            type="text"
            className="input-field"
            style={{ flex: 1, minWidth: 180 }}
            placeholder="Nhập mã phòng bạn bè gửi..."
            value={joinCodeInput}
            onChange={(e) => setJoinCodeInput(e.target.value)}
          />
          <button type="submit" className="btn btn-secondary btn-compact" disabled={busy}>
            Vào bằng mã
          </button>
        </form>

        <div className="weekday-row" style={{ marginBottom: 10 }}>
          <button
            type="button"
            className={`day-chip ${filterSubject === '' ? 'day-chip-active' : ''}`}
            onClick={() => setFilterSubject('')}
          >
            Tất cả môn
          </button>
          {ALL_THPT_SUBJECTS.map((s) => (
            <button
              key={s.code}
              type="button"
              className={`day-chip ${filterSubject === s.code ? 'day-chip-active' : ''}`}
              onClick={() => setFilterSubject(s.code)}
            >
              {s.shortVi}
            </button>
          ))}
        </div>

        {loading ? (
          <div className="skeleton-box" style={{ height: 90 }} />
        ) : rooms.length === 0 ? (
          <div className="sub-box-soft" style={{ fontSize: '0.88rem', color: 'var(--ink-muted)' }}>
            Chưa có phòng công khai nào đang mở ở môn này. Bạn mở bàn học mới ngay bên dưới nhé!
          </div>
        ) : (
          <div style={{ display: 'grid', gap: 8 }}>
            {rooms.map((rm) => (
              <div key={rm.roomId} className="sub-box-soft" style={{ marginBottom: 0 }}>
                <div className="row-between" style={{ flexWrap: 'wrap', gap: 8 }}>
                  <div>
                    <strong>{rm.title}</strong>
                    <div style={{ fontSize: '0.82rem', color: 'var(--ink-muted)' }}>
                      {getSubjectLabelVi(rm.subjectCode)} · {rm.gradeLevel} · {rm.memberCount}/
                      {rm.maxMembers} bạn · Chủ phòng: {rm.hostAlias}
                      {rm.aiCompanionEnabled ? ' · Có AI đồng hành' : ''}
                    </div>
                  </div>
                  <button
                    type="button"
                    className="btn btn-primary btn-compact"
                    disabled={busy}
                    onClick={async () => {
                      setBusy(true);
                      try {
                        const joined = await iosApi.joinStudyRoom(rm.roomId);
                        setActiveRoom(joined);
                      } catch (err) {
                        setNoticeVi(
                          err instanceof Error ? err.message : 'Chưa vào được phòng học.'
                        );
                      } finally {
                        setBusy(false);
                      }
                    }}
                  >
                    Ngồi chung bàn
                  </button>
                </div>
              </div>
            ))}
          </div>
        )}
      </section>

      <section className="card">
        <h3 className="section-heading">Mở bàn học mới</h3>
        <form onSubmit={handleCreateRoom} style={{ display: 'grid', gap: 10 }}>
          <input
            type="text"
            className="input-field"
            value={newRoomTitle}
            onChange={(e) => setNewRoomTitle(e.target.value)}
            placeholder="Tên bàn học (VD: Ôn đề Toán tối nay)"
            maxLength={70}
          />
          <div className="weekday-row">
            {ALL_THPT_SUBJECTS.map((s) => (
              <button
                key={s.code}
                type="button"
                className={`day-chip ${newRoomSubject === s.code ? 'day-chip-active' : ''}`}
                onClick={() => setNewRoomSubject(s.code)}
              >
                {s.labelVi}
              </button>
            ))}
          </div>
          <div className="row-between" style={{ flexWrap: 'wrap', gap: 8 }}>
            <div className="weekday-row">
              <button
                type="button"
                className={`day-chip ${newRoomVisibility === 'public' ? 'day-chip-active' : ''}`}
                onClick={() => setNewRoomVisibility('public')}
              >
                Công khai
              </button>
              <button
                type="button"
                className={`day-chip ${
                  newRoomVisibility === 'invite_only' ? 'day-chip-active' : ''
                }`}
                onClick={() => setNewRoomVisibility('invite_only')}
              >
                Chỉ người có mã
              </button>
            </div>
            <label style={{ display: 'inline-flex', alignItems: 'center', gap: 6, fontSize: '0.88rem' }}>
              <input
                type="checkbox"
                checked={newRoomAi}
                onChange={(e) => setNewRoomAi(e.target.checked)}
              />
              <span>Có Bạn đồng hành AI</span>
            </label>
          </div>
          <button type="submit" className="btn btn-primary btn-full" disabled={busy}>
            {busy ? 'Đang mở phòng...' : 'Tạo phòng học ngay'}
          </button>
        </form>
      </section>
    </div>
  );
};

export const FriendlyPvpPanel: React.FC<{ user: StudentUser }> = ({ user }) => {
  const [subjectCode, setSubjectCode] = useState(user.selectedSubjects?.[0] || 'TOAN');
  const [formatMode, setFormatMode] = useState<'1v1' | '2v2'>('1v1');
  const [joinCode, setJoinCode] = useState('');
  const [match, setMatch] = useState<FriendlyPvpMatchWire | null>(null);
  const [qIdx, setQIdx] = useState(0);
  const [shortInput, setShortInput] = useState('');
  const [tfDraft, setTfDraft] = useState<boolean[]>([true, true, true, true]);
  const [busy, setBusy] = useState(false);
  const [noticeVi, setNoticeVi] = useState<string | null>(null);
  const [roundStartMs, setRoundStartMs] = useState<number>(Date.now());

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
      setNoticeVi(err instanceof Error ? err.message : 'Mã phòng giao hữu không tồn tại.');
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
        setTfDraft([true, true, true, true]);
        setRoundStartMs(Date.now());
      }
    } catch (err) {
      setNoticeVi(err instanceof Error ? err.message : 'Chưa gửi được đáp án hiệp này.');
    } finally {
      setBusy(false);
    }
  };

  if (!match) {
    return (
      <section className="card card-green mc-enter" aria-label="Đấu giao hữu kiến thức">
        <div className="row-between" style={{ flexWrap: 'wrap', gap: 8, marginBottom: 8 }}>
          <div>
            <strong style={{ fontSize: '1.06rem' }}>Đấu Giao Hữu Cùng Chương Trình</strong>
            <div style={{ fontSize: '0.83rem', color: 'var(--ink-muted)' }}>
              Thi đua tự nguyện cùng đề &amp; cùng khối · Không tính giờ dậy vào điểm thi đấu
            </div>
          </div>
          <span className="pill pill-green">Giao hữu công bằng</span>
        </div>

        {noticeVi && (
          <div className="notice-banner notice-warn">
            <span>{noticeVi}</span>
          </div>
        )}

        <div style={{ marginBottom: 10 }}>
          <span className="field-label">Chọn môn thi đấu</span>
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
              Đối kháng 1 đấu 1
            </button>
            <button
              type="button"
              className={`day-chip ${formatMode === '2v2' ? 'day-chip-active' : ''}`}
              onClick={() => setFormatMode('2v2')}
            >
              Đồng đội 2 đấu 2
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
            {busy ? 'Đang ghép đề...' : 'Đấu nhanh với máy tập luyện'}
          </button>
          <button
            type="button"
            className="btn btn-amber"
            style={{ flex: 1 }}
            disabled={busy}
            onClick={() => void handleOpenDuel(false)}
          >
            Tạo mã phòng mời bạn bè
          </button>
        </div>

        <form onSubmit={handleJoinCode} style={{ display: 'flex', gap: 8 }}>
          <input
            type="text"
            className="input-field"
            placeholder="Nhập mã trận bạn gửi (VD: PVP-8F2A)"
            value={joinCode}
            onChange={(e) => setJoinCode(e.target.value)}
          />
          <button type="submit" className="btn btn-secondary btn-compact" disabled={busy}>
            Vào trận
          </button>
        </form>
      </section>
    );
  }

  const curQ = match.questions?.[qIdx];
  const qFmt = (curQ?.questionFormat || '').toUpperCase();

  return (
    <section className="card card-green mc-enter">
      <div className="row-between" style={{ flexWrap: 'wrap', gap: 8, marginBottom: 10 }}>
        <span className="pill pill-green">
          Mã trận: {match.matchCode} · {getSubjectLabelVi(match.subjectCode)} ({match.formatMode})
        </span>
        <button
          type="button"
          className="btn btn-ghost btn-compact"
          onClick={() => setMatch(null)}
        >
          Thoát phòng đấu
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
            Gửi mã <strong>{match.matchCode}</strong> cho bạn bè cùng vào, sau đó bấm Bắt đầu phát đề!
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
            Bắt đầu phát đề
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
                      className={`btn btn-compact ${tfDraft[idx] ? 'btn-primary' : 'btn-secondary'}`}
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
                      className={`btn btn-compact ${!tfDraft[idx] ? 'btn-amber' : 'btn-secondary'}`}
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
                disabled={busy}
                onClick={() => void handleAnswer({ tfChoices: tfDraft })}
              >
                Chốt 4 mệnh đề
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
                    <MathText text={opt.replace(/^[A-D][.:)]\s*/i, '')} />
                  </span>
                </button>
              ))}
            </div>
          )}
        </div>
      )}

      {match.status === 'FINISHED' && (
        <div className="sub-box-amber" style={{ textAlign: 'center' }}>
          <strong style={{ fontSize: '1.14rem' }}>
            Kết thúc trận giao hữu ·{' '}
            {match.winnerTeam === 'ALPHA'
              ? 'Đội Alpha chiến thắng!'
              : match.winnerTeam === 'OMEGA'
                ? 'Đội Omega chiến thắng!'
                : 'Hai đội hòa điểm!'}
          </strong>
          <div style={{ marginTop: 10 }}>
            <button
              type="button"
              className="btn btn-primary btn-compact"
              onClick={() => setMatch(null)}
            >
              Đấu ván mới
            </button>
          </div>
        </div>
      )}
    </section>
  );
};
