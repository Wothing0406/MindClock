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

  it('renders pv_diagram, heating_curve, magnetic_loop & electrochem_cell with real numbers', () => {
    const pv = render(
      <QuestionDiagramCard
        question={{
          questionId: 'q_pv',
          subjectCode: 'VAT_LY',
          subjectLabelVi: 'Vật lí',
          gradeBand: 'Lớp 12',
          topicTitleVi: 'Khí lí tưởng',
          questionFormat: 'multiple_choice',
          formatLabelVi: 'Trắc nghiệm',
          prompt: 'Nén đẳng nhiệt lượng khí từ 6 L xuống còn 2 L. Áp suất ban đầu 1 atm, áp suất sau p₂ bằng:',
          options: ['3 atm', '1 atm', '2 atm', '4 atm'],
        }}
      />
    );
    expect(pv.container.querySelector('[data-diagram-kind="pv_diagram"]')).not.toBeNull();
    expect(pv.container.textContent).toContain('p₂ = ?');

    const hc = render(
      <QuestionDiagramCard
        question={{
          questionId: 'q_hc',
          subjectCode: 'VAT_LY',
          subjectLabelVi: 'Vật lí',
          gradeBand: 'Lớp 12',
          topicTitleVi: 'Vật lí nhiệt',
          questionFormat: 'multiple_choice',
          formatLabelVi: 'Trắc nghiệm',
          prompt: 'Đun nóng 2 kg nước từ 25°C lên 100°C rồi hóa hơi hoàn toàn ở 100°C.',
          options: ['630 kJ', '420 kJ', '315 kJ', '840 kJ'],
        }}
      />
    );
    expect(hc.container.querySelector('[data-diagram-kind="heating_curve"]')).not.toBeNull();
    expect(hc.container.textContent).toContain('25°C');
    expect(hc.container.textContent).toContain('m = 2 kg');

    const ml = render(
      <QuestionDiagramCard
        question={{
          questionId: 'q_ml',
          subjectCode: 'VAT_LY',
          subjectLabelVi: 'Vật lí',
          gradeBand: 'Lớp 12',
          topicTitleVi: 'Từ trường',
          questionFormat: 'multiple_choice',
          formatLabelVi: 'Trắc nghiệm',
          prompt: 'Khung dây phẳng S = 0,04 m² trong từ trường đều B = 0,5 T hợp với mặt phẳng khung góc 30°. Từ thông bằng:',
          options: ['0,01 Wb', '0,02 Wb', '0,017 Wb', '0,04 Wb'],
        }}
      />
    );
    expect(ml.container.querySelector('[data-diagram-kind="magnetic_loop"]')).not.toBeNull();
    expect(ml.container.textContent).toContain('α=60°');

    const ec = render(
      <QuestionDiagramCard
        question={{
          questionId: 'q_ec',
          subjectCode: 'HOA_HOC',
          subjectLabelVi: 'Hóa học',
          gradeBand: 'Lớp 12',
          topicTitleVi: 'Pin điện hóa',
          questionFormat: 'multiple_choice',
          formatLabelVi: 'Trắc nghiệm',
          prompt: 'Cho E°(Cu²⁺/Cu) = +0,34 V và E°(Zn²⁺/Zn) = −0,76 V. Suất điện động chuẩn của pin điện hóa bằng:',
          options: ['1,10 V', '0,42 V', '-1,10 V', '-0,42 V'],
        }}
      />
    );
    expect(ec.container.querySelector('[data-diagram-kind="electrochem_cell"]')).not.toBeNull();
    expect(ec.container.textContent).toContain('E°pin=?');
    expect(ec.container.textContent).toContain('Zn (−)');
    expect(ec.container.textContent).toContain('Cu (+)');
  });
});
