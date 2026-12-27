import React, { useEffect, useState } from 'react';
import { iosApi } from '../lib/apiClient';
import {
  CAFE_PLAYABLE_HEROES,
  CafeUserPreferences,
  loadCafePreferences,
  saveCafePreferences,
} from '../lib/catalog';
import { IosEnvironment } from '../lib/iosBridge';
import { loadStoredSession } from '../lib/offlineStore';
import { ShortcutQuickAction } from '../lib/shortcutCatalog';
import { soundEngine } from '../lib/soundEngine';
import { applyWebAppUpdate, checkWebAppUpdate, CURRENT_WEB_BUILD_ID } from '../lib/updateChecker';
import { AmbientPresetId } from '../lib/soundEngine';
import { HubData, StudentUser } from '../types';
import { IosOnboardingGuide } from './IosOnboardingGuide';
import { ShortcutHubCard } from './ShortcutHubCard';

interface SettingsModalProps {
  user: StudentUser;
  hub: HubData | null;
  env: IosEnvironment;
  isGuestLocalMode?: boolean;
  initialTab?: 'display' | 'device' | 'account';
  themeMode: 'light' | 'dark';
  onToggleTheme: (next: 'light' | 'dark') => void;
  onUserUpdated: (next: StudentUser) => void;
  onTriggerQuickAction?: (action: ShortcutQuickAction) => void;
  onRefreshHub?: () => Promise<void>;
  onRequireLogin?: () => void;
  onLogout: () => Promise<void>;
  onAccountDeleted: () => void;
  onClose: () => void;
}

export const SettingsModal: React.FC<SettingsModalProps> = ({
  user,
  hub,
  env,
  isGuestLocalMode = false,
  initialTab = 'display',
  themeMode,
  onToggleTheme,
  onUserUpdated,
  onTriggerQuickAction,
  onRefreshHub,
  onRequireLogin,
  onLogout,
  onAccountDeleted,
  onClose,
}) => {
  const [activeSection, setActiveSection] = useState<'display' | 'device' | 'account'>(initialTab);
  const [noticeVi, setNoticeVi] = useState<string | null>(null);
  const [errorVi, setErrorVi] = useState<string | null>(null);

  const [audioCfg, setAudioCfg] = useState(() => soundEngine.getSettings());
  const [cafePrefs, setCafePrefs] = useState<CafeUserPreferences>(() => loadCafePreferences());
  const [showDeviceSetupGuide, setShowDeviceSetupGuide] = useState(false);
  const [handoffCode, setHandoffCode] = useState<string | null>(null);
  const [checkingUpdate, setCheckingUpdate] = useState(false);
  const [pendingUpdateNotesVi, setPendingUpdateNotesVi] = useState<string | null>(null);
  const [icloudLinkDraft, setIcloudLinkDraft] = useState(
    () => hub?.shortcutConfig?.icloudInstallUrl || ''
  );
  const [savingIcloudLink, setSavingIcloudLink] = useState(false);

  const [otpInput, setOtpInput] = useState('');
  const [otpCooldown, setOtpCooldown] = useState(0);
  const [otpBusy, setOtpBusy] = useState(false);

  const [showPasswordBox, setShowPasswordBox] = useState(false);
  const [curPw, setCurPw] = useState('');
  const [newPw, setNewPw] = useState('');
  const [pwBusy, setPwBusy] = useState(false);

  const [confirmLogout, setConfirmLogout] = useState(false);
  const [showDeleteConfirm, setShowDeleteConfirm] = useState(false);
  const [deleteConfirmWord, setDeleteConfirmWord] = useState('');
  const [deletingAccount, setDeletingAccount] = useState(false);

  useEffect(() => {
    setActiveSection(initialTab);
  }, [initialTab]);

  useEffect(() => {
    if (otpCooldown <= 0) return;
    const t = window.setInterval(() => setOtpCooldown((c) => (c <= 1 ? 0 : c - 1)), 1000);
    return () => window.clearInterval(t);
  }, [otpCooldown]);

  const updateCafePref = (patch: Partial<CafeUserPreferences>) => {
    const next = { ...cafePrefs, ...patch };
    setCafePrefs(next);
    saveCafePreferences(next);
    if (patch.heroId && !isGuestLocalMode) {
      onUserUpdated({ ...user, cafeHeroId: patch.heroId });
      void iosApi.patchCoreProfile({ cafeHeroId: patch.heroId }).catch(() => undefined);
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
      setShowPasswordBox(false);
      setNoticeVi(res.messageVi);
      soundEngine.playSuccessChime();
    } catch (err) {
      setErrorVi(err instanceof Error ? err.message : 'Chưa đổi được mật khẩu.');
    } finally {
      setPwBusy(false);
    }
  };

  const deviceBadgeLabelVi = env.isIphone
    ? env.isHomeScreen
      ? 'iPhone · Đã ghim màn hình chính'
      : 'iPhone · Trình duyệt'
    : env.isIpad
      ? env.isHomeScreen
        ? 'iPad · Đã ghim màn hình chính'
        : 'iPad · Trình duyệt'
      : env.isAndroid
        ? 'Điện thoại Android'
        : 'Máy tính';

  return (
    <div
      className="modal-backdrop"
      role="dialog"
      aria-modal="true"
      aria-label="Cài đặt ứng dụng"
    >
      <div className="modal-sheet" style={{ maxWidth: 560 }}>
        <div className="row-between" style={{ marginBottom: 10 }}>
          <div>
            <strong style={{ fontSize: '1.12rem' }}>Cài đặt</strong>
            <div style={{ fontSize: '0.78rem', color: 'var(--ink-muted)' }}>
              Thiết bị hiện tại: {deviceBadgeLabelVi}
            </div>
          </div>
          <button type="button" className="btn btn-ghost btn-compact" onClick={onClose}>
            Đóng
          </button>
        </div>

        <div className="segmented-control" style={{ marginBottom: 12 }}>
          <button
            type="button"
            className={`segmented-btn ${activeSection === 'display' ? 'segmented-btn-active' : ''}`}
            onClick={() => setActiveSection('display')}
          >
            Giao diện
          </button>
          <button
            type="button"
            className={`segmented-btn ${activeSection === 'device' ? 'segmented-btn-active' : ''}`}
            onClick={() => setActiveSection('device')}
          >
            Thiết bị
          </button>
          <button
            type="button"
            className={`segmented-btn ${activeSection === 'account' ? 'segmented-btn-active' : ''}`}
            onClick={() => setActiveSection('account')}
          >
            Tài khoản
          </button>
        </div>

        {noticeVi && (
          <div className="notice-banner notice-ok">
            <span>{noticeVi}</span>
          </div>
        )}
        {errorVi && (
          <div className="notice-banner notice-error">
            <span>{errorVi}</span>
          </div>
        )}

        {activeSection === 'display' && (
          <div style={{ display: 'grid', gap: 10 }}>
            <div className="sub-box-soft" style={{ marginBottom: 0 }}>
              <div className="row-between" style={{ flexWrap: 'wrap', gap: 8, marginBottom: 10 }}>
                <strong>Giao diện &amp; Chuyển động</strong>
                <div className="weekday-row">
                  <button
                    type="button"
                    className={`day-chip ${themeMode === 'light' ? 'day-chip-active' : ''}`}
                    onClick={() => onToggleTheme('light')}
                  >
                    Sáng ấm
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

              <label
                style={{
                  display: 'inline-flex',
                  alignItems: 'center',
                  gap: 8,
                  cursor: 'pointer',
                  fontSize: '0.88rem',
                }}
              >
                <input
                  type="checkbox"
                  checked={cafePrefs.reduceMotion}
                  onChange={(e) => updateCafePref({ reduceMotion: e.target.checked })}
                />
                <span>Giảm chuyển động</span>
              </label>
            </div>

            <div className="sub-box-soft" style={{ marginBottom: 0 }}>
              <strong style={{ display: 'block', marginBottom: 8 }}>Âm thanh học tập</strong>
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
                  label: `Âm nền (${Math.round(audioCfg.ambienceSlider * 100)}%)`,
                  val: audioCfg.ambienceSlider,
                  onChg: (v: number) => soundEngine.updateSliders({ ambienceSlider: v }),
                },
                {
                  label: `Chuông & hiệu ứng (${Math.round(audioCfg.sfxSlider * 100)}%)`,
                  val: audioCfg.sfxSlider,
                  onChg: (v: number) => soundEngine.updateSliders({ sfxSlider: v }),
                },
                {
                  label: `Giọng trợ giảng (${Math.round(audioCfg.voiceSlider * 100)}%)`,
                  val: audioCfg.voiceSlider,
                  onChg: (v: number) => soundEngine.updateSliders({ voiceSlider: v }),
                },
              ].map((sl) => (
                <div key={sl.label} style={{ marginBottom: 6 }}>
                  <div style={{ fontSize: '0.8rem', marginBottom: 2 }}>{sl.label}</div>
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

            <div className="sub-box-soft" style={{ marginBottom: 0 }}>
              <label className="field-label" htmlFor="settings-cafe-hero">
                Nhân vật Quán Cafe 2D
              </label>
              <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
                <select
                  id="settings-cafe-hero"
                  className="input-field"
                  style={{ flex: 1 }}
                  value={user.cafeHeroId || cafePrefs.heroId}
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
                  {cafePrefs.fpsLimit === 60 ? '60 khung hình' : '30 khung hình'}
                </button>
              </div>
            </div>
          </div>
        )}

        {activeSection === 'device' && (
          <div style={{ display: 'grid', gap: 10 }}>
            <div style={{ display: 'flex', flexWrap: 'wrap', gap: 8 }}>
              <button
                type="button"
                className="btn btn-secondary btn-compact"
                onClick={() => setShowDeviceSetupGuide((v) => !v)}
              >
                {showDeviceSetupGuide ? 'Ẩn hướng dẫn' : 'Cài Màn hình chính'}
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
                  Lấy mã 6 số
                </button>
              )}

              {env.isIos && !env.isHomeScreen && (
                <a
                  href={
                    hub?.shortcutConfig?.mobileconfigUrl ||
                    '/api/v1/shortcuts/mindclock.mobileconfig'
                  }
                  className="btn btn-amber btn-compact"
                >
                  Cài biểu tượng
                </a>
              )}

              {(env.isAndroid || env.isDesktop) && (
                <a
                  href="/download/mindclock-android.apk"
                  download="MindClock-Android.apk"
                  className="btn btn-amber btn-compact"
                >
                  Tải bản Android
                </a>
              )}

              <button
                type="button"
                className="btn btn-secondary btn-compact"
                disabled={checkingUpdate}
                onClick={async () => {
                  setCheckingUpdate(true);
                  setErrorVi(null);
                  setNoticeVi(null);
                  try {
                    const st = await checkWebAppUpdate();
                    if (st.hasUpdate) {
                      setPendingUpdateNotesVi(
                        st.releaseNotesVi || `Đã có bản mới (${st.latestWebBuildId}).`
                      );
                    } else {
                      setPendingUpdateNotesVi(null);
                      setNoticeVi(`Bạn đang dùng bản mới nhất (${CURRENT_WEB_BUILD_ID}).`);
                    }
                  } finally {
                    setCheckingUpdate(false);
                  }
                }}
              >
                {checkingUpdate ? 'Đang kiểm tra' : 'Kiểm tra bản mới'}
              </button>
            </div>

            <div className="sub-box-soft" style={{ marginBottom: 0, fontSize: '0.84rem' }}>
              <div className="row-between" style={{ flexWrap: 'wrap', gap: 8 }}>
                <span>
                  Phiên bản hiện tại: <strong>{CURRENT_WEB_BUILD_ID}</strong>
                </span>
                {pendingUpdateNotesVi && (
                  <button
                    type="button"
                    className="btn btn-primary btn-compact"
                    onClick={() => void applyWebAppUpdate(loadStoredSession()?.idToken)}
                  >
                    Cập nhật ngay
                  </button>
                )}
              </div>
              {pendingUpdateNotesVi && (
                <div style={{ marginTop: 6, color: 'var(--green-main)', fontWeight: 700 }}>
                  {pendingUpdateNotesVi}
                </div>
              )}
            </div>

            {handoffCode && (
              <div className="sub-box-amber" style={{ marginBottom: 0 }}>
                Mã nối tài khoản 1 lần:{' '}
                <strong style={{ fontSize: '1.16rem' }}>{handoffCode}</strong> (10 phút).
              </div>
            )}

            {!isGuestLocalMode && (
              <div className="sub-box-soft" style={{ marginBottom: 0 }}>
                <strong style={{ fontSize: '0.92rem' }}>
                  Liên kết Phím tắt iCloud mở 1 chạm (kiểu phimtat.vn)
                </strong>
                <div style={{ fontSize: '0.82rem', color: 'var(--ink-muted)', marginTop: 3 }}>
                  Dán liên kết <strong>icloud.com/shortcuts/...</strong> của phím tắt{' '}
                  <strong>{hub?.shortcutConfig?.shortcutName || 'MindClock_Alarm'}</strong> (gồm Đặt âm lượng 100% → Tạo báo thức → Mở URL) để mọi máy bấm 1 chạm nhận ngay:
                </div>
                <div style={{ display: 'flex', gap: 8, marginTop: 8, flexWrap: 'wrap' }}>
                  <input
                    type="url"
                    className="input-field"
                    style={{ flex: '1 1 220px' }}
                    placeholder="https://www.icloud.com/shortcuts/..."
                    value={icloudLinkDraft}
                    onChange={(e) => setIcloudLinkDraft(e.target.value)}
                  />
                  <button
                    type="button"
                    className="btn btn-primary btn-compact"
                    disabled={savingIcloudLink}
                    onClick={async () => {
                      setSavingIcloudLink(true);
                      setErrorVi(null);
                      setNoticeVi(null);
                      try {
                        const res = await iosApi.saveSharedIcloudShortcutLink({
                          icloudUrl: icloudLinkDraft.trim(),
                          shortcutKey: 'alarm_sync',
                        });
                        setIcloudLinkDraft(res.icloudUrl);
                        setNoticeVi(res.messageVi);
                        soundEngine.playSuccessChime();
                        if (onRefreshHub) {
                          await onRefreshHub();
                        }
                      } catch (err) {
                        setErrorVi(
                          err instanceof Error ? err.message : 'Chưa lưu được liên kết iCloud.'
                        );
                      } finally {
                        setSavingIcloudLink(false);
                      }
                    }}
                  >
                    {savingIcloudLink ? 'Đang lưu' : 'Lưu liên kết'}
                  </button>
                </div>
              </div>
            )}

            <ShortcutHubCard
              env={env}
              shortcutConfig={hub?.shortcutConfig}
              userId={user.userId}
              onTriggerQuickAction={onTriggerQuickAction}
            />

            {showDeviceSetupGuide && (
              <IosOnboardingGuide
                env={env}
                shortcutConfig={
                  hub?.shortcutConfig || {
                    shortcutName: 'MindClock_Alarm',
                    icloudInstallUrl: '',
                    hasIcloudLink: false,
                    automationWakeUrl: `${typeof window !== 'undefined' ? window.location.origin : 'https://mindclock.online'}/?action=start-challenge&alarmId=morning_default`,
                    testShortcutUrl: 'shortcuts://',
                    httpsFeedUrl: `${typeof window !== 'undefined' ? window.location.origin : 'https://mindclock.online'}/api/v1/shortcuts/alarms-feed.ics`,
                  }
                }
                userId={user.userId}
                onTriggerQuickAction={onTriggerQuickAction}
                onHideGuide={() => setShowDeviceSetupGuide(false)}
              />
            )}
          </div>
        )}

        {activeSection === 'account' && (
          <div style={{ display: 'grid', gap: 10 }}>
            {isGuestLocalMode ? (
              <div className="sub-box-soft" style={{ marginBottom: 0 }}>
                <p style={{ margin: '0 0 10px 0', fontSize: '0.88rem' }}>
                  Bạn đang dùng báo thức trên máy. Đăng nhập để đồng bộ ảnh đại diện, chuỗi học và nhóm giữ chuỗi.
                </p>
                {onRequireLogin && (
                  <button
                    type="button"
                    className="btn btn-primary btn-full"
                    onClick={() => {
                      onClose();
                      onRequireLogin();
                    }}
                  >
                    Đăng nhập ngay
                  </button>
                )}
              </div>
            ) : (
              <>
                <div className="sub-box-soft" style={{ marginBottom: 0 }}>
                  <div className="row-between" style={{ flexWrap: 'wrap', gap: 8 }}>
                    <div>
                      <strong>{user.email}</strong>
                      <div style={{ fontSize: '0.8rem', color: 'var(--ink-muted)' }}>
                        {user.emailVerified ? 'Đã xác thực mã 6 số' : 'Chưa xác thực hộp thư'}
                      </div>
                    </div>
                    {!user.emailVerified ? (
                      <button
                        type="button"
                        className="btn btn-amber btn-compact"
                        disabled={otpBusy || otpCooldown > 0}
                        onClick={async () => {
                          setOtpBusy(true);
                          try {
                            const res = await iosApi.sendEmailVerification();
                            setOtpCooldown(45);
                            const autoCode = res.devPreviewCode || res.instantVerifyCode || '';
                            if (autoCode) {
                              setOtpInput(autoCode);
                            }
                            setNoticeVi(
                              autoCode
                                ? `${res.messageVi} (Mã 6 số: ${autoCode})`
                                : res.messageVi
                            );
                          } catch (err) {
                            setErrorVi(err instanceof Error ? err.message : 'Chưa gửi được mã.');
                          } finally {
                            setOtpBusy(false);
                          }
                        }}
                      >
                        {otpCooldown > 0 ? `Chờ ${otpCooldown}s` : 'Gửi mã xác thực'}
                      </button>
                    ) : (
                      <span className="pill pill-green">Đã xác thực</span>
                    )}
                  </div>

                  {!user.emailVerified && (
                    <div style={{ display: 'flex', gap: 8, marginTop: 8 }}>
                      <input
                        type="text"
                        className="input-field"
                        placeholder="Nhập mã 6 số..."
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

                <div className="sub-box-soft" style={{ marginBottom: 0 }}>
                  <div className="row-between">
                    <strong>Mật khẩu đăng nhập</strong>
                    <button
                      type="button"
                      className="btn btn-secondary btn-compact"
                      onClick={() => setShowPasswordBox((v) => !v)}
                    >
                      {showPasswordBox ? 'Thu gọn' : 'Đổi mật khẩu'}
                    </button>
                  </div>

                  {showPasswordBox && (
                    <form onSubmit={handleChangePassword} style={{ display: 'grid', gap: 8, marginTop: 10 }}>
                      <input
                        type="password"
                        autoComplete="current-password"
                        className="input-field"
                        placeholder="Mật khẩu hiện tại"
                        value={curPw}
                        onChange={(e) => setCurPw(e.target.value)}
                      />
                      <input
                        type="password"
                        autoComplete="new-password"
                        className="input-field"
                        placeholder="Mật khẩu mới (tối thiểu 8 ký tự)"
                        value={newPw}
                        onChange={(e) => setNewPw(e.target.value)}
                      />
                      <button
                        type="submit"
                        className="btn btn-primary btn-compact"
                        disabled={pwBusy || !curPw || !newPw}
                      >
                        {pwBusy ? 'Đang lưu' : 'Lưu mật khẩu'}
                      </button>
                    </form>
                  )}
                </div>

                <div className="row-between" style={{ flexWrap: 'wrap', gap: 8, paddingTop: 4 }}>
                  {!confirmLogout ? (
                    <button
                      type="button"
                      className="btn btn-secondary btn-compact"
                      onClick={() => setConfirmLogout(true)}
                    >
                      Đăng xuất
                    </button>
                  ) : (
                    <div style={{ display: 'flex', gap: 6, alignItems: 'center' }}>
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
                    style={{ color: 'var(--danger-main)' }}
                    onClick={() => setShowDeleteConfirm((v) => !v)}
                  >
                    Xóa tài khoản
                  </button>
                </div>

                {showDeleteConfirm && (
                  <div
                    className="sub-box"
                    style={{ borderColor: 'var(--danger-main)', marginBottom: 0 }}
                  >
                    <p style={{ fontSize: '0.84rem', margin: '0 0 8px 0' }}>
                      Nhập chữ <strong>XOA</strong> để xác nhận xóa vĩnh viễn tài khoản:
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
                        disabled={
                          deletingAccount || deleteConfirmWord.trim().toUpperCase() !== 'XOA'
                        }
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
                        {deletingAccount ? 'Đang xóa' : 'Xóa vĩnh viễn'}
                      </button>
                    </div>
                  </div>
                )}
              </>
            )}
          </div>
        )}
      </div>
    </div>
  );
};
