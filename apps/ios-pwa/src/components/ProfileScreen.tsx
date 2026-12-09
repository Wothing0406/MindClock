import React, { useState } from 'react';
import { iosApi } from '../lib/apiClient';
import { IosEnvironmentSnapshot } from '../lib/iosBridge';
import { HubData, StudentUser } from '../types';

interface ProfileScreenProps {
  user: StudentUser;
  hub: HubData | null;
  env: IosEnvironmentSnapshot;
  onUserUpdated: (next: StudentUser) => void;
  onOpenInstallGuide: () => void;
  onLogout: () => Promise<void>;
}

const SUBJECT_LABELS: Record<string, string> = {
  TOAN: 'Toán',
  VAT_LY: 'Vật lí',
  HOA_HOC: 'Hóa học',
  TIENG_ANH: 'Tiếng Anh',
  NGU_VAN: 'Ngữ văn',
  SINH_HOC: 'Sinh học',
  LICH_SU: 'Lịch sử',
  DIA_LY: 'Địa lí',
  TIN_HOC: 'Tin học',
};

export const ProfileScreen: React.FC<ProfileScreenProps> = ({
  user,
  hub,
  env,
  onUserUpdated,
  onOpenInstallGuide,
  onLogout,
}) => {
  const [otpSent, setOtpSent] = useState(false);
  const [otpCode, setOtpCode] = useState('');
  const [busy, setBusy] = useState(false);
  const [noticeVi, setNoticeVi] = useState<string | null>(null);
  const [errorVi, setErrorVi] = useState<string | null>(null);

  const activeAlarmsCount = (hub?.alarms || []).filter((a) => a.enabled).length;
  const groupsCount = (hub?.groups || []).length;
  const focusMins = hub?.todayFocusMinutes ?? 0;
  const coins = hub?.walletCoins ?? user.coins;

  const handleSendVerifyEmail = async () => {
    if (busy) return;
    setBusy(true);
    setErrorVi(null);
    setNoticeVi(null);
    try {
      const res = await iosApi.sendEmailVerification();
      if (res.alreadyVerified) {
        onUserUpdated({ ...user, emailVerified: true });
      } else {
        setOtpSent(true);
      }
      setNoticeVi(res.messageVi);
    } catch (err) {
      setErrorVi(err instanceof Error ? err.message : 'Chưa gửi được mã xác nhận về hộp thư.');
    } finally {
      setBusy(false);
    }
  };

  const handleConfirmVerifyEmail = async (e: React.FormEvent) => {
    e.preventDefault();
    if (busy) return;
    setBusy(true);
    setErrorVi(null);
    try {
      const res = await iosApi.verifyEmailCode(otpCode.trim());
      onUserUpdated(res.user);
      setOtpSent(false);
      setOtpCode('');
      setNoticeVi(res.messageVi);
    } catch (err) {
      setErrorVi(err instanceof Error ? err.message : 'Mã 6 số chưa đúng.');
    } finally {
      setBusy(false);
    }
  };

  return (
    <div className="alarms-desktop-grid">
      <div>
        <section className="card card-green" aria-label="Hồ sơ học tập của bạn">
          <div className="row-between" style={{ marginBottom: 12 }}>
            <div>
              <h2 className="brand-title" style={{ marginBottom: 4 }}>
                {user.alias}
              </h2>
              <div style={{ fontSize: '0.88rem', color: 'var(--ink-muted)' }}>
                {user.gradeBand} · {user.email}
              </div>
            </div>
            <span className={`pill ${user.emailVerified ? 'pill-green' : 'pill-amber'}`}>
              {user.emailVerified ? 'Đã xác thực Gmail' : 'Chưa xác thực Gmail'}
            </span>
          </div>

          <div className="stat-strip-4">
            <div className="stat-cell">
              <div className="stat-cell-val">{focusMins}p</div>
              <div className="stat-cell-lbl">Giờ học</div>
            </div>
            <div className="stat-cell">
              <div className="stat-cell-val">{coins}</div>
              <div className="stat-cell-lbl">Ví Xu</div>
            </div>
            <div className="stat-cell">
              <div className="stat-cell-val">{activeAlarmsCount}</div>
              <div className="stat-cell-lbl">Chuông bật</div>
            </div>
            <div className="stat-cell">
              <div className="stat-cell-val">{groupsCount}</div>
              <div className="stat-cell-lbl">Nhóm học</div>
            </div>
          </div>

          <div style={{ marginTop: 10 }}>
            <span className="field-label">Môn đang ôn tập</span>
            <div className="weekday-row">
              {(user.selectedSubjects || ['TOAN']).map((code) => (
                <span key={code} className="pill pill-green">
                  {SUBJECT_LABELS[code] || code}
                </span>
              ))}
            </div>
          </div>
        </section>

        {!user.emailVerified && (
          <section className="card card-highlight" aria-label="Xác thực hộp thư Gmail">
            <div className="section-heading">
              <span>Xác thực hộp thư Gmail</span>
              <span className="pill pill-amber">Mã 6 số</span>
            </div>
            <p style={{ margin: '0 0 12px 0', fontSize: '0.88rem', color: 'var(--ink-muted)' }}>
              Xác nhận địa chỉ <strong>{user.email}</strong> để bảo vệ tài khoản và lấy lại mật khẩu nhanh khi đổi điện thoại hoặc máy tính.
            </p>

            {errorVi && <div className="notice-banner notice-error">{errorVi}</div>}
            {noticeVi && <div className="notice-banner notice-ok">{noticeVi}</div>}

            {!otpSent ? (
              <button
                type="button"
                className="btn btn-primary btn-full"
                disabled={busy}
                onClick={handleSendVerifyEmail}
              >
                {busy ? 'Đang gửi mã...' : 'Gửi mã 6 số về Gmail'}
              </button>
            ) : (
              <form onSubmit={handleConfirmVerifyEmail}>
                <div style={{ marginBottom: 10 }}>
                  <label className="field-label" htmlFor="verify-email-otp">
                    Nhập mã 6 số vừa gửi tới {user.email}
                  </label>
                  <input
                    id="verify-email-otp"
                    className="input-field"
                    inputMode="numeric"
                    pattern="[0-9]*"
                    maxLength={6}
                    placeholder="VD: 583920"
                    value={otpCode}
                    onChange={(e) => setOtpCode(e.target.value.replace(/\D/g, ''))}
                    required
                  />
                </div>
                <div className="grid-2">
                  <button
                    type="button"
                    className="btn btn-secondary btn-compact"
                    disabled={busy}
                    onClick={handleSendVerifyEmail}
                  >
                    Gửi lại mã
                  </button>
                  <button type="submit" className="btn btn-primary btn-compact" disabled={busy}>
                    {busy ? 'Đang kiểm tra...' : 'Xác nhận mã'}
                  </button>
                </div>
              </form>
            )}
          </section>
        )}
      </div>

      <div>
        <section className="card" aria-label="Cài đặt trên Điện thoại & Máy tính">
          <h3 className="section-heading">Dùng trên Điện thoại &amp; Máy tính</h3>

          <div className="sub-box">
            <strong>Thêm vào Màn hình chính</strong>
            <div style={{ fontSize: '0.86rem', color: 'var(--ink-muted)', margin: '4px 0 10px 0' }}>
              {env.isHomeScreen
                ? 'Bạn đang mở MindClock trực tiếp từ biểu tượng Màn hình chính.'
                : 'Đưa biểu tượng MindClock ra Màn hình chính để mở nhanh 1 chạm, giao diện gọn không vướng thanh trình duyệt và nhận thông báo hẹn học.'}
            </div>
            <button
              type="button"
              className="btn btn-primary btn-compact btn-full"
              onClick={onOpenInstallGuide}
            >
              {env.isIos
                ? 'Xem hướng dẫn Thêm vào MH chính & Chuông iPhone'
                : 'Thêm vào Màn hình chính'}
            </button>
          </div>

          <div className="sub-box-amber">
            <strong>Ứng dụng cho điện thoại Android (.apk)</strong>
            <div style={{ fontSize: '0.86rem', color: 'var(--ink-muted)', margin: '4px 0 10px 0' }}>
              Nếu bạn hoặc bạn cùng nhóm dùng điện thoại Android, cài bản ứng dụng gốc để báo thức và lịch hẹn giờ học tự reo trên màn hình khóa.
            </div>
            <a href="/download/mindclock-android.apk" className="btn btn-amber btn-compact btn-full">
              Tải ứng dụng Android (.apk)
            </a>
          </div>

          <button
            type="button"
            className="btn btn-secondary btn-compact btn-full"
            style={{ marginTop: 6, color: 'var(--danger-main)' }}
            onClick={onLogout}
          >
            Đăng xuất tài khoản
          </button>
        </section>
      </div>
    </div>
  );
};
