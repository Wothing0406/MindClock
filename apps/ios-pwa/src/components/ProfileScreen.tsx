import React, { useEffect, useState } from 'react';
import { iosApi } from '../lib/apiClient';
import { IosEnvironmentSnapshot } from '../lib/iosBridge';
import { soundEngine } from '../lib/soundEngine';
import {
  HubData,
  LeaderboardEntryItem,
  ProfileShowcaseSnapshot,
  StudentUser,
} from '../types';
import { MindClockLogo } from './MindClockLogo';

interface ProfileScreenProps {
  user: StudentUser;
  hub: HubData | null;
  env: IosEnvironmentSnapshot;
  themeMode?: 'light' | 'dark';
  onToggleTheme?: (next: 'light' | 'dark') => void;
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
  themeMode = 'light',
  onToggleTheme,
  onUserUpdated,
  onOpenInstallGuide,
  onLogout,
}) => {
  const [otpSent, setOtpSent] = useState(false);
  const [otpCode, setOtpCode] = useState('');
  const [busy, setBusy] = useState(false);
  const [noticeVi, setNoticeVi] = useState<string | null>(null);
  const [errorVi, setErrorVi] = useState<string | null>(null);

  const [showcase, setShowcase] = useState<ProfileShowcaseSnapshot | null>(null);
  const [lbSubject, setLbSubject] = useState<string>(user.selectedSubjects?.[0] || 'TOAN');
  const [leaderboard, setLeaderboard] = useState<LeaderboardEntryItem[]>([]);

  const [audioCfg, setAudioCfg] = useState(() => soundEngine.getSettings());

  useEffect(() => {
    iosApi
      .fetchProfileShowcase()
      .then((res) => setShowcase(res))
      .catch(() => undefined);
  }, []);

  useEffect(() => {
    iosApi
      .fetchWeeklyLeaderboard(lbSubject)
      .then((rows) => setLeaderboard(rows))
      .catch(() => setLeaderboard([]));
  }, [lbSubject]);

  const activeAlarmsCount = (hub?.alarms || []).filter((a) => a.enabled).length;
  const groupsCount = (hub?.groups || []).length;
  const focusMins = hub?.todayFocusMinutes ?? 0;
  const coins = hub?.walletCoins ?? user.coins;
  const rankLabel = showcase?.seasonRank?.labelVi || 'Đồng · Khởi hành';
  const level = showcase?.level ?? 1;
  const xp = showcase?.xp ?? 0;
  const streak = showcase?.streak ?? 0;

  const handleSendVerifyEmail = async () => {
    if (busy) return;
    soundEngine.playUiTap();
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
    soundEngine.playUiTap();
    setBusy(true);
    setErrorVi(null);
    try {
      const res = await iosApi.verifyEmailCode(otpCode.trim());
      onUserUpdated(res.user);
      setOtpSent(false);
      setOtpCode('');
      soundEngine.playRewardChime('streak');
      setNoticeVi(res.messageVi);
    } catch (err) {
      setErrorVi(err instanceof Error ? err.message : 'Mã 6 số chưa đúng.');
    } finally {
      setBusy(false);
    }
  };

  return (
    <div className="alarms-desktop-grid mc-enter">
      <div>
        <section className="card card-green" aria-label="Hồ sơ học tập của bạn">
          <div className="row-between" style={{ marginBottom: 12, alignItems: 'flex-start' }}>
            <div style={{ display: 'flex', gap: 12, alignItems: 'center' }}>
              <MindClockLogo size={48} animated />
              <div>
                <h2 className="brand-title" style={{ marginBottom: 3 }}>
                  {user.alias}
                </h2>
                <div style={{ fontSize: '0.86rem', color: 'var(--ink-muted)' }}>
                  {user.gradeBand} · Cấp {level} ({xp} EXP) · {rankLabel}
                </div>
                <div style={{ fontSize: '0.82rem', color: 'var(--ink-muted)', marginTop: 2 }}>
                  {user.email}
                </div>
              </div>
            </div>
            <span className={`pill ${user.emailVerified ? 'pill-green' : 'pill-amber'}`}>
              {user.emailVerified ? 'Đã xác thực Gmail' : 'Chưa xác thực Gmail'}
            </span>
          </div>

          <div className="stat-strip-4">
            <div className="stat-cell">
              <div className="stat-cell-val">{streak}</div>
              <div className="stat-cell-lbl">Chuỗi ngày</div>
            </div>
            <div className="stat-cell">
              <div className="stat-cell-val">{focusMins}p</div>
              <div className="stat-cell-lbl">Giờ học</div>
            </div>
            <div className="stat-cell">
              <div className="stat-cell-val">{coins}</div>
              <div className="stat-cell-lbl">Ví Xu</div>
            </div>
            <div className="stat-cell">
              <div className="stat-cell-val">{activeAlarmsCount}/{groupsCount}</div>
              <div className="stat-cell-lbl">Chuông / Nhóm</div>
            </div>
          </div>

          {showcase?.stamps && showcase.stamps.length > 0 && (
            <div style={{ display: 'grid', gridTemplateColumns: 'repeat(3, 1fr)', gap: 8, marginBottom: 12 }}>
              {showcase.stamps.slice(0, 3).map((st) => (
                <div key={st.id} className="sub-box-soft" style={{ marginBottom: 0, textAlign: 'center', padding: 10 }}>
                  <div style={{ fontSize: '0.78rem', color: 'var(--ink-muted)' }}>{st.titleVi}</div>
                  <div style={{ fontWeight: 800, color: 'var(--green-main)', margin: '2px 0' }}>{st.valueVi}</div>
                  <div style={{ fontSize: '0.74rem', color: 'var(--ink-muted)' }}>{st.subtitleVi}</div>
                </div>
              ))}
            </div>
          )}

          <div>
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

        <section className="card" aria-label="Bảng xếp hạng tuần theo môn">
          <div className="section-heading">
            <span>Bảng xếp hạng tuần theo môn</span>
            <span className="pill pill-green">{SUBJECT_LABELS[lbSubject] || lbSubject}</span>
          </div>
          <div className="weekday-row" style={{ marginBottom: 10 }}>
            {Object.entries(SUBJECT_LABELS).slice(0, 5).map(([code, name]) => (
              <button
                key={code}
                type="button"
                className={`day-chip ${lbSubject === code ? 'day-chip-active' : ''}`}
                onClick={() => {
                  soundEngine.playUiTap();
                  setLbSubject(code);
                }}
              >
                {name}
              </button>
            ))}
          </div>

          {leaderboard.length === 0 ? (
            <div className="sub-box-soft" style={{ fontSize: '0.86rem', color: 'var(--ink-muted)' }}>
              Hoàn thành câu hỏi báo thức sáng hoặc luyện đề môn {SUBJECT_LABELS[lbSubject] || lbSubject} để ghi tên lên bảng xếp hạng tuần này.
            </div>
          ) : (
            leaderboard.map((row) => (
              <div
                key={`${row.rank}_${row.userId}`}
                className="sub-box row-between"
                style={{
                  background: row.isSelf ? 'var(--green-soft)' : undefined,
                  borderColor: row.isSelf ? 'var(--green-main)' : undefined,
                  marginBottom: 6,
                }}
              >
                <div>
                  <strong>
                    #{row.rank} · {row.alias} {row.isSelf ? '(Bạn)' : ''}
                  </strong>
                  <div style={{ fontSize: '0.8rem', color: 'var(--ink-muted)' }}>
                    {row.gradeBand} · Chính xác {row.accuracyPercent}%
                  </div>
                </div>
                <span className="pill pill-amber">{row.weeklyXp} EXP</span>
              </div>
            ))
          )}
        </section>
      </div>

      <div>
        <section className="card" aria-label="Giao diện & Âm thanh học tập">
          <h3 className="section-heading">Giao diện &amp; Âm thanh</h3>

          {onToggleTheme && (
            <div style={{ marginBottom: 14 }}>
              <span className="field-label">Giao diện màu sắc</span>
              <div className="segmented-control">
                <button
                  type="button"
                  className={`segmented-btn ${themeMode === 'light' ? 'segmented-btn-active' : ''}`}
                  onClick={() => {
                    soundEngine.playUiTap();
                    onToggleTheme('light');
                  }}
                >
                  Sáng ấm (Khuyên dùng)
                </button>
                <button
                  type="button"
                  className={`segmented-btn ${themeMode === 'dark' ? 'segmented-btn-active' : ''}`}
                  onClick={() => {
                    soundEngine.playUiTap();
                    onToggleTheme('dark');
                  }}
                >
                  Chế độ tối
                </button>
              </div>
            </div>
          )}

          <div className="sub-box-soft">
            <div className="row-between" style={{ marginBottom: 4 }}>
              <span style={{ fontSize: '0.86rem', fontWeight: 700 }}>Âm nền tập trung</span>
              <span style={{ fontSize: '0.8rem', color: 'var(--ink-muted)' }}>
                {Math.round(audioCfg.ambienceSlider * 100)}%
              </span>
            </div>
            <input
              type="range"
              min={0}
              max={1}
              step={0.02}
              value={audioCfg.ambienceSlider}
              className="audio-slider"
              aria-label="Âm lượng âm nền"
              onChange={(e) => {
                const next = soundEngine.updateSliders({ ambienceSlider: Number(e.target.value) });
                setAudioCfg(next);
              }}
            />

            <div className="row-between" style={{ marginTop: 10, marginBottom: 4 }}>
              <span style={{ fontSize: '0.86rem', fontWeight: 700 }}>Hiệu ứng chạm &amp; thưởng</span>
              <span style={{ fontSize: '0.8rem', color: 'var(--ink-muted)' }}>
                {Math.round(audioCfg.sfxSlider * 100)}%
              </span>
            </div>
            <input
              type="range"
              min={0}
              max={1}
              step={0.02}
              value={audioCfg.sfxSlider}
              className="audio-slider"
              aria-label="Âm lượng hiệu ứng"
              onChange={(e) => {
                const next = soundEngine.updateSliders({ sfxSlider: Number(e.target.value) });
                setAudioCfg(next);
              }}
            />

            <div className="row-between" style={{ marginTop: 10, marginBottom: 4 }}>
              <span style={{ fontSize: '0.86rem', fontWeight: 700 }}>Giọng đọc trợ giảng</span>
              <span style={{ fontSize: '0.8rem', color: 'var(--ink-muted)' }}>
                {Math.round(audioCfg.voiceSlider * 100)}%
              </span>
            </div>
            <input
              type="range"
              min={0}
              max={1}
              step={0.02}
              value={audioCfg.voiceSlider}
              className="audio-slider"
              aria-label="Âm lượng giọng đọc"
              onChange={(e) => {
                const next = soundEngine.updateSliders({ voiceSlider: Number(e.target.value) });
                setAudioCfg(next);
              }}
            />
          </div>
        </section>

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
