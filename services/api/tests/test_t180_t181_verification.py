from __future__ import annotations

from fastapi.testclient import TestClient

from app.config import Settings
from app.main import create_app
from app.services.diagram_spec_service import infer_question_diagram_spec, validate_latex_delimiters
from app.services.firestore_bank_store import FirestoreBankStore
from app.services.question_generator import grade_and_explain_submission
from app.services.web_push_service import generate_vapid_keypair


def test_t180_t181_web_push_health_vision_uncertain_and_diagrams(tmp_path) -> None:
    pub_k, priv_k = generate_vapid_keypair()
    assert pub_k and priv_k

    db_file = tmp_path / 't180_t181.db'
    settings = Settings(
        app_env='test',
        database_url=f'sqlite:///{db_file}',
        local_dev_bearer_uid_fallback=True,
        vapid_public_key=pub_k,
        vapid_private_key=priv_k,
    )
    app = create_app(settings)

    with TestClient(app) as client:
        # 1. Health endpoint probes DB + Redis status
        h = client.get('/v1/health')
        assert h.status_code == 200
        h_body = h.json()
        assert h_body['status'] == 'ok'
        assert h_body['db'] == 'ok'
        assert h_body['redis'] in {'unconfigured', 'ok'}

        # 2. VAPID public key + subscribe + unsubscribe
        vp = client.get('/v1/push/vapid-public-key')
        assert vp.status_code == 200
        assert vp.json()['enabled'] is True
        assert vp.json()['publicKey'] == pub_k

        reg = client.post(
            '/v1/auth/register',
            json={
                'email': 't180.push@gmail.com',
                'password': 'SafePassword123!',
                'alias': 'T180 Push User',
            },
        )
        assert reg.status_code in (200, 201)
        headers = {'Authorization': f'Bearer {reg.json()["idToken"]}'}

        sub = client.post(
            '/v1/push/subscribe',
            headers=headers,
            json={
                'endpoint': 'https://web.push.apple.com/QWxTestEndpoint123',
                'keys': {'p256dh': 'BTestP256dhKey', 'auth': 'TestAuthKey'},
            },
        )
        assert sub.status_code == 201
        assert sub.json()['subscribed'] is True

        unsub = client.request(
            'DELETE',
            '/v1/push/subscribe',
            headers=headers,
            json={'endpoint': 'https://web.push.apple.com/QWxTestEndpoint123'},
        )
        assert unsub.status_code == 200
        assert unsub.json()['removed'] == 1

    # 3. Vision blurry image -> uncertain (NOT marked incorrect!)
    from app.db.base import build_engine, create_session_factory

    eng = build_engine(settings)
    sf = create_session_factory(eng)
    with sf() as db:
        store = FirestoreBankStore(db, settings=settings)
        from unittest.mock import patch

        vision_live_settings = Settings(
            app_env='test',
            database_url=f'sqlite:///{db_file}',
            gemini_mock_mode=False,
            gemini_api_key='fake-key-for-vision-test',
        )
        q_doc = {
            'questionId': 'q_vision_blur',
            'subject': 'TOAN',
            'questionFormat': 'SHORT_ANSWER',
            'stem': 'Tính giá trị $a + b$.',
            'shortAnswer': {'canonical': '12', 'acceptedVariants': ['12']},
            'solution': {'stepByStepVi': ['Bước 1: 5 + 7 = 12']},
        }
        with patch('app.services.question_generator.httpx.Client') as mock_cli:
            mock_resp = mock_cli.return_value.__enter__.return_value.post.return_value
            mock_resp.status_code = 200
            mock_resp.json.return_value = {
                'candidates': [{'content': {'parts': [{'text': '{"legible": false, "extractedAnswer": "", "observedStepsVi": [], "firstIssueVi": ""}'}]}}]
            }
            graded_uncertain = grade_and_explain_submission(
                store,
                question_doc=q_doc,
                short_answer_text='',
                handwritten_image_base64='iVBORw0KGgoAAAANSUhEUgAAAAEAAAAB',
                settings=vision_live_settings,
            )
        assert graded_uncertain['status'] == 'uncertain'
        assert 'mờ' in graded_uncertain['whereWentWrongVi'].lower() or 'rõ' in graded_uncertain['whereWentWrongVi'].lower()

        # 4. NGU_VAN essay rubric check
        van_doc = {
            'questionId': 'q_van_rubric',
            'subject': 'NGU_VAN',
            'questionFormat': 'SHORT_ANSWER',
            'stem': 'Nêu tác dụng biện pháp ẩn dụ.',
            'shortAnswer': {
                'canonical': 'bền bỉ nhân cách',
                'essayKeywords': ['bền bỉ', 'nhân cách', 'thấu cảm'],
            },
            'solution': {},
        }
        graded_van = grade_and_explain_submission(
            store,
            question_doc=van_doc,
            short_answer_text='Hình ảnh nhấn mạnh giá trị bền bỉ nuôi dưỡng nhân cách và lòng thấu cảm của người trẻ.',
        )
        assert graded_van['isCorrect'] is True
        assert graded_van['status'] == 'correct'
    eng.dispose()

    # 5. Exp/Log/Trig diagram spec (only when stem asks for graph/curve per Rule 04) + LaTeX delimiter validator
    exp_diag = infer_question_diagram_spec({'subject': 'TOAN', 'stem': 'Quan sát đồ thị hàm số mũ y = 2^x.'})
    assert exp_diag is not None and exp_diag['kind'] == 'function_graph'
    assert exp_diag['params']['family'] == 'exponential'

    trig_diag = infer_question_diagram_spec({'subject': 'TOAN', 'stem': 'Quan sát đồ thị hàm số y = sin(x).'})
    assert trig_diag is not None and trig_diag['kind'] == 'function_graph'
    assert trig_diag['params']['family'] == 'trig'
    assert infer_question_diagram_spec({'subject': 'TOAN', 'stem': 'Giải phương trình 2^x = 8.'}) is None

    ok_tex, _ = validate_latex_delimiters('Giá trị $x = \\frac{1}{2}$ thỏa mãn.')
    bad_tex, _ = validate_latex_delimiters('Thiếu dấu đóng $x = \\frac{1}{2}')
    assert ok_tex is True
    assert bad_tex is False
