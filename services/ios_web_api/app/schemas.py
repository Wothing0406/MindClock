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

    model_config = {'populate_by_name': True}


class LoginRequest(BaseModel):
    email: str = Field(min_length=5, max_length=254)
    password: str = Field(min_length=1, max_length=128)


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
        uniq = sorted({int(d) for d in days if 1 <= int(d) <= 7})
        return uniq or [1, 2, 3, 4, 5, 6, 7]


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
