"""Routes cho 4-NPC Dialogue Arbiter (`POST /v1/npc/arbiter/turn`)."""

from __future__ import annotations

from typing import Any, Callable

from fastapi import APIRouter, Depends
from pydantic import BaseModel, Field

from app.auth.verify_token import AuthenticatedPrincipal
from app.services.npc_dialogue_arbiter import DEFAULT_NPC_ARBITER, NpcDialogueArbiter


class ArbiterCandidateEvent(BaseModel):
    npc_id: str = Field(alias='npcId', max_length=40)
    event_type: str = Field(default='KHOI_PACE', alias='eventType', max_length=40)
    trigger: str = Field(default='greeting', max_length=40)
    message: str | None = Field(default=None, max_length=500)
    ai_candidate_line: str | None = Field(default=None, alias='aiCandidateLine', max_length=500)

    model_config = {'populate_by_name': True}


class NpcArbiterTurnRequest(BaseModel):
    npc_id: str | None = Field(default='khoi', alias='npcId', max_length=40)
    event_type: str = Field(default='DIRECT_USER_REPLY', alias='eventType', max_length=40)
    trigger: str = Field(default='greeting', max_length=40)
    message: str | None = Field(default=None, max_length=500)
    local_hour: int | None = Field(default=None, alias='localHour', ge=0, le=23)
    online_available: bool = Field(default=False, alias='onlineAvailable')
    ai_candidate_line: str | None = Field(default=None, alias='aiCandidateLine', max_length=500)
    candidate_events: list[ArbiterCandidateEvent] | None = Field(
        default=None, alias='candidateEvents', max_length=10
    )
    release_active: bool = Field(default=False, alias='releaseActive')

    model_config = {'populate_by_name': True}


def create_npc_arbiter_router(
    *,
    get_current_user: Callable[..., Any],
    arbiter: NpcDialogueArbiter | None = None,
) -> APIRouter:
    router = APIRouter(prefix='/v1/npc/arbiter', tags=['npc-arbiter'])
    svc = arbiter or DEFAULT_NPC_ARBITER

    @router.post('/turn')
    def arbiter_turn(
        payload: NpcArbiterTurnRequest,
        principal: AuthenticatedPrincipal = Depends(get_current_user),
    ) -> dict[str, Any]:
        candidates = (
            [item.model_dump(by_alias=True) for item in payload.candidate_events]
            if payload.candidate_events
            else None
        )
        result = svc.request_turn(
            user_id=principal.user.id,
            npc_id=payload.npc_id,
            event_type=payload.event_type,
            trigger=payload.trigger,
            message=payload.message,
            local_hour=payload.local_hour,
            online_available=payload.online_available,
            ai_candidate_line=payload.ai_candidate_line,
            candidate_events=candidates,
            release_active=payload.release_active,
        )
        return {'success': True, 'data': result, 'error': None}

    return router
