import { render, screen } from '@testing-library/react';
import { describe, expect, it } from 'vitest';
import { QuestionDiagramCard } from '../components/QuestionDiagramCard';

describe('T187 — three_phase_circuit, ph_scale_bar & anti-spurious diagrams', () => {
  it('renders three_phase_circuit SVG for CONG_NGHE_CN star connection', () => {
    const { container } = render(
      <QuestionDiagramCard
        question={{
          questionId: 'q_cn_1',
          subjectCode: 'CONG_NGHE_CN',
          subjectLabelVi: 'Công nghệ (Công nghiệp)',
          gradeBand: 'Lớp 12',
          topicTitleVi: 'Mạch điện 3 pha',
          questionFormat: 'multiple_choice',
          formatLabelVi: 'Trắc nghiệm',
          prompt: 'Mạch điện 3 pha nối sao có điện áp dây Ud = 380 V.',
          options: ['220 V', '380 V', '110 V', '440 V'],
        }}
      />
    );
    expect(container.querySelector('[data-diagram-kind="three_phase_circuit"]')).not.toBeNull();
    expect(screen.getByLabelText('Sơ đồ mạch điện 3 pha')).toBeInTheDocument();
  });

  it('renders ph_scale_bar SVG for CONG_NGHE_NN pH = 4,2 soil question', () => {
    const { container } = render(
      <QuestionDiagramCard
        question={{
          questionId: 'q_nn_1',
          subjectCode: 'CONG_NGHE_NN',
          subjectLabelVi: 'Công nghệ (Nông nghiệp)',
          gradeBand: 'Lớp 12',
          topicTitleVi: 'Độ chua đất trồng',
          questionFormat: 'multiple_choice',
          formatLabelVi: 'Trắc nghiệm',
          prompt: 'Đất trồng lúa có pH = 4,2 bị chua nặng.',
          options: ['Bón vôi', 'Bón đạm', 'Tăng nước', 'Giảm lân'],
        }}
      />
    );
    expect(container.querySelector('[data-diagram-kind="ph_scale_bar"]')).not.toBeNull();
    expect(screen.getByText('Chua')).toBeInTheDocument();
  });

  it('hides diagram when question has no geometry/circuit/pH cues', () => {
    const { container } = render(
      <QuestionDiagramCard
        question={{
          questionId: 'q_plain',
          subjectCode: 'TOAN',
          subjectLabelVi: 'Toán',
          gradeBand: 'Lớp 12',
          topicTitleVi: 'Tính toán',
          questionFormat: 'multiple_choice',
          formatLabelVi: 'Trắc nghiệm',
          prompt: 'Tính 2 + 3 * 4.',
          options: ['14', '20', '12', '10'],
        }}
      />
    );
    expect(container.firstChild).toBeNull();
  });
});
