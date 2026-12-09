import React, { useMemo, useState } from 'react';
import { IosEnvironmentSnapshot, launchShortcutWithPermissionGuard } from '../lib/iosBridge';
import { buildAutoInitializedShortcuts, ShortcutQuickAction } from '../lib/shortcutCatalog';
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

  const bundle = useMemo(
    () => buildAutoInitializedShortcuts(shortcutConfig, userId),
    [shortcutConfig, userId]
  );

  const handleOpenNow = (item: ShortcutCatalogItem) => {
    soundEngine.playUiTap();
    if (item.key === 'alarm_sync' && env.isIos) {
      setStatusVi('Đang mở Phím tắt đặt chuông trên iPhone...');
      launchShortcutWithPermissionGuard(item.runShortcutUrl, () => {
        setStatusVi('Bạn bấm "Tải phím tắt" bên cạnh để cài sẵn vào máy trước nhé.');
      });
      return;
    }
    if (onTriggerQuickAction) {
      onTriggerQuickAction(item.actionParam as ShortcutQuickAction);
      return;
    }
    window.location.href = item.directLaunchUrl;
  };

  const handleInstallShortcutFile = (item: ShortcutCatalogItem) => {
    soundEngine.playUiTap();
    setStatusVi(`Đang mở bộ cài tự động cho "${item.titleVi}"...`);
    window.open(item.installFileUrl, '_blank', 'noopener,noreferrer');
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

  return (
    <div className="sub-box" data-testid="all-shortcuts-hub">
      <div className="row-between" style={{ flexWrap: 'wrap', gap: 8, marginBottom: 8 }}>
        <strong>{env.isIos ? 'Tất cả phím tắt & lối mở nhanh' : 'Lối mở nhanh 1 chạm'}</strong>
        {(env.isIos || env.isDesktop) && (
          <a
            href={bundle.webcalFeedUrl}
            className="btn btn-amber btn-compact"
            onClick={() => soundEngine.playUiTap()}
          >
            Đồng bộ lịch chuông
          </a>
        )}
      </div>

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
                    onClick={() => handleInstallShortcutFile(item)}
                  >
                    {item.installLabelVi}
                  </button>
                )}
                <button
                  type="button"
                  className="btn btn-ghost btn-compact"
                  onClick={() => handleCopyDirectLink(item)}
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
