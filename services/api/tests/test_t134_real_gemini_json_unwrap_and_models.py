from __future__ import annotations

import asyncio
import json

import httpx
from pydantic import SecretStr

from app.config import Settings
from app.services.cafe_npc_catalog import get_cafe_npc
from app.services.gemini_service import GeminiService, _parse_json_object


def test_t134_parse_json_object_unwraps_single_element_array() -> None:
    raw_array = json.dumps(
        [
            {
                'replyTextVi': 'Để tạo bảng trong HTML, bạn dùng thẻ <table>, <tr>, <th> và <td>.',
                'followUpHintVi': 'Bạn thử tạo bảng 2 hàng 2 cột xem sao?',
            }
        ],
        ensure_ascii=False,
    )
    parsed = _parse_json_object(raw_array)
    assert '<table>' in parsed['replyTextVi']
    assert '2 hàng 2 cột' in parsed['followUpHintVi']


def test_t134_default_models_and_fallback_over_429_to_gemini_3_5_flash() -> None:
    s = Settings(
        _env_file=None,
        app_env='test',
        gemini_api_key=SecretStr('AQ.TestKey'),
        gemini_primary_model='gemini-pro-latest',
        gemini_fast_model='gemini-3.5-flash',
    )
    default_s = Settings(_env_file=None)
    assert default_s.gemini_primary_model == 'gemini-3-flash-preview'
    assert default_s.gemini_fast_model == 'gemini-3.5-flash-lite'
    assert default_s.gemini_tts_model == 'gemini-2.5-flash-preview-tts'

    called_paths: list[str] = []

    def handler(req: httpx.Request) -> httpx.Response:
        called_paths.append(req.url.path)
        if 'gemini-pro-latest' in req.url.path:
            return httpx.Response(429, json={'error': {'code': 429, 'message': 'Quota exceeded'}})
        return httpx.Response(
            200,
            json={
                'candidates': [
                    {
                        'content': {
                            'parts': [
                                {
                                    'text': json.dumps(
                                        [
                                            {
                                                'replyTextVi': 'Để tạo bảng HTML: dùng <table> bọc ngoài, <tr> tạo hàng, <th> tiêu đề và <td> ô dữ liệu.',
                                                'vietsubLines': [
                                                    'Dùng <table> bọc ngoài, <tr> cho hàng.',
                                                    'Thêm <th> tiêu đề và <td> ô dữ liệu.',
                                                ],
                                                'followUpHintVi': 'Bạn muốn kẻ viền bằng CSS border-collapse chứ?',
                                                'expression': 'happy',
                                                'gesture': 'talk',
                                            }
                                        ],
                                        ensure_ascii=False,
                                    )
                                }
                            ]
                        }
                    }
                ]
            },
        )

    gs = GeminiService(s, transport=httpx.MockTransport(handler))
    npc = get_cafe_npc('anh-khoa-it')
    assert npc is not None
    ans = asyncio.run(
        gs.ask_cafe_npc(
            npc=npc,
            question_text='cách tạo bảng html',
            grade_level='Lớp 12',
            recent_turns=[],
            subject_code='TIN_HOC',
        )
    )
    assert ans.is_fallback is False
    assert ans.model_version == 'gemini-3-flash-preview'
    assert '<table>' in ans.reply_text_vi
    assert len(called_paths) == 2
