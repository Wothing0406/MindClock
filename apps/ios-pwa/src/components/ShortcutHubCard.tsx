import React, { useMemo, useState } from 'react';
import { IosEnvironmentSnapshot, launchShortcutWithPermissionGuard } from '../lib/iosBridge';
import {
  buildAutoInitializedShortcuts,
  isSignedIcloudShortcutUrl,
  openIosCalendarSync,
  ShortcutQuickAction,
} from '../lib/shortcutCatalog';
import { soundEngine } from '../lib/soundEngine';
import { ShortcutCatalogItem, ShortcutConfig } from '../types';

interface ShortcutHubCardProps {
  env: IosEnvironmentSnapshot;
  shortcutConfig?: ShortcutConfig | null;
  userId?: string;
  onTriggerQuickAction?: (action: ShortcutQuickAction) => void;
}

export const ShortcutHubCard: React.FC<ShortcutHubCardProps> = ({
  env,
  shortcutConfig,
  userId = 'local_student',
  onTriggerQuickAction,
}) => {
  const [copiedKey, setCopiedKey] = useState<string | null>(null);
  const [statusVi, setStatusVi] = useState<string | null>(null);
  const [recipeTarget, setRecipeTarget] = useState<ShortcutCatalogItem | null>(null);

  const bundle = useMemo(
    () => buildAutoInitializedShortcuts(shortcutConfig, userId),
    [shortcutConfig, userId]
  );

  const handleOpenNow = (item: ShortcutCatalogItem) => {
    soundEngine.playUiTap();
    if (item.key === 'alarm_sync' && env.isIos) {
      setStatusVi('Đang mở Phím tắt đặt chuông trên iPhone...');
      launchShortcutWithPermissionGuard(item.runShortcutUrl, () => {
        setRecipeTarget(item);
        setStatusVi(
          'Máy chưa có Phím tắt này — bạn bấm "Đồng bộ lịch chuông" ở trên hoặc làm 3 bước bên dưới nhé.'
        );
      });
      return;
    }
    if (onTriggerQuickAction) {
      onTriggerQuickAction(item.actionParam as ShortcutQuickAction);
      return;
    }
    window.location.href = item.directLaunchUrl;
  };

  const handleInstallShortcutFile = async (item: ShortcutCatalogItem) => {
    soundEngine.playUiTap();
    if (isSignedIcloudShortcutUrl(item.installFileUrl)) {
      setStatusVi(`Đang mở liên kết cài "${item.titleVi}"...`);
      window.open(item.installFileUrl, '_blank', 'noopener,noreferrer');
      return;
    }
    setRecipeTarget(item);
    setStatusVi(
      `Đã chép sẵn liên kết "${item.titleVi}". Bấm "Mở Phím tắt" bên dưới rồi dán vào mục Mở URL là xong!`
    );
    try {
      await navigator.clipboard.writeText(item.directLaunchUrl);
      setCopiedKey(item.key);
    } catch {
      // ignore clipboard restriction
    }
  };

  const handleCopyDirectLink = async (item: ShortcutCatalogItem) => {
    soundEngine.playUiTap();
    try {
      await navigator.clipboard.writeText(item.directLaunchUrl);
      setCopiedKey(item.key);
      window.setTimeout(() => {
        setCopiedKey((cur) => (cur === item.key ? null : cur));
      }, 2500);
    } catch {
      setStatusVi(`Liên kết mở thẳng: ${item.directLaunchUrl}`);
    }
  };

  const handleSyncCalendar = () => {
    soundEngine.playUiTap();
    setStatusVi('Đang mở tệp lịch chuông chuẩn cho ứng dụng Lịch trên máy...');
    openIosCalendarSync(bundle.httpsFeedUrl);
  };

  return (
    <div className="sub-box" data-testid="all-shortcuts-hub">
      <div className="row-between" style={{ flexWrap: 'wrap', gap: 8, marginBottom: 8 }}>
        <strong>{env.isIos ? 'Tất cả phím tắt & lối mở nhanh' : 'Lối mở nhanh 1 chạm'}</strong>
        <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
          {env.isIos && !env.isHomeScreen && (
            <a
              href={bundle.mobileconfigUrl}
              className="btn btn-primary btn-compact"
            >
              Cài biểu tượng
            </a>
          )}
          {(env.isIos || env.isDesktop) && (
            <button
              type="button"
              className="btn btn-amber btn-compact"
              onClick={handleSyncCalendar}
            >
              Đồng bộ lịch chuông
            </button>
          )}
        </div>
      </div>

      {recipeTarget && env.isIos && (
        <div className="sub-box-amber" style={{ marginBottom: 10 }}>
          <strong>
            {recipeTarget.key === 'alarm_sync'
              ? `Tạo Phím tắt ${recipeTarget.shortcutName} (tăng 100% âm lượng & đặt chuông):`
              : `Gắn tự động khi tắt chuông (${recipeTarget.titleVi}):`}
          </strong>
          {recipeTarget.key === 'alarm_sync' ? (
            <ol style={{ margin: '6px 0 8px 0', paddingLeft: 18, fontSize: '0.84rem', lineHeight: 1.5 }}>
              <li>
                Mở ứng dụng <strong>Phím tắt</strong> trên iPhone → bấm dấu <strong>+</strong> và đặt tên đúng{' '}
                <code>{recipeTarget.shortcutName}</code>.
              </li>
              <li>
                Thêm 3 tác vụ: <strong>Đặt âm lượng</strong> (Nhạc chuông/Phương tiện lên <strong>100%</strong>) →{' '}
                <strong>Tách văn bản</strong> theo dấu <code>|</code> → <strong>Tạo báo thức</strong> từ mục đầu tiên.
              </li>
              <li>
                <em>Mẹo mở 1 chạm kiểu phimtat.vn:</em> Bấm Chia sẻ phím tắt này → <strong>Sao chép liên kết iCloud</strong> rồi dán vào mục <strong>Cài đặt → Thiết bị → Lưu liên kết</strong>!
              </li>
            </ol>
          ) : (
            <ol style={{ margin: '6px 0 8px 0', paddingLeft: 18, fontSize: '0.84rem', lineHeight: 1.5 }}>
              <li>
                Mở ứng dụng <strong>Phím tắt</strong> trên iPhone → chọn mục <strong>Tự động hóa</strong> →{' '}
                <strong>Báo thức</strong> → chọn <strong>Khi bị dừng</strong> &amp; <strong>Chạy ngay</strong>.
              </li>
              <li>
                Chọn <strong>Tự động hóa trống mới</strong> → thêm <strong>Đặt âm lượng 100%</strong> + tác vụ{' '}
                <strong>Mở URL</strong> rồi dán liên kết đã chép:{' '}
                <code style={{ wordBreak: 'break-all' }}>{recipeTarget.directLaunchUrl}</code>
              </li>
              <li>Bấm <strong>Xong</strong> — từ giờ hễ tắt chuông báo thức là bài tập tự bật lên!</li>
            </ol>
          )}
          <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
            <a href="shortcuts://" className="btn btn-primary btn-compact">
              Mở Phím tắt
            </a>
            <button
              type="button"
              className="btn btn-ghost btn-compact"
              onClick={() => setRecipeTarget(null)}
            >
              Ẩn hướng dẫn
            </button>
          </div>
        </div>
      )}

      <div style={{ display: 'grid', gap: 8 }}>
        {bundle.shortcuts.map((item) => (
          <div
            key={item.key}
            className="sub-box-soft"
            style={{ marginBottom: 0, padding: '10px 12px' }}
          >
            <div className="row-between" style={{ flexWrap: 'wrap', gap: 6 }}>
              <div>
                <strong style={{ fontSize: '0.94rem' }}>{item.titleVi}</strong>
                <div style={{ fontSize: '0.82rem', color: 'var(--ink-muted)', marginTop: 2 }}>
                  {item.summaryVi}
                </div>
              </div>
              <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
                <button
                  type="button"
                  className="btn btn-primary btn-compact"
                  onClick={() => handleOpenNow(item)}
                >
                  {item.actionLabelVi}
                </button>
                {env.isIos && (
                  <button
                    type="button"
                    className="btn btn-secondary btn-compact"
                    onClick={() => void handleInstallShortcutFile(item)}
                  >
                    {isSignedIcloudShortcutUrl(item.installFileUrl)
                      ? item.installLabelVi
                      : 'Gắn tự động'}
                  </button>
                )}
                <button
                  type="button"
                  className="btn btn-ghost btn-compact"
                  onClick={() => void handleCopyDirectLink(item)}
                >
                  {copiedKey === item.key ? 'Đã chép' : 'Chép liên kết'}
                </button>
              </div>
            </div>
          </div>
        ))}
      </div>

      {statusVi && (
        <div className="notice-banner notice-ok" style={{ marginTop: 8, marginBottom: 0 }}>
          <span>{statusVi}</span>
        </div>
      )}
    </div>
  );
};
