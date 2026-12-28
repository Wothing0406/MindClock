import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { QuestionDiagramCard } from '../components/QuestionDiagramCard';
import { WakeChallengeScreen } from '../components/WakeChallengeScreen';
import { iosApi } from '../lib/apiClient';
import { repairCorruptedLatex, splitIntoMathSegments } from '../lib/mathChemFormatter';
import { gradeQuestionLocally } from '../lib/offlineStore';
import { ChallengeQuestion } from '../types';

describe('T218: Diagram subject lock, LaTeX repair, non-leaking TF4 & direct desk entry', () => {
  beforeEach(() => {
    window.localStorage.clear();
    vi.restoreAllMocks();
  });

  it('AC-1: never renders Physics heating_curve on a Chemistry tristearin saponification question', () => {
    const chemQ: ChallengeQuestion = {
      questionId: 'q_chem_tristearin',
      subjectCode: 'HOA_HOC',
      subjectLabelVi: 'Hóa học',
      gradeBand: 'Lớp 12',
      topicTitleVi: 'Ester – Lipid, Xà phòng & Chất giặt rửa',
      questionFormat: 'true_false',
      formatLabelVi: 'Chọn Đúng hoặc Sai cho từng ý',
      prompt:
        'Quy trình bao gồm việc đun nóng chất béo với dung dịch NaOH vừa đủ, sau đó tách muối sodium stearate. Giả sử cơ sở sử dụng 17,8 kg tristearin ((C17H35COO)3C3H5) và hiệu suất 85%.',
      statements: [
        { key: 'a', textVi: 'Tristearin là chất béo no, tồn tại ở trạng thái rắn.' },
        { key: 'b', textVi: 'Khối lượng NaOH lý thuyết là 2,4 kg.' },
        { key: 'c', textVi: 'Khối lượng glycerol thu được là 1,564 kg.' },
        { key: 'd', textVi: 'Thay bằng KOH thu được 16,422 kg muối.' },
      ],
    };

    const { container } = render(<QuestionDiagramCard question={chemQ} />);
    expect(container.querySelector('[data-diagram-kind="heating_curve"]')).toBeNull();
    expect(container.textContent).not.toContain('mcΔT');
  });

  it('AC-2: repairs backslash-stripped & control-char corrupted LaTeX (\\f->rac, \\t->ext/imes)', () => {
    const brokenFromDb =
      'Bước 1: $n =\nrac{17,8}{890} = 0,02 ext{ kmol}$. Bước 2: $m_{ext{NaOH}} = 0,06imes40 = 2,4ext{kg}$.';
    const repaired = repairCorruptedLatex(brokenFromDb);
    expect(repaired).toContain('\\frac{17,8}{890}');
    expect(repaired).toContain('\\text{ kmol}');
    expect(repaired).toContain('\\text{NaOH}');
    expect(repaired).toContain('\\times ');
    expect(repaired).not.toMatch(/\brac\{/);
    expect(repaired).not.toMatch(/\bext\{/);

    const segs = splitIntoMathSegments(brokenFromDb);
    expect(segs.some((s) => s.kind === 'math' && s.content.includes('\\frac{17,8}{890}'))).toBe(true);
  });

  it('AC-3: TF4 wrong submission never leaks which letter a/b/c/d is wrong', () => {
    const tfQ: ChallengeQuestion = {
      questionId: 'q_tf_check',
      subjectCode: 'HOA_HOC',
      subjectLabelVi: 'Hóa học',
      gradeBand: 'Lớp 12',
      topicTitleVi: 'Ester',
      questionFormat: 'true_false',
      formatLabelVi: 'Chọn Đúng hoặc Sai cho từng ý',
      prompt: 'Xét các phát biểu sau:',
      statements: [
        { key: 'a', textVi: 'Ý a', isTrue: true },
        { key: 'b', textVi: 'Ý b', isTrue: false },
        { key: 'c', textVi: 'Ý c', isTrue: true },
        { key: 'd', textVi: 'Ý d', isTrue: true },
      ],
    };
    const res = gradeQuestionLocally(tfQ, { trueFalseChoices: [true, true, true, true] });
    expect(res.isCorrect).toBe(false);
    expect(res.messageVi).toContain('3/4');
    expect(res.messageVi).not.toMatch(/ý\s*b/i);
  });

  it('AC-6: solving Chemistry wake challenge opens per-statement steps and Vào bàn học carries HOA_HOC', async () => {
    vi.spyOn(iosApi, 'fetchWakeChallenge').mockResolvedValue({
      alarmId: 'al_chem_21',
      localDate: '2026-12-28',
      question: {
        questionId: 'q_hoa_1',
        subjectCode: 'HOA_HOC',
        subjectLabelVi: 'Hóa học',
        gradeBand: 'Lớp 12',
        topicTitleVi: 'Xà phòng hóa',
        questionFormat: 'multiple_choice',
        formatLabelVi: 'Chọn 1 đáp án đúng',
        prompt: 'Thủy phân tristearin bằng NaOH thu được chất nào?',
        options: ['Glycerol', 'Ethanol', 'Methanol', 'Phenol'],
      },
      backupQuestions: [],
    });
    vi.spyOn(iosApi, 'submitChallenge').mockResolvedValue({
      isCorrect: true,
      completed: true,
      messageVi: 'Chính xác! Đã báo cho nhóm học biết bạn đã mở khóa ca học buổi tối.',
      explanationVi: 'a) Đúng — Chất béo no.\nb) Đúng — n(NaOH) = 0,06 kmol.',
      xpAwarded: 20,
      coinsAwarded: 30,
    });

    const onEnterDesk = vi.fn();
    render(
      <WakeChallengeScreen
        alarmId="al_chem_21"
        subjectCodeHint="HOA_HOC"
        skipOpeningScene={true}
        onEnterStudyDesk={onEnterDesk}
        onFinishedAndBack={() => undefined}
      />
    );

    await waitFor(() => {
      expect(screen.getByText('Glycerol')).toBeTruthy();
    });

    fireEvent.click(screen.getByText('Glycerol'));
    fireEvent.click(screen.getByRole('button', { name: 'Nộp đáp án' }));

    await waitFor(() => {
      expect(screen.getByRole('button', { name: 'Vào bàn học' })).toBeTruthy();
    });
    expect(screen.getByText(/buổi tối/)).toBeTruthy();
    expect(screen.getAllByTestId('step-explanation-line').length).toBe(2);

    fireEvent.click(screen.getByRole('button', { name: 'Vào bàn học' }));
    expect(onEnterDesk).toHaveBeenCalledWith('HOA_HOC');
  });
});
