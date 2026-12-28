import React, { useCallback, useEffect, useState } from 'react';
import { buildFallbackCommitmentHubFromHubData, iosApi } from '../lib/apiClient';
import { ALL_THPT_SUBJECTS, getSubjectLabelVi } from '../lib/catalog';
import { detectIosEnvironment, launchShortcutWithPermissionGuard } from '../lib/iosBridge';
import { loadOfflineDeck } from '../lib/offlineStore';
import { isSignedIcloudShortcutUrl, openIosCalendarSync } from '../lib/shortcutCatalog';
import { soundEngine } from '../lib/soundEngine';
import {
  CommitmentGroupHubWire,
  CommunityStudentCard,
  FriendRequestItem,
  GroupMistakeBountyItem,
  GroupWakeupFeedItem,
  HubData,
  QuestionAnswerDraft,
  ScheduleConflictInfo,
} from '../types';
import { loadStoredMistakes } from './AiPracticeAndTutorScreen';
import { AvatarBadgeView, MamPetView } from './AvatarBadgeView';
import { MathText } from './MathText';
import { GroupPixelChatCard } from './GroupPixelChatCard';
import { ExamMatrixVaultPanel } from './ExamMatrixVaultPanel';
import {
  QuestionFields,
  createEmptyAnswerDraft,
  isAnswerDraftComplete,
} from './QuestionFields';

interface CommitmentGroupsModalProps {
  hub: HubData;
  initialCommitmentHub?: CommitmentGroupHubWire | null;
  onCommitmentHubUpdated?: (next: CommitmentGroupHubWire) => void;
  onRefreshHub: () => Promise<void>;
  onOpenPracticeExam?: (opts: { subjectCode?: string; questionCount?: number; timedExam?: boolean }) => void;
  onOpenGroupCafeRoom?: (opts: { channelId: string; groupName: string; subjectCode?: string }) => void;
  onClose: () => void;
}

const PRESET_GROUP_STUDY_TIMES = ['19:30', '20:00', '20:30', '21:00'];

export const CommitmentGroupsModal: React.FC<CommitmentGroupsModalProps> = ({
  hub,
  initialCommitmentHub,
  onCommitmentHubUpdated,
  onRefreshHub,
  onOpenPracticeExam,
  onOpenGroupCafeRoom,
  onClose,
}) => {
  const env = detectIosEnvironment();
  const [cgHub, setCgHub] = useState<CommitmentGroupHubWire>(() =>
    initialCommitmentHub && initialCommitmentHub.groups.length > 0
      ? initialCommitmentHub
      : buildFallbackCommitmentHubFromHubData(hub)
  );
  const [selectedGroupIdx, setSelectedGroupIdx] = useState(0);
  const [showCreateOrJoinForm, setShowCreateOrJoinForm] = useState<'none' | 'create' | 'join'>('none');
  const [groupName, setGroupName] = useState('');
  const [petName, setPetName] = useState('Mầm Sáng');
  const [joinCode, setJoinCode] = useState('');
  const [busy, setBusy] = useState(false);
  const [noticeVi, setNoticeVi] = useState<string | null>(null);
  const [errorVi, setErrorVi] = useState<string | null>(null);
  const [confirmDisband, setConfirmDisband] = useState(false);

  const [wakeupFeed, setWakeupFeed] = useState<GroupWakeupFeedItem[]>([]);
  const [friends, setFriends] = useState<CommunityStudentCard[]>([]);
  const [incomingFriendReqs, setIncomingFriendReqs] = useState<FriendRequestItem[]>([]);
  const [friendSearchQuery, setFriendSearchQuery] = useState('');
  const [friendSearchResults, setFriendSearchResults] = useState<CommunityStudentCard[]>([]);
  const [friendSearchDone, setFriendSearchDone] = useState(false);
  const [searchingFriends, setSearchingFriends] = useState(false);
  const [sendingFriendId, setSendingFriendId] = useState<string | null>(null);
  const [sentFriendIds, setSentFriendIds] = useState<Record<string, boolean>>({});

  // Hẹn chuông học nhóm & Hũ Kèo
  const [pactTime, setPactTime] = useState('20:00');
  const [pactSubject, setPactSubject] = useState('TOAN');
  const [pactStake, setPactStake] = useState<number>(20);
  const [groupConsensus, setGroupConsensus] = useState<{
    subjectCode: string;
    subjectLabelVi: string;
    reasonVi: string;
  } | null>(null);
  const [conflictModal, setConflictModal] = useState<{
    scheduleId: string;
    info: ScheduleConflictInfo;
  } | null>(null);

  useEffect(() => {
    const gid = cgHub.groups[0]?.groupId;
    if (!gid) {
      setGroupConsensus(null);
      return;
    }
    let mounted = true;
    iosApi
      .fetchGroupDailySubject(gid)
      .then((res) => {
        if (mounted && res.recommended) {
          setGroupConsensus(res.recommended);
        }
      })
      .catch(() => undefined);
    return () => {
      mounted = false;
    };
  }, [cgHub.groups]);

  // Báo bận hôm nay
  const [showBusyDialog, setShowBusyDialog] = useState(false);

  // Đăng câu nhờ cứu
  const [showPostBountyBox, setShowPostBountyBox] = useState(false);
  const [chosenQuestionId, setChosenQuestionId] = useState<string>('');
  const [bountyAskNote, setBountyAskNote] = useState<string>('');

  // Giải cứu câu bạn bè
  const [activeBounty, setActiveBounty] = useState<GroupMistakeBountyItem | null>(null);
  const [bountyDraft, setBountyDraft] = useState<QuestionAnswerDraft>(() =>
    createEmptyAnswerDraft(null)
  );
  const [bountyExplanation, setBountyExplanation] = useState('');

  const reloadCommitmentData = useCallback(async () => {
    try {
      const fresh = await iosApi.fetchCommitmentGroupHub();
      // Gộp thêm trạng thái awakeToday từ hub.groups nếu có
      const mergedGroups = fresh.groups.map((fg) => {
        const legacy = hub.groups.find((lg) => lg.groupId === fg.groupId);
        return {
          ...fg,
          members: fg.members.map((m) => {
            const lm = legacy?.members.find((x) => x.userId === m.userId);
            return {
              ...m,
              awakeToday: m.awakeToday ?? lm?.awakeToday,
              awakeLabelVi: m.awakeLabelVi || lm?.awakeLabelVi,
            };
          }),
          schedules: fg.schedules.length > 0 ? fg.schedules : legacy?.schedules || [],
          bounties: fg.bounties.length > 0 ? fg.bounties : legacy?.bounties || [],
        };
      });
      const mergedHub: CommitmentGroupHubWire = {
        ...fresh,
        groups: mergedGroups,
        group: mergedGroups.find((g) => g.isPrimary) || mergedGroups[0] || null,
      };
      setCgHub(mergedHub);
      onCommitmentHubUpdated?.(mergedHub);
    } catch {
      setCgHub(buildFallbackCommitmentHubFromHubData(hub));
    }
  }, [hub, onCommitmentHubUpdated]);

  useEffect(() => {
    void reloadCommitmentData();
    iosApi
      .fetchGroupWakeupFeed()
      .then((items) => setWakeupFeed(items))
      .catch(() => undefined);
    iosApi
      .fetchFriends()
      .then((list) => setFriends(list))
      .catch(() => undefined);
    iosApi
      .fetchFriendRequests()
      .then((res) => setIncomingFriendReqs(res.incoming))
      .catch(() => undefined);
  }, [reloadCommitmentData]);

  const deck = loadOfflineDeck();
  const mistakes = loadStoredMistakes();
  const candidateQuestions = [
    ...mistakes.map((m) => ({
      questionId: m.questionId,
      labelVi: `[Câu sai · ${getSubjectLabelVi(m.subjectCode)}] ${m.stem.slice(0, 72)}`,
    })),
    ...deck.map((q) => ({
      questionId: q.questionId,
      labelVi: `[${q.subjectLabelVi}] ${q.prompt.slice(0, 72)}`,
    })),
  ];

  const groups = cgHub.groups;
  const activeGroup = groups[selectedGroupIdx] || groups[0] || null;
  const pet = activeGroup?.pet || null;

  const refreshAll = async () => {
    await onRefreshHub();
    await reloadCommitmentData();
  };

  const handleCreateGroup = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!groupName.trim() || busy) return;
    setBusy(true);
    setErrorVi(null);
    try {
      await iosApi
        .createCommitmentGroupV1({
          name: groupName.trim(),
          petName: petName.trim() || 'Mầm Sáng',
        })
        .catch(() =>
          iosApi.createGroup({
            name: groupName.trim(),
            petName: petName.trim() || 'Mầm Sáng',
          })
        );
      setGroupName('');
      setShowCreateOrJoinForm('none');
      soundEngine.playSuccessChime();
      setNoticeVi('Đã tạo nhóm giữ chuỗi mới.');
      await refreshAll();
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
    const cleanCode = joinCode.trim().toUpperCase();
    try {
      const reqRes = await iosApi.requestCommitmentGroupJoin(cleanCode);
      setJoinCode('');
      setShowCreateOrJoinForm('none');
      soundEngine.playSuccessChime();
      setNoticeVi(
        reqRes.status === 'pending'
          ? `Đã gửi yêu cầu vào nhóm "${reqRes.groupName}". Trưởng nhóm duyệt là bạn vào ngay!`
          : `Đã tham gia nhóm "${reqRes.groupName}".`
      );
      await refreshAll();
    } catch {
      try {
        await iosApi.joinGroupByCode(cleanCode);
        setJoinCode('');
        setShowCreateOrJoinForm('none');
        soundEngine.playSuccessChime();
        setNoticeVi('Đã tham gia nhóm thành công.');
        await refreshAll();
      } catch (err2) {
        setErrorVi(err2 instanceof Error ? err2.message : 'Mã nhóm không tồn tại.');
      }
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
      soundEngine.unlockAlarmAudioAndWakeLock();
      soundEngine.playRewardChime('correct');
      if (env.isIos && res.shortcutUrl) {
        launchShortcutWithPermissionGuard(res.shortcutUrl, () => {
          const icloudUrl = (hub?.shortcutConfig?.icloudInstallUrl || '').trim();
          if (isSignedIcloudShortcutUrl(icloudUrl)) {
            window.open(icloudUrl, '_blank', 'noopener,noreferrer');
            return;
          }
          openIosCalendarSync(hub?.shortcutConfig?.httpsFeedUrl);
        });
      }
      setNoticeVi('Đã nhận kèo và bật chuông hẹn học nhóm.');
      await refreshAll();
    } catch (err) {
      setErrorVi(err instanceof Error ? err.message : 'Chưa nhận được kèo hẹn học.');
    } finally {
      setBusy(false);
    }
  };

  const handleArmLocalGroupAlarm = async (localTime: string, subjectCode: string, grpName: string) => {
    if (busy) return;
    setBusy(true);
    setErrorVi(null);
    try {
      const created = await iosApi.createAlarm(
        {
          localTime,
          weekdays: [1, 2, 3, 4, 5, 6, 7],
          enabled: true,
          label: `Hẹn học nhóm ${grpName}`,
          subjectCode,
          challengeMode: 'short_review',
        },
        `grp_alarm_${Date.now()}`
      );
      soundEngine.unlockAlarmAudioAndWakeLock();
      soundEngine.playSuccessChime();
      if (env.isIos && created.shortcutUrl) {
        launchShortcutWithPermissionGuard(created.shortcutUrl, () => {
          const icloudUrl = (hub?.shortcutConfig?.icloudInstallUrl || '').trim();
          if (isSignedIcloudShortcutUrl(icloudUrl)) {
            window.open(icloudUrl, '_blank', 'noopener,noreferrer');
            return;
          }
          openIosCalendarSync(hub?.shortcutConfig?.httpsFeedUrl, [
            {
              localTime: created.localTime,
              label: created.label,
              weekdays: created.weekdays,
              alarmId: created.alarmId,
            },
          ]);
        });
      }
      setNoticeVi(`Đã bật chuông nhóm lúc ${localTime}.`);
      await refreshAll();
    } catch (err) {
      setErrorVi(err instanceof Error ? err.message : 'Chưa bật được chuông nhóm.');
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
      setNoticeVi('Đã đăng câu hỏi lên Bảng cứu bồ (+15 Xu cho bạn giải đúng).');
      await refreshAll();
    } catch (err) {
      setErrorVi(err instanceof Error ? err.message : 'Chưa đăng được câu hỏi.');
    } finally {
      setBusy(false);
    }
  };

  const handleSubmitRescue = async () => {
    if (!activeBounty || !activeBounty.question || busy) return;
    if (bountyExplanation.trim().length < 8) {
      setErrorVi('Bạn viết ngắn 1–2 dòng cách giải để bạn cùng nhóm hiểu bài nhé.');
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
      await refreshAll();
    } catch (err) {
      setErrorVi(err instanceof Error ? err.message : 'Đáp án cứu bồ chưa chính xác.');
    } finally {
      setBusy(false);
    }
  };

  return (
    <div
      className="modal-backdrop"
      role="dialog"
      aria-modal="true"
      aria-label="Nhóm giữ chuỗi và Mầm Sáng"
    >
      <div className="modal-sheet" style={{ maxWidth: 680 }}>
        <div className="row-between" style={{ marginBottom: 10 }}>
          <div>
            <span className="pill pill-green">
              Nhóm của bạn ({groups.length}/{cgHub.membershipLimit}) · Tối đa 4 bạn/nhóm
            </span>
            <h2 className="section-heading" style={{ marginTop: 6, marginBottom: 0 }}>
              Nhóm giữ chuỗi &amp; Mầm Sáng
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

        {/* Lời mời kết bạn đến */}
        {incomingFriendReqs.length > 0 && (
          <div className="sub-box-soft" style={{ marginBottom: 12 }}>
            <strong>Lời mời kết bạn</strong>
            {incomingFriendReqs.map((rq) => (
              <div key={rq.requestId} className="row-between" style={{ marginTop: 8, gap: 8 }}>
                <span>
                  <strong>{rq.senderAlias}</strong> muốn kết bạn giữ chuỗi
                </span>
                <div style={{ display: 'flex', gap: 6 }}>
                  <button
                    type="button"
                    className="btn btn-primary btn-compact"
                    disabled={busy}
                    onClick={async () => {
                      setBusy(true);
                      try {
                        await iosApi.respondFriendRequest(rq.requestId, 'accept');
                        setNoticeVi(`Đã kết bạn với ${rq.senderAlias}.`);
                        const [fList, rqData] = await Promise.all([
                          iosApi.fetchFriends(),
                          iosApi.fetchFriendRequests(),
                        ]);
                        setFriends(fList);
                        setIncomingFriendReqs(rqData.incoming);
                      } catch (err) {
                        setErrorVi(err instanceof Error ? err.message : 'Chưa chấp nhận được lời mời.');
                      } finally {
                        setBusy(false);
                      }
                    }}
                  >
                    Đồng ý
                  </button>
                  <button
                    type="button"
                    className="btn btn-ghost btn-compact"
                    disabled={busy}
                    onClick={async () => {
                      setBusy(true);
                      try {
                        await iosApi.respondFriendRequest(rq.requestId, 'decline');
                        const rqData = await iosApi.fetchFriendRequests();
                        setIncomingFriendReqs(rqData.incoming);
                      } catch (err) {
                        setErrorVi(err instanceof Error ? err.message : 'Chưa từ chối được lời mời.');
                      } finally {
                        setBusy(false);
                      }
                    }}
                  >
                    Từ chối
                  </button>
                </div>
              </div>
            ))}
          </div>
        )}

        {/* Tìm & kết bạn trực tiếp */}
        <div className="sub-box-soft" style={{ marginBottom: 12 }}>
          <form
            onSubmit={async (e) => {
              e.preventDefault();
              const cleanQ = friendSearchQuery.trim();
              if (cleanQ.length < 2) {
                setErrorVi('Nhập ít nhất 2 ký tự để tìm bạn.');
                return;
              }
              setSearchingFriends(true);
              setErrorVi(null);
              try {
                const found = await iosApi.searchStudents({ q: cleanQ });
                setFriendSearchResults(found.slice(0, 5));
                setFriendSearchDone(true);
              } catch (err) {
                setErrorVi(err instanceof Error ? err.message : 'Chưa tìm được bạn học.');
              } finally {
                setSearchingFriends(false);
              }
            }}
            style={{ display: 'flex', gap: 6, alignItems: 'center' }}
          >
            <input
              type="text"
              className="input-field"
              style={{ flex: 1, minWidth: 0 }}
              placeholder="Tìm bạn theo tên để kết bạn..."
              value={friendSearchQuery}
              onChange={(e) => {
                setFriendSearchQuery(e.target.value);
                if (friendSearchDone && e.target.value.trim() === '') {
                  setFriendSearchResults([]);
                  setFriendSearchDone(false);
                }
              }}
            />
            <button
              type="submit"
              className="btn btn-secondary btn-compact"
              disabled={searchingFriends}
              style={{ flexShrink: 0 }}
            >
              {searchingFriends ? 'Đang tìm...' : 'Tìm bạn'}
            </button>
          </form>

          {friendSearchDone && friendSearchResults.length === 0 && (
            <p className="muted-sm" style={{ margin: '8px 0 0' }}>
              Chưa thấy bạn phù hợp với từ khóa này.
            </p>
          )}

          {friendSearchResults.length > 0 && (
            <div style={{ display: 'grid', gap: 6, marginTop: 8 }}>
              {friendSearchResults.map((st) => {
                const isAlreadyFriend =
                  st.friendshipStatus === 'friends' ||
                  friends.some((f) => f.userId === st.userId);
                const isPending =
                  sentFriendIds[st.userId] || st.friendshipStatus === 'pending_outgoing';
                return (
                  <div
                    key={st.userId}
                    className="row-between"
                    style={{ gap: 8, paddingTop: 4, borderTop: '1px solid var(--border)' }}
                  >
                    <div style={{ minWidth: 0 }}>
                      <strong style={{ fontSize: '0.88rem', display: 'block' }}>
                        {st.alias}
                      </strong>
                      <span className="muted-sm">{st.gradeLevel}</span>
                    </div>
                    {isAlreadyFriend ? (
                      <span className="pill pill-green">Đã là bạn</span>
                    ) : (
                      <button
                        type="button"
                        className="btn btn-primary btn-compact"
                        disabled={isPending || sendingFriendId === st.userId}
                        style={{ flexShrink: 0 }}
                        onClick={async () => {
                          setSendingFriendId(st.userId);
                          setErrorVi(null);
                          try {
                            await iosApi.sendFriendRequest(st.userId);
                            setSentFriendIds((prev) => ({ ...prev, [st.userId]: true }));
                            setNoticeVi(`Đã gửi lời mời kết bạn cho ${st.alias}.`);
                          } catch (err) {
                            setErrorVi(
                              err instanceof Error ? err.message : 'Chưa gửi được lời mời kết bạn.'
                            );
                          } finally {
                            setSendingFriendId(null);
                          }
                        }}
                      >
                        {isPending
                          ? 'Đã gửi'
                          : sendingFriendId === st.userId
                            ? 'Đang gửi...'
                            : 'Kết bạn'}
                      </button>
                    )}
                  </div>
                );
              })}
            </div>
          )}
        </div>

        {/* Lời mời vào nhóm */}
        {cgHub.incomingInvites.length > 0 && (
          <div className="sub-box-amber" style={{ marginBottom: 12 }}>
            <strong>Lời mời vào nhóm</strong>
            {cgHub.incomingInvites.map((inv) => (
              <div key={inv.inviteId} className="row-between" style={{ marginTop: 8 }}>
                <span>
                  <strong>{inv.inviterAlias}</strong> mời bạn vào <strong>{inv.groupName}</strong>
                </span>
                <div style={{ display: 'flex', gap: 6 }}>
                  <button
                    type="button"
                    className="btn btn-primary btn-compact"
                    onClick={async () => {
                      await iosApi
                        .respondCommitmentInviteV1(inv.inviteId, 'accept')
                        .catch(() => iosApi.respondGroupInvite(inv.inviteId, 'accept'));
                      await refreshAll();
                    }}
                  >
                    Đồng ý
                  </button>
                  <button
                    type="button"
                    className="btn btn-ghost btn-compact"
                    onClick={async () => {
                      await iosApi
                        .respondCommitmentInviteV1(inv.inviteId, 'decline')
                        .catch(() => iosApi.respondGroupInvite(inv.inviteId, 'decline'));
                      await refreshAll();
                    }}
                  >
                    Từ chối
                  </button>
                </div>
              </div>
            ))}
          </div>
        )}

        {/* Chuyển đổi giữa các nhóm (tối đa 3 nhóm) */}
        {groups.length > 0 && (
          <div className="row-between" style={{ flexWrap: 'wrap', gap: 8, marginBottom: 12 }}>
            <div className="weekday-row">
              {groups.map((g, idx) => (
                <button
                  key={g.groupId}
                  type="button"
                  className={`day-chip ${idx === selectedGroupIdx ? 'day-chip-active' : ''}`}
                  style={{ padding: '0 12px' }}
                  onClick={() => {
                    setSelectedGroupIdx(idx);
                    setConfirmDisband(false);
                  }}
                >
                  {g.name} · {g.pet.streakMilestoneLabelVi}
                </button>
              ))}
            </div>
            {groups.length < cgHub.membershipLimit && (
              <div style={{ display: 'flex', gap: 6 }}>
                <button
                  type="button"
                  className="btn btn-secondary btn-compact"
                  onClick={() =>
                    setShowCreateOrJoinForm((cur) => (cur === 'create' ? 'none' : 'create'))
                  }
                >
                  Tạo nhóm
                </button>
                <button
                  type="button"
                  className="btn btn-secondary btn-compact"
                  onClick={() =>
                    setShowCreateOrJoinForm((cur) => (cur === 'join' ? 'none' : 'join'))
                  }
                >
                  Nhập mã nhóm
                </button>
              </div>
            )}
          </div>
        )}

        {/* Màn trống khi chưa vào nhóm nào (khớp 1:1 _buildEmptyHero trên App Android) */}
        {groups.length === 0 && (
          <div
            className="sub-box-soft"
            style={{ textAlign: 'center', padding: '22px 16px', marginBottom: 12 }}
          >
            <MamPetView stage={1} size={108} />
            <div style={{ fontWeight: 800, fontSize: '1.12rem', marginTop: 8 }}>
              Giữ chuỗi cùng bạn bè
            </div>
            <div
              style={{
                fontSize: '0.88rem',
                color: 'var(--ink-muted)',
                margin: '6px auto 14px',
                maxWidth: 420,
              }}
            >
              Lập nhóm tối đa 4 bạn cùng dậy đúng giờ, hẹn chuông học buổi tối và nuôi thú cưng Mầm Sáng lớn qua 4 giai đoạn.
            </div>
            <div style={{ display: 'flex', justifyContent: 'center', gap: 8, flexWrap: 'wrap' }}>
              <button
                type="button"
                className="btn btn-primary btn-compact"
                onClick={() => setShowCreateOrJoinForm('create')}
              >
                Tạo nhóm
              </button>
              <button
                type="button"
                className="btn btn-secondary btn-compact"
                onClick={() => setShowCreateOrJoinForm('join')}
              >
                Nhập mã nhóm
              </button>
            </div>
          </div>
        )}

        {/* Khung Tạo nhóm hoặc Xin vào nhóm bằng mã */}
        {(showCreateOrJoinForm !== 'none' || groups.length === 0) &&
          groups.length < cgHub.membershipLimit && (
            <div className="grid-2" style={{ marginBottom: 12 }}>
              {(showCreateOrJoinForm === 'create' || groups.length === 0) && (
                <form
                  onSubmit={handleCreateGroup}
                  className="sub-box-soft"
                  style={{ marginBottom: 0 }}
                >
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
                  <button
                    type="submit"
                    className="btn btn-primary btn-compact btn-full"
                    disabled={busy}
                  >
                    Tạo nhóm
                  </button>
                </form>
              )}

              {(showCreateOrJoinForm === 'join' || groups.length === 0) && (
                <form
                  onSubmit={handleJoinCode}
                  className="sub-box-soft"
                  style={{ marginBottom: 0 }}
                >
                  <strong style={{ display: 'block', marginBottom: 6 }}>Mã nhóm 6 ký tự</strong>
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
                    Xin vào nhóm
                  </button>
                </form>
              )}
            </div>
          )}

        {activeGroup && pet && (
          <div style={{ display: 'grid', gap: 12, marginBottom: 12 }}>
            {/* 1. Thẻ Thú cưng Mầm Sáng 4 giai đoạn & Tiến độ hôm nay */}
            <div className="sub-box-soft" style={{ marginBottom: 0 }}>
              <div className="row-between" style={{ flexWrap: 'wrap', gap: 12 }}>
                <div style={{ display: 'flex', alignItems: 'center', gap: 14 }}>
                  <MamPetView
                    stage={pet.stage}
                    allDoneToday={pet.allMembersDoneToday}
                    size={96}
                  />
                  <div>
                    <div style={{ display: 'flex', flexWrap: 'wrap', gap: 6, alignItems: 'center' }}>
                      <strong style={{ fontSize: '1.08rem' }}>
                        {activeGroup.name} · {pet.name}
                      </strong>
                      {activeGroup.isPrimary && <span className="pill pill-green">Nhóm chính</span>}
                    </div>
                    <div
                      style={{
                        display: 'flex',
                        flexWrap: 'wrap',
                        gap: 6,
                        marginTop: 5,
                      }}
                    >
                      <span className="pill pill-amber">
                        {pet.stageLabelVi} (Giai đoạn {pet.stage}/4)
                      </span>
                      <span className="pill pill-green">
                        {pet.streakMilestoneLabelVi} · Kỷ lục {pet.bestStreakDays} ngày
                      </span>
                      {pet.streakPreservedToday && (
                        <span className="pill pill-amber">Đã bảo lưu chuỗi hôm nay</span>
                      )}
                    </div>
                    <div style={{ fontSize: '0.83rem', color: 'var(--ink-muted)', marginTop: 5 }}>
                      Mã nhóm: <strong>{activeGroup.groupCode}</strong> · Điểm lớn:{' '}
                      <strong>
                        {pet.totalXp}/{pet.nextStageXp}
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
                  {onOpenGroupCafeRoom && (
                    <button
                      type="button"
                      className="btn btn-primary btn-compact"
                      onClick={() => {
                        onClose();
                        onOpenGroupCafeRoom({
                          channelId: `room_${activeGroup.groupCode}`,
                          groupName: activeGroup.name,
                          subjectCode: pactSubject,
                        });
                      }}
                    >
                      Vào bàn nhóm
                    </button>
                  )}
                  <button
                    type="button"
                    className="btn btn-secondary btn-compact"
                    disabled={pet.busyTodayByMe}
                    onClick={() => setShowBusyDialog((v) => !v)}
                  >
                    {pet.busyTodayByMe ? 'Đã báo bận' : 'Báo bận'}
                  </button>
                  {!activeGroup.isPrimary && (
                    <button
                      type="button"
                      className="btn btn-ghost btn-compact"
                      onClick={async () => {
                        await iosApi.setPrimaryGroup(activeGroup.groupId);
                        setNoticeVi(`Đã đặt "${activeGroup.name}" làm nhóm chính.`);
                        await reloadCommitmentData();
                      }}
                    >
                      Đặt nhóm chính
                    </button>
                  )}
                </div>
              </div>

              {/* Thanh tiến độ thành viên hoàn thành hôm nay */}
              <div style={{ marginTop: 10 }}>
                <div
                  className="row-between"
                  style={{ fontSize: '0.81rem', color: 'var(--ink-muted)', marginBottom: 4 }}
                >
                  <span>
                    Hôm nay {pet.todayCareCount}/{pet.memberCount} bạn hoàn thành
                    {pet.busyCountToday > 0 ? ` (${pet.busyCountToday} bạn báo bận)` : ''}
                  </span>
                  <strong>
                    {pet.memberCount > 0
                      ? `${Math.round((pet.todayCareCount / pet.memberCount) * 100)}%`
                      : '0%'}
                  </strong>
                </div>
                <div
                  style={{
                    height: 8,
                    borderRadius: 999,
                    background: 'var(--bg-card)',
                    border: '1px solid var(--border-warm)',
                    overflow: 'hidden',
                  }}
                >
                  <div
                    style={{
                      width: '100%',
                      transform: `scaleX(${
                        pet.memberCount > 0
                          ? Math.min(1, pet.todayCareCount / pet.memberCount)
                          : 0
                      })`,
                      transformOrigin: 'left center',
                      height: '100%',
                      background: pet.allMembersDoneToday ? '#F4B95F' : 'var(--green-main)',
                      transition: 'transform 240ms ease',
                    }}
                  />
                </div>
              </div>

              {showBusyDialog && (
                <div className="sub-box" style={{ marginTop: 10, marginBottom: 0 }}>
                  <div className="row-between" style={{ marginBottom: 6, flexWrap: 'wrap' }}>
                    <strong>Xin nghỉ phép giữ chuỗi nhóm hôm nay</strong>
                    <span className="pill pill-amber">
                      Đã dùng {pet.myBusyQuotaUsed}/{pet.myBusyQuotaLimit} lượt tháng này
                    </span>
                  </div>
                  <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
                    {(
                      [
                        { id: 'exam', label: 'Đi thi' },
                        { id: 'family', label: 'Việc gia đình' },
                        { id: 'sick', label: 'Nghỉ ốm' },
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
                            setNoticeVi('Đã ghi nhận báo bận hôm nay để bảo lưu chuỗi nhóm.');
                            await refreshAll();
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
            </div>

            {/* 2. Yêu cầu xin vào nhóm (Chỉ trưởng nhóm thấy & duyệt) */}
            {activeGroup.isOwner && activeGroup.pendingRequests.length > 0 && (
              <div className="sub-box-amber" style={{ marginBottom: 0 }}>
                <strong style={{ display: 'block', marginBottom: 8 }}>
                  Yêu cầu xin vào nhóm ({activeGroup.pendingRequests.length})
                </strong>
                {activeGroup.pendingRequests.map((rq) => (
                  <div
                    key={rq.requestId}
                    className="row-between"
                    style={{ padding: '6px 0', flexWrap: 'wrap', gap: 8 }}
                  >
                    <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
                      <AvatarBadgeView avatarId={rq.avatarId} size={34} />
                      <strong>{rq.alias}</strong>
                    </div>
                    <div style={{ display: 'flex', gap: 6 }}>
                      <button
                        type="button"
                        className="btn btn-primary btn-compact"
                        disabled={busy}
                        onClick={async () => {
                          setBusy(true);
                          try {
                            await iosApi.respondCommitmentJoinRequest(
                              activeGroup.groupId,
                              rq.requestId,
                              'accept'
                            );
                            setNoticeVi(`Đã duyệt ${rq.alias} vào nhóm.`);
                            await refreshAll();
                          } catch (err) {
                            setErrorVi(err instanceof Error ? err.message : 'Chưa duyệt được.');
                          } finally {
                            setBusy(false);
                          }
                        }}
                      >
                        Duyệt
                      </button>
                      <button
                        type="button"
                        className="btn btn-ghost btn-compact"
                        disabled={busy}
                        onClick={async () => {
                          setBusy(true);
                          try {
                            await iosApi.respondCommitmentJoinRequest(
                              activeGroup.groupId,
                              rq.requestId,
                              'decline'
                            );
                            await refreshAll();
                          } finally {
                            setBusy(false);
                          }
                        }}
                      >
                        Từ chối
                      </button>
                    </div>
                  </div>
                ))}
              </div>
            )}

            {/* 3. Thành viên trong nhóm + Mời bạn bè + Trưởng nhóm mời ra */}
            <div className="sub-box-soft" style={{ marginBottom: 0 }}>
              <strong style={{ display: 'block', marginBottom: 8 }}>
                Thành viên ({activeGroup.members.length}/{activeGroup.maxMembers})
              </strong>
              <div style={{ display: 'grid', gap: 8 }}>
                {activeGroup.members.map((m) => (
                  <div
                    key={m.userId}
                    className="sub-box"
                    style={{
                      marginBottom: 0,
                      padding: '9px 12px',
                      display: 'flex',
                      justifyContent: 'space-between',
                      alignItems: 'center',
                      gap: 8,
                    }}
                  >
                    <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
                      <AvatarBadgeView
                        avatarId={m.avatarId}
                        customAvatarUrl={m.customAvatarUrl}
                        size={38}
                      />
                      <div>
                        <div style={{ fontWeight: 800, fontSize: '0.92rem' }}>
                          {m.alias} {m.role === 'owner' ? '· Trưởng nhóm' : ''}
                        </div>
                        <div style={{ fontSize: '0.79rem', color: 'var(--ink-muted)' }}>
                          {m.awakeLabelVi ||
                            (m.awakeToday ? 'Đã dậy & hoàn thành' : 'Thành viên nhóm')}
                        </div>
                      </div>
                    </div>

                    <div style={{ display: 'flex', alignItems: 'center', gap: 6 }}>
                      {m.awakeToday !== undefined && (
                        <span className={`pill ${m.awakeToday ? 'pill-green' : 'pill-neutral'}`}>
                          {m.awakeToday ? 'Đã xong' : 'Chờ học'}
                        </span>
                      )}
                      {activeGroup.isOwner && !m.isSelf && m.role !== 'owner' && (
                        <button
                          type="button"
                          className="btn btn-ghost btn-compact"
                          style={{ color: 'var(--danger-main)' }}
                          onClick={async () => {
                            try {
                              await iosApi.removeCommitmentMember(activeGroup.groupId, m.userId);
                              setNoticeVi(`Đã mời ${m.alias} rời nhóm.`);
                              await refreshAll();
                            } catch (err) {
                              setErrorVi(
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
                ))}
              </div>

              {activeGroup.isOwner &&
                friends.length > 0 &&
                activeGroup.members.length < activeGroup.maxMembers && (
                  <div style={{ marginTop: 10, display: 'flex', flexWrap: 'wrap', gap: 6, alignItems: 'center' }}>
                    <span style={{ fontSize: '0.82rem', color: 'var(--ink-muted)' }}>
                      Mời bạn bè:
                    </span>
                    {friends
                      .filter((f) => !activeGroup.members.some((m) => m.userId === f.userId))
                      .slice(0, 4)
                      .map((f) => (
                        <button
                          key={f.userId}
                          type="button"
                          className="btn btn-secondary btn-compact"
                          onClick={async () => {
                            try {
                              await iosApi.inviteFriendToGroup(activeGroup.groupId, f.userId);
                              setNoticeVi(`Đã gửi lời mời cho ${f.alias}.`);
                            } catch (err) {
                              setErrorVi(
                                err instanceof Error ? err.message : 'Chưa gửi được lời mời.'
                              );
                            }
                          }}
                        >
                          Mời {f.alias.split(' ')[0]}
                        </button>
                      ))}
                  </div>
                )}
            </div>

            {/* 4. Hẹn Chuông Học Nhóm & Hũ Kèo 20 Xu */}
            <div className="sub-box-soft" style={{ marginBottom: 0 }}>
              <div className="row-between" style={{ marginBottom: 8, flexWrap: 'wrap', gap: 6 }}>
                <strong>Hẹn chuông học nhóm</strong>
                {onOpenPracticeExam && (
                  <button
                    type="button"
                    className="btn btn-secondary btn-compact"
                    onClick={() => {
                      onClose();
                      onOpenPracticeExam({
                        subjectCode: pactSubject,
                        questionCount: 12,
                        timedExam: true,
                      });
                    }}
                  >
                    Làm đề nhóm
                  </button>
                )}
              </div>

              <div className="weekday-row" style={{ marginBottom: 8 }}>
                {PRESET_GROUP_STUDY_TIMES.map((tm) => (
                  <button
                    key={tm}
                    type="button"
                    className={`day-chip ${pactTime === tm ? 'day-chip-active' : ''}`}
                    onClick={() => setPactTime(tm)}
                  >
                    {tm}
                  </button>
                ))}
              </div>

              {groupConsensus && (
                <div
                  className="sub-box"
                  data-testid="group-daily-consensus"
                  style={{
                    marginBottom: 8,
                    padding: '6px 10px',
                    display: 'flex',
                    justifyContent: 'space-between',
                    alignItems: 'center',
                    gap: 8,
                    flexWrap: 'wrap',
                  }}
                >
                  <div style={{ fontSize: '0.82rem' }}>
                    <strong>Đề cử nhóm hôm nay:</strong> {groupConsensus.subjectLabelVi}
                    <div style={{ fontSize: '0.76rem', color: 'var(--ink-muted)' }}>
                      {groupConsensus.reasonVi}
                    </div>
                  </div>
                  <button
                    type="button"
                    className="btn btn-secondary btn-compact"
                    onClick={() => setPactSubject(groupConsensus.subjectCode)}
                  >
                    Chốt môn này
                  </button>
                </div>
              )}

              <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap', marginBottom: 10 }}>
                <input
                  type="time"
                  aria-label="Giờ hẹn học nhóm"
                  className="input-field"
                  style={{ width: 124 }}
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
                  {pactStake === 20 ? 'Góp 20 Xu' : 'Không góp Xu'}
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
                      setNoticeVi('Đã gửi kèo hẹn giờ học tới cả nhóm.');
                      await refreshAll();
                    } catch (err) {
                      setErrorVi(err instanceof Error ? err.message : 'Chưa tạo được kèo.');
                    } finally {
                      setBusy(false);
                    }
                  }}
                >
                  Tạo kèo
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
                    <div style={{ display: 'flex', gap: 6, alignItems: 'center' }}>
                      {sc.myDecision === 'accepted' ? (
                        <>
                          <span className="pill pill-green">Đã nhận kèo</span>
                          {onOpenGroupCafeRoom && (
                            <button
                              type="button"
                              className="btn btn-primary btn-compact"
                              onClick={() => {
                                onClose();
                                onOpenGroupCafeRoom({
                                  channelId: `room_${activeGroup.groupCode}`,
                                  groupName: activeGroup.name,
                                  subjectCode: sc.subjectCode,
                                });
                              }}
                            >
                              Vào bàn nhóm
                            </button>
                          )}
                          <button
                            type="button"
                            className="btn btn-secondary btn-compact"
                            disabled={busy}
                            onClick={() =>
                              void handleArmLocalGroupAlarm(
                                sc.localTime,
                                sc.subjectCode,
                                activeGroup.name
                              )
                            }
                          >
                            Bật chuông nhóm
                          </button>
                        </>
                      ) : (
                        <button
                          type="button"
                          className="btn btn-amber btn-compact"
                          disabled={busy}
                          onClick={() => void handleAcceptPact(sc.scheduleId, 'check')}
                        >
                          Nhận kèo
                        </button>
                      )}
                    </div>
                  </div>
                </div>
              ))}
            </div>

            {/* 5. Bảng Cứu Bồ Lỗi Sai (+15 Xu) */}
            <div className="sub-box-soft" style={{ marginBottom: 0 }}>
              <div className="row-between" style={{ marginBottom: 8, flexWrap: 'wrap', gap: 6 }}>
                <div style={{ display: 'flex', alignItems: 'center', gap: 6 }}>
                  <strong>Bảng cứu bồ lỗi sai</strong>
                  <span className="pill pill-amber">+15 Xu</span>
                </div>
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
                  {showPostBountyBox ? 'Đóng khung' : 'Đăng câu hỏi'}
                </button>
              </div>

              {showPostBountyBox && (
                <div className="sub-box" style={{ marginBottom: 10 }}>
                  <label className="field-label" htmlFor="bounty-q-select">
                    Chọn câu cần nhóm gỡ rối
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
                    placeholder="Ghi chú bước đang vướng..."
                    value={bountyAskNote}
                    onChange={(e) => setBountyAskNote(e.target.value)}
                  />
                  <button
                    type="button"
                    className="btn btn-primary btn-compact"
                    disabled={busy}
                    onClick={handlePostSelectedBounty}
                  >
                    Gửi câu hỏi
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
                        {b.authorAlias} nhờ hỗ trợ
                      </span>
                    </div>
                    <div style={{ fontSize: '0.9rem', marginBottom: 6 }}>
                      <MathText text={b.promptExcerpt} />
                    </div>
                    {b.status === 'rescued' ? (
                      <div style={{ fontSize: '0.83rem', color: 'var(--green-main)' }}>
                        <strong>{b.rescuerAlias}</strong> đã giải: {b.rescuerNoteVi}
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
                        Giải cứu bạn
                      </button>
                    ) : (
                      <span style={{ fontSize: '0.8rem', color: 'var(--ink-muted)' }}>
                        Đang chờ bạn cùng nhóm hỗ trợ
                      </span>
                    )}
                  </div>
                ))
              )}
            </div>

            {wakeupFeed.length > 0 && (
              <div className="sub-box-soft" style={{ marginBottom: 0 }}>
                <strong style={{ display: 'block', marginBottom: 6 }}>
                  Nhật ký dậy sáng của nhóm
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

            {/* 5b. Chat 3 pha Pixel giữ nhịp trong ca học */}
            <GroupPixelChatCard groupId={activeGroup.groupId} />

            {/* 5c. Kho Ma trận & Đề cương riêng của nhóm (gửi, lọc theo môn, xóa, mở câu ôn) */}
            <ExamMatrixVaultPanel
              initialScope="group"
              activeGroupId={activeGroup.groupId}
              defaultGradeLevel={hub.user?.gradeBand || 'Lớp 12'}
              defaultSubjectCode={
                activeGroup.members.find((m) => m.role === 'owner')?.userId
                  ? (hub.alarms?.[0]?.subjectCode && hub.alarms[0].subjectCode !== 'AUTO'
                      ? hub.alarms[0].subjectCode
                      : 'TOAN')
                  : 'TOAN'
              }
            />

            {/* 6. Quy tắc Chuỗi Cá Nhân & Chuỗi Nhóm */}
            <div className="sub-box-soft" style={{ marginBottom: 0, fontSize: '0.82rem', lineHeight: 1.48 }}>
              <strong style={{ display: 'block', marginBottom: 4 }}>
                Quy tắc Chuỗi Cá Nhân &amp; Chuỗi Nhóm
              </strong>
              <ul style={{ margin: 0, paddingLeft: 18 }}>
                <li>Chuỗi cá nhân và Chuỗi nhóm tính độc lập, bạn cùng nhóm lỡ buổi không làm mất chuỗi riêng của bạn.</li>
                <li>Đạt <strong>≥ 60%</strong> thành viên hoàn thành ca học/câu sáng trước <strong>23h30</strong> thì Chuỗi nhóm giữ nhịp và nuôi Mầm lớn (ca sau 23h30 vẫn lưu giờ học nhưng không tính thưởng chuỗi).</li>
                <li>Mỗi bạn có 2 lượt Báo bận/tháng (Đi thi, Nghỉ ốm, Việc gia đình) và tối đa 2 lần xin dời ca chung/tuần.</li>
              </ul>
            </div>

            {/* Chân trang: Trưởng nhóm Giải tán nhóm vs Thành viên Rời nhóm */}
            <div className="row-between" style={{ flexWrap: 'wrap', gap: 8 }}>
              <span style={{ fontSize: '0.79rem', color: 'var(--ink-muted)' }}>
                {activeGroup.isOwner
                  ? 'Bạn là trưởng nhóm này.'
                  : 'Rời nhóm không bị phạt điểm hay trừ Xu.'}
              </span>

              {activeGroup.isOwner ? (
                !confirmDisband ? (
                  <button
                    type="button"
                    className="btn btn-ghost btn-compact"
                    style={{ color: 'var(--danger-main)' }}
                    onClick={() => setConfirmDisband(true)}
                  >
                    Giải tán nhóm
                  </button>
                ) : (
                  <div style={{ display: 'flex', gap: 6, alignItems: 'center' }}>
                    <button
                      type="button"
                      className="btn btn-amber btn-compact"
                      disabled={busy}
                      onClick={async () => {
                        setBusy(true);
                        try {
                          await iosApi.deleteCommitmentGroup(activeGroup.groupId);
                          setConfirmDisband(false);
                          setSelectedGroupIdx(0);
                          setNoticeVi('Đã giải tán nhóm.');
                          await refreshAll();
                        } catch (err) {
                          setErrorVi(err instanceof Error ? err.message : 'Chưa xóa được nhóm.');
                        } finally {
                          setBusy(false);
                        }
                      }}
                    >
                      Xác nhận xóa
                    </button>
                    <button
                      type="button"
                      className="btn btn-ghost btn-compact"
                      onClick={() => setConfirmDisband(false)}
                    >
                      Hủy
                    </button>
                  </div>
                )
              ) : (
                <button
                  type="button"
                  className="btn btn-ghost btn-compact"
                  style={{ color: 'var(--danger-main)' }}
                  onClick={async () => {
                    await iosApi.leaveCommitmentGroup(activeGroup.groupId);
                    setSelectedGroupIdx(0);
                    await refreshAll();
                  }}
                >
                  Rời nhóm
                </button>
              )}
            </div>
          </div>
        )}

        {conflictModal && (
          <div className="sub-box-amber" style={{ marginTop: 12 }}>
            <strong>Trùng giờ báo thức hiện có</strong>
            <p style={{ fontSize: '0.88rem', margin: '6px 0' }}>{conflictModal.info.messageVi}</p>
            <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
              <button
                type="button"
                className="btn btn-primary btn-compact"
                onClick={() => void handleAcceptPact(conflictModal.scheduleId, 'merge')}
              >
                Gộp chung chuông
              </button>
              <button
                type="button"
                className="btn btn-secondary btn-compact"
                onClick={() => void handleAcceptPact(conflictModal.scheduleId, 'shift_15m')}
              >
                Lùi 15 phút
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
              <strong>Giải cứu bài của {activeBounty.authorAlias}</strong>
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
              placeholder="Giải thích ngắn 1–2 dòng cách làm..."
              value={bountyExplanation}
              onChange={(e) => setBountyExplanation(e.target.value)}
            />
            <button
              type="button"
              className="btn btn-primary btn-full"
              disabled={busy || !isAnswerDraftComplete(activeBounty.question, bountyDraft)}
              onClick={handleSubmitRescue}
            >
              Gửi lời giải
            </button>
          </div>
        )}
      </div>
    </div>
  );
};
