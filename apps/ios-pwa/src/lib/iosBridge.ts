export interface IosEnvironmentSnapshot {
  isIos: boolean;
  isHomeScreen: boolean;
}

export function detectIosEnvironment(
  ua: string = typeof navigator !== 'undefined' ? navigator.userAgent : '',
  maxTouchPoints: number = typeof navigator !== 'undefined' ? navigator.maxTouchPoints || 0 : 0
): IosEnvironmentSnapshot {
  const iosMatch = /iPhone|iPad|iPod/i.test(ua) || (/Macintosh/i.test(ua) && maxTouchPoints > 1);
  const navStandalone =
    typeof navigator !== 'undefined' &&
    Boolean((navigator as Navigator & { standalone?: boolean }).standalone);
  const mediaStandalone =
    typeof window !== 'undefined' &&
    typeof window.matchMedia === 'function' &&
    window.matchMedia('(display-mode: standalone)').matches;

  return {
    isIos: iosMatch,
    isHomeScreen: navStandalone || mediaStandalone,
  };
}

export function buildIosShortcutUrl(params: {
  shortcutName: string;
  localTime: string;
  label: string;
  userId: string;
}): string {
  const cleanName = (params.shortcutName || 'MindClock_Alarm').trim();
  const safeLabel = (params.label || 'Báo thức học bài').replace(/\|/g, ' - ').trim().slice(0, 80);
  const rawPayload = `${params.localTime}|${safeLabel}|${params.userId}`;
  return `shortcuts://run-shortcut?name=${encodeURIComponent(cleanName)}&input=text&text=${encodeURIComponent(rawPayload)}`;
}

export interface WakeDeepLinkParams {
  isStartChallenge: boolean;
  alarmId: string;
  handoffToken: string;
  shortcutConfirmedAlarmId: string;
}

export function parseUrlLaunchParams(search: string): WakeDeepLinkParams {
  const sp = new URLSearchParams(search || '');
  const action = (sp.get('action') || '').trim().toLowerCase();
  const alarmId = (sp.get('alarmId') || 'morning_default').trim();
  const handoffToken = (sp.get('handoff') || '').trim();
  const shortcutConfirmed = sp.get('shortcutConfirmed') === '1' ? alarmId : '';

  return {
    isStartChallenge: action === 'start-challenge',
    alarmId: alarmId || 'morning_default',
    handoffToken,
    shortcutConfirmedAlarmId: shortcutConfirmed,
  };
}

/**
 * Mở URL `shortcuts://run-shortcut...` và theo dõi xem iPhone có chuyển sang app Phím tắt không.
 * Nếu sau 1.8 giây trình duyệt vẫn hiển thị nguyên chỗ (người dùng bấm Hủy hoặc chưa cài Phím tắt),
 * gọi `onNotOpened()` để hiện hướng dẫn khắc phục 2 bước nhẹ nhàng.
 */
export function launchShortcutWithPermissionGuard(
  shortcutUrl: string,
  onNotOpened: () => void,
  navigateFn: (url: string) => void = (url) => {
    window.location.href = url;
  }
): () => void {
  let appSwitched = false;
  const markSwitched = () => {
    if (document.visibilityState === 'hidden') {
      appSwitched = true;
    }
  };
  const onBlur = () => {
    appSwitched = true;
  };

  document.addEventListener('visibilitychange', markSwitched);
  window.addEventListener('pagehide', onBlur);
  window.addEventListener('blur', onBlur);

  try {
    navigateFn(shortcutUrl);
  } catch {
    onNotOpened();
  }

  const timerId = window.setTimeout(() => {
    cleanup();
    if (!appSwitched) {
      onNotOpened();
    }
  }, 1800);

  const cleanup = () => {
    window.clearTimeout(timerId);
    document.removeEventListener('visibilitychange', markSwitched);
    window.removeEventListener('pagehide', onBlur);
    window.removeEventListener('blur', onBlur);
  };

  return cleanup;
}
