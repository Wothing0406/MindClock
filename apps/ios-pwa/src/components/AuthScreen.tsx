import React, { useEffect, useRef, useState } from 'react';
import { iosApi } from '../lib/apiClient';
import { StoredAuthSession } from '../lib/offlineStore';

interface AuthScreenProps {
  onAuthenticated: (session: StoredAuthSession) => void;
}

const GRADE_OPTIONS = ['Lớp 10', 'Lớp 11', 'Lớp 12'];

const SUBJECT_CHOICES: Array<{ code: string; label: string }> = [
  { code: 'TOAN', label: 'Toán' },
  { code: 'VAT_LY', label: 'Vật lí' },
  { code: 'HOA_HOC', label: 'Hóa học' },
  { code: 'TIENG_ANH', label: 'Tiếng Anh' },
  { code: 'NGU_VAN', label: 'Ngữ văn' },
  { code: 'SINH_HOC', label: 'Sinh học' },
  { code: 'LICH_SU', label: 'Lịch sử' },
  { code: 'DIA_LY', label: 'Địa lí' },
  { code: 'TIN_HOC', label: 'Tin học' },
];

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

export const AuthScreen: React.FC<AuthScreenProps> = ({ onAuthenticated }) => {
  const [mode, setMode] = useState<'login' | 'register' | 'code'>('login');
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
  const [googleClientId, setGoogleClientId] = useState('');
  const [busy, setBusy] = useState(false);
  const [errorVi, setErrorVi] = useState<string | null>(null);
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
            onAuthenticated(sess);
          } catch (err) {
            setErrorVi(
              err instanceof Error ? err.message : 'Chưa đăng nhập được bằng tài khoản Google.'
            );
          } finally {
            setBusy(false);
          }
        },
      });
      googleBtnRef.current.innerHTML = '';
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

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (busy) return;
    setErrorVi(null);

    if (mode !== 'code') {
      const emailErr = validateStudentEmailVi(email);
      if (emailErr) {
        setErrorVi(emailErr);
        return;
      }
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
        onAuthenticated(sess);
        return;
      }
      if (mode === 'login') {
        const sess = await iosApi.login({ email: email.trim(), password });
        onAuthenticated(sess);
      } else {
        const sess = await iosApi.register({
          email: email.trim(),
          password,
          alias: alias.trim(),
          gradeBand,
          selectedSubjects,
        });
        onAuthenticated(sess);
      }
    } catch (err) {
      setErrorVi(err instanceof Error ? err.message : 'Chưa đăng nhập được. Bạn thử lại nhé.');
    } finally {
      setBusy(false);
    }
  };

  return (
    <div className="app-shell" style={{ justifyContent: 'center', paddingBottom: 32 }}>
      <div className="card card-green">
        <div style={{ display: 'flex', alignItems: 'center', gap: 12, marginBottom: 12 }}>
          <img
            src="/icons/icon-192.svg"
            alt="MindClock"
            width={48}
            height={48}
            style={{ borderRadius: 12 }}
          />
          <div>
            <h1 className="brand-title">MindClock cho iPhone &amp; Web</h1>
            <p className="brand-sub">Dùng chung tài khoản, nhóm học &amp; ví Xu với Android</p>
          </div>
        </div>

        <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr 1fr', gap: 6, marginBottom: 16 }}>
          <button
            type="button"
            className={`btn btn-compact ${mode === 'login' ? 'btn-primary' : 'btn-secondary'}`}
            onClick={() => {
              setMode('login');
              setErrorVi(null);
            }}
          >
            Đăng nhập
          </button>
          <button
            type="button"
            className={`btn btn-compact ${mode === 'register' ? 'btn-primary' : 'btn-secondary'}`}
            onClick={() => {
              setMode('register');
              setErrorVi(null);
            }}
          >
            Tạo mới
          </button>
          <button
            type="button"
            className={`btn btn-compact ${mode === 'code' ? 'btn-primary' : 'btn-secondary'}`}
            onClick={() => {
              setMode('code');
              setErrorVi(null);
            }}
          >
            Mã 6 số
          </button>
        </div>

        {errorVi && <div className="notice-banner notice-error">{errorVi}</div>}

        <form onSubmit={handleSubmit}>
          {mode === 'code' ? (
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
                    style={{ minHeight: 28, padding: '2px 8px', fontSize: '0.82rem' }}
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
                      Tôi là học sinh THPT (hoặc được phụ huynh đồng ý) và đồng ý quy tắc học tập lành mạnh.
                    </span>
                  </label>
                </>
              )}
            </>
          )}

          <button type="submit" className="btn btn-primary btn-full" disabled={busy}>
            {busy
              ? 'Đang mở tài khoản...'
              : mode === 'code'
                ? 'Nối vào tài khoản'
                : mode === 'login'
                  ? 'Vào học ngay'
                  : 'Tạo tài khoản'}
          </button>
        </form>

        {googleClientId && mode !== 'code' && (
          <div style={{ marginTop: 14, display: 'flex', justifyContent: 'center' }}>
            <div ref={googleBtnRef} />
          </div>
        )}
      </div>
    </div>
  );
};
