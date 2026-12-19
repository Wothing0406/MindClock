from __future__ import annotations

from datetime import datetime, timedelta, timezone
from pathlib import Path
from zoneinfo import ZoneInfo

from fastapi.testclient import TestClient

from app.config import Settings
from app.db.base import build_engine, create_session_factory
from app.db.models import Alarm, CommitmentGroup, CommitmentGroupMember, ExamMatrixCell, User
from app.main import create_app

VN_TZ = ZoneInfo('Asia/Ho_Chi_Minh')


def _settings(tmp_path: Path) -> Settings:
    db_file = tmp_path / 't189_sprint.db'
    return Settings(
        app_env='test',
        database_url=f'sqlite:///{db_file}',
        gemini_mock_mode=True,
    )


def test_t189_group_sprint_70_30_enroll_conflict_reschedule_leave_and_archive(tmp_path: Path) -> None:
    cfg = _settings(tmp_path)
    app = create_app(cfg)
    ha = {'Authorization': 'Bearer dev:t189_a'}
    hb = {'Authorization': 'Bearer dev:t189_b'}
    hc = {'Authorization': 'Bearer dev:t189_c'}

    with TestClient(app) as client:
        assert client.get('/v1/me', headers=ha).status_code == 200
        assert client.get('/v1/me', headers=hb).status_code == 200
        assert client.get('/v1/me', headers=hc).status_code == 200

        # Create valid Toán matrix with multiple topics -> confirm active
        parsed = client.post(
            '/v1/matrices/parse',
            headers=ha,
            json={
                'subjectCode': 'TOAN',
                'gradeLevel': 'Lớp 12',
                'titleVi': 'GK1 Toán 12',
                'rawText': (
                    'Ma trận giữa kì 1 Toán 12:\n'
                    '1. Đạo hàm và cực trị hàm số - 3 điểm\n'
                    '2. Tiệm cận đồ thị hàm số - 2 điểm\n'
                    '3. Vectơ và hệ trục tọa độ Oxyz - 3 điểm\n'
                    '4. Xác suất có điều kiện Bayes - 2 điểm\n'
                ),
            },
        )
        assert parsed.status_code == 200
        matrix = parsed.json()['matrix']
        cell_ids = [c['id'] for c in matrix['cells']]
        assert client.post(
            f"/v1/matrices/{matrix['id']}/confirm",
            headers=ha,
            json={'confirmedCellIds': cell_ids},
        ).status_code == 200

        # Set up group with A, B (TOAN) and C (no TOAN), plus personal alarm for B at 19:35 (conflict)
        eng = build_engine(cfg)
        sf = create_session_factory(eng)
        try:
            with sf() as db:
                ua = db.query(User).filter(User.auth_subject == 't189_a').first()
                ub = db.query(User).filter(User.auth_subject == 't189_b').first()
                uc = db.query(User).filter(User.auth_subject == 't189_c').first()
                assert ua and ub and uc
                ua.selected_subjects_json = ['TOAN', 'VAT_LY', 'HOA_HOC']
                ub.selected_subjects_json = ['TOAN', 'VAT_LY', 'HOA_HOC']
                uc.selected_subjects_json = ['NGU_VAN', 'LICH_SU', 'DIA_LY']

                grp = CommitmentGroup(owner_id=ua.id, group_code='SPR189', name='Nhóm Toán Lý')
                db.add(grp)
                db.flush()
                db.add_all([
                    CommitmentGroupMember(group_id=grp.id, user_id=ua.id, role='owner', status='active'),
                    CommitmentGroupMember(group_id=grp.id, user_id=ub.id, role='member', status='active'),
                    CommitmentGroupMember(group_id=grp.id, user_id=uc.id, role='member', status='active'),
                ])
                personal_alarm = Alarm(
                    user_id=ub.id,
                    local_time='19:35',
                    time_zone='Asia/Ho_Chi_Minh',
                    weekdays_json=[1, 2, 3],
                    enabled=True,
                    challenge_mode='normal',
                )
                db.add(personal_alarm)
                db.commit()
                gid = grp.id
                personal_alarm_id = personal_alarm.id
        finally:
            eng.dispose()

        # TC-1: Create 6-day sprint -> 4 focus days (70%) + 2 review_mix days (30%)
        future_start = (datetime.now(VN_TZ).date() + timedelta(days=2)).isoformat()
        sp_res = client.post(
            f'/v1/groups/{gid}/sprints',
            headers=ha,
            json={
                'matrixId': matrix['id'],
                'alarmTime': '19:30',
                'startDate': future_start,
                'daysCount': 6,
                'durationMinutes': 45,
            },
        )
        assert sp_res.status_code == 200
        sp = sp_res.json()['sprint']
        assert len(sp['days']) == 6
        assert sp['streakEligible'] is True
        focus_days = [d for d in sp['days'] if d['phase'] == 'focus']
        mix_days = [d for d in sp['days'] if d['phase'] == 'review_mix']
        assert len(focus_days) == 4
        assert len(mix_days) == 2

        # TC-3: User C (different track) tries to enroll -> 403 TRACK_MISMATCH
        en_c = client.post(
            f"/v1/sprints/{sp['id']}/enroll",
            headers=hc,
            json={'overrideConflict': True},
        )
        assert en_c.status_code == 403
        assert en_c.json()['error']['code'] == 'TRACK_MISMATCH'

        # TC-4: User B has personal alarm at 19:35 (±15m of 19:30) -> 409 ALARM_CONFLICT
        en_b_conf = client.post(
            f"/v1/sprints/{sp['id']}/enroll",
            headers=hb,
            json={'overrideConflict': False},
        )
        assert en_b_conf.status_code == 409
        assert en_b_conf.json()['error']['code'] == 'ALARM_CONFLICT'

        # TC-2: User B overrides conflict -> enrolled & receives matrix-bound alarm payload
        en_b_ok = client.post(
            f"/v1/sprints/{sp['id']}/enroll",
            headers=hb,
            json={'overrideConflict': True},
        )
        assert en_b_ok.status_code == 200
        payload_b = en_b_ok.json()
        assert payload_b['matrixId'] == matrix['id']
        assert payload_b['alarmTime'] == '19:30'
        assert len(payload_b['days']) == 6
        b_group_alarm_id = payload_b['alarmId']

        # Reschedule day 1 -> succeeds (2/week cap)
        rs1 = client.post(
            f"/v1/sprints/{sp['id']}/reschedule",
            headers=ha,
            json={'dayIndex': 1, 'newAlarmTime': '20:00'},
        )
        assert rs1.status_code == 200
        assert rs1.json()['sprint']['alarmTime'] == '20:00'
        assert rs1.json()['sprint']['reschedulesRemainingWeek'] == 1

        rs2 = client.post(
            f"/v1/sprints/{sp['id']}/reschedule",
            headers=ha,
            json={'dayIndex': 2, 'newAlarmTime': '20:15'},
        )
        assert rs2.status_code == 200
        rs3 = client.post(
            f"/v1/sprints/{sp['id']}/reschedule",
            headers=ha,
            json={'dayIndex': 3, 'newAlarmTime': '20:30'},
        )
        assert rs3.status_code == 429
        assert rs3.json()['error']['code'] == 'RESCHEDULE_LIMIT_REACHED'

        # Board visibility
        board = client.get(f"/v1/sprints/{sp['id']}/board", headers=hb)
        assert board.status_code == 200
        assert board.json()['enrollmentSummary']['enrolledCount'] == 1

        # Late night sprint (23:45) -> streakEligible False
        late_res = client.post(
            f'/v1/groups/{gid}/sprints',
            headers=ha,
            json={
                'matrixId': matrix['id'],
                'alarmTime': '23:45',
                'startDate': future_start,
                'daysCount': 3,
            },
        )
        assert late_res.status_code == 200
        assert late_res.json()['sprint']['streakEligible'] is False
        assert '23h30' in late_res.json()['sprint']['lateNightNoticeVi']

        # TC-7: User B leaves sprint -> disables group alarm, keeps personal alarm enabled
        lv = client.post(f"/v1/sprints/{sp['id']}/leave", headers=hb)
        assert lv.status_code == 200
        eng2 = build_engine(cfg)
        sf2 = create_session_factory(eng2)
        try:
            with sf2() as db:
                pa = db.query(Alarm).filter(Alarm.id == personal_alarm_id).first()
                ga = db.query(Alarm).filter(Alarm.id == b_group_alarm_id).first()
                assert pa is not None and pa.enabled is True
                assert ga is not None and ga.enabled is False
        finally:
            eng2.dispose()

        # TC-5: Re-enroll A, then archive-and-clean matrix -> detaches sprint & disables A's linked alarm
        en_a = client.post(
            f"/v1/sprints/{sp['id']}/enroll",
            headers=ha,
            json={'overrideConflict': True},
        )
        assert en_a.status_code == 200
        a_alarm_id = en_a.json()['alarmId']

        cl = client.post(f"/v1/matrices/{matrix['id']}/archive-and-clean", headers=ha)
        assert cl.status_code == 200
        eng3 = build_engine(cfg)
        sf3 = create_session_factory(eng3)
        try:
            with sf3() as db:
                aa = db.query(Alarm).filter(Alarm.id == a_alarm_id).first()
                assert aa is not None and aa.enabled is False
        finally:
            eng3.dispose()
