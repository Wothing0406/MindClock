import React, { useEffect, useRef, useState } from 'react';
import { UserFacingError, iosApi } from '../lib/apiClient';
import { ALL_THPT_SUBJECTS } from '../lib/catalog';
import { detectIosEnvironment } from '../lib/iosBridge';
import { StoredAuthSession } from '../lib/offlineStore';
import { soundEngine } from '../lib/soundEngine';
import { MindClockLogo } from './MindClockLogo';
import { MamPetView } from './AvatarBadgeView';

interface AuthScreenProps {
  onAuthenticated: (session: StoredAuthSession, isNewSignup?: boolean) => void;
  onEnterLocalAlarmOnly?: () => void;
}

const GRADE_OPTIONS = ['Lớp 10', 'Lớp 11', 'Lớp 12'];

const SUBJECT_CHOICES: Array<{ code: string; label: string }> = ALL_THPT_SUBJECTS.map((s) => ({
  code: s.code,
  label: s.labelVi,
}));

const EMAIL_TYPOS: Record<string, string> = {
  'gmai.com': 'gmail.com',
  'gmial.com': 'gmail.com',
  'gmail.con': 'gmail.com',
  'yaho.com': 'yahoo.com',
  'hotmai.com': 'hotmail.com',
  'outlok.com': 'outlook.com',
  'iclod.com': 'icloud.com',
};

function evaluatePassword(pw: string) {
  const hasLen = pw.length >= 8;
  const hasCase = /[A-Z]/.test(pw) && /[a-z]/.test(pw);
  const hasDigit = /[0-9]/.test(pw);
  const hasSpecial = /[!@#$%^&*(),.?":{}|<>_\-+=\[\]\\/~`]/.test(pw);
  return {
    hasLen,
    hasCase,
    hasDigit,
    hasSpecial,
    isValid: hasLen && hasCase && hasDigit && hasSpecial,
  };
}

function validateStudentEmailVi(raw: string): string | null {
  const clean = raw.trim().toLowerCase();
  if (!clean.includes('@') || clean.includes('..')) {
    return 'Vui lòng nhập email hợp lệ (VD: ten@gmail.com).';
  }
  const domain = clean.split('@').pop() || '';
  if (EMAIL_TYPOS[domain]) {
    return `Đuôi "@${domain}" có vẻ gõ nhầm. Ý bạn là "@${EMAIL_TYPOS[domain]}"?`;
  }
  return null;
}

export const AuthScreen: React.FC<AuthScreenProps> = ({
  onAuthenticated,
  onEnterLocalAlarmOnly,
}) => {
  const [showPolicyModal, setShowPolicyModal] = useState(false);
  const [mode, setMode] = useState<'login' | 'register' | 'code' | 'forgot'>('login');
  const [forgotStep, setForgotStep] = useState<'request' | 'verify'>('request');
  const [resetOtp, setResetOtp] = useState('');
  const [forgotNoticeVi, setForgotNoticeVi] = useState<string | null>(null);
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [confirmPassword, setConfirmPassword] = useState('');
  const [showPassword, setShowPassword] = useState(false);
  const [alias, setAlias] = useState('');
  const [gradeBand, setGradeBand] = useState('Lớp 12');
  const [selectedSubjects, setSelectedSubjects] = useState<string[]>([
    'TOAN',
    'VAT_LY',
    'HOA_HOC',
  ]);
  const [acceptedStudentRule, setAcceptedStudentRule] = useState(true);
  const [sixCode, setSixCode] = useState('');
  const [pendingVerifySession, setPendingVerifySession] = useState<StoredAuthSession | null>(null);
  const [verifyOtpInput, setVerifyOtpInput] = useState('');
  const [verifyNoticeVi, setVerifyNoticeVi] = useState<string | null>(null);
  const [googleClientId, setGoogleClientId] = useState('');
  const [busy, setBusy] = useState(false);
  const [errorVi, setErrorVi] = useState<string | null>(null);
  const [errorCode, setErrorCode] = useState<string | null>(null);
  const googleBtnRef = useRef<HTMLDivElement | null>(null);

  useEffect(() => {
    let active = true;
    iosApi
      .fetchAuthProviders()
      .then((info) => {
        if (active && info.googleEnabled && info.googleClientId) {
          setGoogleClientId(info.googleClientId);
        }
      })
      .catch(() => undefined);
    return () => {
      active = false;
    };
  }, []);

  useEffect(() => {
    if (!googleClientId || mode === 'code' || typeof document === 'undefined') return;
    type GoogleWindow = Window & {
      google?: {
        accounts?: {
          id?: {
            initialize: (opts: {
              client_id: string;
              callback: (res: { credential?: string }) => void;
            }) => void;
            renderButton: (el: HTMLElement, opts: Record<string, unknown>) => void;
          };
        };
      };
    };

    const initGoogle = () => {
      const gId = (window as GoogleWindow).google?.accounts?.id;
      if (!gId || !googleBtnRef.current) return;
      gId.initialize({
        client_id: googleClientId,
        callback: async (res) => {
          if (!res.credential) return;
          setBusy(true);
          setErrorVi(null);
          try {
            const sess = await iosApi.loginWithGoogle({
              idToken: res.credential,
              alias: alias.trim() || undefined,
            });
            soundEngine.playRewardChime('correct');
            onAuthenticated(sess);
          } catch (err) {
            setErrorCode(err instanceof UserFacingError ? err.code : null);
            setErrorVi(
              err instanceof Error ? err.message : 'Chưa đăng nhập được bằng tài khoản Google.'
            );
          } finally {
            setBusy(false);
          }
        },
      });
      googleBtnRef.current.replaceChildren();
      gId.renderButton(googleBtnRef.current, {
        theme: 'outline',
        size: 'large',
        width: 300,
        text: 'continue_with',
      });
    };

    const existing = document.getElementById('mc-google-gsi-script');
    if (existing) {
      initGoogle();
      return;
    }
    const script = document.createElement('script');
    script.id = 'mc-google-gsi-script';
    script.src = 'https://accounts.google.com/gsi/client';
    script.async = true;
    script.defer = true;
    script.onload = initGoogle;
    document.head.appendChild(script);
  }, [googleClientId, mode, alias, onAuthenticated]);

  const toggleSubject = (code: string) => {
    setSelectedSubjects((prev) =>
      prev.includes(code)
        ? prev.length > 1
          ? prev.filter((x) => x !== code)
          : prev
        : [...prev, code]
    );
  };

  const pwCheck = evaluatePassword(password);
  const env = detectIosEnvironment();
  const [isNarrowViewport, setIsNarrowViewport] = useState<boolean>(() =>
    typeof window !== 'undefined' ? window.innerWidth < 768 : false
  );

  useEffect(() => {
    if (typeof window === 'undefined') return;
    const onResize = () => setIsNarrowViewport(window.innerWidth < 768);
    window.addEventListener('resize', onResize);
    return () => window.removeEventListener('resize', onResize);
  }, []);

  const deviceBadgeLabel =
    isNarrowViewport && env.deviceKind === 'desktop'
      ? 'Di động'
      : env.deviceLabelVi || (env.isIos ? 'iPhone' : env.isAndroid ? 'Android' : 'Máy tính');

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (busy) return;
    soundEngine.playUiTap();
    setErrorVi(null);
    setErrorCode(null);
    setForgotNoticeVi(null);

    if (mode !== 'code') {
      const emailErr = validateStudentEmailVi(email);
      if (emailErr) {
        setErrorVi(emailErr);
        return;
      }
    }

    if (mode === 'forgot') {
      setBusy(true);
      try {
        if (forgotStep === 'request') {
          const res = await iosApi.requestPasswordReset(email.trim());
          setForgotStep('verify');
          setForgotNoticeVi(res.messageVi);
        } else {
          if (!pwCheck.isValid) {
            setErrorVi(
              'Mật khẩu mới cần ít nhất 8 ký tự, gồm chữ hoa, chữ thường, chữ số và ký tự đặc biệt.'
            );
            setBusy(false);
            return;
          }
          if (password !== confirmPassword) {
            setErrorVi('Mật khẩu mới nhập lại chưa khớp.');
            setBusy(false);
            return;
          }
          const sess = await iosApi.resetPasswordWithCode({
            email: email.trim(),
            code: resetOtp.trim(),
            newPassword: password,
          });
          soundEngine.playRewardChime('correct');
          onAuthenticated(sess);
        }
      } catch (err) {
        setErrorCode(err instanceof UserFacingError ? err.code : null);
        setErrorVi(
          err instanceof Error ? err.message : 'Chưa đặt lại được mật khẩu. Bạn thử lại nhé.'
        );
      } finally {
        setBusy(false);
      }
      return;
    }

    if (mode === 'register') {
      if (!pwCheck.isValid) {
        setErrorVi(
          'Mật khẩu cần ít nhất 8 ký tự, gồm chữ hoa, chữ thường, chữ số và ký tự đặc biệt.'
        );
        return;
      }
      if (password !== confirmPassword) {
        setErrorVi('Mật khẩu nhập lại chưa khớp.');
        return;
      }
      if (!acceptedStudentRule) {
        setErrorVi('Vui lòng tích xác nhận bạn là học sinh THPT và đồng ý quy tắc học tập.');
        return;
      }
    }

    setBusy(true);
    try {
      if (mode === 'code') {
        const sess = await iosApi.redeemSafariHandoff({ code: sixCode.trim() });
        soundEngine.playRewardChime('correct');
        onAuthenticated(sess);
        return;
      }
      if (mode === 'login') {
        const sess = await iosApi.login({ email: email.trim(), password });
        soundEngine.playRewardChime('correct');
        onAuthenticated(sess);
      } else {
        const sess = await iosApi.register({
          email: email.trim(),
          password,
          alias: alias.trim(),
          gradeBand,
          selectedSubjects,
        });
        soundEngine.playRewardChime('streak');
        if (sess.user.emailVerified === false) {
          const autoCode = sess.instantVerifyCode || sess.devPreviewCode || '';
          setPendingVerifySession(sess);
          setVerifyOtpInput(autoCode);
          setVerifyNoticeVi(
            autoCode
              ? 'Hệ thống đã tự cấp sẵn mã 6 số xác thực bên dưới. Bấm xác nhận để kích hoạt ngay!'
              : `Đã tự động gửi mã xác thực 6 số tới hộp thư ${sess.user.email}.`
          );
          return;
        }
        onAuthenticated(sess, true);
      }
    } catch (err) {
      setErrorCode(err instanceof UserFacingError ? err.code : null);
      setErrorVi(err instanceof Error ? err.message : 'Chưa đăng nhập được. Bạn thử lại nhé.');
    } finally {
      setBusy(false);
    }
  };

  return (
    <div className="app-shell mc-enter" style={{ justifyContent: 'center', paddingBottom: 32 }}>
      <div className="auth-hero-split">
        <div>
          <section className="card-night-hero">
            <div className="row-between" style={{ marginBottom: 14, flexWrap: 'wrap', gap: 8 }}>
              <span className="pill pill-amber" style={{ whiteSpace: 'nowrap', flexShrink: 0 }}>
                Học sinh THPT 10–12
              </span>
              <span style={{ display: 'inline-flex', alignItems: 'center', gap: 6, fontSize: '0.82rem', color: '#B4C0D8', fontWeight: 600, whiteSpace: 'nowrap' }}>
                <span className="live-pulse-dot" />
                {deviceBadgeLabel} · Đồng bộ trực tuyến
              </span>
            </div>
            <div style={{ display: 'flex', alignItems: 'center', gap: 14, marginBottom: 14 }}>
              <MindClockLogo size={62} animated showBackground={false} />
              <div style={{ flex: 1 }}>
                <div style={{ fontSize: '0.92rem', fontWeight: 700, color: '#F4B95F', marginBottom: 2 }}>
                  MindClock
                </div>
                <h1 style={{ margin: 0, fontSize: '1.48rem', fontWeight: 800, lineHeight: 1.22, color: '#F7FAFF' }}>
                  Dậy đúng giờ. Nghĩ bằng chính mình.
                </h1>
              </div>
              <MamPetView stage={2} size={64} />
            </div>
            {onEnterLocalAlarmOnly && (
              <div style={{ marginTop: 12, display: 'flex', flexWrap: 'wrap', gap: 8, alignItems: 'center' }}>
                <button
                  type="button"
                  className="btn btn-secondary btn-compact"
                  onClick={() => {
                    soundEngine.playUiTap();
                    onEnterLocalAlarmOnly();
                  }}
                >
                  Dùng báo thức máy
                </button>
                {Boolean(env.isAndroid) && !env.isHomeScreen && (
                  <a
                    href="/download/mindclock-android.apk"
                    download="MindClock-Android.apk"
                    className="btn btn-amber btn-compact"
                  >
                    Tải bản Android
                  </a>
                )}
              </div>
            )}
          </section>
        </div>

        <div className="auth-shell">
          <div className="card card-green">
            <div style={{ display: 'flex', alignItems: 'center', gap: 12, marginBottom: 14 }}>
              <MindClockLogo size={46} animated />
              <h2 className="brand-title">
                {mode === 'register'
                  ? 'Tạo tài khoản'
                  : mode === 'forgot'
                    ? 'Lấy lại mật khẩu'
                    : mode === 'code'
                      ? 'Nhập mã 6 số'
                      : 'Đăng nhập'}
              </h2>
            </div>

            <div className="segmented-control" style={{ marginBottom: 16 }}>
              <button
                type="button"
                className={`segmented-btn ${mode === 'login' ? 'segmented-btn-active' : ''}`}
                onClick={() => {
                  soundEngine.playUiTap();
                  setMode('login');
                  setErrorVi(null);
                  setErrorCode(null);
                  setForgotNoticeVi(null);
                }}
              >
                Đăng nhập
              </button>
              <button
                type="button"
                className={`segmented-btn ${mode === 'register' ? 'segmented-btn-active' : ''}`}
                onClick={() => {
                  soundEngine.playUiTap();
                  setMode('register');
                  setErrorVi(null);
                  setErrorCode(null);
                  setForgotNoticeVi(null);
                }}
              >
                Tạo tài khoản
              </button>
              {env.isIos && (
                <button
                  type="button"
                  className={`segmented-btn ${mode === 'code' ? 'segmented-btn-active' : ''}`}
                  onClick={() => {
                    soundEngine.playUiTap();
                    setMode('code');
                    setErrorVi(null);
                    setErrorCode(null);
                    setForgotNoticeVi(null);
                  }}
                >
                  Mã 6 số
                </button>
              )}
            </div>

            {errorVi && (
              <div className="notice-banner notice-error">
                <span>{errorVi}</span>
                {errorCode === 'CF_BROWSER_CHECK' && (
                  <button
                    type="button"
                    className="btn btn-secondary btn-compact"
                    onClick={() => window.location.reload()}
                  >
                    Tải lại trang
                  </button>
                )}
              </div>
            )}
            {forgotNoticeVi && <div className="notice-banner notice-ok">{forgotNoticeVi}</div>}

          <form onSubmit={handleSubmit}>
            {mode === 'forgot' ? (
              <div>
                <div style={{ marginBottom: 12 }}>
                  <label className="field-label" htmlFor="mc-forgot-email">
                    Email tài khoản cần lấy lại mật khẩu
                  </label>
                  <input
                    id="mc-forgot-email"
                    type="email"
                    className="input-field"
                    placeholder="ten@gmail.com"
                    value={email}
                    onChange={(e) => setEmail(e.target.value)}
                    disabled={forgotStep === 'verify'}
                    required
                  />
                </div>

                {forgotStep === 'verify' && (
                  <>
                    <div style={{ marginBottom: 12 }}>
                      <label className="field-label" htmlFor="mc-reset-otp">
                        Mã 6 số gửi về hộp thư Gmail
                      </label>
                      <input
                        id="mc-reset-otp"
                        className="input-field"
                        inputMode="numeric"
                        pattern="[0-9]*"
                        maxLength={6}
                        placeholder="Nhập 6 chữ số trong thư"
                        value={resetOtp}
                        onChange={(e) => setResetOtp(e.target.value.replace(/\D/g, ''))}
                        required
                      />
                    </div>
                    <div style={{ marginBottom: 12 }}>
                      <div className="row-between" style={{ marginBottom: 4 }}>
                        <label className="field-label" htmlFor="mc-new-pw" style={{ marginBottom: 0 }}>
                          Mật khẩu mới
                        </label>
                        <button
                          type="button"
                          className="btn btn-ghost btn-compact"
                          style={{ minHeight: 44, minWidth: 44, padding: '6px 12px', fontSize: '0.84rem', whiteSpace: 'nowrap' }}
                          onClick={() => setShowPassword((v) => !v)}
                        >
                          {showPassword ? 'Ẩn mật khẩu' : 'Hiện mật khẩu'}
                        </button>
                      </div>
                      <input
                        id="mc-new-pw"
                        type={showPassword ? 'text' : 'password'}
                        className="input-field"
                        placeholder="Ít nhất 8 ký tự, chữ hoa, số và ký tự đặc biệt"
                        value={password}
                        onChange={(e) => setPassword(e.target.value)}
                        required
                      />
                    </div>
                    <div style={{ marginBottom: 14 }}>
                      <label className="field-label" htmlFor="mc-new-pw-confirm">
                        Nhập lại mật khẩu mới
                      </label>
                      <input
                        id="mc-new-pw-confirm"
                        type={showPassword ? 'text' : 'password'}
                        className="input-field"
                        placeholder="Nhập lại đúng mật khẩu mới"
                        value={confirmPassword}
                        onChange={(e) => setConfirmPassword(e.target.value)}
                        required
                      />
                    </div>
                  </>
                )}

                <button type="submit" className="btn btn-primary btn-full" disabled={busy}>
                  {busy
                    ? 'Đang xử lý'
                    : forgotStep === 'request'
                      ? 'Gửi mã xác thực'
                      : 'Đặt mật khẩu mới'}
                </button>

                <div className="row-between" style={{ marginTop: 10 }}>
                  {forgotStep === 'verify' && (
                    <button
                      type="button"
                      className="btn btn-ghost btn-compact"
                      onClick={() => {
                        setForgotStep('request');
                        setForgotNoticeVi(null);
                      }}
                    >
                      Gửi lại mã
                    </button>
                  )}
                  <button
                    type="button"
                    className="btn btn-ghost btn-compact"
                    style={{ marginLeft: 'auto' }}
                    onClick={() => {
                      setMode('login');
                      setForgotStep('request');
                      setErrorVi(null);
                      setForgotNoticeVi(null);
                    }}
                  >
                    Về đăng nhập
                  </button>
                </div>
              </div>
            ) : mode === 'code' ? (
            <div style={{ marginBottom: 14 }}>
              <label className="field-label" htmlFor="mc-six-code">
                Mã 6 số lấy từ trình duyệt Safari
              </label>
              <input
                id="mc-six-code"
                className="input-field"
                inputMode="numeric"
                pattern="[0-9]*"
                maxLength={6}
                placeholder="VD: 482913"
                value={sixCode}
                onChange={(e) => setSixCode(e.target.value.replace(/\D/g, ''))}
                required
              />
            </div>
          ) : (
            <>
              {mode === 'register' && (
                <>
                  <div style={{ marginBottom: 12 }}>
                    <label className="field-label" htmlFor="mc-alias">
                      Biệt danh trong nhóm học
                    </label>
                    <input
                      id="mc-alias"
                      className="input-field"
                      placeholder="VD: Minh Anh 12A"
                      value={alias}
                      onChange={(e) => setAlias(e.target.value)}
                      maxLength={50}
                      required
                    />
                  </div>
                  <div style={{ marginBottom: 12 }}>
                    <span className="field-label">Khối lớp</span>
                    <div style={{ display: 'flex', gap: 8 }}>
                      {GRADE_OPTIONS.map((g) => (
                        <button
                          key={g}
                          type="button"
                          className={`btn btn-compact ${
                            gradeBand === g ? 'btn-primary' : 'btn-secondary'
                          }`}
                          style={{ flex: 1 }}
                          onClick={() => setGradeBand(g)}
                        >
                          {g}
                        </button>
                      ))}
                    </div>
                  </div>
                  <div style={{ marginBottom: 12 }}>
                    <span className="field-label">
                      Môn đang ôn tập ({selectedSubjects.length} môn đã chọn)
                    </span>
                    <div className="weekday-row">
                      {SUBJECT_CHOICES.map((s) => (
                        <button
                          key={s.code}
                          type="button"
                          className={`day-chip ${
                            selectedSubjects.includes(s.code) ? 'day-chip-active' : ''
                          }`}
                          style={{ padding: '0 10px' }}
                          onClick={() => toggleSubject(s.code)}
                        >
                          {s.label}
                        </button>
                      ))}
                    </div>
                  </div>
                </>
              )}

              <div style={{ marginBottom: 12 }}>
                <label className="field-label" htmlFor="mc-email">
                  Email tài khoản
                </label>
                <input
                  id="mc-email"
                  type="email"
                  className="input-field"
                  placeholder="ten@gmail.com"
                  autoComplete="email"
                  value={email}
                  onChange={(e) => setEmail(e.target.value)}
                  required
                />
              </div>

              <div style={{ marginBottom: 12 }}>
                <div className="row-between" style={{ marginBottom: 4 }}>
                  <label className="field-label" htmlFor="mc-password" style={{ marginBottom: 0 }}>
                    Mật khẩu
                  </label>
                  <button
                    type="button"
                    className="btn btn-ghost btn-compact"
                    style={{ minHeight: 44, minWidth: 44, padding: '6px 12px', fontSize: '0.84rem', whiteSpace: 'nowrap' }}
                    onClick={() => setShowPassword((v) => !v)}
                  >
                    {showPassword ? 'Ẩn mật khẩu' : 'Hiện mật khẩu'}
                  </button>
                </div>
                <input
                  id="mc-password"
                  type={showPassword ? 'text' : 'password'}
                  className="input-field"
                  placeholder={
                    mode === 'register'
                      ? 'Ít nhất 8 ký tự, chữ hoa, số và ký tự đặc biệt'
                      : 'Nhập mật khẩu giống trên điện thoại'
                  }
                  autoComplete={mode === 'register' ? 'new-password' : 'current-password'}
                  value={password}
                  onChange={(e) => setPassword(e.target.value)}
                  required
                />
                {mode === 'register' && password.length > 0 && (
                  <div
                    style={{
                      display: 'flex',
                      flexWrap: 'wrap',
                      gap: 6,
                      marginTop: 6,
                      fontSize: '0.78rem',
                    }}
                  >
                    <span className={`pill ${pwCheck.hasLen ? 'pill-green' : 'pill-neutral'}`}>
                      8+ ký tự
                    </span>
                    <span className={`pill ${pwCheck.hasCase ? 'pill-green' : 'pill-neutral'}`}>
                      Hoa &amp; thường
                    </span>
                    <span className={`pill ${pwCheck.hasDigit ? 'pill-green' : 'pill-neutral'}`}>
                      Chữ số
                    </span>
                    <span className={`pill ${pwCheck.hasSpecial ? 'pill-green' : 'pill-neutral'}`}>
                      Ký tự đặc biệt
                    </span>
                  </div>
                )}
              </div>

              {mode === 'login' && (
                <div style={{ display: 'flex', justifyContent: 'flex-end', marginBottom: 10 }}>
                  <button
                    type="button"
                    className="btn btn-ghost btn-compact"
                    style={{ minHeight: 44, minWidth: 44, padding: '6px 12px', fontSize: '0.86rem', whiteSpace: 'nowrap' }}
                    onClick={() => {
                      setMode('forgot');
                      setForgotStep('request');
                      setPassword('');
                      setConfirmPassword('');
                      setResetOtp('');
                      setErrorVi(null);
                    }}
                  >
                    Quên mật khẩu?
                  </button>
                </div>
              )}

              {mode === 'register' && (
                <>
                  <div style={{ marginBottom: 12 }}>
                    <label className="field-label" htmlFor="mc-confirm-password">
                      Nhập lại mật khẩu
                    </label>
                    <input
                      id="mc-confirm-password"
                      type={showPassword ? 'text' : 'password'}
                      className="input-field"
                      placeholder="Nhập lại đúng mật khẩu ở trên"
                      autoComplete="new-password"
                      value={confirmPassword}
                      onChange={(e) => setConfirmPassword(e.target.value)}
                      required
                    />
                  </div>
                  <label
                    style={{
                      display: 'flex',
                      alignItems: 'flex-start',
                      gap: 8,
                      fontSize: '0.84rem',
                      lineHeight: 1.4,
                      marginBottom: 14,
                      cursor: 'pointer',
                    }}
                  >
                    <input
                      type="checkbox"
                      checked={acceptedStudentRule}
                      onChange={(e) => setAcceptedStudentRule(e.target.checked)}
                      style={{ marginTop: 3 }}
                    />
                    <span>
                      Tôi là học sinh THPT (hoặc được phụ huynh đồng ý) và đồng ý{' '}
                      <button
                        type="button"
                        className="btn btn-ghost btn-compact"
                        style={{ minHeight: 44, padding: '6px 10px', textDecoration: 'underline', whiteSpace: 'nowrap' }}
                        onClick={() => setShowPolicyModal(true)}
                      >
                        Quy định riêng tư
                      </button>
                      .
                    </span>
                  </label>
                </>
              )}
            </>
          )}

          {mode !== 'forgot' && (
            <button type="submit" className="btn btn-primary btn-full" disabled={busy}>
              {busy
                ? 'Đang đăng nhập'
                : mode === 'code'
                  ? 'Nối tài khoản'
                  : mode === 'login'
                    ? 'Vào học ngay'
                    : 'Tạo tài khoản'}
            </button>
          )}
        </form>

        {googleClientId && mode !== 'code' && mode !== 'forgot' && (
          <div style={{ marginTop: 14, display: 'flex', justifyContent: 'center' }}>
            <div ref={googleBtnRef} />
          </div>
        )}
          </div>
        </div>
      </div>

      {pendingVerifySession && (
        <div className="modal-backdrop" role="dialog" aria-modal="true" aria-label="Xác nhận hộp thư tài khoản">
          <div className="modal-sheet">
            <h3 style={{ marginTop: 0, marginBottom: 8 }}>Xác thực hộp thư 6 số</h3>
            {verifyNoticeVi && (
              <div className="notice-banner notice-ok" style={{ marginBottom: 10 }}>
                <span>{verifyNoticeVi}</span>
              </div>
            )}
            <label className="field-label" htmlFor="mc-signup-otp">
              Mã 6 số cho {pendingVerifySession.user.email}
            </label>
            <input
              id="mc-signup-otp"
              className="input-field"
              inputMode="numeric"
              maxLength={6}
              placeholder="Nhập 6 chữ số"
              value={verifyOtpInput}
              onChange={(e) => setVerifyOtpInput(e.target.value)}
            />
            <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap', marginTop: 12 }}>
              <button
                type="button"
                className="btn btn-primary btn-compact"
                disabled={busy || verifyOtpInput.trim().length < 6}
                onClick={async () => {
                  setBusy(true);
                  try {
                    const res = await iosApi.verifyEmailCode(verifyOtpInput.trim());
                    const nextSess: StoredAuthSession = {
                      ...pendingVerifySession,
                      user: res.user,
                    };
                    setPendingVerifySession(null);
                    onAuthenticated(nextSess, true);
                  } catch (err) {
                    setVerifyNoticeVi(
                      err instanceof Error ? err.message : 'Mã 6 số chưa đúng, bạn kiểm tra lại nhé.'
                    );
                  } finally {
                    setBusy(false);
                  }
                }}
              >
                Xác nhận mã
              </button>
              <button
                type="button"
                className="btn btn-secondary btn-compact"
                disabled={busy}
                onClick={async () => {
                  setBusy(true);
                  try {
                    const sent = await iosApi.sendEmailVerification();
                    const auto = sent.instantVerifyCode || sent.devPreviewCode || '';
                    if (auto) setVerifyOtpInput(auto);
                    setVerifyNoticeVi(sent.messageVi);
                  } catch (err) {
                    setVerifyNoticeVi(
                      err instanceof Error ? err.message : 'Chưa gửi lại được mã lúc này.'
                    );
                  } finally {
                    setBusy(false);
                  }
                }}
              >
                Gửi lại mã
              </button>
              <button
                type="button"
                className="btn btn-ghost btn-compact"
                onClick={() => {
                  const sess = pendingVerifySession;
                  setPendingVerifySession(null);
                  onAuthenticated(sess, true);
                }}
              >
                Vào học trước
              </button>
            </div>
          </div>
        </div>
      )}

      {showPolicyModal && (
        <div className="modal-backdrop" role="dialog" aria-modal="true" aria-label="Quyền riêng tư và quy tắc học tập">
          <div className="modal-sheet">
            <div className="row-between" style={{ marginBottom: 10 }}>
              <strong style={{ fontSize: '1.08rem' }}>Quyền riêng tư &amp; Quy tắc học tập</strong>
              <button
                type="button"
                className="btn btn-ghost btn-compact"
                onClick={() => setShowPolicyModal(false)}
              >
                Đóng
              </button>
            </div>
            <ul style={{ margin: '0 0 14px 0', paddingLeft: 18, fontSize: '0.9rem', lineHeight: 1.55 }}>
              <li>Không lưu ảnh bài làm viết tay của bạn sau khi chấm xong.</li>
              <li>Giờ báo thức, Thời khóa biểu và hộp thư cá nhân luôn được ẩn khỏi hồ sơ công khai &amp; Bảng xếp hạng.</li>
              <li>Không khuyến khích thức khuya thiếu ngủ để giữ chuỗi; bạn có thể Báo bận khi thi cử hoặc ốm.</li>
              <li>Bạn có toàn quyền xuất hoặc xóa vĩnh viễn tài khoản và dữ liệu trực tuyến bất kỳ lúc nào trong mục Cài đặt.</li>
            </ul>
            <button
              type="button"
              className="btn btn-primary btn-full"
              onClick={() => setShowPolicyModal(false)}
            >
              Đã hiểu
            </button>
          </div>
        </div>
      )}
    </div>
  );
};
