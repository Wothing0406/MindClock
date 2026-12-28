from __future__ import annotations

from pathlib import Path
import sys
from urllib.parse import unquote

from fastapi.testclient import TestClient

# Đảm bảo nạp đúng package `services/ios_web_api/app`
SERVICE_ROOT = Path(__file__).resolve().parents[1]
if str(SERVICE_ROOT) not in sys.path:
    sys.path.insert(0, str(SERVICE_ROOT))

from app.config import IosWebApiSettings  # noqa: E402
from app.db import EvolvingFirestoreDoc  # noqa: E402
from app.main import create_ios_web_app  # noqa: E402


def _make_client(tmp_path: Path) -> TestClient:
    db_file = tmp_path / 'shared_android_ios.db'
    cfg = IosWebApiSettings(
        app_env='test',
        database_url=f'sqlite+pysqlite:///{db_file.as_posix()}',
        redis_url='',
        local_auth_jwt_secret='shared-android-ios-secret-key-2026',  # type: ignore[arg-type]
        ios_shortcut_name='MindClock_Alarm',
        ios_shortcut_icloud_url='https://www.icloud.com/shortcuts/0123456789abcdef0123456789abcdef',
        ios_web_public_url='https://web.mindclock.app',
    )
    app = create_ios_web_app(cfg)
    return TestClient(app)


def test_t153_auth_handoff_and_ios_shortcut_alarm_sync(tmp_path: Path) -> None:
    with _make_client(tmp_path) as client:
        # 1. Đăng ký tài khoản dùng chung bảng `users` + `local_auth_accounts` với Android
        reg = client.post(
            '/api/v1/auth/register',
            json={
                'email': 'minhanh12a@gmail.com',
                'password': 'MindClock@2026',
                'alias': 'Minh Anh 12A',
                'gradeBand': 'Lớp 12',
            },
        )
        assert reg.status_code == 201
        body = reg.json()
        assert body['success'] is True
        token = body['data']['idToken']
        user_id = body['data']['user']['userId']
        headers = {'Authorization': f'Bearer {token}'}

        # 2. Trường hợp biên (c): Tạo mã nối nhanh 6 số & manifest động Safari -> Màn hình chính
        handoff = client.post('/api/v1/auth/handoff', headers=headers)
        assert handoff.status_code == 201
        h_data = handoff.json()['data']
        assert len(h_data['handoffCode']) == 6

        manifest = client.get(h_data['manifestPath'])
        assert manifest.status_code == 200
        assert f"/?handoff={h_data['handoffToken']}" == manifest.json()['start_url']

        # Đổi mã 6 số 1 lần thành công, lần 2 bị từ chối chống dùng lại
        redeem_ok = client.post(
            '/api/v1/auth/handoff/redeem',
            json={'code': h_data['handoffCode']},
        )
        assert redeem_ok.status_code == 200
        assert redeem_ok.json()['data']['user']['userId'] == user_id

        redeem_replay = client.post(
            '/api/v1/auth/handoff/redeem',
            json={'code': h_data['handoffCode']},
        )
        assert redeem_replay.status_code == 400

        # 3. Tạo báo thức -> kiểm tra URL Scheme `shortcuts://run-shortcut` & trạng thái trung thực
        created = client.post(
            '/api/v1/alarms',
            headers={**headers, 'Idempotency-Key': 'idemp-alarm-01'},
            json={
                'localTime': '05:45',
                'weekdays': [1, 2, 3, 4, 5, 6],
                'enabled': True,
                'label': 'Dậy ôn bài',
                'subjectCode': 'TOAN',
            },
        )
        assert created.status_code == 201
        alarm = created.json()['data']
        # Không báo giả "Đã đồng bộ" khi người dùng chưa xác nhận từ Đồng hồ iPhone
        assert alarm['iosSyncStatus'] == 'pending_confirm'
        assert alarm['iosSyncLabelVi'] == 'Chờ xác nhận trên iPhone'
        assert alarm['shortcutUrl'].startswith(
            'shortcuts://run-shortcut?name=MindClock_Alarm&input=text&text='
        )
        decoded_url = unquote(alarm['shortcutUrl'])
        assert f'05:45|Dậy ôn bài · Toán|{user_id}' in decoded_url

        # Xác nhận đã tạo chuông trong Đồng hồ iPhone
        confirmed = client.post(
            f"/api/v1/alarms/{alarm['alarmId']}/ios-status",
            headers=headers,
            json={'status': 'synced'},
        )
        assert confirmed.status_code == 200
        assert confirmed.json()['data']['iosSyncLabelVi'] == 'Đã đồng bộ với Đồng hồ iPhone'


def test_t153_group_study_pact_conflict_realtime_and_challenge_completion(tmp_path: Path) -> None:
    with _make_client(tmp_path) as client:
        # Tạo bạn A (Android) và bạn B (iPhone)
        ra = client.post(
            '/api/v1/auth/register',
            json={
                'email': 'ban.android@gmail.com',
                'password': 'MindClock@2026',
                'alias': 'Khánh Android',
                'gradeBand': 'Lớp 12',
            },
        ).json()['data']
        rb = client.post(
            '/api/v1/auth/register',
            json={
                'email': 'ban.iphone@gmail.com',
                'password': 'MindClock@2026',
                'alias': 'Linh iPhone',
                'gradeBand': 'Lớp 12',
            },
        ).json()['data']

        hdr_a = {'Authorization': f"Bearer {ra['idToken']}"}
        hdr_b = {'Authorization': f"Bearer {rb['idToken']}"}

        # Nạp thêm 1 câu hỏi mang chuỗi kỹ thuật cũ vào bảng `evolving_firestore_docs` để kiểm chứng lọc sạch
        sf = client.app.state.session_factory
        with sf() as db:
            db.add(
                EvolvingFirestoreDoc(
                    collection_name='generated_questions',
                    doc_id='dirty_legacy_q1',
                    subject='TOAN',
                    grade='Lớp 12',
                    topic='vecto_oxyz',
                    status='ACTIVE',
                    payload_json={
                        'questionFormat': 'MULTIPLE_CHOICE',
                        'topicTitleVi': (
                            'Chuyên đề: Vectơ không gian Oxyz (Thông hiểu – Vận dụng (7,0 – 8,5 điểm)) '
                            '· Nguồn: Gemini AI (gemini-flash) · Khuôn mẫu VNHSGE-TOAN-G12'
                        ),
                        'stem': 'Trong không gian Oxyz, hình chiếu của A(3; 4; 5) lên mặt phẳng (Oxy) là:',
                        'options': ['(3; 4; 0)', '(0; 0; 5)', '(3; 0; 5)', '(0; 4; 5)'],
                        'correctIndex': 0,
                        'solution': {'coreMethodVi': 'Chiếu lên (Oxy) thì cao độ z = 0.'},
                    },
                )
            )
            db.commit()

        # Bạn A tạo nhóm & bạn B nhập mã tham gia
        grp = client.post(
            '/api/v1/groups',
            headers=hdr_a,
            json={'name': 'Tổ Đội Sáng 12A', 'petName': 'Mầm Lửa'},
        ).json()['data']
        joined = client.post(
            '/api/v1/groups/join-code',
            headers=hdr_b,
            json={'groupCode': grp['groupCode']},
        )
        assert joined.status_code == 200

        # Bạn B đang có sẵn báo thức cá nhân lúc 19:50
        client.post(
            '/api/v1/alarms',
            headers=hdr_b,
            json={
                'localTime': '19:50',
                'weekdays': [1, 2, 3, 4, 5, 6, 7],
                'enabled': True,
                'label': 'Ôn bài tối',
                'subjectCode': 'VAT_LY',
            },
        )

        # Mở kết nối WebSocket thời gian thực cho bạn A
        with client.websocket_connect(f"/ws/realtime?token={ra['idToken']}") as ws_a:
            connected_msg = ws_a.receive_json()
            assert connected_msg['event'] == 'connected'

            # Bạn A gửi lời hẹn học nhóm lúc 20:00 (cách 19:50 của bạn B đúng 10 phút <= 15 phút!)
            sched = client.post(
                f"/api/v1/groups/{grp['groupId']}/schedules",
                headers=hdr_a,
                json={
                    'localTime': '20:00',
                    'weekdays': [1, 2, 3, 4, 5, 6, 7],
                    'subjectCode': 'TOAN',
                    'label': 'Giải đề tối',
                },
            ).json()['data']
            ev_invite = ws_a.receive_json()
            assert ev_invite['event'] == 'group_schedule_invited'

            # Trường hợp biên (d): Bạn B bấm "Nhận kèo" -> phát hiện trùng lịch ±15 phút
            check_conflict = client.post(
                f"/api/v1/group-schedules/{sched['scheduleId']}/accept",
                headers=hdr_b,
                json={'conflictResolution': 'check'},
            ).json()['data']
            assert check_conflict['status'] == 'conflict_detected'
            assert check_conflict['conflict']['shiftedTime'] == '20:15'

            # Bạn B chọn "Lùi 15 phút (20:15)" -> tạo chuông 20:15 & báo realtime cho bạn A
            resolved = client.post(
                f"/api/v1/group-schedules/{sched['scheduleId']}/accept",
                headers=hdr_b,
                json={'conflictResolution': 'shift_15m'},
            ).json()['data']
            assert resolved['status'] == 'accepted'
            assert resolved['localTime'] == '20:15'
            assert '20%3A15' in resolved['shortcutUrl']
            ev_accept = ws_a.receive_json()
            assert ev_accept['event'] == 'group_schedule_accepted'

            # Bạn B mở màn thử thách báo thức -> kiểm tra đề sạch 100% nhãn kỹ thuật & không lộ đáp án
            wake_q = client.get('/api/v1/challenges/wake?alarmId=alm_b1', headers=hdr_b).json()['data']
            q_doc = wake_q['question']
            assert q_doc['questionId'] == 'dirty_legacy_q1'
            assert 'Gemini' not in q_doc['topicTitleVi']
            assert 'VNHSGE' not in q_doc['topicTitleVi']
            assert 'MULTIPLE_CHOICE' not in q_doc['formatLabelVi']
            assert 'correctIndex' not in q_doc

            # Trả lời sai 3 lần -> không phạt điểm, mở gợi ý 1 bước ở lần thứ 3
            for attempt_no in (1, 2, 3):
                wrong_res = client.post(
                    '/api/v1/challenges/submit',
                    headers=hdr_b,
                    json={
                        'alarmId': 'alm_b1',
                        'questionId': 'dirty_legacy_q1',
                        'clientAttemptId': f'wrong_{attempt_no}',
                        'chosenOptionIndex': 2,
                    },
                ).json()['data']
                assert wrong_res['isCorrect'] is False
                if attempt_no < 3:
                    assert wrong_res['hintVi'] is None
                else:
                    assert wrong_res['hintVi'] == 'Chiếu lên (Oxy) thì cao độ z = 0.'

            # Giải đúng câu trả lời ngắn (dạng Điền đáp số ngắn `8,2`) + kiểm tra Idempotency chống cộng trùng
            right_res = client.post(
                '/api/v1/challenges/submit',
                headers={**hdr_b, 'Idempotency-Key': 'offline-sync-key-01'},
                json={
                    'alarmId': 'alm_b1',
                    'questionId': 'mc_ios_hoa_short_05',
                    'clientAttemptId': 'att_right_01',
                    'shortAnswerText': '8,2',
                },
            ).json()['data']
            assert right_res['completed'] is True
            valid_status_labels = {
                'Đã dậy & hoàn thành',
                'Đã mở khóa ca trưa',
                'Đã mở khóa ca chiều',
                'Đã mở khóa ca tối',
            }
            assert right_res['statusLabelVi'] in valid_status_labels
            assert right_res['coinsAwarded'] == 30

            # Bạn A nhận ngay tín hiệu WebSocket thời gian thực bạn B đã hoàn thành!
            ev_awake = ws_a.receive_json()
            assert ev_awake['event'] == 'member_awake_completed'
            assert ev_awake['data']['alias'] == 'Linh iPhone'
            assert ev_awake['data']['statusLabelVi'] in valid_status_labels

        # Gửi trùng lại cùng Idempotency-Key (mô phỏng hàng đợi offline gửi lặp) -> không cộng Xu lần 2
        dup_res = client.post(
            '/api/v1/challenges/submit',
            headers={**hdr_b, 'Idempotency-Key': 'offline-sync-key-01'},
            json={
                'alarmId': 'alm_b1',
                'questionId': 'mc_ios_hoa_short_05',
                'clientAttemptId': 'att_right_01',
                'shortAnswerText': '8,2',
            },
        ).json()['data']
        assert dup_res['totalCoins'] == right_res['totalCoins']

        # Kiểm tra `/api/v1/hub` của bạn A thấy rõ bạn B "Đã dậy & hoàn thành"
        hub_a = client.get('/api/v1/hub', headers=hdr_a).json()['data']
        members = hub_a['groups'][0]['members']
        linh_row = next(m for m in members if m['alias'] == 'Linh iPhone')
        assert linh_row['awakeToday'] is True
        assert linh_row['awakeLabelVi'] == 'Đã dậy & hoàn thành'

        # T160: Kiểm tra link tạm Docker (*.trycloudflare.com) tự nhận diện origin HTTPS cho Shortcut & CORS
        temp_res = client.get(
            '/api/v1/hub',
            headers={
                **hdr_b,
                'X-Forwarded-Host': 'mindclock-temp-demo.trycloudflare.com',
                'Origin': 'https://mindclock-temp-demo.trycloudflare.com',
            },
        )
        assert temp_res.status_code == 200
        assert (
            temp_res.headers.get('access-control-allow-origin')
            == 'https://mindclock-temp-demo.trycloudflare.com'
        )
        temp_hub = temp_res.json()['data']
        assert temp_hub['shortcutConfig']['automationWakeUrl'].startswith(
            'https://mindclock-temp-demo.trycloudflare.com/?action=start-challenge'
        )
        assert temp_hub['alarms'][0]['wakeChallengeUrl'].startswith(
            'https://mindclock-temp-demo.trycloudflare.com/?action=start-challenge'
        )

        # T162: Kiểm tra luồng Đăng ký / Đăng nhập Web iOS đồng nhất với App Android
        prov = client.get('/api/v1/auth/providers').json()['data']
        assert 'googleEnabled' in prov

        typo_reg = client.post(
            '/api/v1/auth/register',
            json={
                'email': 'hocsinh@gmai.com',
                'password': 'Password@123',
                'alias': 'Minh 12A',
                'gradeBand': 'Lớp 12',
            },
        )
        assert typo_reg.status_code == 422
        assert typo_reg.json()['error']['code'] == 'INVALID_EMAIL_TYPO'

        disp_reg = client.post(
            '/api/v1/auth/register',
            json={
                'email': 'hocsinh@yopmail.com',
                'password': 'Password@123',
                'alias': 'Minh 12A',
                'gradeBand': 'Lớp 12',
            },
        )
        assert disp_reg.status_code == 422
        assert disp_reg.json()['error']['code'] == 'DISPOSABLE_EMAIL'

        subj_reg = client.post(
            '/api/v1/auth/register',
            json={
                'email': 'khoib_12a@gmail.com',
                'password': 'Password@123',
                'alias': 'Khôi Khối B',
                'gradeBand': 'Lớp 12',
                'selectedSubjects': ['TOAN', 'HOA_HOC', 'SINH_HOC'],
            },
        )
        assert subj_reg.status_code == 201
        subj_data = subj_reg.json()['data']
        assert subj_data['user']['selectedSubjects'] == [
            'TOAN',
            'HOA_HOC',
            'SINH_HOC',
        ]
        assert subj_data['user']['emailVerified'] is False

        # T164: Kiểm tra xác thực Gmail 6 số & Quên mật khẩu gửi mã 6 số
        hdr_khoi = {'Authorization': f"Bearer {subj_data['idToken']}"}
        send_v = client.post('/api/v1/auth/email/send-verification', headers=hdr_khoi)
        assert send_v.status_code == 200
        otp_verify_code = send_v.json()['data']['devPreviewCode']
        assert len(otp_verify_code) == 6 and otp_verify_code.isdigit()

        wrong_v = client.post(
            '/api/v1/auth/email/verify',
            headers=hdr_khoi,
            json={'code': '000000'},
        )
        assert wrong_v.status_code in (400, 422)

        ok_v = client.post(
            '/api/v1/auth/email/verify',
            headers=hdr_khoi,
            json={'code': otp_verify_code},
        )
        assert ok_v.status_code == 200
        assert ok_v.json()['data']['user']['emailVerified'] is True

        forgot_res = client.post(
            '/api/v1/auth/password/forgot',
            json={'email': 'khoib_12a@gmail.com'},
        )
        assert forgot_res.status_code == 200
        reset_code = forgot_res.json()['data']['devPreviewCode']
        assert len(reset_code) == 6 and reset_code.isdigit()

        reset_res = client.post(
            '/api/v1/auth/password/reset',
            json={
                'email': 'khoib_12a@gmail.com',
                'code': reset_code,
                'newPassword': 'NewPassword@2026',
            },
        )
        assert reset_res.status_code == 200

        old_login = client.post(
            '/api/v1/auth/login',
            json={'email': 'khoib_12a@gmail.com', 'password': 'Password@123'},
        )
        assert old_login.status_code == 401

        new_login = client.post(
            '/api/v1/auth/login',
            json={'email': 'khoib_12a@gmail.com', 'password': 'NewPassword@2026'},
        )
        assert new_login.status_code == 200
        assert new_login.json()['data']['user']['emailVerified'] is True


def test_t209_normalize_evolving_doc_keeps_context_and_rejects_generic_placeholder() -> None:
    from types import SimpleNamespace

    from app.repositories.challenge_repository import ChallengeRepository

    repo = ChallengeRepository(db=None)  # type: ignore[arg-type]

    # 1. Legit TF4 with numbers in contextPassageVi must NOT lose contextPassageVi
    legit_row = SimpleNamespace(
        doc_id='t209_legit_tf4',
        subject='HOA_HOC',
        grade='Lớp 12',
        topic='carbohydrate',
        payload_json={
            'questionFormat': 'TRUE_FALSE',
            'topicTitleVi': 'Carbohydrate',
            'contextPassageVi': 'Đun nóng 18 g glucose với AgNO₃/NH₃ dư (H = 80%).',
            'stem': 'Xét tính Đúng / Sai của 4 mệnh đề sau:',
            'statements': [
                {'key': 'a', 'textVi': 'Ý a', 'isTrue': True},
                {'key': 'b', 'textVi': 'Ý b', 'isTrue': True},
                {'key': 'c', 'textVi': 'Ý c', 'isTrue': False},
                {'key': 'd', 'textVi': 'Ý d', 'isTrue': False},
            ],
        },
    )
    out = repo._normalize_evolving_doc(legit_row)
    assert out is not None
    assert '18 g glucose' in out['prompt']
    assert 'Xét tính Đúng / Sai' in out['prompt']

    # 2. Off-subject generic efficiency placeholder must be rejected
    bad_row = SimpleNamespace(
        doc_id='t209_bad_eff',
        subject='HOA_HOC',
        grade='Lớp 12',
        topic='carbohydrate',
        payload_json={
            'questionFormat': 'TRUE_FALSE',
            'topicTitleVi': 'Carbohydrate',
            'contextPassageVi': 'Trong bài toán cân bằng hệ thống có tổng đầu vào 450 đơn vị.',
            'stem': 'Xét tính Đúng / Sai của 4 mệnh đề sau:',
            'statements': [
                {'key': 'a', 'textVi': 'Phần giá trị hữu ích thu được bằng 366 đơn vị.', 'isTrue': True},
                {'key': 'b', 'textVi': 'Phần hao hụt bằng 89 đơn vị.', 'isTrue': False},
                {'key': 'c', 'textVi': 'Ý c', 'isTrue': True},
                {'key': 'd', 'textVi': 'Ý d', 'isTrue': False},
            ],
        },
    )
    assert repo._normalize_evolving_doc(bad_row) is None
