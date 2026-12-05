from __future__ import annotations

from fastapi.testclient import TestClient

from app.config import Settings
from app.main import create_app
from app.services.vnhsge_dynamic_backup import (
    build_diverse_vnhsge_backup_question,
    load_vnhsge_blueprint_index,
)


def test_t140_cors_allows_android_webview_cafe_origin_and_guest_endpoints() -> None:
    cfg = Settings(
        app_env='test',
        database_url='sqlite+pysqlite:///:memory:',
        gemini_mock_mode=True,
    )
    with TestClient(create_app(cfg)) as client:
        r_cors = client.options(
            '/v1/cafe/npc/ask',
            headers={
                'Origin': 'https://cafe.mindclock.local',
                'Access-Control-Request-Method': 'POST',
            },
        )
        assert r_cors.status_code == 200
        assert r_cors.headers.get('access-control-allow-origin') == 'https://cafe.mindclock.local'

        r_guest_npc = client.post(
            '/v1/cafe/npc/ask-guest',
            json={
                'npcId': 'ms-vy-anh',
                'questionText': 'cách cảm ơn thật ngầu cho mấy bạn trong lớp',
                'gradeLevel': 'Lớp 12',
                'subjectCode': 'TIENG_ANH',
            },
        )
        assert r_guest_npc.status_code == 200
        assert r_guest_npc.json()['npcId'] == 'ms-vy-anh'
        assert len(r_guest_npc.json()['replyTextVi']) > 15

        r_exam = client.post(
            '/v1/exams/generate-practice',
            json={
                'subjectCode': 'TOAN',
                'gradeLevel': 'Lớp 12',
                'preferLiveGemini': False,
            },
        )
        assert r_exam.status_code == 200
        qs = r_exam.json()['questions']
        assert len(qs) == 3
        # Không lặp 2 câu cùng 1 chuyên đề trong 1 bộ đề 3 phần khi sinh tổng hợp!
        assert len({q['topic'] for q in qs}) >= 2
        for q in qs:
            assert 'Bộ đề' in q['sourceLabelVi']
            assert 'VNHSGE' not in q['sourceLabelVi']
            assert 'Gemini' not in q['sourceLabelVi']
            assert "A(1; 0; 1), B(2; 1; 2)" not in q['stem']


def test_t140_vnhsge_17054_blueprint_index_and_multi_chapter_rotation() -> None:
    idx = load_vnhsge_blueprint_index()
    assert idx['neverServeVerbatim'] is True
    assert int(idx['totalReferenceEntries']) == 17054
    assert int(idx['scannedExamFiles']) == 406
    assert len(idx['subjects']) == 9

    seen_topics: set[str] = set()
    seen_stems: set[str] = set()
    for seed_i in range(1, 15):
        item = build_diverse_vnhsge_backup_question(
            subject='TOAN',
            grade='Lớp 12',
            topic='',
            topic_title_vi='Toán 12',
            q_format='MULTIPLE_CHOICE',
            exam_year=2027,
            seed_nonce=seed_i * 97,
        )
        seen_topics.add(item['topic'])
        seen_stems.add(item['stem'])
        assert 'Bộ đề' in item['sourceLabelVi']
        assert 'VNHSGE' not in item['sourceLabelVi']
        assert len(item['options']) == 4
        assert 0 <= item['correctIndex'] <= 3

    # Phải xoay vòng đa dạng ít nhất 4 chương Toán 12 khác nhau (Nguyên hàm, Đạo hàm, Xác suất, Thống kê, Mặt phẳng...)
    assert len(seen_topics) >= 4
    assert len(seen_stems) >= 10
