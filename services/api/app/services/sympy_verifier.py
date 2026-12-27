"""Neuro-Symbolic Math & Science Verification Layer (U3).

Nguyên tắc thiết kế (chống ảo giác AI & thực thi an toàn):
1. KHÔNG dùng `eval()` hay `exec()` trực tiếp trên chuỗi do LLM sinh ra.
2. Phân tích cú pháp bằng `ast.parse(..., mode='eval')` với whitelist chặt chẽ các node, toán tử và hàm toán học.
3. Chuyển biểu thức sang SymPy thuần -> kiểm tra phần dư ký hiệu `simplify(LHS - RHS) == 0`.
4. Thế thử N = 20 bộ biến số thực ngẫu nhiên (bỏ qua điểm kỳ dị/chia cho 0/phức) để phòng biểu thức lượng giác/căn thức khó rút gọn.
5. Chạy trong luồng daemon có timeout cứng (`default 1.5s`); nếu timeout/lỗi cú pháp/không chắc chắn -> fail-closed (`status='unverified'`), tuyệt đối không tự xác nhận đúng.
"""

from __future__ import annotations

import ast
from concurrent.futures import ThreadPoolExecutor, TimeoutError as FuturesTimeoutError
import math
import random
from typing import Any

import sympy as sp

_ALLOWED_BIN_OPS = (ast.Add, ast.Sub, ast.Mult, ast.Div, ast.Pow)
_ALLOWED_UNARY_OPS = (ast.UAdd, ast.USub)
_ALLOWED_CONST_TYPES = (int, float)
_ALLOWED_FUNCS: dict[str, Any] = {
    'sin': sp.sin,
    'cos': sp.cos,
    'tan': sp.tan,
    'asin': sp.asin,
    'acos': sp.acos,
    'atan': sp.atan,
    'sqrt': sp.sqrt,
    'exp': sp.exp,
    'log': sp.log,
    'ln': sp.log,
    'abs': sp.Abs,
    'Abs': sp.Abs,
    'floor': sp.floor,
    'ceiling': sp.ceiling,
    'ceil': sp.ceiling,
}
_ALLOWED_CONST_NAMES: dict[str, sp.Expr] = {
    'pi': sp.pi,
    'e': sp.E,
    'E': sp.E,
}
_MAX_EXPR_LENGTH = 240
_MAX_AST_NODES = 120
_MAX_POWER_EXP = 64


class UnsafeExpressionError(ValueError):
    """Biểu thức vượt quá whitelist AST hoặc chứa cú pháp nguy hiểm."""


def _normalize_expr_text(raw: str) -> str:
    txt = (raw or '').strip()
    if not txt:
        raise UnsafeExpressionError('Biểu thức rỗng.')
    if len(txt) > _MAX_EXPR_LENGTH:
        raise UnsafeExpressionError(f'Biểu thức vượt giới hạn {_MAX_EXPR_LENGTH} ký tự.')
    if '__' in txt:
        raise UnsafeExpressionError('Từ chối biểu thức chứa ký tự dunder (__).')
    # Chuyển đổi ký hiệu toán phổ biến sang cú pháp Python an toàn
    txt = txt.replace('^', '**').replace('×', '*').replace('·', '*').replace('−', '-').replace('π', 'pi')
    return txt


def _ast_to_sympy(node: ast.AST, symbols: dict[str, sp.Symbol], node_counter: list[int]) -> sp.Expr:
    node_counter[0] += 1
    if node_counter[0] > _MAX_AST_NODES:
        raise UnsafeExpressionError(f'Biểu thức quá phức tạp (> {_MAX_AST_NODES} nút AST).')

    if isinstance(node, ast.Expression):
        return _ast_to_sympy(node.body, symbols, node_counter)

    if isinstance(node, ast.Constant):
        if isinstance(node.value, bool) or not isinstance(node.value, _ALLOWED_CONST_TYPES):
            raise UnsafeExpressionError(f'Hằng số không hợp lệ: {type(node.value).__name__}.')
        if not math.isfinite(float(node.value)):
            raise UnsafeExpressionError('Hằng số không hữu hạn.')
        return sp.Rational(str(node.value)) if isinstance(node.value, int) else sp.Float(node.value)

    if isinstance(node, ast.Name):
        ident = node.id
        if ident in _ALLOWED_CONST_NAMES:
            return _ALLOWED_CONST_NAMES[ident]
        if ident.startswith('_') or not ident.isalpha() or len(ident) > 4:
            raise UnsafeExpressionError(f'Tên biến không hợp lệ: {ident!r}.')
        if ident not in symbols:
            symbols[ident] = sp.Symbol(ident, real=True)
        return symbols[ident]

    if isinstance(node, ast.UnaryOp) and isinstance(node.op, _ALLOWED_UNARY_OPS):
        operand = _ast_to_sympy(node.operand, symbols, node_counter)
        return operand if isinstance(node.op, ast.UAdd) else -operand

    if isinstance(node, ast.BinOp) and isinstance(node.op, _ALLOWED_BIN_OPS):
        left = _ast_to_sympy(node.left, symbols, node_counter)
        right = _ast_to_sympy(node.right, symbols, node_counter)
        if isinstance(node.op, ast.Pow):
            # Ngăn tấn công DoS dạng 9**(9**9)
            if right.is_number:
                try:
                    if abs(float(right.evalf())) > _MAX_POWER_EXP:
                        raise UnsafeExpressionError(f'Số mũ vượt giới hạn {_MAX_POWER_EXP}.')
                except (TypeError, ValueError) as exc:
                    raise UnsafeExpressionError('Số mũ không hợp lệ.') from exc
            return left ** right
        if isinstance(node.op, ast.Add):
            return left + right
        if isinstance(node.op, ast.Sub):
            return left - right
        if isinstance(node.op, ast.Mult):
            return left * right
        return left / right

    if isinstance(node, ast.Call):
        if not isinstance(node.func, ast.Name) or node.func.id not in _ALLOWED_FUNCS:
            raise UnsafeExpressionError('Hàm không nằm trong danh sách cho phép.')
        if node.keywords or len(node.args) != 1:
            raise UnsafeExpressionError(f'Hàm {node.func.id} chỉ nhận đúng 1 đối số vị trí.')
        arg = _ast_to_sympy(node.args[0], symbols, node_counter)
        return _ALLOWED_FUNCS[node.func.id](arg)

    raise UnsafeExpressionError(f'Cú pháp AST không được phép: {type(node).__name__}.')


def safe_parse_expression(raw: str, *, symbols: dict[str, sp.Symbol] | None = None) -> tuple[sp.Expr, dict[str, sp.Symbol]]:
    """Chuyển chuỗi biểu thức toán sang SymPy qua AST whitelist (0 dùng `eval`)."""
    cleaned = _normalize_expr_text(raw)
    try:
        tree = ast.parse(cleaned, mode='eval')
    except SyntaxError as exc:
        raise UnsafeExpressionError(f'Sai cú pháp biểu thức: {exc.msg}.') from exc
    sym_map = symbols if symbols is not None else {}
    expr = _ast_to_sympy(tree, sym_map, [0])
    return expr, sym_map


def _run_with_timeout(fn, timeout_s: float) -> Any:
    bounded = max(0.05, min(float(timeout_s), 5.0))
    executor = ThreadPoolExecutor(max_workers=1)
    future = executor.submit(fn)
    try:
        return future.result(timeout=bounded)
    finally:
        executor.shutdown(wait=False, cancel_futures=True)


def _check_equivalence_core(
    lhs_raw: str,
    rhs_raw: str,
    *,
    num_samples: int = 20,
    tol: float = 1e-6,
    seed: int = 20260764,
) -> dict[str, Any]:
    sym_map: dict[str, sp.Symbol] = {}
    lhs, sym_map = safe_parse_expression(lhs_raw, symbols=sym_map)
    rhs, sym_map = safe_parse_expression(rhs_raw, symbols=sym_map)
    diff = lhs - rhs

    symbolic_zero = False
    residual_str = ''
    try:
        simplified = sp.simplify(diff)
        residual_str = str(simplified)
        if simplified == 0:
            symbolic_zero = True
        elif simplified.is_number:
            c_val = complex(simplified.evalf())
            if abs(c_val.imag) < tol and abs(c_val.real) < tol:
                symbolic_zero = True
    except Exception:
        residual_str = 'simplify_failed'

    # Kiểm thử 20 bộ số ngẫu nhiên (kể cả khi symbolic_zero=True để bắt trường hợp đặc biệt)
    free_syms = sorted(sym_map.values(), key=lambda s: s.name)
    rng = random.Random(seed)
    tested = 0
    passed = 0
    failed = 0
    if free_syms:
        # Ưu tiên khoảng số thực dương an toàn trước (tránh log/sqrt âm), sau đó thử cả số âm
        attempts = 0
        max_attempts = max(num_samples * 5, 40)
        while tested < num_samples and attempts < max_attempts:
            attempts += 1
            if tested < num_samples // 2:
                subs = {s: rng.uniform(0.35, 4.75) for s in free_syms}
            else:
                val_pool = [rng.uniform(-4.5, -0.35), rng.uniform(0.35, 4.5)]
                subs = {s: rng.choice(val_pool) for s in free_syms}
            try:
                val = diff.subs(subs).evalf()
                if val in (sp.zoo, sp.oo, -sp.oo, sp.nan):
                    continue
                c_val = complex(val)
                if not (math.isfinite(c_val.real) and math.isfinite(c_val.imag)):
                    continue
                # Với biểu thức thực mà một vế ra số phức (ví dụ sqrt(x) tại x âm) -> bỏ điểm đó
                if abs(c_val.imag) > 1e-7:
                    continue
                tested += 1
                if abs(c_val.real) <= tol * max(1.0, abs(complex(lhs.subs(subs).evalf()).real)):
                    passed += 1
                else:
                    failed += 1
            except Exception:
                continue
    else:
        try:
            c_val = complex(diff.evalf())
            if math.isfinite(c_val.real) and math.isfinite(c_val.imag):
                tested = 1
                if abs(c_val.imag) <= tol and abs(c_val.real) <= tol:
                    passed = 1
                else:
                    failed = 1
        except Exception:
            pass

    if failed > 0:
        return {
            'verified': False,
            'status': 'rejected',
            'method': 'sympy_residual_and_numeric',
            'symbolicZero': symbolic_zero,
            'residual': residual_str,
            'sampleChecksPassed': passed,
            'sampleChecksTotal': tested,
            'reasonVi': f'Phát hiện sai lệch trên {failed}/{tested} bộ giá trị thử nghiệm (LHS − RHS ≠ 0).',
        }
    if symbolic_zero:
        return {
            'verified': True,
            'status': 'verified',
            'method': 'sympy_symbolic_exact',
            'symbolicZero': True,
            'residual': '0',
            'sampleChecksPassed': passed,
            'sampleChecksTotal': tested,
            'reasonVi': f'Đã kiểm chứng đại số chính xác (LHS − RHS = 0) và khớp {passed}/{tested} bộ số.',
        }
    if tested >= max(1, min(num_samples, 10)) and passed == tested:
        return {
            'verified': True,
            'status': 'verified',
            'method': 'numeric_sampling_consensus',
            'symbolicZero': False,
            'residual': residual_str,
            'sampleChecksPassed': passed,
            'sampleChecksTotal': tested,
            'reasonVi': f'Khớp {passed}/{tested} bộ giá trị ngẫu nhiên (chưa rút gọn được biểu thức ký hiệu về 0).',
        }
    return {
        'verified': False,
        'status': 'unverified',
        'method': 'insufficient_domain_samples',
        'symbolicZero': False,
        'residual': residual_str,
        'sampleChecksPassed': passed,
        'sampleChecksTotal': tested,
        'reasonVi': 'Chưa đủ dữ liệu miền xác định để khẳng định tương đương — từ chối tự chấm đúng.',
    }


def verify_equation_equivalence(
    lhs_expr: str,
    rhs_expr: str,
    *,
    num_samples: int = 20,
    tol: float = 1e-6,
    timeout_s: float = 1.5,
) -> dict[str, Any]:
    """Kiểm chứng tất định `LHS == RHS` qua AST whitelist + SymPy simplify + 20 bộ số + timeout cứng."""
    try:
        return _run_with_timeout(
            lambda: _check_equivalence_core(lhs_expr, rhs_expr, num_samples=num_samples, tol=tol),
            timeout_s=timeout_s,
        )
    except UnsafeExpressionError as exc:
        return {
            'verified': False,
            'status': 'rejected',
            'method': 'ast_guard',
            'symbolicZero': False,
            'residual': '',
            'sampleChecksPassed': 0,
            'sampleChecksTotal': 0,
            'reasonVi': str(exc),
        }
    except FuturesTimeoutError:
        return {
            'verified': False,
            'status': 'unverified',
            'method': 'timeout_guard',
            'symbolicZero': False,
            'residual': 'timeout',
            'sampleChecksPassed': 0,
            'sampleChecksTotal': 0,
            'reasonVi': f'Quá thời gian kiểm chứng ({timeout_s}s) — tạm đánh dấu chưa xác thực.',
        }
    except Exception:
        return {
            'verified': False,
            'status': 'unverified',
            'method': 'runtime_error_guard',
            'symbolicZero': False,
            'residual': 'error',
            'sampleChecksPassed': 0,
            'sampleChecksTotal': 0,
            'reasonVi': 'Không thể kiểm chứng biểu thức này — từ chối tự kết luận.',
        }
