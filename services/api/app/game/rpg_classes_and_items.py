"""Single source of truth for MindClock Đấu Trường RPG (T204).

4 Class miễn phí (không bán sức mạnh) + 5 Vật phẩm chiến thuật kiếm qua Combo 3 câu đúng.
Mọi quy tắc fairness (`AGENTS.md §3`):
- Bonus tốc độ (`<5s` của Cung thủ) chỉ áp dụng ở PvE Boss & Giao hữu PIN, TẮT trong Ranked 1v1.
- Vật phẩm `freeze` (Băng giá 5s) TẮT trong Ranked 1v1 để tránh bất công do mạng lag.
- Combo reset mỗi trận; thua không trừ EXP học tập hay Chuỗi ngày.
"""

from __future__ import annotations

import random
from typing import Any

RPG_BASE_HP: int = 1000
RPG_BASE_MP: int = 300
RPG_CORRECT_HP_HEAL: int = 50
RPG_CORRECT_MP_GAIN: int = 30
RPG_WRONG_HP_LOSS: int = 100
RPG_PVP_HIT_DAMAGE: int = 100
RPG_PVP_SELF_MISS_LOSS: int = 50
RPG_BOSS_AOE_DAMAGE: int = 50
RPG_COMBO_DROP_EVERY: int = 3
RPG_POSTURE_MAX: int = 100
RPG_POSTURE_BREAK_MULT: float = 1.8

RPG_HERO_CLASSES: dict[str, dict[str, Any]] = {
    'warrior': {
        'classId': 'warrior',
        'labelVi': 'Chiến binh',
        'shortVi': 'HP cao · Đòn ổn định',
        'maxHp': 1200,
        'maxMp': 250,
        'baseAtk': 95,
        'aoeReduction': 0.0,
        'speedBonusPvE': False,
    },
    'mage': {
        'classId': 'mage',
        'labelVi': 'Pháp sư',
        'shortVi': 'MP 500 · Sát thương cao',
        'maxHp': 850,
        'maxMp': 500,
        'baseAtk': 125,
        'aoeReduction': 0.0,
        'speedBonusPvE': False,
    },
    'archer': {
        'classId': 'archer',
        'labelVi': 'Cung thủ',
        'shortVi': 'Cân bằng · Bonus <5s (PvE)',
        'maxHp': 1000,
        'maxMp': 300,
        'baseAtk': 110,
        'aoeReduction': 0.0,
        'speedBonusPvE': True,
    },
    'tank': {
        'classId': 'tank',
        'labelVi': 'Tank',
        'shortVi': 'HP 1800 · Giảm 30% AoE',
        'maxHp': 1800,
        'maxMp': 250,
        'baseAtk': 80,
        'aoeReduction': 0.30,
        'speedBonusPvE': False,
    },
}

RPG_TACTICAL_ITEMS: dict[str, dict[str, Any]] = {
    'shield': {
        'itemId': 'shield',
        'labelVi': 'Khiên thần',
        'descVi': 'Chặn 1 lần đáp sai (0 mất HP).',
        'mpCost': 60,
        'allowedInRanked': True,
        'modes': ('pve', 'pvp_friendly', 'pvp_ranked'),
    },
    'freeze': {
        'itemId': 'freeze',
        'labelVi': 'Băng giá',
        'descVi': 'Đông cứng địch 5s (PvE: đóng băng AoE Boss 1 lượt).',
        'mpCost': 80,
        'allowedInRanked': False,
        'modes': ('pve', 'pvp_friendly'),
    },
    'swap_turn': {
        'itemId': 'swap_turn',
        'labelVi': 'Đảo lượt',
        'descVi': 'Đổi qua câu khác (không mất HP, không cộng điểm).',
        'mpCost': 50,
        'allowedInRanked': True,
        'modes': ('pve', 'pvp_friendly', 'pvp_ranked'),
    },
    'fifty_fifty': {
        'itemId': 'fifty_fifty',
        'labelVi': '50/50',
        'descVi': 'Loại bỏ 2 đáp án sai ở Phần I trắc nghiệm.',
        'mpCost': 40,
        'allowedInRanked': True,
        'modes': ('pve', 'pvp_friendly', 'pvp_ranked'),
    },
    'revive': {
        'itemId': 'revive',
        'labelVi': 'Hồi sinh',
        'descVi': 'Hồi 500 HP khi sắp cạn (hoặc tự cứu 1 lần).',
        'mpCost': 100,
        'allowedInRanked': True,
        'modes': ('pve', 'pvp_friendly', 'pvp_ranked'),
    },
}

ITEM_ORDER: tuple[str, ...] = ('shield', 'freeze', 'swap_turn', 'fifty_fifty', 'revive')


def normalize_rpg_class(raw: str | None) -> str:
    clean = (raw or 'archer').strip().lower()
    if clean in RPG_HERO_CLASSES:
        return clean
    return 'archer'


def get_rpg_class_spec(raw: str | None, *, is_ranked: bool = False) -> dict[str, Any]:
    spec = dict(RPG_HERO_CLASSES[normalize_rpg_class(raw)])
    if is_ranked:
        # Cân bằng chỉ số HP/MP gần hơn & tắt bonus tốc độ ở Ranked 1v1 để công bằng tuyệt đối
        spec['maxHp'] = int(round((spec['maxHp'] + RPG_BASE_HP) * 0.5))
        spec['maxMp'] = int(round((spec['maxMp'] + RPG_BASE_MP) * 0.5))
        spec['baseAtk'] = int(round((spec['baseAtk'] + 100) * 0.5))
        spec['speedBonusPvE'] = False
    return spec


def compute_boss_hp_for_session(*, player_count: int, question_count: int, mode: str = 'coop') -> int:
    """Công thức chuẩn Đấu Trường RPG: HP Boss ≈ Số người × Số câu × 30.
    Phòng nhóm đông (>=10 HS) clamp trong [10_000, 50_000]; Solo/Nhóm nhỏ scale mượt để hạ được trọn trận."""
    n = max(1, int(player_count))
    q = max(3, int(question_count))
    raw_hp = n * q * 30
    if mode == 'classroom' or n >= 10:
        return max(10_000, min(50_000, raw_hp))
    return max(900, min(12_000, raw_hp * 2 if n <= 4 else raw_hp))


def roll_combo_reward_item(*, is_ranked: bool = False, rng: random.Random | None = None) -> dict[str, Any]:
    chooser = rng or random.Random()
    pool = [
        item_id
        for item_id in ITEM_ORDER
        if (not is_ranked or bool(RPG_TACTICAL_ITEMS[item_id]['allowedInRanked']))
    ]
    picked = chooser.choice(pool)
    return dict(RPG_TACTICAL_ITEMS[picked])


def get_public_rpg_catalog() -> dict[str, Any]:
    return {
        'baseHp': RPG_BASE_HP,
        'baseMp': RPG_BASE_MP,
        'comboDropEvery': RPG_COMBO_DROP_EVERY,
        'postureMax': RPG_POSTURE_MAX,
        'postureBreakMult': RPG_POSTURE_BREAK_MULT,
        'classes': [dict(RPG_HERO_CLASSES[k]) for k in ('warrior', 'mage', 'archer', 'tank')],
        'items': [dict(RPG_TACTICAL_ITEMS[k]) for k in ITEM_ORDER],
    }
