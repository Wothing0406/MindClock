from __future__ import annotations

import asyncio
import base64
import io
import json
from pathlib import Path
from typing import Any
import wave

from fastapi.testclient import TestClient
import httpx
from pydantic import SecretStr
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.config import Settings
from app.db.base import Base, build_engine, create_session_factory
from app.db.models import EvolvingFirestoreDoc, SubjectMemory
from app.main import create_app
from app.services.firestore_bank_store import FirestoreBankStore
from app.services.gemini_service import GeminiService
from app.services.learning_profile_service import (
    LEARNING_PROFILES_COLLECTION,
    make_learning_profile_doc_id,
)
from app.services.speech_service import (
    GEMINI_PREBUILT_VOICES,
    pcm16_to_wav_bytes,
    resolve_npc_tts_voice,
    synthesize_npc_reply,
    validate_wav,
)
from app.services.gemini_service import GeminiServiceError
import pytest
from app.services.vnhsge_corpus_analyzer import (
    _resolve_default_raw_json_root,
    analyze_vnhsge_corpus,
)


def _make_settings(
    tmp_path: Path,
    *,
    db_name: str = 't149_test.db',
    gemini_mock_mode: bool = True,
    gemini_api_key: str = '',
) -> Settings:
    return Settings(
        _env_file=None,
        app_env='test',
        database_url=f'sqlite+pysqlite:///{tmp_path / db_name}',
        allow_dev_bearer=True,
        local_dev_bearer_uid_fallback=True,
        gemini_mock_mode=gemini_mock_mode,
        gemini_api_key=SecretStr(gemini_api_key),
        jwt_secret_key='t149-secret-key-for-testing-only-32bytes!',
    )


def _make_store(tmp_path: Path, db_name: str = 't149_store.db') -> tuple[FirestoreBankStore, Session, Any]:
    cfg = _make_settings(tmp_path, db_name=db_name)
    engine = build_engine(cfg)
    Base.metadata.create_all(bind=engine)
    session_factory = create_session_factory(engine)
    db = session_factory()
    return FirestoreBankStore(db, settings=cfg), db, engine


def _assert_valid_wav_b64(wav_b64: str) -> bytes:
    raw = base64.b64decode(wav_b64, validate=True)
    assert raw.startswith(b'RIFF')
    validate_wav(raw)
    with wave.open(io.BytesIO(raw), 'rb') as wf:
        assert wf.getnchannels() in (1, 2)
        assert wf.getsampwidth() == 2
        assert 8000 <= wf.getframerate() <= 48000
        assert wf.getnframes() > 0
    return raw


# ==============================================================================
# 1. ~17k VNHSGE Corpus Analyzer (`local_research_only` + fallback + zero leak)
# ==============================================================================


def test_t149_corpus_analyzer_raw_and_fallback_never_leak_verbatim(tmp_path: Path) -> None:
    store, db, engine = _make_store(tmp_path, 't149_corpus.db')
    try:
        # 1A. Synthetic local raw directory with sentinel verbatim text
        raw_root = tmp_path / 'synthetic_vnhsge'
        math_dir = raw_root / 'Dataset' / 'VNHSGE-V' / 'JSON format' / 'train' / 'Mathematics'
        math_dir.mkdir(parents=True)
        sentinel_q = 'SENTINEL_RAW_QUESTION_9911 Cho đồ thị hàm số có tiệm cận ngang và cực trị.'
        sentinel_choice = 'SENTINEL_RAW_CHOICE_8822 Phương án nhiễu tuyệt mật'
        sentinel_exp = 'SENTINEL_RAW_EXPLANATION_7733 Lời giải chi tiết dài dòng từ bộ raw.'
        (math_dir / 'sample_math.json').write_text(
            json.dumps(
                [
                    {
                        'ID': 'SENTINEL_ID_001',
                        'Question': f'Câu 1: {sentinel_q}\nA. {sentinel_choice}',
                        'Choice': [sentinel_choice, 'B', 'C', 'D'],
                        'Explanation': sentinel_exp,
                        'Image_Question': 'https://example.invalid/diagram.png',
                    }
                ],
                ensure_ascii=False,
            ),
            encoding='utf-8',
        )

        raw_profile = analyze_vnhsge_corpus(store, raw_dir=raw_root, force_refresh=True)
        assert raw_profile['sourceMode'] == 'local_raw_corpus'
        assert raw_profile['neverServeVerbatim'] is True
        assert raw_profile['scannedExamFiles'] == 1
        assert raw_profile['totalReferenceEntries'] == 1
        assert 'TOAN' in raw_profile['subjects']
        assert raw_profile['subjects']['TOAN']['hasDiagramInSourceRatio'] == 1.0

        serialized_raw = json.dumps(raw_profile, ensure_ascii=False)
        for forbidden in (
            sentinel_q,
            sentinel_choice,
            sentinel_exp,
            'SENTINEL_RAW_QUESTION_9911',
            'SENTINEL_RAW_CHOICE_8822',
            'SENTINEL_RAW_EXPLANATION_7733',
            'SENTINEL_ID_001',
        ):
            assert forbidden not in serialized_raw

        # 1B. Local real VNHSGE directory on disk (if present)
        default_raw = _resolve_default_raw_json_root()
        if default_raw is not None:
            real_profile = analyze_vnhsge_corpus(store, raw_dir=None, force_refresh=True)
            assert real_profile['sourceMode'] == 'local_raw_corpus'
            assert real_profile['neverServeVerbatim'] is True
            assert real_profile['scannedExamFiles'] >= 400
            assert real_profile['totalReferenceEntries'] >= 17000
            assert 'TOAN' in real_profile['subjects']
            for subj_doc in real_profile['subjects'].values():
                for bad_key in ('Question', 'Choice', 'Explanation', 'stem', 'options'):
                    assert bad_key not in subj_doc

        # 1C. Explicit nonexistent raw_dir -> deterministic fallback to vnhsge_blueprint_index.json
        missing_dir = tmp_path / 'nonexistent_vnhsge_corpus_dir'
        fb_profile = analyze_vnhsge_corpus(store, raw_dir=missing_dir, force_refresh=True)
        assert fb_profile['sourceMode'] == 'blueprint_fallback'
        assert fb_profile['neverServeVerbatim'] is True
        assert fb_profile['totalReferenceEntries'] == 17054
        assert fb_profile['scannedExamFiles'] == 406
        assert 'TOAN' in fb_profile['subjects']
        assert 'TIENG_ANH' in fb_profile['subjects']
        assert 'NGU_VAN' in fb_profile['subjects']
    finally:
        db.close()
        engine.dispose()


def test_t149_corpus_insights_endpoint_returns_structured_metadata_without_raw(
    tmp_path: Path,
) -> None:
    cfg = _make_settings(tmp_path, db_name='t149_insights.db')
    # Pre-seed fallback corpus profile to guarantee fast, deterministic endpoint read
    engine = build_engine(cfg)
    Base.metadata.create_all(bind=engine)
    SessionLocal = create_session_factory(engine)
    with SessionLocal() as seed_db:
        seed_store = FirestoreBankStore(seed_db, settings=cfg)
        analyze_vnhsge_corpus(
            seed_store,
            raw_dir=tmp_path / 'missing_raw',
            force_refresh=True,
        )
    engine.dispose()

    with TestClient(create_app(cfg)) as client:
        res = client.get('/v1/exams/corpus-insights?subject=TOAN&grade=12')
        assert res.status_code == 200, res.text
        body = res.json()
        assert body['success'] is True
        assert body['subject'] == 'TOAN'
        assert body['grade'] == '12'
        assert body['neverServeVerbatim'] is True
        assert body['totalReferenceEntries'] == 17054
        assert isinstance(body['topicWeights'], dict) and len(body['topicWeights']) >= 1
        assert isinstance(body['topics'], list) and len(body['topics']) >= 1
        assert set(body['difficultyMix'].keys()) == {
            'THONG_HIEU',
            'VAN_DUNG',
            'VAN_DUNG_CAO',
        }
        assert 0.0 <= float(body['hasDiagramInSourceRatio']) <= 1.0
        assert isinstance(body['conceptKeywords'], list) and len(body['conceptKeywords']) >= 1

        # Zero raw VNHSGE keys anywhere in payload
        raw_dump = json.dumps(body, ensure_ascii=False)
        for forbidden_key in ('"Question"', '"Choice"', '"Explanation"', '"stem"', '"options"'):
            assert forbidden_key not in raw_dump


# ==============================================================================
# 2. Post-session Errors + Strengths Synthesis & Owner A/B Isolation
# ==============================================================================


def test_t149_subject_profile_synthesis_and_owner_ab_isolation(tmp_path: Path) -> None:
    cfg = _make_settings(tmp_path, db_name='t149_profile_ab.db')
    with TestClient(create_app(cfg)) as client:
        # Unauthenticated request -> 401
        unauth = client.get('/v1/learning/subject-profile?subject=TOAN&grade=12')
        assert unauth.status_code == 401

        h_a = {'Authorization': 'Bearer dev:t149_user_a:a@example.com'}
        h_b = {'Authorization': 'Bearer dev:t149_user_b:b@example.com'}
        uid_a = client.get('/v1/me', headers=h_a).json()['id']
        uid_b = client.get('/v1/me', headers=h_b).json()['id']
        assert uid_a != uid_b

        # Verify Firestore doc_id invariant: {uuid}_{subject_code} <= 75 chars (under String(96))
        doc_id_a = make_learning_profile_doc_id(uid_a, 'TOAN')
        assert len(doc_id_a) <= 75
        assert len(f'{LEARNING_PROFILES_COLLECTION}::{doc_id_a}') <= 96

        # 2A. User A asks NPC about Nguyên hàm / Tích phân
        npc_res = client.post(
            '/v1/cafe/npc/ask',
            headers=h_a,
            json={
                'npcId': 'thay-kien-toan',
                'gradeLevel': 'Lớp 12',
                'subjectCode': 'TOAN',
                'questionText': 'Thầy ơi em hay quên công thức tích phân từng phần và nguyên hàm cơ bản ạ.',
                'includeAudio': False,
            },
        )
        assert npc_res.status_code == 200, npc_res.text

        # 2B. User A generates non-timed TOAN practice exams on two distinct topics (wrong vs right)
        gen_wrong = client.post(
            '/v1/exams/generate',
            headers=h_a,
            json={
                'subjectCode': 'TOAN',
                'gradeLevel': 'Lớp 12',
                'topicId': 'nguyen_ham_tich_phan',
                'mcqOnly': True,
                'questionCount': 1,
                'adaptiveMode': 'transition',
                'timedExam': False,
                'includeSolutionForPractice': True,
            },
        )
        assert gen_wrong.status_code == 200, gen_wrong.text
        q_wrong = gen_wrong.json()['questions'][0]

        gen_right = client.post(
            '/v1/exams/generate',
            headers=h_a,
            json={
                'subjectCode': 'TOAN',
                'gradeLevel': 'Lớp 12',
                'topicId': 'vecto_khong_gian_oxyz',
                'mcqOnly': True,
                'questionCount': 1,
                'adaptiveMode': 'transition',
                'timedExam': False,
                'includeSolutionForPractice': True,
            },
        )
        assert gen_right.status_code == 200, gen_right.text
        q_right = gen_right.json()['questions'][0]
        assert q_wrong['topic'] != q_right['topic']

        wrong_idx = (int(q_wrong['correctIndex']) + 1) % len(q_wrong['options'])
        right_idx = int(q_right['correctIndex'])

        grade_res = client.post(
            '/v1/exams/grade-and-review',
            headers=h_a,
            json={
                'blurCount': 0,
                'totalElapsedMs': 25000,
                'submissions': [
                    {
                        'questionId': q_wrong['questionId'],
                        'chosenOptionIndex': wrong_idx,
                        'elapsedMs': 9000,
                        'reasoningNote': 'Em thử thay số trực tiếp nhưng bị nhầm dấu.',
                    },
                    {
                        'questionId': q_right['questionId'],
                        'chosenOptionIndex': right_idx,
                        'elapsedMs': 14000,
                        'reasoningNote': 'Đặt điều kiện xác định và đối chiếu đạo hàm.',
                    },
                ],
            },
        )
        assert grade_res.status_code == 200, grade_res.text

        # 2C. User A profile synthesizes errors + strengths + npcAskedTopics
        prof_a_res = client.get('/v1/learning/subject-profile?subject=TOAN&grade=12', headers=h_a)
        assert prof_a_res.status_code == 200, prof_a_res.text
        prof_a = prof_a_res.json()
        assert prof_a['userId'] == uid_a
        assert prof_a['subjectCode'] == 'TOAN'
        assert prof_a['profileId'] == doc_id_a
        assert prof_a['masteryPercent'] == prof_a['masteryScore']
        assert prof_a['effectivenessSummary']['masteryPercent'] == prof_a['masteryScore']
        assert prof_a['recommendedTargetTier'] in (2, 3, 4)
        assert any(n['topicId'] == 'nguyen_ham_tich_phan' for n in prof_a['npcAskedTopics'])
        assert any(e['topicId'] == q_wrong['topic'] for e in prof_a['errors'])
        assert q_wrong['topic'] in prof_a['weakTopics']
        assert any(s['topicId'] == q_right['topic'] for s in prof_a['strengths'])
        assert q_right['topic'] in prof_a['strongTopics']
        assert prof_a['effectivenessSummary']['totalPracticed'] >= 2
        assert prof_a['effectivenessSummary']['activeErrorCount'] >= 1
        assert prof_a['effectivenessSummary']['strengthCount'] >= 1
        assert prof_a['effectivenessSummary']['npcSignalCount'] >= 1

        # 2D. Owner A/B isolation: User B sees NONE of User A's errors, strengths, or NPC signals
        prof_b_res = client.get('/v1/learning/subject-profile?subject=TOAN&grade=12', headers=h_b)
        assert prof_b_res.status_code == 200, prof_b_res.text
        prof_b = prof_b_res.json()
        assert prof_b['userId'] == uid_b
        assert prof_b['errors'] == []
        assert prof_b['strengths'] == []
        assert prof_b['npcAskedTopics'] == []
        assert prof_b['weakTopics'] == []
        assert prof_b['strongTopics'] == []
        assert prof_b['effectivenessSummary']['totalPracticed'] == 0


# ==============================================================================
# 3. "Bộ đề chuyển", QĐ 764 Timing, Anti-Guessing & Effectiveness Delta
# ==============================================================================


def test_t149_transition_exam_qd764_timing_and_solution_hiding(tmp_path: Path) -> None:
    cfg = _make_settings(tmp_path, db_name='t149_transition_timing.db')
    with TestClient(create_app(cfg)) as client:
        headers = {'Authorization': 'Bearer dev:t149_timing_user:t@example.com'}

        # Seed NPC question signal first so transition mode detects adaptive focus
        client.post(
            '/v1/cafe/npc/ask',
            headers=headers,
            json={
                'npcId': 'thay-kien-toan',
                'gradeLevel': 'Lớp 12',
                'subjectCode': 'TOAN',
                'questionText': 'Giải thích giúp em bất biến tiệm cận và cực trị hàm số ạ.',
                'includeAudio': False,
            },
        )

        # Full QĐ 764 durations (TOAN=90, NGU_VAN=120, VAT_LY=50)
        for subj, expected_full in (('TOAN', 90), ('NGU_VAN', 120), ('VAT_LY', 50)):
            r = client.post(
                '/v1/exams/generate',
                headers=headers,
                json={
                    'subjectCode': subj,
                    'gradeLevel': 'Lớp 12',
                    'adaptiveMode': 'transition',
                    'timedExam': True,
                    'includeSolutionForPractice': True,  # Must still be hidden during timedExam!
                },
            )
            assert r.status_code == 200, r.text
            d = r.json()
            assert d['fullExamDurationMinutes'] == expected_full
            assert d['transitionExamMeta']['fullExamDurationMinutes'] == expected_full
            assert d['transitionExamMeta']['timedExam'] is True
            assert d['transitionExamMeta']['adaptiveMode'] == 'transition'
            # Scaled duration must be positive and <= full duration
            assert 5 <= d['examDurationMinutes'] <= expected_full
            for q in d['questions']:
                assert 'correctIndex' not in q
                assert 'solution' not in q
                assert 'shortAnswer' not in q
                for st in q.get('statements') or []:
                    assert 'isTrue' not in st
                    assert 'explanationVi' not in st

        # Scaled TOAN transition exam on /v1/exams/generate-practice (questionCount=6 -> round(90*6/22)=25)
        pr = client.post(
            '/v1/exams/generate-practice',
            headers=headers,
            json={
                'subjectCode': 'TOAN',
                'gradeLevel': 'Lớp 12',
                'questionCount': 6,
                'mcqOnly': True,
                'adaptiveMode': 'transition',
                'timedExam': True,
                'includeSolutionForPractice': True,
            },
        )
        assert pr.status_code == 200, pr.text
        prd = pr.json()
        assert prd['fullExamDurationMinutes'] == 90
        assert prd['examDurationMinutes'] == max(5, round(90 * 6 / 22))
        assert prd['transitionExamMeta']['corpusBackedCount'] == 6
        assert prd['transitionExamMeta']['targetDifficultyBoost'] == '+0.5..+1.0'
        assert 'khao_sat_ham_so' in prd['transitionExamMeta']['targetTopicsMix']['npcTopicIds']
        for q in prd['questions']:
            assert 'correctIndex' not in q
            assert 'solution' not in q


def test_t149_grade_and_review_anti_guessing_denies_mastery_and_returns_delta(
    tmp_path: Path,
) -> None:
    cfg = _make_settings(tmp_path, db_name='t149_antiguess.db')
    with TestClient(create_app(cfg)) as client:
        headers = {'Authorization': 'Bearer dev:t149_guess_user:g@example.com'}
        uid = client.get('/v1/me', headers=headers).json()['id']

        # Generate timed TOAN exam with 2 MCQ items (solutions hidden from client)
        gen = client.post(
            '/v1/exams/generate',
            headers=headers,
            json={
                'subjectCode': 'TOAN',
                'gradeLevel': 'Lớp 12',
                'questionCount': 2,
                'mcqOnly': True,
                'adaptiveMode': 'transition',
                'timedExam': True,
            },
        )
        assert gen.status_code == 200, gen.text
        q_list = gen.json()['questions']
        assert len(q_list) == 2
        q_guessed, q_reasoned = q_list[0], q_list[1]

        # Inspect persisted correctIndex in store solely to simulate lucky fast guess vs reasoned answer
        engine = build_engine(cfg)
        SessionLocal = create_session_factory(engine)
        with SessionLocal() as db:
            doc_guess = db.scalar(
                select(EvolvingFirestoreDoc).where(
                    EvolvingFirestoreDoc.collection_name == 'generated_questions',
                    EvolvingFirestoreDoc.doc_id == q_guessed['questionId'],
                )
            )
            doc_reason = db.scalar(
                select(EvolvingFirestoreDoc).where(
                    EvolvingFirestoreDoc.collection_name == 'generated_questions',
                    EvolvingFirestoreDoc.doc_id == q_reasoned['questionId'],
                )
            )
            assert doc_guess is not None and doc_reason is not None
            correct_idx_guess = int(doc_guess.payload_json['correctIndex'])
            correct_idx_reason = int(doc_reason.payload_json['correctIndex'])
        engine.dispose()

        # Submit Question 1 with elapsedMs=900 and empty reasoningNote (lucky fast guess!)
        res_guess_only = client.post(
            '/v1/exams/grade-and-review',
            headers=headers,
            json={
                'blurCount': 0,
                'totalElapsedMs': 900,
                'submissions': [
                    {
                        'questionId': q_guessed['questionId'],
                        'chosenOptionIndex': correct_idx_guess,
                        'elapsedMs': 900,
                        'reasoningNote': '',
                    }
                ],
            },
        )
        assert res_guess_only.status_code == 200, res_guess_only.text
        g_body = res_guess_only.json()
        assert g_body['antiGuessingAudit']['flaggedCount'] == 1
        assert g_body['antiGuessingAudit']['trustStatus'] == 'flagged'
        assert q_guessed['questionId'] in g_body['antiGuessingAudit']['flaggedQuestionIds']

        rev_0 = g_body['reviews'][0]
        assert rev_0['isCorrect'] is True
        assert rev_0['antiGuessing']['guessingFlagged'] is True
        assert rev_0['antiGuessing']['allowMasteryCredit'] is False

        # Mastery must NOT be credited for guessed item; profile records guessing event without strength credit
        delta_guess = g_body['effectivenessDelta']
        assert delta_guess['masteryDelta'] == 0
        assert delta_guess['postMastery'] == delta_guess['preMastery']

        prof_after_guess = client.get(
            '/v1/learning/subject-profile?subject=TOAN&grade=12',
            headers=headers,
        ).json()
        assert prof_after_guess['effectivenessSummary']['guessingEventsCount'] == 1
        assert prof_after_guess['effectivenessSummary']['creditedCorrect'] == 0
        assert prof_after_guess['strengths'] == []

        # Now submit Question 2 deliberately (elapsedMs=12000 + reasoningNote)
        res_reasoned = client.post(
            '/v1/exams/grade-and-review',
            headers=headers,
            json={
                'blurCount': 0,
                'totalElapsedMs': 12000,
                'submissions': [
                    {
                        'questionId': q_reasoned['questionId'],
                        'chosenOptionIndex': correct_idx_reason,
                        'elapsedMs': 12000,
                        'reasoningNote': 'Xét điều kiện xác định và biến đổi công thức chuẩn.',
                    }
                ],
            },
        )
        assert res_reasoned.status_code == 200, res_reasoned.text
        r_body = res_reasoned.json()
        assert r_body['antiGuessingAudit']['flaggedCount'] == 0
        assert r_body['antiGuessingAudit']['trustStatus'] == 'verified'
        assert r_body['reviews'][0]['antiGuessing']['guessingFlagged'] is False
        assert r_body['reviews'][0]['antiGuessing']['allowMasteryCredit'] is True

        delta_reason = r_body['effectivenessDelta']
        assert delta_reason['subjectCode'] == 'TOAN'
        assert delta_reason['postMastery'] > delta_reason['preMastery']
        assert delta_reason['masteryDelta'] > 0
        assert delta_reason['scoreBandDelta'] > 0
        assert len(delta_reason['reinforcedStrengths']) >= 1

        engine2 = build_engine(cfg)
        SessionLocal2 = create_session_factory(engine2)
        with SessionLocal2() as db2:
            mem = db2.scalar(
                select(SubjectMemory).where(
                    SubjectMemory.user_id == uid,
                    SubjectMemory.subject_code == 'TOAN',
                )
            )
            assert mem is not None and mem.mastery_score == delta_reason['postMastery']
        engine2.dispose()


# ==============================================================================
# 4. Real NPC TTS/Voice + Vietsub + Guest Safeguard
# ==============================================================================


def test_t149_speech_service_npc_voices_pcm16_wrapping_and_generate_content_fallback(
    tmp_path: Path,
) -> None:
    # Distinct prebuilt voices for NPC personas (checking both canonical IDs and safe fallback)
    v_ong_hoa = resolve_npc_tts_voice('ong-hoa-ngu-van')['voice']
    v_anh_khoa = resolve_npc_tts_voice('anh-khoa-it')['voice']
    v_ms_vy = resolve_npc_tts_voice('ms-vy-anh')['voice']
    assert len({v_ong_hoa, v_anh_khoa, v_ms_vy}) == 3
    assert {v_ong_hoa, v_anh_khoa, v_ms_vy}.issubset(GEMINI_PREBUILT_VOICES)
    assert resolve_npc_tts_voice('ong-hoa-hoai-co')['voice'] in GEMINI_PREBUILT_VOICES
    assert resolve_npc_tts_voice('ms-vy')['voice'] in GEMINI_PREBUILT_VOICES

    seen_requests: list[tuple[str, dict[str, Any]]] = []
    raw_pcm16 = b'\x10\x00\xf0\xff' * 320  # 1280 bytes raw PCM16 (no RIFF header)

    def handle(request: httpx.Request) -> httpx.Response:
        payload = json.loads(request.content.decode('utf-8'))
        seen_requests.append((request.url.path, payload))
        if request.url.path == '/v1beta/interactions':
            return httpx.Response(503, json={'error': 'interactions unavailable'})
        if request.url.path.endswith(':generateContent'):
            return httpx.Response(
                200,
                json={
                    'candidates': [
                        {
                            'content': {
                                'parts': [
                                    {
                                        'inlineData': {
                                            'mimeType': 'audio/L16;rate=24000',
                                            'data': base64.b64encode(raw_pcm16).decode('ascii'),
                                        }
                                    }
                                ]
                            }
                        }
                    ]
                },
            )
        return httpx.Response(404, json={})

    cfg = _make_settings(
        tmp_path,
        db_name='t149_speech_unit.db',
        gemini_mock_mode=False,
        gemini_api_key='test-gemini-key',
    )
    service = GeminiService(cfg, transport=httpx.MockTransport(handle))

    for npc_id, expected_voice in (
        ('ong-hoa-ngu-van', v_ong_hoa),
        ('anh-khoa-it', v_anh_khoa),
        ('ms-vy-anh', v_ms_vy),
    ):
        wav_bytes, model_used, voice_used = asyncio.run(
            synthesize_npc_reply(
                service,
                'Học chắc từng bước một nha em.',
                npc_id=npc_id,
            )
        )
        assert voice_used == expected_voice
        assert model_used == cfg.gemini_tts_model
        assert wav_bytes.startswith(b'RIFF')
        validate_wav(wav_bytes)
        with wave.open(io.BytesIO(wav_bytes), 'rb') as wf:
            assert wf.getnchannels() == 1
            assert wf.getsampwidth() == 2
            assert wf.getframerate() == 24000
            assert wf.readframes(wf.getnframes()) == raw_pcm16

    gc_calls = [p for path, p in seen_requests if path.endswith(':generateContent')]
    assert len(gc_calls) == 3
    assert gc_calls[0]['generationConfig']['responseModalities'] == ['AUDIO']
    assert gc_calls[0]['generationConfig']['speechConfig']['voiceConfig']['prebuiltVoiceConfig']['voiceName'] == v_ong_hoa
    assert gc_calls[1]['generationConfig']['speechConfig']['voiceConfig']['prebuiltVoiceConfig']['voiceName'] == v_anh_khoa
    assert gc_calls[2]['generationConfig']['speechConfig']['voiceConfig']['prebuiltVoiceConfig']['voiceName'] == v_ms_vy


def test_t149_cafe_npc_ask_and_guest_tts_vietsub_clip_and_rate_limit(
    tmp_path: Path,
) -> None:
    long_reply = (
        'Đầu tiên em gạch chân trạng từ chỉ thời gian trong câu để xác định thì chuẩn xác. '
        'Tiếp theo em kiểm tra sự hòa hợp giữa chủ ngữ số ít hay số nhiều với động từ chính. '
        'Cuối cùng đối chiếu cấu trúc đảo ngữ Hardly had S + V3 when S + V2 và chọn phương án đúng nhất. '
        'Chị tin em làm được chỉ trong ba mươi giây nếu đi đúng ba bước này.'
    )
    assert len(long_reply) > 280
    current_reply = {'text': long_reply}
    raw_pcm16 = b'\x05\x00\xfb\xff' * 240
    tts_texts_sent: list[str] = []
    tts_should_fail = {'flag': False}

    def handle(request: httpx.Request) -> httpx.Response:
        path = request.url.path
        body = json.loads(request.content.decode('utf-8'))
        if path == '/v1beta/interactions':
            return httpx.Response(503, json={'error': 'use generateContent fallback'})
        if path.endswith(':generateContent') and (
            body.get('generationConfig', {}).get('responseModalities') == ['AUDIO']
        ):
            if tts_should_fail['flag']:
                return httpx.Response(503, json={'error': 'tts temporarily down'})
            prompt_text = body['contents'][0]['parts'][0]['text']
            spoken = prompt_text.split('): ', 1)[-1]
            tts_texts_sent.append(spoken)
            return httpx.Response(
                200,
                json={
                    'candidates': [
                        {
                            'content': {
                                'parts': [
                                    {
                                        'inlineData': {
                                            'mimeType': 'audio/L16;rate=24000',
                                            'data': base64.b64encode(raw_pcm16).decode('ascii'),
                                        }
                                    }
                                ]
                            }
                        }
                    ]
                },
            )
        # Text LLM ask_cafe_npc response
        return httpx.Response(
            200,
            json={
                'candidates': [
                    {
                        'content': {
                            'parts': [
                                {
                                    'text': json.dumps(
                                        {
                                            'replyTextVi': current_reply['text'],
                                            'vietsubLines': [
                                                'Bước 1: Gạch chân time marker trước.',
                                                'Bước 2: Soi Hardly had S+V3 when S+V2.',
                                            ],
                                            'followUpHintVi': 'Em chọn mệnh đề nào đi sau when?',
                                            'expression': 'happy',
                                            'gesture': 'wave_hi',
                                        },
                                        ensure_ascii=False,
                                    )
                                }
                            ]
                        }
                    }
                ]
            },
        )

    cfg = _make_settings(
        tmp_path,
        db_name='t149_npc_live_mock.db',
        gemini_mock_mode=False,
        gemini_api_key='test-gemini-key',
    )
    app = create_app(
        cfg,
        gemini_factory=lambda s: GeminiService(s, transport=httpx.MockTransport(handle)),
    )

    with TestClient(app) as client:
        auth_headers = {'Authorization': 'Bearer dev:t149_voice_user:v@example.com'}

        # 4A. Authenticated /v1/cafe/npc/ask with includeAudio=True
        auth_res = client.post(
            '/v1/cafe/npc/ask',
            headers=auth_headers,
            json={
                'npcId': 'ms-vy-anh',
                'gradeLevel': 'Lớp 12',
                'subjectCode': 'TIENG_ANH',
                'questionText': 'Khi nào dùng đảo ngữ Hardly...when ạ?',
                'includeAudio': True,
            },
        )
        assert auth_res.status_code == 200, auth_res.text
        a_data = auth_res.json()
        assert a_data['ttsStatus'] == 'ok'
        assert a_data['ttsVoice'] == 'Leda'
        assert a_data['ttsModel'] == cfg.gemini_tts_model
        assert isinstance(a_data['audioWavBase64'], str)
        _assert_valid_wav_b64(a_data['audioWavBase64'])
        segs = a_data['vietsubSegments']
        assert isinstance(segs, list) and len(segs) > 2
        assert ' '.join(seg['textVi'] for seg in segs) == long_reply
        assert segs[0]['startMs'] == 0 and segs[0]['endMs'] > segs[0]['startMs']
        assert segs[1]['startMs'] == segs[0]['endMs'] and segs[1]['endMs'] > segs[1]['startMs']

        # 4B. A long guest reply stays complete and uses local speech, not a partial WAV.
        tts_texts_sent.clear()
        guest_ip_headers = {'X-Forwarded-For': '203.0.113.77'}
        g_res = client.post(
            '/v1/cafe/npc/ask-guest',
            headers=guest_ip_headers,
            json={
                'npcId': 'anh-khoa-it',
                'gradeLevel': 'Lớp 12',
                'subjectCode': 'TIN_HOC',
                'questionText': 'Trace vòng lặp edge case N=0 giúp em với ạ.',
                'includeAudio': True,
            },
        )
        assert g_res.status_code == 200, g_res.text
        g_data = g_res.json()
        assert g_data['ttsStatus'] == 'fallback_text_only'
        assert g_data['ttsVoice'] == 'Fenrir'
        assert g_data['replyTextVi'] == long_reply
        assert ' '.join(seg['textVi'] for seg in g_data['vietsubSegments']) == long_reply
        assert not tts_texts_sent
        assert g_data['audioWavBase64'] is None

        # 4C. Guest rate-limit (> 10 TTS/min from same IP) degrades safely to fallback_text_only
        # The long reply did not consume a guest synthesis slot.
        current_reply['text'] = 'Gợi ý ngắn gọn, em thử kiểm tra dữ kiện nhé.'
        for _ in range(10):
            ok_more = client.post(
                '/v1/cafe/npc/ask-guest',
                headers=guest_ip_headers,
                json={
                    'npcId': 'anh-khoa-it',
                    'gradeLevel': 'Lớp 12',
                    'subjectCode': 'TIN_HOC',
                    'questionText': 'Kiểm tra độ phức tạp O(n log n).',
                    'includeAudio': True,
                },
            )
            assert ok_more.status_code == 200
            assert ok_more.json()['ttsStatus'] == 'ok'

        # 11th request from same IP hits guest TTS quota cap -> safe text-only fallback
        capped = client.post(
            '/v1/cafe/npc/ask-guest',
            headers=guest_ip_headers,
            json={
                'npcId': 'anh-khoa-it',
                'gradeLevel': 'Lớp 12',
                'subjectCode': 'TIN_HOC',
                'questionText': 'Câu thứ 11 vẫn phải trả lời chữ an toàn.',
                'includeAudio': True,
            },
        )
        assert capped.status_code == 200, capped.text
        capped_data = capped.json()
        assert capped_data['ttsStatus'] == 'fallback_text_only'
        assert capped_data['audioWavBase64'] is None
        assert len(capped_data['replyTextVi']) > 10
        assert len(capped_data['vietsubSegments']) >= 1

        # Authenticated speech also avoids a partial WAV over its 800-character limit.
        current_reply['text'] = 'x' * 800
        tts_texts_sent.clear()
        boundary_auth = client.post(
            '/v1/cafe/npc/ask',
            headers=auth_headers,
            json={
                'npcId': 'ms-vy-anh',
                'gradeLevel': 'Lớp 12',
                'questionText': 'Kiểm tra giới hạn âm thanh đầy đủ.',
                'includeAudio': True,
            },
        )
        assert boundary_auth.status_code == 200, boundary_auth.text
        assert boundary_auth.json()['ttsStatus'] == 'ok'
        assert boundary_auth.json()['replyTextVi'] == 'x' * 800
        assert tts_texts_sent == ['x' * 800]

        current_reply['text'] = 'x' * 801
        over_boundary_auth = client.post(
            '/v1/cafe/npc/ask',
            headers=auth_headers,
            json={
                'npcId': 'ms-vy-anh',
                'gradeLevel': 'Lớp 12',
                'questionText': 'Kiểm tra câu dài vượt giới hạn âm thanh.',
                'includeAudio': True,
            },
        )
        assert over_boundary_auth.status_code == 200, over_boundary_auth.text
        assert over_boundary_auth.json()['ttsStatus'] == 'fallback_text_only'
        assert over_boundary_auth.json()['replyTextVi'] == 'x' * 801
        assert over_boundary_auth.json()['audioWavBase64'] is None
        assert tts_texts_sent == ['x' * 800]

        # 4D. TTS provider error degrades safely to fallback_text_only on authenticated endpoint
        current_reply['text'] = long_reply
        tts_should_fail['flag'] = True
        err_res = client.post(
            '/v1/cafe/npc/ask',
            headers=auth_headers,
            json={
                'npcId': 'ong-hoa-ngu-van',
                'gradeLevel': 'Lớp 12',
                'subjectCode': 'NGU_VAN',
                'questionText': 'Phân tích biện pháp tu từ trong bài thơ.',
                'includeAudio': True,
            },
        )
        assert err_res.status_code == 200, err_res.text
        err_data = err_res.json()
        assert err_data['ttsStatus'] == 'fallback_text_only'
        assert err_data['audioWavBase64'] is None
        assert err_data['ttsVoice'] == 'Charon'
        assert len(err_data['vietsubSegments']) >= 1


# ==============================================================================
# 5. Gate 1/2 Regression Contracts: Delete Purge, Blur Audit, Pruning & WAV Odd Guard
# ==============================================================================


def test_t149_delete_me_purges_learning_profile_and_question_history_leaving_others_intact(
    tmp_path: Path,
) -> None:
    cfg = _make_settings(tmp_path, db_name='t149_delete_purge.db')
    with TestClient(create_app(cfg)) as client:
        h_a = {'Authorization': 'Bearer dev:t149_del_a:dela@example.com'}
        h_b = {'Authorization': 'Bearer dev:t149_del_b:delb@example.com'}
        uid_a = client.get('/v1/me', headers=h_a).json()['id']
        uid_b = client.get('/v1/me', headers=h_b).json()['id']

        for h in (h_a, h_b):
            assert (
                client.post(
                    '/v1/cafe/npc/ask',
                    headers=h,
                    json={
                        'npcId': 'thay-kien-toan',
                        'gradeLevel': 'Lớp 12',
                        'subjectCode': 'TOAN',
                        'questionText': 'Ôn tập nguyên hàm từng phần.',
                        'includeAudio': False,
                    },
                ).status_code
                == 200
            )
            gen = client.post(
                '/v1/exams/generate',
                headers=h,
                json={
                    'subjectCode': 'TOAN',
                    'gradeLevel': 'Lớp 12',
                    'mcqOnly': True,
                    'questionCount': 1,
                    'adaptiveMode': 'transition',
                    'timedExam': False,
                },
            )
            assert gen.status_code == 200
            q0 = gen.json()['questions'][0]
            assert (
                client.post(
                    '/v1/exams/grade-and-review',
                    headers=h,
                    json={
                        'blurCount': 0,
                        'totalElapsedMs': 6000,
                        'submissions': [
                            {
                                'questionId': q0['questionId'],
                                'chosenOptionIndex': 0,
                                'elapsedMs': 6000,
                                'reasoningNote': 'Kiểm tra công thức chuẩn.',
                            }
                        ],
                    },
                ).status_code
                == 200
            )

        engine = build_engine(cfg)
        SessionLocal = create_session_factory(engine)
        with SessionLocal() as db:
            a_docs_before = list(
                db.scalars(
                    select(EvolvingFirestoreDoc).where(
                        EvolvingFirestoreDoc.collection_name.in_(
                            ('user_learning_profiles', 'user_question_history')
                        ),
                        (
                            EvolvingFirestoreDoc.doc_id.like(f'{uid_a}_%')
                            | (EvolvingFirestoreDoc.doc_id == uid_a)
                        ),
                    )
                )
            )
            b_docs_before = list(
                db.scalars(
                    select(EvolvingFirestoreDoc).where(
                        EvolvingFirestoreDoc.collection_name.in_(
                            ('user_learning_profiles', 'user_question_history')
                        ),
                        (
                            EvolvingFirestoreDoc.doc_id.like(f'{uid_b}_%')
                            | (EvolvingFirestoreDoc.doc_id == uid_b)
                        ),
                    )
                )
            )
            assert len(a_docs_before) >= 2
            assert len(b_docs_before) >= 2
        engine.dispose()

        del_res = client.delete('/v1/me', headers=h_a)
        assert del_res.status_code == 202, del_res.text

        engine2 = build_engine(cfg)
        SessionLocal2 = create_session_factory(engine2)
        with SessionLocal2() as db2:
            a_docs_after = list(
                db2.scalars(
                    select(EvolvingFirestoreDoc).where(
                        EvolvingFirestoreDoc.collection_name.in_(
                            ('user_learning_profiles', 'user_question_history')
                        ),
                        (
                            EvolvingFirestoreDoc.doc_id.like(f'{uid_a}_%')
                            | (EvolvingFirestoreDoc.doc_id == uid_a)
                        ),
                    )
                )
            )
            b_docs_after = list(
                db2.scalars(
                    select(EvolvingFirestoreDoc).where(
                        EvolvingFirestoreDoc.collection_name.in_(
                            ('user_learning_profiles', 'user_question_history')
                        ),
                        (
                            EvolvingFirestoreDoc.doc_id.like(f'{uid_b}_%')
                            | (EvolvingFirestoreDoc.doc_id == uid_b)
                        ),
                    )
                )
            )
            assert a_docs_after == []
            assert len(b_docs_after) == len(b_docs_before)
        engine2.dispose()


def test_t149_grade_and_review_high_blur_flags_audit_even_with_zero_fast_taps(
    tmp_path: Path,
) -> None:
    cfg = _make_settings(tmp_path, db_name='t149_blur_audit.db')
    with TestClient(create_app(cfg)) as client:
        headers = {'Authorization': 'Bearer dev:t149_blur_user:blur@example.com'}
        gen = client.post(
            '/v1/exams/generate',
            headers=headers,
            json={
                'subjectCode': 'TOAN',
                'gradeLevel': 'Lớp 12',
                'mcqOnly': True,
                'questionCount': 1,
                'adaptiveMode': 'transition',
                'timedExam': True,
            },
        )
        assert gen.status_code == 200
        q0 = gen.json()['questions'][0]

        grade = client.post(
            '/v1/exams/grade-and-review',
            headers=headers,
            json={
                'blurCount': 3,
                'totalElapsedMs': 14000,
                'submissions': [
                    {
                        'questionId': q0['questionId'],
                        'chosenOptionIndex': 0,
                        'elapsedMs': 14000,
                        'reasoningNote': 'Tính toán đầy đủ nhưng chuyển tab 3 lần.',
                    }
                ],
            },
        )
        assert grade.status_code == 200, grade.text
        audit = grade.json()['antiGuessingAudit']
        assert audit['flaggedCount'] == 0
        assert audit['blurCount'] == 3
        assert audit['trustStatus'] == 'flagged'
        assert 'rời màn hình 3 lần' in audit['noteVi']
        assert not audit['noteVi'].startswith('Nhịp làm bài tự nhiên')


def test_t149_guest_tts_bucket_pruning_and_odd_pcm16_and_odd_chunk_wav_rejection(
    tmp_path: Path,
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    # 1. Odd-byte PCM16 trims safely to even frame size; 1-byte PCM16 raises ValueError
    wav_trimmed = pcm16_to_wav_bytes(b'\x10\x00\x99')
    assert wav_trimmed.startswith(b'RIFF')
    validate_wav(wav_trimmed)
    with wave.open(io.BytesIO(wav_trimmed), 'rb') as wf:
        assert wf.getnframes() == 1

    with pytest.raises(ValueError, match='empty pcm payload'):
        pcm16_to_wav_bytes(b'\x7f')

    # 2. RIFF WAV with an odd data chunk size (3 bytes) must be rejected by validate_wav
    bad_wav = bytearray(wav_trimmed)
    data_idx = bad_wav.find(b'data')
    assert data_idx != -1
    bad_wav[data_idx + 4 : data_idx + 8] = (3).to_bytes(4, 'little')
    with pytest.raises(GeminiServiceError) as exc_info:
        validate_wav(bytes(bad_wav))
    assert exc_info.value.code == 'SPEECH_INVALID_AUDIO'

    # 3. Guest TTS buckets prune expired IPs cleanly once >256 IPs accumulate
    raw_pcm16 = b'\x02\x00\xfe\xff' * 120
    clock = {'now': 1000.0}
    monkeypatch.setattr('app.routes.v1.time.monotonic', lambda: clock['now'])

    def handle(request: httpx.Request) -> httpx.Response:
        path = request.url.path
        body = json.loads(request.content.decode('utf-8'))
        if path == '/v1beta/interactions':
            return httpx.Response(503, json={'error': 'fallback'})
        if path.endswith(':generateContent') and (
            body.get('generationConfig', {}).get('responseModalities') == ['AUDIO']
        ):
            return httpx.Response(
                200,
                json={
                    'candidates': [
                        {
                            'content': {
                                'parts': [
                                    {
                                        'inlineData': {
                                            'mimeType': 'audio/L16;rate=24000',
                                            'data': base64.b64encode(raw_pcm16).decode('ascii'),
                                        }
                                    }
                                ]
                            }
                        }
                    ]
                },
            )
        return httpx.Response(
            200,
            json={
                'candidates': [
                    {
                        'content': {
                            'parts': [
                                {
                                    'text': json.dumps(
                                        {
                                            'replyTextVi': 'Gợi ý ngắn gọn.',
                                            'vietsubLines': ['Gợi ý ngắn gọn.'],
                                            'followUpHintVi': 'Thử tiếp nhé.',
                                            'expression': 'happy',
                                            'gesture': 'nod',
                                        },
                                        ensure_ascii=False,
                                    )
                                }
                            ]
                        }
                    }
                ]
            },
        )

    cfg = _make_settings(
        tmp_path,
        db_name='t149_prune.db',
        gemini_mock_mode=False,
        gemini_api_key='test-gemini-key',
    )
    app = create_app(
        cfg,
        gemini_factory=lambda s: GeminiService(s, transport=httpx.MockTransport(handle)),
    )
    with TestClient(app) as client:
        # Exhaust quota (10 calls) for IP 198.51.100.1 at t=1000.0
        for _ in range(10):
            r = client.post(
                '/v1/cafe/npc/ask-guest',
                headers={'X-Forwarded-For': '198.51.100.1'},
                json={
                    'npcId': 'anh-khoa-it',
                    'questionText': 'Test bucket cap.',
                    'includeAudio': True,
                },
            )
            assert r.status_code == 200 and r.json()['ttsStatus'] == 'ok'
        assert (
            client.post(
                '/v1/cafe/npc/ask-guest',
                headers={'X-Forwarded-For': '198.51.100.1'},
                json={
                    'npcId': 'anh-khoa-it',
                    'questionText': 'Test bucket cap 11.',
                    'includeAudio': True,
                },
            ).json()['ttsStatus']
            == 'fallback_text_only'
        )

        # Populate > 256 distinct IPs to trigger _prune_guest_tts_buckets after 61s
        clock['now'] = 1065.0
        for idx in range(265):
            ip = f'198.51.{idx // 250}.{(idx % 250) + 2}'
            res = client.post(
                '/v1/cafe/npc/ask-guest',
                headers={'X-Forwarded-For': ip},
                json={
                    'npcId': 'anh-khoa-it',
                    'questionText': 'Prune check.',
                    'includeAudio': True,
                },
            )
            assert res.status_code == 200
            assert res.json()['ttsStatus'] == 'ok'

        # Original IP's expired bucket was pruned cleanly and succeeds again
        res_after = client.post(
            '/v1/cafe/npc/ask-guest',
            headers={'X-Forwarded-For': '198.51.100.1'},
            json={
                'npcId': 'anh-khoa-it',
                'questionText': 'Sau khi prune vẫn hoạt động.',
                'includeAudio': True,
            },
        )
        assert res_after.status_code == 200
        assert res_after.json()['ttsStatus'] == 'ok'
