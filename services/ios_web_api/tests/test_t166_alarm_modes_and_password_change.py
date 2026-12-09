from __future__ import annotations

from pathlib import Path
from fastapi.testclient import TestClient

from app.config import IosWebApiSettings
from app.main import create_ios_web_app


def test_t166_two_mode_alarms_10_subjects_and_password_change(tmp_path: Path) -> None:
    db_file = tmp_path / 't166_test.db'
    cfg = IosWebApiSettings(
        app_env='test',
        database_url=f'sqlite:///{db_file.as_posix()}',
        local_auth_jwt_secret='t166_test_jwt_secret_key_for_alarm_modes_32chars',
        ios_web_public_url='https://mindclock.online',
    )
    with TestClient(create_ios_web_app(cfg)) as client:
        _run_t166_flow(client)


def _run_t166_flow(client: TestClient) -> None:

    reg = client.post(
        '/api/v1/auth/register',
        json={
            'email': 'hocsinh12.t166@gmail.com',
            'password': 'MindClock@2026!',
            'alias': 'Minh T166',
            'gradeBand': 'Lớp 12',
            'selectedSubjects': ['TOAN', 'SINH_HOC', 'GDKT_PL'],
        },
    )
    assert reg.status_code == 201
    tok = reg.json()['data']['idToken']
    headers = {'Authorization': f'Bearer {tok}'}

    # 1. Hub trả đủ 10 môn THPT trong topicCatalog
    hub = client.get('/api/v1/hub', headers=headers)
    assert hub.status_code == 200
    catalog = hub.json()['data']['topicCatalog']
    for code in (
        'TOAN',
        'VAT_LY',
        'HOA_HOC',
        'SINH_HOC',
        'NGU_VAN',
        'TIENG_ANH',
        'LICH_SU',
        'DIA_LY',
        'TIN_HOC',
        'GDKT_PL',
    ):
        assert code in catalog
        assert len(catalog[code]) >= 3

    # 2. Tạo Báo thức Sáng Chính (challengeMode='mini_quiz') & Báo thức phụ (challengeMode='normal', snoozeMinutes=5)
    a_challenge = client.post(
        '/api/v1/alarms',
        headers={**headers, 'Idempotency-Key': 't166_alm_challenge_1'},
        json={
            'localTime': '05:45',
            'weekdays': [1, 2, 3, 4, 5, 6],
            'enabled': True,
            'label': 'Báo thức Sáng Chính',
            'subjectCode': 'SINH_HOC',
            'challengeMode': 'mini_quiz',
        },
    )
    assert a_challenge.status_code == 201
    ch_data = a_challenge.json()['data']
    assert ch_data['challengeMode'] == 'mini_quiz'
    assert ch_data['snoozeMinutes'] is None
    assert ch_data['subjectCode'] == 'SINH_HOC'

    a_normal = client.post(
        '/api/v1/alarms',
        headers={**headers, 'Idempotency-Key': 't166_alm_normal_1'},
        json={
            'localTime': '13:30',
            'weekdays': [1, 2, 3, 4, 5],
            'enabled': True,
            'label': 'Nghỉ trưa dậy đi học',
            'subjectCode': 'AUTO',
            'challengeMode': 'normal',
            'snoozeMinutes': 5,
        },
    )
    assert a_normal.status_code == 201
    nm_data = a_normal.json()['data']
    assert nm_data['challengeMode'] == 'normal'
    assert nm_data['snoozeMinutes'] == 5

    # 3. Chỉnh sửa Báo thức từ challenge -> normal và ngược lại
    patched = client.patch(
        f"/api/v1/alarms/{ch_data['alarmId']}",
        headers=headers,
        json={
            'localTime': '06:00',
            'weekdays': [1, 2, 3, 4, 5, 6, 7],
            'enabled': True,
            'label': 'Báo thức Sáng Chính',
            'subjectCode': 'GDKT_PL',
            'challengeMode': 'short_review',
        },
    )
    assert patched.status_code == 200
    assert patched.json()['data']['localTime'] == '06:00'
    assert patched.json()['data']['challengeMode'] == 'short_review'
    assert patched.json()['data']['subjectCode'] == 'GDKT_PL'

    # 4. Đổi mật khẩu khi đang đăng nhập
    wrong_pw = client.post(
        '/api/v1/auth/password/change',
        headers=headers,
        json={
            'currentPassword': 'WrongPassword@123',
            'newPassword': 'NewMindClock@2027!',
        },
    )
    assert wrong_pw.status_code == 401

    ok_pw = client.post(
        '/api/v1/auth/password/change',
        headers=headers,
        json={
            'currentPassword': 'MindClock@2026!',
            'newPassword': 'NewMindClock@2027!',
        },
    )
    assert ok_pw.status_code == 200
    assert ok_pw.json()['data']['changed'] is True

    relogin = client.post(
        '/api/v1/auth/login',
        json={
            'email': 'hocsinh12.t166@gmail.com',
            'password': 'NewMindClock@2027!',
        },
    )
    assert relogin.status_code == 200
