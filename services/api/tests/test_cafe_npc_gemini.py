from __future__ import annotations

import base64
import json
from typing import Any

from fastapi.testclient import TestClient
import httpx
from pydantic import SecretStr

from app.config import Settings
from app.main import create_app
from app.services.cafe_npc_catalog import CAFE_NPC_CATALOG
from app.services.gemini_service import GeminiService


def _settings(tmp_path) -> Settings:
    return Settings(
        _env_file=None,
        app_env='test',
        database_url=f'sqlite+pysqlite:///{tmp_path}/cafe_npc_test.db',
        gemini_api_key=SecretStr('AQ.FakeTestKeyForMockOnly'),
        gemini_mock_mode=False,
        local_dev_bearer_uid_fallback=True,
    )


def test_tc01_cafe_npc_catalog_and_gemini_persona_ask(tmp_path) -> None:
    captured_requests: list[dict[str, Any]] = []

    def handler(request: httpx.Request) -> httpx.Response:
        body = json.loads(request.content.decode('utf-8'))
        captured_requests.append(body)
        return httpx.Response(
            200,
            json={
                'candidates': [
                    {
                        'content': {
                            'parts': [
                                {
                                    'text': json.dumps(
                                        {
                                            'replyTextVi': 'Trò nhìn vào điệp ngữ đầu dòng trong khổ thơ đi, nhịp câu ngân lên chính từ chỗ đó đấy.',
                                            'vietsubLines': [
                                                'Trò soi điệp ngữ đầu dòng thơ nhé.',
                                                'Nhịp bài ngân lên từ chính chữ ấy.',
                                            ],
                                            'followUpHintVi': 'Con thử chép lại 2 câu thơ có từ lặp xem sao.',
                                            'expression': 'happy',
                                            'gesture': 'nod',
                                        },
                                        ensure_ascii=False,
                                    )
                                }
                            ]
                        }
                    }
                ]
            },
        )

    app = create_app(
        _settings(tmp_path),
        gemini_factory=lambda s: GeminiService(s, transport=httpx.MockTransport(handler)),
    )
    headers = {'Authorization': 'Bearer dev:user_cafe_1'}

    with TestClient(app) as client:
        res_list = client.get('/v1/cafe/npcs', headers=headers)
        assert res_list.status_code == 200
        npcs = res_list.json()['npcs']
        assert len(npcs) == 14
        assert len(CAFE_NPC_CATALOG) == 14
        assert {n['npcId'] for n in npcs} >= {
            'minh-barista',
            'linh-ban-hoc',
            'khoi-chuyen-sinh',
            'bao-thach-thuc',
            'ong-hoa-ngu-van',
            'anh-khoa-it',
            'thay-kien-toan',
        }

        res_ask = client.post(
            '/v1/cafe/npc/ask',
            headers=headers,
            json={
                'npcId': 'ong-hoa-ngu-van',
                'gradeLevel': 'Lớp 12',
                'questionText': 'Con chưa hiểu tác dụng phép điệp ở đoạn đầu bài Sóng ạ.',
                'recentTurns': [{'role': 'user', 'contentVi': 'Con chào ông ạ.'}],
            },
        )
        assert res_ask.status_code == 200
        data = res_ask.json()
        assert data['npcId'] == 'ong-hoa-ngu-van'
        assert data['subjectCode'] == 'NGU_VAN'
        assert data['isFallback'] is False
        assert data['expression'] == 'happy'
        assert data['gesture'] == 'nod'
        assert len(data['vietsubLines']) <= 2
        assert all(len(line) <= 46 for line in data['vietsubLines'])
        assert data['signatureChime'].endswith('chime_ong_hoa.wav')

        # Kèm ảnh nháp ngắn -> inlineData truyền đúng tới Gemini
        dummy_b64 = base64.b64encode(b'\xff\xd8\xff\xe0dummy').decode('ascii')
        res_img = client.post(
            '/v1/cafe/npc/ask',
            headers=headers,
            json={
                'npcId': 'anh-khoa-it',
                'gradeLevel': 'Lớp 11',
                'questionText': 'Trace giúp em đoạn code này với.',
                'imageBase64': dummy_b64,
            },
        )
        assert res_img.status_code == 200

    assert len(captured_requests) == 2
    sys_text = captured_requests[0]['systemInstruction']['parts'][0]['text']
    assert 'Ông Hòa Hoài Cổ' in sys_text
    assert 'ta – trò/con' in sys_text
    assert 'NGU_VAN' in sys_text or 'Ngữ văn' in sys_text
    img_parts = captured_requests[1]['contents'][0]['parts']
    assert any(isinstance(p, dict) and 'inlineData' in p for p in img_parts)


def test_tc02_cafe_npc_auth_404_and_429_fallback_per_persona(tmp_path) -> None:
    def failing_handler(request: httpx.Request) -> httpx.Response:
        return httpx.Response(429, json={'error': {'code': 429, 'message': 'Quota exceeded'}})

    app = create_app(
        _settings(tmp_path),
        gemini_factory=lambda s: GeminiService(s, transport=httpx.MockTransport(failing_handler)),
    )

    with TestClient(app) as client:
        assert client.get('/v1/cafe/npcs').status_code == 401
        assert (
            client.post(
                '/v1/cafe/npc/ask',
                json={'npcId': 'anh-khoa-it', 'questionText': 'O(n log n) la sao?'},
            ).status_code
            == 401
        )

        headers = {'Authorization': 'Bearer dev:user_cafe_2'}
        res_404 = client.post(
            '/v1/cafe/npc/ask',
            headers=headers,
            json={'npcId': 'npc-khong-ton-tai', 'questionText': 'Xin chao'},
        )
        assert res_404.status_code == 404

        res_it = client.post(
            '/v1/cafe/npc/ask',
            headers=headers,
            json={
                'npcId': 'anh-khoa-it',
                'gradeLevel': 'Lớp 11',
                'questionText': 'Code quicksort của em bị TLE với mảng đã sort sẵn.',
            },
        )
        assert res_it.status_code == 200
        body_it = res_it.json()
        assert body_it['isFallback'] is True
        assert len(body_it['vietsubLines']) <= 2
        assert all(len(l) <= 46 for l in body_it['vietsubLines'])
        assert 'điều kiện biên' in body_it['replyTextVi'].lower() or 'trace' in body_it['replyTextVi'].lower()

        res_van = client.post(
            '/v1/cafe/npc/ask',
            headers=headers,
            json={
                'npcId': 'ong-hoa-ngu-van',
                'gradeLevel': 'Lớp 12',
                'questionText': 'Phân tích mở bài sao cho hay ạ?',
            },
        )
        assert res_van.status_code == 200
        body_van = res_van.json()
        assert body_van['isFallback'] is True
        assert 'trò' in body_van['replyTextVi'].lower()
        assert body_it['replyTextVi'] != body_van['replyTextVi']


def test_tc03_all_14_npcs_distinct_fallback_and_3step_prompt(tmp_path) -> None:
    captured_prompts: list[str] = []

    def handler(request: httpx.Request) -> httpx.Response:
        body = json.loads(request.content.decode('utf-8'))
        captured_prompts.append(body['systemInstruction']['parts'][0]['text'])
        # Giả lập lỗi 503 để test luôn nhánh fallback từng vai trên 14/14 NPC
        return httpx.Response(503, json={'error': 'overload'})

    app = create_app(
        _settings(tmp_path),
        gemini_factory=lambda s: GeminiService(s, transport=httpx.MockTransport(handler)),
    )
    headers = {'Authorization': 'Bearer dev:user_cafe_14_roles'}

    with TestClient(app) as client:
        catalog_res = client.get('/v1/cafe/npcs', headers=headers)
        assert catalog_res.status_code == 200
        npcs = catalog_res.json()['npcs']
        assert len(npcs) == 14
        assert all(n.get('personaLogicVi') for n in npcs)

        replies: set[str] = set()
        for npc in npcs:
            r = client.post(
                '/v1/cafe/npc/ask',
                headers=headers,
                json={
                    'npcId': npc['npcId'],
                    'gradeLevel': 'Lớp 11',
                    'questionText': 'Kiểm tra giúp em bước giải bài này với ạ',
                },
            )
            assert r.status_code == 200
            data = r.json()
            assert data['isFallback'] is True
            replies.add(data['replyTextVi'])

        assert len(replies) == 14
        assert len(captured_prompts) >= 14
        assert all('LOGIC TRẢ LỜI 3 BƯỚC THEO TÍNH CÁCH' in p for p in captured_prompts)


def test_t103_dynamic_lines_gemini_and_fallback(tmp_path) -> None:
    def ok_handler(request: httpx.Request) -> httpx.Response:
        _ = request
        payload = {
            'linesByScenario': {
                'cafe_greeting': [
                    'Mẻ espresso vừa ra lò, vô bàn thôi bạn!',
                    'Hôm nay chiến Toán hay Lý để mình pha nhé?',
                ],
                'deep60_pass': [
                    'Chắc tay đấy! +15 Xu Cafe qua ải gọn bưng!',
                    'Vượt 60% mượt ghê, nhận nóng +15 Xu nha!',
                ],
                'break5m_nag': [
                    '3 Xu bánh sừng bò không thì tớ hỏi miết á!',
                    'Này, đáp án B trông hơi sai sai nha cậu!',
                ],
            }
        }
        return httpx.Response(
            200,
            json={
                'candidates': [
                    {'content': {'parts': [{'text': json.dumps(payload, ensure_ascii=False)}]}}
                ]
            },
        )

    ok_dir = tmp_path / 'ok'
    ok_dir.mkdir(parents=True, exist_ok=True)
    app_ok = create_app(
        _settings(ok_dir),
        gemini_factory=lambda s: GeminiService(s, transport=httpx.MockTransport(ok_handler)),
    )
    headers = {'Authorization': 'Bearer dev:user_dynamic_1'}

    with TestClient(app_ok) as client:
        r404 = client.post(
            '/v1/cafe/npc/dynamic-lines',
            headers=headers,
            json={'npcId': 'npc-ao', 'scenarios': ['cafe_greeting']},
        )
        assert r404.status_code == 404

        r_ok = client.post(
            '/v1/cafe/npc/dynamic-lines',
            headers=headers,
            json={
                'npcId': 'minh-barista',
                'gradeLevel': 'Lớp 12',
                'subjectCode': 'TOAN',
                'scenarios': ['cafe_greeting', 'deep60_pass', 'break5m_nag'],
            },
        )
        assert r_ok.status_code == 200
        body = r_ok.json()
        assert body['isFallback'] is False
        assert body['npcId'] == 'minh-barista'
        assert set(body['linesByScenario'].keys()) == {
            'cafe_greeting',
            'deep60_pass',
            'break5m_nag',
        }
        for lines in body['linesByScenario'].values():
            assert len(lines) >= 2
            assert all(0 < len(line) <= 44 for line in lines)

    def fail_handler(request: httpx.Request) -> httpx.Response:
        _ = request
        return httpx.Response(503, json={'error': 'overload'})

    fb_dir = tmp_path / 'fb'
    fb_dir.mkdir(parents=True, exist_ok=True)
    app_fb = create_app(
        _settings(fb_dir),
        gemini_factory=lambda s: GeminiService(s, transport=httpx.MockTransport(fail_handler)),
    )
    with TestClient(app_fb) as client:
        r_fb = client.post(
            '/v1/cafe/npc/dynamic-lines',
            headers=headers,
            json={
                'npcId': 'linh-ban-hoc',
                'gradeLevel': 'Lớp 11',
                'subjectCode': 'HOA_HOC',
                'scenarios': ['deep60_pass', 'break5m_nag', 'milk_tea_hero'],
            },
        )
        assert r_fb.status_code == 200
        fb_body = r_fb.json()
        assert fb_body['isFallback'] is True
        assert len(fb_body['linesByScenario']['break5m_nag']) >= 2
        for lines in fb_body['linesByScenario'].values():
            assert all(0 < len(line) <= 44 for line in lines)


def test_t118_npc_accepts_any_study_subject_override(tmp_path) -> None:
    app = create_app(_settings(tmp_path))
    headers = {'Authorization': 'Bearer dev:user_t118_subj'}
    with TestClient(app) as client:
        r = client.post(
            '/v1/cafe/npc/ask',
            headers=headers,
            json={
                'npcId': 'minh-barista',
                'gradeLevel': 'Lớp 12',
                'subjectCode': 'HOA_HOC',
                'questionText': 'Cân bằng giúp em phản ứng oxi hóa khử với ạ',
            },
        )
        assert r.status_code == 200
        data = r.json()
        assert data['subjectCode'] == 'HOA_HOC'
        assert 'Hóa' in data['replyTextVi'] or 'mol' in data['replyTextVi'].lower()
