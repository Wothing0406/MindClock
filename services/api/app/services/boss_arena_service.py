"""Hệ thống Boss Đa Môn THPT Đầy Đủ 9+ Môn Học (`T137 §1, §2, §3`):
- Mở khóa toàn bộ Boss theo từng môn học THPT (`Toán`, `Vật lí`, `Hóa học`, `Sinh học`,
  `Ngữ văn`, `Lịch sử`, `Địa lí`, `Tin học`, `Tiếng Anh` + `GDKT&PL`), chấm dứt hoàn toàn
  tình trạng khóa cứng hoặc gán trùng `boss-ngu-phap` của Tiếng Anh cho môn khác.
- Tự động leo thang chỉ số HP/Giáp và bậc độ khó câu hỏi (`Tier 2 -> Tier 4 Vận dụng cao`)
  theo `playerLevel` và `bossLevel`.
- Sinh câu hỏi chiến đấu trực tuyến bằng Live Gemini API theo chuẩn QĐ 764 + tỷ lệ `60% tuần hiện tại / 40% ôn tập`
  và chống trùng lặp `100%` qua `user_question_history`.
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

# Danh mục chính thức 10 Boss Học Thuật THPT (đủ 9 môn cốt lõi + GDKT&PL), mỗi môn 1 sprite độc lập!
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
        'bossSpriteId': 'anh-hai-ly',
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
        'bossSpriteId': 'anh-nam-sinh',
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
        'bossSpriteId': 'ong-hoa-ngu-van',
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
        'bossSpriteId': 'bac-minh-su',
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
        'bossSpriteId': 'co-ha-dia',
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
        'bossNameVi': 'Kiến Trúc Sư Thuật Toán & AI',
        'bossSpriteId': 'anh-khoa-it',
        'mentorId': 'anh-khoa-it',
        'mentorNameVi': 'Anh Khoa IT',
        'signatureSkillVi': 'Tường Lửa Đệ Quy O(n log n) & Truy Vấn SQL',
        'counterTipVi': 'Đếm số bước chia đôi log₂(N), kiểm tra khóa ngoại SQL và cấu trúc thẻ HTML/CSS.',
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
        'bossSpriteId': 'bao-thach-thuc',
        'mentorId': 'coach-an-dgnl',
        'mentorNameVi': 'Coach An',
        'signatureSkillVi': 'Cán Cân An Sinh & Chế Tài Pháp Lý',
        'counterTipVi': 'Phân biệt nghĩa vụ pháp lý bắt buộc của doanh nghiệp với hoạt động thiện nguyện tự nguyện.',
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
        scaled_hp = int(round(spec['baseHp'] * (1.0 + 0.22 * (b_lv - 1) + 0.08 * (p_lv - 1))))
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
    """Khởi tạo trận đấu Boss đúng môn học THPT được chọn với bộ đề QĐ 764 thời gian thực (`60/40` + `100% dedup`)."""
    cfg = settings or get_settings()
    boss = get_boss_spec_for_subject(
        subject_code,
        player_level=player_level,
        boss_level=boss_level,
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
        settings=cfg,
        ref_date=ref_date,
    )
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
        'questions': exam_bundle['questions'],
    }
