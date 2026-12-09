import React, { useEffect, useState } from 'react';
import { iosApi } from '../lib/apiClient';
import {
  IosEnvironmentSnapshot,
  WebNotificationState,
  getWebNotificationState,
  launchShortcutWithPermissionGuard,
  requestWebNotificationPermission,
  showSystemNotification,
} from '../lib/iosBridge';
import { ShortcutConfig } from '../types';

interface BeforeInstallPromptEvent extends Event {
  prompt: () => Promise<void>;
  userChoice: Promise<{ outcome: 'accepted' | 'dismissed' }>;
}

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
  const [deferredPrompt, setDeferredPrompt] = useState<BeforeInstallPromptEvent | null>(null);
  const [notifState, setNotifState] = useState<WebNotificationState>(() =>
    getWebNotificationState(env)
  );

  useEffect(() => {
    if (typeof window === 'undefined') return;
    const handler = (e: Event) => {
      e.preventDefault();
      setDeferredPrompt(e as BeforeInstallPromptEvent);
    };
    window.addEventListener('beforeinstallprompt', handler);
    return () => window.removeEventListener('beforeinstallprompt', handler);
  }, []);

  const handleInstallToHomeScreen = async () => {
    if (deferredPrompt) {
      await deferredPrompt.prompt();
      const choice = await deferredPrompt.userChoice.catch(() => ({ outcome: 'dismissed' }));
      if (choice.outcome === 'accepted') {
        setShortcutNoticeVi('Đã thêm MindClock ra Màn hình chính thành công!');
        setDeferredPrompt(null);
      }
      return;
    }
    if (env.isIos) {
      setShortcutNoticeVi(
        'Trên iPhone/iPad: Bấm biểu tượng Chia sẻ ở thanh dưới Safari → kéo xuống chọn "Thêm vào MH chính".'
      );
    } else if (env.isAndroid) {
      setShortcutNoticeVi(
        'Trên trình duyệt Android: Bấm biểu tượng 3 chấm ở góc phải trên → chọn "Thêm vào Màn hình chính" (hoặc tải bản ứng dụng Android bên dưới để chuông tự reo trên màn khóa).'
      );
    } else {
      setShortcutNoticeVi(
        'Trên máy tính: Bấm biểu tượng Cài đặt ứng dụng ở góc phải thanh địa chỉ trình duyệt để ghim MindClock ra màn hình máy tính.'
      );
    }
  };

  const handlePrepareHomeScreenCode = async () => {
    if (loadingCode) return;
    setLoadingCode(true);
    try {
      const res = await iosApi.createSafariHandoff();
      setHandoffCode(res.handoffCode);
      const manifestEl = document.getElementById(
        'mindclock-manifest-link'
      ) as HTMLLinkElement | null;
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
    setShowManualRecipe(true);
    if (shortcutConfig.createShortcutUrl) {
      launchShortcutWithPermissionGuard(shortcutConfig.createShortcutUrl, () => {
        setShortcutNoticeVi(
          `Mở ứng dụng Phím tắt trên iPhone và tạo phím tắt tên "${shortcutConfig.shortcutName}" theo 3 dòng hướng dẫn bên dưới nhé.`
        );
      });
    }
  };

  const handleTestShortcutOnce = () => {
    setShortcutNoticeVi(
      'Đang mở Phím tắt... Nếu iPhone hỏi quyền, bạn bấm "Luôn cho phép" để chuông tự xác nhận nhé.'
    );
    launchShortcutWithPermissionGuard(shortcutConfig.testShortcutUrl, () => {
      setShortcutNoticeVi(
        `Chưa mở được Phím tắt "${shortcutConfig.shortcutName}". Bạn bấm "Cài Phím tắt báo thức" ở trên trước rồi thử lại nhé.`
      );
      if (!shortcutConfig.hasIcloudLink) {
        setShowManualRecipe(true);
      }
    });
  };

  const handleEnableNotifications = async () => {
    if (notifState === 'needs_home_screen') {
      setShortcutNoticeVi(
        'Trên iPhone, bạn hoàn tất Bước 1 (Thêm vào MH chính) rồi mở lại từ biểu tượng ngoài màn hình để bật chuông thông báo nhé.'
      );
      return;
    }
    const next = await requestWebNotificationPermission();
    setNotifState(next);
    if (next === 'granted') {
      await showSystemNotification(
        'Đã bật thông báo MindClock',
        'Khi bạn bè gửi kèo hẹn học hoặc cứu bồ câu sai, thiết bị sẽ báo ngay cho bạn!'
      );
      setShortcutNoticeVi('Đã bật thông báo hẹn học & cứu bồ thành công!');
    } else if (next === 'denied') {
      setShortcutNoticeVi('Thông báo đang bị tắt trong Cài đặt trình duyệt / điện thoại.');
    }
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

  const notifLabelVi =
    notifState === 'granted'
      ? 'Thông báo đã bật'
      : notifState === 'needs_home_screen'
        ? 'Đưa ra MH chính để bật thông báo'
        : notifState === 'denied'
          ? 'Thông báo đang tắt'
          : 'Chưa bật thông báo';

  return (
    <section className="card card-highlight" aria-label="Cài đặt ra Màn hình chính & Tải ứng dụng">
      <div className="section-heading">
        <span>
          {env.isIos
            ? 'Thêm vào Màn hình chính & Cài chuông iPhone'
            : env.isAndroid
              ? 'Tải ứng dụng Android & Thêm vào Màn hình chính'
              : 'Thêm ra Màn hình chính & Tải bản điện thoại'}
        </span>
        <span className={`pill ${env.isHomeScreen ? 'pill-green' : 'pill-amber'}`}>
          {env.isHomeScreen
            ? 'Đã mở từ Màn hình chính'
            : env.isIos
              ? 'Đang mở bằng Safari'
              : env.isAndroid
                ? 'Điện thoại Android'
                : 'Máy tính'}
        </span>
      </div>

      {!env.isIos && (
        <div className="sub-box-amber" style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: 12, flexWrap: 'wrap' }}>
          <div style={{ flex: '1 1 240px' }}>
            <strong>Ứng dụng gốc cho điện thoại Android (.apk)</strong>
            <div style={{ fontSize: '0.85rem', color: 'var(--ink-muted)', marginTop: 3 }}>
              Chuông báo thức sáng và lịch hẹn giờ học tự động reo trên màn hình khóa kể cả khi tắt mạng.
            </div>
          </div>
          <a href="/download/mindclock-android.apk" className="btn btn-amber btn-compact">
            Tải ứng dụng Android
          </a>
        </div>
      )}

      <div className="sub-box">
        <strong>
          {env.isIos
            ? 'Bước 1: Thêm vào Màn hình chính & Bật thông báo'
            : 'Thêm nhanh ra Màn hình chính & Bật thông báo'}
        </strong>
        <div style={{ fontSize: '0.86rem', color: 'var(--ink-muted)', marginTop: 4 }}>
          {env.isHomeScreen
            ? 'Đã mở từ biểu tượng Màn hình chính. Bấm bật thông báo để nhận lời hẹn học và tin cứu bồ ngay lập tức.'
            : env.isIos
              ? 'Bấm nút Chia sẻ ở thanh dưới Safari → chọn "Thêm vào MH chính" để mở nhanh như ứng dụng và nhận thông báo hẹn học.'
              : 'Ghim MindClock ra Màn hình chính để mở toàn màn hình 1 chạm và nhận chuông nhắc giờ học.'}
        </div>

        <div style={{ display: 'flex', flexWrap: 'wrap', gap: 8, marginTop: 10 }}>
          {!env.isHomeScreen && (
            <button
              type="button"
              className="btn btn-primary btn-compact"
              onClick={handleInstallToHomeScreen}
            >
              Thêm vào Màn hình chính
            </button>
          )}
          {env.isIos && !env.isHomeScreen && (
            <button
              type="button"
              className="btn btn-secondary btn-compact"
              onClick={handlePrepareHomeScreenCode}
              disabled={loadingCode}
            >
              {loadingCode ? 'Đang tạo mã...' : 'Mã 6 số giữ đăng nhập'}
            </button>
          )}
          <button
            type="button"
            className={`btn btn-compact ${notifState === 'granted' ? 'btn-secondary' : 'btn-primary'}`}
            onClick={handleEnableNotifications}
          >
            {notifState === 'granted' ? 'Thử thông báo' : 'Bật thông báo'}
          </button>
        </div>

        <div style={{ marginTop: 6, fontSize: '0.82rem', color: 'var(--green-main)', fontWeight: 700 }}>
          Trạng thái: {notifLabelVi}
        </div>

        {handoffCode && (
          <div className="notice-banner notice-ok" style={{ marginTop: 8, marginBottom: 0 }}>
            <span>
              Mã giữ đăng nhập: <strong style={{ fontSize: '1.15rem' }}>{handoffCode}</strong> (15 phút)
            </span>
          </div>
        )}
      </div>

      {env.isIos && (
        <>
          <div className="sub-box">
            <strong>Bước 2: Tự động nối với Đồng hồ iPhone</strong>
            <div style={{ fontSize: '0.86rem', color: 'var(--ink-muted)', marginTop: 4, marginBottom: 8 }}>
              Cài Phím tắt <strong>{shortcutConfig.shortcutName}</strong> rồi bấm chạy thử 1 lần — khi hoàn tất, trang sẽ tự báo <strong>Đã đồng bộ với Đồng hồ iPhone</strong>.
            </div>

            <div className="grid-2">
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
              <div className="sub-box-soft" style={{ marginTop: 10, marginBottom: 0, fontSize: '0.85rem', lineHeight: 1.45 }}>
                <strong>Tạo tự động &quot;{shortcutConfig.shortcutName}&quot; trong 25 giây:</strong>
                <ol style={{ margin: '6px 0 0 18px', padding: 0 }}>
                  {(shortcutConfig.autoRecipeStepsVi && shortcutConfig.autoRecipeStepsVi.length > 0
                    ? shortcutConfig.autoRecipeStepsVi
                    : [
                        `Đặt tên phím tắt là ${shortcutConfig.shortcutName}.`,
                        'Thêm "Tách văn bản" (tách Đầu vào phím tắt theo dấu |).',
                        'Thêm "Tạo báo thức" (Giờ = Mục 1, Nhãn = Mục 2) rồi thêm "Mở URL" (Mục 4) để tự xác nhận.',
                      ]
                  ).map((step, i) => (
                    <li key={i}>{step}</li>
                  ))}
                </ol>
              </div>
            )}
          </div>

          <div className="sub-box">
            <strong>Bước 3: Tắt chuông là tự hiện bài tập</strong>
            <div style={{ fontSize: '0.86rem', color: 'var(--ink-muted)', marginTop: 4, marginBottom: 8 }}>
              Trong app <strong>Phím tắt → Tự động hóa → + → Báo thức → Đã dừng (Chạy ngay lập tức)</strong> → chọn <strong>Mở URL</strong> và dán địa chỉ này:
            </div>

            <button
              type="button"
              className="btn btn-secondary btn-compact btn-full"
              onClick={handleCopyAutomationUrl}
            >
              {copiedWakeLink ? 'Đã chép địa chỉ mở bài!' : 'Chép địa chỉ mở bài tập'}
            </button>
          </div>
        </>
      )}

      {shortcutNoticeVi && (
        <div className="notice-banner notice-warn" style={{ marginBottom: 10 }}>
          <span>{shortcutNoticeVi}</span>
        </div>
      )}

      <button type="button" className="btn btn-ghost btn-full" onClick={onHideGuide}>
        Đã xem xong · Ẩn thẻ cài đặt
      </button>
    </section>
  );
};
