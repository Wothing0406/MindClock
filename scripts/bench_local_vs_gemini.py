"""Benchmark đối đầu Model Local (Ollama `qwen2.5:3b`) vs Gemini API (opt-in) trên cùng cổng kiểm chứng.

AN TOÀN QUOTA MINDCLOCK:
- Mặc định `--provider ollama` chạy 100% offline local (0 tốn quota MindClock).
- `--provider gemini` BẮT BUỘC truyền `--api-key-env <TEN_BIEN_RIENG>` (từ chối dùng
  `GEMINI_API_KEY` mặc định của MindClock để tránh làm cạn quota test product).
- Mọi kết quả lưu vào bảng `model_benchmark_runs` trong `hoa_ly_exam_bank.sqlite`
  và file JSON trong `data/research/private-reports/` (gitignored).
"""

from __future__ import annotations

import argparse
from collections import Counter
from datetime import datetime, timezone
import json
import os
from pathlib import Path
import re
import sqlite3
import sys
import time
from typing import Any

import httpx

ROOT = Path(__file__).resolve().parents[1]
API_DIR = ROOT / 'services' / 'api'
if str(API_DIR) not in sys.path:
    sys.path.insert(0, str(API_DIR))

from app.services.diagram_spec_service import validate_latex_delimiters  # noqa: E402
from app.services.question_generator import (  # noqa: E402
    get_qd764_subject_spec,
    validate_qd764_question_payload,
)
from app.services.science_verifier import verify_science_item  # noqa: E402
from app.services.sympy_verifier import verify_equation_equivalence  # noqa: E402

DEFAULT_SQLITE = ROOT / 'data' / 'research' / 'raw' / 'hoa_ly_exam_bank.sqlite'
DEFAULT_EVAL_JSONL = ROOT / 'data' / 'research' / 'raw' / 'hoa_ly_eval_24.jsonl'
DEFAULT_REPORT_DIR = ROOT / 'data' / 'research' / 'private-reports'
DEFAULT_OLLAMA_URL = 'http://127.0.0.1:11434/api/chat'


def _extract_json_obj(raw_text: str) -> dict[str, Any] | None:
    txt = (raw_text or '').strip()
    if txt.startswith('```'):
        txt = re.sub(r'^```(?:json)?\s*|\s*```$', '', txt, flags=re.IGNORECASE).strip()
    try:
        obj = json.loads(txt)
        return obj if isinstance(obj, dict) else None
    except Exception:
        pass
    m = re.search(r'\{[\s\S]*\}', txt)
    if not m:
        return None
    try:
        obj = json.loads(m.group(0))
        return obj if isinstance(obj, dict) else None
    except Exception:
        return None


def _jaccard_overlap(a: str, b: str) -> float:
    ta = set(re.findall(r'[a-zà-ỹ0-9]+', (a or '').lower()))
    tb = set(re.findall(r'[a-zà-ỹ0-9]+', (b or '').lower()))
    if not ta or not tb:
        return 0.0
    return len(ta & tb) / len(ta | tb)


def _load_one_verified_fewshot(
    sqlite_path: Path,
    subject: str,
    topic: str,
    q_format: str,
    *,
    exclude_slot_id: str = '',
) -> tuple[str, str]:
    """Trả (prompt_block, fewshot_stem) đã loại trừ tuyệt đối mẫu trùng nguồn với eval slot (anti-leakage)."""
    if not sqlite_path.is_file():
        return '', ''
    excl_id = exclude_slot_id.replace('_eval_', '_verified_')
    conn = sqlite3.connect(sqlite_path)
    try:
        # Ưu tiên mẫu tham số hóa v2 hoặc mẫu khác chủ đề/ID để chống data leakage
        row = conn.execute(
            'SELECT payload_json FROM verified_fewshots '
            'WHERE subject=? AND q_format=? AND fewshot_id != ? '
            'AND (topic_id != ? OR source_origin = ?) '
            'ORDER BY RANDOM() LIMIT 1',
            (subject, q_format, excl_id, topic, 'mindclock_param_verified_v2'),
        ).fetchone()
        if not row:
            row = conn.execute(
                'SELECT payload_json FROM verified_fewshots '
                'WHERE subject=? AND q_format=? AND fewshot_id != ? '
                'ORDER BY RANDOM() LIMIT 1',
                (subject, q_format, excl_id),
            ).fetchone()
        if not row:
            return '', ''
        obj = json.loads(row[0])
        compact = {
            k: v for k, v in obj.items()
            if k in ('questionFormat', 'stem', 'options', 'correctIndex', 'optionDiagnosticsVi', 'statements', 'shortAnswer', 'verifyEquation', 'solution')
        }
        fs_stem = str(obj.get('stem') or '')
        blk = (
            '\nVÍ DỤ FORMAT JSON THAM KHẢO (CẤM CHÉP LẠI SỐ LIỆU HOẶC ĐỀ BÀI NÀY — HÃY TỰ ĐẶT BỐI CẢNH & SỐ MỚI):\n'
            + json.dumps(compact, ensure_ascii=False)
        )
        return blk, fs_stem
    finally:
        conn.close()


def _build_slot_prompt(slot: dict[str, Any], repair_error: str = '', fewshot_text: str = '') -> str:
    fmt = slot['questionFormat']
    subj = slot['subject']
    if fmt == 'MULTIPLE_CHOICE':
        schema_hint = (
            '{"questionFormat":"MULTIPLE_CHOICE","stem":"...","options":["A","B","C","D"],'
            '"correctIndex":0,"optionDiagnosticsVi":["Chính xác: ...","Lỗi: ...","Lỗi: ...","Lỗi: ..."],'
            '"verifyEquation":{"lhs":"...","rhs":"..."},'
            '"solution":{"coreMethodVi":"...","stepByStepVi":["Bước 1: ...","Bước 2: ..."],"keyFormulaVi":"..."}}'
        )
    elif fmt == 'TRUE_FALSE':
        schema_hint = (
            '{"questionFormat":"TRUE_FALSE","stem":"...","statements":['
            '{"label":"a","text":"...","isTrue":true,"explanationVi":"Đúng vì ..."},'
            '{"label":"b","text":"...","isTrue":false,"explanationVi":"Sai vì ..."},'
            '{"label":"c","text":"...","isTrue":true,"explanationVi":"Đúng vì ..."},'
            '{"label":"d","text":"...","isTrue":false,"explanationVi":"Sai vì ..."}],'
            '"verifyEquation":{"lhs":"...","rhs":"..."},'
            '"solution":{"coreMethodVi":"...","stepByStepVi":["Bước 1: ...","Bước 2: ..."],"keyFormulaVi":"..."}}'
        )
    else:
        schema_hint = (
            '{"questionFormat":"SHORT_ANSWER","stem":"...",'
            '"shortAnswer":{"canonical":"12,5","roundingRuleVi":"Làm tròn đến một chữ số thập phân, dùng dấu phẩy."},'
            '"verifyEquation":{"lhs":"...","rhs":"..."},'
            '"solution":{"coreMethodVi":"...","stepByStepVi":["Bước 1: ...","Bước 2: ..."],"keyFormulaVi":"..."}}'
        )

    subj_rule = (
        '- Dùng danh pháp IUPAC GDPT 2018 (glucose, fructose, saccharose, ethanol, ethyl acetate, aniline, polymer). Không trộn khái niệm Vật lí.\n'
        if subj == 'HOA_HOC'
        else '- Dùng chuẩn đơn vị SI (K, Pa, m³, kg, J, T, Wb, MeV) và quy ước SGK GDPT 2018 (ΔU = Q + A). Không trộn khái niệm Hóa hữu cơ (glucose/ethanol/saccharose).\n'
    )
    base = (
        f"Bạn là chuyên gia ra đề thi tốt nghiệp THPT GDPT 2018 (QĐ 764) môn {subj} lớp {slot['grade']}, "
        f"chủ đề {slot['topic']}, định dạng {fmt} (Phần {slot['examPart']}).\n"
        f"{slot.get('pitfallBlockVi', '')}\n"
        "YÊU CẦU BẮT BUỘC:\n"
        "- Tiếng Việt chuẩn, đúng môn và đúng chủ đề được giao.\n"
        f"{subj_rule}"
        "- Ghi rõ đơn vị; câu SHORT_ANSWER đáp số tối đa 4 ký tự (chỉ số, dấu `-`, dấu `,`).\n"
        "- Mọi bài tính toán phải có `verifyEquation` (`lhs` và `rhs` là biểu thức số học Python an toàn bằng nhau).\n"
        "- Đáp số ở bước cuối lời giải PHẢI khớp chính xác phương án đúng / canonical.\n"
        f"- Chỉ trả DUY NHẤT 1 JSON object theo mẫu: {schema_hint}"
        f"{fewshot_text}"
    )
    if repair_error:
        base += f'\nLƯỢT TRƯỚC BỊ TỪ CHỐI VÌ LỖI: {repair_error}\nHãy sửa triệt để lỗi trên và trả lại JSON hợp lệ duy nhất.'
    return base


def _call_ollama(model: str, prompt: str, *, timeout_s: float = 90.0) -> str:
    payload = {
        'model': model,
        'stream': False,
        'format': 'json',
        'options': {'temperature': 0.15, 'num_predict': 650, 'num_ctx': 2048},
        'messages': [
            {'role': 'system', 'content': 'Bạn là chuyên gia ra đề THPT Việt Nam (GDPT 2018, QĐ 764). CHỈ trả DUY NHẤT 1 JSON object hợp lệ, đúng môn/chủ đề được giao, đúng đơn vị và verifyEquation là biểu thức số học Python hợp lệ.'},
            {'role': 'user', 'content': prompt},
        ],
    }
    with httpx.Client(timeout=timeout_s) as client:
        resp = client.post(DEFAULT_OLLAMA_URL, json=payload)
        resp.raise_for_status()
        data = resp.json()
        return str((data.get('message') or {}).get('content') or '')


def _call_gemini_opt_in(model: str, prompt: str, *, api_key: str, timeout_s: float = 30.0) -> str:
    url = f'https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent'
    payload = {
        'contents': [{'role': 'user', 'parts': [{'text': prompt}]}],
        'generationConfig': {'temperature': 0.25, 'responseMimeType': 'application/json'},
    }
    with httpx.Client(timeout=timeout_s) as client:
        resp = client.post(url, params={'key': api_key}, json=payload)
        resp.raise_for_status()
        data = resp.json()
        cands = data.get('candidates') or []
        parts = ((cands[0].get('content') or {}).get('parts') or []) if cands else []
        return ''.join(str(p.get('text') or '') for p in parts)


def _evaluate_candidate(
    item: dict[str, Any] | None,
    slot: dict[str, Any],
    *,
    fewshot_stem: str = '',
) -> tuple[bool, bool, bool, bool, str, str]:
    if not isinstance(item, dict):
        return False, False, False, False, 'json_parse_error', 'Không parse được JSON hợp lệ.'
    subj = slot['subject']
    item.setdefault('subject', subj)
    item.setdefault('grade', slot['grade'])
    item.setdefault('topic', slot['topic'])
    item.setdefault('questionFormat', slot['questionFormat'])
    spec = get_qd764_subject_spec(subj)

    # Anti-copy guard: chặn model sao chép nguyên văn few-shot
    gen_stem = str(item.get('stem') or '')
    if fewshot_stem and _jaccard_overlap(gen_stem, fewshot_stem) >= 0.78:
        return False, False, False, True, 'fewshot_copy', 'Đề sinh ra sao chép quá giống ví dụ mẫu (Jaccard >= 0.78).'

    ok_q, msg_q = validate_qd764_question_payload(item, subject_spec=spec)
    ok_sci, msg_sci, sci_tags = verify_science_item(item, subj, strict_iupac=True)
    ok_tex, msg_tex = validate_latex_delimiters(str(item.get('stem') or ''))
    veq = item.get('verifyEquation')
    sympy_ok = False
    if isinstance(veq, dict) and veq.get('lhs') and veq.get('rhs'):
        chk = verify_equation_equivalence(str(veq['lhs']), str(veq['rhs']), timeout_s=1.5)
        sympy_ok = bool(chk.get('verified'))
    if not ok_q:
        return False, sympy_ok, ok_sci, ok_tex, 'qd764_or_reconcile', msg_q
    if not ok_tex:
        return False, sympy_ok, ok_sci, False, 'latex_broken', msg_tex
    if not ok_sci:
        return False, sympy_ok, False, ok_tex, (sci_tags[0] if sci_tags else 'science_rule'), msg_sci
    return True, sympy_ok, True, True, 'ok', 'OK'


def run_benchmark(
    *,
    provider: str,
    model_tag: str,
    eval_jsonl: Path,
    sqlite_path: Path,
    limit: int = 0,
    max_repair: int = 1,
    api_key_env: str = '',
    inject_fewshot: bool = False,
) -> dict[str, Any]:
    api_key = ''
    if provider == 'gemini':
        if not api_key_env or api_key_env.upper() == 'GEMINI_API_KEY':
            raise ValueError(
                'Để bảo vệ quota MindClock, --provider gemini yêu cầu --api-key-env trỏ tới biến API key RIÊNG (không dùng GEMINI_API_KEY).'
            )
        api_key = os.environ.get(api_key_env, '').strip()
        if not api_key:
            raise ValueError(f'Thiếu giá trị trong biến môi trường {api_key_env}.')

    slots = [json.loads(line) for line in eval_jsonl.read_text(encoding='utf-8').splitlines() if line.strip()]
    if limit > 0:
        slots = slots[:limit]

    first_pass = 0
    final_pass = 0
    sympy_pass = 0
    science_pass = 0
    latex_pass = 0
    latencies: list[float] = []
    err_counter: Counter[str] = Counter()
    samples: list[dict[str, Any]] = []

    for slot in slots:
        repair_err = ''
        passed_first = False
        passed_final = False
        last_sympy = False
        last_sci = False
        last_tex = False
        last_err_kind = 'unknown'
        last_err_msg = ''
        last_obj: dict[str, Any] | None = None

        fs_text, fs_stem = (
            _load_one_verified_fewshot(
                sqlite_path,
                slot['subject'],
                slot['topic'],
                slot['questionFormat'],
                exclude_slot_id=slot['slotId'],
            )
            if inject_fewshot
            else ('', '')
        )
        for attempt in range(max_repair + 1):
            t0 = time.perf_counter()
            prompt = _build_slot_prompt(slot, repair_error=repair_err, fewshot_text=fs_text)
            try:
                raw = (
                    _call_ollama(model_tag, prompt)
                    if provider == 'ollama'
                    else _call_gemini_opt_in(model_tag, prompt, api_key=api_key)
                )
            except Exception as exc:
                latencies.append(time.perf_counter() - t0)
                last_err_kind = 'provider_error'
                last_err_msg = str(exc)[:180]
                break
            latencies.append(time.perf_counter() - t0)

            obj = _extract_json_obj(raw)
            last_obj = obj
            ok, sp_ok, sc_ok, lx_ok, e_kind, e_msg = _evaluate_candidate(obj, slot, fewshot_stem=fs_stem)
            last_sympy, last_sci, last_tex = sp_ok, sc_ok, lx_ok
            last_err_kind, last_err_msg = e_kind, e_msg
            if ok:
                passed_final = True
                if attempt == 0:
                    passed_first = True
                break
            repair_err = e_msg

        if passed_first:
            first_pass += 1
        if passed_final:
            final_pass += 1
        else:
            err_counter[last_err_kind] += 1
        if last_sympy:
            sympy_pass += 1
        if last_sci:
            science_pass += 1
        if last_tex:
            latex_pass += 1

        samples.append({
            'slotId': slot['slotId'],
            'subject': slot['subject'],
            'topic': slot['topic'],
            'format': slot['questionFormat'],
            'firstPass': passed_first,
            'finalPass': passed_final,
            'sympyOk': last_sympy,
            'errorKind': last_err_kind,
            'errorMsg': last_err_msg,
            'stemPreview': str((last_obj or {}).get('stem') or '')[:140],
        })

    total = max(1, len(slots))
    avg_lat = round(sum(latencies) / max(1, len(latencies)), 2)
    run_tag = f'{provider}:{model_tag}:{datetime.now(timezone.utc).strftime("%Y%m%d_%H%M%S")}'
    report = {
        'runTag': run_tag,
        'provider': provider,
        'modelTag': model_tag,
        'evalSetVersion': 'hoa_ly_eval_24_v1',
        'totalItems': len(slots),
        'firstPassCount': first_pass,
        'firstPassRate': round(first_pass / total * 100, 1),
        'finalPassCount': final_pass,
        'finalPassRate': round(final_pass / total * 100, 1),
        'sympyPassCount': sympy_pass,
        'sciencePassCount': science_pass,
        'latexPassCount': latex_pass,
        'avgLatencyS': avg_lat,
        'errorBreakdown': dict(err_counter),
        'samples': samples,
    }

    conn = sqlite3.connect(sqlite_path)
    conn.execute(
        """
        INSERT INTO model_benchmark_runs (
            run_tag, model_tag, provider, eval_set_version, total_items,
            first_pass_count, final_pass_count, sympy_pass_count,
            science_pass_count, latex_pass_count, avg_latency_s,
            error_breakdown_json, sample_outputs_json, created_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        """,
        (
            run_tag, model_tag, provider, report['evalSetVersion'], len(slots),
            first_pass, final_pass, sympy_pass, science_pass, latex_pass, avg_lat,
            json.dumps(report['errorBreakdown'], ensure_ascii=False),
            json.dumps(samples, ensure_ascii=False),
            datetime.now(timezone.utc).isoformat(),
        ),
    )
    conn.commit()
    conn.close()

    DEFAULT_REPORT_DIR.mkdir(parents=True, exist_ok=True)
    out_file = DEFAULT_REPORT_DIR / f'bench_{provider}_{model_tag.replace(":", "_")}_{datetime.now().strftime("%Y%m%d_%H%M%S")}.json'
    out_file.write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding='utf-8')
    report['reportFile'] = str(out_file)
    return report


def main() -> int:
    parser = argparse.ArgumentParser(description='Benchmark Local Ollama vs opt-in Gemini API on Hoa-Ly 12 eval set.')
    parser.add_argument('--provider', choices=('ollama', 'gemini'), default='ollama')
    parser.add_argument('--local-model', default='qwen2.5:3b')
    parser.add_argument('--gemini-model', default='gemini-3.5-flash-lite')
    parser.add_argument('--api-key-env', default='')
    parser.add_argument('--eval-jsonl', type=Path, default=DEFAULT_EVAL_JSONL)
    parser.add_argument('--sqlite', type=Path, default=DEFAULT_SQLITE)
    parser.add_argument('--limit', type=int, default=0)
    parser.add_argument('--max-repair', type=int, default=1)
    parser.add_argument('--inject-fewshot', action='store_true')
    args = parser.parse_args()

    model_tag = args.local_model if args.provider == 'ollama' else args.gemini_model
    report = run_benchmark(
        provider=args.provider,
        model_tag=model_tag,
        eval_jsonl=args.eval_jsonl,
        sqlite_path=args.sqlite,
        limit=args.limit,
        max_repair=args.max_repair,
        api_key_env=args.api_key_env,
        inject_fewshot=args.inject_fewshot,
    )
    print(json.dumps({k: v for k, v in report.items() if k != 'samples'}, ensure_ascii=False, indent=2))
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
