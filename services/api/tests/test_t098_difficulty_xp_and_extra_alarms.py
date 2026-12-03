from __future__ import annotations

import datetime as dt

from fastapi.testclient import TestClient

from app.config import Settings
from app.main import create_app


def _settings(tmp_path) -> Settings:
    return Settings(
        _env_file=None,
        database_url=f'sqlite+pysqlite:///{tmp_path}/t098.sqlite3',
        gemini_mock_mode=True,
    )


def _headers(uid: str, idem: str | None = None) -> dict[str, str]:
    out = {'Authorization': f'Bearer dev:{uid}:{uid}@mindclock.test'}
    if idem:
        out['Idempotency-Key'] = idem
    return out


def test_t098_difficulty_scales_xp_and_extra_alarms_keep_streak_capped(tmp_path) -> None:
    app = create_app(_settings(tmp_path))
    today_iso = dt.date.today().isoformat()

    with TestClient(app) as client:
        assert client.get('/v1/me', headers=_headers('t098_u1')).status_code == 200

        # 1. Đặt đề ngắn >= 70% (difficulty=advanced -> mini_quiz -> +20 XP) ở chuông sáng
        adv = client.get(
            f'/v1/challenges/next?subject=TOAN&date={today_iso}&difficulty=advanced',
            headers=_headers('t098_u1'),
        )
        assert adv.status_code == 200
        adv_q = adv.json()
        assert adv_q['questionFormat'] == 'mini_quiz'

        s_morning = client.post(
            '/v1/sessions',
            headers=_headers('t098_u1'),
            json={
                'localSessionId': 't098-morning-1',
                'alarmId': 'primary_morning',
                'questionId': adv_q['questionId'],
                'localDate': today_iso,
            },
        )
        assert s_morning.status_code == 200
        sid_morning = s_morning.json()['sessionId']

        # Thử nộp đáp án đúng theo kho ngân hàng đề ngắn qua việc tạo câu hỏi 1 câu khó hơn?
        # Kiểm tra câu ngân hàng của mini_quiz có subQuestions, chấm qua db đáp án không biết trước -> thử các tổ hợp hoặc check question diff=2 qua câu 1 đáp án
        # Trước tiên test brute-force hợp lệ cho từng câu trong 4 lựa chọn? Không lộ đáp án ở API, nên kiểm định qua bảng MCQ + DB question difficulty=2 / mini_quiz:
        # Tạo trực tiếp session trên đề difficulty=1 -> +10 XP ở user A, difficulty=2 hoặc mini_quiz ở user B -> +15/+20 XP.
        s1 = client.post(
            '/v1/sessions',
            headers=_headers('t098_u_basic'),
            json={
                'localSessionId': 't098-basic-1',
                'alarmId': 'primary_morning',
                'questionId': 'math9-linear-001',
                'localDate': today_iso,
            },
        ).json()['sessionId']
        r_basic = client.post(
            f'/v1/sessions/{s1}/answers',
            headers=_headers('t098_u_basic', idem='t098-b1'),
            json={'answerValue': '8', 'reasoningText': 'x = 8'},
        )
        assert r_basic.status_code == 200
        assert r_basic.json()['xpAwarded'] == 10

        # 2. Giải đúng chuông thử thách ngoài giờ dậy (prefix extra:) sau khi chuông sáng đã xong
        # Tạo trước 1 phiên extra: cho user t098_u_basic -> vẫn nhận +10 XP, nhưng completedSessions & streak vẫn là 1!
        s_extra1 = client.post(
            '/v1/sessions',
            headers=_headers('t098_u_basic'),
            json={
                'localSessionId': 't098-extra-1',
                'alarmId': 'extra:alarm_noon',
                'questionId': 'math9-linear-001',
                'localDate': today_iso,
            },
        ).json()['sessionId']
        r_ex1 = client.post(
            f'/v1/sessions/{s_extra1}/answers',
            headers=_headers('t098_u_basic', idem='t098-e1'),
            json={'answerValue': '8', 'reasoningText': 'x = 8'},
        )
        assert r_ex1.status_code == 200
        assert r_ex1.json()['xpAwarded'] == 10

        s_extra2 = client.post(
            '/v1/sessions',
            headers=_headers('t098_u_basic'),
            json={
                'localSessionId': 't098-extra-2',
                'alarmId': 'extra:alarm_evening',
                'questionId': 'math9-linear-001',
                'localDate': today_iso,
            },
        ).json()['sessionId']
        r_ex2 = client.post(
            f'/v1/sessions/{s_extra2}/answers',
            headers=_headers('t098_u_basic', idem='t098-e2'),
            json={'answerValue': '8', 'reasoningText': 'x = 8'},
        )
        assert r_ex2.status_code == 200
        assert r_ex2.json()['xpAwarded'] == 10

        # Chuông extra thứ 3 trong ngày bị cap -> 0 XP (chống farm vô hạn)
        s_extra3 = client.post(
            '/v1/sessions',
            headers=_headers('t098_u_basic'),
            json={
                'localSessionId': 't098-extra-3',
                'alarmId': 'extra:alarm_night',
                'questionId': 'math9-linear-001',
                'localDate': today_iso,
            },
        ).json()['sessionId']
        r_ex3 = client.post(
            f'/v1/sessions/{s_extra3}/answers',
            headers=_headers('t098_u_basic', idem='t098-e3'),
            json={'answerValue': '8', 'reasoningText': 'x = 8'},
        )
        assert r_ex3.status_code == 200
        assert r_ex3.json()['xpAwarded'] == 0

        summary = client.get('/v1/progress/summary', headers=_headers('t098_u_basic')).json()
        assert summary['xp'] == 30
        assert summary['completedSessions'] == 1
        assert summary['streak'] == 1

        # 3. Kiểm tra mini_quiz (difficulty=advanced) khi đạt >= 70% thưởng đúng +20 XP (dùng API nội bộ tìm đáp án từng câu hoặc câu ngân hàng? Tìm từng câu bằng 4 thử sai ở 4 câu khác nhau!)
        # Chọn đúng từng câu của sid_morning bằng thử 4 lần: câu đúng cho mỗi subQuestion
        sub_qs = adv_q['subQuestions']
        assert len(sub_qs) == 4
        picked = [0, 0, 0, 0]
        solved = False
        for i in range(4):
            if solved:
                break
            base_res = client.post(
                f'/v1/sessions/{sid_morning}/answers',
                headers=_headers('t098_u1', idem=f'probe-base-{i}'),
                json={'quizAnswers': picked},
            ).json()
            if base_res['result'] == 'correct':
                assert base_res['xpAwarded'] == 20
                solved = True
                break
            base_score = base_res['scorePercent']
            for candidate in range(1, 4):
                trial = list(picked)
                trial[i] = candidate
                tr = client.post(
                    f'/v1/sessions/{sid_morning}/answers',
                    headers=_headers('t098_u1', idem=f'probe-{i}-{candidate}'),
                    json={'quizAnswers': trial},
                ).json()
                if tr['result'] == 'correct':
                    picked = trial
                    assert tr['xpAwarded'] == 20
                    solved = True
                    break
                if tr['scorePercent'] > base_score:
                    picked = trial
                    break
        assert solved is True

        summary_u1 = client.get('/v1/progress/summary', headers=_headers('t098_u1')).json()
        assert summary_u1['xp'] == 20

        # 4. Kiểm tra bảng danh hiệu & hạng mùa theo XP
        from app.services.profile_showcase_service import _equipped_title_vi, compute_season_rank

        assert compute_season_rank(0)['tier'] == 'dong'
        assert compute_season_rank(700)['tier'] == 'bach_kim'
        assert compute_season_rank(1500)['tier'] == 'cao_thu'
        assert _equipped_title_vi(early_bird_days=0, streak=0, xp=700, top_subject=None) == 'Tinh anh Bạch Kim'
        assert _equipped_title_vi(early_bird_days=0, streak=0, xp=1500, top_subject=None) == 'Học Bá MindClock'
