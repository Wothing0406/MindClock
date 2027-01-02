#!/usr/bin/env python3
"""Kiểm tra toàn vẹn hình ảnh tĩnh & quy chuẩn sơ đồ nghiêm ngặt (T221 / Rule 04).

Chạy:
    python scripts/verify_images.py
    python scripts/verify_images.py --json
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parent.parent

IMAGE_EXTENSIONS = {'.png', '.jpg', '.jpeg', '.webp', '.gif', '.svg', '.ico'}

MAGIC_SIGNATURES = {
    '.png': (b'\x89PNG\r\n\x1a\n',),
    '.jpg': (b'\xff\xd8\xff',),
    '.jpeg': (b'\xff\xd8\xff',),
    '.gif': (b'GIF87a', b'GIF89a'),
    '.ico': (b'\x00\x00\x01\x00', b'\x00\x00\x02\x00'),
}

STATIC_SCAN_DIRS = [
    ROOT / 'apps' / 'ios-pwa' / 'public',
    ROOT / 'assets' / 'verified',
    ROOT / 'app' / 'assets',
]

REQUIRED_TSX_MARKERS = {
    'subject_guard': 'function isDiagramAllowedForSubject(',
    'params_guard': 'function hasUsableDiagramParams(',
    'variation_table_aSign': 'data-a-sign=',
    'variation_table_rational': 'data-table-type="rational"',
    'harmonic_wave_phase': 'data-phase-rad=',
    'rlc_vector_diagram': 'data-diagram-kind="rlc_vector_diagram"',
    'dc_circuit': 'data-diagram-kind="dc_circuit"',
    'electrochem_unparen': 'parseElectrochemPairs',
    'frac_coeff_parser': 'parseCoeffValue',
    'three_phase_circuit': 'data-diagram-kind="three_phase_circuit"',
    'ph_scale_bar': 'data-diagram-kind="ph_scale_bar"',
}

REQUIRED_DART_MARKERS = {
    'subject_guard': 'isDiagramAllowedForSubject(',
    'variation_table_aSign': "params['adSign'] ?? params['aSign']",
    'variation_table_rational': "params['tableType'] == 'rational'",
    'harmonic_wave_phase': "params['phaseRad']",
    'rlc_vector_diagram': "case 'rlc_vector_diagram':",
    'dc_circuit': "case 'dc_circuit':",
    'electrochem_unparen': '_parseElectrochemPairs',
    'frac_coeff_parser': '_parseCoeffValue',
    'wave_circuit_real_rlc': "case 'wave_circuit':",
}

BANNED_ARIA_TERMS = ('LaTeX', 'JSON', 'LLM', 'RAG', 'Prompt', 'Token', 'Mock', 'Fallback', 'Schema')


def _validate_image_file(path: Path) -> tuple[bool, str]:
    try:
        data = path.read_bytes()
    except OSError as exc:
        return False, f'Không đọc được file: {exc}'
    if len(data) == 0:
        return False, 'File rỗng (0 byte)'
    ext = path.suffix.lower()
    if ext == '.svg':
        text = data.decode('utf-8', errors='replace')
        if '<svg' not in text.lower() or '</svg>' not in text.lower():
            return False, 'SVG không hợp lệ (thiếu thẻ <svg>...</svg>)'
        return True, 'SVG OK'
    if ext == '.webp':
        if len(data) >= 12 and data[:4] == b'RIFF' and data[8:12] == b'WEBP':
            return True, 'WEBP OK'
        return False, 'WEBP sai magic bytes'
    sigs = MAGIC_SIGNATURES.get(ext)
    if sigs and not any(data.startswith(sig) for sig in sigs):
        return False, f'{ext.upper()} sai magic bytes'
    return True, f'{ext.upper().lstrip(".")} OK'


def scan_static_assets() -> tuple[int, list[dict[str, Any]]]:
    ok_count = 0
    broken: list[dict[str, Any]] = []
    for scan_dir in STATIC_SCAN_DIRS:
        if not scan_dir.exists():
            continue
        for path in sorted(scan_dir.rglob('*')):
            if not path.is_file() or path.suffix.lower() not in IMAGE_EXTENSIONS:
                continue
            valid, reason = _validate_image_file(path)
            if valid:
                ok_count += 1
            else:
                broken.append({
                    'path': str(path.relative_to(ROOT)).replace('\\', '/'),
                    'reason': reason,
                })
    return ok_count, broken


def scan_local_img_refs() -> tuple[int, list[dict[str, Any]]]:
    src_dir = ROOT / 'apps' / 'ios-pwa' / 'src'
    pub_dir = ROOT / 'apps' / 'ios-pwa' / 'public'
    if not src_dir.exists():
        return 0, []
    ok_count = 0
    broken: list[dict[str, Any]] = []
    img_pat = re.compile(r'<img\b[^>]*\bsrc=["\'](/[^"\']+)["\'][^>]*>', re.IGNORECASE)
    for fpath in sorted(src_dir.rglob('*.tsx')):
        if '__tests__' in fpath.parts:
            continue
        content = fpath.read_text(encoding='utf-8', errors='replace')
        for m in img_pat.finditer(content):
            rel_url = m.group(1).split('?')[0].lstrip('/')
            if not rel_url or rel_url.startswith('api/') or rel_url.startswith('v1/'):
                continue
            disk_path = pub_dir / rel_url
            if disk_path.exists() and disk_path.stat().st_size > 0:
                ok_count += 1
            else:
                broken.append({
                    'file': str(fpath.relative_to(ROOT)).replace('\\', '/'),
                    'src': f'/{rel_url}',
                    'reason': 'Đường dẫn ảnh tĩnh nội bộ không tồn tại',
                })
    return ok_count, broken


def check_client_diagram_contracts() -> tuple[int, list[dict[str, Any]], list[dict[str, Any]]]:
    ok_count = 0
    missing: list[dict[str, Any]] = []
    violations: list[dict[str, Any]] = []

    tsx_path = ROOT / 'apps' / 'ios-pwa' / 'src' / 'components' / 'QuestionDiagramCard.tsx'
    if not tsx_path.exists():
        missing.append({'file': str(tsx_path), 'reason': 'Thiếu QuestionDiagramCard.tsx'})
    else:
        tsx = tsx_path.read_text(encoding='utf-8', errors='replace')
        for key, marker in REQUIRED_TSX_MARKERS.items():
            if marker in tsx:
                ok_count += 1
            else:
                missing.append({'file': 'QuestionDiagramCard.tsx', 'check': key, 'marker': marker})
        for m in re.finditer(r'aria-label="([^"]+)"', tsx):
            lbl = m.group(1)
            for term in BANNED_ARIA_TERMS:
                if term.lower() in lbl.lower():
                    violations.append({
                        'file': 'QuestionDiagramCard.tsx',
                        'aria_label': lbl,
                        'banned_term': term,
                    })

    dart_widget = ROOT / 'app' / 'lib' / 'ui' / 'core' / 'widgets' / 'question_diagram_card.dart'
    if not dart_widget.exists():
        missing.append({'file': str(dart_widget), 'reason': 'Thiếu question_diagram_card.dart'})
    else:
        dart = dart_widget.read_text(encoding='utf-8', errors='replace')
        for key, marker in REQUIRED_DART_MARKERS.items():
            if marker in dart:
                ok_count += 1
            else:
                missing.append({'file': 'question_diagram_card.dart', 'check': key, 'marker': marker})

    bank_path = ROOT / 'app' / 'lib' / 'domain' / 'services' / 'diagnostic_question_bank.dart'
    if not bank_path.exists():
        missing.append({'file': str(bank_path), 'reason': 'Thiếu diagnostic_question_bank.dart'})
    else:
        bank = bank_path.read_text(encoding='utf-8', errors='replace')
        for key, marker in {
            'bank_subject_guard': 'isDiagramAllowedForSubject(',
            'bank_frac_parser': '_parseCoeffValue(',
            'bank_phase_parser': '_parsePhaseRadians(',
            'bank_electrochem_parser': '_parseElectrochemPairs(',
            'bank_rlc_vector': "'rlc_vector_diagram'",
            'bank_dc_circuit': "'dc_circuit'",
        }.items():
            if marker in bank:
                ok_count += 1
            else:
                missing.append({'file': 'diagnostic_question_bank.dart', 'check': key, 'marker': marker})

    return ok_count, missing, violations


def main() -> int:
    parser = argparse.ArgumentParser(description='Verify static images & strict diagram rules.')
    parser.add_argument('--json', action='store_true', help='Output JSON report')
    args = parser.parse_args()

    asset_ok, asset_broken = scan_static_assets()
    ref_ok, ref_broken = scan_local_img_refs()
    contract_ok, missing, violations = check_client_diagram_contracts()

    total_ok = asset_ok + ref_ok + contract_ok
    total_broken = len(asset_broken) + len(ref_broken)
    total_missing = len(missing)
    total_violations = len(violations)

    report = {
        'ok': total_ok,
        'broken': total_broken,
        'missing_when_required': total_missing,
        'subject_or_copy_violations': total_violations,
        'details': {
            'static_assets_ok': asset_ok,
            'local_refs_ok': ref_ok,
            'diagram_contracts_ok': contract_ok,
            'broken_assets': asset_broken,
            'broken_refs': ref_broken,
            'missing_contracts': missing,
            'violations': violations,
        },
    }

    if args.json:
        print(json.dumps(report, ensure_ascii=False, indent=2))
    else:
        print(
            f'OK={total_ok} BROKEN={total_broken} '
            f'MISSING_WHEN_REQUIRED={total_missing} VIOLATIONS={total_violations}'
        )
        print(
            f'  - Static assets OK: {asset_ok} | Broken: {len(asset_broken)}'
        )
        print(
            f'  - Local <img> refs OK: {ref_ok} | Broken: {len(ref_broken)}'
        )
        print(
            f'  - Diagram strict contracts OK: {contract_ok} | Missing: {total_missing} | Violations: {total_violations}'
        )
        for item in asset_broken + ref_broken:
            print(f'  [BROKEN] {item}')
        for item in missing:
            print(f'  [MISSING] {item}')
        for item in violations:
            print(f'  [VIOLATION] {item}')

    return 0 if (total_broken == 0 and total_missing == 0 and total_violations == 0) else 1


if __name__ == '__main__':
    sys.exit(main())
