"""Scan toàn bộ PDF đề Hóa – Lý (`data_hoa_ly/`) vào SQLite DB local nghiên cứu.

Tuân thủ `AGENTS.md §3`:
- Tự động loại trùng PDF bằng SHA-256.
- Lưu DB nghiên cứu tại `data/research/raw/hoa_ly_exam_bank.sqlite` (gitignored).
- Mọi bản ghi `raw_items` & `distilled_templates` đều gắn `never_serve_verbatim = 1`.
- Chỉ các mẫu ẩn danh (`<NUM>`, không giữ phương án A/B/C/D nguyên văn) mới được phép
  xuất ra `hoa_ly_seed_templates.jsonl` hoặc nạp vào `vnhsge_templates` (tuỳ chọn `--sync-vnhsge-db`).
"""

from __future__ import annotations

import argparse
from collections import Counter
from datetime import datetime, timezone
import hashlib
import json
from pathlib import Path
import re
import sqlite3
import sys
from typing import Any

from pypdf import PdfReader

ROOT = Path(__file__).resolve().parents[1]
API_DIR = ROOT / 'services' / 'api'
if str(API_DIR) not in sys.path:
    sys.path.insert(0, str(API_DIR))

from app.services.vnhsge_corpus_analyzer import classify_grade_and_topic  # noqa: E402

DEFAULT_PDF_DIR = ROOT / 'data_hoa_ly'
DEFAULT_SQLITE_PATH = ROOT / 'data' / 'research' / 'raw' / 'hoa_ly_exam_bank.sqlite'
DEFAULT_SEED_JSONL = ROOT / 'data' / 'research' / 'raw' / 'hoa_ly_seed_templates.jsonl'

_SECTION_RE = re.compile(
    r'^(?:ĐỀ\s+(?:SỐ|THI|KIỂM\s+TRA|ÔN)\s*[\dA-Z]+|MÃ\s+ĐỀ\s*[\dA-Z]+|PHẦN\s*(?:I{1,3}|1|2|3)\b.*)',
    flags=re.IGNORECASE,
)
_PART_DETECT_RE = re.compile(r'PHẦN\s*(III|II|I|3|2|1)\b', flags=re.IGNORECASE)
_QUESTION_START_RE = re.compile(
    r'(?m)^\s*(?:Câu|DCT|Bài|Ví\s+dụ)\s+(\d{1,3})\s*(?:\((NB|TH|VD|VDC|NHẬN\s*BIẾT|THÔNG\s*HIỂU|VẬN\s*DỤNG\s*CAO|VẬN\s*DỤNG)\))?\s*[\.\:\)\-]\s*',
    flags=re.IGNORECASE,
)
_FORMULA_HEADER_RE = re.compile(r'^(?:▌|■|▶|●)\s*(?:Bài|Chủ\s+đề|CĐ|\d+\.)\s*.{3,110}', flags=re.IGNORECASE)
_COG_TAG_MAP = {
    'NB': 'NHAN_BIET',
    'NHẬN BIẾT': 'NHAN_BIET',
    'TH': 'THONG_HIEU',
    'THÔNG HIỂU': 'THONG_HIEU',
    'VD': 'VAN_DUNG',
    'VẬN DỤNG': 'VAN_DUNG',
    'VDC': 'VAN_DUNG_CAO',
    'VẬN DỤNG CAO': 'VAN_DUNG_CAO',
}
_CHOICE_SPLIT_RE = re.compile(r'(?:\n|\s{2,}|\t)\s*([A-D])\s*[\.\)\:]\s*')
_TF_STMT_RE = re.compile(r'(?:\n|\s{2,})\s*[a-d]\s*[\)\.]\s*')
_NUM_RE = re.compile(r'(?<![A-Za-z_])-?\d+(?:[\.,]\d+)?(?![A-Za-z_])')
_DIAGRAM_KW = (
    'hình vẽ',
    'hình bên',
    'hình dưới',
    'đồ thị',
    'bảng số liệu',
    'biểu đồ',
    'sơ đồ',
    'mạch điện',
    'thí nghiệm như hình',
)

_FORMULA_PATTERNS: list[tuple[str, str]] = [
    ('delta_u_first_law', r'ΔU|∆U|nội\s+năng'),
    ('heat_capacity_mc', r'nhiệt\s+dung\s+riêng|mc[Δ∆]?t|Q\s*=\s*mc'),
    ('latent_heat', r'nóng\s+chảy\s+riêng|hóa\s+hơi\s+riêng'),
    ('ideal_gas_pv_nrt', r'pV|nRT|khí\s+l[íý]\s+tưởng|đẳng\s+(?:nhiệt|tích|áp)'),
    ('kelvin_celsius', r'°C|oC|Kelvin|\bK\b'),
    ('magnetic_flux', r'từ\s+thông|cảm\s+ứng\s+từ|lực\s+từ|suất\s+điện\s+động'),
    ('nuclear_decay', r'chu\s+k[ìỳ]\s+bán\s+rã|phóng\s+xạ|độ\s+hụt\s+khối|MeV'),
    ('ester_hydrolysis', r'ester|este|xà\s+phòng\s+hóa|thủy\s+phân|lipid|chất\s+béo'),
    ('carbohydrate', r'glucose|glucozơ|fructose|sucrose|saccharose|tinh\s+bột|cellulose'),
    ('amine_amino_protein', r'amine|amin|amino\s+acid|peptide|protein|aniline'),
    ('polymer', r'polymer|polime|trùng\s+hợp|trùng\s+ngưng'),
    ('electrochemistry', r'pin\s+điện|điện\s+phân|anode|cathode|thế\s+điện\s+cực|ăn\s+mòn'),
    ('enthalpy_delta_h', r'Δr?H|enthalpy|tỏa\s+nhiệt|thu\s+nhiệt'),
    ('ph_titration', r'\bpH\b|chuẩn\s+độ|điện\s+li|cân\s+bằng'),
]

_PITFALL_RULES: list[tuple[str, tuple[str, ...]]] = [
    ('unit_celsius_kelvin', ('°c', 'kelvin', 'nhiệt độ tuyệt đối', 'đổi sang k')),
    ('unit_mass_g_kg', ('gam', 'kg', 'tấn', 'khối lượng')),
    ('unit_volume_L_mL', ('lít', 'ml', 'cm3', 'dm3', 'm3')),
    ('unit_pressure_atm_pa', ('atm', 'mmhg', 'pa', 'kpa', 'bar')),
    ('first_law_sign', ('nhận công', 'sinh công', 'thực hiện công', 'tỏa nhiệt', 'nhận nhiệt', 'nội năng')),
    ('magnetic_flux_angle', ('hợp với mặt phẳng', 'hợp với vectơ pháp tuyến', 'góc α', 'từ thông')),
    ('nuclear_units_mev', ('mev', '1 u', 'amu', 'độ hụt khối', 'chu kì bán rã')),
    ('hydrolysis_direction', ('thuận nghịch', 'một chiều', 'môi trường kiềm', 'môi trường axit', 'môi trường acid')),
    ('iupac_legacy_risk', ('glucozo', 'glucozơ', 'saccarozo', 'saccarozơ', 'ancol etylic', 'axit axetic', 'axit fomic', 'xenlulozơ')),
    ('electrochem_electrode', ('anode', 'cathode', 'anot', 'catot', 'điện phân', 'pin điện')),
    ('anti_silly_mistake', ('sai ngu', 'không đúng', 'phát biểu sai', 'ngoại trừ', 'không xảy ra', 'nhận định sai')),
    ('ph_bounds', ('ph =', 'giá trị ph', 'tính ph', 'môi trường base', 'môi trường acid')),
]

_VN_STOPWORDS = frozenset({
    'trong', 'của', 'cho', 'với', 'được', 'là', 'các', 'một', 'những', 'này', 'khi',
    'nào', 'bao', 'nhiêu', 'sau', 'đây', 'không', 'phải', 'bằng', 'trên', 'dưới',
    'theo', 'từ', 'đến', 'hãy', 'biết', 'rằng', 'như', 'câu', 'hỏi', 'phương',
    'án', 'đúng', 'sai', 'mệnh', 'đề', 'giá', 'trị', 'phát', 'biểu', 'chọn',
})


def init_schema(conn: sqlite3.Connection) -> None:
    conn.executescript(
        """
        PRAGMA journal_mode=WAL;
        PRAGMA foreign_keys=ON;

        CREATE TABLE IF NOT EXISTS source_files (
            file_id INTEGER PRIMARY KEY AUTOINCREMENT,
            rel_path TEXT NOT NULL UNIQUE,
            filename TEXT NOT NULL,
            sha256 TEXT NOT NULL UNIQUE,
            subject TEXT NOT NULL,
            size_bytes INTEGER NOT NULL,
            page_count INTEGER NOT NULL,
            text_chars INTEGER NOT NULL,
            avg_chars_per_page REAL NOT NULL,
            is_scanned INTEGER NOT NULL DEFAULT 0,
            imported_at TEXT NOT NULL
        );

        CREATE TABLE IF NOT EXISTS exam_sections (
            section_id INTEGER PRIMARY KEY AUTOINCREMENT,
            file_id INTEGER NOT NULL REFERENCES source_files(file_id) ON DELETE CASCADE,
            title TEXT NOT NULL,
            exam_part INTEGER NOT NULL DEFAULT 1,
            page_start INTEGER NOT NULL DEFAULT 1
        );

        CREATE TABLE IF NOT EXISTS raw_items (
            item_id INTEGER PRIMARY KEY AUTOINCREMENT,
            file_id INTEGER NOT NULL REFERENCES source_files(file_id) ON DELETE CASCADE,
            section_id INTEGER REFERENCES exam_sections(section_id) ON DELETE SET NULL,
            subject TEXT NOT NULL,
            grade TEXT NOT NULL,
            topic_id TEXT NOT NULL,
            topic_title_vi TEXT NOT NULL,
            exam_part INTEGER NOT NULL DEFAULT 1,
            question_no INTEGER,
            raw_stem TEXT NOT NULL,
            raw_choices_json TEXT NOT NULL,
            has_diagram INTEGER NOT NULL DEFAULT 0,
            content_sha256 TEXT NOT NULL UNIQUE,
            never_serve_verbatim INTEGER NOT NULL DEFAULT 1,
            created_at TEXT NOT NULL
        );

        CREATE TABLE IF NOT EXISTS distilled_templates (
            template_id TEXT PRIMARY KEY,
            source_item_id INTEGER REFERENCES raw_items(item_id) ON DELETE SET NULL,
            subject TEXT NOT NULL,
            grade TEXT NOT NULL,
            topic_id TEXT NOT NULL,
            topic_title_vi TEXT NOT NULL,
            exam_part INTEGER NOT NULL DEFAULT 1,
            skeleton_vi TEXT NOT NULL,
            concept_summary_vi TEXT NOT NULL,
            concept_keywords_json TEXT NOT NULL,
            formula_tokens_json TEXT NOT NULL,
            pitfall_tags_json TEXT NOT NULL,
            cognitive_hint TEXT NOT NULL,
            has_diagram INTEGER NOT NULL DEFAULT 0,
            source_kind TEXT NOT NULL DEFAULT 'hoa_ly_2027_pdf',
            never_serve_verbatim INTEGER NOT NULL DEFAULT 1,
            created_at TEXT NOT NULL
        );

        CREATE TABLE IF NOT EXISTS verified_fewshots (
            fewshot_id TEXT PRIMARY KEY,
            subject TEXT NOT NULL,
            grade TEXT NOT NULL,
            topic_id TEXT NOT NULL,
            exam_part INTEGER NOT NULL,
            q_format TEXT NOT NULL,
            source_origin TEXT NOT NULL,
            payload_json TEXT NOT NULL,
            sympy_verified INTEGER NOT NULL DEFAULT 0,
            science_verified INTEGER NOT NULL DEFAULT 0,
            latex_valid INTEGER NOT NULL DEFAULT 0,
            created_at TEXT NOT NULL
        );

        CREATE TABLE IF NOT EXISTS model_benchmark_runs (
            run_id INTEGER PRIMARY KEY AUTOINCREMENT,
            run_tag TEXT NOT NULL,
            model_tag TEXT NOT NULL,
            provider TEXT NOT NULL,
            eval_set_version TEXT NOT NULL,
            total_items INTEGER NOT NULL,
            first_pass_count INTEGER NOT NULL,
            final_pass_count INTEGER NOT NULL,
            sympy_pass_count INTEGER NOT NULL,
            science_pass_count INTEGER NOT NULL,
            latex_pass_count INTEGER NOT NULL,
            avg_latency_s REAL NOT NULL,
            error_breakdown_json TEXT NOT NULL,
            sample_outputs_json TEXT NOT NULL,
            created_at TEXT NOT NULL
        );

        CREATE TABLE IF NOT EXISTS formula_notes (
            note_id TEXT PRIMARY KEY,
            file_id INTEGER NOT NULL REFERENCES source_files(file_id) ON DELETE CASCADE,
            subject TEXT NOT NULL,
            grade TEXT NOT NULL,
            topic_id TEXT NOT NULL,
            heading TEXT NOT NULL,
            content_vi TEXT NOT NULL,
            formula_tokens_json TEXT NOT NULL,
            page_no INTEGER NOT NULL,
            never_serve_verbatim INTEGER NOT NULL DEFAULT 1,
            created_at TEXT NOT NULL
        );

        CREATE INDEX IF NOT EXISTS idx_raw_items_subj_topic ON raw_items(subject, grade, topic_id);
        CREATE INDEX IF NOT EXISTS idx_templates_subj_topic ON distilled_templates(subject, grade, topic_id, exam_part);
        CREATE INDEX IF NOT EXISTS idx_fewshots_subj_topic ON verified_fewshots(subject, grade, topic_id, exam_part);
        CREATE INDEX IF NOT EXISTS idx_formula_subj_topic ON formula_notes(subject, grade, topic_id);
        """
    )
    conn.commit()


def detect_subject_from_path(pdf_path: Path, root_dir: Path) -> str:
    rel_low = pdf_path.relative_to(root_dir).as_posix().lower()
    if rel_low.startswith('ly/') or 'vatli' in rel_low or 'vatly' in rel_low or 'vật lí' in rel_low or 'vật lý' in rel_low:
        return 'VAT_LY'
    if 'sai ngu' in rel_low or '500caulythuyet' in rel_low or 'congthuc_lythuyet' in rel_low:
        return 'VAT_LY'
    return 'HOA_HOC'


def _extract_formula_tokens(text: str) -> list[str]:
    hits: list[str] = []
    for tag, pattern in _FORMULA_PATTERNS:
        if re.search(pattern, text, flags=re.IGNORECASE):
            hits.append(tag)
    return hits


def _extract_pitfall_tags(text: str, filename_low: str) -> list[str]:
    low = text.lower()
    tags: list[str] = []
    if 'sai ngu' in filename_low:
        tags.append('anti_silly_mistake')
    for tag, kws in _PITFALL_RULES:
        if any(kw in low for kw in kws) and tag not in tags:
            tags.append(tag)
    return tags


def _extract_keywords(text: str, limit: int = 8) -> list[str]:
    words = re.findall(r'[a-zà-ỹ0-9_]+', text.lower())
    out: list[str] = []
    for w in words:
        if len(w) < 4 or w.isdigit() or w in _VN_STOPWORDS:
            continue
        if w not in out:
            out.append(w)
        if len(out) >= limit:
            break
    return out


def _detect_part_number(header: str, current_part: int) -> int:
    m = _PART_DETECT_RE.search(header)
    if not m:
        return current_part
    tok = m.group(1).upper()
    if tok in ('III', '3'):
        return 3
    if tok in ('II', '2'):
        return 2
    return 1


def _infer_cognitive_hint(stem: str, exam_part: int) -> str:
    if exam_part == 3 or len(stem) >= 240:
        return 'VAN_DUNG_CAO'
    if exam_part == 2 or len(stem) >= 120:
        return 'VAN_DUNG'
    return 'THONG_HIEU'


def _clean_whitespace(text: str) -> str:
    text = text.replace('\r\n', '\n').replace('\r', '\n').replace('\x00', '')
    lines = [re.sub(r'[ \t]+', ' ', ln).strip() for ln in text.split('\n')]
    return '\n'.join(ln for ln in lines if ln)


def _split_stem_and_choices(block: str, exam_part: int) -> tuple[str, list[str], int]:
    """Tách phần dẫn và phương án; nếu có 4 mệnh đề a) b) c) d) tự nhận là Phần II."""
    detected_part = exam_part
    if len(_TF_STMT_RE.findall(block)) >= 3:
        detected_part = 2
        parts = _TF_STMT_RE.split(block)
        stem = re.sub(r'\s+', ' ', parts[0]).strip()
        stmts = [re.sub(r'\s+', ' ', p).strip()[:180] for p in parts[1:5]]
        return stem, stmts, detected_part

    choice_matches = list(_CHOICE_SPLIT_RE.finditer(block))
    if len(choice_matches) >= 3:
        stem = re.sub(r'\s+', ' ', block[: choice_matches[0].start()]).strip()
        choices: list[str] = []
        for idx, m in enumerate(choice_matches[:4]):
            end_pos = choice_matches[idx + 1].start() if idx + 1 < len(choice_matches) else len(block)
            choices.append(re.sub(r'\s+', ' ', block[m.end() : end_pos]).strip()[:160])
        return stem, choices, 1

    # Fallback: single-line A. ... B. ... C. ... D. ...
    inline_m = re.search(r'\bA\.\s+.+\bB\.\s+.+\bC\.\s+.+\bD\.\s+', block)
    if inline_m:
        stem = re.sub(r'\s+', ' ', block[: inline_m.start()]).strip()
        return stem, [], 1

    return re.sub(r'\s+', ' ', block).strip(), [], detected_part


def _anonymize_skeleton(stem: str) -> str:
    masked = _NUM_RE.sub('<NUM>', stem)
    masked = re.sub(r'\s+', ' ', masked).strip()
    if len(masked) > 240:
        masked = masked[:237].rstrip() + '...'
    return masked


def import_vnhsge_jsonl_to_sqlite(conn: sqlite3.Connection, jsonl_path: Path) -> int:
    if not jsonl_path.is_file():
        return 0
    now_iso = datetime.now(timezone.utc).isoformat()
    rows: list[tuple[Any, ...]] = []
    with jsonl_path.open('r', encoding='utf-8') as f:
        for line in f:
            line = line.strip()
            if not line:
                continue
            try:
                doc = json.loads(line)
            except Exception:
                continue
            tid = str(doc.get('templateId') or '').strip()
            if not tid:
                continue
            rows.append((
                tid,
                None,
                str(doc.get('subject') or 'TOAN'),
                str(doc.get('grade') or '12'),
                str(doc.get('topic') or 'core'),
                str(doc.get('topicTitleVi') or doc.get('topic') or ''),
                int(doc.get('examPart') or 1),
                str(doc.get('structuralSkeletonVi') or '')[:260],
                str(doc.get('conceptSummaryVi') or '')[:320],
                json.dumps(doc.get('conceptKeywords') or [], ensure_ascii=False),
                json.dumps(doc.get('formulaTokens') or [], ensure_ascii=False),
                json.dumps(doc.get('pitfallTags') or [], ensure_ascii=False),
                str(doc.get('cognitiveHint') or 'THONG_HIEU'),
                1 if doc.get('hasDiagramInSource') else 0,
                'vnhsge_seed',
                1,
                now_iso,
            ))
    if rows:
        conn.executemany(
            """
            INSERT OR REPLACE INTO distilled_templates (
                template_id, source_item_id, subject, grade, topic_id, topic_title_vi,
                exam_part, skeleton_vi, concept_summary_vi, concept_keywords_json,
                formula_tokens_json, pitfall_tags_json, cognitive_hint, has_diagram,
                source_kind, never_serve_verbatim, created_at
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            rows,
        )
        conn.commit()
    return len(rows)


def scan_pdfs_to_sqlite(
    *,
    pdf_dir: Path = DEFAULT_PDF_DIR,
    sqlite_path: Path = DEFAULT_SQLITE_PATH,
    export_seed_jsonl: Path | None = DEFAULT_SEED_JSONL,
    import_vnhsge_jsonl: Path | None = None,
    sync_vnhsge_db: bool = False,
) -> dict[str, Any]:
    sqlite_path.parent.mkdir(parents=True, exist_ok=True)
    conn = sqlite3.connect(sqlite_path)
    init_schema(conn)
    now_iso = datetime.now(timezone.utc).isoformat()

    pdf_files = sorted(pdf_dir.rglob('*.pdf'))
    duplicates_skipped: list[dict[str, str]] = []
    scanned_files: list[dict[str, Any]] = []
    seen_file_sha: dict[str, str] = {}

    total_raw_items = 0
    total_templates = 0
    subj_counts: Counter[str] = Counter()
    topic_counts: Counter[str] = Counter()
    part_counts: Counter[int] = Counter()
    pitfall_counts: Counter[str] = Counter()
    staged_for_vnhsge: list[tuple[str, dict[str, Any]]] = []

    for pdf_path in pdf_files:
        raw_bytes = pdf_path.read_bytes()
        file_sha = hashlib.sha256(raw_bytes).hexdigest()
        rel_path = pdf_path.relative_to(pdf_dir).as_posix()
        if file_sha in seen_file_sha:
            duplicates_skipped.append({'skipped': rel_path, 'duplicateOf': seen_file_sha[file_sha]})
            continue
        seen_file_sha[file_sha] = rel_path

        subject = detect_subject_from_path(pdf_path, pdf_dir)
        reader = PdfReader(str(pdf_path))
        page_count = len(reader.pages)
        page_texts: list[str] = []
        for page in reader.pages:
            try:
                txt = page.extract_text() or ''
            except Exception:
                txt = ''
            page_texts.append(_clean_whitespace(txt))

        full_text = '\n'.join(page_texts)
        text_chars = len(full_text)
        avg_cpp = round(text_chars / max(1, page_count), 1)
        is_scanned = 1 if avg_cpp < 80.0 else 0

        cur = conn.execute(
            """
            INSERT INTO source_files (rel_path, filename, sha256, subject, size_bytes, page_count, text_chars, avg_chars_per_page, is_scanned, imported_at)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            ON CONFLICT(sha256) DO UPDATE SET
                rel_path=excluded.rel_path,
                page_count=excluded.page_count,
                text_chars=excluded.text_chars,
                avg_chars_per_page=excluded.avg_chars_per_page,
                is_scanned=excluded.is_scanned
            RETURNING file_id
            """,
            (rel_path, pdf_path.name, file_sha, subject, len(raw_bytes), page_count, text_chars, avg_cpp, is_scanned, now_iso),
        )
        file_id = int(cur.fetchone()[0])
        conn.execute('DELETE FROM exam_sections WHERE file_id = ?', (file_id,))

        file_items_added = 0
        file_notes_added = 0
        if not is_scanned:
            current_part = 1
            current_section_id: int | None = None
            filename_low = pdf_path.name.lower()
            conn.execute('DELETE FROM formula_notes WHERE file_id = ?', (file_id,))

            # Split text into line chunks to track sections, formula notes and page_start
            for page_idx, ptext in enumerate(page_texts, start=1):
                if not ptext:
                    continue
                p_lines = ptext.split('\n')
                for li, line in enumerate(p_lines):
                    if _SECTION_RE.match(line) and len(line) <= 95:
                        current_part = _detect_part_number(line, current_part)
                        scur = conn.execute(
                            'INSERT INTO exam_sections (file_id, title, exam_part, page_start) VALUES (?, ?, ?, ?)',
                            (file_id, line[:120], current_part, page_idx),
                        )
                        current_section_id = int(scur.lastrowid)
                    elif _FORMULA_HEADER_RE.match(line):
                        snippet = ' '.join(p_lines[li + 1 : li + 10]).strip()[:520]
                        if len(snippet) >= 40:
                            f_toks = _extract_formula_tokens(f'{line} {snippet}')
                            if f_toks or '=' in snippet or 'Δ' in snippet or '°C' in snippet:
                                n_grade, n_tid, _ = classify_grade_and_topic(subject, f'{line} {snippet}', '')
                                if '12' in filename_low:
                                    n_grade = '12'
                                n_sha = hashlib.sha256(f'{subject}|{line}|{snippet}'.encode('utf-8')).hexdigest()[:14]
                                conn.execute(
                                    """
                                    INSERT OR REPLACE INTO formula_notes (
                                        note_id, file_id, subject, grade, topic_id, heading,
                                        content_vi, formula_tokens_json, page_no, never_serve_verbatim, created_at
                                    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 1, ?)
                                    """,
                                    (
                                        f'fn_{subject.lower()}_{n_sha}',
                                        file_id,
                                        subject,
                                        n_grade,
                                        n_tid,
                                        line[:140],
                                        snippet,
                                        json.dumps(f_toks, ensure_ascii=False),
                                        page_idx,
                                        now_iso,
                                    ),
                                )
                                file_notes_added += 1

                # Extract questions on full document text per page boundary (keeps page locality + avoids cross-exam bleed)
                # Detect exam part headers appearing inline on this page
                q_matches = list(_QUESTION_START_RE.finditer(ptext))
                for idx, qm in enumerate(q_matches):
                    header_slice = ptext[max(0, qm.start() - 120) : qm.start()]
                    current_part = _detect_part_number(header_slice, current_part)
                    q_no = int(qm.group(1))
                    explicit_cog = re.sub(r'\s+', ' ', str(qm.group(2) or '').upper()).strip()
                    end_pos = q_matches[idx + 1].start() if idx + 1 < len(q_matches) else len(ptext)
                    q_block = ptext[qm.end() : end_pos].strip()
                    # Cut off trailing section header belonging to next part
                    next_sec = re.search(r'(?m)^(?:PHẦN\s*(?:I{1,3}|1|2|3)|ĐỀ\s+(?:SỐ|THI)|HƯỚNG\s+DẪN\s+GIẢI|ĐÁP\s+ÁN\b)', q_block, flags=re.IGNORECASE)
                    if next_sec and next_sec.start() > 20:
                        q_block = q_block[: next_sec.start()].strip()
                    if len(q_block) < 18:
                        continue

                    stem, choices, det_part = _split_stem_and_choices(q_block, current_part)
                    if len(stem) < 16 or len(stem) > 1500:
                        continue
                    # Skip answer-key dumps (e.g. "1A 2B 3C")
                    if re.match(r'^[\d\sA-D\.\,\-]+$', stem):
                        continue

                    content_sha = hashlib.sha256(f'{subject}|{stem.lower()}'.encode('utf-8')).hexdigest()
                    grade, topic_id, topic_title_vi = classify_grade_and_topic(subject, stem, '')
                    # All files in data_hoa_ly are grade 12 focused exam prep
                    if '12' in filename_low or 'tốt nghiệp' in filename_low or 'tn thpt' in filename_low:
                        grade = '12'
                    has_diag = 1 if any(dk in stem.lower() for dk in _DIAGRAM_KW) else 0
                    formula_tokens = _extract_formula_tokens(stem)
                    pitfall_tags = _extract_pitfall_tags(stem, filename_low)
                    keywords = _extract_keywords(stem, limit=8)
                    cog_hint = _COG_TAG_MAP.get(explicit_cog) or _infer_cognitive_hint(stem, det_part)
                    skeleton = _anonymize_skeleton(stem)

                    ins = conn.execute(
                        """
                        INSERT OR IGNORE INTO raw_items (
                            file_id, section_id, subject, grade, topic_id, topic_title_vi,
                            exam_part, question_no, raw_stem, raw_choices_json, has_diagram,
                            content_sha256, never_serve_verbatim, created_at
                        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 1, ?)
                        """,
                        (
                            file_id,
                            current_section_id,
                            subject,
                            grade,
                            topic_id,
                            topic_title_vi,
                            det_part,
                            q_no,
                            stem,
                            json.dumps(choices, ensure_ascii=False),
                            has_diag,
                            content_sha,
                            now_iso,
                        ),
                    )
                    if ins.rowcount == 0:
                        continue
                    item_id = int(ins.lastrowid)
                    total_raw_items += 1
                    file_items_added += 1

                    tpl_id = f'hl27_{subject.lower()}_{content_sha[:14]}'
                    concept_summary = (
                        f'Khung bài {topic_title_vi} (Lớp {grade}, Phần {det_part}) '
                        f'| Công thức/chủ điểm: {", ".join(formula_tokens[:4]) or "cơ bản"} '
                        f'| Bẫy: {", ".join(pitfall_tags[:3]) or "đọc kỹ đơn vị"}.'
                    )
                    conn.execute(
                        """
                        INSERT OR REPLACE INTO distilled_templates (
                            template_id, source_item_id, subject, grade, topic_id, topic_title_vi,
                            exam_part, skeleton_vi, concept_summary_vi, concept_keywords_json,
                            formula_tokens_json, pitfall_tags_json, cognitive_hint, has_diagram,
                            source_kind, never_serve_verbatim, created_at
                        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'hoa_ly_2027_pdf', 1, ?)
                        """,
                        (
                            tpl_id,
                            item_id,
                            subject,
                            grade,
                            topic_id,
                            topic_title_vi,
                            det_part,
                            skeleton,
                            concept_summary,
                            json.dumps(keywords, ensure_ascii=False),
                            json.dumps(formula_tokens, ensure_ascii=False),
                            json.dumps(pitfall_tags, ensure_ascii=False),
                            cog_hint,
                            has_diag,
                            now_iso,
                        ),
                    )
                    total_templates += 1
                    subj_counts[subject] += 1
                    topic_counts[f'{subject}:{topic_id}'] += 1
                    part_counts[det_part] += 1
                    for pt in pitfall_tags:
                        pitfall_counts[pt] += 1

                    staged_for_vnhsge.append(
                        (
                            tpl_id,
                            {
                                'templateId': tpl_id,
                                'subject': subject,
                                'grade': grade,
                                'topic': topic_id,
                                'topicTitleVi': topic_title_vi,
                                'split': 'hoa_ly_2027',
                                'sourceExamCode': pdf_path.stem[:48],
                                'sourceKind': 'hoa_ly_2027_pdf',
                                'examPart': det_part,
                                'sourceSha256': content_sha,
                                'structuralSkeletonVi': skeleton,
                                'conceptSummaryVi': concept_summary,
                                'conceptKeywords': keywords,
                                'formulaTokens': formula_tokens,
                                'pitfallTags': pitfall_tags,
                                'cognitiveHint': cog_hint,
                                'hasDiagramInSource': bool(has_diag),
                                'neverServeVerbatim': True,
                                'isReferenceOnly': True,
                                'ingestedAt': now_iso,
                            },
                        )
                    )

        scanned_files.append(
            {
                'relPath': rel_path,
                'subject': subject,
                'pages': page_count,
                'textChars': text_chars,
                'avgCharsPerPage': avg_cpp,
                'isScanned': bool(is_scanned),
                'itemsAdded': file_items_added,
                'formulaNotesAdded': file_notes_added,
            }
        )

    conn.commit()
    vnhsge_imported = 0
    if import_vnhsge_jsonl is not None:
        vnhsge_imported = import_vnhsge_jsonl_to_sqlite(conn, import_vnhsge_jsonl)
    db_totals = {
        'sourceFiles': conn.execute('SELECT COUNT(*) FROM source_files').fetchone()[0],
        'rawItems': conn.execute('SELECT COUNT(*) FROM raw_items').fetchone()[0],
        'formulaNotes': conn.execute('SELECT COUNT(*) FROM formula_notes').fetchone()[0],
        'distilledTemplates': conn.execute('SELECT COUNT(*) FROM distilled_templates').fetchone()[0],
        'verifiedFewshots': conn.execute('SELECT COUNT(*) FROM verified_fewshots').fetchone()[0],
    }
    conn.close()

    exported_path = ''
    if export_seed_jsonl is not None and staged_for_vnhsge:
        export_seed_jsonl.parent.mkdir(parents=True, exist_ok=True)
        with export_seed_jsonl.open('w', encoding='utf-8') as f:
            for _, doc in staged_for_vnhsge:
                f.write(json.dumps(doc, ensure_ascii=False) + '\n')
        exported_path = str(export_seed_jsonl)

    vnhsge_upserted = 0
    if sync_vnhsge_db and staged_for_vnhsge:
        from app.services.firestore_bank_store import FirestoreBankStore

        store, session = FirestoreBankStore.from_default_engine()
        try:
            vnhsge_upserted = store.batch_upsert('vnhsge_templates', staged_for_vnhsge)
        finally:
            session.close()

    return {
        'sqlitePath': str(sqlite_path),
        'exportedSeedJsonl': exported_path,
        'pdfFilesFound': len(pdf_files),
        'uniqueFilesProcessed': len(scanned_files),
        'duplicatesSkipped': duplicates_skipped,
        'scannedImagePdfs': [f['relPath'] for f in scanned_files if f['isScanned']],
        'newRawItems': total_raw_items,
        'newTemplates': total_templates,
        'vnhsgeJsonlImported': vnhsge_imported,
        'vnhsgeTemplatesUpserted': vnhsge_upserted,
        'dbTotals': db_totals,
        'bySubject': dict(subj_counts),
        'byExamPart': {str(k): v for k, v in sorted(part_counts.items())},
        'topTopics': dict(topic_counts.most_common(16)),
        'pitfallCounts': dict(pitfall_counts.most_common(12)),
        'files': scanned_files,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description='Scan data_hoa_ly PDFs into local SQLite exam bank.')
    parser.add_argument('--pdf-dir', type=Path, default=DEFAULT_PDF_DIR)
    parser.add_argument('--sqlite', type=Path, default=DEFAULT_SQLITE_PATH)
    parser.add_argument('--export-seed-jsonl', type=Path, default=DEFAULT_SEED_JSONL)
    parser.add_argument('--import-vnhsge-jsonl', type=Path, default=None)
    parser.add_argument('--sync-vnhsge-db', action='store_true')
    args = parser.parse_args()

    report = scan_pdfs_to_sqlite(
        pdf_dir=args.pdf_dir,
        sqlite_path=args.sqlite,
        export_seed_jsonl=args.export_seed_jsonl,
        import_vnhsge_jsonl=args.import_vnhsge_jsonl,
        sync_vnhsge_db=args.sync_vnhsge_db,
    )
    print(json.dumps(report, ensure_ascii=False, indent=2))
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
