import React, { useState } from 'react';
import { iosApi } from '../lib/apiClient';
import { StoredAuthSession } from '../lib/offlineStore';

interface AuthScreenProps {
  onAuthenticated: (session: StoredAuthSession) => void;
}

const GRADE_OPTIONS = ['Lớp 10', 'Lớp 11', 'Lớp 12'];

export const AuthScreen: React.FC<AuthScreenProps> = ({ onAuthenticated }) => {
  const [mode, setMode] = useState<'login' | 'register' | 'code'>('login');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [alias, setAlias] = useState('');
  const [gradeBand, setGradeBand] = useState('Lớp 12');
  const [sixCode, setSixCode] = useState('');
  const [busy, setBusy] = useState(false);
  const [errorVi, setErrorVi] = useState<string | null>(null);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (busy) return;
    setBusy(true);
    setErrorVi(null);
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
            <h1 className="brand-title">MindClock cho iPhone</h1>
            <p className="brand-sub">Dùng chung tài khoản với bạn bè trên Android</p>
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
                      Tên gọi trong nhóm học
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

              <div style={{ marginBottom: 16 }}>
                <label className="field-label" htmlFor="mc-password">
                  Mật khẩu
                </label>
                <input
                  id="mc-password"
                  type="password"
                  className="input-field"
                  placeholder={
                    mode === 'register'
                      ? 'Ít nhất 8 ký tự, có chữ hoa, số và ký tự đặc biệt'
                      : 'Nhập mật khẩu của bạn'
                  }
                  autoComplete={mode === 'register' ? 'new-password' : 'current-password'}
                  value={password}
                  onChange={(e) => setPassword(e.target.value)}
                  required
                />
              </div>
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
      </div>
    </div>
  );
};
