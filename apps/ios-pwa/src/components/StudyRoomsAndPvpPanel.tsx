import React, { useEffect, useMemo, useState } from 'react';
import { FriendlyPvpMatchWire, StudyRoomLiveState, iosApi } from '../lib/apiClient';
import {
  ALL_THPT_SUBJECTS,
  GRADE_LEVELS_VI,
  getSubjectLabelVi,
  loadCafePreferences,
} from '../lib/catalog';
import { soundEngine } from '../lib/soundEngine';
import { CommunityStudentCard, StudentUser } from '../types';
import { AvatarBadgeView, MindClockAiAvatar } from './AvatarBadgeView';
import { MathText } from './MathText';

interface StudyRoomsPanelProps {
  user: StudentUser;
  initialJoinRoomCode?: string;
  onOpenCafeChannel?: (channelId: string) => void;
}

const ROOM_CAPACITIES = [2, 4, 6, 8];

export const StudyRoomsPanel: React.FC<StudyRoomsPanelProps> = ({
  user,
  initialJoinRoomCode,
  onOpenCafeChannel,
}) => {
  const [rooms, setRooms] = useState<StudyRoomLiveState[]>([]);
  const [activeRoom, setActiveRoom] = useState<StudyRoomLiveState | null>(null);
  const [loading, setLoading] = useState(false);
  const [busy, setBusy] = useState(false);
  const [noticeVi, setNoticeVi] = useState<string | null>(null);

  const [filterSubject, setFilterSubject] = useState<string>('');
  const [filterGrade, setFilterGrade] = useState<string>('');
  const [onlyHasSeats, setOnlyHasSeats] = useState<boolean>(false);
  const [searchKeyword, setSearchKeyword] = useState<string>('');

  const [joinCodeInput, setJoinCodeInput] = useState('');
  const [newRoomTitle, setNewRoomTitle] = useState(`Bàn học ${user.alias}`);
  const [newRoomSubject, setNewRoomSubject] = useState(user.selectedSubjects?.[0] || 'TOAN');
  const [newRoomCapacity, setNewRoomCapacity] = useState<number>(4);
  const [newRoomVisibility, setNewRoomVisibility] = useState<'public' | 'invite_only'>('public');
  const [newRoomAi, setNewRoomAi] = useState(true);
  const [statusNote, setStatusNote] = useState('Đang giải bài tập');
  const [roomTimerSec, setRoomTimerSec] = useState<number>(25 * 60);
  const [roomTimerRunning, setRoomTimerRunning] = useState<boolean>(false);
  const [roomChatInput, setRoomChatInput] = useState<string>('');
  const [roomMessages, setRoomMessages] = useState<
    Array<{ id: string; alias: string; text: string; timeLabel: string }>
  >([]);

  const [inspectedPeer, setInspectedPeer] = useState<CommunityStudentCard | null>(null);

  useEffect(() => {
    if (!activeRoom) return;
    setRoomMessages((prev) => {
      const seen = new Set(prev.map((m) => `${m.alias}:${m.text}`));
      const appended = activeRoom.members
        .filter((m) => Boolean(m.statusNote && m.statusNote.trim()))
        .filter((m) => !seen.has(`${m.alias}:${m.statusNote.trim()}`))
        .map((m) => ({
          id: `sync_${m.userId}_${m.statusNote.slice(0, 12)}`,
          alias: m.alias,
          text: m.statusNote.trim(),
          timeLabel: 'Vừa cập nhật',
        }));
      return appended.length > 0 ? [...prev, ...appended] : prev;
    });
  }, [activeRoom]);

  useEffect(() => {
    if (!activeRoom) return;
    const poll = window.setInterval(() => {
      void iosApi
        .listPublicStudyRooms({ subjectCode: activeRoom.subjectCode })
        .then((list) => {
          const fresh = list.find((r) => r.roomId === activeRoom.roomId);
          if (fresh) setActiveRoom(fresh);
        })
        .catch(() => undefined);
    }, 12000);
    return () => window.clearInterval(poll);
  }, [activeRoom?.roomId, activeRoom?.subjectCode]);

  useEffect(() => {
    if (!roomTimerRunning || !activeRoom) return;
    const t = window.setInterval(() => {
      setRoomTimerSec((prev) => {
        if (prev <= 1) {
          setRoomTimerRunning(false);
          soundEngine.playRewardChime('streak');
          setNoticeVi('Hoàn thành trọn 1 ca tập trung cùng bàn học!');
          return 0;
        }
        return prev - 1;
      });
    }, 1000);
    return () => window.clearInterval(t);
  }, [roomTimerRunning, activeRoom?.roomId]);

  useEffect(() => {
    if (!initialJoinRoomCode) return;
    setJoinCodeInput(initialJoinRoomCode);
  }, [initialJoinRoomCode]);

  const refreshPublicRooms = async (subj = filterSubject, grade = filterGrade) => {
    setLoading(true);
    try {
      const list = await iosApi.listPublicStudyRooms({
        subjectCode: subj || undefined,
        gradeLevel: grade || undefined,
      });
      setRooms(list);
    } catch (err) {
      setNoticeVi(err instanceof Error ? err.message : 'Chưa tải được danh sách phòng học.');
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    void refreshPublicRooms(filterSubject, filterGrade);
  }, [filterSubject, filterGrade]);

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

  const filteredRooms = useMemo(() => {
    const kw = searchKeyword.trim().toLowerCase();
    return rooms.filter((rm) => {
      if (onlyHasSeats && rm.memberCount >= rm.maxMembers) return false;
      if (!kw) return true;
      return (
        rm.title.toLowerCase().includes(kw) ||
        rm.roomCode.toLowerCase().includes(kw) ||
        rm.hostAlias.toLowerCase().includes(kw)
      );
    });
  }, [rooms, onlyHasSeats, searchKeyword]);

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
        maxMembers: newRoomCapacity,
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
        gradeLevel: filterGrade || user.gradeBand || 'Lớp 12',
      });
      if (matched.rooms.length > 0) {
        setRooms(matched.rooms);
        setNoticeVi(`Tìm thấy ${matched.rooms.length} phòng hợp môn của bạn.`);
      } else {
        setNoticeVi('Chưa có phòng công khai trùng môn — bạn mở bàn học mới bên dưới nhé.');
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
      setNoticeVi(err instanceof Error ? err.message : 'Mã phòng chưa đúng hoặc đã đóng.');
    } finally {
      setBusy(false);
    }
  };

  if (activeRoom) {
    const meMember = activeRoom.members.find((m) => m.isSelf);
    const amHost = Boolean(meMember?.isHost || activeRoom.ownerUserId === user.userId);

    return (
      <section className="card card-green mc-enter" aria-label="Phòng học chung đang mở">
        <div className="row-between" style={{ flexWrap: 'wrap', gap: 8, marginBottom: 10 }}>
          <div>
            <span className="pill pill-green">
              Mã: {activeRoom.roomCode} · {getSubjectLabelVi(activeRoom.subjectCode)} ·{' '}
              {activeRoom.members.length}/{activeRoom.maxMembers} bạn
            </span>
            <h3 style={{ margin: '6px 0 0 0', fontSize: '1.12rem' }}>{activeRoom.title}</h3>
          </div>
          <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
            {onOpenCafeChannel && (
              <button
                type="button"
                className="btn btn-amber btn-compact"
                onClick={() => onOpenCafeChannel(`room_${activeRoom.roomCode}`)}
              >
                Vào Quán Cafe
              </button>
            )}
            <button
              type="button"
              className="btn btn-secondary btn-compact"
              onClick={async () => {
                try {
                  const inv = await iosApi.createStudyRoomInvite(activeRoom.roomId);
                  const inviteUrl = `${window.location.origin}/?room=${encodeURIComponent(activeRoom.roomCode)}`;
                  if (typeof navigator !== 'undefined' && navigator.share) {
                    await navigator.share({
                      title: `Mời vào phòng học ${activeRoom.title}`,
                      text: `Vào bàn học ${getSubjectLabelVi(activeRoom.subjectCode)} cùng mình (Mã: ${activeRoom.roomCode})`,
                      url: inviteUrl,
                    });
                    setNoticeVi(`Đã mở bảng chia sẻ mã phòng: ${activeRoom.roomCode}`);
                    return;
                  }
                  if (navigator.clipboard) {
                    await navigator.clipboard.writeText(inv.inviteToken || activeRoom.roomCode);
                  }
                  setNoticeVi(`Đã chép mã phòng: ${activeRoom.roomCode}`);
                } catch {
                  setNoticeVi(`Mã phòng: ${activeRoom.roomCode}`);
                }
              }}
            >
              Mời bạn học
            </button>
            {amHost && (
              <button
                type="button"
                className="btn btn-ghost btn-compact"
                style={{ color: 'var(--danger-main)' }}
                onClick={async () => {
                  await iosApi
                    .deleteStudyRoom(activeRoom.roomId)
                    .catch(() => iosApi.closeStudyRoom(activeRoom.roomId));
                  setActiveRoom(null);
                  setInspectedPeer(null);
                  void refreshPublicRooms();
                }}
              >
                Xóa phòng
              </button>
            )}
            <button
              type="button"
              className="btn btn-ghost btn-compact"
              onClick={async () => {
                await iosApi.leaveStudyRoom(activeRoom.roomId).catch(() => undefined);
                setActiveRoom(null);
                setInspectedPeer(null);
                void refreshPublicRooms();
              }}
            >
              Rời phòng
            </button>
          </div>
        </div>

        {noticeVi && (
          <div className="notice-banner notice-ok">
            <span>{noticeVi}</span>
          </div>
        )}

        {/* Lưới bàn học nền đêm ấm #1C2944 khớp MeetStudyRoomGrid của App Android */}
        <div className="meet-room-grid" style={{ marginBottom: 12 }}>
          {activeRoom.members.map((m) => (
            <div key={m.userId} className="meet-tile-night">
              <div className="row-between" style={{ alignItems: 'flex-start' }}>
                <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
                  <AvatarBadgeView
                    avatarId={m.avatarId}
                    size={46}
                    ringColorHex={m.isHost ? '#F4B95F' : '#28B5AE'}
                  />
                  <div>
                    <div style={{ fontWeight: 800, fontSize: '0.94rem' }}>
                      {m.alias} {m.isHost ? '· Chủ phòng' : ''}
                    </div>
                    <div style={{ fontSize: '0.79rem', color: '#B4C0D8', marginTop: 2 }}>
                      {m.statusNote}
                    </div>
                  </div>
                </div>
              </div>

              <div className="row-between" style={{ flexWrap: 'wrap', gap: 6 }}>
                <div style={{ fontSize: '0.76rem', color: '#CBD5E8' }}>
                  {m.micEnabled ? 'Mic bật' : 'Mic tắt'} · {m.camEnabled ? 'Cam bật' : 'Cam tắt'}
                </div>
                <div style={{ display: 'flex', gap: 4 }}>
                  {!m.isSelf && (
                    <button
                      type="button"
                      className="btn btn-secondary btn-compact"
                      style={{ minHeight: 30, padding: '2px 8px', fontSize: '0.76rem' }}
                      onClick={async () => {
                        const prof = await iosApi
                          .fetchPublicProfile(m.userId)
                          .catch(() => ({
                            userId: m.userId,
                            alias: m.alias,
                            avatarId: m.avatarId || 'avatar_sunrise',
                            gradeLevel: activeRoom.gradeLevel,
                            studyLevel: 'Đang học nhóm',
                            selectedSubjects: [activeRoom.subjectCode],
                            friendshipStatus: 'none',
                          }));
                        setInspectedPeer(prof);
                      }}
                    >
                      Xem hồ sơ
                    </button>
                  )}
                  {amHost && !m.isSelf && (
                    <button
                      type="button"
                      className="btn btn-ghost btn-compact"
                      style={{
                        minHeight: 30,
                        padding: '2px 8px',
                        fontSize: '0.76rem',
                        color: '#FF7A88',
                      }}
                      onClick={async () => {
                        try {
                          const next = await iosApi.removeStudyRoomMember(
                            activeRoom.roomId,
                            m.userId
                          );
                          setActiveRoom(next);
                          setNoticeVi(`Đã mời ${m.alias} rời bàn học.`);
                        } catch (err) {
                          setNoticeVi(
                            err instanceof Error ? err.message : 'Chưa xóa được thành viên.'
                          );
                        }
                      }}
                    >
                      Mời ra
                    </button>
                  )}
                </div>
              </div>
            </div>
          ))}

          {activeRoom.aiCompanionEnabled && (
            <div className="meet-tile-night meet-tile-night-ai">
              <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
                <MindClockAiAvatar mood="focused" size={48} />
                <div>
                  <div style={{ display: 'flex', alignItems: 'center', gap: 6 }}>
                    <strong style={{ fontSize: '0.94rem' }}>MindClock</strong>
                    <span className="pill pill-green">AI</span>
                  </div>
                  <div style={{ fontSize: '0.79rem', color: '#CBD5E8', marginTop: 2 }}>
                    Bạn đồng hành giữ nhịp học
                  </div>
                </div>
              </div>
              <div style={{ fontSize: '0.75rem', color: '#A5B4CE' }}>
                Không giả người thật · Không chấm hay trừ điểm
              </div>
            </div>
          )}
        </div>

        {inspectedPeer && (
          <div className="sub-box" style={{ marginBottom: 12 }}>
            <div className="row-between">
              <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
                <AvatarBadgeView avatarId={inspectedPeer.avatarId} size={42} />
                <div>
                  <strong>{inspectedPeer.alias}</strong>
                  <div style={{ fontSize: '0.8rem', color: 'var(--ink-muted)' }}>
                    {inspectedPeer.gradeLevel} · {inspectedPeer.studyLevel}
                  </div>
                </div>
              </div>
              <div style={{ display: 'flex', gap: 6 }}>
                {inspectedPeer.friendshipStatus !== 'friends' && (
                  <button
                    type="button"
                    className="btn btn-primary btn-compact"
                    onClick={async () => {
                      await iosApi.sendFriendRequest(inspectedPeer.userId);
                      setNoticeVi(`Đã gửi lời mời kết bạn cho ${inspectedPeer.alias}.`);
                      setInspectedPeer(null);
                    }}
                  >
                    Kết bạn
                  </button>
                )}
                <button
                  type="button"
                  className="btn btn-ghost btn-compact"
                  style={{ color: 'var(--danger-main)' }}
                  onClick={async () => {
                    await iosApi.blockStudent(inspectedPeer.userId);
                    setNoticeVi(`Đã chặn ${inspectedPeer.alias}.`);
                    setInspectedPeer(null);
                  }}
                >
                  Chặn
                </button>
                <button
                  type="button"
                  className="btn btn-ghost btn-compact"
                  onClick={() => setInspectedPeer(null)}
                >
                  Đóng
                </button>
              </div>
            </div>
          </div>
        )}

        {/* Đồng hồ đốt giờ chung & Nhắn tin bàn học */}
        <div className="sub-box-soft" style={{ marginBottom: 12 }}>
          <div className="row-between" style={{ flexWrap: 'wrap', gap: 8, marginBottom: 8 }}>
            <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
              <span className="pill pill-amber">
                Ca học:{' '}
                {String(Math.floor(roomTimerSec / 60)).padStart(2, '0')}:
                {String(roomTimerSec % 60).padStart(2, '0')}
              </span>
              <span style={{ fontSize: '0.82rem', color: 'var(--ink-muted)' }}>
                {roomTimerRunning ? 'Đang tập trung cao độ' : 'Chọn nhịp ca học chung'}
              </span>
            </div>
            <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
              <button
                type="button"
                className="btn btn-primary btn-compact"
                onClick={() => {
                  soundEngine.playUiTap();
                  if (roomTimerSec === 0) setRoomTimerSec(25 * 60);
                  const nextRun = !roomTimerRunning;
                  setRoomTimerRunning(nextRun);
                  const note = nextRun ? 'Đang đốt ca 25p' : 'Đang nghỉ giải lao';
                  setStatusNote(note);
                  void iosApi
                    .updateStudyRoomMedia(activeRoom.roomId, { statusNote: note })
                    .then((u) => setActiveRoom(u))
                    .catch(() => undefined);
                }}
              >
                {roomTimerRunning ? 'Tạm dừng ca' : 'Bắt đầu ca'}
              </button>
              <button
                type="button"
                className="btn btn-secondary btn-compact"
                onClick={() => {
                  setRoomTimerRunning(false);
                  setRoomTimerSec(25 * 60);
                }}
              >
                Ca 25 phút
              </button>
              <button
                type="button"
                className="btn btn-secondary btn-compact"
                onClick={() => {
                  setRoomTimerRunning(false);
                  setRoomTimerSec(45 * 60);
                }}
              >
                Ca 45 phút
              </button>
            </div>
          </div>

          {roomMessages.length > 0 && (
            <div
              style={{
                maxHeight: 110,
                overflowY: 'auto',
                display: 'grid',
                gap: 4,
                marginBottom: 8,
                fontSize: '0.83rem',
              }}
            >
              {roomMessages.slice(-5).map((msg) => (
                <div key={msg.id}>
                  <strong>{msg.alias}</strong>{' '}
                  <span style={{ color: 'var(--ink-muted)', fontSize: '0.75rem' }}>
                    ({msg.timeLabel})
                  </span>
                  : {msg.text}
                </div>
              ))}
            </div>
          )}

          <form
            onSubmit={async (e) => {
              e.preventDefault();
              const clean = roomChatInput.trim();
              if (!clean) return;
              const nowStr = new Date().toLocaleTimeString('vi-VN', {
                hour: '2-digit',
                minute: '2-digit',
              });
              setRoomMessages((prev) => [
                ...prev,
                { id: `rm_${Date.now()}`, alias: user.alias, text: clean, timeLabel: nowStr },
              ]);
              setRoomChatInput('');
              setStatusNote(clean.slice(0, 56));
              const updated = await iosApi
                .updateStudyRoomMedia(activeRoom.roomId, { statusNote: clean.slice(0, 56) })
                .catch(() => null);
              if (updated) setActiveRoom(updated);
            }}
            style={{ display: 'flex', gap: 6 }}
          >
            <input
              type="text"
              className="input-field"
              placeholder={
                roomTimerRunning
                  ? 'Gửi mục tiêu ngắn hoặc câu cần hỏi...'
                  : 'Nhắn nhanh cho các bạn cùng bàn...'
              }
              value={roomChatInput}
              onChange={(e) => setRoomChatInput(e.target.value)}
              maxLength={80}
            />
            <button type="submit" className="btn btn-secondary btn-compact">
              Gửi bàn
            </button>
          </form>
        </div>

        <div className="sub-box-soft" style={{ marginBottom: 0 }}>
          <div className="row-between" style={{ flexWrap: 'wrap', gap: 8 }}>
            <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap', alignItems: 'center' }}>
              <span className="pill">Phòng học yên tĩnh</span>
              {amHost && (
                <button
                  type="button"
                  className="btn btn-secondary btn-compact"
                  onClick={async () => {
                    const updated = await iosApi.updateStudyRoomMedia(activeRoom.roomId, {
                      aiCompanionEnabled: !activeRoom.aiCompanionEnabled,
                    });
                    setActiveRoom(updated);
                  }}
                >
                  {activeRoom.aiCompanionEnabled ? 'Tắt AI' : 'Bật AI'}
                </button>
              )}
            </div>
            <div style={{ display: 'flex', gap: 6, flex: 1, minWidth: 210 }}>
              <input
                type="text"
                className="input-field"
                value={statusNote}
                onChange={(e) => setStatusNote(e.target.value)}
                placeholder="Đang làm đề Toán..."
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
          <strong style={{ fontSize: '1.05rem' }}>Phòng học bạn bè &amp; AI</strong>
          <button
            type="button"
            className="btn btn-amber btn-compact"
            disabled={busy}
            onClick={handleAiMatch}
          >
            Tìm phòng ghép
          </button>
        </div>

        <div className="grid-2" style={{ marginBottom: 10 }}>
          <form onSubmit={handleJoinByCodeOrToken} style={{ display: 'flex', gap: 6 }}>
            <input
              type="text"
              className="input-field"
              placeholder="Nhập mã phòng..."
              value={joinCodeInput}
              onChange={(e) => setJoinCodeInput(e.target.value)}
            />
            <button type="submit" className="btn btn-secondary btn-compact" disabled={busy}>
              Vào mã
            </button>
          </form>

          <input
            type="text"
            className="input-field"
            placeholder="Tìm theo tên phòng / chủ phòng..."
            value={searchKeyword}
            onChange={(e) => setSearchKeyword(e.target.value)}
          />
        </div>

        <div className="weekday-row" style={{ marginBottom: 8 }}>
          <button
            type="button"
            className={`day-chip ${filterGrade === '' ? 'day-chip-active' : ''}`}
            onClick={() => setFilterGrade('')}
          >
            Mọi khối
          </button>
          {GRADE_LEVELS_VI.map((g) => (
            <button
              key={g}
              type="button"
              className={`day-chip ${filterGrade === g ? 'day-chip-active' : ''}`}
              onClick={() => setFilterGrade(g)}
            >
              {g}
            </button>
          ))}
          <button
            type="button"
            className={`day-chip ${onlyHasSeats ? 'day-chip-active' : ''}`}
            onClick={() => setOnlyHasSeats((v) => !v)}
          >
            Còn chỗ
          </button>
        </div>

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
        ) : filteredRooms.length === 0 ? (
          <div className="sub-box-soft" style={{ fontSize: '0.88rem', color: 'var(--ink-muted)' }}>
            Chưa có phòng đang mở khớp bộ lọc. Bạn tạo bàn học mới bên dưới nhé.
          </div>
        ) : (
          <div style={{ display: 'grid', gap: 8 }}>
            {filteredRooms.map((rm) => (
              <div key={rm.roomId} className="sub-box-soft" style={{ marginBottom: 0 }}>
                <div className="row-between" style={{ flexWrap: 'wrap', gap: 8 }}>
                  <div>
                    <strong>{rm.title}</strong>
                    <div style={{ fontSize: '0.82rem', color: 'var(--ink-muted)' }}>
                      {getSubjectLabelVi(rm.subjectCode)} · {rm.gradeLevel} · {rm.memberCount}/
                      {rm.maxMembers} bạn · {rm.hostAlias}
                      {rm.aiCompanionEnabled ? ' · Có AI' : ''}
                    </div>
                  </div>
                  <button
                    type="button"
                    className="btn btn-primary btn-compact"
                    disabled={busy || rm.memberCount >= rm.maxMembers}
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
            placeholder="Tên bàn học (VD: Ôn Toán tối nay)"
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
              {ROOM_CAPACITIES.map((cap) => (
                <button
                  key={cap}
                  type="button"
                  className={`day-chip ${newRoomCapacity === cap ? 'day-chip-active' : ''}`}
                  onClick={() => setNewRoomCapacity(cap)}
                >
                  {cap} bạn
                </button>
              ))}
            </div>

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
                Chỉ có mã
              </button>
            </div>

            <label
              style={{
                display: 'inline-flex',
                alignItems: 'center',
                gap: 6,
                fontSize: '0.88rem',
              }}
            >
              <input
                type="checkbox"
                checked={newRoomAi}
                onChange={(e) => setNewRoomAi(e.target.checked)}
              />
              <span>Bạn đồng hành AI</span>
            </label>
          </div>
          <button type="submit" className="btn btn-primary btn-full" disabled={busy}>
            {busy ? 'Đang mở phòng' : 'Tạo phòng học'}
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
  const [tfDraft, setTfDraft] = useState<Array<boolean | null>>([null, null, null, null]);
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
            placeholder="Nhập mã trận bạn gửi..."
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
