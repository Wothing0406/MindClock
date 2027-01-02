from __future__ import annotations

from datetime import datetime, timezone
from pathlib import Path
from zoneinfo import ZoneInfo

from fastapi.testclient import TestClient
from sqlalchemy import select

from app.config import IosWebApiSettings
from app.db import CommitmentPetCare, EvolvingFirestoreDoc, TimetableSlot, User
from app.main import create_ios_web_app


def test_t169_png_icons_auto_email_otp_avatar_sync_one_time_alarm_and_timetable_auto(
    tmp_path: Path,
) -> None:
    db_file = tmp_path / 't169_test.db'
    cfg = IosWebApiSettings(
        app_env='test',
        database_url=f'sqlite:///{db_file.as_posix()}',
        local_auth_jwt_secret='t169_test_jwt_secret_key_for_full_ios_parity_32c',
        ios_web_public_url='https://mindclock.online',
    )
    app = create_ios_web_app(cfg)
    with TestClient(app) as client:
        # 1. AC1: Real opaque PNG icons exist on disk with valid PNG headers & manifest uses PNG + orientation=any
        repo_root = Path(__file__).resolve().parents[3]
        for rel_icon in (
            'apps/ios-pwa/public/apple-touch-icon.png',
            'apps/ios-pwa/public/icons/apple-touch-icon.png',
            'apps/ios-pwa/public/icons/icon-192.png',
            'apps/ios-pwa/public/icons/icon-512.png',
        ):
            icon_path = repo_root / rel_icon
            assert icon_path.exists(), f'Missing PNG icon: {rel_icon}'
            raw = icon_path.read_bytes()
            assert raw[:8] == b'\x89PNG\r\n\x1a\n'
            assert len(raw) > 5_000

        manifest = client.get('/api/v1/pwa/manifest.webmanifest').json()
        assert manifest['orientation'] == 'any'
        icon_srcs = [ic['src'].split('?')[0] for ic in manifest['icons']]
        assert '/icons/icon-192.png' in icon_srcs
        assert '/icons/icon-512.png' in icon_srcs

        # 2. AC3: Registration automatically issues 6-digit email verification code & verifies cleanly
        reg = client.post(
            '/api/v1/auth/register',
            json={
                'email': 'hocsinh.t169@gmail.com',
                'password': 'MindClock@2026!',
                'alias': 'Khánh Vy 12',
                'gradeBand': 'Lớp 12',
                'selectedSubjects': ['TOAN'],
            },
        )
        assert reg.status_code == 201
        reg_data = reg.json()['data']
        assert reg_data['emailVerificationSent'] is True
        auto_otp = reg_data.get('instantVerifyCode') or reg_data.get('devPreviewCode')
        assert auto_otp and len(auto_otp) == 6 and auto_otp.isdigit()

        tok = reg_data['idToken']
        headers = {'Authorization': f'Bearer {tok}'}

        ver = client.post(
            '/api/v1/auth/email/verify',
            headers=headers,
            json={'code': auto_otp},
        )
        assert ver.status_code == 200
        assert ver.json()['data']['user']['emailVerified'] is True

        # 3. AC2: Cloud Avatar & Personalization sync via shared user_personalization doc
        session_factory = app.state.session_factory
        with session_factory() as db:
            usr = db.scalar(select(User).where(User.alias == 'Khánh Vy 12'))
            assert usr is not None
            uid = usr.id
            db.add(
                EvolvingFirestoreDoc(
                    collection_name='user_personalization',
                    doc_id=uid,
                    payload_json={
                        'avatarId': 'avatar_owl',
                        'customAvatarUrl': 'data:image/jpeg;base64,/9j/4AAQSkZJRg==',
                        'cafeHeroId': 'gia-huy',
                    },
                )
            )
            today_wd = (
                datetime.now(timezone.utc)
                .astimezone(ZoneInfo('Asia/Ho_Chi_Minh'))
                .isoweekday()
            )
            db.add(
                TimetableSlot(
                    user_id=uid,
                    weekday=today_wd,
                    subject_code='HOA_HOC',
                    topic_id='este_lipid',
                    position=0,
                )
            )
            db.commit()

        # Create a group and confirm hub returns synced avatarId & customAvatarUrl on user AND group roster
        cr_grp = client.post(
            '/api/v1/groups',
            headers=headers,
            json={'name': 'Nhóm Đốt Giờ T169', 'petName': 'Mầm Sáng'},
        )
        assert cr_grp.status_code == 201
        grp_id = cr_grp.json()['data']['groupId']

        hub = client.get('/api/v1/hub', headers=headers).json()['data']
        assert hub['user']['avatarId'] == 'avatar_owl'
        assert hub['user']['customAvatarUrl'].startswith('data:image/jpeg;base64,')
        assert hub['user']['cafeHeroId'] == 'gia-huy'
        grp_member = hub['groups'][0]['members'][0]
        assert grp_member['avatarId'] == 'avatar_owl'
        assert grp_member['customAvatarUrl'].startswith('data:image/jpeg;base64,')

        # 4. AC4: One-time alarm (weekdays = []) persists [] & AUTO wake challenge picks HOA_HOC from TimetableSlot
        one_alarm = client.post(
            '/api/v1/alarms',
            headers=headers,
            json={
                'localTime': '05:50',
                'weekdays': [],
                'enabled': True,
                'label': 'Báo thức Sáng Chính',
                'subjectCode': 'AUTO',
                'challengeMode': 'short_review',
            },
        )
        assert one_alarm.status_code == 201
        alarm_wire = one_alarm.json()['data']
        assert alarm_wire['weekdays'] == []
        assert alarm_wire['subjectCode'] == 'AUTO'

        wake_q = client.get(
            f"/api/v1/challenges/wake?alarmId={alarm_wire['alarmId']}&subjectCode=AUTO",
            headers=headers,
        )
        assert wake_q.status_code == 200
        assert wake_q.json()['data']['question']['subjectCode'] == 'HOA_HOC'

        # 5. AC5: Completing a FocusShift records CommitmentPetCare (study_care) for the user's group
        st_shift = client.post(
            '/api/v1/focus-shifts/start',
            headers=headers,
            json={
                'subjectCode': 'TOAN',
                'topicId': 'ham_so',
                'topicLabelVi': 'Khảo sát hàm số',
                'plannedMinutes': 25,
            },
        )
        assert st_shift.status_code == 201
        shift_id = st_shift.json()['data']['shiftId']
        co = client.post(
            f'/api/v1/focus-shifts/{shift_id}/open-checkout',
            headers=headers,
        ).json()['data']
        # Submit correct answers using curated question bank lookup
        from app.repositories.challenge_repository import ChallengeRepository

        with session_factory() as db:
            crepo = ChallengeRepository(db)
            ans_items = []
            for pub_q in co['questions']:
                full_q = crepo.find_question_by_id(pub_q['questionId'])
                assert full_q is not None
                fmt = full_q['questionFormat']
                if fmt == 'multiple_choice':
                    ans_items.append(
                        {
                            'questionId': pub_q['questionId'],
                            'chosenOptionIndex': full_q['correctIndex'],
                        }
                    )
                elif fmt == 'true_false':
                    ans_items.append(
                        {
                            'questionId': pub_q['questionId'],
                            'trueFalseChoices': [
                                bool(s['isTrue']) for s in full_q['statements']
                            ],
                        }
                    )
                else:
                    ans_items.append(
                        {
                            'questionId': pub_q['questionId'],
                            'shortAnswerText': str(full_q['shortAnswerCanonical']),
                        }
                    )

        sub_res = client.post(
            f'/api/v1/focus-shifts/{shift_id}/submit',
            headers=headers,
            json={'elapsedSeconds': 18, 'answers': ans_items},
        )
        assert sub_res.status_code == 200
        assert sub_res.json()['data']['awardedMinutes'] == 25

        with session_factory() as db:
            care = db.scalar(
                select(CommitmentPetCare).where(
                    CommitmentPetCare.group_id == grp_id,
                    CommitmentPetCare.care_kind == 'study_care',
                )
            )
            assert care is not None
            assert care.xp_delta == 10

        # 6. T175: /api/v1/app-version & shortAnswer dict canonical extraction
        ver_res = client.get('/api/v1/app-version')
        assert ver_res.status_code == 200
        ver_body = ver_res.json()['data']
        assert isinstance(ver_body['webBuildId'], str) and ver_body['webBuildId'].startswith(('2026.', '2027.'))
        assert int(ver_body['androidVersionCode']) >= 2

        with session_factory() as db:
            crepo = ChallengeRepository(db)
            dict_q_doc = {
                'id': 't175_dict_sa_test',
                'subject': 'TOAN',
                'topicTitleVi': 'Hàm số bậc hai',
                'questionFormat': 'SHORT_ANSWER',
                'stem': 'Tìm giá trị cực đại của $h(t) = -5t^2 + 20t + 2$.',
                'shortAnswer': {
                    'canonical': '22',
                    'acceptedVariants': ['22', '22.0'],
                },
            }
            db.add(
                EvolvingFirestoreDoc(
                    collection_name='generated_questions',
                    doc_id='t175_dict_sa_test',
                    subject='TOAN',
                    grade='Lớp 10',
                    topic='ham_so_10',
                    status='ACTIVE',
                    payload_json=dict_q_doc,
                )
            )
            db.commit()
            loaded = crepo.find_question_by_id('t175_dict_sa_test')
            assert loaded is not None
            assert loaded['shortAnswerCanonical'] == '22'
            assert '22.0' in loaded['acceptedAnswers']
