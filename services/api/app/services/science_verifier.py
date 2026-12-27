"""Cổng kiểm chứng tất định chuyên ngành Vật lí & Hóa học (GDPT 2018 / QĐ 764).

Chạy thuần Python, không gọi LLM, fail-closed với các lỗi vật lí/hóa học phi thực tế:
- `VAT_LY`: kiểm tra T(K) > 0, hiệu suất 0 < H ≤ 100%, chu kì bán rã > 0, dấu ĐL I Nhiệt động lực học
  (ΔU = Q + A chuẩn SGK GDPT 2018), yêu cầu đơn vị vật lí trên câu tính toán, và delimiter LaTeX.
- `HOA_HOC`: kiểm tra pH ∈ [0; 14], hiệu suất ≤ 100%, số mol/khối lượng không âm,
  cảnh báo/chặn thuật ngữ cũ lệch chuẩn IUPAC GDPT 2018, và delimiter LaTeX.
"""

from __future__ import annotations

import json
from functools import lru_cache
from pathlib import Path
import re
from typing import Any

from app.services.diagram_spec_service import validate_latex_delimiters

PITFALL_CATALOG_PATH = Path(__file__).resolve().parents[1] / 'data' / 'hoa_ly_pitfall_catalog.json'
VERIFIED_FEWSHOTS_PATH = Path(__file__).resolve().parents[1] / 'data' / 'hoa_ly_verified_fewshots.json'

# Danh pháp cũ lệch chuẩn IUPAC GDPT 2018 (khi xuất hiện trong stem/options mà không kèm chú giải chuẩn)
_LEGACY_CHEM_TERMS: tuple[tuple[str, str], ...] = (
    ('glucozo', 'glucose'),
    ('glucozơ', 'glucose'),
    ('saccarozo', 'saccharose'),
    ('saccarozơ', 'saccharose'),
    ('fructozo', 'fructose'),
    ('fructozơ', 'fructose'),
    ('xenlulozo', 'cellulose'),
    ('xenlulozơ', 'cellulose'),
    ('ancol etylic', 'ethanol'),
    ('ancol metylic', 'methanol'),
    ('axit axetic', 'acetic acid'),
    ('axit fomic', 'formic acid'),
    ('anđehit', 'aldehyde'),
    ('polime', 'polymer'),
    ('peptit', 'peptide'),
)

_PHYSICS_UNIT_RE = re.compile(
    r'(?:\b(?:J|kJ|MJ|cal|kcal|K|°C|Pa|kPa|MPa|atm|mmHg|bar|m³|m3|dm³|L|mL|cm³|kg|g|mol|N|W|kW|V|A|Ω|Hz|s|ms|phút|giờ|năm|ngày|m|cm|mm|km|T|Wb|eV|MeV|u|m/s|m/s²|rad/s|J/kg\.K|J/\(kg\.K\)|J/kg|J/\(kg·K\))\b|%)',
)
_PHYSICS_CALC_CUE_RE = re.compile(
    r'(?:nhiệt\s+lượng|nội\s+năng|áp\s+suất|thể\s+tích|bước\s+sóng|năng\s+lượng|cường\s+độ|suất\s+điện\s+động|từ\s+thông|chu\s+k[ìỳ]\s+bán\s+rã|khối\s+lượng|lực\s+từ|công\s+khối\s+khí)',
    flags=re.IGNORECASE,
)

# Chặn ảo giác chéo môn (đã phát hiện thực nghiệm ở pilot qwen2.5:3b vl_06: saccharose/glucose lọt vào đề Vật lí hạt nhân!)
_CHEM_ONLY_IN_PHYSICS_RE = re.compile(
    r'\b(?:saccharose|saccarozơ|glucose|glucozơ|fructose|fructozơ|cellulose|xenlulozơ|maltose|aniline|anilin|methylamine|ethylamine|xà\s+phòng\s+hóa|tráng\s+bạc|thuốc\s+thử\s+tollens|trùng\s+ngưng|trùng\s+hợp|dipeptide|tripeptide|đồng\s+phân|thuỷ\s+phân\s+ester|thủy\s+phân\s+ester)\b',
    flags=re.IGNORECASE,
)
_PHYSICS_ONLY_IN_CHEM_RE = re.compile(
    r'\b(?:từ\s+thông|suất\s+điện\s+động\s+cảm\s+ứng|con\s+lắc\s+lò\s+xo|con\s+lắc\s+đơn|dao\s+động\s+điều\s+hòa|định\s+luật\s+boyle|định\s+luật\s+charles|giao\s+thoa\s+sóng|khe\s+young|độ\s+hụt\s+khối|năng\s+lượng\s+liên\s+kết\s+riêng)\b',
    flags=re.IGNORECASE,
)


@lru_cache(maxsize=1)
def load_hoa_ly_pitfall_catalog() -> dict[str, Any]:
    if PITFALL_CATALOG_PATH.is_file():
        try:
            return json.loads(PITFALL_CATALOG_PATH.read_text(encoding='utf-8'))
        except Exception:
            pass
    return {'schemaVersion': 'missing', 'topics': {}}


def get_pitfalls_for_topic(subject_code: str, topic_id: str, limit: int = 2) -> list[dict[str, str]]:
    cat = load_hoa_ly_pitfall_catalog()
    subj = str(subject_code or '').strip().upper()
    tid = str(topic_id or '').strip()
    subj_map = (cat.get('topics') or {}).get(subj) or {}
    rows = subj_map.get(tid) or []
    if not rows and subj_map:
        first_vals = next(iter(subj_map.values()), [])
        rows = first_vals if isinstance(first_vals, list) else []
    out: list[dict[str, str]] = []
    for r in rows[: max(1, limit)]:
        if isinstance(r, dict) and r.get('trapVi'):
            out.append(
                {
                    'tag': str(r.get('tag') or 'general'),
                    'trapVi': str(r.get('trapVi') or ''),
                    'ruleVi': str(r.get('ruleVi') or ''),
                }
            )
    return out


def format_pitfall_prompt_block(subject_code: str, topic_id: str, limit: int = 2) -> str:
    rows = get_pitfalls_for_topic(subject_code, topic_id, limit=limit)
    if not rows:
        return ''
    lines = ['CÁC BẪY SAI NGU TRỌNG TÂM CẦN ĐƯA VÀO NHIỄU/GIẢI THÍCH (GDPT 2018):']
    for r in rows:
        lines.append(f"- [{r['tag']}] Bẫy: {r['trapVi']} | Chuẩn đúng: {r['ruleVi']}")
    return '\n'.join(lines)


@lru_cache(maxsize=1)
def load_verified_fewshots() -> list[dict[str, Any]]:
    if VERIFIED_FEWSHOTS_PATH.is_file():
        try:
            data = json.loads(VERIFIED_FEWSHOTS_PATH.read_text(encoding='utf-8'))
            rows = data.get('items') or []
            return [r for r in rows if isinstance(r, dict)]
        except Exception:
            pass
    return []


def format_verified_fewshot_block(
    subject_code: str,
    *,
    topic_id: str = '',
    q_format: str = '',
    limit: int = 1,
) -> str:
    subj = str(subject_code or '').strip().upper()
    rows = [r for r in load_verified_fewshots() if str(r.get('subject') or '').upper() == subj]
    if not rows:
        return ''
    exact = [
        r for r in rows
        if (not topic_id or str(r.get('topic') or '') == topic_id)
        and (not q_format or str(r.get('questionFormat') or '') == q_format)
    ]
    picked = exact or [r for r in rows if not q_format or str(r.get('questionFormat') or '') == q_format] or rows
    lines = ['MẪU CHUẨN ĐÃ KIỂM CHỨNG 100% (CHỈ HỌC CẤU TRÚC, CẤM CHÉP SỐ LIỆU CŨ):']
    for r in picked[: max(1, limit)]:
        sol = r.get('solution') or {}
        veq = r.get('verifyEquation') or {}
        veq_txt = f" | verifyEquation={json.dumps(veq, ensure_ascii=False)}" if veq else ''
        lines.append(
            f"- [{r.get('topic')}/{r.get('questionFormat')}] "
            f"Dạng đề: {str(r.get('stem') or '')[:180]} | Công thức: {sol.get('keyFormulaVi', '')}{veq_txt}"
        )
    return '\n'.join(lines)


def _collect_item_text(item: dict[str, Any]) -> tuple[str, str, str]:
    stem = str(item.get('stem') or item.get('prompt') or '').strip()
    passage = str(item.get('contextPassageVi') or '').strip()
    opts = ' '.join(str(o) for o in (item.get('options') or []))
    stmts = ' '.join(
        str(s.get('text') or '') for s in (item.get('statements') or []) if isinstance(s, dict)
    )
    sol = item.get('solution') if isinstance(item.get('solution'), dict) else {}
    sol_steps = ' '.join(str(s) for s in (sol.get('stepByStepVi') or []))
    sol_blob = f"{sol.get('coreMethodVi', '')} {sol_steps} {sol.get('keyFormulaVi', '')}"
    return f'{passage} {stem}'.strip(), f'{opts} {stmts}'.strip(), sol_blob.strip()


def verify_physics_item(item: dict[str, Any]) -> tuple[bool, str, list[str]]:
    tags: list[str] = []
    stem_blob, choice_blob, sol_blob = _collect_item_text(item)
    full_blob = f'{stem_blob} {choice_blob} {sol_blob}'

    # 1. LaTeX delimiters
    for label, txt in (('stem', stem_blob), ('solution', sol_blob)):
        ok_tex, tex_msg = validate_latex_delimiters(txt)
        if not ok_tex:
            return False, f'Lỗi delimiter LaTeX ở {label}: {tex_msg}', ['latex_broken']

    # 1b. Chặn ảo giác chéo môn (khái niệm Hóa hữu cơ lọt vào đề Vật lí)
    cross_m = _CHEM_ONLY_IN_PHYSICS_RE.search(f'{stem_blob} {choice_blob}')
    if cross_m:
        return False, f'Phát hiện ảo giác chéo môn Hóa học trong đề Vật lí ({cross_m.group(0)}).', ['cross_subject_hallucination']

    # 2. Nhiệt độ tuyệt đối K âm
    neg_k = re.search(r'\bT\s*=\s*-\s*\d+(?:[.,]\d+)?\s*K\b', full_blob)
    if neg_k:
        return False, f'Nhiệt độ tuyệt đối Kelvin không thể âm ({neg_k.group(0)}).', ['physics_neg_kelvin']

    # 3. Hiệu suất vượt 100% hoặc ≤ 0% (trừ đáp án nhiễu liệt kê trong options — chỉ check stem/solution)
    for m in re.finditer(r'hiệu\s+suất[^.\n]{0,30}?=\s*(-?\d+(?:[.,]\d+)?)\s*%', f'{stem_blob} {sol_blob}', flags=re.IGNORECASE):
        val = float(m.group(1).replace(',', '.'))
        if val <= 0 or val > 100:
            return False, f'Hiệu suất vật lí không hợp lệ: H = {val}%.', ['physics_bad_efficiency']

    # 4. Chu kì bán rã âm hoặc 0
    bad_half = re.search(r'chu\s+k[ìỳ]\s+bán\s+rã[^.\n]{0,25}?=\s*(?:-\s*\d+|0(?:[.,]0+)?)\s*(?:s|phút|giờ|ngày|năm)', f'{stem_blob} {sol_blob}', flags=re.IGNORECASE)
    if bad_half:
        return False, f'Chu kì bán rã phải > 0 ({bad_half.group(0)}).', ['physics_bad_halflife']

    # 5. Quy tắc dấu định luật I nhiệt động lực học SGK GDPT 2018 (ΔU = Q + A)
    sol_low = sol_blob.lower()
    if 'δu = q + a' in sol_low or 'Δu = q + a' in sol_blob.lower() or '∆u = q + a' in sol_blob.lower():
        if re.search(r'hệ\s+nhận\s+nhiệt[^.\n]{0,25}?q\s*=\s*-', sol_low):
            return False, 'Sai quy ước dấu nhiệt lượng: hệ nhận nhiệt phải có Q > 0.', ['first_law_sign']
        if re.search(r'hệ\s+(?:sinh|thực\s+hiện)\s+công[^.\n]{0,25}?a\s*=\s*\+?\d', sol_low):
            # Ignore if negative sign is right before number (handled cleanly below)
            bad_w = re.search(r'hệ\s+(?:sinh|thực\s+hiện)\s+công[^.\n]{0,25}?a\s*=\s*(?!-)\+?[1-9]\d*', sol_low)
            if bad_w:
                return False, 'Sai quy ước dấu công (GDPT 2018 ΔU = Q + A): hệ sinh công phải có A < 0.', ['first_law_sign']

    # 6. Yêu cầu có đơn vị vật lí khi câu hỏi tính toán đại lượng có thứ nguyên
    q_fmt = str(item.get('questionFormat') or '').upper()
    if _PHYSICS_CALC_CUE_RE.search(stem_blob) and any(kw in stem_blob.lower() for kw in ('tính', 'bằng bao nhiêu', 'giá trị của', 'bằng:')):
        if q_fmt == 'SHORT_ANSWER':
            sa = item.get('shortAnswer') if isinstance(item.get('shortAnswer'), dict) else {}
            if not _PHYSICS_UNIT_RE.search(f"{stem_blob} {sa.get('roundingRuleVi', '')}"):
                return False, 'Câu trả lời ngắn Vật lí tính toán thiếu đơn vị đo rõ ràng.', ['unit_missing']
        elif q_fmt == 'MULTIPLE_CHOICE':
            if not _PHYSICS_UNIT_RE.search(f'{choice_blob} {stem_blob}'):
                tags.append('unit_missing_warn')
                return False, 'Câu tính toán Vật lí thiếu đơn vị đo trong đề hoặc 4 phương án.', ['unit_missing']

    # 7. Check Celsius -> Kelvin arithmetic inside solution when explicitly written "T = t + 273"
    for m in re.finditer(r'(-?\d+(?:[.,]\d+)?)\s*\+\s*273\s*=\s*(-?\d+(?:[.,]\d+)?)', sol_blob):
        t_c = float(m.group(1).replace(',', '.'))
        k_got = float(m.group(2).replace(',', '.'))
        if abs((t_c + 273.0) - k_got) > 0.6:
            return False, f'Lỗi cộng đổi độ C sang K: {t_c} + 273 ≠ {k_got}.', ['unit_celsius_kelvin']

    return True, 'OK', tags


def verify_chemistry_item(item: dict[str, Any], *, strict_iupac: bool = False) -> tuple[bool, str, list[str]]:
    tags: list[str] = []
    stem_blob, choice_blob, sol_blob = _collect_item_text(item)
    full_low = f'{stem_blob} {choice_blob}'.lower()
    sol_low = sol_blob.lower()

    # 1. LaTeX delimiters
    for label, txt in (('stem', stem_blob), ('solution', sol_blob)):
        ok_tex, tex_msg = validate_latex_delimiters(txt)
        if not ok_tex:
            return False, f'Lỗi delimiter LaTeX ở {label}: {tex_msg}', ['latex_broken']

    # 1b. Chặn ảo giác chéo môn (khái niệm Vật lí lọt vào đề Hóa học)
    cross_m = _PHYSICS_ONLY_IN_CHEM_RE.search(f'{stem_blob} {choice_blob}')
    if cross_m:
        return False, f'Phát hiện ảo giác chéo môn Vật lí trong đề Hóa học ({cross_m.group(0)}).', ['cross_subject_hallucination']

    # 2. pH range [0; 14]
    for m in re.finditer(r'\bpH\s*=\s*(-?\d+(?:[.,]\d+)?)', f'{stem_blob} {sol_blob}'):
        val = float(m.group(1).replace(',', '.'))
        if val < 0.0 or val > 14.0:
            return False, f'Giá trị pH ngoài khoảng [0; 14] của dung dịch loãng THPT: pH = {val}.', ['chem_bad_ph']

    # 3. Hiệu suất phản ứng hóa học không vượt 100%
    for m in re.finditer(r'hiệu\s+suất[^.\n]{0,30}?=\s*(-?\d+(?:[.,]\d+)?)\s*%', f'{stem_blob} {sol_blob}', flags=re.IGNORECASE):
        val = float(m.group(1).replace(',', '.'))
        if val <= 0 or val > 100:
            return False, f'Hiệu suất phản ứng không hợp lệ: H = {val}%.', ['chem_bad_yield']

    # 4. Số mol / khối lượng âm trong lời giải hoặc đề
    neg_mol = re.search(r'\b(?:n|m)\s*=\s*-\s*[1-9]\d*(?:[.,]\d+)?\s*(?:mol|g|gam|kg)\b', f'{stem_blob} {sol_blob}')
    if neg_mol:
        return False, f'Số mol hoặc khối lượng không thể âm ({neg_mol.group(0)}).', ['chem_negative_amount']

    # 5. Cảnh báo / chặn danh pháp cũ lệch GDPT 2018
    legacy_hits: list[str] = []
    for old_term, new_term in _LEGACY_CHEM_TERMS:
        if old_term in full_low and new_term not in full_low:
            legacy_hits.append(f'{old_term}→{new_term}')
    if legacy_hits:
        tags.append('iupac_legacy')
        if strict_iupac:
            return False, f'Chưa dùng danh pháp IUPAC GDPT 2018: {", ".join(legacy_hits[:3])}.', tags

    # 6. Quy tắc thủy phân ester trong kiềm phải là một chiều (tránh nói thuận nghịch)
    if 'thủy phân ester' in sol_low or 'thủy phân chất béo' in sol_low:
        if ('môi trường kiềm' in sol_low or 'naoh' in sol_low or 'koh' in sol_low) and 'phản ứng thuận nghịch' in sol_low:
            return False, 'Sai bản chất hóa học: thủy phân ester trong môi trường kiềm là phản ứng MỘT CHIỀU.', ['chem_wrong_hydrolysis']

    # 7. Chặn rò rỉ lựa chọn A. B. C. D. nằm lồng trong stem (phát hiện ở audit hh_02)
    if re.search(r'(?:\n|\s{2,})A\.\s+.+(?:\n|\s{2,})B\.\s+.+(?:\n|\s{2,})C\.\s+', stem_blob):
        return False, 'Đề bài (stem) bị lặp lại danh sách phương án A/B/C/D.', ['choices_leaked_in_stem']

    # 8. Chặn ảo giác hóa học phổ biến từ model nhỏ (phát hiện ở audit hh_03 & hh_06)
    if 'biuret' in full_low and 'amine' in full_low and not any(k in full_low for k in ('peptide', 'protein', 'tripeptide', 'lòng trắng trứng', 'không phản ứng', 'không cho')):
        return False, 'Sai bản chất hóa học: phản ứng màu biuret đặc trưng cho liên kết peptide (từ tripeptide/protein), không phải amine đơn thuần.', ['chem_biuret_hallucination']
    if 'độ ion hóa của glucose' in full_low or ('glucose' in full_low and 'ph =' in full_low and 'dung dịch chứa glucose với ph' in full_low):
        return False, 'Sai bản chất hóa học: glucose là chất không điện li, không xét độ ion hóa/pH như acid-base.', ['chem_nonelectrolyte_ph']

    return True, 'OK', tags


def verify_science_item(
    item: dict[str, Any],
    subject_code: str,
    *,
    strict_iupac: bool = False,
) -> tuple[bool, str, list[str]]:
    subj = str(subject_code or item.get('subject') or '').strip().upper()
    if subj == 'VAT_LY':
        return verify_physics_item(item)
    if subj == 'HOA_HOC':
        return verify_chemistry_item(item, strict_iupac=strict_iupac)
    return True, 'OK', []
