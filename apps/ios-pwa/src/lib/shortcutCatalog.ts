import { buildIosShortcutUrl } from './iosBridge';
import { ShortcutCatalogItem, ShortcutConfig } from '../types';

export type ShortcutQuickAction =
  | 'open-alarms'
  | 'start-challenge'
  | 'start-focus'
  | 'start-exam'
  | 'open-group'
  | 'open-cafe';

export interface AutoShortcutBundle {
  webcalFeedUrl: string;
  httpsFeedUrl: string;
  mobileconfigUrl: string;
  shortcuts: ShortcutCatalogItem[];
}

function resolveOrigin(explicitBase?: string): string {
  if (explicitBase && explicitBase.trim()) {
    return explicitBase.trim().replace(/\/+$/, '');
  }
  if (typeof window !== 'undefined' && window.location?.origin) {
    return window.location.origin.replace(/\/+$/, '');
  }
  return 'https://mindclock.online';
}

function toWebcalUrl(httpsUrl: string): string {
  if (httpsUrl.startsWith('https://')) {
    return `webcal://${httpsUrl.slice('https://'.length)}`;
  }
  if (httpsUrl.startsWith('http://')) {
    return `webcal://${httpsUrl.slice('http://'.length)}`;
  }
  return httpsUrl;
}

export function isSignedIcloudShortcutUrl(url?: string | null): boolean {
  if (!url) return false;
  return /^https:\/\/(?:www\.)?icloud\.com\/shortcuts\/[A-Za-z0-9]+/i.test(url.trim());
}

export function buildClientFallbackIcsText(
  entries?: Array<{ localTime: string; label: string; weekdays?: number[]; alarmId?: string }>,
  baseOrigin?: string
): string {
  const origin = resolveOrigin(baseOrigin);
  const now = new Date();
  const y = now.getFullYear();
  const m = String(now.getMonth() + 1).padStart(2, '0');
  const d = String(now.getDate()).padStart(2, '0');
  const ymd = `${y}${m}${d}`;
  const stamp = now.toISOString().replace(/[-:]/g, '').replace(/\.\d+Z$/, 'Z');
  const dayMap: Record<number, string> = {
    1: 'MO',
    2: 'TU',
    3: 'WE',
    4: 'TH',
    5: 'FR',
    6: 'SA',
    7: 'SU',
  };

  const list =
    entries && entries.length > 0
      ? entries
      : [
          {
            localTime: '06:00',
            label: 'Báo thức học sáng MindClock',
            weekdays: [1, 2, 3, 4, 5, 6, 7],
            alarmId: 'morning_default',
          },
          {
            localTime: '20:00',
            label: 'Giờ vào bàn tập trung MindClock',
            weekdays: [1, 2, 3, 4, 5, 6, 7],
            alarmId: 'evening_focus',
          },
        ];

  const lines: string[] = [
    'BEGIN:VCALENDAR',
    'VERSION:2.0',
    'PRODID:-//MindClock//Alarms//VI',
    'CALSCALE:GREGORIAN',
    'METHOD:PUBLISH',
    'X-WR-CALNAME:Chuông học MindClock',
    'X-WR-TIMEZONE:Asia/Ho_Chi_Minh',
    'BEGIN:VTIMEZONE',
    'TZID:Asia/Ho_Chi_Minh',
    'BEGIN:STANDARD',
    'TZOFFSETFROM:+0700',
    'TZOFFSETTO:+0700',
    'TZNAME:+07',
    'DTSTART:19700101T000000',
    'END:STANDARD',
    'END:VTIMEZONE',
  ];

  list.forEach((item, idx) => {
    const [rawH, rawM] = (item.localTime || '06:00').split(':');
    const hh = String(rawH || '06').padStart(2, '0').slice(0, 2);
    const mm = String(rawM || '00').padStart(2, '0').slice(0, 2);
    const wds = (item.weekdays || []).filter((x) => dayMap[x]);
    const rrule =
      wds.length === 0 || wds.length === 7
        ? 'RRULE:FREQ=DAILY'
        : `RRULE:FREQ=WEEKLY;BYDAY=${wds.map((x) => dayMap[x]).join(',')}`;
    const aid = item.alarmId || `local_${idx + 1}`;
    const targetUrl =
      aid === 'evening_focus'
        ? `${origin}/?action=start-focus`
        : `${origin}/?action=start-challenge&alarmId=${encodeURIComponent(aid)}`;
    const cleanSummary = (item.label || 'Báo thức học MindClock').replace(/[;,\n]/g, ' ').trim();

    lines.push(
      'BEGIN:VEVENT',
      `UID:mindclock-client-${aid}-${idx}@mindclock.online`,
      `DTSTAMP:${stamp}`,
      `DTSTART;TZID=Asia/Ho_Chi_Minh:${ymd}T${hh}${mm}00`,
      'DURATION:PT15M',
      rrule,
      `SUMMARY:${cleanSummary}`,
      `DESCRIPTION:Chạm mở câu hỏi MindClock: ${targetUrl}`,
      `URL:${targetUrl}`,
      'BEGIN:VALARM',
      'TRIGGER:-PT0M',
      'ACTION:AUDIO',
      'END:VALARM',
      'BEGIN:VALARM',
      'TRIGGER:-PT0M',
      'ACTION:DISPLAY',
      `DESCRIPTION:${cleanSummary}`,
      'END:VALARM',
      'END:VEVENT'
    );
  });

  lines.push('END:VCALENDAR');
  return `${lines.join('\r\n')}\r\n`;
}

export function openIosCalendarSync(
  httpsFeedUrl?: string,
  entries?: Array<{ localTime: string; label: string; weekdays?: number[]; alarmId?: string }>
): void {
  if (typeof window === 'undefined') return;
  const online = typeof navigator === 'undefined' || navigator.onLine !== false;
  if (online && httpsFeedUrl) {
    let target = httpsFeedUrl;
    if (!target.includes('token=') && entries && entries.length > 0) {
      const encoded = entries
        .slice(0, 8)
        .map(
          (e) =>
            `${e.localTime}|${(e.label || 'Báo thức').replace(/[|;]/g, ' ')}|${(e.weekdays || [1, 2, 3, 4, 5, 6, 7]).join(',')}|${e.alarmId || 'a1'}`
        )
        .join(';');
      const sep = target.includes('?') ? '&' : '?';
      target = `${target}${sep}alarms=${encodeURIComponent(encoded)}`;
    }
    window.location.assign(target);
    return;
  }

  const icsText = buildClientFallbackIcsText(entries);
  const blob = new Blob([icsText], { type: 'text/calendar;charset=utf-8' });
  const blobUrl = URL.createObjectURL(blob);
  const link = document.createElement('a');
  link.href = blobUrl;
  link.download = 'mindclock-alarms.ics';
  document.body.appendChild(link);
  link.click();
  document.body.removeChild(link);
  window.setTimeout(() => URL.revokeObjectURL(blobUrl), 5000);
}

/**
 * Tự động khởi tạo danh mục đầy đủ tất cả Phím tắt & Liên kết mở nhanh MindClock
 * (hoạt động cả khi có dữ liệu máy chủ lẫn khi ngoại tuyến trên thiết bị).
 */
export function buildAutoInitializedShortcuts(
  shortcutConfig?: ShortcutConfig | null,
  userId = 'local_student',
  baseOrigin?: string
): AutoShortcutBundle {
  const origin = resolveOrigin(baseOrigin);
  const shortcutName = (shortcutConfig?.shortcutName || 'MindClock_Alarm').trim();
  const httpsFeed =
    shortcutConfig?.httpsFeedUrl ||
    `${origin}/api/v1/shortcuts/alarms-feed.ics`;
  const webcalFeed = shortcutConfig?.webcalFeedUrl || toWebcalUrl(httpsFeed);
  const mobileconfigUrl =
    shortcutConfig?.mobileconfigUrl || `${origin}/api/v1/shortcuts/mindclock.mobileconfig`;

  if (shortcutConfig?.shortcutsCatalog && shortcutConfig.shortcutsCatalog.length >= 5) {
    return {
      webcalFeedUrl: webcalFeed,
      httpsFeedUrl: httpsFeed,
      mobileconfigUrl,
      shortcuts: shortcutConfig.shortcutsCatalog.map((item) => ({
        ...item,
        installFileUrl: isSignedIcloudShortcutUrl(item.installFileUrl)
          ? item.installFileUrl.trim()
          : '',
      })),
    };
  }

  const testAlarmRunUrl =
    shortcutConfig?.testShortcutUrl ||
    buildIosShortcutUrl({
      shortcutName,
      localTime: '06:00',
      label: 'Chuông học sáng MindClock',
      userId,
      callbackUrl: `${origin}/?shortcutConfirmed=1&alarmId=test_ping`,
    });

  const rawIcloud = (shortcutConfig?.icloudInstallUrl || '').trim();
  const alarmInstallUrl = isSignedIcloudShortcutUrl(rawIcloud) ? rawIcloud : '';

  const shortcuts: ShortcutCatalogItem[] = [
    {
      key: 'alarm_sync',
      shortcutName,
      titleVi: 'Đặt chuông báo thức',
      actionLabelVi: 'Chạy đặt chuông',
      installLabelVi: 'Nhận phím tắt',
      summaryVi: 'Tăng âm lượng 100%, tạo giờ chuông trong Đồng hồ điện thoại và xác nhận đồng bộ.',
      actionParam: 'open-alarms',
      directLaunchUrl: `${origin}/?action=open-alarms`,
      runShortcutUrl: testAlarmRunUrl,
      installFileUrl: alarmInstallUrl,
      webcalUrl: webcalFeed,
    },
    {
      key: 'wake_challenge',
      shortcutName: 'MindClock_MoCauSang',
      titleVi: 'Mở câu hỏi sáng',
      actionLabelVi: 'Mở câu sáng',
      installLabelVi: 'Nhận phím tắt',
      summaryVi: 'Tắt chuông là mở thẳng bài khởi động buổi sáng để giữ chuỗi.',
      actionParam: 'start-challenge',
      directLaunchUrl:
        shortcutConfig?.automationWakeUrl ||
        `${origin}/?action=start-challenge&alarmId=morning_default`,
      runShortcutUrl: 'shortcuts://run-shortcut?name=MindClock_MoCauSang',
      installFileUrl: '',
      webcalUrl: '',
    },
    {
      key: 'focus_desk',
      shortcutName: 'MindClock_BanDotGio',
      titleVi: 'Vào bàn tập trung',
      actionLabelVi: 'Vào học ngay',
      installLabelVi: 'Nhận phím tắt',
      summaryVi: 'Mở thẳng bàn tập trung theo chuyên đề để cộng phút học thật.',
      actionParam: 'start-focus',
      directLaunchUrl: `${origin}/?action=start-focus`,
      runShortcutUrl: 'shortcuts://run-shortcut?name=MindClock_BanDotGio',
      installFileUrl: '',
      webcalUrl: '',
    },
    {
      key: 'exam_room',
      shortcutName: 'MindClock_PhongThi',
      titleVi: 'Vào phòng thi chuẩn',
      actionLabelVi: 'Vào phòng thi',
      installLabelVi: 'Nhận phím tắt',
      summaryVi: 'Mở thẳng phòng luyện đề 3 phần bấm giờ tự động chống khoanh vội.',
      actionParam: 'start-exam',
      directLaunchUrl: `${origin}/?action=start-exam`,
      runShortcutUrl: 'shortcuts://run-shortcut?name=MindClock_PhongThi',
      installFileUrl: '',
      webcalUrl: '',
    },
    {
      key: 'streak_group',
      shortcutName: 'MindClock_NhomChuoi',
      titleVi: 'Mở nhóm giữ chuỗi',
      actionLabelVi: 'Mở nhóm học',
      installLabelVi: 'Nhận phím tắt',
      summaryVi: 'Mở thẳng nhóm học chung để nhận kèo hẹn giờ và cứu bồ lỗi sai.',
      actionParam: 'open-group',
      directLaunchUrl: `${origin}/?action=open-group`,
      runShortcutUrl: 'shortcuts://run-shortcut?name=MindClock_NhomChuoi',
      installFileUrl: '',
      webcalUrl: '',
    },
  ];

  return {
    webcalFeedUrl: webcalFeed,
    httpsFeedUrl: httpsFeed,
    mobileconfigUrl,
    shortcuts,
  };
}
