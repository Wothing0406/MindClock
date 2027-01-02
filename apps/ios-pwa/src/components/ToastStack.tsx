import React, { useEffect } from 'react';
import { ToastItem } from '../types';

export const TOAST_MAX_VISIBLE = 3;
export const TOAST_AUTO_DISMISS_MS = 4500;

interface ToastStackProps {
  items: ToastItem[];
  onDismiss: (id: string) => void;
}

const ToastItemRow: React.FC<{
  item: ToastItem;
  onDismiss: (id: string) => void;
}> = ({ item, onDismiss }) => {
  useEffect(() => {
    const timer = window.setTimeout(() => {
      onDismiss(item.id);
    }, TOAST_AUTO_DISMISS_MS);
    return () => window.clearTimeout(timer);
  }, [item.id, onDismiss]);

  const toneClass =
    item.tone === 'error'
      ? 'mc-toast-error'
      : item.tone === 'warn'
        ? 'mc-toast-warn'
        : item.tone === 'info'
          ? 'mc-toast-info'
          : 'mc-toast-ok';

  return (
    <div
      className={`mc-toast-item ${toneClass}`}
      role={item.tone === 'error' ? 'alert' : 'status'}
      aria-live={item.tone === 'error' ? 'assertive' : 'polite'}
    >
      <span className="mc-toast-text">{item.messageVi}</span>
      <button
        type="button"
        className="mc-toast-close"
        aria-label="Đóng thông báo"
        style={{ minWidth: 44, minHeight: 44 }}
        onClick={() => onDismiss(item.id)}
      >
        <svg
          width="18"
          height="18"
          viewBox="0 0 24 24"
          fill="none"
          stroke="currentColor"
          strokeWidth="2.4"
          strokeLinecap="round"
          aria-hidden="true"
        >
          <path d="M18 6L6 18M6 6l12 12" />
        </svg>
      </button>
    </div>
  );
};

export const ToastStack: React.FC<ToastStackProps> = ({ items, onDismiss }) => {
  const visible = items.slice(-TOAST_MAX_VISIBLE);
  if (visible.length === 0) return null;

  return (
    <div
      className="mc-toast-stack"
      aria-label="Thông báo nhanh"
      data-testid="toast-stack"
    >
      {visible.map((item) => (
        <ToastItemRow key={item.id} item={item} onDismiss={onDismiss} />
      ))}
    </div>
  );
};
