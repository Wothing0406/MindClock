from __future__ import annotations

from pathlib import Path

from fastapi.testclient import TestClient

from app.config import Settings
from app.db.base import build_engine, create_session_factory
from app.db.models import CommitmentGroup, CommitmentGroupMember, ExamMatrix, ExamMatrixCell, User
from app.main import create_app


def _settings(tmp_path: Path) -> Settings:
    db_file = tmp_path / 't188_chat.db'
    return Settings(
        app_env='test',
        database_url=f'sqlite:///{db_file}',
        gemini_mock_mode=True,
    )


def test_t188_pixel_chat_lock_lobby_privacy_and_receipt_2330(tmp_path: Path) -> None:
    cfg = _settings(tmp_path)
    app = create_app(cfg)
    ha = {'Authorization': 'Bearer dev:t188_a'}
    hb = {'Authorization': 'Bearer dev:t188_b'}

    with TestClient(app) as client:
        assert client.get('/v1/me', headers=ha).status_code == 200
        assert client.get('/v1/me', headers=hb).status_code == 200

        eng = build_engine(cfg)
        sf = create_session_factory(eng)
        try:
            with sf() as db:
                ua = db.query(User).filter(User.auth_subject == 't188_a').first()
                assert ua is not None
                grp = CommitmentGroup(owner_id=ua.id, group_code='CHT188', name='Bàn Gỗ Pixel')
                db.add(grp)
                db.flush()
                db.add(CommitmentGroupMember(group_id=grp.id, user_id=ua.id, role='owner', status='active'))

                # Public lobby template containing sensitive text/email to test sanitization
                m = ExamMatrix(
                    owner_user_id=ua.id,
                    scope='community_template',
                    subject_code='TOAN',
                    grade_level='Lớp 12',
                    title_vi='Mẫu Toán liên hệ student@example.com',
                    source_file_name='secret_school_scan.pdf',
                    source_text='NOI DUNG GOC MAT KHONG DUOC LO',
                    status='active',
                )
                db.add(m)
                db.flush()
                db.add(
                    ExamMatrixCell(
                        matrix_id=m.id,
                        order_index=0,
                        topic_id='dao_ham',
                        topic_title_vi='Đạo hàm & cực trị',
                        weight_points=3.0,
                        user_confirmed=True,
                    )
                )
                db.commit()
                gid = grp.id
        finally:
            eng.dispose()

        # TC-1: Free chat during focus_running -> 403 CHAT_LOCKED_DURING_FOCUS
        blocked = client.post(
            f'/v1/groups/{gid}/chat/messages',
            headers=ha,
            json={'phase': 'focus_running', 'textVi': 'Ê làm câu 2 chưa?'},
        )
        assert blocked.status_code == 403
        assert blocked.json()['error']['code'] == 'CHAT_LOCKED_DURING_FOCUS'

        # TC-2: 3 one-tap signals allowed during focus_running
        for sig in ('focusing', 'cheer', 'break5'):
            ok = client.post(
                f'/v1/groups/{gid}/chat/messages',
                headers=ha,
                json={'phase': 'focus_running', 'signalKey': sig},
            )
            assert ok.status_code == 200
            assert ok.json()['message']['isOneTap'] is True

        # Non-member cannot read group chat
        assert client.get(f'/v1/groups/{gid}/chat/messages', headers=hb).status_code == 403

        # Free chat allowed in tea_break
        tea = client.post(
            f'/v1/groups/{gid}/chat/messages',
            headers=ha,
            json={'phase': 'tea_break', 'textVi': 'Xong ca rồi anh em ơi!'},
        )
        assert tea.status_code == 200

        # TC-3: Lobby matrix template strips source_text, source_file_name & emails
        lobby = client.get('/v1/lobby/matrix-templates', headers=hb)
        assert lobby.status_code == 200
        items = lobby.json()['items']
        assert len(items) == 1
        tpl = items[0]
        assert 'source_text' not in tpl
        assert 'sourceText' not in tpl
        assert 'sourceFileName' not in tpl
        assert 'student@example.com' not in tpl['titleVi']
        assert 'NOI DUNG GOC' not in str(tpl)

        # TC-4: Receipt ending at 23:45 VN (+07:00) -> saves minutes, streakBonusAwarded=False
        late = client.post(
            '/v1/shifts/receipt',
            headers=ha,
            json={
                'shiftId': 's_late',
                'startedAtIso': '2026-12-19T23:00:00+07:00',
                'endedAtIso': '2026-12-19T23:45:00+07:00',
                'subjectLabelVi': 'Vật lí',
                'matrixTitleVi': 'GK1 Vật lí 12',
                'burnedMinutes': 45,
                'correctCount': 3,
                'totalCount': 3,
                'brokenArmorCells': ['Từ trường'],
                'companions': ['Minh', 'Lan'],
            },
        )
        assert late.status_code == 200
        r_late = late.json()['receipt']
        assert r_late['burnedMinutes'] == 45
        assert r_late['streakBonusAwarded'] is False
        assert '23h30' in r_late['noteVi']

        # Daytime receipt -> streakBonusAwarded=True
        day = client.post(
            '/v1/shifts/receipt',
            headers=ha,
            json={
                'shiftId': 's_day',
                'startedAtIso': '2026-12-19T19:00:00+07:00',
                'endedAtIso': '2026-12-19T19:45:00+07:00',
                'subjectLabelVi': 'Toán',
                'matrixTitleVi': 'GK1 Toán 12',
                'burnedMinutes': 45,
                'correctCount': 3,
                'totalCount': 3,
                'brokenArmorCells': ['Đạo hàm'],
                'companions': ['An'],
            },
        )
        assert day.status_code == 200
        assert day.json()['receipt']['streakBonusAwarded'] is True
