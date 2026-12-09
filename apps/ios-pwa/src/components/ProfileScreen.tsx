import React, { useEffect, useState } from 'react';
import { iosApi } from '../lib/apiClient';
import {
  ALL_THPT_SUBJECTS,
  CAFE_PLAYABLE_HEROES,
  CafeUserPreferences,
  getSubjectLabelVi,
  loadCafePreferences,
  loadCustomAvatarDataUrl,
  saveCafePreferences,
} from '../lib/catalog';
import { IosEnvironment } from '../lib/iosBridge';
import { AmbientPresetId, soundEngine } from '../lib/soundEngine';
import {
  CommunityStudentCard,
  CoreUserProfile,
  DailyReportItem,
  FriendRequestItem,
  HubData,
  LeaderboardEntryItem,
  ProfileShowcaseSnapshot,
  ProgressSummarySnapshot,
  StudentUser,
} from '../types';
import { loadStoredMistakes } from './AiPracticeAndTutorScreen';
import { AvatarBadgeView } from './AvatarBadgeView';
import { IosOnboardingGuide } from './IosOnboardingGuide';

interface ProfileScreenProps {
  user: StudentUser;
  hub: HubData | null;
  env: IosEnvironment;
  isGuestLocalMode?: boolean;
  initialSubSection?: 'overview' | 'cosmetics' | 'community' | 'settings';
  themeMode: 'light' | 'dark';
  onToggleTheme: (next: 'light' | 'dark') => void;
  onUserUpdated: (next: StudentUser) => void;
  onEditProfileAndPlan: () => void;
  onOpenMistakeRepair: (subjectCode?: string) => void;
  onOpenGroupsModal: () => void;
  onRequireLogin?: () => void;
  onLogout: () => Promise<void>;
  onAccountDeleted: () => void;
}

export const ProfileScreen: React.FC<ProfileScreenProps> = ({
  user,
  hub,
  env,
  isGuestLocalMode = false,
  initialSubSection = 'overview',
  themeMode,
  onToggleTheme,
  onUserUpdated,
  onEditProfileAndPlan,
  onOpenMistakeRepair,
  onOpenGroupsModal,
  onRequireLogin,
  onLogout,
  onAccountDeleted,
}) => {
  const [subSection, setSubSection] = useState<
    'overview' | 'cosmetics' | 'community' | 'settings'
  >(initialSubSection);
  const [noticeVi, setNoticeVi] = useState<string | null>(null);
  const [errorVi, setErrorVi] = useState<string | null>(null);

  // Hồ sơ đầy đủ & Tiến độ
  const [coreProfile, setCoreProfile] = useState<CoreUserProfile | null>(null);
  const [showcase, setShowcase] = useState<ProfileShowcaseSnapshot | null>(null);
  const [progress, setProgress] = useState<ProgressSummarySnapshot | null>(null);
  const [learningSum, setLearningSum] = useState<{
    totalQuestions: number;
    accuracyPercent: number;
    focusMinutes: number;
    resolvedMistakes: number;
    topics: Array<{ topicTitleVi: string; subjectCode: string; accuracyPercent: number; attempts: number }>;
  } | null>(null);

  // Nhật ký cuối ngày
  const [reports, setReports] = useState<DailyReportItem[]>([]);
  const [feeling, setFeeling] = useState<'focused' | 'steady' | 'tired'>('focused');
  const [reflectionNote, setReflectionNote] = useState('');
  const [savingReport, setSavingReport] = useState(false);

  // Bạn bè & BXH 10 môn
  const [searchQuery, setSearchQuery] = useState('');
  const [searchResults, setSearchResults] = useState<CommunityStudentCard[]>([]);
  const [friends, setFriends] = useState<CommunityStudentCard[]>([]);
  const [friendReqs, setFriendReqs] = useState<{
    incoming: FriendRequestItem[];
    outgoing: FriendRequestItem[];
  }>({ incoming: [], outgoing: [] });
  const [inspectedPeer, setInspectedPeer] = useState<CommunityStudentCard | null>(null);
  const [lbSubject, setLbSubject] = useState<string>(user.selectedSubjects?.[0] || 'TOAN');
  const [lbEntries, setLbEntries] = useState<LeaderboardEntryItem[]>([]);
  const [lbOptIn, setLbOptIn] = useState<boolean>(true);

  // Cài đặt: Âm thanh, Cafe, Email OTP, Đổi mật khẩu, Cài thiết bị, Đăng xuất & Xóa tài khoản
  const [audioCfg, setAudioCfg] = useState(() => soundEngine.getSettings());
  const [cafePrefs, setCafePrefs] = useState<CafeUserPreferences>(() => loadCafePreferences());
  const [showDeviceSetupGuide, setShowDeviceSetupGuide] = useState(false);
  const [handoffCode, setHandoffCode] = useState<string | null>(null);

  // Email OTP
  const [otpInput, setOtpInput] = useState('');
  const [otpCooldown, setOtpCooldown] = useState(0);
  const [otpBusy, setOtpBusy] = useState(false);

  // Đổi mật khẩu
  const [curPw, setCurPw] = useState('');
  const [newPw, setNewPw] = useState('');
  const [pwBusy, setPwBusy] = useState(false);

  // Xác nhận Đăng xuất & Xóa tài khoản
  const [confirmLogout, setConfirmLogout] = useState(false);
  const [showDeleteConfirm, setShowDeleteConfirm] = useState(false);
  const [deleteConfirmWord, setDeleteConfirmWord] = useState('');
  const [deletingAccount, setDeletingAccount] = useState(false);

  useEffect(() => {
    setSubSection(initialSubSection);
  }, [initialSubSection]);

  useEffect(() => {
    if (otpCooldown <= 0) return;
    const t = window.setInterval(() => setOtpCooldown((c) => (c <= 1 ? 0 : c - 1)), 1000);
    return () => window.clearInterval(t);
  }, [otpCooldown]);

  useEffect(() => {
    if (isGuestLocalMode) return;
    iosApi
      .fetchCoreProfile()
      .then((p) => setCoreProfile(p))
      .catch(() => undefined);
    iosApi
      .fetchProfileShowcase()
      .then((s) => setShowcase(s))
      .catch(() => undefined);
    iosApi
      .fetchProgressSummary()
      .then((p) => setProgress(p))
      .catch(() => undefined);
    iosApi
      .fetchLearningSummary()
      .then((l) => setLearningSum(l))
      .catch(() => undefined);
    iosApi
      .fetchDailyReports()
      .then((r) => setReports(r))
      .catch(() => undefined);
    iosApi
      .fetchFriends()
      .then((f) => setFriends(f))
      .catch(() => undefined);
    iosApi
      .fetchFriendRequests()
      .then((fr) => setFriendReqs(fr))
      .catch(() => undefined);
  }, [isGuestLocalMode, user.userId]);

  useEffect(() => {
    if (isGuestLocalMode || subSection !== 'community') return;
    iosApi
      .fetchWeeklyLeaderboard(lbSubject)
      .then((rows) => setLbEntries(rows))
      .catch(() => setLbEntries([]));
  }, [isGuestLocalMode, subSection, lbSubject]);

  const customAvatar = loadCustomAvatarDataUrl(user.userId);
  const mistakes = loadStoredMistakes();
  const rankColor = showcase?.seasonRank?.frameColorHex || '#126F73';

  const handleEquipCosmetic = async (opts: { titleId?: string; badgeId?: string }) => {
    setErrorVi(null);
    setNoticeVi(null);
    try {
      const updated = await iosApi.patchCoreProfile({
        equippedTitleId: opts.titleId,
        equippedBadgeId: opts.badgeId,
      });
      setCoreProfile(updated);
      const nextShowcase = await iosApi.fetchProfileShowcase().catch(() => null);
      if (nextShowcase) setShowcase(nextShowcase);
      soundEngine.playRewardChime('correct');
      setNoticeVi('Đã trang bị lên hồ sơ của bạn!');
    } catch (err) {
      setErrorVi(err instanceof Error ? err.message : 'Chưa mở khóa được mục này.');
    }
  };

  const handleSearchPeers = async (e: React.FormEvent) => {
    e.preventDefault();
    if (isGuestLocalMode) return;
    try {
      const found = await iosApi.searchStudents({ q: searchQuery.trim() });
      setSearchResults(found);
    } catch (err) {
      setErrorVi(err instanceof Error ? err.message : 'Chưa tìm được bạn học.');
    }
  };

  const handleChangePassword = async (e: React.FormEvent) => {
    e.preventDefault();
    if (pwBusy || !curPw || !newPw) return;
    setPwBusy(true);
    setErrorVi(null);
    setNoticeVi(null);
    try {
      const res = await iosApi.changePassword({
        currentPassword: curPw,
        newPassword: newPw,
      });
      setCurPw('');
      setNewPw('');
      setNoticeVi(res.messageVi);
      soundEngine.playSuccessChime();
    } catch (err) {
      setErrorVi(err instanceof Error ? err.message : 'Chưa đổi được mật khẩu.');
    } finally {
      setPwBusy(false);
    }
  };

  const updateCafePref = (patch: Partial<CafeUserPreferences>) => {
    const next = { ...cafePrefs, ...patch };
    setCafePrefs(next);
    saveCafePreferences(next);
  };

  return (
    <div style={{ display: 'grid', gap: 12, paddingBottom: 28 }}>
      {/* Thẻ tóm tắt Hồ sơ */}
      <section className="card card-green mc-enter" aria-label="Hồ sơ cá nhân">
        <div className="row-between" style={{ flexWrap: 'wrap', gap: 12, marginBottom: 12 }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: 12 }}>
            <AvatarBadgeView
              avatarId={coreProfile?.avatarId || user.avatarId}
              customDataUrl={customAvatar}
              size={60}
              ringColorHex={rankColor}
            />
            <div>
              <div style={{ display: 'flex', alignItems: 'center', gap: 6, flexWrap: 'wrap' }}>
                <strong style={{ fontSize: '1.16rem' }}>{user.alias}</strong>
                {showcase?.seasonRank && (
                  <span className="pill pill-amber">{showcase.seasonRank.labelVi}</span>
                )}
              </div>
              <div style={{ fontSize: '0.84rem', color: 'var(--ink-muted)', marginTop: 2 }}>
                {user.gradeBand} · Cấp {showcase?.level ?? progress?.level ?? 1} ·{' '}
                {showcase?.xp ?? progress?.totalXp ?? 0} điểm
                {coreProfile?.equippedTitleVi ? ` · ${coreProfile.equippedTitleVi}` : ''}
              </div>
              {coreProfile?.goalLabel && (
                <div style={{ fontSize: '0.82rem', marginTop: 2 }}>
                  Mục tiêu: {coreProfile.goalLabel}
                </div>
              )}
            </div>
          </div>

          <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
            {isGuestLocalMode && onRequireLogin ? (
              <button
                type="button"
                className="btn btn-primary btn-compact"
                onClick={onRequireLogin}
              >
                Đăng nhập đồng bộ
              </button>
            ) : (
              <button
                type="button"
                className="btn btn-secondary btn-compact"
                onClick={onEditProfileAndPlan}
              >
                Sửa Hồ sơ &amp; Lộ trình
              </button>
            )}
          </div>
        </div>

        <div className="segmented-control">
          <button
            type="button"
            className={`segmented-btn ${subSection === 'overview' ? 'segmented-btn-active' : ''}`}
            onClick={() => setSubSection('overview')}
          >
            Tiến độ
          </button>
          <button
            type="button"
            className={`segmented-btn ${subSection === 'cosmetics' ? 'segmented-btn-active' : ''}`}
            onClick={() => setSubSection('cosmetics')}
          >
            Danh hiệu
          </button>
          <button
            type="button"
            className={`segmented-btn ${subSection === 'community' ? 'segmented-btn-active' : ''}`}
            onClick={() => setSubSection('community')}
          >
            Bạn bè &amp; BXH
          </button>
          <button
            type="button"
            className={`segmented-btn ${subSection === 'settings' ? 'segmented-btn-active' : ''}`}
            onClick={() => setSubSection('settings')}
          >
            Cài đặt
          </button>
        </div>
      </section>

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

      {/* 1. TIẾN ĐỘ HỌC, SỔ TAY LỖI SAI & NHẬT KÝ CUỐI NGÀY */}
      {subSection === 'overview' && (
        <>
          <section className="card">
            <h3 className="section-heading">Tiến độ rèn luyện thật</h3>
            <div className="grid-2" style={{ marginBottom: 12 }}>
              <div className="sub-box-soft" style={{ marginBottom: 0 }}>
                <strong style={{ fontSize: '1.25rem', color: 'var(--green-main)' }}>
                  {learningSum?.totalQuestions ?? 0} câu
                </strong>
                <div style={{ fontSize: '0.82rem', color: 'var(--ink-muted)' }}>Câu đã rèn</div>
              </div>
              <div className="sub-box-soft" style={{ marginBottom: 0 }}>
                <strong style={{ fontSize: '1.25rem' }}>
                  {learningSum?.accuracyPercent ?? 0}%
                </strong>
                <div style={{ fontSize: '0.82rem', color: 'var(--ink-muted)' }}>Độ chính xác</div>
              </div>
              <div className="sub-box-soft" style={{ marginBottom: 0 }}>
                <strong style={{ fontSize: '1.25rem' }}>
                  {learningSum?.focusMinutes ?? hub?.todayFocusMinutes ?? 0} phút
                </strong>
                <div style={{ fontSize: '0.82rem', color: 'var(--ink-muted)' }}>Phút tập trung</div>
              </div>
              <div className="sub-box-soft" style={{ marginBottom: 0 }}>
                <strong style={{ fontSize: '1.25rem' }}>
                  {learningSum?.resolvedMistakes ?? 0} lỗi
                </strong>
                <div style={{ fontSize: '0.82rem', color: 'var(--ink-muted)' }}>Lỗi đã khắc phục</div>
              </div>
            </div>

            {showcase?.stamps && showcase.stamps.length > 0 && (
              <div style={{ display: 'grid', gap: 8, marginBottom: 12 }}>
                {showcase.stamps.map((st) => (
                  <div
                    key={st.id}
                    className="sub-box-soft"
                    style={{ marginBottom: 0, display: 'flex', justifyContent: 'space-between' }}
                  >
                    <div>
                      <strong>{st.titleVi}</strong>
                      <div style={{ fontSize: '0.8rem', color: 'var(--ink-muted)' }}>
                        {st.subtitleVi}
                      </div>
                    </div>
                    <span className="pill pill-green">{st.valueVi}</span>
                  </div>
                ))}
              </div>
            )}

            {mistakes.length > 0 && (
              <div>
                <strong style={{ display: 'block', marginBottom: 6 }}>
                  Sổ tay lỗi sai cần sửa ({mistakes.length})
                </strong>
                {mistakes.slice(0, 4).map((m) => (
                  <div
                    key={m.questionId}
                    className="sub-box-soft"
                    style={{ marginBottom: 8 }}
                  >
                    <div className="row-between" style={{ gap: 8 }}>
                      <div>
                        <strong style={{ fontSize: '0.88rem' }}>
                          {getSubjectLabelVi(m.subjectCode)} · {m.topicTitleVi}
                        </strong>
                        <div style={{ fontSize: '0.8rem', color: 'var(--ink-muted)' }}>
                          {m.whereWentWrongVi}
                        </div>
                      </div>
                      <button
                        type="button"
                        className="btn btn-amber btn-compact"
                        onClick={() => onOpenMistakeRepair(m.subjectCode)}
                      >
                        Sửa ngay
                      </button>
                    </div>
                  </div>
                ))}
              </div>
            )}
          </section>

          {!isGuestLocalMode && (
            <section className="card">
              <h3 className="section-heading">Nhìn lại ngày học hôm nay</h3>
              <div className="weekday-row" style={{ marginBottom: 8 }}>
                {(
                  [
                    { id: 'focused', label: 'Tập trung tốt' },
                    { id: 'steady', label: 'Đều nhịp' },
                    { id: 'tired', label: 'Hơi mệt, cần ngủ sớm' },
                  ] as const
                ).map((f) => (
                  <button
                    key={f.id}
                    type="button"
                    className={`day-chip ${feeling === f.id ? 'day-chip-active' : ''}`}
                    style={{ flex: 1 }}
                    onClick={() => setFeeling(f.id)}
                  >
                    {f.label}
                  </button>
                ))}
              </div>
              <div style={{ display: 'flex', gap: 8, marginBottom: 10 }}>
                <input
                  type="text"
                  className="input-field"
                  placeholder="Ghi ngắn 1 điều bạn làm tốt hôm nay..."
                  value={reflectionNote}
                  onChange={(e) => setReflectionNote(e.target.value)}
                />
                <button
                  type="button"
                  className="btn btn-primary btn-compact"
                  disabled={savingReport}
                  onClick={async () => {
                    setSavingReport(true);
                    try {
                      await iosApi.submitDailyReport({
                        tasksCompleted: 1,
                        feeling,
                        reflectionNote: reflectionNote.trim(),
                      });
                      setReflectionNote('');
                      const next = await iosApi.fetchDailyReports();
                      setReports(next);
                      setNoticeVi('Đã lưu nhật ký học tập hôm nay.');
                    } catch (err) {
                      setErrorVi(err instanceof Error ? err.message : 'Chưa lưu được nhật ký.');
                    } finally {
                      setSavingReport(false);
                    }
                  }}
                >
                  Lưu
                </button>
              </div>
              {reports.slice(0, 3).map((rp) => (
                <div
                  key={rp.id}
                  className="sub-box-soft"
                  style={{ fontSize: '0.83rem', marginBottom: 6 }}
                >
                  <strong>{rp.localDate}:</strong> {rp.reflectionNote || 'Đã hoàn thành ngày học'}
                </div>
              ))}
            </section>
          )}
        </>
      )}

      {/* 2. KHO DANH HIỆU & HUY HIỆU */}
      {subSection === 'cosmetics' && (
        <section className="card">
          <h3 className="section-heading">Danh hiệu &amp; Huy hiệu sưu tầm</h3>
          {isGuestLocalMode ? (
            <p style={{ fontSize: '0.9rem', color: 'var(--ink-muted)' }}>
              Đăng nhập tài khoản để mở khóa và trang bị Danh hiệu &amp; Huy hiệu mùa giải.
            </p>
          ) : (
            <>
              <strong style={{ display: 'block', marginBottom: 8 }}>Danh hiệu học tập</strong>
              <div style={{ display: 'grid', gap: 8, marginBottom: 14 }}>
                {(coreProfile?.availableTitles || []).map((t) => {
                  const equipped = coreProfile?.equippedTitleId === t.id;
                  return (
                    <div
                      key={t.id}
                      className="sub-box-soft"
                      style={{ marginBottom: 0, display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: 8 }}
                    >
                      <div>
                        <strong>{t.labelVi}</strong>
                        <div style={{ fontSize: '0.8rem', color: 'var(--ink-muted)' }}>
                          {t.unlockRuleVi}
                        </div>
                      </div>
                      {equipped ? (
                        <span className="pill pill-green">Đang đeo</span>
                      ) : t.unlocked ? (
                        <button
                          type="button"
                          className="btn btn-primary btn-compact"
                          onClick={() => void handleEquipCosmetic({ titleId: t.id })}
                        >
                          Trang bị
                        </button>
                      ) : (
                        <span className="pill pill-neutral">Chưa mở</span>
                      )}
                    </div>
                  );
                })}
              </div>

              <strong style={{ display: 'block', marginBottom: 8 }}>Huy hiệu đạt được</strong>
              <div style={{ display: 'grid', gap: 8 }}>
                {(coreProfile?.availableBadges || []).map((b) => {
                  const equipped = coreProfile?.equippedBadgeId === b.id;
                  return (
                    <div
                      key={b.id}
                      className="sub-box-soft"
                      style={{ marginBottom: 0, display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: 8 }}
                    >
                      <div>
                        <strong>{b.labelVi}</strong>
                        <div style={{ fontSize: '0.8rem', color: 'var(--ink-muted)' }}>
                          {b.unlockRuleVi}
                        </div>
                      </div>
                      {equipped ? (
                        <span className="pill pill-green">Đang đeo</span>
                      ) : b.unlocked ? (
                        <button
                          type="button"
                          className="btn btn-primary btn-compact"
                          onClick={() => void handleEquipCosmetic({ badgeId: b.id })}
                        >
                          Trang bị
                        </button>
                      ) : (
                        <span className="pill pill-neutral">Chưa mở</span>
                      )}
                    </div>
                  );
                })}
              </div>
            </>
          )}
        </section>
      )}

      {/* 3. BẠN BÈ, HỒ SƠ CÔNG KHAI & BẢNG XẾP HẠNG TUẦN ĐỦ 10 MÔN */}
      {subSection === 'community' && (
        <>
          <section className="card">
            <div className="row-between" style={{ marginBottom: 10, flexWrap: 'wrap', gap: 8 }}>
              <strong style={{ fontSize: '1.02rem' }}>Bạn bè cùng ôn thi ({friends.length})</strong>
              <button
                type="button"
                className="btn btn-secondary btn-compact"
                onClick={onOpenGroupsModal}
              >
                Mở Nhóm giữ chuỗi
              </button>
            </div>

            <form onSubmit={handleSearchPeers} style={{ display: 'flex', gap: 8, marginBottom: 10 }}>
              <input
                type="text"
                className="input-field"
                placeholder="Tìm bạn theo biệt danh..."
                value={searchQuery}
                onChange={(e) => setSearchQuery(e.target.value)}
              />
              <button type="submit" className="btn btn-primary btn-compact">
                Tìm bạn
              </button>
            </form>

            {friendReqs.incoming.length > 0 && (
              <div className="sub-box-amber" style={{ marginBottom: 10 }}>
                <strong>Lời mời kết bạn mới</strong>
                {friendReqs.incoming.map((rq) => (
                  <div key={rq.requestId} className="row-between" style={{ marginTop: 6 }}>
                    <span>
                      <strong>{rq.senderAlias}</strong> muốn kết bạn cùng học
                    </span>
                    <div style={{ display: 'flex', gap: 6 }}>
                      <button
                        type="button"
                        className="btn btn-primary btn-compact"
                        onClick={async () => {
                          await iosApi.respondFriendRequest(rq.requestId, 'accept');
                          setFriends(await iosApi.fetchFriends());
                          setFriendReqs(await iosApi.fetchFriendRequests());
                        }}
                      >
                        Đồng ý
                      </button>
                      <button
                        type="button"
                        className="btn btn-ghost btn-compact"
                        onClick={async () => {
                          await iosApi.respondFriendRequest(rq.requestId, 'decline');
                          setFriendReqs(await iosApi.fetchFriendRequests());
                        }}
                      >
                        Bỏ qua
                      </button>
                    </div>
                  </div>
                ))}
              </div>
            )}

            {searchResults.length > 0 && (
              <div style={{ display: 'grid', gap: 8, marginBottom: 12 }}>
                {searchResults.map((st) => (
                  <div
                    key={st.userId}
                    className="sub-box-soft"
                    style={{ marginBottom: 0, display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: 8 }}
                  >
                    <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
                      <AvatarBadgeView avatarId={st.avatarId} size={36} />
                      <div>
                        <strong>{st.alias}</strong>
                        <div style={{ fontSize: '0.8rem', color: 'var(--ink-muted)' }}>
                          {st.gradeLevel} · {st.studyLevel}
                        </div>
                      </div>
                    </div>
                    <div style={{ display: 'flex', gap: 6 }}>
                      <button
                        type="button"
                        className="btn btn-ghost btn-compact"
                        onClick={async () => {
                          const detail = await iosApi.fetchPublicProfile(st.userId);
                          setInspectedPeer(detail);
                        }}
                      >
                        Xem hồ sơ
                      </button>
                      {st.friendshipStatus !== 'friends' && (
                        <button
                          type="button"
                          className="btn btn-primary btn-compact"
                          onClick={async () => {
                            await iosApi.sendFriendRequest(st.userId);
                            setNoticeVi(`Đã gửi lời mời kết bạn tới ${st.alias}.`);
                          }}
                        >
                          Kết bạn
                        </button>
                      )}
                    </div>
                  </div>
                ))}
              </div>
            )}

            {friends.length > 0 && (
              <div style={{ display: 'flex', flexWrap: 'wrap', gap: 8 }}>
                {friends.map((fr) => (
                  <button
                    key={fr.userId}
                    type="button"
                    className="btn btn-secondary btn-compact"
                    onClick={() => setInspectedPeer(fr)}
                  >
                    {fr.alias} ({fr.gradeLevel})
                  </button>
                ))}
              </div>
            )}

            {inspectedPeer && (
              <div className="sub-box" style={{ marginTop: 12 }}>
                <div className="row-between">
                  <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
                    <AvatarBadgeView avatarId={inspectedPeer.avatarId} size={44} />
                    <div>
                      <strong>{inspectedPeer.alias}</strong>
                      <div style={{ fontSize: '0.82rem', color: 'var(--ink-muted)' }}>
                        {inspectedPeer.gradeLevel} · {inspectedPeer.studyLevel}
                      </div>
                    </div>
                  </div>
                  <button
                    type="button"
                    className="btn btn-ghost btn-compact"
                    onClick={() => setInspectedPeer(null)}
                  >
                    Đóng
                  </button>
                </div>
                <div style={{ fontSize: '0.84rem', marginTop: 8 }}>
                  Môn đang học:{' '}
                  {inspectedPeer.selectedSubjects.map((c) => getSubjectLabelVi(c)).join(', ') ||
                    'THPT'}
                  {inspectedPeer.goalLabel ? ` · Mục tiêu: ${inspectedPeer.goalLabel}` : ''}
                </div>
                <div style={{ marginTop: 8, display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                  <span style={{ fontSize: '0.76rem', color: 'var(--ink-muted)' }}>
                    (Giờ báo thức, TKB và email luôn được ẩn để bảo vệ quyền riêng tư)
                  </span>
                  <button
                    type="button"
                    className="btn btn-ghost btn-compact"
                    style={{ color: 'var(--danger)' }}
                    onClick={async () => {
                      await iosApi.blockStudent(inspectedPeer.userId);
                      setInspectedPeer(null);
                      setFriends(await iosApi.fetchFriends());
                      setNoticeVi('Đã chặn người dùng này.');
                    }}
                  >
                    Chặn
                  </button>
                </div>
              </div>
            )}
          </section>

          <section className="card">
            <div className="row-between" style={{ marginBottom: 10, flexWrap: 'wrap', gap: 8 }}>
              <strong style={{ fontSize: '1.02rem' }}>Bảng xếp hạng tuần theo 10 môn</strong>
              {!isGuestLocalMode && (
                <button
                  type="button"
                  className="btn btn-secondary btn-compact"
                  onClick={async () => {
                    const next = !lbOptIn;
                    setLbOptIn(next);
                    await iosApi.recordConsent('weekly_leaderboard_opt_in', next);
                    setNoticeVi(
                      next
                        ? 'Đã bật hiển thị biệt danh trên Bảng xếp hạng tuần.'
                        : 'Đã ẩn tên của bạn khỏi Bảng xếp hạng công khai.'
                    );
                  }}
                >
                  {lbOptIn ? 'Ẩn tên của tôi' : 'Tham gia BXH tuần'}
                </button>
              )}
            </div>

            <div className="weekday-row" style={{ marginBottom: 10 }}>
              {ALL_THPT_SUBJECTS.map((s) => (
                <button
                  key={s.code}
                  type="button"
                  className={`day-chip ${lbSubject === s.code ? 'day-chip-active' : ''}`}
                  onClick={() => setLbSubject(s.code)}
                >
                  {s.shortVi}
                </button>
              ))}
            </div>

            {lbEntries.length === 0 ? (
              <div className="sub-box-soft" style={{ fontSize: '0.86rem', color: 'var(--ink-muted)', marginBottom: 0 }}>
                Chưa có điểm xếp hạng môn {getSubjectLabelVi(lbSubject)} tuần này. Làm đề để ghi tên đầu tiên nhé!
              </div>
            ) : (
              <div style={{ display: 'grid', gap: 6 }}>
                {lbEntries.map((row) => (
                  <div
                    key={row.userId}
                    className="sub-box-soft"
                    style={{
                      marginBottom: 0,
                      display: 'flex',
                      justifyContent: 'space-between',
                      alignItems: 'center',
                      borderColor: row.isSelf ? 'var(--green-main)' : undefined,
                    }}
                  >
                    <div>
                      <strong>
                        #{row.rank} {row.alias}
                      </strong>{' '}
                      <span style={{ fontSize: '0.8rem', color: 'var(--ink-muted)' }}>
                        ({row.gradeBand} · Đúng {row.accuracyPercent}%)
                      </span>
                    </div>
                    <span className="pill pill-green">{row.weeklyXp} điểm</span>
                  </div>
                ))}
              </div>
            )}
          </section>
        </>
      )}

      {/* 4. MÀN CÀI ĐẶT TẬP TRUNG DUY NHẤT */}
      {subSection === 'settings' && (
        <div style={{ display: 'grid', gap: 12 }}>
          <section className="card">
            <h3 className="section-heading">Giao diện, Âm thanh &amp; Quán Cafe</h3>
            <div className="row-between" style={{ marginBottom: 12, flexWrap: 'wrap', gap: 8 }}>
              <span>Chế độ màu giao diện</span>
              <div className="weekday-row">
                <button
                  type="button"
                  className={`day-chip ${themeMode === 'light' ? 'day-chip-active' : ''}`}
                  onClick={() => onToggleTheme('light')}
                >
                  Sáng ấm (Khuyên dùng)
                </button>
                <button
                  type="button"
                  className={`day-chip ${themeMode === 'dark' ? 'day-chip-active' : ''}`}
                  onClick={() => onToggleTheme('dark')}
                >
                  Chế độ tối
                </button>
              </div>
            </div>

            <div className="row-between" style={{ marginBottom: 12 }}>
              <label style={{ display: 'inline-flex', alignItems: 'center', gap: 8, cursor: 'pointer' }}>
                <input
                  type="checkbox"
                  checked={cafePrefs.reduceMotion}
                  onChange={(e) => updateCafePref({ reduceMotion: e.target.checked })}
                />
                <span>Giảm chuyển động (bỏ qua cảnh chuyển động &amp; hiệu ứng lắc)</span>
              </label>
            </div>

            <div className="sub-box-soft" style={{ marginBottom: 12 }}>
              <strong style={{ display: 'block', marginBottom: 8 }}>Bộ trộn âm thanh góc học tập</strong>
              <div className="weekday-row" style={{ marginBottom: 10 }}>
                {(
                  [
                    { id: 'off', label: 'Tắt âm nền' },
                    { id: 'rain_porch', label: 'Mưa hiên quán' },
                    { id: 'warm_cafe', label: 'Quán cafe ấm' },
                    { id: 'deep_wave', label: 'Sóng tập trung' },
                  ] as Array<{ id: AmbientPresetId; label: string }>
                ).map((p) => (
                  <button
                    key={p.id}
                    type="button"
                    className={`day-chip ${audioCfg.ambientPreset === p.id ? 'day-chip-active' : ''}`}
                    onClick={() => {
                      soundEngine.setAmbientPreset(p.id);
                      setAudioCfg(soundEngine.getSettings());
                    }}
                  >
                    {p.label}
                  </button>
                ))}
              </div>

              {[
                {
                  label: `Âm nền không gian (${Math.round(audioCfg.ambienceSlider * 100)}%)`,
                  val: audioCfg.ambienceSlider,
                  onChg: (v: number) => soundEngine.updateSliders({ ambienceSlider: v }),
                },
                {
                  label: `Tiếng chuông & hiệu ứng (${Math.round(audioCfg.sfxSlider * 100)}%)`,
                  val: audioCfg.sfxSlider,
                  onChg: (v: number) => soundEngine.updateSliders({ sfxSlider: v }),
                },
                {
                  label: `Giọng đọc trợ giảng (${Math.round(audioCfg.voiceSlider * 100)}%)`,
                  val: audioCfg.voiceSlider,
                  onChg: (v: number) => soundEngine.updateSliders({ voiceSlider: v }),
                },
              ].map((sl) => (
                <div key={sl.label} style={{ marginBottom: 8 }}>
                  <div style={{ fontSize: '0.82rem', marginBottom: 2 }}>{sl.label}</div>
                  <input
                    type="range"
                    min={0}
                    max={1}
                    step={0.02}
                    value={sl.val}
                    className="audio-slider"
                    onChange={(e) => {
                      sl.onChg(Number(e.target.value));
                      setAudioCfg(soundEngine.getSettings());
                    }}
                  />
                </div>
              ))}
            </div>

            <div>
              <label className="field-label" htmlFor="cafe-hero-picker">
                Nhân vật đại diện trong Quán Cafe 2D (14 nhân vật)
              </label>
              <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
                <select
                  id="cafe-hero-picker"
                  className="input-field"
                  style={{ flex: 1 }}
                  value={cafePrefs.heroId}
                  onChange={(e) => updateCafePref({ heroId: e.target.value })}
                >
                  {CAFE_PLAYABLE_HEROES.map((h) => (
                    <option key={h.id} value={h.id}>
                      {h.nameVi} — {h.roleVi}
                    </option>
                  ))}
                </select>
                <button
                  type="button"
                  className="btn btn-secondary btn-compact"
                  onClick={() =>
                    updateCafePref({ fpsLimit: cafePrefs.fpsLimit === 60 ? 30 : 60 })
                  }
                >
                  {cafePrefs.fpsLimit === 60 ? '60 khung hình (Mượt)' : '30 khung hình (Tiết kiệm pin)'}
                </button>
              </div>
            </div>
          </section>

          {/* Thiết bị: Thêm ra Màn hình chính, Phím tắt Đồng hồ iPhone, Mã 6 số, Tải Android APK */}
          <section className="card">
            <h3 className="section-heading">Thiết bị &amp; Liên kết báo thức</h3>
            <div style={{ display: 'flex', flexWrap: 'wrap', gap: 8, marginBottom: 10 }}>
              <button
                type="button"
                className="btn btn-secondary btn-compact"
                onClick={() => setShowDeviceSetupGuide((v) => !v)}
              >
                {showDeviceSetupGuide
                  ? 'Ẩn hướng dẫn cài đặt'
                  : env.isIos
                    ? 'Hướng dẫn Thêm ra Màn hình chính & Phím tắt iPhone'
                    : 'Hướng dẫn Thêm ra Màn hình chính'}
              </button>

              {!isGuestLocalMode && (
                <button
                  type="button"
                  className="btn btn-secondary btn-compact"
                  onClick={async () => {
                    const hd = await iosApi.createSafariHandoff();
                    setHandoffCode(hd.handoffCode);
                  }}
                >
                  Lấy mã 6 số sang màn hình chính
                </button>
              )}

              {!env.isIos && (
                <a
                  href="/download/mindclock-android.apk"
                  className="btn btn-amber btn-compact"
                >
                  Tải ứng dụng Android (.apk)
                </a>
              )}
            </div>

            {handoffCode && (
              <div className="sub-box-amber" style={{ marginBottom: 10 }}>
                Mã nối tài khoản 1 lần của bạn: <strong style={{ fontSize: '1.2rem' }}>{handoffCode}</strong> (hiệu lực 10 phút).
              </div>
            )}

            {showDeviceSetupGuide && hub && (
              <IosOnboardingGuide
                env={env}
                shortcutConfig={hub.shortcutConfig}
                onHideGuide={() => setShowDeviceSetupGuide(false)}
              />
            )}
          </section>

          {/* Bảo mật tài khoản: Xác thực Gmail, Đổi mật khẩu, Đăng xuất & Xóa tài khoản */}
          {!isGuestLocalMode && (
            <section className="card">
              <h3 className="section-heading">Bảo mật tài khoản</h3>

              <div className="sub-box-soft" style={{ marginBottom: 12 }}>
                <div className="row-between" style={{ flexWrap: 'wrap', gap: 8 }}>
                  <div>
                    <strong>Hộp thư: {user.email}</strong>
                    <div style={{ fontSize: '0.8rem', color: 'var(--ink-muted)' }}>
                      {user.emailVerified
                        ? 'Đã xác thực mã 6 số'
                        : 'Chưa xác thực hộp thư'}
                    </div>
                  </div>
                  {!user.emailVerified && (
                    <button
                      type="button"
                      className="btn btn-amber btn-compact"
                      disabled={otpBusy || otpCooldown > 0}
                      onClick={async () => {
                        setOtpBusy(true);
                        try {
                          const res = await iosApi.sendEmailVerification();
                          setOtpCooldown(45);
                          setNoticeVi(
                            res.devPreviewCode
                              ? `${res.messageVi} (Mã thử nghiệm: ${res.devPreviewCode})`
                              : res.messageVi
                          );
                        } catch (err) {
                          setErrorVi(err instanceof Error ? err.message : 'Chưa gửi được mã.');
                        } finally {
                          setOtpBusy(false);
                        }
                      }}
                    >
                      {otpCooldown > 0 ? `Gửi lại sau ${otpCooldown}s` : 'Gửi mã 6 số về hộp thư'}
                    </button>
                  )}
                </div>

                {!user.emailVerified && (
                  <div style={{ display: 'flex', gap: 8, marginTop: 8 }}>
                    <input
                      type="text"
                      className="input-field"
                      placeholder="Nhập mã 6 số trong hộp thư..."
                      maxLength={6}
                      value={otpInput}
                      onChange={(e) => setOtpInput(e.target.value)}
                    />
                    <button
                      type="button"
                      className="btn btn-primary btn-compact"
                      disabled={otpBusy || otpInput.trim().length < 6}
                      onClick={async () => {
                        setOtpBusy(true);
                        try {
                          const res = await iosApi.verifyEmailCode(otpInput.trim());
                          onUserUpdated(res.user);
                          setNoticeVi(res.messageVi);
                        } catch (err) {
                          setErrorVi(err instanceof Error ? err.message : 'Mã chưa chính xác.');
                        } finally {
                          setOtpBusy(false);
                        }
                      }}
                    >
                      Xác nhận
                    </button>
                  </div>
                )}
              </div>

              <form onSubmit={handleChangePassword} className="sub-box-soft" style={{ marginBottom: 12 }}>
                <strong style={{ display: 'block', marginBottom: 8 }}>Đổi mật khẩu đăng nhập</strong>
                <div style={{ display: 'grid', gap: 8 }}>
                  <input
                    type="password"
                    className="input-field"
                    placeholder="Mật khẩu hiện tại"
                    value={curPw}
                    onChange={(e) => setCurPw(e.target.value)}
                  />
                  <input
                    type="password"
                    className="input-field"
                    placeholder="Mật khẩu mới (8+ ký tự, chữ hoa, số, ký tự đặc biệt)"
                    value={newPw}
                    onChange={(e) => setNewPw(e.target.value)}
                  />
                  <button
                    type="submit"
                    className="btn btn-secondary btn-compact"
                    disabled={pwBusy || !curPw || !newPw}
                  >
                    {pwBusy ? 'Đang cập nhật...' : 'Cập nhật mật khẩu mới'}
                  </button>
                </div>
              </form>

              <div className="row-between" style={{ flexWrap: 'wrap', gap: 8 }}>
                {!confirmLogout ? (
                  <button
                    type="button"
                    className="btn btn-secondary btn-compact"
                    onClick={() => setConfirmLogout(true)}
                  >
                    Đăng xuất tài khoản
                  </button>
                ) : (
                  <div style={{ display: 'flex', gap: 6, alignItems: 'center' }}>
                    <span style={{ fontSize: '0.84rem' }}>Xác nhận đăng xuất?</span>
                    <button
                      type="button"
                      className="btn btn-amber btn-compact"
                      onClick={() => void onLogout()}
                    >
                      Đăng xuất
                    </button>
                    <button
                      type="button"
                      className="btn btn-ghost btn-compact"
                      onClick={() => setConfirmLogout(false)}
                    >
                      Hủy
                    </button>
                  </div>
                )}

                <button
                  type="button"
                  className="btn btn-ghost btn-compact"
                  style={{ color: 'var(--danger)' }}
                  onClick={() => setShowDeleteConfirm((v) => !v)}
                >
                  Xóa tài khoản &amp; dữ liệu
                </button>
              </div>

              {showDeleteConfirm && (
                <div className="sub-box" style={{ marginTop: 10, borderColor: 'var(--danger)' }}>
                  <strong style={{ color: 'var(--danger)' }}>
                    Xác nhận xóa vĩnh viễn tài khoản trực tuyến
                  </strong>
                  <p style={{ fontSize: '0.84rem', margin: '6px 0' }}>
                    Thao tác này sẽ xóa toàn bộ hồ sơ, lịch sử làm bài và nhóm của bạn trên máy chủ. Nhập chữ <strong>XOA</strong> để xác nhận:
                  </p>
                  <div style={{ display: 'flex', gap: 8 }}>
                    <input
                      type="text"
                      className="input-field"
                      placeholder="Nhập XOA"
                      value={deleteConfirmWord}
                      onChange={(e) => setDeleteConfirmWord(e.target.value)}
                    />
                    <button
                      type="button"
                      className="btn btn-amber btn-compact"
                      disabled={deletingAccount || deleteConfirmWord.trim().toUpperCase() !== 'XOA'}
                      onClick={async () => {
                        setDeletingAccount(true);
                        try {
                          await iosApi.deleteAccount();
                          onAccountDeleted();
                        } catch (err) {
                          setErrorVi(
                            err instanceof Error ? err.message : 'Chưa xóa được tài khoản.'
                          );
                        } finally {
                          setDeletingAccount(false);
                        }
                      }}
                    >
                      {deletingAccount ? 'Đang xóa...' : 'Xóa vĩnh viễn'}
                    </button>
                  </div>
                </div>
              )}
            </section>
          )}
        </div>
      )}
    </div>
  );
};
