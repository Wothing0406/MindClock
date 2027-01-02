from __future__ import annotations

from datetime import date, timedelta
from pathlib import Path

from fastapi.testclient import TestClient

from app.config import Settings
from app.db.base import build_engine, create_session_factory
from app.db.models import (
    AiWorkBackup,
    CommitmentGroup,
    CommitmentGroupMember,
    ExamMatrix,
    TimetableSlot,
    User,
)
from app.main import create_app


def _settings(tmp_path: Path) -> Settings:
    db_file = tmp_path / 't191.db'
    return Settings(
        app_env='test',
        database_url=f'sqlite:///{db_file}',
        gemini_mock_mode=True,
    )


def test_t191_force_update_backup_snapshot_and_daily_subject_picks(tmp_path: Path) -> None:
    cfg = _settings(tmp_path)
    app = create_app(cfg)
    ha = {'Authorization': 'Bearer dev:t191_a'}
    hb = {'Authorization': 'Bearer dev:t191_b'}

    with TestClient(app) as client:
        # TC-1: Unified webBuildId & minWebBuildId + safe androidVersionCode=2
        ver = client.get('/v1/app-version')
        assert ver.status_code == 200
        vb = ver.json()
        assert vb['webBuildId'] == '2027.01.03-t223'
        assert vb['minWebBuildId'] == '2027.01.03-t223'
        assert vb['forceWebUpdate'] is False
        assert vb['backupRequiredBeforeUpdate'] is False
        assert vb['androidVersionCode'] == 7

        assert client.get('/v1/me', headers=ha).status_code == 200
        assert client.get('/v1/me', headers=hb).status_code == 200

        # TC-2: Pre-update backup snapshot stored safely in AiWorkBackup
        snap = client.post(
            '/v1/app-version/backup-snapshot',
            headers=ha,
            json={
                'fromBuildId': '2026.12.10-t175',
                'snapshot': {'mc_last_subject': 'CONG_NGHE_CN', 'mindclock_draft_1': 'ok'},
            },
        )
        assert snap.status_code == 200
        assert snap.json()['backupId']

        # TC-3: Seed subjects, timetable, matrix exam date & group intersection
        eng = build_engine(cfg)
        sf = create_session_factory(eng)
        try:
            with sf() as db:
                ua = db.query(User).filter(User.auth_subject == 't191_a').first()
                ub = db.query(User).filter(User.auth_subject == 't191_b').first()
                assert ua and ub
                ua.selected_subjects_json = ['TOAN', 'VAT_LY', 'CONG_NGHE_CN']
                ub.selected_subjects_json = ['TOAN', 'CONG_NGHE_CN', 'CONG_NGHE_NN']

                soon = (date.today() + timedelta(days=3)).isoformat()
                db.add(
                    ExamMatrix(
                        owner_user_id=ua.id,
                        scope='personal',
                        subject_code='VAT_LY',
                        grade_level='Lớp 12',
                        title_vi='Kiểm tra Lý 12',
                        exam_date=soon,
                        status='active',
                    )
                )
                db.add(
                    TimetableSlot(
                        user_id=ua.id,
                        weekday=date.today().isoweekday(),
                        subject_code='VAT_LY',
                        position=0,
                    )
                )
                grp = CommitmentGroup(owner_id=ua.id, group_code='DP191A', name='Nhóm Đồng Thuận')
                db.add(grp)
                db.flush()
                db.add_all([
                    CommitmentGroupMember(group_id=grp.id, user_id=ua.id, role='owner', status='active'),
                    CommitmentGroupMember(group_id=grp.id, user_id=ub.id, role='member', status='active'),
                ])
                db.commit()
                gid = grp.id

                saved = db.query(AiWorkBackup).filter(AiWorkBackup.user_id == ua.id, AiWorkBackup.task_type == 'pre_update_snapshot').first()
                assert saved is not None
        finally:
            eng.dispose()

        # Personal daily-pick picks VAT_LY (exam in 3d +40, timetable today +30)
        dp = client.get('/v1/schedule/daily-pick', headers=ha)
        assert dp.status_code == 200
        assert dp.json()['recommended']['subjectCode'] == 'VAT_LY'
        assert 'Kiểm tra' in dp.json()['recommended']['reasonVi']

        # Group daily-subject only intersects TOAN & CONG_NGHE_CN (excludes VAT_LY and CONG_NGHE_NN!)
        gp = client.get(f'/v1/groups/{gid}/daily-subject', headers=hb)
        assert gp.status_code == 200
        common = set(gp.json()['commonSubjects'])
        assert common == {'TOAN', 'CONG_NGHE_CN'}
        assert gp.json()['recommended']['subjectCode'] in common
