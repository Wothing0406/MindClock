import { render } from '@testing-library/react';
import { describe, expect, it } from 'vitest';
import { QuestionDiagramCard } from '../components/QuestionDiagramCard';
import { ChallengeQuestion } from '../types';

function makeQ(overrides: Partial<ChallengeQuestion>): ChallengeQuestion {
  return {
    questionId: 'q_t221',
    subjectCode: 'TOAN',
    subjectLabelVi: 'Toán',
    gradeBand: 'Lớp 12',
    topicTitleVi: 'Chuyên đề kiểm thử',
    questionFormat: 'multiple_choice',
    formatLabelVi: 'Chọn 1 đáp án',
    prompt: '',
    options: ['A', 'B', 'C', 'D'],
    ...overrides,
  };
}

describe('T221 S2-DIAGRAMS-STRICT: 29+ strict diagram scenarios (Web)', () => {
  it('blocks wrong-subject explicit diagramSpec & wrong-subject inference', () => {
    const cases: ChallengeQuestion[] = [
      // 1. HOA_HOC explicit heating_curve
      makeQ({
        subjectCode: 'HOA_HOC',
        prompt: 'Đun nóng tristearin với NaOH.',
        diagramSpec: { kind: 'heating_curve', params: { tStart: 20, tEnd: 100 } },
      }),
      // 2. HOA_HOC explicit pv_diagram
      makeQ({
        subjectCode: 'HOA_HOC',
        prompt: 'Nén đẳng nhiệt khí NH3 từ 4 L xuống 2 L.',
        diagramSpec: { kind: 'pv_diagram', params: { process: 'isothermal', p1: 1, v1: 4, v2: 2 } },
      }),
      // 3. HOA_HOC explicit magnetic_loop
      makeQ({
        subjectCode: 'HOA_HOC',
        prompt: 'Phản ứng oxi hóa khử.',
        diagramSpec: { kind: 'magnetic_loop', params: { bVal: 0.5, sVal: 0.04, alphaDeg: 60 } },
      }),
      // 4. HOA_HOC "bồn hóa chất hình trụ" must NOT render cylinder_cone
      makeQ({
        subjectCode: 'HOA_HOC',
        prompt: 'Một bồn hóa chất hình trụ có bán kính đáy r = 2 m dùng chứa dung dịch NaOH 1 M.',
      }),
      // 5. HOA_HOC explicit three_phase_circuit
      makeQ({
        subjectCode: 'HOA_HOC',
        prompt: 'Tính số mol H2SO4.',
        diagramSpec: { kind: 'three_phase_circuit', params: { connection: 'star' } },
      }),
      // 6. CONG_NGHE_CN explicit ph_scale_bar
      makeQ({
        subjectCode: 'CONG_NGHE_CN',
        prompt: 'An toàn điện gia đình.',
        diagramSpec: { kind: 'ph_scale_bar', params: { phValue: 4.2 } },
      }),
      // 7. CONG_NGHE_CN prompt mentioning pH đất
      makeQ({
        subjectCode: 'CONG_NGHE_CN',
        prompt: 'Đất trồng lúa có pH = 4,2 bị chua nặng.',
      }),
      // 8. CONG_NGHE_NN explicit three_phase_circuit
      makeQ({
        subjectCode: 'CONG_NGHE_NN',
        prompt: 'Quy trình bón vôi.',
        diagramSpec: { kind: 'three_phase_circuit', params: { connection: 'delta' } },
      }),
      // 9. CONG_NGHE_NN prompt mentioning 3 pha
      makeQ({
        subjectCode: 'CONG_NGHE_NN',
        prompt: 'Mạch điện 3 pha nối sao có điện áp dây Ud = 380 V.',
      }),
      // 10. TOAN explicit heating_curve
      makeQ({
        subjectCode: 'TOAN',
        prompt: 'Tính tích phân.',
        diagramSpec: { kind: 'heating_curve', params: { tStart: 20, tEnd: 100 } },
      }),
      // 11. VAT_LY explicit space_pyramid
      makeQ({
        subjectCode: 'VAT_LY',
        prompt: 'Cho hình chóp S.ABCD.',
        diagramSpec: { kind: 'space_pyramid', params: { apex: 'S', baseVertices: ['A', 'B', 'C', 'D'] } },
      }),
      // 12. SINH_HOC explicit cylinder_cone
      makeQ({
        subjectCode: 'SINH_HOC',
        prompt: 'Tế bào hình trụ có đường kính 2 μm.',
      }),
      // 13. Unknown diagram kind must return null
      makeQ({
        subjectCode: 'TOAN',
        prompt: 'Câu hỏi kiểm tra.',
        diagramSpec: { kind: 'unknown_bogus_kind', params: { foo: 1 } },
      }),
    ];

    for (const q of cases) {
      const { container } = render(<QuestionDiagramCard question={q} />);
      expect(container.firstChild, `Expected null for ${q.subjectCode}: ${q.prompt}`).toBeNull();
    }
  });

  it('defaults needs_image to false for pure text/algebra/concept questions', () => {
    const plainCases: ChallengeQuestion[] = [
      // 14. Pure exponential equation
      makeQ({ subjectCode: 'TOAN', prompt: 'Giải phương trình 2^x = 8.' }),
      // 15. Pure trig derivative
      makeQ({ subjectCode: 'TOAN', prompt: 'Tính đạo hàm của hàm số y = sin(2x).' }),
      // 16. Pure log equation
      makeQ({ subjectCode: 'TOAN', prompt: 'Tìm nghiệm của phương trình log_2(x - 1) = 3.' }),
      // 17. Oxyz topic without coordinates
      makeQ({ subjectCode: 'TOAN', prompt: 'Trong không gian Oxyz, vectơ pháp tuyến là gì?' }),
      // 18. CONG_NGHE_CN basic electronics without 3-phase
      makeQ({ subjectCode: 'CONG_NGHE_CN', prompt: 'Diode bán dẫn thuộc nhóm linh kiện điện tử cơ bản nào?' }),
      // 19. CONG_NGHE_CN electrical safety without 3-phase
      makeQ({ subjectCode: 'CONG_NGHE_CN', prompt: 'Biện pháp đảm bảo an toàn điện trong gia đình là gì?' }),
      // 20. Literature plain reading
      makeQ({ subjectCode: 'NGU_VAN', prompt: 'Nêu biện pháp tu từ trong đoạn thơ trên.' }),
      // 21. English grammar
      makeQ({ subjectCode: 'TIENG_ANH', prompt: 'Choose the correct form: She ___ to school every day.' }),
      // 22. History plain event
      makeQ({ subjectCode: 'LICH_SU', prompt: 'Chiến dịch Điện Biên Phủ diễn ra năm nào?' }),
      // 23. VAT_LY heating keyword with no temperature values -> no fake chart
      makeQ({ subjectCode: 'VAT_LY', prompt: 'Nhiệt dung riêng của nước có đơn vị là gì?' }),
      // 24. VAT_LY magnetic flux with no numeric B, S, or angle -> no fake values
      makeQ({ subjectCode: 'VAT_LY', prompt: 'Từ thông qua khung dây kín được tính theo công thức nào?' }),
      // 25. Incomplete rational function_graph explicit spec -> returns null (no fake a=2,b=1)
      makeQ({
        subjectCode: 'TOAN',
        prompt: 'Quan sát đồ thị hàm số.',
        diagramSpec: { kind: 'function_graph', params: { graphType: 'rational' } },
      }),
    ];

    for (const q of plainCases) {
      const { container } = render(<QuestionDiagramCard question={q} />);
      expect(container.firstChild, `Expected null for ${q.subjectCode}: ${q.prompt}`).toBeNull();
    }
  });

  it('parses exact fraction coeffs (\\frac{1}{3}x^3 - x^2 + 2) and honors aSign < 0 on variation_table', () => {
    // 26. y = \frac{1}{3}x^3 - x^2 + 2 -> y' = x^2 - 2x = 0 -> x1 = 0, x2 = 2
    const fracQ = makeQ({
      subjectCode: 'TOAN',
      prompt: 'Lập bảng biến thiên của hàm số $y = \\frac{1}{3}x^3 - x^2 + 2$.',
    });
    const r1 = render(<QuestionDiagramCard question={fracQ} />);
    const vt1 = r1.container.querySelector('[data-diagram-kind="variation_table"]');
    expect(vt1).not.toBeNull();
    expect(vt1?.getAttribute('data-a-sign')).toBe('1');
    const txt1 = (r1.container.textContent || '').replace(/\s+/g, '');
    expect(txt1).toContain('0');
    expect(txt1).toContain('2');
    expect(txt1).toContain('0.67');

    // 27. aSign < 0 must render - | 0 | + | 0 | -
    const negQ = makeQ({
      subjectCode: 'TOAN',
      prompt: 'Lập bảng biến thiên của hàm số $y = -x^3 + 3x^2 - 1$.',
    });
    const r2 = render(<QuestionDiagramCard question={negQ} />);
    const vt2 = r2.container.querySelector('[data-diagram-kind="variation_table"]');
    expect(vt2).not.toBeNull();
    expect(vt2?.getAttribute('data-a-sign')).toBe('-1');
    const pinTexts = Array.from(r2.container.querySelectorAll('[data-diagram-latex-pin="true"]')).map((el) =>
      (el.textContent || '').replace(/\s+/g, '')
    );
    // Notice KaTeX renders each token in both mathml & html, so check rendered sign pin nodes strictly at positions 7..11 (y' row).
    // Row pins order: [x, y', y, -inf, x1, x2, +inf, s1, 0, s2, 0, s3, ...]
    const normSign = (raw: string) => {
      if (raw.startsWith('−') || raw.startsWith('-')) return '-';
      if (raw.startsWith('+')) return '+';
      if (raw.startsWith('0')) return '0';
      return raw;
    };
    expect(pinTexts[1]).toMatch(/y['′]/);
    expect(pinTexts.slice(7, 12).map(normSign)).toEqual(['-', '0', '+', '0', '-']);

    // 28. Rational variation table with vertical asymptote
    const ratBbt = makeQ({
      subjectCode: 'TOAN',
      prompt: 'Xét tính đơn điệu và lập bảng biến thiên hàm số $y = \\frac{2x + 1}{x - 1}$.',
    });
    const r3 = render(<QuestionDiagramCard question={ratBbt} />);
    const vt3 = r3.container.querySelector('[data-diagram-kind="variation_table"]');
    expect(vt3).not.toBeNull();
    expect(vt3?.getAttribute('data-table-type')).toBe('rational');
    // ad - bc = 2*(-1) - 1*1 = -3 < 0
    expect(vt3?.getAttribute('data-a-sign')).toBe('-1');
  });

  it('fixes SB⊥(ABCD) altitude & strips trailing comma, and parses \\cos with initial phase φ', () => {
    // 29. SB ⊥ (ABCD), SB = 2a, AB = a.
    const pyrQ = makeQ({
      subjectCode: 'TOAN',
      prompt: 'Cho hình chóp S.ABCD có đáy là hình vuông cạnh AB = a, SB ⊥ (ABCD), SB = 2a,.',
    });
    const rPyr = render(<QuestionDiagramCard question={pyrQ} />);
    expect(rPyr.container.querySelector('[data-diagram-kind="space_pyramid"]')).not.toBeNull();
    const compactPyr = (rPyr.container.textContent || '').replace(/\s+/g, '');
    expect(compactPyr).toContain('SB=2a');
    expect(compactPyr).not.toContain('SB=2a,');
    expect(compactPyr).not.toContain('SA=2a');

    // 30. harmonic_wave with LaTeX \cos and non-zero initial phase φ = π/3
    const hwQ = makeQ({
      subjectCode: 'VAT_LY',
      prompt: 'Một vật dao động điều hòa có phương trình $x = 6\\cos(4\\pi t + \\frac{\\pi}{3})$ (cm).',
    });
    const rHw = render(<QuestionDiagramCard question={hwQ} />);
    const hwEl = rHw.container.querySelector('[data-diagram-kind="harmonic_wave"]');
    expect(hwEl).not.toBeNull();
    const phaseVal = Number(hwEl?.getAttribute('data-phase-rad'));
    expect(phaseVal).toBeCloseTo(Math.PI / 3, 2);
  });

  it('renders new strict diagrams: rlc_vector_diagram, dc_circuit, unparenthesized E°_Zn2+/Zn, three_phase_circuit & ph_scale_bar', () => {
    // 31. rlc_vector_diagram
    const rlcQ = makeQ({
      subjectCode: 'VAT_LY',
      prompt: 'Cho mạch RLC nối tiếp có R = 40 Ω, Z_L = 80 Ω, Z_C = 50 Ω. Tính tổng trở và độ lệch pha.',
    });
    const rRlc = render(<QuestionDiagramCard question={rlcQ} />);
    expect(rRlc.container.querySelector('[data-diagram-kind="rlc_vector_diagram"]')).not.toBeNull();
    expect((rRlc.container.textContent || '').replace(/\s+/g, '')).toContain('Z=50');

    // 32. dc_circuit
    const dcQ = makeQ({
      subjectCode: 'VAT_LY',
      prompt: 'Mạch điện một chiều gồm nguồn có suất điện động E = 12 V, điện trở trong r = 1 Ω mắc nối tiếp R_1 = 3 Ω, R_2 = 2 Ω.',
    });
    const rDc = render(<QuestionDiagramCard question={dcQ} />);
    expect(rDc.container.querySelector('[data-diagram-kind="dc_circuit"]')).not.toBeNull();
    expect((rDc.container.textContent || '').replace(/\s+/g, '')).toContain('12');

    // 33. Unparenthesized electrochem_cell: E°_Zn2+/Zn = -0,76 V
    const ecQ = makeQ({
      subjectCode: 'HOA_HOC',
      prompt: 'Pin điện hóa tạo bởi hai điện cực chuẩn E°_Zn2+/Zn = -0,76 V và E°_Cu2+/Cu = +0,34 V. Tính suất điện động chuẩn.',
    });
    const rEc = render(<QuestionDiagramCard question={ecQ} />);
    expect(rEc.container.querySelector('[data-diagram-kind="electrochem_cell"]')).not.toBeNull();
    expect(rEc.container.textContent).toContain('Zn (−)');
    expect(rEc.container.textContent).toContain('Cu (+)');

    // 34. HOA_HOC ph_scale_bar (double-dollar wrapping bug fixed)
    const phChem = makeQ({
      subjectCode: 'HOA_HOC',
      prompt: 'Dung dịch axit HCl có pH = 2,5. Xác định môi trường.',
    });
    const rPh = render(<QuestionDiagramCard question={phChem} />);
    expect(rPh.container.querySelector('[data-diagram-kind="ph_scale_bar"]')).not.toBeNull();
    expect(rPh.container.textContent).toContain('Chua');
    expect(rPh.container.textContent).not.toContain('$$');

    // 35. No fake m = 1 kg when heating_curve prompt omits mass
    const hcNoMass = makeQ({
      subjectCode: 'VAT_LY',
      prompt: 'Đun nóng một lượng ethanol từ 20°C đến 78°C rồi hóa hơi hoàn toàn ở 78°C.',
    });
    const rHc = render(<QuestionDiagramCard question={hcNoMass} />);
    expect(rHc.container.querySelector('[data-diagram-kind="heating_curve"]')).not.toBeNull();
    expect(rHc.container.textContent).toContain('78°C');
    expect(rHc.container.textContent).not.toContain('m = 1 kg');

    // 36. No technical jargon in any diagram aria-label
    for (const el of [rRlc.container, rDc.container, rEc.container, rPh.container, rHc.container]) {
      const lbl = el.querySelector('[aria-label]')?.getAttribute('aria-label') || '';
      expect(lbl).not.toMatch(/LaTeX|JSON|LLM|RAG|Mock|Fallback|Schema/i);
    }
  });
});
