"""Routes học thích nghi Shifted-Logistic Elo + FSRS-6 DSR (`T222`).

Toàn bộ nhãn hiển thị trả ra thuần tiếng Việt tự nhiên (không lộ thuật ngữ kỹ thuật cấm).
Owner luôn lấy từ `principal.user_id` của token xác thực.
"""

from __future__ import annotations

from typing import Any, Callable

from fastapi import APIRouter, Depends, HTTPException, Query
from pydantic import BaseModel, Field
from sqlalchemy.orm import Session

from app.auth.verify_token import AuthenticatedPrincipal
from app.services.adaptive_elo import (
    get_adaptive_profile,
    get_adaptive_recommendation,
    record_adaptive_attempt,
)


class Part2SubItemPayload(BaseModel):
    key: str = Field(min_length=1, max_length=2)
    stability: float = Field(default=1.0, gt=0.0, le=3650.0)
    elapsedDays: float = Field(default=0.0, ge=0.0, le=3650.0)


class AdaptiveRecordAttemptRequest(BaseModel):
    subjectCode: str = Field(default='TOAN', min_length=2, max_length=32)
    topicCode: str = Field(default='tong_hop', min_length=1, max_length=128)
    questionFormat: str = Field(default='MCQ_4', min_length=2, max_length=32)
    isCorrect: bool
    difficultyTier: int = Field(default=2, ge=1, le=4)
    difficultyRating: float | None = Field(default=None, ge=600.0, le=2200.0)
    responseMs: int | None = Field(default=None, ge=0, le=3_600_000)
    hintCount: int = Field(default=0, ge=0, le=20)
    localHour: int | None = Field(default=None, ge=0, le=23)
    part2SubItems: list[Part2SubItemPayload] | None = None


def create_adaptive_router(
    *,
    get_db: Callable[..., Any],
    get_current_user: Callable[..., Any],
) -> APIRouter:
    router = APIRouter(prefix='/adaptive', tags=['adaptive'])

    @router.get('/profile')
    def read_adaptive_profile(
        subjectCode: str = Query(default='TOAN', min_length=2, max_length=32),
        localHour: int | None = Query(default=None, ge=0, le=23),
        db: Session = Depends(get_db),
        principal: AuthenticatedPrincipal = Depends(get_current_user),
    ) -> dict[str, Any]:
        data = get_adaptive_profile(
            db,
            user_id=principal.uid,
            subject_code=subjectCode,
            local_hour=localHour,
        )
        return {'success': True, 'data': data, **data}

    @router.post('/record-attempt')
    def post_adaptive_record_attempt(
        payload: AdaptiveRecordAttemptRequest,
        db: Session = Depends(get_db),
        principal: AuthenticatedPrincipal = Depends(get_current_user),
    ) -> dict[str, Any]:
        sub_items = (
            [item.model_dump() for item in payload.part2SubItems]
            if payload.part2SubItems is not None
            else None
        )
        if sub_items is not None and len(sub_items) != 4:
            raise HTTPException(
                status_code=422,
                detail={
                    'error': {
                        'code': 'INVALID_PART2_SUBITEMS',
                        'message': 'Câu Đúng/Sai cần đủ đúng 4 ý a, b, c, d.',
                    }
                },
            )
        data = record_adaptive_attempt(
            db,
            user_id=principal.uid,
            subject_code=payload.subjectCode,
            topic_code=payload.topicCode,
            question_format=payload.questionFormat,
            is_correct=payload.isCorrect,
            difficulty_tier=payload.difficultyTier,
            difficulty_rating=payload.difficultyRating,
            response_ms=payload.responseMs,
            hint_count=payload.hintCount,
            local_hour=payload.localHour,
            part2_sub_items=sub_items,
        )
        return {'success': True, 'data': data, **data}

    @router.get('/recommendation')
    def read_adaptive_recommendation(
        subjectCode: str = Query(default='TOAN', min_length=2, max_length=32),
        localHour: int | None = Query(default=None, ge=0, le=23),
        db: Session = Depends(get_db),
        principal: AuthenticatedPrincipal = Depends(get_current_user),
    ) -> dict[str, Any]:
        data = get_adaptive_recommendation(
            db,
            user_id=principal.uid,
            subject_code=subjectCode,
            local_hour=localHour,
        )
        return {'success': True, 'data': data, **data}

    return router
