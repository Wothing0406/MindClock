"""Thin router `/v1/game-cafe/*` exposing T223 Boss AI FSM & story summary on `services/api`."""

from __future__ import annotations

from typing import Any, Callable

from fastapi import APIRouter, Body, Depends

from app.auth.verify_token import AuthenticatedPrincipal
from app.services.boss_ai_engine import (
    BossPerception,
    PHASE_PROBE,
    SUBJECT_BOSS_ROSTER,
    evaluate_boss_ai_turn,
    get_boss_identity,
)


def create_game_cafe_router(
    *,
    get_current_user: Callable[..., AuthenticatedPrincipal],
) -> APIRouter:
    router = APIRouter(prefix='/v1/game-cafe', tags=['game-cafe'])

    @router.post('/boss/evaluate-turn')
    def post_boss_evaluate_turn(
        payload: dict[str, Any] = Body(default_factory=dict),
        _principal: AuthenticatedPrincipal = Depends(get_current_user),
    ) -> dict[str, Any]:
        subject_code = str(payload.get('subjectCode') or 'TOAN').strip().upper()
        boss_info = get_boss_identity(subject_code)
        facts = BossPerception(
            boss_hp=int(payload.get('bossHp', 100)),
            boss_max_hp=max(1, int(payload.get('bossMaxHp', 100))),
            player_hp=int(payload.get('playerHp', 100)),
            player_max_hp=max(1, int(payload.get('playerMaxHp', 100))),
            player_combo=max(0, int(payload.get('playerCombo', 0))),
            current_phase=str(payload.get('currentPhase') or PHASE_PROBE),
            was_staggered=bool(payload.get('wasStaggered', False)),
            weak_topic_vi=str(payload.get('weakTopicVi') or 'Chuyên đề trọng tâm'),
            subject_code=boss_info['subjectCode'],
            turn_index=max(1, int(payload.get('turnIndex', 1))),
        )
        decision = evaluate_boss_ai_turn(facts)
        return {
            'boss': boss_info,
            'decision': decision.to_wire(),
            'supportedSubjects': sorted(SUBJECT_BOSS_ROSTER.keys()),
        }

    @router.get('/story-progress')
    def get_story_progress(
        _principal: AuthenticatedPrincipal = Depends(get_current_user),
    ) -> dict[str, Any]:
        return {
            'chapters': [
                {
                    'chapterId': 'ch1_clock_459',
                    'order': 1,
                    'titleVi': 'Chương 1: Chiếc đồng hồ 4:59',
                    'summaryVi': 'Khôi mở quán lúc bình minh, mời bạn giữ nhịp học đều thay vì thức khuya.',
                    'speakerId': 'khoi',
                    'quoteVi': '4:59 rồi — mình cùng mở ca học đầu tiên thật tỉnh táo nhé.',
                    'unlocked': True,
                    'progressPercent': 100,
                    'requirementVi': 'Mở khóa sẵn khi vào quán',
                },
                {
                    'chapterId': 'ch2_minh_k04',
                    'order': 2,
                    'titleVi': 'Chương 2: Sổ tay K.04 của Minh',
                    'summaryVi': 'Minh ghi lại các lỗi dễ mất điểm để triệu hồi Boss đúng chuyên đề hổng.',
                    'speakerId': 'minh',
                    'quoteVi': 'Đừng ngại câu sai, mỗi lần sửa là một lần phá giáp.',
                    'unlocked': False,
                    'progressPercent': 0,
                    'requirementVi': 'Hạ 1 Boss môn học',
                },
                {
                    'chapterId': 'ch3_linh_room',
                    'order': 3,
                    'titleVi': 'Chương 3: Bí mật phòng ôn Linh',
                    'summaryVi': 'Linh chia nhỏ bài khó thành gợi ý từng bước để bạn tự nghĩ ra lời giải.',
                    'speakerId': 'linh',
                    'quoteVi': 'Cậu thử viết điều kiện trước, mình dò từng bước ngay sau.',
                    'unlocked': False,
                    'progressPercent': 0,
                    'requirementVi': 'Đạt chuỗi 3 ngày học liên tiếp',
                },
                {
                    'chapterId': 'ch4_dawn_500',
                    'order': 4,
                    'titleVi': 'Chương 4: Ánh sáng bình minh 5:00',
                    'summaryVi': 'Bảo cùng cả nhóm bước qua vòng lặp trì hoãn và đón ngày thi vững vàng.',
                    'speakerId': 'bao',
                    'quoteVi': 'Mỗi ngày tiến thêm một chút là chiếc đồng hồ đã chạy sang 5:00!',
                    'unlocked': False,
                    'progressPercent': 0,
                    'requirementVi': 'Hạ 3 Boss và đạt chuỗi 7 ngày',
                },
            ]
        }

    return router
