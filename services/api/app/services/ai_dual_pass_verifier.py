"""Cổng kiểm định độc lập Dual-Pass (`generator` -> `verifier`) 6 tiêu chí QĐ 764 (`T221`).

Tuân thủ `.team/rules/03-ai-verifier-policy.md` và `.team/skills/skill-ai-dual-pass.md`:
- (a) Đúng kiến thức học thuật & đáp án duy nhất
- (b) Đúng định dạng QĐ 764 (trả lời ngắn <= 4 ký tự, Đúng/Sai đủ 4 ý a..d)
- (c) Đúng môn/khối & tách cứng `CONG_NGHE_CN` vs `CONG_NGHE_NN`
- (d) Không trùng ý / lặp vỏ câu đổi số nhẹ trong cửa sổ 30–50 câu gần nhất
- (e) Tiếng Việt tự nhiên, không lộ từ ngữ kỹ thuật (`API`, `LLM`, `JSON`, `RAG`, `Elo`, `LaTeX`...)
- (f) Trung thực `needs_image` & `diagramSpec` khớp 1-1 môn + đề bài

Cơ chế retry tối đa 2 lần kèm `fix_instructions`; nếu vẫn trượt hoặc mất khóa API/quota -> rơi êm
về `verified_bank` và ghi log server (`ai_reject_reason`), tuyệt đối không đẩy câu lỗi lên UI.
"""

from __future__ import annotations

import hashlib
import logging
import re
from typing import Any, Callable

from pydantic import BaseModel, Field

from app.services.diagram_spec_service import (
    has_explicit_visual_reference,
    validate_diagram_spec_for_question,
    validate_latex_delimiters,
)

logger = logging.getLogger(__name__)

# Từ khóa cấm trộn giữa hai nhánh Công nghệ
_CN_AGRI_FORBIDDEN_RE = re.compile(
    r'(?:\bph\s*(?:đất|ao|nước|=|<|>)|\bđất\s+chua\b|\bbón\s+vôi\b|\bao\s+nuôi\b|\bthủy\s+sản\b|'
    r'\btuần\s+hoàn\s*\(ras\)|\bquản\s+lý\s+dịch\s+hại\s+tổng\s+hợp\b|\bipm\b|\bphân\s+(?:đạm|lân|kali|npk|hữu\s+cơ)\b|'
    r'\btrồng\s+trọt\b|\bchăn\s+nuôi\b|\blâm\s+nghiệp\b|\bcây\s+ăn\s+quả\b|\bgiống\s+vật\s+nuôi\b|'
    r'\bnhân\s+giống\s+vô\s+tính\b|\bnước\s+rỉ\s+rác\s+chuồng\s+trại\b|\bthức\s+ăn\s+thủy\s+sản\b)',
    flags=re.IGNORECASE,
)

_NN_IND_FORBIDDEN_RE = re.compile(
    r'(?:\b3\s+pha\b|\bba\s+pha\b|\bnối\s+sao\b|\bnối\s+tam\s+giác\b|\bđiện\s+áp\s+dây\b|\bđiện\s+áp\s+pha\b|'
    r'\bmáy\s+tiện\s+cnc\b|\bcổng\s+logic\b|\bdiode\b|\btransistor\b|\btriode\b|\bbản\s+vẽ\s+kỹ\s+thuật\b|'
    r'\bhình\s+chiếu\s+(?:đứng|bằng|cạnh|trục\s+đo)\b|\baptomat\b|\bdây\s+trung\s+tính\b|\bdung\s+sai\s+lắp\s+ghép\b|'
    r'\bcầu\s+dao\s+tổng\b|\bbiến\s+áp\s+ba\s+pha\b)',
    flags=re.IGNORECASE,
)

_BANNED_UI_JARGON_RE = re.compile(
    r'\b(?:API|LLM|JSON|RAG|Elo|Prompt|Token|Debug|Mock|Fallback|Schema|Fine-tune|LaTeX)\b',
    flags=re.IGNORECASE,
)

_STOPWORDS_VI: frozenset[str] = frozenset({
    'cho', 'của', 'và', 'là', 'trong', 'với', 'một', 'các', 'những', 'được', 'khi', 'sau',
    'tính', 'bằng', 'bao', 'nhiêu', 'đơn', 'vị', 'nào', 'đây', 'biết', 'rằng', 'nhận', 'định',
    'xét', 'đúng', 'sai', 'chọn', 'phương', 'án', 'giá', 'trị', 'kết', 'quả', 'chuyên', 'đề',
    'câu', 'hỏi', 'này', 'nếu', 'thì', 'từ', 'đến', 'có', 'không', 'trên', 'dưới', 'cần',
})


class VerifierVerdict(BaseModel):
    passed: bool
    error_codes: list[str] = Field(default_factory=list)
    fix_instructions: str = ''
    corrected_answer: str | None = None
    criteria: dict[str, bool] = Field(default_factory=dict)
    source: str = 'deterministic'
    symbolic_checked: bool = False
    symbolic_details: list[dict[str, Any]] = Field(default_factory=list)


def _parse_vn_float(raw: Any) -> float | None:
    if raw is None or isinstance(raw, bool):
        return None
    if isinstance(raw, (int, float)):
        val = float(raw)
        return val if val == val and abs(val) != float('inf') else None
    s = str(raw).strip().replace(' ', '').replace('−', '-').replace(',', '.')
    if not s:
        return None
    try:
        val = float(s)
        return val if val == val and abs(val) != float('inf') else None
    except ValueError:
        return None


def _run_symbolic_checks(
    item: dict[str, Any],
    subj: str,
) -> tuple[bool, bool, list[str], list[dict[str, Any]]]:
    """Chạy kiểm chứng AST-safe SymPy cho `verifyEquation` / `verifyExpressions` trên TOAN/VAT_LY/HOA_HOC.

    Trả về `(symbolic_checked, all_passed, fix_messages, details)`.
    """
    if subj not in {'TOAN', 'VAT_LY', 'HOA_HOC'}:
        return False, True, [], []

    pairs: list[tuple[str, str, dict[str, Any]]] = []
    veq = item.get('verifyEquation')
    if isinstance(veq, dict):
        lhs = str(veq.get('lhs') or veq.get('lhsExpr') or '').strip()
        rhs = str(veq.get('rhs') or veq.get('rhsExpr') or '').strip()
        if lhs and rhs:
            pairs.append((lhs, rhs, veq))

    vexprs = item.get('verifyExpressions')
    if isinstance(vexprs, list):
        for entry in vexprs:
            if not isinstance(entry, dict):
                continue
            lhs = str(entry.get('lhs') or entry.get('lhsExpr') or '').strip()
            rhs = str(entry.get('rhs') or entry.get('rhsExpr') or '').strip()
            if lhs and rhs:
                pairs.append((lhs, rhs, entry))

    if not pairs and not (isinstance(veq, dict) and veq.get('expectedNumeric') is not None):
        return False, True, [], []

    from app.services.sympy_verifier import safe_parse_expression, verify_equation_equivalence

    symbolic_checked = False
    all_ok = True
    fix_msgs: list[str] = []
    details: list[dict[str, Any]] = []

    for lhs, rhs, _meta in pairs:
        symbolic_checked = True
        res = verify_equation_equivalence(lhs, rhs)
        details.append({'lhs': lhs, 'rhs': rhs, **res})
        if res.get('status') == 'rejected':
            all_ok = False
            reason_vi = str(res.get('reasonVi') or 'Hai vế biểu thức không tương đương đại số.')
            fix_msgs.append(
                f'Kiểm chứng biểu thức ({lhs} = {rhs}) thất bại: {reason_vi} Hãy tính và sửa lại phương trình.'
            )

    if isinstance(veq, dict) and veq.get('expectedNumeric') is not None:
        symbolic_checked = True
        exp_val = _parse_vn_float(veq.get('expectedNumeric'))
        if exp_val is None:
            all_ok = False
            fix_msgs.append('Giá trị expectedNumeric trong verifyEquation không phải số hợp lệ.')
            details.append({'check': 'expectedNumeric_parse', 'status': 'rejected'})
        else:
            q_fmt = str(item.get('questionFormat') or '').strip().upper()
            if q_fmt in {'SHORT_ANSWER', 'SHORT_4CHAR'}:
                sa = item.get('shortAnswer') if isinstance(item.get('shortAnswer'), dict) else {}
                raw_canon = str(sa.get('canonical') or item.get('shortAnswerCanonical') or '').strip()
                norm_canon = raw_canon.replace(' ', '').replace('.', ',')
                while ',' in norm_canon and norm_canon.endswith('0'):
                    norm_canon = norm_canon[:-1]
                if norm_canon.endswith(','):
                    norm_canon = norm_canon[:-1]
                canon_val = _parse_vn_float(norm_canon)
                if len(norm_canon) > 4 or not re.fullmatch(r'-?\d+(?:,\d+)?', norm_canon or ''):
                    all_ok = False
                    fix_msgs.append(
                        f'Đáp án trả lời ngắn "{norm_canon}" vượt giới hạn 4 ký tự QĐ 764 hoặc sai định dạng số.'
                    )
                    details.append({'check': 'expectedNumeric_qd764', 'status': 'rejected', 'canonical': norm_canon})
                elif canon_val is None or abs(canon_val - exp_val) > 1e-3 * max(1.0, abs(exp_val)):
                    all_ok = False
                    fix_msgs.append(
                        f'Đáp án trả lời ngắn ({norm_canon}) không khớp với expectedNumeric ({exp_val:g}). Hãy kiểm tra lại phép tính.'
                    )
                    details.append({
                        'check': 'expectedNumeric_match_short_answer',
                        'status': 'rejected',
                        'expectedNumeric': exp_val,
                        'canonical': canon_val,
                    })
                else:
                    details.append({
                        'check': 'expectedNumeric_match_short_answer',
                        'status': 'verified',
                        'expectedNumeric': exp_val,
                        'canonical': canon_val,
                    })

            # Đối chiếu nếu một vế của verifyEquation là hằng số thuần
            lhs_eq = str(veq.get('lhs') or veq.get('lhsExpr') or '').strip()
            rhs_eq = str(veq.get('rhs') or veq.get('rhsExpr') or '').strip()
            for side_name, side_expr in (('rhs', rhs_eq), ('lhs', lhs_eq)):
                if not side_expr:
                    continue
                try:
                    expr_obj, sym_map = safe_parse_expression(side_expr)
                    if not sym_map and expr_obj.is_number:
                        c_val = complex(expr_obj.evalf())
                        if abs(c_val.imag) < 1e-6 and abs(c_val.real - exp_val) > 1e-3 * max(1.0, abs(exp_val)):
                            all_ok = False
                            fix_msgs.append(
                                f'Vế {side_name} ({side_expr} ≈ {c_val.real:g}) không khớp expectedNumeric ({exp_val:g}).'
                            )
                            details.append({
                                'check': f'expectedNumeric_match_{side_name}',
                                'status': 'rejected',
                                'sideValue': c_val.real,
                                'expectedNumeric': exp_val,
                            })
                        break
                except Exception:
                    continue

    return symbolic_checked, all_ok, fix_msgs, details


def normalize_dedup_stem(stem: str, context_passage: str = '') -> str:
    """Chuẩn hóa câu hỏi: gộp khoảng trắng, hạ chữ thường, bỏ dấu câu thừa ở biên."""
    raw = f'{(context_passage or "").strip()} {(stem or "").strip()}'.strip().lower()
    raw = re.sub(r'[.,;:!?"“”‘’]+', ' ', raw)
    return re.sub(r'\s+', ' ', raw).strip()


def compute_question_hash(normalized_stem: str) -> str:
    return hashlib.sha256((normalized_stem or '').encode('utf-8')).hexdigest()


def compute_skeleton_stem(normalized_stem: str) -> str:
    """Thay toàn bộ con số thành `<num>` để bắt câu hỏi đổi số nhẹ nhưng giữ nguyên vỏ đề."""
    return re.sub(r'\d+(?:[.,]\d+)?', '<num>', normalized_stem or '')


def _extract_tokens(text: str) -> set[str]:
    skel = compute_skeleton_stem(normalize_dedup_stem(text)).replace('<num>', ' ')
    words = re.findall(
        r'[a-zàáảãạăắằẳẵặâấầẩẫậđèéẻẽẹêếềểễệìíỉĩịòóỏõọôốồổỗộơớờởỡợùúủũụưứừửữựỳýỷỹỵ0-9]+',
        skel,
    )
    return {w for w in words if len(w) >= 2 and w not in _STOPWORDS_VI}


def check_duplicate_against_window(
    *,
    stem: str,
    context_passage: str = '',
    recent_items: list[dict[str, Any]] | None = None,
    window_size: int = 50,
    jaccard_threshold: float = 0.72,
    allow_same_skeleton_if_different_numbers: bool = False,
) -> tuple[bool, str]:
    """Kiểm tra trùng câu hỏi trong cửa sổ 30–50 câu gần nhất theo hash + skeleton + Jaccard từ khóa."""
    if not recent_items:
        return False, 'UNIQUE'

    norm = normalize_dedup_stem(stem, context_passage)
    q_hash = compute_question_hash(norm)
    skel = compute_skeleton_stem(norm)
    skel_hash = compute_question_hash(skel)
    cur_toks = _extract_tokens(norm)

    for prev in recent_items[: max(1, min(window_size, 100))]:
        prev_stem = str(prev.get('stem') or prev.get('stemPreview') or prev.get('normalizedStem') or '')
        prev_pass = str(prev.get('contextPassageVi') or '')
        prev_norm = str(prev.get('normalizedStem') or normalize_dedup_stem(prev_stem, prev_pass))
        prev_hash = str(prev.get('questionHash') or prev.get('exactHash') or compute_question_hash(prev_norm))
        if prev_hash == q_hash or (prev_norm and prev_norm == norm):
            return True, 'EXACT_DUPLICATE'

        if not allow_same_skeleton_if_different_numbers:
            prev_skel_hash = str(
                prev.get('skeletonHash') or compute_question_hash(compute_skeleton_stem(prev_norm))
            )
            if prev_skel_hash == skel_hash:
                return True, 'SHELL_DUPLICATE_CHANGED_NUMBERS'
            prev_toks = _extract_tokens(prev_norm)
            if len(cur_toks) >= 5 and len(prev_toks) >= 5:
                union = len(cur_toks | prev_toks)
                if union > 0 and (len(cur_toks & prev_toks) / union) >= jaccard_threshold:
                    return True, 'NEAR_DUPLICATE_SEMANTIC'

    return False, 'UNIQUE'


def _collect_student_text_blob(item: dict[str, Any]) -> str:
    parts: list[str] = [
        str(item.get('contextPassageVi') or ''),
        str(item.get('stem') or item.get('prompt') or ''),
    ]
    for opt in (item.get('options') or []):
        parts.append(str(opt))
    for st in (item.get('statements') or []):
        if isinstance(st, dict):
            parts.append(str(st.get('textVi') or st.get('text') or ''))
    sol = item.get('solution')
    if isinstance(sol, dict):
        parts.append(str(sol.get('coreMethodVi') or ''))
        for step in (sol.get('stepByStepVi') or []):
            parts.append(str(step))
    return ' '.join(p for p in parts if p).strip()


def verify_question_dual_pass(
    item: dict[str, Any],
    *,
    subject_code: str,
    recent_items: list[dict[str, Any]] | None = None,
    verifier_llm_fn: Callable[[dict[str, Any], str], dict[str, Any]] | None = None,
    window_size: int = 50,
    strict_image_honesty: bool = True,
    require_solution: bool = True,
) -> VerifierVerdict:
    """Chấm độc lập 6 tiêu chí (a)-(f) trước khi câu hỏi được phép lưu hoặc hiện cho học sinh."""
    subj = str(subject_code or item.get('subject') or item.get('subjectCode') or '').strip().upper()
    stem = str(item.get('stem') or item.get('prompt') or '').strip()
    passage = str(item.get('contextPassageVi') or '').strip()
    full_blob = f'{passage} {stem}'.strip()
    student_blob = _collect_student_text_blob(item)

    errors: list[str] = []
    fixes: list[str] = []
    criteria = {
        'academic_validity': True,
        'qd764_format': True,
        'subject_branch': True,
        'no_recent_duplicate': True,
        'vietnamese_copy': True,
        'image_honesty': True,
    }

    # (a) Academic validity & LaTeX delimiters
    ok_tex, tex_msg = validate_latex_delimiters(student_blob)
    if not ok_tex:
        criteria['academic_validity'] = False
        errors.append('LATEX_DELIMITER_BROKEN')
        fixes.append(f'Sửa lỗi cú pháp công thức: {tex_msg}')

    if subj in {'VAT_LY', 'HOA_HOC'}:
        from app.services.science_verifier import verify_science_item

        ok_sci, reason_sci, sci_tags = verify_science_item(item, subj, strict_iupac=False)
        if not ok_sci:
            if 'cross_subject_hallucination' in sci_tags:
                criteria['subject_branch'] = False
                errors.append('CROSS_SUBJECT_HALLUCINATION')
            else:
                criteria['academic_validity'] = False
                errors.append('SCIENCE_RULE_VIOLATION')
            fixes.append(reason_sci)

    # (a.2) AST-safe SymPy neuro-symbolic equivalence verification for TOAN/VAT_LY/HOA_HOC
    symbolic_checked, sym_ok, sym_fixes, sym_details = _run_symbolic_checks(item, subj)
    if symbolic_checked and not sym_ok:
        criteria['academic_validity'] = False
        if 'SYMPY_EQUIVALENCE_FAILED' not in errors:
            errors.append('SYMPY_EQUIVALENCE_FAILED')
        fixes.extend(sym_fixes)

    # (b) QĐ 764 format compliance (Phần I: 4 chọn 1, Phần II: 4 ý a..d, Phần III: <= 4 ký tự)
    q_fmt = str(item.get('questionFormat') or '').strip().upper()
    if q_fmt in {'MULTIPLE_CHOICE', 'MCQ_4'}:
        opts = [str(o).strip() for o in (item.get('options') or [])]
        if len(opts) != 4 or any(not o for o in opts) or len({o.lower() for o in opts}) < 4:
            criteria['qd764_format'] = False
            errors.append('QD764_MCQ_INVALID_OPTIONS')
            fixes.append('Cung cấp đúng 4 phương án A, B, C, D khác nhau đôi một.')
        c_idx = item.get('correctIndex')
        if not isinstance(c_idx, int) or not (0 <= c_idx <= 3):
            criteria['qd764_format'] = False
            errors.append('QD764_MCQ_INVALID_CORRECT_INDEX')
            fixes.append('Chỉ số đáp án đúng (correctIndex) phải là số nguyên từ 0 đến 3.')
    elif q_fmt in {'TRUE_FALSE', 'TRUE_FALSE_4'}:
        stmts = item.get('statements') or []
        if not isinstance(stmts, list) or len(stmts) != 4:
            criteria['qd764_format'] = False
            errors.append('QD764_TF_MUST_HAVE_4_STATEMENTS')
            fixes.append('Phần II Đúng/Sai bắt buộc có đúng 4 ý nhỏ a, b, c, d.')
        else:
            keys = [str(s.get('key') or '').strip().lower() for s in stmts if isinstance(s, dict)]
            if keys != ['a', 'b', 'c', 'd']:
                criteria['qd764_format'] = False
                errors.append('QD764_TF_INVALID_KEYS')
                fixes.append('Đặt đúng nhãn 4 ý là a, b, c, d theo thứ tự tăng dần độ khó.')
    elif q_fmt in {'SHORT_ANSWER', 'SHORT_4CHAR'}:
        sa = item.get('shortAnswer') if isinstance(item.get('shortAnswer'), dict) else {}
        raw_canon = str(sa.get('canonical') or item.get('shortAnswerCanonical') or '').strip()
        norm_canon = raw_canon.replace(' ', '').replace('.', ',')
        while ',' in norm_canon and norm_canon.endswith('0'):
            norm_canon = norm_canon[:-1]
        if norm_canon.endswith(','):
            norm_canon = norm_canon[:-1]
        if not norm_canon or len(norm_canon) > 4 or not re.fullmatch(r'-?\d+(?:,\d+)?', norm_canon):
            criteria['qd764_format'] = False
            errors.append('QD764_SHORT_ANSWER_EXCEEDS_4_CHARS')
            fixes.append(
                f'Đáp án Trả lời ngắn "{norm_canon}" sai chuẩn QĐ 764 (bắt buộc tối đa 4 ký tự gồm dấu "-" hoặc ",").'
            )
    else:
        criteria['qd764_format'] = False
        errors.append('QD764_UNKNOWN_FORMAT')
        fixes.append('Chọn đúng dạng MCQ_4/MULTIPLE_CHOICE, TRUE_FALSE_4/TRUE_FALSE hoặc SHORT_4CHAR/SHORT_ANSWER.')

    if require_solution:
        sol = item.get('solution')
        steps = sol.get('stepByStepVi') if isinstance(sol, dict) else None
        if not isinstance(steps, list) or len(steps) < 1:
            criteria['academic_validity'] = False
            errors.append('MISSING_SOLUTION_STEPS')
            fixes.append('Bổ sung giải thích từng bước ngắn gọn, rõ ràng.')

    # (c) Strict branch separation CONG_NGHE_CN vs CONG_NGHE_NN
    spec = item.get('diagramSpec') if isinstance(item.get('diagramSpec'), dict) else item.get('image_spec')
    spec_kind = str(spec.get('kind') or '').strip() if isinstance(spec, dict) else ''
    if subj == 'CONG_NGHE_CN':
        m_agri = _CN_AGRI_FORBIDDEN_RE.search(full_blob)
        if m_agri or spec_kind == 'ph_scale_bar':
            criteria['subject_branch'] = False
            errors.append('CONG_NGHE_BRANCH_MIX_AGRI_IN_CN')
            fixes.append(
                f'Đề CONG_NGHE_CN bị lẫn nội dung Công nghệ Nông nghiệp ({m_agri.group(0) if m_agri else spec_kind}). '
                'Chỉ dùng kiến thức mạch 3 pha, linh kiện điện tử, an toàn điện, bản vẽ kỹ thuật, cơ khí.'
            )
    elif subj == 'CONG_NGHE_NN':
        m_ind = _NN_IND_FORBIDDEN_RE.search(full_blob)
        if m_ind or spec_kind == 'three_phase_circuit':
            criteria['subject_branch'] = False
            errors.append('CONG_NGHE_BRANCH_MIX_IND_IN_NN')
            fixes.append(
                f'Đề CONG_NGHE_NN bị lẫn nội dung Công nghệ Công nghiệp ({m_ind.group(0) if m_ind else spec_kind}). '
                'Chỉ dùng kiến thức đất trồng, pH đất/nước, IPM, trồng trọt, lâm nghiệp, chăn nuôi, thủy sản.'
            )

    # (d) No duplicate / lightly number-tweaked shell within 30-50 question window
    is_dup, dup_reason = check_duplicate_against_window(
        stem=stem,
        context_passage=passage,
        recent_items=recent_items,
        window_size=window_size,
    )
    if is_dup:
        criteria['no_recent_duplicate'] = False
        errors.append(dup_reason)
        fixes.append('Đề bài trùng hoặc lặp vỏ câu với câu vừa học trong 30–50 câu gần nhất; đổi hẳn kịch bản và phương pháp hỏi.')

    # (e) Natural Vietnamese student copy (no leaked technical jargon)
    jargon_m = _BANNED_UI_JARGON_RE.search(student_blob)
    if jargon_m:
        criteria['vietnamese_copy'] = False
        errors.append('TECHNICAL_JARGON_IN_STUDENT_COPY')
        fixes.append(f'Xóa từ kỹ thuật "{jargon_m.group(0)}" khỏi nội dung hiển thị cho học sinh.')

    # (f) Honest needs_image & diagramSpec matching subject + stem
    if strict_image_honesty:
        has_flag = 'needs_image' in item or 'needsImage' in item
        needs_img = bool(item.get('needs_image') if 'needs_image' in item else item.get('needsImage', bool(spec_kind)))
        visual_ref = has_explicit_visual_reference(full_blob)

        if visual_ref and (not needs_img or not spec_kind):
            criteria['image_honesty'] = False
            errors.append('MISSING_REQUIRED_IMAGE')
            fixes.append('Đề bài có nhắc hình vẽ/đồ thị/sơ đồ nhưng thiếu hình minh họa hoặc đặt needs_image=false.')
        elif spec_kind:
            ok_diag, diag_reason = validate_diagram_spec_for_question(
                spec if isinstance(spec, dict) else None,
                subject_code=subj,
                stem_text=full_blob,
            )
            if not ok_diag:
                criteria['image_honesty'] = False
                errors.append(diag_reason)
                fixes.append(f'Hình minh họa không khớp môn học hoặc dữ kiện đề bài ({diag_reason}).')
        elif has_flag and needs_img and not spec_kind:
            criteria['image_honesty'] = False
            errors.append('NEEDS_IMAGE_WITHOUT_SPEC')
            fixes.append('Đặt needs_image=true nhưng không cung cấp diagramSpec hợp lệ; bài thuần chữ phải để needs_image=false.')

    # Optional independent second LLM pass (zero shared conversation context!)
    verdict_source = 'deterministic'
    corrected_ans: str | None = None
    if verifier_llm_fn is not None and not errors:
        verdict_source = 'dual_pass_llm'
        try:
            llm_res = verifier_llm_fn(dict(item), subj)
            if isinstance(llm_res, dict):
                corrected_ans = llm_res.get('corrected_answer')
                if not bool(llm_res.get('passed', True)):
                    for code in (llm_res.get('error_codes') or ['LLM_VERIFIER_REJECTED']):
                        errors.append(str(code))
                    fix_txt = str(llm_res.get('fix_instructions') or '').strip()
                    if fix_txt:
                        fixes.append(fix_txt)
                    criteria['academic_validity'] = False
        except Exception as exc:
            logger.warning('Independent LLM verifier call failed (keeping deterministic check): %s', exc)
            verdict_source = 'deterministic_after_llm_error'

    return VerifierVerdict(
        passed=len(errors) == 0,
        error_codes=errors,
        fix_instructions=' | '.join(fixes),
        corrected_answer=corrected_ans,
        criteria=criteria,
        source=verdict_source,
        symbolic_checked=symbolic_checked,
        symbolic_details=sym_details,
    )


def run_dual_pass_generation(
    *,
    subject_code: str,
    generator_fn: Callable[[str], dict[str, Any]],
    verified_bank_fn: Callable[[], dict[str, Any]],
    recent_items: list[dict[str, Any]] | None = None,
    verifier_llm_fn: Callable[[dict[str, Any], str], dict[str, Any]] | None = None,
    max_retries: int = 2,
    window_size: int = 50,
    strict_image_honesty: bool = True,
) -> tuple[dict[str, Any], dict[str, Any]]:
    """Điều phối Generator -> Verifier (tối đa 2 lần retry) -> rơi êm về `verified_bank`.

    Trả về `(question_doc, audit_meta)` với `audit_meta['source']` thuộc
    `'dual_pass_verified' | 'verified_bank_fallback'`.
    """
    fix_hint = ''
    reject_reasons: list[str] = []
    attempts = 0
    for attempt in range(max_retries + 1):
        attempts = attempt + 1
        try:
            candidate = generator_fn(fix_hint)
        except Exception as exc:
            reason = f'GENERATOR_ERROR:{type(exc).__name__}'
            reject_reasons.append(reason)
            logger.warning('ai_reject_reason=%s subject=%s attempt=%d err=%s', reason, subject_code, attempts, exc)
            break
        if not isinstance(candidate, dict):
            reject_reasons.append('GENERATOR_EMPTY')
            fix_hint = 'Trả về đầy đủ đối tượng câu hỏi đúng cấu trúc QĐ 764.'
            continue

        verdict = verify_question_dual_pass(
            candidate,
            subject_code=subject_code,
            recent_items=recent_items,
            verifier_llm_fn=verifier_llm_fn,
            window_size=window_size,
            strict_image_honesty=strict_image_honesty,
        )
        if verdict.passed:
            out_doc = dict(candidate)
            has_spec = isinstance(out_doc.get('diagramSpec'), dict) and bool(out_doc['diagramSpec'].get('kind'))
            out_doc['needsImage'] = has_spec
            out_doc['verifierPassed'] = True
            out_doc['verifierMeta'] = {
                'verifierPassed': True,
                'symbolicChecked': bool(verdict.symbolic_checked),
                'source': 'dual_pass_verified',
            }
            return out_doc, {
                'source': 'dual_pass_verified',
                'attempts': attempts,
                'rejectReasons': reject_reasons,
                'verifierSource': verdict.source,
                'symbolicChecked': bool(verdict.symbolic_checked),
            }

        reason_joined = ','.join(verdict.error_codes)
        reject_reasons.append(reason_joined)
        logger.info(
            'ai_reject_reason=%s subject=%s attempt=%d/%d',
            reason_joined,
            subject_code,
            attempts,
            max_retries + 1,
        )
        fix_hint = verdict.fix_instructions

    bank_item = dict(verified_bank_fn())
    has_spec = isinstance(bank_item.get('diagramSpec'), dict) and bool(bank_item['diagramSpec'].get('kind'))
    bank_item['needsImage'] = has_spec
    bank_item['verifierPassed'] = True
    bank_item['verifierMeta'] = {
        'verifierPassed': True,
        'symbolicChecked': False,
        'source': 'verified_bank_fallback',
    }
    return bank_item, {
        'source': 'verified_bank_fallback',
        'attempts': attempts,
        'rejectReasons': reject_reasons,
        'messageVi': 'Linh đã chọn sẵn một câu chuẩn khác để bạn luyện tiếp mượt mà.',
    }
