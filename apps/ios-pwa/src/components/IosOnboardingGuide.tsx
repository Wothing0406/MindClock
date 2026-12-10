import React, { useEffect, useState } from 'react';
import { iosApi } from '../lib/apiClient';
import {
  IosEnvironmentSnapshot,
  WebNotificationState,
  getWebNotificationState,
  requestWebNotificationPermission,
  showSystemNotification,
} from '../lib/iosBridge';
import {
  isSignedIcloudShortcutUrl,
  openIosCalendarSync,
  ShortcutQuickAction,
} from '../lib/shortcutCatalog';
import { ShortcutConfig } from '../types';
import { ShortcutHubCard } from './ShortcutHubCard';

interface BeforeInstallPromptEvent extends Event {
  prompt: () => Promise<void>;
  userChoice: Promise<{ outcome: 'accepted' | 'dismissed' }>;
}

interface IosOnboardingGuideProps {
  env: IosEnvironmentSnapshot;
  shortcutConfig: ShortcutConfig;
  userId?: string;
  onTriggerQuickAction?: (action: ShortcutQuickAction) => void;
  onHideGuide: () => void;
}

export const IosOnboardingGuide: React.FC<IosOnboardingGuideProps> = ({
  env,
  shortcutConfig,
  userId,
  onTriggerQuickAction,
  onHideGuide,
}) => {
  const [handoffCode, setHandoffCode] = useState<string | null>(null);
  const [loadingCode, setLoadingCode] = useState(false);
  const [shortcutNoticeVi, setShortcutNoticeVi] = useState<string | null>(null);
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
      if (env.isInAppBrowser || env.isIosSafari === false) {
        setShortcutNoticeVi(
          `Bạn hãy mở trang này bằng trình duyệt Safari trên ${env.isIpad ? 'iPad' : 'iPhone'} rồi chọn Chia sẻ → "Thêm vào MH chính".`
        );
        return;
      }
      setShortcutNoticeVi(
        env.isIpad
          ? 'Trên iPad: Bấm biểu tượng Chia sẻ ở góc trên bên phải Safari → chọn "Thêm vào MH chính".'
          : 'Trên iPhone: Bấm biểu tượng Chia sẻ ở thanh dưới Safari → chọn "Thêm vào MH chính".'
      );
    } else if (env.isAndroid) {
      setShortcutNoticeVi(
        env.isInAppBrowser
          ? 'Bạn hãy mở bằng trình duyệt Chrome trên điện thoại Android để thêm ra Màn hình chính hoặc tải ứng dụng gốc bên dưới.'
          : 'Trên điện thoại Android: Bấm biểu tượng 3 chấm góc trên → chọn "Thêm vào Màn hình chính" hoặc tải ứng dụng Android bên dưới.'
      );
    } else {
      setShortcutNoticeVi(
        'Trên máy tính: Bấm biểu tượng Cài đặt ở thanh địa chỉ trình duyệt để ghim MindClock ra màn hình.'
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

  const handleInstallShortcut = async () => {
    const icloudUrl = (shortcutConfig.icloudInstallUrl || '').trim();
    if (isSignedIcloudShortcutUrl(icloudUrl)) {
      setShortcutNoticeVi('Đang mở liên kết iCloud để thêm vào ứng dụng Phím tắt...');
      window.open(icloudUrl, '_blank', 'noopener,noreferrer');
      return;
    }
    const wakeUrl =
      shortcutConfig.automationWakeUrl ||
      `${typeof window !== 'undefined' ? window.location.origin : 'https://mindclock.online'}/?action=start-challenge&alarmId=morning_default`;
    try {
      await navigator.clipboard.writeText(wakeUrl);
    } catch {
      // ignore
    }
    setShortcutNoticeVi(
      `Đã chép sẵn liên kết mở bài sáng (${wakeUrl}). Trong ứng dụng Phím tắt vừa mở: chọn Tự động hóa → Báo thức → Khi bị dừng & Chạy ngay → thêm tác vụ "Mở URL" và dán liên kết vừa chép!`
    );
    window.location.href = 'shortcuts://';
  };

  const handleTestShortcutOnce = () => {
    setShortcutNoticeVi('Đang mở lịch nhắc chuông để thêm vào ứng dụng Lịch trên máy...');
    openIosCalendarSync(shortcutConfig.httpsFeedUrl);
  };

  const handleEnableNotifications = async () => {
    if (notifState === 'needs_home_screen') {
      setShortcutNoticeVi(
        'Trên iPhone, bạn hoàn tất Bước 1 (Thêm vào MH chính) rồi mở lại từ biểu tượng ngoài màn hình để bật thông báo nhé.'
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
      setShortcutNoticeVi('Thông báo đang bị tắt trong Cài đặt thiết bị.');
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

  const iosNameVi = env.isIpad ? 'iPad' : 'iPhone';
  const statusPillVi = env.isHomeScreen
    ? `Đã ghim trên ${env.deviceLabelVi || (env.isIos ? iosNameVi : 'máy')}`
    : env.isIos
      ? env.isInAppBrowser
        ? `${iosNameVi} · Cần mở Safari`
        : env.isIosSafari === false
          ? `${iosNameVi} · Trình duyệt khác`
          : `${iosNameVi} · Safari`
      : env.isAndroid
        ? 'Điện thoại Android'
        : 'Máy tính';

  return (
    <section className="card card-highlight" aria-label="Cài đặt ra Màn hình chính & Tất cả phím tắt">
      <div className="section-heading">
        <span>
          {env.isIos
            ? `Màn hình chính & Phím tắt ${iosNameVi}`
            : env.isAndroid
              ? 'Ứng dụng Android & Lối tắt nhanh'
              : 'Ghim ứng dụng & Lối tắt máy tính'}
        </span>
        <span className={`pill ${env.isHomeScreen ? 'pill-green' : 'pill-amber'}`}>
          {statusPillVi}
        </span>
      </div>

      {env.isIos && (env.isInAppBrowser || env.isIosSafari === false) && !env.isHomeScreen && (
        <div className="notice-banner notice-warn" style={{ marginBottom: 10 }}>
          <span>
            Bạn đang mở ngoài Safari trên {iosNameVi}. Hãy mở bằng <strong>Safari</strong> để Thêm ra Màn hình chính có đủ biểu tượng và chuông báo nhé.
          </span>
        </div>
      )}

      {Boolean(env.isAndroid) && !env.isHomeScreen && (
        <div
          className="sub-box-amber"
          style={{
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'space-between',
            gap: 12,
            flexWrap: 'wrap',
          }}
        >
          <div style={{ flex: '1 1 240px' }}>
            <strong>Ứng dụng gốc cho điện thoại Android</strong>
            <div style={{ fontSize: '0.85rem', color: 'var(--ink-muted)', marginTop: 3 }}>
              Chuông báo thức sáng và lịch hẹn giờ học tự động reo trên màn hình khóa kể cả khi tắt mạng.
            </div>
          </div>
          <a
            href="/download/mindclock-android.apk"
            download="MindClock-Android.apk"
            className="btn btn-amber btn-compact"
          >
            Tải ứng dụng Android
          </a>
        </div>
      )}

      <div className="sub-box">
        <strong>
          {env.isIos
            ? 'Bước 1: Thêm vào Màn hình chính & Bật thông báo'
            : 'Thêm ra Màn hình chính & Bật thông báo'}
        </strong>
        <div style={{ fontSize: '0.86rem', color: 'var(--ink-muted)', marginTop: 4 }}>
          {env.isHomeScreen
            ? 'Đã mở từ biểu tượng Màn hình chính. Bật thông báo để nhận lời hẹn học ngay lập tức.'
            : env.isIos
              ? env.isIpad
                ? 'Bấm nút Chia sẻ ở góc trên Safari → chọn "Thêm vào MH chính" để hiện biểu tượng MindClock và nhận thông báo.'
                : 'Bấm nút Chia sẻ ở thanh dưới Safari → chọn "Thêm vào MH chính" để hiện biểu tượng MindClock và nhận thông báo.'
              : 'Ghim MindClock ra Màn hình chính để mở toàn màn hình 1 chạm và nhận chuông nhắc giờ học.'}
        </div>

        <div style={{ display: 'flex', flexWrap: 'wrap', gap: 8, marginTop: 10 }}>
          {!env.isHomeScreen && (
            <button
              type="button"
              className="btn btn-primary btn-compact"
              onClick={handleInstallToHomeScreen}
            >
              Ghim Màn hình chính
            </button>
          )}
          {env.isIos && !env.isHomeScreen && (
            <a
              href={shortcutConfig.mobileconfigUrl || '/api/v1/shortcuts/mindclock.mobileconfig'}
              className="btn btn-amber btn-compact"
            >
              Cài biểu tượng
            </a>
          )}
          {env.isIos && !env.isHomeScreen && (
            <button
              type="button"
              className="btn btn-secondary btn-compact"
              onClick={handlePrepareHomeScreenCode}
              disabled={loadingCode}
            >
              {loadingCode ? 'Đang tạo mã' : 'Lấy mã 6 số'}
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
        <div className="sub-box">
          <strong>Bước 2: Gắn tự động khi tắt báo thức {iosNameVi}</strong>
          <div style={{ fontSize: '0.86rem', color: 'var(--ink-muted)', marginTop: 4, marginBottom: 8 }}>
            Bấm <strong>Mở Phím tắt</strong> để tự chép liên kết mở câu sáng (chọn <em>Tự động hóa → Báo thức → Khi bị dừng → Mở URL</em>), hoặc bấm <strong>Thêm lịch chuông</strong> để nhận chuông nhắc trên Lịch {iosNameVi}.
          </div>

          <div className="grid-2">
            <button
              type="button"
              className="btn btn-primary btn-compact"
              onClick={() => void handleInstallShortcut()}
            >
              {isSignedIcloudShortcutUrl(shortcutConfig.icloudInstallUrl)
                ? 'Nhận phím tắt'
                : 'Mở Phím tắt'}
            </button>
            <button
              type="button"
              className="btn btn-amber btn-compact"
              onClick={handleTestShortcutOnce}
            >
              Thêm lịch chuông
            </button>
          </div>
        </div>
      )}

      <ShortcutHubCard
        env={env}
        shortcutConfig={shortcutConfig}
        userId={userId}
        onTriggerQuickAction={onTriggerQuickAction}
      />

      {shortcutNoticeVi && (
        <div className="notice-banner notice-warn" style={{ marginBottom: 10 }}>
          <span>{shortcutNoticeVi}</span>
        </div>
      )}

      <button type="button" className="btn btn-ghost btn-full" onClick={onHideGuide}>
        Đóng hướng dẫn
      </button>
    </section>
  );
};
