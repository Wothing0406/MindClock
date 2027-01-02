"""Hệ thống Boss Đa Môn THPT Đầy Đủ 12 Môn Học (`T137`, `T186`):
- Mở khóa toàn bộ 12 Boss theo từng môn học THPT (đủ 9 môn cốt lõi + `GDKT_PL` + `CONG_NGHE_CN`
  + `CONG_NGHE_NN`), chấm dứt hoàn toàn tình trạng khóa cứng hoặc gán trùng sprite.
- Tự động leo thang chỉ số HP/Giáp và bậc độ khó câu hỏi (`Tier 2 -> Tier 4 Vận dụng cao`)
  theo `playerLevel` và `bossLevel`.
- Vòng lặp 3 điểm chạm bám Ma trận đề cương (`unlock | mid_check | end_test`), không chép nguyên văn đề cương gốc.
"""

from __future__ import annotations

from datetime import date
from typing import Any

from app.config import Settings, get_settings
from app.services.firestore_bank_store import FirestoreBankStore
from app.services.npc_persona_engine import build_boss_battle_barks, get_persona_profile
from app.services.question_generator import (
    canonical_subject_code,
    compute_challenge_difficulty_tier,
    generate_exam_or_practice_set,
)

# Danh mục chính thức 12 Boss Học Thuật THPT (đủ 9 môn cốt lõi + GDKT&PL + Công nghệ CN/NN).
THPT_SUBJECT_BOSS_ROSTER: dict[str, dict[str, Any]] = {
    'TOAN': {
        'bossId': 'boss_toan_oxyz',
        'subjectCode': 'TOAN',
        'subjectLabelVi': 'Toán',
        'bossNameVi': 'Thống Lĩnh Không Gian Oxyz',
        'bossSpriteId': 'boss-dao-ham',
        'mentorId': 'thay-kien-toan',
        'mentorNameVi': 'Thầy Kiên Toán',
        'signatureSkillVi': 'Lưới Tọa Độ Oxyz & Laze Cực Trị',
        'counterTipVi': 'Lập đúng vectơ pháp tuyến, tâm tỉ cự và kiểm tra điều kiện biên thực tế.',
        'baseHp': 120,
        'unlocked': True,
    },
    'VAT_LY': {
        'bossId': 'boss_vat_ly_cam_ung',
        'subjectCode': 'VAT_LY',
        'subjectLabelVi': 'Vật lí',
        'bossNameVi': 'Lõi Cảm Ứng Từ Cao Áp',
        'bossSpriteId': 'boss-vat-ly',
        'mentorId': 'anh-hai-ly',
        'mentorNameVi': 'Anh Hải Lý',
        'signatureSkillVi': 'Xung Từ Thông Faraday & Khí Áp Nhiệt Động',
        'counterTipVi': 'Đổi chuẩn đơn vị SI (Kelvin T = t + 273, Tesla, mét) trước khi lập phương trình.',
        'baseHp': 120,
        'unlocked': True,
    },
    'HOA_HOC': {
        'bossId': 'boss_hoa_hoc_gia_kim',
        'subjectCode': 'HOA_HOC',
        'subjectLabelVi': 'Hóa học',
        'bossNameVi': 'Giả Kim Đại Sư Phản Ứng',
        'bossSpriteId': 'boss-phan-ung',
        'mentorId': 'chi-trang-hoa',
        'mentorNameVi': 'Chị Trang Hóa',
        'signatureSkillVi': 'Bão Thủy Phân Este & Mưa Điện Phân',
        'counterTipVi': 'Bảo toàn khối lượng, bảo toàn electron và chú ý tỉ lệ kiềm dư khi cô cạn.',
        'baseHp': 120,
        'unlocked': True,
    },
    'SINH_HOC': {
        'bossId': 'boss_sinh_hoc_operon',
        'subjectCode': 'SINH_HOC',
        'subjectLabelVi': 'Sinh học',
        'bossNameVi': 'Chúa Tể Mã Di Truyền Operon',
        'bossSpriteId': 'boss-sinh-hoc',
        'mentorId': 'anh-nam-sinh',
        'mentorNameVi': 'Anh Nam Sinh',
        'signatureSkillVi': 'Xoắn Kép Phiên Mã & Lưới Phả Hệ Quần Thể',
        'counterTipVi': 'Kiểm tra chiều mạch khuôn 3\'→5\' và trạng thái cân bằng di truyền Hardy-Weinberg.',
        'baseHp': 115,
        'unlocked': True,
    },
    'NGU_VAN': {
        'bossId': 'boss_ngu_van_dien_tich',
        'subjectCode': 'NGU_VAN',
        'subjectLabelVi': 'Ngữ văn',
        'bossNameVi': 'Mê Cung Điển Tích Văn Chương',
        'bossSpriteId': 'boss-ngu-van',
        'mentorId': 'ong-hoa-ngu-van',
        'mentorNameVi': 'Ông Hòa Ngữ Văn',
        'signatureSkillVi': 'Trường Ngữ Nghĩa Ẩn Dụ & Bút Pháp Phản Biện',
        'counterTipVi': 'Bám sát mạch lập luận của ngữ liệu, phân biệt rõ Ẩn dụ (tương đồng) và Hoán dụ (gần gũi).',
        'baseHp': 110,
        'unlocked': True,
    },
    'LICH_SU': {
        'bossId': 'boss_lich_su_bien_nien',
        'subjectCode': 'LICH_SU',
        'subjectLabelVi': 'Lịch sử',
        'bossNameVi': 'Chiến Thần Biên Niên Sử',
        'bossSpriteId': 'boss-lich-su',
        'mentorId': 'bac-minh-su',
        'mentorNameVi': 'Bác Minh Sử',
        'signatureSkillVi': 'Dấu Ấn Ngoại Giao & Thế Trận Dân Tộc',
        'counterTipVi': 'Đối chiếu kỹ đoạn tư liệu gốc, phân biệt tính chất pháp lý và bố trí lực lượng qua từng hiệp định.',
        'baseHp': 115,
        'unlocked': True,
    },
    'DIA_LY': {
        'bossId': 'boss_dia_ly_khi_ap',
        'subjectCode': 'DIA_LY',
        'subjectLabelVi': 'Địa lí',
        'bossNameVi': 'Đế Chế Khí Áp & Vùng Kinh Tế',
        'bossSpriteId': 'boss-dia-ly',
        'mentorId': 'co-ha-dia',
        'mentorNameVi': 'Cô Hà Địa',
        'signatureSkillVi': 'Xoáy Thuận Nhiệt Đới & Ma Trận Số Liệu Vùng',
        'counterTipVi': 'Nhìn kỹ đơn vị bảng số liệu (% cơ cấu khác sản lượng tuyệt đối) trước khi xét Đúng/Sai.',
        'baseHp': 115,
        'unlocked': True,
    },
    'TIN_HOC': {
        'bossId': 'boss_tin_hoc_thuat_toan',
        'subjectCode': 'TIN_HOC',
        'subjectLabelVi': 'Tin học',
        'bossNameVi': 'Kiến Trúc Sư Tư Duy Số',
        'bossSpriteId': 'boss-tin-hoc',
        'mentorId': 'anh-khoa-it',
        'mentorNameVi': 'Anh Khoa Tin',
        'signatureSkillVi': 'Tường Lửa Chia Đôi & Lưới Bảng Dữ Liệu',
        'counterTipVi': 'Đếm số bước chia đôi log₂(N), kiểm tra khóa chính và điều kiện khớp khóa giữa hai bảng.',
        'baseHp': 120,
        'unlocked': True,
    },
    'TIENG_ANH': {
        'bossId': 'boss_tieng_anh_hoc_thuat',
        'subjectCode': 'TIENG_ANH',
        'subjectLabelVi': 'Tiếng Anh',
        'bossNameVi': 'Pháp Sư Học Thuật Ngữ Pháp',
        'bossSpriteId': 'boss-ngu-phap',
        'mentorId': 'ms-vy-anh',
        'mentorNameVi': 'Ms. Vy Anh',
        'signatureSkillVi': 'Mê Cung Leaflet Cloze & Đảo Ngữ Học Thuật',
        'counterTipVi': 'Khóa từ nối Discourse Markers (Instead of, Moreover, Consequently) và đại từ quan hệ sau dấu phẩy.',
        'baseHp': 115,
        'unlocked': True,
    },
    'GDKT_PL': {
        'bossId': 'boss_gdktpl_phap_che',
        'subjectCode': 'GDKT_PL',
        'subjectLabelVi': 'GDKT & PL',
        'bossNameVi': 'Phán Quan Kinh Tế & Pháp Chế',
        'bossSpriteId': 'boss-gdkt-pl',
        'mentorId': 'coach-an-dgnl',
        'mentorNameVi': 'Coach An',
        'signatureSkillVi': 'Cán Cân An Sinh & Chế Tài Pháp Lý',
        'counterTipVi': 'Phân biệt nghĩa vụ pháp lý bắt buộc của doanh nghiệp với hoạt động thiện nguyện tự nguyện.',
        'baseHp': 115,
        'unlocked': True,
    },
    'CONG_NGHE_CN': {
        'bossId': 'boss_cong_nghe_cn_ba_pha',
        'subjectCode': 'CONG_NGHE_CN',
        'subjectLabelVi': 'Công nghệ (Công nghiệp)',
        'bossNameVi': 'Hộ Vệ Lưới Điện 3 Pha',
        'bossSpriteId': 'boss-cong-nghe-cn',
        'mentorId': 'anh-hai-ly',
        'mentorNameVi': 'Anh Hải Lý',
        'signatureSkillVi': 'Xung Áp Dây Nối Sao & Cổng Logic',
        'counterTipVi': 'Phân biệt rõ điện áp dây và điện áp pha khi tải nối sao (Ud = √3 Up) hay tam giác (Ud = Up).',
        'baseHp': 115,
        'unlocked': True,
    },
    'CONG_NGHE_NN': {
        'bossId': 'boss_cong_nghe_nn_dat_trong',
        'subjectCode': 'CONG_NGHE_NN',
        'subjectLabelVi': 'Công nghệ (Nông nghiệp)',
        'bossNameVi': 'Thủ Lĩnh Thổ Nhưỡng & Sinh Thái',
        'bossSpriteId': 'boss-cong-nghe-nn',
        'mentorId': 'anh-nam-sinh',
        'mentorNameVi': 'Anh Nam Sinh',
        'signatureSkillVi': 'Bão Chua pH Đất & Bẫy Phòng Trừ IPM',
        'counterTipVi': 'Nhớ quy tắc bón vôi cải tạo đất chua (pH < 5,5) và ưu tiên thiên địch trước thuốc hóa học.',
        'baseHp': 115,
        'unlocked': True,
    },
}

CORE_9_BOSS_SUBJECT_ORDER: tuple[str, ...] = (
    'TOAN',
    'VAT_LY',
    'HOA_HOC',
    'SINH_HOC',
    'NGU_VAN',
    'LICH_SU',
    'DIA_LY',
    'TIN_HOC',
    'TIENG_ANH',
)


import json
from pathlib import Path

_BOSS_BALANCE_PATH = Path(__file__).resolve().parents[1] / 'data' / 'boss_balance_config.json'
_DEFAULT_BOSS_BALANCE: dict[str, Any] = {
    'baseHp': 160,
    'hpPerBossLevel': 34,
    'hpPerPlayerLevel': 0,
    'partyMultipliers': {'1': 1.0, '2': 1.5, '3': 1.9, '4': 2.25},
    'counterBase': 14,
    'counterPerLevelCap10': 2,
    'counterPerLevelAbove10': 1,
    'highVoltageBonus': 5,
}


def load_boss_balance_config() -> dict[str, Any]:
    try:
        if _BOSS_BALANCE_PATH.is_file():
            data = json.loads(_BOSS_BALANCE_PATH.read_text(encoding='utf-8'))
            if isinstance(data, dict):
                return {**_DEFAULT_BOSS_BALANCE, **data}
    except Exception:
        pass
    return dict(_DEFAULT_BOSS_BALANCE)


def compute_shared_boss_hp(boss_level: int = 1, player_level: int = 1, party_size: int = 1) -> int:
    cfg = load_boss_balance_config()
    b_lv = max(1, int(boss_level or 1))
    p_lv = max(1, int(player_level or 1))
    p_sz = str(max(1, min(4, int(party_size or 1))))
    mult_map = cfg.get('partyMultipliers') if isinstance(cfg.get('partyMultipliers'), dict) else {}
    mult = float(mult_map.get(p_sz, 1.0))
    base = float(cfg.get('baseHp', 160)) + float(cfg.get('hpPerBossLevel', 34)) * (b_lv - 1) + float(cfg.get('hpPerPlayerLevel', 0)) * (p_lv - 1)
    return int(round(base * mult))


def list_unlocked_subject_bosses(*, player_level: int = 1, boss_level: int = 1) -> list[dict[str, Any]]:
    """Trả về toàn bộ danh sách Boss đa môn đã mở khóa kèm chỉ số scale theo Level."""
    p_lv = max(1, int(player_level or 1))
    b_lv = max(1, int(boss_level or 1))
    tier_info = compute_challenge_difficulty_tier(player_level=p_lv, boss_level=b_lv)
    ordered_keys = list(CORE_9_BOSS_SUBJECT_ORDER) + [
        k for k in THPT_SUBJECT_BOSS_ROSTER if k not in CORE_9_BOSS_SUBJECT_ORDER
    ]
    out: list[dict[str, Any]] = []
    for code in ordered_keys:
        spec = dict(THPT_SUBJECT_BOSS_ROSTER[code])
        scaled_hp = compute_shared_boss_hp(boss_level=b_lv, player_level=p_lv, party_size=1)
        reward_coins = 20 + 6 * b_lv + 2 * min(p_lv, 10)
        persona = get_persona_profile(spec['bossId'])
        out.append(
            {
                **spec,
                'bossLevel': b_lv,
                'playerLevel': p_lv,
                'maxHp': scaled_hp,
                'rewardCoins': reward_coins,
                'difficultyTier': tier_info['tier'],
                'targetScoreBand': tier_info['scoreBand'],
                'difficultyLabelVi': tier_info['labelVi'],
                'personaArchetype': persona.archetype,
                'personaLabelVi': persona.archetype_label_vi,
                'barks': build_boss_battle_barks(spec['bossId'], b_lv),
            }
        )
    return out


def get_boss_spec_for_subject(
    subject_code: str,
    *,
    player_level: int = 1,
    boss_level: int = 1,
) -> dict[str, Any]:
    subj = canonical_subject_code(subject_code)
    for item in list_unlocked_subject_bosses(player_level=player_level, boss_level=boss_level):
        if item['subjectCode'] == subj:
            return item
    return list_unlocked_subject_bosses(player_level=player_level, boss_level=boss_level)[0]


def _compute_balanced_topic_offset(
    store: FirestoreBankStore,
    *,
    subject_code: str,
    user_id: str | None,
) -> int:
    if not user_id:
        return 0
    try:
        hist = store.query_documents(
            'user_question_history',
            user_id=user_id,
            subject=subject_code,
            limit=50,
        )
        return len(hist)
    except Exception:
        return 0


def _rebalance_boss_questions_round_robin(
    questions: list[dict[str, Any]],
) -> list[dict[str, Any]]:
    """Sắp xếp xen kẽ theo chủ đề (round-robin) để học sinh không gặp dồn 1 chủ đề liên tiếp."""
    if len(questions) <= 2:
        return questions
    buckets: dict[str, list[dict[str, Any]]] = {}
    for q in questions:
        tid = str(q.get('topic') or 'tong_hop')
        buckets.setdefault(tid, []).append(q)
    if len(buckets) <= 1:
        return questions
    ordered: list[dict[str, Any]] = []
    keys = sorted(buckets.keys(), key=lambda k: -len(buckets[k]))
    while any(buckets.values()):
        for k in keys:
            if buckets[k]:
                ordered.append(buckets[k].pop(0))
    return ordered


def create_boss_encounter_bundle(
    store: FirestoreBankStore,
    *,
    subject_code: str,
    grade_level: str = 'Lớp 12',
    user_id: str | None = None,
    player_level: int = 1,
    boss_level: int = 1,
    weak_topics: list[str] | None = None,
    question_count: int | None = None,
    exclude_question_ids: list[str] | None = None,
    mcq_only: bool = False,
    prefer_live_gemini: bool | None = None,
    settings: Settings | None = None,
    ref_date: date | None = None,
) -> dict[str, Any]:
    """Khởi tạo trận đấu Boss đúng môn học THPT được chọn với bộ đề QĐ 764 thời gian thực (`round-robin` + `100% dedup`)."""
    cfg = settings or get_settings()
    boss = get_boss_spec_for_subject(
        subject_code,
        player_level=player_level,
        boss_level=boss_level,
    )
    rr_offset = _compute_balanced_topic_offset(
        store,
        subject_code=boss['subjectCode'],
        user_id=user_id,
    )
    exam_bundle = generate_exam_or_practice_set(
        store,
        subject=boss['subjectCode'],
        grade=grade_level,
        prefer_live_gemini=prefer_live_gemini,
        user_id=user_id,
        player_level=player_level,
        boss_level=boss_level,
        weak_topics=weak_topics,
        question_count=question_count,
        exclude_question_ids=exclude_question_ids,
        mcq_only=mcq_only,
        use_60_40_mix=True,
        balance_topics_round_robin=True,
        round_robin_offset=rr_offset,
        settings=cfg,
        ref_date=ref_date,
    )
    balanced_questions = _rebalance_boss_questions_round_robin(list(exam_bundle['questions']))
    return {
        'boss': boss,
        'examYear': exam_bundle['examYear'],
        'schoolWeek': exam_bundle['schoolWeek'],
        'subject': exam_bundle['subject'],
        'subjectLabelVi': exam_bundle['subjectLabelVi'],
        'grade': exam_bundle['grade'],
        'topic': exam_bundle['topic'],
        'topicTitleVi': exam_bundle['topicTitleVi'],
        'scopeBadgeVi': exam_bundle.get('scopeBadgeVi', ''),
        'difficultyTier': exam_bundle['difficultyTier'],
        'targetScoreBand': exam_bundle['targetScoreBand'],
        'difficultyLabelVi': exam_bundle['difficultyLabelVi'],
        'liveGeminiCount': exam_bundle['liveGeminiCount'],
        'aiGenerated': exam_bundle['aiGenerated'],
        'questions': balanced_questions,
    }


class MatrixBossError(Exception):
    def __init__(self, *, status_code: int, code: str, message_vi: str) -> None:
        super().__init__(message_vi)
        self.status_code = status_code
        self.code = code
        self.message_vi = message_vi


def _pick_matrix_cell(
    cells: list[Any],
    *,
    cell_id: str | None = None,
) -> Any:
    if cell_id:
        for c in cells:
            if c.id == cell_id:
                return c
    # Ưu tiên ô chưa vững / giáp còn nhiều
    return sorted(
        cells,
        key=lambda c: (
            (c.correct_count / float(c.attempts_count)) if c.attempts_count > 0 else 0.0,
            -int(c.armor_remaining or 0),
            -float(c.weight_points or 1.0),
            int(c.order_index or 0),
        ),
    )[0]


def create_matrix_boss_encounter(
    db: Any,
    store: FirestoreBankStore,
    *,
    user_id: str,
    matrix_id: str,
    phase: str,
    shift_id: str = '',
    cell_id: str | None = None,
    deferred_paper: bool = False,
    mid_check_seen: set[str] | None = None,
    prefer_live_gemini: bool = False,
    player_level: int = 1,
    boss_level: int = 1,
    settings: Settings | None = None,
) -> dict[str, Any]:
    """Sinh câu hỏi cho 3 điểm chạm báo thức/học bám đúng Ma trận đề cương (`T186`)."""
    from sqlalchemy import select
    from app.db.models import CommitmentGroupMember, ExamMatrix, ExamMatrixCell

    clean_phase = (phase or 'unlock').strip().lower()
    if clean_phase not in {'unlock', 'mid_check', 'end_test'}:
        raise MatrixBossError(
            status_code=422,
            code='INVALID_CHECKPOINT_PHASE',
            message_vi='Pha kiểm tra chưa hợp lệ.',
        )

    matrix = db.scalar(select(ExamMatrix).where(ExamMatrix.id == matrix_id))
    if matrix is None:
        raise MatrixBossError(
            status_code=404, code='MATRIX_NOT_FOUND', message_vi='Không tìm thấy ma trận này.'
        )
    if matrix.status != 'active':
        raise MatrixBossError(
            status_code=400,
            code='MATRIX_NOT_CONFIRMED',
            message_vi='Cần xác nhận ma trận trước khi ghi nhận điểm.',
        )
    if matrix.scope == 'personal' and matrix.owner_user_id != user_id:
        raise MatrixBossError(
            status_code=403,
            code='FORBIDDEN_OWNER',
            message_vi='Không có quyền truy cập ma trận của người khác.',
        )
    if matrix.scope == 'group' and matrix.group_id:
        is_member = db.scalar(
            select(CommitmentGroupMember).where(
                CommitmentGroupMember.group_id == matrix.group_id,
                CommitmentGroupMember.user_id == user_id,
                CommitmentGroupMember.status == 'active',
            )
        )
        if is_member is None:
            raise MatrixBossError(
                status_code=403,
                code='FORBIDDEN_GROUP_MEMBER',
                message_vi='Bạn chưa thuộc nhóm của ma trận này.',
            )

    # Xử lý nút "Đang làm giấy, trả lời sau" (không phạt điểm, không mất chuỗi)
    if clean_phase == 'mid_check' and deferred_paper:
        return {
            'matrixId': matrix.id,
            'phase': 'mid_check',
            'status': 'paused_for_paper',
            'penaltyXp': 0,
            'streakLost': False,
            'messageVi': 'Đã tạm dừng để bạn làm giấy. Khi rảnh quay lại nhé, không mất điểm đâu.',
            'questions': [],
        }

    # Giới hạn mid_check tối đa 1 lần mỗi ca học (chỉ ghi nhận SAU khi sinh đề thành công)
    guard_key: str | None = None
    if clean_phase == 'mid_check' and shift_id and mid_check_seen is not None:
        guard_key = f'{user_id}:{shift_id}:{matrix.id}'
        if guard_key in mid_check_seen:
            raise MatrixBossError(
                status_code=409,
                code='MID_CHECK_ALREADY_USED',
                message_vi='Ca này đã có 1 câu kiểm tra giữa giờ rồi, bạn cứ tập trung tiếp nhé.',
            )

    cells = list(
        db.scalars(
            select(ExamMatrixCell)
            .where(ExamMatrixCell.matrix_id == matrix.id, ExamMatrixCell.user_confirmed.is_(True))
            .order_by(ExamMatrixCell.order_index)
        )
    )
    if not cells:
        raise MatrixBossError(
            status_code=400,
            code='MATRIX_NO_CONFIRMED_CELLS',
            message_vi='Ma trận chưa có chủ đề nào được xác nhận.',
        )

    target_cell = _pick_matrix_cell(cells, cell_id=cell_id)
    q_count = 1 if clean_phase in {'unlock', 'mid_check'} else min(5, max(3, int(target_cell.question_quota or 3)))
    cfg = settings or get_settings()
    boss = get_boss_spec_for_subject(
        matrix.subject_code,
        player_level=player_level,
        boss_level=boss_level,
    )
    exam_bundle = generate_exam_or_practice_set(
        store,
        subject=matrix.subject_code,
        grade=matrix.grade_level,
        topic=target_cell.topic_id,
        prefer_live_gemini=prefer_live_gemini,
        user_id=user_id,
        player_level=player_level,
        boss_level=boss_level,
        question_count=q_count,
        mcq_only=(clean_phase in {'unlock', 'mid_check'}),
        use_60_40_mix=False,
        settings=cfg,
    )

    if guard_key is not None and mid_check_seen is not None:
        mid_check_seen.add(guard_key)

    armor_segments = [
        {
            'cellId': c.id,
            'topicTitleVi': c.topic_title_vi,
            'armorHp': int(c.armor_hp or 30),
            'armorRemaining': int(c.armor_remaining or 0),
            'broken': int(c.armor_remaining or 0) <= 0,
        }
        for c in cells
    ]
    return {
        'matrixId': matrix.id,
        'phase': clean_phase,
        'status': 'ready',
        'midCheckWindowMinutes': [18, 32],
        'allowDeferPaper': clean_phase == 'mid_check',
        'deferLabelVi': 'Đang làm giấy, trả lời sau' if clean_phase == 'mid_check' else '',
        'boss': {
            **boss,
            'maxHp': sum(s['armorHp'] for s in armor_segments),
            'remainingHp': sum(s['armorRemaining'] for s in armor_segments),
            'armorSegments': armor_segments,
        },
        'targetCell': {
            'cellId': target_cell.id,
            'topicId': target_cell.topic_id,
            'topicTitleVi': target_cell.topic_title_vi,
            'subjectCode': matrix.subject_code,
        },
        'questions': exam_bundle['questions'],
    }


def submit_matrix_checkpoint_result(
    db: Any,
    *,
    user_id: str,
    matrix_id: str,
    cell_id: str,
    correct_count: int,
    total_count: int,
) -> dict[str, Any]:
    """Cập nhật số lượt làm thật và máu giáp Boss theo ô Ma trận (`T186`)."""
    from sqlalchemy import select
    from app.db.models import CommitmentGroupMember, ExamMatrix, ExamMatrixCell

    matrix = db.scalar(select(ExamMatrix).where(ExamMatrix.id == matrix_id))
    if matrix is None:
        raise MatrixBossError(status_code=404, code='MATRIX_NOT_FOUND', message_vi='Không tìm thấy ma trận này.')
    if matrix.status != 'active':
        raise MatrixBossError(
            status_code=400,
            code='MATRIX_NOT_CONFIRMED',
            message_vi='Cần xác nhận ma trận trước khi ghi nhận điểm.',
        )
    if matrix.scope == 'personal' and matrix.owner_user_id != user_id:
        raise MatrixBossError(status_code=403, code='FORBIDDEN_OWNER', message_vi='Không có quyền cập nhật ma trận này.')
    if matrix.scope == 'group' and matrix.group_id:
        is_member = db.scalar(
            select(CommitmentGroupMember).where(
                CommitmentGroupMember.group_id == matrix.group_id,
                CommitmentGroupMember.user_id == user_id,
                CommitmentGroupMember.status == 'active',
            )
        )
        if is_member is None:
            raise MatrixBossError(status_code=403, code='FORBIDDEN_GROUP_MEMBER', message_vi='Bạn chưa thuộc nhóm này.')

    cell = db.scalar(
        select(ExamMatrixCell).where(
            ExamMatrixCell.id == cell_id, ExamMatrixCell.matrix_id == matrix.id
        )
    )
    if cell is None:
        raise MatrixBossError(status_code=404, code='CELL_NOT_FOUND', message_vi='Không tìm thấy ô kiến thức này.')

    safe_total = max(1, int(total_count or 1))
    safe_correct = max(0, min(safe_total, int(correct_count or 0)))
    cell.attempts_count = int(cell.attempts_count or 0) + safe_total
    cell.correct_count = int(cell.correct_count or 0) + safe_correct
    damage = safe_correct * 12
    cell.armor_remaining = max(0, int(cell.armor_remaining or 0) - damage)
    db.commit()
    db.refresh(cell)
    return {
        'matrixId': matrix.id,
        'cellId': cell.id,
        'damageDealt': damage,
        'armorRemaining': int(cell.armor_remaining or 0),
        'attemptsCount': int(cell.attempts_count or 0),
        'correctCount': int(cell.correct_count or 0),
    }
