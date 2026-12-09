import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { describe, expect, it, vi } from 'vitest';
import { AiPracticeAndTutorScreen } from '../components/AiPracticeAndTutorScreen';
import { MathText } from '../components/MathText';
import { ShortcutHubCard } from '../components/ShortcutHubCard';
import { ALL_THPT_SUBJECTS } from '../lib/catalog';
import { parseUrlLaunchParams } from '../lib/iosBridge';
import { splitIntoMathSegments } from '../lib/mathChemFormatter';
import { buildAutoInitializedShortcuts } from '../lib/shortcutCatalog';
import * as apiModule from '../lib/apiClient';

describe('T168: Zero Programming Languages on UI, LaTeX Sync, Auto Exam Anti-Cheat & All Shortcuts', () => {
  it('purges all programming language names and raw code tags from THPT catalog', () => {
    const bannedCodeTokens = [
      'Python',
      'HTML',
      'HTML5',
      'CSS',
      'CSS3',
      'SQL',
      'JavaScript',
      'C++',
      '<table>',
      '<tr>',
      '<th>',
      'SELECT ',
      'JOIN ',
      'Primary Key',
    ];
    const serialized = ALL_THPT_SUBJECTS.map((s) =>
      [s.labelVi, ...s.defaultTopics.map((t) => t.titleVi), s.morningSceneVi.storyVi].join(' ')
    ).join(' ');
    for (const tok of bannedCodeTokens) {
      expect(serialized.includes(tok), `Unexpected code token on UI: ${tok}`).toBe(false);
    }
  });

  it('synchronizes Vietnamese math & chemistry formulas into KaTeX segments', () => {
    const segFrac = splitIntoMathSegments('Tính L = lim(x→1) [căn(x² + 9) - 3] / (x² - 4x)');
    const latexJoined = segFrac
      .filter((s) => s.kind === 'math')
      .map((s) => s.content)
      .join(' | ');
    expect(latexJoined).toContain('\\lim_{x \\to 1}');
    expect(latexJoined).toContain('\\frac{\\sqrt{x^{2} + 9} - 3}{x^{2} - 4x}');

    const segLog = splitIntoMathSegments('Số bước tối đa là ⌊log₂(N)⌋ + 1 với log2(4096) = 12');
    const logJoined = segLog
      .filter((s) => s.kind === 'math')
      .map((s) => s.content)
      .join(' | ');
    expect(logJoined).toContain('\\lfloor \\log_{2}(N) \\rfloor');
    expect(logJoined).toContain('\\log_{2}(4096)');

    const { container } = render(
      <MathText text="Thủy phân CH3COOC6H5 trong NaOH tạo CH3COONa, C6H5ONa và H2O" />
    );
    expect(container.querySelectorAll('.katex').length).toBeGreaterThanOrEqual(4);
  });

  it('auto-initializes all 5 shortcuts and parses every ?action= deep-link', () => {
    const bundle = buildAutoInitializedShortcuts(null, 'usr_demo', 'https://mindclock.online');
    expect(bundle.webcalFeedUrl).toBe(
      'webcal://mindclock.online/api/v1/shortcuts/alarms-feed.ics'
    );
    expect(bundle.shortcuts.map((s) => s.key)).toEqual([
      'alarm_sync',
      'wake_challenge',
      'focus_desk',
      'exam_room',
      'streak_group',
    ]);

    expect(parseUrlLaunchParams('?action=start-exam').isStartExam).toBe(true);
    expect(parseUrlLaunchParams('?action=start-focus').isStartFocus).toBe(true);
    expect(parseUrlLaunchParams('?action=open-group').isOpenGroup).toBe(true);
    expect(parseUrlLaunchParams('?action=open-cafe').isOpenCafe).toBe(true);
    expect(parseUrlLaunchParams('?action=start-challenge&alarmId=a1').isStartChallenge).toBe(true);

    const triggered: string[] = [];
    const { container } = render(
      <ShortcutHubCard
        env={{ isIos: true, isAndroid: false, isDesktop: false, isHomeScreen: true }}
        userId="usr_demo"
        onTriggerQuickAction={(act) => triggered.push(act)}
      />
    );
    expect(container.textContent).toContain('Tất cả phím tắt');
    expect(container.textContent).toContain('Đồng bộ lịch chuông');
    fireEvent.click(screen.getByText('Vào phòng thi'));
    expect(triggered).toContain('start-exam');
  });

  it('enforces automatic exam reading guard without manual reasoning text input', async () => {
    vi.spyOn(apiModule.iosApi, 'fetchCafeNpcs').mockResolvedValue([]);
    vi.spyOn(apiModule.iosApi, 'fetchSubjectLearningProfile').mockResolvedValue({
      masteryPercent: 60,
      attemptsCount: 5,
      correctCount: 3,
      weakTopics: [],
      strongTopics: [],
    });
    vi.spyOn(apiModule.iosApi, 'generateAiPracticeExam').mockResolvedValue({
      questions: [
        {
          id: 'q_auto_1',
          subject: 'TOAN',
          grade: 'Lớp 12',
          topic: 'ham_so',
          topicTitleVi: 'Cực trị hàm số',
          questionFormat: 'MULTIPLE_CHOICE',
          stem: 'Tìm điểm cực đại của hàm số $y = -x^{2} + 4x$.',
          options: ['x = 2', 'x = -2', 'x = 0', 'x = 4'],
        },
      ],
    });

    const { container } = render(
      <AiPracticeAndTutorScreen
        user={{
          userId: 'u1',
          uid: 'u1',
          email: 'hs@mindclock.online',
          alias: 'Minh An',
          gradeBand: 'Lớp 12',
          selectedSubjects: ['TOAN'],
          coins: 50,
          streakShields: 1,
        }}
        initialTimedExam
        onRefreshHub={async () => undefined}
      />
    );

    fireEvent.click(screen.getByText('Bắt đầu làm đề'));
    await waitFor(() => {
      expect(screen.getByTestId('exam-auto-reading-guard')).toBeTruthy();
    });

    // Zero manual reasoning input boxes on UI
    expect(container.textContent).not.toContain('Chốt chống khoanh vội');
    expect(
      container.querySelector('input[placeholder*="công thức đạo hàm"]')
    ).toBeNull();
  });
});
