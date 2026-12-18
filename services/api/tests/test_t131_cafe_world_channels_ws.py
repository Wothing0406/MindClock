from __future__ import annotations

from fastapi.testclient import TestClient
from starlette.websockets import WebSocketDisconnect
import pytest

from app.config import Settings
from app.main import create_app


def _make_client(tmp_path) -> TestClient:
    db_file = tmp_path / 't131_cafe_world.db'
    settings = Settings(
        app_env='test',
        database_url=f'sqlite:///{db_file}',
        allow_dev_bearer=True,
        jwt_secret_key='t131-secret-key-for-testing-only-32bytes!',
    )
    return TestClient(create_app(settings))


def test_t131_world_channel_sharding_24_cap(tmp_path) -> None:
    with _make_client(tmp_path) as client:
        headers = {'Authorization': 'Bearer dev:t131_host:host@example.com'}

        # Lấp đầy 24 chỗ của channel_01
        for i in range(24):
            res = client.post(
                '/v1/cafe/channels/join',
                headers=headers,
                json={
                    'channelId': 'channel_01',
                    'peerId': f'peer_fill_{i:02d}',
                    'alias': f'Học sinh {i}',
                    'heroId': 'an-nhien',
                    'gradeLevel': 'Lớp 12',
                },
            )
            assert res.status_code == 200
            assert res.json()['assignedChannel']['channelId'] == 'channel_01'

        # Người thứ 25 xin vào channel_01 đã đầy -> tự động sharding sang channel_02!
        overflow = client.post(
            '/v1/cafe/channels/join',
            headers=headers,
            json={
                'channelId': 'channel_01',
                'peerId': 'peer_overflow_25',
                'alias': 'Học sinh 25',
                'heroId': 'gia-huy',
                'gradeLevel': 'Lớp 12',
            },
        )
        assert overflow.status_code == 200
        assert overflow.json()['assignedChannel']['channelId'] == 'channel_02'


def test_t131_websocket_chat_bubble_mute_and_proximity_voice(tmp_path) -> None:
    with _make_client(tmp_path) as client:
        # Unauthenticated WS connection must be rejected with 4401
        with pytest.raises(WebSocketDisconnect) as exc_info:
            with client.websocket_connect('/v1/cafe/ws/channel_02?peer_id=pNoAuth'):
                pass
        assert exc_info.value.code == 4401

        # 3 học sinh vào cùng channel_02: A (bàn học x=800,y=460), B (ngồi cạnh x=840,y=470 -> cách ~41px), C (đứng xa x=180,y=200 -> cách >670px)
        with (
            client.websocket_connect('/v1/cafe/ws/channel_02?peer_id=pA&alias=QuangA&hero_id=an-nhien&grade=Lớp%2012&token=dev:t131_a') as ws_a,
            client.websocket_connect('/v1/cafe/ws/channel_02?peer_id=pB&alias=VyB&hero_id=linh-ban-hoc&grade=Lớp%2012&token=dev:t131_b') as ws_b,
            client.websocket_connect('/v1/cafe/ws/channel_02?peer_id=pC&alias=NamC&hero_id=gia-huy&grade=Lớp%2012&token=dev:t131_c') as ws_c,
        ):
            assert ws_a.receive_json()['type'] == 'channel_welcome'
            assert ws_b.receive_json()['type'] == 'channel_welcome'
            assert ws_c.receive_json()['type'] == 'channel_welcome'
            # Xả các gói peer_joined ban đầu
            assert ws_a.receive_json()['type'] == 'peer_joined'
            assert ws_a.receive_json()['type'] == 'peer_joined'
            assert ws_b.receive_json()['type'] == 'peer_joined'

            ws_a.send_json({'type': 'move', 'x': 800, 'y': 460, 'zone': 'cafe-main', 'pose': 'sit'})
            assert ws_b.receive_json()['type'] == 'peer_state'
            assert ws_c.receive_json()['type'] == 'peer_state'

            ws_b.send_json({'type': 'move', 'x': 840, 'y': 470, 'zone': 'cafe-main', 'pose': 'sit'})
            assert ws_a.receive_json()['type'] == 'peer_state'
            assert ws_c.receive_json()['type'] == 'peer_state'

            ws_c.send_json({'type': 'move', 'x': 180, 'y': 200, 'zone': 'cafe-main', 'pose': 'idle'})
            assert ws_a.receive_json()['type'] == 'peer_state'
            assert ws_b.receive_json()['type'] == 'peer_state'

            # 1. A phát tín hiệu Mic Bàn học (voice_signal) -> CHỈ B (cách 41px <= 220px) nhận được, C ở xa KHÔNG bị làm ồn!
            ws_a.send_json({'type': 'voice_signal', 'micActive': True, 'speakingLevel': 0.85})
            v_pkt = ws_b.receive_json()
            assert v_pkt['type'] == 'voice_signal'
            assert v_pkt['fromPeerId'] == 'pA'

            # 2. A gửi Bong bóng Chat -> cả B và C trong kênh thấy chat_bubble
            ws_a.send_json({'type': 'chat', 'text': 'Cùng đốt 25 phút Toán 12 nhé!'})
            assert ws_a.receive_json()['type'] == 'chat_bubble'
            assert ws_b.receive_json()['textVi'] == 'Cùng đốt 25 phút Toán 12 nhé!'
            assert ws_c.receive_json()['textVi'] == 'Cùng đốt 25 phút Toán 12 nhé!'

            # 3. C bấm Mute pA -> gói chat tiếp theo của pA không gửi tới C nữa, nhưng B vẫn nhận bình thường
            ws_c.send_json({'type': 'mute_peer', 'targetPeerId': 'pA', 'muted': True})
            ws_a.send_json({'type': 'chat', 'text': 'Câu thứ hai'})
            assert ws_a.receive_json()['textVi'] == 'Câu thứ hai'
            assert ws_b.receive_json()['textVi'] == 'Câu thứ hai'

            # Kiểm chứng C vẫn nhận gói từ B ngay lập tức (tức không có gói dư từ A trong hàng đợi của C)
            ws_b.send_json({'type': 'friend_invite', 'targetPeerId': 'pC'})
            inv = ws_c.receive_json()
            assert inv['type'] == 'friend_invite'
            assert inv['fromPeerId'] == 'pB'
