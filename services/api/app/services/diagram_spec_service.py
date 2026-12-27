"""Trích xuất khung hình minh họa vector chuẩn LaTeX khớp 1-1 phương trình & giả thiết đề bài (`T170` / `T171`)."""

from __future__ import annotations

import re
from typing import Any


def _to_inline_tex_math(raw_expr: str) -> str:
    """Chuẩn hóa nhãn thông số hình học sang biểu thức LaTeX nội tuyến `$...$`."""
    txt = str(raw_expr or '').strip()
    if not txt:
        return ''
    if txt.startswith('$') and txt.endswith('$'):
        return txt
    tex = txt
    tex = re.sub(r'(\d+(?:[.,]\d+)?)\s*√\s*\(([^)]+)\)', r'\1\\sqrt{\2}', tex)
    tex = re.sub(r'([a-zA-Z0-9]*)\s*√\s*([a-zA-Z0-9]+)', r'\1\\sqrt{\2}', tex)
    tex = (
        tex.replace('π', '\\pi ')
        .replace('²', '^2')
        .replace('³', '^3')
        .replace('₀', '_0')
        .replace('₁', '_1')
        .replace('₂', '_2')
        .replace('₃', '_3')
        .replace('⊥', '\\perp ')
        .replace('∞', '\\infty')
        .replace('ω', '\\omega ')
    )
    tex = re.sub(
        r'\s*(m\^2|cm\^2|m\^3|cm\^3|m|cm|dm|rad/s)\b',
        lambda m: f'\\text{{ {m.group(1).split("^")[0]}}}'
        + (f'^{m.group(1).split("^")[1]}' if '^' in m.group(1) else ''),
        tex,
    )
    return f'${tex.strip()}$'


def infer_question_diagram_spec(q_doc: dict[str, Any]) -> dict[str, Any] | None:
    """Trích xuất khung hình minh họa vector chuẩn LaTeX CHỈ KHI đề bài thật sự mô tả đối tượng hình học/đồ thị/bảng số
    và rút trích được đúng thông số 1-1 từ `contextPassageVi + stem` (TUYỆT ĐỐI KHÔNG đoán mò từ tên chuyên đề!)."""
    subj = str(q_doc.get('subject') or '').upper()
    raw_blob = f"{q_doc.get('contextPassageVi') or ''} {q_doc.get('stem') or ''}".strip()
    blob_low = raw_blob.lower()

    existing_spec = q_doc.get('diagramSpec')
    if (
        isinstance(existing_spec, dict)
        and existing_spec.get('kind')
        and isinstance(existing_spec.get('params'), dict)
        and existing_spec.get('params')
    ):
        enriched = dict(existing_spec)
        p_copy = dict(enriched['params'])
        kind_ex = str(enriched.get('kind') or '')
        if kind_ex == 'cylinder_cone':
            p_copy.setdefault('radiusTex', _to_inline_tex_math(str(p_copy.get('radiusLabel') or 'r')))
            p_copy.setdefault('cylinderHeightTex', _to_inline_tex_math(str(p_copy.get('cylinderHeightLabel') or 'h')))
            if p_copy.get('coneHeightLabel'):
                p_copy.setdefault('coneHeightTex', _to_inline_tex_math(str(p_copy['coneHeightLabel'])))
            if p_copy.get('constraintLabel'):
                p_copy.setdefault('constraintTex', _to_inline_tex_math(str(p_copy['constraintLabel'])))
        elif kind_ex == 'space_pyramid':
            if 'perpTarget' not in p_copy:
                p_copy['perpTarget'] = (
                    'O'
                    if ('chóp đều' in blob_low or 'so ⊥' in blob_low or 'so vuông góc' in blob_low)
                    else 'A'
                )
            p_copy.setdefault('altitudeTex', _to_inline_tex_math(str(p_copy.get('altitudeLabel') or 'SA')))
            p_copy.setdefault(
                'baseEdgesTex',
                [_to_inline_tex_math(str(e)) for e in (p_copy.get('baseEdges') or [])],
            )
        elif kind_ex == 'space_oxyz':
            new_pts = []
            for pt in (p_copy.get('points') or []):
                pt_d = dict(pt)
                lbl_raw = str(
                    pt_d.get('label')
                    or f"{pt_d.get('name', 'M')}({pt_d.get('x', 0)}; {pt_d.get('y', 0)}; {pt_d.get('z', 0)})"
                )
                lbl_tex = lbl_raw.replace(';', ';\\,')
                pt_d.setdefault('tex', f'${lbl_tex}$')
                new_pts.append(pt_d)
            p_copy['points'] = new_pts
        elif kind_ex == 'shaded_region':
            p_copy.setdefault('shape', 'dual_parabola_eye')
            p_copy.setdefault('unit', 'm')
        elif kind_ex == 'solid_cross_section':
            p_copy.setdefault('shape', 'paraboloid_cup')
            p_copy.setdefault('unit', 'cm')
        enriched['params'] = p_copy
        return enriched

    if not raw_blob:
        return None

    # 1. Khối tròn xoay: Hình trụ / Hình nón / Bồn chứa trụ - nón
    has_cyl = any(k in blob_low for k in ('hình trụ', 'khối trụ'))
    has_cone = any(k in blob_low for k in ('hình nón', 'khối nón'))
    if has_cyl or has_cone:
        r_m = re.search(
            r'bán\s+kính(?:\s+đáy)?\s*(?:là\s*)?([rR](?:\s*=\s*\d+(?:[.,]\d+)?\s*(?:m|cm|dm)?)?)',
            raw_blob,
        )
        r_lbl = r_m.group(1).strip() if r_m else 'r'
        h_m = re.search(
            r'chiều\s+cao(?:\s+phần\s+hình\s+trụ)?\s*(?:là\s*)?([hH](?:\s*=\s*\d+(?:[.,]\d+)?\s*(?:m|cm|dm)?)?)',
            raw_blob,
        )
        h_lbl = h_m.group(1).strip() if h_m else 'h'
        cone_h_lbl = ''
        if has_cone:
            ch_m = re.search(
                r'hình\s+nón[^.]{0,65}?chiều\s+cao\s+(?:bằng\s+|là\s+)?([0-9rRhH+\-\s]{1,12})',
                raw_blob,
                flags=re.IGNORECASE,
            )
            cone_h_lbl = ch_m.group(1).strip(' ,.') if ch_m else ('r' if 'cao bằng r' in blob_low else 'h₁')
        c_m = re.search(
            r'(\d+\s*π\s*(?:m²|cm²|mét\s*vuông)|[HhSsVv]\s*=\s*\d+(?:[.,]\d+)?\s*π?\s*(?:m²|m³|m|cm²|cm³)?)',
            raw_blob,
        )
        c_lbl = c_m.group(1).replace('mét vuông', 'm²').strip() if c_m else ''
        title_vi = (
            'Mô hình bồn chứa trụ – nón ghép'
            if (has_cyl and has_cone)
            else ('Mô hình hình trụ tròn xoay' if has_cyl else 'Mô hình hình nón tròn xoay')
        )
        return {
            'kind': 'cylinder_cone',
            'titleVi': f'{title_vi} ({_to_inline_tex_math(c_lbl)})' if c_lbl else title_vi,
            'params': {
                'hasCylinder': has_cyl,
                'hasCone': has_cone,
                'radiusLabel': r_lbl,
                'radiusTex': _to_inline_tex_math(r_lbl),
                'cylinderHeightLabel': h_lbl,
                'cylinderHeightTex': _to_inline_tex_math(h_lbl),
                'coneHeightLabel': cone_h_lbl,
                'coneHeightTex': _to_inline_tex_math(cone_h_lbl) if cone_h_lbl else '',
                'constraintLabel': c_lbl,
                'constraintTex': _to_inline_tex_math(c_lbl) if c_lbl else '',
            },
        }

    # 2. Hình chóp / Tứ diện không gian
    if any(k in blob_low for k in ('hình chóp', 'khối chóp', 'tứ diện')):
        pyr_m = re.search(r'\b([A-Z])\.([A-Z]{3,4})\b', raw_blob)
        apex = pyr_m.group(1) if pyr_m else 'S'
        base_str = pyr_m.group(2) if pyr_m else ('ABCD' if 'abcd' in blob_low else 'ABC')
        perp_target = 'A'
        if (
            'chóp đều' in blob_low
            or 'chóp tứ giác đều' in blob_low
            or re.search(rf'\b{apex}O\s*(?:⊥|vuông\s+góc)', raw_blob, flags=re.IGNORECASE)
        ):
            perp_target = 'O'
        elif re.search(rf'\b{apex}H\s*(?:⊥|vuông\s+góc)', raw_blob, flags=re.IGNORECASE):
            perp_target = 'H'
        alt_m = re.search(r'\b(S[AHO]\s*=\s*[0-9a-zA-Z√.,]+)', raw_blob)
        alt_lbl = alt_m.group(1) if alt_m else f'{apex}{perp_target}'
        edges = re.findall(r'\b((?:AB|BC|CD|AD|AC)\s*=\s*[0-9a-zA-Z√.,]+)', raw_blob)[:3]
        return {
            'kind': 'space_pyramid',
            'titleVi': f'Hình không gian ${apex}.{base_str}$',
            'params': {
                'apex': apex,
                'baseVertices': list(base_str),
                'perpTarget': perp_target,
                'altitudeLabel': alt_lbl,
                'altitudeTex': _to_inline_tex_math(alt_lbl),
                'baseEdges': edges,
                'baseEdgesTex': [_to_inline_tex_math(e) for e in edges],
            },
        }

    # 3. Hệ trục không gian Oxyz
    if 'oxyz' in blob_low:
        pts: list[dict[str, Any]] = []
        for pm in re.finditer(
            r'\b([A-Z])\s*\(\s*([-+]?\d+(?:[.,]\d+)?)\s*[;,]\s*([-+]?\d+(?:[.,]\d+)?)\s*[;,]\s*([-+]?\d+(?:[.,]\d+)?)\s*\)',
            raw_blob,
        ):
            p_name = pm.group(1)
            if any(x['name'] == p_name for x in pts):
                continue
            px = float(pm.group(2).replace(',', '.'))
            py = float(pm.group(3).replace(',', '.'))
            pz = float(pm.group(4).replace(',', '.'))
            raw_lbl = f'{p_name}({pm.group(2)}; {pm.group(3)}; {pm.group(4)})'
            pts.append(
                {
                    'name': p_name,
                    'x': px,
                    'y': py,
                    'z': pz,
                    'label': raw_lbl,
                    'tex': f'${p_name}({pm.group(2)};\\,{pm.group(3)};\\,{pm.group(4)})$',
                }
            )
            if len(pts) >= 3:
                break

        sphere_r: float | None = None
        if 'mặt cầu' in blob_low:
            norm_sph = raw_blob.replace('²', '^2').replace('−', '-')
            sph = re.search(
                r'\(\s*x\s*([+-]\s*\d+)\s*\)\^2\s*\+\s*\(\s*y\s*([+-]\s*\d+)\s*\)\^2\s*\+\s*\(\s*z\s*([+-]\s*\d+)\s*\)\^2\s*=\s*(\d+)',
                norm_sph,
            )
            if sph:
                ix = -int(sph.group(1).replace(' ', ''))
                iy = -int(sph.group(2).replace(' ', ''))
                iz = -int(sph.group(3).replace(' ', ''))
                r_sq = int(sph.group(4))
                r_root = round(r_sq**0.5, 2)
                sphere_r = int(r_root) if float(r_root).is_integer() else r_root
                if not any(p['name'] == 'I' for p in pts):
                    pts.insert(
                        0,
                        {
                            'name': 'I',
                            'x': ix,
                            'y': iy,
                            'z': iz,
                            'label': f'I({ix}; {iy}; {iz})',
                            'tex': f'$I({ix};\\,{iy};\\,{iz})$',
                        },
                    )
        if pts:
            pt_tex_names = ', '.join(p['tex'] for p in pts[:2])
            oxyz_params: dict[str, Any] = {'points': pts}
            if sphere_r is not None:
                oxyz_params['sphereRadius'] = sphere_r
                oxyz_params['sphereRadiusTex'] = f'$R = {sphere_r}$'
            return {
                'kind': 'space_oxyz',
                'titleVi': f'Hệ trục $Oxyz$ · {pt_tex_names}',
                'params': oxyz_params,
            }

    # 4. Bảng biến thiên / Đồ thị hàm bậc ba y = ax³ + bx² + cx + d (hỗ trợ cả x^3/x^2 LaTeX và x³/x² Unicode)
    if subj == 'TOAN' and any(
        k in blob_low for k in ('bảng biến thiên', 'cực trị', 'đơn điệu', 'đồng biến', 'nghịch biến')
    ):
        norm_cub = (
            raw_blob.replace(' ', '')
            .replace('$', '')
            .replace('−', '-')
            .replace('³', '^3')
            .replace('²', '^2')
        )
        cub = re.search(
            r'y=([-+]?\d*(?:[.,]\d+)?)x\^3([-+]\d*(?:[.,]\d+)?x\^2)?([-+]\d*(?:[.,]\d+)?x)?([-+]\d+(?:[.,]\d+)?)?',
            norm_cub,
        )
        if not cub:
            cub = re.search(
                r'([-+]?\d*(?:[.,]\d+)?)x\^3([-+]\d*(?:[.,]\d+)?x\^2)?([-+]\d*(?:[.,]\d+)?x)?([-+]\d+(?:[.,]\d+)?)?',
                norm_cub,
            )
        if cub:
            def _parse_coef(raw_c: str | None, default_one: bool = False) -> float:
                if raw_c is None or raw_c == '':
                    return 1.0 if default_one else 0.0
                s = raw_c.replace('x^2', '').replace('x', '').replace(',', '.')
                if s in ('', '+'):
                    return 1.0
                if s == '-':
                    return -1.0
                return float(s)

            a3 = _parse_coef(cub.group(1), default_one=True)
            b3 = _parse_coef(cub.group(2), default_one=False)
            c3 = _parse_coef(cub.group(3), default_one=False)
            d3 = _parse_coef(cub.group(4), default_one=False)
            disc = b3 * b3 - 3.0 * a3 * c3
            if abs(a3) > 1e-9 and disc > 1e-9:
                sqrt_d = disc ** 0.5
                r_a = (-b3 - sqrt_d) / (3.0 * a3)
                r_b = (-b3 + sqrt_d) / (3.0 * a3)
                x1, x2 = (r_a, r_b) if r_a < r_b else (r_b, r_a)
                x1 = round(x1, 2)
                x2 = round(x2, 2)
                y1 = round(a3 * (x1 ** 3) + b3 * (x1 ** 2) + c3 * x1 + d3, 2)
                y2 = round(a3 * (x2 ** 3) + b3 * (x2 ** 2) + c3 * x2 + d3, 2)
                return {
                    'kind': 'variation_table',
                    'titleVi': 'Bảng biến thiên của hàm số theo đề bài',
                    'params': {
                        'aSign': 1 if a3 > 0 else -1,
                        'x1': f'{x1:g}',
                        'x2': f'{x2:g}',
                        'y1': f'{y1:g}',
                        'y2': f'{y2:g}',
                        'x1Tex': f'${x1:g}$',
                        'x2Tex': f'${x2:g}$',
                        'y1Tex': f'${y1:g}$',
                        'y2Tex': f'${y2:g}$',
                    },
                }

    # 5. Đồ thị hàm số (Hàm phân thức y = (ax + b)/(cx + d) hoặc Parabol)
    if subj == 'TOAN' and any(k in blob_low for k in ('đồ thị', 'tiệm cận', 'parabol')):
        compact_eq = raw_blob.replace(' ', '')
        rat_m = re.search(
            r'y=(?:\\frac\{([-+]?\d*)x([+-]\d+)\}\{([-+]?\d*)x([+-]\d+)\}|\(?([-+]?\d*)x([+-]\d+)\)?/\(([-+]?\d*)x([+-]\d+)\))',
            compact_eq,
        )
        if rat_m:
            a_raw = rat_m.group(1) if rat_m.group(1) is not None else rat_m.group(5)
            b_raw = rat_m.group(2) if rat_m.group(2) is not None else rat_m.group(6)
            c_raw = rat_m.group(3) if rat_m.group(3) is not None else rat_m.group(7)
            d_raw = rat_m.group(4) if rat_m.group(4) is not None else rat_m.group(8)
            a_v = -1.0 if a_raw == '-' else (1.0 if a_raw in ('', '+') else float(a_raw))
            b_v = float(b_raw)
            c_v = -1.0 if c_raw == '-' else (1.0 if c_raw in ('', '+') else float(c_raw))
            d_v = float(d_raw)
            if abs(c_v) > 1e-6 and abs(a_v * d_v - b_v * c_v) > 1e-6:
                x_asym = round(-d_v / c_v, 2)
                y_asym = round(a_v / c_v, 2)
                num_tex = f"{'' if a_v == 1 else ('-' if a_v == -1 else f'{a_v:g}')}x {'+' if b_v >= 0 else '-'} {abs(b_v):g}"
                den_tex = f"{'' if c_v == 1 else ('-' if c_v == -1 else f'{c_v:g}')}x {'+' if d_v >= 0 else '-'} {abs(d_v):g}"
                return {
                    'kind': 'function_graph',
                    'titleVi': f'Đồ thị $y = \\frac{{{num_tex}}}{{{den_tex}}}$ & hai đường tiệm cận',
                    'params': {
                        'graphType': 'rational',
                        'a': a_v,
                        'b': b_v,
                        'c': c_v,
                        'd': d_v,
                        'xAsym': x_asym,
                        'yAsym': y_asym,
                        'xAsymTex': f'$x = {x_asym:g}$',
                        'yAsymTex': f'$y = {y_asym:g}$',
                        'formulaTex': f'$y = \\frac{{{num_tex}}}{{{den_tex}}}$',
                    },
                }
        compact_eq = raw_blob.replace(' ', '').replace('$', '').replace('²', '^2').replace('³', '^3')
        quad_m = re.search(
            r'y=([-+]?\d*)x\^2([+-]\d+x)?([+-]\d+)?',
            compact_eq,
        )
        if quad_m and 'x^3' not in compact_eq:
            qa_raw = quad_m.group(1)
            qa = -1.0 if qa_raw == '-' else (1.0 if qa_raw in ('', '+') else float(qa_raw))
            qb_raw = (quad_m.group(2) or '').replace('x', '')
            qb = (
                float(qb_raw)
                if qb_raw not in ('', '+', '-')
                else (1.0 if qb_raw == '+' else (-1.0 if qb_raw == '-' else 0.0))
            )
            qc = float(quad_m.group(3)) if quad_m.group(3) else 0.0
            xv = round(-qb / (2.0 * qa), 2)
            yv = round(qa * xv * xv + qb * xv + qc, 2)
            return {
                'kind': 'function_graph',
                'titleVi': f'Đồ thị Parabol đỉnh $I({xv:g};\\,{yv:g})$',
                'params': {
                    'graphType': 'polynomial',
                    'coeffs': [0.0, qa, qb, qc],
                    'vertexX': xv,
                    'vertexY': yv,
                    'vertexTex': f'$I({xv:g};\\,{yv:g})$',
                },
            }

    # 6. Dao động điều hòa & Mạch điện xoay chiều RLC Vật lí
    if subj == 'VAT_LY' and ('dao động điều hòa' in blob_low or 'sóng hình sin' in blob_low):
        hm = re.search(r'x\s*=\s*(\d+(?:[.,]\d+)?)\s*cos\s*\(\s*([^)]+)\)', raw_blob, flags=re.IGNORECASE)
        if hm:
            amp = hm.group(1)
            arg_tex = hm.group(2).strip().replace('π', '\\pi ')
            return {
                'kind': 'harmonic_wave',
                'titleVi': f'Đồ thị li độ $x = {amp}\\cos({arg_tex})\\text{{ (cm)}}$',
                'params': {
                    'amplitudeNum': float(amp.replace(',', '.')),
                    'amplitudeLabel': f'+{amp} cm',
                    'negAmplitudeLabel': f'-{amp} cm',
                    'posAmpTex': f'$+{amp}\\text{{ cm}}$',
                    'negAmpTex': f'$-{amp}\\text{{ cm}}$',
                    'omegaLabel': hm.group(2).strip(),
                    'formulaTex': f'$x = {amp}\\cos({arg_tex})$',
                },
            }

    if subj == 'VAT_LY' and (
        any(k in blob_low for k in ('mạch rlc', 'đoạn mạch rlc', 'rlc nối tiếp', 'r, l, c nối tiếp'))
        or (
            'điện áp xoay chiều' in blob_low
            and any(k in blob_low for k in ('rlc', 'cuộn cảm', 'tụ điện', 'mắc nối tiếp'))
        )
    ):
        rm = re.search(r'\bR\s*=\s*(\d+(?:[.,]\d+)?)\s*(?:Ω|\\Omega|ôm)', raw_blob, flags=re.IGNORECASE)
        um = re.search(
            r'u\s*=\s*([0-9]+(?:[.,]\d+)?(?:\s*(?:√2|\\sqrt\{2\}))?)\s*(?:\\?cos)\s*\(\s*([^)]+)\)',
            raw_blob,
            flags=re.IGNORECASE,
        )
        r_tex = f'$R = {rm.group(1)}\\,\\Omega$' if rm else '$R$'
        if um:
            u_amp_tex = um.group(1).replace('√2', '\\sqrt{2}')
            u_arg_tex = um.group(2).strip().replace('π', '\\pi ')
            u_tex = f'$u = {u_amp_tex}\\cos({u_arg_tex})$'
        else:
            u_tex = '$u_{AB} = U_0\\cos(\\omega t + \\varphi)$'
        return {
            'kind': 'wave_circuit',
            'titleVi': 'Sơ đồ đoạn mạch điện xoay chiều $R - L - C$ nối tiếp',
            'params': {
                'rTex': r_tex,
                'lTex': '$L$',
                'cTex': '$C$',
                'uTex': u_tex,
                'posAmpTex': '$+U_0$',
                'negAmpTex': '$-U_0$',
                'formulaTex': u_tex,
            },
        }

    # 6b. Đồ thị trạng thái khí lí tưởng p–V (Boyle đẳng nhiệt / đẳng tích / đẳng áp)
    if subj == 'VAT_LY' and any(k in blob_low for k in ('đẳng nhiệt', 'đẳng tích', 'đẳng áp', 'định luật boyle', 'định luật charles', 'khí lí tưởng', 'khí lý tưởng')):
        is_iso_t = 'đẳng nhiệt' in blob_low or 'boyle' in blob_low
        is_iso_v = 'đẳng tích' in blob_low or 'charles' in blob_low
        is_iso_p = 'đẳng áp' in blob_low
        if is_iso_t or is_iso_v or is_iso_p:
            proc = 'isothermal' if is_iso_t else ('isochoric' if is_iso_v else 'isobaric')
            p_matches = re.findall(r'(\d+(?:[.,]\d+)?)\s*(atm|kPa|MPa|Pa)\b', raw_blob, flags=re.IGNORECASE)
            v_matches = re.findall(r'(\d+(?:[.,]\d+)?)\s*(L|lít|m³|m3)\b', raw_blob, flags=re.IGNORECASE)
            t_c_matches = re.findall(r'(-?\d+(?:[.,]\d+)?)\s*°\s*C', raw_blob)
            t_k_matches = re.findall(r'(\d+(?:[.,]\d+)?)\s*K\b', raw_blob)
            p_val = float(p_matches[0][0].replace(',', '.')) if p_matches else 1.0
            p_unit = p_matches[0][1] if p_matches else 'atm'
            p2_val = float(p_matches[1][0].replace(',', '.')) if len(p_matches) >= 2 else None
            v_val = float(v_matches[0][0].replace(',', '.')) if v_matches else 4.0
            v_unit = 'L' if (not v_matches or v_matches[0][1].lower().startswith('l')) else 'm³'
            v2_val = float(v_matches[1][0].replace(',', '.')) if len(v_matches) >= 2 else None
            t1_k = (float(t_c_matches[0].replace(',', '.')) + 273.0) if t_c_matches else (float(t_k_matches[0].replace(',', '.')) if t_k_matches else 300.0)
            t2_k = (float(t_c_matches[1].replace(',', '.')) + 273.0) if len(t_c_matches) >= 2 else (float(t_k_matches[-1].replace(',', '.')) if t_k_matches and (len(t_k_matches) >= 2 or t_c_matches) else None)
            ask_p2 = any(k in blob_low for k in ('áp suất sau', 'áp suất p₂', 'p₂ bằng', 'p2 bằng'))
            ask_v2 = any(k in blob_low for k in ('thể tích sau', 'thể tích v₂', 'v₂ bằng', 'v2 bằng'))
            if p2_val is None and proc == 'isothermal' and v2_val and v2_val > 0 and not ask_p2:
                p2_val = round(p_val * v_val / v2_val, 3)
            if p2_val is None and proc == 'isochoric' and t2_k and t1_k > 0 and not ask_p2:
                p2_val = round(p_val * t2_k / t1_k, 3)
            if p_matches or v_matches or t_c_matches or t_k_matches:
                proc_lbl = {'isothermal': 'Đẳng nhiệt', 'isochoric': 'Đẳng tích', 'isobaric': 'Đẳng áp'}[proc]
                spec_pv = {
                    'kind': 'pv_diagram',
                    'titleVi': f'Giản đồ p–V ({proc_lbl})',
                    'params': {
                        'process': proc,
                        'p1': p_val,
                        'p2': p2_val,
                        'pUnit': p_unit,
                        'v1': v_val,
                        'v2': v2_val,
                        'vUnit': v_unit,
                        't1K': round(t1_k, 1),
                        't2K': round(t2_k, 1) if t2_k is not None else None,
                        'askP2': ask_p2,
                        'askV2': ask_v2,
                    },
                }
                return spec_pv if _verify_diagram_matches_stem(spec_pv, raw_blob) else None

    # 6c. Đường cong đun nóng / chuyển thể T–t (Vật lí nhiệt)
    if subj == 'VAT_LY' and any(k in blob_low for k in ('đun nóng', 'tăng nhiệt độ', 'hóa hơi', 'nóng chảy', 'nhiệt dung riêng', 'đang sôi')):
        t_matches = [float(x.replace(',', '.')) for x in re.findall(r'(-?\d+(?:[.,]\d+)?)\s*°\s*C', raw_blob)]
        m_matches = re.findall(r'(\d+(?:[.,]\d+)?)\s*(kg|g|gam)\b', raw_blob, flags=re.IGNORECASE)
        if t_matches or m_matches:
            t_start = t_matches[0] if t_matches else 20.0
            t_end = t_matches[1] if len(t_matches) >= 2 else (100.0 if any(k in blob_low for k in ('hóa hơi', 'sôi')) else min(100.0, t_start + 50.0))
            has_boil = any(k in blob_low for k in ('hóa hơi', 'sôi')) or t_end >= 100.0
            has_melt = 'nóng chảy' in blob_low
            m_kg = 1.0
            if m_matches:
                mv = float(m_matches[0][0].replace(',', '.'))
                m_kg = mv / 1000.0 if m_matches[0][1].lower().startswith('g') else mv
            spec_hc = {
                'kind': 'heating_curve',
                'titleVi': 'Đường cong nhiệt độ theo nhiệt lượng (T–Q)',
                'params': {
                    'tStart': t_start,
                    'tEnd': t_end,
                    'mKg': round(m_kg, 3),
                    'hasBoiling': has_boil,
                    'hasMelting': has_melt,
                    'phaseLabel': 'Hóa hơi (Lm)' if has_boil else ('Nóng chảy (λm)' if has_melt else ''),
                },
            }
            return spec_hc if _verify_diagram_matches_stem(spec_hc, raw_blob) else None

    # 6d. Khung dây đặt trong từ trường đều B⃗, pháp tuyến n⃗ và góc α (Từ trường)
    if subj == 'VAT_LY' and 'từ thông' in blob_low and 'khung' in blob_low:
        bm = re.search(r'\bB\s*=\s*(\d+(?:[.,]\d+)?)\s*T\b', raw_blob, flags=re.IGNORECASE)
        sm = re.search(r'\bS\s*=\s*(\d+(?:[.,]\d+)?)\s*(m²|m2|cm²|cm2)', raw_blob, flags=re.IGNORECASE)
        am = re.search(r'(\d+(?:[.,]\d+)?)\s*°', raw_blob)
        if bm or sm or am:
            b_val = float(bm.group(1).replace(',', '.')) if bm else 0.5
            s_val = float(sm.group(1).replace(',', '.')) if sm else 0.04
            s_unit = sm.group(2) if sm else 'm²'
            raw_deg = float(am.group(1).replace(',', '.')) if am else 60.0
            ref_plane = 'mặt phẳng' in blob_low
            alpha_deg = (90.0 - raw_deg) if ref_plane else raw_deg
            spec_ml = {
                'kind': 'magnetic_loop',
                'titleVi': f'Khung dây trong từ trường đều B = {b_val:g} T',
                'params': {
                    'bVal': b_val,
                    'sVal': s_val,
                    'sUnit': s_unit,
                    'givenDeg': raw_deg,
                    'alphaDeg': round(max(0.0, min(90.0, alpha_deg)), 1),
                    'angleRef': 'plane' if ref_plane else 'normal',
                },
            }
            return spec_ml if _verify_diagram_matches_stem(spec_ml, raw_blob) else None

    # 6e. Sơ đồ pin điện hóa Galvani (Hóa học 12)
    if subj == 'HOA_HOC' and any(k in blob_low for k in ('pin điện', 'suất điện động', 'điện cực chuẩn')):
        pot_pairs = re.findall(
            r'E°?\s*\(\s*([A-Z][a-z]?)[^\)]*\)\s*=\s*([+\-−]?\d+(?:[.,]\d+)?)\s*V',
            raw_blob,
        )
        if len(pot_pairs) >= 2:
            m1, v1_s = pot_pairs[0][0], pot_pairs[0][1].replace('−', '-').replace(',', '.')
            m2, v2_s = pot_pairs[1][0], pot_pairs[1][1].replace('−', '-').replace(',', '.')
            v1, v2 = float(v1_s), float(v2_s)
            # Đặt Anode (E° nhỏ hơn) bên trái, Cathode (E° lớn hơn) bên phải
            if v1 <= v2:
                left_m, left_v, right_m, right_v = m1, v1, m2, v2
            else:
                left_m, left_v, right_m, right_v = m2, v2, m1, v1
            ask_emf = any(k in blob_low for k in ('bằng:', 'bao nhiêu v', 'tính suất điện động', 'e°_pin'))
            spec_ec = {
                'kind': 'electrochem_cell',
                'titleVi': f'Pin điện hóa {left_m}–{right_m}',
                'params': {
                    'anodeMetal': left_m,
                    'anodePot': left_v,
                    'cathodeMetal': right_m,
                    'cathodePot': right_v,
                    'hideEmf': ask_emf,
                    'hidePolarity': any(k in blob_low for k in ('cực dương', 'cực âm')),
                },
            }
            return spec_ec if _verify_diagram_matches_stem(spec_ec, raw_blob) else None

    # 7. Biểu đồ cột / Mẫu số liệu ghép nhóm
    if any(k in blob_low for k in ('ghép nhóm', 'biểu đồ', 'bảng số liệu')):
        bars: list[dict[str, Any]] = []
        for bm in re.finditer(r'(\[\s*\d+\s*;\s*\d+\s*\))\s*:\s*(\d+(?:[.,]\d+)?)', raw_blob):
            clean_lbl = bm.group(1).replace(' ', '')
            clean_lbl_tex = clean_lbl.replace(';', ';\\,')
            bars.append(
                {
                    'label': clean_lbl,
                    'labelTex': f'${clean_lbl_tex}$',
                    'value': float(bm.group(2).replace(',', '.')),
                }
            )
        if len(bars) < 3:
            bars = []
            for ym in re.finditer(r'\b(20\d{2})\s*[:\-–]\s*(\d+(?:[.,]\d+)?)', raw_blob):
                bars.append(
                    {
                        'label': ym.group(1),
                        'labelTex': f'${ym.group(1)}$',
                        'value': float(ym.group(2).replace(',', '.')),
                    }
                )
        if len(bars) >= 3:
            return {
                'kind': 'bar_chart',
                'titleVi': 'Biểu đồ phân bố số liệu của đề bài',
                'params': {'bars': bars[:5]},
            }

    # 8. Hàm số mũ, logarit & lượng giác
    if subj == 'TOAN' and any(k in blob_low for k in ('e^', '2^x', '3^x', 'log_', 'ln(', 'ln x', 'sin(', 'cos(', 'tan(', 'hàm số mũ', 'hàm số logarit', 'hàm số lượng giác')):
        if any(k in blob_low for k in ('sin(', 'cos(', 'tan(', 'lượng giác')):
            return {
                'kind': 'function_graph',
                'titleVi': 'Đồ thị hàm lượng giác cơ bản',
                'params': {
                    'family': 'trig',
                    'formulaTex': '$y = \\sin(x)$',
                    'periodTex': '$T = 2\\pi$',
                    'rangeTex': '$[-1; 1]$',
                },
            }
        if any(k in blob_low for k in ('log_', 'ln(', 'ln x', 'logarit')):
            return {
                'kind': 'function_graph',
                'titleVi': 'Đồ thị hàm số logarit $y = \\log_a(x)$',
                'params': {
                    'family': 'logarithmic',
                    'formulaTex': '$y = \\log_a(x)\\;(x > 0)$',
                    'asymptoteTex': 'TCĐ: $x = 0$',
                    'anchorTex': '$(1; 0)$',
                },
            }
        return {
            'kind': 'function_graph',
            'titleVi': 'Đồ thị hàm số mũ $y = a^x$',
            'params': {
                'family': 'exponential',
                'formulaTex': '$y = a^x\\;(a > 0, a \\neq 1)$',
                'asymptoteTex': 'TCN: $y = 0$',
                'anchorTex': '$(0; 1)$',
            },
        }

    # 8. Mạch điện 3 pha nối sao (Y) / tam giác (Δ) cho Công nghệ (Công nghiệp) (T187)
    has_3phase = any(k in blob_low for k in ('3 pha', 'ba pha')) and any(
        k in blob_low for k in ('nối sao', 'nối tam giác', 'hình sao', 'tam giác', 'u_d', 'ud', 'điện áp dây')
    )
    if has_3phase or subj == 'CONG_NGHE_CN' and 'mạch' in blob_low and ('sao' in blob_low or 'tam giác' in blob_low):
        conn = 'delta' if ('tam giác' in blob_low and 'nối sao' not in blob_low) else 'star'
        u_match = re.search(r'(?:U_?d|điện áp dây)\s*(?:=|bằng|là)?\s*(\d+(?:[.,]\d+)?)\s*V', raw_blob, flags=re.IGNORECASE)
        u_val = u_match.group(1).replace(',', '.') if u_match else ''
        spec_3p = {
            'kind': 'three_phase_circuit',
            'titleVi': 'Mạch điện 3 pha nối tam giác ($\\Delta$)' if conn == 'delta' else 'Mạch điện 3 pha nối sao ($Y$)',
            'params': {
                'connection': conn,
                'lineVoltageTex': f'$U_d = {u_val}\\text{{ V}}$' if u_val else '$U_d$',
                'phaseVoltageTex': '$U_p = U_d$' if conn == 'delta' else '$U_p = U_d / \\sqrt{3}$',
            },
        }
        return spec_3p if _verify_diagram_matches_stem(spec_3p, raw_blob) else None

    # 9. Thang đo độ chua pH đất trồng / ao nuôi cho Công nghệ (Nông nghiệp) (T187)
    ph_match = re.search(r'\bpH\s*(?:=|≈|khoảng|là|ở\s*mức)?\s*(\d+(?:[.,]\d+)?)', raw_blob, flags=re.IGNORECASE)
    if ph_match and (
        subj == 'CONG_NGHE_NN'
        or any(k in blob_low for k in ('đất trồng', 'độ chua', 'ao nuôi', 'thủy sản', 'vôi nông nghiệp'))
    ):
        try:
            ph_val = float(ph_match.group(1).replace(',', '.'))
        except ValueError:
            ph_val = -1.0
        if 0.0 <= ph_val <= 14.0:
            zone = 'Chua' if ph_val < 5.5 else ('Trung tính' if ph_val <= 7.5 else 'Kiềm')
            spec_ph = {
                'kind': 'ph_scale_bar',
                'titleVi': f'Thang pH môi trường (mốc ${ph_val:g}$)',
                'params': {
                    'phValue': round(ph_val, 2),
                    'zoneLabelVi': zone,
                    'markerTex': f'$\\text{{pH}} = {ph_val:g}$',
                },
            }
            return spec_ph if _verify_diagram_matches_stem(spec_ph, raw_blob) else None

    return None


def _verify_diagram_matches_stem(spec: dict[str, Any] | None, stem_text: str) -> bool:
    """Chốt kiểm 1-1: chỉ xuất hình khi dữ kiện đề bài khớp đúng loại hình (`T187`)."""
    if not isinstance(spec, dict) or not spec.get('kind'):
        return False
    low = str(stem_text or '').lower()
    kind = str(spec['kind'])
    if kind == 'three_phase_circuit':
        return ('3 pha' in low or 'ba pha' in low) and ('sao' in low or 'tam giác' in low or 'điện áp' in low)
    if kind == 'ph_scale_bar':
        params = spec.get('params') or {}
        val = params.get('phValue')
        return 'ph' in low and isinstance(val, (int, float)) and 0.0 <= float(val) <= 14.0
    if kind == 'space_oxyz':
        return 'oxyz' in low
    if kind == 'pv_diagram':
        return any(k in low for k in ('đẳng nhiệt', 'đẳng tích', 'đẳng áp', 'boyle', 'charles', 'khí lí tưởng', 'khí lý tưởng'))
    if kind == 'heating_curve':
        return any(k in low for k in ('đun nóng', 'tăng nhiệt độ', 'hóa hơi', 'nóng chảy', 'nhiệt dung riêng', 'đang sôi'))
    if kind == 'magnetic_loop':
        return 'từ thông' in low and 'khung' in low
    if kind == 'electrochem_cell':
        return any(k in low for k in ('pin điện', 'suất điện động', 'điện cực chuẩn'))
    return True


def validate_latex_delimiters(text: str) -> tuple[bool, str]:
    """Kiểm tra tính cân bằng dấu `$` / `$$`, ngoặc nhọn `{}` và lỗi escape ký tự điều khiển vỡ lệnh LaTeX."""
    raw = str(text or '')
    if not raw:
        return True, ''
    # Phát hiện lỗi escape python biến \text, \times, \right, \neq, \vec... thành ký tự điều khiển.
    if re.search(r'\t(?:ext|imes|heta|riangle|o\b|an\b)|\r(?:ight|ho\b)|\v(?:ec\b|arepsilon)|\n(?:eq\b|abla\b)', raw):
        return False, 'Phát hiện ký tự điều khiển làm hỏng lệnh LaTeX (ví dụ \\text, \\times, \\vec, \\right).'
    # Đếm dấu $ không bị escape
    unescaped_dollars = len(re.findall(r'(?<!\\)\$', raw))
    if unescaped_dollars % 2 != 0:
        return False, 'Số lượng dấu $ mở/đóng LaTeX không cân bằng (số lẻ).'
    depth = 0
    for ch in raw:
        if ch == '{':
            depth += 1
        elif ch == '}':
            depth -= 1
            if depth < 0:
                return False, 'Có dấu ngoặc nhọn } đóng thừa trong công thức LaTeX.'
    if depth != 0:
        return False, 'Có dấu ngoặc nhọn { chưa được đóng trong công thức LaTeX.'
    return True, ''
