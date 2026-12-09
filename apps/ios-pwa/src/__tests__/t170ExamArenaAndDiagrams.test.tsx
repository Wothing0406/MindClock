import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { describe, expect, it, vi } from 'vitest';
import { AiPracticeAndTutorScreen } from '../components/AiPracticeAndTutorScreen';
import { MathText } from '../components/MathText';
import { QuestionDiagramCard } from '../components/QuestionDiagramCard';
import { iosApi } from '../lib/apiClient';
import { ChallengeQuestion, StudentUser } from '../types';

const mockUser: StudentUser = {
  userId: 'u_t170',
  uid: 'u_t170',
  email: 'quang@mindclock.online',
  alias: 'Quang 12A1',
  gradeBand: 'Lớp 12',
  selectedSubjects: ['TOAN'],
  coins: 120,
  streakShields: 1,
};

describe('T170 — Fullscreen Exam Burn Arena, Verified Diagrams & Clean Math Steps', () => {
  it('never renders Oxyz diagram on a cylinder-cone or non-diagram question, and renders cylinder_cone / real Oxyz accurately', () => {
    const nonGeometryWithOxyzTopic: ChallengeQuestion = {
      questionId: 'q_no_diag',
      subjectCode: 'TOAN',
      subjectLabelVi: 'Toán',
      gradeBand: 'Lớp 12',
      topicTitleVi: 'Vectơ và hệ trục tọa độ trong không gian Oxyz',
      questionFormat: 'multiple_choice',
      formatLabelVi: 'Chọn 1 đáp án',
      prompt: 'Một nhà máy có hai dây chuyền sản xuất mặt phẳng kính với tỷ lệ lỗi 2% và 5%. Tính xác suất gặp sản phẩm lỗi.',
      diagramSpec: {
        kind: 'space_oxyz',
        titleVi: 'Minh họa Oxyz cũ đoán mò',
      },
    };
    const { container: cEmpty } = render(<QuestionDiagramCard question={nonGeometryWithOxyzTopic} />);
    expect(cEmpty.firstChild).toBeNull();

    const tankWithBogusLegacyOxyzSpec: ChallengeQuestion = {
      ...nonGeometryWithOxyzTopic,
      questionId: 'q_tank_legacy_repair',
      prompt: 'Một bồn chứa nước gồm phần hình trụ bán kính r, chiều cao h và phần hình nón có mặt đáy chung.',
      diagramSpec: {
        kind: 'space_oxyz',
        titleVi: 'Minh họa Oxyz cũ đoán mò',
      },
    };
    const { container: cRepaired } = render(<QuestionDiagramCard question={tankWithBogusLegacyOxyzSpec} />);
    expect(cRepaired.querySelector('[data-diagram-kind="cylinder_cone"]')).not.toBeNull();
    expect(cRepaired.querySelector('[data-diagram-kind="space_oxyz"]')).toBeNull();

    const tankQuestion: ChallengeQuestion = {
      ...nonGeometryWithOxyzTopic,
      questionId: 'q_tank_real',
      diagramSpec: {
        kind: 'cylinder_cone',
        titleVi: 'Mô hình bồn chứa trụ – nón ghép (120π m²)',
        params: {
          hasCylinder: true,
          hasCone: true,
          radiusLabel: 'r',
          cylinderHeightLabel: 'h',
          coneHeightLabel: 'r',
          constraintLabel: '120π m²',
        },
      },
    };
    const { container: cTank } = render(<QuestionDiagramCard question={tankQuestion} />);
    expect(cTank.querySelector('[data-diagram-kind="cylinder_cone"]')).not.toBeNull();
    expect(cTank.querySelectorAll('[data-diagram-latex-pin="true"] .katex').length).toBeGreaterThanOrEqual(3);
    expect(cTank.textContent).toContain('120');
    expect(cTank.textContent).not.toContain('M(x; y; z)');

    const rationalGraphQuestion: ChallengeQuestion = {
      ...nonGeometryWithOxyzTopic,
      questionId: 'q_rat_graph',
      prompt: 'Đồ thị hàm số y = (2x + 3)/(x - 1) có hai đường tiệm cận đứng và ngang là:',
      diagramSpec: null,
    };
    const { container: cGraph } = render(<QuestionDiagramCard question={rationalGraphQuestion} />);
    expect(cGraph.querySelector('[data-diagram-kind="function_graph"]')).not.toBeNull();
    expect(cGraph.querySelectorAll('[data-diagram-latex-pin="true"] .katex').length).toBeGreaterThanOrEqual(4);

    const realOxyzQuestion: ChallengeQuestion = {
      ...nonGeometryWithOxyzTopic,
      questionId: 'q_oxyz_real',
      diagramSpec: {
        kind: 'space_oxyz',
        titleVi: 'Hệ trục Oxyz · M(1; 2; 3)',
        params: {
          points: [
            { name: 'M', x: 1, y: 2, z: 3, label: 'M(1; 2; 3)' },
            { name: 'A', x: 2, y: 1, z: 5, label: 'A(2; 1; 5)' },
          ],
        },
      },
    };
    const { container: cOxyz } = render(<QuestionDiagramCard question={realOxyzQuestion} />);
    expect(cOxyz.querySelector('[data-diagram-kind="space_oxyz"]')).not.toBeNull();
    expect(cOxyz.querySelectorAll('[data-diagram-latex-pin="true"] .katex').length).toBeGreaterThanOrEqual(6);
    const compactOxyzText = (cOxyz.textContent || '').replace(/\s+/g, '');
    expect(compactOxyzText).toContain('M(1;2;3)');
    expect(compactOxyzText).toContain('A(2;1;5)');
  });

  it('formats Vietnamese subscripts V_trụ, (1/3)πR² and multi-line steps cleanly with KaTeX and <br/>', () => {
    const { container } = render(
      <MathText text={'Bước 1: Ta có V_trụ = πR²h và V_nón = (1/3)πR²h.\nBước 2: Giải ra r = 4.'} />
    );
    expect(container.querySelectorAll('.katex').length).toBeGreaterThanOrEqual(3);
    expect(container.querySelectorAll('br').length).toBe(1);
    expect(container.textContent).not.toContain('.,Bước 2');
  });

  it('enters a dedicated fullscreen exam & focus burn arena hiding setup tabs and enforcing <= 4 words per button', async () => {
    vi.spyOn(iosApi, 'fetchCafeNpcs').mockResolvedValue([]);
    vi.spyOn(iosApi, 'fetchSubjectLearningProfile').mockResolvedValue({
      masteryPercent: 62,
      attemptsCount: 4,
      correctCount: 3,
      weakTopics: [],
      strongTopics: [],
    });
    vi.spyOn(iosApi, 'generateAiPracticeExam').mockResolvedValue({
      questions: [
        {
          id: 'q1_tank',
          subject: 'TOAN',
          grade: 'Lớp 12',
          topic: 'ung_dung_dao_ham_toi_uu',
          topicTitleVi: 'Tối ưu kích thước bể chứa',
          questionFormat: 'MULTIPLE_CHOICE',
          stem: 'Để bể chứa hình trụ không nắp diện tích 48π m² đạt thể tích lớn nhất, bán kính r bằng:',
          options: ['4 m', '8 m', '2 m', '5 m'],
          correctIndex: 0,
          diagramSpec: {
            kind: 'cylinder_cone',
            titleVi: 'Bể trụ tròn xoay (S = 48π m²)',
            params: {
              hasCylinder: true,
              hasCone: false,
              radiusLabel: 'r',
              cylinderHeightLabel: 'h',
              constraintLabel: 'S = 48π m²',
            },
          },
          solution: {
            stepByStepSolutionVi: 'Bước 1: S = πr² + 2πrh = 48π.\nBước 2: V\'(r) = 0 ⇔ r = 4 m.',
            correctAnswerVi: 'A. 4 m',
            keyFormulaVi: 'V = πr²h',
          },
        },
      ],
    });

    render(
      <div className="modal-sheet">
        <AiPracticeAndTutorScreen user={mockUser} onRefreshHub={async () => undefined} />
      </div>
    );

    fireEvent.click(screen.getByRole('button', { name: 'Bắt đầu làm đề' }));

    await waitFor(() => {
      expect(screen.getByTestId('exam-arena-fullscreen')).toBeTruthy();
    });

    // Portal MUST attach directly to document.body (outside .modal-sheet transform container!)
    const arenaEl = screen.getByTestId('exam-arena-fullscreen');
    expect(arenaEl.parentElement).toBe(document.body);

    // Setup header & subject tabs MUST NOT be rendered while inside the fullscreen exam arena
    expect(screen.queryByText('Trợ giảng từng bước')).toBeNull();
    expect(screen.queryByText('Chọn môn học')).toBeNull();
    expect(screen.getByTestId('exam-pressure-clock')).toBeTruthy();
    expect(screen.getByTestId('exam-focus-burn-meter')).toBeTruthy();
    expect(arenaEl.querySelector('[data-diagram-kind="cylinder_cone"]')).not.toBeNull();
    expect(arenaEl.querySelectorAll('[data-diagram-latex-pin="true"] .katex').length).toBeGreaterThanOrEqual(3);

    // Every button inside the fullscreen exam room must be <= 4 words
    const buttons = Array.from(arenaEl.querySelectorAll('.btn, .segmented-btn'));
    for (const btn of buttons) {
      const words = (btn.textContent || '')
        .trim()
        .split(/\s+/)
        .filter(Boolean);
      expect(words.length).toBeLessThanOrEqual(4);
    }
  });

  it('passes pacingScope=hk1, grades immediately with Chấm câu này in Luyện từng câu, and splits .,Bước 2 into separate lines', async () => {
    vi.spyOn(iosApi, 'fetchCafeNpcs').mockResolvedValue([]);
    vi.spyOn(iosApi, 'fetchSubjectLearningProfile').mockResolvedValue({
      masteryPercent: 70,
      attemptsCount: 6,
      correctCount: 4,
      weakTopics: [],
      strongTopics: [],
    });
    const genSpy = vi.spyOn(iosApi, 'generateAiPracticeExam').mockResolvedValue({
      questions: [
        {
          id: 'q_step_grade',
          subject: 'TOAN',
          grade: 'Lớp 12',
          topic: 'ung_dung_dao_ham',
          topicTitleVi: 'Ứng dụng đạo hàm',
          questionFormat: 'MULTIPLE_CHOICE',
          stem: 'Cho bồn chứa có tổng chiều cao 6 m. Thể tích đạt cực đại khi chiều cao trụ h bằng:',
          options: ['4 m', '2 m', '3 m', '5 m'],
          correctIndex: 0,
          solution: {
            stepByStepSolutionVi:
              'Bước 1: Lập biểu thức V(h) = πR²h + (1/3)πR²(6 - h).,Bước 2: Tính đạo hàm V\'(h) trên khoảng (0; 6).,Bước 3: Giải V\'(h) = 0 được h = 4.',
            correctAnswerVi: 'A. 4 m',
            keyFormulaVi: 'V\'(h) = 0',
          },
        },
      ],
    });
    vi.spyOn(iosApi, 'gradeAiPracticeExam').mockResolvedValue({
      totalQuestions: 1,
      correctCount: 0,
      wrongCount: 1,
      scaledTenPointScore: 0,
      reviews: [
        {
          questionId: 'q_step_grade',
          isCorrect: false,
          earnedPoints: 0,
          maxPoints: 0.25,
          studentAnswerDisplayVi: 'B. 2 m',
          correctAnswerDisplayVi: 'A. 4 m',
          whereWentWrongVi: 'Nhầm hệ số 1/3 của phần hình nón.',
          stepLines: [
            'Bước 1: Lập biểu thức V(h) = πR²h + (1/3)πR²(6 - h).',
            'Bước 2: Tính đạo hàm V\'(h) trên khoảng (0; 6).',
            'Bước 3: Giải V\'(h) = 0 được h = 4.',
          ],
          explanationVi:
            'Bước 1: Lập biểu thức V(h) = πR²h + (1/3)πR²(6 - h).\nBước 2: Tính đạo hàm V\'(h) trên khoảng (0; 6).\nBước 3: Giải V\'(h) = 0 được h = 4.',
        },
      ],
    });
    vi.spyOn(iosApi, 'recordLearningAttempt').mockResolvedValue({
      ok: true,
    } as never);

    render(<AiPracticeAndTutorScreen user={mockUser} onRefreshHub={async () => undefined} />);

    // Default mode is Luyện từng câu (timedExam: false); select Học kì 1 and start
    fireEvent.click(screen.getByTestId('pacing-scope-hk1'));
    fireEvent.click(screen.getByRole('button', { name: 'Bắt đầu làm đề' }));

    await waitFor(() => {
      expect(genSpy).toHaveBeenCalledWith(
        expect.objectContaining({ pacingScope: 'hk1', timedExam: false })
      );
      expect(screen.getByTestId('exam-arena-fullscreen')).toBeTruthy();
    });

    fireEvent.click(screen.getByText('2 m'));
    const gradeBtn = screen.getByTestId('grade-current-question-btn');
    expect((gradeBtn.textContent || '').trim()).toBe('Chấm câu này');
    fireEvent.click(gradeBtn);

    await waitFor(() => {
      expect(screen.getByTestId('single-question-grade-card')).toBeTruthy();
    });
    const stepList = screen.getByTestId('step-explanation-list');
    expect(stepList.children.length).toBe(3);
    expect(stepList.textContent).not.toContain('.,Bước 2');
  });
});
