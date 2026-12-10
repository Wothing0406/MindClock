import { act, fireEvent, render, screen, within } from '@testing-library/react';
import { describe, expect, it, vi } from 'vitest';
import indexHtml from '../../index.html?raw';
import manifestRaw from '../../public/manifest.webmanifest?raw';
import swJs from '../../public/sw.js?raw';
import { SettingsModal } from '../components/SettingsModal';
import { ShortcutHubCard } from '../components/ShortcutHubCard';
import { WebAlarmRingerModal } from '../components/WebAlarmRingerModal';
import {
  buildAutoInitializedShortcuts,
  buildClientFallbackIcsText,
  isSignedIcloudShortcutUrl,
} from '../lib/shortcutCatalog';
import { buildAlarmBellWavDataUri } from '../lib/soundEngine';
import { AlarmItem, StudentUser } from '../types';

const mockUser: StudentUser = {
  userId: 'u_t173',
  uid: 'u_t173',
  email: 'hs@mindclock.online',
  alias: 'Quang Học Bá',
  gradeBand: 'Lớp 12',
  selectedSubjects: ['TOAN', 'VAT_LY'],
  coins: 120,
  streakShields: 1,
  emailVerified: true,
};

describe('T173 & T174 — iOS Home Screen Icon, Loud Escalating WAV Alarm, iCloud Link Bridge & Mobileconfig', () => {
  it('ships static manifest.webmanifest, unsized + 180x180 apple-touch-icon, and SW v14 APK/mobileconfig bypass', () => {
    expect(indexHtml).toContain('href="/manifest.webmanifest"');
    expect(indexHtml).toContain('crossorigin="use-credentials"');
    expect(indexHtml).toContain('<link rel="apple-touch-icon" href="/apple-touch-icon.png?v=173" />');
    expect(indexHtml).toContain('sizes="180x180" href="/apple-touch-icon.png?v=173"');
    expect(indexHtml).toContain('rel="apple-touch-icon-precomposed"');

    const manifest = JSON.parse(manifestRaw) as { icons: Array<{ src: string; sizes: string }> };
    expect(manifest.icons.some((i) => i.sizes === '180x180' && i.src.includes('apple-touch-icon.png'))).toBe(true);

    expect(swJs).toContain('mindclock-ios-shell-v15');
    expect(swJs).toContain('SKIP_WAITING');
    expect(swJs).toContain('PURGE_ALL_CACHES');
    expect(swJs).toContain("url.pathname.startsWith('/download/')");
    expect(swJs).toContain("url.pathname.endsWith('.apk')");
    expect(swJs).toContain("url.pathname.endsWith('.ics')");
    expect(swJs).toContain("url.pathname.endsWith('.mobileconfig')");
    expect(swJs).toContain("ct.includes('text/html')");
  });

  it('generates RFC-5545 compliant .ics with VTIMEZONE, DTSTAMP, and VALARM', () => {
    const ics = buildClientFallbackIcsText(
      [{ localTime: '05:45', label: 'Chuông Toán sáng', weekdays: [1, 3, 5], alarmId: 'a_toan' }],
      'https://mindclock.online'
    );
    expect(ics).toContain('BEGIN:VCALENDAR');
    expect(ics).toContain('BEGIN:VTIMEZONE');
    expect(ics).toContain('TZID:Asia/Ho_Chi_Minh');
    expect(ics).toContain('DTSTAMP:');
    expect(ics).toContain('DTSTART;TZID=Asia/Ho_Chi_Minh:');
    expect(ics).toContain('RRULE:FREQ=WEEKLY;BYDAY=MO,WE,FR');
    expect(ics).toContain('BEGIN:VALARM');
  });

  it('synthesizes 16-bit PCM RIFF WAV alarm bell and escalates WebAlarmRingerModal volume 22% -> 100%', () => {
    const wavUri = buildAlarmBellWavDataUri('sunrise_bell');
    expect(wavUri.startsWith('data:audio/wav;base64,UklGR')).toBe(true);
    expect(wavUri.length).toBeGreaterThan(20_000);

    vi.useFakeTimers();
    try {
      const testAlarm: AlarmItem = {
        alarmId: 'al_t174',
        localTime: '06:00',
        timeZone: 'Asia/Ho_Chi_Minh',
        weekdays: [1, 2, 3, 4, 5, 6, 7],
        enabled: true,
        label: 'Dậy giải Toán sáng',
        subjectCode: 'TOAN',
        challengeMode: 'short_review',
        snoozeMinutes: null,
        revision: 2,
        iosSyncStatus: 'not_installed',
        iosSyncLabelVi: 'Chưa cài',
        shortcutUrl: '',
        wakeChallengeUrl: '',
      };

      render(
        <WebAlarmRingerModal
          alarm={testAlarm}
          onOpenQuestionToStop={() => undefined}
          onDismissNormalOrAutoStop={() => undefined}
          onSnoozeNormal={() => undefined}
        />
      );

      const meter = screen.getByTestId('alarm-volume-ramp-meter');
      expect(meter.textContent).toContain('22% / 100%');

      act(() => {
        vi.advanceTimersByTime(45_000);
      });
      expect(meter.textContent).toContain('100% / 100%');
    } finally {
      vi.useRealTimers();
    }
  });

  it('eliminates dead .shortcut URLs, exposes 1-tap mobileconfig WebClip, and shows 100%-volume + Automation recipes', () => {
    expect(isSignedIcloudShortcutUrl('/api/v1/shortcuts/file/alarm_sync.shortcut')).toBe(false);
    expect(isSignedIcloudShortcutUrl('https://www.icloud.com/shortcuts/abc123def456')).toBe(true);

    const autoBundle = buildAutoInitializedShortcuts(null, 'u_t174', 'https://mindclock.online');
    expect(autoBundle.mobileconfigUrl).toBe('https://mindclock.online/api/v1/shortcuts/mindclock.mobileconfig');
    for (const sc of autoBundle.shortcuts) {
      expect(sc.installFileUrl).not.toContain('.shortcut');
    }

    render(
      <SettingsModal
        user={mockUser}
        hub={null}
        isGuestLocalMode={false}
        env={{ isIos: true, isIphone: true, isAndroid: false, isDesktop: false, isHomeScreen: false }}
        themeMode="light"
        onToggleTheme={() => undefined}
        onAccountDeleted={() => undefined}
        onClose={() => undefined}
        onUserUpdated={() => undefined}
        onLogout={async () => undefined}
      />
    );

    fireEvent.click(screen.getByRole('button', { name: 'Thiết bị' }));
    expect(screen.getByPlaceholderText('https://www.icloud.com/shortcuts/...')).toBeTruthy();
    fireEvent.click(screen.getByRole('button', { name: 'Cài Màn hình chính' }));
    expect(screen.getByText(/Bước 1: Thêm vào Màn hình chính/i)).toBeTruthy();

    const { container } = render(
      <ShortcutHubCard
        env={{ isIos: true, isIphone: true, isAndroid: false, isDesktop: false, isHomeScreen: false }}
        userId="u_t173"
      />
    );
    const attachBtns = within(container).getAllByRole('button', { name: 'Gắn tự động' });
    fireEvent.click(attachBtns[0]);
    expect(container.textContent).toContain('Đặt âm lượng');
    expect(container.textContent).toContain('100%');
    expect(container.textContent).toContain('Mở Phím tắt');

    fireEvent.click(attachBtns[1]);
    expect(container.textContent).toContain('Tự động hóa');

    const buttons = Array.from(container.querySelectorAll('.btn'));
    for (const btn of buttons) {
      const words = (btn.textContent || '').trim().split(/\s+/).filter(Boolean);
      expect(words.length).toBeLessThanOrEqual(4);
    }
  });
});
