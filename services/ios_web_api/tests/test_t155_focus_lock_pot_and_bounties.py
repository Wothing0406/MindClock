from __future__ import annotations

from pathlib import Path
import sys
from urllib.parse import unquote

from fastapi.testclient import TestClient

SERVICE_ROOT = Path(__file__).resolve().parents[1]
if str(SERVICE_ROOT) not in sys.path:
    sys.path.insert(0, str(SERVICE_ROOT))

from app.config import IosWebApiSettings  # noqa: E402
from app.main import create_ios_web_app  # noqa: E402


def _make_client(tmp_path: Path) -> TestClient:
    db_file = tmp_path / 't155_shared.db'
    cfg = IosWebApiSettings(
        app_env='test',
        database_url=f'sqlite+pysqlite:///{db_file.as_posix()}',
        redis_url='',
        local_auth_jwt_secret='shared-android-ios-secret-key-2026',  # type: ignore[arg-type]
        ios_shortcut_name='MindClock_Alarm',
        ios_shortcut_icloud_url='',
        ios_web_public_url='https://ios.ieltsoasis.site',
    )
    return TestClient(create_ios_web_app(cfg))


def _answer_payload_for_question(q_id: str) -> dict:
    if q_id == 'mc_ios_toan_mcq_01':
        return {'questionId': q_id, 'chosenOptionIndex': 0}
    if q_id == 'mc_ios_toan_tf_02':
        return {'questionId': q_id, 'trueFalseChoices': [True, False, True, True]}
    if q_id == 'mc_ios_toan_short_06':
        return {'questionId': q_id, 'shortAnswerText': '12'}
    if q_id == 'mc_ios_vatly_short_03':
        return {'questionId': q_id, 'shortAnswerText': '3'}
    if q_id == 'mc_ios_vatly_mcq_07':
        return {'questionId': q_id, 'chosenOptionIndex': 0}
    if q_id == 'mc_ios_anh_mcq_04':
        return {'questionId': q_id, 'chosenOptionIndex': 0}
    if q_id == 'mc_ios_hoa_short_05':
        return {'questionId': q_id, 'shortAnswerText': '8,2'}
    return {'questionId': q_id, 'chosenOptionIndex': 0}


def test_t155_auto_shortcut_ics_and_focus_shift_90s_checkout(tmp_path: Path) -> None:
    with _make_client(tmp_path) as client:
        reg = client.post(
            '/api/v1/auth/register',
            json={
                'email': 'lan12@mindclock.vn',
                'password': 'MindClock@2026',
                'alias': 'Lan 12A1',
                'gradeBand': 'Lớp 12',
            },
        )
        assert reg.status_code == 201
        token = reg.json()['data']['idToken']
        headers = {'Authorization': f'Bearer {token}'}

        al = client.post(
            '/api/v1/alarms',
            headers=headers,
            json={
                'localTime': '06:15',
                'weekdays': [1, 2, 3, 4, 5],
                'enabled': True,
                'label': 'Ôn Toán sớm',
                'subjectCode': 'TOAN',
            },
        )
        assert al.status_code == 201
        alarm_data = al.json()['data']
        decoded_sc = unquote(alarm_data['shortcutUrl'])
        assert f"?shortcutConfirmed=1&alarmId={alarm_data['alarmId']}" in decoded_sc

        ics_res = client.get(f"{alarm_data['icsDownloadUrl']}?token={token}")
        assert ics_res.status_code == 200
        assert 'BEGIN:VALARM' in ics_res.text
        assert 'Ôn Toán sớm' in ics_res.text

        # Lát 1A: Ca học treo máy / quá 90 giây chốt ca -> 0 phút & 0 Xu
        s1 = client.post(
            '/api/v1/focus-shifts/start',
            headers=headers,
            json={
                'subjectCode': 'TOAN',
                'topicId': 'khao_sat_ham_so',
                'plannedMinutes': 25,
            },
        )
        assert s1.status_code == 201
        shift1 = s1.json()['data']
        assert shift1['chatLocked'] is True

        co1 = client.post(
            f"/api/v1/focus-shifts/{shift1['shiftId']}/open-checkout",
            headers=headers,
        )
        assert co1.status_code == 200
        assert co1.json()['data']['checkoutWindowSeconds'] == 90
        q_list1 = co1.json()['data']['questions']
        assert len(q_list1) == 3

        sub_expired = client.post(
            f"/api/v1/focus-shifts/{shift1['shiftId']}/submit",
            headers=headers,
            json={
                'elapsedSeconds': 95,
                'answers': [_answer_payload_for_question(q['questionId']) for q in q_list1],
            },
        )
        assert sub_expired.status_code == 200
        exp_data = sub_expired.json()['data']
        assert exp_data['timedOut'] is True
        assert exp_data['awardedMinutes'] == 0
        assert exp_data['awardedCoins'] == 0

        # Lát 1B: Giải đúng 3/3 câu trong 42 giây -> cộng đủ 25 phút học thật & +25 Xu
        s2 = client.post(
            '/api/v1/focus-shifts/start',
            headers=headers,
            json={
                'subjectCode': 'TOAN',
                'topicId': 'nguyen_ham_tich_phan',
                'plannedMinutes': 25,
            },
        )
        shift2_id = s2.json()['data']['shiftId']
        co2 = client.post(f'/api/v1/focus-shifts/{shift2_id}/open-checkout', headers=headers)
        q_list2 = co2.json()['data']['questions']

        sub_ok = client.post(
            f'/api/v1/focus-shifts/{shift2_id}/submit',
            headers=headers,
            json={
                'elapsedSeconds': 42,
                'answers': [_answer_payload_for_question(q['questionId']) for q in q_list2],
            },
        )
        assert sub_ok.status_code == 200
        ok_data = sub_ok.json()['data']
        assert ok_data['correctCount'] == 3
        assert ok_data['awardedMinutes'] == 25
        assert ok_data['awardedCoins'] == 25

        hub = client.get('/api/v1/hub', headers=headers).json()['data']
        assert hub['todayFocusMinutes'] == 25
        assert hub['walletCoins'] == 55


def test_t155_group_pot_20_coins_and_mistake_rescue_15_coins(tmp_path: Path) -> None:
    with _make_client(tmp_path) as client:
        ra = client.post(
            '/api/v1/auth/register',
            json={
                'email': 'nam12@mindclock.vn',
                'password': 'MindClock@2026',
                'alias': 'Nam 12A',
                'gradeBand': 'Lớp 12',
            },
        ).json()['data']
        rb = client.post(
            '/api/v1/auth/register',
            json={
                'email': 'vy12@mindclock.vn',
                'password': 'MindClock@2026',
                'alias': 'Vy 12A',
                'gradeBand': 'Lớp 12',
            },
        ).json()['data']
        ha = {'Authorization': f"Bearer {ra['idToken']}"}
        hb = {'Authorization': f"Bearer {rb['idToken']}"}

        grp = client.post(
            '/api/v1/groups',
            headers=ha,
            json={'name': 'Đội 9+ Khối A', 'petName': 'Mầm Lửa'},
        ).json()['data']
        client.post('/api/v1/groups/join-code', headers=hb, json={'groupCode': grp['groupCode']})

        # 1. Nam mở kèo hẹn học góp Hũ Kèo 20 Xu (30 -> 10 Xu, Hũ = 20 Xu)
        sched = client.post(
            f"/api/v1/groups/{grp['groupId']}/schedules",
            headers=ha,
            json={
                'localTime': '20:00',
                'weekdays': [1, 2, 3, 4, 5, 6, 7],
                'subjectCode': 'TOAN',
                'label': 'Tối cày Toán',
                'stakeCoins': 20,
            },
        )
        assert sched.status_code == 201
        s_data = sched.json()['data']
        assert s_data['potTotalCoins'] == 20
        assert s_data['walletCoins'] == 10

        # Nam hiện chỉ còn 10 Xu -> thử mở thêm kèo 20 Xu bị chặn 422 INSUFFICIENT_COINS
        too_poor = client.post(
            f"/api/v1/groups/{grp['groupId']}/schedules",
            headers=ha,
            json={
                'localTime': '21:30',
                'weekdays': [1, 2, 3],
                'subjectCode': 'VAT_LY',
                'label': 'Kèo phụ',
                'stakeCoins': 20,
            },
        )
        assert too_poor.status_code == 422
        assert too_poor.json()['error']['code'] == 'INSUFFICIENT_COINS'

        # 2. Vy nhận kèo -> góp thêm 20 Xu vào Hũ Kèo (Hũ tăng lên 40 Xu, ví Vy 30 -> 10 Xu)
        acc = client.post(
            f"/api/v1/group-schedules/{s_data['scheduleId']}/accept",
            headers=hb,
            json={'conflictResolution': 'check'},
        )
        assert acc.status_code == 200
        assert acc.json()['data']['potTotalCoins'] == 40
        assert acc.json()['data']['walletCoins'] == 10

        # 3. Nam đăng câu Toán vừa vướng lên Bảng Cứu Bồ Lỗi Sai (+15 Xu)
        bounty_res = client.post(
            f"/api/v1/groups/{grp['groupId']}/bounties",
            headers=ha,
            json={'questionId': 'mc_ios_toan_mcq_01', 'noteVi': 'Mình nhầm dấu đạo hàm'},
        )
        assert bounty_res.status_code == 201
        bounty = bounty_res.json()['data']
        assert bounty['rewardCoins'] == 15
        assert bounty['status'] == 'open'

        # Tự cứu câu của chính mình -> bị chặn 422 SELF_RESCUE_FORBIDDEN
        self_try = client.post(
            f"/api/v1/groups/{grp['groupId']}/bounties/{bounty['bountyId']}/rescue",
            headers=ha,
            json={
                'chosenOptionIndex': 0,
                'explanationVi': 'Đạo hàm bằng 0 tại x=-1 nên cực đại bằng 4.',
            },
        )
        assert self_try.status_code == 422
        assert self_try.json()['error']['code'] == 'SELF_RESCUE_FORBIDDEN'

        # Vy chọn sai đáp án -> bị chặn 422 WRONG_RESCUE_ANSWER
        wrong_try = client.post(
            f"/api/v1/groups/{grp['groupId']}/bounties/{bounty['bountyId']}/rescue",
            headers=hb,
            json={
                'chosenOptionIndex': 2,
                'explanationVi': 'Thử chọn phương án C xem sao.',
            },
        )
        assert wrong_try.status_code == 422
        assert wrong_try.json()['error']['code'] == 'WRONG_RESCUE_ANSWER'

        # Vy giải đúng + viết lời giải rõ ràng -> nhận +15 Xu (ví Vy từ 10 -> 25 Xu)
        rescue_ok = client.post(
            f"/api/v1/groups/{grp['groupId']}/bounties/{bounty['bountyId']}/rescue",
            headers=hb,
            json={
                'chosenOptionIndex': 0,
                'explanationVi': 'Tính y\' = 3x² - 3 = 0 ra x = -1 là cực đại, thay vào y(-1) = 4 nhé!',
            },
        )
        assert rescue_ok.status_code == 200
        r_data = rescue_ok.json()['data']
        assert r_data['rewardCoins'] == 15
        assert r_data['walletCoins'] == 25
        assert r_data['bounty']['status'] == 'rescued'
        assert r_data['bounty']['rescuerAlias'] == 'Vy 12A'

        # 4. Vy hoàn thành bài báo thức sáng -> nhận 30 Xu bài sáng + hoàn Hũ Kèo 20 Xu + 10 Xu thưởng = +60 Xu (25 -> 85 Xu)
        sub_wake = client.post(
            '/api/v1/challenges/submit',
            headers=hb,
            json={
                'alarmId': acc.json()['data']['alarmId'],
                'questionId': 'mc_ios_toan_mcq_01',
                'clientAttemptId': 'vy_wake_att_01',
                'chosenOptionIndex': 0,
            },
        )
        assert sub_wake.status_code == 200
        assert sub_wake.json()['data']['totalCoins'] == 85
