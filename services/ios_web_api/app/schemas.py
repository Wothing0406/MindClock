from __future__ import annotations

import re
from typing import Literal
from pydantic import BaseModel, Field, field_validator

_HHMM_RE = re.compile(r'^(?:[01]\d|2[0-3]):[0-5]\d$')


class RegisterRequest(BaseModel):
    email: str = Field(min_length=5, max_length=254)
    password: str = Field(min_length=8, max_length=128)
    alias: str = Field(default='', max_length=60)
    grade_band: str = Field(default='Lớp 12', alias='gradeBand', max_length=24)
    selected_subjects: list[str] = Field(
        default_factory=lambda: ['TOAN', 'VAT_LY', 'HOA_HOC'],
        alias='selectedSubjects',
        max_length=12,
    )

    model_config = {'populate_by_name': True}


class LoginRequest(BaseModel):
    email: str = Field(min_length=5, max_length=254)
    password: str = Field(min_length=1, max_length=128)


class GoogleAuthRequest(BaseModel):
    id_token: str = Field(alias='idToken', min_length=16, max_length=4096)
    alias: str = Field(default='', max_length=60)

    model_config = {'populate_by_name': True}


class EmailVerifyCodeRequest(BaseModel):
    code: str = Field(min_length=6, max_length=12)


class ForgotPasswordRequest(BaseModel):
    email: str = Field(min_length=5, max_length=254)


class ResetPasswordRequest(BaseModel):
    email: str = Field(min_length=5, max_length=254)
    code: str = Field(min_length=6, max_length=12)
    new_password: str = Field(alias='newPassword', min_length=8, max_length=128)

    model_config = {'populate_by_name': True}


class ChangePasswordRequest(BaseModel):
    current_password: str = Field(alias='currentPassword', min_length=1, max_length=128)
    new_password: str = Field(alias='newPassword', min_length=8, max_length=128)

    model_config = {'populate_by_name': True}


class RefreshRequest(BaseModel):
    refresh_token: str = Field(default='', alias='refreshToken', max_length=2048)

    model_config = {'populate_by_name': True}


class HandoffRedeemRequest(BaseModel):
    code: str = Field(default='', max_length=16)
    token: str = Field(default='', max_length=256)


class AlarmUpsertBody(BaseModel):
    local_time: str = Field(alias='localTime')
    weekdays: list[int] = Field(default_factory=lambda: [1, 2, 3, 4, 5, 6, 7])
    enabled: bool = True
    label: str = Field(default='Báo thức học bài', max_length=80)
    subject_code: str = Field(default='TOAN', alias='subjectCode', max_length=32)
    challenge_mode: Literal['short_review', 'mini_quiz', 'normal'] = Field(
        default='short_review', alias='challengeMode'
    )
    snooze_minutes: int | None = Field(default=None, alias='snoozeMinutes', ge=1, le=30)
    time_zone: str = Field(default='Asia/Ho_Chi_Minh', alias='timeZone', max_length=64)

    model_config = {'populate_by_name': True}

    @field_validator('local_time')
    @classmethod
    def _check_hhmm(cls, v: str) -> str:
        clean = v.strip()
        if not _HHMM_RE.match(clean):
            raise ValueError('Giờ báo thức cần đúng định dạng HH:MM (00:00 - 23:59).')
        return clean

    @field_validator('weekdays')
    @classmethod
    def _check_weekdays(cls, days: list[int]) -> list[int]:
        return sorted({int(d) for d in days if 1 <= int(d) <= 7})


class AlarmIosStatusBody(BaseModel):
    status: Literal['not_installed', 'pending_confirm', 'synced']


class GroupCreateBody(BaseModel):
    name: str = Field(min_length=2, max_length=60)
    pet_name: str = Field(default='Mầm Sáng', alias='petName', min_length=1, max_length=40)

    model_config = {'populate_by_name': True}


class GroupJoinByCodeBody(BaseModel):
    group_code: str = Field(alias='groupCode', min_length=4, max_length=12)

    model_config = {'populate_by_name': True}


class GroupInviteRespondBody(BaseModel):
    decision: Literal['accept', 'decline']


class GroupScheduleCreateBody(BaseModel):
    local_time: str = Field(alias='localTime')
    weekdays: list[int] = Field(default_factory=lambda: [1, 2, 3, 4, 5, 6, 7])
    subject_code: str = Field(default='TOAN', alias='subjectCode', max_length=32)
    label: str = Field(default='Hẹn học nhóm', max_length=100)
    stake_coins: int = Field(default=20, alias='stakeCoins', ge=0, le=100)

    model_config = {'populate_by_name': True}

    @field_validator('local_time')
    @classmethod
    def _validate_time(cls, v: str) -> str:
        clean = v.strip()
        if not _HHMM_RE.match(clean):
            raise ValueError('Giờ hẹn học cần đúng định dạng HH:MM.')
        return clean


class GroupScheduleAcceptBody(BaseModel):
    conflict_resolution: Literal['check', 'merge', 'shift_15m', 'replace'] = Field(
        default='check', alias='conflictResolution'
    )

    model_config = {'populate_by_name': True}


class ChallengeSubmitBody(BaseModel):
    alarm_id: str = Field(default='morning_default', alias='alarmId', max_length=64)
    question_id: str = Field(alias='questionId', min_length=1, max_length=96)
    client_attempt_id: str = Field(alias='clientAttemptId', min_length=4, max_length=96)
    chosen_option_index: int | None = Field(default=None, alias='chosenOptionIndex')
    true_false_choices: list[bool] | None = Field(default=None, alias='trueFalseChoices')
    short_answer_text: str | None = Field(default=None, alias='shortAnswerText', max_length=32)

    model_config = {'populate_by_name': True}


class FocusShiftStartBody(BaseModel):
    subject_code: str = Field(alias='subjectCode', min_length=2, max_length=32)
    topic_id: str = Field(alias='topicId', min_length=2, max_length=64)
    topic_label_vi: str = Field(default='', alias='topicLabelVi', max_length=120)
    planned_minutes: int = Field(default=25, alias='plannedMinutes', ge=5, le=120)

    model_config = {'populate_by_name': True}


class FocusShiftAnswerItem(BaseModel):
    question_id: str = Field(alias='questionId', min_length=1, max_length=96)
    chosen_option_index: int | None = Field(default=None, alias='chosenOptionIndex')
    true_false_choices: list[bool] | None = Field(default=None, alias='trueFalseChoices')
    short_answer_text: str | None = Field(default=None, alias='shortAnswerText', max_length=32)

    model_config = {'populate_by_name': True}


class FocusShiftSubmitBody(BaseModel):
    answers: list[FocusShiftAnswerItem] = Field(default_factory=list, max_length=5)
    elapsed_seconds: int = Field(default=0, alias='elapsedSeconds', ge=0, le=600)

    model_config = {'populate_by_name': True}


class MistakeBountyCreateBody(BaseModel):
    question_id: str = Field(alias='questionId', min_length=1, max_length=96)
    note_vi: str = Field(default='', alias='noteVi', max_length=200)

    model_config = {'populate_by_name': True}


class MistakeBountyRescueBody(BaseModel):
    chosen_option_index: int | None = Field(default=None, alias='chosenOptionIndex')
    true_false_choices: list[bool] | None = Field(default=None, alias='trueFalseChoices')
    short_answer_text: str | None = Field(default=None, alias='shortAnswerText', max_length=32)
    explanation_vi: str = Field(alias='explanationVi', min_length=8, max_length=300)

    model_config = {'populate_by_name': True}


class IcloudShortcutLinkBody(BaseModel):
    icloud_url: str = Field(default='', alias='icloudUrl', max_length=512)
    shortcut_key: str = Field(default='alarm_sync', alias='shortcutKey', max_length=40)

    model_config = {'populate_by_name': True}
