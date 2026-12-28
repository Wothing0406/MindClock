export type DeviceKind = 'iphone' | 'ipad' | 'android' | 'desktop';
export type BrowserKind = 'ios_safari' | 'ios_other' | 'in_app_webview' | 'standard';

export interface IosEnvironmentSnapshot {
  deviceKind?: DeviceKind;
  browserKind?: BrowserKind;
  deviceLabelVi?: string;
  isIos: boolean;
  isIphone?: boolean;
  isIpad?: boolean;
  isAndroid?: boolean;
  isDesktop?: boolean;
  isIosSafari?: boolean;
  isInAppBrowser?: boolean;
  isHomeScreen: boolean;
}

export type IosEnvironment = IosEnvironmentSnapshot;

export type WebNotificationState =
  | 'needs_home_screen'
  | 'unsupported'
  | 'default'
  | 'granted'
  | 'denied';

export function detectIosEnvironment(
  ua?: string,
  maxTouchPoints?: number,
  standaloneOverride?: boolean
): IosEnvironmentSnapshot {
  const usingDefaultEnv = ua === undefined && maxTouchPoints === undefined;
  const effectiveUa = ua ?? (typeof navigator !== 'undefined' ? navigator.userAgent : '');
  const effectiveTouch =
    maxTouchPoints ?? (typeof navigator !== 'undefined' ? navigator.maxTouchPoints || 0 : 0);

  const inAppMatch = /Zalo|FBAN|FBAV|Instagram|BytedanceWebview|TikTok|Line\/|MicroMessenger|; wv\)/i.test(
    effectiveUa
  );
  const iphoneMatch = /iPhone|iPod/i.test(effectiveUa);
  const ipadMatch =
    /iPad/i.test(effectiveUa) ||
    (/Macintosh/i.test(effectiveUa) && effectiveTouch >= 2 && !/Windows|Android/i.test(effectiveUa));
  const iosMatch = iphoneMatch || ipadMatch;
  const androidMatch =
    !iosMatch &&
    (/Android/i.test(effectiveUa) ||
      (/Linux x86_64|Linux aarch64/i.test(effectiveUa) && effectiveTouch >= 3));
  const isDesktop = !iosMatch && !androidMatch;

  const iosOtherBrowser = iosMatch && /CriOS|FxiOS|EdgiOS|OPiOS/i.test(effectiveUa);
  const isIosSafari = iosMatch && !inAppMatch && !iosOtherBrowser && /Safari/i.test(effectiveUa);

  let isHomeScreen = false;
  if (typeof standaloneOverride === 'boolean') {
    isHomeScreen = standaloneOverride;
  } else if (usingDefaultEnv) {
    const navStandalone =
      typeof navigator !== 'undefined' &&
      Boolean((navigator as Navigator & { standalone?: boolean }).standalone);
    const mediaStandalone =
      typeof window !== 'undefined' &&
      typeof window.matchMedia === 'function' &&
      window.matchMedia('(display-mode: standalone)').matches;
    isHomeScreen = navStandalone || mediaStandalone;
  }

  const deviceKind: DeviceKind = iphoneMatch
    ? 'iphone'
    : ipadMatch
      ? 'ipad'
      : androidMatch
        ? 'android'
        : 'desktop';
  const browserKind: BrowserKind = inAppMatch
    ? 'in_app_webview'
    : isIosSafari
      ? 'ios_safari'
      : iosMatch
        ? 'ios_other'
        : 'standard';
  const deviceLabelVi =
    deviceKind === 'iphone'
      ? 'iPhone'
      : deviceKind === 'ipad'
        ? 'iPad'
        : deviceKind === 'android'
          ? 'Điện thoại Android'
          : 'Máy tính';

  return {
    deviceKind,
    browserKind,
    deviceLabelVi,
    isIos: iosMatch,
    isIphone: iphoneMatch,
    isIpad: ipadMatch,
    isAndroid: androidMatch,
    isDesktop,
    isIosSafari,
    isInAppBrowser: inAppMatch,
    isHomeScreen,
  };
}

export function buildIosShortcutUrl(params: {
  shortcutName: string;
  localTime: string;
  label: string;
  userId: string;
  callbackUrl?: string;
}): string {
  const cleanName = (params.shortcutName || 'MindClock_Alarm').trim();
  const safeLabel = (params.label || 'Báo thức học bài').replace(/\|/g, ' - ').trim().slice(0, 80);
  const cb = (params.callbackUrl || '').trim();
  const rawPayload = cb
    ? `${params.localTime}|${safeLabel}|${params.userId}|${cb}`
    : `${params.localTime}|${safeLabel}|${params.userId}`;
  return `shortcuts://run-shortcut?name=${encodeURIComponent(cleanName)}&input=text&text=${encodeURIComponent(rawPayload)}`;
}

export interface WakeDeepLinkParams {
  action:
    | ''
    | 'start-challenge'
    | 'start-focus'
    | 'start-exam'
    | 'open-group'
    | 'open-cafe'
    | 'open-alarms';
  isStartChallenge: boolean;
  isStartFocus: boolean;
  isStartExam: boolean;
  isOpenGroup: boolean;
  isOpenCafe: boolean;
  alarmId: string;
  handoffToken: string;
  shortcutConfirmedAlarmId: string;
  roomCode?: string;
}

export function parseUrlLaunchParams(search: string): WakeDeepLinkParams {
  const sp = new URLSearchParams(search || '');
  const rawAction = (sp.get('action') || '').trim().toLowerCase();
  const validActions = new Set([
    'start-challenge',
    'start-focus',
    'start-exam',
    'open-group',
    'open-cafe',
    'open-alarms',
  ]);
  const action = (validActions.has(rawAction) ? rawAction : '') as WakeDeepLinkParams['action'];
  const alarmId = (sp.get('alarmId') || 'morning_default').trim();
  const handoffToken = (sp.get('handoff') || '').trim();
  const shortcutConfirmed = sp.get('shortcutConfirmed') === '1' ? alarmId : '';
  const roomCode = (sp.get('room') || '').trim().toUpperCase();

  return {
    action: action || (roomCode ? 'open-cafe' : ''),
    isStartChallenge: action === 'start-challenge',
    isStartFocus: action === 'start-focus',
    isStartExam: action === 'start-exam',
    isOpenGroup: action === 'open-group',
    isOpenCafe: action === 'open-cafe' || Boolean(roomCode),
    alarmId: alarmId || 'morning_default',
    handoffToken,
    shortcutConfirmedAlarmId: shortcutConfirmed,
    ...(roomCode ? { roomCode } : {}),
  };
}

// Safari iOS không báo lỗi đồng bộ nếu URL scheme chưa được cài; cần theo dõi chuyển ứng dụng trong 1.8 giây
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

export async function requestBrowserNotificationPermission(): Promise<WebNotificationState> {
  return requestWebNotificationPermission();
}

export function getWebNotificationState(env: IosEnvironmentSnapshot): WebNotificationState {
  if (env.isIos && !env.isHomeScreen) {
    return 'needs_home_screen';
  }
  if (typeof window === 'undefined' || !('Notification' in window)) {
    return 'unsupported';
  }
  return Notification.permission;
}

export async function requestWebNotificationPermission(): Promise<WebNotificationState> {
  if (typeof window === 'undefined' || !('Notification' in window)) {
    return 'unsupported';
  }
  try {
    const result = await Notification.requestPermission();
    return result;
  } catch {
    return Notification.permission;
  }
}

export async function showSystemNotification(
  titleVi: string,
  bodyVi: string,
  targetUrl = '/'
): Promise<boolean> {
  if (typeof window === 'undefined' || !('Notification' in window)) return false;
  if (Notification.permission !== 'granted') return false;

  try {
    if ('serviceWorker' in navigator) {
      const reg = await navigator.serviceWorker.getRegistration();
      if (reg?.active) {
        reg.active.postMessage({
          type: 'SHOW_NOTIFICATION',
          title: titleVi,
          body: bodyVi,
          url: targetUrl,
        });
        return true;
      }
      if (reg && 'showNotification' in reg) {
        await reg.showNotification(titleVi, {
          body: bodyVi,
          icon: '/icons/icon-192.png',
          data: { url: targetUrl },
        });
        return true;
      }
    }
    new Notification(titleVi, { body: bodyVi, icon: '/icons/icon-192.png' });
    return true;
  } catch {
    return false;
  }
}

export function describeRealtimeEventVi(
  event: string,
  data: Record<string, unknown>
): { titleVi: string; bodyVi: string } | null {
  const str = (k: string, fb = '') => String(data[k] ?? fb);
  const num = (k: string, fb = 0) => Number(data[k] ?? fb);

  switch (event) {
    case 'group_schedule_invited': {
      const stake = num('stakeCoins', 0);
      const stakeNote = stake > 0 ? ` · Hũ kèo ${stake} Xu` : '';
      return {
        titleVi: `Lời hẹn học mới · ${str('groupName', 'Nhóm học')}`,
        bodyVi: `${str('creatorAlias', 'Bạn cùng nhóm')} hẹn học môn ${str('subjectLabelVi', 'Toán')} lúc ${str('localTime', '20:00')}${stakeNote}.`,
      };
    }
    case 'group_schedule_accepted': {
      const pot = num('potTotalCoins', 0);
      return {
        titleVi: 'Bạn cùng nhóm đã nhận kèo!',
        bodyVi: `${str('alias', 'Thành viên')} đã cài chuông lúc ${str('localTime')}${pot > 0 ? ` · Hũ kèo hiện có ${pot} Xu` : ''}.`,
      };
    }
    case 'mistake_bounty_created':
      return {
        titleVi: `Cầu cứu bài ${str('subjectLabelVi', 'Toán')} (+${num('rewardCoins', 15)} Xu)`,
        bodyVi: `${str('authorAlias', 'Bạn cùng nhóm')} vừa đăng 1 câu nhờ nhóm gỡ rối.`,
      };
    case 'mistake_bounty_rescued':
      return {
        titleVi: 'Câu hỏi trong nhóm đã được giải cứu!',
        bodyVi: `${str('rescuerAlias', 'Bạn cùng nhóm')} vừa giải đúng câu ${str('subjectLabelVi')} của ${str('authorAlias')} (+${num('rewardCoins', 15)} Xu).`,
      };
    case 'member_awake_completed': {
      const period = str('sessionPeriodVi', '').trim();
      if (!period || period === 'buổi sáng') {
        return {
          titleVi: 'Bạn cùng nhóm đã dậy học!',
          bodyVi: `${str('alias', 'Thành viên')} vừa hoàn thành khởi động buổi sáng.`,
        };
      }
      return {
        titleVi: 'Bạn cùng nhóm đã vào bàn!',
        bodyVi: `${str('alias', 'Thành viên')} vừa mở khóa ca học ${period}.`,
      };
    }
    case 'alarm_ios_status_changed':
      return {
        titleVi: 'Đồng hồ iPhone đã cập nhật',
        bodyVi: 'Trạng thái chuông báo thức trên iPhone đã được ghi nhận.',
      };
    default:
      return null;
  }
}

function urlBase64ToUint8Array(base64String: string): Uint8Array {
  const padding = '='.repeat((4 - (base64String.length % 4)) % 4);
  const base64 = (base64String + padding).replace(/-/g, '+').replace(/_/g, '/');
  const rawData = window.atob(base64);
  const buffer = new ArrayBuffer(rawData.length);
  const outputArray = new Uint8Array(buffer);
  for (let i = 0; i < rawData.length; ++i) {
    outputArray[i] = rawData.charCodeAt(i);
  }
  return outputArray;
}

export async function subscribeBrowserWebPush(vapidPublicKey: string): Promise<{
  endpoint: string;
  keys: { p256dh: string; auth: string };
} | null> {
  if (
    typeof window === 'undefined' ||
    !vapidPublicKey ||
    !('serviceWorker' in navigator) ||
    !('PushManager' in window) ||
    typeof Notification === 'undefined' ||
    Notification.permission !== 'granted'
  ) {
    return null;
  }
  try {
    const reg = await navigator.serviceWorker.ready;
    let sub = await reg.pushManager.getSubscription();
    if (!sub) {
      sub = await reg.pushManager.subscribe({
        userVisibleOnly: true,
        applicationServerKey: urlBase64ToUint8Array(vapidPublicKey),
      });
    }
    const json = sub.toJSON();
    if (!json.endpoint || !json.keys?.p256dh || !json.keys?.auth) return null;
    return {
      endpoint: json.endpoint,
      keys: { p256dh: json.keys.p256dh, auth: json.keys.auth },
    };
  } catch {
    return null;
  }
}
