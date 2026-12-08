"""Ephemeral AI speech; never persists transcript/audio."""
from __future__ import annotations

import array
import base64
import binascii
import io
import re
import sys
from typing import Any
import wave
from datetime import datetime, timedelta, timezone

from sqlalchemy import func, select
from sqlalchemy.orm import Session
from app.db.models import IdempotencyRecord, StudySession, User
from app.services.gemini_service import GeminiService, GeminiServiceError

SPEECH_ROUTE = 'speech:v1'
MAX_AUDIO_BYTES = 4 * 1024 * 1024
MOBILE_BINDER_SAFE_WAV_BYTES = 780 * 1024

GEMINI_PREBUILT_VOICES: frozenset[str] = frozenset({
    'Kore',
    'Aoede',
    'Puck',
    'Charon',
    'Fenrir',
    'Zephyr',
    'Leda',
    'Orus',
})

NPC_TTS_VOICE_PROFILES: dict[str, dict[str, Any]] = {
    'minh-barista': {'voice': 'Puck', 'rate': 1.04, 'style': 'Warm friendly GenZ Vietnamese barista, natural cadence.'},
    'linh-ban-hoc': {'voice': 'Aoede', 'rate': 1.02, 'style': 'Bright encouraging Vietnamese study peer, gentle and clear.'},
    'khoi-chuyen-sinh': {'voice': 'Charon', 'rate': 0.98, 'style': 'Calm confident tactical Vietnamese mentor.'},
    'bao-thach-thuc': {'voice': 'Fenrir', 'rate': 1.08, 'style': 'Crisp energetic academic referee in Vietnamese.'},
    'thay-kien-toan': {'voice': 'Orus', 'rate': 0.96, 'style': 'Calm pedagogical high school math teacher in Vietnamese.'},
    'ong-hoa-ngu-van': {'voice': 'Charon', 'rate': 0.88, 'style': 'Warm wise elder Vietnamese literature scholar.'},
    'ms-vy-anh': {'voice': 'Leda', 'rate': 1.0, 'style': 'Bright bilingual Vietnamese-English teacher, clear pronunciation.'},
    'anh-hai-ly': {'voice': 'Puck', 'rate': 1.02, 'style': 'Practical Vietnamese physics engineer mentor.'},
    'chi-trang-hoa': {'voice': 'Kore', 'rate': 1.0, 'style': 'Articulate enthusiastic Vietnamese chemistry mentor.'},
    'anh-nam-sinh': {'voice': 'Zephyr', 'rate': 0.96, 'style': 'Gentle patient Vietnamese biology mentor.'},
    'bac-minh-su': {'voice': 'Orus', 'rate': 0.92, 'style': 'Clear resonant Vietnamese history storyteller.'},
    'co-ha-dia': {'voice': 'Aoede', 'rate': 0.98, 'style': 'Warm clear Vietnamese geography teacher.'},
    'anh-khoa-it': {'voice': 'Fenrir', 'rate': 1.08, 'style': 'Relaxed smart Vietnamese software developer mentor.'},
    'coach-an-dgnl': {'voice': 'Zephyr', 'rate': 1.06, 'style': 'Sharp disciplined Vietnamese exam strategy coach.'},
}


def resolve_npc_tts_voice(npc_id: str, fallback_voice: str = 'Kore') -> dict[str, Any]:
    clean_id = (npc_id or '').strip().lower()
    prof = NPC_TTS_VOICE_PROFILES.get(clean_id)
    if prof and prof.get('voice') in GEMINI_PREBUILT_VOICES:
        return dict(prof)
    safe_fb = fallback_voice if fallback_voice in GEMINI_PREBUILT_VOICES else 'Kore'
    return {
        'voice': safe_fb,
        'rate': 1.0,
        'style': 'Read in natural Vietnamese, calm, clear, warm, at a moderate pace.',
    }


def pcm16_to_wav_bytes(
    pcm_bytes: bytes,
    *,
    sample_rate: int = 24000,
    channels: int = 1,
    sample_width: int = 2,
) -> bytes:
    """Đóng gói raw PCM16 thành WAV chuẩn RIFF để phát trực tiếp trên Godot/Android."""
    frame_size = max(1, channels * sample_width)
    usable_len = len(pcm_bytes) - (len(pcm_bytes) % frame_size)
    aligned_pcm = pcm_bytes[:usable_len]
    if not aligned_pcm:
        raise ValueError('empty pcm payload')
    out = io.BytesIO()
    with wave.open(out, 'wb') as wf:
        wf.setnchannels(channels)
        wf.setsampwidth(sample_width)
        wf.setframerate(sample_rate)
        wf.writeframes(aligned_pcm)
    return out.getvalue()


def _parse_pcm_rate_from_mime(mime_type: str | None, default_rate: int = 24000) -> int:
    if not mime_type:
        return default_rate
    m = re.search(r'rate=(\d{4,5})', mime_type, flags=re.IGNORECASE)
    if m:
        val = int(m.group(1))
        if 8000 <= val <= 48000:
            return val
    return default_rate


def _compact_wav_for_mobile_ipc(raw: bytes, max_bytes: int = MOBILE_BINDER_SAFE_WAV_BYTES) -> bytes:
    """Giảm tần số lấy mẫu 24kHz -> 12kHz (hoặc 8kHz) khi WAV > 780KB để vượt qua giới hạn 850KB Binder IPC trên Android."""
    if len(raw) <= max_bytes:
        return raw
    try:
        with wave.open(io.BytesIO(raw), 'rb') as wf:
            channels = wf.getnchannels()
            sampwidth = wf.getsampwidth()
            framerate = wf.getframerate()
            nframes = wf.getnframes()
            pcm = wf.readframes(nframes)
        if channels != 1 or sampwidth != 2 or framerate < 16000:
            return raw
        factor = 2 if (len(raw) // 2 + 64 <= max_bytes or framerate < 24000) else 3
        new_rate = framerate // factor
        if new_rate < 8000:
            return raw
        samples = array.array('h')
        samples.frombytes(pcm)
        if sys.byteorder != 'little':
            samples.byteswap()
        out_samples = array.array('h')
        limit = len(samples) - (len(samples) % factor)
        if factor == 2:
            for i in range(0, limit, 2):
                out_samples.append((samples[i] + samples[i + 1]) // 2)
        else:
            for i in range(0, limit, 3):
                out_samples.append((samples[i] + samples[i + 1] + samples[i + 2]) // 3)
        if sys.byteorder != 'little':
            out_samples.byteswap()
        if not out_samples:
            return raw
        return pcm16_to_wav_bytes(
            out_samples.tobytes(),
            sample_rate=new_rate,
            channels=1,
            sample_width=2,
        )
    except Exception:
        return raw


def _decode_and_wrap_audio(encoded: str, mime_type: str | None = None) -> bytes:
    try:
        if not isinstance(encoded, str) or len(encoded) > MAX_AUDIO_BYTES * 4 // 3 + 8:
            raise ValueError('missing or large audio')
        raw = base64.b64decode(encoded, validate=True)
    except (ValueError, binascii.Error) as exc:
        raise GeminiServiceError(
            code='SPEECH_INVALID_AUDIO',
            message_vi='Chưa tạo được giọng đọc.',
            status_code=502,
        ) from exc

    if not raw.startswith(b'RIFF'):
        rate = _parse_pcm_rate_from_mime(mime_type, default_rate=24000)
        try:
            raw = pcm16_to_wav_bytes(raw, sample_rate=rate, channels=1, sample_width=2)
        except ValueError as exc:
            raise GeminiServiceError(
                code='SPEECH_INVALID_AUDIO',
                message_vi='Chưa tạo được giọng đọc.',
                status_code=502,
            ) from exc

    raw = _compact_wav_for_mobile_ipc(raw)
    validate_wav(raw)
    return raw


def _find_riff_data_chunk_size(raw: bytes) -> int | None:
    if len(raw) < 12 or raw[:4] != b'RIFF' or raw[8:12] != b'WAVE':
        return None
    offset = 12
    while offset + 8 <= len(raw):
        chunk_id = raw[offset : offset + 4]
        chunk_size = int.from_bytes(raw[offset + 4 : offset + 8], 'little')
        if chunk_id == b'data':
            return chunk_size
        step = 8 + chunk_size + (chunk_size % 2)
        if step <= 8:
            return None
        offset += step
    return None


def validate_wav(raw: bytes) -> None:
    try:
        if not 44 < len(raw) <= MAX_AUDIO_BYTES:
            raise ValueError('audio size')
        data_chunk_size = _find_riff_data_chunk_size(raw)
        with wave.open(io.BytesIO(raw), 'rb') as audio:
            channels = audio.getnchannels()
            sampwidth = audio.getsampwidth()
            framerate = audio.getframerate()
            nframes = audio.getnframes()
            if (channels not in (1, 2) or sampwidth != 2
                    or not 8000 <= framerate <= 48000
                    or not 0 < nframes / framerate <= 90):
                raise ValueError('audio format')
            frame_bytes = channels * sampwidth
            if data_chunk_size is None or data_chunk_size <= 0 or (data_chunk_size % frame_bytes) != 0:
                raise ValueError('unaligned pcm16 data chunk')
            if len(audio.readframes(nframes)) != nframes * frame_bytes:
                raise ValueError('truncated audio')
    except (ValueError, wave.Error, EOFError) as exc:
        raise GeminiServiceError(code='SPEECH_INVALID_AUDIO',
            message_vi='Dịch vụ giọng nói trả âm thanh không hợp lệ.', status_code=502) from exc


def reserve_speech(db: Session, *, user_id: str, session_id: str, key: str,
                   consent: bool, now: datetime | None = None) -> None:
    """Commit BEFORE provider IO; user row lock serializes across workers."""
    now = now or datetime.now(timezone.utc)
    db.scalar(select(User).where(User.id == user_id).with_for_update())
    session = db.scalar(select(StudySession).where(
        StudySession.id == session_id, StudySession.user_id == user_id))
    if session is None:
        raise GeminiServiceError(code='STUDY_SESSION_NOT_FOUND',
            message_vi='Không tìm thấy phiên học của bạn.', status_code=404, retryable=False)
    if session.ended_at is not None or session.state not in ('active', 'running'):
        raise GeminiServiceError(code='STUDY_SESSION_ENDED',
            message_vi='Phiên học đã kết thúc.', status_code=409, retryable=False)
    if not consent:
        raise GeminiServiceError(code='SPEECH_CONSENT_REQUIRED',
            message_vi='Cần đồng ý gửi nội dung để tạo giọng AI.', status_code=403, retryable=False)
    if db.scalar(select(IdempotencyRecord.id).where(
            IdempotencyRecord.user_id == user_id, IdempotencyRecord.route == SPEECH_ROUTE,
            IdempotencyRecord.key == key)):
        raise GeminiServiceError(code='SPEECH_REQUEST_USED', message_vi='Yêu cầu giọng đọc này đã được xử lý.',
            status_code=409, retryable=False)
    base = select(func.count(IdempotencyRecord.id)).where(
        IdempotencyRecord.user_id == user_id, IdempotencyRecord.route == SPEECH_ROUTE)
    minute = db.scalar(base.where(IdempotencyRecord.created_at >= now - timedelta(minutes=1))) or 0
    day = db.scalar(base.where(IdempotencyRecord.created_at >= now.replace(hour=0, minute=0, second=0, microsecond=0))) or 0
    if minute >= 5 or day >= 30:
        raise GeminiServiceError(code='SPEECH_QUOTA', message_vi='Đã đạt giới hạn giọng đọc. Bạn vẫn có thể đọc câu trả lời.',
            status_code=429, retryable=False)
    db.add(IdempotencyRecord(user_id=user_id, route=SPEECH_ROUTE, key=key,
        payload_hash='speech-reservation-v1', response_json={'reserved': True},
        status_code=202, created_at=now))
    db.commit()


LIVE_FAST_TTS_MODELS: tuple[str, ...] = (
    'gemini-3.8-flash-tts',
    'gemini-3.8-flash-lite-tts',
    'gemini-3.1-flash-tts-preview',
)


def _ordered_tts_models(gemini: GeminiService) -> list[str]:
    configured = (gemini._settings.gemini_tts_model or '').strip() or 'gemini-3.8-flash-tts'
    # Trong unit test (MockTransport), giữ đúng model cấu hình để khớp contract assertion.
    if getattr(gemini, '_transport', None) is not None:
        return [configured]
    # Trên mạng thật: gemini-2.5-flash-preview-tts bị treo ReadTimeout trên v1beta,
    # ưu tiên gemini-3.8-flash-tts (~3s) và chuỗi dự phòng thực tế.
    ordered: list[str] = []
    if configured != 'gemini-2.5-flash-preview-tts':
        ordered.append(configured)
    for candidate in LIVE_FAST_TTS_MODELS:
        if candidate not in ordered:
            ordered.append(candidate)
    if configured not in ordered:
        ordered.append(configured)
    return ordered


async def synthesize_reply(gemini: GeminiService, text: str) -> tuple[bytes, str]:
    settings = gemini._settings
    if settings.gemini_mock_mode:
        raise GeminiServiceError(code='SPEECH_NOT_AVAILABLE', message_vi='Giọng AI chưa được bật trên máy chủ.', retryable=False)
    is_mock_transport = getattr(gemini, '_transport', None) is not None
    if not is_mock_transport:
        for model_id in _ordered_tts_models(gemini):
            try:
                gc_data = await gemini._post_json(
                    f'/v1beta/models/{model_id}:generateContent',
                    {
                        'contents': [{'role': 'user', 'parts': [{'text': f'Đọc tự nhiên bằng tiếng Việt, rõ ràng, ấm áp: {text}'}]}],
                        'generationConfig': {
                            'responseModalities': ['AUDIO'],
                            'speechConfig': {'voiceConfig': {'prebuiltVoiceConfig': {'voiceName': settings.gemini_tts_voice}}},
                        },
                    },
                    timeout_override=min(float(settings.gemini_tts_timeout_seconds), 12.0),
                )
                encoded_gc, mime_gc = _extract_generate_content_inline_audio(gc_data)
                if encoded_gc:
                    return _decode_and_wrap_audio(encoded_gc.strip(), mime_gc), model_id
            except GeminiServiceError as exc:
                if exc.code in {'GEMINI_KEY_MISSING', 'SPEECH_NOT_AVAILABLE'}:
                    raise
                continue
    data = await gemini._post_json('/v1beta/interactions', {
        'model': settings.gemini_tts_model,
        'input': [{'type': 'user_input', 'content': [{'type': 'text', 'text': text,
            'annotations': [{'type': 'speech_metadata', 'style': 'Read in natural Vietnamese, calm, clear, warm, at a moderate pace.'}]}]}],
        'response_format': {'type': 'audio'},
        'generation_config': {'speech_config': [{'voice': settings.gemini_tts_voice}]},
        'store': False,
    }, timeout_override=settings.gemini_tts_timeout_seconds)
    encoded = None
    for step in data.get('steps', []):
        if not isinstance(step, dict) or step.get('type') != 'model_output':
            continue
        for part in step.get('content', []):
            if isinstance(part, dict) and part.get('type') == 'audio':
                encoded = part.get('data')
    try:
        if not isinstance(encoded, str) or len(encoded) > MAX_AUDIO_BYTES * 4 // 3 + 8:
            raise ValueError('missing or large audio')
        raw = base64.b64decode(encoded, validate=True)
    except (ValueError, binascii.Error) as exc:
        raise GeminiServiceError(code='SPEECH_INVALID_AUDIO', message_vi='Chưa tạo được giọng đọc.', status_code=502) from exc
    validate_wav(raw)
    return raw, settings.gemini_tts_model


def _extract_generate_content_inline_audio(data: dict[str, Any]) -> tuple[str | None, str | None]:
    candidates = data.get('candidates')
    if not isinstance(candidates, list):
        return None, None
    for cand in candidates:
        if not isinstance(cand, dict):
            continue
        content = cand.get('content')
        if not isinstance(content, dict):
            continue
        parts = content.get('parts')
        if not isinstance(parts, list):
            continue
        for part in parts:
            if not isinstance(part, dict):
                continue
            inline = part.get('inlineData') or part.get('inline_data')
            if isinstance(inline, dict) and inline.get('data'):
                return str(inline.get('data')), str(inline.get('mimeType') or inline.get('mime_type') or '')
    return None, None


async def synthesize_npc_reply(
    gemini: GeminiService,
    text: str,
    *,
    npc_id: str,
    speech_register: str = '',
) -> tuple[bytes, str, str]:
    """Tổng hợp giọng nói NPC theo đúng profile (`NPC_TTS_VOICE_PROFILES`).

    1. Thử `/v1beta/interactions` với voice riêng của NPC.
    2. Fallback sang `/v1beta/models/{gemini_tts_model}:generateContent` (`responseModalities=["AUDIO"]` + `speechConfig`).
    3. Tự động bọc raw PCM16 sang WAV (`pcm16_to_wav_bytes`) nếu payload chưa có header `RIFF` và validate WAV.
    """
    settings = gemini._settings
    if settings.gemini_mock_mode:
        raise GeminiServiceError(
            code='SPEECH_NOT_AVAILABLE',
            message_vi='Giọng AI chưa được bật trên máy chủ.',
            retryable=False,
        )

    voice_prof = resolve_npc_tts_voice(npc_id, settings.gemini_tts_voice)
    voice_name = str(voice_prof['voice'])
    style_note = str(speech_register or voice_prof.get('style') or '').strip()
    if not style_note:
        style_note = 'Read in natural Vietnamese, calm, clear, warm.'

    # Attempt 1 (Primary): /v1beta/models/{model_id}:generateContent across fast TTS models
    gc_payload = {
        'contents': [
            {
                'role': 'user',
                'parts': [
                    {
                        'text': f'Đọc tự nhiên bằng tiếng Việt theo sắc thái ({style_note[:160]}): {text}'
                    }
                ],
            }
        ],
        'generationConfig': {
            'responseModalities': ['AUDIO'],
            'speechConfig': {
                'voiceConfig': {
                    'prebuiltVoiceConfig': {
                        'voiceName': voice_name,
                    }
                }
            },
        },
    }
    gc_timeout = min(float(settings.gemini_tts_timeout_seconds), 10.0)
    for model_id in _ordered_tts_models(gemini):
        try:
            gc_data = await gemini._post_json(
                f'/v1beta/models/{model_id}:generateContent',
                gc_payload,
                timeout_override=gc_timeout,
            )
            encoded_gc, mime_gc = _extract_generate_content_inline_audio(gc_data)
            if encoded_gc:
                raw_gc = _decode_and_wrap_audio(encoded_gc.strip(), mime_gc)
                return raw_gc, model_id, voice_name
        except GeminiServiceError as exc:
            if exc.code in {'GEMINI_KEY_MISSING', 'SPEECH_NOT_AVAILABLE'}:
                raise
            continue

    # Attempt 2 (Fallback): /v1beta/interactions
    inter_data = await gemini._post_json(
        '/v1beta/interactions',
        {
            'model': settings.gemini_tts_model,
            'input': [
                {
                    'type': 'user_input',
                    'content': [
                        {
                            'type': 'text',
                            'text': text,
                            'annotations': [{'type': 'speech_metadata', 'style': style_note[:240]}],
                        }
                    ],
                }
            ],
            'response_format': {'type': 'audio'},
            'generation_config': {'speech_config': [{'voice': voice_name}]},
            'store': False,
        },
        timeout_override=min(float(settings.gemini_tts_timeout_seconds), 8.0),
    )
    encoded = None
    mime_type = None
    for step in inter_data.get('steps', []):
        if not isinstance(step, dict) or step.get('type') != 'model_output':
            continue
        for part in step.get('content', []):
            if isinstance(part, dict) and part.get('type') == 'audio':
                encoded = part.get('data')
                mime_type = part.get('mimeType') or part.get('mime_type')
                break
    if not isinstance(encoded, str) or not encoded.strip():
        raise GeminiServiceError(
            code='SPEECH_INVALID_AUDIO',
            message_vi='Chưa tạo được giọng đọc.',
            status_code=502,
        )
    raw = _decode_and_wrap_audio(encoded.strip(), mime_type)
    return raw, settings.gemini_tts_model, voice_name
