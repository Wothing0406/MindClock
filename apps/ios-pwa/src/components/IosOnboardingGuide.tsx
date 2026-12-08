import React, { useState } from 'react';
import { iosApi } from '../lib/apiClient';
import { IosEnvironmentSnapshot, launchShortcutWithPermissionGuard } from '../lib/iosBridge';
import { ShortcutConfig } from '../types';

interface IosOnboardingGuideProps {
  env: IosEnvironmentSnapshot;
  shortcutConfig: ShortcutConfig;
  onHideGuide: () => void;
}

export const IosOnboardingGuide: React.FC<IosOnboardingGuideProps> = ({
  env,
  shortcutConfig,
  onHideGuide,
}) => {
  const [handoffCode, setHandoffCode] = useState<string | null>(null);
  const [loadingCode, setLoadingCode] = useState(false);
  const [showManualRecipe, setShowManualRecipe] = useState(false);
  const [shortcutNoticeVi, setShortcutNoticeVi] = useState<string | null>(null);
  const [copiedWakeLink, setCopiedWakeLink] = useState(false);

  const handlePrepareHomeScreenCode = async () => {
    if (loadingCode) return;
    setLoadingCode(true);
    try {
      const res = await iosApi.createSafariHandoff();
      setHandoffCode(res.handoffCode);
      const manifestEl = document.getElementById('mindclock-manifest-link') as HTMLLinkElement | null;
      if (manifestEl) {
        manifestEl.href = res.manifestPath;
      }
    } catch {
      setShortcutNoticeVi('Chưa lấy được mã nối nhanh. Bạn vẫn có thể đăng nhập bằng mật khẩu.');
    } finally {
      setLoadingCode(false);
    }
  };

  const handleInstallShortcut = () => {
    if (shortcutConfig.hasIcloudLink && shortcutConfig.icloudInstallUrl) {
      window.open(shortcutConfig.icloudInstallUrl, '_blank', 'noopener,noreferrer');
      return;
    }
    setShowManualRecipe((prev) => !prev);
  };

  const handleTestShortcutOnce = () => {
    setShortcutNoticeVi(
      'Đang mở ứng dụng Phím tắt... Nếu iPhone hỏi quyền, bạn hãy bấm "Luôn cho phép" nhé.'
    );
    launchShortcutWithPermissionGuard(shortcutConfig.testShortcutUrl, () => {
      setShortcutNoticeVi(
        `Chưa mở được Phím tắt "${shortcutConfig.shortcutName}". Bạn hãy bấm nút "Cài Phím tắt báo thức" ở trên trước, rồi chạy thử lại nhé.`
      );
      if (!shortcutConfig.hasIcloudLink) {
        setShowManualRecipe(true);
      }
    });
  };

  const handleCopyAutomationUrl = async () => {
    try {
      await navigator.clipboard.writeText(shortcutConfig.automationWakeUrl);
      setCopiedWakeLink(true);
      window.setTimeout(() => setCopiedWakeLink(false), 3000);
    } catch {
      setShortcutNoticeVi(`Địa chỉ mở bài: ${shortcutConfig.automationWakeUrl}`);
    }
  };

  return (
    <section className="card card-highlight" aria-label="Hướng dẫn cài đặt trên iPhone">
      <div className="section-heading">
        <span>Cài đặt nhanh trên iPhone (3 bước)</span>
        <span className={`pill ${env.isHomeScreen ? 'pill-green' : 'pill-amber'}`}>
          {env.isHomeScreen
            ? 'Đã mở từ Màn hình chính'
            : env.isIos
              ? 'Đang mở bằng Safari'
              : 'Xem trước hướng dẫn iPhone'}
        </span>
      </div>

      {/* Bước 1 */}
      <div
        style={{
          padding: 12,
          borderRadius: 14,
          background: '#FFFFFF',
          border: '1.5px solid var(--border-warm)',
          marginBottom: 10,
        }}
      >
        <div style={{ display: 'flex', alignItems: 'center', gap: 10, marginBottom: 6 }}>
          <svg width="34" height="34" viewBox="0 0 36 36" aria-hidden="true">
            <rect x="2" y="2" width="32" height="32" rx="9" fill="#E3F2ED" />
            <path
              d="M18 8 V21 M13 13 L18 8 L23 13 M11 18 V26 H25 V18"
              stroke="#1F6E58"
              strokeWidth="2.4"
              strokeLinecap="round"
              strokeLinejoin="round"
              fill="none"
            />
          </svg>
          <div>
            <strong>Bước 1: Đưa ra Màn hình chính iPhone</strong>
            <div style={{ fontSize: '0.86rem', color: 'var(--ink-muted)' }}>
              {env.isHomeScreen
                ? 'Bạn đã hoàn tất bước này!'
                : 'Bấm nút Chia sẻ (ô vuông có mũi tên lên ở thanh dưới Safari) → chọn "Thêm vào MH chính".'}
            </div>
          </div>
        </div>

        {!env.isHomeScreen && (
          <div style={{ marginTop: 8 }}>
            {handoffCode ? (
              <div className="notice-banner notice-ok" style={{ marginBottom: 0 }}>
                <span>
                  Mã giữ đăng nhập: <strong style={{ fontSize: '1.15rem' }}>{handoffCode}</strong> (dùng trong 15 phút)
                </span>
              </div>
            ) : (
              <button
                type="button"
                className="btn btn-secondary btn-compact btn-full"
                onClick={handlePrepareHomeScreenCode}
                disabled={loadingCode}
              >
                {loadingCode ? 'Đang tạo mã...' : 'Lấy mã 6 số giữ đăng nhập khi ra MH chính'}
              </button>
            )}
          </div>
        )}
      </div>

      {/* Bước 2 */}
      <div
        style={{
          padding: 12,
          borderRadius: 14,
          background: '#FFFFFF',
          border: '1.5px solid var(--border-warm)',
          marginBottom: 10,
        }}
      >
        <div style={{ display: 'flex', alignItems: 'center', gap: 10, marginBottom: 8 }}>
          <svg width="34" height="34" viewBox="0 0 36 36" aria-hidden="true">
            <rect x="2" y="2" width="32" height="32" rx="9" fill="#FDF0DF" />
            <circle cx="18" cy="19" r="9" stroke="#D9822B" strokeWidth="2.4" fill="none" />
            <path
              d="M18 14 V19 L21.5 21 M11 10 L8 13 M25 10 L28 13"
              stroke="#D9822B"
              strokeWidth="2.4"
              strokeLinecap="round"
              fill="none"
            />
          </svg>
          <div>
            <strong>Bước 2: Liên kết với Đồng hồ iPhone</strong>
            <div style={{ fontSize: '0.86rem', color: 'var(--ink-muted)' }}>
              Cài Phím tắt <strong>{shortcutConfig.shortcutName}</strong> rồi bấm chạy thử 1 lần để cho phép tạo chuông thật.
            </div>
          </div>
        </div>

        <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 8 }}>
          <button
            type="button"
            className="btn btn-primary btn-compact"
            onClick={handleInstallShortcut}
          >
            Cài Phím tắt báo thức
          </button>
          <button
            type="button"
            className="btn btn-amber btn-compact"
            onClick={handleTestShortcutOnce}
          >
            Chạy thử 1 lần
          </button>
        </div>

        {showManualRecipe && (
          <div
            style={{
              marginTop: 10,
              padding: 10,
              borderRadius: 12,
              background: 'var(--bg-soft)',
              fontSize: '0.86rem',
              lineHeight: 1.45,
            }}
          >
            <strong>Cách tạo Phím tắt "{shortcutConfig.shortcutName}" trong 30 giây:</strong>
            <ol style={{ margin: '6px 0 0 18px', padding: 0 }}>
              <li>Mở app <strong>Phím tắt</strong> trên iPhone → bấm dấu <strong>+</strong> và đổi tên thành <strong>{shortcutConfig.shortcutName}</strong>.</li>
              <li>Thêm tác vụ <strong>Tách văn bản</strong> (tách <em>Đầu vào phím tắt</em> bằng ký tự tùy chỉnh <strong>|</strong>).</li>
              <li>Thêm tác vụ <strong>Tạo báo thức</strong>: ô Giờ chọn <em>Mục thứ nhất</em>, ô Nhãn chọn <em>Mục thứ 2</em> → bấm Xong.</li>
            </ol>
          </div>
        )}
      </div>

      {/* Bước 3 */}
      <div
        style={{
          padding: 12,
          borderRadius: 14,
          background: '#FFFFFF',
          border: '1.5px solid var(--border-warm)',
          marginBottom: 12,
        }}
      >
        <div style={{ display: 'flex', alignItems: 'center', gap: 10, marginBottom: 8 }}>
          <svg width="34" height="34" viewBox="0 0 36 36" aria-hidden="true">
            <rect x="2" y="2" width="32" height="32" rx="9" fill="#E3F2ED" />
            <path
              d="M11 19 L16 24 L25 13"
              stroke="#1F6E58"
              strokeWidth="2.8"
              strokeLinecap="round"
              strokeLinejoin="round"
              fill="none"
            />
          </svg>
          <div>
            <strong>Bước 3: Tắt chuông là tự mở bài tập</strong>
            <div style={{ fontSize: '0.86rem', color: 'var(--ink-muted)' }}>
              Trong app <strong>Phím tắt → Tự động hóa → + → Báo thức → Đã dừng (Chạy ngay lập tức)</strong> → chọn <strong>Mở URL</strong> và dán địa chỉ bên dưới:
            </div>
          </div>
        </div>

        <button
          type="button"
          className="btn btn-secondary btn-compact btn-full"
          onClick={handleCopyAutomationUrl}
        >
          {copiedWakeLink ? 'Đã chép địa chỉ mở bài tập!' : 'Chép địa chỉ mở bài tập'}
        </button>
      </div>

      {shortcutNoticeVi && (
        <div className="notice-banner notice-warn" style={{ marginBottom: 10 }}>
          <span>{shortcutNoticeVi}</span>
        </div>
      )}

      <button type="button" className="btn btn-ghost btn-full" onClick={onHideGuide}>
        Đã cài xong · Ẩn hướng dẫn
      </button>
    </section>
  );
};
