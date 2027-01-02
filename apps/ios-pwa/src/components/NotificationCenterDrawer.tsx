import React, { useMemo, useState } from 'react';
import { NotificationInboxItem } from '../types';

export type NotificationFilterKey = 'all' | 'schedule' | 'group';

interface NotificationBellButtonProps {
  unreadCount: number;
  onClick: () => void;
}

export const NotificationBellButton: React.FC<NotificationBellButtonProps> = ({
  unreadCount,
  onClick,
}) => (
  <button
    type="button"
    className={`btn btn-compact mc-notif-bell ${unreadCount > 0 ? 'btn-amber' : 'btn-secondary'}`}
    aria-label={unreadCount > 0 ? `Thông báo (${unreadCount})` : 'Thông báo'}
    style={{ minHeight: 44, minWidth: 44, whiteSpace: 'nowrap', position: 'relative' }}
    onClick={onClick}
    data-testid="notif-bell-btn"
  >
    <svg
      width="18"
      height="18"
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      strokeWidth="2.1"
      strokeLinecap="round"
      strokeLinejoin="round"
      aria-hidden="true"
    >
      <path d="M18 8a6 6 0 0 0-12 0c0 7-3 9-3 9h18s-3-2-3-9" />
      <path d="M13.73 21a2 2 0 0 1-3.46 0" />
    </svg>
    <span>Báo tin</span>
    {unreadCount > 0 && (
      <span className="mc-notif-badge" data-testid="notif-unread-badge">
        {unreadCount > 99 ? '99+' : unreadCount}
      </span>
    )}
  </button>
);

interface NotificationCenterDrawerProps {
  open: boolean;
  items: NotificationInboxItem[];
  unreadCount: number;
  loading: boolean;
  errorVi: string | null;
  busyReadAll?: boolean;
  onClose: () => void;
  onRetry: () => void;
  onMarkRead: (item: NotificationInboxItem) => void;
  onMarkAllRead: () => void;
}

const CATEGORY_META: Record<string, { labelVi: string; pillClass: string }> = {
  alarm: { labelVi: 'Báo thức', pillClass: 'pill-amber' },
  sleep: { labelVi: 'Nhịp ngủ', pillClass: 'pill-neutral' },
  study: { labelVi: 'Lịch học', pillClass: 'pill-green' },
  group: { labelVi: 'Nhóm học', pillClass: 'pill-amber' },
  achievement: { labelVi: 'Thành tích', pillClass: 'pill-green' },
};

function matchesFilter(category: string, filter: NotificationFilterKey): boolean {
  if (filter === 'all') return true;
  if (filter === 'schedule') {
    return category === 'alarm' || category === 'study' || category === 'sleep';
  }
  return category === 'group' || category === 'achievement';
}

function formatShortTimeVi(iso: string): string {
  const ts = Date.parse(iso);
  if (!Number.isFinite(ts)) return '';
  const diffMin = Math.max(0, Math.floor((Date.now() - ts) / 60000));
  if (diffMin < 1) return 'Vừa xong';
  if (diffMin < 60) return `${diffMin} phút trước`;
  const diffH = Math.floor(diffMin / 60);
  if (diffH < 24) return `${diffH} giờ trước`;
  const d = new Date(ts);
  return `${String(d.getDate()).padStart(2, '0')}/${String(d.getMonth() + 1).padStart(2, '0')}`;
}

export const NotificationCenterDrawer: React.FC<NotificationCenterDrawerProps> = ({
  open,
  items,
  unreadCount,
  loading,
  errorVi,
  busyReadAll = false,
  onClose,
  onRetry,
  onMarkRead,
  onMarkAllRead,
}) => {
  const [filter, setFilter] = useState<NotificationFilterKey>('all');

  const filtered = useMemo(
    () => items.filter((it) => matchesFilter(it.category, filter)),
    [items, filter]
  );

  if (!open) return null;

  return (
    <div
      className="mc-drawer-backdrop"
      role="dialog"
      aria-modal="true"
      aria-label="Hộp thông báo"
      data-testid="notification-drawer"
      onClick={(e) => {
        if (e.target === e.currentTarget) onClose();
      }}
    >
      <aside className="mc-drawer-panel">
        <div className="mc-drawer-header">
          <div>
            <h2 style={{ margin: 0, fontSize: '1.1rem', fontWeight: 800 }}>Thông báo</h2>
            <div style={{ fontSize: '0.82rem', color: 'var(--ink-muted)' }}>
              {unreadCount > 0 ? `${unreadCount} tin chưa đọc` : 'Đã xem hết tin mới'}
            </div>
          </div>
          <div style={{ display: 'flex', gap: 6, alignItems: 'center' }}>
            {unreadCount > 0 && (
              <button
                type="button"
                className="btn btn-secondary btn-compact"
                style={{ minHeight: 44, whiteSpace: 'nowrap' }}
                disabled={busyReadAll}
                onClick={onMarkAllRead}
              >
                Đọc hết
              </button>
            )}
            <button
              type="button"
              className="btn btn-ghost btn-compact"
              style={{ minHeight: 44, minWidth: 44, whiteSpace: 'nowrap' }}
              onClick={onClose}
            >
              Đóng
            </button>
          </div>
        </div>

        <div className="mc-filter-pills" role="tablist" aria-label="Lọc thông báo">
          {(
            [
              { key: 'all', label: 'Tất cả' },
              { key: 'schedule', label: 'Lịch học' },
              { key: 'group', label: 'Nhóm học' },
            ] as const
          ).map((tab) => (
            <button
              key={tab.key}
              type="button"
              role="tab"
              aria-selected={filter === tab.key}
              className={`mc-filter-pill ${filter === tab.key ? 'mc-filter-pill-active' : ''}`}
              style={{ minHeight: 44 }}
              onClick={() => setFilter(tab.key)}
            >
              {tab.label}
            </button>
          ))}
        </div>

        <div className="mc-drawer-body">
          {loading ? (
            <div style={{ display: 'grid', gap: 10 }} data-testid="notif-loading">
              <div className="skeleton-box" style={{ height: 74, marginBottom: 0 }} />
              <div className="skeleton-box" style={{ height: 74, marginBottom: 0 }} />
              <div className="skeleton-box" style={{ height: 74, marginBottom: 0 }} />
            </div>
          ) : errorVi ? (
            <div className="sub-box-soft" style={{ textAlign: 'center', display: 'grid', gap: 10 }} data-testid="notif-error">
              <div style={{ fontSize: '0.9rem', fontWeight: 700, color: 'var(--danger-main)' }}>
                {errorVi}
              </div>
              <button
                type="button"
                className="btn btn-primary btn-compact"
                style={{ minHeight: 44, justifySelf: 'center' }}
                onClick={onRetry}
              >
                Thử lại
              </button>
            </div>
          ) : filtered.length === 0 ? (
            <div className="sub-box-soft" style={{ textAlign: 'center', padding: '22px 14px' }} data-testid="notif-empty">
              <div style={{ fontWeight: 700, fontSize: '0.94rem', marginBottom: 4 }}>
                Chưa có thông báo
              </div>
              <div style={{ fontSize: '0.84rem', color: 'var(--ink-muted)' }}>
                Nhắc lịch học, báo thức và tin từ nhóm giữ chuỗi sẽ hiện tại đây.
              </div>
            </div>
          ) : (
            <div style={{ display: 'grid', gap: 8 }} data-testid="notif-list">
              {filtered.map((item) => {
                const meta = CATEGORY_META[item.category] || {
                  labelVi: 'Nhắc học',
                  pillClass: 'pill-neutral',
                };
                return (
                  <button
                    key={item.notificationId}
                    type="button"
                    className={`mc-notif-item ${item.isRead ? 'mc-notif-read' : 'mc-notif-unread'}`}
                    style={{ minHeight: 44 }}
                    onClick={() => onMarkRead(item)}
                  >
                    <div className="row-between" style={{ width: '100%', gap: 8 }}>
                      <span className={`pill ${meta.pillClass}`}>{meta.labelVi}</span>
                      <span style={{ fontSize: '0.76rem', color: 'var(--ink-muted)', fontWeight: 600 }}>
                        {formatShortTimeVi(item.createdAtIso)}
                      </span>
                    </div>
                    <div style={{ fontWeight: 800, fontSize: '0.93rem', color: 'var(--ink-main)', textAlign: 'left' }}>
                      {!item.isRead && <span className="mc-notif-dot" aria-hidden="true" />}
                      {item.titleVi}
                    </div>
                    {item.bodyVi && (
                      <div style={{ fontSize: '0.84rem', color: 'var(--ink-muted)', textAlign: 'left', lineHeight: 1.4 }}>
                        {item.bodyVi}
                      </div>
                    )}
                  </button>
                );
              })}
            </div>
          )}
        </div>
      </aside>
    </div>
  );
};
