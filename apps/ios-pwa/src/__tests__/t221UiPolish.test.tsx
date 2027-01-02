import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import viteConfigRaw from '../../vite.config.ts?raw';
import { sanitizeUserFacingNoticeVi } from '../App';
import { AuthScreen } from '../components/AuthScreen';
import { CafeGameScreen, isSpaSelfEmbedHtml } from '../components/CafeGameScreen';
import { FloatingMiniPetOverlay } from '../components/FloatingMiniPetOverlay';
import { StreakFlameBanner } from '../components/StreakFlameBanner';
import { WakeChallengeScreen } from '../components/WakeChallengeScreen';
import * as apiModule from '../lib/apiClient';
import { detectIosEnvironment } from '../lib/iosBridge';

function assertButtonsValid(container: HTMLElement): void {
  const buttons = Array.from(container.querySelectorAll('button, a.btn'));
  for (const btn of buttons) {
    const label = (btn.textContent || '').replace(/\s+/g, ' ').trim();
    if (label) {
      const words = label.split(/\s+/).filter(Boolean);
      expect(words.length, `Button "${label}" exceeds 4 words`).toBeLessThanOrEqual(4);
      expect(label).not.toMatch(
        /\b(?:API|LLM|JSON|RAG|Elo|Prompt|Token|Debug|Mock|Fallback|Schema|Fine-tune|LaTeX)\b/i
      );
    }
    const inlineMinH = (btn as HTMLElement).style?.minHeight;
    if (inlineMinH && inlineMinH.endsWith('px')) {
      expect(
        parseInt(inlineMinH, 10),
        `Button "${label}" minHeight ${inlineMinH} < 36px`
      ).toBeGreaterThanOrEqual(36);
    }
  }
}

describe('T221 S3-UI-POLISH-SYNC: QA-003, QA-004, QA-005 & micro-interactions', () => {
  beforeEach(() => {
    vi.restoreAllMocks();
  });

  it('QA-003: sanitizes technical jargon from server release notes and aligns vite default build ID', () => {
    const cleaned = sanitizeUserFacingNoticeVi(
      'Bản cập nhật mới: sửa triệt để công thức LaTeX & lỗi API JSON.'
    );
    expect(cleaned).not.toMatch(/\b(?:LaTeX|API|JSON)\b/i);
    expect(cleaned).toContain('Bản cập nhật mới');

    expect(sanitizeUserFacingNoticeVi('')).toContain('nâng cấp mới');

    expect(viteConfigRaw).toContain("process.env.MINDCLOCK_WEB_BUILD_ID || '2027.01.03-t223'");
  });

  it('QA-004: blocks self-embedded MindClock SPA HTML inside CafeGameScreen iframe', async () => {
    expect(
      isSpaSelfEmbedHtml('<!doctype html><html><body><div id="root"></div><script type="module" src="/src/main.tsx"></script></body></html>')
    ).toBe(true);
    expect(
      isSpaSelfEmbedHtml('<!doctype html><html><body><canvas></canvas><script>const GODOT_CONFIG = {};</script></body></html>')
    ).toBe(false);

    vi.spyOn(apiModule.iosApi, 'fetchCafeChannels').mockResolvedValue([]);
    vi.stubGlobal(
      'fetch',
      vi.fn().mockResolvedValue({
        ok: true,
        text: async () =>
          '<!doctype html><html><body><div id="root"></div><script type="module" src="/src/main.tsx"></script></body></html>',
      })
    );

    const onExit = vi.fn();
    const { container } = render(
      <CafeGameScreen
        user={{
          userId: 'u_cafe',
          uid: 'u_cafe',
          email: 'hs@mindclock.online',
          alias: 'Minh Khôi',
          gradeBand: 'Lớp 12',
          selectedSubjects: ['TOAN'],
          coins: 50,
          streakShields: 0,
        }}
        coins={50}
        todayFocusMinutes={15}
        onExitGame={onExit}
        onRefreshHub={async () => undefined}
      />
    );

    const open2dBtn = await screen.findByRole('button', { name: 'Mở góc 2D' });
    fireEvent.click(open2dBtn);
    await waitFor(() => {
      expect(screen.getByTestId('cafe-godot-fallback')).toBeTruthy();
    });
    expect(container.querySelector('iframe')).toBeNull();
    assertButtonsValid(container);

    fireEvent.click(screen.getByText('Thoát game'));
    expect(onExit).toHaveBeenCalledTimes(1);
  });

  it('QA-005: shows responsive device label on 390px viewport and enforces >=36px, <=4-word buttons', () => {
    Object.defineProperty(window, 'innerWidth', { writable: true, configurable: true, value: 390 });
    window.dispatchEvent(new Event('resize'));

    const { container: authContainer } = render(
      <AuthScreen onAuthenticated={() => undefined} onEnterLocalAlarmOnly={() => undefined} />
    );
    expect(authContainer.textContent).toContain('Di động');
    expect(authContainer.textContent).not.toContain('Máy tính · Đồng bộ trực tuyến');
    assertButtonsValid(authContainer);

    const { container: petExpanded } = render(
      <FloatingMiniPetOverlay
        primaryGroup={null}
        groupCount={0}
        collapsed={false}
        onToggleCollapsed={() => undefined}
        onOpenGroupsModal={() => undefined}
      />
    );
    assertButtonsValid(petExpanded);

    const { container: petCollapsed } = render(
      <FloatingMiniPetOverlay
        primaryGroup={null}
        groupCount={0}
        collapsed={true}
        onToggleCollapsed={() => undefined}
        onOpenGroupsModal={() => undefined}
      />
    );
    assertButtonsValid(petCollapsed);
  });

  it('applies micro-interaction feedback classes on StreakFlameBanner and WakeChallengeScreen', async () => {
    const { container } = render(
      <StreakFlameBanner
        streakDays={7}
        streakShields={1}
        shieldCostCoins={45}
        cafeCoins={100}
        todayCompleted={true}
        streakState="lit_today"
        onBuyShield={() => undefined}
      />
    );
    expect(container.querySelector('.mc-reward-pop')).toBeTruthy();
    assertButtonsValid(container);
    expect(detectIosEnvironment().deviceKind).toBeTruthy();

    vi.spyOn(apiModule.iosApi, 'fetchWakeChallenge').mockResolvedValue({
      alarmId: 'al_fx',
      localDate: '2027-01-02',
      question: {
        questionId: 'q_fx_1',
        subjectCode: 'TOAN',
        subjectLabelVi: 'Toán',
        gradeBand: 'Lớp 12',
        topicTitleVi: 'Đạo hàm',
        questionFormat: 'multiple_choice',
        formatLabelVi: 'Chọn 1 đáp án',
        prompt: 'Đạo hàm của $x^2$ là:',
        options: ['2x', 'x', '2', '0'],
      },
      backupQuestions: [],
    });

    const submitSpy = vi.spyOn(apiModule.iosApi, 'submitChallenge').mockResolvedValueOnce({
      completed: false,
      isCorrect: false,
      wrongAttempts: 1,
      messageVi: 'Chưa đúng, thử lại nhé.',
    });

    const { container: wkContainer } = render(
      <WakeChallengeScreen alarmId="al_fx" skipOpeningScene onFinishedAndBack={() => undefined} />
    );
    await waitFor(() => expect(wkContainer.textContent).toContain('Đạo hàm'));
    const opts = wkContainer.querySelectorAll('.option-btn');
    fireEvent.click(opts[1]);
    fireEvent.click(screen.getByText('Nộp đáp án'));
    await waitFor(() => expect(wkContainer.querySelector('.mc-feedback-wrong')).toBeTruthy());

    submitSpy.mockResolvedValueOnce({
      completed: true,
      isCorrect: true,
      wrongAttempts: 1,
      messageVi: 'Chính xác! +1 Chuỗi',
    });
    fireEvent.click(opts[0]);
    fireEvent.click(screen.getByText('Nộp đáp án'));
    await waitFor(() => {
      expect(wkContainer.querySelector('.mc-feedback-correct')).toBeTruthy();
      expect(wkContainer.querySelector('.mc-reward-pop')).toBeTruthy();
    });
    assertButtonsValid(wkContainer);
  });
});
