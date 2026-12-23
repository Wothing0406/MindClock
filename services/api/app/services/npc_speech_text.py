"""Text handling shared by NPC speech and subtitle timing."""

from __future__ import annotations

from typing import Any


def synthesis_text_if_complete(reply: str, *, max_chars: int) -> str | None:
    """Use local speech rather than synthesize a clipped reply."""
    text = (reply or '').strip()
    return text if text and len(text) <= max_chars else None


def full_reply_lines(reply: str, *, max_chars: int = 44) -> list[str]:
    """Wrap the complete reply at word boundaries without dropping any words."""
    lines: list[str] = []
    current = ''
    for word in (reply or '').split():
        candidate = f'{current} {word}' if current else word
        if current and len(candidate) > max_chars:
            lines.append(current)
            current = word
        else:
            current = candidate
    if current:
        lines.append(current)
    return lines


def build_vietsub_segments(
    reply_text_vi: str,
    vietsub_lines: list[str],
    *,
    speech_rate: float = 1.0,
) -> list[dict[str, Any]]:
    """Estimate timings for the complete spoken reply, not a two-line preview."""
    rate = max(0.7, min(1.4, float(speech_rate or 1.0)))
    clean_lines = full_reply_lines(reply_text_vi)
    if not clean_lines:
        clean_lines = [str(line).strip() for line in (vietsub_lines or []) if str(line).strip()]

    segments: list[dict[str, Any]] = []
    cursor_ms = 0
    for idx, line_txt in enumerate(clean_lines):
        raw_dur = round((max(len(line_txt), 12) * 62.0) / rate)
        dur_ms = max(900, min(6500, raw_dur))
        segments.append({
            'index': idx,
            'textVi': line_txt,
            'startMs': cursor_ms,
            'endMs': cursor_ms + dur_ms,
        })
        cursor_ms += dur_ms
    return segments
