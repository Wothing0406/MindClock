from __future__ import annotations

from datetime import datetime, timezone
from fastapi.testclient import TestClient

from app.config import Settings
from app.main import create_app


def _make_client(tmp_path) -> TestClient:
    db_file = tmp_path / 't130_wallet_grade.db'
    settings = Settings(
        app_env='test',
        database_url=f'sqlite:///{db_file}',
        allow_dev_bearer=True,
        jwt_secret_key='t130-secret-key-for-testing-only-32bytes!',
    )
    app = create_app(settings)
    return TestClient(app)


def test_t130_strict_grade_lock_and_reroll_exclude_ids(tmp_path) -> None:
    with _make_client(tmp_path) as client:
        headers = {'Authorization': 'Bearer dev:t130_grade12_user:grade12@example.com'}
        seen_ids: list[str] = []

        # Gọi liên tiếp 8 lần ở Lớp 12 (kèm exclude_ids khi reroll): 100% là Lớp 12, tuyệt đối không lọt cấp số cộng Lớp 11!
        for _ in range(8):
            excl = ','.join(seen_ids[-2:])
            res = client.get(
                '/v1/challenges/next',
                params={
                    'date': '2026-12-04',
                    'subject': 'TOAN',
                    'grade': 'Lớp 12',
                    'mode': 'bank',
                    'exclude_ids': excl,
                },
                headers=headers,
            )
            assert res.status_code == 200, res.text
            body = res.json()
            assert body['gradeBand'] == 'Lớp 12'
            assert 'cấp số cộng' not in body['prompt'].lower()
            if len(seen_ids) < 2:
                assert body['questionId'] not in seen_ids
            seen_ids.append(body['questionId'])

        # Kiểm tra Lớp 10 cũng khóa đúng Lớp 10
        res10 = client.get(
            '/v1/challenges/next',
            params={
                'date': '2026-12-04',
                'subject': 'TOAN',
                'grade': 'Lớp 10',
                'mode': 'bank',
            },
            headers=headers,
        )
        assert res10.status_code == 200
        assert res10.json()['gradeBand'] == 'Lớp 10'


def test_t130_shared_wallet_morning_30_coins_and_max_1_break_ticket(tmp_path) -> None:
    with _make_client(tmp_path) as client:
        headers = {'Authorization': 'Bearer dev:t130_wallet_user:wallet@example.com'}

        # 1. Ví khởi tạo mặc định 30 Xu, 0 Sao, 0/1 Vé Phá Chuông
        w0 = client.get('/v1/wallet', headers=headers)
        assert w0.status_code == 200
        assert w0.json()['coins'] == 30
        assert w0.json()['breakTickets'] == 0
        assert w0.json()['maxBreakTickets'] == 1

        # 2. Giải đúng Báo thức Sáng Chính -> nhận +30 Xu (30 -> 60 Xu)
        q_res = client.get(
            '/v1/challenges/next',
            params={'date': '2026-12-04', 'subject': 'TOAN', 'grade': 'Lớp 12'},
            headers=headers,
        )
        q = q_res.json()
        s_res = client.post(
            '/v1/sessions',
            headers={**headers, 'Idempotency-Key': 'sess-t130-1'},
            json={
                'alarmId': 'primary_morning',
                'localSessionId': 'local-t130-1',
                'localDate': '2026-12-04',
                'questionId': q['questionId'],
                'questionRevision': q['questionRevision'],
                'startedAtUtc': datetime.now(timezone.utc).isoformat(),
            },
        )
        assert s_res.status_code in (200, 201)
        sid = s_res.json()['sessionId']

        # Thử nộp đáp án chuẩn cho Lớp 12 (math12-deriv-001: y'(2) = 3*4 - 3 = 9) hoặc câu MCQ
        accepted_candidates = ['9', '2', '4', '0', '1', 'A', 'B', 'C', 'D']
        solved = False
        for idx, cand in enumerate(accepted_candidates):
            payload = {
                'answerValue': cand,
                'reasoningText': "Ta có y'(x) = 3x^2 - 3 nên thay x = 2 được y'(2) = 9.",
                'clientAttemptId': f'att-cand-{idx}',
            }
            if q.get('questionFormat') == 'mcq':
                payload['selectedIndex'] = idx % max(1, len(q.get('options') or [1]))
            ans_res = client.post(
                f'/v1/sessions/{sid}/answers',
                headers={**headers, 'Idempotency-Key': f'ans-t130-{idx}'},
                json=payload,
            )
            assert ans_res.status_code == 200
            if ans_res.json()['result'] == 'correct':
                assert ans_res.json()['coinsAwarded'] == 30
                solved = True
                break
        assert solved, f'Expected one candidate to solve question {q}'

        w1 = client.get('/v1/wallet', headers=headers).json()
        assert w1['coins'] == 60

        # 3. Đốt giờ bàn học 45 phút -> +40 Xu (60 -> 100 Xu), sau đó thêm 25 phút -> +20 Xu (120 Xu)
        e1 = client.post(
            '/v1/wallet/earn',
            headers={**headers, 'Idempotency-Key': 'burn-45m'},
            json={'sourceType': 'burn_clock', 'sourceId': 'burn_1', 'durationMinutes': 45},
        )
        assert e1.status_code == 200
        assert e1.json()['wallet']['coins'] == 100

        e2 = client.post(
            '/v1/wallet/earn',
            headers={**headers, 'Idempotency-Key': 'boss-win-1'},
            json={'sourceType': 'boss_victory', 'sourceId': 'boss_1', 'durationMinutes': 15},
        )
        assert e2.status_code == 200
        # boss_victory scales 25 + min(stage, 10) * 4 -> stage_clamped=10 => +65 Xu (100 -> 165 Xu)
        assert e2.json()['wallet']['coins'] == 165

        # 4. Mua 1 Vé Phá Chuông (100 Xu) -> thành công (còn 65 Xu, breakTickets = 1)
        b1 = client.post(
            '/v1/wallet/buy-item',
            headers={**headers, 'Idempotency-Key': 'buy-ticket-1'},
            json={'itemType': 'break_ticket', 'payWith': 'coins'},
        )
        assert b1.status_code == 200
        assert b1.json()['wallet']['coins'] == 65
        assert b1.json()['wallet']['breakTickets'] == 1

        # 5. Cố mua tờ Vé Phá Chuông thứ 2 khi đang giữ 1/1 -> bị chặn 409 BREAK_TICKET_CAP_REACHED!
        client.post(
            '/v1/wallet/earn',
            headers={**headers, 'Idempotency-Key': 'burn-extra-1'},
            json={'sourceType': 'burn_clock', 'sourceId': 'burn_2', 'durationMinutes': 45},
        )
        client.post(
            '/v1/wallet/earn',
            headers={**headers, 'Idempotency-Key': 'burn-extra-2'},
            json={'sourceType': 'burn_clock', 'sourceId': 'burn_3', 'durationMinutes': 45},
        )
        b2 = client.post(
            '/v1/wallet/buy-item',
            headers={**headers, 'Idempotency-Key': 'buy-ticket-2'},
            json={'itemType': 'break_ticket', 'payWith': 'coins'},
        )
        assert b2.status_code == 409
        assert b2.json()['error']['code'] == 'BREAK_TICKET_CAP_REACHED'

        # 6. Dùng 1 Vé Phá Chuông trên phiên báo thức mới -> breakTickets về 0, phiên sang abandoned (0 EXP)
        s2 = client.post(
            '/v1/sessions',
            headers={**headers, 'Idempotency-Key': 'sess-t130-2'},
            json={
                'alarmId': 'primary_morning',
                'localSessionId': 'local-t130-2',
                'localDate': '2026-12-05',
                'questionId': q['questionId'],
                'questionRevision': q['questionRevision'],
                'startedAtUtc': datetime.now(timezone.utc).isoformat(),
            },
        ).json()
        u1 = client.post(
            '/v1/wallet/use-break-ticket',
            headers={**headers, 'Idempotency-Key': 'use-ticket-1'},
            json={'sessionId': s2['sessionId'], 'useCoinsDirectly': False},
        )
        assert u1.status_code == 200
        assert u1.json()['wallet']['breakTickets'] == 0
