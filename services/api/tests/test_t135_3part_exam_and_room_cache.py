from __future__ import annotations

from fastapi.testclient import TestClient
from pydantic import SecretStr

from app.config import Settings
from app.main import create_app


def _settings(tmp_path) -> Settings:
    return Settings(
        _env_file=None,
        app_env='test',
        database_url=f'sqlite+pysqlite:///{tmp_path}/t135_test.db',
        gemini_api_key=SecretStr(''),
        gemini_mock_mode=True,
        local_dev_bearer_uid_fallback=True,
    )


def test_t135_december_curriculum_and_3part_thpt_exam_deck(tmp_path) -> None:
    app = create_app(_settings(tmp_path))
    headers = {'Authorization': 'Bearer dev:student_12a1_dec'}

    with TestClient(app) as client:
        client.patch(
            '/v1/me',
            headers=headers,
            json={
                'alias': 'Minh Khoa 12A1',
                'gradeLevel': 'Lớp 12',
                'selectedSubjects': ['TOAN', 'VAT_LY'],
            },
        )

        res = client.post(
            '/v1/learning/morning-deck/prepare',
            headers=headers,
            json={
                'targetDate': '2026-12-05',
                'subjectCode': 'TOAN',
                'gradeLevel': 'Lớp 12',
                'deckSize': 4,
            },
        )
        assert res.status_code == 200
        body = res.json()
        assert body['curriculumFocus']['month'] == 12
        assert 'Oxyz' in body['curriculumFocus']['currentFocusVi']

        items = body['items']
        assert len(items) == 4

        # Slot 0 (alarm_primary): Vectơ không gian & Oxyz đúng tháng 12 (không còn câu y=(2x-1)/(x+3) dễ!)
        assert items[0]['topicId'] == 'toan12_vecto_khong_gian_oxyz'
        assert '(2x - 1)' not in items[0]['prompt']

        # Bộ 3 câu luyện tập chuẩn Đề Tốt nghiệp THPT mới đủ 3 Phần I - II - III:
        practice = items[1:]
        assert [p['examPart'] for p in practice] == [1, 2, 3]
        assert [p['questionFormat'] for p in practice] == ['mcq', 'true_false_4', 'short_answer']

        # Phần I ôn tập chủ đề cũ bắt buộc khóa từ Bậc 3 (Vận dụng) trở lên!
        assert practice[0]['isReviewTopic'] is True
        assert practice[0]['difficultyBand'] >= 3
        assert 'PHẦN I' in practice[0]['examPartLabelVi']

        # Phần II có đủ 4 mệnh đề a, b, c, d kèm đáp án Đúng/Sai và lời giải thích riêng
        assert 'PHẦN II' in practice[1]['examPartLabelVi']
        stmts = practice[1]['statements']
        assert [s['key'] for s in stmts] == ['a', 'b', 'c', 'd']
        assert all(isinstance(s['isTrue'], bool) and s['explanationVi'] for s in stmts)

        # Phần III trả lời ngắn có đáp số chuẩn & biến thể chấp nhận được
        assert 'PHẦN III' in practice[2]['examPartLabelVi']
        assert practice[2]['shortAnswerCanonical'] != ''
        assert len(practice[2]['acceptedAnswers']) >= 1


def test_t135_friend_room_code_host_zone_sync_and_clear_room_cache(tmp_path) -> None:
    app = create_app(_settings(tmp_path))
    h_a = {'Authorization': 'Bearer dev:friend_host_a'}
    h_b = {'Authorization': 'Bearer dev:friend_guest_b'}

    with TestClient(app) as client:
        # 1. Bạn A đang ngồi ở Phòng Tập Trung (solo-study-room) tạo Mã Phòng MC-8899
        join_a = client.post(
            '/v1/cafe/channels/join',
            headers=h_a,
            json={
                'channelId': 'MC-8899',
                'peerId': 'peer_host_a',
                'alias': 'An Nhiên 12A',
                'heroId': 'an-nhien',
                'gradeLevel': 'Lớp 12',
                'preferredZone': 'solo-study-room',
            },
        )
        assert join_a.status_code == 200
        ja = join_a.json()
        assert ja['assignedChannel']['channelId'] == 'room_MC8899'
        assert ja['roomCode'] == 'MC8899'
        assert ja['hostZone'] == 'solo-study-room'

        # 2. Bạn B nhập mã MC8899 -> tự động vào đúng room_MC8899 và nhận hostZone = solo-study-room để nhảy tới bàn của A!
        join_b = client.post(
            '/v1/cafe/channels/join',
            headers=h_b,
            json={
                'channelId': 'MC8899',
                'peerId': 'peer_guest_b',
                'alias': 'Gia Huy 12A',
                'heroId': 'gia-huy',
                'gradeLevel': 'Lớp 12',
            },
        )
        assert join_b.status_code == 200
        jb = join_b.json()
        assert jb['assignedChannel']['channelId'] == 'room_MC8899'
        assert jb['hostZone'] == 'solo-study-room'
        assert any(p['peerId'] == 'peer_host_a' for p in jb['peers'])

        # 3. Xóa Cache Phòng (dọn sạch các peer chưa gắn WebSocket sống bị kẹt)
        clear_res = client.post(
            '/v1/cafe/rooms/MC-8899/clear-cache?peer_id=peer_host_a',
            headers=h_a,
        )
        assert clear_res.status_code == 200
        cb = clear_res.json()
        assert cb['channelId'] == 'room_MC8899'
        assert cb['evictedGhostPeers'] >= 1
