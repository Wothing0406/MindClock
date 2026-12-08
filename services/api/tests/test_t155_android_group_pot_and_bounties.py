from pathlib import Path

from fastapi.testclient import TestClient
from pydantic import SecretStr
from sqlalchemy import create_engine
from sqlalchemy.orm import Session

from app.config import Settings
from app.db.models import UserWallet
from app.main import create_app


def _settings(tmp_path: Path) -> Settings:
    db_file = tmp_path / 't155_pot_bounty.db'
    return Settings(
        app_env='test',
        database_url=f'sqlite+pysqlite:///{db_file.as_posix()}',
        gemini_api_key=SecretStr('AQ.TEST_FAKE_KEY'),
        gemini_mock_mode=True,
        local_dev_bearer_uid_fallback=True,
    )


def _h(uid: str) -> dict[str, str]:
    return {'Authorization': f'Bearer dev:{uid}'}


def _set_wallet_coins(db_url: str, balances: dict[str, int]) -> None:
    engine = create_engine(db_url)
    try:
        with Session(engine) as db:
            for user_id, coins in balances.items():
                w = db.get(UserWallet, user_id)
                if w is None:
                    db.add(UserWallet(user_id=user_id, coins=coins))
                else:
                    w.coins = coins
            db.commit()
    finally:
        engine.dispose()


def _get_wallet_coins(db_url: str, user_id: str) -> int:
    engine = create_engine(db_url)
    try:
        with Session(engine) as db:
            w = db.get(UserWallet, user_id)
            return int(w.coins) if w is not None else 0
    finally:
        engine.dispose()


def test_t155_android_group_pot_20_coins_and_mistake_rescue_bounties(tmp_path: Path) -> None:
    cfg = _settings(tmp_path)
    app = create_app(cfg)
    with TestClient(app) as client:
        u1 = client.get('/v1/me', headers=_h('pot_a')).json()['id']
        u2 = client.get('/v1/me', headers=_h('pot_b')).json()['id']
        u3 = client.get('/v1/me', headers=_h('pot_broke')).json()['id']

        for peer_id, peer_uid in [(u2, 'pot_b'), (u3, 'pot_broke')]:
            req = client.post(
                '/v1/friends/request',
                headers=_h('pot_a'),
                json={'receiverUserId': peer_id},
            )
            assert req.status_code == 201
            client.post(
                f"/v1/friends/requests/{req.json()['requestId']}/respond",
                headers=_h(peer_uid),
                json={'decision': 'accept'},
            )

        grp = client.post(
            '/v1/commitment-groups',
            headers=_h('pot_a'),
            json={'name': 'Team Pot 12', 'petName': 'Mam'},
        )
        assert grp.status_code == 201
        gid = grp.json()['groupId']

        for peer_id, peer_uid in [(u2, 'pot_b'), (u3, 'pot_broke')]:
            inv = client.post(
                f'/v1/commitment-groups/{gid}/invites',
                headers=_h('pot_a'),
                json={'recipientUserId': peer_id},
            )
            client.post(
                f"/v1/commitment-group-invites/{inv.json()['inviteId']}/respond",
                headers=_h(peer_uid),
                json={'decision': 'accept'},
            )

        _set_wallet_coins(cfg.database_url, {u1: 50, u2: 40, u3: 5})

        sched_res = client.post(
            f'/v1/commitment-groups/{gid}/schedules',
            headers=_h('pot_a'),
            json={
                'localTime': '20:00',
                'subjectCode': 'TOAN',
                'label': 'Keo Toan toi',
                'stakeCoins': 20,
            },
        )
        assert sched_res.status_code == 201
        sched_item = sched_res.json()['schedules'][0]
        sid = sched_item['scheduleId']
        assert sched_item['potTotalCoins'] == 20
        assert _get_wallet_coins(cfg.database_url, u1) == 30

        broke_res = client.post(
            f'/v1/commitment-group-schedules/{sid}/accept',
            headers=_h('pot_broke'),
            json={},
        )
        assert broke_res.status_code == 422

        acc_res = client.post(
            f'/v1/commitment-group-schedules/{sid}/accept',
            headers=_h('pot_b'),
            json={},
        )
        assert acc_res.status_code == 200
        assert acc_res.json()['schedules'][0]['potTotalCoins'] == 40
        assert _get_wallet_coins(cfg.database_url, u2) == 20

        bounty_res = client.post(
            f'/v1/commitment-groups/{gid}/bounties',
            headers=_h('pot_a'),
            json={
                'subjectCode': 'TOAN',
                'topicLabelVi': 'Dao ham va cuc tri',
                'questionId': 'toan_g12_cuctri_01',
                'promptExcerpt': 'Cho ham so y = x^3 - 3x + 2. Gia tri cuc dai cua ham so bang bao nhieu?',
                'options': ['4', '0', '2', '-2'],
                'correctIndex': 0,
            },
        )
        assert bounty_res.status_code == 201
        bid = bounty_res.json()['bounties'][0]['bountyId']

        self_rescue = client.post(
            f'/v1/commitment-groups/{gid}/bounties/{bid}/rescue',
            headers=_h('pot_a'),
            json={
                'chosenOptionIndex': 0,
                'explanationVi': 'Tu giai cau cua minh khong duoc nhan thuong.',
            },
        )
        assert self_rescue.status_code == 422

        wrong_rescue = client.post(
            f'/v1/commitment-groups/{gid}/bounties/{bid}/rescue',
            headers=_h('pot_b'),
            json={
                'chosenOptionIndex': 1,
                'explanationVi': 'Thu chon dap an sai xem he thong co chan khong.',
            },
        )
        assert wrong_rescue.status_code == 422

        ok_rescue = client.post(
            f'/v1/commitment-groups/{gid}/bounties/{bid}/rescue',
            headers=_h('pot_b'),
            json={
                'chosenOptionIndex': 0,
                'explanationVi': 'y phay = 3x^2 - 3 = 0 tai x = -1 nen y_CD = (-1)^3 - 3(-1) + 2 = 4.',
            },
        )
        assert ok_rescue.status_code == 200
        assert ok_rescue.json()['bounties'][0]['status'] == 'rescued'
        assert _get_wallet_coins(cfg.database_url, u2) == 35

        dup_rescue = client.post(
            f'/v1/commitment-groups/{gid}/bounties/{bid}/rescue',
            headers=_h('pot_broke'),
            json={
                'chosenOptionIndex': 0,
                'explanationVi': 'Vao sau khi cau nay da duoc cuu xong.',
            },
        )
        assert dup_rescue.status_code == 409
