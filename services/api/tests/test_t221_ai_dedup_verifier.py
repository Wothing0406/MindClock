from __future__ import annotations

from collections import Counter

from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker

from app.config import Settings
from app.db.base import Base
from app.main import create_app
from app.services.ai_dual_pass_verifier import (
    check_duplicate_against_window,
    run_dual_pass_generation,
    verify_question_dual_pass,
)
from app.services.boss_arena_service import create_boss_encounter_bundle
from app.services.diagram_spec_service import infer_question_diagram_spec
from app.services.firestore_bank_store import FirestoreBankStore
from app.services.learning_profile_service import _subject_query_aliases
from app.services.rpg_battle_arena_service import RpgBattleArenaHub


def _make_store(tmp_path):
    db_file = tmp_path / 't221_ai.db'
    cfg = Settings(app_env='test', database_url=f'sqlite:///{db_file}', gemini_mock_mode=True)
    eng = create_engine(cfg.database_url, connect_args={'check_same_thread': False})
    Base.metadata.create_all(bind=eng)
    db = sessionmaker(bind=eng, autoflush=False, autocommit=False)()
    return FirestoreBankStore(db, settings=cfg), db, eng, cfg


def test_t221_dual_pass_verifier_six_criteria_and_retries() -> None:
    # 1. Short answer > 4 chars rejected
    v_sa = verify_question_dual_pass(
        {
            'questionFormat': 'SHORT_ANSWER',
            'stem': 'Tính giá trị biểu thức 1000 + 2345.',
            'shortAnswer': {'canonical': '12345', 'roundingRuleVi': 'Điền số nguyên.'},
            'solution': {'stepByStepVi': ['Bước 1: Cộng.']},
        },
        subject_code='TOAN',
    )
    assert v_sa.passed is False
    assert 'QD764_SHORT_ANSWER_EXCEEDS_4_CHARS' in v_sa.error_codes

    # 2. Missing image when stem references hình vẽ -> rejected
    v_img = verify_question_dual_pass(
        {
            'questionFormat': 'MULTIPLE_CHOICE',
            'stem': 'Quan sát hình vẽ bên dưới để xác định cực trị.',
            'options': ['0', '1', '2', '3'],
            'correctIndex': 1,
            'needs_image': False,
            'diagramSpec': None,
            'solution': {'stepByStepVi': ['Bước 1: Đếm cực trị.']},
        },
        subject_code='TOAN',
    )
    assert v_img.passed is False
    assert 'MISSING_REQUIRED_IMAGE' in v_img.error_codes

    # 3. Plain text with needs_image=True without spec -> rejected
    v_spurious = verify_question_dual_pass(
        {
            'questionFormat': 'MULTIPLE_CHOICE',
            'stem': 'Giải phương trình mũ 2^x = 8.',
            'options': ['1', '2', '3', '4'],
            'correctIndex': 2,
            'needs_image': True,
            'diagramSpec': None,
            'solution': {'stepByStepVi': ['Bước 1: 8 = 2^3 nên x = 3.']},
        },
        subject_code='TOAN',
    )
    assert v_spurious.passed is False
    assert 'NEEDS_IMAGE_WITHOUT_SPEC' in v_spurious.error_codes

    # 4. Technical jargon ("LaTeX") rejected
    v_jargon = verify_question_dual_pass(
        {
            'questionFormat': 'MULTIPLE_CHOICE',
            'stem': 'Biểu thức LaTeX sau bằng bao nhiêu?',
            'options': ['1', '2', '3', '4'],
            'correctIndex': 0,
            'solution': {'stepByStepVi': ['Bước 1: Tính.']},
        },
        subject_code='TOAN',
    )
    assert v_jargon.passed is False
    assert 'TECHNICAL_JARGON_IN_STUDENT_COPY' in v_jargon.error_codes

    # 5. CN/NN branch separation enforced strictly
    v_mix_cn = verify_question_dual_pass(
        {
            'questionFormat': 'MULTIPLE_CHOICE',
            'stem': 'Mẫu đất chua pH = 4,2 cần bón vôi nông nghiệp.',
            'options': ['Vôi', 'Đạm', 'Lân', 'Kali'],
            'correctIndex': 0,
            'solution': {'stepByStepVi': ['Bước 1: Bón vôi.']},
        },
        subject_code='CONG_NGHE_CN',
    )
    assert v_mix_cn.passed is False
    assert 'CONG_NGHE_BRANCH_MIX_AGRI_IN_CN' in v_mix_cn.error_codes

    v_mix_nn = verify_question_dual_pass(
        {
            'questionFormat': 'MULTIPLE_CHOICE',
            'stem': 'Mạch điện 3 pha nối sao có điện áp dây 380 V.',
            'options': ['220 V', '380 V', '110 V', '660 V'],
            'correctIndex': 0,
            'solution': {'stepByStepVi': ['Bước 1: Chia căn 3.']},
        },
        subject_code='CONG_NGHE_NN',
    )
    assert v_mix_nn.passed is False
    assert 'CONG_NGHE_BRANCH_MIX_IND_IN_NN' in v_mix_nn.error_codes

    # 6. Retry loop feeds fix_instructions and recovers on retry #2
    calls: list[str] = []

    def _gen_fixable(fix_hint: str) -> dict:
        calls.append(fix_hint)
        if len(calls) < 2:
            return {
                'questionFormat': 'SHORT_ANSWER',
                'stem': 'Tính giá trị 100 + 23.',
                'shortAnswer': {'canonical': '123456', 'roundingRuleVi': 'Điền số.'},
                'solution': {'stepByStepVi': ['Bước 1: Cộng.']},
            }
        return {
            'questionFormat': 'SHORT_ANSWER',
            'stem': 'Tính giá trị 100 + 23.',
            'shortAnswer': {'canonical': '123', 'roundingRuleVi': 'Điền số nguyên.'},
            'solution': {'stepByStepVi': ['Bước 1: 100 + 23 = 123.']},
        }

    item, meta = run_dual_pass_generation(
        subject_code='TOAN',
        generator_fn=_gen_fixable,
        verified_bank_fn=lambda: {},
        max_retries=2,
    )
    assert meta['source'] == 'dual_pass_verified'
    assert meta['attempts'] == 2
    assert 'QD764_SHORT_ANSWER_EXCEEDS_4_CHARS' in calls[1] or '4 ký tự' in calls[1]
    assert item['needsImage'] is False

    # 7. Missing key / exception falls back cleanly to verified_bank
    fb_item, fb_meta = run_dual_pass_generation(
        subject_code='HOA_HOC',
        generator_fn=lambda _: (_ for _ in ()).throw(RuntimeError('quota exceeded')),
        verified_bank_fn=lambda: {
            'questionFormat': 'MULTIPLE_CHOICE',
            'stem': 'Chất nào sau đây có mùi chuối chín?',
            'options': ['Isoamyl acetate', 'Ethanol', 'Glucose', 'Methane'],
            'correctIndex': 0,
            'solution': {'stepByStepVi': ['Bước 1: Ester mùi chuối chín.']},
        },
        max_retries=2,
    )
    assert fb_meta['source'] == 'verified_bank_fallback'
    assert fb_item['needsImage'] is False


def test_t221_shell_duplicate_detection_in_30_50_window() -> None:
    history = [
        {
            'stem': 'Đun nóng hoàn toàn 8,8 gam ethyl acetate với NaOH dư thu được bao nhiêu gam muối?',
            'topicCode': 'este_lipid',
        }
    ]
    is_dup, reason = check_duplicate_against_window(
        stem='Đun nóng hoàn toàn 17,6 gam ethyl acetate với NaOH dư thu được bao nhiêu gam muối?',
        recent_items=history,
        window_size=50,
    )
    assert is_dup is True
    assert reason == 'SHELL_DUPLICATE_CHANGED_NUMBERS'

    is_dup_diff, _ = check_duplicate_against_window(
        stem='Kim loại nào được dùng làm anode hi sinh để bảo vệ vỏ tàu biển bằng thép?',
        recent_items=history,
        window_size=50,
    )
    assert is_dup_diff is False


def test_t221_boss_30_questions_dedup_and_no_branch_leak(tmp_path) -> None:
    store, db, eng, cfg = _make_store(tmp_path)
    try:
        for subj in ('HOA_HOC', 'VAT_LY', 'TOAN', 'CONG_NGHE_CN', 'CONG_NGHE_NN'):
            qs = []
            for _ in range(3):
                bundle = create_boss_encounter_bundle(
                    store,
                    subject_code=subj,
                    grade_level='Lớp 12',
                    user_id='t221_boss_u1',
                    question_count=10,
                    prefer_live_gemini=False,
                    settings=cfg,
                )
                qs.extend(bundle['questions'])
            stems = Counter(q['stem'].strip() for q in qs)
            topics = Counter(q['topic'] for q in qs)
            assert len(stems) >= 25, f'{subj}: only {len(stems)}/30 unique'
            assert max(stems.values()) < 3, f'{subj}: repeated {max(stems.values())} times'
            assert topics.most_common(1)[0][1] <= 15, f'{subj}: top topic > 50%: {topics.most_common(1)}'
            for q in qs:
                vm = q.get('verifierMeta')
                assert isinstance(vm, dict) and vm.get('verifierPassed') is True
                assert 'symbolicChecked' in vm and 'source' in vm
            if subj == 'CONG_NGHE_CN':
                assert all((q.get('diagramSpec') or {}).get('kind') != 'ph_scale_bar' for q in qs)
            if subj == 'CONG_NGHE_NN':
                assert all((q.get('diagramSpec') or {}).get('kind') != 'three_phase_circuit' for q in qs)
    finally:
        db.close()
        eng.dispose()


def test_t221_diagram_subject_locks_and_precise_parsing() -> None:
    # Existing spec wrong subject rejected
    assert (
        infer_question_diagram_spec(
            {'subject': 'HOA_HOC', 'stem': 'Đun nóng nước', 'diagramSpec': {'kind': 'heating_curve', 'params': {'tStart': 20}}}
        )
        is None
    )
    assert (
        infer_question_diagram_spec(
            {'subject': 'CONG_NGHE_CN', 'stem': 'Đất pH = 4,2', 'diagramSpec': {'kind': 'ph_scale_bar', 'params': {'phValue': 4.2}}}
        )
        is None
    )
    assert (
        infer_question_diagram_spec(
            {'subject': 'CONG_NGHE_NN', 'stem': 'Mạch 3 pha nối sao', 'diagramSpec': {'kind': 'three_phase_circuit', 'params': {'connection': 'star'}}}
        )
        is None
    )
    # HOA_HOC tank is not TOAN cylinder_cone
    assert infer_question_diagram_spec({'subject': 'HOA_HOC', 'stem': 'Bồn hóa chất hình trụ bán kính r'}) is None
    # Pure algebra / derivative returns None
    assert infer_question_diagram_spec({'subject': 'TOAN', 'stem': 'Giải phương trình 2^x = 8.'}) is None
    assert infer_question_diagram_spec({'subject': 'TOAN', 'stem': 'Tính đạo hàm của hàm số y = sin(2x).'}) is None
    # Fractional cubic \frac{1}{3}x^3 - x^2 + 2 -> x1=0, x2=2
    cub_spec = infer_question_diagram_spec(
        {'subject': 'TOAN', 'stem': r'Lập bảng biến thiên của hàm số $y = \frac{1}{3}x^3 - x^2 + 2$.'}
    )
    assert cub_spec is not None and cub_spec['kind'] == 'variation_table'
    assert cub_spec['params']['x1'] == '0'
    assert cub_spec['params']['x2'] == '2'
    # SB perpendicular to (ABCD) + strip trailing comma
    pyr_spec = infer_question_diagram_spec(
        {'subject': 'TOAN', 'stem': 'Cho hình chóp S.ABCD có SB ⊥ (ABCD), SB = 2a, AB = a,'}
    )
    assert pyr_spec is not None and pyr_spec['kind'] == 'space_pyramid'
    assert pyr_spec['params']['perpTarget'] == 'B'
    assert pyr_spec['params']['altitudeLabel'] == 'SB = 2a'
    # Harmonic wave with \cos and initial phase
    hw_spec = infer_question_diagram_spec(
        {'subject': 'VAT_LY', 'stem': r'Vật dao động điều hòa $x = 4\cos(2\pi t + \frac{\pi}{3})$ (cm).'}
    )
    assert hw_spec is not None and hw_spec['kind'] == 'harmonic_wave'
    assert abs(hw_spec['params']['phaseRad'] - 1.0472) < 0.01
    # Bracketless electrochem cell E°_Zn2+/Zn
    ec_spec = infer_question_diagram_spec(
        {'subject': 'HOA_HOC', 'stem': 'Pin điện hóa có E°_Zn2+/Zn = -0,76 V và E°_Cu2+/Cu = +0,34 V.'}
    )
    assert ec_spec is not None and ec_spec['kind'] == 'electrochem_cell'
    # RLC vector diagram & DC circuit
    rlc_spec = infer_question_diagram_spec(
        {'subject': 'VAT_LY', 'stem': 'Giản đồ vectơ mạch RLC nối tiếp có R = 30 Ω, Z_L = 70 Ω, Z_C = 30 Ω.'}
    )
    assert rlc_spec is not None and rlc_spec['kind'] == 'rlc_vector_diagram'
    dc_spec = infer_question_diagram_spec(
        {'subject': 'VAT_LY', 'stem': 'Mạch điện một chiều gồm nguồn E = 12 V, điện trở trong r = 1 Ω, R = 5 Ω.'}
    )
    assert dc_spec is not None and dc_spec['kind'] == 'dc_circuit'
    # Rational BBT
    rat_bbt = infer_question_diagram_spec(
        {'subject': 'TOAN', 'stem': r'Lập bảng biến thiên của hàm số $y = \frac{2x-1}{x-1}$.'}
    )
    assert rat_bbt is not None and rat_bbt['kind'] == 'variation_table'
    assert rat_bbt['params']['tableType'] == 'rational'


def test_t221_learning_profile_no_bare_cong_nghe_alias() -> None:
    assert _subject_query_aliases('CONG_NGHE_CN') == ['CONG_NGHE_CN']
    assert _subject_query_aliases('CONG_NGHE_NN') == ['CONG_NGHE_NN']


def test_t221_cafe_channels_200_and_no_latex_in_version_banner(tmp_path) -> None:
    db_file = tmp_path / 't221_routes.db'
    cfg = Settings(
        app_env='test',
        database_url=f'sqlite:///{db_file}',
        gemini_mock_mode=True,
        local_auth_jwt_secret='t221-test-secret-value-long-enough-1234',
    )
    app = create_app(cfg)
    with TestClient(app) as client:
        ver = client.get('/v1/app-version')
        assert ver.status_code == 200
        assert 'latex' not in ver.json()['releaseNotesVi'].lower()

        reg = client.post(
            '/v1/auth/register',
            json={
                'email': 't221_cafe@example.com',
                'password': 'Password123!',
                'alias': 'Minh T221',
            },
        )
        assert reg.status_code in (200, 201), reg.text
        token = reg.json().get('accessToken') or reg.json().get('idToken') or reg.json().get('token')
        ch = client.get('/v1/cafe/channels', headers={'Authorization': f'Bearer {token}'})
        assert ch.status_code == 200, ch.text
        assert 'channels' in ch.json()


def test_t221_coop_raid_excludes_round_one_questions(tmp_path) -> None:
    store, db, eng, cfg = _make_store(tmp_path)
    try:
        hub = RpgBattleArenaHub()
        raid = hub.create_raid_room(
            host_user_id='u_host',
            host_alias='An',
            subject_code='HOA_HOC',
            mode='coop',
            grade_level='Lớp 12',
        )
        hub.join_raid_room(raid.raid_id, user_id='u_ally', alias='Bình')
        hub.set_raid_member_ready(raid.raid_id, user_id='u_host', is_ready=True)
        hub.set_raid_member_ready(raid.raid_id, user_id='u_ally', is_ready=True)
        started = hub.start_raid_battle(
            raid.raid_id,
            user_id='u_host',
            store=store,
            prefer_live_gemini=False,
            settings=cfg,
        )
        qids = [q['questionId'] for q in started.questions]
        assert len(qids) >= 2
        assert len(qids) == len(set(qids)), 'Co-op raid repeated question IDs between rounds'
    finally:
        db.close()
        eng.dispose()
