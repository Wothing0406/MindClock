import React, { useState } from 'react';
import { iosApi } from '../lib/apiClient';
import { launchShortcutWithPermissionGuard } from '../lib/iosBridge';
import {
  AlarmItem,
  GroupItem,
  GroupSchedulePact,
  HubData,
  ScheduleConflictInfo,
} from '../types';

interface AlarmsAndGroupsScreenProps {
  hub: HubData;
  onRefreshHub: () => Promise<void>;
  onOpenSetupGuide: () => void;
  onStartWakeChallengeNow: (alarmId: string) => void;
}

const WEEKDAY_LABELS: Array<{ day: number; label: string }> = [
  { day: 1, label: 'T2' },
  { day: 2, label: 'T3' },
  { day: 3, label: 'T4' },
  { day: 4, label: 'T5' },
  { day: 5, label: 'T6' },
  { day: 6, label: 'T7' },
  { day: 7, label: 'CN' },
];

const SUBJECT_OPTIONS: Array<{ code: string; name: string }> = [
  { code: 'TOAN', name: 'Toán' },
  { code: 'VAT_LY', name: 'Vật lí' },
  { code: 'HOA_HOC', name: 'Hóa học' },
  { code: 'TIENG_ANH', name: 'Tiếng Anh' },
  { code: 'NGU_VAN', name: 'Ngữ văn' },
];

export const AlarmsAndGroupsScreen: React.FC<AlarmsAndGroupsScreenProps> = ({
  hub,
  onRefreshHub,
  onOpenSetupGuide,
  onStartWakeChallengeNow,
}) => {
  const [newTime, setNewTime] = useState('05:45');
  const [newLabel, setNewLabel] = useState('Dậy ôn bài sáng');
  const [newSubject, setNewSubject] = useState('TOAN');
  const [newDays, setNewDays] = useState<number[]>([1, 2, 3, 4, 5, 6]);
  const [showCreateAlarm, setShowCreateAlarm] = useState(false);

  const [showGroupTools, setShowGroupTools] = useState(false);
  const [groupName, setGroupName] = useState('');
  const [joinCode, setJoinCode] = useState('');

  const [scheduleGroupId, setScheduleGroupId] = useState<string | null>(null);
  const [scheduleTime, setScheduleTime] = useState('20:00');
  const [scheduleSubject, setScheduleSubject] = useState('TOAN');

  const [conflictModal, setConflictModal] = useState<{
    schedule: GroupSchedulePact;
    conflict: ScheduleConflictInfo;
  } | null>(null);

  const [busyActionId, setBusyActionId] = useState<string | null>(null);
  const [feedbackVi, setFeedbackVi] = useState<string | null>(null);
  const [shortcutBlockedHelp, setShortcutBlockedHelp] = useState(false);

  const toggleDay = (d: number) => {
    setNewDays((prev) =>
      prev.includes(d) ? (prev.length > 1 ? prev.filter((x) => x !== d) : prev) : [...prev, d].sort()
    );
  };

  const runShortcutForAlarm = (shortcutUrl: string) => {
    setShortcutBlockedHelp(false);
    launchShortcutWithPermissionGuard(shortcutUrl, () => {
      setShortcutBlockedHelp(true);
    });
  };

  const handleCreatePersonalAlarm = async (e: React.FormEvent) => {
    e.preventDefault();
    if (busyActionId) return;
    setBusyActionId('create-alarm');
    setFeedbackVi(null);
    try {
      const idemp = `ios_alarm_${Date.now()}_${Math.random().toString(36).slice(2, 8)}`;
      const created = await iosApi.createAlarm(
        {
          localTime: newTime,
          weekdays: newDays,
          enabled: true,
          label: newLabel.trim() || 'Báo thức học bài',
          subjectCode: newSubject,
        },
        idemp
      );
      setShowCreateAlarm(false);
      await onRefreshHub();
      setFeedbackVi(`Đã lưu giờ ${created.localTime} và mở Phím tắt để tạo chuông trên iPhone.`);
      runShortcutForAlarm(created.shortcutUrl);
    } catch (err) {
      setFeedbackVi(err instanceof Error ? err.message : 'Chưa tạo được báo thức.');
    } finally {
      setBusyActionId(null);
    }
  };

  const handleToggleAlarm = async (alarm: AlarmItem) => {
    if (busyActionId) return;
    setBusyActionId(alarm.alarmId);
    try {
      const nextEnabled = !alarm.enabled;
      const updated = await iosApi.updateAlarm(alarm.alarmId, {
        localTime: alarm.localTime,
        weekdays: alarm.weekdays,
        enabled: nextEnabled,
        label: alarm.label,
      });
      await onRefreshHub();
      if (nextEnabled) {
        runShortcutForAlarm(updated.shortcutUrl);
      }
    } catch (err) {
      setFeedbackVi(err instanceof Error ? err.message : 'Chưa đổi được trạng thái chuông.');
    } finally {
      setBusyActionId(null);
    }
  };

  const handleConfirmIosClockSynced = async (alarmId: string) => {
    if (busyActionId) return;
    setBusyActionId(`confirm-${alarmId}`);
    try {
      await iosApi.setAlarmIosStatus(alarmId, 'synced');
      await onRefreshHub();
      setFeedbackVi('Đã ghi nhận chuông đồng bộ với Đồng hồ iPhone.');
    } catch (err) {
      setFeedbackVi(err instanceof Error ? err.message : 'Chưa cập nhật được trạng thái.');
    } finally {
      setBusyActionId(null);
    }
  };

  const handleDeleteAlarm = async (alarmId: string) => {
    if (busyActionId) return;
    setBusyActionId(`del-${alarmId}`);
    try {
      await iosApi.deleteAlarm(alarmId);
      await onRefreshHub();
    } catch (err) {
      setFeedbackVi(err instanceof Error ? err.message : 'Chưa xóa được báo thức.');
    } finally {
      setBusyActionId(null);
    }
  };

  const handleAcceptPact = async (
    pact: GroupSchedulePact,
    resolution: 'check' | 'merge' | 'shift_15m' | 'replace' = 'check'
  ) => {
    if (busyActionId) return;
    setBusyActionId(`pact-${pact.scheduleId}`);
    setFeedbackVi(null);
    try {
      const res = await iosApi.acceptGroupSchedule(pact.scheduleId, resolution);
      if (res.status === 'conflict_detected' && res.conflict) {
        setConflictModal({ schedule: pact, conflict: res.conflict });
        return;
      }
      setConflictModal(null);
      await onRefreshHub();
      setFeedbackVi(`Đã nhận kèo học lúc ${res.localTime || pact.localTime} cùng ${pact.groupName}!`);
      if (res.shortcutUrl) {
        runShortcutForAlarm(res.shortcutUrl);
      }
    } catch (err) {
      setFeedbackVi(err instanceof Error ? err.message : 'Chưa nhận được lời hẹn học này.');
    } finally {
      setBusyActionId(null);
    }
  };

  const handleCreateGroup = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!groupName.trim() || busyActionId) return;
    setBusyActionId('create-group');
    try {
      const created = await iosApi.createGroup({ name: groupName.trim(), petName: 'Mầm Sáng' });
      setGroupName('');
      setShowGroupTools(false);
      await onRefreshHub();
      setFeedbackVi(`Đã tạo nhóm "${created.name}" (Mã mời bạn: ${created.groupCode}).`);
    } catch (err) {
      setFeedbackVi(err instanceof Error ? err.message : 'Chưa tạo được nhóm.');
    } finally {
      setBusyActionId(null);
    }
  };

  const handleJoinGroupCode = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!joinCode.trim() || busyActionId) return;
    setBusyActionId('join-group');
    try {
      const joined = await iosApi.joinGroupByCode(joinCode.trim());
      setJoinCode('');
      setShowGroupTools(false);
      await onRefreshHub();
      setFeedbackVi(`Đã vào nhóm "${joined.name}" cùng bạn bè!`);
    } catch (err) {
      setFeedbackVi(err instanceof Error ? err.message : 'Mã nhóm chưa đúng.');
    } finally {
      setBusyActionId(null);
    }
  };

  const handleCreateGroupSchedule = async (group: GroupItem) => {
    if (busyActionId) return;
    setBusyActionId(`new-sched-${group.groupId}`);
    try {
      const res = await iosApi.createGroupSchedule(group.groupId, {
        localTime: scheduleTime,
        weekdays: [1, 2, 3, 4, 5, 6, 7],
        subjectCode: scheduleSubject,
        label: `Học cùng ${group.name}`,
      });
      setScheduleGroupId(null);
      await onRefreshHub();
      setFeedbackVi(`Đã gửi lời hẹn lúc ${res.localTime} sang máy của cả nhóm!`);
      runShortcutForAlarm(res.shortcutUrl);
    } catch (err) {
      setFeedbackVi(err instanceof Error ? err.message : 'Chưa gửi được giờ hẹn nhóm.');
    } finally {
      setBusyActionId(null);
    }
  };

  return (
    <div>
      {feedbackVi && (
        <div className="notice-banner notice-ok">
          <span>{feedbackVi}</span>
        </div>
      )}

      {shortcutBlockedHelp && (
        <div className="notice-banner notice-warn">
          <span>
            iPhone chưa mở được Phím tắt báo thức. Bạn kiểm tra đã cài Phím tắt và bấm "Luôn cho phép" chưa nhé.
          </span>
          <button
            type="button"
            className="btn btn-amber btn-compact"
            onClick={onOpenSetupGuide}
          >
            Xem cách bật
          </button>
        </div>
      )}

      {/* 1. Lời mời hẹn giờ học từ bạn bè Android / iOS */}
      {(hub.incomingStudyPacts.length > 0 || hub.incomingGroupInvites.length > 0) && (
        <section className="card card-highlight" aria-label="Lời mời học chung mới">
          <h2 className="section-heading">
            <span>Bạn bè đang rủ học chung</span>
            <span className="pill pill-amber">
              {hub.incomingStudyPacts.length + hub.incomingGroupInvites.length} lời mời
            </span>
          </h2>

          {hub.incomingGroupInvites.map((inv) => (
            <div
              key={inv.inviteId}
              style={{
                padding: 12,
                borderRadius: 14,
                background: '#FFFFFF',
                border: '1.5px solid var(--border-warm)',
                marginBottom: 10,
              }}
            >
              <div style={{ fontWeight: 700, marginBottom: 4 }}>
                {inv.inviterAlias} mời bạn vào nhóm "{inv.groupName}"
              </div>
              <div style={{ display: 'flex', gap: 8, marginTop: 8 }}>
                <button
                  type="button"
                  className="btn btn-primary btn-compact"
                  style={{ flex: 1 }}
                  disabled={busyActionId !== null}
                  onClick={async () => {
                    setBusyActionId(inv.inviteId);
                    try {
                      await iosApi.respondGroupInvite(inv.inviteId, 'accept');
                      await onRefreshHub();
                    } finally {
                      setBusyActionId(null);
                    }
                  }}
                >
                  Tham gia nhóm
                </button>
                <button
                  type="button"
                  className="btn btn-secondary btn-compact"
                  disabled={busyActionId !== null}
                  onClick={async () => {
                    setBusyActionId(inv.inviteId);
                    try {
                      await iosApi.respondGroupInvite(inv.inviteId, 'decline');
                      await onRefreshHub();
                    } finally {
                      setBusyActionId(null);
                    }
                  }}
                >
                  Bỏ qua
                </button>
              </div>
            </div>
          ))}

          {hub.incomingStudyPacts.map((pact) => (
            <div
              key={pact.scheduleId}
              style={{
                padding: 14,
                borderRadius: 14,
                background: '#FFFFFF',
                border: '1.5px solid var(--amber-main)',
                marginBottom: 10,
              }}
            >
              <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                <div>
                  <div className="pill pill-amber" style={{ marginBottom: 6 }}>
                    Nhóm {pact.groupName} · Môn {pact.subjectLabelVi}
                  </div>
                  <div style={{ fontWeight: 700 }}>
                    {pact.creatorAlias} hẹn cả nhóm lúc {pact.localTime}
                  </div>
                </div>
                <div className="alarm-time-large">{pact.localTime}</div>
              </div>

              <button
                type="button"
                className="btn btn-amber btn-full"
                style={{ marginTop: 12 }}
                disabled={busyActionId === `pact-${pact.scheduleId}`}
                onClick={() => handleAcceptPact(pact, 'check')}
              >
                Nhận kèo &amp; Cài báo thức iPhone
              </button>
            </div>
          ))}
        </section>
      )}

      {/* 2. Báo thức cá nhân trên iPhone */}
      <section className="card" aria-label="Lịch báo thức của bạn">
        <div className="section-heading">
          <span>Báo thức của bạn</span>
          <button
            type="button"
            className="btn btn-primary btn-compact"
            onClick={() => setShowCreateAlarm((v) => !v)}
          >
            {showCreateAlarm ? 'Đóng' : '+ Thêm giờ mới'}
          </button>
        </div>

        {showCreateAlarm && (
          <form
            onSubmit={handleCreatePersonalAlarm}
            style={{
              padding: 14,
              borderRadius: 14,
              background: 'var(--bg-soft)',
              marginBottom: 14,
            }}
          >
            <div style={{ marginBottom: 10 }}>
              <label className="field-label" htmlFor="new-alarm-time">
                Chọn giờ báo thức
              </label>
              <input
                id="new-alarm-time"
                type="time"
                className="input-field"
                value={newTime}
                onChange={(e) => setNewTime(e.target.value)}
                required
              />
            </div>

            <div style={{ marginBottom: 10 }}>
              <label className="field-label" htmlFor="new-alarm-label">
                Ghi chú ngắn
              </label>
              <input
                id="new-alarm-label"
                className="input-field"
                value={newLabel}
                onChange={(e) => setNewLabel(e.target.value)}
                maxLength={50}
                placeholder="VD: Dậy giải Toán sáng"
              />
            </div>

            <div style={{ marginBottom: 10 }}>
              <span className="field-label">Môn câu hỏi mở mắt</span>
              <div style={{ display: 'flex', flexWrap: 'wrap', gap: 6 }}>
                {SUBJECT_OPTIONS.map((s) => (
                  <button
                    key={s.code}
                    type="button"
                    className={`day-chip ${newSubject === s.code ? 'day-chip-active' : ''}`}
                    style={{ padding: '0 12px' }}
                    onClick={() => setNewSubject(s.code)}
                  >
                    {s.name}
                  </button>
                ))}
              </div>
            </div>

            <div style={{ marginBottom: 14 }}>
              <span className="field-label">Các ngày lặp lại</span>
              <div className="weekday-row">
                {WEEKDAY_LABELS.map((w) => (
                  <button
                    key={w.day}
                    type="button"
                    className={`day-chip ${newDays.includes(w.day) ? 'day-chip-active' : ''}`}
                    onClick={() => toggleDay(w.day)}
                  >
                    {w.label}
                  </button>
                ))}
              </div>
            </div>

            <button
              type="submit"
              className="btn btn-primary btn-full"
              disabled={busyActionId === 'create-alarm'}
            >
              {busyActionId === 'create-alarm' ? 'Đang tạo...' : 'Lưu & Đặt vào Đồng hồ iPhone'}
            </button>
          </form>
        )}

        {hub.alarms.length === 0 ? (
          <div style={{ textAlign: 'center', padding: '14px 6px', color: 'var(--ink-muted)' }}>
            <p style={{ margin: '0 0 10px 0' }}>
              Bạn chưa có lịch báo thức nào. Đặt một giờ cố định để sáng dậy giải 1 câu khởi động nhé!
            </p>
            {!showCreateAlarm && (
              <button
                type="button"
                className="btn btn-primary btn-compact"
                onClick={() => setShowCreateAlarm(true)}
              >
                Tạo báo thức đầu tiên
              </button>
            )}
          </div>
        ) : (
          hub.alarms.map((alarm) => (
            <div
              key={alarm.alarmId}
              style={{
                padding: 14,
                borderRadius: 16,
                border: `1.5px solid ${alarm.enabled ? 'var(--green-main)' : 'var(--border-warm)'}`,
                background: alarm.enabled ? '#FFFFFF' : 'var(--bg-soft)',
                marginBottom: 10,
              }}
            >
              <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', gap: 10 }}>
                <div style={{ minWidth: 0 }}>
                  <div className="alarm-time-large">{alarm.localTime}</div>
                  <div className="truncate-1" style={{ fontWeight: 700, marginTop: 4 }}>
                    {alarm.label}
                  </div>
                  <div style={{ marginTop: 6 }}>
                    <span
                      className={`pill ${
                        alarm.iosSyncStatus === 'synced'
                          ? 'pill-green'
                          : alarm.iosSyncStatus === 'pending_confirm'
                            ? 'pill-amber'
                            : 'pill-neutral'
                      }`}
                    >
                      {alarm.iosSyncLabelVi}
                    </span>
                  </div>
                </div>

                <button
                  type="button"
                  className={`btn btn-compact ${alarm.enabled ? 'btn-primary' : 'btn-secondary'}`}
                  disabled={busyActionId === alarm.alarmId}
                  onClick={() => handleToggleAlarm(alarm)}
                >
                  {alarm.enabled ? 'Đang bật' : 'Đang tắt'}
                </button>
              </div>

              <div style={{ display: 'flex', flexWrap: 'wrap', gap: 8, marginTop: 12 }}>
                {alarm.enabled && alarm.iosSyncStatus !== 'synced' && (
                  <button
                    type="button"
                    className="btn btn-amber btn-compact"
                    onClick={() => runShortcutForAlarm(alarm.shortcutUrl)}
                  >
                    Cài vào Đồng hồ iPhone
                  </button>
                )}
                {alarm.enabled && alarm.iosSyncStatus === 'pending_confirm' && (
                  <button
                    type="button"
                    className="btn btn-secondary btn-compact"
                    disabled={busyActionId === `confirm-${alarm.alarmId}`}
                    onClick={() => handleConfirmIosClockSynced(alarm.alarmId)}
                  >
                    Đã thấy trong Đồng hồ
                  </button>
                )}
                <button
                  type="button"
                  className="btn btn-secondary btn-compact"
                  onClick={() => onStartWakeChallengeNow(alarm.alarmId)}
                >
                  Làm bài ngay
                </button>
                <button
                  type="button"
                  className="btn btn-ghost btn-compact"
                  style={{ color: 'var(--danger-main)', marginLeft: 'auto' }}
                  onClick={() => handleDeleteAlarm(alarm.alarmId)}
                >
                  Xóa
                </button>
              </div>
            </div>
          ))
        )}
      </section>

      {/* 3. Nhóm học chung & Trạng thái dậy thời gian thực với bạn bè Android */}
      <section className="card" aria-label="Nhóm học chung với bạn bè">
        <div className="section-heading">
          <span>Nhóm học cùng bạn bè</span>
          <button
            type="button"
            className="btn btn-secondary btn-compact"
            onClick={() => setShowGroupTools((v) => !v)}
          >
            {showGroupTools ? 'Đóng' : 'Tạo / Nhập mã'}
          </button>
        </div>

        {showGroupTools && (
          <div
            style={{
              padding: 12,
              borderRadius: 14,
              background: 'var(--bg-soft)',
              marginBottom: 14,
            }}
          >
            <form onSubmit={handleJoinGroupCode} style={{ display: 'flex', gap: 8, marginBottom: 10 }}>
              <input
                className="input-field"
                placeholder="Nhập mã nhóm 6 ký tự từ bạn Android"
                value={joinCode}
                onChange={(e) => setJoinCode(e.target.value.toUpperCase())}
                maxLength={12}
              />
              <button type="submit" className="btn btn-primary btn-compact">
                Vào nhóm
              </button>
            </form>
            <form onSubmit={handleCreateGroup} style={{ display: 'flex', gap: 8 }}>
              <input
                className="input-field"
                placeholder="Hoặc đặt tên tạo nhóm mới..."
                value={groupName}
                onChange={(e) => setGroupName(e.target.value)}
                maxLength={50}
              />
              <button type="submit" className="btn btn-secondary btn-compact">
                Tạo nhóm
              </button>
            </form>
          </div>
        )}

        {hub.groups.length === 0 ? (
          <div style={{ textAlign: 'center', padding: '12px 6px', color: 'var(--ink-muted)' }}>
            Nhập mã nhóm từ bạn bè trên Android hoặc tự tạo nhóm mới để hẹn giờ dậy học cùng nhau.
          </div>
        ) : (
          hub.groups.map((grp) => (
            <div
              key={grp.groupId}
              style={{
                padding: 14,
                borderRadius: 16,
                border: '1.5px solid var(--border-warm)',
                marginBottom: 12,
              }}
            >
              <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: 8 }}>
                <div style={{ minWidth: 0 }}>
                  <div className="truncate-1" style={{ fontWeight: 800, fontSize: '1.04rem' }}>
                    {grp.name}
                  </div>
                  <div style={{ fontSize: '0.84rem', color: 'var(--ink-muted)' }}>
                    Mã mời bạn: <strong>{grp.groupCode}</strong> · Hôm nay {grp.awakeCountToday}/{grp.memberCount} bạn đã dậy
                  </div>
                </div>
                <button
                  type="button"
                  className="btn btn-secondary btn-compact"
                  onClick={() =>
                    setScheduleGroupId((cur) => (cur === grp.groupId ? null : grp.groupId))
                  }
                >
                  Hẹn giờ nhóm
                </button>
              </div>

              {scheduleGroupId === grp.groupId && (
                <div
                  style={{
                    marginTop: 10,
                    padding: 12,
                    borderRadius: 12,
                    background: 'var(--bg-soft)',
                  }}
                >
                  <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 8, marginBottom: 8 }}>
                    <input
                      type="time"
                      className="input-field"
                      value={scheduleTime}
                      onChange={(e) => setScheduleTime(e.target.value)}
                    />
                    <select
                      className="input-field"
                      value={scheduleSubject}
                      onChange={(e) => setScheduleSubject(e.target.value)}
                    >
                      {SUBJECT_OPTIONS.map((s) => (
                        <option key={s.code} value={s.code}>
                          Môn {s.name}
                        </option>
                      ))}
                    </select>
                  </div>
                  <button
                    type="button"
                    className="btn btn-primary btn-compact btn-full"
                    onClick={() => handleCreateGroupSchedule(grp)}
                  >
                    Gửi lời hẹn cho cả nhóm
                  </button>
                </div>
              )}

              {/* Danh sách thành viên & trạng thái thức dậy thời gian thực */}
              <div style={{ marginTop: 12, display: 'grid', gap: 6 }}>
                {grp.members.map((m) => (
                  <div
                    key={m.userId}
                    style={{
                      display: 'flex',
                      justifyContent: 'space-between',
                      alignItems: 'center',
                      padding: '8px 10px',
                      borderRadius: 10,
                      background: m.awakeToday ? 'var(--green-soft)' : 'var(--bg-paper)',
                    }}
                  >
                    <span className="truncate-1" style={{ fontWeight: 700 }}>
                      {m.alias} {m.isSelf ? '(Bạn)' : ''}
                    </span>
                    <span className={`pill ${m.awakeToday ? 'pill-green' : 'pill-neutral'}`}>
                      {m.awakeLabelVi}
                    </span>
                  </div>
                ))}
              </div>

              {/* Các lịch hẹn đang mở trong nhóm */}
              {grp.schedules.length > 0 && (
                <div style={{ marginTop: 10, borderTop: '1px solid var(--border-warm)', paddingTop: 10 }}>
                  {grp.schedules.map((sc) => (
                    <div
                      key={sc.scheduleId}
                      style={{
                        display: 'flex',
                        justifyContent: 'space-between',
                        alignItems: 'center',
                        gap: 8,
                        marginBottom: 6,
                      }}
                    >
                      <div>
                        <strong>
                          {sc.localTime} · Môn {sc.subjectLabelVi}
                        </strong>
                        <div style={{ fontSize: '0.8rem', color: 'var(--ink-muted)' }}>
                          {sc.iosSyncLabelVi}
                        </div>
                      </div>
                      {sc.myDecision === 'pending' ? (
                        <button
                          type="button"
                          className="btn btn-amber btn-compact"
                          onClick={() => handleAcceptPact(sc, 'check')}
                        >
                          Nhận kèo
                        </button>
                      ) : (
                        <button
                          type="button"
                          className="btn btn-secondary btn-compact"
                          onClick={() => runShortcutForAlarm(sc.shortcutUrl)}
                        >
                          Đặt lại trên iPhone
                        </button>
                      )}
                    </div>
                  ))}
                </div>
              )}
            </div>
          ))
        )}
      </section>

      {/* Modal xử lý trùng lịch hẹn học ±15 phút */}
      {conflictModal && (
        <div className="modal-backdrop" role="dialog" aria-modal="true">
          <div className="modal-sheet">
            <h3 className="section-heading">Trùng giờ với chuông sẵn có</h3>
            <p style={{ marginTop: 0, lineHeight: 1.45 }}>{conflictModal.conflict.messageVi}</p>
            <div style={{ display: 'grid', gap: 10 }}>
              <button
                type="button"
                className="btn btn-primary btn-full"
                onClick={() => handleAcceptPact(conflictModal.schedule, 'merge')}
              >
                Gộp chung giờ {conflictModal.conflict.existingTime}
              </button>
              <button
                type="button"
                className="btn btn-amber btn-full"
                onClick={() => handleAcceptPact(conflictModal.schedule, 'shift_15m')}
              >
                Lùi 15 phút ({conflictModal.conflict.shiftedTime})
              </button>
              <button
                type="button"
                className="btn btn-secondary btn-full"
                onClick={() => handleAcceptPact(conflictModal.schedule, 'replace')}
              >
                Thay cho lịch cũ ({conflictModal.conflict.incomingTime})
              </button>
              <button
                type="button"
                className="btn btn-ghost btn-full"
                onClick={() => setConflictModal(null)}
              >
                Đóng lại
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
};
