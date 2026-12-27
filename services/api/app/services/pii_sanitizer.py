"""PII Sanitizer before outbound LLM calls (F3 — Luật Bảo vệ DLCN 91/2025/QH15).

Che/ẩn danh thông tin định danh cá nhân (email, số điện thoại Việt Nam, số CCCD/CMND,
URL chứa token, và tùy chọn tên thật/biệt danh đã biết) trước khi gửi nội dung lên Gemini API.
Không log dữ liệu thô chưa ẩn danh.
"""

from __future__ import annotations

import re
from typing import Any

_EMAIL_RE = re.compile(r'\b[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}\b')
# Số điện thoại Việt Nam phổ biến (03/05/07/08/09 + 8 chữ số, hoặc +84...)
_VN_PHONE_RE = re.compile(r'(?<!\d)(?:\+84|0)(?:3|5|7|8|9)\d{8}(?!\d)')
# CCCD (12 chữ số) hoặc CMND cũ (9 chữ số đứng độc lập với từ khóa)
_CCCD_RE = re.compile(r'(?<!\d)\d{12}(?!\d)')
_LABELED_ID_RE = re.compile(r'(?i)(cccd|cmnd|căn cước|chứng minh)\s*[:#-]?\s*\d{9,12}')
_AUTH_TOKEN_RE = re.compile(r'(?i)(bearer\s+[A-Za-z0-9._\-+/=]{16,}|AIza[0-9A-Za-z_\-]{25,}|sk-[A-Za-z0-9_\-]{20,})')


def sanitize_text_for_llm(
    text: str,
    *,
    known_names: list[str] | tuple[str, ...] | None = None,
) -> dict[str, Any]:
    """Ẩn danh PII trong chuỗi trước khi gửi ra ngoài tới LLM.

    Trả về `{sanitizedText, redactedCount, redactedTypes}`.
    """
    raw = str(text or '')
    if not raw:
        return {'sanitizedText': '', 'redactedCount': 0, 'redactedTypes': []}

    out = raw
    counts: dict[str, int] = {}

    def _sub(pattern: re.Pattern[str], replacement: str, kind: str) -> None:
        nonlocal out
        out, n = pattern.subn(replacement, out)
        if n > 0:
            counts[kind] = counts.get(kind, 0) + n

    _sub(_AUTH_TOKEN_RE, '[SECRET_REDACTED]', 'secret_token')
    _sub(_EMAIL_RE, '[EMAIL_REDACTED]', 'email')
    _sub(_VN_PHONE_RE, '[PHONE_REDACTED]', 'phone')
    _sub(_LABELED_ID_RE, r'\1 [ID_REDACTED]', 'national_id')
    _sub(_CCCD_RE, '[ID_REDACTED]', 'national_id')

    for name in (known_names or ()):
        clean = str(name or '').strip()
        if len(clean) >= 3:
            pat = re.compile(re.escape(clean), re.IGNORECASE)
            _sub(pat, '[STUDENT]', 'name')

    total = sum(counts.values())
    return {
        'sanitizedText': out,
        'redactedCount': total,
        'redactedTypes': sorted(counts.keys()),
    }
