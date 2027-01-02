"""Kho câu hỏi biến thể đa dạng chuẩn GDPT 2018 / QĐ 764 cho 4 môn trọng điểm (`T221`):
- `CONG_NGHE_CN` (Công nghệ Công nghiệp — tuyệt đối KHÔNG trộn kiến thức nông nghiệp hay `ph_scale_bar`)
- `CONG_NGHE_NN` (Công nghệ Nông nghiệp — tuyệt đối KHÔNG trộn điện 3 pha hay `three_phase_circuit`)
- `HOA_HOC` (trải đều 6 chương GDPT 2018 lớp 12, tuân thủ IUPAC)
- `VAT_LY` (đủ 4 chương `vat_ly_nhiet`, `khi_ly_tuong`, `tu_truong_cam_ung`, `vat_ly_hat_nhan` + MCQ thật)

Mỗi mẫu có `archetypeKey` riêng biệt để cửa sổ chống lặp 30–50 câu Boss đạt `>= 25/30` (mục tiêu `30/30`).
"""

from __future__ import annotations

import random
from typing import Any


def _shuffle_options(
    rng: random.Random,
    options: list[str],
    diagnostics: list[str],
    correct_idx: int = 0,
) -> tuple[list[str], list[str], int]:
    paired = list(enumerate(zip(options, diagnostics)))
    rng.shuffle(paired)
    new_opts, new_diags, new_c = [], [], 0
    for pos, (oi, (o_s, d_s)) in enumerate(paired):
        new_opts.append(o_s)
        new_diags.append(d_s)
        if oi == correct_idx:
            new_c = pos
    return new_opts, new_diags, new_c


def _fmt_short(val: float | int) -> str:
    if isinstance(val, int) or float(val).is_integer():
        return str(int(round(val)))
    s = f'{val:.2f}'.rstrip('0').rstrip('.').replace('.', ',')
    return s


def _make_mcq(
    rng: random.Random,
    *,
    arch: str,
    topic: str,
    topic_vi: str,
    bp_badge: str,
    stem: str,
    opts: list[str],
    diags: list[str],
    core: str,
    steps: list[str],
    mistake: str,
    fix: str,
    formula: str,
    diagram_spec: dict[str, Any] | None = None,
) -> dict[str, Any]:
    s_opts, s_diags, c_i = _shuffle_options(rng, opts, diags, 0)
    eff_steps = list(steps)
    if len(eff_steps) < 2:
        eff_steps.append(f'Bước 2: Áp dụng quy tắc cốt lõi — {core} ({formula}).')
    out: dict[str, Any] = {
        'archetypeKey': arch,
        'topic': topic,
        'topicTitleVi': topic_vi,
        'sourceLabelVi': bp_badge,
        'questionFormat': 'MULTIPLE_CHOICE',
        'examPart': 1,
        'examPartLabelVi': 'Phần 1 · Chọn 1 đáp án',
        'contextPassageVi': '',
        'stem': stem,
        'options': s_opts,
        'correctIndex': c_i,
        'optionDiagnosticsVi': s_diags,
        'solution': {
            'coreMethodVi': core,
            'stepByStepVi': eff_steps,
            'commonMistakeVi': mistake,
            'howToFixVi': fix,
            'keyFormulaVi': formula,
        },
    }
    if diagram_spec is not None:
        out['diagramSpec'] = diagram_spec
    return out


def _make_sa(
    *,
    arch: str,
    topic: str,
    topic_vi: str,
    bp_badge: str,
    stem: str,
    canonical: str,
    rounding: str,
    core: str,
    steps: list[str],
    mistake: str,
    fix: str,
    formula: str,
    diagram_spec: dict[str, Any] | None = None,
) -> dict[str, Any]:
    eff_steps = list(steps)
    if len(eff_steps) < 2:
        eff_steps.append(f'Bước 2: Kết quả cuối cùng là {canonical} ({rounding}).')
    out: dict[str, Any] = {
        'archetypeKey': arch,
        'topic': topic,
        'topicTitleVi': topic_vi,
        'sourceLabelVi': bp_badge,
        'questionFormat': 'SHORT_ANSWER',
        'examPart': 3,
        'examPartLabelVi': 'Phần 3 · Điền đáp số',
        'contextPassageVi': '',
        'stem': stem,
        'shortAnswer': {
            'canonical': canonical,
            'acceptedVariants': list(dict.fromkeys([canonical, canonical.replace(',', '.')])),
            'maxChars': 4,
            'roundingRuleVi': rounding,
            'numericTrapsVi': {},
        },
        'solution': {
            'coreMethodVi': core,
            'stepByStepVi': eff_steps,
            'commonMistakeVi': mistake,
            'howToFixVi': fix,
            'keyFormulaVi': formula,
        },
    }
    if diagram_spec is not None:
        out['diagramSpec'] = diagram_spec
    return out


def _make_tf(
    *,
    arch: str,
    topic: str,
    topic_vi: str,
    bp_badge: str,
    stem: str,
    statements: list[dict[str, Any]],
    core: str,
    steps: list[str],
    mistake: str,
    fix: str,
    formula: str,
    diagram_spec: dict[str, Any] | None = None,
) -> dict[str, Any]:
    out: dict[str, Any] = {
        'archetypeKey': arch,
        'topic': topic,
        'topicTitleVi': topic_vi,
        'sourceLabelVi': bp_badge,
        'questionFormat': 'TRUE_FALSE',
        'examPart': 2,
        'examPartLabelVi': 'Phần 2 · Đúng / Sai 4 ý',
        'contextPassageVi': '',
        'stem': stem,
        'statements': statements,
        'solution': {
            'coreMethodVi': core,
            'stepByStepVi': steps,
            'commonMistakeVi': mistake,
            'howToFixVi': fix,
            'keyFormulaVi': formula,
        },
    }
    if diagram_spec is not None:
        out['diagramSpec'] = diagram_spec
    return out


def _pick_fresh(rng: random.Random, pool: list[str], used: set[str] | None, slot_index: int) -> str:
    used_s = used or set()
    avail = [a for a in pool if a not in used_s]
    cand = avail if avail else pool
    pick = cand[(slot_index + rng.randint(0, len(cand) - 1)) % len(cand)]
    if used is not None:
        used.add(pick)
    return pick


def build_expanded_cong_nghe_cn(
    rng: random.Random,
    *,
    q_format: str,
    bp_badge: str,
    slot_index: int,
    used_archetypes: set[str] | None,
) -> dict[str, Any] | None:
    if q_format == 'SHORT_ANSWER':
        pool = [
            'cncn_sa_power_3p', 'cncn_sa_resistor_series', 'cncn_sa_transformer_u2',
            'cncn_sa_solar_kwh', 'cncn_sa_fuse_current', 'cncn_sa_voltage_divider',
            'cncn_sa_motor_slip', 'cncn_sa_lighting_power', 'cncn_sa_capacitor_react',
            'cncn_sa_efficiency_pct', 'cncn_sa_star_up', 'cncn_sa_battery_time',
        ]
        k = _pick_fresh(rng, pool, used_archetypes, slot_index)
        if k == 'cncn_sa_power_3p':
            r = rng.choice([10, 20, 25, 40])
            ip = rng.choice([2, 3, 4])
            p = 3 * r * ip * ip
            return _make_sa(
                arch=k, topic='ky_thuat_dien_ba_pha', topic_vi='Công suất mạch điện 3 pha', bp_badge=bp_badge,
                stem=f'Tải ba pha đối xứng gồm ba điện trở thuần giống nhau $R = {r}\\,\\Omega$, dòng điện mỗi pha $I_p = {ip}\\text{{ A}}$. Tổng công suất tác dụng của cả 3 pha bằng bao nhiêu W?',
                canonical=str(p), rounding='Điền số nguyên (đơn vị W).',
                core='Áp dụng $P = 3RI_p^2$.',
                steps=[f'Bước 1: $P_1 = {r} \\times {ip}^2 = {r*ip*ip}$ W.', f'Bước 2: $P = 3 \\times {r*ip*ip} = {p}$ W.'],
                mistake='Quên nhân 3 cho đủ 3 pha.', fix='Nhớ tải đối xứng có 3 nhánh giống nhau.', formula='$P = 3RI_p^2$',
            )
        if k == 'cncn_sa_resistor_series':
            r1 = rng.choice([12, 18, 22, 33, 47])
            r2 = rng.choice([15, 27, 39, 56])
            return _make_sa(
                arch=k, topic='linh_kien_dien_tu_co_ban', topic_vi='Ghép điện trở trong mạch điện tử', bp_badge=bp_badge,
                stem=f'Hai điện trở cố định $R_1 = {r1}\\,\\Omega$ và $R_2 = {r2}\\,\\Omega$ được mắc nối tiếp trên bo mạch điều khiển. Điện trở tương đương của đoạn mạch bằng bao nhiêu Ω?',
                canonical=str(r1 + r2), rounding='Điền số nguyên (đơn vị Ω).',
                core='Cộng trực tiếp điện trở khi mắc nối tiếp.',
                steps=[f'Bước 1: $R_{{td}} = R_1 + R_2 = {r1} + {r2} = {r1+r2}\\,\\Omega$.'],
                mistake='Nhầm công thức nối tiếp với song song.', fix='Nối tiếp cộng điện trở, song song cộng nghịch đảo.', formula='$R_{td} = R_1 + R_2$',
            )
        if k == 'cncn_sa_transformer_u2':
            n1 = rng.choice([400, 500, 600, 800])
            ratio = rng.choice([2, 4, 5])
            n2 = n1 // ratio
            u1 = rng.choice([220, 240])
            u2 = u1 // ratio
            return _make_sa(
                arch=k, topic='may_bien_ap_va_truyen_tai', topic_vi='Máy biến áp một pha lí tưởng', bp_badge=bp_badge,
                stem=f'Một máy biến áp lí tưởng có cuộn sơ cấp {n1} vòng nối vào nguồn $U_1 = {u1}\\text{{ V}}$, cuộn thứ cấp có {n2} vòng. Điện áp hiệu dụng $U_2$ ở cuộn thứ cấp bằng bao nhiêu V?',
                canonical=str(u2), rounding='Điền số nguyên (đơn vị V).',
                core='Dùng tỉ số vòng dây bằng tỉ số điện áp.',
                steps=[f'Bước 1: $U_2 = U_1 \\cdot N_2 / N_1 = {u1} \\times {n2} / {n1} = {u2}$ V.'],
                mistake='Đảo ngược tỉ số $N_1/N_2$.', fix='Giảm số vòng dây thì điện áp giảm theo tỉ lệ thuận.', formula='$U_2 / U_1 = N_2 / N_1$',
            )
        if k == 'cncn_sa_solar_kwh':
            p_kw = rng.choice([2, 3, 4, 5])
            hrs = rng.choice([4, 5, 6])
            return _make_sa(
                arch=k, topic='dien_gia_dinh_an_toan', topic_vi='Điện năng tiêu thụ của hệ pin mặt trời', bp_badge=bp_badge,
                stem=f'Một giàn pin quang điện mái nhà phát công suất trung bình {p_kw} kW liên tục trong {hrs} giờ nắng mỗi ngày. Tổng điện năng tạo ra trong một ngày là bao nhiêu kWh?',
                canonical=str(p_kw * hrs), rounding='Điền số nguyên (đơn vị kWh).',
                core='Nhân công suất (kW) với thời gian phát (h).',
                steps=[f'Bước 1: $A = P \\cdot t = {p_kw} \\times {hrs} = {p_kw*hrs}$ kWh.'],
                mistake='Nhân sai đơn vị W và kW.', fix='Công suất đã cho theo kW nên nhân trực tiếp với giờ.', formula='$A = P \\cdot t$',
            )
        if k == 'cncn_sa_fuse_current':
            p_w = rng.choice([1100, 1760, 2200, 2640])
            i_a = p_w // 220
            return _make_sa(
                arch=k, topic='dien_gia_dinh_an_toan', topic_vi='Tính dòng định mức chọn aptomat gia đình', bp_badge=bp_badge,
                stem=f'Một bình nóng lạnh thuần trở công suất {p_w} W hoạt động ở điện áp gia đình 220 V. Cường độ dòng điện định mức qua thiết bị bằng bao nhiêu A?',
                canonical=str(i_a), rounding='Điền số nguyên (đơn vị A).',
                core='Tính $I = P / U$.',
                steps=[f'Bước 1: $I = {p_w} / 220 = {i_a}$ A.'],
                mistake='Nhân $P \\times U$ thay vì chia.', fix='Từ $P = U \\cdot I$ rút ra $I = P / U$.', formula='$I = P / U$',
            )
        if k == 'cncn_sa_voltage_divider':
            u_in = rng.choice([12, 18, 24])
            r1 = rng.choice([2, 3])
            r2 = r1 * rng.choice([1, 2])
            u_out = int(round(u_in * r2 / (r1 + r2)))
            return _make_sa(
                arch=k, topic='linh_kien_dien_tu_co_ban', topic_vi='Mạch phân áp dùng hai điện trở', bp_badge=bp_badge,
                stem=f'Mạch phân áp gồm $R_1 = {r1}\\text{{ k}}\\Omega$ mắc nối tiếp với $R_2 = {r2}\\text{{ k}}\\Omega$ nối vào nguồn DC $U = {u_in}\\text{{ V}}$. Điện áp lấy ra trên hai đầu $R_2$ bằng bao nhiêu V?',
                canonical=str(u_out), rounding='Điền số nguyên (đơn vị V).',
                core='Áp dụng công thức chia áp tuyến tính.',
                steps=[f'Bước 1: $U_{{R2}} = U \\cdot R_2/(R_1+R_2) = {u_in} \\times {r2}/{r1+r2} = {u_out}$ V.'],
                mistake='Lấy nhầm $R_1$ trên tử số.', fix='Áp lấy trên điện trở nào thì đặt điện trở đó ở tử số.', formula='$U_{R2} = U \\cdot \\frac{R_2}{R_1+R_2}$',
            )
        if k == 'cncn_sa_motor_slip':
            ns = rng.choice([1500, 1000, 3000])
            slip_pct = rng.choice([2, 4, 5])
            nr = int(ns * (100 - slip_pct) // 100)
            return _make_sa(
                arch=k, topic='may_dien_khong_dong_bo', topic_vi='Tốc độ rôto động cơ không đồng bộ ba pha', bp_badge=bp_badge,
                stem=f'Một động cơ điện không đồng bộ ba pha có tốc độ từ trường quay $n_1 = {ns}$ vòng/phút và hệ số trượt $s = {slip_pct}\\%$. Tốc độ quay thực tế của rôto bằng bao nhiêu vòng/phút?',
                canonical=str(nr), rounding='Điền số nguyên.',
                core='Áp dụng $n = n_1(1 - s)$.',
                steps=[f'Bước 1: $n = {ns} \\times (1 - {slip_pct}/100) = {nr}$ vòng/phút.'],
                mistake='Cộng thêm hệ số trượt thay vì trừ.', fix='Rôto luôn quay chậm hơn từ trường quay.', formula='$n = n_1(1 - s)$',
            )
        if k == 'cncn_sa_lighting_power':
            n_lamp = rng.choice([8, 10, 12, 15])
            w_each = rng.choice([18, 20, 24])
            return _make_sa(
                arch=k, topic='dien_gia_dinh_an_toan', topic_vi='Tính phụ tải chiếu sáng xưởng thực hành', bp_badge=bp_badge,
                stem=f'Một xưởng cơ khí lắp {n_lamp} bóng đèn LED công nghiệp giống nhau, mỗi bóng công suất {w_each} W. Tổng công suất chiếu sáng khi bật toàn bộ là bao nhiêu W?',
                canonical=str(n_lamp * w_each), rounding='Điền số nguyên (đơn vị W).',
                core='Nhân số bóng đèn với công suất từng bóng.',
                steps=[f'Bước 1: $P = {n_lamp} \\times {w_each} = {n_lamp*w_each}$ W.'],
                mistake='Đếm thiếu hệ số bóng.', fix='Mắc song song nên tổng công suất bằng tổng từng nhánh.', formula='$P = n \\cdot P_1$',
            )
        if k == 'cncn_sa_capacitor_react':
            r_val = rng.choice([6, 8, 12])
            x_val = (r_val * 4) // 3 if r_val in (6, 12) else 6
            z_val = int(round((r_val**2 + x_val**2) ** 0.5))
            return _make_sa(
                arch=k, topic='linh_kien_dien_tu_co_ban', topic_vi='Tổng trở tải R–C trong mạch lọc', bp_badge=bp_badge,
                stem=f'Một nhánh mạch lọc RC có điện trở $R = {r_val}\\,\\Omega$ và dung kháng $X_C = {x_val}\\,\\Omega$ mắc nối tiếp. Tổng trở $Z$ của nhánh bằng bao nhiêu Ω?',
                canonical=str(z_val), rounding='Điền số nguyên (đơn vị Ω).',
                core='Dùng định lí Pythagore cho tổng trở.',
                steps=[f'Bước 1: $Z = \\sqrt{{{r_val}^2 + {x_val}^2}} = {z_val}\\,\\Omega$.'],
                mistake='Cộng đại số $R + X_C$ trực tiếp.', fix='Điện áp trên R và C lệch pha nhau 90°.', formula='$Z = \\sqrt{R^2 + X_C^2}$',
            )
        if k == 'cncn_sa_efficiency_pct':
            p_in = rng.choice([500, 800, 1000])
            p_loss = rng.choice([50, 80, 100])
            h = int(round((p_in - p_loss) * 100 / p_in))
            return _make_sa(
                arch=k, topic='may_dien_khong_dong_bo', topic_vi='Hiệu suất vận hành máy điện', bp_badge=bp_badge,
                stem=f'Một động cơ điện nhận công suất đầu vào {p_in} W và bị hao hụt {p_loss} W do tỏa nhiệt và ma sát. Hiệu suất của động cơ bằng bao nhiêu phần trăm?',
                canonical=str(h), rounding='Điền số nguyên (%).',
                core='Tính $H = (P_{ra} / P_{vao}) \\times 100\\%$.',
                steps=[f'Bước 1: $P_{{ra}} = {p_in} - {p_loss} = {p_in-p_loss}$ W.', f'Bước 2: $H = {p_in-p_loss}/{p_in} \\times 100\\% = {h}\\%$.'],
                mistake='Lấy hao hụt chia đầu vào.', fix='Hiệu suất tính theo công suất có ích.', formula='$H = \\frac{P_{vao}-P_{hh}}{P_{vao}} \\cdot 100\\%$',
            )
        if k == 'cncn_sa_battery_time':
            cap = rng.choice([40, 60, 80, 100])
            i_load = rng.choice([4, 5, 10])
            return _make_sa(
                arch=k, topic='dien_gia_dinh_an_toan', topic_vi='Thời gian lưu điện của bộ ắc quy UPS', bp_badge=bp_badge,
                stem=f'Bộ lưu điện dự phòng dùng ắc quy dung lượng {cap} Ah cấp dòng không đổi {i_load} A cho thiết bị báo cháy (bỏ qua hao hụt). Thời gian cấp điện lí thuyết là bao nhiêu giờ?',
                canonical=str(cap // i_load), rounding='Điền số nguyên (đơn vị giờ).',
                core='Chia dung lượng (Ah) cho dòng tải (A).',
                steps=[f'Bước 1: $t = Q / I = {cap} / {i_load} = {cap//i_load}$ giờ.'],
                mistake='Nhân dung lượng với dòng điện.', fix='Kiểm tra thứ nguyên: Ah / A = h.', formula='$t = Q / I$',
            )
        # cncn_sa_star_up
        return _make_sa(
            arch='cncn_sa_star_up', topic='ky_thuat_dien_ba_pha', topic_vi='Điện áp pha mạch 3 pha nối sao', bp_badge=bp_badge,
            stem='Một lưới điện 3 pha bốn dây có điện áp dây chuẩn $U_d = 380\\text{ V}$. Khi đấu tải sinh hoạt giữa dây pha và dây trung tính (nối sao), điện áp pha xấp xỉ bằng bao nhiêu V?',
            canonical='220', rounding='Làm tròn đến số nguyên (V).',
            core='Nối sao có $U_p = U_d / \\sqrt{3}$.',
            steps=['Bước 1: $U_p = 380 / 1{,}732 \\approx 220$ V.'],
            mistake='Nhầm sang nối tam giác ($U_p = U_d$).', fix='Dây pha – trung tính luôn là điện áp pha.', formula='$U_p = U_d / \\sqrt{3}$',
        )

    if q_format == 'MULTIPLE_CHOICE':
        pool = [
            'cncn_mcq_diode_rect', 'cncn_mcq_logic_nand', 'cncn_mcq_bjt_amp',
            'cncn_mcq_aptomat_mcb', 'cncn_mcq_pe_ground', 'cncn_mcq_opamp_comp',
            'cncn_mcq_tcvn_proj', 'cncn_mcq_cnc_turning', 'cncn_mcq_motor_cap',
            'cncn_mcq_tolerance_fit', 'cncn_mcq_solar_inv', 'cncn_mcq_resistor_code',
            'cncn_mcq_star_delta_start', 'cncn_mcq_plc_sensor',
            'cncn_mcq_led_bias', 'cncn_mcq_zener_reg', 'cncn_mcq_cad_ortho',
            'cncn_mcq_milling_cut', 'cncn_mcq_rccb_leak', 'cncn_mcq_binary_hex',
            'cncn_mcq_3p_star_current', 'cncn_mcq_an_toan_elcb',
            'cncn_mcq_ban_ve_section_hatch', 'cncn_mcq_gia_cong_welding_arc',
            'cncn_mcq_3p_neutral_wire', 'cncn_mcq_an_toan_insulation',
            'cncn_mcq_ban_ve_dim_arrow', 'cncn_mcq_gia_cong_drill_speed',
        ]
        k = _pick_fresh(rng, pool, used_archetypes, slot_index)
        specs: dict[str, tuple[str, str, str, list[str], list[str], str, list[str], str, str, str]] = {
            'cncn_mcq_3p_star_current': (
                'mach_dien_ba_pha', 'Dòng điện trong mạch ba pha nối sao',
                'Với tải ba pha đối xứng đấu hình sao (Y), mối quan hệ giữa dòng điện dây $I_d$ và dòng điện pha $I_p$ là gì?',
                ['$I_d = I_p$', '$I_d = \\sqrt{3}\\,I_p$', '$I_d = I_p / \\sqrt{3}$', '$I_d = 3\\,I_p$'],
                ['Chính xác: Mắc nối sao có dòng điện dây bằng đúng dòng điện pha.', 'Đó là hệ thức dòng điện của mạch nối tam giác.', 'Sai hệ số vì tải đấu sao nối tiếp với dây pha.', 'Không nhân 3 cường độ dòng điện.'],
                'Phân biệt hệ thức U và I giữa nối sao và nối tam giác.', ['Bước 1: Ở mạch Y, mỗi dây pha nối trực tiếp với một pha tải nên $I_d = I_p$.'],
                'Nhầm quan hệ $U_d = \\sqrt{3}U_p$ sang dòng điện.', 'Nhớ cặp Y: $U_d = \\sqrt{3}U_p$, $I_d = I_p$.', '$I_d = I_p$ (Y)',
            ),
            'cncn_mcq_3p_neutral_wire': (
                'mach_dien_ba_pha', 'Vai trò dây trung tính trong mạng ba pha bốn dây',
                'Trong mạng điện hạ áp 3 pha 4 dây cung cấp cho khu dân cư có tải không đối xứng, dây trung tính (O) giữ vai trò quan trọng nào?',
                ['Giữ ổn định điện áp pha trên các hộ dùng điện gần mức định mức 220 V', 'Làm tăng điện áp dây từ 380 V lên 660 V', 'Thay thế hoàn toàn cầu dao bảo vệ ngắn mạch', 'Giúp động cơ tự đảo chiều quay mỗi giờ'],
                ['Chính xác: Dây trung tính dẫn dòng lệch pha, tránh sụt/quá áp trên từng pha.', 'Không có tác dụng nâng áp.', 'Vẫn bắt buộc có aptomat bảo vệ.', 'Không làm đảo chiều động cơ.'],
                'Hiểu lợi ích dây trung tính khi tải mất cân bằng.', ['Bước 1: Tải sinh hoạt bật tắt lệch nhau nên dây trung tính cân bằng điểm sao.'],
                'Lắp cầu chì trên dây trung tính.', 'Dây trung tính không được cắt rời khi vận hành.', 'Ổn định $U_p \\approx 220$ V',
            ),
            'cncn_mcq_an_toan_elcb': (
                'an_toan_dien', 'Quy tắc bảo vệ chống điện giật gián tiếp',
                'Biện pháp kết hợp nào đạt hiệu quả bảo vệ cao nhất chống điện giật khi vỏ kim loại máy bơm bị rò điện trong xưởng ẩm ướt?',
                ['Nối đất bảo vệ vỏ máy (PE) kết hợp lắp aptomat chống dòng rò (ELCB/RCCB)', 'Sơn phủ thật dày bên ngoài phích cắm nhựa', 'Tăng tiết diện cầu chì gấp 5 lần định mức', 'Thay dây pha bằng dây nhôm trần'],
                ['Chính xác: PE dẫn dòng rò xuống đất và ELCB ngắt nguồn ngay lập tức.', 'Sơn phích cắm không xử lý rò vỏ kim loại.', 'Tăng cầu chì làm mất tác dụng bảo vệ.', 'Dây trần gây nguy cơ giật rất cao.'],
                'Phối hợp bảo vệ chủ động và thụ động trong an toàn điện.', ['Bước 1: Dòng rò qua PE kích hoạt cắt nhanh ≤ 30 mA.'],
                'Chỉ nối đất mà không kiểm tra điện trở đất hoặc thiếu chống rò.', 'Kết hợp PE + ELCB 30 mA.', 'PE + RCCB/ELCB',
            ),
            'cncn_mcq_an_toan_insulation': (
                'an_toan_dien', 'Kiểm tra cách điện dây dẫn và dụng cụ cầm tay',
                'Trước khi sử dụng máy khoan cầm tay vỏ kim loại ở công trường, thợ điện phải ưu tiên kiểm tra hạng mục an toàn nào trước khi cắm điện?',
                ['Tình trạng lớp vỏ cách điện dây nguồn và đầu nối tiếp địa không bị nứt hở', 'Màu sơn thẩm mỹ trên hộp đựng dụng cụ', 'Nhãn giá tiền của mũi khoan mới', 'Độ bóng của mặt bàn gỗ xung quanh'],
                ['Chính xác: Vỏ cách điện nguyên vẹn và tiếp địa chắc chắn ngăn ngừa rò điện trực tiếp.', 'Không liên quan an toàn điện.', 'Không liên quan an toàn điện.', 'Không đảm bảo an toàn khi cầm máy.'],
                'Thực hiện quy trình kiểm tra an toàn trước vận hành.', ['Bước 1: Soi kỹ dây nguồn, phích cắm và nút công tắc tránh hở lõi đồng.'],
                'Dùng băng keo thường quấn tạm dây hở ẩm.', 'Ngừng dùng ngay nếu phát hiện dây nguồn hư hỏng.', 'Kiểm tra cách điện + PE',
            ),
            'cncn_mcq_ban_ve_section_hatch': (
                'ban_ve_ky_thuat', 'Ký hiệu đường gạch mặt cắt kim loại theo TCVN',
                'Trên bản vẽ kỹ thuật cơ khí theo tiêu chuẩn TCVN, các đường gạch chéo song song (gạch mặt cắt) biểu diễn phần vật liệu kim loại bị cắt đi thường vẽ bằng loại nét và góc nghiêng nào?',
                ['Nét liền mảnh, nghiêng 45° so với đường bao hoặc trục chính', 'Nét liền đậm, nằm ngang hoàn toàn 0°', 'Nét đứt mảnh, nghiêng 15°', 'Nét gạch chấm mảnh, uốn lượn tự do'],
                ['Chính xác: Quy chuẩn TCVN dùng nét liền mảnh nghiêng 45° cách đều.', 'Nét liền đậm dành cho đường bao thấy.', 'Nét đứt dành cho cạnh khuất.', 'Nét gạch chấm dành cho đường tâm.'],
                'Nắm quy ước biểu diễn mặt cắt kim loại TCVN.', ['Bước 1: Khi hai chi tiết liền kề nhau, gạch 45° ngược chiều nhau để phân biệt.'],
                'Vẽ đường gạch đậm ngang bằng đường bao thấy.', 'Nét liền mảnh nghiêng 45°.', 'Gạch mặt cắt 45°',
            ),
            'cncn_mcq_ban_ve_dim_arrow': (
                'ban_ve_ky_thuat', 'Quy tắc ghi kích thước trên bản vẽ sản xuất',
                'Theo tiêu chuẩn TCVN về ghi kích thước trên bản vẽ cơ khí, đơn vị đo mặc định của các con số kích thước dài (không ghi kèm tên đơn vị) là gì?',
                ['Milimét (mm)', 'Centimét (cm)', 'Mét (m)', 'Inch (in)'],
                ['Chính xác: TCVN quy định kích thước dài ghi theo mm và bỏ qua ký hiệu đơn vị.', 'Không dùng cm làm đơn vị mặc định.', 'Không dùng m cho chi tiết cơ khí.', 'Inch thuộc hệ Anh/Mỹ, không phải mặc định TCVN.'],
                'Nhận diện quy ước đơn vị bản vẽ cơ khí.', ['Bước 1: Con số 50 trên bản vẽ cơ khí được hiểu là 50 mm.'],
                'Đọc nhầm mm thành cm làm sai lệch 10 lần khi gia công.', 'Mọi kích thước dài mặc định là mm.', 'Đơn vị mặc định: mm',
            ),
            'cncn_mcq_gia_cong_welding_arc': (
                'gia_cong_co_khi', 'Hàn hồ quang điện và an toàn tia bức xạ',
                'Khi thực hiện phương pháp hàn hồ quang tay (SMAW), vì sao thợ hàn bắt buộc phải dùng mặt nạ hàn có kính lọc tối màu chuyên dụng?',
                ['Chống tia tử ngoại, hồng ngoại cường độ mạnh và xỉ hàn nóng bắn vào mắt', 'Giúp nhìn xuyên qua bên trong khối thép đặc', 'Làm giảm điện áp nguồn máy hàn xuống 0 V', 'Thay thế hoàn toàn găng tay da cách nhiệt'],
                ['Chính xác: Hồ quang phát bức xạ UV/IR rất mạnh có thể gây bỏng giác mạc và bắn tia lửa.', 'Kính hàn không có chức năng X-quang.', 'Không làm giảm điện áp máy hàn.', 'Vẫn bắt buộc đeo găng tay da, tạp dề.'],
                'Nắm nguyên tắc bảo hộ lao động trong hàn cơ khí.', ['Bước 1: Che kín mặt, mắt và tay khi mồi hồ quang điện.'],
                'Nhìn trực tiếp hồ quang không kính bảo hộ.', 'Luôn hạ mặt nạ trước khi chạm que hàn.', 'Chống UV/IR & xỉ hàn',
            ),
            'cncn_mcq_gia_cong_drill_speed': (
                'gia_cong_co_khi', 'Nguyên công khoan lỗ trên máy khoan bàn',
                'Trong quá trình khoan lỗ trụ trên chi tiết thép bằng máy khoan bàn, chuyển động cắt gọt chính và chuyển động chạy dao lần lượt do bộ phận nào thực hiện?',
                ['Mũi khoan vừa quay tròn (chuyển động chính) vừa tịnh tiến đi xuống (chạy dao)', 'Bàn gá phôi quay tròn còn mũi khoan đứng yên', 'Cả mũi khoan và phôi cùng đứng yên', 'Chỉ phôi tịnh tiến lên xuống, mũi khoan không quay'],
                ['Chính xác: Khi khoan, mũi khoan đảm nhiệm cả chuyển động quay và tiến xuống dọc trục.', 'Quay phôi là nguyên công tiện.', 'Phải có chuyển động tương đối để cắt phoi.', 'Mũi khoan không quay sẽ không cắt được lỗ.'],
                'Phân biệt chuyển động của tiện, phay và khoan.', ['Bước 1: Khoan: dao quay + dao tiến dọc trục.'],
                'Nhầm sang nguyên công tiện kẹp phôi quay.', 'Kẹp chặt phôi bằng ê-tô trước khi khoan.', 'Khoan: dao quay + tiến',
            ),
            'cncn_mcq_led_bias': (
                'linh_kien_dien_tu_co_ban', 'Điện trở hạn dòng cho LED',
                'Khi mắc trực tiếp một đèn LED đỏ (sụt áp 2 V) vào nguồn DC 12 V, vì sao bắt buộc phải mắc nối tiếp thêm một điện trở hạn dòng?',
                ['Để giới hạn cường độ dòng điện tránh làm cháy hỏng mối nối P–N của LED', 'Để biến đổi điện áp DC thành AC 50 Hz', 'Để tăng áp lên 24 V cho đèn sáng gấp đôi', 'Để giảm nhiệt độ môi trường phòng'],
                ['Chính xác: LED chịu dòng thuận nhỏ (thường 10–20 mA) nên cần điện trở nối tiếp hạn dòng.', 'Điện trở không đổi DC thành AC.', 'Điện trở không tăng áp.', 'Không hạ nhiệt độ phòng.'],
                'Áp dụng định luật Ôm cho nhánh LED.', ['Bước 1: $R = (U_{nguon} - U_{LED}) / I_{LED}$.'],
                'Cấp nguồn áp lớn trực tiếp vào LED.', 'Luôn nối tiếp điện trở hạn dòng.', '$R = (U - U_{LED}) / I$',
            ),
            'cncn_mcq_zener_reg': (
                'linh_kien_dien_tu_co_ban', 'Diode Zener ổn áp',
                'Trong mạch ổn áp DC đơn giản, diode Zener được mắc theo chế độ phân cực nào để duy trì điện áp đầu ra gần như không đổi?',
                ['Phân cực ngược tại vùng đánh thủng ổn định', 'Phân cực thuận hoàn toàn', 'Mắc hở một chân ra ngoài', 'Mắc nối tiếp với tụ hóa xoay chiều'],
                ['Chính xác: Diode Zener hoạt động ổn định áp khi phân cực ngược vượt ngưỡng $U_Z$.', 'Phân cực thuận giống diode thường (~0,7 V).', 'Mắc hở không dẫn dòng.', 'Tụ hóa không dùng xoay chiều.'],
                'Phân biệt công dụng diode chỉnh lưu và Zener.', ['Bước 1: Zener phân cực ngược giữ áp trên tải bằng $U_Z$.'],
                'Lắp diode Zener cùng chiều diode thường.', 'Zener ổn áp ở chiều ngược.', 'Phân cực ngược → $U_{ra} \\approx U_Z$',
            ),
            'cncn_mcq_cad_ortho': (
                'ban_ve_ky_thuat_co_khi', 'Bản vẽ CAD & hình chiếu trục đo',
                'Trong thiết kế cơ khí bằng phần mềm CAD, ưu điểm lớn nhất của mô hình khối 3D so với vẽ tay 2D truyền thống là gì?',
                ['Tự động trích xuất chính xác nhiều hình chiếu, mặt cắt và kiểm tra va chạm lắp ghép', 'Loại bỏ hoàn toàn yêu cầu dung sai khi chế tạo', 'Không cần đọc kích thước trên bản vẽ sản xuất', 'Tự biến thép thường thành hợp kim titan'],
                ['Chính xác: Mô hình 3D đồng bộ trực tiếp sang các bản vẽ 2D và kiểm tra giao cắt.', 'Chế tạo vẫn bắt buộc quy định dung sai.', 'Bản vẽ vẫn phải ghi đầy đủ kích thước.', 'CAD là công cụ thiết kế hình học.'],
                'Hiểu vai trò của CAD trong sản xuất cơ khí.', ['Bước 1: Mô hình 3D liên kết tham số giúp sửa thiết kế nhanh và chuẩn.'],
                'Nhầm thiết kế CAD với luyện kim.', 'Dùng 3D để kiểm tra lắp ghép sớm.', 'CAD 3D → 2D đồng bộ',
            ),
            'cncn_mcq_milling_cut': (
                'gia_cong_co_khi_cnc', 'Nguyên công phay rãnh cơ khí',
                'Khi phay mặt phẳng trên máy phay đứng, bộ phận nào thực hiện chuyển động quay tròn chính để bóc tách lớp phoi?',
                ['Dao phay nhiều lưỡi cắt', 'Bàn máy kẹp phôi', 'Đế gang của máy phay', 'Tủ điều khiển nguồn'],
                ['Chính xác: Trong gia công phay, chuyển động chính là dao quay tròn.', 'Bàn máy mang phôi chạy dao tịnh tiến.', 'Thân máy cố định.', 'Tủ nguồn cấp điện điều khiển.'],
                'Phân biệt chuyển động chính tiện vs phay.', ['Bước 1: Phay: dao quay tròn, phôi tịnh tiến.'],
                'Nhầm phay với tiện.', 'Dao phay có nhiều răng cắt quanh chu vi.', 'Phay = dao quay',
            ),
            'cncn_mcq_rccb_leak': (
                'dien_gia_dinh_an_toan', 'Chống giật dòng rò (RCCB)',
                'Thiết bị chống dòng rò (RCCB) tự động ngắt mạch điện sinh hoạt khi xảy ra hiện tượng vật lí nào?',
                ['Dòng điện đi vào dây pha và dòng về dây trung tính bị chênh lệch vượt ngưỡng cài đặt (VD: 30 mA)', 'Nhiệt độ phòng vượt quá 35 °C', 'Tần số lưới đạt đúng 50 Hz', 'Bật đồng thời hai bóng đèn LED tiết kiệm điện'],
                ['Chính xác: Lệch dòng pha–trung tính chứng tỏ có dòng rò ra vỏ hoặc qua người xuống đất.', 'Nhiệt độ phòng không kích hoạt RCCB.', '50 Hz là tần số chuẩn bình thường.', 'Đèn LED không gây rò dòng.'],
                'Nắm nguyên lí biến dòng vi sai của RCCB.', ['Bước 1: Bình thường $I_L = I_N$; khi rò $|I_L - I_N| \\ge 30$ mA → ngắt.'],
                'Nhầm RCCB với cầu dao thường.', 'Dòng đi và về khác nhau nghĩa là có rò.', '$|I_L - I_N| \\ge I_{\\Delta n}$',
            ),
            'cncn_mcq_binary_hex': (
                'dien_tu_so_co_ban', 'Biểu diễn số trong điện tử số',
                'Giá trị thập phân tương đương của số nhị phân 4 bit `1010` là bao nhiêu?',
                ['10', '8', '12', '6'],
                ['Chính xác: $1\\cdot 2^3 + 0\\cdot 2^2 + 1\\cdot 2^1 + 0\\cdot 2^0 = 8 + 2 = 10$.', '8 là `1000`.', '12 là `1100`.', '6 là `0110`.'],
                'Quy đổi nhị phân sang thập phân theo trọng số $2^k$.', ['Bước 1: Các bit 1 ở vị trí $2^3$ và $2^1$ nên tổng là $8 + 2 = 10$.'],
                'Đếm sai thứ tự trọng số từ phải sang trái.', 'Bit phải nhất là $2^0 = 1$.', '$8 + 2 = 10$',
            ),
            'cncn_mcq_diode_rect': (
                'linh_kien_dien_tu_co_ban', 'Chỉnh lưu bằng diode bán dẫn',
                'Linh kiện nào thường được mắc nối tiếp hoặc theo sơ đồ cầu để biến đổi dòng điện xoay chiều (AC) thành dòng điện một chiều nhấp nháy (DC)?',
                ['Diode chỉnh lưu', 'Tụ điện hóa', 'Cuộn cảm lõi sắt', 'Điện trở nhiệt NTC'],
                ['Chính xác: Diode chỉ cho dòng điện đi qua một chiều từ anode sang cathode.', 'Tụ điện dùng lọc phẳng điện áp, không tự chỉnh lưu AC sang DC.', 'Cuộn cảm cản dòng biến thiên cao tần.', 'Điện trở nhiệt dùng cảm biến nhiệt độ.'],
                'Nhận diện chức năng van một chiều của diode.', ['Bước 1: Diode phân cực thuận mới dẫn dòng.', 'Bước 2: Mạch cầu 4 diode chỉnh lưu cả hai bán kì.'],
                'Nhầm tụ lọc với diode chỉnh lưu.', 'Diode chặn nửa chu kì ngược.', 'Anode (+) → Cathode (−)',
            ),
            'cncn_mcq_logic_nand': (
                'dien_tu_so_co_ban', 'Cổng logic cơ bản',
                'Một cổng logic hai đầu vào A, B chỉ cho đầu ra bằng 0 khi đồng thời cả A = 1 và B = 1. Đó là cổng logic nào?',
                ['Cổng NAND', 'Cổng AND', 'Cổng OR', 'Cổng XOR'],
                ['Chính xác: NAND là phủ định của AND, chỉ bằng 0 khi A=B=1.', 'AND cho ra 1 khi A=B=1.', 'OR cho ra 0 khi A=B=0.', 'XOR cho ra 0 khi A=B.'],
                'So sánh bảng chân trị 2 đầu vào.', ['Bước 1: Kiểm tra trạng thái A=1, B=1 → Y=0.', 'Bước 2: Các tổ hợp còn lại cho Y=1 → đúng bảng NAND.'],
                'Nhầm AND và NAND.', 'Dấu N đứng trước nghĩa là đảo đầu ra.', '$Y = \\overline{A \\cdot B}$',
            ),
            'cncn_mcq_bjt_amp': (
                'linh_kien_dien_tu_co_ban', 'Transistor lưỡng cực (BJT)',
                'Ba cực dẫn của một transistor lưỡng cực (BJT) gồm những tên gọi chuẩn nào?',
                ['Cực gốc (B), cực góp (C), cực phát (E)', 'Anode (A), cathode (K), cực điều khiển (G)', 'Cực nguồn (S), cực máng (D), cực cổng (G)', 'Cực dương, cực âm, dây trung tính'],
                ['Chính xác: BJT gồm Base (B), Collector (C), Emitter (E).', 'Đó là tên 3 cực của thyristor (SCR).', 'Đó là tên 3 cực của MOSFET.', 'Đó là tên đầu nối nguồn điện.'],
                'Phân biệt ký hiệu BJT với SCR và MOSFET.', ['Bước 1: BJT có lớp chuyển tiếp NPN hoặc PNP với 3 cực B, C, E.'],
                'Nhầm sang cực G-D-S của MOSFET.', 'Ghi nhớ B-C-E cho transistor lưỡng cực.', '$I_E = I_B + I_C$',
            ),
            'cncn_mcq_aptomat_mcb': (
                'dien_gia_dinh_an_toan', 'Thiết bị bảo vệ mạch điện gia đình',
                'Khi xảy ra ngắn mạch hoặc quá tải kéo dài trên đường dây sinh hoạt, thiết bị nào tự động ngắt mạch nhanh chóng và có thể bật lại sau khi khắc phục sự cố?',
                ['Aptomat (MCB)', 'Công tắc hai cực', 'Ổ cắm âm tường', 'Bóng đèn báo pha'],
                ['Chính xác: MCB tích hợp cơ cấu nhiệt (quá tải) và điện từ (ngắn mạch).', 'Công tắc chỉ đóng cắt bằng tay.', 'Ổ cắm chỉ dùng lấy điện.', 'Đèn báo không có chức năng ngắt mạch.'],
                'Nhận diện thiết bị bảo vệ tự động đóng cắt lại được.', ['Bước 1: Quá tải kích hoạt rơ-le nhiệt; ngắn mạch kích hoạt cuộn điện từ.'],
                'Nhầm aptomat với cầu chì dùng 1 lần.', 'Aptomat bật lại được sau khi xử lý sự cố.', 'Bảo vệ quá tải + ngắn mạch',
            ),
            'cncn_mcq_pe_ground': (
                'dien_gia_dinh_an_toan', 'Kỹ thuật nối đất an toàn',
                'Mục đích chính của dây tiếp địa bảo vệ (PE) nối từ vỏ kim loại máy giặt, tủ lạnh xuống cọc đất là gì?',
                ['Dẫn dòng điện rò xuống đất, giảm nguy cơ điện giật', 'Tăng công suất làm việc của động cơ', 'Giảm điện áp lưới từ 380 V xuống 220 V', 'Thay thế hoàn toàn dây trung tính N'],
                ['Chính xác: Dây PE giữ điện thế vỏ máy gần bằng 0 V khi hỏng cách điện.', 'Dây PE không cấp công suất.', 'Giảm điện áp cần máy biến áp.', 'Không dùng dây PE làm dây làm việc thay N.'],
                'Phân biệt dây PE (bảo vệ) và dây N (trung tính).', ['Bước 1: Khi cách điện rò ra vỏ, dòng đi tắt qua PE xuống đất và kích hoạt chống rò.'],
                'Nối nhầm PE vào N tại ổ cắm.', 'Dây PE màu vàng-xanh chỉ dẫn dòng sự cố.', 'An toàn vỏ kim loại',
            ),
            'cncn_mcq_opamp_comp': (
                'linh_kien_dien_tu_co_ban', 'Khuếch đại thuật toán (Op-Amp)',
                'Trong mạch so sánh dùng Op-Amp lí tưởng, khi điện áp đầu vào không đảo $U_+ > U_-$ thì điện áp đầu ra có xu hướng nào?',
                ['Đạt mức bão hòa dương ($+U_{bh}$)', 'Đạt mức bão hòa âm ($-U_{bh}$)', 'Luôn bằng đúng 0 V', 'Triệt tiêu nguồn nuôi DC'],
                ['Chính xác: Op-Amp vòng hở khuếch đại rất lớn nên bão hòa theo dấu hiệu $U_+ - U_-$.', 'Bão hòa âm xảy ra khi $U_+ < U_-$.', 'Chỉ khi $U_+ = U_-$ mới quanh 0 V.', 'Không làm triệt tiêu nguồn nuôi.'],
                'Xác định cực tính đầu ra mạch so sánh.', ['Bước 1: So sánh dấu hiệu $U_+ - U_- > 0$ → đầu ra bão hòa dương.'],
                'Nhầm chiều cực không đảo và đảo.', 'Dương thắng → ra dương.', '$U_+ > U_- \\Rightarrow +U_{bh}$',
            ),
            'cncn_mcq_tcvn_proj': (
                'ban_ve_ky_thuat_co_khi', 'Hình chiếu vuông góc theo TCVN',
                'Theo phương pháp chiếu góc thứ nhất trong TCVN, hình chiếu bằng được đặt ở vị trí nào so với hình chiếu đứng?',
                ['Ngay phía dưới hình chiếu đứng', 'Ngay phía trên hình chiếu đứng', 'Bên phải hình chiếu đứng', 'Bên trái hình chiếu đứng'],
                ['Chính xác: Theo TCVN (góc thứ nhất), hình chiếu bằng nằm dưới hình chiếu đứng.', 'Nằm trên là quy ước góc thứ ba.', 'Bên phải là vị trí hình chiếu cạnh.', 'Bên trái không đúng bố cục chiếu góc thứ nhất.'],
                'Nắm bố cục 3 hình chiếu chuẩn TCVN.', ['Bước 1: Chiếu từ trên xuống và xoay mặt phẳng bằng xuống dưới hình đứng.'],
                'Lẫn lộn chiếu góc thứ nhất và thứ ba.', 'Nhìn từ trên đặt dưới; nhìn từ trái đặt phải.', 'Đứng – Bằng (dưới) – Cạnh (phải)',
            ),
            'cncn_mcq_cnc_turning': (
                'gia_cong_co_khi_cnc', 'Công nghệ gia công cắt gọt',
                'Đặc điểm chuyển động chính khi tiện mặt trụ ngoài trên máy tiện là gì?',
                ['Phôi quay tròn, dao tịnh tiến dọc/ngang', 'Dao quay tròn, phôi đứng yên', 'Cả phôi và dao đều đứng yên', 'Phôi dao động lắc ngang liên tục'],
                ['Chính xác: Trong nguyên công tiện, chuyển động tạo hình chính do phôi quay tròn.', 'Dao quay tròn là đặc trưng của phay và khoan.', 'Cắt gọt bắt buộc có chuyển động tương đối.', 'Không phải chuyển động tiện trụ.'],
                'Phân biệt nguyên lí tiện và phay.', ['Bước 1: Tiện kẹp phôi trên mâm cặp quay tròn; dao cắt đi ăn sâu.'],
                'Nhầm giữa máy tiện và máy phay.', 'Tiện: phôi quay; Phay/Khoan: dao quay.', 'Chuyển động cắt gọt',
            ),
            'cncn_mcq_motor_cap': (
                'may_dien_khong_dong_bo', 'Động cơ điện một pha quạt bàn',
                'Trong động cơ không đồng bộ một pha dùng tụ điện (như quạt điện), tụ nối tiếp với cuộn khởi động có tác dụng gì?',
                ['Tạo độ lệch pha giữa hai dòng điện để sinh từ trường quay', 'Tăng điện áp lưới lên gấp ba lần', 'Chuyển đổi điện xoay chiều thành một chiều', 'Ngắt điện tự động khi quạt quá nóng'],
                ['Chính xác: Lệch pha dòng điện giữa cuộn chính và cuộn phụ tạo mô-men mở máy.', 'Tụ không nâng áp lên 3 lần.', 'Không có chức năng chỉnh lưu.', 'Quá nhiệt dùng cầu chì nhiệt.'],
                'Hiểu cơ chế khởi động động cơ 1 pha.', ['Bước 1: Một pha không tự có từ trường quay nên cần tụ tạo dòng lệch pha.'],
                'Nhầm tụ điện với tụ lọc nguồn DC.', 'Lệch pha 2 cuộn → rôto tự quay.', 'Tạo mô-men mở máy',
            ),
            'cncn_mcq_tolerance_fit': (
                'ban_ve_ky_thuat_co_khi', 'Dung sai và lắp ghép cơ khí',
                'Trong lắp ghép trục và lỗ, kiểu lắp luôn tồn tại khe hở để hai chi tiết có thể trượt hoặc quay tương đối được gọi là gì?',
                ['Lắp lỏng', 'Lắp chặt', 'Lắp trung gian', 'Lắp cố định bằng hàn'],
                ['Chính xác: Lắp lỏng đảm bảo kích thước lỗ nhỏ nhất vẫn lớn hơn kích thước trục lớn nhất.', 'Lắp chặt luôn có độ dôi.', 'Lắp trung gian có thể lỏng hoặc chặt.', 'Hàn là mối ghép không tháo được.'],
                'Phân biệt ba nhóm lắp ghép tiêu chuẩn.', ['Bước 1: Khe hở > 0 giúp chuyển động quay/trượt êm (bạc trượt).'],
                'Nhầm lắp lỏng với lắp trung gian.', 'Lỏng = có khe hở; Chặt = có độ dôi.', '$D_{\\min} > d_{\\max}$',
            ),
            'cncn_mcq_solar_inv': (
                'dien_gia_dinh_an_toan', 'Năng lượng tái tạo & lưới điện',
                'Bộ biến tần (Inverter) trong hệ thống điện mặt trời hòa lưới thực hiện nhiệm vụ cốt lõi nào?',
                ['Chuyển đổi dòng DC từ tấm pin thành dòng AC đồng bộ lưới', 'Lưu trữ nhiệt năng dùng ban đêm', 'Lọc bụi mịn bám trên bề mặt kính pin', 'Đo tốc độ gió trên mái nhà'],
                ['Chính xác: Tấm pin phát DC, inverter nghịch lưu sang AC 220/380 V đúng tần số 50 Hz.', 'Lưu năng lượng cần pin lưu trữ (BESS).', 'Không phải nhiệm vụ biến tần.', 'Không đo tốc độ gió.'],
                'Nắm sơ đồ khối hệ quang điện.', ['Bước 1: Pin PV → DC → Inverter → AC hòa lưới.'],
                'Nhầm inverter với bộ sạc ắc quy.', 'Inverter = DC sang AC.', 'DC → AC (50 Hz)',
            ),
            'cncn_mcq_resistor_code': (
                'linh_kien_dien_tu_co_ban', 'Đọc trị số linh kiện thụ động',
                'Trong sơ đồ mạch điện tử, điện trở dùng để hạn chế cường độ dòng điện và phân áp có đơn vị đo chuẩn SI là gì?',
                ['Ôm (Ω)', 'Fara (F)', 'Henry (H)', 'Tesla (T)'],
                ['Chính xác: Đơn vị điện trở là Ôm (Ω).', 'Fara là đơn vị điện dung tụ điện.', 'Henry là đơn vị độ tự cảm cuộn dây.', 'Tesla là đơn vị cảm ứng từ.'],
                'Phân biệt đơn vị R, L, C.', ['Bước 1: R tính bằng Ω, C tính bằng F, L tính bằng H.'],
                'Nhầm đơn vị tụ và điện trở.', 'Kiểm tra cặp đại lượng – đơn vị chuẩn.', '$R = U / I$ (Ω)',
            ),
            'cncn_mcq_star_delta_start': (
                'may_dien_khong_dong_bo', 'Điều khiển mở máy động cơ công suất lớn',
                'Vì sao động cơ 3 pha công suất lớn thường khởi động theo sơ đồ sao (Y) rồi mới chuyển sang tam giác (Δ)?',
                ['Giảm dòng điện khởi động xuống còn 1/3 để bảo vệ lưới', 'Tăng tốc độ quay vượt tốc độ đồng bộ', 'Làm đảo chiều quay động cơ tự động', 'Giảm khối lượng lõi thép rôto'],
                ['Chính xác: Đấu Y giảm điện áp pha √3 lần nên dòng mở máy giảm 3 lần.', 'Không vượt tốc độ đồng bộ.', 'Đảo chiều cần đảo 2 trong 3 dây pha.', 'Không liên quan khối lượng rôto.'],
                'Hiểu lợi ích phương pháp khởi động Y/Δ.', ['Bước 1: Khi mới bật, đấu Y hạ áp pha giúp giảm sốc dòng điện trên lưới.'],
                'Nhầm giảm √3 với giảm 3 lần dòng mở máy.', 'Dòng dây khởi động Y = (1/3) Δ.', '$I_{kd,Y} = I_{kd,\\Delta} / 3$',
            ),
            'cncn_mcq_plc_sensor': (
                'dien_tu_so_co_ban', 'Tự động hóa & cảm biến công nghiệp',
                'Cảm biến tiệm cận cảm ứng từ (inductive sensor) trên dây chuyền đóng gói phát hiện chính xác nhất nhóm vật thể nào?',
                ['Vật liệu kim loại (thép, nhôm, đồng)', 'Nước tinh khiết trong chai nhựa', 'Bột giấy khô không dẫn điện', 'Ánh sáng hồng ngoại từ mặt trời'],
                ['Chính xác: Cảm biến cảm ứng từ hoạt động nhờ dòng điện xoáy sinh trong kim loại.', 'Chất lỏng phi kim dùng cảm biến điện dung.', 'Giấy khô dùng quang điện hoặc điện dung.', 'Ánh sáng dùng cảm biến quang.'],
                'Chọn cảm biến đúng theo tính chất vật liệu.', ['Bước 1: Kim loại làm biến đổi từ trường đầu dò → xuất tín hiệu ON/OFF.'],
                'Nhầm cảm biến từ với cảm biến điện dung.', 'Từ → kim loại; Điện dung → cả phi kim.', 'Dòng điện xoáy (kim loại)',
            ),
        }
        topic, tvi, stem, opts, diags, core, steps, mist, fix, form = specs[k]
        return _make_mcq(
            rng, arch=k, topic=topic, topic_vi=tvi, bp_badge=bp_badge,
            stem=stem, opts=opts, diags=diags, core=core, steps=steps,
            mistake=mist, fix=fix, formula=form,
        )

    # TRUE_FALSE (14 tình huống chuyên đề đa dạng: an toàn điện, 3 pha, bản vẽ, cơ khí, điện tử)
    pool = [
        'cncn_tf_safety', 'cncn_tf_electronics', 'cncn_tf_drawing', 'cncn_tf_logic', 'cncn_tf_machining',
        'cncn_tf_transformer', 'cncn_tf_solar', 'cncn_tf_motor_1p', 'cncn_tf_cad_cnc', 'cncn_tf_bjt_switch',
        'cncn_tf_3p_delta_load', 'cncn_tf_shock_firstaid', 'cncn_tf_iso_angle', 'cncn_tf_heat_treat',
    ]
    k = _pick_fresh(rng, pool, used_archetypes, slot_index)
    if k == 'cncn_tf_3p_delta_load':
        return _make_tf(
            arch=k, topic='mach_dien_ba_pha', topic_vi='Tải ba pha đối xứng nối tam giác (Δ)', bp_badge=bp_badge,
            stem='Một lò điện trở công nghiệp ba pha đối xứng được đấu theo sơ đồ tam giác (Δ) nối vào lưới 3 pha điện áp dây $U_d = 380$ V. Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'Khi đấu tam giác, điện áp đặt lên mỗi pha tải bằng đúng điện áp dây ($U_p = U_d = 380$ V).', 'isTrue': True, 'explanationVi': 'a) Đúng: Mỗi nhánh tải mắc trực tiếp giữa hai dây pha.'},
                {'key': 'b', 'textVi': 'Cường độ dòng điện dây bằng đúng cường độ dòng điện pha ($I_d = I_p$).', 'isTrue': False, 'explanationVi': 'b) Sai: Khi nối tam giác, $I_d = \\sqrt{3}\\,I_p$.'},
                {'key': 'c', 'textVi': 'Khi một nhánh tải bị hở mạch, hai nhánh còn lại vẫn giữ nguyên điện áp dây 380 V.', 'isTrue': True, 'explanationVi': 'c) Đúng: Hai nhánh kia vẫn mắc giữa cặp dây pha.'},
                {'key': 'd', 'textVi': 'Sơ đồ nối tam giác bắt buộc phải có dây trung tính mới hoạt động được.', 'isTrue': False, 'explanationVi': 'd) Sai: Mắc tam giác không có điểm trung tính.'},
            ],
            core='Nắm hệ thức $U_p, I_p$ của mạch 3 pha nối tam giác.',
            steps=['Bước 1: Nối Δ có $U_p = U_d$, không có dây trung tính (a, c Đúng).', 'Bước 2: $I_d = \\sqrt{3}I_p$ (b, d Sai).'],
            mistake='Nhầm công thức Y và Δ.', fix='Y: $U_d=\\sqrt{3}U_p$; Δ: $I_d=\\sqrt{3}I_p$.', formula='Δ: $U_p = U_d, I_d = \\sqrt{3}I_p$',
        )
    if k == 'cncn_tf_shock_firstaid':
        return _make_tf(
            arch=k, topic='an_toan_dien', topic_vi='Sơ cứu người bị tai nạn điện giật', bp_badge=bp_badge,
            stem='Trong giờ thực hành xưởng điện, phát hiện một bạn bị chạm vào dây điện hở và đang co cứng tay. Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'Việc đầu tiên bắt buộc làm là nhanh chóng tách nạn nhân khỏi nguồn điện bằng cách ngắt aptomat hoặc dùng vật cách điện khô.', 'isTrue': True, 'explanationVi': 'a) Đúng: Đảm bảo an toàn cho cả người cứu lẫn nạn nhân.'},
                {'key': 'b', 'textVi': 'Lập tức dùng tay trần nắm lấy vai nạn nhân kéo mạnh ra khỏi dây điện.', 'isTrue': False, 'explanationVi': 'b) Sai: Dòng điện sẽ truyền sang người cứu rất nguy hiểm.'},
                {'key': 'c', 'textVi': 'Sau khi ngắt điện an toàn, nếu nạn nhân ngưng thở cần hô hấp nhân tạo và ép tim ngoài lồng ngực kịp thời đồng thời gọi cấp cứu.', 'isTrue': True, 'explanationVi': 'c) Đúng: Tận dụng thời gian vàng cứu sống.'},
                {'key': 'd', 'textVi': 'Dùng sào gỗ tươi còn ướt nước mưa để gạt dây điện áp cao xuống đất.', 'isTrue': False, 'explanationVi': 'd) Sai: Gỗ ướt dẫn điện rất tốt.'},
            ],
            core='Nắm trình tự an toàn khi xử lý tai nạn điện giật.',
            steps=['Bước 1: Ngắt nguồn/tách bằng vật cách điện khô trước (a, c Đúng).', 'Bước 2: Cấm chạm tay trần hoặc dùng vật ẩm ướt (b, d Sai).'],
            mistake='Chạm trực tiếp vào nạn nhân chưa tách nguồn.', fix='Ngắt điện là bước số 1.', formula='Ngắt nguồn → Đánh giá → Sơ cứu',
        )
    if k == 'cncn_tf_iso_angle':
        return _make_tf(
            arch=k, topic='ban_ve_ky_thuat', topic_vi='Hình chiếu trục đo vuông góc đều', bp_badge=bp_badge,
            stem='Một học sinh vẽ hình chiếu trục đo vuông góc đều của khối hộp chữ nhật có lỗ trụ trên phần mềm hoặc giấy kẻ. Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'Ba góc trục đo giữa các trục $O\'x\', O\'y\', O\'z\'$ đều bằng nhau và bằng $120^\\circ$.', 'isTrue': True, 'explanationVi': 'a) Đúng: Đặc trưng hình học của chiếu trục đo vuông góc đều.'},
                {'key': 'b', 'textVi': 'Hệ số biến dạng theo ba trục lần lượt là $p = 1, q = 0{,}5, r = 1$.', 'isTrue': False, 'explanationVi': 'b) Sai: Vuông góc đều có $p = q = r = 1$ (xấp xỉ quy ước).'},
                {'key': 'c', 'textVi': 'Hình tròn nằm trên mặt phẳng tọa độ được biểu diễn thành hình elip trên hình chiếu trục đo vuông góc đều.', 'isTrue': True, 'explanationVi': 'c) Đúng: Quy ước trục ngắn/dài giúp hình nổi khối chuẩn.'},
                {'key': 'd', 'textVi': 'Trục $O\'z\'$ trên bản vẽ vuông góc đều luôn đặt nằm ngang song song mép dưới tờ giấy.', 'isTrue': False, 'explanationVi': 'd) Sai: Trục $O\'z\'$ luôn vẽ thẳng đứng.'},
            ],
            core='Phân biệt hình chiếu trục đo vuông góc đều và xiên góc cân.',
            steps=['Bước 1: 3 góc $120^\\circ$, hình tròn thành elip (a, c Đúng).', 'Bước 2: $p=q=r=1$ và $O\'z\'$ thẳng đứng (b, d Sai).'],
            mistake='Nhầm hệ số $q = 0,5$ của xiên góc cân.', fix='Vuông góc đều = cả 3 trục bằng nhau.', formula='$120^\\circ,\\; p=q=r=1$',
        )
    if k == 'cncn_tf_heat_treat':
        return _make_tf(
            arch=k, topic='gia_cong_co_khi', topic_vi='Chọn vật liệu và phương pháp đúc – rèn', bp_badge=bp_badge,
            stem='Một nhà máy cơ khí cần chế tạo thân máy công cụ chịu nén tốt, hình dáng phức tạp và trục truyền động chịu tải uốn, xoắn va đập. Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'Gang xám có tính đúc tốt, giảm rung chấn nên rất thích hợp chế tạo thân bệ máy cố định.', 'isTrue': True, 'explanationVi': 'a) Đúng: Dễ rót đầy khuôn phức tạp và hấp thụ dao động tốt.'},
                {'key': 'b', 'textVi': 'Gang xám có tính dẻo rất cao nên thường dùng để rèn kéo sợi dây mỏng.', 'isTrue': False, 'explanationVi': 'b) Sai: Gang giòn, không gia công áp lực rèn cán như thép mềm.'},
                {'key': 'c', 'textVi': 'Trục truyền động chịu tải động và va đập nên chọn thép kết cấu có độ bền kéo và độ dai tốt.', 'isTrue': True, 'explanationVi': 'c) Đúng: Thép chịu uốn, xoắn và chống nứt gãy đột ngột.'},
                {'key': 'd', 'textVi': 'Phương pháp đúc hoàn toàn không cần tạo khuôn và không cần bù co ngót vật liệu.', 'isTrue': False, 'explanationVi': 'd) Sai: Đúc bắt buộc có khuôn và tính toán lượng co ngót kim loại khi nguội.'},
            ],
            core='Phân biệt cơ tính gang và thép khi chọn phương pháp gia công.',
            steps=['Bước 1: Gang hợp bệ máy đúc; thép hợp trục chịu va đập (a, c Đúng).', 'Bước 2: Gang giòn không rèn kéo; đúc cần khuôn có co ngót (b, d Sai).'],
            mistake='Chọn gang làm chi tiết chịu va đập mạnh.', fix='Chịu rung nén tĩnh → gang; chịu uốn va đập → thép.', formula='Gang: đúc tốt | Thép: bền dai',
        )
    if k == 'cncn_tf_transformer':
        return _make_tf(
            arch=k, topic='may_bien_ap_va_truyen_tai', topic_vi='Máy biến áp một pha', bp_badge=bp_badge,
            stem='Một máy biến áp hạ áp có cuộn sơ cấp nhiều vòng hơn cuộn thứ cấp dùng để cấp nguồn 12 V cho đèn bàn học. Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'Điện áp đầu ra $U_2$ nhỏ hơn điện áp lưới $U_1$.', 'isTrue': True, 'explanationVi': 'a) Đúng: Vì $N_2 < N_1$ nên là máy hạ áp.'},
                {'key': 'b', 'textVi': 'Tần số dòng điện ở cuộn thứ cấp giảm một nửa so với nguồn.', 'isTrue': False, 'explanationVi': 'b) Sai: Máy biến áp giữ nguyên tần số 50 Hz.'},
                {'key': 'c', 'textVi': 'Lõi thép ghép từ nhiều lá thép kĩ thuật điện mỏng cách điện với nhau giúp giảm dòng điện xoáy Foucault.', 'isTrue': True, 'explanationVi': 'c) Đúng: Giảm hao phí nhiệt trong lõi từ.'},
                {'key': 'd', 'textVi': 'Máy biến áp lí tưởng làm việc được với pin ắc quy DC không đổi.', 'isTrue': False, 'explanationVi': 'd) Sai: Từ thông phải biến thiên mới tạo điện áp cảm ứng.'},
            ],
            core='Nắm cấu tạo và nguyên lí máy biến áp.',
            steps=['Bước 1: $N_2 < N_1$ hạ áp, lõi lá mỏng giảm Foucault (a, c Đúng).', 'Bước 2: Không đổi tần số, không chạy DC tĩnh (b, d Sai).'],
            mistake='Nghĩ lõi thép đúc đặc tốt hơn.', fix='Ghép lá thép mỏng cách điện.', formula='$U_2/U_1 = N_2/N_1$',
        )
    if k == 'cncn_tf_solar':
        return _make_tf(
            arch=k, topic='dien_gia_dinh_an_toan', topic_vi='Hệ thống điện mặt trời mái nhà', bp_badge=bp_badge,
            stem='Một hộ gia đình lắp hệ pin quang điện mái nhà gồm các tấm pin PV, bộ biến tần hòa lưới (Inverter) và tủ bảo vệ AC/DC. Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'Các tấm pin PV chuyển hóa quang năng thành điện năng một chiều (DC).', 'isTrue': True, 'explanationVi': 'a) Đúng: Hiện tượng quang điện trong chất bán dẫn.'},
                {'key': 'b', 'textVi': 'Nên lắp tấm pin hoàn toàn dưới bóng râm cây cao để đạt công suất phát tối đa.', 'isTrue': False, 'explanationVi': 'b) Sai: Bị che bóng làm giảm mạnh dòng phát của chuỗi pin.'},
                {'key': 'c', 'textVi': 'Bộ Inverter đồng bộ điện áp, tần số và pha với lưới điện AC gia đình.', 'isTrue': True, 'explanationVi': 'c) Đúng: Đảm bảo hòa lưới an toàn.'},
                {'key': 'd', 'textVi': 'Không cần cầu chì hay aptomat phía DC vì dòng một chiều không bao giờ gây cháy nổ.', 'isTrue': False, 'explanationVi': 'd) Sai: Hồ quang DC rất nguy hiểm nên bắt buộc có thiết bị bảo vệ DC.'},
            ],
            core='Hiểu nguyên lí và an toàn điện mặt trời.',
            steps=['Bước 1: PV phát DC, Inverter đổi sang AC đồng bộ (a, c Đúng).', 'Bước 2: Tránh bóng râm và luôn bảo vệ phía DC (b, d Sai).'],
            mistake='Bỏ qua bảo vệ DC.', fix='Lắp đầy đủ MCB/cầu chì DC và chống sét lan truyền.', formula='PV (DC) → Inverter → AC',
        )
    if k == 'cncn_tf_motor_1p':
        return _make_tf(
            arch=k, topic='may_dien_khong_dong_bo', topic_vi='Bảo dưỡng động cơ quạt điện', bp_badge=bp_badge,
            stem='Một chiếc quạt bàn sử dụng động cơ không đồng bộ một pha có tụ điện khởi động và cầu chì nhiệt bên trong cuộn dây. Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'Tụ điện giúp tạo độ lệch pha dòng điện để rôto tự quay khi đóng điện.', 'isTrue': True, 'explanationVi': 'a) Đúng: Tạo từ trường quay mở máy.'},
                {'key': 'b', 'textVi': 'Khi kẹt trục cánh quạt, không bao giờ có nguy cơ nóng cháy cuộn dây.', 'isTrue': False, 'explanationVi': 'b) Sai: Rôto đứng yên làm dòng tăng mạnh gây quá nhiệt.'},
                {'key': 'c', 'textVi': 'Cầu chì nhiệt tự ngắt khi nhiệt độ cuộn dây vượt giới hạn an toàn để chống cháy.', 'isTrue': True, 'explanationVi': 'c) Đúng: Lớp bảo vệ quá nhiệt hữu hiệu.'},
                {'key': 'd', 'textVi': 'Nên dùng nước máy xịt rửa trực tiếp vào lõi đồng động cơ khi còn cắm điện.', 'isTrue': False, 'explanationVi': 'd) Sai: Nguy cơ điện giật và chập cháy nghiêm trọng.'},
            ],
            core='Vận hành an toàn động cơ gia dụng.',
            steps=['Bước 1: Tụ lệch pha mở máy; cầu chì nhiệt bảo vệ (a, c Đúng).', 'Bước 2: Kẹt trục dễ cháy cuộn dây, cấm xịt nước khi có điện (b, d Sai).'],
            mistake='Đấu tắt cầu chì nhiệt.', fix='Xử lý nguyên nhân kẹt trục/bạc đạn trước.', formula='Tụ → từ trường quay',
        )
    if k == 'cncn_tf_cad_cnc':
        return _make_tf(
            arch=k, topic='gia_cong_co_khi_cnc', topic_vi='Quy trình sản xuất trên máy CNC', bp_badge=bp_badge,
            stem='Một xưởng cơ khí chính xác lập trình đường chạy dao từ bản vẽ CAD sang mã G-code để gia công nắp hộp nhôm trên máy phay CNC. Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'Máy CNC có khả năng gia công lặp lại hàng loạt chi tiết với độ chính xác rất cao.', 'isTrue': True, 'explanationVi': 'a) Đúng: Điều khiển số tự động loại bỏ sai số thao tác thủ công.'},
                {'key': 'b', 'textVi': 'Khi máy đang chạy tự động, thợ có thể thò tay vào vùng quay dao để nhặt phoi.', 'isTrue': False, 'explanationVi': 'b) Sai: Vi phạm nghiêm trọng an toàn lao động.'},
                {'key': 'c', 'textVi': 'Kiểm tra mô phỏng đường chạy dao trên máy tính trước giúp phát hiện sớm va chạm dao – phôi.', 'isTrue': True, 'explanationVi': 'c) Đúng: Tiết kiệm phôi và bảo vệ trục chính.'},
                {'key': 'd', 'textVi': 'G-code là tên loại hợp kim nhôm dùng để chế tạo vỏ máy bay.', 'isTrue': False, 'explanationVi': 'd) Sai: G-code là ngôn ngữ lệnh điều khiển quỹ đạo chuyển động máy CNC.'},
            ],
            core='Nắm quy trình CAD/CAM/CNC an toàn.',
            steps=['Bước 1: Mô phỏng trước + độ lặp chính xác cao (a, c Đúng).', 'Bước 2: Không đưa tay vào vùng dao, G-code là mã lệnh (b, d Sai).'],
            mistake='Bỏ bước mô phỏng chạy thử.', fix='Đóng cửa bảo vệ trong suốt chu kì cắt.', formula='CAD → CAM (G-code) → CNC',
        )
    if k == 'cncn_tf_bjt_switch':
        return _make_tf(
            arch=k, topic='linh_kien_dien_tu_co_ban', topic_vi='Ứng dụng transistor làm khóa điện tử', bp_badge=bp_badge,
            stem='Một mạch đèn đêm tự động dùng cảm biến quang (LDR) kích transistor NPN để bật tắt rơ-le đèn LED. Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'Khi transistor làm việc ở chế độ khóa, nó chuyển giữa trạng thái ngắt và bão hòa.', 'isTrue': True, 'explanationVi': 'a) Đúng: Đóng/mở dòng tải qua cực C–E.'},
                {'key': 'b', 'textVi': 'Điện trở mắc nối tiếp chân Base (B) hoàn toàn dư thừa và nên tháo bỏ.', 'isTrue': False, 'explanationVi': 'b) Sai: Cần hạn dòng bảo vệ tiếp giáp B–E của transistor.'},
                {'key': 'c', 'textVi': 'Diode mắc song song ngược cực cuộn dây rơ-le giúp dập xung áp ngược bảo vệ transistor.', 'isTrue': True, 'explanationVi': 'c) Đúng: Diode flyback chống hỏng BJT khi ngắt cuộn cảm.'},
                {'key': 'd', 'textVi': 'Khi có dòng $I_B = 0$, transistor NPN lí tưởng ở chế độ bão hòa cho dòng $I_C$ lớn nhất.', 'isTrue': False, 'explanationVi': 'd) Sai: $I_B = 0$ là trạng thái ngắt ($I_C \\approx 0$).'},
            ],
            core='Hiểu nguyên lí khóa transistor điều khiển rơ-le.',
            steps=['Bước 1: Ngắt/bão hòa + diode dập xung ngược (a, c Đúng).', 'Bước 2: Cần điện trở hạn dòng B; $I_B=0$ thì ngắt (b, d Sai).'],
            mistake='Quên diode bảo vệ cuộn rơ-le.', fix='Mắc ngược diode song song cuộn cảm.', formula='Khóa BJT: ngắt ($I_B=0$) / bão hòa',
        )
    if k == 'cncn_tf_safety':
        return _make_tf(
            arch=k, topic='dien_gia_dinh_an_toan', topic_vi='An toàn mạng điện sinh hoạt', bp_badge=bp_badge,
            stem='Một hộ gia đình lắp đặt tủ điện tổng gồm aptomat chống rò (RCBO), dây tiếp địa bảo vệ PE và nhánh cấp riêng cho máy nước nóng. Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'RCBO vừa bảo vệ quá tải/ngắn mạch vừa ngắt mạch khi phát hiện dòng rò qua người hoặc vỏ máy.', 'isTrue': True, 'explanationVi': 'a) Đúng: RCBO kết hợp chức năng MCB và RCCB.'},
                {'key': 'b', 'textVi': 'Có thể thay dây chì đứt bằng dây đồng to hơn nhiều lần để khỏi mất công thay lại.', 'isTrue': False, 'explanationVi': 'b) Sai: Dây quá lớn mất khả năng cắt khi quá tải, gây cháy đường dây.'},
                {'key': 'c', 'textVi': 'Công tắc điều khiển đèn chiếu sáng nên lắp trên dây pha (dây nóng) để an toàn khi thay bóng.', 'isTrue': True, 'explanationVi': 'c) Đúng: Ngắt dây pha giúp đui đèn không còn điện áp nguy hiểm.'},
                {'key': 'd', 'textVi': 'Khi sửa chữa ổ cắm tại nhà, chỉ cần đeo găng tay vải khô là không cần ngắt aptomat nhánh.', 'isTrue': False, 'explanationVi': 'd) Sai: Bắt buộc cắt nguồn điện trước khi sửa chữa.'},
            ],
            core='Nắm nguyên tắc bảo vệ mạch điện hạ áp gia đình.',
            steps=['Bước 1: RCBO + công tắc trên dây pha là chuẩn an toàn (a, c Đúng).', 'Bước 2: Không thay dây chì quá cỡ và luôn ngắt nguồn khi sửa (b, d Sai).'],
            mistake='Đấu công tắc lên dây trung tính.', fix='Cắt nguồn trước mọi thao tác sửa điện.', formula='An toàn: ngắt nguồn + PE + RCBO',
        )
    if k == 'cncn_tf_electronics':
        return _make_tf(
            arch=k, topic='linh_kien_dien_tu_co_ban', topic_vi='Linh kiện điện tử trên mạch nguồn', bp_badge=bp_badge,
            stem='Khối nguồn DC một chiều cơ bản gồm máy biến áp hạ áp, cầu chỉnh lưu diode, tụ điện hóa lọc phẳng và IC ổn áp. Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'Cầu diode chuyển đổi điện áp AC đầu ra biến áp thành điện áp DC nhấp nháy.', 'isTrue': True, 'explanationVi': 'a) Đúng: Cầu 4 diode chỉnh lưu cả hai bán kì.'},
                {'key': 'b', 'textVi': 'Tụ điện hóa phân cực không cần quan tâm cực (+) và (−) khi hàn vào bo mạch.', 'isTrue': False, 'explanationVi': 'b) Sai: Hàn ngược cực tụ hóa dễ phồng nổ, hỏng mạch.'},
                {'key': 'c', 'textVi': 'IC ổn áp giúp điện áp đầu ra gần như cố định ngay cả khi dòng tải thay đổi trong giới hạn.', 'isTrue': True, 'explanationVi': 'c) Đúng: Ví dụ IC họ 7805 giữ mức ổn định 5 V.'},
                {'key': 'd', 'textVi': 'Tụ lọc có tác dụng cắt bỏ hoàn toàn nguồn điện DC và chỉ cho tín hiệu một chiều đi qua.', 'isTrue': False, 'explanationVi': 'd) Sai: Tụ nạp xả giúp làm phẳng độ gợn sóng, không chặn DC mắc song song.'},
            ],
            core='Phân tích chức năng từng khối của mạch nguồn DC.',
            steps=['Bước 1: Cầu diode chỉnh lưu, IC ổn áp giữ mức áp (a, c Đúng).', 'Bước 2: Tụ hóa phân cực bắt buộc đúng chiều (+)/(−) (b, d Sai).'],
            mistake='Hàn ngược cực tụ hóa.', fix='Kiểm tra vạch sọc âm (−) trên thân tụ trước khi hàn.', formula='AC → Chỉnh lưu → Lọc → Ổn áp',
        )
    if k == 'cncn_tf_drawing':
        return _make_tf(
            arch=k, topic='ban_ve_ky_thuat_co_khi', topic_vi='Đọc bản vẽ kỹ thuật cơ khí', bp_badge=bp_badge,
            stem='Một chi tiết gối đỡ bằng gang được biểu diễn trên bản vẽ kỹ thuật theo tiêu chuẩn TCVN. Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'Đường bao thấy và cạnh thấy của chi tiết được vẽ bằng nét liền đậm.', 'isTrue': True, 'explanationVi': 'a) Đúng: Quy chuẩn nét vẽ kỹ thuật TCVN.'},
                {'key': 'b', 'textVi': 'Đường tâm và trục đối xứng của lỗ tròn được vẽ bằng nét đứt mảnh.', 'isTrue': False, 'explanationVi': 'b) Sai: Đường tâm dùng nét gạch chấm mảnh; nét đứt dùng cho cạnh khuất.'},
                {'key': 'c', 'textVi': 'Tỉ lệ 1:2 nghĩa là kích thước vẽ trên giấy nhỏ bằng một nửa kích thước thực tế, nhưng con số kích thước vẫn ghi giá trị thật.', 'isTrue': True, 'explanationVi': 'c) Đúng: Con số kích thước luôn phản ánh kích thước thực của chi tiết.'},
                {'key': 'd', 'textVi': 'Mặt cắt rời dùng để thể hiện đầy đủ hình dáng rỗng bên trong bằng cách xóa hết đường gióng.', 'isTrue': False, 'explanationVi': 'd) Sai: Mặt cắt biểu diễn phần vật thể nằm trên mặt phẳng cắt, vẫn giữ quy ước nét chuẩn.'},
            ],
            core='Áp dụng đúng quy ước nét vẽ, tỉ lệ và kích thước TCVN.',
            steps=['Bước 1: Nét liền đậm cho cạnh thấy; số kích thước luôn là giá trị thật (a, c Đúng).', 'Bước 2: Đường tâm là nét gạch chấm mảnh (b, d Sai).'],
            mistake='Nhân chia con số kích thước theo tỉ lệ bản vẽ.', fix='Chỉ thu phóng hình vẽ, giữ nguyên con số kích thước thật.', formula='TCVN: tỉ lệ chỉ áp lên hình',
        )
    if k == 'cncn_tf_logic':
        return _make_tf(
            arch=k, topic='dien_tu_so_co_ban', topic_vi='Mạch logic tổ hợp báo cháy đơn giản', bp_badge=bp_badge,
            stem='Một tủ báo cháy dùng 2 cảm biến khói A và nhiệt B (mức 1 khi có sự cố) đưa vào mạch điều khiển còi báo động. Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'Dùng cổng OR thì chỉ cần có khói HOẶC có nhiệt cao là còi sẽ kêu.', 'isTrue': True, 'explanationVi': 'a) Đúng: Y = A + B.'},
                {'key': 'b', 'textVi': 'Dùng cổng AND sẽ kích hoạt còi ngay khi chỉ có một trong hai cảm biến báo mức 1.', 'isTrue': False, 'explanationVi': 'b) Sai: Cổng AND đòi hỏi đồng thời A = 1 và B = 1.'},
                {'key': 'c', 'textVi': 'Cổng NOT đảo trạng thái tín hiệu từ mức 0 sang 1 và từ mức 1 sang 0.', 'isTrue': True, 'explanationVi': 'c) Đúng: Phép đảo logic cơ bản.'},
                {'key': 'd', 'textVi': 'Trong hệ số nhị phân, chữ số chỉ gồm ba ký hiệu là 0, 1 và 2.', 'isTrue': False, 'explanationVi': 'd) Sai: Hệ nhị phân chỉ dùng hai chữ số 0 và 1.'},
            ],
            core='Phân biệt phép toán logic AND, OR, NOT.',
            steps=['Bước 1: OR (chỉ cần 1 đúng), NOT đảo mức (a, c Đúng).', 'Bước 2: AND cần cả hai cùng mức 1 (b, d Sai).'],
            mistake='Nhầm OR và AND trong điều kiện an toàn.', fix='Viết thử bảng chân trị 4 dòng.', formula='OR: A+B; AND: A·B',
        )
    # cncn_tf_machining
    return _make_tf(
        arch='cncn_tf_machining', topic='gia_cong_co_khi_cnc', topic_vi='Nhiệt luyện & gia công vật liệu cơ khí', bp_badge=bp_badge,
        stem='Một xưởng chế tạo bánh răng thép lựa chọn quy trình tiện, phay rãnh răng và nhiệt luyện bề mặt trước khi lắp ráp. Xét tính Đúng / Sai của 4 nhận định sau:',
        statements=[
            {'key': 'a', 'textVi': 'Tôi bề mặt kết hợp ram giúp bánh răng vừa cứng chống mài mòn bên ngoài vừa dẻo dai phần lõi.', 'isTrue': True, 'explanationVi': 'a) Đúng: Đảm bảo độ bền va đập và tuổi thọ răng.'},
            {'key': 'b', 'textVi': 'Trong quá trình phay mặt phẳng, phôi luôn quay tròn tốc độ cao còn dao phay đứng yên hoàn toàn.', 'isTrue': False, 'explanationVi': 'b) Sai: Khi phay, dao phay quay tròn còn phôi chuyển động tịnh tiến.'},
            {'key': 'c', 'textVi': 'Sử dụng dung dịch trơn nguội khi cắt gọt giúp giảm nhiệt ma sát và kéo dài tuổi thọ mảnh dao.', 'isTrue': True, 'explanationVi': 'c) Đúng: Giảm mài mòn dụng cụ và cải thiện độ nhẵn bề mặt.'},
            {'key': 'd', 'textVi': 'Thép carbon có hàm lượng carbon càng thấp thì độ cứng sau khi tôi càng cao vượt trội.', 'isTrue': False, 'explanationVi': 'd) Sai: Hàm lượng carbon tăng hợp lý mới nâng được độ cứng khi tôi.'},
        ],
        core='Nắm nguyên lí nhiệt luyện và cắt gọt kim loại.',
        steps=['Bước 1: Tôi bề mặt + dung dịch trơn nguội giúp bền chi tiết và dao (a, c Đúng).', 'Bước 2: Phay thì dao quay tròn (b, d Sai).'],
        mistake='Nhầm chuyển động tiện và phay.', fix='Ghi nhớ đặc trưng nguyên công gia công.', formula='Tôi + ram: cứng ngoài, dai lõi',
    )


def build_expanded_cong_nghe_nn(
    rng: random.Random,
    *,
    q_format: str,
    bp_badge: str,
    slot_index: int,
    used_archetypes: set[str] | None,
) -> dict[str, Any] | None:
    if q_format == 'SHORT_ANSWER':
        pool = [
            'cnnn_sa_lime_mass', 'cnnn_sa_npk_n', 'cnnn_sa_fcr_feed',
            'cnnn_sa_drip_water', 'cnnn_sa_plant_density', 'cnnn_sa_fish_stock',
            'cnnn_sa_vaccine_dose', 'cnnn_sa_livestock_ration', 'cnnn_sa_seed_mass',
            'cnnn_sa_harvest_dry', 'cnnn_sa_npk_k', 'cnnn_sa_greenhouse_area',
        ]
        k = _pick_fresh(rng, pool, used_archetypes, slot_index)
        if k == 'cnnn_sa_lime_mass':
            ha = rng.choice([2, 3, 4, 5])
            rate = rng.choice([300, 400, 500, 600])
            return _make_sa(
                arch=k, topic='dat_trong_va_phan_bon', topic_vi='Cải tạo đất trồng bằng vôi', bp_badge=bp_badge,
                stem=f'Vườn cây ăn quả diện tích {ha} ha có đất chua cần bón vôi nông nghiệp định mức {rate} kg/ha. Tổng khối lượng vôi cần chuẩn bị là bao nhiêu kg?',
                canonical=str(ha * rate), rounding='Điền số nguyên (đơn vị kg).',
                core='Nhân diện tích với định mức bón.',
                steps=[f'Bước 1: $m = {ha} \\times {rate} = {ha*rate}$ kg.'],
                mistake='Nhầm đơn vị tấn và kg.', fix='Đề cho kg/ha và hỏi kg nên nhân trực tiếp.', formula='$m = S \\cdot D$',
            )
        if k == 'cnnn_sa_npk_n':
            bag = rng.choice([50, 100, 200])
            pct = rng.choice([12, 16, 18, 20])
            n_kg = int(bag * pct // 100)
            return _make_sa(
                arch=k, topic='dat_trong_va_phan_bon', topic_vi='Tính lượng dinh dưỡng đạm trong phân NPK', bp_badge=bp_badge,
                stem=f'Một lô phân bón hỗn hợp NPK (16-16-8) có khối lượng {bag} kg, riêng hàm lượng đạm (N) thực tế theo lô kiểm nghiệm là {pct}%. Tổng khối lượng đạm nguyên chất N chứa trong lô phân bằng bao nhiêu kg?',
                canonical=str(n_kg), rounding='Điền số nguyên (đơn vị kg).',
                core='Tính phần trăm khối lượng nguyên tố dinh dưỡng.',
                steps=[f'Bước 1: $m_N = {bag} \\times {pct}\\% = {n_kg}$ kg.'],
                mistake='Nhân cả 3 chỉ số N-P-K.', fix='Chỉ lấy tỉ lệ % của N.', formula='$m_N = m_{phan} \\cdot \\%N$',
            )
        if k == 'cnnn_sa_fcr_feed':
            gain = rng.choice([100, 150, 200])
            fcr = rng.choice([1.4, 1.5, 1.6, 1.8])
            feed = int(round(gain * fcr))
            return _make_sa(
                arch=k, topic='chan_nuoi_va_thu_y', topic_vi='Hệ số chuyển đổi thức ăn (FCR)', bp_badge=bp_badge,
                stem=f'Một đàn gà thịt tăng thêm tổng khối lượng {gain} kg với hệ số chuyển đổi thức ăn FCR = {str(fcr).replace(".", ",")}. Tổng lượng thức ăn tiêu thụ là bao nhiêu kg?',
                canonical=str(feed), rounding='Điền số nguyên (đơn vị kg).',
                core='Áp dụng $FCR = m_{thuc\\,an} / m_{tang\\,trong}$.',
                steps=[f'Bước 1: $m_{{thuc\\,an}} = {gain} \\times {fcr} = {feed}$ kg.'],
                mistake='Chia ngược khối lượng cho FCR.', fix='FCR luôn lớn hơn 1 ở vật nuôi lấy thịt.', formula='$m_{ta} = m_{tt} \\cdot FCR$',
            )
        if k == 'cnnn_sa_drip_water':
            n_tree = rng.choice([40, 50, 60, 80])
            l_each = rng.choice([4, 5, 6, 8])
            return _make_sa(
                arch=k, topic='cong_nghe_cao_trong_trot', topic_vi='Tưới nhỏ giọt tiết kiệm nước', bp_badge=bp_badge,
                stem=f'Hệ thống tưới nhỏ giọt cấp cho {n_tree} gốc dưa lưới trong nhà màng, mỗi gốc nhận {l_each} lít nước mỗi ngày. Tổng lượng nước tiêu thụ trong một ngày là bao nhiêu lít?',
                canonical=str(n_tree * l_each), rounding='Điền số nguyên (đơn vị lít).',
                core='Nhân số gốc cây với định mức nước từng gốc.',
                steps=[f'Bước 1: $V = {n_tree} \\times {l_each} = {n_tree*l_each}$ lít.'],
                mistake='Nhân sai đơn vị m³ và lít.', fix='Tính trực tiếp theo đơn vị lít.', formula='$V = N \\cdot v_1$',
            )
        if k == 'cnnn_sa_plant_density':
            len_m = rng.choice([10, 12, 15, 20])
            wid_m = rng.choice([6, 8, 10])
            # mật độ 5 cây / m2
            dens = rng.choice([2, 4, 5])
            return _make_sa(
                arch=k, topic='cong_nghe_cao_trong_trot', topic_vi='Tính mật độ gieo trồng rau an toàn', bp_badge=bp_badge,
                stem=f'Một nhà lưới hình chữ nhật dài {len_m} m, rộng {wid_m} m trồng rau ăn lá với mật độ {dens} cây/m². Số cây giống tối đa bố trí trên diện tích trên là bao nhiêu cây?',
                canonical=str(len_m * wid_m * dens), rounding='Điền số nguyên.',
                core='Tính diện tích nhà lưới rồi nhân mật độ.',
                steps=[f'Bước 1: $S = {len_m} \\times {wid_m} = {len_m*wid_m}$ m².', f'Bước 2: Số cây = ${len_m*wid_m} \\times {dens} = {len_m*wid_m*dens}$.'],
                mistake='Quên tính diện tích mà dùng chu vi.', fix='Mật độ tính trên mét vuông (diện tích).', formula='$N = S \\cdot d$',
            )
        if k == 'cnnn_sa_fish_stock':
            area = rng.choice([100, 150, 200, 250])
            per_m2 = rng.choice([2, 3, 4])
            return _make_sa(
                arch=k, topic='moi_truong_nuoi_thuy_san', topic_vi='Mật độ thả giống cá nước ngọt', bp_badge=bp_badge,
                stem=f'Một ao nuôi thủy sản diện tích mặt nước {area} m² thả cá giống theo mật độ khuyến cáo {per_m2} con/m². Tổng số cá giống cần thả là bao nhiêu con?',
                canonical=str(area * per_m2), rounding='Điền số nguyên.',
                core='Nhân diện tích ao với mật độ thả giống.',
                steps=[f'Bước 1: Số cá = ${area} \\times {per_m2} = {area*per_m2}$ con.'],
                mistake='Chia ngược diện tích cho mật độ.', fix='Diện tích lớn hơn thì số con giống tăng tỉ lệ thuận.', formula='$N = S \\cdot M$',
            )
        if k == 'cnnn_sa_vaccine_dose':
            heads = rng.choice([40, 50, 80, 120])
            ml = rng.choice([2, 3, 5])
            return _make_sa(
                arch=k, topic='chan_nuoi_va_thu_y', topic_vi='Định mức tiêm phòng vắc-xin vật nuôi', bp_badge=bp_badge,
                stem=f'Một trại chăn nuôi tiêm phòng định kỳ cho {heads} con lợn, mỗi liều tiêu chuẩn là {ml} ml. Tổng thể tích vắc-xin tối thiểu cần chuẩn bị là bao nhiêu ml?',
                canonical=str(heads * ml), rounding='Điền số nguyên (đơn vị ml).',
                core='Nhân số cá thể với thể tích mỗi liều.',
                steps=[f'Bước 1: $V = {heads} \\times {ml} = {heads*ml}$ ml.'],
                mistake='Nhân sai số con.', fix='Kiểm tra đơn vị ml.', formula='$V = n \\cdot v_{lieu}$',
            )
        if k == 'cnnn_sa_livestock_ration':
            cows = rng.choice([8, 10, 12, 15])
            kg_day = rng.choice([12, 15, 18, 20])
            return _make_sa(
                arch=k, topic='chan_nuoi_va_thu_y', topic_vi='Khẩu phần cỏ xanh trong chăn nuôi bò sữa', bp_badge=bp_badge,
                stem=f'Một trang trại nuôi {cows} con bò sữa, khẩu phần cỏ xanh mỗi con trung bình {kg_day} kg/ngày. Tổng khối lượng cỏ xanh cần cung cấp mỗi ngày là bao nhiêu kg?',
                canonical=str(cows * kg_day), rounding='Điền số nguyên (đơn vị kg).',
                core='Nhân quy mô đàn với định mức khẩu phần/con.',
                steps=[f'Bước 1: Tổng cỏ = ${cows} \\times {kg_day} = {cows*kg_day}$ kg.'],
                mistake='Quên nhân cho đủ số con trong đàn.', fix='Đảm bảo đơn vị kg/ngày.', formula='$M = n \\cdot m_1$',
            )
        if k == 'cnnn_sa_seed_mass':
            ha = rng.choice([2, 3, 4])
            kg_ha = rng.choice([80, 100, 120])
            return _make_sa(
                arch=k, topic='giong_cay_trong_va_bao_ve', topic_vi='Tính lượng lúa giống gieo sạ', bp_badge=bp_badge,
                stem=f'Mức gieo sạ lúa giống xác nhận bằng máy là {kg_ha} kg/ha. Để gieo đủ cho cánh đồng diện tích {ha} ha cần bao nhiêu kg thóc giống?',
                canonical=str(ha * kg_ha), rounding='Điền số nguyên (đơn vị kg).',
                core='Nhân diện tích gieo sạ với định mức giống.',
                steps=[f'Bước 1: $m = {ha} \\times {kg_ha} = {ha*kg_ha}$ kg.'],
                mistake='Chia thay vì nhân.', fix='Kiểm tra đơn vị kg/ha × ha = kg.', formula='$m = S \\cdot d$',
            )
        if k == 'cnnn_sa_harvest_dry':
            fresh = rng.choice([500, 600, 800, 1000])
            loss_pct = rng.choice([15, 20, 25])
            dry = fresh * (100 - loss_pct) // 100
            return _make_sa(
                arch=k, topic='bao_quan_che_bien_nong_san', topic_vi='Tổn hao khối lượng khi phơi sấy nông sản', bp_badge=bp_badge,
                stem=f'Sau khi thu hoạch {fresh} kg ngô hạt tươi, nông trại sấy khô làm giảm {loss_pct}% khối lượng do bốc hơi ẩm. Khối lượng ngô hạt khô thu được là bao nhiêu kg?',
                canonical=str(dry), rounding='Điền số nguyên (đơn vị kg).',
                core='Lấy khối lượng tươi trừ đi phần ẩm bốc hơi.',
                steps=[f'Bước 1: $m_{{kho}} = {fresh} \\times (1 - {loss_pct}/100) = {dry}$ kg.'],
                mistake='Trả nhầm phần khối lượng nước bay hơi.', fix='Đọc kỹ đề hỏi lượng khô còn lại.', formula='$m_{kho} = m_0(1 - \\%hao)$',
            )
        if k == 'cnnn_sa_npk_k':
            m_fert = rng.choice([50, 100, 150, 200])
            k_pct = rng.choice([8, 10, 12, 16])
            return _make_sa(
                arch=k, topic='dat_trong_va_phan_bon', topic_vi='Hàm lượng kali trong phân bón phức hợp', bp_badge=bp_badge,
                stem=f'Một bao phân bón hữu cơ khoáng nặng {m_fert} kg có tỉ lệ kali ($K_2O$) là {k_pct}%. Khối lượng $K_2O$ cung cấp cho đất bằng bao nhiêu kg?',
                canonical=str(m_fert * k_pct // 100), rounding='Điền số nguyên (đơn vị kg).',
                core='Nhân khối lượng phân với tỉ lệ % kali.',
                steps=[f'Bước 1: $m_{{K2O}} = {m_fert} \\times {k_pct}\\% = {m_fert*k_pct//100}$ kg.'],
                mistake='Quên chia 100 khi tính phần trăm.', fix='10% tương ứng hệ số 0,1.', formula='$m = M \\cdot \\%K_2O$',
            )
        # cnnn_sa_greenhouse_area
        l_m = rng.choice([12, 16, 20])
        w_m = rng.choice([5, 6, 8])
        return _make_sa(
            arch=k, topic='lam_nghiep_ben_vung', topic_vi='Quy hoạch diện tích vườn ươm cây lâm nghiệp', bp_badge=bp_badge,
            stem=f'Một vườn ươm giống keo lai hình chữ nhật có chiều dài {l_m} m và chiều rộng {w_m} m. Diện tích mặt bằng khu vườn ươm là bao nhiêu m²?',
            canonical=str(l_m * w_m), rounding='Điền số nguyên (đơn vị m²).',
            core='Tính diện tích hình chữ nhật $S = d \\cdot r$.',
            steps=[f'Bước 1: $S = {l_m} \\times {w_m} = {l_m*w_m}$ m².'],
            mistake='Nhầm chu vi với diện tích.', fix='Đơn vị m² là tích hai cạnh.', formula='$S = a \\cdot b$',
        )

    if q_format == 'MULTIPLE_CHOICE':
        pool = [
            'cnnn_mcq_ipm', 'cnnn_mcq_tissue_culture', 'cnnn_mcq_forest_fsc',
            'cnnn_mcq_biogas', 'cnnn_mcq_biosecurity', 'cnnn_mcq_heterosis',
            'cnnn_mcq_crop_rotation', 'cnnn_mcq_cold_chain', 'cnnn_mcq_drip_benefit',
            'cnnn_mcq_compost', 'cnnn_mcq_seed_dormancy', 'cnnn_mcq_aqua_do',
            'cnnn_mcq_soil_salinity', 'cnnn_mcq_organic_mulch',
            'cnnn_mcq_greenhouse_net', 'cnnn_mcq_bio_fertilizer', 'cnnn_mcq_vaccine_cold',
            'cnnn_mcq_pruning_canopy', 'cnnn_mcq_seed_germination', 'cnnn_mcq_traceability',
        ]
        k = _pick_fresh(rng, pool, used_archetypes, slot_index)
        specs: dict[str, tuple[str, str, str, list[str], list[str], str, list[str], str, str, str]] = {
            'cnnn_mcq_greenhouse_net': (
                'cong_nghe_cao_trong_trot', 'Tác dụng lưới che nắng nhà kính',
                'Vào mùa hè cường độ nắng gắt, sử dụng lưới cắt nắng hợp lí cho vườn ươm lan giúp đạt hiệu quả nào?',
                ['Giảm nhiệt độ quá cao và tránh cháy lá non, vẫn giữ ánh sáng tán xạ cho quang hợp', 'Ngăn hoàn toàn 100% ánh sáng suốt nhiều tháng', 'Tăng gấp đôi độ mặn của giá thể', 'Thay thế toàn bộ nhu cầu tưới nước cho cây'],
                ['Chính xác: Lưới cắt nắng điều tiết cường độ bức xạ phù hợp ngưỡng sinh lí của cây.', 'Mất ánh sáng hoàn toàn cây không quang hợp được.', 'Không làm mặn giá thể.', 'Cây vẫn cần tưới ẩm đầy đủ.'],
                'Điều tiết vi khí hậu bằng vật liệu che phủ.', ['Bước 1: Cây ưa bóng một phần cần cường độ sáng dịu hơn trưa hè.'],
                'Dùng lưới quá dày gây còi cọc.', 'Chọn tỉ lệ cắt nắng theo loài cây.', 'Giảm cháy lá + giữ tán xạ',
            ),
            'cnnn_mcq_bio_fertilizer': (
                'dat_trong_va_phan_bon', 'Phân bón vi sinh vật',
                'Thành phần đặc trưng làm nên công dụng cải tạo đất của phân bón vi sinh khác với phân hóa học đơn thuần là gì?',
                ['Chứa chủng vi sinh vật có ích sống (cố định đạm, phân giải lân/xenlulozo)', 'Chứa nồng độ axit mạnh để làm chai đất', 'Chỉ chứa nước cất tinh khiết', 'Chứa nhựa tổng hợp khó phân hủy'],
                ['Chính xác: Vi sinh vật có lợi giúp chuyển hóa dinh dưỡng khó tiêu thành dạng cây dễ hấp thu.', 'Không chứa axit mạnh.', 'Không phải nước cất.', 'Không chứa nhựa.'],
                'Phân biệt phân vi sinh và phân vô cơ.', ['Bước 1: Vi sinh vật sống phân giải hữu cơ và tăng hoạt tính sinh học đất.'],
                'Phơi phân vi sinh dưới nắng gắt trước khi bón.', 'Tránh ánh nắng trực tiếp và không trộn chung thuốc diệt nấm.', 'Vi sinh có lợi → tăng dễ tiêu',
            ),
            'cnnn_mcq_vaccine_cold': (
                'chan_nuoi_va_thu_y', 'Bảo quản vắc-xin thú y',
                'Vì sao phần lớn vắc-xin thú y phải được vận chuyển và bảo quản trong dây chuyền lạnh (thường 2–8 °C)?',
                ['Giữ hoạt lực kháng nguyên ổn định và tránh làm hỏng sinh phẩm sinh học', 'Để biến vắc-xin thành kháng sinh tổng hợp', 'Nhằm tăng thể tích chai thuốc gấp đôi', 'Vì vắc-xin chỉ hòa tan được trong nước sôi'],
                ['Chính xác: Nhiệt độ cao làm bất hoạt kháng nguyên khiến tiêm phòng mất tác dụng.', 'Vắc-xin không biến thành kháng sinh.', 'Không đổi thể tích.', 'Nước sôi phá hủy vắc-xin.'],
                'Tuân thủ bảo quản sinh phẩm thú y.', ['Bước 1: Theo dõi nhiệt kế tủ bảo quản 2–8 °C liên tục.'],
                'Để vắc-xin ngoài nắng khi đi tiêm đàn.', 'Luôn dùng thùng đá giữ lạnh và lọ pha dùng hết trong buổi.', 'Dây chuyền lạnh 2–8 °C',
            ),
            'cnnn_mcq_pruning_canopy': (
                'giong_cay_trong_va_bao_ve', 'Kĩ thuật tỉa cành tạo tán',
                'Việc tỉa bỏ cành sâu bệnh, cành vượt và cành tăm bên trong tán cây ăn quả mang lại lợi ích nào?',
                ['Tán thông thoáng, đón sáng đều và tập trung dinh dưỡng nuôi quả', 'Làm giảm hoàn toàn khả năng quang hợp của cây', 'Tạo điều kiện ẩm tối cho nấm bệnh bùng phát', 'Buộc cây ngừng ra hoa vĩnh viễn'],
                ['Chính xác: Thông thoáng giúp hạn chế ẩm độ nấm bệnh và tăng chất lượng quả.', 'Giữ cành lá khỏe đón nắng hiệu quả hơn.', 'Tỉa tán giúp GIẢM ẩm tối.', 'Giúp phân hóa mầm hoa đồng đều hơn.'],
                'Áp dụng biện pháp canh tác phòng bệnh.', ['Bước 1: Bỏ cành vô hiệu để dinh dưỡng dồn vào cành mang quả.'],
                'Tỉa quá mạnh lúc cây đang đậu quả non.', 'Tỉa định kì sau thu hoạch.', 'Thông thoáng → tập trung nuôi quả',
            ),
            'cnnn_mcq_seed_germination': (
                'giong_cay_trong_va_bao_ve', 'Kiểm nghiệm tỉ lệ nảy mầm hạt giống',
                'Gieo thử 100 hạt giống rau trong khay ẩm chuẩn, sau 5 ngày có 88 hạt nảy mầm khỏe. Tỉ lệ nảy mầm của lô hạt là bao nhiêu?',
                ['88%', '12%', '44%', '98%'],
                ['Chính xác: $(88 / 100) \\times 100\\% = 88\\%$.', '12% là tỉ lệ hạt không nảy mầm.', 'Nhầm chia đôi số hạt.', 'Đếm sai số hạt.'],
                'Tính chỉ tiêu chất lượng hạt giống.', ['Bước 1: Tỉ lệ nảy mầm = (số hạt nảy mầm / tổng số hạt thử) × 100%.'],
                'Tính nhầm tỉ lệ hỏng.', 'Đối chiếu mẫu gieo chuẩn.', '$88/100 = 88\\%$',
            ),
            'cnnn_mcq_traceability': (
                'bao_quan_che_bien_nong_san', 'Truy xuất nguồn gốc nông sản sạch',
                'Nhật ký điện tử và mã QR truy xuất nguồn gốc trên bao bì nông sản VietGAP/GlobalGAP nhằm mục đích chính nào?',
                ['Minh bạch quy trình sản xuất, thời gian cách li phân – thuốc và nâng cao niềm tin người tiêu dùng', 'Thay thế hoàn toàn việc kiểm định chất lượng thực tế', 'Kéo dài thời gian hư hỏng vô hạn cho rau tươi', 'Miễn toàn bộ quy định bảo vệ môi trường'],
                ['Chính xác: Mã QR giúp người mua và cơ quan quản lí theo dõi đủ thông tin từng lô hàng.', 'Vẫn cần kiểm nghiệm mẫu thực tế.', 'Không làm rau bất tử.', 'Vẫn tuân thủ chuẩn môi trường.'],
                'Hiểu giá trị truy xuất nguồn gốc trong chuỗi cung ứng.', ['Bước 1: Ghi nhật ký trung thực từ giống, chăm sóc đến thu hoạch.'],
                'In mã QR nhưng không ghi nhật ký lô thật.', 'Đồng bộ mã lô và ngày thu hoạch.', 'Minh bạch → tin cậy',
            ),
            'cnnn_mcq_ipm': (
                'giong_cay_trong_va_bao_ve', 'Quản lý dịch hại tổng hợp (IPM)',
                'Trong quy trình phòng trừ dịch hại tổng hợp (IPM) cho lúa, biện pháp nào được ưu tiên hàng đầu trước khi cân nhắc thuốc hóa học?',
                ['Sử dụng giống kháng sâu bệnh và bảo vệ thiên địch tự nhiên', 'Phun thuốc trừ sâu phổ rộng định kỳ mỗi tuần', 'Tăng gấp đôi phân đạm để cây mọc dày hơn', 'Rút cạn nước ruộng rồi đốt rơm rạ giữa mùa vụ'],
                ['Chính xác: IPM ưu tiên giải pháp sinh học, canh tác bền vững và chỉ dùng hóa học khi vượt ngưỡng kinh tế.', 'Phun định kỳ gây kháng thuốc và mất thiên địch.', 'Thừa đạm làm lá mềm, dễ bị rầy nâu tấn công.', 'Gây ô nhiễm và mất hữu cơ đất.'],
                'Áp dụng thứ bậc ưu tiên của IPM.', ['Bước 1: Ưu tiên giống kháng + canh tác + thiên địch.', 'Bước 2: Hóa học là biện pháp cuối cùng.'],
                'Phun thuốc hóa học phòng ngừa thường xuyên.', 'IPM bền vững dựa vào cân bằng sinh thái.', 'Ưu tiên sinh học > hóa học',
            ),
            'cnnn_mcq_tissue_culture': (
                'cong_nghe_cao_trong_trot', 'Nhân giống in vitro cây trồng',
                'Ưu điểm nổi bật nhất của công nghệ nuôi cấy mô tế bào thực vật so với gieo hạt truyền thống là gì?',
                ['Nhân nhanh số lượng lớn cây giống sạch bệnh, đồng đều di truyền', 'Làm cây thay đổi ngẫu nhiên nhiều kiểu hình mới khác mẹ', 'Không cần kiểm soát vô trùng môi trường nuôi', 'Chỉ áp dụng được cho cây một năm'],
                ['Chính xác: Nhân giống vô tính in vitro tạo quần thể đồng nhất, sạch mầm bệnh virus.', 'Tạo biến dị lớn là đặc trưng sinh sản hữu tính.', 'Phải đảm bảo điều kiện vô trùng nghiêm ngặt.', 'Áp dụng rất mạnh cho cây lâu năm, lan, chuối.'],
                'Hiểu bản chất nhân giống vô tính in vitro.', ['Bước 1: Chọn đỉnh sinh trưởng sạch bệnh → nuôi trên môi trường vô trùng.'],
                'Nhầm nuôi cấy mô với lai hữu tính.', 'Đồng đều kiểu gen và sạch bệnh.', 'In vitro = nhân nhanh, sạch bệnh',
            ),
            'cnnn_mcq_forest_fsc': (
                'lam_nghiep_ben_vung', 'Bảo vệ & phát triển rừng bền vững',
                'Hoạt động nào dưới đây góp phần trực tiếp nhất vào mục tiêu phát triển lâm nghiệp bền vững và giữ độ ẩm đất dốc?',
                ['Trồng rừng gỗ lớn xen canh, khoanh nuôi tái sinh tự nhiên và phòng cháy chữa cháy rừng', 'Đốt phá rừng tự nhiên để trồng độc canh cây ngắn ngày', 'Khai thác trắng toàn bộ diện tích rừng phòng hộ đầu nguồn', 'Xả rác thải nhựa dọc bìa rừng'],
                ['Chính xác: Kết hợp khoanh nuôi tái sinh và trồng rừng gỗ lớn giúp bảo vệ đất và đa dạng sinh học.', 'Đốt phá gây xói mòn, lũ quét.', 'Khai thác trắng rừng phòng hộ trái quy định bảo vệ.', 'Gây suy thoái hệ sinh thái rừng.'],
                'Xác định giải pháp lâm nghiệp bền vững.', ['Bước 1: Tán rừng nhiều tầng giảm xói mòn và điều tiết nguồn nước.'],
                'Đánh đồng khai thác gỗ nhanh với phát triển bền vững.', 'Giữ độ che phủ rừng đa tầng.', 'Khoanh nuôi + tái sinh',
            ),
            'cnnn_mcq_biogas': (
                'chan_nuoi_va_thu_y', 'Xử lý chất thải chăn nuôi bằng hầm biogas',
                'Lợi ích kép của việc xử lý phân chuồng chăn nuôi bằng bể ủ kị khí biogas là gì?',
                ['Giảm ô nhiễm mùi hôi, mầm bệnh và thu hồi khí đốt sinh học sạch', 'Tạo ra nguồn nước uống trực tiếp không cần lọc', 'Loại bỏ hoàn toàn mọi nguyên tố khoáng trong phân bón', 'Tăng lượng phát thải khí mê-tan tự do ra khí quyển'],
                ['Chính xác: Phân hủy kị khí chuyển chất hữu cơ thành khí sinh học CH₄ để đun nấu/phát điện.', 'Nước sau biogas vẫn cần xử lý sinh học trước khi xả.', 'Bã thải vẫn giàu dinh dưỡng khoáng để bón cây.', 'Thu giữ CH₄ làm giảm phát thải tự do.'],
                'Nắm cơ chế lên men kị khí biogas.', ['Bước 1: Vi sinh vật kị khí phân giải chất thải → CH₄ + bã hữu cơ.'],
                'Nhầm biogas phát thải thêm mê-tan ra trời.', 'Thu hồi năng lượng + xử lý ô nhiễm.', 'Kị khí → khí CH₄ sạch',
            ),
            'cnnn_mcq_biosecurity': (
                'chan_nuoi_va_thu_y', 'Chăn nuôi an toàn sinh học',
                'Biện pháp nào phản ánh đúng nguyên tắc an toàn sinh học trong trang trại chăn nuôi hiện đại?',
                ['Khử trùng phương tiện, kiểm soát người ra vào và tiêm phòng đầy đủ theo lịch', 'Để gia súc tự do tiếp xúc với động vật hoang dã chưa rõ nguồn gốc', 'Mua con giống trôi nổi không có giấy kiểm dịch thú y', 'Dùng kháng sinh liều cao trộn thường xuyên vào thức ăn để phòng bệnh'],
                ['Chính xác: Cách ly, vệ sinh tiêu độc và tiêm phòng là trụ cột an toàn sinh học.', 'Tăng nguy cơ lây nhiễm dịch chéo.', 'Dễ mang mầm bệnh từ bên ngoài vào trại.', 'Gây kháng kháng sinh nguy hiểm.'],
                'Phân biệt phòng bệnh chủ động với lạm dụng thuốc.', ['Bước 1: Ngăn mầm bệnh xâm nhập bằng khử trùng + kiểm dịch + vắc-xin.'],
                'Coi kháng sinh thường xuyên là an toàn sinh học.', 'Phòng bệnh từ cổng trại.', 'Kiểm dịch + Tiêu độc + Vắc-xin',
            ),
            'cnnn_mcq_heterosis': (
                'giong_cay_trong_va_bao_ve', 'Ưu thế lai ở giống vật nuôi – cây trồng',
                'Hiện tượng con lai đời F1 có sức sống, tốc độ sinh trưởng và năng suất vượt trội hơn hẳn bố mẹ thuần chủng được gọi là gì?',
                ['Ưu thế lai', 'Thoái hóa giống', 'Đột biến bất lợi', 'Cách li sinh sản'],
                ['Chính xác: Ưu thế lai phát huy mạnh nhất ở F1 và giảm dần ở các đời sau.', 'Thoái hóa giống xảy ra khi tự thụ phấn/giao phối cận huyết.', 'Không phải đột biến bất lợi.', 'Không phải cách li sinh sản.'],
                'Nhận diện khái niệm ưu thế lai trong chọn giống.', ['Bước 1: Lai hai dòng thuần khác xa nhau thu được F1 năng suất cao.'],
                'Giữ hạt F1 làm giống cho nhiều vụ sau.', 'Ưu thế lai đạt đỉnh ở đời F1.', 'F1 > Bố, Mẹ',
            ),
            'cnnn_mcq_crop_rotation': (
                'dat_trong_va_phan_bon', 'Luân canh cải tạo đất trồng',
                'Luân canh giữa cây lúa hoặc ngô với cây họ Đậu (lạc, đậu tương) mang lại lợi ích sinh học nổi bật nào cho đất?',
                ['Vi khuẩn nốt sần rễ cây họ Đậu cố định đạm tự nhiên, tăng độ phì đất', 'Làm đất nhiễm mặn nhanh hơn để diệt sâu', 'Ngăn cản hoàn toàn mọi giun đất sinh sống', 'Rút ngắn tuổi thọ rễ cây trồng vụ sau'],
                ['Chính xác: Rhizobium cộng sinh ở rễ đậu giúp chuyển N₂ khí quyển thành đạm dễ tiêu.', 'Cây họ Đậu không gây mặn hóa.', 'Giữ đất tơi xốp có lợi cho giun đất.', 'Giúp vụ sau sinh trưởng khỏe hơn.'],
                'Hiểu cơ chế cố định đạm sinh học.', ['Bước 1: Rễ cây họ Đậu có nốt sần chứa vi khuẩn cố định nitơ.'],
                'Nhầm luân canh với độc canh.', 'Đưa cây họ Đậu vào cơ cấu luân canh.', 'N₂ → NH₄⁺ (nốt sần)',
            ),
            'cnnn_mcq_cold_chain': (
                'bao_quan_che_bien_nong_san', 'Bảo quản nông sản sau thu hoạch',
                'Vì sao chuỗi bảo quản lạnh (nhiệt độ thấp hợp lý) giúp kéo dài thời gian tươi ngon của rau quả sau thu hoạch?',
                ['Làm chậm tốc độ hô hấp tế bào và ức chế vi sinh vật gây hư hỏng', 'Tăng cường quá trình chín ép và bay hơi nước nhanh', 'Thay đổi hoàn toàn cấu tạo di truyền của quả', 'Biến tinh bột trong rau thành kim loại'],
                ['Chính xác: Nhiệt độ thấp làm giảm cường độ hô hấp, hạn chế hao hụt chất khô và vi khuẩn.', 'Làm chậm chín, không phải chín ép.', 'Không đổi di truyền.', 'Không có phản ứng này.'],
                'Liên hệ sinh lí hô hấp với bảo quản nông sản.', ['Bước 1: Giảm nhiệt độ → giảm enzyme hô hấp → giữ tươi lâu.'],
                'Dùng nhiệt độ quá thấp làm phỏng lạnh rau nhiệt đới.', 'Kiểm soát đồng thời nhiệt độ và độ ẩm.', 'Nhiệt thấp → giảm hô hấp',
            ),
            'cnnn_mcq_drip_benefit': (
                'cong_nghe_cao_trong_trot', 'Tưới tiêu thông minh trong nhà màng',
                'Lợi ích chính của hệ thống tưới nhỏ giọt kết hợp châm phân tự động (fertigation) so với tưới tràn là gì?',
                ['Cung cấp đúng nước và dinh dưỡng ngay vùng rễ, tiết kiệm nước và phân bón', 'Làm rửa trôi phân bón xuống tầng nước ngầm nhanh nhất', 'Tăng nguy cơ nấm bệnh trên tán lá do luôn đọng nước', 'Cần lượng nước cao gấp ba lần tưới truyền thống'],
                ['Chính xác: Đưa dung dịch thẳng tới rễ giúp giảm bốc hơi, rửa trôi và giữ lá khô ráo.', 'Hạn chế rửa trôi tối đa.', 'Tán lá khô nên ít nấm bệnh hơn.', 'Tiết kiệm 30–60% lượng nước.'],
                'So sánh hiệu quả tưới nhỏ giọt vs tưới tràn.', ['Bước 1: Tưới chậm ngay vùng rễ hoạt động mạnh nhất.'],
                'Bỏ qua việc lọc cặn làm tắc đầu nhỏ giọt.', 'Tiết kiệm nước + giảm rửa trôi phân.', 'Đúng lượng – đúng vùng rễ',
            ),
            'cnnn_mcq_compost': (
                'dat_trong_va_phan_bon', 'Ủ phân hữu cơ hoai mục',
                'Trong quá trình ủ phân hữu cơ vi sinh từ phụ phẩm rơm rạ, vì sao cần đảo đống ủ định kỳ?',
                ['Cung cấp đủ oxy cho vi sinh vật hiếu khí phân giải nhanh và đều', 'Để loại bỏ hết khí nitơ khỏi môi trường không khí', 'Nhằm làm lạnh đống ủ xuống dưới 0 °C ngay lập tức', 'Để tăng độ mặn của phân thành phẩm'],
                ['Chính xác: Đảo trộn cấp oxy giúp vi sinh vật hiếu khí hoạt động mạnh và diệt mầm bệnh.', 'Không có tác dụng đó.', 'Đống ủ hiếu khí cần duy trì ấm 50–65 °C.', 'Không nhằm tăng độ mặn.'],
                'Hiểu điều kiện hiếu khí khi ủ phân hữu cơ.', ['Bước 1: Đảo trộn giúp thoáng khí, phân hủy đồng đều và khử mùi hôi.'],
                'Ủ quá khô hoặc ngập úng thiếu oxy.', 'Giữ ẩm 50–60% và đảo định kỳ.', 'Hiếu khí = đủ oxy + ẩm hợp lý',
            ),
            'cnnn_mcq_seed_dormancy': (
                'giong_cay_trong_va_bao_ve', 'Bảo quản hạt giống cây trồng',
                'Hai yếu tố môi trường quan trọng nhất cần hạ thấp khi bảo quản khô hạt giống trong kho lâu dài là gì?',
                ['Độ ẩm hạt và nhiệt độ bảo quản', 'Cường độ ánh sáng tím và gió mạnh', 'Nồng độ oxy và lượng phân bón lá', 'Độ cứng của bao bì sắt'],
                ['Chính xác: Giữ hạt khô (ẩm thấp) và mát làm hạt giữ sức nảy mầm cao qua nhiều vụ.', 'Không phải ánh sáng tím hay gió mạnh.', 'Không bón phân vào kho hạt giống.', 'Không liên quan độ cứng bao sắt.'],
                'Nắm nguyên tắc bảo quản hạt giống khô.', ['Bước 1: Độ ẩm và nhiệt độ cao kích thích hạt hô hấp mạnh và nấm mốc.'],
                'Đóng bao kín khi hạt chưa phơi sấy đủ khô.', 'Khô – Mát – Kín khí.', 'Ẩm thấp + Nhiệt thấp',
            ),
            'cnnn_mcq_aqua_do': (
                'moi_truong_nuoi_thuy_san', 'Quản lí chất lượng nước ao nuôi',
                'Khi hàm lượng oxy hòa tan (DO) trong ao nuôi tôm giảm xuống quá thấp vào lúc rạng sáng, người nuôi nên xử lý ngay bằng cách nào?',
                ['Bật hệ thống quạt nước và sục khí tăng cường ngay lập tức', 'Rải thêm lượng lớn thức ăn công nghiệp xuống đáy ao', 'Ngừng toàn bộ máy sục khí để nước đứng yên', 'Bơm thêm bùn thải hữu cơ vào ao'],
                ['Chính xác: Quạt nước và sục khí tăng diện tích tiếp xúc giúp hòa tan oxy từ không khí.', 'Thức ăn thừa làm tăng tiêu thụ oxy.', 'Ngừng sục khí gây ngạt hàng loạt.', 'Bùn hữu cơ làm DO tụt nhanh hơn.'],
                'Xử lí sự cố thiếu oxy hòa tan khẩn cấp.', ['Bước 1: Rạng sáng thực vật thủy sinh hô hấp hết oxy nên cần chạy quạt nước kịp thời.'],
                'Cho ăn bình thường khi tôm nổi đầu.', 'Tăng sục khí và tạm giảm cữ ăn.', 'DO < 4 mg/L → Sục khí ngay',
            ),
            'cnnn_mcq_soil_salinity': (
                'dat_trong_va_phan_bon', 'Ứng phó xâm nhập mặn ở vùng ven biển',
                'Giải pháp nào phù hợp nhất giúp nông dân vùng đồng bằng ven biển thích ứng bền vững với tình trạng xâm nhập mặn?',
                ['Chuyển đổi cơ cấu giống chịu mặn, trữ nước ngọt mùa mưa và kiểm soát độ mặn trước khi lấy nước', 'Bón thêm muối ăn xuống ruộng lúa trước mỗi vụ', 'Phá bỏ toàn bộ hệ thống đê bao ngăn mặn', 'Lấy nước sông trực tiếp ngay lúc triều cường mặn cao'],
                ['Chính xác: Chủ động trữ ngọt và chọn giống chịu mặn giúp giảm thiểu thiệt hại sản xuất.', 'Tăng mặn làm chết cây trồng.', 'Phá đê gây ngập mặn diện rộng.', 'Chỉ lấy nước khi độ mặn dưới ngưỡng an toàn.'],
                'Đánh giá biện pháp canh tác vùng xâm nhập mặn.', ['Bước 1: Theo dõi độ mặn + trữ nước ngọt + giống chịu mặn.'],
                'Lấy nước tưới không đo độ mặn.', 'Kiểm tra độ mặn trước khi mở cống.', 'Trữ ngọt + Giống chịu mặn',
            ),
            'cnnn_mcq_organic_mulch': (
                'cong_nghe_cao_trong_trot', 'Biện pháp phủ gốc bảo vệ đất trồng',
                'Phủ gốc cây ăn quả bằng rơm rạ khô hoặc vật liệu hữu cơ tự nhiên giúp ích trực tiếp nhất ở mặt nào?',
                ['Giữ ẩm đất, hạn chế cỏ dại và bổ sung mùn hữu cơ khi phân hủy', 'Tăng sự bốc hơi nước mặt đất gấp đôi', 'Làm đất chai cứng và mất hoàn toàn vi sinh vật', 'Ngăn rễ cây hấp thu mọi chất khoáng'],
                ['Chính xác: Lớp phủ giảm bay hơi nước, điều hòa nhiệt đất và tăng hữu cơ.', 'Lớp phủ giúp giảm bay hơi, không tăng.', 'Tạo môi trường mát ẩm tốt cho vi sinh vật.', 'Không cản trở hút khoáng.'],
                'Nhận diện tác dụng che phủ đất nông nghiệp.', ['Bước 1: Che nắng trực tiếp + giảm cỏ dại + tạo mùn.'],
                'Chất rơm dày sát ngay cổ rễ gây ẩm úng thân.', 'Phủ cách gốc một khoảng nhỏ thoáng khí.', 'Giữ ẩm + Chống cỏ + Tạo mùn',
            ),
        }
        topic, tvi, stem, opts, diags, core, steps, mist, fix, form = specs[k]
        return _make_mcq(
            rng, arch=k, topic=topic, topic_vi=tvi, bp_badge=bp_badge,
            stem=stem, opts=opts, diags=diags, core=core, steps=steps,
            mistake=mist, fix=fix, formula=form,
        )

    # TRUE_FALSE (mở rộng 10 tình huống khác hẳn RAS/pH)
    pool = [
        'cnnn_tf_forestry', 'cnnn_tf_greenhouse', 'cnnn_tf_soil_organic', 'cnnn_tf_livestock', 'cnnn_tf_ipm_orchard',
        'cnnn_tf_seed_select', 'cnnn_tf_cold_storage', 'cnnn_tf_biogas_farm', 'cnnn_tf_salinity_adapt', 'cnnn_tf_compost_turn',
    ]
    k = _pick_fresh(rng, pool, used_archetypes, slot_index)
    if k == 'cnnn_tf_seed_select':
        return _make_tf(
            arch=k, topic='giong_cay_trong_va_bao_ve', topic_vi='Chọn và bảo quản giống lúa xác nhận', bp_badge=bp_badge,
            stem='Một hợp tác xã lúa áp dụng giống lúa xác nhận đạt độ thuần cao, tỉ lệ nảy mầm trên 85% và bảo quản kín khô sau khi sấy. Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'Dùng hạt giống sạch bệnh giúp giảm chi phí thuốc bảo vệ thực vật suốt vụ.', 'isTrue': True, 'explanationVi': 'a) Đúng: Ngăn chặn nguồn bệnh ngay từ đầu vụ.'},
                {'key': 'b', 'textVi': 'Hạt giống chưa phơi khô, còn ẩm cao sẽ giữ sức nảy mầm lâu nhất.', 'isTrue': False, 'explanationVi': 'b) Sai: Ẩm cao kích thích hô hấp mạnh và nấm mốc làm hỏng phôi.'},
                {'key': 'c', 'textVi': 'Kiểm tra tỉ lệ nảy mầm trước khi gieo giúp điều chỉnh lượng giống hợp lí.', 'isTrue': True, 'explanationVi': 'c) Đúng: Tránh gieo quá thưa hoặc lãng phí giống.'},
                {'key': 'd', 'textVi': 'Gieo hạt F1 tự giữ qua nhiều thế hệ luôn cho năng suất cao hơn hẳn đời đầu.', 'isTrue': False, 'explanationVi': 'd) Sai: Ưu thế lai giảm dần và phân li tính trạng ở các đời sau.'},
            ],
            core='Nắm nguyên tắc chọn giống và bảo quản hạt khô.',
            steps=['Bước 1: Giống sạch bệnh + kiểm tra nảy mầm hiệu quả (a, c Đúng).', 'Bước 2: Ẩm cao hại hạt, F1 tự để giống giảm ưu thế lai (b, d Sai).'],
            mistake='Giữ hạt lai F1 gieo vụ sau.', fix='Dùng giống xác nhận mới mỗi vụ chính.', formula='Khô – Mát – Thuần giống',
        )
    if k == 'cnnn_tf_cold_storage':
        return _make_tf(
            arch=k, topic='bao_quan_che_bien_nong_san', topic_vi='Chuỗi bảo quản lạnh sau thu hoạch', bp_badge=bp_badge,
            stem='Sau khi thu hoạch thanh long đúng độ chín, cơ sở đóng gói làm mát nhanh trước khi xếp vào kho lạnh thông thoáng. Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'Làm mát sớm giúp hạ nhiệt đồng ruộng và làm chậm cường độ hô hấp của quả.', 'isTrue': True, 'explanationVi': 'a) Đúng: Kéo dài thời gian giữ tươi và giảm hao hụt.'},
                {'key': 'b', 'textVi': 'Xếp chung quả dập nát bị mốc vào thùng kín giúp các quả còn lại bền hơn.', 'isTrue': False, 'explanationVi': 'b) Sai: Bào tử nấm và khí ethylene sẽ làm hỏng nhanh cả lô quả.'},
                {'key': 'c', 'textVi': 'Vệ sinh khử khuẩn kho lạnh định kì giúp hạn chế nấm bệnh xâm nhiễm.', 'isTrue': True, 'explanationVi': 'c) Đúng: Đảm bảo an toàn vệ sinh nông sản.'},
                {'key': 'd', 'textVi': 'Phơi nắng trực tiếp suốt buổi trưa sau thu hoạch là cách tốt nhất giữ màu vỏ quả tươi.', 'isTrue': False, 'explanationVi': 'd) Sai: Gây héo, mất nước và rám vỏ.'},
            ],
            core='Quản lí sinh lí sau thu hoạch rau quả.',
            steps=['Bước 1: Làm mát nhanh + vệ sinh kho giữ tươi tốt (a, c Đúng).', 'Bước 2: Loại quả dập nát, tránh phơi nắng (b, d Sai).'],
            mistake='Không phân loại quả hư trước khi đóng thùng.', fix='Loại bỏ quả dập ngay tại khâu sơ chế.', formula='Làm mát sớm → giảm hô hấp',
        )
    if k == 'cnnn_tf_biogas_farm':
        return _make_tf(
            arch=k, topic='chan_nuoi_va_thu_y', topic_vi='Xử lí chất thải bằng hầm biogas', bp_badge=bp_badge,
            stem='Một trang trại lắp đặt hầm ủ biogas kín khí xử lí chất thải chăn nuôi để đun nấu và giảm mùi hôi khu chuồng. Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'Quá trình phân giải chất hữu cơ trong hầm biogas diễn ra trong điều kiện kị khí.', 'isTrue': True, 'explanationVi': 'a) Đúng: Vi sinh vật kị khí tạo khí sinh học giàu CH₄.'},
                {'key': 'b', 'textVi': 'Khí sinh học tạo ra hoàn toàn không bắt lửa nên có thể hút thuốc cạnh van xả.', 'isTrue': False, 'explanationVi': 'b) Sai: Khí CH₄ rất dễ cháy nổ, tuyệt đối tránh tia lửa.'},
                {'key': 'c', 'textVi': 'Bã thải sau ủ biogas đã ổn định có thể tận dụng bón cho cây trồng sau khi xử lí thích hợp.', 'isTrue': True, 'explanationVi': 'c) Đúng: Mô hình kinh tế tuần hoàn nông nghiệp.'},
                {'key': 'd', 'textVi': 'Đổ thuốc tẩy rửa diệt khuẩn cực mạnh ồ ạt xuống hầm giúp vi sinh hoạt động mạnh hơn.', 'isTrue': False, 'explanationVi': 'd) Sai: Chất sát khuẩn mạnh tiêu diệt hệ vi sinh phân giải trong hầm.'},
            ],
            core='Hiểu nguyên lí và an toàn vận hành biogas.',
            steps=['Bước 1: Phân giải kị khí + tận dụng bã bón cây (a, c Đúng).', 'Bước 2: CH₄ dễ cháy nổ, không đổ hóa chất diệt khuẩn (b, d Sai).'],
            mistake='Xả thuốc sát trùng chuồng vào thẳng hầm ủ.', fix='Tách riêng nước rửa chứa hóa chất mạnh.', formula='Kị khí → CH₄ + phân bón',
        )
    if k == 'cnnn_tf_salinity_adapt':
        return _make_tf(
            arch=k, topic='dat_trong_va_phan_bon', topic_vi='Canh tác thích ứng vùng ven biển', bp_badge=bp_badge,
            stem='Một xã ven biển xây dựng lịch lấy nước theo độ mặn triều, đào ao trữ nước ngọt và đưa giống lúa chịu mặn vào vụ Đông Xuân. Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'Đo độ mặn trước khi mở cống giúp tránh đưa nước nhiễm mặn quá ngưỡng vào ruộng.', 'isTrue': True, 'explanationVi': 'a) Đúng: Bảo vệ rễ cây khỏi stress thẩm thấu muối.'},
                {'key': 'b', 'textVi': 'Ao trữ nước ngọt mùa mưa không có giá trị gì trong mùa khô hạn.', 'isTrue': False, 'explanationVi': 'b) Sai: Nguồn nước ngọt dự trữ cứu cây đúng giai đoạn mẫn cảm.'},
                {'key': 'c', 'textVi': 'Giống cây chịu mặn vừa giúp ổn định năng suất vừa giảm rủi ro mất trắng.', 'isTrue': True, 'explanationVi': 'c) Đúng: Giải pháp thích ứng chủ động với biến đổi khí hậu.'},
                {'key': 'd', 'textVi': 'Khi ruộng đang ngập mặn nặng, nên tăng gấp đôi phân hóa học tan nhanh để thúc rễ.', 'isTrue': False, 'explanationVi': 'd) Sai: Tăng áp suất thẩm thấu làm rễ cháy và chết nhanh hơn.'},
            ],
            core='Áp dụng chiến lược sống chung thích ứng xâm nhập mặn.',
            steps=['Bước 1: Đo mặn + giống chịu mặn giảm rủi ro (a, c Đúng).', 'Bước 2: Trữ nước ngọt cần thiết, tránh bón phân mặn thêm (b, d Sai).'],
            mistake='Bón phân đậm đặc khi đất bị mặn.', fix='Rửa mặn bằng nước ngọt trước khi bón.', formula='Đo mặn + Trữ ngọt + Giống bền',
        )
    if k == 'cnnn_tf_compost_turn':
        return _make_tf(
            arch=k, topic='dat_trong_va_phan_bon', topic_vi='Ủ phân hữu cơ hiếu khí từ rơm rạ', bp_badge=bp_badge,
            stem='Nông hộ tận dụng rơm rạ sau gặt trộn với men vi sinh, tưới ẩm 55% và đảo trộn định kì để làm phân bón hữu cơ. Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'Nhiệt độ tăng lên 50–65 °C trong giai đoạn đầu giúp tiêu diệt nhiều hạt cỏ dại và mầm bệnh.', 'isTrue': True, 'explanationVi': 'a) Đúng: Phản ứng sinh nhiệt do vi sinh vật phân giải hiếu khí.'},
                {'key': 'b', 'textVi': 'Đốt bỏ toàn bộ rơm rạ trên đồng là giải pháp bảo vệ hữu cơ đất tốt nhất.', 'isTrue': False, 'explanationVi': 'b) Sai: Đốt gây khói bụi ô nhiễm và mất sạch nguồn mùn.'},
                {'key': 'c', 'textVi': 'Tận dụng phụ phẩm trồng trọt làm phân giúp giảm chi phí mua phân bón ngoài.', 'isTrue': True, 'explanationVi': 'c) Đúng: Tăng hiệu quả kinh tế và độ phì lâu dài.'},
                {'key': 'd', 'textVi': 'Đống ủ phải luôn để khô cong hoàn toàn 0% ẩm thì vi sinh vật mới phân giải nhanh.', 'isTrue': False, 'explanationVi': 'd) Sai: Vi sinh vật cần độ ẩm thích hợp khoảng 50–60%.'},
            ],
            core='Nắm quy trình ủ phân hữu cơ hiếu khí.',
            steps=['Bước 1: Sinh nhiệt diệt mầm bệnh + tiết kiệm chi phí (a, c Đúng).', 'Bước 2: Không đốt rơm, giữ ẩm 50–60% (b, d Sai).'],
            mistake='Ủ quá khô hoặc ngập nước.', fix='Đảo định kì và giữ ẩm vừa phải.', formula='Ẩm 50–60% + Oxy → mùn tốt',
        )
    if k == 'cnnn_tf_forestry':
        return _make_tf(
            arch=k, topic='lam_nghiep_ben_vung', topic_vi='Phát triển rừng phòng hộ bền vững', bp_badge=bp_badge,
            stem='Một khu rừng phòng hộ đầu nguồn áp dụng phương án khoanh nuôi tái sinh kết hợp trồng xen cây gỗ lớn bản địa. Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'Thảm thực vật nhiều tầng giúp giữ nước ngầm và giảm xói mòn đất vào mùa mưa.', 'isTrue': True, 'explanationVi': 'a) Đúng: Tán cây và lớp thảm mục cản dòng chảy mặt.'},
                {'key': 'b', 'textVi': 'Khai thác trắng toàn bộ rừng đầu nguồn giúp giảm thiểu nguy cơ lũ quét hạ du.', 'isTrue': False, 'explanationVi': 'b) Sai: Mất rừng làm lũ quét và sạt lở nghiêm trọng hơn.'},
                {'key': 'c', 'textVi': 'Làm đường băng cản lửa và tuần tra mùa khô giúp phòng cháy rừng hiệu quả.', 'isTrue': True, 'explanationVi': 'c) Đúng: Hạn chế lửa cháy lan diện rộng.'},
                {'key': 'd', 'textVi': 'Cây gỗ lớn bản địa luôn không thích nghi được với điều kiện khí hậu địa phương.', 'isTrue': False, 'explanationVi': 'd) Sai: Cây bản địa đã thích nghi lâu dài và chống chịu tốt.'},
            ],
            core='Nắm nguyên lí bảo vệ rừng phòng hộ và phòng cháy rừng.',
            steps=['Bước 1: Rừng nhiều tầng + đường băng cản lửa bảo vệ tốt (a, c Đúng).', 'Bước 2: Không khai thác trắng đầu nguồn (b, d Sai).'],
            mistake='Đánh giá thấp vai trò cây bản địa.', fix='Ưu tiên loài bản địa khi phục hồi rừng.', formula='Tán đa tầng → giảm xói mòn',
        )
    if k == 'cnnn_tf_greenhouse':
        return _make_tf(
            arch=k, topic='cong_nghe_cao_trong_trot', topic_vi='Quản lí nhà màng trồng dưa lưới', bp_badge=bp_badge,
            stem='Mô hình nhà màng trồng dưa lưới lắp cảm biến ẩm giá thể, lưới chắn côn trùng và tưới nhỏ giọt hẹn giờ. Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'Lưới chắn côn trùng giúp hạn chế sâu bệnh từ bên ngoài mà không phải phun thuốc nhiều.', 'isTrue': True, 'explanationVi': 'a) Đúng: Tạo rào cản vật lí ngăn bọ phấn, rệp.'},
                {'key': 'b', 'textVi': 'Tưới nhỏ giọt tự động luôn tốn nhiều nước hơn so với tưới tràn toàn bộ nền nhà.', 'isTrue': False, 'explanationVi': 'b) Sai: Tưới nhỏ giọt tiết kiệm nước đáng kể.'},
                {'key': 'c', 'textVi': 'Cảm biến ẩm hỗ trợ bật tưới đúng thời điểm rễ cây cần nước.', 'isTrue': True, 'explanationVi': 'c) Đúng: Tránh cả úng rễ lẫn khô héo.'},
                {'key': 'd', 'textVi': 'Vào trưa nắng nóng gay gắt, nên đóng kín hoàn toàn mọi cửa thông gió nhà màng.', 'isTrue': False, 'explanationVi': 'd) Sai: Cần thông gió hoặc quạt hút nhiệt để tránh sốc nhiệt cây.'},
            ],
            core='Hiểu nguyên tắc kiểm soát tiểu khí hậu nhà màng.',
            steps=['Bước 1: Lưới chắn côn trùng + cảm biến ẩm giúp giảm rủi ro (a, c Đúng).', 'Bước 2: Tưới nhỏ giọt tiết kiệm nước, cần thông gió khi nóng (b, d Sai).'],
            mistake='Bỏ qua thông gió làm ẩm nóng tích tụ.', fix='Kết hợp cảm biến nhiệt – ẩm điều khiển rèm và quạt.', formula='Tiểu khí hậu ổn định → năng suất cao',
        )
    if k == 'cnnn_tf_soil_organic':
        return _make_tf(
            arch=k, topic='dat_trong_va_phan_bon', topic_vi='Nuôi dưỡng độ phì đất bằng hữu cơ', bp_badge=bp_badge,
            stem='Một hợp tác xã rau an toàn áp dụng bón phân hữu cơ hoai mục kết hợp luân canh cây đậu đỗ thay cho lạm dụng phân hóa học. Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'Phân hữu cơ hoai mục giúp cải thiện cấu trúc tơi xốp và khả năng giữ ẩm của đất.', 'isTrue': True, 'explanationVi': 'a) Đúng: Tăng hàm lượng mùn đất.'},
                {'key': 'b', 'textVi': 'Lạm dụng phân bón hóa học kéo dài giúp đất ngày càng giàu giun đất và tơi xốp hơn.', 'isTrue': False, 'explanationVi': 'b) Sai: Dễ gây chai đất và giảm đa dạng vi sinh vật có ích.'},
                {'key': 'c', 'textVi': 'Phân hữu cơ cần ủ hoai trước khi bón để tiêu diệt hạt cỏ dại và mầm bệnh.', 'isTrue': True, 'explanationVi': 'c) Đúng: Nhiệt độ đống ủ xử lý mầm bệnh hiệu quả.'},
                {'key': 'd', 'textVi': 'Cây họ Đậu làm cạn kiệt hoàn toàn nitơ có sẵn trong đất nhanh hơn mọi cây ngũ cốc.', 'isTrue': False, 'explanationVi': 'd) Sai: Cây họ Đậu có vi khuẩn nốt sần cố định đạm bổ sung cho đất.'},
            ],
            core='Phân tích vai trò mùn hữu cơ và luân canh họ Đậu.',
            steps=['Bước 1: Hữu cơ ủ hoai tăng độ phì và an toàn (a, c Đúng).', 'Bước 2: Hóa học quá mức gây chai đất; họ Đậu bổ sung đạm (b, d Sai).'],
            mistake='Bón phân chuồng tươi chưa qua ủ hoai.', fix='Luôn ủ hoai mục trước khi đưa vào ruộng.', formula='Hữu cơ + họ Đậu → đất bền vững',
        )
    if k == 'cnnn_tf_livestock':
        return _make_tf(
            arch=k, topic='chan_nuoi_va_thu_y', topic_vi='Quản lí đàn vật nuôi an toàn', bp_badge=bp_badge,
            stem='Một trang trại nuôi lợn thịt áp dụng mô hình "cùng vào – cùng ra", tiêm phòng theo lịch và ghi nhật ký thức ăn. Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'Mô hình "cùng vào – cùng ra" giúp dễ tổng vệ sinh, sát trùng trống chuồng giữa hai lứa nuôi.', 'isTrue': True, 'explanationVi': 'a) Đúng: Cắt đứt vòng lây truyền mầm bệnh giữa các lứa.'},
                {'key': 'b', 'textVi': 'Ghi nhật ký thức ăn hoàn toàn không hỗ trợ đánh giá chi phí chăn nuôi.', 'isTrue': False, 'explanationVi': 'b) Sai: Nhật ký giúp tính chính xác FCR và hiệu quả kinh tế.'},
                {'key': 'c', 'textVi': 'Cách ly vật nuôi có dấu hiệu ốm giúp giảm nguy cơ lây lan toàn đàn.', 'isTrue': True, 'explanationVi': 'c) Đúng: Nguyên tắc thú y căn bản.'},
                {'key': 'd', 'textVi': 'Sau khi tiêm vắc-xin đủ lịch, không cần giữ vệ sinh chuồng trại nữa.', 'isTrue': False, 'explanationVi': 'd) Sai: Vẫn phải kết hợp vệ sinh, dinh dưỡng và tiêu độc định kỳ.'},
            ],
            core='Áp dụng quy trình chăn nuôi an toàn sinh học.',
            steps=['Bước 1: Cùng vào – cùng ra + cách ly con ốm đúng chuẩn (a, c Đúng).', 'Bước 2: Vẫn phải ghi nhật ký và giữ vệ sinh (b, d Sai).'],
            mistake='Phụ thuộc hoàn toàn vào vắc-xin mà bỏ vệ sinh.', fix='Kết hợp phòng bệnh tổng hợp.', formula='Cách ly + Vệ sinh + Vắc-xin',
        )
    return _make_tf(
        arch='cnnn_tf_ipm_orchard', topic='giong_cay_trong_va_bao_ve', topic_vi='Phòng trừ sâu hại sinh học vườn cây', bp_badge=bp_badge,
        stem='Một vườn bưởi trồng theo hướng hữu cơ dùng bẫy pheromone, nuôi kiến vàng ăn sâu và tỉa cành tạo tán thông thoáng. Xét tính Đúng / Sai của 4 nhận định sau:',
        statements=[
            {'key': 'a', 'textVi': 'Tỉa cành thông thoáng giúp giảm độ ẩm cục bộ và hạn chế nấm bệnh phát triển.', 'isTrue': True, 'explanationVi': 'a) Đúng: Ánh sáng xuyên tán tốt giúp cây khỏe.'},
            {'key': 'b', 'textVi': 'Bẫy pheromone làm ô nhiễm nguồn nước ngầm nặng hơn thuốc trừ sâu hóa học.', 'isTrue': False, 'explanationVi': 'b) Sai: Bẫy pheromone có tính chọn lọc cao và rất thân thiện môi trường.'},
            {'key': 'c', 'textVi': 'Bảo vệ thiên địch như kiến vàng, bọ rùa giúp kiểm soát mật độ sâu hại tự nhiên.', 'isTrue': True, 'explanationVi': 'c) Đúng: Cốt lõi của biện pháp sinh học.'},
            {'key': 'd', 'textVi': 'Vườn hữu cơ khuyến khích phun thuốc trừ cỏ hóa học toàn vườn định kỳ mỗi tháng.', 'isTrue': False, 'explanationVi': 'd) Sai: Nông nghiệp hữu cơ hạn chế tối đa thuốc hóa học.'},
        ],
        core='Vận dụng biện pháp sinh học và canh tác trong bảo vệ thực vật.',
        steps=['Bước 1: Tỉa tán + bảo vệ thiên địch đúng nguyên tắc (a, c Đúng).', 'Bước 2: Bẫy pheromone an toàn, tránh thuốc cỏ hóa học (b, d Sai).'],
        mistake='Diệt nhầm thiên địch khi phun thuốc.', fix='Ưu tiên bẫy sinh học và tỉa cành.', formula='Thiên địch + Canh tác',
    )


def build_expanded_hoa_hoc(
    rng: random.Random,
    *,
    q_format: str,
    bp_badge: str,
    slot_index: int,
    used_archetypes: set[str] | None,
) -> dict[str, Any] | None:
    if q_format == 'SHORT_ANSWER':
        pool = [
            'hh_sa_ester_salt', 'hh_sa_glucose_ag', 'hh_sa_ferment_etoh',
            'hh_sa_methyl_formate', 'hh_sa_glycerol', 'hh_sa_glycine_hcl',
            'hh_sa_epin', 'hh_sa_faraday_cu', 'hh_sa_alanine_naoh',
            'hh_sa_polymer_n', 'hh_sa_starch_glu', 'hh_sa_hard_water',
        ]
        k = _pick_fresh(rng, pool, used_archetypes, slot_index)
        if k == 'hh_sa_ester_salt':
            mol = rng.choice([0.1, 0.2, 0.3, 0.5])
            m_e = round(mol * 88, 1)
            m_s = round(mol * 82, 1)
            return _make_sa(
                arch=k, topic='este_lipid', topic_vi='Phản ứng xà phòng hóa ester', bp_badge=bp_badge,
                stem=f'Đun nóng hoàn toàn {str(m_e).replace(".", ",")} gam ethyl acetate ($CH_3COOC_2H_5$, M = 88) với dung dịch NaOH vừa đủ. Khối lượng muối khan $CH_3COONa$ (M = 82) thu được bằng bao nhiêu gam?',
                canonical=_fmt_short(m_s), rounding='Tối đa 1 chữ số thập phân (g).',
                core='Tỉ lệ mol ester : muối = 1 : 1.',
                steps=[f'Bước 1: $n = {m_e}/88 = {mol}$ mol.', f'Bước 2: $m = {mol} \\times 82 = {m_s}$ gam.'],
                mistake='Nhầm M(CH₃COONa) với M(CH₃COOH).', fix='M(CH₃COONa) = 82.', formula='$m = n \\cdot 82$',
            )
        if k == 'hh_sa_glucose_ag':
            mol = rng.choice([0.05, 0.1, 0.15, 0.2])
            m_g = round(mol * 180, 1)
            m_ag = round(2 * mol * 108, 1)
            return _make_sa(
                arch=k, topic='carbohydrate', topic_vi='Phản ứng tráng bạc glucose', bp_badge=bp_badge,
                stem=f'Cho {str(m_g).replace(".", ",")} gam glucose ($C_6H_{{12}}O_6$, M = 180) phản ứng hoàn toàn với lượng dư dung dịch $AgNO_3/NH_3$. Khối lượng kết tủa Ag (M = 108) thu được bằng bao nhiêu gam?',
                canonical=_fmt_short(m_ag), rounding='Tối đa 1 chữ số thập phân (g).',
                core='1 mol glucose tạo 2 mol Ag.',
                steps=[f'Bước 1: $n_{{glucose}} = {m_g}/180 = {mol}$ mol.', f'Bước 2: $m_{{Ag}} = 2 \\times {mol} \\times 108 = {m_ag}$ gam.'],
                mistake='Quên hệ số 2 mol Ag.', fix='Viết đúng tỉ lệ 1 glucose → 2 Ag.', formula='$n_{Ag} = 2n_{glucose}$',
            )
        if k == 'hh_sa_ferment_etoh':
            mol = rng.choice([0.1, 0.2, 0.5, 1.0])
            m_g = int(round(mol * 180))
            m_et = round(2 * mol * 46, 1)
            m_et_s = _fmt_short(m_et)
            return _make_sa(
                arch=k, topic='carbohydrate', topic_vi='Lên men glucose tạo ethanol', bp_badge=bp_badge,
                stem=f'Lên men hoàn toàn {m_g} gam glucose ($M = 180$) thu được ethanol ($C_2H_5OH$, $M = 46$) và khí $CO_2$. Khối lượng ethanol thu được bằng bao nhiêu gam?',
                canonical=m_et_s, rounding='Tối đa 1 chữ số thập phân (g).',
                core='1 mol glucose lên men tạo 2 mol ethanol.',
                steps=[f'Bước 1: $n_{{glucose}} = {m_g}/180 = {_fmt_short(mol)}$ mol.', f'Bước 2: $m_{{ethanol}} = 2 \\times {_fmt_short(mol)} \\times 46 = {m_et_s}$ gam.'],
                mistake='Quên hệ số 2 ethanol.', fix='Cân bằng: $C_6H_{12}O_6 \\to 2C_2H_5OH + 2CO_2$.', formula='$n_{C_2H_5OH} = 2n_{glu}$',
            )
        if k == 'hh_sa_methyl_formate':
            mol = rng.choice([0.1, 0.2, 0.25, 0.5])
            m_e = round(mol * 60, 1)
            m_s = round(mol * 68, 1)
            return _make_sa(
                arch=k, topic='este_lipid', topic_vi='Thủy phân methyl formate', bp_badge=bp_badge,
                stem=f'Thủy phân hoàn toàn {str(m_e).replace(".", ",")} gam methyl formate ($HCOOCH_3$, M = 60) trong dung dịch NaOH dư. Khối lượng muối HCOONa (M = 68) thu được bằng bao nhiêu gam?',
                canonical=_fmt_short(m_s), rounding='Tối đa 1 chữ số thập phân (g).',
                core='Tính $n = m/60$ rồi nhân 68.',
                steps=[f'Bước 1: $n = {m_e}/60 = {mol}$ mol.', f'Bước 2: $m = {mol} \\times 68 = {m_s}$ gam.'],
                mistake='Nhầm công thức HCOONa.', fix='M(HCOONa) = 1 + 12 + 32 + 23 = 68.', formula='$m = n \\cdot 68$',
            )
        if k == 'hh_sa_glycerol':
            mol = rng.choice([0.05, 0.1, 0.2])
            m_gl = round(mol * 92, 1)
            return _make_sa(
                arch=k, topic='este_lipid', topic_vi='Xà phòng hóa chất béo (triglyceride)', bp_badge=bp_badge,
                stem=f'Xà phòng hóa hoàn toàn {str(mol).replace(".", ",")} mol chất béo tristearin bằng dung dịch NaOH dư. Khối lượng glycerol ($C_3H_5(OH)_3$, M = 92) thu được là bao nhiêu gam?',
                canonical=_fmt_short(m_gl), rounding='Tối đa 1 chữ số thập phân (g).',
                core='1 mol chất béo sinh đúng 1 mol glycerol.',
                steps=[f'Bước 1: $n_{{glycerol}} = {mol}$ mol.', f'Bước 2: $m = {mol} \\times 92 = {m_gl}$ gam.'],
                mistake='Nhân 3 vào số mol glycerol.', fix='3 là hệ số NaOH và muối, glycerol hệ số 1.', formula='$n_{glycerol} = n_{chat\\,beo}$',
            )
        if k == 'hh_sa_glycine_hcl':
            mol = rng.choice([0.1, 0.2, 0.4])
            m_aa = round(mol * 75, 1)
            m_s = round(mol * 111.5, 1)
            return _make_sa(
                arch=k, topic='amine_amino_protein', topic_vi='Tính lưỡng tính của amino acid', bp_badge=bp_badge,
                stem=f'Cho {str(m_aa).replace(".", ",")} gam glycine ($M = 75$) tác dụng vừa đủ với dung dịch HCl. Khối lượng muối khan thu được ($M = 111{{,}}5$) bằng bao nhiêu gam?',
                canonical=_fmt_short(m_s), rounding='Tối đa 1 chữ số thập phân (g).',
                core='Bảo toàn khối lượng $m_{muoi} = m_{Gly} + m_{HCl}$.',
                steps=[f'Bước 1: $n = {m_aa}/75 = {mol}$ mol.', f'Bước 2: $m_{{muoi}} = {mol} \\times 111{{,}}5 = {m_s}$ gam.'],
                mistake='Quên cộng khối lượng HCl.', fix='1 nhóm $-NH_2$ cộng 1 phân tử HCl (36,5).', formula='$m = n \\cdot (75 + 36{,}5)$',
            )
        if k == 'hh_sa_epin':
            pair = rng.choice([
                ('Zn', -0.76, 'Cu', 0.34),
                ('Fe', -0.44, 'Cu', 0.34),
                ('Zn', -0.76, 'Ag', 0.80),
                ('Cu', 0.34, 'Ag', 0.80),
            ])
            a_m, ea, c_m, ec = pair
            ep = round(ec - ea, 2)
            return _make_sa(
                arch=k, topic='dien_hoa_kim_loai', topic_vi='Suất điện động chuẩn của pin Galvani', bp_badge=bp_badge,
                stem=f'Pin điện hóa ghép hai cặp $E^\\circ({a_m}^{{2+}}/{a_m}) = {ea:+.2f}\\text{{ V}}$ và $E^\\circ({c_m}^{{+}}/{c_m}) = {ec:+.2f}\\text{{ V}}$. Suất điện động chuẩn $E^\\circ_{{pin}}$ bằng bao nhiêu V?',
                canonical=_fmt_short(ep), rounding='Tối đa 2 chữ số thập phân (V).',
                core='Lấy thế điện cực lớn trừ thế điện cực nhỏ.',
                steps=[f'Bước 1: $E^\\circ_{{pin}} = {ec:.2f} - ({ea:.2f}) = {ep:.2f}$ V.'],
                mistake='Cộng thay vì trừ dấu âm.', fix='Trừ số âm thành cộng.', formula='$E^\\circ_{pin} = E^\\circ_+ - E^\\circ_-$',
            )
        if k == 'hh_sa_faraday_cu':
            ne = rng.choice([0.1, 0.2, 0.3, 0.4])
            m_cu = round((ne / 2) * 64, 1)
            return _make_sa(
                arch=k, topic='dien_hoa_kim_loai', topic_vi='Định luật Faraday trong điện phân', bp_badge=bp_badge,
                stem=f'Điện phân dung dịch $CuSO_4$ dư với lượng electron trao đổi $n_e = {str(ne).replace(".", ",")}$ mol. Khối lượng Cu ($M = 64$) bám lên cathode bằng bao nhiêu gam?',
                canonical=_fmt_short(m_cu), rounding='Tối đa 1 chữ số thập phân (g).',
                core='Áp dụng $Cu^{2+} + 2e \\to Cu$.',
                steps=[f'Bước 1: $n_{{Cu}} = {ne}/2 = {ne/2}$ mol.', f'Bước 2: $m_{{Cu}} = {ne/2} \\times 64 = {m_cu}$ gam.'],
                mistake='Quên chia 2 số electron.', fix='Ion $Cu^{2+}$ nhận 2e.', formula='$n_{Cu} = n_e / 2$',
            )
        if k == 'hh_sa_alanine_naoh':
            mol = rng.choice([0.1, 0.2, 0.3])
            m_aa = round(mol * 89, 1)
            m_s = round(mol * 111, 1)
            return _make_sa(
                arch=k, topic='amine_amino_protein', topic_vi='Phản ứng của alanine với dung dịch kiềm', bp_badge=bp_badge,
                stem=f'Cho {str(m_aa).replace(".", ",")} gam alanine ($M = 89$) tác dụng hoàn toàn với dung dịch NaOH vừa đủ. Khối lượng muối natri ($M = 111$) thu được là bao nhiêu gam?',
                canonical=_fmt_short(m_s), rounding='Tối đa 1 chữ số thập phân (g).',
                core='Tỉ lệ 1 mol Ala : 1 mol muối ($+22$ đvC).',
                steps=[f'Bước 1: $n = {m_aa}/89 = {mol}$ mol.', f'Bước 2: $m = {mol} \\times 111 = {m_s}$ gam.'],
                mistake='Quên trừ phân tử nước khi tăng 22 đvC.', fix='M(Ala-Na) = 89 + 23 - 1 = 111.', formula='$m = n \\cdot 111$',
            )
        if k == 'hh_sa_polymer_n':
            n_deg = rng.choice([1000, 1200, 1500, 2000])
            m_k = n_deg * 28 // 1000
            return _make_sa(
                arch=k, topic='polymer', topic_vi='Phân tử khối trung bình của polymer', bp_badge=bp_badge,
                stem=f'Một đoạn mạch polyethylene (PE, mắt xích $C_2H_4$, M = 28) có hệ số polymer hóa n = {n_deg}. Phân tử khối trung bình của đoạn mạch bằng bao nhiêu nghìn đvC (kg/kmol)?',
                canonical=str(m_k), rounding='Điền số nguyên (nghìn đvC).',
                core='Nhân hệ số mắt xích với M mắt xích.',
                steps=[f'Bước 1: $M_{{PE}} = {n_deg} \\times 28 = {n_deg*28}$ đvC = {m_k} nghìn đvC.'],
                mistake='Nhầm mắt xích PE (28) với PVC (62,5).', fix='PE trùng hợp từ ethylene $C_2H_4$.', formula='$M = n \\cdot 28$',
            )
        if k == 'hh_sa_starch_glu':
            mol = rng.choice([0.1, 0.2, 0.5, 1.0])
            m_st = round(mol * 162, 1)
            m_glu = round(mol * 180, 1)
            m_glu_s = _fmt_short(m_glu)
            return _make_sa(
                arch=k, topic='carbohydrate', topic_vi='Thủy phân tinh bột trong công nghiệp', bp_badge=bp_badge,
                stem=f'Thủy phân hoàn toàn {_fmt_short(m_st)} gam tinh bột (mắt xích $C_6H_{{10}}O_5$, M = 162) trong môi trường acid. Khối lượng glucose (M = 180) thu được bằng bao nhiêu gam?',
                canonical=m_glu_s, rounding='Tối đa 1 chữ số thập phân (g).',
                core='1 mol mắt xích tinh bột → 1 mol glucose.',
                steps=[f'Bước 1: $n = {_fmt_short(m_st)}/162 = {_fmt_short(mol)}$ mol.', f'Bước 2: $m = {_fmt_short(mol)} \\times 180 = {m_glu_s}$ gam.'],
                mistake='Dùng nhầm M = 180 cho tinh bột.', fix='Mắt xích tinh bột mất 1 nước nên M = 162.', formula='$m_{glu} = n \\cdot 180$',
            )
        # hh_sa_hard_water
        mol = rng.choice([0.02, 0.03, 0.04, 0.05])
        m_ppt = round(mol * 100, 1)
        m_ppt_s = _fmt_short(m_ppt)
        return _make_sa(
            arch=k, topic='kim_loai_kiem_chuyen_tiep', topic_vi='Làm mềm nước cứng tạm thời bằng đun sôi', bp_badge=bp_badge,
            stem=f'Đun sôi hoàn toàn dung dịch chứa {_fmt_short(mol)} mol $Ca(HCO_3)_2$ để loại bỏ tính cứng tạm thời. Khối lượng kết tủa $CaCO_3$ (M = 100) thu được bằng bao nhiêu gam?',
            canonical=m_ppt_s, rounding='Tối đa 1 chữ số thập phân (g).',
            core='$Ca(HCO_3)_2 \\xrightarrow{t^\\circ} CaCO_3\\downarrow + CO_2 + H_2O$.',
            steps=[f'Bước 1: $n_{{CaCO_3}} = {_fmt_short(mol)}$ mol.', f'Bước 2: $m = {_fmt_short(mol)} \\times 100 = {m_ppt_s}$ gam.'],
            mistake='Nhầm kết tủa $CaCO_3$ với $Ca(OH)_2$.', fix='Đun sôi nước cứng tạm thời tạo kết tủa $CaCO_3$ (M = 100).', formula='$m = n \\cdot 100$',
        )

    if q_format == 'MULTIPLE_CHOICE':
        pool = [
            'hh_mcq_iodine_starch', 'hh_mcq_amine_base', 'hh_mcq_biuret_protein',
            'hh_mcq_polymer_cond', 'hh_mcq_hard_water', 'hh_mcq_ia_water',
            'hh_mcq_cu_complex', 'hh_mcq_corrosion', 'hh_mcq_fructose_test',
            'hh_mcq_ester_odor', 'hh_mcq_soap_micelle', 'hh_mcq_fe_titration',
        ]
        k = _pick_fresh(rng, pool, used_archetypes, slot_index)
        specs: dict[str, tuple[str, str, str, list[str], list[str], str, list[str], str, str, str]] = {
            'hh_mcq_iodine_starch': (
                'carbohydrate', 'Nhận biết hồ tinh bột',
                'Thuốc thử đặc trưng dùng để nhận biết dung dịch hồ tinh bột ở nhiệt độ thường (tạo màu xanh tím) là chất nào?',
                ['Dung dịch iodine ($I_2$)', 'Dung dịch NaCl bão hòa', 'Quỳ tím khô', 'Nước vôi trong'],
                ['Chính xác: Hồ tinh bột hấp phụ $I_2$ tạo hợp chất màu xanh tím đặc trưng.', 'NaCl không đổi màu tinh bột.', 'Tinh bột trung tính không làm đổi màu quỳ.', 'Không phản ứng màu xanh tím với $Ca(OH)_2$.'],
                'Nhận diện phản ứng màu của tinh bột.', ['Bước 1: Tinh bột có cấu trúc xoắn hấp phụ phân tử $I_2$.'],
                'Nhầm với phản ứng biuret màu tím của protein.', 'Tinh bột → $I_2$ (xanh tím).', 'Hồ tinh bột + $I_2$ → xanh tím',
            ),
            'hh_mcq_amine_base': (
                'amine_amino_protein', 'Tính base của amine',
                'Chất nào sau đây có tính base yếu nhất và KHÔNG làm đổi màu giấy quỳ tím ẩm?',
                ['Aniline ($C_6H_5NH_2$)', 'Methylamine ($CH_3NH_2$)', 'Dimethylamine ($(CH_3)_2NH$)', 'Ethylamine ($C_2H_5NH_2$)'],
                ['Chính xác: Vòng benzene hút electron làm giảm mật độ electron trên N của aniline.', 'Alkylamine đẩy electron nên làm xanh quỳ tím.', 'Dimethylamine có lực base rất mạnh.', 'Ethylamine làm xanh quỳ tím ẩm.'],
                'So sánh ảnh hưởng gốc thế lên tính base amine.', ['Bước 1: Gốc phenyl hút e → tính base aniline yếu hơn cả ammonia.'],
                'Nghĩ mọi amine đều làm xanh quỳ.', 'Aniline không đổi màu quỳ tím.', 'Phenyl hút e → base yếu',
            ),
            'hh_mcq_biuret_protein': (
                'amine_amino_protein', 'Phản ứng màu biuret của peptide – protein',
                'Hợp chất nào sau đây cho phản ứng màu biuret tạo dung dịch màu tím khi tác dụng với $Cu(OH)_2$ trong môi trường kiềm?',
                ['Lòng trắng trứng (protein)', 'Dipeptide Gly-Ala', 'Glycine tự do', 'Ethyl acetate'],
                ['Chính xác: Protein có nhiều liên kết peptide nên cho phản ứng biuret màu tím.', 'Dipeptide chỉ có 1 liên kết peptide, không có phản ứng biuret.', 'Amino acid đơn không có liên kết peptide.', 'Ester không có phản ứng biuret.'],
                'Kiểm tra điều kiện từ tripeptide trở lên.', ['Bước 1: Cần tối thiểu 2 liên kết peptide (tripeptide/protein).'],
                'Nhầm dipeptide cũng có màu biuret.', 'Tripeptide trở lên mới dương tính.', '≥ 2 liên kết peptide',
            ),
            'hh_mcq_polymer_cond': (
                'polymer', 'Phân loại phản ứng điều chế polymer',
                'Polymer nào sau đây được điều chế bằng phản ứng TRÙNG NGƯNG (không phải trùng hợp)?',
                ['Nylon-6,6', 'Polyethylene (PE)', 'Poly(vinyl chloride) (PVC)', 'Polystyrene (PS)'],
                ['Chính xác: Nylon-6,6 trùng ngưng từ hexamethylenediamine và adipic acid.', 'PE điều chế bằng trùng hợp ethylene.', 'PVC trùng hợp từ vinyl chloride.', 'PS trùng hợp từ styrene.'],
                'Phân biệt monomer có nối đôi vs 2 nhóm chức.', ['Bước 1: Trùng ngưng tách phân tử nhỏ như $H_2O$.'],
                'Nhầm mọi tơ đều trùng hợp.', 'Nylon-6,6 và PET là trùng ngưng.', 'Trùng ngưng → tách $H_2O$',
            ),
            'hh_mcq_hard_water': (
                'kim_loai_kiem_chuyen_tiep', 'Xử lí nước cứng',
                'Hóa chất nào có thể làm mềm đồng thời cả nước cứng tạm thời, nước cứng vĩnh cửu và nước cứng toàn phần?',
                ['$Na_2CO_3$', 'NaCl', 'HCl', '$Ca(OH)_2$ dư'],
                ['Chính xác: Ion $CO_3^{2-}$ kết tủa hoàn toàn $Ca^{2+}$ và $Mg^{2+}$.', 'NaCl không kết tủa ion gây cứng.', 'HCl làm tăng độ acid, không bỏ được ion cứng.', '$Ca(OH)_2$ dư bổ sung thêm $Ca^{2+}$.'],
                'Chọn ion tạo kết tủa với $Ca^{2+}, Mg^{2+}$.', ['Bước 1: $Ca^{2+} + CO_3^{2-} \\to CaCO_3\\downarrow$.'],
                'Dùng dư nước vôi trong.', 'Ưu tiên $Na_2CO_3$ hoặc $Na_3PO_4$.', '$Ca^{2+}/Mg^{2+} + CO_3^{2-}$',
            ),
            'hh_mcq_ia_water': (
                'kim_loai_kiem_chuyen_tiep', 'Kim loại kiềm nhóm IA',
                'Để bảo quản an toàn kim loại sodium (Na) trong phòng thí nghiệm, người ta thường ngâm Na trong chất nào?',
                ['Dầu hỏa khan', 'Nước cất', 'Dung dịch acid loãng', 'Cồn 90 độ'],
                ['Chính xác: Na nhẹ hơn dầu hỏa và không phản ứng với dầu nên tránh tiếp xúc $O_2, H_2O$.', 'Na phản ứng mãnh liệt với nước.', 'Gây nổ nguy hiểm.', 'Na phản ứng mạnh với ethanol/nước.'],
                'Chọn môi trường trơ cách li ẩm và không khí.', ['Bước 1: Dầu hỏa không chứa nhóm -OH hoạt động.'],
                'Ngâm trong nước như phosphorus trắng.', 'Kim loại kiềm bảo quản trong dầu hỏa.', 'Tránh $H_2O$ và $O_2$',
            ),
            'hh_mcq_cu_complex': (
                'kim_loai_kiem_chuyen_tiep', 'Phức chất kim loại chuyển tiếp',
                'Khi nhỏ từ từ dung dịch $NH_3$ dư vào ống nghiệm chứa $CuSO_4$, hiện tượng cuối cùng quan sát được là gì?',
                ['Kết tủa xanh tan ra tạo dung dịch xanh lam thẫm', 'Có kết tủa đỏ gạch không tan', 'Dung dịch mất màu hoàn toàn', 'Xuất hiện lớp bạc sáng bám thành ống'],
                ['Chính xác: Tạo phức chất $[Cu(NH_3)_4]^{2+}$ màu xanh lam thẫm đặc trưng.', 'Đỏ gạch là kết tủa $Cu_2O$.', 'Không mất màu.', 'Đó là phản ứng tráng bạc.'],
                'Nhận diện màu phức đồng–ammonia.', ['Bước 1: Ban đầu tạo $Cu(OH)_2$ xanh nhạt, sau đó tan tạo phức xanh lam thẫm.'],
                'Dừng ở kết tủa xanh mà quên bước tan trong $NH_3$ dư.', 'Tạo ion phức $[Cu(NH_3)_4]^{2+}$.', 'Phức xanh lam thẫm',
            ),
            'hh_mcq_corrosion': (
                'dien_hoa_kim_loai', 'Bảo vệ kim loại khỏi ăn mòn điện hóa',
                'Để bảo vệ vỏ tàu biển bằng thép khỏi ăn mòn điện hóa, người ta thường gắn các khối kim loại nào lên phần vỏ ngâm nước?',
                ['Kẽm (Zn)', 'Đồng (Cu)', 'Bạc (Ag)', 'Chì (Pb)'],
                ['Chính xác: Zn có tính khử mạnh hơn Fe nên bị oxi hóa thay cho thép.', 'Cu yếu hơn Fe sẽ làm thép gỉ nhanh hơn.', 'Ag thúc đẩy Fe ăn mòn mạnh hơn.', 'Pb cũng yếu hơn Fe.'],
                'Áp dụng phương pháp bảo vệ điện hóa (anode hi sinh).', ['Bước 1: Chọn kim loại mạnh hơn Fe gắn tiếp xúc để nó làm anode.'],
                'Gắn kim loại yếu hơn sắt.', 'Anode hi sinh phải mạnh hơn kim loại cần bảo vệ.', 'Zn mạnh hơn Fe',
            ),
            'hh_mcq_fructose_test': (
                'carbohydrate', 'Tính chất của glucose và fructose',
                'Thuốc thử nào dùng để phân biệt trực tiếp dung dịch glucose với dung dịch fructose trong môi trường trung tính hoặc hơi acid?',
                ['Nước bromine ($Br_2$)', 'Dung dịch $AgNO_3/NH_3$', 'Dung dịch $NaCl$', 'Nước cất'],
                ['Chính xác: Glucose làm mất màu nước bromine còn fructose thì không.', 'Trong môi trường kiềm $NH_3$, fructose chuyển hóa thành glucose nên cả hai đều tráng bạc.', 'NaCl không phản ứng.', 'Không phân biệt được.'],
                'Chú ý môi trường pH khi chuyển hóa aldose–ketose.', ['Bước 1: Nước bromine oxi hóa nhóm -CHO của glucose.'],
                'Dùng $AgNO_3/NH_3$ để phân biệt glucose và fructose.', 'Phân biệt bằng nước bromine.', 'Glucose mất màu $Br_2$',
            ),
            'hh_mcq_ester_odor': (
                'este_lipid', 'Tính chất vật lí & ứng dụng ester',
                'Ester nào sau đây nổi tiếng với mùi hương chuối chín được dùng nhiều trong công nghiệp hương liệu thực phẩm?',
                ['Isoamyl acetate', 'Ethyl formate', 'Methyl acrylate', 'Glyceryl tristearate'],
                ['Chính xác: Isoamyl acetate ($CH_3COOCH_2CH_2CH(CH_3)_2$) có mùi chuối chín.', 'Ethyl formate có mùi đào chín.', 'Methyl acrylate dùng tổng hợp polymer.', 'Chất béo rắn không mùi chuối.'],
                'Ghi nhớ mùi hương đặc trưng của ester thực tế.', ['Bước 1: Isoamyl acetate → mùi chuối chín.'],
                'Nhầm ethyl butyrate (dứa) với isoamyl acetate (chuối).', 'Lập bảng nhỏ 3 mùi ester quen thuộc.', 'Isoamyl acetate = chuối',
            ),
            'hh_mcq_soap_micelle': (
                'este_lipid', 'Cơ chế giặt rửa của xà phòng',
                'Vì sao phân tử xà phòng có thể kéo vết dầu mỡ tách khỏi sợi vải và tan phân tán vào nước?',
                ['Có đầu ưa nước (ion carboxylate) và đuôi kị nước (gốc hydrocarbon dài)', 'Chỉ tan trong dầu hỏa, không tan trong nước', 'Phản ứng tỏa nhiệt làm bay hơi ngay sợi vải', 'Có tính acid rất mạnh hòa tan thép'],
                ['Chính xác: Đuôi kị nước cắm vào giọt dầu, đầu ưa nước quay ra ngoài tạo micelle.', 'Xà phòng hòa tan phân tán tốt trong nước.', 'Không làm bay hơi sợi vải.', 'Xà phòng có tính kiềm nhẹ.'],
                'Hiểu cấu tạo lưỡng cực ưa nước – kị nước.', ['Bước 1: Nhóm $-COO^-$ ưa nước; mạch hydrocarbon dài kị nước/ưa dầu.'],
                'Nhầm đầu ưa nước là đuôi hydrocarbon.', 'Vẽ đầu tròn (ưa nước) + đuôi dài (ưa dầu).', 'Micelle ưa nước – kị nước',
            ),
            'hh_mcq_fe_titration': (
                'kim_loai_kiem_chuyen_tiep', 'Chuẩn độ oxi hóa – khử',
                'Trong phép chuẩn độ dung dịch $FeSO_4$ (trong môi trường $H_2SO_4$ loãng) bằng dung dịch chuẩn $KMnO_4$, dấu hiệu kết thúc chuẩn độ là gì?',
                ['Xuất hiện màu hồng nhạt bền khoảng 20–30 giây', 'Xuất hiện kết tủa trắng dày đặc', 'Thoát khí màu nâu đỏ mùi hắc', 'Dung dịch chuyển xanh lam thẫm'],
                ['Chính xác: $KMnO_4$ tự làm chất chỉ thị nhờ màu tím hồng khi dư rất nhỏ.', 'Không có kết tủa trắng.', 'Không thoát khí $NO_2$.', 'Đó là phức đồng.'],
                'Nhận diện điểm tương đương chuẩn độ $KMnO_4$.', ['Bước 1: Khi $Fe^{2+}$ hết, 1 giọt $KMnO_4$ dư tạo màu hồng nhạt bền.'],
                'Chờ dung dịch chuyển tím đậm (đã quá điểm tương đương).', 'Dừng ở hồng nhạt bền 20–30 giây.', '$Fe^{2+} \\to Fe^{3+}$ (hồng nhạt)',
            ),
        }
        topic, tvi, stem, opts, diags, core, steps, mist, fix, form = specs[k]
        return _make_mcq(
            rng, arch=k, topic=topic, topic_vi=tvi, bp_badge=bp_badge,
            stem=stem, opts=opts, diags=diags, core=core, steps=steps,
            mistake=mist, fix=fix, formula=form,
        )

    # TRUE_FALSE (mở rộng 9 tình huống phủ đủ 6 chương Hóa 12)
    pool = [
        'hh_tf_polymer', 'hh_tf_fat_soap', 'hh_tf_galvani', 'hh_tf_amino_zwitter', 'hh_tf_hard_water',
        'hh_tf_carb_silver', 'hh_tf_amine_base', 'hh_tf_electrolysis', 'hh_tf_transition_cu',
    ]
    k = _pick_fresh(rng, pool, used_archetypes, slot_index)
    if k == 'hh_tf_carb_silver':
        return _make_tf(
            arch=k, topic='carbohydrate', topic_vi='Glucose, fructose & phản ứng tráng bạc', bp_badge=bp_badge,
            stem='Trong phòng thí nghiệm, học sinh thử phản ứng của dung dịch glucose với thuốc thử Tollens ($AgNO_3/NH_3$) và nước bromine ($Br_2$). Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'Trong môi trường trung tính, glucose làm mất màu nước bromine do có nhóm aldehyde (-CHO).', 'isTrue': True, 'explanationVi': 'a) Đúng: Nước $Br_2$ oxi hóa glucose thành gluconic acid.'},
                {'key': 'b', 'textVi': '1 mol glucose phản ứng tối đa với thuốc thử Tollens tạo ra 1 mol kết tủa Ag.', 'isTrue': False, 'explanationVi': 'b) Sai: Tỉ lệ mol chuẩn là 1 glucose → 2 Ag.'},
                {'key': 'c', 'textVi': 'Trong môi trường kiềm của $NH_3$, fructose chuyển hóa thuận nghịch thành glucose nên cũng tráng bạc được.', 'isTrue': True, 'explanationVi': 'c) Đúng: Do đó không dùng $AgNO_3/NH_3$ phân biệt hai chất này.'},
                {'key': 'd', 'textVi': 'Tinh bột cho phản ứng tráng bạc mạnh ngay cả khi chưa thủy phân.', 'isTrue': False, 'explanationVi': 'd) Sai: Tinh bột không có nhóm aldehyde tự do.'},
            ],
            core='Phân biệt glucose, fructose và polysaccharide.',
            steps=['Bước 1: Glucose mất màu $Br_2$; fructose tráng bạc được trong $NH_3$ (a, c Đúng).', 'Bước 2: Tỉ lệ 1:2; tinh bột không tráng bạc trực tiếp (b, d Sai).'],
            mistake='Dùng thuốc thử Tollens phân biệt glucose và fructose.', fix='Dùng nước bromine ở môi trường thường.', formula='1 glucose → 2 Ag',
        )
    if k == 'hh_tf_amine_base':
        return _make_tf(
            arch=k, topic='amine_amino_protein', topic_vi='Tính base của methylamine và aniline', bp_badge=bp_badge,
            stem='So sánh hai hợp chất hữu cơ chứa nitrogen là methylamine ($CH_3NH_2$) và aniline ($C_6H_5NH_2$). Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'Dung dịch methylamine trong nước làm giấy quỳ tím ẩm chuyển xanh.', 'isTrue': True, 'explanationVi': 'a) Đúng: Nhóm methyl đẩy electron làm tăng tính base.'},
                {'key': 'b', 'textVi': 'Aniline có tính base mạnh hơn methylamine vì có vòng benzene.', 'isTrue': False, 'explanationVi': 'b) Sai: Vòng benzene hút electron làm tính base của aniline rất yếu.'},
                {'key': 'c', 'textVi': 'Cả methylamine và aniline đều phản ứng được với dung dịch acid HCl tạo muối.', 'isTrue': True, 'explanationVi': 'c) Đúng: Cặp e tự do trên nguyên tử N nhận proton $H^+$.'},
                {'key': 'd', 'textVi': 'Nhỏ nước bromine vào dung dịch aniline không thấy hiện tượng kết tủa nào.', 'isTrue': False, 'explanationVi': 'd) Sai: Xuất hiện kết tủa trắng 2,4,6-tribromoaniline.'},
            ],
            core='Phân tích ảnh hưởng cấu tạo lên tính chất amine.',
            steps=['Bước 1: Methylamine làm xanh quỳ; cả hai tác dụng HCl (a, c Đúng).', 'Bước 2: Aniline yếu base và tạo kết tủa trắng với $Br_2$ (b, d Sai).'],
            mistake='Nghĩ mọi amine đều làm xanh quỳ tím.', fix='So sánh gốc đẩy e vs gốc hút e.', formula='$C_6H_5NH_2 < NH_3 < CH_3NH_2$',
        )
    if k == 'hh_tf_electrolysis':
        return _make_tf(
            arch=k, topic='dien_hoa_kim_loai', topic_vi='Điện phân dung dịch muối đồng', bp_badge=bp_badge,
            stem='Tiến hành điện phân dung dịch $CuSO_4$ bằng điện cực trơ graphite trong thời gian nhất định. Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'Tại cathode (cực âm), ion $Cu^{2+}$ bị khử tạo kim loại đồng màu đỏ bám trên điện cực.', 'isTrue': True, 'explanationVi': 'a) Đúng: $Cu^{2+} + 2e \\to Cu$.'},
                {'key': 'b', 'textVi': 'Tại anode (cực dương), khí thoát ra là khí hydrogen ($H_2$).', 'isTrue': False, 'explanationVi': 'b) Sai: $H_2O$ bị oxi hóa tại anode tạo khí oxygen ($O_2$).'},
                {'key': 'c', 'textVi': 'Màu xanh lam của dung dịch nhạt dần theo thời gian do nồng độ ion $Cu^{2+}$ giảm.', 'isTrue': True, 'explanationVi': 'c) Đúng: Ion đồng chuyển dần thành kim loại Cu.'},
                {'key': 'd', 'textVi': 'Dung dịch sau điện phân có độ pH tăng mạnh do sinh thêm ion $OH^-$.', 'isTrue': False, 'explanationVi': 'd) Sai: Sinh thêm ion $H^+$ ($H_2SO_4$) nên pH giảm.'},
            ],
            core='Xác định sản phẩm tại hai điện cực khi điện phân $CuSO_4$.',
            steps=['Bước 1: Cathode ra Cu, màu xanh nhạt dần (a, c Đúng).', 'Bước 2: Anode ra $O_2$ và sinh $H^+$ làm pH giảm (b, d Sai).'],
            mistake='Nhầm cực xảy ra khử và oxi hóa.', fix='Nhớ "Cathode khử, Anode oxi hóa".', formula='$2CuSO_4 + 2H_2O \\to 2Cu + O_2 + 2H_2SO_4$',
        )
    if k == 'hh_tf_transition_cu':
        return _make_tf(
            arch=k, topic='kim_loai_kiem_chuyen_tiep', topic_vi='Phức chất đồng & kim loại chuyển tiếp', bp_badge=bp_badge,
            stem='Kim loại chuyển tiếp dãy thứ nhất (Fe, Cu, Cr) có khả năng tạo nhiều trạng thái oxi hóa và phức chất có màu đặc trưng. Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'Khi nhỏ $NH_3$ dư vào $CuSO_4$, kết tủa $Cu(OH)_2$ tan tạo dung dịch phức xanh lam thẫm.', 'isTrue': True, 'explanationVi': 'a) Đúng: Ion phức $[Cu(NH_3)_4]^{2+}$.'},
                {'key': 'b', 'textVi': 'Kim loại chuyển tiếp không thể tạo hợp chất có màu trong dung dịch nước.', 'isTrue': False, 'explanationVi': 'b) Sai: Rất nhiều ion như $Cu^{2+}$, $Fe^{3+}$, $Cr_2O_7^{2-}$ có màu rực rỡ.'},
                {'key': 'c', 'textVi': 'Trong chuẩn độ $Fe^{2+}$ bằng $KMnO_4$ trong môi trường $H_2SO_4$, màu tím của $KMnO_4$ bị mất màu cho tới sát điểm tương đương.', 'isTrue': True, 'explanationVi': 'c) Đúng: $MnO_4^-$ bị khử thành $Mn^{2+}$ gần như không màu.'},
                {'key': 'd', 'textVi': 'Sắt nguyên chất có thể đẩy được ion $Na^+$ ra khỏi dung dịch muối NaCl ở nhiệt độ thường.', 'isTrue': False, 'explanationVi': 'd) Sai: Fe đứng sau Na rất xa trong dãy hoạt động hóa học.'},
            ],
            core='Nắm tính chất đặc trưng phức chất và oxi hóa – khử dãy chuyển tiếp.',
            steps=['Bước 1: Phức Cu xanh lam thẫm; $KMnO_4$ mất màu (a, c Đúng).', 'Bước 2: Có màu rực rỡ; Fe không đẩy được $Na^+$ (b, d Sai).'],
            mistake='Nhầm Fe mạnh hơn Na.', fix='Dựa vào dãy thế điện cực chuẩn.', formula='$[Cu(NH_3)_4]^{2+}$ xanh thẫm',
        )
    if k == 'hh_tf_polymer':
        return _make_tf(
            arch=k, topic='polymer', topic_vi='Vật liệu polymer tổng hợp', bp_badge=bp_badge,
            stem='Một xưởng sản xuất bao bì sử dụng polyethylene (PE), poly(vinyl chloride) (PVC) và sợi nylon-6,6. Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'PE và PVC đều được điều chế bằng phản ứng trùng hợp.', 'isTrue': True, 'explanationVi': 'a) Đúng: Monomer đều chứa nối đôi C=C.'},
                {'key': 'b', 'textVi': 'Nylon-6,6 là polymer thiên nhiên thu hoạch trực tiếp từ kén tằm.', 'isTrue': False, 'explanationVi': 'b) Sai: Nylon-6,6 là tơ tổng hợp.'},
                {'key': 'c', 'textVi': 'Tái chế phân loại nhựa đúng mã giúp giảm rác thải polymer khó phân hủy.', 'isTrue': True, 'explanationVi': 'c) Đúng: Giải pháp kinh tế tuần hoàn.'},
                {'key': 'd', 'textVi': 'Đốt PVC ngoài trời không tạo khí độc hại cho sức khỏe.', 'isTrue': False, 'explanationVi': 'd) Sai: Cháy PVC sinh khí HCl và hợp chất chứa chlorine độc.'},
            ],
            core='Phân loại polymer và an toàn môi trường.',
            steps=['Bước 1: PE/PVC trùng hợp; tái chế giảm ô nhiễm (a, c Đúng).', 'Bước 2: Nylon-6,6 là tổng hợp; đốt PVC sinh khí độc (b, d Sai).'],
            mistake='Nhầm tơ tằm với nylon.', fix='Tơ tằm là thiên nhiên; nylon là tổng hợp.', formula='Trùng hợp (C=C) vs Trùng ngưng',
        )
    if k == 'hh_tf_fat_soap':
        return _make_tf(
            arch=k, topic='este_lipid', topic_vi='Chất béo & hydrogen hóa', bp_badge=bp_badge,
            stem='Trong công nghiệp thực phẩm, người ta hydrogen hóa một phần dầu thực vật lỏng chứa triolein để tạo bơ thực vật bán rắn. Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'Triolein là chất béo không no, ở điều kiện thường tồn tại trạng thái lỏng.', 'isTrue': True, 'explanationVi': 'a) Đúng: Chứa gốc acid béo có liên kết đôi C=C.'},
                {'key': 'b', 'textVi': 'Phản ứng cộng $H_2$ biến liên kết đôi thành liên kết đơn làm tăng nhiệt độ nóng chảy.', 'isTrue': True, 'explanationVi': 'b) Đúng: Chuyển sang chất béo no dạng rắn hơn.'},
                {'key': 'c', 'textVi': 'Thủy phân chất béo trong dung dịch NaOH là phản ứng thuận nghịch.', 'isTrue': False, 'explanationVi': 'c) Sai: Xà phòng hóa là phản ứng một chiều.'},
                {'key': 'd', 'textVi': 'Sản phẩm alcohol thu được khi xà phòng hóa bất kì triglyceride nào là ethanol.', 'isTrue': False, 'explanationVi': 'd) Sai: Luôn thu được glycerol.'},
            ],
            core='Phân biệt chất béo no/không no và phản ứng đặc trưng.',
            steps=['Bước 1: Triolein lỏng, cộng $H_2$ tăng nhiệt độ nóng chảy (a, b Đúng).', 'Bước 2: Xà phòng hóa 1 chiều và sinh glycerol (c, d Sai).'],
            mistake='Nhầm glycerol với ethanol.', fix='Chất béo là triester của glycerol.', formula='Triolein + 3H₂ → Tristearin',
        )
    if k == 'hh_tf_galvani':
        return _make_tf(
            arch=k, topic='dien_hoa_kim_loai', topic_vi='Hoạt động của pin Galvani Zn–Cu', bp_badge=bp_badge,
            stem='Xét pin điện hóa chuẩn Zn–Cu gồm hai cặp oxi hóa – khử $E^\\circ(Zn^{2+}/Zn) = -0{,}76\\text{ V}$ và $E^\\circ(Cu^{2+}/Cu) = +0{,}34\\text{ V}$. Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'Thanh Zn đóng vai trò anode (cực âm) và bị oxi hóa tạo ion $Zn^{2+}$.', 'isTrue': True, 'explanationVi': 'a) Đúng: Thế Zn thấp hơn Cu nên xảy ra oxi hóa tại anode.'},
                {'key': 'b', 'textVi': 'Electron ở mạch ngoài chạy từ cực Cu sang cực Zn.', 'isTrue': False, 'explanationVi': 'b) Sai: Electron di chuyển từ anode (Zn) sang cathode (Cu).'},
                {'key': 'c', 'textVi': 'Suất điện động chuẩn của pin bằng $1{,}10\\text{ V}$.', 'isTrue': True, 'explanationVi': 'c) Đúng: $0{,}34 - (-0{,}76) = 1{,}10$ V.'},
                {'key': 'd', 'textVi': 'Cầu muối có nhiệm vụ ngăn cản hoàn toàn mọi ion di chuyển làm pin ngừng ngay lập tức.', 'isTrue': False, 'explanationVi': 'd) Sai: Cầu muối giúp cân bằng điện tích hai dung dịch để pin hoạt động liên tục.'},
            ],
            core='Nắm chiều dòng electron và tính suất điện động pin.',
            steps=['Bước 1: Zn là anode âm, $E^\\circ_{pin} = 1{,}10$ V (a, c Đúng).', 'Bước 2: e chạy Zn → Cu; cầu muối trung hòa điện tích (b, d Sai).'],
            mistake='Đảo chiều dòng electron.', fix='Anode nhường e → e đi từ anode sang cathode.', formula='$E^\\circ_{pin} = 0{,}34 - (-0{,}76)$',
        )
    if k == 'hh_tf_amino_zwitter':
        return _make_tf(
            arch=k, topic='amine_amino_protein', topic_vi='Ion lưỡng cực của amino acid', bp_badge=bp_badge,
            stem='Glycine ($H_2N-CH_2-COOH$) tồn tại chủ yếu ở dạng ion lưỡng cực trong dung dịch nước trung tính. Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'Glycine có tính lưỡng tính, tác dụng được với cả dung dịch HCl và NaOH.', 'isTrue': True, 'explanationVi': 'a) Đúng: Chứa đồng thời nhóm $-NH_2$ và $-COOH$.'},
                {'key': 'b', 'textVi': 'Trong môi trường acid mạnh, glycine chuyển sang dạng cation và di chuyển về cực âm khi điện di.', 'isTrue': True, 'explanationVi': 'b) Đúng: Proton hóa thành $H_3N^+-CH_2-COOH$.'},
                {'key': 'c', 'textVi': 'Glycine có nhiệt độ nóng chảy thấp hơn nhiều so với hydrocarbon tương đương.', 'isTrue': False, 'explanationVi': 'c) Sai: Ion lưỡng cực tạo liên kết tĩnh điện mạnh nên nhiệt độ nóng chảy rất cao.'},
                {'key': 'd', 'textVi': 'Dung dịch glycine làm quỳ tím chuyển sang màu đỏ rực.', 'isTrue': False, 'explanationVi': 'd) Sai: Có 1 nhóm $-NH_2$ và 1 $-COOH$ nên không đổi màu quỳ.'},
            ],
            core='Hiểu cân bằng ion lưỡng cực theo pH.',
            steps=['Bước 1: Lưỡng tính và di chuyển về cực âm ở pH thấp (a, b Đúng).', 'Bước 2: Nhiệt độ nóng chảy cao, trung tính với quỳ (c, d Sai).'],
            mistake='Nhầm amino acid có 1-1 nhóm vẫn làm đỏ quỳ.', fix='Đếm số nhóm $-NH_2$ và $-COOH$.', formula='pH thấp → cation (+)',
        )
    return _make_tf(
        arch='hh_tf_hard_water', topic='kim_loai_kiem_chuyen_tiep', topic_vi='Nước cứng và cặn nồi hơi', bp_badge=bp_badge,
        stem='Nguồn nước giếng khoan có chứa nhiều ion $Ca^{2+}$, $Mg^{2+}$ và $HCO_3^-$. Xét tính Đúng / Sai của 4 nhận định sau:',
        statements=[
            {'key': 'a', 'textVi': 'Nước này mang tính cứng tạm thời, có thể làm mềm bớt bằng cách đun sôi.', 'isTrue': True, 'explanationVi': 'a) Đúng: Chứa muối hydrogen carbonate.'},
            {'key': 'b', 'textVi': 'Dùng nước cứng giặt quần áo làm tăng lượng bọt xà phòng tạo ra.', 'isTrue': False, 'explanationVi': 'b) Sai: Tạo kết tủa muối Ca/Mg làm hao tốn xà phòng.'},
            {'key': 'c', 'textVi': 'Lớp cặn $CaCO_3$ bám thành nồi hơi làm giảm hiệu suất truyền nhiệt.', 'isTrue': True, 'explanationVi': 'c) Đúng: Gây tốn nhiên liệu và nguy cơ nổ nồi hơi.'},
            {'key': 'd', 'textVi': 'Thêm NaCl vào nước cứng sẽ kết tủa hết toàn bộ ion $Mg^{2+}$.', 'isTrue': False, 'explanationVi': 'd) Sai: $MgCl_2$ tan tốt.'},
        ],
        core='Phân biệt nước cứng tạm thời và tác hại thực tế.',
        steps=['Bước 1: Đun sôi loại $HCO_3^-$, cặn giảm truyền nhiệt (a, c Đúng).', 'Bước 2: Hao xà phòng, NaCl không kết tủa $Mg^{2+}$ (b, d Sai).'],
        mistake='Nhầm nước cứng giúp tiết kiệm xà phòng.', fix='Tạo cặn muối acid béo không tan.', formula='Đun sôi: $Ca(HCO_3)_2 \\to CaCO_3\\downarrow$',
    )


def build_expanded_vat_ly(
    rng: random.Random,
    *,
    q_format: str,
    bp_badge: str,
    slot_index: int,
    used_archetypes: set[str] | None,
) -> dict[str, Any] | None:
    if q_format == 'SHORT_ANSWER':
        pool = [
            'vl_sa_heat_q', 'vl_sa_boyle_p2', 'vl_sa_charles_p2',
            'vl_sa_faraday_ec', 'vl_sa_lorentz_f', 'vl_sa_transformer',
            'vl_sa_halflife', 'vl_sa_binding_e', 'vl_sa_first_law',
            'vl_sa_latent_boil', 'vl_sa_ac_rms', 'vl_sa_gas_v2',
        ]
        k = _pick_fresh(rng, pool, used_archetypes, slot_index)
        if k == 'vl_sa_heat_q':
            m = rng.choice([1, 2])
            dt = rng.choice([20, 30, 50])
            q_kj = int(round(m * 4.2 * dt))
            return _make_sa(
                arch=k, topic='vat_ly_nhiet', topic_vi='Nhiệt lượng đun nóng nước', bp_badge=bp_badge,
                stem=f'Truyền nhiệt để {m} kg nước (c = 4200 J/(kg·K)) tăng nhiệt độ thêm {dt}°C. Nhiệt lượng Q nước nhận vào bằng bao nhiêu kJ?',
                canonical=str(q_kj), rounding='Điền số nguyên (kJ).',
                core='Tính $Q = mc\\Delta t$ rồi chia 1000.',
                steps=[f'Bước 1: $Q = {m} \\times 4{{,}}2 \\times {dt} = {q_kj}$ kJ.'],
                mistake='Quên đổi J sang kJ.', fix='4200 J = 4,2 kJ.', formula='$Q = mc\\Delta T$',
            )
        if k == 'vl_sa_boyle_p2':
            p1 = rng.choice([1, 2])
            v1 = rng.choice([6, 8, 12])
            v2 = v1 // 2
            return _make_sa(
                arch=k, topic='khi_ly_tuong', topic_vi='Định luật Boyle đẳng nhiệt', bp_badge=bp_badge,
                stem=f'Một lượng khí lí tưởng có thể tích {v1} lít ở áp suất {p1} atm. Nén đẳng nhiệt đến thể tích {v2} lít thì áp suất khí bằng bao nhiêu atm?',
                canonical=str(p1 * 2), rounding='Điền số nguyên (atm).',
                core='$p_1V_1 = p_2V_2$.',
                steps=[f'Bước 1: $p_2 = {p1} \\times {v1} / {v2} = {p1*2}$ atm.'],
                mistake='Chia đôi thay vì nhân đôi.', fix='Thể tích giảm một nửa thì áp suất tăng gấp đôi.', formula='$p_1V_1 = p_2V_2$',
            )
        if k == 'vl_sa_charles_p2':
            t1_c = rng.choice([27, 47])
            t1_k = t1_c + 273
            ratio = rng.choice([2, 3])
            p1 = rng.choice([1.2, 1.5, 2.0])
            p2 = round(p1 * ratio, 1)
            t2_c = t1_k * ratio - 273
            return _make_sa(
                arch=k, topic='khi_ly_tuong', topic_vi='Đẳng tích & nhiệt độ Kelvin', bp_badge=bp_badge,
                stem=f'Khí lí tưởng trong bình kín ở {t1_c}°C có áp suất {str(p1).replace(".", ",")} atm. Đun đẳng tích đến {t2_c}°C thì áp suất bằng bao nhiêu atm?',
                canonical=_fmt_short(p2), rounding='Tối đa 1 chữ số thập phân (atm).',
                core='Đổi sang K: $T = t + 273$.',
                steps=[f'Bước 1: $T_1 = {t1_k}$ K, $T_2 = {t1_k*ratio}$ K.', f'Bước 2: $p_2 = {p1} \\times {ratio} = {p2}$ atm.'],
                mistake='Quên cộng 273.', fix='Luôn dùng nhiệt độ Kelvin.', formula='$p_1/T_1 = p_2/T_2$',
            )
        if k == 'vl_sa_faraday_ec':
            n = rng.choice([20, 40, 50])
            dp = rng.choice([0.1, 0.2, 0.3])
            dt = rng.choice([1, 2])
            ec = round(n * dp / dt, 1)
            return _make_sa(
                arch=k, topic='tu_truong_cam_ung', topic_vi='Suất điện động cảm ứng Faraday', bp_badge=bp_badge,
                stem=f'Khung dây có {n} vòng dây đặt trong từ trường. Trong {dt} s, từ thông qua mỗi vòng giảm đều lượng {str(dp).replace(".", ",")} Wb. Độ lớn suất điện động cảm ứng bằng bao nhiêu V?',
                canonical=_fmt_short(ec), rounding='Tối đa 1 chữ số thập phân (V).',
                core='$|e_c| = N|\\Delta\\Phi/\\Delta t|$.',
                steps=[f'Bước 1: $|e_c| = {n} \\times {dp} / {dt} = {ec}$ V.'],
                mistake='Quên nhân số vòng N.', fix='Nhân đủ N vòng dây.', formula='$|e_c| = N|\\Delta\\Phi/\\Delta t|$',
            )
        if k == 'vl_sa_lorentz_f':
            b = rng.choice([0.2, 0.4, 0.5])
            i = rng.choice([2, 4, 5])
            l_cm = rng.choice([50, 100])
            f_val = round(b * i * (l_cm / 100.0), 1)
            return _make_sa(
                arch=k, topic='tu_truong_cam_ung', topic_vi='Lực từ tác dụng lên dây dẫn', bp_badge=bp_badge,
                stem=f'Đoạn dây dẫn dài {l_cm} cm mang dòng điện {i} A đặt vuông góc với từ trường đều B = {str(b).replace(".", ",")} T. Lực từ tác dụng lên đoạn dây bằng bao nhiêu N?',
                canonical=_fmt_short(f_val), rounding='Tối đa 1 chữ số thập phân (N).',
                core='$F = BIL\\sin 90^\\circ$.',
                steps=[f'Bước 1: $L = {l_cm/100}$ m.', f'Bước 2: $F = {b} \\times {i} \\times {l_cm/100} = {f_val}$ N.'],
                mistake='Quên đổi cm sang m.', fix='Chiều dài phải ở hệ SI (mét).', formula='$F = BIL\\sin\\alpha$',
            )
        if k == 'vl_sa_transformer':
            u1 = rng.choice([200, 220, 240])
            ratio = rng.choice([2, 4])
            return _make_sa(
                arch=k, topic='tu_truong_cam_ung', topic_vi='Máy biến áp lí tưởng', bp_badge=bp_badge,
                stem=f'Máy biến áp lí tưởng có tỉ số vòng $N_2/N_1 = {ratio}$ đặt vào nguồn xoay chiều $U_1 = {u1}$ V. Điện áp hiệu dụng $U_2$ ở thứ cấp bằng bao nhiêu V?',
                canonical=str(u1 * ratio), rounding='Điền số nguyên (V).',
                core='$U_2 = U_1 \\cdot N_2/N_1$.',
                steps=[f'Bước 1: $U_2 = {u1} \\times {ratio} = {u1*ratio}$ V.'],
                mistake='Chia ngược tỉ số.', fix='Tăng số vòng dây là máy tăng áp.', formula='$U_2/U_1 = N_2/N_1$',
            )
        if k == 'vl_sa_halflife':
            m0 = rng.choice([80, 120, 160, 200])
            k_t = rng.choice([2, 3])
            rem = m0 // (2**k_t)
            t_h = rng.choice([5, 8, 10])
            return _make_sa(
                arch=k, topic='vat_ly_hat_nhan', topic_vi='Định luật phóng xạ & chu kì bán rã', bp_badge=bp_badge,
                stem=f'Một mẫu chất phóng xạ ban đầu nặng {m0} g có chu kì bán rã T = {t_h} ngày. Sau thời gian t = {k_t * t_h} ngày, khối lượng chất phóng xạ còn lại bằng bao nhiêu gam?',
                canonical=str(rem), rounding='Điền số nguyên (g).',
                core='$m = m_0 \\cdot 2^{-t/T}$.',
                steps=[f'Bước 1: $t/T = {k_t}$.', f'Bước 2: $m = {m0} / 2^{k_t} = {rem}$ g.'],
                mistake='Trả nhầm khối lượng đã phân rã.', fix='Đọc kỹ "còn lại" hay "bị phân rã".', formula='$m = m_0 / 2^{t/T}$',
            )
        if k == 'vl_sa_binding_e':
            dm_milli = rng.choice([20, 30, 40])  # 0.02, 0.03, 0.04 u
            dm = dm_milli / 1000.0
            e_mev = round(dm * 931.5, 1)
            return _make_sa(
                arch=k, topic='vat_ly_hat_nhan', topic_vi='Năng lượng liên kết hạt nhân', bp_badge=bp_badge,
                stem=f'Một hạt nhân có độ hụt khối $\\Delta m = {str(dm).replace(".", ",")}\\text{{ u}}$ (lấy $1\\text{{ u}}c^2 = 931{{,}}5\\text{{ MeV}}$). Năng lượng liên kết làm tròn đến số nguyên bằng bao nhiêu MeV?',
                canonical=str(int(round(e_mev))), rounding='Làm tròn đến số nguyên (MeV).',
                core='$W_{lk} = \\Delta m \\cdot 931{,}5$ MeV.',
                steps=[f'Bước 1: $W_{{lk}} = {dm} \\times 931{{,}}5 = {e_mev}$ MeV $\\approx {int(round(e_mev))}$ MeV.'],
                mistake='Quên làm tròn đúng hàng đơn vị.', fix='Nhân chính xác 931,5.', formula='$W_{lk} = \\Delta m \\cdot c^2$',
            )
        if k == 'vl_sa_first_law':
            q = rng.choice([200, 300, 400])
            a_work = rng.choice([80, 120, 150])
            du = q - a_work
            return _make_sa(
                arch=k, topic='vat_ly_nhiet', topic_vi='Định luật I Nhiệt động lực học', bp_badge=bp_badge,
                stem=f'Một khối khí nhận nhiệt lượng Q = {q} J và thực hiện công có độ lớn {a_work} J (quy ước $\\Delta U = Q + A$, hệ sinh công $A < 0$). Độ biến thiên nội năng $\\Delta U$ bằng bao nhiêu J?',
                canonical=str(du), rounding='Điền số nguyên (J).',
                core='Hệ nhận nhiệt $Q > 0$, sinh công $A < 0$.',
                steps=[f'Bước 1: $\\Delta U = {q} + (-{a_work}) = {du}$ J.'],
                mistake='Cộng cả hai đại lượng dương.', fix='Sinh công làm giảm nội năng nên $A < 0$.', formula='$\\Delta U = Q + A$',
            )
        if k == 'vl_sa_latent_boil':
            m = rng.choice([0.1, 0.2, 0.5])
            q_kj = int(round(m * 2260))
            return _make_sa(
                arch=k, topic='vat_ly_nhiet', topic_vi='Nhiệt hóa hơi riêng của nước', bp_badge=bp_badge,
                stem=f'Để làm hóa hơi hoàn toàn {str(m).replace(".", ",")} kg nước ở nhiệt độ sôi 100°C (biết nhiệt hóa hơi riêng $L = 2260$ kJ/kg), cần truyền nhiệt lượng bằng bao nhiêu kJ?',
                canonical=str(q_kj), rounding='Điền số nguyên (kJ).',
                core='$Q = L \\cdot m$.',
                steps=[f'Bước 1: $Q = 2260 \\times {m} = {q_kj}$ kJ.'],
                mistake='Cộng thêm nhiệt lượng đun nóng từ 20°C.', fix='Nước đã ở sẵn 100°C.', formula='$Q = L \\cdot m$',
            )
        if k == 'vl_sa_ac_rms':
            i_rms = rng.choice([2, 3, 4, 5])
            return _make_sa(
                arch=k, topic='tu_truong_cam_ung', topic_vi='Giá trị hiệu dụng dòng xoay chiều', bp_badge=bp_badge,
                stem=f'Một dòng điện xoay chiều có biểu thức $i = {i_rms}\\sqrt{{2}}\\cos(100\\pi t)\\text{{ (A)}}$. Cường độ dòng điện hiệu dụng I bằng bao nhiêu A?',
                canonical=str(i_rms), rounding='Điền số nguyên (A).',
                core='$I = I_0 / \\sqrt{2}$.',
                steps=[f'Bước 1: $I = ({i_rms}\\sqrt{{2}}) / \\sqrt{{2}} = {i_rms}$ A.'],
                mistake='Nhân thêm $\\sqrt{2}$.', fix='Hiệu dụng luôn nhỏ hơn cực đại.', formula='$I = I_0 / \\sqrt{2}$',
            )
        # vl_sa_gas_v2
        v1 = rng.choice([4, 6, 8])
        ratio = rng.choice([2, 3])
        return _make_sa(
            arch=k, topic='khi_ly_tuong', topic_vi='Định luật Charles quá trình đẳng áp', bp_badge=bp_badge,
            stem=f'Một lượng khí lí tưởng dãn đẳng áp từ nhiệt độ tuyệt đối 300 K lên {300*ratio} K. Nếu thể tích ban đầu là {v1} lít thì thể tích sau bằng bao nhiêu lít?',
            canonical=str(v1 * ratio), rounding='Điền số nguyên (lít).',
            core='$V_1/T_1 = V_2/T_2$.',
            steps=[f'Bước 1: $V_2 = {v1} \\times ({300*ratio}/300) = {v1*ratio}$ lít.'],
            mistake='Nhầm tỉ lệ nghịch.', fix='Đẳng áp: V tỉ lệ thuận với T (K).', formula='$V_2 = V_1 T_2 / T_1$',
        )

    if q_format == 'MULTIPLE_CHOICE':
        pool = [
            'vl_mcq_first_law', 'vl_mcq_specific_heat', 'vl_mcq_boiling_const',
            'vl_mcq_boyle_curve', 'vl_mcq_kelvin_zero', 'vl_mcq_kinetic_t',
            'vl_mcq_mag_unit', 'vl_mcq_lenz_law', 'vl_mcq_rms_heat',
            'vl_mcq_transformer_dc', 'vl_mcq_alpha_decay', 'vl_mcq_binding_stable',
        ]
        k = _pick_fresh(rng, pool, used_archetypes, slot_index)
        specs: dict[str, tuple[str, str, str, list[str], list[str], str, list[str], str, str, str]] = {
            'vl_mcq_first_law': (
                'vat_ly_nhiet', 'Quy ước dấu Định luật I Nhiệt động lực học',
                'Theo quy ước $\\Delta U = Q + A$ trong SGK Vật lí 12 (GDPT 2018), khi một khối khí nhận nhiệt lượng và sinh công thì dấu của $Q$ và $A$ là:',
                ['$Q > 0$ và $A < 0$', '$Q > 0$ và $A > 0$', '$Q < 0$ và $A > 0$', '$Q < 0$ và $A < 0$'],
                ['Chính xác: Hệ nhận nhiệt ($Q>0$), hệ thực hiện công ($A<0$).', 'A>0 là khi hệ nhận công từ bên ngoài.', 'Q<0 là khi hệ truyền nhiệt ra ngoài.', 'Cả hai đều âm là hệ vừa mất nhiệt vừa sinh công.'],
                'Nắm dấu năng lượng đi vào/ra khỏi hệ.', ['Bước 1: Đi vào hệ mang dấu +, đi ra khỏi hệ mang dấu −.'],
                'Nhầm quy ước cũ $\\Delta U = Q - A$.', 'Luôn viết rõ $\\Delta U = Q + A$ chuẩn GDPT 2018.', '$\\Delta U = Q + A$',
            ),
            'vl_mcq_specific_heat': (
                'vat_ly_nhiet', 'Nhiệt dung riêng',
                'Đơn vị đo của nhiệt dung riêng $c$ trong hệ SI là gì?',
                ['J/(kg·K)', 'J/kg', 'J/K', 'W/(m·K)'],
                ['Chính xác: $c = Q / (m \\cdot \\Delta T)$ có đơn vị J/(kg·K).', 'J/kg là nhiệt nóng chảy/hóa hơi riêng.', 'J/K là nhiệt dung toàn vật.', 'W/(m·K) là hệ số dẫn nhiệt.'],
                'Suy thứ nguyên từ $Q = mc\\Delta T$.', ['Bước 1: $c = Q/(m\\Delta T) \\Rightarrow$ J/(kg·K).'],
                'Nhầm với nhiệt hóa hơi riêng.', 'Kiểm tra có $\\Delta T$ ở mẫu không.', '$c = \\frac{Q}{m\\Delta T}$',
            ),
            'vl_mcq_boiling_const': (
                'vat_ly_nhiet', 'Quá trình chuyển thể chất lỏng',
                'Trong suốt thời gian một khối nước nguyên chất đang sôi ở áp suất chuẩn 1 atm, nhiệt độ của nước thay đổi như thế nào?',
                ['Không đổi ở 100°C', 'Tăng đều theo thời gian đun', 'Giảm dần về 0°C', 'Dao động ngẫu nhiên'],
                ['Chính xác: Nhiệt cung cấp dùng để phá vỡ liên kết giữa các phân tử chuyển sang thể hơi.', 'Chỉ tăng nhiệt trước khi đạt 100°C.', 'Không giảm nhiệt.', 'Nhiệt độ sôi cố định ở áp suất không đổi.'],
                'Phân biệt đoạn tăng nhiệt và đoạn chuyển thể.', ['Bước 1: Khi sôi, $Q = Lm$ giữ nhiệt độ không đổi.'],
                'Nghĩ đun càng lâu nước đang sôi càng nóng trên 100°C ở áp suất 1 atm.', 'Chuyển thể giữ T hằng.', '$T = \\text{const}$ khi sôi',
            ),
            'vl_mcq_boyle_curve': (
                'khi_ly_tuong', 'Đồ thị định luật Boyle',
                'Trong hệ tọa độ $(p, V)$, đường đẳng nhiệt của một lượng khí lí tưởng xác định có dạng đường gì?',
                ['Một nhánh đường hypebol', 'Đường thẳng đi qua gốc tọa độ', 'Đường thẳng song song trục áp suất', 'Đường parabol quay xuống'],
                ['Chính xác: Vì $p \\cdot V = \\text{const}$ nên $p$ tỉ lệ nghịch với $V$.', 'Đường qua gốc là đẳng tích/đẳng áp trên đồ thị chứa T.', 'Song song trục p là quá trình đẳng tích.', 'Không phải parabol.'],
                'Liên hệ phương trình $p = C/V$ với dạng đồ thị.', ['Bước 1: Hàm phân thức bậc nhất dạng $y = a/x$ là hypebol.'],
                'Nhầm với đường thẳng đẳng tích.', 'p–V đẳng nhiệt là hypebol.', '$pV = \\text{const}$',
            ),
            'vl_mcq_kelvin_zero': (
                'khi_ly_tuong', 'Thang nhiệt độ tuyệt đối Kelvin',
                'Nhiệt độ phòng 27°C tương ứng chính xác với giá trị nào trên thang nhiệt độ tuyệt đối Kelvin?',
                ['300 K', '246 K', '273 K', '327 K'],
                ['Chính xác: $T = 27 + 273 = 300$ K.', 'Lỗi trừ 273 thay vì cộng.', '273 K là 0°C.', 'Lỗi cộng dư 27.'],
                'Chuyển đổi $T(K) = t(°C) + 273$.', ['Bước 1: $27 + 273 = 300$ K.'],
                'Lấy $273 - 27$.', 'Độ C thấp hơn Kelvin 273 đơn vị.', '$T = t + 273$',
            ),
            'vl_mcq_kinetic_t': (
                'khi_ly_tuong', 'Động năng tịnh tiến trung bình phân tử khí',
                'Khi nhiệt độ tuyệt đối $T$ của một khối khí lí tưởng tăng gấp đôi, động năng tịnh tiến trung bình của phân tử khí sẽ:',
                ['Tăng gấp đôi', 'Tăng gấp bốn lần', 'Giảm một nửa', 'Không thay đổi'],
                ['Chính xác: $\\overline{E_đ} = \\frac{3}{2}kT$ tỉ lệ thuận với $T$.', 'Không phụ thuộc $T^2$.', 'Nhiệt tăng thì chuyển động nhanh hơn.', 'Chỉ khi T không đổi mới giữ nguyên.'],
                'Áp dụng công thức $\\overline{E_đ} = \\frac{3}{2}kT$.', ["Bước 1: $T' = 2T \\Rightarrow \\overline{E_đ}' = 2\\overline{E_đ}$."],
                'Nhầm động năng tỉ lệ với $T^2$.', 'Nhiệt độ tuyệt đối đo năng lượng nhiệt trung bình.', '$\\overline{E_đ} = \\frac{3}{2}kT$',
            ),
            'vl_mcq_mag_unit': (
                'tu_truong_cam_ung', 'Từ thông và cảm ứng từ',
                'Trong hệ SI, đơn vị của từ thông $\\Phi$ và cảm ứng từ $B$ lần lượt là:',
                ['Weber (Wb) và Tesla (T)', 'Tesla (T) và Weber (Wb)', 'Volt (V) và Ampe (A)', 'Henry (H) và Fara (F)'],
                ['Chính xác: Từ thông tính bằng Wb, cảm ứng từ tính bằng T.', 'Bị đảo thứ tự hai đại lượng.', 'Đó là điện áp và cường độ dòng điện.', 'Đó là độ tự cảm và điện dung.'],
                'Đúng cặp thứ tự đại lượng – đơn vị.', ['Bước 1: $\\Phi = BS\\cos\\alpha$ (Wb = T·m²).'],
                'Đảo vị trí Wb và T.', 'Nhìn kỹ từ "lần lượt".', '1 Wb = 1 T·m²',
            ),
            'vl_mcq_lenz_law': (
                'tu_truong_cam_ung', 'Định luật Lenz về chiều dòng điện cảm ứng',
                'Theo định luật Lenz, dòng điện cảm ứng xuất hiện trong mạch kín có chiều sao cho từ trường của nó:',
                ['Chống lại sự biến thiên từ thông ban đầu qua mạch kín', 'Luôn cùng chiều với từ trường ngoài dù từ thông tăng hay giảm', 'Luôn bằng không khi từ thông biến thiên nhanh', 'Không phụ thuộc độ biến thiên từ thông'],
                ['Chính xác: Tăng thì chống tăng (ngược chiều), giảm thì chống giảm (cùng chiều).', 'Chỉ cùng chiều khi từ thông giảm.', 'Biến thiên càng nhanh dòng càng mạnh.', 'Phụ thuộc trực tiếp dấu biến thiên.'],
                'Nhớ quy tắc bảo toàn năng lượng của Lenz.', ['Bước 1: Dòng cảm ứng sinh từ trường cảm ứng chống lại nguyên nhân sinh ra nó.'],
                'Luôn vẽ $\\vec{B_c}$ ngược chiều $\\vec{B}$.', 'Tăng → ngược; Giảm → cùng.', 'Chống lại biến thiên $\\Phi$',
            ),
            'vl_mcq_rms_heat': (
                'tu_truong_cam_ung', 'Tác dụng nhiệt dòng xoay chiều',
                'Giá trị hiệu dụng $I$ của dòng điện xoay chiều được định nghĩa tương đương với dòng điện không đổi gây ra cùng:',
                ['Nhiệt lượng tỏa ra trên cùng điện trở trong cùng thời gian', 'Tần số dao động cực đại', 'Cảm ứng từ tĩnh một chiều', 'Khối lượng electron đi qua mạch'],
                ['Chính xác: Định nghĩa hiệu dụng gắn với công suất tỏa nhiệt Joule-Lenz.', 'Dòng DC có tần số 0.', 'Không định nghĩa bằng từ trường tĩnh.', 'Không định nghĩa bằng khối lượng e.'],
                'Nắm ý nghĩa vật lí của giá trị hiệu dụng.', ['Bước 1: $Q = RI^2t$ là cơ sở xác định $I = I_0/\\sqrt{2}$.'],
                'Nghĩ $I$ bằng trung bình số học nửa chu kì.', 'Nhớ mối liên hệ hiệu dụng – tỏa nhiệt.', '$I = I_0 / \\sqrt{2}$',
            ),
            'vl_mcq_transformer_dc': (
                'tu_truong_cam_ung', 'Nguyên lí hoạt động máy biến áp',
                'Vì sao KHÔNG thể dùng máy biến áp thông thường để tăng hoặc giảm điện áp của nguồn pin một chiều (DC) không đổi?',
                ['Dòng DC không đổi tạo từ thông không biến thiên nên không xuất hiện suất điện động cảm ứng', 'Cuộn dây đồng chỉ dẫn được điện xoay chiều', 'Pin DC luôn có công suất vô hạn', 'Lõi thép chỉ bị từ hóa bởi dòng điện một chiều'],
                ['Chính xác: Theo Faraday, phải có $\\Delta\\Phi/\\Delta t \\neq 0$ mới cảm ứng được $U_2$.', 'Đồng dẫn tốt cả DC và AC.', 'Pin DC công suất hữu hạn.', 'Lõi thép vẫn dẫn từ nhưng từ thông không đổi.'],
                'Áp dụng điều kiện xuất hiện cảm ứng điện từ.', ['Bước 1: $\\Phi = \\text{const} \\Rightarrow e_c = 0$.'],
                'Cắm thẳng máy biến áp vào ắc quy DC.', 'Biến áp chỉ làm việc với điện biến thiên.', '$e_c = -N d\\Phi/dt$',
            ),
            'vl_mcq_alpha_decay': (
                'vat_ly_hat_nhan', 'Phóng xạ alpha ($\\alpha$)',
                'Khi một hạt nhân mẹ $^A_Z X$ phát ra một tia phóng xạ $\\alpha$ ($^4_2 He$), hạt nhân con tạo thành có số khối và điện tích lần lượt là:',
                ['$A - 4$ và $Z - 2$', '$A$ và $Z + 1$', '$A - 2$ và $Z - 4$', '$A + 4$ và $Z + 2$'],
                ['Chính xác: Bảo toàn số khối ($A = A\' + 4$) và điện tích ($Z = Z\' + 2$).', 'Đó là phóng xạ $\\beta^-$.', 'Bị đảo vị trí A và Z.', 'Cộng sai chiều phản ứng.'],
                'Bảo toàn A và Z trong phương trình hạt nhân.', ['Bước 1: $A\' = A - 4$, $Z\' = Z - 2$.'],
                'Nhầm tia $\\alpha$ với $\\beta^-$.', 'Hạt $\\alpha$ là hạt nhân Heli $^4_2 He$.', '$^A_Z X \\to ^4_2 He + ^{A-4}_{Z-2} Y$',
            ),
            'vl_mcq_binding_stable': (
                'vat_ly_hat_nhan', 'Độ bền vững của hạt nhân',
                'Đại lượng vật lí nào dùng trực tiếp để so sánh mức độ bền vững giữa hai hạt nhân có số khối khác nhau?',
                ['Năng lượng liên kết riêng ($W_{lk} / A$)', 'Số neutron trong hạt nhân', 'Đường kính ngoài của nguyên tử', 'Số electron lớp ngoài cùng'],
                ['Chính xác: Hạt nhân có năng lượng liên kết riêng càng lớn thì càng bền vững.', 'Số neutron không quyết định trực tiếp.', 'Đường kính nguyên tử không đo độ bền hạt nhân.', 'Electron quyết định tính chất hóa học.'],
                'Phân biệt năng lượng liên kết vs liên kết riêng.', ['Bước 1: Chia $W_{lk}$ cho số nucleon $A$ để so sánh công bằng.'],
                'So sánh bằng tổng $W_{lk}$ thay vì chia A.', 'Thêm chữ "riêng" = chia cho A.', '$\\varepsilon = W_{lk} / A$',
            ),
        }
        topic, tvi, stem, opts, diags, core, steps, mist, fix, form = specs[k]
        return _make_mcq(
            rng, arch=k, topic=topic, topic_vi=tvi, bp_badge=bp_badge,
            stem=stem, opts=opts, diags=diags, core=core, steps=steps,
            mistake=mist, fix=fix, formula=form,
        )

    # TRUE_FALSE (mở rộng 15 tình huống phủ đủ 4 chương Vật lí 12 — triệt tiêu archetype_exhausted)
    pool = [
        'vl_tf_boyle', 'vl_tf_heating', 'vl_tf_mag_loop', 'vl_tf_nuclear_decay', 'vl_tf_first_law', 'vl_tf_transformer',
        'vl_tf_charles_p', 'vl_tf_faraday_coil', 'vl_tf_fusion_fission',
        'vl_tf_latent_melt', 'vl_tf_internal_energy', 'vl_tf_isobaric_gas',
        'vl_tf_ideal_gas_mix', 'vl_tf_lorentz_wire', 'vl_tf_isotope_binding',
    ]
    k = _pick_fresh(rng, pool, used_archetypes, slot_index)
    if k == 'vl_tf_latent_melt':
        return _make_tf(
            arch=k, topic='vat_ly_nhiet', topic_vi='Nhiệt nóng chảy riêng của nước đá', bp_badge=bp_badge,
            stem='Một khối nước đá tinh khiết khối lượng $m = 0{,}5$ kg đang ở $0^\\circ$C được cung cấp nhiệt lượng để nóng chảy hoàn toàn ở áp suất chuẩn (biết $\\lambda = 3{,}34 \\times 10^5$ J/kg). Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'Trong suốt thời gian đang nóng chảy, nhiệt độ của hỗn hợp nước đá và nước giữ nguyên ở $0^\\circ$C.', 'isTrue': True, 'explanationVi': 'a) Đúng: Nhiệt lượng dùng để phá vỡ mạng tinh thể rắn.'},
                {'key': 'b', 'textVi': 'Nhiệt lượng cần để khối nước đá tan hoàn toàn là $Q = 167$ kJ.', 'isTrue': True, 'explanationVi': 'b) Đúng: $Q = 0{,}5 \\times 334 = 167$ kJ.'},
                {'key': 'c', 'textVi': 'Nhiệt nóng chảy riêng $\\lambda$ có đơn vị chuẩn SI là J/(kg·K).', 'isTrue': False, 'explanationVi': 'c) Sai: Chuyển thể không đổi T nên đơn vị là J/kg.'},
                {'key': 'd', 'textVi': 'Nội năng của khối nước không thay đổi khi nước đá chuyển thành nước lỏng ở $0^\\circ$C.', 'isTrue': False, 'explanationVi': 'd) Sai: Nước nhận nhiệt nên nội năng (thế năng phân tử) tăng.'},
            ],
            core='Phân biệt nhiệt lượng tăng T và nhiệt lượng chuyển thể.',
            steps=['Bước 1: $Q = \\lambda m = 167$ kJ, T giữ $0^\\circ$C (a, b Đúng).', 'Bước 2: Đơn vị $\\lambda$ là J/kg; nội năng tăng (c, d Sai).'],
            mistake='Nghĩ không đổi nhiệt độ thì nội năng không đổi.', fix='Nhận nhiệt phá liên kết làm thế năng tương tác tăng.', formula='$Q = \\lambda m$',
        )
    if k == 'vl_tf_internal_energy':
        return _make_tf(
            arch=k, topic='vat_ly_nhiet', topic_vi='Chuyển động nhiệt và nội năng vật chất', bp_badge=bp_badge,
            stem='Một học sinh quan sát thí nghiệm hơ nóng đáy ống nghiệm chứa nước và đun sôi bằng bếp điện. Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'Nội năng của một vật là tổng động năng chuyển động nhiệt và thế năng tương tác giữa các phân tử cấu tạo nên vật.', 'isTrue': True, 'explanationVi': 'a) Đúng: Định nghĩa nội năng trong SGK Vật lí 12.'},
                {'key': 'b', 'textVi': 'Có thể làm thay đổi nội năng của một khối khí bằng cách thực hiện công hoặc truyền nhiệt.', 'isTrue': True, 'explanationVi': 'b) Đúng: Hai cách cơ bản làm biến thiên nội năng.'},
                {'key': 'c', 'textVi': 'Ở trạng thái rắn kết tinh, các phân tử chuyển động hỗn loạn hoàn toàn tự do khắp không gian phòng.', 'isTrue': False, 'explanationVi': 'c) Sai: Phân tử chất rắn dao động quanh vị trí cân bằng cố định.'},
                {'key': 'd', 'textVi': 'Khi nhiệt độ tuyệt đối của vật giảm xuống, tốc độ chuyển động nhiệt trung bình của phân tử tăng mạnh.', 'isTrue': False, 'explanationVi': 'd) Sai: Nhiệt độ càng thấp, phân tử chuyển động càng chậm.'},
            ],
            core='Nắm bản chất vi mô của nội năng và 3 thể vật chất.',
            steps=['Bước 1: Định nghĩa nội năng và 2 cách thay đổi (a, b Đúng).', 'Bước 2: Chất rắn dao động quanh VTCB; T giảm thì chậm lại (c, d Sai).'],
            mistake='Nhầm nhiệt độ với nhiệt lượng.', fix='Nhiệt lượng là phần nội năng truyền đi/nhận vào.', formula='$\\Delta U = Q + A$',
        )
    if k == 'vl_tf_isobaric_gas':
        return _make_tf(
            arch=k, topic='khi_ly_tuong', topic_vi='Quá trình đẳng áp & đồ thị V–T', bp_badge=bp_badge,
            stem='Một xilanh thẳng đứng có pittông nhẹ chuyển động không ma sát, đun nóng chậm lượng khí bên trong từ $T_1 = 300$ K đến $T_2 = 450$ K ở áp suất không đổi (thể tích ban đầu $V_1 = 4$ lít). Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'Trong quá trình đẳng áp, thể tích tỉ lệ thuận với nhiệt độ tuyệt đối ($V/T = \\text{const}$).', 'isTrue': True, 'explanationVi': 'a) Đúng: Định luật Charles.'},
                {'key': 'b', 'textVi': 'Thể tích khí ở nhiệt độ $450$ K là $V_2 = 6$ lít.', 'isTrue': True, 'explanationVi': 'b) Đúng: $V_2 = 4 \\times 450 / 300 = 6$ lít.'},
                {'key': 'c', 'textVi': 'Đường đẳng áp trong hệ tọa độ $(V, T)$ là một nhánh đường hypebol không đi qua gốc.', 'isTrue': False, 'explanationVi': 'c) Sai: Đường đẳng áp trên $(V, T)$ là đường thẳng kéo dài qua gốc $O$.'},
                {'key': 'd', 'textVi': 'Khối khí dãn nở đẩy pittông lên nên khối khí đang nhận công từ môi trường ($A > 0$).', 'isTrue': False, 'explanationVi': 'd) Sai: Khí dãn nở sinh công nên $A < 0$.'},
            ],
            core='Vận dụng $V_1/T_1 = V_2/T_2$ và dấu công khí dãn nở.',
            steps=['Bước 1: $V_2 = 6$ lít, tỉ lệ thuận (a, b Đúng).', 'Bước 2: Đồ thị là đường thẳng qua O; dãn nở sinh công $A < 0$ (c, d Sai).'],
            mistake='Nhầm đường đẳng áp với hypebol đẳng nhiệt.', fix='Nhìn kỹ trục tọa độ là $(V, T)$ hay $(p, V)$.', formula='$V_1/T_1 = V_2/T_2$',
        )
    if k == 'vl_tf_ideal_gas_mix':
        return _make_tf(
            arch=k, topic='khi_ly_tuong', topic_vi='Phương trình trạng thái khí lí tưởng', bp_badge=bp_badge,
            stem='Một lượng khí lí tưởng xác định có $p_1 = 2$ atm, $V_1 = 3$ L, $T_1 = 300$ K chuyển sang trạng thái mới có $V_2 = 2$ L, $T_2 = 400$ K. Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'Phương trình trạng thái áp dụng là $\\frac{p_1V_1}{T_1} = \\frac{p_2V_2}{T_2}$.', 'isTrue': True, 'explanationVi': 'a) Đúng: Áp dụng cho lượng khí xác định không đổi số mol.'},
                {'key': 'b', 'textVi': 'Áp suất của khí ở trạng thái sau là $p_2 = 4$ atm.', 'isTrue': True, 'explanationVi': 'b) Đúng: $p_2 = (2\\times 3 / 300) \\times (400 / 2) = 4$ atm.'},
                {'key': 'c', 'textVi': 'Nếu cùng một lượng khí giữ nguyên thể tích nhưng tăng gấp đôi $T$ thì áp suất giảm một nửa.', 'isTrue': False, 'explanationVi': 'c) Sai: Áp suất tăng gấp đôi.'},
                {'key': 'd', 'textVi': 'Khí lí tưởng giả định các phân tử có lực hút tương tác mạnh ngay cả khi ở xa nhau.', 'isTrue': False, 'explanationVi': 'd) Sai: Bỏ qua lực tương tác giữa các phân tử trừ khi va chạm.'},
            ],
            core='Vận dụng phương trình trạng thái Clapeyron–Mendeleev rút gọn.',
            steps=['Bước 1: $p_2 = 4$ atm (a, b Đúng).', 'Bước 2: T tăng thì p tăng; bỏ qua tương tác xa (c, d Sai).'],
            mistake='Thế sai vị trí $T_1, T_2$.', fix='T luôn nằm ở mẫu số.', formula='$\\frac{p_1V_1}{T_1} = \\frac{p_2V_2}{T_2}$',
        )
    if k == 'vl_tf_lorentz_wire':
        return _make_tf(
            arch=k, topic='tu_truong_cam_ung', topic_vi='Lực từ tác dụng lên đoạn dây dẫn thẳng', bp_badge=bp_badge,
            stem='Một đoạn dây dẫn thẳng dài $L = 0{,}2$ m mang dòng điện không đổi $I = 5$ A đặt trong từ trường đều $B = 0{,}4$ T. Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'Khi dây dẫn đặt vuông góc đường sức từ, độ lớn lực từ cực đại là $F = 0{,}4$ N.', 'isTrue': True, 'explanationVi': 'a) Đúng: $F = 0{,}4 \\times 5 \\times 0{,}2 = 0{,}4$ N.'},
                {'key': 'b', 'textVi': 'Khi dây dẫn đặt song song với đường sức từ, lực từ tác dụng lên dây bằng 0.', 'isTrue': True, 'explanationVi': 'b) Đúng: $\\sin 0^\\circ = 0 \\Rightarrow F = 0$.'},
                {'key': 'c', 'textVi': 'Lực từ luôn có hướng song song với đường sức từ $\\vec{B}$.', 'isTrue': False, 'explanationVi': 'c) Sai: Lực từ vuông góc với cả $\\vec{B}$ và đoạn dây mang dòng.'},
                {'key': 'd', 'textVi': 'Nếu đảo chiều dòng điện qua dây (giữ nguyên $\\vec{B}$), hướng lực từ vẫn giữ nguyên không đổi.', 'isTrue': False, 'explanationVi': 'd) Sai: Theo quy tắc bàn tay trái, đảo chiều $I$ làm lực từ đảo chiều.'},
            ],
            core='Nắm công thức $F = BIL\\sin\\alpha$ và quy tắc bàn tay trái.',
            steps=['Bước 1: $F_{\\max} = 0{,}4$ N, song song $F=0$ (a, b Đúng).', 'Bước 2: Lực vuông góc mặt phẳng $(I, B)$ và đảo chiều khi đảo $I$ (c, d Sai).'],
            mistake='Nhầm góc hợp với $\\vec{B}$ sang $\\cos\\alpha$.', fix='Lực từ dùng $\\sin\\alpha$; từ thông dùng $\\cos\\alpha$.', formula='$F = BIL\\sin\\alpha$',
        )
    if k == 'vl_tf_isotope_binding':
        return _make_tf(
            arch=k, topic='vat_ly_hat_nhan', topic_vi='Độ hụt khối và năng lượng liên kết hạt nhân', bp_badge=bp_badge,
            stem='Xét hai hạt nhân có cùng số khối $A$ gần nhau nhưng năng lượng liên kết riêng khác nhau: hạt X có $\\varepsilon_X = 8{,}8$ MeV/nucleon và hạt Y có $\\varepsilon_Y = 7{,}1$ MeV/nucleon. Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'Hạt nhân X bền vững hơn hạt nhân Y vì năng lượng liên kết riêng lớn hơn.', 'isTrue': True, 'explanationVi': 'a) Đúng: $\\varepsilon = W_{lk}/A$ là thước đo độ bền vững.'},
                {'key': 'b', 'textVi': 'Độ hụt khối $\\Delta m$ của hạt nhân luôn dương vì khối lượng hạt nhân luôn nhỏ hơn tổng khối lượng các nucleon tự do.', 'isTrue': True, 'explanationVi': 'b) Đúng: $\\Delta m = Zm_p + (A-Z)m_n - m_X > 0$.'},
                {'key': 'c', 'textVi': 'Số neutron trong hạt nhân X được tính bằng tổng $A + Z$.', 'isTrue': False, 'explanationVi': 'c) Sai: Số neutron là $N = A - Z$.'},
                {'key': 'd', 'textVi': 'Năng lượng liên kết được giải phóng ra ngoài bằng đơn vị năng lượng Volt (V).', 'isTrue': False, 'explanationVi': 'd) Sai: Đơn vị là J hoặc MeV, còn V là hiệu điện thế.'},
            ],
            core='Phân biệt $\\Delta m, W_{lk}, \\varepsilon$ và cấu tạo nucleon.',
            steps=['Bước 1: X bền hơn Y, $\\Delta m > 0$ (a, b Đúng).', 'Bước 2: $N = A - Z$, đơn vị năng lượng là MeV (c, d Sai).'],
            mistake='Cộng $A + Z$ khi tìm neutron.', fix='Hạt nhân gồm Z proton + N neutron = A nucleon.', formula='$\\varepsilon = \\Delta m c^2 / A$',
        )
    if k == 'vl_tf_charles_p':
        return _make_tf(
            arch=k, topic='khi_ly_tuong', topic_vi='Quá trình đẳng tích bình khí kín', bp_badge=bp_badge,
            stem='Một bình thép kín thể tích không đổi chứa khí lí tưởng ở 27 °C và áp suất 2 atm, sau đó được đun nóng lên 327 °C. Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'Nhiệt độ ban đầu trên thang Kelvin là $T_1 = 300$ K.', 'isTrue': True, 'explanationVi': 'a) Đúng: $27 + 273 = 300$ K.'},
                {'key': 'b', 'textVi': 'Áp suất khí sau khi đun nóng bằng 4 atm.', 'isTrue': True, 'explanationVi': 'b) Đúng: $T_2 = 600$ K = $2T_1 \\Rightarrow p_2 = 2p_1 = 4$ atm.'},
                {'key': 'c', 'textVi': 'Trong quá trình đẳng tích, áp suất tỉ lệ nghịch với nhiệt độ tuyệt đối.', 'isTrue': False, 'explanationVi': 'c) Sai: Tỉ lệ thuận ($p/T = \\text{const}$).'},
                {'key': 'd', 'textVi': 'Có thể lấy trực tiếp tỉ số $327 / 27$ để tính áp suất sau.', 'isTrue': False, 'explanationVi': 'd) Sai: Bắt buộc đổi sang thang Kelvin.'},
            ],
            core='Vận dụng $p_1/T_1 = p_2/T_2$.',
            steps=['Bước 1: $T_1=300$ K, $T_2=600$ K $\\Rightarrow p_2 = 4$ atm (a, b Đúng).', 'Bước 2: Tỉ lệ thuận theo Kelvin (c, d Sai).'],
            mistake='Chia trực tiếp độ Celsius.', fix='Cộng 273 trước khi lập tỉ số.', formula='$p_1/T_1 = p_2/T_2$',
        )
    if k == 'vl_tf_faraday_coil':
        return _make_tf(
            arch=k, topic='tu_truong_cam_ung', topic_vi='Hiện tượng cảm ứng điện từ trong cuộn dây', bp_badge=bp_badge,
            stem='Một học sinh đưa nhanh cực Bắc của nam châm thẳng lại gần một vòng dây dẫn kín treo bằng sợi tơ nhẹ. Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'Từ thông qua mặt phẳng vòng dây tăng lên nên xuất hiện dòng điện cảm ứng.', 'isTrue': True, 'explanationVi': 'a) Đúng: Có sự biến thiên từ thông qua mạch kín.'},
                {'key': 'b', 'textVi': 'Theo định luật Lenz, vòng dây có xu hướng bị đẩy ra xa nam châm khi nam châm tiến lại gần.', 'isTrue': True, 'explanationVi': 'b) Đúng: Chống lại sự tăng từ thông.'},
                {'key': 'c', 'textVi': 'Độ lớn suất điện động cảm ứng không phụ thuộc tốc độ đưa nam châm.', 'isTrue': False, 'explanationVi': 'c) Sai: Đưa càng nhanh thì $|\\Delta\\Phi/\\Delta t|$ càng lớn.'},
                {'key': 'd', 'textVi': 'Nếu thay bằng vòng nhựa cách điện kín thì dòng điện cảm ứng mạnh gấp đôi.', 'isTrue': False, 'explanationVi': 'd) Sai: Nhựa không dẫn điện nên không có dòng cảm ứng.'},
            ],
            core='Vận dụng Faraday và Lenz cho thí nghiệm nam châm – vòng dây.',
            steps=['Bước 1: Nam châm lại gần làm $\\Phi$ tăng nên bị đẩy (a, b Đúng).', 'Bước 2: Phụ thuộc tốc độ, vòng nhựa không dẫn điện (c, d Sai).'],
            mistake='Quên điều kiện mạch dẫn điện kín.', fix='Lại gần thì chống lại gần (đẩy).', formula='$|e_c| = N|\\Delta\\Phi/\\Delta t|$',
        )
    if k == 'vl_tf_fusion_fission':
        return _make_tf(
            arch=k, topic='vat_ly_hat_nhan', topic_vi='Phản ứng phân hạch & năng lượng hạt nhân', bp_badge=bp_badge,
            stem='Trong lò phản ứng hạt nhân nhà máy điện, hạt nhân uranium $^{235}_{92}U$ hấp thụ một neutron chậm rồi phân hạch thành hai hạt nhân trung bình và vài neutron mới. Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'Trong mọi phản ứng hạt nhân, tổng số nucleon (A) và tổng điện tích (Z) được bảo toàn.', 'isTrue': True, 'explanationVi': 'a) Đúng: Hai định luật bảo toàn nền tảng.'},
                {'key': 'b', 'textVi': 'Phản ứng phân hạch tỏa năng lượng vì tổng khối lượng các hạt sau lớn hơn trước.', 'isTrue': False, 'explanationVi': 'b) Sai: Phản ứng tỏa năng lượng khi $m_{truoc} > m_{sau}$.'},
                {'key': 'c', 'textVi': 'Thanh điều khiển hấp thụ bớt neutron giúp duy trì phản ứng dây chuyền ở mức kiểm soát ổn định.', 'isTrue': True, 'explanationVi': 'c) Đúng: Giữ hệ số nhân neutron $k = 1$.'},
                {'key': 'd', 'textVi': 'Phản ứng tổng hợp hạt nhân (nhiệt hạch) là quá trình tách hạt nhân nặng thành nhẹ.', 'isTrue': False, 'explanationVi': 'd) Sai: Nhiệt hạch kết hợp hai hạt nhân nhẹ thành hạt nhân nặng hơn.'},
            ],
            core='Phân biệt phân hạch và nhiệt hạch.',
            steps=['Bước 1: Bảo toàn A, Z và thanh điều khiển $k=1$ (a, c Đúng).', 'Bước 2: Tỏa năng lượng có $m_{truoc} > m_{sau}$ (b, d Sai).'],
            mistake='Nhầm điều kiện khối lượng phản ứng tỏa năng lượng.', fix='Khối lượng mất đi biến thành năng lượng.', formula='$\\Delta E = (m_{tr} - m_{s})c^2$',
        )
    if k == 'vl_tf_boyle':
        p1 = rng.choice([1.0, 2.0])
        v1 = rng.choice([6, 8])
        v2 = v1 // 2
        p2 = p1 * 2.0
        return _make_tf(
            arch=k, topic='khi_ly_tuong', topic_vi='Quá trình đẳng nhiệt khí lí tưởng', bp_badge=bp_badge,
            stem=f'Một lượng khí lí tưởng có thể tích $V_1 = {v1}$ L ở áp suất $p_1 = {p1:g}$ atm, nén đẳng nhiệt đến $V_2 = {v2}$ L. Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'Áp suất tỉ lệ nghịch với thể tích ($pV = \\text{const}$).', 'isTrue': True, 'explanationVi': 'a) Đúng: Định luật Boyle.'},
                {'key': 'b', 'textVi': f'Áp suất sau khi nén là $p_2 = {p2:g}$ atm.', 'isTrue': True, 'explanationVi': f'b) Đúng: {p1:g}×{v1}/{v2} = {p2:g} atm.'},
                {'key': 'c', 'textVi': 'Nếu giảm thể tích thêm một nửa thì áp suất cũng giảm một nửa.', 'isTrue': False, 'explanationVi': 'c) Sai: Áp suất tăng gấp đôi.'},
                {'key': 'd', 'textVi': 'Nhiệt độ tuyệt đối $T$ tăng gấp đôi khi nén đẳng nhiệt.', 'isTrue': False, 'explanationVi': 'd) Sai: Đẳng nhiệt giữ $T$ không đổi.'},
            ],
            core='Áp dụng $p_1V_1 = p_2V_2$.',
            steps=[f'Bước 1: $p_2 = {p1:g}\\times {v1}/{v2} = {p2:g}$ atm (a, b Đúng).', 'Bước 2: T giữ nguyên khi đẳng nhiệt (c, d Sai).'],
            mistake='Nhầm tỉ lệ thuận.', fix='Nén nhỏ thể tích làm áp suất tăng.', formula='$p_1V_1 = p_2V_2$',
        )
    if k == 'vl_tf_heating':
        m_kg = rng.choice([1, 2])
        q_kj = m_kg * 336
        return _make_tf(
            arch=k, topic='vat_ly_nhiet', topic_vi='Đun nóng & sôi nước ở áp suất chuẩn', bp_badge=bp_badge,
            stem=f'Đun nóng {m_kg} kg nước ($c = 4200$ J/(kg·K)) từ 20°C lên đến 100°C ở áp suất chuẩn. Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'Độ tăng nhiệt độ là $\\Delta T = 80$ K.', 'isTrue': True, 'explanationVi': 'a) Đúng: $100 - 20 = 80$ K.'},
                {'key': 'b', 'textVi': f'Nhiệt lượng cần để nước nóng tới 100°C là {q_kj} kJ.', 'isTrue': True, 'explanationVi': f'b) Đúng: {m_kg}×4,2×80 = {q_kj} kJ.'},
                {'key': 'c', 'textVi': 'Nhiệt độ 100°C ứng với 273 K.', 'isTrue': False, 'explanationVi': 'c) Sai: $100 + 273 = 373$ K.'},
                {'key': 'd', 'textVi': 'Khi nước đang sôi, nhiệt độ vẫn tiếp tục tăng đều.', 'isTrue': False, 'explanationVi': 'd) Sai: Không đổi trong suốt quá trình sôi.'},
            ],
            core='Tính $Q = mc\\Delta T$ và quy đổi thang Kelvin.',
            steps=[f'Bước 1: $Q = {m_kg}\\times 4{{,}}2\\times 80 = {q_kj}$ kJ (a, b Đúng).', 'Bước 2: 100°C = 373 K, khi sôi T không đổi (c, d Sai).'],
            mistake='Quên cộng 273.', fix='Kiểm tra đơn vị kJ và mốc 0°C = 273 K.', formula='$Q = mc\\Delta T$',
        )
    if k == 'vl_tf_mag_loop':
        return _make_tf(
            arch=k, topic='tu_truong_cam_ung', topic_vi='Từ thông qua khung dây', bp_badge=bp_badge,
            stem='Một khung dây phẳng diện tích $S = 0{,}04\\text{ m}^2$ đặt trong từ trường đều $B = 0{,}5\\text{ T}$. Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'Khi đường sức từ vuông góc với mặt phẳng khung ($\\alpha = 0^\\circ$), từ thông đạt cực đại $\\Phi_{\\max} = 0{,}02$ Wb.', 'isTrue': True, 'explanationVi': 'a) Đúng: $\\Phi = BS\\cos 0^\\circ = 0{,}5 \\times 0{,}04 = 0{,}02$ Wb.'},
                {'key': 'b', 'textVi': 'Khi đường sức từ song song mặt phẳng khung, từ thông đạt giá trị lớn nhất.', 'isTrue': False, 'explanationVi': 'b) Sai: Khi song song, $\\alpha = 90^\\circ \\Rightarrow \\Phi = 0$.'},
                {'key': 'c', 'textVi': 'Góc $\\alpha$ trong công thức $\\Phi = BS\\cos\\alpha$ là góc giữa $\\vec{B}$ và vectơ pháp tuyến $\\vec{n}$.', 'isTrue': True, 'explanationVi': 'c) Đúng: Pháp tuyến vuông góc mặt khung.'},
                {'key': 'd', 'textVi': 'Nếu giữ nguyên khung đứng yên trong từ trường không đổi thì luôn có dòng điện cảm ứng mạnh.', 'isTrue': False, 'explanationVi': 'd) Sai: Từ thông không đổi thì dòng cảm ứng bằng 0.'},
            ],
            core='Phân biệt góc hợp với pháp tuyến vs mặt phẳng.',
            steps=['Bước 1: $B \\perp (P) \\Rightarrow \\alpha = 0^\\circ \\Rightarrow \\Phi_{\\max} = 0{,}02$ Wb (a, c Đúng).', 'Bước 2: Không biến thiên thì không có dòng cảm ứng (b, d Sai).'],
            mistake='Dùng thẳng góc với mặt phẳng vào cos.', fix='Đổi sang góc với pháp tuyến.', formula='$\\Phi = BS\\cos\\alpha$',
        )
    if k == 'vl_tf_nuclear_decay':
        return _make_tf(
            arch=k, topic='vat_ly_hat_nhan', topic_vi='Chu kì bán rã & độ phóng xạ', bp_badge=bp_badge,
            stem='Một mẫu đồng vị phóng xạ ban đầu có khối lượng $m_0 = 100$ g và chu kì bán rã $T = 8$ ngày. Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'Sau 8 ngày, khối lượng đồng vị phóng xạ còn lại là 50 g.', 'isTrue': True, 'explanationVi': 'a) Đúng: Sau 1 chu kì còn một nửa.'},
                {'key': 'b', 'textVi': 'Sau 16 ngày, mẫu chất đã phân rã hoàn toàn về 0 g.', 'isTrue': False, 'explanationVi': 'b) Sai: Sau 2T còn lại $100 / 2^2 = 25$ g.'},
                {'key': 'c', 'textVi': 'Chu kì bán rã chỉ phụ thuộc bản chất hạt nhân, không phụ thuộc nhiệt độ thông thường.', 'isTrue': True, 'explanationVi': 'c) Đúng: Phóng xạ là quá trình nội hạt nhân.'},
                {'key': 'd', 'textVi': 'Cứ sau mỗi chu kì bán rã, độ phóng xạ $H$ của mẫu tăng gấp đôi.', 'isTrue': False, 'explanationVi': 'd) Sai: Độ phóng xạ giảm một nửa theo hàm mũ.'},
            ],
            core='Áp dụng quy luật phân rã mũ.',
            steps=['Bước 1: Sau 1T còn 50 g, T không phụ thuộc nhiệt độ (a, c Đúng).', 'Bước 2: Sau 2T còn 25 g, H giảm một nửa (b, d Sai).'],
            mistake='Nghĩ 2T là phân rã hết 100%.', fix='Dùng công thức lũy thừa $2^{-t/T}$.', formula='$m = m_0 \\cdot 2^{-t/T}$',
        )
    if k == 'vl_tf_first_law':
        return _make_tf(
            arch=k, topic='vat_ly_nhiet', topic_vi='Chu trình kín & nội năng khí lí tưởng', bp_badge=bp_badge,
            stem='Một lượng khí lí tưởng trong xilanh nhận nhiệt 500 J, dãn nở thực hiện công có độ lớn 200 J. Xét tính Đúng / Sai của 4 nhận định sau:',
            statements=[
                {'key': 'a', 'textVi': 'Theo quy ước $\\Delta U = Q + A$, ta có $Q = +500$ J và $A = -200$ J.', 'isTrue': True, 'explanationVi': 'a) Đúng: Nhận nhiệt dương, sinh công âm.'},
                {'key': 'b', 'textVi': 'Độ biến thiên nội năng của khối khí là $\\Delta U = +300$ J.', 'isTrue': True, 'explanationVi': 'b) Đúng: $500 + (-200) = +300$ J.'},
                {'key': 'c', 'textVi': 'Vì $\\Delta U > 0$, nhiệt độ của khối khí giảm xuống.', 'isTrue': False, 'explanationVi': 'c) Sai: Nội năng khí lí tưởng tăng thì nhiệt độ tăng.'},
                {'key': 'd', 'textVi': 'Nếu khí hoàn thành một chu trình kín quay về trạng thái ban đầu thì $\\Delta U = +500$ J.', 'isTrue': False, 'explanationVi': 'd) Sai: Nội năng là hàm trạng thái nên chu trình kín có $\\Delta U = 0$.'},
            ],
            core='Vận dụng $\\Delta U = Q + A$ chuẩn GDPT 2018.',
            steps=['Bước 1: $Q = +500$ J, $A = -200$ J $\\Rightarrow \\Delta U = +300$ J (a, b Đúng).', 'Bước 2: Chu trình kín $\\Delta U = 0$ (c, d Sai).'],
            mistake='Quên dấu âm của công sinh ra.', fix='Ghi nhớ hệ nhận (+), hệ cho/sinh (−).', formula='$\\Delta U = Q + A$',
        )
    return _make_tf(
        arch='vl_tf_transformer', topic='tu_truong_cam_ung', topic_vi='Truyền tải điện năng & máy biến áp', bp_badge=bp_badge,
        stem='Để giảm hao phí tỏa nhiệt trên đường dây truyền tải điện xa, người ta dùng máy biến áp nâng điện áp trước khi đưa lên lưới. Xét tính Đúng / Sai của 4 nhận định sau:',
        statements=[
            {'key': 'a', 'textVi': 'Công suất hao phí trên dây tỉ lệ nghịch với bình phương điện áp truyền tải ($P_{hh} \\propto 1/U^2$).', 'isTrue': True, 'explanationVi': 'a) Đúng: $P_{hh} = R P^2 / (U\\cos\\varphi)^2$.'},
            {'key': 'b', 'textVi': 'Nếu tăng điện áp truyền tải lên 10 lần (giữ nguyên P và hệ số công suất), hao phí giảm 100 lần.', 'isTrue': True, 'explanationVi': 'b) Đúng: $10^2 = 100$ lần.'},
            {'key': 'c', 'textVi': 'Máy biến áp lí tưởng làm tăng cả điện áp lẫn công suất điện phát ra.', 'isTrue': False, 'explanationVi': 'c) Sai: Công suất lí tưởng được bảo toàn ($P_1 = P_2$).'},
            {'key': 'd', 'textVi': 'Tần số dòng điện xoay chiều ở cuộn thứ cấp tăng gấp đôi khi máy tăng áp 2 lần.', 'isTrue': False, 'explanationVi': 'd) Sai: Máy biến áp giữ nguyên tần số dòng điện.'},
        ],
        core='Nắm nguyên lí truyền tải cao áp và bảo toàn công suất.',
        steps=['Bước 1: $P_{hh} \\propto 1/U^2$ nên tăng U 10 lần giảm hao phí 100 lần (a, b Đúng).', 'Bước 2: Không tăng công suất và không đổi tần số (c, d Sai).'],
        mistake='Nghĩ tăng áp giảm hao phí chỉ tỉ lệ bậc nhất.', fix='Hao phí phụ thuộc $1/U^2$.', formula='$P_{hh} = R P^2 / (U\\cos\\varphi)^2$',
    )
