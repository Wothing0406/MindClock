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

  if (shortcutConfig?.shortcutsCatalog && shortcutConfig.shortcutsCatalog.length >= 5) {
    return {
      webcalFeedUrl: webcalFeed,
      httpsFeedUrl: httpsFeed,
      shortcuts: shortcutConfig.shortcutsCatalog,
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

  const alarmInstallUrl =
    (shortcutConfig?.icloudInstallUrl || '').trim() ||
    `${origin}/api/v1/shortcuts/file/alarm_sync.shortcut`;

  const shortcuts: ShortcutCatalogItem[] = [
    {
      key: 'alarm_sync',
      shortcutName,
      titleVi: 'Đặt chuông báo thức',
      actionLabelVi: 'Chạy đặt chuông',
      installLabelVi: 'Tải phím tắt',
      summaryVi: 'Tự động tạo giờ chuông trong Đồng hồ điện thoại và xác nhận đồng bộ.',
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
      installLabelVi: 'Tải phím tắt',
      summaryVi: 'Tắt chuông là mở thẳng bài khởi động buổi sáng để giữ chuỗi.',
      actionParam: 'start-challenge',
      directLaunchUrl:
        shortcutConfig?.automationWakeUrl ||
        `${origin}/?action=start-challenge&alarmId=morning_default`,
      runShortcutUrl: 'shortcuts://run-shortcut?name=MindClock_MoCauSang',
      installFileUrl: `${origin}/api/v1/shortcuts/file/wake_challenge.shortcut`,
      webcalUrl: '',
    },
    {
      key: 'focus_desk',
      shortcutName: 'MindClock_BanDotGio',
      titleVi: 'Vào bàn đốt giờ',
      actionLabelVi: 'Vào đốt giờ',
      installLabelVi: 'Tải phím tắt',
      summaryVi: 'Mở thẳng bàn tập trung theo chuyên đề để cộng phút học thật.',
      actionParam: 'start-focus',
      directLaunchUrl: `${origin}/?action=start-focus`,
      runShortcutUrl: 'shortcuts://run-shortcut?name=MindClock_BanDotGio',
      installFileUrl: `${origin}/api/v1/shortcuts/file/focus_desk.shortcut`,
      webcalUrl: '',
    },
    {
      key: 'exam_room',
      shortcutName: 'MindClock_PhongThi',
      titleVi: 'Vào phòng thi chuẩn',
      actionLabelVi: 'Vào phòng thi',
      installLabelVi: 'Tải phím tắt',
      summaryVi: 'Mở thẳng phòng luyện đề 3 phần bấm giờ tự động chống khoanh vội.',
      actionParam: 'start-exam',
      directLaunchUrl: `${origin}/?action=start-exam`,
      runShortcutUrl: 'shortcuts://run-shortcut?name=MindClock_PhongThi',
      installFileUrl: `${origin}/api/v1/shortcuts/file/exam_room.shortcut`,
      webcalUrl: '',
    },
    {
      key: 'streak_group',
      shortcutName: 'MindClock_NhomChuoi',
      titleVi: 'Mở nhóm giữ chuỗi',
      actionLabelVi: 'Mở nhóm học',
      installLabelVi: 'Tải phím tắt',
      summaryVi: 'Mở thẳng nhóm học chung để nhận kèo hẹn giờ và cứu bồ lỗi sai.',
      actionParam: 'open-group',
      directLaunchUrl: `${origin}/?action=open-group`,
      runShortcutUrl: 'shortcuts://run-shortcut?name=MindClock_NhomChuoi',
      installFileUrl: `${origin}/api/v1/shortcuts/file/streak_group.shortcut`,
      webcalUrl: '',
    },
  ];

  return {
    webcalFeedUrl: webcalFeed,
    httpsFeedUrl: httpsFeed,
    shortcuts,
  };
}
