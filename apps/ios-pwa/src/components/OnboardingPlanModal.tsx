import React, { useEffect, useMemo, useState } from 'react';
import { iosApi } from '../lib/apiClient';
import {
  ALL_THPT_SUBJECTS,
  ConfirmedStudyPlan,
  GRADE_LEVELS_VI,
  PRESET_AVATARS,
  STUDY_SELF_LEVELS,
  StudySelfLevelId,
  generateDraftStudyPlan,
  loadConfirmedStudyPlan,
  loadCustomAvatarDataUrl,
  saveConfirmedStudyPlan,
  saveCustomAvatarDataUrl,
} from '../lib/catalog';
import { requestBrowserNotificationPermission } from '../lib/iosBridge';
import { soundEngine } from '../lib/soundEngine';
import { StudentUser } from '../types';
import { AvatarBadgeView } from './AvatarBadgeView';

interface OnboardingPlanModalProps {
  user: StudentUser;
  isGuestLocalMode?: boolean;
  onCompleted: (updatedUser: StudentUser, plan: ConfirmedStudyPlan | null) => void;
  onClose?: () => void;
}

export const OnboardingPlanModal: React.FC<OnboardingPlanModalProps> = ({
  user,
  isGuestLocalMode = false,
  onCompleted,
  onClose,
}) => {
  const serverPlan =
    user.confirmedPlan && typeof user.confirmedPlan === 'object'
      ? (user.confirmedPlan as ConfirmedStudyPlan)
      : null;
  const existingPlan = serverPlan || loadConfirmedStudyPlan(user.userId);
  const [alias, setAlias] = useState(user.alias || 'Học sinh');
  const [avatarId, setAvatarId] = useState(user.avatarId || 'avatar_sunrise');
  const [customAvatar, setCustomAvatar] = useState<string | null>(
    () => user.customAvatarUrl || loadCustomAvatarDataUrl(user.userId)
  );
  const [gradeBand, setGradeBand] = useState(user.gradeBand || 'Lớp 12');
  const [selectedSubjects, setSelectedSubjects] = useState<string[]>(
    user.selectedSubjects?.length > 0 ? user.selectedSubjects : ['TOAN', 'VAT_LY', 'HOA_HOC']
  );
  const [subjectLevels, setSubjectLevels] = useState<Record<string, StudySelfLevelId>>(
    existingPlan?.subjectLevels || { TOAN: 'exam_prep', VAT_LY: 'basic', HOA_HOC: 'basic' }
  );
  const [goalLabel, setGoalLabel] = useState(
    user.goalLabel || existingPlan?.goalLabel || 'Dậy đúng giờ và nắm vững kiến thức trên lớp'
  );
  const [curriculumTopics, setCurriculumTopics] = useState<Record<string, string>>({});
  const [schoolWeek, setSchoolWeek] = useState<number>(1);
  const [showProfileSection, setShowProfileSection] = useState<boolean>(() => !existingPlan);
  const [saving, setSaving] = useState(false);
  const [noticeVi, setNoticeVi] = useState<string | null>(null);
  const [notifGranted, setNotifGranted] = useState<boolean>(
    typeof Notification !== 'undefined' && Notification.permission === 'granted'
  );

  useEffect(() => {
    if (isGuestLocalMode) return;
    let active = true;
    iosApi
      .fetchCurriculumMemory()
      .then((mem) => {
        if (!active) return;
        setSchoolWeek(mem.schoolWeek || 1);
        const map: Record<string, string> = {};
        for (const item of mem.items) {
          if (item.currentTopic) {
            map[item.subjectCode] = item.currentTopic;
          }
        }
        setCurriculumTopics(map);
      })
      .catch(() => undefined);
    return () => {
      active = false;
    };
  }, [isGuestLocalMode]);

  const draftItems = useMemo(
    () =>
      generateDraftStudyPlan({
        gradeBand,
        selectedSubjects,
        subjectLevels,
        goalLabel,
        curriculumTopics,
      }),
    [gradeBand, selectedSubjects, subjectLevels, goalLabel, curriculumTopics]
  );

  const toggleSubject = (code: string) => {
    soundEngine.playUiTap();
    setSelectedSubjects((prev) =>
      prev.includes(code)
        ? prev.length > 1
          ? prev.filter((x) => x !== code)
          : prev
        : [...prev, code]
    );
  };

  const cycleLevel = (code: string) => {
    soundEngine.playUiTap();
    const order: StudySelfLevelId[] = ['starter', 'basic', 'exam_prep', 'advanced'];
    const cur = subjectLevels[code] || 'basic';
    const next = order[(order.indexOf(cur) + 1) % order.length];
    setSubjectLevels((prev) => ({ ...prev, [code]: next }));
  };

  const handleAvatarUpload = async (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (!file) return;
    try {
      const { compressAvatarImageFile } = await import('../lib/catalog');
      const dataUrl = await compressAvatarImageFile(file);
      if (dataUrl.startsWith('data:image/')) {
        setCustomAvatar(dataUrl);
        saveCustomAvatarDataUrl(user.userId, dataUrl);
      }
    } catch {
      setNoticeVi('Chưa đọc được ảnh đại diện. Bạn thử chọn ảnh khác nhé.');
    }
  };

  const handleSave = async (confirmPlan: boolean) => {
    setSaving(true);
    setNoticeVi(null);
    const primaryLevel = subjectLevels[selectedSubjects[0]] || 'basic';
    const plan: ConfirmedStudyPlan | null = confirmPlan
      ? {
          gradeBand,
          goalLabel: goalLabel.trim() || 'Ôn tập hằng ngày',
          confirmedAtIso: new Date().toISOString(),
          subjectLevels,
          items: draftItems,
        }
      : loadConfirmedStudyPlan(user.userId);

    let nextUser: StudentUser = {
      ...user,
      alias: alias.trim() || user.alias,
      avatarId,
      customAvatarUrl: customAvatar || '',
      confirmedPlan: plan,
      studyLevel: primaryLevel,
      goalLabel: goalLabel.trim(),
      gradeBand,
      selectedSubjects,
    };

    try {
      if (!isGuestLocalMode) {
        const updated = await iosApi.patchCoreProfile({
          alias: nextUser.alias,
          avatarId,
          customAvatarUrl: customAvatar || '',
          confirmedPlan: plan || undefined,
          subjectLevels,
          studyLevel: primaryLevel,
          gradeLevel: gradeBand,
          selectedSubjects,
          goalLabel: nextUser.goalLabel,
        });
        await iosApi
          .recordConsent('terms_and_privacy', true)
          .catch(() => undefined);
        nextUser = {
          ...nextUser,
          alias: updated.alias || nextUser.alias,
          avatarId: updated.avatarId || avatarId,
          customAvatarUrl:
            updated.customAvatarUrl !== undefined
              ? updated.customAvatarUrl
              : customAvatar || '',
          gradeBand: updated.gradeLevel || gradeBand,
          selectedSubjects:
            updated.selectedSubjects?.length > 0 ? updated.selectedSubjects : selectedSubjects,
        };
      }

      saveCustomAvatarDataUrl(user.userId, customAvatar);
      saveConfirmedStudyPlan(user.userId, plan);
      soundEngine.playRewardChime('correct');
      onCompleted(nextUser, plan);
    } catch (err) {
      setNoticeVi(
        err instanceof Error ? err.message : 'Chưa lưu được hồ sơ học tập. Bạn thử lại nhé.'
      );
    } finally {
      setSaving(false);
    }
  };

  return (
    <div className="modal-backdrop" role="dialog" aria-modal="true" aria-label="Thiết lập hồ sơ và lộ trình học">
      <div className="modal-sheet" style={{ maxWidth: 680 }}>
        <div className="row-between" style={{ marginBottom: 12 }}>
          <div>
            <span className="pill pill-green">Khởi tạo lộ trình THPT</span>
            <h2 className="section-heading" style={{ marginTop: 6, marginBottom: 0 }}>
              Hồ sơ môn học &amp; Kế hoạch mỗi ngày
            </h2>
          </div>
          <div style={{ display: 'flex', gap: 6 }}>
            <button
              type="button"
              className="btn btn-ghost btn-compact"
              onClick={() => setShowProfileSection((v) => !v)}
            >
              {showProfileSection ? 'Ẩn ảnh & tên' : 'Đổi ảnh & tên'}
            </button>
            {onClose && (
              <button type="button" className="btn btn-ghost btn-compact" onClick={onClose}>
                Đóng
              </button>
            )}
          </div>
        </div>

        {noticeVi && (
          <div className="notice-banner notice-warn">
            <span>{noticeVi}</span>
          </div>
        )}

        {showProfileSection && (
        <div className="sub-box-soft" style={{ marginBottom: 12 }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: 12, marginBottom: 10 }}>
            <AvatarBadgeView avatarId={avatarId} customDataUrl={customAvatar} size={56} />
            <div style={{ flex: 1 }}>
              <label className="field-label" htmlFor="onb-alias">
                Biệt danh học tập
              </label>
              <input
                id="onb-alias"
                type="text"
                className="input-field"
                value={alias}
                onChange={(e) => setAlias(e.target.value)}
                maxLength={50}
              />
            </div>
          </div>

          <span className="field-label">Chọn hình đại diện minh họa hoặc ảnh riêng</span>
          <div style={{ display: 'flex', flexWrap: 'wrap', gap: 8, alignItems: 'center' }}>
            {PRESET_AVATARS.map((av) => (
              <button
                key={av.id}
                type="button"
                className={`btn btn-compact ${
                  !customAvatar && avatarId === av.id ? 'btn-primary' : 'btn-secondary'
                }`}
                style={{ display: 'inline-flex', gap: 6, padding: '4px 10px' }}
                onClick={() => {
                  soundEngine.playUiTap();
                  setCustomAvatar(null);
                  saveCustomAvatarDataUrl(user.userId, null);
                  setAvatarId(av.id);
                }}
              >
                <AvatarBadgeView avatarId={av.id} size={22} />
                <span>{av.labelVi}</span>
              </button>
            ))}
            <label className="btn btn-secondary btn-compact" style={{ cursor: 'pointer' }}>
              Chọn ảnh từ máy
              <input
                type="file"
                accept="image/*"
                style={{ display: 'none' }}
                onChange={handleAvatarUpload}
              />
            </label>
          </div>
        </div>
        )}

        <div style={{ marginBottom: 12 }}>
          <span className="field-label">Khối lớp hiện tại</span>
          <div className="weekday-row">
            {GRADE_LEVELS_VI.map((g) => (
              <button
                key={g}
                type="button"
                className={`day-chip ${gradeBand === g ? 'day-chip-active' : ''}`}
                style={{ flex: 1 }}
                onClick={() => {
                  soundEngine.playUiTap();
                  setGradeBand(g);
                }}
              >
                {g}
              </button>
            ))}
          </div>
        </div>

        <div style={{ marginBottom: 12 }}>
          <span className="field-label">
            Tổ hợp 10 môn THPT ({selectedSubjects.length} môn đã chọn)
          </span>
          <div className="weekday-row">
            {ALL_THPT_SUBJECTS.map((s) => (
              <button
                key={s.code}
                type="button"
                className={`day-chip ${selectedSubjects.includes(s.code) ? 'day-chip-active' : ''}`}
                style={{ padding: '0 10px' }}
                onClick={() => toggleSubject(s.code)}
              >
                {s.labelVi}
              </button>
            ))}
          </div>
        </div>

        <div style={{ marginBottom: 12 }}>
          <span className="field-label">Mức tự đánh giá từng môn (chạm để đổi mức ưu tiên)</span>
          <div style={{ display: 'flex', flexWrap: 'wrap', gap: 8 }}>
            {selectedSubjects.map((code) => {
              const lv = subjectLevels[code] || 'basic';
              const lvLabel =
                STUDY_SELF_LEVELS.find((l) => l.id === lv)?.labelVi || 'Cơ bản';
              const subjLabel =
                ALL_THPT_SUBJECTS.find((s) => s.code === code)?.labelVi || code;
              return (
                <button
                  key={code}
                  type="button"
                  className="btn btn-secondary btn-compact"
                  onClick={() => cycleLevel(code)}
                >
                  {subjLabel}: <strong>{lvLabel}</strong>
                </button>
              );
            })}
          </div>
        </div>

        <div style={{ marginBottom: 12 }}>
          <label className="field-label" htmlFor="onb-goal">
            Mục tiêu ngắn hạn của bạn
          </label>
          <input
            id="onb-goal"
            type="text"
            className="input-field"
            value={goalLabel}
            onChange={(e) => setGoalLabel(e.target.value)}
            maxLength={110}
          />
        </div>

        <div className="sub-box-soft" style={{ marginBottom: 12 }}>
          <div className="row-between" style={{ marginBottom: 8 }}>
            <strong style={{ fontSize: '0.96rem' }}>
              Kế hoạch học mỗi ngày (Tuần {schoolWeek})
            </strong>
            <span className="pill pill-amber">Cần xác nhận</span>
          </div>
          {draftItems.map((item) => (
            <div
              key={item.id}
              style={{
                padding: '8px 10px',
                borderRadius: 10,
                background: 'var(--bg-card)',
                border: '1px solid var(--border-soft)',
                marginBottom: 6,
              }}
            >
              <div className="row-between">
                <strong style={{ fontSize: '0.9rem' }}>{item.titleVi}</strong>
                <span className="pill pill-green">{item.durationMinutes} phút</span>
              </div>
              <div style={{ fontSize: '0.82rem', color: 'var(--ink-muted)', marginTop: 2 }}>
                {item.reasonVi}
              </div>
            </div>
          ))}
        </div>

        <div className="sub-box-soft" style={{ marginBottom: 14, fontSize: '0.84rem' }}>
          <div className="row-between">
            <div>
              <strong>Quyền thông báo nhắc giờ học</strong>
              <div style={{ color: 'var(--ink-muted)', marginTop: 2 }}>
                Chỉ xin quyền đúng lúc cần để báo chuông khi đến giờ hẹn học hoặc khi bạn bè rủ vào phòng.
              </div>
            </div>
            {notifGranted ? (
              <span className="pill pill-green">Đã cấp quyền</span>
            ) : (
              <button
                type="button"
                className="btn btn-secondary btn-compact"
                onClick={async () => {
                  const res = await requestBrowserNotificationPermission();
                  setNotifGranted(res === 'granted');
                }}
              >
                Bật thông báo
              </button>
            )}
          </div>
        </div>

        <div style={{ display: 'flex', flexWrap: 'wrap', gap: 8 }}>
          <button
            type="button"
            className="btn btn-primary"
            style={{ flex: 2 }}
            disabled={saving}
            onClick={() => void handleSave(true)}
          >
            {saving ? 'Đang lưu' : 'Lưu kế hoạch học'}
          </button>
          <button
            type="button"
            className="btn btn-secondary"
            style={{ flex: 1 }}
            disabled={saving}
            onClick={() => void handleSave(false)}
          >
            Bỏ qua
          </button>
        </div>
      </div>
    </div>
  );
};
