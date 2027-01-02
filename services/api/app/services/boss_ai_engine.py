"""Boss AI Hierarchical FSM & Utility Scoring Engine (T223 /game-ai).

Kiến trúc tách lớp rõ ràng theo chuẩn game-ai:
1. Perceive (facts): đọc HP Boss, HP học sinh, combo đúng liên tiếp, chủ đề yếu nhất từ độ vững kiến thức.
2. Decide (Hierarchical FSM + Utility Scoring):
   - `PROBE` (100% -> 75% HP): thăm dò nhịp học, ưu tiên câu cơ bản/vừa sức.
   - `PRESSURE` (75% -> 45% HP): gây áp lực thời gian nhẹ, tăng độ khó từng bậc.
   - `COUNTER_WEAKNESS` (45% -> 20% HP): nhắm đúng chuyên đề học sinh còn hổng.
   - `FINAL_OVERDRIVE` (20% -> 1% HP): tung đòn tổng hợp, gợi ý cơ hội kết liễu x1,5.
   - `STAGGERED` (đạt chuỗi 3 câu đúng liên tiếp): Boss choáng 1 lượt, chịu sát thương x1,5!
   - `DEFEATED` (HP <= 0): hoàn tất trận, nhận Xu & tiến độ danh hiệu.
3. Hysteresis: dùng ngưỡng vào/ra tách biệt để tránh nhấp nháy pha (flicker) quanh ranh giới HP.
4. Zero banned tech jargon trên mọi chuỗi tiếng Việt trả cho học sinh.
"""

from __future__ import annotations

from dataclasses import dataclass, asdict
from typing import Any

# Pha FSM cấp cao
PHASE_PROBE = 'PROBE'
PHASE_PRESSURE = 'PRESSURE'
PHASE_COUNTER = 'COUNTER_WEAKNESS'
PHASE_OVERDRIVE = 'FINAL_OVERDRIVE'
PHASE_STAGGERED = 'STAGGERED'
PHASE_DEFEATED = 'DEFEATED'

PHASE_LABELS_VI: dict[str, str] = {
    PHASE_PROBE: 'Thăm dò',
    PHASE_PRESSURE: 'Gây áp lực',
    PHASE_COUNTER: 'Đánh điểm yếu',
    PHASE_OVERDRIVE: 'Cuồng nộ',
    PHASE_STAGGERED: 'Choáng',
    PHASE_DEFEATED: 'Đã hạ',
}

# Ngưỡng vào / ra có độ trễ (hysteresis >= 4%) chống nhấp nháy trạng thái
_HP_THRESHOLDS: dict[str, tuple[float, float]] = {
    PHASE_PROBE: (0.75, 1.01),
    PHASE_PRESSURE: (0.45, 0.79),
    PHASE_COUNTER: (0.20, 0.49),
    PHASE_OVERDRIVE: (0.001, 0.24),
}

CAFE_BATTLE_ITEMS: tuple[dict[str, Any], ...] = (
    {
        'itemId': 'tra_dao_tinh_tao',
        'nameVi': 'Trà đào tỉnh táo',
        'effectVi': 'Hồi +20 HP học sinh và giữ nhịp bình tĩnh.',
        'defaultCount': 2,
    },
    {
        'itemId': 'khien_binh_minh',
        'nameVi': 'Khiên bình minh',
        'effectVi': 'Chắn 1 lần trả lời sai, giữ nguyên HP và chuỗi.',
        'defaultCount': 1,
    },
    {
        'itemId': 'goi_y_linh',
        'nameVi': 'Gợi ý của Linh',
        'effectVi': 'Mở gợi ý hướng giải từng bước cho câu hiện tại.',
        'defaultCount': 2,
    },
    {
        'itemId': 'pha_giap_minh',
        'nameVi': 'Phá giáp K.04',
        'effectVi': 'Nhân 1,5 sát thương lên Boss ở câu đúng tiếp theo.',
        'defaultCount': 1,
    },
)

SUBJECT_BOSS_ROSTER: dict[str, dict[str, str]] = {
    'TOAN': {'bossId': 'boss_toan_oxyz', 'nameVi': 'Thống Lĩnh Không Gian Oxyz'},
    'VAT_LY': {'bossId': 'boss_vat_ly_cam_ung', 'nameVi': 'Lõi Cảm Ứng Từ Cao Áp'},
    'HOA_HOC': {'bossId': 'boss_hoa_hoc_gia_kim', 'nameVi': 'Giả Kim Đại Sư Phản Ứng'},
    'SINH_HOC': {'bossId': 'boss_sinh_hoc_gen', 'nameVi': 'Người Gác Chuỗi Xoắn Gen'},
    'NGU_VAN': {'bossId': 'boss_ngu_van_luandiem', 'nameVi': 'Bậc Thầy Lập Luận Sóng Chữ'},
    'TIENG_ANH': {'bossId': 'boss_tieng_anh_ngu_canh', 'nameVi': 'Kỵ Sĩ Mạch Văn Thời Gian'},
    'LICH_SU': {'bossId': 'boss_lich_su_moc_son', 'nameVi': 'Hộ Vệ Biên Niên Mốc Son'},
    'DIA_LY': {'bossId': 'boss_dia_ly_luu_vuc', 'nameVi': 'Người Giữ Bản Đồ Khí Hậu'},
    'GDKT_PL': {'bossId': 'boss_gdkt_phap_ly', 'nameVi': 'Cán Cân Kinh Tế Pháp Quy'},
    'TIN_HOC': {'bossId': 'boss_tin_hoc_du_lieu', 'nameVi': 'Thủ Lĩnh Bảng Dữ Liệu'},
    'CONG_NGHE_CN': {'bossId': 'boss_cn_ba_pha', 'nameVi': 'Người Giữ Mạch Điện Ba Pha'},
    'CONG_NGHE_NN': {'bossId': 'boss_nn_sinh_thai', 'nameVi': 'Hộ Vệ Vườn Sinh Thái Xanh'},
}

SUBJECT_LABELS_VI: dict[str, str] = {
    'TOAN': 'Toán',
    'VAT_LY': 'Vật lí',
    'HOA_HOC': 'Hóa học',
    'SINH_HOC': 'Sinh học',
    'NGU_VAN': 'Ngữ văn',
    'TIENG_ANH': 'Tiếng Anh',
    'LICH_SU': 'Lịch sử',
    'DIA_LY': 'Địa lí',
    'GDKT_PL': 'GDKT & PL',
    'TIN_HOC': 'Tin học',
    'CONG_NGHE_CN': 'Công nghệ Công nghiệp',
    'CONG_NGHE_NN': 'Công nghệ Nông nghiệp',
}


@dataclass(frozen=True)
class BossPerception:
    boss_hp: int
    boss_max_hp: int
    player_hp: int
    player_max_hp: int
    player_combo: int
    current_phase: str
    was_staggered: bool
    weak_topic_vi: str
    subject_code: str
    turn_index: int
    time_in_phase: int = 1


@dataclass(frozen=True)
class BossDecision:
    next_phase: str
    phase_label_vi: str
    is_staggered: bool
    intent_code: str
    intent_vi: str
    intent_target_topic_vi: str
    damage_multiplier_on_player_hit: float
    boss_counter_damage: int
    target_difficulty_tier: int
    transitioned: bool

    def to_wire(self) -> dict[str, Any]:
        return asdict(self)


def get_boss_identity(subject_code: str) -> dict[str, str]:
    code = str(subject_code or 'TOAN').strip().upper()
    info = SUBJECT_BOSS_ROSTER.get(code) or SUBJECT_BOSS_ROSTER['TOAN']
    return {
        'bossId': info['bossId'],
        'nameVi': info['nameVi'],
        'subjectCode': code if code in SUBJECT_BOSS_ROSTER else 'TOAN',
    }


def _select_base_phase(hp_ratio: float, current_phase: str) -> str:
    if hp_ratio <= 0.0:
        return PHASE_DEFEATED
    # Nếu đang ở một pha và HP chưa vượt khỏi vùng hysteresis thì giữ nguyên (chống flicker)
    if current_phase in _HP_THRESHOLDS:
        low_b, high_b = _HP_THRESHOLDS[current_phase]
        if low_b <= hp_ratio <= high_b:
            return current_phase
    if hp_ratio > 0.75:
        return PHASE_PROBE
    if hp_ratio > 0.45:
        return PHASE_PRESSURE
    if hp_ratio > 0.20:
        return PHASE_COUNTER
    return PHASE_OVERDRIVE


def evaluate_boss_ai_turn(facts: BossPerception) -> BossDecision:
    """Chấm điểm utility & chuyển pha Hierarchical FSM có hysteresis (không nhấp nháy)."""
    max_hp = max(1, int(facts.boss_max_hp))
    hp_ratio = max(0.0, min(1.0, float(facts.boss_hp) / float(max_hp)))
    weak_topic = (facts.weak_topic_vi or 'Chuyên đề trọng tâm').strip()
    subj_label = SUBJECT_LABELS_VI.get(facts.subject_code.upper(), 'môn học')

    if hp_ratio <= 0.0:
        return BossDecision(
            next_phase=PHASE_DEFEATED,
            phase_label_vi=PHASE_LABELS_VI[PHASE_DEFEATED],
            is_staggered=False,
            intent_code='DEFEATED',
            intent_vi='Boss đã gục ngã! Bạn nhận được rương thưởng và tiến độ danh hiệu tuần.',
            intent_target_topic_vi=weak_topic,
            damage_multiplier_on_player_hit=1.0,
            boss_counter_damage=0,
            target_difficulty_tier=1,
            transitioned=(facts.current_phase != PHASE_DEFEATED),
        )

    # Nếu đạt chuỗi 3 đúng liên tiếp (và lượt trước chưa choáng) -> chuyển sang STAGGERED (x1,5 sát thương)
    if facts.player_combo > 0 and facts.player_combo % 3 == 0 and not facts.was_staggered:
        return BossDecision(
            next_phase=PHASE_STAGGERED,
            phase_label_vi=PHASE_LABELS_VI[PHASE_STAGGERED],
            is_staggered=True,
            intent_code='STAGGER_OPENING',
            intent_vi='Boss đang choáng sau chuỗi 3 câu đúng! Trả lời đúng lượt này để gây sát thương x1,5.',
            intent_target_topic_vi=weak_topic,
            damage_multiplier_on_player_hit=1.5,
            boss_counter_damage=8,
            target_difficulty_tier=2,
            transitioned=(facts.current_phase != PHASE_STAGGERED),
        )

    base_phase = _select_base_phase(
        hp_ratio,
        facts.current_phase if facts.current_phase != PHASE_STAGGERED else PHASE_PRESSURE,
    )

    # Utility scoring chọn hành động tiếp theo của Boss
    u_probe = 1.0 if base_phase == PHASE_PROBE else 0.1
    u_pressure = 0.85 if base_phase == PHASE_PRESSURE else 0.2
    u_counter = (1.1 if base_phase == PHASE_COUNTER else 0.35) + (0.25 if facts.player_combo >= 2 else 0.0)
    u_overdrive = 1.3 if base_phase == PHASE_OVERDRIVE else 0.0

    best_score = max(u_probe, u_pressure, u_counter, u_overdrive)
    if best_score == u_overdrive and base_phase == PHASE_OVERDRIVE:
        intent_code = 'OVERDRIVE_BARRAGE'
        intent_vi = f'Boss tung đòn cuồng nộ cuối trận ({subj_label})! Giữ bình tĩnh trả lời chắc chắn để kết liễu.'
        counter_dmg = 22
        diff_tier = 4
    elif best_score == u_counter and base_phase == PHASE_COUNTER:
        intent_code = 'TARGET_WEAK_TOPIC'
        intent_vi = f'Boss đang tụ lực nhắm vào chuyên đề "{weak_topic}" — trả lời đúng để phản đòn!'
        counter_dmg = 18
        diff_tier = 3
    elif best_score == u_pressure and base_phase == PHASE_PRESSURE:
        intent_code = 'PRESSURE_TEMPO'
        intent_vi = f'Boss tăng nhịp ép thời gian ở môn {subj_label}. Đọc kỹ từng dữ kiện trước khi chọn.'
        counter_dmg = 14
        diff_tier = 2
    else:
        intent_code = 'PROBE_GUARD'
        intent_vi = f'Boss đang thăm dò nhịp làm bài của bạn. Chọn đáp án chắc chắn để tích chuỗi 3 câu đúng!'
        counter_dmg = 10
        diff_tier = 1

    return BossDecision(
        next_phase=base_phase,
        phase_label_vi=PHASE_LABELS_VI[base_phase],
        is_staggered=False,
        intent_code=intent_code,
        intent_vi=intent_vi,
        intent_target_topic_vi=weak_topic,
        damage_multiplier_on_player_hit=1.0,
        boss_counter_damage=counter_dmg,
        target_difficulty_tier=diff_tier,
        transitioned=(facts.current_phase != base_phase),
    )


def default_battle_items_wire() -> list[dict[str, Any]]:
    return [
        {
            'itemId': it['itemId'],
            'nameVi': it['nameVi'],
            'effectVi': it['effectVi'],
            'count': int(it['defaultCount']),
        }
        for it in CAFE_BATTLE_ITEMS
    ]


def compute_player_hit_damage(
    *,
    is_correct: bool,
    combo_after: int,
    staggered: bool,
    boost_active: bool,
    difficulty_tier: int = 2,
) -> int:
    if not is_correct:
        return 0
    base = 22 + max(0, min(3, int(difficulty_tier) - 1)) * 4
    combo_mult = 1.0 + min(0.6, max(0, combo_after - 1) * 0.15)
    stagger_mult = 1.5 if staggered else 1.0
    boost_mult = 1.5 if boost_active else 1.0
    return int(round(base * combo_mult * stagger_mult * boost_mult))


def run_fsm_hysteresis_smoke_check() -> dict[str, Any]:
    """Kiểm chứng `/game-ai`: dao động HP quanh ngưỡng 75% và 45% không gây flicker."""
    transitions = 0
    phase = PHASE_PROBE
    # HP dao động quanh 75% (0.74 -> 0.77 -> 0.74 -> 0.76 -> 0.75)
    for idx, hp in enumerate([74, 77, 74, 76, 75]):
        dec = evaluate_boss_ai_turn(
            BossPerception(
                boss_hp=hp,
                boss_max_hp=100,
                player_hp=100,
                player_max_hp=100,
                player_combo=0,
                current_phase=phase,
                was_staggered=False,
                weak_topic_vi='Nguyên hàm',
                subject_code='TOAN',
                turn_index=idx + 1,
            )
        )
        if dec.transitioned:
            transitions += 1
        phase = dec.next_phase
    return {'transitionsAround75': transitions, 'finalPhase': phase, 'flickerFree': transitions <= 1}
