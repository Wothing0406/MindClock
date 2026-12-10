import { fireEvent, render, screen, within } from '@testing-library/react';
import { describe, expect, it } from 'vitest';
import indexHtml from '../../index.html?raw';
import manifestRaw from '../../public/manifest.webmanifest?raw';
import swJs from '../../public/sw.js?raw';
import { SettingsModal } from '../components/SettingsModal';
import { ShortcutHubCard } from '../components/ShortcutHubCard';
import { buildClientFallbackIcsText, isSignedIcloudShortcutUrl } from '../lib/shortcutCatalog';
import { StudentUser } from '../types';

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

describe('T173 — iOS Home Screen Icon, RFC-5545 Calendar .ics, Shortcuts Recipe & APK SW Bypass', () => {
  it('ships static manifest.webmanifest, unsized + 180x180 apple-touch-icon, and SW v13 APK bypass', () => {
    expect(indexHtml).toContain('href="/manifest.webmanifest"');
    expect(indexHtml).toContain('crossorigin="use-credentials"');
    expect(indexHtml).toContain('<link rel="apple-touch-icon" href="/apple-touch-icon.png?v=173" />');
    expect(indexHtml).toContain('sizes="180x180" href="/apple-touch-icon.png?v=173"');
    expect(indexHtml).toContain('rel="apple-touch-icon-precomposed"');

    const manifest = JSON.parse(manifestRaw) as { icons: Array<{ src: string; sizes: string }> };
    expect(manifest.icons.some((i) => i.sizes === '180x180' && i.src.includes('apple-touch-icon.png'))).toBe(true);

    expect(swJs).toContain('mindclock-ios-shell-v13');
    expect(swJs).toContain("url.pathname.startsWith('/download/')");
    expect(swJs).toContain("url.pathname.endsWith('.apk')");
    expect(swJs).toContain("url.pathname.endsWith('.ics')");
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

  it('opens Device Setup Guide in SettingsModal even when hub is null and shows 3-step Shortcuts recipe instead of unsigned .shortcut', () => {
    expect(isSignedIcloudShortcutUrl('/api/v1/shortcuts/file/alarm_sync.shortcut')).toBe(false);
    expect(isSignedIcloudShortcutUrl('https://www.icloud.com/shortcuts/abc123def456')).toBe(true);

    render(
      <SettingsModal
        user={mockUser}
        hub={null}
        isGuestLocalMode={true}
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
    expect(container.textContent).toContain('Tự động hóa');
    expect(container.textContent).toContain('Mở Phím tắt');

    const buttons = Array.from(container.querySelectorAll('.btn'));
    for (const btn of buttons) {
      const words = (btn.textContent || '').trim().split(/\s+/).filter(Boolean);
      expect(words.length).toBeLessThanOrEqual(4);
    }
  });
});
