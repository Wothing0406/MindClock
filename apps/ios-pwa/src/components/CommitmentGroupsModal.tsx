import React, { useEffect, useState } from 'react';
import { iosApi } from '../lib/apiClient';
import { ALL_THPT_SUBJECTS, getSubjectLabelVi } from '../lib/catalog';
import { detectIosEnvironment, triggerIosShortcutUrl } from '../lib/iosBridge';
import { loadOfflineDeck } from '../lib/offlineStore';
import { soundEngine } from '../lib/soundEngine';
import {
  CommunityStudentCard,
  GroupMistakeBountyItem,
  GroupWakeupFeedItem,
  HubData,
  QuestionAnswerDraft,
  ScheduleConflictInfo,
} from '../types';
import { loadStoredMistakes } from './AiPracticeAndTutorScreen';
import { MamSangPetBadge } from './AvatarBadgeView';
import { MathText } from './MathText';
import {
  QuestionFields,
  createEmptyAnswerDraft,
  isAnswerDraftComplete,
} from './QuestionFields';

interface CommitmentGroupsModalProps {
  hub: HubData;
  onRefreshHub: () => Promise<void>;
  onOpenPracticeExam?: (subjectCode?: string) => void;
  onClose: () => void;
}

export const CommitmentGroupsModal: React.FC<CommitmentGroupsModalProps> = ({
  hub,
  onRefreshHub,
  onOpenPracticeExam,
  onClose,
}) => {
  const env = detectIosEnvironment();
  const [selectedGroupIdx, setSelectedGroupIdx] = useState(0);
  const [groupName, setGroupName] = useState('');
  const [petName, setPetName] = useState('Mầm Sáng');
  const [joinCode, setJoinCode] = useState('');
  const [busy, setBusy] = useState(false);
  const [noticeVi, setNoticeVi] = useState<string | null>(null);
  const [errorVi, setErrorVi] = useState<string | null>(null);

  const [wakeupFeed, setWakeupFeed] = useState<GroupWakeupFeedItem[]>([]);
  const [friends, setFriends] = useState<CommunityStudentCard[]>([]);

  // Hẹn chuông học nhóm & Hũ Kèo
  const [pactTime, setPactTime] = useState('20:00');
  const [pactSubject, setPactSubject] = useState('TOAN');
  const [pactStake, setPactStake] = useState<number>(20);
  const [conflictModal, setConflictModal] = useState<{
    scheduleId: string;
    info: ScheduleConflictInfo;
  } | null>(null);

  // Báo bận hôm nay
  const [showBusyDialog, setShowBusyDialog] = useState(false);

  // Đăng câu nhờ cứu (chọn câu cụ thể + ghi chú)
  const [showPostBountyBox, setShowPostBountyBox] = useState(false);
  const [chosenQuestionId, setChosenQuestionId] = useState<string>('');
  const [bountyAskNote, setBountyAskNote] = useState<string>('');

  // Giải cứu câu bạn bè
  const [activeBounty, setActiveBounty] = useState<GroupMistakeBountyItem | null>(null);
  const [bountyDraft, setBountyDraft] = useState<QuestionAnswerDraft>(() =>
    createEmptyAnswerDraft(null)
  );
  const [bountyExplanation, setBountyExplanation] = useState('');

  useEffect(() => {
    iosApi
      .fetchGroupWakeupFeed()
      .then((items) => setWakeupFeed(items))
      .catch(() => undefined);
    iosApi
      .fetchFriends()
      .then((list) => setFriends(list))
      .catch(() => undefined);
  }, [hub.groups.length]);

  const deck = loadOfflineDeck();
  const mistakes = loadStoredMistakes();
  const candidateQuestions = [
    ...mistakes.map((m) => ({
      questionId: m.questionId,
      labelVi: `[Câu từng sai · ${getSubjectLabelVi(m.subjectCode)}] ${m.stem.slice(0, 72)}`,
    })),
    ...deck.map((q) => ({
      questionId: q.questionId,
      labelVi: `[${q.subjectLabelVi}] ${q.prompt.slice(0, 72)}`,
    })),
  ];

  const activeGroup = hub.groups[selectedGroupIdx] || hub.groups[0] || null;

  const handleCreateGroup = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!groupName.trim() || busy) return;
    setBusy(true);
    setErrorVi(null);
    try {
      await iosApi.createGroup({ name: groupName.trim(), petName: petName.trim() || 'Mầm Sáng' });
      setGroupName('');
      soundEngine.playSuccessChime();
      await onRefreshHub();
    } catch (err) {
      setErrorVi(err instanceof Error ? err.message : 'Chưa tạo được nhóm.');
    } finally {
      setBusy(false);
    }
  };

  const handleJoinCode = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!joinCode.trim() || busy) return;
    setBusy(true);
    setErrorVi(null);
    try {
      await iosApi.joinGroupByCode(joinCode.trim().toUpperCase());
      setJoinCode('');
      soundEngine.playSuccessChime();
      await onRefreshHub();
    } catch (err) {
      setErrorVi(err instanceof Error ? err.message : 'Mã nhóm chưa đúng.');
    } finally {
      setBusy(false);
    }
  };

  const handleAcceptPact = async (
    scheduleId: string,
    resolution: 'check' | 'merge' | 'shift_15m' | 'replace' = 'check'
  ) => {
    setBusy(true);
    setErrorVi(null);
    try {
      const res = await iosApi.acceptGroupSchedule(scheduleId, resolution);
      if (res.status === 'conflict_detected' && res.conflict) {
        setConflictModal({ scheduleId, info: res.conflict });
        setBusy(false);
        return;
      }
      setConflictModal(null);
      soundEngine.playRewardChime('correct');
      if (env.isIos && res.shortcutUrl) {
        triggerIosShortcutUrl(res.shortcutUrl);
      }
      setNoticeVi('Đã nhận kèo hẹn học nhóm & bật chuông nhắc!');
      await onRefreshHub();
    } catch (err) {
      setErrorVi(err instanceof Error ? err.message : 'Chưa nhận được kèo hẹn học.');
    } finally {
      setBusy(false);
    }
  };

  const handlePostSelectedBounty = async () => {
    if (!activeGroup || busy) return;
    const qid = chosenQuestionId || candidateQuestions[0]?.questionId || 'mc_ios_toan_mcq_01';
    setBusy(true);
    setErrorVi(null);
    try {
      await iosApi.createGroupBounty(activeGroup.groupId, {
        questionId: qid,
        noteVi: bountyAskNote.trim() || undefined,
      });
      setShowPostBountyBox(false);
      setBountyAskNote('');
      setNoticeVi('Đã đăng câu hỏi lên Bảng Cứu Bồ nhóm (+15 Xu cho bạn giải đúng)!');
      await onRefreshHub();
    } catch (err) {
      setErrorVi(err instanceof Error ? err.message : 'Chưa đăng được câu hỏi lên nhóm.');
    } finally {
      setBusy(false);
    }
  };

  const handleSubmitRescue = async () => {
    if (!activeBounty || !activeBounty.question || busy) return;
    if (bountyExplanation.trim().length < 8) {
      setErrorVi('Bạn viết ít nhất 1–2 dòng giải thích ngắn để bạn mình hiểu cách làm nhé.');
      return;
    }
    setBusy(true);
    setErrorVi(null);
    try {
      const q = activeBounty.question;
      const res = await iosApi.rescueGroupBounty(activeBounty.groupId, activeBounty.bountyId, {
        chosenOptionIndex:
          q.questionFormat === 'multiple_choice'
            ? (bountyDraft.chosenOptionIndex ?? 0)
            : undefined,
        trueFalseChoices:
          q.questionFormat === 'true_false'
            ? bountyDraft.trueFalseChoices.map(Boolean)
            : undefined,
        shortAnswerText:
          q.questionFormat === 'short_answer' ? bountyDraft.shortAnswerText.trim() : undefined,
        explanationVi: bountyExplanation.trim(),
      });
      soundEngine.playRewardChime('streak');
      setNoticeVi(res.messageVi);
      setActiveBounty(null);
      setBountyExplanation('');
      await onRefreshHub();
    } catch (err) {
      setErrorVi(err instanceof Error ? err.message : 'Đáp án cứu bồ chưa chính xác.');
    } finally {
      setBusy(false);
    }
  };

  return (
    <div className="modal-backdrop" role="dialog" aria-modal="true" aria-label="Nhóm giữ chuỗi và Mầm Sáng">
      <div className="modal-sheet" style={{ maxWidth: 680 }}>
        <div className="row-between" style={{ marginBottom: 10 }}>
          <div>
            <span className="pill pill-green">Tối đa 3 nhóm · 4 bạn / nhóm</span>
            <h2 className="section-heading" style={{ marginTop: 6, marginBottom: 0 }}>
              Nhóm Giữ Chuỗi &amp; Mầm Sáng
            </h2>
          </div>
          <button type="button" className="btn btn-ghost btn-compact" onClick={onClose}>
            Đóng
          </button>
        </div>

        {noticeVi && (
          <div className="notice-banner notice-ok">
            <span>{noticeVi}</span>
          </div>
        )}
        {errorVi && (
          <div className="notice-banner notice-warn">
            <span>{errorVi}</span>
          </div>
        )}

        {hub.incomingGroupInvites.length > 0 && (
          <div className="sub-box-amber" style={{ marginBottom: 12 }}>
            <strong>Lời mời vào nhóm mới</strong>
            {hub.incomingGroupInvites.map((inv) => (
              <div key={inv.inviteId} className="row-between" style={{ marginTop: 8 }}>
                <span>
                  <strong>{inv.inviterAlias}</strong> mời bạn vào nhóm <strong>{inv.groupName}</strong>
                </span>
                <div style={{ display: 'flex', gap: 6 }}>
                  <button
                    type="button"
                    className="btn btn-primary btn-compact"
                    onClick={async () => {
                      await iosApi.respondGroupInvite(inv.inviteId, 'accept');
                      await onRefreshHub();
                    }}
                  >
                    Đồng ý
                  </button>
                  <button
                    type="button"
                    className="btn btn-ghost btn-compact"
                    onClick={async () => {
                      await iosApi.respondGroupInvite(inv.inviteId, 'decline');
                      await onRefreshHub();
                    }}
                  >
                    Từ chối
                  </button>
                </div>
              </div>
            ))}
          </div>
        )}

        {hub.groups.length > 1 && (
          <div className="weekday-row" style={{ marginBottom: 12 }}>
            {hub.groups.map((g, idx) => (
              <button
                key={g.groupId}
                type="button"
                className={`day-chip ${idx === selectedGroupIdx ? 'day-chip-active' : ''}`}
                style={{ padding: '0 12px' }}
                onClick={() => setSelectedGroupIdx(idx)}
              >
                {g.name}
              </button>
            ))}
          </div>
        )}

        {activeGroup ? (
          <div style={{ display: 'grid', gap: 12, marginBottom: 14 }}>
            <div className="sub-box-soft">
              <div className="row-between" style={{ flexWrap: 'wrap', gap: 10 }}>
                <div style={{ display: 'flex', alignItems: 'center', gap: 12 }}>
                  <MamSangPetBadge
                    awakeCount={activeGroup.awakeCountToday}
                    memberCount={activeGroup.memberCount}
                    size={54}
                  />
                  <div>
                    <div style={{ fontWeight: 800, fontSize: '1.05rem' }}>
                      {activeGroup.name} · Thú cưng {activeGroup.petName}
                    </div>
                    <div style={{ fontSize: '0.84rem', color: 'var(--ink-muted)' }}>
                      Mã nhóm: <strong>{activeGroup.groupCode}</strong> · Hôm nay:{' '}
                      <strong>
                        {activeGroup.awakeCountToday}/{activeGroup.memberCount} bạn đã dậy
                      </strong>
                    </div>
                  </div>
                </div>
                <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
                  <button
                    type="button"
                    className="btn btn-secondary btn-compact"
                    onClick={async () => {
                      if (navigator.clipboard) {
                        await navigator.clipboard.writeText(activeGroup.groupCode);
                      }
                      setNoticeVi(`Đã chép mã nhóm ${activeGroup.groupCode}!`);
                    }}
                  >
                    Chép mã
                  </button>
                  <button
                    type="button"
                    className="btn btn-secondary btn-compact"
                    onClick={() => setShowBusyDialog((v) => !v)}
                  >
                    Báo bận hôm nay
                  </button>
                  <button
                    type="button"
                    className="btn btn-ghost btn-compact"
                    onClick={async () => {
                      await iosApi.setPrimaryGroup(activeGroup.groupId);
                      setNoticeVi(`Đã đặt "${activeGroup.name}" làm nhóm chính.`);
                    }}
                  >
                    Đặt nhóm chính
                  </button>
                </div>
              </div>

              {showBusyDialog && (
                <div className="sub-box" style={{ marginTop: 10 }}>
                  <div style={{ fontSize: '0.86rem', marginBottom: 8 }}>
                    <strong>Xin nghỉ phép giữ chuỗi nhóm hôm nay:</strong> Dùng khi bạn có lịch thi sớm, ốm hoặc việc gia đình để cả nhóm không mất chuỗi oan.
                  </div>
                  <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
                    {(
                      [
                        { id: 'exam', label: 'Lịch thi / Kiểm tra' },
                        { id: 'sick', label: 'Nghỉ ốm cần ngủ bù' },
                        { id: 'family', label: 'Việc gia đình' },
                      ] as const
                    ).map((r) => (
                      <button
                        key={r.id}
                        type="button"
                        className="btn btn-amber btn-compact"
                        onClick={async () => {
                          try {
                            await iosApi.reportGroupBusyToday(activeGroup.groupId, r.id);
                            setShowBusyDialog(false);
                            setNoticeVi('Đã ghi nhận báo bận hôm nay để bảo vệ chuỗi nhóm.');
                            await onRefreshHub();
                          } catch (err) {
                            setErrorVi(
                              err instanceof Error ? err.message : 'Chưa gửi được báo bận.'
                            );
                          }
                        }}
                      >
                        {r.label}
                      </button>
                    ))}
                  </div>
                </div>
              )}

              <div style={{ display: 'flex', flexWrap: 'wrap', gap: 6, marginTop: 10 }}>
                {activeGroup.members.map((m) => (
                  <span
                    key={m.userId}
                    className={`pill ${m.awakeToday ? 'pill-green' : 'pill-neutral'}`}
                  >
                    {m.alias}: {m.awakeLabelVi}
                  </span>
                ))}
              </div>

              {friends.length > 0 && activeGroup.memberCount < 4 && (
                <div style={{ marginTop: 10, fontSize: '0.83rem' }}>
                  <span style={{ color: 'var(--ink-muted)', marginRight: 6 }}>Mời nhanh bạn bè:</span>
                  {friends
                    .filter((f) => !activeGroup.members.some((m) => m.userId === f.userId))
                    .slice(0, 4)
                    .map((f) => (
                      <button
                        key={f.userId}
                        type="button"
                        className="btn btn-ghost btn-compact"
                        style={{ marginRight: 4 }}
                        onClick={async () => {
                          try {
                            await iosApi.inviteFriendToGroup(activeGroup.groupId, f.userId);
                            setNoticeVi(`Đã gửi lời mời nhóm cho ${f.alias}.`);
                          } catch (err) {
                            setErrorVi(
                              err instanceof Error ? err.message : 'Chưa gửi được lời mời.'
                            );
                          }
                        }}
                      >
                        + {f.alias}
                      </button>
                    ))}
                </div>
              )}
            </div>

            <div className="sub-box-soft">
              <div className="row-between" style={{ marginBottom: 8, flexWrap: 'wrap', gap: 6 }}>
                <strong>Hẹn Chuông Học Nhóm &amp; Hũ Kèo</strong>
                {onOpenPracticeExam && (
                  <button
                    type="button"
                    className="btn btn-secondary btn-compact"
                    onClick={() => {
                      onClose();
                      onOpenPracticeExam(pactSubject);
                    }}
                  >
                    Làm đề nhóm 12 câu
                  </button>
                )}
              </div>

              <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap', marginBottom: 10 }}>
                <input
                  type="time"
                  className="input-field"
                  style={{ width: 125 }}
                  value={pactTime}
                  onChange={(e) => setPactTime(e.target.value)}
                />
                <select
                  aria-label="Môn hẹn học nhóm"
                  className="input-field"
                  style={{ width: 'auto', flex: 1, minWidth: 130 }}
                  value={pactSubject}
                  onChange={(e) => setPactSubject(e.target.value)}
                >
                  {ALL_THPT_SUBJECTS.map((s) => (
                    <option key={s.code} value={s.code}>
                      Môn {s.labelVi}
                    </option>
                  ))}
                </select>
                <button
                  type="button"
                  className={`btn btn-compact ${pactStake === 20 ? 'btn-amber' : 'btn-secondary'}`}
                  onClick={() => setPactStake((s) => (s === 20 ? 0 : 20))}
                >
                  {pactStake === 20 ? 'Góp Hũ Kèo 20 Xu' : 'Không góp Xu'}
                </button>
                <button
                  type="button"
                  className="btn btn-primary btn-compact"
                  disabled={busy}
                  onClick={async () => {
                    setBusy(true);
                    setErrorVi(null);
                    try {
                      await iosApi.createGroupSchedule(activeGroup.groupId, {
                        localTime: pactTime,
                        weekdays: [1, 2, 3, 4, 5, 6, 7],
                        subjectCode: pactSubject,
                        label: `Hẹn học nhóm ${activeGroup.name}`,
                        stakeCoins: pactStake,
                      });
                      soundEngine.playSuccessChime();
                      setNoticeVi('Đã gửi kèo hẹn giờ học tới cả nhóm!');
                      await onRefreshHub();
                    } catch (err) {
                      setErrorVi(err instanceof Error ? err.message : 'Chưa tạo được kèo hẹn giờ.');
                    } finally {
                      setBusy(false);
                    }
                  }}
                >
                  Tạo kèo hẹn giờ
                </button>
              </div>

              {activeGroup.schedules.map((sc) => (
                <div key={sc.scheduleId} className="sub-box" style={{ marginBottom: 8 }}>
                  <div className="row-between" style={{ flexWrap: 'wrap', gap: 6 }}>
                    <div>
                      <strong>
                        {sc.localTime} · Môn {sc.subjectLabelVi}
                      </strong>
                      <div style={{ fontSize: '0.8rem', color: 'var(--ink-muted)' }}>
                        Người rủ: {sc.creatorAlias}
                        {sc.potTotalCoins ? ` · Hũ kèo: ${sc.potTotalCoins} Xu` : ''}
                      </div>
                    </div>
                    {sc.myDecision === 'accepted' ? (
                      <span className="pill pill-green">Đã nhận kèo &amp; bật chuông</span>
                    ) : (
                      <button
                        type="button"
                        className="btn btn-amber btn-compact"
                        disabled={busy}
                        onClick={() => void handleAcceptPact(sc.scheduleId, 'check')}
                      >
                        Nhận kèo{sc.stakeCoins ? ` (${sc.stakeCoins} Xu)` : ''}
                      </button>
                    )}
                  </div>
                </div>
              ))}
            </div>

            <div className="sub-box-soft">
              <div className="row-between" style={{ marginBottom: 8, flexWrap: 'wrap', gap: 6 }}>
                <strong>Bảng Cứu Bồ Lỗi Sai (+15 Xu)</strong>
                <button
                  type="button"
                  className="btn btn-secondary btn-compact"
                  onClick={() => {
                    if (!chosenQuestionId && candidateQuestions[0]) {
                      setChosenQuestionId(candidateQuestions[0].questionId);
                    }
                    setShowPostBountyBox((v) => !v);
                  }}
                >
                  {showPostBountyBox ? 'Ẩn khung đăng' : '+ Chọn câu nhờ nhóm cứu'}
                </button>
              </div>

              {showPostBountyBox && (
                <div className="sub-box" style={{ marginBottom: 10 }}>
                  <label className="field-label" htmlFor="bounty-q-select">
                    Chọn câu bạn đang vướng (từ Sổ tay lỗi sai hoặc bộ câu ôn tập)
                  </label>
                  <select
                    id="bounty-q-select"
                    className="input-field"
                    style={{ marginBottom: 8 }}
                    value={chosenQuestionId}
                    onChange={(e) => setChosenQuestionId(e.target.value)}
                  >
                    {candidateQuestions.map((cq) => (
                      <option key={cq.questionId} value={cq.questionId}>
                        {cq.labelVi}
                      </option>
                    ))}
                  </select>
                  <input
                    type="text"
                    className="input-field"
                    style={{ marginBottom: 8 }}
                    placeholder="Ghi chú chỗ bạn đang kẹt (VD: Chưa hiểu bước tìm vectơ pháp tuyến)..."
                    value={bountyAskNote}
                    onChange={(e) => setBountyAskNote(e.target.value)}
                  />
                  <button
                    type="button"
                    className="btn btn-primary btn-compact"
                    disabled={busy}
                    onClick={handlePostSelectedBounty}
                  >
                    Đăng lên nhóm
                  </button>
                </div>
              )}

              {(activeGroup.bounties || []).length === 0 ? (
                <div style={{ fontSize: '0.84rem', color: 'var(--ink-muted)' }}>
                  Chưa có câu hỏi nào đang chờ cứu bồ trong nhóm.
                </div>
              ) : (
                (activeGroup.bounties || []).slice(0, 6).map((b) => (
                  <div key={b.bountyId} className="sub-box" style={{ marginBottom: 8 }}>
                    <div className="row-between" style={{ marginBottom: 4 }}>
                      <span className="pill pill-amber">
                        {b.subjectLabelVi} · +{b.rewardCoins} Xu
                      </span>
                      <span style={{ fontSize: '0.78rem', color: 'var(--ink-muted)' }}>
                        {b.authorAlias} nhờ gỡ rối
                      </span>
                    </div>
                    <div style={{ fontSize: '0.9rem', marginBottom: 6 }}>
                      <MathText text={b.promptExcerpt} />
                    </div>
                    {b.status === 'rescued' ? (
                      <div style={{ fontSize: '0.83rem', color: 'var(--green-main)' }}>
                        <strong>{b.rescuerAlias}</strong> đã giải cứu: {b.rescuerNoteVi}
                      </div>
                    ) : !b.isMine && b.question ? (
                      <button
                        type="button"
                        className="btn btn-primary btn-compact"
                        onClick={() => {
                          setActiveBounty(b);
                          setBountyDraft(createEmptyAnswerDraft(b.question));
                          setBountyExplanation('');
                        }}
                      >
                        Giải cứu bạn (+{b.rewardCoins} Xu)
                      </button>
                    ) : (
                      <span style={{ fontSize: '0.8rem', color: 'var(--ink-muted)' }}>
                        Đang chờ bạn cùng nhóm hỗ trợ...
                      </span>
                    )}
                  </div>
                ))
              )}
            </div>

            {wakeupFeed.length > 0 && (
              <div className="sub-box-soft">
                <strong style={{ display: 'block', marginBottom: 6 }}>
                  Nhật ký bạn cùng nhóm dậy đúng giờ
                </strong>
                {wakeupFeed.slice(0, 5).map((wf) => (
                  <div
                    key={wf.id}
                    className="row-between"
                    style={{ fontSize: '0.83rem', padding: '4px 0' }}
                  >
                    <span>
                      <strong>{wf.alias}</strong> ({wf.groupName})
                    </span>
                    <span className="pill pill-green">
                      {wf.statusLabelVi} · {wf.localDate}
                    </span>
                  </div>
                ))}
              </div>
            )}

            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
              <span style={{ fontSize: '0.78rem', color: 'var(--ink-muted)' }}>
                Chuỗi cá nhân và Chuỗi nhóm tính độc lập, không làm mất chuỗi cá nhân của bạn.
              </span>
              <button
                type="button"
                className="btn btn-ghost btn-compact"
                style={{ color: 'var(--danger)' }}
                onClick={async () => {
                  await iosApi.leaveCommitmentGroup(activeGroup.groupId);
                  setSelectedGroupIdx(0);
                  await onRefreshHub();
                }}
              >
                Rời nhóm này
              </button>
            </div>
          </div>
        ) : null}

        {hub.groups.length < 3 && (
          <div className="grid-2">
            <form onSubmit={handleCreateGroup} className="sub-box-soft" style={{ marginBottom: 0 }}>
              <strong style={{ display: 'block', marginBottom: 6 }}>Tạo nhóm mới</strong>
              <input
                type="text"
                className="input-field"
                style={{ marginBottom: 6 }}
                placeholder="Tên nhóm (VD: Tổ 1 Lớp 12A)"
                value={groupName}
                onChange={(e) => setGroupName(e.target.value)}
              />
              <input
                type="text"
                className="input-field"
                style={{ marginBottom: 8 }}
                placeholder="Tên thú cưng (VD: Mầm Sáng)"
                value={petName}
                onChange={(e) => setPetName(e.target.value)}
              />
              <button type="submit" className="btn btn-primary btn-compact btn-full" disabled={busy}>
                Tạo nhóm
              </button>
            </form>

            <form onSubmit={handleJoinCode} className="sub-box-soft" style={{ marginBottom: 0 }}>
              <strong style={{ display: 'block', marginBottom: 6 }}>Vào nhóm bằng mã 6 ký tự</strong>
              <input
                type="text"
                className="input-field"
                style={{ marginBottom: 8, textTransform: 'uppercase' }}
                placeholder="VD: MC89AB"
                value={joinCode}
                onChange={(e) => setJoinCode(e.target.value)}
              />
              <button
                type="submit"
                className="btn btn-secondary btn-compact btn-full"
                disabled={busy}
              >
                Tham gia nhóm
              </button>
            </form>
          </div>
        )}

        {conflictModal && (
          <div className="sub-box-amber" style={{ marginTop: 12 }}>
            <strong>Trùng giờ báo thức hiện có:</strong>
            <p style={{ fontSize: '0.88rem', margin: '6px 0' }}>{conflictModal.info.messageVi}</p>
            <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
              <button
                type="button"
                className="btn btn-primary btn-compact"
                onClick={() => void handleAcceptPact(conflictModal.scheduleId, 'merge')}
              >
                Gộp chung 1 chuông
              </button>
              <button
                type="button"
                className="btn btn-secondary btn-compact"
                onClick={() => void handleAcceptPact(conflictModal.scheduleId, 'shift_15m')}
              >
                Lùi 15 phút ({conflictModal.info.shiftedTime})
              </button>
              <button
                type="button"
                className="btn btn-ghost btn-compact"
                onClick={() => setConflictModal(null)}
              >
                Hủy
              </button>
            </div>
          </div>
        )}

        {activeBounty && activeBounty.question && (
          <div className="sub-box" style={{ marginTop: 12, borderWidth: 2 }}>
            <div className="row-between" style={{ marginBottom: 8 }}>
              <strong>Giải cứu câu hỏi của {activeBounty.authorAlias}</strong>
              <button
                type="button"
                className="btn btn-ghost btn-compact"
                onClick={() => setActiveBounty(null)}
              >
                Đóng
              </button>
            </div>
            <div style={{ fontWeight: 700, marginBottom: 10 }}>
              <MathText text={activeBounty.question.prompt} />
            </div>
            <QuestionFields
              question={activeBounty.question}
              draft={bountyDraft}
              onChange={setBountyDraft}
            />
            <textarea
              className="input-field"
              rows={2}
              style={{ marginTop: 8, marginBottom: 8 }}
              placeholder="Giải thích ngắn gọn 1–2 dòng cách làm để bạn mình hiểu bài..."
              value={bountyExplanation}
              onChange={(e) => setBountyExplanation(e.target.value)}
            />
            <button
              type="button"
              className="btn btn-primary btn-full"
              disabled={busy || !isAnswerDraftComplete(activeBounty.question, bountyDraft)}
              onClick={handleSubmitRescue}
            >
              Gửi lời giải &amp; Nhận +{activeBounty.rewardCoins} Xu
            </button>
          </div>
        )}
      </div>
    </div>
  );
};
