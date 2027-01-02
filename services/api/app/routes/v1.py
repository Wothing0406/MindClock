from collections import deque
from datetime import datetime, timedelta, timezone, tzinfo
import base64
import hashlib
import time
from typing import Any, Callable
import uuid
from zoneinfo import ZoneInfo, ZoneInfoNotFoundError

import anyio
from fastapi import APIRouter, Body, Depends, Header, HTTPException, Query, Request, Response, UploadFile, File, Form, WebSocket, WebSocketDisconnect, status
import jwt
from jwt.exceptions import InvalidTokenError
from sqlalchemy import delete, desc, func, select, text
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.auth.verify_token import AuthenticatedPrincipal, verify_bearer_token
from app.config import Settings, get_settings
from app.db.models import (
    AiQuotaCounter,
    AiWorkBackup,
    Alarm,
    AlarmSession,
    Attempt,
    ConsentEvent,
    CommitmentGroup,
    CommitmentGroupBusyDay,
    CommitmentGroupInvite,
    CommitmentGroupJoinRequest,
    CommitmentGroupMember,
    CommitmentPetCare,
    DailyReport,
    EmailOtpCode,
    EvolvingFirestoreDoc,
    FocusShiftSession,
    FriendRequest,
    Friendship,
    GroupMistakeBounty,
    GroupStudySchedule,
    GroupStudyScheduleMember,
    IdempotencyRecord,
    IosAlarmSyncState,
    LocalAuthAccount,
    MatchPlayer,
    MatchQueue,
    Question,
    RoundAction,
    RoundSubmission,
    StudyRoom,
    StudyRoomMember,
    StudySession,
    SubjectMemory,
    TimetableSlot,
    TopicProgress,
    User,
    UserBlock,
    UserCommunityProfile,
    UserWallet,
    WalletLedger,
    WebAuthHandoff,
    XpLedger,
)
from app.repositories.idempotency import lookup_idempotency, save_idempotency
from app.services.progression import (
    DAILY_REPORT_XP,
    STREAK_XP_REASONS,
    build_streak_snapshot,
    progress_level,
    review_streak,
)
from app.services.wallet_service import (
    WalletDomainError,
    award_morning_alarm_wallet,
    buy_wallet_item,
    consume_break_ticket_or_coins_for_alarm,
    earn_wallet_reward,
    get_or_create_wallet,
    wallet_to_wire,
)
from app.services.web_push_service import (
    delete_push_subscription,
    send_web_push_to_user,
    upsert_push_subscription,
)
from app.services.cafe_npc_catalog import CAFE_NPC_CATALOG, get_cafe_npc
from app.services.npc_speech_text import synthesis_text_if_complete
from app.services.cafe_world_hub import CafeWorldHub
from app.services.morning_deck_service import (
    compute_progressive_difficulty_band,
    compute_user_streak_days,
    prepare_morning_micro_quiz,
    prepare_or_get_daily_morning_deck,
    solve_verified_archetype_item,
    submit_morning_micro_quiz,
)
from app.services.firestore_bank_store import FirestoreBankStore
from app.services.quality_feedback_loop import (
    record_question_attempt,
    sweep_and_archive_easy_questions,
)
from app.services.question_generator import (
    canonical_subject_code,
    generate_exam_or_practice_set,
    grade_and_explain_submission,
    resolve_topic_pacing_and_difficulty,
    sanitize_student_question_doc,
    validate_displayed_mcq_options,
    sync_daily_curriculum_with_ai_if_needed,
)
from app.services.reviewed_english_pool import InsufficientReviewedQuestions
from app.services.reviewed_english_sessions import (
    ReviewedSessionError,
    create_reviewed_english_session,
    grade_reviewed_english_session,
)
from app.services.boss_arena_service import (
    MatrixBossError,
    create_boss_encounter_bundle,
    create_matrix_boss_encounter,
    list_unlocked_subject_bosses,
    submit_matrix_checkpoint_result,
)
from app.services.npc_persona_engine import (
    PlayerPersonaContext,
    build_contextual_opening_line,
    get_persona_profile,
)
from app.game.rpg_classes_and_items import get_public_rpg_catalog
from app.services.fsrs6_scheduler import (
    optimize_qd764_part2_subitems,
    review_fsrs6_card,
)
from app.services.mctq_circadian_service import (
    build_if_then_sleep_plan,
    compute_mctq_metrics,
    compute_sleep_regularity_index,
)
from app.services.sympy_verifier import verify_equation_equivalence
from app.services.rpg_battle_arena_service import (
    RPG_BATTLE_HUB,
    RpgArenaError,
)
from app.services.speech_service import (
    reserve_speech,
    resolve_npc_tts_voice,
    synthesize_npc_reply,
    synthesize_reply,
)
from app.services.vnhsge_corpus_analyzer import get_subject_corpus_insights
from app.services.learning_profile_service import (
    compute_post_exam_effectiveness_delta,
    evaluate_submission_anti_guessing,
    record_npc_question_signal,
    record_practice_outcome_signal,
    synthesize_subject_learning_profile,
)
from app.schemas import (
    AlarmUpsertRequest,
    BossEncounterRequest,
    CafeChannelJoinRequest,
    CafeNpcAskRequest,
    CafeNpcDynamicLinesRequest,
    ExamGenerateRequest,
    ExamGradeSheetRequest,
    MatrixConfirmRequest,
    MatrixParseRequest,
    GroupPixelChatRequest,
    MatrixCheckpointRequest,
    MatrixCheckpointSubmitRequest,
    MatrixShareGroupRequest,
    DualConsentRequest,
    Fsrs6Part2OptimizeRequest,
    Fsrs6ReviewRequest,
    IfThenSleepPlanRequest,
    MathVerifyRequest,
    MctqAssessRequest,
    StudyReceiptRequest,
    SprintCreateRequest,
    SprintEnrollRequest,
    SprintRescheduleRequest,
    LearningAttemptRecordRequest,
    MorningDeckPrepareRequest,
    PersonaGreetingRequest,
    RaidAnswerRequest,
    RaidJoinRequest,
    RaidReadyRequest,
    RaidRoomCreateRequest,
    RaidStartRequest,
    RaidUseItemRequest,
    TeamPvpAnswerRequest,
    TeamPvpCreateRequest,
    TeamPvpJoinRequest,
    TeamPvpStartRequest,
    ConsentUpdateRequest,
    DailyReportSubmitRequest,
    AiWorkBackupUpsertRequest,
    FriendRequestCreate,
    FriendRespondRequest,
    LiveTokenRequest,
    PersonalizedQuestionRequest,
    ProfilePatchRequest,
    SessionAnswerRequest,
    SessionCreateRequest,
    SessionEventRequest,
    SessionFeedbackRequest,
    StudyAiMatchRequest,
    CommitmentGroupCreateRequest,
    CommitmentBusyDayRequest,
    CommitmentGroupInviteRequest,
    CommitmentGroupDecisionRequest,
    CommitmentGroupJoinRequestCreate,
    CommitmentGroupScheduleCreateRequest,
    CommitmentGroupBountyCreateRequest,
    CommitmentGroupBountyRescueRequest,
    StudyHelpRequest,
    StudySpeechRequest,
    StudyRoomCreateRequest,
    StudyRoomHeartbeatRequest,
    StudyRoomInviteCreateRequest,
    StudyRoomInviteRedeemRequest,
    StudyRoomJoinRequest,
    StudyRoomLeaveRequest,
    StudyRoomMediaPatchRequest,
    StudyRoomSettingsPatchRequest,
    StudySessionCreateRequest,
    StudySessionFinishRequest,
    SubjectMemoryPatchRequest,
    TimetablePutRequest,
    TimetableParseImageRequest,
    UserBlockRequest,
    WalletBuyItemRequest,
    WalletEarnRequest,
    WalletUseBreakTicketRequest,
    PvpMatchmakeRequest,
    PvpRoundSubmitRequest,
    PvpRoundActionRequest,
)
from app.services.community_service import (
    CommunityService,
    CommunityServiceError,
    normalize_study_level,
)
from app.services.commitment_group_service import (
    CommitmentGroupError,
    CommitmentGroupService,
)
from app.services.pvp_match_service import (
    PvpMatchService,
    PvpServiceError,
)
from app.services.profile_showcase_service import (
    build_matched_rival_suggestions,
    build_profile_showcase,
    build_weekly_subject_leaderboard,
    compute_user_cosmetic_unlocks,
)
from app.services.eduskills_adapter import (
    extract_post_attempt_reveal_vi,
    extract_public_morning_card,
    sanitize_pre_reveal_hint,
)
from app.services.answer_normalizer import is_answer_accepted
from app.services.matrix_ingestion_service import (
    MatrixIngestionError,
    archive_and_clean_matrix,
    compute_matrix_forecast,
    confirm_matrix_cells,
    create_draft_matrix,
    delete_matrix,
    extract_text_from_upload_bytes,
    list_vault_matrices,
    serialize_matrix,
    share_matrix_to_group,
)
from app.services.daily_pick_service import (
    pick_daily_subject_for_group,
    pick_daily_subject_for_user,
)
from app.services.redis_runtime import (
    redis_append_json_list,
    redis_get_json_list,
    redis_mark_once,
)
from app.services.pixel_chat_service import (
    ONE_TAP_SIGNALS,
    PixelChatError,
    build_study_receipt,
    list_lobby_matrix_templates,
    post_group_pixel_message,
    require_group_member,
)
from app.services.sprint_scheduler_service import (
    SprintError,
    create_group_sprint,
    enroll_member_in_sprint,
    get_sprint_board,
    leave_sprint_enrollment,
    list_group_sprints,
    record_sprint_day_completion,
    reschedule_sprint_day,
    serialize_sprint,
)
from app.services.ai_quota_backup_service import (
    check_and_consume_ai_quota,
    get_quota_snapshot,
    list_work_backups,
    mark_upstream_quota_exhausted,
    serialize_work_backup,
    upsert_work_backup,
    utc_now as ai_utc_now,
)
from app.services.eduskills_adapter import normalize_subject_code
from app.services.gemini_service import (
    OFFLINE_HELP_FALLBACK_VI,
    GeminiService,
    GeminiServiceError,
    build_vietsub_segments,
)
from app.services.subject_memory_service import (
    build_quick_morning_challenge,
    compute_school_week,
    ensure_memories_for_user,
    normalize_grade_band,
    pick_today_subject_from_timetable,
    record_attempt_outcome,
    resolve_curriculum_for_week,
)


def _api_error(
    status_code: int,
    code: str,
    message: str,
    retryable: bool = False,
    details: dict[str, Any] | None = None,
) -> HTTPException:
    err_body: dict[str, Any] = {
        'code': code,
        'message': message,
        'requestId': f'req_{uuid.uuid4().hex[:12]}',
        'retryable': retryable,
    }
    if details is not None:
        err_body['details'] = details
    return HTTPException(
        status_code=status_code,
        detail={'error': err_body},
    )


def _alarm_to_wire(alarm: Alarm) -> dict[str, Any]:
    return {
        'id': alarm.id,
        'localTime': alarm.local_time,
        'timeZone': alarm.time_zone,
        'weekdays': alarm.weekdays_json or [],
        'enabled': alarm.enabled,
        'challengeMode': alarm.challenge_mode,
        'snoozeMinutes': alarm.snooze_minutes,
        'revision': alarm.revision,
    }


def _question_to_personalized_wire(
    q: Question,
    *,
    fallback_used: bool = False,
    stage: str | None = None,
    seed_question_id: str | None = None,
) -> dict[str, Any]:
    return {
        'questionId': q.id,
        'subjectCode': q.subject_code,
        'gradeBand': q.grade_band,
        'topicId': q.topic_id,
        'difficulty': q.difficulty,
        'stage': stage or 'applied',
        'seedQuestionId': seed_question_id,
        'prompt': q.prompt,
        'reasoningPromptVi': q.reasoning_prompt_vi,
        'steps': (q.rubric_json or {}).get('steps', []),
        'acceptedAnswers': (q.answer_spec_json or {}).get('accepted', []),
        'hintVi': (q.rubric_json or {}).get('hint_vi'),
        'status': q.status,
        'sourceType': q.source_type,
        'modelVersion': q.model_version or 'approved-bank',
        'xpAwarded': 0,
        'fallbackUsed': fallback_used,
    }


def _challenge_base_xp(question: Question | None, q_format: str) -> int:
    """Thưởng EXP theo độ khó thực tế: câu ngắn cơ bản +10, vận dụng +15, đề ngắn/khó +20."""
    if q_format == 'mini_quiz':
        return 20
    if question is None:
        return 10
    diff = int(getattr(question, 'difficulty', 1) or 1)
    if getattr(question, 'source_type', '') == 'ai_personalized_draft':
        return 10
    if diff >= 3:
        return 20
    if diff == 2:
        return 15
    return 10


def _compute_session_xp_award(
    db: Session,
    *,
    user_id: str,
    session: AlarmSession,
    question: Question | None,
    q_format: str,
) -> tuple[int, bool]:
    """Tính EXP ghi nhận cho phiên báo thức: hỗ trợ chuông sáng (1/ngày) & chuông ngoài (prefix extra:, tối đa 2/ngày)."""
    already_this_session = (
        session.state == 'completed'
        or db.scalar(
            select(XpLedger.id).where(
                XpLedger.user_id == user_id,
                XpLedger.source_type == 'alarm_session',
                XpLedger.source_id == session.id,
            )
        )
        is not None
    )
    if already_this_session:
        return 0, True

    is_extra_alarm = str(session.alarm_id or '').startswith('extra:')
    if is_extra_alarm:
        extra_rewarded_today = int(
            db.scalar(
                select(func.count(func.distinct(AlarmSession.id)))
                .select_from(AlarmSession)
                .join(
                    XpLedger,
                    (XpLedger.source_type == 'alarm_session')
                    & (XpLedger.source_id == AlarmSession.id),
                )
                .where(
                    AlarmSession.user_id == user_id,
                    AlarmSession.local_date == session.local_date,
                    AlarmSession.alarm_id.like('extra:%'),
                    AlarmSession.id != session.id,
                    XpLedger.delta > 0,
                )
            )
            or 0
        )
        if extra_rewarded_today >= 2:
            return 0, True
        return _challenge_base_xp(question, q_format), False

    already_completed_today = (
        db.scalar(
            select(AlarmSession.id).where(
                AlarmSession.user_id == user_id,
                AlarmSession.local_date == session.local_date,
                AlarmSession.state == 'completed',
                ~AlarmSession.alarm_id.like('extra:%'),
                AlarmSession.id != session.id,
            )
        )
        is not None
    )
    if already_completed_today:
        return 0, True
    return _challenge_base_xp(question, q_format), False


def _select_published_question(
    db: Session,
    *,
    user_id: str,
    subject_code: str,
    grade_band: str,
    exclude_ids: set[str] | None = None,
) -> Question | None:
    clean_subject = normalize_subject_code(subject_code)
    target_grade = normalize_grade_band(grade_band)
    blocked = exclude_ids or set()
    weak_topic_ids = list(
        db.scalars(
            select(TopicProgress.topic_id)
            .where(
                TopicProgress.user_id == user_id,
                TopicProgress.subject_code == clean_subject,
                TopicProgress.attempts > TopicProgress.correct,
            )
            .order_by(TopicProgress.updated_at.asc())
        )
    )
    candidates = [
        q
        for q in db.scalars(
            select(Question).where(
                Question.status == 'published',
                Question.source_type == 'approved_bank',
                Question.subject_code == clean_subject,
                Question.grade_band == target_grade,
            )
        )
        if q.id not in blocked
    ]
    if not candidates:
        return None
    for q in candidates:
        if q.topic_id in weak_topic_ids:
            return q
    return candidates[0]


STUDY_XP_REASON = 'study_time_v0_1'
STUDY_XP_MAX_SESSION = 12
STUDY_XP_MAX_DAILY = 30


def _resolve_user_tz(tz_name: str | None) -> tzinfo:
    clean = (tz_name or 'Asia/Ho_Chi_Minh').strip() or 'Asia/Ho_Chi_Minh'
    try:
        return ZoneInfo(clean)
    except ZoneInfoNotFoundError:
        if clean == 'Asia/Ho_Chi_Minh':
            return timezone(timedelta(hours=7))
        return timezone.utc


def _as_utc(dt: datetime) -> datetime:
    if dt.tzinfo is None:
        return dt.replace(tzinfo=timezone.utc)
    return dt.astimezone(timezone.utc)


def _parse_utc_iso(raw: str | None) -> datetime | None:
    if not raw or not raw.strip():
        return None
    cleaned = raw.strip()
    if cleaned.endswith('Z'):
        cleaned = f'{cleaned[:-1]}+00:00'
    try:
        parsed = datetime.fromisoformat(cleaned)
    except ValueError:
        return None
    return _as_utc(parsed)


def _used_study_xp_today(
    db: Session,
    *,
    user_id: str,
    user_tz: tzinfo,
    now_utc: datetime,
) -> int:
    local_today = now_utc.astimezone(user_tz).date()
    rows = db.execute(
        select(XpLedger.delta, XpLedger.created_at).where(
            XpLedger.user_id == user_id,
            XpLedger.source_type == 'study_session',
            XpLedger.reason == STUDY_XP_REASON,
        )
    ).all()
    total = 0
    for delta, created_at in rows:
        if created_at is None:
            continue
        if _as_utc(created_at).astimezone(user_tz).date() == local_today:
            total += int(delta or 0)
    return total


def _compute_and_record_study_xp(
    db: Session,
    *,
    user: User,
    study_session: StudySession,
    final_state: str,
    elapsed_wall_seconds: int,
    in_app_focus_seconds: int,
    ended_at_iso: str | None,
    now_utc: datetime,
) -> tuple[int, str, int]:
    """Tính và ghi EXP học tập `study-time-v0.1` an toàn trên server trong transaction."""
    user_tz = _resolve_user_tz(user.time_zone)
    used_today = _used_study_xp_today(
        db,
        user_id=user.id,
        user_tz=user_tz,
        now_utc=now_utc,
    )
    remaining_before = max(0, STUDY_XP_MAX_DAILY - used_today)

    if final_state not in ('completed', 'finished'):
        return 0, 'not_completed', remaining_before

    if elapsed_wall_seconds > 0 and in_app_focus_seconds > elapsed_wall_seconds:
        return 0, 'untrusted_timing', remaining_before
    if in_app_focus_seconds > 43200:
        return 0, 'untrusted_timing', remaining_before

    if ended_at_iso is not None and ended_at_iso.strip():
        parsed_ended = _parse_utc_iso(ended_at_iso)
        if parsed_ended is None:
            return 0, 'untrusted_timing', remaining_before
        if parsed_ended > now_utc + timedelta(minutes=5):
            return 0, 'untrusted_timing', remaining_before
        if (
            study_session.started_at is not None
            and parsed_ended < _as_utc(study_session.started_at) - timedelta(seconds=60)
        ):
            return 0, 'untrusted_timing', remaining_before

    effective_active = (
        in_app_focus_seconds
        if elapsed_wall_seconds <= 0
        else min(in_app_focus_seconds, elapsed_wall_seconds)
    )
    if effective_active < 300:
        return 0, 'below_minimum_duration', remaining_before

    already_recorded = db.scalar(
        select(XpLedger.id).where(
            XpLedger.user_id == user.id,
            XpLedger.source_type == 'study_session',
            XpLedger.source_id == study_session.id,
            XpLedger.reason == STUDY_XP_REASON,
        )
    )
    if already_recorded is not None:
        return 0, 'already_recorded', remaining_before

    raw_xp = min(effective_active // 300, STUDY_XP_MAX_SESSION)
    xp_awarded = min(raw_xp, remaining_before)
    if xp_awarded <= 0:
        return 0, 'daily_cap_reached', 0

    db.add(
        XpLedger(
            user_id=user.id,
            source_type='study_session',
            source_id=study_session.id,
            reason=STUDY_XP_REASON,
            delta=xp_awarded,
        )
    )
    db.flush()
    return xp_awarded, 'confirmed', max(0, remaining_before - xp_awarded)


def _has_granted_consent(db: Session, user_id: str, scope: str) -> bool:
    latest = db.scalar(
        select(ConsentEvent)
        .where(ConsentEvent.user_id == user_id, ConsentEvent.scope == scope)
        .order_by(desc(ConsentEvent.occurred_at))
        .limit(1)
    )
    return bool(latest and latest.granted)


def _create_reviewed_english_exam(
    db: Session,
    *,
    owner_id: str,
    grade: str,
    count: int,
    timed: bool,
    pacing_scope: str,
    topic: str | None,
    exclude_refs: list[str],
    session_id: str | None = None,
) -> dict[str, Any]:
    if pacing_scope != 'full_year':
        raise _api_error(422, 'FULL_YEAR_REQUIRED', 'Đề 40 câu cần chọn tổng ôn cả năm.')
    try:
        return create_reviewed_english_session(
            db,
            owner_id=owner_id,
            grade_band=grade,
            count=count,
            timed_exam=timed,
            topic_id=topic or None,
            exclude_refs=exclude_refs,
            session_id=session_id,
        )
    except InsufficientReviewedQuestions as exc:
        raise _api_error(
            409,
            'REVIEWED_EXAM_NOT_READY',
            'Chưa đủ câu Tiếng Anh đã duyệt để tạo đề này.',
            details={'requested': exc.requested, 'available': exc.available},
        ) from exc
    except ReviewedSessionError as exc:
        raise _api_error(exc.status, exc.code, str(exc)) from exc
    except ValueError as exc:
        raise _api_error(422, 'INVALID_EXAM_REQUEST', str(exc)) from exc


def _resolve_request_client_ip(request: Request) -> str:
    return (
        request.headers.get('cf-connecting-ip')
        or (request.headers.get('x-forwarded-for') or '').split(',')[0].strip()
        or (request.client.host if request.client else 'local')
    )


def create_v1_router(
    *,
    get_db: Callable[..., Any],
    get_current_user: Callable[..., Any],
    gemini_factory: Callable[[Settings], GeminiService] | None = None,
) -> APIRouter:
    router = APIRouter(prefix='/v1')
    guest_tts_buckets: dict[str, deque[float]] = {}
    guest_tts_limit_per_min = 10
    max_guest_tts_buckets = 4096

    def _prune_guest_tts_buckets(now: float) -> None:
        expired_ips: list[str] = []
        for k_ip, dq in guest_tts_buckets.items():
            while dq and now - dq[0] >= 60.0:
                dq.popleft()
            if not dq:
                expired_ips.append(k_ip)
        for k_ip in expired_ips:
            guest_tts_buckets.pop(k_ip, None)
        if len(guest_tts_buckets) >= max_guest_tts_buckets:
            # Evict oldest buckets by their earliest timestamp
            overflow = len(guest_tts_buckets) - max_guest_tts_buckets + 1
            oldest = sorted(
                guest_tts_buckets.items(),
                key=lambda kv: kv[1][0] if kv[1] else 0.0,
            )[:overflow]
            for k_ip, _ in oldest:
                guest_tts_buckets.pop(k_ip, None)

    def _allow_guest_tts(request: Request) -> bool:
        ip = _resolve_request_client_ip(request)
        now = time.monotonic()
        if len(guest_tts_buckets) > 256:
            _prune_guest_tts_buckets(now)
        bucket = guest_tts_buckets.get(ip)
        if bucket is None:
            if len(guest_tts_buckets) >= max_guest_tts_buckets:
                _prune_guest_tts_buckets(now)
            bucket = deque()
            guest_tts_buckets[ip] = bucket
        while bucket and now - bucket[0] >= 60.0:
            bucket.popleft()
        if len(bucket) >= guest_tts_limit_per_min:
            return False
        bucket.append(now)
        return True

    def _get_gemini(settings: Settings) -> GeminiService:
        if gemini_factory is not None:
            return gemini_factory(settings)
        return GeminiService(settings)

    @router.get('/health')
    def health(
        db: Session = Depends(get_db),
        settings: Settings = Depends(get_settings),
    ) -> dict[str, Any]:
        from app.services.redis_runtime import check_redis_health

        db_ok = True
        try:
            db.execute(text('SELECT 1'))
        except Exception:
            db_ok = False
        redis_status = check_redis_health(settings.redis_url)
        healthy = db_ok and redis_status != 'error'
        return {
            'status': 'ok' if healthy else 'degraded',
            'version': 'v1',
            'db': 'ok' if db_ok else 'error',
            'redis': redis_status,
            'env': settings.app_env,
            'webBuildId': '2027.01.03-t224',
            'minWebBuildId': '2027.01.03-t224',
            'forceWebUpdate': False,
            'androidVersionCode': 8,
            'dbReady': db_ok,
            'dbDialect': 'sqlite' if settings.is_sqlite else 'postgresql',
            'geminiConfigured': settings.has_gemini_key,
            'geminiPrimaryModel': settings.gemini_primary_model,
            'geminiFastModel': settings.gemini_fast_model,
            'geminiLiveModel': settings.gemini_live_model,
        }

    @router.get('/app-version')
    def app_version() -> dict[str, Any]:
        return {
            'webBuildId': '2027.01.03-t224',
            'minWebBuildId': '2027.01.03-t224',
            'forceWebUpdate': False,
            'backupRequiredBeforeUpdate': False,
            'androidVersionName': '0.5.1',
            'androidVersionCode': 8,
            'minAndroidVersionCode': 2,
            'apkDownloadUrl': 'https://mindclock.online/download/mindclock-android.apk',
            'downloadPageUrl': 'https://mindclock.online/download',
            'releaseNotesVi': (
                'Bản nâng cấp lớn: kiểm tra câu hỏi & độ vững kiến thức chặt chẽ hơn, '
                'thêm hộp thư thông báo, bảng nhanh hôm nay, thẻ tổng kết ngày 9:16, '
                'bạn đồng hành quán học nói chuyện lần lượt không chồng lời, '
                'nâng cấp tiện ích màn hình chính Android và tối ưu nút bấm di động.'
            ),
        }

    @router.post('/app-version/backup-snapshot')
    def post_pre_update_backup_snapshot(
        payload: dict[str, Any] = Body(default_factory=dict),
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        """Sao lưu an toàn dữ liệu client trước khi chạy force update (`T191`)."""
        import json as _json

        from_build = str(payload.get('fromBuildId') or 'unknown')[:48]
        raw_snapshot = payload.get('snapshot') if isinstance(payload.get('snapshot'), dict) else {}
        encoded = _json.dumps(raw_snapshot, ensure_ascii=False)
        if len(encoded) > 64_000:
            raise _api_error(413, 'BACKUP_TOO_LARGE', 'Bản sao lưu vượt quá giới hạn 64 KB.')
        row = upsert_work_backup(
            db,
            user_id=principal.user.id,
            client_backup_id=f'pre_update_{from_build}',
            task_type='pre_update_snapshot',
            subject_code='TOAN',
            title_vi=f'Sao lưu trước cập nhật ({from_build})',
            payload={'fromBuildId': from_build, 'snapshot': raw_snapshot},
            status='saved',
            reason='manual_safe',
        )
        return {
            'success': True,
            'data': {
                'backupId': row.id,
                'fromBuildId': from_build,
                'savedAtIso': row.updated_at.isoformat() if row.updated_at else '',
            },
            'backupId': row.id,
        }

    @router.get('/catalog/curriculum')
    def get_full_curriculum_catalog(
        grade: str | None = Query(default=None),
        subject: str | None = Query(default=None),
    ) -> dict[str, Any]:
        """Trả danh mục chương/chuyên đề đầy đủ 12 môn × lớp 10–12 từ chương trình chuẩn backend."""
        from app.services.curriculum_catalog_service import GDPT2018_CURRICULUM_CATALOG

        clean_grade = (grade or '').strip().replace('G', '').replace('g', '')
        clean_subj = normalize_subject_code(subject) if subject else ''
        out: dict[str, dict[str, list[dict[str, Any]]]] = {}
        for g_key, subj_map in GDPT2018_CURRICULUM_CATALOG.items():
            if clean_grade and g_key != clean_grade:
                continue
            g_out: dict[str, list[dict[str, Any]]] = {}
            for s_key, chapters in subj_map.items():
                if clean_subj and s_key != clean_subj:
                    continue
                g_out[s_key] = [
                    {
                        'topicId': ch[0],
                        'titleVi': ch[1],
                        'startWeek': ch[2],
                        'endWeek': ch[3],
                        'subtopicsVi': list(ch[4]),
                    }
                    for ch in chapters
                ]
            if g_out:
                out[g_key] = g_out
        return {'success': True, 'grades': out}

    @router.get('/schedule/daily-pick')
    def get_personal_daily_pick(
        yesterday_subject: str | None = Query(default=None, alias='yesterdaySubject'),
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        data = pick_daily_subject_for_user(
            db,
            user=principal.user,
            yesterday_subject=yesterday_subject,
        )
        return {'success': True, 'data': data, **data}

    @router.get('/groups/{group_id}/daily-subject')
    def get_group_daily_subject(
        group_id: str,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        data = pick_daily_subject_for_group(db, group_id=group_id, user_id=principal.user.id)
        if data.get('errorCode'):
            raise _api_error(403, str(data['errorCode']), str(data['messageVi']))
        return {'success': True, 'data': data, **data}

    def _normalize_avatar_id(raw: str | None) -> str:
        val = (raw or '').strip()[:40]
        if not val:
            return 'avatar_sunrise'
        return val if val.startswith('avatar_') else f'avatar_{val}'

    def _load_personalization_doc(db: Session, user_id: str) -> dict[str, Any]:
        doc = db.scalar(
            select(EvolvingFirestoreDoc).where(
                EvolvingFirestoreDoc.collection_name == 'user_personalization',
                EvolvingFirestoreDoc.doc_id == user_id,
            )
        )
        if doc is not None and isinstance(doc.payload_json, dict):
            return dict(doc.payload_json)
        return {}

    def _save_personalization_doc(db: Session, user_id: str, updates: dict[str, Any]) -> dict[str, Any]:
        doc = db.scalar(
            select(EvolvingFirestoreDoc).where(
                EvolvingFirestoreDoc.collection_name == 'user_personalization',
                EvolvingFirestoreDoc.doc_id == user_id,
            )
        )
        base = dict(doc.payload_json) if (doc is not None and isinstance(doc.payload_json, dict)) else {}
        base.update(updates)
        base['updatedAt'] = datetime.now(timezone.utc).isoformat()
        if doc is None:
            doc = EvolvingFirestoreDoc(
                collection_name='user_personalization',
                doc_id=user_id,
                subject='PROFILE',
                grade='',
                topic='personalization',
                status='ACTIVE',
                payload_json=base,
            )
            db.add(doc)
        else:
            doc.payload_json = base
            doc.updated_at = datetime.now(timezone.utc)
        return base

    @router.get('/me')
    def get_me(
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        u = principal.user
        meta = db.get(UserCommunityProfile, u.id)
        p_doc = _load_personalization_doc(db, u.id)
        acc = db.scalar(select(LocalAuthAccount).where(LocalAuthAccount.user_id == u.id))
        cosmetics = compute_user_cosmetic_unlocks(db, u)
        av_id = _normalize_avatar_id(
            (meta.avatar_id if meta and meta.avatar_id else None) or str(p_doc.get('avatarId') or '')
        )
        return {
            'id': u.id,
            'authSubject': u.auth_subject,
            'email': acc.email if acc else (getattr(principal, 'email', '') or ''),
            'emailVerified': bool(acc.email_verified_at is not None) if acc else True,
            'alias': u.alias,
            'avatarId': av_id,
            'customAvatarUrl': str(p_doc.get('customAvatarUrl') or ''),
            'cafeHeroId': str(p_doc.get('cafeHeroId') or 'an-nhien'),
            'confirmedPlan': p_doc.get('confirmedPlan'),
            'subjectLevels': p_doc.get('subjectLevels') or {},
            'studyLevel': (meta.study_level if meta else None) or str(p_doc.get('studyLevel') or 'basic'),
            'gradeLevel': u.grade_band,
            'selectedSubjects': u.selected_subjects_json or [],
            'goalLabel': u.goal_label,
            'timeZone': u.time_zone,
            'liveConsentGranted': _has_granted_consent(db, u.id, 'gemini_live_opt_in'),
            'equippedTitleId': cosmetics['equippedTitleId'],
            'equippedTitleVi': cosmetics['equippedTitleVi'],
            'equippedBadgeId': cosmetics['equippedBadgeId'],
            'availableTitles': cosmetics['availableTitles'],
            'availableBadges': cosmetics['availableBadges'],
        }

    @router.patch('/me')
    def patch_me(
        payload: ProfilePatchRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        u = db.get(type(principal.user), principal.user.id)
        if u is None:
            raise _api_error(404, 'USER_NOT_FOUND', 'Không tìm thấy hồ sơ người dùng.')
        meta = CommunityService(db).get_or_create_profile_meta(u.id)
        p_updates: dict[str, Any] = {}
        if payload.alias is not None:
            u.alias = payload.alias.strip()[:80] or u.alias
        if payload.avatar_id is not None:
            norm_av = _normalize_avatar_id(payload.avatar_id)
            meta.avatar_id = norm_av
            p_updates['avatarId'] = norm_av
        if payload.custom_avatar_url is not None:
            clean_custom = payload.custom_avatar_url.strip()
            if clean_custom and not clean_custom.startswith('data:image/'):
                raise _api_error(422, 'INVALID_AVATAR_DATA', 'Ảnh đại diện tải lên chưa đúng định dạng ảnh.')
            p_updates['customAvatarUrl'] = clean_custom
        if payload.cafe_hero_id is not None:
            p_updates['cafeHeroId'] = payload.cafe_hero_id.strip()[:48] or 'an-nhien'
        if payload.confirmed_plan is not None:
            p_updates['confirmedPlan'] = payload.confirmed_plan
        if payload.subject_levels is not None:
            p_updates['subjectLevels'] = payload.subject_levels
        if payload.study_level is not None:
            norm_lvl = normalize_study_level(payload.study_level)
            meta.study_level = norm_lvl
            p_updates['studyLevel'] = norm_lvl
        if payload.grade_band is not None:
            u.grade_band = payload.grade_band.strip()[:40] or u.grade_band
        if payload.selected_subjects is not None:
            u.selected_subjects_json = [
                normalize_subject_code(s) for s in payload.selected_subjects if s.strip()
            ]
        if payload.goal_label is not None:
            u.goal_label = payload.goal_label.strip()[:120]
            p_updates['goalLabel'] = u.goal_label
        if payload.time_zone is not None:
            u.time_zone = payload.time_zone.strip()[:64] or u.time_zone
        if payload.live_consent_granted is not None:
            db.add(
                ConsentEvent(
                    user_id=u.id,
                    scope='gemini_live_opt_in',
                    version=u.consent_version,
                    granted=payload.live_consent_granted,
                )
            )
        if payload.equipped_title_id is not None or payload.equipped_badge_id is not None:
            cosmetics_check = compute_user_cosmetic_unlocks(db, u)
            if payload.equipped_title_id is not None:
                req_title = payload.equipped_title_id.strip()
                t_map = {t['id']: t for t in cosmetics_check['availableTitles']}
                if req_title not in t_map:
                    raise _api_error(
                        422,
                        'INVALID_CUSTOMIZATION',
                        'Danh hiệu bạn chọn không nằm trong danh mục.',
                    )
                if not t_map[req_title]['unlocked']:
                    raise _api_error(
                        403,
                        'TITLE_OR_BADGE_LOCKED',
                        f"Danh hiệu chưa mở khóa ({t_map[req_title]['unlockRuleVi']}).",
                    )
                meta.equipped_title_id = None if req_title == 'auto' else req_title
            if payload.equipped_badge_id is not None:
                req_badge = payload.equipped_badge_id.strip()
                b_map = {b['id']: b for b in cosmetics_check['availableBadges']}
                if req_badge not in b_map:
                    raise _api_error(
                        422,
                        'INVALID_CUSTOMIZATION',
                        'Huy hiệu bạn chọn không nằm trong danh mục.',
                    )
                if not b_map[req_badge]['unlocked']:
                    raise _api_error(
                        403,
                        'TITLE_OR_BADGE_LOCKED',
                        f"Huy hiệu chưa mở khóa ({b_map[req_badge]['unlockRuleVi']}).",
                    )
                meta.equipped_badge_id = req_badge
        p_doc = _save_personalization_doc(db, u.id, p_updates) if p_updates else _load_personalization_doc(db, u.id)
        db.commit()
        db.refresh(u)
        db.refresh(meta)
        acc = db.scalar(select(LocalAuthAccount).where(LocalAuthAccount.user_id == u.id))
        cosmetics = compute_user_cosmetic_unlocks(db, u)
        return {
            'id': u.id,
            'authSubject': u.auth_subject,
            'email': acc.email if acc else (getattr(principal, 'email', '') or ''),
            'emailVerified': bool(acc.email_verified_at is not None) if acc else True,
            'alias': u.alias,
            'avatarId': _normalize_avatar_id(meta.avatar_id),
            'customAvatarUrl': str(p_doc.get('customAvatarUrl') or ''),
            'cafeHeroId': str(p_doc.get('cafeHeroId') or 'an-nhien'),
            'confirmedPlan': p_doc.get('confirmedPlan'),
            'subjectLevels': p_doc.get('subjectLevels') or {},
            'studyLevel': meta.study_level,
            'gradeLevel': u.grade_band,
            'selectedSubjects': u.selected_subjects_json or [],
            'goalLabel': u.goal_label,
            'timeZone': u.time_zone,
            'liveConsentGranted': _has_granted_consent(db, u.id, 'gemini_live_opt_in'),
            'equippedTitleId': cosmetics['equippedTitleId'],
            'equippedTitleVi': cosmetics['equippedTitleVi'],
            'equippedBadgeId': cosmetics['equippedBadgeId'],
            'availableTitles': cosmetics['availableTitles'],
            'availableBadges': cosmetics['availableBadges'],
        }

    @router.post('/me/consent')
    def update_consent(
        payload: ConsentUpdateRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        event = ConsentEvent(
            user_id=principal.user.id,
            scope=payload.scope.strip(),
            version=payload.version.strip(),
            granted=payload.granted,
        )
        db.add(event)
        db.commit()
        return {
            'scope': event.scope,
            'granted': event.granted,
            'version': event.version,
        }

    @router.post('/me/consent/dual')
    def update_dual_consent(
        payload: DualConsentRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        """Đồng ý kép (Học sinh >= 7 tuổi & Người đại diện pháp luật) theo Luật Bảo vệ DLCN 91/2025/QH15."""
        base_scope = payload.scope.strip()
        ver = payload.version.strip()
        both_granted = bool(payload.student_granted and payload.guardian_granted)
        ev_student = ConsentEvent(
            user_id=principal.user.id,
            scope=f'{base_scope}:student',
            version=ver,
            granted=bool(payload.student_granted),
        )
        ev_guardian = ConsentEvent(
            user_id=principal.user.id,
            scope=f'{base_scope}:guardian:{payload.guardian_relation.strip().lower()}',
            version=ver,
            granted=bool(payload.guardian_granted),
        )
        ev_effective = ConsentEvent(
            user_id=principal.user.id,
            scope=base_scope,
            version=ver,
            granted=both_granted,
        )
        db.add_all([ev_student, ev_guardian, ev_effective])
        db.commit()
        data = {
            'scope': base_scope,
            'version': ver,
            'studentGranted': bool(payload.student_granted),
            'guardianGranted': bool(payload.guardian_granted),
            'effectiveGranted': both_granted,
            'legalBasisVi': 'Luật Bảo vệ dữ liệu cá nhân 91/2025/QH15 — đồng ý kép cho học sinh chưa thành niên.',
        }
        return {'success': True, 'data': data, **data}

    @router.delete('/me', status_code=status.HTTP_202_ACCEPTED)
    def delete_me(
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        uid = principal.user.id
        user_emails = [
            str(e).strip().lower()
            for e in db.scalars(select(LocalAuthAccount.email).where(LocalAuthAccount.user_id == uid))
            if str(e).strip()
        ]
        if user_emails:
            db.execute(delete(EmailOtpCode).where(EmailOtpCode.email.in_(user_emails)))
        db.execute(delete(WebAuthHandoff).where(WebAuthHandoff.user_id == uid))
        db.execute(delete(GroupStudyScheduleMember).where(GroupStudyScheduleMember.user_id == uid))
        owned_sched_ids = list(
            db.scalars(select(GroupStudySchedule.id).where(GroupStudySchedule.creator_user_id == uid))
        )
        if owned_sched_ids:
            db.execute(
                delete(GroupStudyScheduleMember).where(
                    GroupStudyScheduleMember.schedule_id.in_(owned_sched_ids)
                )
            )
            db.execute(delete(GroupStudySchedule).where(GroupStudySchedule.id.in_(owned_sched_ids)))
        db.execute(delete(GroupMistakeBounty).where(GroupMistakeBounty.author_user_id == uid))
        owned_group_ids = list(db.scalars(select(CommitmentGroup.id).where(CommitmentGroup.owner_id == uid)))
        if owned_group_ids:
            db.execute(
                delete(GroupStudySchedule).where(GroupStudySchedule.group_id.in_(owned_group_ids))
            )
            db.execute(
                delete(GroupMistakeBounty).where(GroupMistakeBounty.group_id.in_(owned_group_ids))
            )
            db.execute(delete(CommitmentGroup).where(CommitmentGroup.id.in_(owned_group_ids)))
        db.execute(delete(CommitmentPetCare).where(CommitmentPetCare.user_id == uid))
        db.execute(delete(CommitmentGroupBusyDay).where(CommitmentGroupBusyDay.user_id == uid))
        db.execute(delete(CommitmentGroupInvite).where(
            (CommitmentGroupInvite.inviter_id == uid) | (CommitmentGroupInvite.recipient_id == uid)
        ))
        db.execute(delete(CommitmentGroupJoinRequest).where(CommitmentGroupJoinRequest.user_id == uid))
        db.execute(delete(CommitmentGroupMember).where(CommitmentGroupMember.user_id == uid))
        owned_room_ids = list(db.scalars(select(StudyRoom.id).where(StudyRoom.owner_id == uid)))
        if owned_room_ids:
            db.execute(delete(StudyRoomMember).where(StudyRoomMember.room_id.in_(owned_room_ids)))
        db.execute(delete(StudyRoomMember).where(StudyRoomMember.user_id == uid))
        db.execute(delete(StudyRoom).where(StudyRoom.owner_id == uid))
        db.execute(delete(UserBlock).where((UserBlock.blocker_id == uid) | (UserBlock.blocked_id == uid)))
        db.execute(delete(Friendship).where((Friendship.user_a_id == uid) | (Friendship.user_b_id == uid)))
        db.execute(delete(FriendRequest).where((FriendRequest.sender_id == uid) | (FriendRequest.receiver_id == uid)))
        db.execute(delete(UserCommunityProfile).where(UserCommunityProfile.user_id == uid))
        db.execute(delete(MatchQueue).where(MatchQueue.user_id == uid))
        db.execute(delete(RoundAction).where(RoundAction.user_id == uid))
        db.execute(delete(RoundSubmission).where(RoundSubmission.user_id == uid))
        db.execute(delete(MatchPlayer).where(MatchPlayer.user_id == uid))
        db.execute(
            delete(EvolvingFirestoreDoc).where(
                EvolvingFirestoreDoc.collection_name.in_(
                    ('user_learning_profiles', 'user_question_history', 'user_personalization')
                ),
                (
                    EvolvingFirestoreDoc.doc_id.like(f'{uid}_%')
                    | (EvolvingFirestoreDoc.doc_id == uid)
                ),
            )
        )
        db.execute(delete(Question).where(Question.target_user_id == uid))
        db.execute(delete(IdempotencyRecord).where(IdempotencyRecord.user_id == uid))
        db.execute(delete(FocusShiftSession).where(FocusShiftSession.user_id == uid))
        db.execute(delete(WalletLedger).where(WalletLedger.user_id == uid))
        db.execute(delete(UserWallet).where(UserWallet.user_id == uid))
        db.execute(delete(DailyReport).where(DailyReport.user_id == uid))
        db.execute(delete(XpLedger).where(XpLedger.user_id == uid))
        db.execute(delete(TopicProgress).where(TopicProgress.user_id == uid))
        db.execute(delete(SubjectMemory).where(SubjectMemory.user_id == uid))
        db.execute(delete(ConsentEvent).where(ConsentEvent.user_id == uid))
        db.execute(delete(TimetableSlot).where(TimetableSlot.user_id == uid))
        db.execute(delete(IosAlarmSyncState).where(IosAlarmSyncState.user_id == uid))
        db.execute(delete(Alarm).where(Alarm.user_id == uid))
        db.execute(delete(StudySession).where(StudySession.user_id == uid))
        db.execute(delete(AlarmSession).where(AlarmSession.user_id == uid))
        db.execute(delete(LocalAuthAccount).where(LocalAuthAccount.user_id == uid))
        db.execute(delete(User).where(User.id == uid))
        db.commit()
        return {
            'status': 'deleted',
            'deletedAt': datetime.now(timezone.utc).isoformat().replace('+00:00', 'Z'),
        }

    @router.get('/timetable')
    def get_timetable(
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        slots = list(
            db.scalars(
                select(TimetableSlot)
                .where(TimetableSlot.user_id == principal.user.id)
                .order_by(TimetableSlot.weekday.asc(), TimetableSlot.position.asc())
            )
        )
        return {
            'slots': [
                {
                    'weekday': s.weekday,
                    'subjectCode': s.subject_code,
                    'topicId': s.topic_id,
                    'position': s.position,
                }
                for s in slots
            ]
        }

    @router.put('/timetable')
    def put_timetable(
        payload: TimetablePutRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        db.execute(delete(TimetableSlot).where(TimetableSlot.user_id == principal.user.id))
        used_pos: dict[int, set[int]] = {}
        saved: list[TimetableSlot] = []
        for item in payload.slots:
            day_used = used_pos.setdefault(item.weekday, set())
            # Giữ nguyên position 1..5 (Sáng S1..S5) và 6..10 (Chiều C1..C5) từ OCR/client; chỉ tịnh tiến khi trùng.
            raw_pos = int(item.position or 0)
            pos = max(1, min(12, raw_pos)) if raw_pos > 0 else 1
            while pos in day_used:
                pos += 1
            day_used.add(pos)
            slot = TimetableSlot(
                user_id=principal.user.id,
                weekday=item.weekday,
                subject_code=normalize_subject_code(item.subject_code),
                topic_id=item.topic_id.strip()[:64],
                position=pos,
            )
            db.add(slot)
            saved.append(slot)
        db.commit()
        return {
            'slots': [
                {
                    'weekday': s.weekday,
                    'subjectCode': s.subject_code,
                    'topicId': s.topic_id,
                    'position': s.position,
                }
                for s in saved
            ]
        }

    @router.post('/timetable/parse-image')
    async def parse_timetable_image(
        payload: TimetableParseImageRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        settings: Settings = Depends(get_settings),
    ) -> dict[str, Any]:
        try:
            image_bytes = base64.b64decode(payload.image_base64)
        except Exception:
            raise _api_error(
                status.HTTP_400_BAD_REQUEST,
                'INVALID_IMAGE_BASE64',
                'Dữ liệu ảnh base64 không hợp lệ.',
            )
        if len(image_bytes) < 16:
            raise _api_error(
                status.HTTP_400_BAD_REQUEST,
                'IMAGE_TOO_SMALL',
                'Ảnh hơi nhỏ hoặc mờ, bạn chọn ảnh rõ hơn nhé!',
            )
        gemini = _get_gemini(settings)
        try:
            slots, note_vi = await gemini.parse_timetable_image(
                image_bytes=image_bytes,
                mime_type=payload.mime_type,
            )
        except GeminiServiceError as err:
            raise _api_error(
                err.status_code,
                err.code,
                err.message_vi,
                retryable=err.retryable,
            )
        return {
            'slots': [
                {
                    'weekday': s['weekday'],
                    'position': s['position'],
                    'subjectCode': s['subject_code'],
                    'topicId': s.get('topic_id', ''),
                }
                for s in slots
            ],
            'confidence': 0.95 if slots else 0.0,
            'noteVi': note_vi or ('Đã trích xuất xong thời khóa biểu từ ảnh.' if slots else 'Không nhận diện được tiết học.'),
        }

    @router.get('/alarms')
    def list_alarms(
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        items = list(
            db.scalars(
                select(Alarm)
                .where(Alarm.user_id == principal.user.id)
                .order_by(Alarm.created_at.asc())
            )
        )
        return {'items': [_alarm_to_wire(a) for a in items]}

    @router.post('/alarms')
    def create_alarm(
        payload: AlarmUpsertRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
        idempotency_key: str | None = Header(default=None, alias='Idempotency-Key'),
    ) -> dict[str, Any]:
        raw_body = payload.model_dump(by_alias=True)
        cached = lookup_idempotency(
            db,
            user_id=principal.user.id,
            route='POST:/v1/alarms',
            key=idempotency_key,
            payload=raw_body,
        )
        if cached is not None:
            return cached

        alarm = Alarm(
            user_id=principal.user.id,
            local_time=payload.local_time,
            time_zone=payload.time_zone,
            weekdays_json=payload.weekdays,
            enabled=payload.enabled,
            challenge_mode=payload.challenge_mode,
            snooze_minutes=payload.snooze_minutes,
            revision=1,
        )
        db.add(alarm)
        db.flush()
        resp = _alarm_to_wire(alarm)
        save_idempotency(
            db,
            user_id=principal.user.id,
            route='POST:/v1/alarms',
            key=idempotency_key,
            payload=raw_body,
            response_json=resp,
        )
        db.commit()
        return resp

    @router.patch('/alarms/{alarm_id}')
    def update_alarm(
        alarm_id: str,
        payload: AlarmUpsertRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        alarm = db.get(Alarm, alarm_id)
        if alarm is None:
            raise _api_error(404, 'ALARM_NOT_FOUND', 'Không tìm thấy báo thức.')
        if alarm.user_id != principal.user.id:
            raise _api_error(
                403,
                'FORBIDDEN_OWNER',
                'Không có quyền sửa báo thức của tài khoản khác.',
            )
        alarm.local_time = payload.local_time
        alarm.time_zone = payload.time_zone
        alarm.weekdays_json = payload.weekdays
        alarm.enabled = payload.enabled
        alarm.challenge_mode = payload.challenge_mode
        alarm.snooze_minutes = payload.snooze_minutes
        alarm.revision = alarm.revision + 1
        db.commit()
        db.refresh(alarm)
        return _alarm_to_wire(alarm)

    @router.delete('/alarms/{alarm_id}', status_code=status.HTTP_204_NO_CONTENT)
    def delete_alarm(
        alarm_id: str,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> Response:
        alarm = db.get(Alarm, alarm_id)
        if alarm is None:
            raise _api_error(404, 'ALARM_NOT_FOUND', 'Không tìm thấy báo thức.')
        if alarm.user_id != principal.user.id:
            raise _api_error(
                403,
                'FORBIDDEN_OWNER',
                'Không có quyền xóa báo thức của tài khoản khác.',
            )
        db.delete(alarm)
        db.commit()
        return Response(status_code=status.HTTP_204_NO_CONTENT)

    @router.get('/curriculum/memory')
    def list_subject_memories(
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        settings: Settings = Depends(get_settings),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        memories = ensure_memories_for_user(db, principal.user)
        store = FirestoreBankStore(db, settings=settings)
        daily_syncs: dict[str, Any] = {}
        grade_str = (principal.user.grade_band or 'Lớp 11').strip()
        for m in memories[:4]:
            daily_syncs[m.subject_code] = sync_daily_curriculum_with_ai_if_needed(
                store,
                settings=settings,
                subject=m.subject_code,
                grade=grade_str,
            )
        db.commit()
        return {
            'gradeLevel': grade_str,
            'schoolWeek': compute_school_week(),
            'dailySync': daily_syncs,
            'items': [
                {
                    'subjectCode': m.subject_code,
                    'gradeLevel': m.grade_level,
                    'currentWeek': m.current_week,
                    'currentChapter': m.current_chapter,
                    'currentTopic': m.current_topic,
                    'masteryScore': m.mastery_score,
                    'attemptsCount': m.attempts_count,
                    'correctCount': m.correct_count,
                }
                for m in memories
            ],
        }

    @router.patch('/curriculum/memory/{subject_code}')
    def patch_subject_memory(
        subject_code: str,
        payload: SubjectMemoryPatchRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        norm = normalize_subject_code(subject_code)
        ensure_memories_for_user(db, principal.user, subject_codes=[norm])
        mem = db.scalar(
            select(SubjectMemory).where(
                SubjectMemory.user_id == principal.user.id,
                SubjectMemory.subject_code == norm,
            )
        )
        assert mem is not None
        if payload.current_week is not None:
            mem.current_week = payload.current_week
            auto_ch, auto_tp = resolve_curriculum_for_week(
                norm, mem.grade_level, mem.current_week
            )
            if payload.current_chapter is None:
                mem.current_chapter = auto_ch
            if payload.current_topic is None:
                mem.current_topic = auto_tp
        if payload.current_chapter is not None:
            mem.current_chapter = payload.current_chapter.strip()
        if payload.current_topic is not None:
            mem.current_topic = payload.current_topic.strip()
        db.commit()
        db.refresh(mem)
        return {
            'subjectCode': mem.subject_code,
            'gradeLevel': mem.grade_level,
            'currentWeek': mem.current_week,
            'currentChapter': mem.current_chapter,
            'currentTopic': mem.current_topic,
            'masteryScore': mem.mastery_score,
        }

    @router.get('/challenges/next')
    async def get_next_challenge(
        subject: str = Query(default='TOAN'),
        date: str = Query(default='2026-11-14'),
        mode: str = Query(default='bank'),
        difficulty: str = Query(default=''),
        grade: str = Query(default=''),
        exclude_ids: str = Query(default=''),
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
        settings: Settings = Depends(get_settings),
    ) -> dict[str, Any]:
        clean_subj = subject.strip()
        clean_mode = mode.strip().lower()
        clean_diff = difficulty.strip().lower()
        blocked_ids = {s.strip() for s in exclude_ids.split(',') if s.strip()}

        effective_grade = (
            normalize_grade_band(grade)
            if grade.strip()
            else normalize_grade_band(principal.user.grade_band, default='Lớp 12')
        )
        if grade.strip() and principal.user.grade_band != effective_grade:
            principal.user.grade_band = effective_grade
            db.flush()

        blocked_prompts: set[str] = set()
        if blocked_ids:
            blocked_prompts = set(
                db.scalars(select(Question.prompt).where(Question.id.in_(blocked_ids)))
            )

        try:
            target_dt = datetime.strptime(date.strip(), '%Y-%m-%d').date()
        except ValueError:
            target_dt = datetime.now(timezone.utc).date()

        schedule_reason_vi: str | None = None
        if clean_subj.lower() in {'auto', ''}:
            chosen_subj, schedule_reason_vi, _ = pick_today_subject_from_timetable(
                db, principal.user, target_date=target_dt, seed_salt=clean_diff or 'morning'
            )
        else:
            chosen_subj = normalize_subject_code(clean_subj)

        ensure_memories_for_user(
            db, principal.user, subject_codes=[chosen_subj], target_date=target_dt
        )
        mem = db.scalar(
            select(SubjectMemory).where(
                SubjectMemory.user_id == principal.user.id,
                SubjectMemory.subject_code == chosen_subj,
            )
        )
        if mem is not None and mem.grade_level != effective_grade:
            mem.grade_level = effective_grade
            auto_ch, auto_tp = resolve_curriculum_for_week(
                chosen_subj, effective_grade, mem.current_week
            )
            mem.current_chapter = auto_ch
            mem.current_topic = auto_tp
            db.flush()

        def _spawn_strict_grade_challenge(eff_diff_val: str) -> dict[str, Any]:
            if eff_diff_val != 'advanced' and chosen_subj in {'TOAN', 'VAT_LY', 'HOA_HOC', 'TIENG_ANH', 'SINH_HOC'}:
                import random as _rnd

                streak_days = compute_user_streak_days(db, principal.user, target_dt)
                prog_band, prog_label = compute_progressive_difficulty_band(
                    streak_days=streak_days,
                    mastery_score=mem.mastery_score if mem is not None else 50,
                    attempts_count=mem.attempts_count if mem is not None else 0,
                    explicit_mode=eff_diff_val if eff_diff_val != 'basic' else '',
                )
                past_user_prompts = set(
                    db.scalars(
                        select(Question.prompt)
                        .where(Question.target_user_id == principal.user.id)
                        .limit(120)
                    )
                )
                all_blocked = blocked_prompts | past_user_prompts
                solved = None
                for attempt_idx in range(16):
                    rng_seed = f'{principal.user.id}:{target_dt.isoformat()}:b{prog_band}:{attempt_idx}:{uuid.uuid4().hex[:4]}'
                    cand = solve_verified_archetype_item(
                        subject_code=chosen_subj,
                        grade_band=effective_grade,
                        difficulty_band=prog_band,
                        rng=_rnd.Random(rng_seed),
                    )
                    if cand.prompt not in all_blocked or attempt_idx == 15:
                        solved = cand
                        break
                assert solved is not None
                letter = ['A', 'B', 'C', 'D'][solved.correct_index]
                generated = Question(
                    id=f'morning_q_{uuid.uuid4().hex[:12]}',
                    subject_code=solved.subject_code,
                    grade_band=solved.grade_band,
                    topic_id=solved.topic_id,
                    difficulty=solved.difficulty_band,
                    prompt=solved.prompt,
                    answer_spec_json={
                        'accepted': [letter, letter.lower(), solved.options[solved.correct_index]],
                        'questionFormat': 'mcq',
                        'options': solved.options,
                        'correctOptionIndex': solved.correct_index,
                        'optionMisconceptionsVi': solved.option_misconceptions_vi,
                        'stepByStepFixVi': solved.step_by_step_fix_vi,
                        'difficultyLabelVi': prog_label,
                        'blueprintSource': solved.blueprint_source,
                        'subQuestions': [],
                        'passThreshold': 1.0,
                    },
                    reasoning_prompt_vi=solved.key_formula_vi,
                    rubric_json={'steps': [solved.step_by_step_fix_vi], 'hint_vi': solved.key_formula_vi},
                    rubric_revision=1,
                    status='draft',
                    source_type='archetype_solver_progressive',
                    target_user_id=principal.user.id,
                    model_version='archetype-solver-v1',
                    revision=1,
                )
                db.add(generated)
                db.commit()
                db.refresh(generated)
                return {
                    'questionId': generated.id,
                    'questionRevision': generated.revision,
                    'validForDate': date,
                    'subject': generated.subject_code,
                    'gradeBand': generated.grade_band,
                    'topicId': generated.topic_id,
                    'difficulty': generated.difficulty,
                    'difficultyMode': eff_diff_val,
                    'difficultyLabelVi': prog_label,
                    'questionFormat': 'mcq',
                    'options': solved.options,
                    'subQuestions': [],
                    'passThreshold': 1.0,
                    'prompt': generated.prompt,
                    'reasoningPromptVi': generated.reasoning_prompt_vi,
                    'isServerAuthoritative': False,
                    'sourceType': generated.source_type,
                    'scheduleReasonVi': schedule_reason_vi,
                }

            quick = build_quick_morning_challenge(
                subject_code=chosen_subj,
                grade_level=effective_grade,
                memory=mem,
                difficulty=eff_diff_val,
                seed_hint=f'{principal.user.id}:{target_dt.isoformat()}:{uuid.uuid4().hex[:6]}',
                exclude_prompts=blocked_prompts,
            )
            generated = Question(
                id=f'morning_q_{uuid.uuid4().hex[:12]}',
                subject_code=chosen_subj,
                grade_band=effective_grade,
                topic_id=quick['topicId'],
                difficulty=1 if eff_diff_val == 'basic' else 2,
                prompt=quick['prompt'],
                answer_spec_json={
                    'accepted': quick['accepted'],
                    'questionFormat': quick['questionFormat'],
                    'options': quick['options'],
                    'correctOptionIndex': quick['correctOptionIndex'],
                    'subQuestions': quick['subQuestions'],
                    'passThreshold': quick['passThreshold'],
                },
                reasoning_prompt_vi=quick['reasoningPromptVi'],
                rubric_json={'steps': quick['steps'], 'hint_vi': quick['hintVi']},
                rubric_revision=1,
                status='draft',
                source_type='timetable_morning_challenge',
                target_user_id=principal.user.id,
                model_version='subject-memory-v1',
                revision=1,
            )
            db.add(generated)
            db.commit()
            db.refresh(generated)
            return {
                'questionId': generated.id,
                'questionRevision': generated.revision,
                'validForDate': date,
                'subject': generated.subject_code,
                'gradeBand': generated.grade_band,
                'topicId': generated.topic_id,
                'difficulty': generated.difficulty,
                'difficultyMode': eff_diff_val,
                'questionFormat': quick['questionFormat'],
                'options': quick['options'],
                'subQuestions': [
                    {
                        'index': sq['index'],
                        'prompt': sq['prompt'],
                        'options': sq['options'],
                    }
                    for sq in quick['subQuestions']
                ],
                'passThreshold': quick['passThreshold'],
                'sourceScheduleReasonVi': schedule_reason_vi or 'Đồng bộ tiến độ tuần hiện tại',
                'schoolWeek': mem.current_week if mem else compute_school_week(target_dt),
                'currentChapter': mem.current_chapter if mem else quick['topicId'],
                'prompt': generated.prompt,
                'reasoningPromptVi': generated.reasoning_prompt_vi,
                'offlinePolicy': 'ungraded_only',
                'estimatedSeconds': 120,
                'fallback': False,
                'aiGenerated': False,
                'seedQuestionId': None,
                'morningCard': extract_public_morning_card(generated),
            }

        # Luồng câu hỏi buổi sáng nhanh (ABCD 1 chạm hoặc Đề ngắn >= 70% theo TKB & Bộ nhớ tuần)
        if clean_mode != 'ai_regen' and (
            clean_subj.lower() == 'auto' or clean_mode == 'quick_morning' or clean_diff in {'basic', 'advanced'}
        ):
            eff_diff = clean_diff if clean_diff in {'basic', 'advanced'} else 'basic'
            return _spawn_strict_grade_challenge(eff_diff)

        selected = _select_published_question(
            db,
            user_id=principal.user.id,
            subject_code=chosen_subj,
            grade_band=effective_grade,
            exclude_ids=blocked_ids,
        )

        if clean_mode == 'ai_regen':
            gemini = _get_gemini(settings)
            user_xp = int(getattr(principal.user, 'xp', 0) or 0)
            if clean_diff == 'advanced' or user_xp >= 150:
                scaled_diff = 3
                scaled_stage = 'advanced'
            elif user_xp >= 50:
                scaled_diff = 2
                scaled_stage = 'applied'
            else:
                scaled_diff = 1
                scaled_stage = 'foundational'
            try:
                draft = await gemini.generate_personalized_question(
                    alias=principal.user.alias,
                    grade_level=effective_grade,
                    subject_code=chosen_subj,
                    weak_topics=[mem.current_chapter] if mem and mem.current_chapter else ([selected.topic_id] if selected and selected.topic_id else []),
                    topic_hint=(mem.current_chapter if mem and mem.current_chapter else (selected.topic_id if selected else None)),
                    difficulty=scaled_diff,
                    stage=scaled_stage,
                    seed_question_id=selected.id if selected else None,
                    seed_prompt=selected.prompt if selected else None,
                    seed_steps=(selected.rubric_json or {}).get('steps', []) if selected else None,
                )
                generated = Question(
                    id=f'ai_q_{uuid.uuid4().hex[:12]}',
                    subject_code=chosen_subj,
                    grade_band=effective_grade,
                    topic_id=draft.topic_id,
                    difficulty=draft.difficulty,
                    prompt=draft.prompt,
                    answer_spec_json={'accepted': draft.accepted_answers},
                    reasoning_prompt_vi=draft.reasoning_prompt_vi,
                    rubric_json={'steps': draft.steps, 'hint_vi': draft.hint_vi},
                    rubric_revision=1,
                    status='draft',
                    source_type='ai_personalized_draft',
                    target_user_id=principal.user.id,
                    model_version=draft.model_version,
                    revision=1,
                )
                db.add(generated)
                db.commit()
                db.refresh(generated)
                return {
                    'questionId': generated.id,
                    'questionRevision': generated.revision,
                    'validForDate': date,
                    'subject': generated.subject_code,
                    'gradeBand': generated.grade_band,
                    'topicId': generated.topic_id,
                    'difficulty': generated.difficulty,
                    'prompt': generated.prompt,
                    'reasoningPromptVi': generated.reasoning_prompt_vi,
                    'offlinePolicy': 'ungraded_only',
                    'estimatedSeconds': 120,
                    'fallback': False,
                    'aiGenerated': True,
                    'seedQuestionId': selected.id if selected else None,
                    'morningCard': extract_public_morning_card(selected) if selected else None,
                }
            except GeminiServiceError:
                if selected is None:
                    return _spawn_strict_grade_challenge('basic')

        if selected is None:
            return _spawn_strict_grade_challenge('basic')

        return {
            'questionId': selected.id,
            'questionRevision': selected.revision,
            'validForDate': date,
            'subject': selected.subject_code,
            'gradeBand': selected.grade_band,
            'topicId': selected.topic_id,
            'difficulty': selected.difficulty,
            'prompt': selected.prompt,
            'reasoningPromptVi': selected.reasoning_prompt_vi,
            'offlinePolicy': 'ungraded_only',
            'estimatedSeconds': 120,
            'fallback': False,
            'aiGenerated': False,
            'seedQuestionId': selected.id,
            'morningCard': extract_public_morning_card(selected),
        }

    @router.post('/questions/personalized')
    async def create_personalized_question(
        payload: PersonalizedQuestionRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
        settings: Settings = Depends(get_settings),
    ) -> dict[str, Any]:
        u = principal.user
        effective_grade = (payload.grade_level or u.grade_band or 'Lớp 11').strip()
        clean_subject = normalize_subject_code(payload.subject_code)

        weak_topics = list(
            db.scalars(
                select(TopicProgress.topic_id).where(
                    TopicProgress.user_id == u.id,
                    TopicProgress.subject_code == clean_subject,
                    TopicProgress.attempts > TopicProgress.correct,
                )
            )
        )

        seed_q: Question | None = None
        if payload.seed_question_id:
            candidate_seed = db.get(Question, payload.seed_question_id)
            if candidate_seed and candidate_seed.status in {'published', 'approved'}:
                seed_q = candidate_seed
        if seed_q is None:
            seed_q = _select_published_question(
                db,
                user_id=u.id,
                subject_code=clean_subject,
                grade_band=effective_grade,
            )

        gemini = _get_gemini(settings)
        user_xp = int(getattr(u, 'xp', 0) or 0)
        if payload.difficulty >= 3 or user_xp >= 150:
            scaled_diff = 3
            scaled_stage = 'advanced'
        elif payload.difficulty >= 2 or user_xp >= 50:
            scaled_diff = 2
            scaled_stage = 'applied'
        else:
            scaled_diff = 1
            scaled_stage = payload.stage or 'foundational'
        same_grade_seed = (
            seed_q is not None
            and seed_q.grade_band.strip().lower() == effective_grade.lower()
            and seed_q.subject_code == clean_subject
        )
        # Gọi Gemini ngoài DB transaction theo docs/28 §3.
        try:
            draft = await gemini.generate_personalized_question(
                alias=u.alias,
                grade_level=effective_grade,
                subject_code=clean_subject,
                weak_topics=weak_topics,
                topic_hint=payload.topic_hint,
                difficulty=scaled_diff,
                stage=scaled_stage,
                seed_question_id=seed_q.id if same_grade_seed else payload.seed_question_id,
                seed_prompt=seed_q.prompt if same_grade_seed else None,
                seed_steps=(seed_q.rubric_json or {}).get('steps', []) if same_grade_seed else None,
            )
        except GeminiServiceError:
            fallback_q = seed_q or _select_published_question(
                db,
                user_id=u.id,
                subject_code=clean_subject,
                grade_band=effective_grade,
            )
            if fallback_q is None:
                raise _api_error(
                    503,
                    'AI_UPSTREAM_UNAVAILABLE',
                    'Không tạo được câu hỏi cá nhân hóa lúc này.',
                    retryable=True,
                )
            return _question_to_personalized_wire(
                fallback_q,
                fallback_used=True,
                stage=payload.stage,
                seed_question_id=fallback_q.id,
            )

        question = Question(
            id=f'ai_q_{uuid.uuid4().hex[:12]}',
            subject_code=clean_subject,
            grade_band=effective_grade,
            topic_id=draft.topic_id,
            difficulty=draft.difficulty,
            prompt=draft.prompt,
            answer_spec_json={'accepted': draft.accepted_answers},
            reasoning_prompt_vi=draft.reasoning_prompt_vi,
            rubric_json={'steps': draft.steps, 'hint_vi': draft.hint_vi},
            rubric_revision=1,
            status='draft',
            source_type='ai_personalized_draft',
            target_user_id=u.id,
            model_version=draft.model_version,
            revision=1,
        )
        if payload.save_to_bank:
            db.add(question)
            db.commit()
            db.refresh(question)
        return _question_to_personalized_wire(
            question,
            fallback_used=False,
            stage=draft.stage,
            seed_question_id=draft.seed_question_id,
        )

    @router.get('/questions/personalized')
    def list_personalized_questions(
        subject: str | None = Query(default=None),
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        stmt = select(Question).where(
            Question.source_type == 'ai_personalized_draft',
            Question.target_user_id == principal.user.id,
        )
        if subject and subject.strip():
            stmt = stmt.where(Question.subject_code == normalize_subject_code(subject))
        rows = list(db.scalars(stmt.order_by(desc(Question.created_at)).limit(20)))
        return {
            'items': [_question_to_personalized_wire(q) for q in rows],
        }

    @router.get('/sessions')
    def list_alarm_sessions(
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        rows = list(
            db.scalars(
                select(AlarmSession)
                .where(AlarmSession.user_id == principal.user.id)
                .order_by(desc(AlarmSession.created_at))
                .limit(30)
            )
        )
        return {
            'items': [
                {
                    'sessionId': s.id,
                    'localDate': s.local_date,
                    'subject': 'TOAN',
                    'state': s.state,
                }
                for s in rows
            ]
        }

    @router.post('/sessions')
    def create_alarm_session(
        payload: SessionCreateRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        existing = db.scalar(
            select(AlarmSession).where(
                AlarmSession.user_id == principal.user.id,
                AlarmSession.local_session_id == payload.local_session_id,
            )
        )
        if existing is not None:
            return {
                'sessionId': existing.id,
                'state': existing.state,
                'version': existing.version,
            }

        q_id = payload.question_id or 'math9-linear-001'
        q_obj = db.get(Question, q_id)
        if q_obj is not None and q_obj.source_type == 'vnhsge_draft':
            raise _api_error(422, 'QUESTION_NOT_APPROVED', 'Câu hỏi này đang chờ duyệt.')
        if q_obj is not None and q_obj.target_user_id not in (None, '', principal.user.id):
            q_obj = None
        if q_obj is None:
            q_obj = _select_published_question(
                db,
                user_id=principal.user.id,
                subject_code='TOAN',
                grade_band=principal.user.grade_band,
            )
        session = AlarmSession(
            id=f'srv_{payload.local_session_id}',
            user_id=principal.user.id,
            alarm_id=payload.alarm_id,
            local_session_id=payload.local_session_id,
            question_id=q_obj.id if q_obj else q_id,
            question_revision=q_obj.revision if q_obj else 1,
            local_date=payload.local_date,
            time_zone=payload.time_zone,
            state='active',
            version=1,
        )
        db.add(session)
        db.commit()
        return {
            'sessionId': session.id,
            'state': session.state,
            'version': session.version,
        }

    @router.post('/sessions/{session_id}/events')
    def post_alarm_session_event(
        session_id: str,
        payload: SessionEventRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
        idempotency_key: str | None = Header(default=None, alias='Idempotency-Key'),
    ) -> dict[str, Any]:
        session = db.get(AlarmSession, session_id)
        if session is None:
            raise _api_error(404, 'SESSION_NOT_FOUND', 'Không tìm thấy phiên học.')
        if session.user_id != principal.user.id:
            raise _api_error(
                403,
                'FORBIDDEN_OWNER',
                'Không có quyền truy cập phiên của tài khoản khác.',
            )
        raw_body = payload.model_dump(by_alias=True)
        cached = lookup_idempotency(
            db,
            user_id=principal.user.id,
            route=f'POST:/v1/sessions/{session_id}/events',
            key=idempotency_key,
            payload=raw_body,
        )
        if cached is not None:
            return cached

        if payload.event_type == 'complete_ungraded':
            session.state = 'completed_ungraded'
        elif payload.event_type == 'dismiss':
            session.state = 'dismissed'
        session.version += 1
        resp = {
            'sessionId': session.id,
            'state': session.state,
            'version': session.version,
        }
        save_idempotency(
            db,
            user_id=principal.user.id,
            route=f'POST:/v1/sessions/{session_id}/events',
            key=idempotency_key,
            payload=raw_body,
            response_json=resp,
        )
        db.commit()
        return resp

    @router.post('/sessions/{session_id}/answers')
    async def submit_alarm_answer(
        session_id: str,
        payload: SessionAnswerRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
        settings: Settings = Depends(get_settings),
        idempotency_key: str | None = Header(default=None, alias='Idempotency-Key'),
    ) -> dict[str, Any]:
        session = db.get(AlarmSession, session_id)
        if session is None:
            raise _api_error(404, 'SESSION_NOT_FOUND', 'Không tìm thấy phiên học.')
        if session.user_id != principal.user.id:
            raise _api_error(
                403,
                'FORBIDDEN_OWNER',
                'Không có quyền nộp bài cho phiên của người khác.',
            )

        raw_body = payload.model_dump(by_alias=True)
        cached = lookup_idempotency(
            db,
            user_id=principal.user.id,
            route=f'POST:/v1/sessions/{session_id}/answers',
            key=idempotency_key,
            payload=raw_body,
        )
        if cached is not None:
            return cached

        question = db.get(Question, session.question_id)
        spec = question.answer_spec_json if question else {}
        accepted = [
            str(x)
            for x in ((spec or {}).get('accepted', ['8']) if question else ['8'])
        ]
        q_format = str((spec or {}).get('questionFormat', 'short_text'))
        answer_raw = payload.answer_value.strip()
        reasoning_norm = payload.reasoning_text.strip().lower()
        score_percent: int | None = None
        used_model = 'deterministic-validator'

        def _mark_correct(custom_feedback: str | None = None) -> tuple[str, int, list[str], str | None, str | None, str, list[str]]:
            xp_val, _ = _compute_session_xp_award(
                db,
                user_id=principal.user.id,
                session=session,
                question=question,
                q_format=q_format,
            )
            steps_val = [payload.reasoning_text.strip()] if payload.reasoning_text.strip() else []
            fb_val = custom_feedback or (
                f'Chính xác! Server ghi nhận +{xp_val} XP.'
                if xp_val > 0
                else 'Chính xác! Phiên này đã được ghi nhận XP trước đó.'
            )
            session.state = 'completed'
            return 'correct', xp_val, steps_val, None, None, fb_val, ['finish']

        if q_format == 'mini_quiz' and isinstance((spec or {}).get('subQuestions'), list) and payload.quiz_answers:
            sub_qs = (spec or {}).get('subQuestions', [])
            threshold = float((spec or {}).get('passThreshold', 0.7))
            total_sub = max(1, len(sub_qs))
            correct_sub = 0
            for idx, sq in enumerate(sub_qs):
                chosen_idx = payload.quiz_answers[idx] if idx < len(payload.quiz_answers) else -1
                if chosen_idx == int(sq.get('correctOptionIndex', -99)):
                    correct_sub += 1
            ratio = correct_sub / total_sub
            score_percent = round(ratio * 100)
            used_model = 'mini-quiz-grader'
            if ratio >= threshold:
                result, xp_delta, observed_steps, first_issue, hint, feedback, next_actions = _mark_correct(
                    f'Đạt {correct_sub}/{total_sub} câu ({score_percent}% >= 70%)! Ghi nhận hoàn thành.'
                )
            else:
                result = 'incorrect'
                xp_delta = 0
                session.wrong_attempts += 1
                observed_steps = [f'Đúng {correct_sub}/{total_sub} câu ({score_percent}%)']
                first_issue = f'Cần đạt từ 70% trở lên (hiện đạt {score_percent}%).'
                hint = (question.rubric_json or {}).get('hint_vi') if (question and session.wrong_attempts >= 3) else None
                feedback = f'Chưa đạt ngưỡng 70% (bạn đúng {correct_sub}/{total_sub} câu = {score_percent}%). Thử lại hoặc bấm Bỏ cuộc.'
                next_actions = ['retry', 'abandon']
        elif q_format == 'mcq' and payload.selected_index is not None:
            used_model = 'mcq-grader'
            expected_idx = (spec or {}).get('correctOptionIndex')
            if expected_idx is not None and int(payload.selected_index) == int(expected_idx):
                score_percent = 100
                result, xp_delta, observed_steps, first_issue, hint, feedback, next_actions = _mark_correct()
            else:
                score_percent = 0
                result = 'incorrect'
                xp_delta = 0
                session.wrong_attempts += 1
                show_hint = session.wrong_attempts >= 3
                observed_steps = []
                first_issue = 'Đáp án trắc nghiệm chưa chính xác.' if show_hint else None
                raw_hint = (question.rubric_json or {}).get('hint_vi') if (show_hint and question) else None
                hint = sanitize_pre_reveal_hint(raw_hint, accepted) if show_hint else None
                feedback = 'Chưa chính xác. Bạn có thể chọn lại đáp án khác.'
                next_actions = ['retry', 'abandon']
        elif 'uncertain' in reasoning_norm or (not answer_raw and payload.selected_index is None):
            result = 'uncertain'
            xp_delta = 0
            observed_steps = []
            first_issue = None
            hint = None
            feedback = 'Chưa đủ rõ bước lập luận để chấm dứt khoát.'
            next_actions = ['retry', 'abandon']
        elif is_answer_accepted(payload.answer_value, accepted):
            score_percent = 100
            result, xp_delta, observed_steps, first_issue, hint, feedback, next_actions = _mark_correct()
        else:
            # Chỉ gọi Gemini chấm tự luận ngắn khi học sinh nhập câu chữ thực sự (không phải số ngắn deterministic)
            has_words = any(ch.isalpha() for ch in answer_raw) and len(answer_raw.split()) >= 2
            if question is not None and has_words and settings.gemini_api_key and not settings.gemini_mock_mode:
                gemini = _get_gemini(settings)
                ai_res, ai_fb, ai_hint = await gemini.grade_short_text_answer(
                    question_prompt=question.prompt,
                    accepted_answers=accepted,
                    rubric_steps=[str(s) for s in ((question.rubric_json or {}).get('steps', []))],
                    answer_value=answer_raw,
                    reasoning_text=payload.reasoning_text,
                    subject_code=question.subject_code,
                    grade_level=question.grade_band,
                )
                used_model = settings.gemini_primary_model
                if ai_res == 'correct':
                    score_percent = 100
                    result, xp_delta, observed_steps, first_issue, hint, feedback, next_actions = _mark_correct(ai_fb)
                elif ai_res == 'uncertain':
                    result = 'uncertain'
                    xp_delta = 0
                    observed_steps = []
                    first_issue = None
                    hint = ai_hint
                    feedback = ai_fb
                    next_actions = ['retry', 'abandon']
                else:
                    result = 'incorrect'
                    xp_delta = 0
                    session.wrong_attempts += 1
                    observed_steps = []
                    first_issue = ai_fb
                    hint = ai_hint if session.wrong_attempts >= 3 else None
                    feedback = ai_fb
                    next_actions = ['retry', 'abandon']
            else:
                result = 'incorrect'
                xp_delta = 0
                session.wrong_attempts += 1
                show_hint = session.wrong_attempts >= 3
                observed_steps = [payload.reasoning_text.strip()] if (show_hint and payload.reasoning_text.strip()) else []
                first_issue = 'Kiểm tra lại bước biến đổi chính.' if show_hint else None
                raw_hint = (
                    (question.rubric_json or {}).get('hint_vi')
                    if (show_hint and question)
                    else None
                )
                hint = (
                    sanitize_pre_reveal_hint(raw_hint, accepted)
                    if show_hint
                    else None
                )
                feedback = 'Bài này chưa đúng. Bạn có thể thử lại.'
                if session.wrong_attempts >= 5:
                    next_actions = ['retry', 'abandon', 'finish_ungraded', 'emergency_stop']
                else:
                    next_actions = ['retry', 'finish_ungraded', 'emergency_stop']

        can_abandon = result != 'correct' and session.wrong_attempts >= 5
        if can_abandon and 'abandon' not in next_actions:
            next_actions = ['retry', 'abandon', 'finish_ungraded', 'emergency_stop']
        reveal_vi = (
            extract_post_attempt_reveal_vi(question)
            if (result == 'correct' and question is not None)
            else None
        )

        attempt_id = f'att_{uuid.uuid4().hex[:10]}'
        client_attempt_id = idempotency_key or attempt_id
        db.add(
            Attempt(
                id=attempt_id,
                session_id=session.id,
                client_attempt_id=client_attempt_id,
                kind='text',
                grade_status=result,
                feedback_json={'feedback': feedback},
                rubric_revision=question.rubric_revision if question else 1,
                model_version='deterministic-validator',
            )
        )
        coins_awarded = 0
        stars_awarded = 0
        if xp_delta > 0:
            db.add(
                XpLedger(
                    user_id=principal.user.id,
                    source_type='alarm_session',
                    source_id=session.id,
                    reason='challenge_correct',
                    delta=xp_delta,
                )
            )
            db.flush()
            if not str(session.alarm_id or '').startswith('extra:'):
                streak_events = list(
                    db.scalars(
                        select(XpLedger.created_at).where(
                            XpLedger.user_id == principal.user.id,
                            XpLedger.reason.in_(STREAK_XP_REASONS),
                        )
                    )
                )
                cur_streak = review_streak(
                    streak_events,
                    principal.user.time_zone or 'Asia/Ho_Chi_Minh',
                    datetime.now(timezone.utc),
                )
                coins_awarded, stars_awarded = award_morning_alarm_wallet(
                    db,
                    user_id=principal.user.id,
                    session_id=session.id,
                    current_streak=cur_streak,
                )
        updated_memory = None
        if question and result in {'correct', 'incorrect'}:
            updated_memory = record_attempt_outcome(
                db, principal.user, question.subject_code, result == 'correct'
            )
            tp = db.get(TopicProgress, (principal.user.id, question.topic_id))
            if tp is None:
                tp = TopicProgress(
                    user_id=principal.user.id,
                    topic_id=question.topic_id,
                    subject_code=question.subject_code,
                    attempts=0,
                    correct=0,
                )
                db.add(tp)
            tp.attempts += 1
            if result == 'correct':
                tp.correct += 1

        group_care = (
            CommitmentGroupService(db).record_morning_challenge(
                principal.user.id, session.id
            )
            if result == 'correct'
            else []
        )

        resp = {
            'attemptId': attempt_id,
            'result': result,
            'observedSteps': observed_steps,
            'firstIssue': first_issue,
            'feedback': feedback,
            'hint': hint,
            'nextActions': next_actions,
            'confirmedIncorrectCount': session.wrong_attempts,
            'canAbandon': can_abandon,
            'revealVi': reveal_vi,
            'xpAwarded': xp_delta,
            'coinsAwarded': coins_awarded,
            'starsAwarded': stars_awarded,
            'groupCare': group_care,
            'scorePercent': score_percent,
            'masteryScore': updated_memory.mastery_score if updated_memory else None,
            'modelVersion': used_model,
            'rubricRevision': question.rubric_revision if question else 1,
        }
        save_idempotency(
            db,
            user_id=principal.user.id,
            route=f'POST:/v1/sessions/{session_id}/answers',
            key=idempotency_key,
            payload=raw_body,
            response_json=resp,
        )
        try:
            db.commit()
        except IntegrityError:
            db.rollback()
        return resp

    @router.post('/sessions/{session_id}/attempts')
    async def submit_alarm_photo_attempt(
        session_id: str,
        image: UploadFile | None = File(default=None),
        file: UploadFile | None = File(default=None),
        reasoning_text: str = Form(default=''),
        answer_value: str = Form(default='', alias='answerValue'),
        client_attempt_id_form: str = Form(default='', alias='clientAttemptId'),
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
        settings: Settings = Depends(get_settings),
        idempotency_key: str | None = Header(default=None, alias='Idempotency-Key'),
    ) -> dict[str, Any]:
        session = db.get(AlarmSession, session_id)
        if session is None:
            raise _api_error(404, 'SESSION_NOT_FOUND', 'Không tìm thấy phiên học.')
        if session.user_id != principal.user.id:
            raise _api_error(403, 'FORBIDDEN_OWNER', 'Không có quyền truy cập phiên của người khác.')

        upload = image or file
        if upload is None:
            raise _api_error(400, 'IMAGE_REQUIRED', 'Thiếu ảnh bài làm tải lên (image).')
        raw_bytes = await upload.read()
        if not raw_bytes:
            raise _api_error(400, 'EMPTY_IMAGE', 'Tệp ảnh rỗng.')
        if len(raw_bytes) > 5 * 1024 * 1024:
            raise _api_error(413, 'IMAGE_TOO_LARGE', 'Ảnh vượt quá giới hạn 5 MB.')

        mime = (upload.content_type or 'image/jpeg').split(';', 1)[0].strip().lower()
        if mime == 'image/jpg':
            mime = 'image/jpeg'
        if mime not in {'image/jpeg', 'image/png', 'image/webp'}:
            raise _api_error(
                415,
                'UNSUPPORTED_MEDIA_TYPE',
                'Định dạng ảnh chưa hỗ trợ. Vui lòng chọn JPEG, PNG hoặc WebP.',
            )

        digest = hashlib.sha256(raw_bytes).hexdigest()
        idem_payload = {
            'sha256': digest,
            'len': len(raw_bytes),
            'answerValue': answer_value.strip(),
            'reasoning': reasoning_text.strip(),
        }
        cached = lookup_idempotency(
            db,
            user_id=principal.user.id,
            route=f'POST:/v1/sessions/{session_id}/attempts',
            key=idempotency_key,
            payload=idem_payload,
        )
        if cached is not None:
            return cached

        question = db.get(Question, session.question_id)
        accepted = [
            str(x)
            for x in ((question.answer_spec_json or {}).get('accepted', ['8']) if question else ['8'])
        ]
        rubric_steps = [
            str(s)
            for s in ((question.rubric_json or {}).get('steps', []) if question else [])
        ]
        hint_vi = (question.rubric_json or {}).get('hint_vi') if question else None
        q_prompt = question.prompt if question else 'Giải bài tập theo đúng yêu cầu đề.'

        gemini = _get_gemini(settings)
        # Gọi Gemini Vision trong bộ nhớ ngoài DB transaction (không lưu ảnh ra đĩa/log).
        grade = await gemini.grade_photo_attempt(
            image_bytes=raw_bytes,
            mime_type=mime,
            question_prompt=q_prompt,
            accepted_answers=accepted,
            rubric_steps=rubric_steps,
            hint_vi=hint_vi,
            answer_value=answer_value,
            reasoning_text=reasoning_text,
            wrong_attempts_so_far=session.wrong_attempts,
            subject_code=question.subject_code if question else 'TOAN',
            grade_level=question.grade_band if question else principal.user.grade_band,
        )

        # Chuẩn hóa bảo vệ học sinh: nếu OCR nhận diện được đáp án nhưng Gemini so khớp thô chưa khớp
        if grade.result == 'incorrect' and grade.predicted_answer and is_answer_accepted(grade.predicted_answer, accepted):
            grade.result = 'correct'
            grade.feedback_vi = 'Đáp án và bước giải đã được đối chiếu chuẩn hóa chính xác.'

        xp_delta = 0
        if grade.result == 'correct':
            xp_delta, _ = _compute_session_xp_award(
                db,
                user_id=principal.user.id,
                session=session,
                question=question,
                q_format=str(((question.answer_spec_json or {}).get('questionFormat', 'short_text')) if question else 'short_text'),
            )
            session.state = 'completed'
            next_actions = ['finish']
        elif grade.result == 'incorrect':
            session.wrong_attempts += 1
            if session.wrong_attempts >= 5:
                next_actions = ['retry', 'abandon', 'finish_ungraded', 'emergency_stop']
            else:
                next_actions = ['retry', 'finish_ungraded', 'emergency_stop']
        else:
            if session.wrong_attempts >= 5:
                next_actions = ['retry', 'abandon', 'finish_ungraded', 'emergency_stop']
            else:
                next_actions = ['retry', 'finish_ungraded', 'emergency_stop']

        can_abandon = grade.result != 'correct' and session.wrong_attempts >= 5
        reveal_vi = (
            extract_post_attempt_reveal_vi(question)
            if (grade.result == 'correct' and question is not None)
            else None
        )
        sanitized_hint = (
            sanitize_pre_reveal_hint(grade.hint_vi, accepted)
            if grade.hint_vi
            else None
        )

        attempt_id = f'att_photo_{uuid.uuid4().hex[:8]}'
        db.add(
            Attempt(
                id=attempt_id,
                session_id=session.id,
                client_attempt_id=idempotency_key or client_attempt_id_form or attempt_id,
                kind='photo',
                grade_status=grade.result,
                feedback_json={'feedback': grade.feedback},
                rubric_revision=question.rubric_revision if question else 1,
                model_version=grade.model_version,
            )
        )
        photo_coins_awarded = 0
        photo_stars_awarded = 0
        if xp_delta > 0:
            db.add(
                XpLedger(
                    user_id=principal.user.id,
                    source_type='alarm_session',
                    source_id=session.id,
                    reason='photo_challenge_correct',
                    delta=xp_delta,
                )
            )
            db.flush()
            if not str(session.alarm_id or '').startswith('extra:'):
                streak_events = list(
                    db.scalars(
                        select(XpLedger.created_at).where(
                            XpLedger.user_id == principal.user.id,
                            XpLedger.reason.in_(STREAK_XP_REASONS),
                        )
                    )
                )
                cur_streak = review_streak(
                    streak_events,
                    principal.user.time_zone or 'Asia/Ho_Chi_Minh',
                    datetime.now(timezone.utc),
                )
                photo_coins_awarded, photo_stars_awarded = award_morning_alarm_wallet(
                    db,
                    user_id=principal.user.id,
                    session_id=session.id,
                    current_streak=cur_streak,
                )
        if question and grade.result in {'correct', 'incorrect'}:
            tp = db.get(TopicProgress, (principal.user.id, question.topic_id))
            if tp is None:
                tp = TopicProgress(
                    user_id=principal.user.id,
                    topic_id=question.topic_id,
                    subject_code=question.subject_code,
                    attempts=0,
                    correct=0,
                )
                db.add(tp)
            tp.attempts += 1
            if grade.result == 'correct':
                tp.correct += 1

        group_care = (
            CommitmentGroupService(db).record_morning_challenge(
                principal.user.id, session.id
            )
            if grade.result == 'correct'
            else []
        )

        resp = {
            'attemptId': attempt_id,
            'result': grade.result,
            'observedSteps': grade.observed_steps,
            'firstIssue': grade.first_issue,
            'feedback': grade.feedback,
            'hint': sanitized_hint,
            'nextActions': next_actions,
            'confirmedIncorrectCount': session.wrong_attempts,
            'canAbandon': can_abandon,
            'revealVi': reveal_vi,
            'xpAwarded': xp_delta,
            'coinsAwarded': photo_coins_awarded,
            'starsAwarded': photo_stars_awarded,
            'groupCare': group_care,
            'modelVersion': grade.model_version,
            'rubricRevision': question.rubric_revision if question else 1,
        }
        save_idempotency(
            db,
            user_id=principal.user.id,
            route=f'POST:/v1/sessions/{session_id}/attempts',
            key=idempotency_key,
            payload=idem_payload,
            response_json=resp,
        )
        db.commit()
        return resp

    @router.post('/sessions/{session_id}/abandon')
    def abandon_alarm_session(
        session_id: str,
        immediate: bool = Query(default=False),
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
        idempotency_key: str | None = Header(default=None, alias='Idempotency-Key'),
    ) -> dict[str, Any]:
        session = db.get(AlarmSession, session_id)
        if session is None:
            raise _api_error(404, 'SESSION_NOT_FOUND', 'Không tìm thấy phiên học.')
        if session.user_id != principal.user.id:
            raise _api_error(
                403,
                'FORBIDDEN_OWNER',
                'Không có quyền bỏ lượt phiên của tài khoản khác.',
            )

        raw_body = {'sessionId': session_id, 'action': 'abandon', 'immediate': immediate}
        cached = lookup_idempotency(
            db,
            user_id=principal.user.id,
            route=f'POST:/v1/sessions/{session_id}/abandon',
            key=idempotency_key,
            payload=raw_body,
        )
        if cached is not None:
            return cached

        if session.state == 'completed':
            raise _api_error(
                409,
                'SESSION_ALREADY_COMPLETED',
                'Phiên này đã hoàn thành nên không thể bỏ cuộc.',
            )
        if not immediate and session.state != 'abandoned' and session.wrong_attempts < 5:
            raise _api_error(
                409,
                'ABANDON_THRESHOLD_NOT_MET',
                'Chỉ mở Bỏ lượt sau khi đã thử và sai rõ từ 5 lần.',
            )

        question = db.get(Question, session.question_id)
        if session.state != 'abandoned':
            session.state = 'abandoned'
            session.version += 1

        resp = {
            'sessionId': session.id,
            'state': session.state,
            'version': session.version,
            'confirmedIncorrectCount': session.wrong_attempts,
            'xpAwarded': 0,
            'streakDayAwarded': False,
            'revealVi': extract_post_attempt_reveal_vi(question),
            'messageVi': 'Đã bỏ lượt câu này (0 EXP, không trừ điểm đã có). Bạn có thể xem lời giải chuẩn bên dưới.',
        }
        save_idempotency(
            db,
            user_id=principal.user.id,
            route=f'POST:/v1/sessions/{session_id}/abandon',
            key=idempotency_key,
            payload=raw_body,
            response_json=resp,
        )
        db.commit()
        return resp

    @router.post('/sessions/{session_id}/feedback')
    def post_feedback(
        session_id: str,
        payload: SessionFeedbackRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        session = db.get(AlarmSession, session_id)
        if session is None:
            raise _api_error(404, 'SESSION_NOT_FOUND', 'Không tìm thấy phiên học.')
        if session.user_id != principal.user.id:
            raise _api_error(403, 'FORBIDDEN_OWNER', 'Không có quyền gửi phản hồi phiên người khác.')
        msg = (payload.comment or payload.reason or payload.category or '').strip()
        if not msg:
            raise _api_error(400, 'FEEDBACK_EMPTY', 'Cần chọn lý do hoặc nhập phản hồi.')
        return {
            'feedbackId': f'fb_{uuid.uuid4().hex[:10]}',
            'status': 'queued_for_review',
            'recorded': True,
        }

    def _build_progress_summary_payload(db: Session, user: User) -> dict[str, Any]:
        total_xp = db.scalar(
            select(func.coalesce(func.sum(XpLedger.delta), 0)).where(
                XpLedger.user_id == user.id
            )
        )
        completed_count = db.scalar(
            select(func.count(func.distinct(AlarmSession.local_date))).where(
                AlarmSession.user_id == user.id,
                AlarmSession.state == 'completed',
            )
        )
        weak_topics = list(
            db.scalars(
                select(TopicProgress.topic_id).where(
                    TopicProgress.user_id == user.id,
                    TopicProgress.attempts > TopicProgress.correct,
                )
            )
        )
        xp_rows = db.execute(
            select(XpLedger.created_at, XpLedger.reason, XpLedger.delta).where(
                XpLedger.user_id == user.id,
                XpLedger.reason.in_(tuple(STREAK_XP_REASONS)),
                XpLedger.delta > 0,
            )
        ).all()
        report_dates = list(
            db.scalars(
                select(DailyReport.local_date).where(DailyReport.user_id == user.id)
            )
        )
        wallet_row = get_or_create_wallet(db, user.id)
        streak_data = build_streak_snapshot(
            xp_events=[(row[0], row[1], int(row[2] or 0)) for row in xp_rows],
            report_dates=report_dates,
            time_zone=user.time_zone,
            now=datetime.now(timezone.utc),
            shields_available=int(wallet_row.streak_shields or 0),
        )
        return {
            'xp': int(total_xp or 0),
            'streak': streak_data['streak'],
            'streakKind': 'review_days',
            'streakPolicyVersion': streak_data['streakPolicyVersion'],
            'bestStreak': streak_data['bestStreak'],
            'totalActiveDays': streak_data['totalActiveDays'],
            'todayCompleted': streak_data['todayCompleted'],
            'todayReportSubmitted': streak_data['todayReportSubmitted'],
            'todaySources': streak_data['todaySources'],
            'recentDays': streak_data['recentDays'],
            'streakState': streak_data['streakState'],
            'lostStreakDays': streak_data['lostStreakDays'],
            'canBridgeYesterday': streak_data['canBridgeYesterday'],
            'canRecoverWithShield': streak_data['canRecoverWithShield'],
            'canRecoverWithQuest': streak_data['canRecoverWithQuest'],
            **progress_level(int(total_xp or 0)),
            'completedSessions': int(completed_count or 0),
            'topicsToReview': weak_topics,
        }

    def _serialize_daily_report(row: DailyReport) -> dict[str, Any]:
        return {
            'reportId': row.id,
            'localDate': row.local_date,
            'studyMinutes': row.study_minutes,
            'tasksCompleted': row.tasks_completed,
            'challengeCompleted': row.challenge_completed,
            'feeling': row.feeling,
            'reflectionNote': row.reflection_note,
            'xpAwarded': row.xp_awarded,
            'createdAt': _as_utc(row.created_at).isoformat(),
            'updatedAt': _as_utc(row.updated_at).isoformat(),
        }

    @router.get('/progress/summary')
    def progress_summary(
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        return _build_progress_summary_payload(db, principal.user)

    def _is_quest_answer_correct(question: Question, raw_answer: str) -> bool:
        ans = ' '.join(raw_answer.strip().lower().split())
        if not ans:
            return False
        spec = question.answer_spec_json or {}
        if 'correctOptionIndex' in spec:
            try:
                if int(raw_answer.strip()) == int(spec['correctOptionIndex']):
                    return True
            except (TypeError, ValueError):
                pass
        accepted = spec.get('accepted') or []
        for item in accepted:
            norm = ' '.join(str(item).strip().lower().split())
            if norm and ans == norm:
                return True
        return False

    @router.get('/push/vapid-public-key')
    def get_push_vapid_public_key(
        settings: Settings = Depends(get_settings),
    ) -> dict[str, Any]:
        pub = settings.vapid_public_key.strip()
        return {'enabled': bool(pub and settings.vapid_private_key.get_secret_value().strip()), 'publicKey': pub}

    @router.post('/push/subscribe', status_code=status.HTTP_201_CREATED)
    def post_push_subscribe(
        request: Request,
        payload: dict[str, Any] = Body(default_factory=dict),
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        endpoint = str(payload.get('endpoint') or '').strip()
        keys = payload.get('keys') if isinstance(payload.get('keys'), dict) else {}
        p256dh = str((keys or {}).get('p256dh') or payload.get('p256dh') or '').strip()
        auth = str((keys or {}).get('auth') or payload.get('auth') or '').strip()
        if not endpoint or not p256dh or not auth:
            raise HTTPException(
                status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
                detail={'error': {'code': 'INVALID_PUSH_SUBSCRIPTION', 'message': 'Thiếu thông tin endpoint hoặc keys để đăng ký thông báo.'}},
            )
        sub = upsert_push_subscription(
            db,
            user_id=principal.user.id,
            endpoint=endpoint,
            p256dh=p256dh,
            auth=auth,
            user_agent=request.headers.get('user-agent', ''),
        )
        return {'subscribed': True, 'subscriptionId': sub.id}

    @router.delete('/push/subscribe')
    def delete_push_subscribe(
        payload: dict[str, Any] = Body(default_factory=dict),
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        endpoint = str(payload.get('endpoint') or '').strip()
        if not endpoint:
            raise HTTPException(
                status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
                detail={'error': {'code': 'MISSING_ENDPOINT', 'message': 'Thiếu endpoint cần hủy.'}},
            )
        removed = delete_push_subscription(db, user_id=principal.user.id, endpoint=endpoint)
        return {'unsubscribed': True, 'removed': removed}

    @router.get('/morning/micro-quiz')
    def get_morning_micro_quiz(
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        from app.services.progression import resolve_zone

        zone = resolve_zone(principal.user.time_zone)
        today_local = datetime.now(timezone.utc).astimezone(zone).date()
        return prepare_morning_micro_quiz(
            db,
            user=principal.user,
            target_date=today_local,
        )

    @router.post('/morning/micro-quiz/submit')
    def post_morning_micro_quiz_submit(
        payload: dict[str, Any] = Body(default_factory=dict),
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        from app.services.progression import resolve_zone

        question_id = str(payload.get('questionId') or '').strip()
        try:
            selected_index = int(payload.get('selectedIndex'))
        except (TypeError, ValueError):
            raise HTTPException(
                status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
                detail={'error': {'code': 'INVALID_ANSWER_INDEX', 'message': 'Vui lòng chọn 1 đáp án hợp lệ.'}},
            )
        zone = resolve_zone(principal.user.time_zone)
        today_local = datetime.now(timezone.utc).astimezone(zone).date()
        res = submit_morning_micro_quiz(
            db,
            user=principal.user,
            target_date=today_local,
            question_id=question_id,
            selected_index=selected_index,
        )
        if not res.get('found'):
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail={'error': {'code': 'MICRO_QUIZ_NOT_FOUND', 'message': res.get('messageVi') or 'Không tìm thấy câu hỏi.'}},
            )
        if res.get('correct'):
            res['progress'] = _build_progress_summary_payload(db, principal.user)
        return res

    @router.post('/streak/recover-quest/start')
    def start_streak_recover_quest(
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
        settings: Settings = Depends(get_settings),
    ) -> dict[str, Any]:
        from app.services.progression import resolve_zone

        user = principal.user
        current_summary = _build_progress_summary_payload(db, user)
        if not current_summary.get('canBridgeYesterday'):
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail={'error': {'code': 'STREAK_NOT_RECOVERABLE', 'message': 'Chuỗi của bạn không có ngày hôm qua cần khôi phục.'}},
            )
        if not current_summary.get('canRecoverWithQuest'):
            raise HTTPException(
                status_code=status.HTTP_429_TOO_MANY_REQUESTS,
                detail={
                    'error': {
                        'code': 'QUEST_RECOVERY_COOLDOWN',
                        'message': 'Mỗi 7 ngày chỉ được làm bài tập cứu chuỗi 1 lần. Bạn có thể dùng Khiên Bảo Lưu nhé.',
                    }
                },
            )

        zone = resolve_zone(user.time_zone)
        yesterday_iso = (datetime.now(timezone.utc).astimezone(zone).date() - timedelta(days=1)).isoformat()

        pool = list(
            db.scalars(
                select(Question)
                .where(
                    Question.status == 'published',
                    Question.source_type == 'approved_bank',
                )
                .limit(24)
            )
        )
        if len(pool) < 3:
            raise HTTPException(
                status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
                detail={'error': {'code': 'QUEST_BANK_EMPTY', 'message': 'Chưa đủ câu hỏi ngân hàng để tạo lượt cứu chuỗi.'}},
            )

        raw_subjects = getattr(user, 'selected_subjects_json', None) or getattr(user, 'subjects_json', None) or []
        preferred_subjects = {str(s).strip().upper() for s in raw_subjects if str(s).strip()}
        preferred = [q for q in pool if q.subject_code.upper() in preferred_subjects]
        others = [q for q in pool if q not in preferred]
        picked = (preferred + others)[:3]

        quest_token = jwt.encode(
            {
                'sub': user.id,
                'purpose': 'streak_recover_quest',
                'restoredDate': yesterday_iso,
                'questionIds': [q.id for q in picked],
                'exp': datetime.now(timezone.utc) + timedelta(minutes=30),
            },
            settings.local_auth_jwt_secret.get_secret_value(),
            algorithm='HS256',
        )
        return {
            'questToken': quest_token,
            'restoredDate': yesterday_iso,
            'questions': [
                {
                    'questionId': q.id,
                    'subjectCode': q.subject_code,
                    'prompt': q.prompt,
                    'hintVi': str((q.rubric_json or {}).get('hint_vi') or ''),
                    'questionFormat': str((q.answer_spec_json or {}).get('questionFormat') or 'short_text'),
                    'options': (q.answer_spec_json or {}).get('options') or [],
                }
                for q in picked
            ],
        }

    @router.post('/streak/recover')
    def recover_yesterday_streak(
        payload: dict[str, Any] = Body(default_factory=dict),
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
        settings: Settings = Depends(get_settings),
    ) -> dict[str, Any]:
        from app.services.progression import resolve_zone

        user = principal.user
        mode = str(payload.get('mode') or 'shield').strip().lower()
        if mode not in {'shield', 'quest'}:
            raise HTTPException(
                status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
                detail={'error': {'code': 'INVALID_RECOVER_MODE', 'message': 'Chế độ khôi phục chuỗi không hợp lệ.'}},
            )

        current_summary = _build_progress_summary_payload(db, user)
        if not current_summary.get('canBridgeYesterday'):
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail={'error': {'code': 'STREAK_NOT_RECOVERABLE', 'message': 'Chuỗi của bạn không có ngày hôm qua cần khôi phục.'}},
            )

        zone = resolve_zone(user.time_zone)
        today_local = datetime.now(timezone.utc).astimezone(zone).date()
        yesterday_local = today_local - timedelta(days=1)
        yesterday_iso = yesterday_local.isoformat()
        yesterday_noon_utc = datetime(
            yesterday_local.year,
            yesterday_local.month,
            yesterday_local.day,
            12,
            0,
            tzinfo=zone,
        ).astimezone(timezone.utc)

        wallet = get_or_create_wallet(db, user.id)
        if mode == 'shield':
            if int(wallet.streak_shields or 0) < 1:
                raise HTTPException(
                    status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
                    detail={
                        'error': {
                            'code': 'NO_STREAK_SHIELD',
                            'message': 'Bạn chưa có Khiên Bảo Lưu. Bạn có thể mua Khiên (45 Xu) hoặc làm 3 câu cứu chuỗi.',
                        }
                    },
                )
            wallet.streak_shields = int(wallet.streak_shields) - 1
            db.add(
                WalletLedger(
                    user_id=user.id,
                    currency='streak_shields',
                    delta=-1,
                    reason='Dùng Khiên khôi phục chuỗi hôm qua',
                    source_type='streak_recovery',
                    source_id=yesterday_iso,
                    idempotency_key=f'shield_recover:{user.id}:{yesterday_iso}',
                )
            )
            xp_reason = 'streak_shield_saved'
            xp_delta = 1
        else:
            if not current_summary.get('canRecoverWithQuest'):
                raise HTTPException(
                    status_code=status.HTTP_429_TOO_MANY_REQUESTS,
                    detail={
                        'error': {
                            'code': 'QUEST_RECOVERY_COOLDOWN',
                            'message': 'Mỗi 7 ngày chỉ được làm bài tập cứu chuỗi 1 lần. Bạn có thể dùng Khiên Bảo Lưu nhé.',
                        }
                    },
                )
            quest_token = str(payload.get('questToken') or '').strip()
            raw_answers = payload.get('answers')
            if not quest_token or not isinstance(raw_answers, list):
                raise HTTPException(
                    status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
                    detail={
                        'error': {
                            'code': 'QUEST_VERIFICATION_FAILED',
                            'message': 'Vui lòng hoàn thành đủ 3 câu cứu chuỗi trước khi khôi phục.',
                        }
                    },
                )
            try:
                claims = jwt.decode(
                    quest_token,
                    settings.local_auth_jwt_secret.get_secret_value(),
                    algorithms=['HS256'],
                )
            except InvalidTokenError:
                raise HTTPException(
                    status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
                    detail={
                        'error': {
                            'code': 'QUEST_TOKEN_INVALID',
                            'message': 'Phiên làm 3 câu cứu chuỗi đã hết hạn hoặc không hợp lệ. Vui lòng thử lại.',
                        }
                    },
                )
            expected_qids = [str(qid) for qid in (claims.get('questionIds') or []) if str(qid).strip()]
            if (
                claims.get('sub') != user.id
                or claims.get('purpose') != 'streak_recover_quest'
                or claims.get('restoredDate') != yesterday_iso
                or len(expected_qids) != 3
            ):
                raise HTTPException(
                    status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
                    detail={
                        'error': {
                            'code': 'QUEST_VERIFICATION_FAILED',
                            'message': 'Mã phiên cứu chuỗi không khớp với tài khoản hoặc ngày cần khôi phục.',
                        }
                    },
                )
            answer_map = {
                str(item.get('questionId') or ''): str(item.get('answer') or '').strip()
                for item in raw_answers
                if isinstance(item, dict)
            }
            quest_questions = {
                q.id: q
                for q in db.scalars(select(Question).where(Question.id.in_(expected_qids)))
            }
            correct_count = sum(
                1
                for qid in expected_qids
                if qid in quest_questions and _is_quest_answer_correct(quest_questions[qid], answer_map.get(qid, ''))
            )
            if correct_count < len(expected_qids):
                raise HTTPException(
                    status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
                    detail={
                        'error': {
                            'code': 'QUEST_ANSWERS_INCORRECT',
                            'message': f'Cần trả lời đúng đủ {len(expected_qids)} câu cứu chuỗi (hiện đúng {correct_count}/{len(expected_qids)}).',
                            'correctCount': correct_count,
                            'totalCount': len(expected_qids),
                        }
                    },
                )
            xp_reason = 'streak_quest_recovered'
            xp_delta = 5

        db.add(
            XpLedger(
                user_id=user.id,
                source_type='streak_recovery',
                source_id=yesterday_iso,
                reason=xp_reason,
                delta=xp_delta,
                created_at=yesterday_noon_utc,
            )
        )
        try:
            db.commit()
        except IntegrityError:
            db.rollback()
            raise _api_error(
                status.HTTP_409_CONFLICT,
                'ALREADY_RECOVERED',
                'Hôm qua bạn đã nối chuỗi rồi, không cần dùng thêm khiên nữa nhé.',
            )

        refreshed_wallet = get_or_create_wallet(db, user.id)
        updated_progress = _build_progress_summary_payload(db, user)
        return {
            'recovered': True,
            'mode': mode,
            'restoredDate': yesterday_iso,
            'wallet': wallet_to_wire(db, refreshed_wallet),
            'progress': updated_progress,
            'messageVi': f"Đã nối lại ngọn lửa! Chuỗi hiện tại: {updated_progress['streak']} ngày.",
        }

    @router.get('/progress/daily-reports')
    def list_daily_reports(
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
        limit: int = Query(default=14, ge=1, le=60),
    ) -> dict[str, Any]:
        rows = list(
            db.scalars(
                select(DailyReport)
                .where(DailyReport.user_id == principal.user.id)
                .order_by(DailyReport.local_date.desc(), DailyReport.created_at.desc())
                .limit(limit)
            )
        )
        return {
            'items': [_serialize_daily_report(row) for row in rows],
        }

    @router.post('/progress/daily-report')
    def submit_daily_report(
        payload: DailyReportSubmitRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
        idempotency_key: str | None = Header(default=None, alias='Idempotency-Key'),
    ) -> dict[str, Any]:
        raw_body = payload.model_dump(by_alias=True)
        cached = lookup_idempotency(
            db,
            user_id=principal.user.id,
            route='POST:/v1/progress/daily-report',
            key=idempotency_key,
            payload=raw_body,
        )
        if cached is not None:
            return cached

        now_utc = datetime.now(timezone.utc)
        user_tz = _resolve_user_tz(principal.user.time_zone)
        local_date = now_utc.astimezone(user_tz).date().isoformat()

        # Tổng hợp số phút học & thử thách sáng thật trong ngày từ dữ liệu DB của owner.
        study_rows = list(
            db.scalars(
                select(StudySession).where(
                    StudySession.user_id == principal.user.id,
                    StudySession.state.in_(('completed', 'finished')),
                )
            )
        )
        total_study_seconds = 0
        for s_row in study_rows:
            ref_time = s_row.ended_at or s_row.created_at
            if ref_time is not None and _as_utc(ref_time).astimezone(user_tz).date().isoformat() == local_date:
                total_study_seconds += max(
                    0,
                    int(s_row.in_app_focus_seconds or s_row.elapsed_wall_seconds or 0),
                )
        study_minutes = total_study_seconds // 60

        challenge_done = (
            db.scalar(
                select(AlarmSession.id).where(
                    AlarmSession.user_id == principal.user.id,
                    AlarmSession.local_date == local_date,
                    AlarmSession.state == 'completed',
                )
            )
            is not None
        )
        if not challenge_done:
            challenge_xp_rows = list(
                db.scalars(
                    select(XpLedger.created_at).where(
                        XpLedger.user_id == principal.user.id,
                        XpLedger.reason.in_(('challenge_correct', 'photo_challenge_correct')),
                        XpLedger.delta > 0,
                    )
                )
            )
            challenge_done = any(
                _as_utc(dt).astimezone(user_tz).date().isoformat() == local_date
                for dt in challenge_xp_rows
            )

        clean_note = ' '.join(payload.reflection_note.split())
        existing = db.scalar(
            select(DailyReport).where(
                DailyReport.user_id == principal.user.id,
                DailyReport.local_date == local_date,
            )
        )

        xp_awarded_now = 0
        already_reported = existing is not None
        if existing is None:
            report = DailyReport(
                user_id=principal.user.id,
                local_date=local_date,
                study_minutes=study_minutes,
                tasks_completed=payload.tasks_completed,
                challenge_completed=challenge_done,
                feeling=payload.feeling,
                reflection_note=clean_note,
                xp_awarded=0,
            )
            db.add(report)
            db.flush()
            group_care = CommitmentGroupService(db).record_daily_report(
                principal.user.id,
                report.id,
                at=now_utc,
            )
        else:
            report = existing
            report.study_minutes = max(report.study_minutes, study_minutes)
            report.tasks_completed = max(report.tasks_completed, payload.tasks_completed)
            report.challenge_completed = report.challenge_completed or challenge_done
            report.feeling = payload.feeling
            report.reflection_note = clean_note
            group_care = CommitmentGroupService(db).record_daily_report(
                principal.user.id,
                report.id,
                at=now_utc,
            )

        db.flush()
        summary = _build_progress_summary_payload(db, principal.user)
        resp = {
            'report': _serialize_daily_report(report),
            'alreadyReportedToday': already_reported,
            'xpAwarded': xp_awarded_now,
            'streakAwardedToday': False,
            'groupCare': group_care,
            'summary': summary,
        }
        save_idempotency(
            db,
            user_id=principal.user.id,
            route='POST:/v1/progress/daily-report',
            key=idempotency_key,
            payload=raw_body,
            response_json=resp,
        )
        db.commit()
        return resp

    @router.get('/progress/xp-history')
    def xp_history(
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
        limit: int = Query(default=20, ge=1, le=100),
        offset: int = Query(default=0, ge=0),
    ) -> dict[str, Any]:
        rows = list(db.scalars(
            select(XpLedger).where(XpLedger.user_id == principal.user.id)
            .order_by(XpLedger.created_at.desc(), XpLedger.id.desc())
            .offset(offset).limit(limit + 1)
        ))
        return {
            'items': [{
                'id': row.id, 'sourceType': row.source_type,
                'sourceId': row.source_id, 'reason': row.reason,
                'delta': row.delta, 'createdAt': row.created_at.isoformat(),
            } for row in rows[:limit]],
            'nextOffset': offset + limit if len(rows) > limit else None,
        }

    @router.post('/study/sessions')
    def create_study_session(
        payload: StudySessionCreateRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
        idempotency_key: str | None = Header(default=None, alias='Idempotency-Key'),
    ) -> dict[str, Any]:
        raw_body = payload.model_dump(by_alias=True)
        cached = lookup_idempotency(
            db,
            user_id=principal.user.id,
            route='POST:/v1/study/sessions',
            key=idempotency_key,
            payload=raw_body,
        )
        if cached is not None:
            return cached

        existing = db.scalar(
            select(StudySession).where(
                StudySession.user_id == principal.user.id,
                StudySession.client_session_id == payload.client_session_id,
            )
        )
        if existing is None:
            now_utc = datetime.now(timezone.utc)
            parsed_started = _parse_utc_iso(payload.started_at)
            resolved_started = (
                parsed_started
                if parsed_started is not None
                and now_utc - timedelta(hours=24) <= parsed_started <= now_utc + timedelta(minutes=5)
                else now_utc
            )
            existing = StudySession(
                id=f'srv_study_{payload.client_session_id}',
                user_id=principal.user.id,
                client_session_id=payload.client_session_id,
                task_title=payload.task_title,
                subject_code=payload.subject_code,
                grade_band=principal.user.grade_band,
                target_minutes=payload.target_minutes,
                focus_level=payload.focus_level,
                state='active',
                started_at=resolved_started,
            )
            db.add(existing)
            db.flush()

        resp = {
            'sessionId': existing.id,
            'clientSessionId': existing.client_session_id,
            'state': existing.state,
            'roomMode': payload.room_mode,
            'cadence': payload.cadence,
        }
        save_idempotency(
            db,
            user_id=principal.user.id,
            route='POST:/v1/study/sessions',
            key=idempotency_key,
            payload=raw_body,
            response_json=resp,
        )
        db.commit()
        return resp

    @router.post('/study/sessions/{session_id}/finish')
    def finish_study_session(
        session_id: str,
        payload: StudySessionFinishRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
        idempotency_key: str | None = Header(default=None, alias='Idempotency-Key'),
    ) -> dict[str, Any]:
        raw_body = payload.model_dump(by_alias=True)
        cached = lookup_idempotency(
            db,
            user_id=principal.user.id,
            route=f'POST:/v1/study/sessions/{session_id}/finish',
            key=idempotency_key,
            payload=raw_body,
        )
        if cached is not None:
            return cached

        study_session = db.get(StudySession, session_id)
        if study_session is None and payload.client_session_id:
            study_session = db.scalar(
                select(StudySession).where(
                    StudySession.user_id == principal.user.id,
                    StudySession.client_session_id == payload.client_session_id,
                )
            )
        if study_session is not None and study_session.user_id != principal.user.id:
            raise _api_error(
                403,
                'FORBIDDEN_OWNER',
                'Không có quyền kết thúc phiên học của tài khoản khác.',
            )

        if study_session is None:
            study_session = StudySession(
                id=session_id,
                user_id=principal.user.id,
                client_session_id=payload.client_session_id or session_id,
                task_title='Phiên tự học',
                grade_band=principal.user.grade_band,
            )
            db.add(study_session)

        now_utc = datetime.now(timezone.utc)
        study_session.state = payload.final_status or 'finished'
        study_session.elapsed_wall_seconds = payload.elapsed_wall_seconds
        study_session.in_app_focus_seconds = payload.in_app_focus_seconds
        study_session.notes_done = payload.notes_done
        study_session.notes_stuck = payload.notes_stuck
        study_session.ended_at = now_utc
        db.flush()

        xp_awarded, xp_status, daily_remaining = _compute_and_record_study_xp(
            db,
            user=principal.user,
            study_session=study_session,
            final_state=study_session.state,
            elapsed_wall_seconds=payload.elapsed_wall_seconds,
            in_app_focus_seconds=payload.in_app_focus_seconds,
            ended_at_iso=payload.ended_at,
            now_utc=now_utc,
        )
        group_care = None
        if xp_status in ('confirmed', 'already_recorded', 'daily_cap_reached'):
            group_care = CommitmentGroupService(db).record_study_care(
                principal.user.id,
                study_session.id,
                at=now_utc,
            )

        resp = {
            'sessionId': study_session.id,
            'clientSessionId': study_session.client_session_id,
            'state': study_session.state,
            'xpAwarded': xp_awarded,
            'xpStatus': xp_status,
            'dailyStudyXpRemaining': daily_remaining,
            'groupCare': group_care,
        }
        save_idempotency(
            db,
            user_id=principal.user.id,
            route=f'POST:/v1/study/sessions/{session_id}/finish',
            key=idempotency_key,
            payload=raw_body,
            response_json=resp,
        )
        db.commit()
        return resp

    @router.post('/study/help')
    async def study_help(
        payload: StudyHelpRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
        settings: Settings = Depends(get_settings),
    ) -> dict[str, Any]:
        # Kiểm tra owner nếu session đã tồn tại trên DB
        study_session = db.scalar(
            select(StudySession).where(
                (StudySession.id == payload.client_session_id)
                | (StudySession.client_session_id == payload.client_session_id)
            )
        )
        if study_session is not None and study_session.user_id != principal.user.id:
            raise _api_error(
                403,
                'FORBIDDEN_OWNER',
                'Không có quyền hỏi trong phiên của người khác.',
            )

        gemini = _get_gemini(settings)
        grade_level = (payload.grade or principal.user.grade_band or 'Lớp 11').strip()
        clipped_turns = [t.model_dump(by_alias=True) for t in payload.recent_turns[-3:]]
        backup_payload = {
            'clientSessionId': payload.client_session_id,
            'subject': payload.subject,
            'grade': grade_level,
            'task': payload.task,
            'questionText': payload.question_text,
            'recentTurns': clipped_turns,
        }
        allowed, quota_snap, auto_backup = check_and_consume_ai_quota(
            db,
            user_id=principal.user.id,
            settings=settings,
            task_type='tutor_ask',
            subject_code=payload.subject,
            title_vi=f'Hỏi trợ giảng: {payload.question_text[:60]}',
            payload=backup_payload,
            client_backup_id=f'tutor_{payload.client_session_id}_{hash(payload.question_text) & 0xFFFFFFFF}',
        )
        if not allowed and auto_backup is not None:
            raise _api_error(
                429,
                'AI_QUOTA_BACKED_UP',
                quota_snap['statusLabelVi'],
                retryable=True,
                details={
                    'backup': serialize_work_backup(auto_backup),
                    'quotaStatus': quota_snap,
                },
            )

        try:
            res = await gemini.generate_socratic_help(
                subject_code=payload.subject,
                grade_level=grade_level,
                task_title=payload.task,
                question_text=payload.question_text,
                recent_turns=clipped_turns,
            )
        except GeminiServiceError as exc:
            if exc.code == 'RATE_LIMITED' or exc.status_code == 429:
                snap2, backup2 = mark_upstream_quota_exhausted(
                    db,
                    user_id=principal.user.id,
                    settings=settings,
                    retry_after_seconds=exc.retry_after_seconds,
                    task_type='tutor_ask',
                    subject_code=payload.subject,
                    title_vi=f'Hỏi trợ giảng: {payload.question_text[:60]}',
                    payload=backup_payload,
                    client_backup_id=f'tutor_{payload.client_session_id}_{hash(payload.question_text) & 0xFFFFFFFF}',
                )
                raise _api_error(
                    429,
                    'AI_QUOTA_BACKED_UP',
                    snap2['statusLabelVi'],
                    retryable=True,
                    details={
                        'backup': serialize_work_backup(backup2),
                        'quotaStatus': snap2,
                    },
                )
            raise _api_error(exc.status_code, exc.code, exc.message_vi, retryable=exc.retryable)

        return {
            'message_vi': res.message_vi or OFFLINE_HELP_FALLBACK_VI,
            'next_question_vi': res.next_question_vi,
            'help_level': res.help_level,
            'safety_status': res.safety_status,
            'model_version': res.model_version,
            'aiQuota': quota_snap,
        }

    @router.post('/study/sessions/{session_id}/speech')
    async def study_reply_speech(
        session_id: str, payload: StudySpeechRequest, response: Response,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db), settings: Settings = Depends(get_settings),
        idempotency_key: str | None = Header(default=None, alias='Idempotency-Key'),
    ) -> dict[str, Any]:
        try:
            uuid.UUID(idempotency_key or '')
        except ValueError:
            raise _api_error(422, 'SPEECH_NONCE_REQUIRED', 'Yêu cầu giọng đọc cần mã hợp lệ.')
        if not payload.text.strip():
            raise _api_error(422, 'SPEECH_TEXT_REQUIRED', 'Chưa có nội dung để đọc.')
        try:
            reserve_speech(db, user_id=principal.user.id, session_id=session_id,
                key=idempotency_key, consent=payload.consent_granted)
            audio, model = await synthesize_reply(_get_gemini(settings), payload.text.strip())
        except GeminiServiceError as exc:
            db.rollback()
            if exc.code == 'GEMINI_KEY_MISSING':
                raise _api_error(503, exc.code, 'Giọng AI chưa sẵn sàng. Bạn vẫn có thể đọc câu trả lời.', retryable=False)
            raise _api_error(exc.status_code, exc.code, exc.message_vi, retryable=exc.retryable)
        response.headers['Cache-Control'] = 'no-store'
        return {'audioBase64': base64.b64encode(audio).decode('ascii'), 'mimeType': 'audio/wav', 'model': model}

    @router.post('/study/live-token')
    async def create_live_token(
        payload: LiveTokenRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
        settings: Settings = Depends(get_settings),
    ) -> dict[str, Any]:
        u = principal.user
        has_consent = payload.consent_granted or _has_granted_consent(
            db, u.id, 'gemini_live_opt_in'
        )
        if not has_consent:
            raise _api_error(
                403,
                'CONSENT_REQUIRED',
                'Bạn cần bật đồng ý dùng trợ lý giọng nói trước nhé.',
            )
        if payload.consent_granted and not _has_granted_consent(
            db, u.id, 'gemini_live_opt_in'
        ):
            db.add(
                ConsentEvent(
                    user_id=u.id,
                    scope='gemini_live_opt_in',
                    version=u.consent_version,
                    granted=True,
                )
            )
            db.commit()

        gemini = _get_gemini(settings)
        grade_level = (payload.grade_level or u.grade_band or 'Lớp 11').strip()
        try:
            token_res = await gemini.create_live_ephemeral_token(
                alias=u.alias,
                grade_level=grade_level,
                subject_code=payload.subject_code,
                task_title=payload.task_title,
                response_modality=payload.response_modality,
            )
        except GeminiServiceError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi, retryable=exc.retryable)

        return {
            'tokenName': token_res.token_name,
            'wsUrl': token_res.ws_url,
            'model': token_res.model,
            'expiresAt': token_res.expires_at,
            'expiresInSeconds': token_res.expires_in_seconds,
            'responseModalities': token_res.response_modalities,
            'contextSummary': token_res.system_instruction_summary,
            'isMock': token_res.is_mock,
        }

    # --- PVP ĐẤU TRƯỜNG SOLO 1V1 (T038) ---

    @router.post('/pvp/matchmake')
    def pvp_matchmake(
        payload: PvpMatchmakeRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        svc = PvpMatchService(db)
        try:
            return svc.queue_player(
                user_id=principal.user.id,
                raw_champion_id=payload.champion_id,
                raw_subject_code=payload.subject_code,
                grade_band=payload.grade_band,
                curriculum=payload.curriculum,
            )
        except PvpServiceError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.post('/pvp/matchmake/cancel')
    def pvp_matchmake_cancel(
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        svc = PvpMatchService(db)
        return svc.cancel_queue(user_id=principal.user.id)

    @router.get('/pvp/matches/{match_id}')
    def pvp_get_match(
        match_id: str,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        svc = PvpMatchService(db)
        try:
            return svc.get_match_snapshot(match_id=match_id, user_id=principal.user.id)
        except PvpServiceError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.get('/pvp/matches/{match_id}/events')
    def pvp_get_match_events(
        match_id: str,
        after_sequence: int = Query(default=0, ge=0),
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> list[dict[str, Any]]:
        svc = PvpMatchService(db)
        try:
            return svc.get_match_events(
                match_id=match_id,
                user_id=principal.user.id,
                after_sequence=after_sequence,
            )
        except PvpServiceError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.post('/pvp/matches/{match_id}/rounds/{round_no}/submit')
    def pvp_submit_round(
        match_id: str,
        round_no: int,
        payload: PvpRoundSubmitRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        svc = PvpMatchService(db)
        try:
            return svc.submit_round_answer(
                match_id=match_id,
                round_no=round_no,
                user_id=principal.user.id,
                answer_text=payload.answer_text,
                reasoning_text=payload.reasoning_text,
            )
        except PvpServiceError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.post('/pvp/matches/{match_id}/rounds/{round_no}/action')
    def pvp_choose_action(
        match_id: str,
        round_no: int,
        payload: PvpRoundActionRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        svc = PvpMatchService(db)
        try:
            return svc.choose_round_action(
                match_id=match_id,
                round_no=round_no,
                user_id=principal.user.id,
                raw_action_type=payload.action_type,
            )
        except PvpServiceError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    # --- GÓI B: HỒ SƠ CÔNG KHAI, KẾT BẠN & PHÒNG HỌC MEET (T058) ---

    @router.get('/profiles/{user_id}')
    def get_public_profile(
        user_id: str,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        svc = CommunityService(db)
        try:
            return svc.get_public_profile(principal.user.id, user_id)
        except CommunityServiceError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.get('/users/search')
    def search_community_users(
        q: str = Query(default=''),
        grade_level: str | None = Query(default=None, alias='gradeLevel'),
        subject_code: str | None = Query(default=None, alias='subjectCode'),
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        svc = CommunityService(db)
        return {
            'users': svc.search_users(
                principal.user.id,
                query=q,
                grade_level=grade_level,
                subject_code=subject_code,
            )
        }

    @router.post('/friends/request', status_code=status.HTTP_201_CREATED)
    def send_friend_request(
        payload: FriendRequestCreate,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        svc = CommunityService(db)
        try:
            return svc.send_friend_request(
                principal.user.id,
                payload.receiver_user_id,
                message_vi=payload.message_vi,
            )
        except CommunityServiceError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.get('/friends/requests')
    def list_friend_requests(
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        svc = CommunityService(db)
        return svc.list_friend_requests(principal.user.id)

    @router.post('/friends/requests/{request_id}/respond')
    def respond_friend_request(
        request_id: str,
        payload: FriendRespondRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        svc = CommunityService(db)
        try:
            return svc.respond_friend_request(
                principal.user.id,
                request_id,
                payload.decision,
            )
        except CommunityServiceError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.get('/friends')
    def list_friends(
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        svc = CommunityService(db)
        return {'friends': svc.list_friends(principal.user.id)}

    @router.post('/users/block')
    def block_community_user(
        payload: UserBlockRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        svc = CommunityService(db)
        try:
            return svc.block_user(
                principal.user.id,
                payload.blocked_user_id,
                reason=payload.reason,
            )
        except CommunityServiceError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.get('/study-rooms/public')
    def list_public_study_rooms(
        grade_level: str | None = Query(default=None, alias='gradeLevel'),
        subject_code: str | None = Query(default=None, alias='subjectCode'),
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        svc = CommunityService(db)
        return {
            'rooms': svc.list_public_rooms(
                principal.user.id,
                grade_level=grade_level,
                subject_code=subject_code,
            )
        }

    @router.post('/study-rooms', status_code=status.HTTP_201_CREATED)
    def create_study_room(
        payload: StudyRoomCreateRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        svc = CommunityService(db)
        return svc.create_room(
            principal.user,
            title=payload.title,
            subject_code=payload.subject_code,
            grade_band=payload.grade_band,
            target_level=payload.target_level,
            visibility=payload.visibility,
            max_members=payload.max_members,
            ai_companion_enabled=payload.ai_companion_enabled,
            ttl_minutes=payload.ttl_minutes,
        )

    @router.post('/study-rooms/invites/redeem')
    def redeem_study_room_invite(
        payload: StudyRoomInviteRedeemRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        svc = CommunityService(db)
        try:
            return svc.redeem_room_invite(
                principal.user.id,
                payload.invite_token,
                status_note=payload.status_note,
            )
        except CommunityServiceError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.get('/study-rooms/{room_id}')
    def get_study_room(
        room_id: str,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        svc = CommunityService(db)
        try:
            return svc.get_room_detail(principal.user.id, room_id)
        except CommunityServiceError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.post('/study-rooms/{room_id}/join')
    def join_study_room(
        room_id: str,
        payload: StudyRoomJoinRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        svc = CommunityService(db)
        try:
            return svc.join_room(
                principal.user.id,
                room_id,
                room_code=payload.room_code,
                invite_token=payload.invite_token,
                mic_enabled=payload.mic_enabled,
                cam_enabled=payload.cam_enabled,
                status_note=payload.status_note,
            )
        except CommunityServiceError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.post('/study-rooms/{room_id}/heartbeat')
    def heartbeat_study_room(
        room_id: str,
        payload: StudyRoomHeartbeatRequest | None = Body(default=None),
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        svc = CommunityService(db)
        try:
            return svc.heartbeat_room(
                principal.user.id,
                room_id,
                status_note=payload.status_note if payload else None,
            )
        except CommunityServiceError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.post('/study-rooms/{room_id}/close')
    def close_study_room(
        room_id: str,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        svc = CommunityService(db)
        try:
            return svc.close_room(principal.user.id, room_id)
        except CommunityServiceError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.post(
        '/study-rooms/{room_id}/invites', status_code=status.HTTP_201_CREATED
    )
    def create_study_room_invite(
        room_id: str,
        payload: StudyRoomInviteCreateRequest | None = Body(default=None),
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        svc = CommunityService(db)
        try:
            return svc.create_room_invite(
                principal.user.id,
                room_id,
                ttl_minutes=payload.ttl_minutes if payload else 30,
                max_uses=payload.max_uses if payload else 8,
            )
        except CommunityServiceError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.post('/study-rooms/{room_id}/invites/{invite_id}/revoke')
    def revoke_study_room_invite(
        room_id: str,
        invite_id: str,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        svc = CommunityService(db)
        try:
            return svc.revoke_room_invite(principal.user.id, room_id, invite_id)
        except CommunityServiceError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.patch('/study-rooms/{room_id}/settings')
    def patch_study_room_settings(
        room_id: str,
        payload: StudyRoomSettingsPatchRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        try:
            return CommunityService(db).update_room_settings(
                principal.user.id, room_id, **payload.model_dump(exclude_unset=True))
        except CommunityServiceError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.patch('/study-rooms/{room_id}/media')
    def patch_study_room_media(
        room_id: str,
        payload: StudyRoomMediaPatchRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        svc = CommunityService(db)
        try:
            return svc.update_room_media(
                principal.user.id,
                room_id,
                mic_enabled=payload.mic_enabled,
                cam_enabled=payload.cam_enabled,
                ai_companion_enabled=payload.ai_companion_enabled,
                status_note=payload.status_note,
            )
        except CommunityServiceError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.post('/study-rooms/{room_id}/leave')
    def leave_study_room(
        room_id: str,
        payload: StudyRoomLeaveRequest | None = Body(default=None),
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        svc = CommunityService(db)
        try:
            return svc.leave_room(
                principal.user.id,
                room_id,
                transfer_host=payload.transfer_host if payload else False,
            )
        except CommunityServiceError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.delete('/study-rooms/{room_id}/members/{member_user_id}')
    def remove_study_room_member(
        room_id: str,
        member_user_id: str,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        try:
            return CommunityService(db).remove_room_member(
                principal.user.id, room_id, member_user_id
            )
        except CommunityServiceError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.delete('/study-rooms/{room_id}', status_code=status.HTTP_204_NO_CONTENT)
    def delete_study_room(
        room_id: str,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> Response:
        try:
            CommunityService(db).delete_room(principal.user.id, room_id)
            return Response(status_code=status.HTTP_204_NO_CONTENT)
        except CommunityServiceError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.post('/study-rooms/ai-match')
    def ai_match_study_groups(
        payload: StudyAiMatchRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        svc = CommunityService(db)
        return svc.ai_match_rooms_and_peers(
            principal.user,
            subject_code=payload.subject_code,
            grade_band=payload.grade_band,
            target_level=payload.target_level,
        )

    @router.get('/commitment-groups/me')
    def get_commitment_group_hub(
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        return CommitmentGroupService(db).hub(principal.user.id)

    @router.post('/commitment-groups', status_code=status.HTTP_201_CREATED)
    def create_commitment_group(
        payload: CommitmentGroupCreateRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
        idempotency_key: str | None = Header(default=None, alias='Idempotency-Key'),
    ) -> dict[str, Any]:
        raw_body = payload.model_dump(by_alias=True)
        route_key = 'POST:/v1/commitment-groups'
        cached = lookup_idempotency(
            db, user_id=principal.user.id, route=route_key,
            key=idempotency_key, payload=raw_body,
        )
        if cached is not None:
            return cached
        try:
            response_json = CommitmentGroupService(db).create_group(
                principal.user, name=payload.name, pet_name=payload.pet_name
            )
            save_idempotency(
                db, user_id=principal.user.id, route=route_key,
                key=idempotency_key, payload=raw_body,
                response_json=response_json, status_code=201,
            )
            db.commit()
            return response_json
        except CommitmentGroupError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.post('/commitment-groups/{group_id}/invites', status_code=status.HTTP_201_CREATED)
    def invite_commitment_group_friend(
        group_id: str,
        payload: CommitmentGroupInviteRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        try:
            return CommitmentGroupService(db).invite(
                principal.user.id, group_id, payload.recipient_user_id
            )
        except CommitmentGroupError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.post('/commitment-group-invites/{invite_id}/respond')
    def respond_commitment_group_invite(
        invite_id: str,
        payload: CommitmentGroupDecisionRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        try:
            return CommitmentGroupService(db).respond_invite(
                principal.user.id, invite_id, payload.decision
            )
        except CommitmentGroupError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.post('/commitment-group-join-requests', status_code=status.HTTP_201_CREATED)
    def request_commitment_group_join(
        payload: CommitmentGroupJoinRequestCreate,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        try:
            return CommitmentGroupService(db).request_join(
                principal.user.id, payload.group_code
            )
        except CommitmentGroupError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.post('/commitment-groups/{group_id}/join-requests/{request_id}/respond')
    def respond_commitment_group_join_request(
        group_id: str,
        request_id: str,
        payload: CommitmentGroupDecisionRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        try:
            return CommitmentGroupService(db).respond_join_request(
                principal.user.id, group_id, request_id, payload.decision
            )
        except CommitmentGroupError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.delete('/commitment-groups/{group_id}/members/{member_user_id}')
    def remove_commitment_group_member(
        group_id: str,
        member_user_id: str,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        try:
            return CommitmentGroupService(db).remove_member(
                principal.user.id, group_id, member_user_id
            )
        except CommitmentGroupError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.post('/commitment-groups/{group_id}/leave')
    def leave_commitment_group(
        group_id: str,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        try:
            return CommitmentGroupService(db).leave(principal.user.id, group_id)
        except CommitmentGroupError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.delete('/commitment-groups/{group_id}', status_code=status.HTTP_204_NO_CONTENT)
    def delete_commitment_group(
        group_id: str,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> Response:
        try:
            CommitmentGroupService(db).delete_group(principal.user.id, group_id)
            return Response(status_code=status.HTTP_204_NO_CONTENT)
        except CommitmentGroupError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.post('/commitment-groups/{group_id}/primary')
    def set_primary_commitment_group(
        group_id: str,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        try:
            return CommitmentGroupService(db).set_primary(principal.user.id, group_id)
        except CommitmentGroupError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.post('/commitment-groups/{group_id}/busy-today')
    def report_commitment_busy_today(
        group_id: str,
        payload: CommitmentBusyDayRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        try:
            res = CommitmentGroupService(db).report_busy_today(
                principal.user.id,
                group_id,
                reason=payload.reason,
                local_date=payload.local_date,
            )
            db.commit()
            return res
        except CommitmentGroupError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.post('/commitment-groups/{group_id}/schedules', status_code=status.HTTP_201_CREATED)
    def create_commitment_group_schedule(
        group_id: str,
        payload: CommitmentGroupScheduleCreateRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
        settings: Settings = Depends(get_settings),
    ) -> dict[str, Any]:
        try:
            res = CommitmentGroupService(db).create_schedule(
                principal.user,
                group_id,
                local_time=payload.local_time,
                weekdays=payload.weekdays,
                subject_code=payload.subject_code,
                label=payload.label,
                stake_coins=payload.stake_coins,
            )
            members = list(
                db.scalars(
                    select(CommitmentGroupMember.user_id).where(
                        CommitmentGroupMember.group_id == group_id,
                        CommitmentGroupMember.status == 'active',
                        CommitmentGroupMember.user_id != principal.user.id,
                    )
                )
            )
            for mid in members:
                send_web_push_to_user(
                    db,
                    settings,
                    user_id=mid,
                    title='Lịch hẹn học nhóm mới',
                    body=f'{principal.user.alias} vừa hẹn học lúc {payload.local_time}. Vào nhận kèo nhé!',
                    url='/',
                    tag=f'cg-sched-{group_id}',
                )
            return res
        except CommitmentGroupError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.post('/commitment-group-schedules/{schedule_id}/accept')
    def accept_commitment_group_schedule(
        schedule_id: str,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        try:
            return CommitmentGroupService(db).accept_schedule(principal.user, schedule_id)
        except CommitmentGroupError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.post('/commitment-groups/{group_id}/bounties', status_code=status.HTTP_201_CREATED)
    def create_commitment_group_bounty(
        group_id: str,
        payload: CommitmentGroupBountyCreateRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        try:
            return CommitmentGroupService(db).create_bounty(
                principal.user,
                group_id,
                subject_code=payload.subject_code,
                topic_label_vi=payload.topic_label_vi,
                question_id=payload.question_id,
                prompt_excerpt=payload.prompt_excerpt,
                options=payload.options,
                correct_index=payload.correct_index,
                short_answer_canonical=payload.short_answer_canonical,
            )
        except CommitmentGroupError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.post('/commitment-groups/{group_id}/bounties/{bounty_id}/rescue')
    def rescue_commitment_group_bounty(
        group_id: str,
        bounty_id: str,
        payload: CommitmentGroupBountyRescueRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
        settings: Settings = Depends(get_settings),
    ) -> dict[str, Any]:
        try:
            bounty = db.get(GroupMistakeBounty, bounty_id)
            res = CommitmentGroupService(db).rescue_bounty(
                principal.user,
                group_id,
                bounty_id,
                chosen_option_index=payload.chosen_option_index,
                true_false_choices=payload.true_false_choices,
                short_answer_text=payload.short_answer_text,
                explanation_vi=payload.explanation_vi,
            )
            if bounty and bounty.author_user_id != principal.user.id and res.get('correct'):
                send_web_push_to_user(
                    db,
                    settings,
                    user_id=bounty.author_user_id,
                    title='Câu hỏi của bạn đã được cứu!',
                    body=f'{principal.user.alias} vừa giải giúp bạn câu {bounty.subject_code}.',
                    url='/',
                    tag=f'bounty-{bounty_id}',
                )
            return res
        except CommitmentGroupError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.get('/profile/showcase')
    def get_profile_showcase(
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        return build_profile_showcase(db, principal.user)

    @router.get('/leaderboard/weekly')
    def get_weekly_subject_leaderboard(
        subject: str = Query(default='TOAN'),
        limit: int = Query(default=20, ge=1, le=50),
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        return build_weekly_subject_leaderboard(
            db,
            viewer=principal.user,
            subject_code=subject,
            limit=limit,
        )

    @router.get('/pvp/suggested-rivals')
    def get_suggested_rivals(
        subject: str = Query(default='TOAN'),
        limit: int = Query(default=5, ge=1, le=20),
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        data = build_matched_rival_suggestions(
            db,
            viewer=principal.user,
            subject_code=subject,
            limit=limit,
        )
        return {'success': True, 'data': data, **data}

    @router.get('/cafe/npcs')
    def list_cafe_npcs(
        principal: AuthenticatedPrincipal = Depends(get_current_user),
    ) -> dict[str, Any]:
        _ = principal
        return {
            'npcs': [npc.to_public_dict() for npc in CAFE_NPC_CATALOG],
        }

    @router.post('/cafe/npc/ask')
    async def ask_cafe_npc_endpoint(
        payload: CafeNpcAskRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        settings: Settings = Depends(get_settings),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        npc = get_cafe_npc(payload.npc_id)
        if npc is None:
            raise _api_error(
                404,
                'CAFE_NPC_NOT_FOUND',
                f'Không tìm thấy NPC Quán Cafe "{payload.npc_id}".',
            )
        gemini = _get_gemini(settings)
        grade_level = (payload.grade_level or principal.user.grade_band or 'Lớp 11').strip()
        clipped_turns = [t.model_dump(by_alias=True) for t in payload.recent_turns[-3:]]

        # Tự động kết hợp ngữ cảnh chiến đấu / chuỗi học từ server + client gửi lên
        server_mem = RPG_BATTLE_HUB.get_user_persona_memory(principal.user.id)
        db_streak = compute_user_streak_days(db, principal.user, datetime.now(timezone.utc).date())
        merged_ctx_dict: dict[str, Any] = {
            **server_mem,
            'studyStreakDays': db_streak,
        }
        if payload.player_context is not None:
            client_ctx = payload.player_context.model_dump(by_alias=True)
            for k, v in client_ctx.items():
                if v not in (None, 0, '') or k not in merged_ctx_dict:
                    merged_ctx_dict[k] = v
        persona_ctx = PlayerPersonaContext.from_dict(merged_ctx_dict)
        ctx_meta = build_contextual_opening_line(npc.npc_id, persona_ctx)
        npc_subj = payload.subject_code or npc.subject_code or 'TOAN'
        npc_backup_payload = {
            'npcId': npc.npc_id,
            'subjectCode': npc_subj,
            'gradeLevel': grade_level,
            'questionText': payload.question_text,
            'recentTurns': clipped_turns,
            'includeAudio': False,
        }
        npc_quota_snap: dict[str, Any] | None = None
        if payload.question_text.strip():
            allowed, npc_quota_snap, npc_backup = check_and_consume_ai_quota(
                db,
                user_id=principal.user.id,
                settings=settings,
                task_type='cafe_npc_ask',
                subject_code=npc_subj,
                title_vi=f'Hỏi {npc.name}: {payload.question_text[:60]}',
                payload=npc_backup_payload,
                client_backup_id=f'npc_{npc.npc_id}_{hash(payload.question_text) & 0xFFFFFFFF}',
            )
            if not allowed and npc_backup is not None:
                raise _api_error(
                    429,
                    'AI_QUOTA_BACKED_UP',
                    npc_quota_snap['statusLabelVi'],
                    retryable=True,
                    details={
                        'backup': serialize_work_backup(npc_backup),
                        'quotaStatus': npc_quota_snap,
                    },
                )

        try:
            result = await gemini.ask_cafe_npc(
                npc=npc,
                grade_level=grade_level,
                subject_code=payload.subject_code,
                question_text=payload.question_text,
                recent_turns=clipped_turns,
                image_base64=payload.image_base64,
                player_context=persona_ctx,
            )
        except GeminiServiceError as exc:
            if exc.code == 'RATE_LIMITED' or exc.status_code == 429:
                snap2, backup2 = mark_upstream_quota_exhausted(
                    db,
                    user_id=principal.user.id,
                    settings=settings,
                    retry_after_seconds=exc.retry_after_seconds,
                    task_type='cafe_npc_ask',
                    subject_code=npc_subj,
                    title_vi=f'Hỏi {npc.name}: {payload.question_text[:60]}',
                    payload=npc_backup_payload,
                    client_backup_id=f'npc_{npc.npc_id}_{hash(payload.question_text) & 0xFFFFFFFF}',
                )
                raise _api_error(
                    429,
                    'AI_QUOTA_BACKED_UP',
                    snap2['statusLabelVi'],
                    retryable=True,
                    details={
                        'backup': serialize_work_backup(backup2),
                        'quotaStatus': snap2,
                    },
                )
            raise _api_error(exc.status_code, exc.code, exc.message_vi, retryable=exc.retryable)

        # Ghi nhận tín hiệu chủ đề vừa hỏi NPC vào hồ sơ môn để Bộ đề chuyển kiểm tra lại
        if payload.question_text.strip():
            try:
                npc_store = FirestoreBankStore(db, settings=settings)
                record_npc_question_signal(
                    npc_store,
                    db,
                    user_id=principal.user.id,
                    subject_code=result.subject_code or payload.subject_code or npc.subject_code or 'TOAN',
                    grade_level=grade_level,
                    question_text=payload.question_text,
                    npc_id=npc.npc_id,
                )
                db.commit()
            except Exception:
                db.rollback()

        voice_prof = resolve_npc_tts_voice(npc.npc_id, settings.gemini_tts_voice)
        tts_voice = str(voice_prof['voice'])
        vietsub_segments = build_vietsub_segments(
            result.reply_text_vi,
            result.vietsub_lines,
            speech_rate=float(npc.voice_rate or 1.0),
        )
        audio_wav_b64: str | None = None
        tts_model: str | None = None
        tts_status = 'fallback_text_only'

        if payload.include_audio and result.reply_text_vi.strip():
            auth_speech = synthesis_text_if_complete(result.reply_text_vi, max_chars=800)
            if settings.gemini_mock_mode or not settings.has_gemini_key:
                tts_status = 'mock_mode'
            elif auth_speech is None:
                tts_status = 'fallback_text_only'
            else:
                try:
                    raw_wav, tts_model, tts_voice = await synthesize_npc_reply(
                        gemini,
                        auth_speech,
                        npc_id=npc.npc_id,
                        speech_register=npc.speech_register,
                    )
                    audio_wav_b64 = base64.b64encode(raw_wav).decode('ascii')
                    tts_status = 'ok'
                except Exception:
                    audio_wav_b64 = None
                    tts_model = None
                    tts_status = 'fallback_text_only'

        return {
            'npcId': result.npc_id,
            'npcName': result.npc_name,
            'subjectCode': result.subject_code,
            'personaArchetype': ctx_meta['archetype'],
            'personaArchetypeLabelVi': ctx_meta['archetypeLabelVi'],
            'contextState': ctx_meta['contextState'],
            'replyTextVi': result.reply_text_vi,
            'replyVi': result.reply_text_vi,
            'vietsubLines': result.vietsub_lines,
            'vietsubSegments': vietsub_segments,
            'followUpHintVi': result.follow_up_hint_vi,
            'expression': result.expression,
            'gesture': result.gesture,
            'voiceProfile': npc.to_public_dict()['voiceProfile'],
            'signatureChime': npc.signature_chime,
            'audioWavBase64': audio_wav_b64,
            'ttsModel': tts_model,
            'ttsVoice': tts_voice,
            'ttsStatus': tts_status,
            'modelVersion': result.model_version,
            'isFallback': result.is_fallback,
            'aiQuota': npc_quota_snap,
        }

    @router.post('/cafe/npc/ask-guest')
    async def ask_cafe_npc_guest_endpoint(
        payload: CafeNpcAskRequest,
        request: Request,
        settings: Settings = Depends(get_settings),
    ) -> dict[str, Any]:
        npc = get_cafe_npc(payload.npc_id)
        if npc is None:
            raise _api_error(
                404,
                'CAFE_NPC_NOT_FOUND',
                f'Không tìm thấy NPC Quán Cafe "{payload.npc_id}".',
            )
        gemini = _get_gemini(settings)
        grade_level = (payload.grade_level or 'Lớp 12').strip()
        clipped_turns = [t.model_dump(by_alias=True) for t in payload.recent_turns[-3:]]
        ctx_dict = payload.player_context.model_dump(by_alias=True) if payload.player_context else {}
        persona_ctx = PlayerPersonaContext.from_dict(ctx_dict)
        ctx_meta = build_contextual_opening_line(npc.npc_id, persona_ctx)

        result = await gemini.ask_cafe_npc(
            npc=npc,
            grade_level=grade_level,
            subject_code=payload.subject_code,
            question_text=payload.question_text,
            recent_turns=clipped_turns,
            image_base64=payload.image_base64,
            player_context=persona_ctx,
        )

        voice_prof = resolve_npc_tts_voice(npc.npc_id, settings.gemini_tts_voice)
        tts_voice = str(voice_prof['voice'])
        vietsub_segments = build_vietsub_segments(
            result.reply_text_vi,
            result.vietsub_lines,
            speech_rate=float(npc.voice_rate or 1.0),
        )
        audio_wav_b64: str | None = None
        tts_model: str | None = None
        tts_status = 'fallback_text_only'

        if payload.include_audio and result.reply_text_vi.strip():
            guest_speech = synthesis_text_if_complete(result.reply_text_vi, max_chars=280)
            if settings.gemini_mock_mode or not settings.has_gemini_key:
                tts_status = 'mock_mode'
            elif guest_speech is None:
                # Keep the complete text and let the client speak it locally.
                tts_status = 'fallback_text_only'
            elif not _allow_guest_tts(request):
                tts_status = 'fallback_text_only'
            else:
                try:
                    raw_wav, tts_model, tts_voice = await synthesize_npc_reply(
                        gemini,
                        guest_speech,
                        npc_id=npc.npc_id,
                        speech_register=npc.speech_register,
                    )
                    audio_wav_b64 = base64.b64encode(raw_wav).decode('ascii')
                    tts_status = 'ok'
                except Exception:
                    audio_wav_b64 = None
                    tts_model = None
                    tts_status = 'fallback_text_only'

        return {
            'npcId': result.npc_id,
            'npcName': result.npc_name,
            'subjectCode': result.subject_code,
            'personaArchetype': ctx_meta['archetype'],
            'personaArchetypeLabelVi': ctx_meta['archetypeLabelVi'],
            'contextState': ctx_meta['contextState'],
            'replyTextVi': result.reply_text_vi,
            'replyVi': result.reply_text_vi,
            'vietsubLines': result.vietsub_lines,
            'vietsubSegments': vietsub_segments,
            'followUpHintVi': result.follow_up_hint_vi,
            'expression': result.expression,
            'gesture': result.gesture,
            'voiceProfile': npc.to_public_dict()['voiceProfile'],
            'signatureChime': npc.signature_chime,
            'audioWavBase64': audio_wav_b64,
            'ttsModel': tts_model,
            'ttsVoice': tts_voice,
            'ttsStatus': tts_status,
            'modelVersion': result.model_version,
            'isFallback': result.is_fallback,
        }

    @router.post('/cafe/npc/persona-greeting')
    def post_cafe_npc_persona_greeting(
        payload: PersonaGreetingRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        server_mem = RPG_BATTLE_HUB.get_user_persona_memory(principal.user.id)
        merged: dict[str, Any] = {
            **server_mem,
            'studyStreakDays': compute_user_streak_days(db, principal.user, datetime.now(timezone.utc).date()),
        }
        if payload.player_context is not None:
            for k, v in payload.player_context.model_dump(by_alias=True).items():
                if v not in (None, 0, '') or k not in merged:
                    merged[k] = v
        ctx = PlayerPersonaContext.from_dict(merged)
        data = build_contextual_opening_line(payload.actor_id, ctx)
        return {'success': True, 'data': data, **data}

    @router.post('/cafe/npc/dynamic-lines')
    async def generate_cafe_npc_dynamic_lines_endpoint(
        payload: CafeNpcDynamicLinesRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        settings: Settings = Depends(get_settings),
    ) -> dict[str, Any]:
        npc = get_cafe_npc(payload.npc_id)
        if npc is None:
            raise _api_error(
                404,
                'CAFE_NPC_NOT_FOUND',
                f'Không tìm thấy NPC Quán Cafe "{payload.npc_id}".',
            )
        gemini = _get_gemini(settings)
        grade_level = (payload.grade_level or principal.user.grade_band or 'Lớp 11').strip()
        lines_by_scenario, model_version, is_fallback = (
            await gemini.generate_cafe_dynamic_lines(
                npc=npc,
                grade_level=grade_level,
                subject_code=payload.subject_code,
                scenarios=payload.scenarios,
            )
        )
        return {
            'npcId': npc.npc_id,
            'npcName': npc.name,
            'gradeLevel': grade_level,
            'subjectCode': payload.subject_code or npc.subject_code,
            'linesByScenario': lines_by_scenario,
            'modelVersion': model_version,
            'isFallback': is_fallback,
        }

    @router.get('/wallet')
    def get_shared_wallet(
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        wallet = get_or_create_wallet(db, principal.user.id)
        db.commit()
        return wallet_to_wire(db, wallet)

    @router.post('/wallet/earn')
    def post_wallet_earn(
        payload: WalletEarnRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
        idempotency_key: str | None = Header(default=None, alias='Idempotency-Key'),
    ) -> dict[str, Any]:
        idem = (
            idempotency_key
            or payload.idempotency_key
            or f'earn:{payload.source_type}:{payload.source_id}'
        ).strip()[:96]
        try:
            wallet, earned = earn_wallet_reward(
                db,
                user_id=principal.user.id,
                source_type=payload.source_type,
                source_id=payload.source_id,
                duration_minutes=payload.duration_minutes,
                idempotency_key=idem,
            )
            db.commit()
        except WalletDomainError as err:
            db.rollback()
            raise _api_error(err.status_code, err.code, err.message_vi)
        return {
            'earnedCoins': earned,
            'wallet': wallet_to_wire(db, wallet),
        }

    @router.post('/wallet/buy-item')
    def post_wallet_buy_item(
        payload: WalletBuyItemRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
        idempotency_key: str | None = Header(default=None, alias='Idempotency-Key'),
    ) -> dict[str, Any]:
        idem = (
            idempotency_key
            or payload.idempotency_key
            or f'buy:{payload.item_type}:{uuid.uuid4().hex[:12]}'
        ).strip()[:96]
        try:
            wallet = buy_wallet_item(
                db,
                user_id=principal.user.id,
                item_type=payload.item_type,
                pay_with=payload.pay_with,
                cost_override=payload.cost_override,
                item_name=payload.item_name,
                idempotency_key=idem,
            )
            db.commit()
        except WalletDomainError as err:
            db.rollback()
            raise _api_error(err.status_code, err.code, err.message_vi)
        return {
            'wallet': wallet_to_wire(db, wallet),
        }

    @router.post('/wallet/use-break-ticket')
    def post_wallet_use_break_ticket(
        payload: WalletUseBreakTicketRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
        idempotency_key: str | None = Header(default=None, alias='Idempotency-Key'),
    ) -> dict[str, Any]:
        idem = (
            idempotency_key
            or payload.idempotency_key
            or f'use_break:{payload.session_id or uuid.uuid4().hex[:12]}'
        ).strip()[:96]
        try:
            wallet = consume_break_ticket_or_coins_for_alarm(
                db,
                user_id=principal.user.id,
                session_id=payload.session_id,
                use_coins_directly=payload.use_coins_directly,
                idempotency_key=idem,
            )
            db.commit()
        except WalletDomainError as err:
            db.rollback()
            raise _api_error(err.status_code, err.code, err.message_vi)
        return {
            'wallet': wallet_to_wire(db, wallet),
        }

    cafe_world_hub = CafeWorldHub()

    @router.get('/cafe/channels')
    def get_cafe_world_channels(
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        friend_rows = list(
            db.scalars(
                select(Friendship).where(
                    (Friendship.user_a_id == principal.user.id)
                    | (Friendship.user_b_id == principal.user.id)
                )
            )
        )
        friend_ids: set[str] = set()
        for row in friend_rows:
            other_id = (
                row.user_b_id
                if row.user_a_id == principal.user.id
                else row.user_a_id
            )
            friend_ids.add(other_id)
        return cafe_world_hub.list_channels_snapshot(friend_ids)

    @router.post('/cafe/channels/join')
    async def post_join_cafe_channel(
        payload: CafeChannelJoinRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
    ) -> dict[str, Any]:
        return await cafe_world_hub.reserve_or_join_channel(
            requested_channel_id=payload.channel_id,
            peer_id=payload.peer_id,
            user_id=principal.user.id,
            alias=payload.alias or principal.user.display_name or 'Học sinh',
            hero_id=payload.hero_id,
            grade_level=payload.grade_level or principal.user.grade_band or 'Lớp 12',
            preferred_zone=payload.preferred_zone,
        )

    @router.post('/cafe/rooms/{channel_id}/clear-cache')
    async def post_clear_cafe_room_cache(
        channel_id: str,
        peer_id: str = Query(default=''),
        principal: AuthenticatedPrincipal = Depends(get_current_user),
    ) -> dict[str, Any]:
        _ = principal
        return await cafe_world_hub.clear_room_cache(
            channel_id,
            requester_peer_id=peer_id.strip()[:48] or None,
        )

    @router.websocket('/cafe/ws/{channel_id}')
    async def cafe_world_channel_websocket(
        websocket: WebSocket,
        channel_id: str,
        peer_id: str = Query(default=''),
        alias: str = Query(default='Học sinh'),
        hero_id: str = Query(default='an-nhien'),
        grade: str = Query(default='Lớp 12'),
        user_id: str = Query(default=''),
        zone: str = Query(default=''),
        token: str = Query(default=''),
        settings: Settings = Depends(get_settings),
    ) -> None:
        raw_tok = token.strip()
        if not raw_tok:
            auth_header = (websocket.headers.get('authorization') or '').strip()
            if auth_header.startswith('Bearer '):
                raw_tok = auth_header[len('Bearer '):].strip()
        try:
            verified_uid = verify_bearer_token(
                f'Bearer {raw_tok}' if raw_tok else None,
                settings,
            )
        except HTTPException:
            await websocket.close(code=4401)
            return

        await websocket.accept()
        clean_peer = (peer_id or f'peer_{uuid.uuid4().hex[:10]}').strip()[:48]
        shard, session = await cafe_world_hub.attach_websocket(
            channel_id=channel_id,
            peer_id=clean_peer,
            user_id=verified_uid[:36],
            alias=alias,
            hero_id=hero_id,
            grade_level=grade,
            websocket=websocket,
            initial_zone=zone,
        )
        try:
            while True:
                data = await websocket.receive_json()
                if isinstance(data, dict):
                    await cafe_world_hub.handle_client_packet(shard, session, data)
        except WebSocketDisconnect:
            pass
        except Exception:
            pass
        finally:
            await cafe_world_hub.detach_websocket(shard, clean_peer)

    @router.post('/learning/record-attempt')
    def post_learning_record_attempt(
        payload: LearningAttemptRecordRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        clean_subj = normalize_subject_code(payload.subject_code)
        now_dt = datetime.now(timezone.utc)

        tp = db.scalar(
            select(TopicProgress).where(
                TopicProgress.user_id == principal.user.id,
                TopicProgress.topic_id == payload.topic_id,
            )
        )
        if tp is None:
            tp = TopicProgress(
                user_id=principal.user.id,
                topic_id=payload.topic_id,
                subject_code=clean_subj,
                attempts=0,
                correct=0,
            )
            db.add(tp)
        tp.attempts += 1
        if payload.is_correct:
            tp.correct += 1
            tp.next_review_at = now_dt + timedelta(days=3)
        else:
            tp.next_review_at = now_dt + timedelta(hours=12)

        mem = db.scalar(
            select(SubjectMemory).where(
                SubjectMemory.user_id == principal.user.id,
                SubjectMemory.subject_code == clean_subj,
            )
        )
        if mem is None:
            mem = SubjectMemory(
                user_id=principal.user.id,
                subject_code=clean_subj,
                grade_level=payload.grade_band or principal.user.grade_band or 'Lớp 12',
                current_topic=payload.topic_title_vi or payload.topic_id,
                attempts_count=0,
                correct_count=0,
                mastery_score=50,
            )
            db.add(mem)
        mem.attempts_count += 1
        if payload.is_correct:
            mem.correct_count += 1
            mem.mastery_score = min(100, mem.mastery_score + 6)
        else:
            mem.mastery_score = max(10, mem.mastery_score - 4)
        if payload.topic_title_vi.strip():
            mem.current_topic = payload.topic_title_vi.strip()[:160]
        mem.last_practiced_at = now_dt

        # Đồng bộ vòng lặp đào thải câu dễ (T136 quality_feedback_loop) nếu câu thuộc generated_questions
        bank_store = FirestoreBankStore(db, settings=get_settings())
        q_feedback = record_question_attempt(
            bank_store,
            question_id=payload.question_id,
            is_correct=payload.is_correct,
        )
        if payload.focus_minutes_delta and payload.focus_minutes_delta >= 1:
            CommitmentGroupService(db).record_study_care(
                principal.user.id,
                f'learn_{payload.question_id}_{now_dt.strftime("%Y%m%d")}',
                at=now_dt,
            )

        db.commit()
        return {
            'topicId': tp.topic_id,
            'subjectCode': clean_subj,
            'attempts': tp.attempts,
            'correct': tp.correct,
            'accuracyPercent': round((tp.correct * 100) / max(1, tp.attempts)),
            'masteryScore': mem.mastery_score,
            'dueForReview': not payload.is_correct,
            'questionQualityStatus': q_feedback.get('status') if q_feedback else None,
        }

    @router.get('/learning/summary')
    def get_learning_summary(
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        now_dt = datetime.now(timezone.utc)
        topics = list(
            db.scalars(
                select(TopicProgress)
                .where(TopicProgress.user_id == principal.user.id)
                .order_by(TopicProgress.updated_at.desc())
            )
        )
        memories = list(
            db.scalars(
                select(SubjectMemory).where(SubjectMemory.user_id == principal.user.id)
            )
        )
        total_attempts = sum(t.attempts for t in topics)
        total_correct = sum(t.correct for t in topics)
        def _as_utc(dt: datetime) -> datetime:
            return dt.replace(tzinfo=timezone.utc) if dt.tzinfo is None else dt

        due_count = sum(
            1
            for t in topics
            if t.next_review_at is not None
            and _as_utc(t.next_review_at) <= now_dt + timedelta(hours=13)
            and t.correct < t.attempts
        )
        return {
            'totalPracticed': total_attempts,
            'totalCorrect': total_correct,
            'accuracyPercent': round((total_correct * 100) / max(1, total_attempts)) if total_attempts > 0 else 0,
            'dueReviewCount': due_count,
            'subjects': [
                {
                    'subjectCode': m.subject_code,
                    'gradeLevel': m.grade_level,
                    'currentTopic': m.current_topic,
                    'masteryScore': m.mastery_score,
                    'attemptsCount': m.attempts_count,
                    'correctCount': m.correct_count,
                }
                for m in memories
            ],
            'topics': [
                {
                    'topicId': t.topic_id,
                    'subjectCode': t.subject_code,
                    'attempts': t.attempts,
                    'correct': t.correct,
                    'accuracyPercent': round((t.correct * 100) / max(1, t.attempts)),
                    'statusVi': 'Đã nắm vững' if (t.correct >= 2 and (t.correct * 100) / max(1, t.attempts) >= 75) else ('Đang tiến bộ' if t.correct >= 1 else 'Cần ôn lại'),
                }
                for t in topics
            ],
        }

    @router.post('/learning/morning-deck/prepare')
    async def post_prepare_morning_deck(
        payload: MorningDeckPrepareRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        settings: Settings = Depends(get_settings),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        try:
            target_dt = (
                datetime.strptime(payload.target_date.strip(), '%Y-%m-%d').date()
                if payload.target_date.strip()
                else datetime.now(timezone.utc).date()
            )
        except ValueError:
            target_dt = datetime.now(timezone.utc).date()
        return await prepare_or_get_daily_morning_deck(
            db,
            user=principal.user,
            settings=settings,
            target_date=target_dt,
            subject_code=payload.subject_code,
            grade_level=payload.grade_level or principal.user.grade_band or 'Lớp 12',
            deck_size=payload.deck_size,
        )

    @router.get('/learning/morning-deck')
    async def get_daily_morning_deck(
        date: str = Query(default=''),
        subject: str = Query(default='TOAN'),
        grade: str = Query(default=''),
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        settings: Settings = Depends(get_settings),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        try:
            target_dt = (
                datetime.strptime(date.strip(), '%Y-%m-%d').date()
                if date.strip()
                else datetime.now(timezone.utc).date()
            )
        except ValueError:
            target_dt = datetime.now(timezone.utc).date()
        return await prepare_or_get_daily_morning_deck(
            db,
            user=principal.user,
            settings=settings,
            target_date=target_dt,
            subject_code=subject,
            grade_level=grade or principal.user.grade_band or 'Lớp 12',
            deck_size=4,
        )

    def _sanitize_generated_question_for_client(
        q_doc: dict[str, Any],
        *,
        include_solution: bool,
    ) -> dict[str, Any]:
        q_clean = sanitize_student_question_doc(q_doc)
        if str(q_clean.get('questionFormat') or 'MULTIPLE_CHOICE').upper() == 'MULTIPLE_CHOICE':
            valid_options, _ = validate_displayed_mcq_options(q_clean.get('options'))
            if not valid_options:
                raise _api_error(422, 'AMBIGUOUS_OPTIONS', 'Câu hỏi chưa phù hợp. Vui lòng thử câu khác.')
        out = {
            'questionId': q_clean.get('questionId'),
            'examYear': q_clean.get('examYear'),
            'subject': q_clean.get('subject'),
            'subjectLabelVi': q_clean.get('subjectLabelVi'),
            'groupCode': q_clean.get('groupCode'),
            'grade': q_clean.get('grade'),
            'topic': q_clean.get('topic'),
            'topicTitleVi': q_clean.get('topicTitleVi'),
            'pacingState': q_clean.get('pacingState'),
            'scopeBadgeVi': q_clean.get('scopeBadgeVi', ''),
            'examPart': q_clean.get('examPart'),
            'examPartLabelVi': q_clean.get('examPartLabelVi'),
            'questionFormat': q_clean.get('questionFormat'),
            'diagramSpec': q_clean.get('diagramSpec'),
            'contextPassageVi': q_clean.get('contextPassageVi', ''),
            'stem': q_clean.get('stem', ''),
            'options': q_clean.get('options', []),
            'statements': [
                {
                    'key': s.get('key'),
                    'textVi': s.get('textVi'),
                    **(
                        {
                            'isTrue': s.get('isTrue'),
                            'explanationVi': s.get('explanationVi', ''),
                        }
                        if include_solution
                        else {}
                    ),
                }
                for s in (q_clean.get('statements') or [])
            ],
            'shortAnswerRule': {
                'maxChars': (q_clean.get('shortAnswer') or {}).get('maxChars', 4),
                'roundingRuleVi': (q_clean.get('shortAnswer') or {}).get(
                    'roundingRuleVi', ''
                ),
            },
            'sourceLabelVi': '',
            'status': q_clean.get('status', 'ACTIVE'),
        }
        if include_solution:
            out['correctIndex'] = q_clean.get('correctIndex', 0)
            out['optionDiagnosticsVi'] = q_clean.get('optionDiagnosticsVi', [])
            out['shortAnswer'] = q_clean.get('shortAnswer', {})
            out['solution'] = q_clean.get('solution', {})
        return out

    @router.get('/exams/corpus-insights')
    def get_exams_corpus_insights(
        subject: str = Query(default='TOAN'),
        grade: str = Query(default=''),
        settings: Settings = Depends(get_settings),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        store = FirestoreBankStore(db, settings=settings)
        insights = get_subject_corpus_insights(
            store,
            subject_code=subject,
            grade_level=grade or None,
        )
        return {'success': True, 'data': insights, **insights}

    @router.get('/learning/subject-profile')
    def get_learning_subject_profile(
        subject: str = Query(default='TOAN'),
        grade: str = Query(default=''),
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        settings: Settings = Depends(get_settings),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        store = FirestoreBankStore(db, settings=settings)
        profile = synthesize_subject_learning_profile(
            store,
            db,
            user_id=principal.user.id,
            subject_code=subject,
            grade_level=grade or principal.user.grade_band or 'Lớp 12',
        )
        return {'success': True, 'data': profile, **profile}

    @router.get('/exams/curriculum-pacing')
    def get_exams_curriculum_pacing(
        subject: str = Query(default='TOAN'),
        grade: str = Query(default='Lớp 12'),
        topic: str = Query(default=''),
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        settings: Settings = Depends(get_settings),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        store = FirestoreBankStore(db, settings=settings)
        resolved = resolve_topic_pacing_and_difficulty(
            store,
            subject=subject,
            grade=grade or principal.user.grade_band or 'Lớp 12',
            topic=topic or None,
        )
        pacing_doc = store.get_document('curriculum_pacing', 'latest')
        blueprint_doc = store.get_document(
            'exam_blueprints', str(resolved['examYear'])
        )
        return {
            'success': True,
            'data': {
                'resolvedTopicPacing': resolved,
                'latestPacingDoc': pacing_doc,
                'examBlueprint': blueprint_doc,
            },
        }

    @router.post('/exams/generate')
    async def post_exams_generate_qd764(
        payload: ExamGenerateRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        settings: Settings = Depends(get_settings),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        store = FirestoreBankStore(db, settings=settings)
        clean_subj = canonical_subject_code(payload.subject_code)
        if clean_subj == 'TIENG_ANH' and (payload.question_count or 0) > 28:
            data = _create_reviewed_english_exam(
                db,
                owner_id=principal.user.id,
                grade=payload.grade_level,
                count=int(payload.question_count),
                timed=payload.timed_exam,
                pacing_scope=payload.pacing_scope,
                topic=payload.topic_id,
                exclude_refs=list(payload.exclude_question_ids),
            )
            return {'success': True, 'data': data, **data}
        exam_backup_payload = {
            'subjectCode': clean_subj,
            'gradeLevel': payload.grade_level or principal.user.grade_band or 'Lớp 12',
            'topicId': payload.topic_id or '',
            'questionCount': payload.question_count,
            'timedExam': payload.timed_exam,
            'pacingScope': payload.pacing_scope,
            'preferLiveGemini': payload.prefer_live_gemini,
        }
        allowed, exam_quota_snap, exam_backup = check_and_consume_ai_quota(
            db,
            user_id=principal.user.id,
            settings=settings,
            task_type='exam_generate',
            subject_code=clean_subj,
            title_vi=f'Tạo bộ đề {payload.question_count} câu ({clean_subj})',
            payload=exam_backup_payload,
            client_backup_id=f'examgen_{clean_subj}_{payload.question_count}_{payload.pacing_scope}',
        )
        if not allowed and exam_backup is not None and payload.prefer_live_gemini is not False:
            raise _api_error(
                429,
                'AI_QUOTA_BACKED_UP',
                exam_quota_snap['statusLabelVi'],
                retryable=True,
                details={
                    'backup': serialize_work_backup(exam_backup),
                    'quotaStatus': exam_quota_snap,
                },
            )
        db_weak_topics = list(
            db.scalars(
                select(TopicProgress.topic_id).where(
                    TopicProgress.user_id == principal.user.id,
                    TopicProgress.subject_code == clean_subj,
                    TopicProgress.attempts > TopicProgress.correct,
                )
            )
        )
        merged_weak = list(dict.fromkeys([*payload.weak_topics, *db_weak_topics]))
        derived_level = max(
            payload.player_level,
            int(progress_level(int(getattr(principal.user, 'xp', 0) or 0)).get('level', 1)),
        )
        bundle = await anyio.to_thread.run_sync(
            lambda: generate_exam_or_practice_set(
                store,
                subject=clean_subj,
                grade=payload.grade_level or principal.user.grade_band or 'Lớp 12',
                topic=payload.topic_id or None,
                force_review_studied=payload.force_review_studied,
                prefer_live_gemini=payload.prefer_live_gemini,
                user_id=principal.user.id,
                player_level=derived_level,
                boss_level=payload.boss_level,
                weak_topics=merged_weak,
                question_count=payload.question_count,
                exclude_question_ids=list(payload.exclude_question_ids),
                mcq_only=payload.mcq_only,
                adaptive_mode=payload.adaptive_mode,
                timed_exam=payload.timed_exam,
                pacing_scope=payload.pacing_scope,
                school_week_override=payload.school_week,
                matrix_id=payload.matrix_id,
                db=db,
                settings=settings,
            )
        )
        include_sol = False if payload.timed_exam else payload.include_solution_for_practice
        sanitized_questions = [
            _sanitize_generated_question_for_client(
                q, include_solution=include_sol
            )
            for q in bundle['questions']
        ]
        data = {**bundle, 'questions': sanitized_questions, 'aiQuota': exam_quota_snap}
        return {'success': True, 'data': data, **data}

    @router.post('/exams/generate-practice')
    async def post_exams_generate_practice_public(
        payload: ExamGenerateRequest,
        authorization: str | None = Header(default=None),
        settings: Settings = Depends(get_settings),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        store = FirestoreBankStore(db, settings=settings)
        clean_subj = canonical_subject_code(payload.subject_code)
        if clean_subj == 'TIENG_ANH' and (payload.question_count or 0) > 28:
            raise _api_error(401, 'AUTH_REQUIRED', 'Bạn cần đăng nhập để làm đề Tiếng Anh 40 câu.')
        resolved_uid: str | None = None
        resolved_grade = payload.grade_level or 'Lớp 12'
        db_weak_topics: list[str] = []
        if authorization and authorization.startswith('Bearer '):
            try:
                from app.auth.verify_token import resolve_or_create_user, verify_bearer_token

                auth_sub = verify_bearer_token(authorization, settings)
                resolved_user = resolve_or_create_user(db, auth_sub)
                resolved_uid = resolved_user.id
                if not payload.grade_level and resolved_user.grade_band:
                    resolved_grade = resolved_user.grade_band
                db_weak_topics = list(
                    db.scalars(
                        select(TopicProgress.topic_id).where(
                            TopicProgress.user_id == resolved_uid,
                            TopicProgress.subject_code == clean_subj,
                            TopicProgress.attempts > TopicProgress.correct,
                        )
                    )
                )
            except Exception:
                resolved_uid = None

        merged_weak = list(dict.fromkeys([*payload.weak_topics, *db_weak_topics]))
        bundle = await anyio.to_thread.run_sync(
            lambda: generate_exam_or_practice_set(
                store,
                subject=clean_subj,
                grade=resolved_grade,
                topic=payload.topic_id or None,
                force_review_studied=payload.force_review_studied,
                prefer_live_gemini=payload.prefer_live_gemini,
                user_id=resolved_uid,
                player_level=payload.player_level,
                boss_level=payload.boss_level,
                weak_topics=merged_weak,
                question_count=payload.question_count,
                exclude_question_ids=list(payload.exclude_question_ids),
                mcq_only=payload.mcq_only,
                adaptive_mode=payload.adaptive_mode,
                timed_exam=payload.timed_exam,
                pacing_scope=payload.pacing_scope,
                school_week_override=payload.school_week,
                matrix_id=payload.matrix_id,
                db=db,
                settings=settings,
            )
        )
        if payload.timed_exam:
            include_sol = False
        elif 'include_solution_for_practice' in payload.model_fields_set:
            include_sol = payload.include_solution_for_practice
        else:
            include_sol = True
        sanitized_questions = [
            _sanitize_generated_question_for_client(
                q, include_solution=include_sol
            )
            for q in bundle['questions']
        ]
        data = {**bundle, 'questions': sanitized_questions}
        return {'success': True, 'data': data, **data}

    @router.get('/bosses/roster')
    def get_bosses_roster(
        boss_level: int = Query(default=1, alias='bossLevel', ge=1, le=100),
        player_level: int = Query(default=1, alias='playerLevel', ge=1, le=200),
        principal: AuthenticatedPrincipal = Depends(get_current_user),
    ) -> dict[str, Any]:
        eff_player_lv = max(
            player_level,
            int(progress_level(int(getattr(principal.user, 'xp', 0) or 0)).get('level', 1)),
        )
        items = list_unlocked_subject_bosses(
            player_level=eff_player_lv,
            boss_level=boss_level,
        )
        data = {
            'totalUnlocked': len(items),
            'playerLevel': eff_player_lv,
            'bossLevel': boss_level,
            'bosses': items,
        }
        return {'success': True, 'data': data, **data}

    @router.post('/bosses/encounter')
    def post_boss_encounter(
        payload: BossEncounterRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        settings: Settings = Depends(get_settings),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        store = FirestoreBankStore(db, settings=settings)
        clean_subj = canonical_subject_code(payload.subject_code)
        db_weak_topics = list(
            db.scalars(
                select(TopicProgress.topic_id).where(
                    TopicProgress.user_id == principal.user.id,
                    TopicProgress.subject_code == clean_subj,
                    TopicProgress.attempts > TopicProgress.correct,
                )
            )
        )
        merged_weak = list(dict.fromkeys([*payload.weak_topics, *db_weak_topics]))
        eff_player_lv = max(
            payload.player_level,
            int(progress_level(int(getattr(principal.user, 'xp', 0) or 0)).get('level', 1)),
        )
        encounter = create_boss_encounter_bundle(
            store,
            subject_code=clean_subj,
            grade_level=payload.grade_level or principal.user.grade_band or 'Lớp 12',
            user_id=principal.user.id,
            player_level=eff_player_lv,
            boss_level=payload.boss_level,
            weak_topics=merged_weak,
            question_count=payload.question_count,
            exclude_question_ids=list(payload.exclude_question_ids),
            mcq_only=payload.mcq_only,
            prefer_live_gemini=payload.prefer_live_gemini,
            settings=settings,
        )
        sanitized_questions = [
            _sanitize_generated_question_for_client(
                q, include_solution=payload.include_solution_for_practice
            )
            for q in encounter['questions']
        ]
        data = {**encounter, 'questions': sanitized_questions}
        return {'success': True, 'data': data, **data}

    @router.post('/exams/grade-and-review')
    def post_exams_grade_and_review(
        payload: ExamGradeSheetRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        settings: Settings = Depends(get_settings),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        reviewed_refs = [sub.question_id.startswith('vne1_') for sub in payload.submissions]
        if any(reviewed_refs):
            if not all(reviewed_refs):
                raise _api_error(422, 'INVALID_SUBMISSION', 'Không thể gộp các bộ đề khác nhau.')
            try:
                data = grade_reviewed_english_session(
                    db,
                    owner_id=principal.user.id,
                    submissions=[sub.model_dump(by_alias=True) for sub in payload.submissions],
                )
            except ReviewedSessionError as exc:
                raise _api_error(exc.status, exc.code, str(exc)) from exc
            return {'success': True, 'data': data, **data}
        store = FirestoreBankStore(db, settings=settings)
        reviews: list[dict[str, Any]] = []
        total_earned = 0.0
        total_max = 0.0
        correct_count = 0
        flagged_question_ids: list[str] = []

        # Nạp trước toàn bộ câu hỏi và snapshot pre-mastery theo môn
        q_docs: list[dict[str, Any]] = []
        for sub in payload.submissions:
            q_doc = store.get_document('generated_questions', sub.question_id)
            if q_doc is None:
                raise HTTPException(
                    status_code=status.HTTP_404_NOT_FOUND,
                    detail={
                        'code': 'QUESTION_NOT_FOUND',
                        'message': f'Không tìm thấy câu hỏi {sub.question_id}.',
                    },
                )
            q_docs.append(q_doc)

        primary_subject = canonical_subject_code(
            str(q_docs[0].get('subject') or 'TOAN')
        )
        pre_mem = db.scalar(
            select(SubjectMemory).where(
                SubjectMemory.user_id == principal.user.id,
                SubjectMemory.subject_code == primary_subject,
            )
        )
        pre_mastery = int(pre_mem.mastery_score if pre_mem is not None else 50)

        for sub, q_doc in zip(payload.submissions, q_docs):
            q_fmt = str(q_doc.get('questionFormat') or 'MULTIPLE_CHOICE').upper()
            anti_guess = evaluate_submission_anti_guessing(
                question_format=q_fmt,
                elapsed_ms=sub.elapsed_ms,
                reasoning_note=sub.reasoning_note,
                chosen_option_index=sub.chosen_option_index,
            )
            if anti_guess['guessingFlagged']:
                flagged_question_ids.append(sub.question_id)

            rev = grade_and_explain_submission(
                store,
                question_doc=q_doc,
                chosen_option_index=sub.chosen_option_index,
                true_false_choices=sub.true_false_choices,
                short_answer_text=sub.short_answer_text,
                handwritten_image_base64=sub.handwritten_image_base64,
                handwritten_mime_type=sub.handwritten_mime_type,
                settings=settings,
            )
            rev['stem'] = q_doc.get('stem', '')
            rev['contextPassageVi'] = q_doc.get('contextPassageVi', '')
            rev['examPartLabelVi'] = q_doc.get('examPartLabelVi', '')
            rev['topicTitleVi'] = q_doc.get('topicTitleVi', '')
            rev['antiGuessing'] = anti_guess
            rev['elapsedMs'] = sub.elapsed_ms

            q_subj = canonical_subject_code(str(q_doc.get('subject') or primary_subject))
            q_grade = str(q_doc.get('grade') or principal.user.grade_band or 'Lớp 12')
            q_topic = str(q_doc.get('topic') or f'{q_subj.lower()}_core')
            q_topic_title = str(q_doc.get('topicTitleVi') or q_topic)
            record_practice_outcome_signal(
                store,
                db,
                user_id=principal.user.id,
                subject_code=q_subj,
                grade_level=q_grade,
                topic_id=q_topic,
                topic_title_vi=q_topic_title,
                is_correct=bool(rev['isCorrect']),
                misconception_vi='' if rev['isCorrect'] else str(rev.get('whereWentWrongVi') or ''),
                elapsed_ms=sub.elapsed_ms,
                guessing_flagged=bool(anti_guess['guessingFlagged']),
                archetype_key=str(q_doc.get('archetypeKey') or ''),
            )

            total_earned += float(rev['earnedPoints'])
            total_max += float(rev['maxPoints'])
            if rev['isCorrect']:
                correct_count += 1
            reviews.append(rev)

        db.commit()

        blur_cnt = int(payload.blur_count or 0)
        flagged_cnt = len(flagged_question_ids)
        fast_tap_rate = round(flagged_cnt / max(1, len(reviews)), 2)
        trust_status = 'flagged' if (flagged_cnt > 0 or blur_cnt >= 3) else 'verified'
        if flagged_cnt > 0 and blur_cnt >= 3:
            audit_note_vi = (
                f'Phòng thi tự động ghi nhận {flagged_cnt} câu chọn dưới 2,5 giây '
                f'và {blur_cnt} lần rời màn hình (không cộng độ vững các câu bấm vội).'
            )
        elif flagged_cnt > 0:
            audit_note_vi = (
                f'Phòng thi tự động ghi nhận {flagged_cnt} câu chọn dưới 2,5 giây (không cộng vào độ vững chuyên đề).'
            )
        elif blur_cnt >= 3:
            audit_note_vi = (
                f'Phòng thi ghi nhận rời màn hình {blur_cnt} lần khi đang làm bài; hãy giữ tập trung trọn vẹn.'
            )
        else:
            audit_note_vi = 'Phòng thi chuẩn: Nhịp đọc đề và làm bài tập trung tự nhiên.'

        anti_guessing_audit = {
            'flaggedCount': flagged_cnt,
            'flaggedQuestionIds': flagged_question_ids,
            'fastTapRate': fast_tap_rate,
            'blurCount': blur_cnt,
            'totalElapsedMs': payload.total_elapsed_ms,
            'trustStatus': trust_status,
            'noteVi': audit_note_vi,
        }
        effectiveness_delta = compute_post_exam_effectiveness_delta(
            store,
            db,
            user_id=principal.user.id,
            subject_code=primary_subject,
            reviews=reviews,
            pre_mastery=pre_mastery,
        )

        summary = {
            'totalQuestions': len(reviews),
            'correctCount': correct_count,
            'wrongCount': len(reviews) - correct_count,
            'totalEarnedPoints': round(total_earned, 2),
            'totalMaxPoints': round(total_max, 2),
            'scaledTenPointScore': (
                round((total_earned / total_max) * 10.0, 2) if total_max > 0 else 0.0
            ),
            'antiGuessingAudit': anti_guessing_audit,
            'effectivenessDelta': effectiveness_delta,
            'reviews': reviews,
        }
        return {'success': True, 'data': summary, **summary}

    @router.post('/exams/feedback-loop/sweep')
    def post_exams_feedback_sweep(
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        settings: Settings = Depends(get_settings),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        store = FirestoreBankStore(db, settings=settings)
        report = sweep_and_archive_easy_questions(store)
        return {'success': True, 'data': report, **report}

    # -------------------- T138: 16-BIT RPG BOSS RAID (CO-OP 2–4 & SOLO) & TEAM PVP (1v1/2v2/3v3) --------------------

    @router.get('/rpg/catalog')
    def get_rpg_classes_and_items_catalog() -> dict[str, Any]:
        catalog = get_public_rpg_catalog()
        return {'success': True, 'data': catalog, **catalog}

    @router.post('/rpg/raids')
    def post_create_raid_room(
        payload: RaidRoomCreateRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
    ) -> dict[str, Any]:
        eff_lv = int(progress_level(int(getattr(principal.user, 'xp', 0) or 0)).get('level', 1))
        try:
            session = RPG_BATTLE_HUB.create_raid_room(
                host_user_id=principal.user.id,
                host_alias=principal.user.alias or 'Đội trưởng',
                host_hero_id=payload.hero_id,
                subject_code=payload.subject_code,
                grade_level=payload.grade_level or principal.user.grade_band or 'Lớp 12',
                boss_level=payload.boss_level,
                player_level=eff_lv,
                mode=payload.mode,
                max_party_size=payload.max_party_size,
                fill_ai_party_to=payload.fill_ai_party_to,
                class_id=payload.class_id,
                question_count=payload.question_count,
            )
            data = session.to_wire()
            return {'success': True, 'data': data, **data}
        except RpgArenaError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.get('/rpg/raids/{raid_id_or_code}')
    def get_raid_room_state(
        raid_id_or_code: str,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
    ) -> dict[str, Any]:
        try:
            session = RPG_BATTLE_HUB.get_raid(raid_id_or_code)
            if principal.user.id not in session.members:
                raise _api_error(403, 'NOT_IN_ROOM', 'Bạn không thuộc phòng Raid này.')
            data = session.to_wire(include_solutions=session.status in {'VICTORY', 'DEFEAT'})
            return {'success': True, 'data': data, **data}
        except RpgArenaError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.post('/rpg/raids/{raid_id_or_code}/join')
    def post_join_raid_room(
        raid_id_or_code: str,
        payload: RaidJoinRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
    ) -> dict[str, Any]:
        eff_lv = int(progress_level(int(getattr(principal.user, 'xp', 0) or 0)).get('level', 1))
        try:
            session = RPG_BATTLE_HUB.join_raid_room(
                raid_id_or_code,
                user_id=principal.user.id,
                alias=principal.user.alias or 'Đồng đội',
                hero_id=payload.hero_id,
                player_level=eff_lv,
                class_id=payload.class_id,
            )
            data = session.to_wire()
            return {'success': True, 'data': data, **data}
        except RpgArenaError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.post('/rpg/raids/{raid_id_or_code}/ready')
    def post_ready_raid_room(
        raid_id_or_code: str,
        payload: RaidReadyRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
    ) -> dict[str, Any]:
        try:
            session = RPG_BATTLE_HUB.set_raid_member_ready(
                raid_id_or_code,
                user_id=principal.user.id,
                is_ready=payload.is_ready,
            )
            data = session.to_wire()
            return {'success': True, 'data': data, **data}
        except RpgArenaError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.post('/rpg/raids/{raid_id_or_code}/start')
    def post_start_raid_battle(
        raid_id_or_code: str,
        payload: RaidStartRequest | None = None,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        settings: Settings = Depends(get_settings),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        store = FirestoreBankStore(db, settings=settings)
        try:
            session = RPG_BATTLE_HUB.start_raid_battle(
                raid_id_or_code,
                user_id=principal.user.id,
                store=store,
                prefer_live_gemini=(payload.prefer_live_gemini if payload else None),
                settings=settings,
            )
            data = session.to_wire()
            return {'success': True, 'data': data, **data}
        except RpgArenaError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.post('/rpg/raids/{raid_id_or_code}/answer')
    def post_submit_raid_answer(
        raid_id_or_code: str,
        payload: RaidAnswerRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
    ) -> dict[str, Any]:
        try:
            result = RPG_BATTLE_HUB.submit_raid_answer(
                raid_id_or_code,
                user_id=principal.user.id,
                question_index=payload.question_index,
                selected_index=payload.selected_index,
                tf_choices=payload.tf_choices,
                short_answer_text=payload.short_answer_text,
                elapsed_ms=payload.elapsed_ms,
                use_ultimate=payload.use_ultimate,
            )
            return {'success': True, 'data': result, **result}
        except RpgArenaError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.post('/rpg/raids/{raid_id_or_code}/use-item')
    def post_use_raid_item(
        raid_id_or_code: str,
        payload: RaidUseItemRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
    ) -> dict[str, Any]:
        try:
            result = RPG_BATTLE_HUB.use_raid_item(
                raid_id_or_code,
                user_id=principal.user.id,
                item_id=payload.item_id,
            )
            return {'success': True, 'data': result, **result}
        except RpgArenaError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.post('/rpg/team-pvp/matches')
    def post_create_team_pvp_match(
        payload: TeamPvpCreateRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        settings: Settings = Depends(get_settings),
    ) -> dict[str, Any]:
        if payload.ranked and not settings.cafe_ranked_enabled:
            raise _api_error(403, 'RANKED_DISABLED', 'Đấu hạng chưa mở.')
        try:
            session = RPG_BATTLE_HUB.create_team_pvp_match(
                host_user_id=principal.user.id,
                host_alias=principal.user.alias or 'Đội trưởng',
                host_hero_id=payload.hero_id,
                format_mode=payload.format_mode,
                subject_code=payload.subject_code,
                grade_level=payload.grade_level or principal.user.grade_band or 'Lớp 12',
                auto_fill_bots=payload.auto_fill_bots,
            )
            data = session.to_wire()
            return {'success': True, 'data': data, **data}
        except RpgArenaError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.get('/rpg/team-pvp/matches/{match_id_or_code}')
    def get_team_pvp_match_state(
        match_id_or_code: str,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
    ) -> dict[str, Any]:
        try:
            session = RPG_BATTLE_HUB.get_team_pvp_match(match_id_or_code)
            if principal.user.id not in session.members:
                raise _api_error(403, 'NOT_IN_MATCH', 'Bạn không thuộc phòng đấu nhóm này.')
            data = session.to_wire()
            return {'success': True, 'data': data, **data}
        except RpgArenaError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.post('/rpg/team-pvp/matches/{match_id_or_code}/join')
    def post_join_team_pvp_match(
        match_id_or_code: str,
        payload: TeamPvpJoinRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
    ) -> dict[str, Any]:
        try:
            session = RPG_BATTLE_HUB.join_team_pvp_match(
                match_id_or_code,
                user_id=principal.user.id,
                alias=principal.user.alias or 'Đấu thủ',
                hero_id=payload.hero_id,
                preferred_team=payload.preferred_team,
                is_ready=payload.is_ready,
            )
            data = session.to_wire()
            return {'success': True, 'data': data, **data}
        except RpgArenaError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.post('/rpg/team-pvp/matches/{match_id_or_code}/start')
    def post_start_team_pvp_match(
        match_id_or_code: str,
        payload: TeamPvpStartRequest | None = None,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        settings: Settings = Depends(get_settings),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        store = FirestoreBankStore(db, settings=settings)
        try:
            session = RPG_BATTLE_HUB.start_team_pvp_match(
                match_id_or_code,
                user_id=principal.user.id,
                store=store,
                prefer_live_gemini=(payload.prefer_live_gemini if payload else None),
                settings=settings,
            )
            data = session.to_wire()
            return {'success': True, 'data': data, **data}
        except RpgArenaError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.post('/rpg/team-pvp/matches/{match_id_or_code}/submit')
    def post_submit_team_pvp_answer(
        match_id_or_code: str,
        payload: TeamPvpAnswerRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
    ) -> dict[str, Any]:
        try:
            result = RPG_BATTLE_HUB.submit_team_pvp_answer(
                match_id_or_code,
                user_id=principal.user.id,
                question_index=payload.question_index,
                selected_index=payload.selected_index,
                tf_choices=payload.tf_choices,
                short_answer_text=payload.short_answer_text,
                elapsed_ms=payload.elapsed_ms,
            )
            return {'success': True, 'data': result, **result}
        except RpgArenaError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    # --- AI SYSTEM ROLES, QUOTA GUARD & AUTO-BACKUP / AUTO-RESUME (T183) ---

    @router.post('/math/verify')
    def post_math_verify(
        payload: MathVerifyRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
    ) -> dict[str, Any]:
        _ = principal
        res = verify_equation_equivalence(
            payload.lhs,
            payload.rhs,
            num_samples=payload.num_samples,
            timeout_s=payload.timeout_s,
        )
        return {'success': True, 'data': res, **res}

    @router.post('/fsrs6/review')
    def post_fsrs6_review(
        payload: Fsrs6ReviewRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
    ) -> dict[str, Any]:
        _ = principal
        res = review_fsrs6_card(
            rating=payload.rating,
            elapsed_days=payload.elapsed_days,
            prev_stability=payload.prev_stability,
            prev_difficulty=payload.prev_difficulty,
            prev_reps=payload.prev_reps,
            prev_lapses=payload.prev_lapses,
            desired_retention=payload.desired_retention,
        )
        return {'success': True, 'data': res, **res}

    @router.post('/fsrs6/part2-optimize')
    def post_fsrs6_part2_optimize(
        payload: Fsrs6Part2OptimizeRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
    ) -> dict[str, Any]:
        _ = principal
        res = optimize_qd764_part2_subitems(
            [
                {
                    'key': item.key,
                    'stability': item.stability,
                    'elapsedDays': item.elapsed_days,
                }
                for item in payload.sub_items
            ]
        )
        return {'success': True, 'data': res, **res}

    @router.post('/wellbeing/mctq')
    def post_wellbeing_mctq(
        payload: MctqAssessRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
    ) -> dict[str, Any]:
        _ = principal
        try:
            mctq = compute_mctq_metrics(
                school_bed_time=payload.school_bed_time,
                school_sleep_onset_latency_min=payload.school_sleep_onset_latency_min,
                school_wake_time=payload.school_wake_time,
                free_bed_time=payload.free_bed_time,
                free_sleep_onset_latency_min=payload.free_sleep_onset_latency_min,
                free_wake_time=payload.free_wake_time,
                school_days_per_week=payload.school_days_per_week,
            )
            sri = compute_sleep_regularity_index(
                [{'bedTime': d.bed_time, 'wakeTime': d.wake_time} for d in payload.recent_sleep_logs]
            )
        except ValueError as exc:
            raise _api_error(422, 'INVALID_MCTQ_TIME', str(exc))
        data = {**mctq, 'sri': sri}
        return {'success': True, 'data': data, **data}

    @router.post('/wellbeing/if-then-plan')
    def post_wellbeing_if_then_plan(
        payload: IfThenSleepPlanRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
    ) -> dict[str, Any]:
        _ = principal
        try:
            data = build_if_then_sleep_plan(
                trigger_cue=payload.trigger_cue,
                action_response=payload.action_response,
                target_bed_time=payload.target_bed_time,
            )
        except ValueError as exc:
            raise _api_error(422, 'INVALID_IF_THEN_PLAN', str(exc))
        return {'success': True, 'data': data, **data}

    @router.get('/ai/quota-status')
    def get_ai_quota_and_roles(
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        settings: Settings = Depends(get_settings),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        snap = get_quota_snapshot(db, principal.user.id, settings, include_backups=True)
        return {'success': True, 'data': snap, **snap}

    @router.get('/ai/backups')
    def get_ai_work_backups(
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        rows = list_work_backups(db, user_id=principal.user.id)
        items = [serialize_work_backup(r) for r in rows]
        return {'success': True, 'data': {'items': items}, 'items': items}

    @router.post('/ai/backups')
    def post_upsert_ai_work_backup(
        payload: AiWorkBackupUpsertRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        settings: Settings = Depends(get_settings),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        snap = get_quota_snapshot(db, principal.user.id, settings, include_backups=False)
        resume_dt = None
        if payload.status == 'pending_resume' and snap.get('resetAtIso'):
            try:
                resume_dt = datetime.fromisoformat(str(snap['resetAtIso']))
            except Exception:
                resume_dt = None
        row = upsert_work_backup(
            db,
            user_id=principal.user.id,
            client_backup_id=payload.client_backup_id,
            task_type=payload.task_type,
            subject_code=payload.subject_code,
            title_vi=payload.title_vi,
            payload=payload.payload,
            status=payload.status,
            reason=payload.reason,
            resume_after_at=resume_dt,
        )
        data = {'backup': serialize_work_backup(row), 'quotaStatus': snap}
        return {'success': True, 'data': data, **data}

    @router.post('/ai/backups/{backup_id}/resume')
    async def post_resume_ai_work_backup(
        backup_id: str,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        settings: Settings = Depends(get_settings),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        row = db.scalar(select(AiWorkBackup).where(AiWorkBackup.id == backup_id))
        if row is None or row.status == 'discarded':
            raise _api_error(404, 'BACKUP_NOT_FOUND', 'Không tìm thấy bản lưu bài học này.')
        if row.user_id != principal.user.id:
            raise _api_error(403, 'FORBIDDEN_OWNER', 'Không có quyền khôi phục bản lưu của người khác.')

        saved = dict(row.payload_json or {})
        saved_subject = canonical_subject_code(str(saved.get('subjectCode') or row.subject_code))
        saved_count = 0
        if row.task_type == 'exam_generate':
            try:
                saved_count = int(saved.get('questionCount') or 0)
            except (TypeError, ValueError) as exc:
                raise _api_error(422, 'INVALID_EXAM_REQUEST', 'Số câu trong bản lưu không hợp lệ.') from exc
        if row.task_type == 'exam_generate' and saved_subject == 'TIENG_ANH' and saved_count > 28:
            if saved_count > 40 or type(saved.get('timedExam', False)) is not bool:
                raise _api_error(422, 'INVALID_EXAM_REQUEST', 'Bản lưu bộ đề không hợp lệ.')
            refs = saved.get('excludeQuestionIds') or []
            if not isinstance(refs, list) or len(refs) > 120 or not all(isinstance(x, str) for x in refs):
                raise _api_error(422, 'INVALID_EXAM_REQUEST', 'Danh sách câu đã làm không hợp lệ.')
            stable_id = uuid.uuid5(uuid.NAMESPACE_URL, f'mindclock-reviewed-backup:{principal.user.id}:{row.id}').hex
            result = _create_reviewed_english_exam(
                db,
                owner_id=principal.user.id,
                grade=str(saved.get('gradeLevel') or principal.user.grade_band or 'Lớp 12'),
                count=saved_count,
                timed=saved.get('timedExam', False),
                pacing_scope=str(saved.get('pacingScope') or 'auto'),
                topic=str(saved.get('topicId') or '') or None,
                exclude_refs=refs,
                session_id=stable_id,
            )
            row.status = 'resumed'
            row.result_json = {'summaryType': row.task_type, 'reviewedSessionId': stable_id}
            row.error_message_vi = ''
            row.updated_at = ai_utc_now()
            db.commit()
            db.refresh(row)
            snap = get_quota_snapshot(db, principal.user.id, settings, include_backups=False)
            out = {
                'resumed': True,
                'status': 'resumed',
                'taskType': row.task_type,
                'result': result,
                'restoredPayload': saved,
                'backup': serialize_work_backup(row),
                'quotaStatus': snap,
            }
            return {'success': True, 'data': out, **out}

        snap = get_quota_snapshot(db, principal.user.id, settings, include_backups=False)
        if snap['status'] == 'exhausted':
            try:
                row.resume_after_at = datetime.fromisoformat(str(snap['resetAtIso']))
            except Exception:
                pass
            row.status = 'pending_resume'
            row.updated_at = ai_utc_now()
            db.commit()
            db.refresh(row)
            out_wait = {
                'resumed': False,
                'status': 'still_waiting',
                'retryAfterSeconds': snap['retryAfterSeconds'],
                'backup': serialize_work_backup(row),
                'quotaStatus': snap,
            }
            return {'success': True, 'data': out_wait, **out_wait}

        saved_payload = dict(row.payload_json or {})
        result_out: dict[str, Any] = {}
        gemini = _get_gemini(settings)

        if row.task_type == 'tutor_ask':
            allowed, snap_after, _ = check_and_consume_ai_quota(
                db,
                user_id=principal.user.id,
                settings=settings,
                task_type='tutor_ask',
                subject_code=row.subject_code,
                title_vi=row.title_vi,
                payload=saved_payload,
                client_backup_id=row.client_backup_id,
            )
            if not allowed:
                out_wait = {
                    'resumed': False,
                    'status': 'still_waiting',
                    'retryAfterSeconds': snap_after['retryAfterSeconds'],
                    'backup': serialize_work_backup(row),
                    'quotaStatus': snap_after,
                }
                return {'success': True, 'data': out_wait, **out_wait}
            try:
                help_res = await gemini.generate_socratic_help(
                    subject_code=str(saved_payload.get('subject') or row.subject_code or 'TOAN'),
                    grade_level=str(saved_payload.get('grade') or principal.user.grade_band or 'Lớp 12'),
                    task_title=str(saved_payload.get('task') or 'Ôn tập'),
                    question_text=str(saved_payload.get('questionText') or ''),
                    recent_turns=list(saved_payload.get('recentTurns') or []),
                )
            except GeminiServiceError as exc:
                if exc.code == 'RATE_LIMITED' or exc.status_code == 429:
                    snap2, b2 = mark_upstream_quota_exhausted(
                        db,
                        user_id=principal.user.id,
                        settings=settings,
                        retry_after_seconds=exc.retry_after_seconds,
                        task_type=row.task_type,
                        subject_code=row.subject_code,
                        title_vi=row.title_vi,
                        payload=saved_payload,
                        client_backup_id=row.client_backup_id,
                    )
                    out_wait = {
                        'resumed': False,
                        'status': 'still_waiting',
                        'retryAfterSeconds': snap2['retryAfterSeconds'],
                        'backup': serialize_work_backup(b2),
                        'quotaStatus': snap2,
                    }
                    return {'success': True, 'data': out_wait, **out_wait}
                raise _api_error(exc.status_code, exc.code, exc.message_vi, retryable=exc.retryable)
            result_out = {
                'message_vi': help_res.message_vi,
                'next_question_vi': help_res.next_question_vi,
                'help_level': help_res.help_level,
                'safety_status': help_res.safety_status,
                'model_version': help_res.model_version,
            }
            snap = snap_after
        elif row.task_type == 'exam_generate':
            allowed, snap_after, _ = check_and_consume_ai_quota(
                db,
                user_id=principal.user.id,
                settings=settings,
                task_type='exam_generate',
                subject_code=row.subject_code,
                title_vi=row.title_vi,
                payload=saved_payload,
                client_backup_id=row.client_backup_id,
            )
            if not allowed:
                out_wait = {
                    'resumed': False,
                    'status': 'still_waiting',
                    'retryAfterSeconds': snap_after['retryAfterSeconds'],
                    'backup': serialize_work_backup(row),
                    'quotaStatus': snap_after,
                }
                return {'success': True, 'data': out_wait, **out_wait}
            store = FirestoreBankStore(db, settings=settings)
            clean_subj = canonical_subject_code(str(saved_payload.get('subjectCode') or row.subject_code))
            q_cnt = max(1, min(int(saved_payload.get('questionCount') or 12), 28))
            timed = bool(saved_payload.get('timedExam'))
            bundle = await anyio.to_thread.run_sync(
                lambda: generate_exam_or_practice_set(
                    store,
                    subject=clean_subj,
                    grade=str(saved_payload.get('gradeLevel') or principal.user.grade_band or 'Lớp 12'),
                    topic=str(saved_payload.get('topicId') or '') or None,
                    prefer_live_gemini=saved_payload.get('preferLiveGemini'),
                    user_id=principal.user.id,
                    question_count=q_cnt,
                    timed_exam=timed,
                    pacing_scope=str(saved_payload.get('pacingScope') or 'auto'),
                    db=db,
                    settings=settings,
                )
            )
            result_out = {
                **bundle,
                'questions': [
                    _sanitize_generated_question_for_client(q, include_solution=(not timed))
                    for q in bundle['questions']
                ],
            }
            snap = snap_after
        elif row.task_type == 'cafe_npc_ask':
            npc = get_cafe_npc(str(saved_payload.get('npcId') or 'thay-kien-toan'))
            if npc is None:
                raise _api_error(404, 'CAFE_NPC_NOT_FOUND', 'Không tìm thấy cố vấn đã lưu.')
            allowed, snap_after, _ = check_and_consume_ai_quota(
                db,
                user_id=principal.user.id,
                settings=settings,
                task_type='cafe_npc_ask',
                subject_code=row.subject_code,
                title_vi=row.title_vi,
                payload=saved_payload,
                client_backup_id=row.client_backup_id,
            )
            if not allowed:
                out_wait = {
                    'resumed': False,
                    'status': 'still_waiting',
                    'retryAfterSeconds': snap_after['retryAfterSeconds'],
                    'backup': serialize_work_backup(row),
                    'quotaStatus': snap_after,
                }
                return {'success': True, 'data': out_wait, **out_wait}
            npc_res = await gemini.ask_cafe_npc(
                npc=npc,
                grade_level=str(saved_payload.get('gradeLevel') or principal.user.grade_band or 'Lớp 12'),
                subject_code=str(saved_payload.get('subjectCode') or row.subject_code),
                question_text=str(saved_payload.get('questionText') or ''),
                recent_turns=list(saved_payload.get('recentTurns') or []),
            )
            result_out = {
                'npcId': npc_res.npc_id,
                'npcName': npc_res.npc_name,
                'subjectCode': npc_res.subject_code,
                'replyTextVi': npc_res.reply_text_vi,
                'followUpHintVi': npc_res.follow_up_hint_vi,
            }
            snap = snap_after
        else:
            # exam_draft | study_plan -> trả nguyên dữ liệu đã sao lưu để khôi phục ngay trên UI
            result_out = {'restoredPayload': saved_payload}

        row.status = 'resumed'
        row.result_json = {'summaryType': row.task_type, 'resumedAtIso': ai_utc_now().isoformat()}
        row.error_message_vi = ''
        row.updated_at = ai_utc_now()
        db.commit()
        db.refresh(row)
        out = {
            'resumed': True,
            'status': 'resumed',
            'taskType': row.task_type,
            'result': result_out,
            'restoredPayload': saved_payload,
            'backup': serialize_work_backup(row),
            'quotaStatus': snap,
        }
        return {'success': True, 'data': out, **out}

    @router.delete('/ai/backups/{backup_id}')
    def delete_ai_work_backup(
        backup_id: str,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        row = db.scalar(select(AiWorkBackup).where(AiWorkBackup.id == backup_id))
        if row is None or row.status == 'discarded':
            raise _api_error(404, 'BACKUP_NOT_FOUND', 'Không tìm thấy bản lưu bài học này.')
        if row.user_id != principal.user.id:
            raise _api_error(403, 'FORBIDDEN_OWNER', 'Không có quyền xóa bản lưu của người khác.')
        row.status = 'discarded'
        row.updated_at = ai_utc_now()
        db.commit()
        return {'success': True, 'data': {'deletedId': backup_id}, 'deletedId': backup_id}

    # --- EXAM MATRICES, ANTI-BYPASS INGESTION & SHARED VAULT (T185) ---

    @router.post('/matrices/parse')
    def post_parse_exam_matrix(
        payload: MatrixParseRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        try:
            matrix, cells, audit = create_draft_matrix(
                db,
                owner_user_id=principal.user.id,
                subject_code=payload.subject_code,
                grade_level=payload.grade_level or principal.user.grade_band or 'Lớp 12',
                title_vi=payload.title_vi,
                raw_text=payload.raw_text,
                source_kind=payload.source_kind,
                exam_date=payload.exam_date,
            )
            data = {'matrix': serialize_matrix(matrix, cells), 'audit': audit}
            return {'success': True, 'data': data, **data}
        except MatrixIngestionError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi, details=exc.details)

    @router.post('/matrices/upload')
    async def post_upload_exam_matrix_file(
        subject_code: str = Form(..., alias='subjectCode'),
        grade_level: str = Form('Lớp 12', alias='gradeLevel'),
        title_vi: str = Form('', alias='titleVi'),
        exam_date: str | None = Form(None, alias='examDate'),
        file: UploadFile = File(...),
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
        settings: Settings = Depends(get_settings),
    ) -> dict[str, Any]:
        from app.services.ai_system_prompts import subject_display_vi
        from app.services.matrix_ingestion_service import (
            MAX_UPLOAD_BYTES,
            is_image_upload,
            resolve_image_mime_type,
        )

        try:
            raw_bytes = await file.read()
            if len(raw_bytes) > MAX_UPLOAD_BYTES:
                raise MatrixIngestionError(
                    status_code=413,
                    code='UPLOAD_TOO_LARGE',
                    message_vi='File đề cương vượt quá 5 MB. Bạn nén gọn hoặc dán phần văn bản cần ôn nhé.',
                )
            fname = file.filename or 'de-cuong.txt'
            ctype = file.content_type or ''
            if is_image_upload(file_name=fname, content_type=ctype):
                gemini = _get_gemini(settings)
                try:
                    extracted = await gemini.extract_matrix_text_from_image(
                        image_bytes=raw_bytes,
                        mime_type=resolve_image_mime_type(file_name=fname, content_type=ctype),
                        locked_subject_label=subject_display_vi(subject_code),
                    )
                except GeminiServiceError as err:
                    raise _api_error(
                        err.status_code,
                        err.code,
                        err.message_vi,
                        retryable=err.retryable,
                    )
                src_kind = 'image_ocr'
            else:
                extracted = extract_text_from_upload_bytes(
                    raw_bytes,
                    file_name=fname,
                    content_type=ctype,
                )
                src_kind = 'file'
            matrix, cells, audit = create_draft_matrix(
                db,
                owner_user_id=principal.user.id,
                subject_code=subject_code,
                grade_level=grade_level or principal.user.grade_band or 'Lớp 12',
                title_vi=title_vi or fname or 'Ma trận đề cương',
                raw_text=extracted,
                source_kind=src_kind,
                source_file_name=file.filename or '',
                exam_date=exam_date,
            )
            data = {'matrix': serialize_matrix(matrix, cells), 'audit': audit}
            return {'success': True, 'data': data, **data}
        except MatrixIngestionError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi, details=exc.details)

    @router.post('/matrices/{matrix_id}/confirm')
    def post_confirm_exam_matrix(
        matrix_id: str,
        payload: MatrixConfirmRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        try:
            matrix, cells = confirm_matrix_cells(
                db,
                user_id=principal.user.id,
                matrix_id=matrix_id,
                confirmed_cell_ids=payload.confirmed_cell_ids,
            )
            data = {'matrix': serialize_matrix(matrix, cells)}
            return {'success': True, 'data': data, **data}
        except MatrixIngestionError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi, details=exc.details)

    @router.post('/matrices/{matrix_id}/share-to-group')
    def post_share_matrix_to_group(
        matrix_id: str,
        payload: MatrixShareGroupRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        try:
            shared, cells = share_matrix_to_group(
                db,
                user_id=principal.user.id,
                matrix_id=matrix_id,
                group_id=payload.group_id,
            )
            data = {'matrix': serialize_matrix(shared, cells)}
            return {'success': True, 'data': data, **data}
        except MatrixIngestionError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi, details=exc.details)

    @router.get('/matrices/vault')
    def get_matrices_vault(
        scope: str = Query(default='personal', pattern=r'^(personal|group|community)$'),
        group_id: str | None = Query(default=None, alias='groupId'),
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        try:
            items = list_vault_matrices(
                db,
                user_id=principal.user.id,
                scope=scope,
                group_id=group_id,
            )
            return {'success': True, 'data': {'items': items}, 'items': items}
        except MatrixIngestionError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi, details=exc.details)

    @router.post('/matrices/{matrix_id}/archive-and-clean')
    def post_archive_and_clean_matrix(
        matrix_id: str,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        try:
            matrix, cells = archive_and_clean_matrix(
                db,
                user_id=principal.user.id,
                matrix_id=matrix_id,
            )
            data = {'matrix': serialize_matrix(matrix, cells)}
            return {'success': True, 'data': data, **data}
        except MatrixIngestionError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi, details=exc.details)

    @router.delete('/matrices/{matrix_id}')
    def delete_matrix_endpoint(
        matrix_id: str,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        try:
            data = delete_matrix(
                db,
                user_id=principal.user.id,
                matrix_id=matrix_id,
            )
            return {'success': True, 'data': data, **data}
        except MatrixIngestionError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi, details=exc.details)

    @router.get('/matrices/{matrix_id}/forecast')
    def get_matrix_forecast_endpoint(
        matrix_id: str,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        try:
            data = compute_matrix_forecast(db, user_id=principal.user.id, matrix_id=matrix_id)
            return {'success': True, 'data': data, **data}
        except MatrixIngestionError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi, details=exc.details)

    # --- GROUP STUDY SPRINTS & MATRIX ALARM SYNC (T189) ---

    @router.post('/groups/{group_id}/sprints')
    def post_create_group_sprint(
        group_id: str,
        payload: SprintCreateRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        try:
            sprint, days = create_group_sprint(
                db,
                user_id=principal.user.id,
                group_id=group_id,
                matrix_id=payload.matrix_id,
                alarm_time=payload.alarm_time,
                start_date=payload.start_date,
                exam_date=payload.exam_date,
                days_count=payload.days_count,
                duration_minutes=payload.duration_minutes,
                title_vi=payload.title_vi,
            )
            data = {'sprint': serialize_sprint(sprint, days)}
            return {'success': True, 'data': data, **data}
        except SprintError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi, details=exc.details)

    @router.post('/sprints/{sprint_id}/enroll')
    def post_enroll_group_sprint(
        sprint_id: str,
        payload: SprintEnrollRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        try:
            data = enroll_member_in_sprint(
                db,
                user_id=principal.user.id,
                sprint_id=sprint_id,
                override_conflict=payload.override_conflict,
            )
            return {'success': True, 'data': data, **data}
        except SprintError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi, details=exc.details)

    @router.post('/sprints/{sprint_id}/reschedule')
    def post_reschedule_group_sprint(
        sprint_id: str,
        payload: SprintRescheduleRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        try:
            sprint, days = reschedule_sprint_day(
                db,
                user_id=principal.user.id,
                sprint_id=sprint_id,
                day_index=payload.day_index,
                new_alarm_time=payload.new_alarm_time,
            )
            data = {'sprint': serialize_sprint(sprint, days)}
            return {'success': True, 'data': data, **data}
        except SprintError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi, details=exc.details)

    @router.get('/sprints/{sprint_id}/board')
    def get_group_sprint_board(
        sprint_id: str,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        try:
            data = get_sprint_board(db, user_id=principal.user.id, sprint_id=sprint_id)
            return {'success': True, 'data': data, **data}
        except SprintError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi, details=exc.details)

    @router.post('/sprints/{sprint_id}/leave')
    def post_leave_group_sprint(
        sprint_id: str,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        data = leave_sprint_enrollment(db, user_id=principal.user.id, sprint_id=sprint_id)
        return {'success': True, 'data': data, **data}

    @router.get('/groups/{group_id}/sprints')
    def get_group_sprints_endpoint(
        group_id: str,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        try:
            items = list_group_sprints(db, user_id=principal.user.id, group_id=group_id)
            return {'success': True, 'data': {'items': items}, 'items': items}
        except SprintError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi, details=exc.details)

    @router.post('/sprints/{sprint_id}/complete-day')
    def post_complete_sprint_day_endpoint(
        sprint_id: str,
        payload: dict[str, Any] = Body(default_factory=dict),
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        day_index = int(payload.get('dayIndex') or 1)
        try:
            data = record_sprint_day_completion(
                db,
                user_id=principal.user.id,
                sprint_id=sprint_id,
                day_index=max(1, min(14, day_index)),
            )
            return {'success': True, 'data': data, **data}
        except SprintError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi, details=exc.details)

    @router.post('/matrices/{matrix_id}/checkpoint-question')
    def post_matrix_checkpoint_question(
        matrix_id: str,
        payload: MatrixCheckpointRequest,
        request: Request,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        settings: Settings = Depends(get_settings),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        store = FirestoreBankStore(db, settings=settings)
        seen: set[str] | None = getattr(request.app.state, 'mid_check_seen', None)
        if seen is None:
            seen = set()
            request.app.state.mid_check_seen = seen
        if payload.phase == 'mid_check' and payload.shift_id and not payload.deferred_paper:
            guard_key = f'{principal.user.id}:{payload.shift_id}:{matrix_id}'
            redis_first = redis_mark_once(settings.redis_url, f'midcheck:{guard_key}', ttl_seconds=14400)
            if redis_first is False:
                raise _api_error(
                    409,
                    'MID_CHECK_ALREADY_USED',
                    'Ca này đã có 1 câu kiểm tra giữa giờ rồi, bạn cứ tập trung tiếp nhé.',
                )
            if redis_first is True:
                # Đã khóa trên Redis multi-worker, vẫn truyền set rỗng để tránh chặn trùng in-memory.
                seen = set()
        try:
            data = create_matrix_boss_encounter(
                db,
                store,
                user_id=principal.user.id,
                matrix_id=matrix_id,
                phase=payload.phase,
                shift_id=payload.shift_id,
                cell_id=payload.cell_id,
                deferred_paper=payload.deferred_paper,
                mid_check_seen=seen,
                settings=settings,
            )
            if data.get('questions'):
                data['questions'] = [
                    _sanitize_generated_question_for_client(q, include_solution=False)
                    for q in data['questions']
                ]
            return {'success': True, 'data': data, **data}
        except MatrixBossError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.post('/matrices/{matrix_id}/checkpoint-submit')
    def post_matrix_checkpoint_submit(
        matrix_id: str,
        payload: MatrixCheckpointSubmitRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        try:
            data = submit_matrix_checkpoint_result(
                db,
                user_id=principal.user.id,
                matrix_id=matrix_id,
                cell_id=payload.cell_id,
                correct_count=payload.correct_count,
                total_count=payload.total_count,
            )
            return {'success': True, 'data': data, **data}
        except MatrixBossError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    # --- 2-TIER PIXEL CHAT, LOBBY TEMPLATES & STUDY RECEIPT (T188) ---

    @router.post('/groups/{group_id}/chat/messages')
    def post_group_chat_message_endpoint(
        group_id: str,
        payload: GroupPixelChatRequest,
        request: Request,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        settings: Settings = Depends(get_settings),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        store_map: dict[str, list[dict[str, Any]]] | None = getattr(
            request.app.state, 'group_pixel_chat', None
        )
        if store_map is None:
            store_map = {}
            request.app.state.group_pixel_chat = store_map
        try:
            msg = post_group_pixel_message(
                db,
                message_store=store_map,
                group_id=group_id,
                user=principal.user,
                phase=payload.phase,
                signal_key=payload.signal_key,
                text_vi=payload.text_vi,
            )
            redis_append_json_list(settings.redis_url, f'groupchat:{group_id}', msg)
            return {'success': True, 'data': {'message': msg}, 'message': msg}
        except PixelChatError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)

    @router.get('/groups/{group_id}/chat/messages')
    def get_group_chat_messages_endpoint(
        group_id: str,
        request: Request,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        settings: Settings = Depends(get_settings),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        try:
            require_group_member(db, group_id=group_id, user_id=principal.user.id)
        except PixelChatError as exc:
            raise _api_error(exc.status_code, exc.code, exc.message_vi)
        redis_items = redis_get_json_list(settings.redis_url, f'groupchat:{group_id}')
        if redis_items is not None:
            items = redis_items
        else:
            store_map: dict[str, list[dict[str, Any]]] = getattr(
                request.app.state, 'group_pixel_chat', {}
            )
            items = list(store_map.get(group_id, []))
        data = {'items': items, 'signals': ONE_TAP_SIGNALS}
        return {'success': True, 'data': data, **data}

    @router.get('/lobby/matrix-templates')
    def get_lobby_matrix_templates_endpoint(
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        _ = principal
        items = list_lobby_matrix_templates(db)
        return {'success': True, 'data': {'items': items}, 'items': items}

    @router.post('/shifts/receipt')
    def post_study_receipt_endpoint(
        payload: StudyReceiptRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
    ) -> dict[str, Any]:
        _ = principal
        receipt = build_study_receipt(
            shift_id=payload.shift_id,
            started_at_iso=payload.started_at_iso,
            ended_at_iso=payload.ended_at_iso,
            subject_label_vi=payload.subject_label_vi,
            matrix_title_vi=payload.matrix_title_vi,
            burned_minutes=payload.burned_minutes,
            correct_count=payload.correct_count,
            total_count=payload.total_count,
            broken_armor_cells=payload.broken_armor_cells,
            companions=payload.companions,
        )
        return {'success': True, 'data': {'receipt': receipt}, 'receipt': receipt}

    def _elo_rank_label_vi(elo_val: int) -> str:
        if elo_val < 920:
            return 'Khởi đầu'
        if elo_val < 1060:
            return 'Đồng'
        if elo_val < 1200:
            return 'Bạc'
        if elo_val < 1350:
            return 'Vàng'
        return 'Bạch kim'

    from pydantic import BaseModel, Field

    class RankLedgerEntryIn(BaseModel):
        idempotencyKey: str = Field(..., min_length=4, max_length=128)
        subject: str = Field('TOAN', max_length=32)
        mode: str = Field('quick_practice', max_length=48)
        itemId: str = Field('', max_length=120)
        tier: int = Field(2, ge=1, le=4)
        assisted: bool = False
        rapidGuess: bool = False
        correct: bool = False
        elapsedMs: int = Field(0, ge=0, le=3_600_000)
        deltaElo: int = Field(0, ge=-200, le=200)
        eloAfter: int = Field(1000, ge=400, le=2600)

    class RankLedgerSyncBatchIn(BaseModel):
        entries: list[RankLedgerEntryIn] = Field(default_factory=list, max_length=200)

    @router.post('/sync/rank-ledger')
    def post_sync_rank_ledger(
        payload: RankLedgerSyncBatchIn,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        from app.db.models import PlayerRankProjection, RankLedger

        uid = principal.user.id
        inserted = 0
        skipped = 0
        seen_idem: set[str] = set()
        proj_cache: dict[tuple[str, str], PlayerRankProjection] = {}
        for ev in payload.entries:
            if ev.idempotencyKey in seen_idem:
                skipped += 1
                continue
            existing = db.scalar(
                select(RankLedger.id).where(
                    RankLedger.user_id == uid,
                    RankLedger.idempotency_key == ev.idempotencyKey,
                )
            )
            if existing is not None:
                skipped += 1
                seen_idem.add(ev.idempotencyKey)
                continue
            seen_idem.add(ev.idempotencyKey)
            mode_clean = (ev.mode or 'quick_practice').strip().lower()
            track = 'pvp' if mode_clean.startswith('team_pvp') else 'mastery'
            subj_raw = canonical_subject_code(ev.subject or 'TOAN')
            proj_subj = 'GLOBAL' if track == 'pvp' else subj_raw
            row = RankLedger(
                user_id=uid,
                track=track,
                subject_code=subj_raw,
                mode=mode_clean,
                item_id=ev.itemId,
                difficulty_tier=ev.tier,
                assisted=ev.assisted,
                rapid_guess=ev.rapidGuess,
                correct=ev.correct,
                elapsed_ms=ev.elapsedMs,
                delta_elo=0 if (ev.assisted or ev.rapidGuess) else ev.deltaElo,
                elo_after=ev.eloAfter,
                idempotency_key=ev.idempotencyKey,
            )
            db.add(row)
            pkey = (track, proj_subj)
            proj = proj_cache.get(pkey)
            if proj is None:
                proj = db.scalar(
                    select(PlayerRankProjection).where(
                        PlayerRankProjection.user_id == uid,
                        PlayerRankProjection.track == track,
                        PlayerRankProjection.subject_code == proj_subj,
                    )
                )
                if proj is None:
                    proj = PlayerRankProjection(
                        user_id=uid,
                        track=track,
                        subject_code=proj_subj,
                        elo_rating=1000,
                        peak_elo=1000,
                        attempts_count=0,
                        wins=0,
                        losses=0,
                    )
                    db.add(proj)
                proj_cache[pkey] = proj
            if not ev.assisted and not ev.rapidGuess:
                proj.elo_rating = max(400, min(2600, proj.elo_rating + ev.deltaElo))
                proj.peak_elo = max(proj.peak_elo, proj.elo_rating)
                proj.attempts_count += 1
                if ev.correct:
                    proj.wins += 1
                else:
                    proj.losses += 1
            inserted += 1
        db.commit()
        data = {'inserted': inserted, 'skipped': skipped}
        return {'success': True, 'data': data, **data}

    @router.get('/sync/rank-summary')
    def get_sync_rank_summary(
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        from app.db.models import PlayerRankProjection

        rows = list(
            db.scalars(
                select(PlayerRankProjection).where(
                    PlayerRankProjection.user_id == principal.user.id
                )
            )
        )
        pvp_elo = 1000
        mastery_by_subj: dict[str, dict[str, Any]] = {}
        for r in rows:
            if r.track == 'pvp':
                pvp_elo = int(r.elo_rating)
            else:
                mastery_by_subj[r.subject_code] = {
                    'elo': int(r.elo_rating),
                    'peakElo': int(r.peak_elo),
                    'rankVi': _elo_rank_label_vi(int(r.elo_rating)),
                    'attempts': int(r.attempts_count),
                    'wins': int(r.wins),
                    'losses': int(r.losses),
                }
        data = {
            'pvpElo': pvp_elo,
            'pvpRankVi': _elo_rank_label_vi(pvp_elo),
            'masteryBySubject': mastery_by_subj,
        }
        return {'success': True, 'data': data, **data}

    _DAILY_QUESTS_CANONICAL: dict[str, dict[str, Any]] = {
        'practice_3': {'title': 'Làm 3 câu luyện hoặc chuông sáng', 'target': 3, 'rewardCoins': 15},
        'solo_focus': {'title': 'Chốt 1 ca học tập trung', 'target': 1, 'rewardCoins': 25},
        'arena_match': {'title': 'Chơi 1 trận Đua nhóm hoặc Boss', 'target': 1, 'rewardCoins': 20},
    }

    def _default_vn_date() -> str:
        from datetime import timedelta, timezone

        return datetime.now(timezone(timedelta(hours=7))).strftime('%Y-%m-%d')

    class DailyQuestClaimIn(BaseModel):
        localDate: str = Field('', max_length=16)
        questId: str = Field(..., min_length=2, max_length=48)
        progress: int | None = Field(None, ge=0, le=1000)

    def _ensure_daily_quest_rows(db: Session, uid: str, local_date: str) -> list[Any]:
        from app.db.models import DailyQuestInstance

        rows = list(
            db.scalars(
                select(DailyQuestInstance).where(
                    DailyQuestInstance.user_id == uid,
                    DailyQuestInstance.local_date == local_date,
                )
            )
        )
        by_id = {r.quest_id: r for r in rows}
        created = False
        for qid, meta in _DAILY_QUESTS_CANONICAL.items():
            if qid not in by_id:
                row = DailyQuestInstance(
                    user_id=uid,
                    local_date=local_date,
                    quest_id=qid,
                    progress=0,
                    target=int(meta['target']),
                    reward_coins=int(meta['rewardCoins']),
                    claimed=False,
                )
                db.add(row)
                by_id[qid] = row
                created = True
        if created:
            db.commit()
        return [by_id[qid] for qid in _DAILY_QUESTS_CANONICAL]

    @router.get('/sync/daily-quests')
    def get_sync_daily_quests(
        localDate: str = Query('', max_length=16),
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        date_key = (localDate or '').strip() or _default_vn_date()
        rows = _ensure_daily_quest_rows(db, principal.user.id, date_key)
        quests = [
            {
                'questId': r.quest_id,
                'title': _DAILY_QUESTS_CANONICAL.get(r.quest_id, {}).get('title', r.quest_id),
                'progress': int(r.progress),
                'target': int(r.target),
                'rewardCoins': int(r.reward_coins),
                'claimed': bool(r.claimed),
            }
            for r in rows
        ]
        data = {'localDate': date_key, 'quests': quests}
        return {'success': True, 'data': data, **data}

    @router.post('/sync/daily-quests/claim')
    def post_sync_daily_quest_claim(
        payload: DailyQuestClaimIn,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> dict[str, Any]:
        from app.db.models import DailyQuestInstance, UserWallet, WalletLedger, utc_now

        qid = payload.questId.strip()
        if qid not in _DAILY_QUESTS_CANONICAL:
            raise HTTPException(status_code=404, detail='Không tìm thấy nhiệm vụ hằng ngày này.')
        date_key = (payload.localDate or '').strip() or _default_vn_date()
        uid = principal.user.id
        _ensure_daily_quest_rows(db, uid, date_key)
        row = db.scalar(
            select(DailyQuestInstance).where(
                DailyQuestInstance.user_id == uid,
                DailyQuestInstance.local_date == date_key,
                DailyQuestInstance.quest_id == qid,
            )
        )
        if row is None:
            raise HTTPException(status_code=404, detail='Không tìm thấy nhiệm vụ hằng ngày này.')
        if payload.progress is not None:
            row.progress = max(int(row.progress), min(int(row.target), int(payload.progress)))
        if row.claimed:
            wallet = db.get(UserWallet, uid)
            data = {
                'questId': qid,
                'localDate': date_key,
                'claimed': False,
                'alreadyClaimed': True,
                'rewardCoins': 0,
                'coins': int(wallet.coins) if wallet is not None else 30,
            }
            return {'success': True, 'data': data, **data}
        if int(row.progress) < int(row.target):
            db.commit()
            raise HTTPException(status_code=400, detail='Nhiệm vụ chưa đủ tiến độ để nhận Xu.')
        idem_key = f'daily_quest:{date_key}:{qid}'
        existing_ledger = db.scalar(
            select(WalletLedger.id).where(
                WalletLedger.user_id == uid,
                WalletLedger.idempotency_key == idem_key,
            )
        )
        wallet = db.get(UserWallet, uid)
        if wallet is None:
            wallet = UserWallet(user_id=uid, coins=30)
            db.add(wallet)
            db.flush()
        row.claimed = True
        row.claimed_at = utc_now()
        reward = int(row.reward_coins)
        if existing_ledger is None:
            wallet.coins = int(wallet.coins) + reward
            db.add(
                WalletLedger(
                    user_id=uid,
                    currency='coins',
                    delta=reward,
                    reason=f'Nhiệm vụ ngày: {qid}',
                    source_type='daily_quest',
                    source_id=f'{date_key}:{qid}',
                    idempotency_key=idem_key,
                )
            )
        db.commit()
        data = {
            'questId': qid,
            'localDate': date_key,
            'claimed': True,
            'alreadyClaimed': False,
            'rewardCoins': reward if existing_ledger is None else 0,
            'coins': int(wallet.coins),
        }
        return {'success': True, 'data': data, **data}

    from app.routes.v1_adaptive import create_adaptive_router
    router.include_router(create_adaptive_router(get_db=get_db, get_current_user=get_current_user))

    return router
