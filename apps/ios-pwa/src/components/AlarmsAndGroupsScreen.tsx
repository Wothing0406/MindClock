import React, { useEffect, useState } from 'react';
import { iosApi } from '../lib/apiClient';
import { launchShortcutWithPermissionGuard } from '../lib/iosBridge';
import { loadOfflineDeck } from '../lib/offlineStore';
import {
  AlarmItem,
  GroupItem,
  GroupMistakeBountyItem,
  GroupSchedulePact,
  HubData,
  QuestionAnswerDraft,
  ScheduleConflictInfo,
} from '../types';
import {
  QuestionFields,
  createEmptyAnswerDraft,
  isAnswerDraftComplete,
} from './QuestionFields';
import { MathText } from './MathText';
import { TodayLiveHeroCard, WeeklyTimetableCard } from './TodayHeroAndTimetableCard';

interface AlarmsAndGroupsScreenProps {
  hub: HubData;
  onRefreshHub: () => Promise<void>;
  onOpenSetupGuide: () => void;
  onStartWakeChallengeNow: (alarmId: string) => void;
  onTriggerAlarmRing?: (alarm: AlarmItem) => void;
  onOpenFocusShift?: () => void;
  onOpenPractice?: () => void;
  onOpenCafe?: () => void;
  fallbackShields?: number;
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

const QUICK_STUDY_SLOTS = ['14:00', '19:30', '20:00', '20:30', '21:00'];

function isStudyScheduleAlarm(alarm: AlarmItem): boolean {
  if (/hẹn học|học cùng|giờ học|nhóm/i.test(alarm.label || '')) {
    return true;
  }
  const hour = Number((alarm.localTime || '06:00').split(':')[0]);
  return Number.isFinite(hour) && hour >= 12;
}

function formatAlarmCountdownVi(localTime: string, weekdays: number[], now: Date): string {
  const [rawH, rawM] = (localTime || '20:00').split(':');
  const h = Number(rawH) || 0;
  const m = Number(rawM) || 0;
  const days = weekdays?.length ? weekdays : [1, 2, 3, 4, 5, 6, 7];

  let candidate = new Date(now.getFullYear(), now.getMonth(), now.getDate(), h, m, 0);
  for (let offset = 0; offset < 8; offset += 1) {
    const testDate = new Date(now.getFullYear(), now.getMonth(), now.getDate() + offset, h, m, 0);
    const jsDay = testDate.getDay();
    const isoDay = jsDay === 0 ? 7 : jsDay;
    if (days.includes(isoDay) && testDate.getTime() > now.getTime()) {
      candidate = testDate;
      break;
    }
  }
  const diffSec = Math.max(0, Math.floor((candidate.getTime() - now.getTime()) / 1000));
  const hours = Math.floor(diffSec / 3600);
  const mins = Math.floor((diffSec % 3600) / 60);
  const secs = diffSec % 60;
  if (hours > 0) {
    return `Còn ${hours} giờ ${mins} phút sẽ reo chuông`;
  }
  if (mins > 0) {
    return `Còn ${mins} phút ${secs} giây sẽ reo chuông`;
  }
  return `Còn ${secs} giây chuẩn bị reo!`;
}

export const AlarmsAndGroupsScreen: React.FC<AlarmsAndGroupsScreenProps> = ({
  hub,
  onRefreshHub,
  onOpenSetupGuide,
  onStartWakeChallengeNow,
  onTriggerAlarmRing,
  onOpenFocusShift,
  onOpenPractice,
  onOpenCafe,
  fallbackShields = 0,
}) => {
  const [nowClock, setNowClock] = useState<Date>(() => new Date());
  const [newTime, setNewTime] = useState('05:45');
  const [newLabel, setNewLabel] = useState('Dậy ôn bài sáng');
  const [newSubject, setNewSubject] = useState('TOAN');
  const [newDays, setNewDays] = useState<number[]>([1, 2, 3, 4, 5, 6]);
  const [showCreateAlarm, setShowCreateAlarm] = useState(false);

  const [showCreateStudyAlarm, setShowCreateStudyAlarm] = useState(false);
  const [studyTime, setStudyTime] = useState('20:00');
  const [studyLabel, setStudyLabel] = useState('Tự học buổi tối');
  const [studySubject, setStudySubject] = useState('TOAN');
  const [studyDays, setStudyDays] = useState<number[]>([1, 2, 3, 4, 5, 6, 7]);

  useEffect(() => {
    const id = window.setInterval(() => setNowClock(new Date()), 1000);
    return () => window.clearInterval(id);
  }, []);

  const [showGroupTools, setShowGroupTools] = useState(false);
  const [groupName, setGroupName] = useState('');
  const [joinCode, setJoinCode] = useState('');

  const [scheduleGroupId, setScheduleGroupId] = useState<string | null>(null);
  const [scheduleTime, setScheduleTime] = useState('20:00');
  const [scheduleSubject, setScheduleSubject] = useState('TOAN');
  const [scheduleStakeCoins, setScheduleStakeCoins] = useState<number>(20);

  const [conflictModal, setConflictModal] = useState<{
    schedule: GroupSchedulePact;
    conflict: ScheduleConflictInfo;
  } | null>(null);

  const [rescueModal, setRescueModal] = useState<{
    groupId: string;
    bounty: GroupMistakeBountyItem;
  } | null>(null);
  const [rescueDraft, setRescueDraft] = useState<QuestionAnswerDraft>(() =>
    createEmptyAnswerDraft(null)
  );
  const [rescueExplanation, setRescueExplanation] = useState('');

  const [busyActionId, setBusyActionId] = useState<string | null>(null);
  const [feedbackVi, setFeedbackVi] = useState<string | null>(null);
  const [shortcutBlockedHelp, setShortcutBlockedHelp] = useState(false);

  const toggleDay = (d: number) => {
    setNewDays((prev) =>
      prev.includes(d)
        ? prev.length > 1
          ? prev.filter((x) => x !== d)
          : prev
        : [...prev, d].sort()
    );
  };

  const runShortcutForAlarm = (shortcutUrl: string) => {
    setShortcutBlockedHelp(false);
    launchShortcutWithPermissionGuard(shortcutUrl, () => {
      setShortcutBlockedHelp(true);
    });
  };

  const toggleStudyDay = (d: number) => {
    setStudyDays((prev) =>
      prev.includes(d)
        ? prev.length > 1
          ? prev.filter((x) => x !== d)
          : prev
        : [...prev, d].sort()
    );
  };

  const handleCreateStudyScheduleAlarm = async (e: React.FormEvent) => {
    e.preventDefault();
    if (busyActionId) return;
    setBusyActionId('create-study-alarm');
    setFeedbackVi(null);
    try {
      const idemp = `ios_study_sched_${Date.now()}_${Math.random().toString(36).slice(2, 8)}`;
      const cleanNote = studyLabel.trim() || 'Tự học buổi tối';
      const prefixedLabel = /^hẹn học/i.test(cleanNote) ? cleanNote : `Hẹn học: ${cleanNote}`;
      const created = await iosApi.createAlarm(
        {
          localTime: studyTime,
          weekdays: studyDays,
          enabled: true,
          label: prefixedLabel,
          subjectCode: studySubject,
        },
        idemp
      );
      setShowCreateStudyAlarm(false);
      await onRefreshHub();
      setFeedbackVi(
        `Đã đặt chuông hẹn giờ học lúc ${created.localTime}. Đến giờ hệ thống sẽ tự reo chuông gọi vào bàn học!`
      );
      runShortcutForAlarm(created.shortcutUrl);
    } catch (err) {
      setFeedbackVi(err instanceof Error ? err.message : 'Chưa đặt được lịch hẹn giờ học.');
    } finally {
      setBusyActionId(null);
    }
  };

  const studyScheduleAlarms = hub.alarms.filter(isStudyScheduleAlarm);
  const morningWakeAlarms = hub.alarms.filter((a) => !isStudyScheduleAlarm(a));
  const acceptedGroupSchedules = hub.groups.flatMap((g) =>
    (g.schedules || [])
      .filter((sc) => sc.myDecision === 'accepted')
      .filter((sc) => !sc.myLinkedAlarmId || !hub.alarms.some((a) => a.alarmId === sc.myLinkedAlarmId))
      .map((sc) => ({ groupName: g.name, schedule: sc }))
  );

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
      setFeedbackVi(`Đã lưu giờ ${created.localTime} và mở Phím tắt tạo chuông trên iPhone.`);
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
      const potNote = res.potTotalCoins ? ` · Hũ kèo hiện có ${res.potTotalCoins} Xu` : '';
      setFeedbackVi(
        `Đã nhận kèo học lúc ${res.localTime || pact.localTime} cùng ${pact.groupName}${potNote}!`
      );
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
        stakeCoins: scheduleStakeCoins,
      });
      setScheduleGroupId(null);
      await onRefreshHub();
      const stakeMsg =
        scheduleStakeCoins > 0 ? ` (đã mở Hũ Kèo ${scheduleStakeCoins} Xu)` : '';
      setFeedbackVi(`Đã gửi lời hẹn lúc ${res.localTime}${stakeMsg} sang máy cả nhóm!`);
      runShortcutForAlarm(res.shortcutUrl);
    } catch (err) {
      setFeedbackVi(err instanceof Error ? err.message : 'Chưa gửi được giờ hẹn nhóm.');
    } finally {
      setBusyActionId(null);
    }
  };

  const handlePostQuickBounty = async (group: GroupItem) => {
    if (busyActionId) return;
    setBusyActionId(`bounty-post-${group.groupId}`);
    try {
      const deck = loadOfflineDeck();
      const qid = deck[0]?.questionId || 'mc_ios_toan_mcq_01';
      await iosApi.createGroupBounty(group.groupId, { questionId: qid });
      await onRefreshHub();
      setFeedbackVi(
        `Đã đăng câu hỏi lên Bảng Cứu Bồ nhóm "${group.name}" (+15 Xu cho bạn giải đúng).`
      );
    } catch (err) {
      setFeedbackVi(err instanceof Error ? err.message : 'Chưa đăng được câu cần cứu.');
    } finally {
      setBusyActionId(null);
    }
  };

  const openRescueModal = (groupId: string, bounty: GroupMistakeBountyItem) => {
    setRescueModal({ groupId, bounty });
    setRescueDraft(createEmptyAnswerDraft(bounty.question));
    setRescueExplanation('');
  };

  const handleSubmitRescue = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!rescueModal || busyActionId) return;
    const { groupId, bounty } = rescueModal;
    const q = bounty.question;
    setBusyActionId(`rescue-${bounty.bountyId}`);
    try {
      const res = await iosApi.rescueGroupBounty(groupId, bounty.bountyId, {
        chosenOptionIndex:
          q?.questionFormat === 'multiple_choice'
            ? (rescueDraft.chosenOptionIndex ?? undefined)
            : undefined,
        trueFalseChoices:
          q?.questionFormat === 'true_false'
            ? rescueDraft.trueFalseChoices.map((v) => Boolean(v))
            : undefined,
        shortAnswerText:
          q?.questionFormat === 'short_answer' ? rescueDraft.shortAnswerText.trim() : undefined,
        explanationVi: rescueExplanation.trim(),
      });
      setRescueModal(null);
      await onRefreshHub();
      setFeedbackVi(res.messageVi);
    } catch (err) {
      setFeedbackVi(err instanceof Error ? err.message : 'Chưa gửi được lời giải cứu bồ.');
    } finally {
      setBusyActionId(null);
    }
  };

  return (
    <div className="mc-enter">
      {onOpenPractice && onOpenCafe && (
        <TodayLiveHeroCard
          alarms={hub.alarms}
          fallbackCoins={hub.walletCoins ?? 0}
          fallbackShields={fallbackShields}
          todayFocusMinutes={hub.todayFocusMinutes ?? 0}
          onOpenPractice={onOpenPractice}
          onOpenCafe={onOpenCafe}
          onRefreshHub={onRefreshHub}
        />
      )}

      {feedbackVi && (
        <div className="notice-banner notice-ok">
          <span>{feedbackVi}</span>
        </div>
      )}

      {shortcutBlockedHelp && (
        <div className="notice-banner notice-warn">
          <span>
            iPhone chưa mở được Phím tắt báo thức. Bạn có thể bấm "Tải lịch chuông" hoặc xem cách bật Phím tắt nhé.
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

      {(hub.incomingStudyPacts.length > 0 || hub.incomingGroupInvites.length > 0) && (
        <section className="card card-highlight" aria-label="Lời mời học chung mới">
          <h2 className="section-heading">
            <span>Bạn bè đang rủ học chung</span>
            <span className="pill pill-amber">
              {hub.incomingStudyPacts.length + hub.incomingGroupInvites.length} lời mời
            </span>
          </h2>

          {hub.incomingGroupInvites.map((inv) => (
            <div key={inv.inviteId} className="sub-box">
              <div style={{ fontWeight: 700, marginBottom: 8 }}>
                {inv.inviterAlias} mời bạn vào nhóm "{inv.groupName}"
              </div>
              <div style={{ display: 'flex', gap: 8 }}>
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

          {hub.incomingStudyPacts.map((pact) => {
            const stake = pact.stakeCoins ?? 20;
            const pot = pact.potTotalCoins ?? 0;
            return (
              <div key={pact.scheduleId} className="sub-box-amber">
                <div className="row-between">
                  <div>
                    <div className="pill pill-amber" style={{ marginBottom: 6 }}>
                      Nhóm {pact.groupName} · Môn {pact.subjectLabelVi}
                    </div>
                    <div style={{ fontWeight: 700 }}>
                      {pact.creatorAlias} hẹn cả nhóm lúc {pact.localTime}
                    </div>
                    {stake > 0 && (
                      <div style={{ fontSize: '0.84rem', color: 'var(--green-main)', fontWeight: 700, marginTop: 4 }}>
                        Hũ Kèo {stake} Xu · Hiện có {pot} Xu trong hũ (xong bài hoàn kèo +10 Xu)
                      </div>
                    )}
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
            );
          })}
        </section>
      )}

      <div className="alarms-desktop-grid">
        <div>
          <section className="card card-highlight" aria-label="Lịch hẹn giờ học reo chuông">
        <div className="section-heading">
          <span>Lịch hẹn giờ học (Reo chuông)</span>
          <button
            type="button"
            className="btn btn-primary btn-compact"
            onClick={() => setShowCreateStudyAlarm((v) => !v)}
          >
            {showCreateStudyAlarm ? 'Đóng' : '+ Đặt hẹn giờ học'}
          </button>
        </div>

        <p style={{ margin: '0 0 12px 0', fontSize: '0.88rem', color: 'var(--ink-muted)' }}>
          Đặt giờ tự học chiều/tối hoặc nhận kèo nhóm — đúng giờ máy tự reo chuông tăng dần âm lượng như báo thức để gọi bạn vào bàn học.
        </p>

        {showCreateStudyAlarm && (
          <form onSubmit={handleCreateStudyScheduleAlarm} className="sub-box-soft" style={{ marginBottom: 12 }}>
            <div style={{ marginBottom: 10 }}>
              <span className="field-label">Chọn nhanh khung giờ học</span>
              <div className="weekday-row" style={{ marginBottom: 8 }}>
                {QUICK_STUDY_SLOTS.map((slot) => (
                  <button
                    key={slot}
                    type="button"
                    className={`day-chip ${studyTime === slot ? 'day-chip-active' : ''}`}
                    style={{ padding: '0 10px' }}
                    onClick={() => setStudyTime(slot)}
                  >
                    {slot}
                  </button>
                ))}
              </div>
              <label className="field-label" htmlFor="new-study-time">
                Hoặc chọn giờ bất kỳ
              </label>
              <input
                id="new-study-time"
                type="time"
                className="input-field"
                value={studyTime}
                onChange={(e) => setStudyTime(e.target.value)}
                required
              />
            </div>

            <div style={{ marginBottom: 10 }}>
              <span className="field-label">Môn học khi chuông reo</span>
              <div className="weekday-row">
                {SUBJECT_OPTIONS.map((s) => (
                  <button
                    key={s.code}
                    type="button"
                    className={`day-chip ${studySubject === s.code ? 'day-chip-active' : ''}`}
                    style={{ padding: '0 12px' }}
                    onClick={() => setStudySubject(s.code)}
                  >
                    {s.name}
                  </button>
                ))}
              </div>
            </div>

            <div style={{ marginBottom: 10 }}>
              <label className="field-label" htmlFor="new-study-label">
                Nội dung buổi học
              </label>
              <input
                id="new-study-label"
                className="input-field"
                value={studyLabel}
                onChange={(e) => setStudyLabel(e.target.value)}
                maxLength={50}
                placeholder="VD: Ôn hàm số Toán 12, Giải đề Vật lí..."
              />
            </div>

            <div style={{ marginBottom: 14 }}>
              <span className="field-label">Lặp lại các ngày</span>
              <div className="weekday-row">
                {WEEKDAY_LABELS.map((w) => (
                  <button
                    key={w.day}
                    type="button"
                    className={`day-chip ${studyDays.includes(w.day) ? 'day-chip-active' : ''}`}
                    onClick={() => toggleStudyDay(w.day)}
                  >
                    {w.label}
                  </button>
                ))}
              </div>
            </div>

            <button
              type="submit"
              className="btn btn-primary btn-full"
              disabled={busyActionId === 'create-study-alarm'}
            >
              {busyActionId === 'create-study-alarm' ? 'Đang đặt chuông...' : 'Lưu & Bật chuông hẹn học'}
            </button>
          </form>
        )}

        {studyScheduleAlarms.length === 0 && acceptedGroupSchedules.length === 0 ? (
          <div className="sub-box-soft" style={{ textAlign: 'center', padding: '12px 10px' }}>
            <div style={{ fontWeight: 700, marginBottom: 6 }}>
              Chưa có lịch hẹn giờ học nào đang bật chuông
            </div>
            <div style={{ fontSize: '0.86rem', color: 'var(--ink-muted)', marginBottom: 10 }}>
              Bấm &quot;+ Đặt hẹn giờ học&quot; để chọn khung giờ (VD: 19:30, 20:00) cho máy tự reo chuông nhắc vào bàn học.
            </div>
            {!showCreateStudyAlarm && (
              <button
                type="button"
                className="btn btn-amber btn-compact"
                onClick={() => setShowCreateStudyAlarm(true)}
              >
                Đặt chuông 20:00 tối nay
              </button>
            )}
          </div>
        ) : (
          <>
            {studyScheduleAlarms.map((alarm) => (
              <div
                key={alarm.alarmId}
                className="sub-box"
                style={{
                  borderColor: alarm.enabled ? 'var(--amber-main)' : 'var(--border-warm)',
                  background: alarm.enabled ? '#FFFFFF' : 'var(--bg-soft)',
                }}
              >
                <div className="row-between" style={{ alignItems: 'flex-start' }}>
                  <div style={{ minWidth: 0 }}>
                    <div className="alarm-time-large">{alarm.localTime}</div>
                    <div className="truncate-1" style={{ fontWeight: 700, marginTop: 4 }}>
                      {alarm.label}
                    </div>
                    {alarm.enabled && (
                      <div
                        style={{
                          fontSize: '0.84rem',
                          color: 'var(--green-main)',
                          fontWeight: 700,
                          marginTop: 4,
                        }}
                      >
                        {formatAlarmCountdownVi(alarm.localTime, alarm.weekdays, nowClock)}
                      </div>
                    )}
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
                    {alarm.enabled ? 'Chuông bật' : 'Đang tắt'}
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
                  {onTriggerAlarmRing && (
                    <button
                      type="button"
                      className="btn btn-primary btn-compact"
                      onClick={() => onTriggerAlarmRing(alarm)}
                    >
                      Kêu thử &amp; Mở câu
                    </button>
                  )}
                  {onOpenFocusShift && (
                    <button
                      type="button"
                      className="btn btn-secondary btn-compact"
                      onClick={onOpenFocusShift}
                    >
                      Vào ca học
                    </button>
                  )}
                  <a
                    href={iosApi.getAlarmIcsHref(alarm.alarmId)}
                    className="btn btn-secondary btn-compact"
                  >
                    Tải lịch chuông
                  </a>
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
            ))}

            {acceptedGroupSchedules.map(({ groupName: gName, schedule: sc }) => (
              <div
                key={sc.scheduleId}
                className="sub-box"
                style={{ borderColor: 'var(--green-main)', background: '#FFFFFF' }}
              >
                <div className="row-between">
                  <div>
                    <div className="alarm-time-large">{sc.localTime}</div>
                    <div style={{ fontWeight: 700, marginTop: 4 }}>
                      Hẹn học nhóm {gName} · Môn {sc.subjectLabelVi}
                    </div>
                    <div
                      style={{
                        fontSize: '0.84rem',
                        color: 'var(--green-main)',
                        fontWeight: 700,
                        marginTop: 4,
                      }}
                    >
                      {formatAlarmCountdownVi(sc.localTime, sc.weekdays, nowClock)}
                    </div>
                  </div>
                  <span className="pill pill-green">Chuông nhóm bật</span>
                </div>
                <div style={{ display: 'flex', flexWrap: 'wrap', gap: 8, marginTop: 10 }}>
                  {onTriggerAlarmRing && (
                    <button
                      type="button"
                      className="btn btn-primary btn-compact"
                      onClick={() =>
                        onTriggerAlarmRing({
                          alarmId: sc.myLinkedAlarmId || `group_sched_${sc.scheduleId}`,
                          localTime: sc.localTime,
                          timeZone: 'Asia/Ho_Chi_Minh',
                          weekdays: sc.weekdays,
                          enabled: true,
                          label: `Hẹn học nhóm ${gName} · Môn ${sc.subjectLabelVi}`,
                          subjectCode: sc.subjectCode,
                          revision: 1,
                          iosSyncStatus: sc.iosSyncStatus,
                          iosSyncLabelVi: sc.iosSyncLabelVi,
                          shortcutUrl: sc.shortcutUrl,
                          wakeChallengeUrl: '',
                        })
                      }
                    >
                      Kêu thử &amp; Mở câu
                    </button>
                  )}
                  <button
                    type="button"
                    className="btn btn-secondary btn-compact"
                    onClick={() => runShortcutForAlarm(sc.shortcutUrl)}
                  >
                    Đặt lại chuông iPhone
                  </button>
                </div>
              </div>
            ))}
          </>
        )}
      </section>

      <section className="card" aria-label="Lịch báo thức của bạn">
        <div className="section-heading">
          <span>Báo thức buổi sáng</span>
          <button
            type="button"
            className="btn btn-primary btn-compact"
            onClick={() => setShowCreateAlarm((v) => !v)}
          >
            {showCreateAlarm ? 'Đóng' : '+ Thêm giờ dậy'}
          </button>
        </div>

        {showCreateAlarm && (
          <form onSubmit={handleCreatePersonalAlarm} className="sub-box-soft">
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
              <div className="weekday-row">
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

        {morningWakeAlarms.length === 0 ? (
          <div style={{ textAlign: 'center', padding: '14px 6px', color: 'var(--ink-muted)' }}>
            <p style={{ margin: '0 0 10px 0' }}>
              Bạn chưa có báo thức buổi sáng nào. Đặt một giờ cố định để sáng dậy giải 1 câu khởi động nhé!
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
          morningWakeAlarms.map((alarm) => (
            <div
              key={alarm.alarmId}
              className="sub-box"
              style={{
                borderColor: alarm.enabled ? 'var(--green-main)' : 'var(--border-warm)',
                background: alarm.enabled ? '#FFFFFF' : 'var(--bg-soft)',
              }}
            >
              <div className="row-between" style={{ alignItems: 'flex-start' }}>
                <div style={{ minWidth: 0 }}>
                  <div className="alarm-time-large">{alarm.localTime}</div>
                  <div className="truncate-1" style={{ fontWeight: 700, marginTop: 4 }}>
                    {alarm.label}
                  </div>
                  {alarm.enabled && (
                    <div
                      style={{
                        fontSize: '0.84rem',
                        color: 'var(--green-main)',
                        fontWeight: 700,
                        marginTop: 4,
                      }}
                    >
                      {formatAlarmCountdownVi(alarm.localTime, alarm.weekdays, nowClock)}
                    </div>
                  )}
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
                <a
                  href={iosApi.getAlarmIcsHref(alarm.alarmId)}
                  className="btn btn-secondary btn-compact"
                >
                  Tải lịch chuông
                </a>
                {onTriggerAlarmRing && (
                  <button
                    type="button"
                    className="btn btn-primary btn-compact"
                    onClick={() => onTriggerAlarmRing(alarm)}
                  >
                    Kêu thử &amp; Mở câu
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

          {onOpenPractice && <WeeklyTimetableCard onRefreshHub={onRefreshHub} />}
        </div>

        <div>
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
          <div className="sub-box-soft">
            <form onSubmit={handleJoinGroupCode} style={{ display: 'flex', gap: 8, marginBottom: 10 }}>
              <input
                className="input-field"
                placeholder="Nhập mã nhóm 6 ký tự từ bạn bè"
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
            Nhập mã nhóm từ bạn bè trên Android hoặc tạo nhóm mới để lập Hũ Kèo &amp; cứu bồ bài khó cùng nhau.
          </div>
        ) : (
          hub.groups.map((grp) => {
            const bounties = grp.bounties || [];
            return (
              <div key={grp.groupId} className="sub-box">
                <div className="row-between">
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
                    Hẹn kèo nhóm
                  </button>
                </div>

                {scheduleGroupId === grp.groupId && (
                  <div className="sub-box-soft" style={{ marginTop: 10 }}>
                    <div className="grid-2" style={{ marginBottom: 8 }}>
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
                    <div className="weekday-row" style={{ marginBottom: 10 }}>
                      {[20, 0].map((coins) => (
                        <button
                          key={coins}
                          type="button"
                          className={`day-chip ${scheduleStakeCoins === coins ? 'day-chip-active' : ''}`}
                          style={{ padding: '0 12px' }}
                          onClick={() => setScheduleStakeCoins(coins)}
                        >
                          {coins > 0 ? `Hũ Kèo ${coins} Xu` : 'Kèo 0 Xu'}
                        </button>
                      ))}
                    </div>
                    <button
                      type="button"
                      className="btn btn-primary btn-compact btn-full"
                      onClick={() => handleCreateGroupSchedule(grp)}
                    >
                      {scheduleStakeCoins > 0
                        ? `Gửi kèo & Góp ${scheduleStakeCoins} Xu`
                        : 'Gửi lời hẹn nhóm'}
                    </button>
                  </div>
                )}

                <div style={{ marginTop: 12, display: 'grid', gap: 6 }}>
                  {grp.members.map((m) => (
                    <div
                      key={m.userId}
                      className="row-between"
                      style={{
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

                {grp.schedules.length > 0 && (
                  <div style={{ marginTop: 10, borderTop: '1px solid var(--border-warm)', paddingTop: 10 }}>
                    {grp.schedules.map((sc) => {
                      const stake = sc.stakeCoins ?? 20;
                      const pot = sc.potTotalCoins ?? 0;
                      return (
                        <div key={sc.scheduleId} className="row-between" style={{ marginBottom: 8 }}>
                          <div>
                            <strong>
                              {sc.localTime} · Môn {sc.subjectLabelVi}
                            </strong>
                            <div style={{ fontSize: '0.8rem', color: 'var(--ink-muted)' }}>
                              {pot > 0 ? `Hũ Kèo: ${pot} Xu · ` : ''}
                              {sc.iosSyncLabelVi}
                            </div>
                          </div>
                          {sc.myDecision === 'pending' ? (
                            <button
                              type="button"
                              className="btn btn-amber btn-compact"
                              onClick={() => handleAcceptPact(sc, 'check')}
                            >
                              {stake > 0 ? `Nhận kèo (${stake} Xu)` : 'Nhận kèo'}
                            </button>
                          ) : (
                            <button
                              type="button"
                              className="btn btn-secondary btn-compact"
                              onClick={() => runShortcutForAlarm(sc.shortcutUrl)}
                            >
                              Đặt lại chuông
                            </button>
                          )}
                        </div>
                      );
                    })}
                  </div>
                )}

                <div style={{ marginTop: 12, borderTop: '1px solid var(--border-warm)', paddingTop: 10 }}>
                  <div className="row-between" style={{ marginBottom: 8 }}>
                    <strong style={{ fontSize: '0.94rem' }}>Bảng Cứu Bồ Lỗi Sai (+15 Xu)</strong>
                    <button
                      type="button"
                      className="btn btn-secondary btn-compact"
                      disabled={busyActionId === `bounty-post-${grp.groupId}`}
                      onClick={() => handlePostQuickBounty(grp)}
                    >
                      Đăng câu nhờ cứu
                    </button>
                  </div>

                  {bounties.length === 0 ? (
                    <div style={{ fontSize: '0.84rem', color: 'var(--ink-muted)' }}>
                      Chưa có câu hỏi nào cần cứu trong nhóm. Gặp câu khó bạn bấm đăng lên để bạn bè gỡ rối nhé!
                    </div>
                  ) : (
                    bounties.map((b) => (
                      <div key={b.bountyId} className="sub-box-soft" style={{ marginBottom: 8 }}>
                        <div className="row-between" style={{ marginBottom: 4 }}>
                          <span className="pill pill-amber">
                            {b.subjectLabelVi} · +{b.rewardCoins} Xu
                          </span>
                          <span className={`pill ${b.status === 'rescued' ? 'pill-green' : 'pill-neutral'}`}>
                            {b.status === 'rescued' ? `Đã cứu bởi ${b.rescuerAlias}` : `Cần cứu · ${b.authorAlias}`}
                          </span>
                        </div>
                        <div style={{ fontSize: '0.9rem', fontWeight: 600, marginBottom: 6 }}>
                          <MathText text={b.promptExcerpt} />
                        </div>
                        {b.status === 'rescued' && b.rescuerNoteVi && (
                          <div style={{ fontSize: '0.84rem', color: 'var(--green-main)', fontWeight: 600 }}>
                            Lời giải của {b.rescuerAlias}: <MathText text={b.rescuerNoteVi} />
                          </div>
                        )}
                        {b.status === 'open' && !b.isMine && b.question && (
                          <button
                            type="button"
                            className="btn btn-primary btn-compact btn-full"
                            onClick={() => openRescueModal(grp.groupId, b)}
                          >
                            Cứu bồ (+{b.rewardCoins} Xu)
                          </button>
                        )}
                      </div>
                    ))
                  )}
                </div>
              </div>
            );
          })
        )}
      </section>
        </div>
      </div>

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

      {rescueModal && rescueModal.bounty.question && (
        <div className="modal-backdrop" role="dialog" aria-modal="true">
          <form className="modal-sheet" onSubmit={handleSubmitRescue}>
            <h3 className="section-heading">
              <span>Cứu bồ cho {rescueModal.bounty.authorAlias}</span>
              <span className="pill pill-amber">+{rescueModal.bounty.rewardCoins} Xu</span>
            </h3>
            <MathText
              as="p"
              text={rescueModal.bounty.question.prompt}
              style={{ marginTop: 0, fontWeight: 700, lineHeight: 1.5 }}
            />
            <QuestionFields
              question={rescueModal.bounty.question}
              draft={rescueDraft}
              onChange={setRescueDraft}
            />
            <div style={{ marginTop: 8, marginBottom: 12 }}>
              <label className="field-label" htmlFor="rescue-note-input">
                Viết 1-2 dòng cách giải dễ hiểu cho bạn mình
              </label>
              <input
                id="rescue-note-input"
                className="input-field"
                value={rescueExplanation}
                onChange={(e) => setRescueExplanation(e.target.value)}
                placeholder="VD: Đạo hàm 3x² - 3 = 0 tại x = -1 rồi thay vào hàm..."
                minLength={8}
                required
              />
            </div>
            <div className="grid-2">
              <button
                type="button"
                className="btn btn-secondary btn-compact"
                onClick={() => setRescueModal(null)}
              >
                Đóng
              </button>
              <button
                type="submit"
                className="btn btn-primary btn-compact"
                disabled={
                  busyActionId !== null ||
                  !isAnswerDraftComplete(rescueModal.bounty.question, rescueDraft) ||
                  rescueExplanation.trim().length < 8
                }
              >
                Gửi lời giải (+15 Xu)
              </button>
            </div>
          </form>
        </div>
      )}
    </div>
  );
};
