from typing import Any

from pydantic import BaseModel, ConfigDict, Field, model_validator


class ApiModel(BaseModel):
    model_config = ConfigDict(populate_by_name=True)


class ProfilePatchRequest(ApiModel):
    alias: str | None = None
    avatar_id: str | None = Field(default=None, alias='avatarId', max_length=40)
    custom_avatar_url: str | None = Field(default=None, alias='customAvatarUrl', max_length=120000)
    cafe_hero_id: str | None = Field(default=None, alias='cafeHeroId', max_length=48)
    confirmed_plan: dict[str, Any] | None = Field(default=None, alias='confirmedPlan')
    subject_levels: dict[str, str] | None = Field(default=None, alias='subjectLevels')
    study_level: str | None = Field(default=None, alias='studyLevel', max_length=24)
    grade_band: str | None = Field(default=None, alias='gradeLevel')
    selected_subjects: list[str] | None = Field(default=None, alias='selectedSubjects')
    goal_label: str | None = Field(default=None, alias='goalLabel')
    time_zone: str | None = Field(default=None, alias='timeZone')
    live_consent_granted: bool | None = Field(default=None, alias='liveConsentGranted')
    equipped_title_id: str | None = Field(default=None, alias='equippedTitleId', max_length=48)
    equipped_badge_id: str | None = Field(default=None, alias='equippedBadgeId', max_length=48)


class AlarmUpsertRequest(ApiModel):
    local_time: str = Field(alias='localTime', min_length=4, max_length=8)
    time_zone: str = Field(default='Asia/Ho_Chi_Minh', alias='timeZone')
    weekdays: list[int] = Field(default_factory=list)
    enabled: bool = True
    challenge_mode: str = Field(default='short_review', alias='challengeMode')
    snooze_minutes: int | None = Field(default=None, alias='snoozeMinutes')
    revision: int | None = None


class SessionCreateRequest(ApiModel):
    local_session_id: str = Field(alias='localSessionId', min_length=1, max_length=64)
    alarm_id: str = Field(default='primary_morning', alias='alarmId')
    question_id: str | None = Field(default=None, alias='questionId')
    local_date: str = Field(default='2026-11-14', alias='localDate')
    time_zone: str = Field(default='Asia/Ho_Chi_Minh', alias='timeZone')


class SessionEventRequest(ApiModel):
    event_type: str = Field(alias='eventType')
    occurred_at: str | None = Field(default=None, alias='occurredAt')
    version: int = 1


class SessionAnswerRequest(ApiModel):
    answer_value: str = Field(default='', alias='answerValue')
    reasoning_text: str = Field(default='', alias='reasoningText')
    selected_index: int | None = Field(default=None, alias='selectedIndex')
    quiz_answers: list[int] = Field(default_factory=list, alias='quizAnswers')


class SubjectMemoryPatchRequest(ApiModel):
    current_week: int | None = Field(default=None, alias='currentWeek', ge=1, le=35)
    current_chapter: str | None = Field(default=None, alias='currentChapter', max_length=160)
    current_topic: str | None = Field(default=None, alias='currentTopic', max_length=160)


class CommitmentBusyDayRequest(ApiModel):
    reason: str = Field(default='exam', min_length=2, max_length=64)
    local_date: str | None = Field(default=None, alias='localDate', max_length=10)


class SessionFeedbackRequest(ApiModel):
    attempt_id: str | None = Field(default=None, alias='attemptId')
    category: str | None = Field(default=None, max_length=64)
    comment: str | None = Field(default=None, max_length=400)
    reason: str | None = Field(default=None, max_length=400)


class TimetableSlotIn(ApiModel):
    weekday: int = Field(ge=1, le=7)
    subject_code: str = Field(alias='subjectCode', min_length=1, max_length=32)
    topic_id: str = Field(default='', alias='topicId', max_length=64)
    position: int = Field(default=0, ge=0, le=12)


class TimetablePutRequest(ApiModel):
    slots: list[TimetableSlotIn] = Field(default_factory=list, max_length=56)


class TimetableParseImageRequest(ApiModel):
    image_base64: str = Field(alias='imageBase64', min_length=10)
    mime_type: str = Field(default='image/jpeg', alias='mimeType')


class StudySessionCreateRequest(ApiModel):
    client_session_id: str = Field(alias='clientSessionId', min_length=1, max_length=64)
    task_title: str = Field(alias='taskTitle', min_length=1, max_length=160)
    subject_code: str | None = Field(default=None, alias='subjectCode')
    target_minutes: int = Field(default=25, alias='targetMinutes', ge=1, le=360)
    focus_level: str = Field(default='standard', alias='focusLevel')
    room_mode: str = Field(default='with_ai', alias='roomMode', max_length=24)
    cadence: str = Field(default='interval', max_length=24)
    started_at: str | None = Field(default=None, alias='startedAt')


class StudySessionFinishRequest(ApiModel):
    client_session_id: str | None = Field(default=None, alias='clientSessionId')
    final_status: str = Field(default='completed', alias='finalStatus')
    elapsed_wall_seconds: int = Field(default=0, alias='elapsedWallSeconds', ge=0)
    in_app_focus_seconds: int = Field(default=0, alias='inAppFocusSeconds', ge=0)
    ended_at: str | None = Field(default=None, alias='endedAt')
    notes_done: str = Field(default='', alias='notesDone', max_length=500)
    notes_stuck: str = Field(default='', alias='notesStuck', max_length=500)


class StudyHelpTurnIn(ApiModel):
    role: str
    content_vi: str = Field(alias='contentVi')
    next_question_vi: str | None = Field(default=None, alias='nextQuestionVi')


class StudyHelpRequest(ApiModel):
    client_session_id: str = Field(alias='clientSessionId', min_length=1, max_length=64)
    subject: str = 'general'
    grade: str | None = None
    task: str = Field(min_length=1, max_length=160)
    question_text: str = Field(alias='questionText', min_length=1, max_length=600)
    recent_turns: list[StudyHelpTurnIn] = Field(default_factory=list, alias='recentTurns')


class StudySpeechRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    text: str = Field(min_length=1, max_length=600)
    consent_granted: bool = Field(alias='consentGranted', strict=True)


class PersonalizedQuestionRequest(ApiModel):
    subject_code: str = Field(alias='subjectCode', min_length=1, max_length=32)
    grade_level: str | None = Field(default=None, alias='gradeLevel')
    topic_hint: str | None = Field(default=None, alias='topicHint', max_length=120)
    difficulty: int = Field(default=1, ge=1, le=3)
    stage: str = Field(default='applied', pattern=r'^(foundational|applied|advanced)$')
    seed_question_id: str | None = Field(default=None, alias='seedQuestionId', max_length=64)
    save_to_bank: bool = Field(default=True, alias='saveToBank')


class LiveTokenRequest(ApiModel):
    session_id: str | None = Field(default=None, alias='sessionId')
    subject_code: str = Field(default='TOAN', alias='subjectCode')
    grade_level: str | None = Field(default=None, alias='gradeLevel')
    task_title: str = Field(default='Ôn tập cá nhân', alias='taskTitle', max_length=160)
    response_modality: str = Field(default='AUDIO', alias='responseModality')
    consent_granted: bool = Field(default=False, alias='consentGranted')


class ConsentUpdateRequest(ApiModel):
    scope: str = Field(min_length=1, max_length=48)
    granted: bool
    version: str = '2026-11'
    extra: dict[str, Any] | None = None


class PvpMatchmakeRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')

    champion_id: str = Field(alias='championId')
    subject_code: str = Field(alias='subjectCode')
    grade_band: str = Field(alias='gradeBand')
    curriculum: str = Field(default='gdpt_2018')


class PvpRoundSubmitRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')

    answer_text: str = Field(alias='answerText')
    reasoning_text: str = Field(alias='reasoningText')


class PvpRoundActionRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')

    action_type: str = Field(default='basic', alias='actionType')


class FriendRequestCreate(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')

    receiver_user_id: str = Field(alias='receiverUserId', min_length=1, max_length=36)
    message_vi: str = Field(default='', alias='messageVi', max_length=160)


class FriendRespondRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')

    decision: str = Field(pattern='^(accept|decline|cancel)$')


class UserBlockRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')

    blocked_user_id: str = Field(alias='blockedUserId', min_length=1, max_length=36)
    reason: str = Field(default='', max_length=120)


class StudyRoomCreateRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')

    title: str = Field(min_length=2, max_length=80)
    subject_code: str = Field(default='TOAN', alias='subjectCode', min_length=1, max_length=32)
    grade_band: str = Field(default='Lớp 11', alias='gradeLevel', min_length=1, max_length=40)
    target_level: str = Field(default='basic', alias='targetLevel', max_length=24)
    visibility: str = Field(default='public', pattern='^(public|invite_only)$')
    max_members: int = Field(default=4, alias='maxMembers', ge=2, le=8)
    ai_companion_enabled: bool = Field(default=True, alias='aiCompanionEnabled')
    ttl_minutes: int = Field(default=240, alias='ttlMinutes', ge=5, le=720)


class StudyRoomJoinRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')

    room_code: str | None = Field(default=None, alias='roomCode', max_length=12)
    invite_token: str | None = Field(default=None, alias='inviteToken', max_length=256)
    mic_enabled: bool = Field(default=False, alias='micEnabled')
    cam_enabled: bool = Field(default=False, alias='camEnabled')
    status_note: str = Field(default='Đang tập trung', alias='statusNote', max_length=80)


class StudyRoomLeaveRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')

    transfer_host: bool = Field(default=False, alias='transferHost')


class StudyRoomHeartbeatRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')

    status_note: str | None = Field(default=None, alias='statusNote', max_length=80)


class StudyRoomInviteCreateRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')

    ttl_minutes: int = Field(default=30, alias='ttlMinutes', ge=1, le=240)
    max_uses: int = Field(default=8, alias='maxUses', ge=1, le=32)


class StudyRoomInviteRedeemRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')

    invite_token: str = Field(alias='inviteToken', min_length=8, max_length=256)
    status_note: str = Field(default='Đang tập trung', alias='statusNote', max_length=80)


class StudyRoomSettingsPatchRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    title: str | None = Field(default=None, min_length=2, max_length=80)
    max_members: int | None = Field(default=None, alias='maxMembers', ge=2, le=8)
    visibility: str | None = Field(default=None, pattern='^(public|invite_only)$')
    ai_companion_enabled: bool | None = Field(default=None, alias='aiCompanionEnabled')

    @model_validator(mode='after')
    def nonempty_patch(self):
        if not self.model_fields_set or any(getattr(self, key) is None for key in self.model_fields_set):
            raise ValueError('Provide at least one non-null setting')
        if self.title is not None:
            self.title = self.title.strip()
            if len(self.title) < 2:
                raise ValueError('Room title must contain at least two characters')
        return self


class StudyRoomMediaPatchRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')

    mic_enabled: bool | None = Field(default=None, alias='micEnabled')
    cam_enabled: bool | None = Field(default=None, alias='camEnabled')
    ai_companion_enabled: bool | None = Field(default=None, alias='aiCompanionEnabled')
    status_note: str | None = Field(default=None, alias='statusNote', max_length=80)


class StudyAiMatchRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')

    subject_code: str | None = Field(default=None, alias='subjectCode', max_length=32)
    grade_band: str | None = Field(default=None, alias='gradeLevel', max_length=40)
    target_level: str | None = Field(default=None, alias='targetLevel', max_length=24)


class CommitmentGroupCreateRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    name: str = Field(min_length=2, max_length=60)
    pet_name: str = Field(default='Mầm', alias='petName', min_length=1, max_length=40)


class CommitmentGroupInviteRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    recipient_user_id: str = Field(alias='recipientUserId', min_length=1, max_length=36)


class CommitmentGroupDecisionRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    decision: str = Field(pattern='^(accept|decline|reject)$')


class CommitmentGroupJoinRequestCreate(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    group_code: str = Field(alias='groupCode', min_length=4, max_length=12)


class CommitmentGroupScheduleCreateRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    local_time: str = Field(alias='localTime', pattern=r'^(?:[01]\d|2[0-3]):[0-5]\d$')
    weekdays: list[int] = Field(default_factory=lambda: [1, 2, 3, 4, 5, 6, 7])
    subject_code: str = Field(default='TOAN', alias='subjectCode', max_length=32)
    label: str = Field(default='Hẹn học nhóm', max_length=120)
    stake_coins: int = Field(default=20, alias='stakeCoins', ge=0, le=100)


class CommitmentGroupBountyCreateRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    subject_code: str = Field(default='TOAN', alias='subjectCode', max_length=32)
    topic_label_vi: str = Field(default='Câu hỏi cần gỡ rối', alias='topicLabelVi', max_length=120)
    question_id: str = Field(alias='questionId', min_length=1, max_length=96)
    prompt_excerpt: str = Field(alias='promptExcerpt', min_length=4, max_length=500)
    options: list[str] = Field(default_factory=list, max_length=6)
    correct_index: int | None = Field(default=None, alias='correctIndex', ge=0, le=5)
    short_answer_canonical: str | None = Field(default=None, alias='shortAnswerCanonical', max_length=32)


class CommitmentGroupBountyRescueRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    chosen_option_index: int | None = Field(default=None, alias='chosenOptionIndex', ge=0, le=5)
    true_false_choices: list[bool] | None = Field(default=None, alias='trueFalseChoices', max_length=4)
    short_answer_text: str | None = Field(default=None, alias='shortAnswerText', max_length=32)
    explanation_vi: str = Field(default='Gợi ý ngắn gọn từng bước giải đúng.', alias='explanationVi', min_length=2, max_length=300)


class AuthRegisterRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    email: str = Field(min_length=3, max_length=254)
    password: str = Field(min_length=8, max_length=128)
    alias: str | None = Field(default=None, max_length=80)


class AuthLoginRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    email: str = Field(min_length=3, max_length=254)
    password: str = Field(min_length=1, max_length=128)


class AuthRefreshRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    refresh_token: str = Field(alias='refreshToken', min_length=10, max_length=2048)


class AuthGoogleRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    id_token: str = Field(alias='idToken', min_length=20, max_length=4096)
    alias: str | None = Field(default=None, max_length=80)


class DailyReportSubmitRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    tasks_completed: int = Field(default=0, alias='tasksCompleted', ge=0, le=50)
    feeling: str = Field(default='steady', pattern=r'^(focused|steady|tired)$')
    reflection_note: str = Field(default='', alias='reflectionNote', max_length=400)


class CafeNpcTurnIn(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    role: str = Field(pattern=r'^(user|assistant|npc)$')
    content_vi: str = Field(alias='contentVi', min_length=1, max_length=400)


class CafePlayerContextIn(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    win_streak: int = Field(default=0, alias='winStreak', ge=0, le=500)
    study_streak_days: int = Field(default=0, alias='studyStreakDays', ge=0, le=1000)
    consecutive_wrong: int = Field(default=0, alias='consecutiveWrong', ge=0, le=100)
    days_inactive: int = Field(default=0, alias='daysInactive', ge=0, le=365)
    just_defeated_boss_id: str | None = Field(default=None, alias='justDefeatedBossId', max_length=64)
    just_defeated_boss_level: int = Field(default=0, alias='justDefeatedBossLevel', ge=0, le=100)
    active_party_size: int = Field(default=1, alias='activePartySize', ge=1, le=6)
    last_battle_result: str | None = Field(default=None, alias='lastBattleResult', max_length=32)


class CafeNpcAskRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    npc_id: str = Field(alias='npcId', min_length=2, max_length=48)
    grade_level: str | None = Field(default=None, alias='gradeLevel', max_length=40)
    subject_code: str | None = Field(default=None, alias='subjectCode', max_length=32)
    question_text: str = Field(alias='questionText', min_length=1, max_length=600)
    recent_turns: list[CafeNpcTurnIn] = Field(default_factory=list, alias='recentTurns', max_length=6)
    image_base64: str | None = Field(default=None, alias='imageBase64', max_length=2800000)
    include_audio: bool = Field(default=False, alias='includeAudio')
    player_context: CafePlayerContextIn | None = Field(default=None, alias='playerContext')


class CafeNpcDynamicLinesRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    npc_id: str = Field(alias='npcId', min_length=2, max_length=48)
    grade_level: str | None = Field(default=None, alias='gradeLevel', max_length=40)
    subject_code: str | None = Field(default=None, alias='subjectCode', max_length=32)
    scenarios: list[str] = Field(
        default_factory=lambda: [
            'cafe_greeting',
            'deep60_pass',
            'deep60_fail',
            'break5m_ask',
            'break5m_nag',
            'milk_tea_hero',
        ],
        max_length=8,
    )




class WalletEarnRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    source_type: str = Field(alias='sourceType', pattern=r'^(burn_clock|boss_victory|group_study)$')
    source_id: str = Field(alias='sourceId', min_length=1, max_length=64)
    duration_minutes: int = Field(default=25, alias='durationMinutes', ge=1, le=240)
    idempotency_key: str | None = Field(default=None, alias='idempotencyKey', min_length=4, max_length=96)


class WalletBuyItemRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    item_type: str = Field(alias='itemType', pattern=r'^(break_ticket|streak_shield|cafe_item)$')
    pay_with: str = Field(default='coins', alias='payWith', pattern=r'^(coins|stars)$')
    cost_override: int | None = Field(default=None, alias='costOverride', ge=5, le=500)
    item_name: str | None = Field(default=None, alias='itemName', max_length=80)
    idempotency_key: str | None = Field(default=None, alias='idempotencyKey', min_length=4, max_length=96)


class WalletUseBreakTicketRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    session_id: str | None = Field(default=None, alias='sessionId', max_length=64)
    use_coins_directly: bool = Field(default=False, alias='useCoinsDirectly')
    idempotency_key: str | None = Field(default=None, alias='idempotencyKey', min_length=4, max_length=96)


class CafeChannelJoinRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    channel_id: str | None = Field(default=None, alias='channelId', max_length=32)
    peer_id: str | None = Field(default=None, alias='peerId', max_length=48)
    alias: str = Field(default='Học sinh', max_length=40)
    hero_id: str = Field(default='an-nhien', alias='heroId', max_length=40)
    grade_level: str = Field(default='Lớp 12', alias='gradeLevel', max_length=24)
    preferred_zone: str | None = Field(default=None, alias='preferredZone', max_length=32)


class LearningAttemptRecordRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    question_id: str = Field(alias='questionId', min_length=2, max_length=96)
    subject_code: str = Field(alias='subjectCode', min_length=2, max_length=32)
    grade_band: str = Field(default='Lớp 12', alias='gradeBand', max_length=24)
    topic_id: str = Field(alias='topicId', min_length=2, max_length=96)
    topic_title_vi: str = Field(default='', alias='topicTitleVi', max_length=160)
    is_correct: bool = Field(alias='isCorrect')
    focus_minutes_delta: int = Field(default=0, alias='focusMinutesDelta', ge=0, le=180)


class MorningDeckPrepareRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    target_date: str = Field(default='', alias='targetDate', max_length=16)
    subject_code: str = Field(default='TOAN', alias='subjectCode', max_length=32)
    grade_level: str = Field(default='Lớp 12', alias='gradeLevel', max_length=24)
    deck_size: int = Field(default=4, alias='deckSize', ge=1, le=8)


class ExamGenerateRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    subject_code: str = Field(default='TOAN', alias='subjectCode', min_length=2, max_length=32)
    grade_level: str = Field(default='Lớp 12', alias='gradeLevel', max_length=24)
    topic_id: str | None = Field(default='', alias='topicId', max_length=96)
    force_review_studied: bool = Field(default=False, alias='forceReviewStudied')
    prefer_live_gemini: bool | None = Field(default=None, alias='preferLiveGemini')
    player_level: int = Field(default=1, alias='playerLevel', ge=1, le=200)
    boss_level: int = Field(default=1, alias='bossLevel', ge=1, le=100)
    weak_topics: list[str] = Field(default_factory=list, alias='weakTopics', max_length=20)
    question_count: int | None = Field(default=None, alias='questionCount', ge=1, le=40)
    exclude_question_ids: list[str] = Field(
        default_factory=list, alias='excludeQuestionIds', max_length=120
    )
    mcq_only: bool = Field(default=False, alias='mcqOnly')
    adaptive_mode: str = Field(
        default='transition', alias='adaptiveMode', pattern=r'^(transition|standard)$'
    )
    timed_exam: bool = Field(default=False, alias='timedExam')
    pacing_scope: str = Field(
        default='auto',
        alias='pacingScope',
        pattern=r'^(auto|hk1|hk2|full_year)$',
    )
    school_week: int | None = Field(default=None, alias='schoolWeek', ge=1, le=37)
    matrix_id: str | None = Field(default=None, alias='matrixId', max_length=64)
    include_solution_for_practice: bool = Field(
        default=False, alias='includeSolutionForPractice'
    )

    @model_validator(mode='after')
    def validate_subject_question_count(self):
        if self.question_count is not None and self.question_count > 28:
            if self.subject_code.strip().upper() not in {'TIENG_ANH', 'ENGLISH'}:
                raise ValueError('Môn này hỗ trợ tối đa 28 câu.')
        return self


class BossEncounterRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    subject_code: str = Field(default='TOAN', alias='subjectCode', min_length=2, max_length=32)
    grade_level: str = Field(default='Lớp 12', alias='gradeLevel', max_length=24)
    player_level: int = Field(default=1, alias='playerLevel', ge=1, le=200)
    boss_level: int = Field(default=1, alias='bossLevel', ge=1, le=100)
    weak_topics: list[str] = Field(default_factory=list, alias='weakTopics', max_length=20)
    question_count: int | None = Field(default=None, alias='questionCount', ge=1, le=28)
    exclude_question_ids: list[str] = Field(
        default_factory=list, alias='excludeQuestionIds', max_length=120
    )
    mcq_only: bool = Field(default=False, alias='mcqOnly')
    prefer_live_gemini: bool | None = Field(default=None, alias='preferLiveGemini')
    include_solution_for_practice: bool = Field(
        default=True, alias='includeSolutionForPractice'
    )


class ExamQuestionSubmissionItem(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    question_id: str = Field(alias='questionId', min_length=2, max_length=96)
    chosen_option_index: int | None = Field(
        default=None, alias='chosenOptionIndex', ge=0, le=3
    )
    true_false_choices: list[bool | None] | None = Field(
        default=None, alias='trueFalseChoices', max_length=4
    )
    short_answer_text: str | None = Field(
        default=None, alias='shortAnswerText', max_length=16
    )
    handwritten_image_base64: str | None = Field(
        default=None, alias='handwrittenImageBase64', max_length=4_500_000
    )
    handwritten_mime_type: str = Field(
        default='image/jpeg', alias='handwrittenMimeType', max_length=48
    )
    elapsed_ms: int | None = Field(default=None, alias='elapsedMs', ge=0, le=3_600_000)
    reasoning_note: str | None = Field(default=None, alias='reasoningNote', max_length=400)


class ExamGradeSheetRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    submissions: list[ExamQuestionSubmissionItem] = Field(min_length=1, max_length=40)
    blur_count: int | None = Field(default=None, alias='blurCount', ge=0, le=500)
    total_elapsed_ms: int | None = Field(default=None, alias='totalElapsedMs', ge=0, le=18_000_000)


class RaidRoomCreateRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    subject_code: str = Field(default='TOAN', alias='subjectCode', min_length=2, max_length=32)
    grade_level: str = Field(default='Lớp 12', alias='gradeLevel', max_length=24)
    boss_level: int = Field(default=1, alias='bossLevel', ge=1, le=20)
    mode: str = Field(default='coop', pattern=r'^(solo|coop|classroom)$')
    max_party_size: int = Field(default=4, alias='maxPartySize', ge=1, le=40)
    hero_id: str = Field(default='an-nhien', alias='heroId', max_length=48)
    class_id: str = Field(default='archer', alias='classId', max_length=32)
    question_count: int = Field(default=10, alias='questionCount', ge=5, le=30)
    fill_ai_party_to: int = Field(default=0, alias='fillAiPartyTo', ge=0, le=4)


class RaidJoinRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    hero_id: str = Field(default='gia-huy', alias='heroId', max_length=48)
    class_id: str = Field(default='archer', alias='classId', max_length=32)


class RaidUseItemRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    item_id: str = Field(alias='itemId', min_length=2, max_length=32)


class RaidReadyRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    is_ready: bool = Field(default=True, alias='isReady')


class RaidStartRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    prefer_live_gemini: bool | None = Field(default=None, alias='preferLiveGemini')


class RaidAnswerRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    question_index: int | None = Field(default=None, alias='questionIndex', ge=0, le=20)
    selected_index: int | None = Field(default=None, alias='selectedIndex', ge=0, le=3)
    tf_choices: list[bool] | None = Field(default=None, alias='tfChoices', max_length=4)
    short_answer_text: str | None = Field(default=None, alias='shortAnswerText', max_length=16)
    elapsed_ms: int | None = Field(default=None, alias='elapsedMs', ge=0, le=300_000)
    use_ultimate: bool = Field(default=False, alias='useUltimate')


class TeamPvpCreateRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    format_mode: str = Field(default='2v2', alias='formatMode', pattern=r'^(1v1|2v2|3v3)$')
    subject_code: str = Field(default='TOAN', alias='subjectCode', min_length=2, max_length=32)
    grade_level: str = Field(default='Lớp 12', alias='gradeLevel', max_length=24)
    hero_id: str = Field(default='an-nhien', alias='heroId', max_length=48)
    auto_fill_bots: bool = Field(default=False, alias='autoFillBots')
    ranked: bool = Field(default=False)


class TeamPvpJoinRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    hero_id: str = Field(default='gia-huy', alias='heroId', max_length=48)
    preferred_team: str | None = Field(default=None, alias='preferredTeam', pattern=r'^(ALPHA|OMEGA)$')
    is_ready: bool = Field(default=True, alias='isReady')


class TeamPvpStartRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    prefer_live_gemini: bool | None = Field(default=None, alias='preferLiveGemini')


class TeamPvpAnswerRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    question_index: int = Field(alias='questionIndex', ge=0, le=20)
    selected_index: int | None = Field(default=None, alias='selectedIndex', ge=0, le=3)
    tf_choices: list[bool] | None = Field(default=None, alias='tfChoices', max_length=4)
    short_answer_text: str | None = Field(default=None, alias='shortAnswerText', max_length=16)
    elapsed_ms: int | None = Field(default=None, alias='elapsedMs', ge=0, le=300_000)


class PersonaGreetingRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    actor_id: str = Field(alias='actorId', min_length=2, max_length=64)
    player_context: CafePlayerContextIn | None = Field(default=None, alias='playerContext')


class AiWorkBackupUpsertRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    client_backup_id: str = Field(alias='clientBackupId', min_length=2, max_length=120)
    task_type: str = Field(
        default='exam_draft',
        alias='taskType',
        pattern=r'^(exam_draft|exam_generate|tutor_ask|cafe_npc_ask|study_plan)$',
    )
    subject_code: str = Field(default='TOAN', alias='subjectCode', min_length=2, max_length=32)
    title_vi: str = Field(default='Bản lưu bài học', alias='titleVi', min_length=1, max_length=200)
    payload: dict[str, Any] = Field(default_factory=dict)
    status: str = Field(default='saved', pattern=r'^(saved|pending_resume)$')
    reason: str = Field(default='near_limit', pattern=r'^(near_limit|exhausted|manual_safe)$')


class MatrixParseRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    subject_code: str = Field(alias='subjectCode', min_length=2, max_length=32)
    grade_level: str = Field(default='Lớp 12', alias='gradeLevel', min_length=2, max_length=24)
    title_vi: str = Field(default='', alias='titleVi', max_length=190)
    raw_text: str = Field(alias='rawText', min_length=1, max_length=30000)
    source_kind: str = Field(default='text', alias='sourceKind', max_length=24)
    exam_date: str | None = Field(default=None, alias='examDate', max_length=16)


class MatrixConfirmRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    confirmed_cell_ids: list[str] = Field(alias='confirmedCellIds', min_length=1, max_length=20)


class MatrixShareGroupRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    group_id: str = Field(alias='groupId', min_length=2, max_length=64)


class SprintCreateRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    matrix_id: str = Field(alias='matrixId', min_length=2, max_length=64)
    alarm_time: str = Field(default='19:30', alias='alarmTime', min_length=4, max_length=8)
    start_date: str | None = Field(default=None, alias='startDate', max_length=16)
    exam_date: str | None = Field(default=None, alias='examDate', max_length=16)
    days_count: int | None = Field(default=None, alias='daysCount', ge=1, le=14)
    duration_minutes: int = Field(default=45, alias='durationMinutes', ge=15, le=120)
    title_vi: str = Field(default='', alias='titleVi', max_length=190)


class SprintEnrollRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    override_conflict: bool = Field(default=False, alias='overrideConflict')


class SprintRescheduleRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    day_index: int = Field(default=1, alias='dayIndex', ge=1, le=14)
    new_alarm_time: str = Field(alias='newAlarmTime', min_length=4, max_length=8)


class MatrixCheckpointRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    phase: str = Field(default='unlock', pattern=r'^(unlock|mid_check|end_test)$')
    shift_id: str = Field(default='', alias='shiftId', max_length=64)
    cell_id: str | None = Field(default=None, alias='cellId', max_length=64)
    deferred_paper: bool = Field(default=False, alias='deferredPaper')


class MatrixCheckpointSubmitRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    cell_id: str = Field(alias='cellId', min_length=2, max_length=64)
    correct_count: int = Field(alias='correctCount', ge=0, le=20)
    total_count: int = Field(alias='totalCount', ge=1, le=20)


class GroupPixelChatRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    phase: str = Field(default='pre_shift', pattern=r'^(pre_shift|focus_running|tea_break)$')
    signal_key: str | None = Field(default=None, alias='signalKey', max_length=24)
    text_vi: str = Field(default='', alias='textVi', max_length=300)


class StudyReceiptRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    shift_id: str = Field(alias='shiftId', min_length=1, max_length=64)
    started_at_iso: str = Field(alias='startedAtIso', min_length=8, max_length=48)
    ended_at_iso: str = Field(alias='endedAtIso', min_length=8, max_length=48)
    subject_label_vi: str = Field(default='Toán', alias='subjectLabelVi', max_length=64)
    matrix_title_vi: str = Field(default='', alias='matrixTitleVi', max_length=160)
    burned_minutes: int = Field(default=0, alias='burnedMinutes', ge=0, le=240)
    correct_count: int = Field(default=0, alias='correctCount', ge=0, le=100)
    total_count: int = Field(default=0, alias='totalCount', ge=0, le=100)
    broken_armor_cells: list[str] = Field(default_factory=list, alias='brokenArmorCells', max_length=20)
    companions: list[str] = Field(default_factory=list, alias='companions', max_length=12)


class MathVerifyRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    lhs: str = Field(min_length=1, max_length=240)
    rhs: str = Field(min_length=1, max_length=240)
    num_samples: int = Field(default=20, alias='numSamples', ge=1, le=50)
    timeout_s: float = Field(default=1.5, alias='timeoutS', ge=0.1, le=3.0)


class Fsrs6ReviewRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    rating: int = Field(ge=1, le=4)
    elapsed_days: float = Field(default=0.0, alias='elapsedDays', ge=0.0, le=3650.0)
    prev_stability: float | None = Field(default=None, alias='prevStability', ge=0.01, le=3650.0)
    prev_difficulty: float | None = Field(default=None, alias='prevDifficulty', ge=1.0, le=10.0)
    prev_reps: int = Field(default=0, alias='prevReps', ge=0, le=100000)
    prev_lapses: int = Field(default=0, alias='prevLapses', ge=0, le=100000)
    desired_retention: float = Field(default=0.90, alias='desiredRetention', ge=0.70, le=0.98)


class Fsrs6SubItemInput(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    key: str = Field(min_length=1, max_length=8)
    stability: float = Field(default=1.0, ge=0.05, le=3650.0)
    elapsed_days: float = Field(default=0.0, alias='elapsedDays', ge=0.0, le=3650.0)


class Fsrs6Part2OptimizeRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    sub_items: list[Fsrs6SubItemInput] = Field(alias='subItems', min_length=4, max_length=4)


class DualConsentRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    scope: str = Field(min_length=2, max_length=80)
    version: str = Field(min_length=1, max_length=32)
    student_granted: bool = Field(alias='studentGranted')
    guardian_granted: bool = Field(alias='guardianGranted')
    guardian_relation: str = Field(default='parent', alias='guardianRelation', max_length=32)


class SleepDayLogItem(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    bed_time: str = Field(alias='bedTime', pattern=r'^\d{2}:\d{2}$')
    wake_time: str = Field(alias='wakeTime', pattern=r'^\d{2}:\d{2}$')


class MctqAssessRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    school_bed_time: str = Field(alias='schoolBedTime', pattern=r'^\d{2}:\d{2}$')
    school_sleep_onset_latency_min: int = Field(default=15, alias='schoolSleepOnsetLatencyMin', ge=0, le=180)
    school_wake_time: str = Field(alias='schoolWakeTime', pattern=r'^\d{2}:\d{2}$')
    free_bed_time: str = Field(alias='freeBedTime', pattern=r'^\d{2}:\d{2}$')
    free_sleep_onset_latency_min: int = Field(default=15, alias='freeSleepOnsetLatencyMin', ge=0, le=180)
    free_wake_time: str = Field(alias='freeWakeTime', pattern=r'^\d{2}:\d{2}$')
    school_days_per_week: int = Field(default=5, alias='schoolDaysPerWeek', ge=1, le=6)
    recent_sleep_logs: list[SleepDayLogItem] = Field(default_factory=list, alias='recentSleepLogs', max_length=30)


class IfThenSleepPlanRequest(ApiModel):
    model_config = ConfigDict(populate_by_name=True, extra='forbid')
    trigger_cue: str = Field(alias='triggerCue', min_length=3, max_length=200)
    action_response: str = Field(alias='actionResponse', min_length=3, max_length=200)
    target_bed_time: str = Field(default='23:00', alias='targetBedTime', pattern=r'^\d{2}:\d{2}$')
