import React, { useEffect, useState } from 'react';
import { iosApi, t223CafeApi } from '../lib/apiClient';
import {
  ALL_THPT_SUBJECTS,
  getSubjectLabelVi,
  loadCustomAvatarDataUrl,
} from '../lib/catalog';
import { IosEnvironment } from '../lib/iosBridge';
import { MathText } from './MathText';
import { ShortcutQuickAction } from '../lib/shortcutCatalog';
import { soundEngine } from '../lib/soundEngine';
import {
  AdaptiveProfileResponse,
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
import { AvatarBadgeView, BadgeArtView, SeasonRankIcon } from './AvatarBadgeView';
import { LeaderboardAndTitlesPanel } from './LeaderboardAndTitlesPanel';
import { MasteryReadinessCard } from './MasteryReadinessCard';
import { SettingsModal } from './SettingsModal';
import { ShareMilestoneCardModal } from './ShareMilestoneCardModal';
import { WellbeingAndReviewPanel } from './WellbeingAndReviewPanel';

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
  onTriggerQuickAction?: (action: ShortcutQuickAction) => void;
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
  onTriggerQuickAction,
  onRequireLogin,
  onLogout,
  onAccountDeleted,
}) => {
  const [subSection, setSubSection] = useState<'overview' | 'cosmetics' | 'community'>(
    initialSubSection === 'settings' ? 'overview' : initialSubSection
  );
  const [showSettingsModal, setShowSettingsModal] = useState<boolean>(
    initialSubSection === 'settings'
  );
  const [settingsInitialTab, setSettingsInitialTab] = useState<'display' | 'device' | 'account'>(
    initialSubSection === 'settings' ? 'account' : 'display'
  );
  const [noticeVi, setNoticeVi] = useState<string | null>(null);
  const [errorVi, setErrorVi] = useState<string | null>(null);

  const [coreProfile, setCoreProfile] = useState<CoreUserProfile | null>(null);
  const [showcase, setShowcase] = useState<ProfileShowcaseSnapshot | null>(null);
  const [progress, setProgress] = useState<ProgressSummarySnapshot | null>(null);
  const [learningSum, setLearningSum] = useState<{
    totalQuestions: number;
    accuracyPercent: number;
    focusMinutes: number;
    resolvedMistakes: number;
    topics: Array<{
      topicTitleVi: string;
      subjectCode: string;
      accuracyPercent: number;
      attempts: number;
    }>;
  } | null>(null);

  const [reports, setReports] = useState<DailyReportItem[]>([]);
  const [feeling, setFeeling] = useState<'focused' | 'steady' | 'tired'>('focused');
  const [reflectionNote, setReflectionNote] = useState('');
  const [savingReport, setSavingReport] = useState(false);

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
  const [lbOptIn, setLbOptIn] = useState<boolean>(false);
  const [adaptiveProfile, setAdaptiveProfile] = useState<AdaptiveProfileResponse | null>(null);
  const [shareCardOpen, setShareCardOpen] = useState<boolean>(false);
  const [t223EquippedTitleVi, setT223EquippedTitleVi] = useState<string | null>(null);

  useEffect(() => {
    if (initialSubSection === 'settings') {
      setSettingsInitialTab('account');
      setShowSettingsModal(true);
    } else {
      setSubSection(initialSubSection);
    }
  }, [initialSubSection]);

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
    t223CafeApi
      .fetchCafeStoryProgress()
      .then((sp) => {
        if (sp?.equippedTitle?.nameVi) {
          setT223EquippedTitleVi(sp.equippedTitle.nameVi);
        }
      })
      .catch(() => undefined);
  }, [isGuestLocalMode, user.userId]);

  useEffect(() => {
    if (isGuestLocalMode || subSection !== 'community') return;
    iosApi
      .fetchWeeklyLeaderboard(lbSubject)
      .then((rows) => setLbEntries(rows))
      .catch(() => setLbEntries([]));
  }, [isGuestLocalMode, subSection, lbSubject]);

  const customAvatar =
    coreProfile?.customAvatarUrl || user.customAvatarUrl || loadCustomAvatarDataUrl(user.userId);
  const mistakes = loadStoredMistakes();
  const seasonRankObj = showcase?.seasonRank as (typeof showcase extends undefined ? never : Record<string, unknown>) | undefined;
  const rankColor = String(seasonRankObj?.frameColorHex || seasonRankObj?.frameColor || '#126F73');
  const rankTierId = String(seasonRankObj?.tierId || seasonRankObj?.tier || 'dong');
  const equippedBadgeId = coreProfile?.equippedBadgeId || showcase?.equippedBadgeId || 'tan_binh';
  const equippedTitleVi =
    t223EquippedTitleVi ||
    coreProfile?.equippedTitleVi ||
    showcase?.equippedTitleVi ||
    'Bạn đồng hành MindClock';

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

  const openSelfPublicProfilePreview = () => {
    setSubSection('community');
    setInspectedPeer({
      userId: user.userId,
      alias: user.alias,
      avatarId: coreProfile?.avatarId || user.avatarId || 'avatar_sunrise',
      gradeLevel: user.gradeBand || 'Lớp 12',
      studyLevel: equippedTitleVi,
      selectedSubjects: user.selectedSubjects || ['TOAN'],
      goalLabel: coreProfile?.goalLabel || user.goalLabel,
      friendshipStatus: 'self',
    });
  };

  const switchSubSection = (next: 'overview' | 'cosmetics' | 'community') => {
    setSubSection(next);
    window.scrollTo({ top: 0, behavior: 'smooth' });
  };

  return (
    <div style={{ display: 'grid', gap: 12, paddingBottom: 28 }}>
      {/* Thẻ tóm tắt Hồ sơ */}
      <section className="card card-green mc-enter" aria-label="Hồ sơ cá nhân" style={{ marginBottom: 0 }}>
        <div className="row-between" style={{ flexWrap: 'wrap', gap: 12, marginBottom: 12 }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: 12 }}>
            <AvatarBadgeView
              avatarId={coreProfile?.avatarId || user.avatarId}
              customDataUrl={customAvatar}
              size={64}
              ringColorHex={rankColor}
            />
            <div>
              <div style={{ display: 'flex', alignItems: 'center', gap: 6, flexWrap: 'wrap' }}>
                <strong style={{ fontSize: '1.16rem' }}>{user.alias}</strong>
                <span className="pill pill-amber">
                  <SeasonRankIcon
                    tierId={rankTierId}
                    labelVi={showcase?.seasonRank?.labelVi || 'Đồng'}
                    size={16}
                  />
                  <span>{showcase?.seasonRank?.labelVi || 'Đồng · Khởi hành'}</span>
                </span>
              </div>
              <div style={{ fontSize: '0.84rem', color: 'var(--ink-muted)', marginTop: 3 }}>
                {user.gradeBand} · Cấp {showcase?.level ?? progress?.level ?? 1} ·{' '}
                {showcase?.xp ?? progress?.totalXp ?? 0} điểm
              </div>
              <div
                style={{
                  display: 'flex',
                  alignItems: 'center',
                  gap: 6,
                  marginTop: 4,
                  fontSize: '0.83rem',
                  fontWeight: 700,
                }}
              >
                <BadgeArtView badgeId={equippedBadgeId} size={24} />
                <span>{equippedTitleVi}</span>
              </div>
              {coreProfile?.goalLabel && (
                <div style={{ fontSize: '0.81rem', color: 'var(--ink-muted)', marginTop: 2 }}>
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
              <>
                <button
                  type="button"
                  className="btn btn-secondary btn-compact"
                  style={{ minHeight: 44, whiteSpace: 'nowrap' }}
                  onClick={() => setShareCardOpen(true)}
                >
                  Thẻ 9:16
                </button>
                <button
                  type="button"
                  className="btn btn-secondary btn-compact"
                  onClick={onEditProfileAndPlan}
                >
                  Sửa hồ sơ
                </button>
                <button
                  type="button"
                  className="btn btn-ghost btn-compact"
                  style={{ minHeight: 44 }}
                  onClick={openSelfPublicProfilePreview}
                >
                  Hồ sơ công khai
                </button>
              </>
            )}
          </div>
        </div>

        <div className="segmented-control">
          <button
            type="button"
            className={`segmented-btn ${subSection === 'overview' ? 'segmented-btn-active' : ''}`}
            onClick={() => switchSubSection('overview')}
          >
            Tiến độ
          </button>
          <button
            type="button"
            className={`segmented-btn ${subSection === 'cosmetics' ? 'segmented-btn-active' : ''}`}
            onClick={() => switchSubSection('cosmetics')}
          >
            Danh hiệu
          </button>
          <button
            type="button"
            className={`segmented-btn ${subSection === 'community' ? 'segmented-btn-active' : ''}`}
            onClick={() => switchSubSection('community')}
          >
            Bạn bè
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

      {/* 1. TIẾN ĐỘ HỌC, CHUYÊN ĐỀ, SỔ LỖI SAI & NHẬT KÝ CUỐI NGÀY */}
      {subSection === 'overview' && (
        <>
          <MasteryReadinessCard
            subjectCode={user.selectedSubjects?.[0] || 'TOAN'}
            isGuestLocalMode={isGuestLocalMode}
            onProfileLoaded={setAdaptiveProfile}
            onPracticeWeakTopic={(subj) => onOpenMistakeRepair(subj)}
          />

          {(!isGuestLocalMode || (learningSum?.totalQuestions ?? 0) > 0) && (
          <section className="card" style={{ marginBottom: 0 }}>
            <h3 className="section-heading">Tiến độ học tập</h3>
            <div className="stat-strip-4">
              <div className="stat-cell">
                <div className="stat-cell-val">{learningSum?.totalQuestions ?? 0} câu</div>
                <div className="stat-cell-lbl">Đã làm</div>
              </div>
              <div className="stat-cell">
                <div className="stat-cell-val">{learningSum?.accuracyPercent ?? 0}%</div>
                <div className="stat-cell-lbl">Chính xác</div>
              </div>
              <div className="stat-cell">
                <div className="stat-cell-val">
                  {learningSum?.focusMinutes ?? hub?.todayFocusMinutes ?? 0}p
                </div>
                <div className="stat-cell-lbl">Giờ học</div>
              </div>
              <div className="stat-cell">
                <div className="stat-cell-val">{learningSum?.resolvedMistakes ?? 0} lỗi</div>
                <div className="stat-cell-lbl">Đã sửa</div>
              </div>
            </div>

            {learningSum?.topics && learningSum.topics.length > 0 && (
              <div style={{ display: 'grid', gap: 6, marginBottom: 12 }}>
                <strong style={{ fontSize: '0.88rem' }}>Chuyên đề đã luyện</strong>
                {learningSum.topics.slice(0, 4).map((tp, idx) => (
                  <div
                    key={`${tp.subjectCode}_${idx}`}
                    className="sub-box-soft"
                    style={{ marginBottom: 0, padding: '8px 10px' }}
                  >
                    <div className="row-between" style={{ fontSize: '0.84rem', marginBottom: 4 }}>
                      <strong>
                        {getSubjectLabelVi(tp.subjectCode)} · {tp.topicTitleVi}
                      </strong>
                      <span>{tp.accuracyPercent}%</span>
                    </div>
                    <div
                      style={{
                        height: 5,
                        borderRadius: 999,
                        background: 'var(--bg-card)',
                        overflow: 'hidden',
                      }}
                    >
                      <div
                        style={{
                          width: `${Math.min(100, Math.max(0, tp.accuracyPercent))}%`,
                          height: '100%',
                          background: tp.accuracyPercent >= 75 ? 'var(--green-main)' : '#F4B95F',
                        }}
                      />
                    </div>
                  </div>
                ))}
              </div>
            )}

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
                  Cần sửa ({mistakes.length})
                </strong>
                {mistakes.slice(0, 4).map((m) => (
                  <div key={m.questionId} className="sub-box-soft" style={{ marginBottom: 8 }}>
                    <div className="row-between" style={{ gap: 8 }}>
                      <div>
                        <strong style={{ fontSize: '0.88rem' }}>
                          {getSubjectLabelVi(m.subjectCode)} · {m.topicTitleVi}
                        </strong>
                        <div style={{ fontSize: '0.8rem', color: 'var(--ink-muted)' }}>
                          <MathText text={m.whereWentWrongVi} />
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
          )}

          <WellbeingAndReviewPanel
            isGuestLocalMode={isGuestLocalMode}
            wakeTimeFromAlarm={
              hub?.alarms?.find((a) => a.enabled)?.localTime || hub?.alarms?.[0]?.localTime || null
            }
            onStartMistakeReview={onOpenMistakeRepair}
          />

          {!isGuestLocalMode && (
            <section className="card" style={{ marginBottom: 0 }}>
              <h3 className="section-heading">Nhìn lại hôm nay</h3>
              <div className="weekday-row" style={{ marginBottom: 8 }}>
                {(
                  [
                    { id: 'focused', label: 'Tập trung tốt' },
                    { id: 'steady', label: 'Đều nhịp' },
                    { id: 'tired', label: 'Hơi mệt' },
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
                      setNoticeVi('Đã lưu nhật ký hôm nay.');
                    } catch (err) {
                      setErrorVi(err instanceof Error ? err.message : 'Chưa lưu được nhật ký.');
                    } finally {
                      setSavingReport(false);
                    }
                  }}
                >
                  Lưu nhật ký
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

      {/* 2. KHO DANH HIỆU & HUY HIỆU (Ảnh gốc từ App Android) */}
      {subSection === 'cosmetics' && (
        <section className="card" style={{ marginBottom: 0 }}>
          <h3 className="section-heading">Danh hiệu &amp; Huy hiệu</h3>
          {isGuestLocalMode ? (
            <p style={{ fontSize: '0.9rem', color: 'var(--ink-muted)' }}>
              Đăng nhập tài khoản để mở khóa Danh hiệu và Huy hiệu mùa giải.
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
                      style={{
                        marginBottom: 0,
                        display: 'flex',
                        justifyContent: 'space-between',
                        alignItems: 'center',
                        gap: 8,
                      }}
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

              <strong style={{ display: 'block', marginBottom: 8 }}>Bộ sưu tập Huy hiệu</strong>
              <div style={{ display: 'grid', gap: 8 }}>
                {(coreProfile?.availableBadges || []).map((b) => {
                  const badgeAny = b as unknown as { id: string; labelVi?: string; nameVi?: string; unlockRuleVi?: string; unlocked?: boolean };
                  const badgeLabel = badgeAny.labelVi || badgeAny.nameVi || badgeAny.id;
                  const equipped = equippedBadgeId === b.id;
                  return (
                    <div
                      key={b.id}
                      className="sub-box-soft"
                      style={{
                        marginBottom: 0,
                        display: 'flex',
                        justifyContent: 'space-between',
                        alignItems: 'center',
                        gap: 10,
                      }}
                    >
                      <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
                        <BadgeArtView badgeId={b.id} labelVi={badgeLabel} size={42} />
                        <div>
                          <strong>{badgeLabel}</strong>
                          <div style={{ fontSize: '0.8rem', color: 'var(--ink-muted)' }}>
                            {badgeAny.unlockRuleVi || ''}
                          </div>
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

              {(showcase?.arenaBadges || []).length > 0 && (
                <>
                  <strong style={{ display: 'block', marginTop: 14, marginBottom: 8 }}>
                    Huy hiệu Đấu trường
                  </strong>
                  <div style={{ display: 'grid', gap: 8 }}>
                    {(showcase?.arenaBadges || []).map((ab) => (
                      <div
                        key={ab.id}
                        className="sub-box-soft"
                        style={{
                          marginBottom: 0,
                          display: 'flex',
                          justifyContent: 'space-between',
                          alignItems: 'center',
                          gap: 10,
                        }}
                      >
                        <div>
                          <strong>{ab.nameVi}</strong>
                          <div style={{ fontSize: '0.8rem', color: 'var(--ink-muted)' }}>
                            {ab.unlockRuleVi}
                          </div>
                        </div>
                        <span className={`pill ${ab.unlocked ? 'pill-green' : 'pill-neutral'}`}>
                          {ab.unlocked ? 'Đã đạt' : 'Đang phấn đấu'}
                        </span>
                      </div>
                    ))}
                  </div>
                </>
              )}
            </>
          )}
        </section>
      )}
      {subSection === 'cosmetics' && !isGuestLocalMode && (
        <LeaderboardAndTitlesPanel
          defaultSubjectCode={user.selectedSubjects?.[0] || 'TOAN'}
          onTitleEquipped={(nextTitleVi) => {
            setT223EquippedTitleVi(nextTitleVi);
            setNoticeVi(`Đã đeo danh hiệu "${nextTitleVi}"!`);
          }}
        />
      )}

      {/* 3. BẠN BÈ, HỒ SƠ CÔNG KHAI & BẢNG XẾP HẠNG TUẦN 10 MÔN */}
      {subSection === 'community' && (
        <>
          <section className="card" style={{ marginBottom: 0 }}>
            <div className="row-between" style={{ marginBottom: 10, flexWrap: 'wrap', gap: 8 }}>
              <strong style={{ fontSize: '1.02rem' }}>Bạn bè ({friends.length})</strong>
              <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
                <button
                  type="button"
                  className="btn btn-secondary btn-compact"
                  onClick={onOpenGroupsModal}
                >
                  Nhóm giữ chuỗi
                </button>
              </div>
            </div>

            <form
              onSubmit={handleSearchPeers}
              style={{ display: 'flex', gap: 8, marginBottom: 10 }}
            >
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
                <strong>Lời mời kết bạn đến</strong>
                {friendReqs.incoming.map((rq) => (
                  <div key={rq.requestId} className="row-between" style={{ marginTop: 6 }}>
                    <span>
                      <strong>{rq.senderAlias}</strong> muốn kết bạn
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

            {friendReqs.outgoing.length > 0 && (
              <div className="sub-box-soft" style={{ marginBottom: 10 }}>
                <strong>Lời mời đã gửi</strong>
                {friendReqs.outgoing.map((rq) => (
                  <div key={rq.requestId} className="row-between" style={{ marginTop: 6 }}>
                    <span>
                      Đang chờ <strong>{rq.receiverAlias}</strong> phản hồi
                    </span>
                    <button
                      type="button"
                      className="btn btn-ghost btn-compact"
                      onClick={async () => {
                        await iosApi.respondFriendRequest(rq.requestId, 'cancel');
                        setFriendReqs(await iosApi.fetchFriendRequests());
                      }}
                    >
                      Thu hồi
                    </button>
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
                    style={{
                      marginBottom: 0,
                      display: 'flex',
                      justifyContent: 'space-between',
                      alignItems: 'center',
                      gap: 8,
                    }}
                  >
                    <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
                      <AvatarBadgeView avatarId={st.avatarId} size={38} />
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
                            setFriendReqs(await iosApi.fetchFriendRequests());
                            setNoticeVi(`Đã gửi lời mời tới ${st.alias}.`);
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
                    {fr.alias.split(' ').slice(0, 2).join(' ')}
                  </button>
                ))}
              </div>
            )}

            {inspectedPeer && (
              <div className="sub-box" style={{ marginTop: 12, marginBottom: 0 }}>
                <div className="row-between">
                  <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
                    <AvatarBadgeView avatarId={inspectedPeer.avatarId} size={46} />
                    <div>
                      <strong>
                        {inspectedPeer.alias}
                        {inspectedPeer.friendshipStatus === 'self' ? ' (Hồ sơ của bạn)' : ''}
                      </strong>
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
                <div
                  style={{
                    marginTop: 8,
                    display: 'flex',
                    justifyContent: 'space-between',
                    alignItems: 'center',
                  }}
                >
                  <span style={{ fontSize: '0.76rem', color: 'var(--ink-muted)' }}>
                    Giờ báo thức, lịch học và hộp thư luôn được ẩn riêng tư.
                  </span>
                  {inspectedPeer.friendshipStatus !== 'self' && (
                    <button
                      type="button"
                      className="btn btn-ghost btn-compact"
                      style={{ color: 'var(--danger-main)' }}
                      onClick={async () => {
                        await iosApi.blockStudent(inspectedPeer.userId);
                        setInspectedPeer(null);
                        setFriends(await iosApi.fetchFriends());
                        setNoticeVi('Đã chặn người dùng này.');
                      }}
                    >
                      Chặn
                    </button>
                  )}
                </div>
              </div>
            )}
          </section>

          <section className="card" style={{ marginBottom: 0 }}>
            <div className="row-between" style={{ marginBottom: 10, flexWrap: 'wrap', gap: 8 }}>
              <strong style={{ fontSize: '1.02rem' }}>Bảng xếp hạng tuần</strong>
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
                        ? 'Đã hiển thị biệt danh trên Bảng xếp hạng tuần.'
                        : 'Đã ẩn tên khỏi Bảng xếp hạng tuần.'
                    );
                  }}
                >
                  {lbOptIn ? 'Ẩn tên' : 'Tham gia BXH'}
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
              <div
                className="sub-box-soft"
                style={{ fontSize: '0.86rem', color: 'var(--ink-muted)', marginBottom: 0 }}
              >
                Chưa có điểm xếp hạng môn {getSubjectLabelVi(lbSubject)} tuần này.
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

      {showSettingsModal && (
        <SettingsModal
          user={user}
          hub={hub}
          env={env}
          isGuestLocalMode={isGuestLocalMode}
          initialTab={settingsInitialTab}
          themeMode={themeMode}
          onToggleTheme={onToggleTheme}
          onUserUpdated={onUserUpdated}
          onTriggerQuickAction={onTriggerQuickAction}
          onRequireLogin={onRequireLogin}
          onLogout={onLogout}
          onAccountDeleted={onAccountDeleted}
          onClose={() => setShowSettingsModal(false)}
        />
      )}

      <ShareMilestoneCardModal
        open={shareCardOpen}
        alias={user.alias}
        streakDays={showcase?.streak ?? progress?.streak ?? 0}
        subjectCode={user.selectedSubjects?.[0] || 'TOAN'}
        headlineVi={equippedTitleVi}
        sublineVi={`Cấp ${showcase?.level ?? progress?.level ?? 1} · ${showcase?.xp ?? progress?.totalXp ?? 0} điểm`}
        masteryBandVi={adaptiveProfile?.masteryBandVi}
        suggestedDrinkVi={adaptiveProfile?.suggestedDrinkVi}
        onClose={() => setShareCardOpen(false)}
      />
    </div>
  );
};
