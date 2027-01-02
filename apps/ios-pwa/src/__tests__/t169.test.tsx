import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { describe, expect, it, vi } from 'vitest';
import { AiPracticeAndTutorScreen } from '../components/AiPracticeAndTutorScreen';
import { AlarmEditorModal } from '../components/AlarmEditorModal';
import { AuthScreen } from '../components/AuthScreen';
import { AvatarBadgeView } from '../components/AvatarBadgeView';
import { CafeGameScreen, computeLandscapeJoystickVector } from '../components/CafeGameScreen';
import { ProfileScreen } from '../components/ProfileScreen';
import { WakeChallengeScreen } from '../components/WakeChallengeScreen';
import * as apiModule from '../lib/apiClient';
import { computeTimetableWakeSuggestion, normalizeAvatarId } from '../lib/catalog';
import { detectIosEnvironment } from '../lib/iosBridge';

function assertAllButtonsConcise(container: HTMLElement): void {
  const buttons = Array.from(container.querySelectorAll('.btn, .segmented-btn, a.btn'));
  for (const btn of buttons) {
    const label = (btn.textContent || '').replace(/\s+/g, ' ').trim();
    if (!label) continue;
    const words = label.split(' ').filter(Boolean);
    expect(
      words.length,
      `Button "${label}" exceeds 4 words (${words.length})`
    ).toBeLessThanOrEqual(4);
  }
}

describe('T169: iOS Full Parity — Device Detection, Avatar Sync, Auto Email OTP, Alarms, Exam Popup, Landscape Joystick & Clean Settings', () => {
  it('distinguishes iPhone Safari, iPadOS MacIntel, Zalo In-App WebView, Android, and Desktop accurately', () => {
    const iphoneSafari = detectIosEnvironment(
      'Mozilla/5.0 (iPhone; CPU iPhone OS 18_1 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.1 Mobile/15E148 Safari/604.1',
      5,
      false
    );
    expect(iphoneSafari.deviceKind).toBe('iphone');
    expect(iphoneSafari.isIos).toBe(true);
    expect(iphoneSafari.isIphone).toBe(true);
    expect(iphoneSafari.isIosSafari).toBe(true);
    expect(iphoneSafari.isAndroid).toBe(false);

    const ipadDesktopUa = detectIosEnvironment(
      'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Safari/605.1.15',
      5,
      true
    );
    expect(ipadDesktopUa.deviceKind).toBe('ipad');
    expect(ipadDesktopUa.isIpad).toBe(true);
    expect(ipadDesktopUa.isIos).toBe(true);
    expect(ipadDesktopUa.isHomeScreen).toBe(true);

    const iphoneZalo = detectIosEnvironment(
      'Mozilla/5.0 (iPhone; CPU iPhone OS 18_1 like Mac OS X) AppleWebKit/605.1.15 Zalo/24.10.01',
      5,
      false
    );
    expect(iphoneZalo.isIos).toBe(true);
    expect(iphoneZalo.isInAppBrowser).toBe(true);
    expect(iphoneZalo.isIosSafari).toBe(false);

    const androidChrome = detectIosEnvironment(
      'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 Chrome/130.0.0.0 Mobile Safari/537.36',
      5,
      false
    );
    expect(androidChrome.deviceKind).toBe('android');
    expect(androidChrome.isAndroid).toBe(true);
    expect(androidChrome.isIos).toBe(false);

    const winDesktop = detectIosEnvironment(
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/130.0.0.0 Safari/537.36',
      0,
      false
    );
    expect(winDesktop.deviceKind).toBe('desktop');
    expect(winDesktop.isDesktop).toBe(true);
  });

  it('normalizes Android/Web avatar IDs and renders cloud customAvatarUrl across views', () => {
    expect(normalizeAvatarId('owl')).toBe('avatar_owl');
    expect(normalizeAvatarId('avatar_fox')).toBe('avatar_fox');

    const { container } = render(
      <AvatarBadgeView
        avatarId="owl"
        customAvatarUrl="data:image/jpeg;base64,/9j/4AAQSkZJRg=="
        size={48}
      />
    );
    const img = container.querySelector('img');
    expect(img).toBeTruthy();
    expect(img?.getAttribute('src')).toContain('data:image/jpeg;base64,');
  });

  it('de-rotates 90-degree CW landscape joystick vectors accurately in all 4 cardinal directions', () => {
    // Physical portrait held sideways for rotate(90deg) CW stage:
    // Thumb RIGHT -> screen DOWN (+rawDy) => +normX
    const right = computeLandscapeJoystickVector(0, 40, 38, true);
    expect(right.normX).toBe(1);
    expect(right.normY).toBe(0);

    // Thumb LEFT -> screen UP (-rawDy) => -normX
    const left = computeLandscapeJoystickVector(0, -40, 38, true);
    expect(left.normX).toBe(-1);
    expect(left.normY).toBe(0);

    // Thumb UP -> screen RIGHT (+rawDx) => -normY (Godot 2D UP is -Y)
    const up = computeLandscapeJoystickVector(40, 0, 38, true);
    expect(up.normX).toBe(0);
    expect(up.normY).toBe(-1);

    // Thumb DOWN -> screen LEFT (-rawDx) => +normY (Godot 2D DOWN is +Y)
    const down = computeLandscapeJoystickVector(-40, 0, 38, true);
    expect(down.normX).toBe(0);
    expect(down.normY).toBe(1);
  });

  it('opens Exam Setup Popup with 6/12/22/28 scales, grade & topic selectors, and defaults to 12 questions', async () => {
    vi.spyOn(apiModule.iosApi, 'fetchCafeNpcs').mockResolvedValue([]);
    const genSpy = vi
      .spyOn(apiModule.iosApi, 'generateAiPracticeExam')
      .mockResolvedValue({
        questions: [
          {
            id: 'q_12_1',
            subject: 'HOA_HOC',
            grade: 'Lớp 12',
            topic: 'este_lipid',
            topicTitleVi: 'Ester và Lipid',
            questionFormat: 'MULTIPLE_CHOICE',
            stem: 'Chất nào sau đây là ester?',
            options: ['CH3COOC2H5', 'C2H5OH', 'CH3COOH', 'HCHO'],
            correctIndex: 0,
            solution: {
              correctAnswerVi: 'A',
              stepByStepSolutionVi: 'CH3COOC2H5 là ethyl acetate thuộc nhóm ester.',
            },
          },
        ],
      });

    const { container } = render(
      <AiPracticeAndTutorScreen
        user={{
          userId: 'u_exam',
          uid: 'u_exam',
          email: 'hs@mindclock.online',
          alias: 'Bảo Ngọc',
          gradeBand: 'Lớp 12',
          selectedSubjects: ['HOA_HOC'],
          coins: 80,
          streakShields: 1,
        }}
        onRefreshHub={async () => undefined}
      />
    );

    assertAllButtonsConcise(container);
    expect(container.textContent).toContain('Bộ đề 12 câu');

    fireEvent.click(screen.getAllByText('Tùy chỉnh đề')[0]);
    expect(screen.getByRole('dialog', { name: 'Cấu hình tạo đề' })).toBeTruthy();
    assertAllButtonsConcise(container);

    fireEvent.click(screen.getByText('28 câu đầy đủ'));
    fireEvent.click(screen.getAllByText('Tạo đề ngay')[1]);

    await waitFor(() => {
      expect(genSpy).toHaveBeenCalledWith(
        expect.objectContaining({
          subjectCode: 'HOA_HOC',
          questionCount: 28,
        })
      );
    });
  });

  it('supports timetable wake suggestion, one-time alarms, and uncertain network-drop protection', async () => {
    const sug = computeTimetableWakeSuggestion([
      { weekday: 1, position: 0, subjectCode: 'VAT_LY', topicId: 'dao_dong' },
    ]);
    expect(sug?.suggestedTime).toBe('05:45');

    const { container: editorContainer } = render(
      <AlarmEditorModal
        timetableSlots={[{ weekday: 1, position: 0, subjectCode: 'VAT_LY', topicId: 'dao_dong' }]}
        onSaved={() => undefined}
        onPreviewRing={() => undefined}
        onClose={() => undefined}
      />
    );
    assertAllButtonsConcise(editorContainer);
    expect(editorContainer.textContent).toContain('Gợi ý theo lịch học');
    expect(editorContainer.textContent).toContain('Kêu thử ngay');

    fireEvent.click(screen.getByText('Một lần'));
    expect(editorContainer.textContent).toContain('Chế độ: Reo một lần');

    // Uncertain network drop on server-stripped question must NOT increment wrongCount
    vi.spyOn(apiModule.iosApi, 'fetchWakeChallenge').mockResolvedValue({
      alarmId: 'al_1',
      localDate: '2026-12-09',
      question: {
        questionId: 'server_only_stripped_q1',
        subjectCode: 'TOAN',
        subjectLabelVi: 'Toán',
        gradeBand: 'Lớp 12',
        topicTitleVi: 'Đạo hàm',
        questionFormat: 'multiple_choice',
        formatLabelVi: 'Chọn 1 đáp án',
        prompt: 'Đạo hàm của $x^{2}$ là:',
        options: ['2x', 'x', '2', '0'],
      },
      backupQuestions: [],
    });
    vi.spyOn(apiModule.iosApi, 'submitChallenge').mockRejectedValue(
      new TypeError('Failed to fetch')
    );

    const { container: wakeContainer } = render(
      <WakeChallengeScreen
        alarmId="al_1"
        skipOpeningScene
        onFinishedAndBack={() => undefined}
      />
    );

    await waitFor(() => {
      expect(wakeContainer.textContent).toContain('Đạo hàm');
    });
    fireEvent.click(screen.getByText('2x'));
    fireEvent.click(screen.getByText('Nộp đáp án'));

    await waitFor(() => {
      expect(wakeContainer.textContent).toContain('không tính là lần trả lời sai');
    });
    expect(wakeContainer.textContent).not.toContain('hiện tại 1/3');
  });

  it('splits Profile into 3 clean tabs with dedicated SettingsModal and Landscape Cafe Joystick', () => {
    vi.spyOn(apiModule.iosApi, 'fetchCafeChannels').mockResolvedValue([]);
    vi.spyOn(apiModule.iosApi, 'fetchCoreProfile').mockRejectedValue(new Error('offline'));
    vi.spyOn(apiModule.iosApi, 'fetchProfileShowcase').mockRejectedValue(new Error('offline'));
    vi.spyOn(apiModule.iosApi, 'fetchProgressSummary').mockRejectedValue(new Error('offline'));
    vi.spyOn(apiModule.iosApi, 'fetchLearningSummary').mockRejectedValue(new Error('offline'));
    vi.spyOn(apiModule.iosApi, 'fetchDailyReports').mockRejectedValue(new Error('offline'));
    vi.spyOn(apiModule.iosApi, 'fetchFriends').mockRejectedValue([]);
    vi.spyOn(apiModule.iosApi, 'fetchFriendRequests').mockResolvedValue({
      incoming: [],
      outgoing: [],
    });

    const iphoneEnv = detectIosEnvironment(
      'Mozilla/5.0 (iPhone; CPU iPhone OS 18_1 like Mac OS X) AppleWebKit/605.1.15 Version/18.1 Mobile/15E148 Safari/604.1',
      5,
      true
    );
    const demoUser = {
      userId: 'u_prof',
      uid: 'u_prof',
      email: 'hs@mindclock.online',
      emailVerified: false,
      alias: 'Gia Huy',
      gradeBand: 'Lớp 12',
      selectedSubjects: ['TOAN'],
      coins: 90,
      streakShields: 1,
    };

    const { container: profContainer } = render(
      <ProfileScreen
        user={demoUser}
        hub={null}
        env={iphoneEnv}
        themeMode="light"
        onToggleTheme={() => undefined}
        onUserUpdated={() => undefined}
        onEditProfileAndPlan={() => undefined}
        onOpenMistakeRepair={() => undefined}
        onOpenGroupsModal={() => undefined}
        onLogout={async () => undefined}
        onAccountDeleted={() => undefined}
      />
    );
    assertAllButtonsConcise(profContainer);
    // Profile segmented tabs are strictly 3: Tiến độ | Danh hiệu | Bạn bè
    const segBtns = profContainer.querySelectorAll('.segmented-control .segmented-btn');
    expect(Array.from(segBtns).map((b) => b.textContent)).toEqual([
      'Tiến độ',
      'Danh hiệu',
      'Bạn bè',
    ]);

    // Profile no longer duplicates the header Settings button; opening settings via initialSubSection shows clean SettingsModal
    expect(screen.queryByText('Cài đặt')).toBeNull();
    render(
      <ProfileScreen
        user={demoUser}
        hub={null}
        env={iphoneEnv}
        initialSubSection="settings"
        themeMode="light"
        onToggleTheme={() => undefined}
        onUserUpdated={() => undefined}
        onEditProfileAndPlan={() => undefined}
        onOpenMistakeRepair={() => undefined}
        onOpenGroupsModal={() => undefined}
        onLogout={async () => undefined}
        onAccountDeleted={() => undefined}
      />
    );
    const dlg = screen.getByRole('dialog', { name: 'Cài đặt ứng dụng' });
    expect(dlg.textContent).toContain('iPhone · Đã ghim màn hình chính');
    fireEvent.click(screen.getByText('Thiết bị'));
    expect(dlg.textContent).not.toContain('Tải bản Android');
    assertAllButtonsConcise(profContainer);

    // CafeGameScreen renders landscape button & 360° touch joystick on iPhone
    const { container: cafeContainer } = render(
      <CafeGameScreen
        user={demoUser}
        env={iphoneEnv}
        coins={90}
        todayFocusMinutes={25}
        onRefreshHub={async () => undefined}
      />
    );
    assertAllButtonsConcise(cafeContainer);
    fireEvent.click(screen.getByRole('button', { name: 'Mở góc 2D' }));
    expect(screen.getByTestId('cafe-touch-joystick')).toBeTruthy();
    expect(cafeContainer.textContent).toContain('Toàn màn');

    // AuthScreen keeps button labels <= 4 words
    const { container: authContainer } = render(
      <AuthScreen
        onAuthenticated={() => undefined}
        onEnterLocalAlarmOnly={() => undefined}
      />
    );
    assertAllButtonsConcise(authContainer);
  });
});
