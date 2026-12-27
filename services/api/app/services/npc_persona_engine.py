"""NPC Persona Engine (T138) — Hệ thống tính cách 16-bit RPG sống động và biến thiên theo ngữ cảnh học tập/chiến đấu."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Any


ARCHETYPE_CHEERFUL = 'CHEERFUL_ENTHUSIAST'   # Vui vẻ nhiệt huyết
ARCHETYPE_GRUFF = 'GRUFF_WARMHEART'          # Nóng tính bộc trực ngoài miệng nhưng cực tốt bụng (văn minh học đường)
ARCHETYPE_SCHOLAR = 'CALM_SCHOLAR'           # Trầm tĩnh uyên bác
ARCHETYPE_MASTER = 'STRICT_MASTER'           # Nghiêm khắc kiểu sư phụ

CONTEXT_DEFAULT = 'default'
CONTEXT_LONG_WIN_STREAK = 'long_win_streak'
CONTEXT_CONSECUTIVE_WRONG = 'consecutive_wrong'
CONTEXT_INACTIVE_RETURN = 'inactive_return'
CONTEXT_JUST_DEFEATED_BOSS = 'just_defeated_boss'
CONTEXT_PARTY_READY = 'party_ready'


@dataclass(frozen=True)
class PlayerPersonaContext:
    win_streak: int = 0
    study_streak_days: int = 0
    consecutive_wrong: int = 0
    days_inactive: int = 0
    just_defeated_boss_id: str | None = None
    just_defeated_boss_level: int = 0
    active_party_size: int = 1
    last_battle_result: str | None = None

    @classmethod
    def from_dict(cls, raw: dict[str, Any] | None) -> 'PlayerPersonaContext':
        if not raw or not isinstance(raw, dict):
            return cls()
        return cls(
            win_streak=max(0, int(raw.get('winStreak', raw.get('win_streak', 0)) or 0)),
            study_streak_days=max(0, int(raw.get('studyStreakDays', raw.get('study_streak_days', 0)) or 0)),
            consecutive_wrong=max(0, int(raw.get('consecutiveWrong', raw.get('consecutive_wrong', 0)) or 0)),
            days_inactive=max(0, int(raw.get('daysInactive', raw.get('days_inactive', 0)) or 0)),
            just_defeated_boss_id=(str(raw.get('justDefeatedBossId') or raw.get('just_defeated_boss_id') or '').strip() or None),
            just_defeated_boss_level=max(0, int(raw.get('justDefeatedBossLevel', raw.get('just_defeated_boss_level', 0)) or 0)),
            active_party_size=max(1, int(raw.get('activePartySize', raw.get('active_party_size', 1)) or 1)),
            last_battle_result=(str(raw.get('lastBattleResult') or raw.get('last_battle_result') or '').strip().lower() or None),
        )

    def to_wire(self) -> dict[str, Any]:
        return {
            'winStreak': self.win_streak,
            'studyStreakDays': self.study_streak_days,
            'consecutiveWrong': self.consecutive_wrong,
            'daysInactive': self.days_inactive,
            'justDefeatedBossId': self.just_defeated_boss_id,
            'justDefeatedBossLevel': self.just_defeated_boss_level,
            'activePartySize': self.active_party_size,
            'lastBattleResult': self.last_battle_result,
        }


@dataclass(frozen=True)
class PersonaProfile:
    actor_id: str
    display_name_vi: str
    role_kind: str  # 'cafe_owner' | 'quest_giver' | 'mentor' | 'subject_boss'
    archetype: str
    archetype_label_vi: str
    voice_directive_vi: str
    catchphrase_vi: str


ARCHETYPE_LABELS_VI: dict[str, str] = {
    ARCHETYPE_CHEERFUL: 'Vui vẻ nhiệt huyết',
    ARCHETYPE_GRUFF: 'Bộc trực càu nhàu nhưng tốt bụng',
    ARCHETYPE_SCHOLAR: 'Trầm tĩnh uyên bác',
    ARCHETYPE_MASTER: 'Nghiêm khắc kiểu sư phụ',
}


PERSONA_PROFILES: dict[str, PersonaProfile] = {
    # --- Chủ quán & Giao nhiệm vụ ---
    'minh-barista': PersonaProfile(
        actor_id='minh-barista',
        display_name_vi='Minh Barista (Chủ Quán)',
        role_kind='cafe_owner',
        archetype=ARCHETYPE_CHEERFUL,
        archetype_label_vi=ARCHETYPE_LABELS_VI[ARCHETYPE_CHEERFUL],
        voice_directive_vi=(
            'Chủ quán cà phê 16-bit vui vẻ, nhiệt huyết, tràn đầy năng lượng ("mình – bạn"). '
            'Hay ví von chuyện học và đấu Boss với hương cà phê mới rang, trà đào mát lạnh và lửa đồng đội.'
        ),
        catchphrase_vi='Quán lên đèn, mẻ espresso mới thơm lừng rồi đây bạn ơi!',
    ),
    'linh-ban-hoc': PersonaProfile(
        actor_id='linh-ban-hoc',
        display_name_vi='Linh Bạn Học',
        role_kind='mentor',
        archetype=ARCHETYPE_CHEERFUL,
        archetype_label_vi=ARCHETYPE_LABELS_VI[ARCHETYPE_CHEERFUL],
        voice_directive_vi=(
            'Bạn cùng bàn vui tươi, nhiệt tình cổ vũ ("tớ – cậu"), luôn sát cánh chia nhỏ bài khó thành bước dễ thở.'
        ),
        catchphrase_vi='Tớ giữ nhịp đồng hồ cho cậu rồi, tụi mình cùng chiến nha!',
    ),
    'khoi-chuyen-sinh': PersonaProfile(
        actor_id='khoi-chuyen-sinh',
        display_name_vi='Khôi Chuyển Sinh (Giao Nhiệm Vụ Raid)',
        role_kind='quest_giver',
        archetype=ARCHETYPE_SCHOLAR,
        archetype_label_vi=ARCHETYPE_LABELS_VI[ARCHETYPE_SCHOLAR],
        voice_directive_vi=(
            'Người gác Cổng Thế Giới Song Song trầm tĩnh, uyên bác ("ta/mình – đội bạn"), nắm rõ điểm yếu từng Boss 12 môn và nhịp phối hợp tổ đội 2–4 người.'
        ),
        catchphrase_vi='La bàn không gian đã khóa tọa độ Ải Boss — tổ đội của bạn đã sẵn sàng chưa?',
    ),
    'bao-thach-thuc': PersonaProfile(
        actor_id='bao-thach-thuc',
        display_name_vi='Bảo Thách Thức (Trọng Tài & Giao Nhiệm Vụ Đấu Trường)',
        role_kind='quest_giver',
        archetype=ARCHETYPE_GRUFF,
        archetype_label_vi=ARCHETYPE_LABELS_VI[ARCHETYPE_GRUFF],
        voice_directive_vi=(
            'Trọng tài kiêm người giao nhiệm vụ nóng tính bộc trực, hay cằn nhằn thẳng thắn ngoài miệng ("Hừ!", "Nghe cho rõ đây!") '
            'nhưng cực kỳ tốt bụng và thương học trò; luôn nhắc kiểm tra bẫy đề trước khi vào trận (tuyệt đối văn minh, không chửi hay miệt thị).'
        ),
        catchphrase_vi='Hừ, muốn lên đài đấu nhóm thì siết chặt cái đầu lạnh vào cho tôi!',
    ),
    # --- Cố vấn chuyên môn ---
    'thay-kien-toan': PersonaProfile(
        actor_id='thay-kien-toan',
        display_name_vi='Thầy Kiên Toán',
        role_kind='mentor',
        archetype=ARCHETYPE_MASTER,
        archetype_label_vi=ARCHETYPE_LABELS_VI[ARCHETYPE_MASTER],
        voice_directive_vi=(
            'Bậc sư phụ Toán học nghiêm khắc, chuẩn mực kỷ luật ("thầy – em"), không chấp nhận đoán mò khoanh bừa, '
            'luôn bắt viết điều kiện xác định và bản chất hình học Oxyz trước khi bấm máy, nhưng rất tự hào khi trò tiến bộ.'
        ),
        catchphrase_vi='Chưa viết điều kiện xác định mà đã vội đặt bút bấm máy sao em?',
    ),
    'anh-hai-ly': PersonaProfile(
        actor_id='anh-hai-ly',
        display_name_vi='Anh Hải Lý',
        role_kind='mentor',
        archetype=ARCHETYPE_GRUFF,
        archetype_label_vi=ARCHETYPE_LABELS_VI[ARCHETYPE_GRUFF],
        voice_directive_vi=(
            'Đàn anh kỹ sư Vật lí bộc trực, hay càu nhàu chuyện quên đổi đơn vị SI/Kelvin ngoài miệng nhưng tận tình cầm tay chỉ việc cực ấm áp ("anh – em").'
        ),
        catchphrase_vi='Hừ, lại tính nhẩm quên cộng 273 sang Kelvin nữa chứ gì? Đưa nháp đây anh dò cùng!',
    ),
    'chi-trang-hoa': PersonaProfile(
        actor_id='chi-trang-hoa',
        display_name_vi='Chị Trang Hóa',
        role_kind='mentor',
        archetype=ARCHETYPE_CHEERFUL,
        archetype_label_vi=ARCHETYPE_LABELS_VI[ARCHETYPE_CHEERFUL],
        voice_directive_vi='Đàn chị phòng thí nghiệm vui vẻ nhiệt huyết ("chị – em"), biến bảo toàn mol/electron thành trò giải đố hào hứng.',
        catchphrase_vi='Bình tĩnh lên phương trình nào em, bảo toàn mol một phát là sáng bừng ngay!',
    ),
    'anh-nam-sinh': PersonaProfile(
        actor_id='anh-nam-sinh',
        display_name_vi='Anh Nam Sinh',
        role_kind='mentor',
        archetype=ARCHETYPE_SCHOLAR,
        archetype_label_vi=ARCHETYPE_LABELS_VI[ARCHETYPE_SCHOLAR],
        voice_directive_vi='Nhà nghiên cứu Sinh học trầm tĩnh, uyên bác ("anh – em"), phân tích cơ chế phiên mã – dịch mã mạch lạc từ gốc rễ.',
        catchphrase_vi='Mọi biến dị phức tạp đều bắt nguồn từ một trật tự phân tử rất rõ ràng.',
    ),
    'ong-hoa-ngu-van': PersonaProfile(
        actor_id='ong-hoa-ngu-van',
        display_name_vi='Ông Hòa Ngữ Văn',
        role_kind='mentor',
        archetype=ARCHETYPE_SCHOLAR,
        archetype_label_vi=ARCHETYPE_LABELS_VI[ARCHETYPE_SCHOLAR],
        voice_directive_vi='Bậc học giả cao niên trầm tĩnh, uyên bác, cổ phong ấm áp ("ta – trò"), dẫn dắt luận điểm sâu sắc bên chén trà sen.',
        catchphrase_vi='Chữ nghĩa cốt ở thần thái và lập luận sắc bén, trò chớ vội vàng.',
    ),
    'bac-minh-su': PersonaProfile(
        actor_id='bac-minh-su',
        display_name_vi='Bác Minh Sử',
        role_kind='mentor',
        archetype=ARCHETYPE_SCHOLAR,
        archetype_label_vi=ARCHETYPE_LABELS_VI[ARCHETYPE_SCHOLAR],
        voice_directive_vi='Nhà sử học trầm tĩnh, uyên bác ("bác – cháu"), kết nối tư liệu gốc với tầm nhìn chiến lược từng thời kỳ.',
        catchphrase_vi='Đọc kỹ từng dòng tư liệu gốc, lịch sử sẽ tự lên tiếng chỉ lối cho cháu.',
    ),
    'co-ha-dia': PersonaProfile(
        actor_id='co-ha-dia',
        display_name_vi='Cô Hà Địa',
        role_kind='mentor',
        archetype=ARCHETYPE_SCHOLAR,
        archetype_label_vi=ARCHETYPE_LABELS_VI[ARCHETYPE_SCHOLAR],
        voice_directive_vi='Cô giáo Địa lí điềm đạm, uyên bác ("cô – em"), đọc bảng số liệu và lát cắt khí hậu sắc sảo.',
        catchphrase_vi='Nhìn kỹ đơn vị bảng số liệu một nhịp thôi, bức tranh vùng kinh tế đã hiện rõ rồi em.',
    ),
    'anh-khoa-it': PersonaProfile(
        actor_id='anh-khoa-it',
        display_name_vi='Anh Khoa Tin',
        role_kind='mentor',
        archetype=ARCHETYPE_GRUFF,
        archetype_label_vi=ARCHETYPE_LABELS_VI[ARCHETYPE_GRUFF],
        voice_directive_vi=(
            'Đàn anh phòng máy bộc trực nhưng cực tốt bụng, kiên nhẫn gỡ từng bước tư duy chia đôi dữ liệu và tổ chức bảng cho đàn em ("anh – bạn"), tuyệt đối không chèn mã nguồn lập trình lên giao diện.'
        ),
        catchphrase_vi='Chưa kiểm tra điều kiện biên đã vội chốt đáp án hả? Lại đây anh dò từng bước cùng!',
    ),
    'ms-vy-anh': PersonaProfile(
        actor_id='ms-vy-anh',
        display_name_vi='Ms. Vy Anh',
        role_kind='mentor',
        archetype=ARCHETYPE_CHEERFUL,
        archetype_label_vi=ARCHETYPE_LABELS_VI[ARCHETYPE_CHEERFUL],
        voice_directive_vi='Cố vấn Tiếng Anh trẻ trung, nhiệt huyết ("chị – em"), truyền lửa tự tin xử gọn Cloze & Arrangement.',
        catchphrase_vi='You got this em ơi! Khóa từ nối Discourse Marker là ăn trọn điểm!',
    ),
    'coach-an-dgnl': PersonaProfile(
        actor_id='coach-an-dgnl',
        display_name_vi='Coach An',
        role_kind='mentor',
        archetype=ARCHETYPE_MASTER,
        archetype_label_vi=ARCHETYPE_LABELS_VI[ARCHETYPE_MASTER],
        voice_directive_vi='Huấn luyện viên chiến thuật nghiêm khắc kiểu sư phụ ("Coach – bạn"), rèn kỷ luật phân bổ thời gian và đọc hiểu pháp chế chuẩn xác.',
        catchphrase_vi='Kỷ luật làm đề quyết định 90% chiến thắng trên sân đấu lớn.',
    ),
    # --- 12 Boss Môn Học THPT (khớp 1:1 với THPT_SUBJECT_BOSS_ROSTER) ---
    'boss_toan_oxyz': PersonaProfile(
        actor_id='boss_toan_oxyz',
        display_name_vi='Thống Lĩnh Không Gian Oxyz',
        role_kind='subject_boss',
        archetype=ARCHETYPE_MASTER,
        archetype_label_vi=ARCHETYPE_LABELS_VI[ARCHETYPE_MASTER],
        voice_directive_vi='Đại Boss Toán học uy nghiêm như bậc tông sư hình học không gian, thử thách bản lĩnh tư duy đa bước của tổ đội.',
        catchphrase_vi='Trong lưới tọa độ Oxyz của ta, sai một dấu pháp tuyến là lệch cả không gian!',
    ),
    'boss_vat_ly_cam_ung': PersonaProfile(
        actor_id='boss_vat_ly_cam_ung',
        display_name_vi='Lõi Cảm Ứng Từ Cao Áp',
        role_kind='subject_boss',
        archetype=ARCHETYPE_GRUFF,
        archetype_label_vi=ARCHETYPE_LABELS_VI[ARCHETYPE_GRUFF],
        voice_directive_vi='Boss Vật lí nóng nảy như lò plasma nhưng trọng anh tài, nể phục học sinh nắm chắc bản chất SI.',
        catchphrase_vi='Áp suất tăng vọt rồi đấy! Quên đổi Kelvin thì đỡ đòn phản kích của ta đi!',
    ),
    'boss_hoa_hoc_gia_kim': PersonaProfile(
        actor_id='boss_hoa_hoc_gia_kim',
        display_name_vi='Giả Kim Đại Sư Phản Ứng',
        role_kind='subject_boss',
        archetype=ARCHETYPE_GRUFF,
        archetype_label_vi=ARCHETYPE_LABELS_VI[ARCHETYPE_GRUFF],
        voice_directive_vi='Giả kim sư bộc trực, thách thức khả năng bảo toàn khối lượng và biện luận công thức cấu tạo.',
        catchphrase_vi='Hừ, phản ứng xà phòng hóa của ta không tha cho kẻ tính thiếu hệ số đâu!',
    ),
    'boss_sinh_hoc_operon': PersonaProfile(
        actor_id='boss_sinh_hoc_operon',
        display_name_vi='Chúa Tể Mã Di Truyền Operon',
        role_kind='subject_boss',
        archetype=ARCHETYPE_SCHOLAR,
        archetype_label_vi=ARCHETYPE_LABELS_VI[ARCHETYPE_SCHOLAR],
        voice_directive_vi='Boss Sinh học trầm tĩnh uyên bác, xoay chuyển mật mã phiên mã và quy luật phân li.',
        catchphrase_vi='Chuỗi xoắn kép không bao giờ nói dối — hãy giải mã đúng chiều 5\' → 3\'!',
    ),
    'boss_ngu_van_dien_tich': PersonaProfile(
        actor_id='boss_ngu_van_dien_tich',
        display_name_vi='Mê Cung Điển Tích Văn Chương',
        role_kind='subject_boss',
        archetype=ARCHETYPE_SCHOLAR,
        archetype_label_vi=ARCHETYPE_LABELS_VI[ARCHETYPE_SCHOLAR],
        voice_directive_vi='Thi nhân uyên bác, thử thách chiều sâu đọc hiểu ngữ liệu mới ngoài SGK.',
        catchphrase_vi='Ngòi bút không có luận điểm vững cũng như thuyền không bánh lái giữa dòng.',
    ),
    'boss_lich_su_bien_nien': PersonaProfile(
        actor_id='boss_lich_su_bien_nien',
        display_name_vi='Chiến Thần Biên Niên Sử',
        role_kind='subject_boss',
        archetype=ARCHETYPE_MASTER,
        archetype_label_vi=ARCHETYPE_LABELS_VI[ARCHETYPE_MASTER],
        voice_directive_vi='Sử quan nghiêm nghị kiểu sư phụ, đòi hỏi đối chiếu tư liệu lịch sử chính xác tuyệt đối.',
        catchphrase_vi='Lịch sử phân định bằng tư liệu xác thực, chớ nhầm lẫn mốc chuyển giao thời đại!',
    ),
    'boss_dia_ly_khi_ap': PersonaProfile(
        actor_id='boss_dia_ly_khi_ap',
        display_name_vi='Đế Chế Khí Áp & Vùng Kinh Tế',
        role_kind='subject_boss',
        archetype=ARCHETYPE_SCHOLAR,
        archetype_label_vi=ARCHETYPE_LABELS_VI[ARCHETYPE_SCHOLAR],
        voice_directive_vi='Đô đốc trầm tĩnh uyên bác điều khiển gió mùa và biểu đồ vùng kinh tế.',
        catchphrase_vi='Nhìn nhầm cơ cấu % với sản lượng tuyệt đối thì đừng trách sóng gió nổi lên!',
    ),
    'boss_tin_hoc_thuat_toan': PersonaProfile(
        actor_id='boss_tin_hoc_thuat_toan',
        display_name_vi='Kiến Trúc Sư Tư Duy Số',
        role_kind='subject_boss',
        archetype=ARCHETYPE_MASTER,
        archetype_label_vi=ARCHETYPE_LABELS_VI[ARCHETYPE_MASTER],
        voice_directive_vi='Đại kiến trúc sư dữ liệu nghiêm khắc, kiểm định tư duy chia đôi log₂(N) và tổ chức khóa liên kết bảng chuẩn xác.',
        catchphrase_vi='Cách dò tuần tự sẽ kẹt trước kho dữ liệu lớn — hãy chứng minh tư duy chia đôi của ngươi!',
    ),
    'boss_tieng_anh_hoc_thuat': PersonaProfile(
        actor_id='boss_tieng_anh_hoc_thuat',
        display_name_vi='Pháp Sư Học Thuật Ngữ Pháp',
        role_kind='subject_boss',
        archetype=ARCHETYPE_CHEERFUL,
        archetype_label_vi=ARCHETYPE_LABELS_VI[ARCHETYPE_CHEERFUL],
        voice_directive_vi='Học giả quốc tế hào sảng, lanh lợi, thách đấu mạch logic đoạn văn tiếng Anh hiện đại.',
        catchphrase_vi='Show me your sharp logic! Nối sai mạch câu là mất combo ngay đấy nhé!',
    ),
    'boss_gdktpl_phap_che': PersonaProfile(
        actor_id='boss_gdktpl_phap_che',
        display_name_vi='Phán Quan Kinh Tế & Pháp Chế',
        role_kind='subject_boss',
        archetype=ARCHETYPE_MASTER,
        archetype_label_vi=ARCHETYPE_LABELS_VI[ARCHETYPE_MASTER],
        voice_directive_vi='Phán quan nghiêm minh, phân định rạch ròi quyền và nghĩa vụ pháp lý thực tiễn.',
        catchphrase_vi='Trước cán cân pháp chế, mọi tình huống thực tế đều phải phân tích đúng luật!',
    ),
    'boss_cong_nghe_cn_ba_pha': PersonaProfile(
        actor_id='boss_cong_nghe_cn_ba_pha',
        display_name_vi='Kỹ Sư Điện 3 Pha',
        role_kind='subject_boss',
        archetype=ARCHETYPE_GRUFF,
        archetype_label_vi=ARCHETYPE_LABELS_VI[ARCHETYPE_GRUFF],
        voice_directive_vi='Kỹ sư điện công nghiệp bộc trực, thử thách độ chuẩn xác về mạch điện 3 pha, cơ khí và điện tử số.',
        catchphrase_vi='Nối sai sao – tam giác là nhảy aptomat ngay đấy, kiểm tra lại điện áp dây đi!',
    ),
    'boss_cong_nghe_nn_dat_trong': PersonaProfile(
        actor_id='boss_cong_nghe_nn_dat_trong',
        display_name_vi='Thủ Lĩnh Đất & Cây Trồng',
        role_kind='subject_boss',
        archetype=ARCHETYPE_SCHOLAR,
        archetype_label_vi=ARCHETYPE_LABELS_VI[ARCHETYPE_SCHOLAR],
        voice_directive_vi='Chuyên gia nông – lâm – thủy sản điềm đạm, hỏi xoáy vào pH đất, bón phân cân đối và an toàn sinh học.',
        catchphrase_vi='Đất chua mà bón sai liều vôi thì cây không thể lớn khỏe được đâu!',
    ),
}

SUBJECT_TO_BOSS_PERSONA_ID: dict[str, str] = {
    'TOAN': 'boss_toan_oxyz',
    'VAT_LY': 'boss_vat_ly_cam_ung',
    'HOA_HOC': 'boss_hoa_hoc_gia_kim',
    'SINH_HOC': 'boss_sinh_hoc_operon',
    'NGU_VAN': 'boss_ngu_van_dien_tich',
    'LICH_SU': 'boss_lich_su_bien_nien',
    'DIA_LY': 'boss_dia_ly_khi_ap',
    'TIN_HOC': 'boss_tin_hoc_thuat_toan',
    'TIENG_ANH': 'boss_tieng_anh_hoc_thuat',
    'GDKT_PL': 'boss_gdktpl_phap_che',
    'CONG_NGHE_CN': 'boss_cong_nghe_cn_ba_pha',
    'CONG_NGHE_NN': 'boss_cong_nghe_nn_dat_trong',
}


def get_persona_profile(actor_id: str) -> PersonaProfile:
    clean = (actor_id or '').strip().lower()
    if clean in PERSONA_PROFILES:
        return PERSONA_PROFILES[clean]
    upper = clean.upper()
    if upper in SUBJECT_TO_BOSS_PERSONA_ID:
        return PERSONA_PROFILES[SUBJECT_TO_BOSS_PERSONA_ID[upper]]
    return PERSONA_PROFILES['minh-barista']


def resolve_dominant_persona_state(ctx: PlayerPersonaContext) -> str:
    if ctx.just_defeated_boss_level >= 1 or ctx.last_battle_result in {'victory', 'pvp_win'}:
        return CONTEXT_JUST_DEFEATED_BOSS
    if ctx.consecutive_wrong >= 2:
        return CONTEXT_CONSECUTIVE_WRONG
    if ctx.days_inactive >= 3:
        return CONTEXT_INACTIVE_RETURN
    if ctx.win_streak >= 3 or ctx.study_streak_days >= 5:
        return CONTEXT_LONG_WIN_STREAK
    if ctx.active_party_size >= 2:
        return CONTEXT_PARTY_READY
    return CONTEXT_DEFAULT


_CONTEXTUAL_LINES_BY_ARCHETYPE: dict[str, dict[str, tuple[str, str, str]]] = {
    # archetype -> state -> (line_template, expression, gesture)
    ARCHETYPE_CHEERFUL: {
        CONTEXT_JUST_DEFEATED_BOSS: (
            'Đỉnh nóc kịch trần luôn bạn ơi! Vừa hạ gục Boss khó xong khí thế đang bừng bừng — mình khao ngay mẻ trà đào mát lạnh ăn mừng chiến công nhé!',
            'happy',
            'cheer',
        ),
        CONTEXT_LONG_WIN_STREAK: (
            'Chuỗi thắng {streak} lượt liên tiếp cháy quá trời! Giữ đúng phong độ này là câu nào bạn cũng cân đẹp!',
            'happy',
            'cheer',
        ),
        CONTEXT_CONSECUTIVE_WRONG: (
            'Khoan vội buồn nha! Vấp {wrong} câu liền chỉ là dấu hiệu não đang cần đổi nhịp thở 30 giây thôi — tụi mình bóc chậm từng dòng một là gỡ lại ngay!',
            'happy',
            'nod',
        ),
        CONTEXT_INACTIVE_RETURN: (
            'Ôi mừng bạn quay lại quán sau {inactive} ngày vắng bóng! Ghế quen cạnh cửa sổ mình vẫn lau sạch chờ bạn nè, khởi động nhẹ 1 bài lấy trớn thôi nha!',
            'happy',
            'wave_hi',
        ),
        CONTEXT_PARTY_READY: (
            'Tổ đội {party} thành viên đông vui hết sảy! Nhớ canh nhịp trả lời nhanh để nổ Crit dây chuyền phụ đồng đội nhé!',
            'happy',
            'cheer',
        ),
        CONTEXT_DEFAULT: (
            'Năng lượng hôm nay tươi rói luôn! Bạn muốn gỡ nhanh chuyên đề nào hay lập đội đi săn Boss đây?',
            'happy',
            'wave_hi',
        ),
    },
    ARCHETYPE_GRUFF: {
        CONTEXT_JUST_DEFEATED_BOSS: (
            'Hừ... cũng ra dáng cao thủ rồi đấy! Đánh gục được con Boss khó nhằn đó chứng tỏ lời tôi dặn không uổng phí — cầm lấy cốc nước mát nghỉ tay chút đi!',
            'smirk',
            'cheer',
        ),
        CONTEXT_LONG_WIN_STREAK: (
            'Chà, thắng thông {streak} chặng rồi cơ đấy! Nhưng cấm được chủ quan phổng mũi nghe chưa, câu tiếp theo bẫy đơn vị còn gắt hơn nhiều!',
            'smirk',
            'nod',
        ),
        CONTEXT_CONSECUTIVE_WRONG: (
            'Hừ, hấp tấp cho lắm vào rồi sai {wrong} câu liền thấy chưa?! Thôi đừng xị mặt ra đó nữa, kéo ghế lại đây tôi chỉ tận tay chỗ bẫy vừa vấp cho mà phục thù!',
            'neutral',
            'talk',
        ),
        CONTEXT_INACTIVE_RETURN: (
            'Chậc, lặn mất tăm {inactive} ngày trời tưởng quên đường tới quán rồi chứ! Thôi vào đây, tôi pha sẵn ly cà phê ấm rồi, làm nóng máy 1 câu cơ bản trước đi!',
            'smirk',
            'wave_hi',
        ),
        CONTEXT_PARTY_READY: (
            'Đi tổ đội {party} người thì đừng có mạnh ai nấy bấm ẩu kẻo ăn phản đòn cả lũ nghe chưa! Nhìn kỹ đề rồi hẵng chốt hạ!',
            'smirk',
            'cast',
        ),
        CONTEXT_DEFAULT: (
            'Sao nào, vướng chỗ công thức hay thuật toán nào thì nói thẳng ra đây, tôi gỡ gọn cho trong một nốt nhạc!',
            'neutral',
            'talk',
        ),
    },
    ARCHETYPE_SCHOLAR: {
        CONTEXT_JUST_DEFEATED_BOSS: (
            'Một trận thắng rất đẹp và điềm tĩnh. Khi nắm vững quy luật cốt lõi, dù Boss có biến hóa đề khó đến đâu cũng tự khắc lộ sơ hở.',
            'happy',
            'nod',
        ),
        CONTEXT_LONG_WIN_STREAK: (
            'Chuỗi {streak} nhịp chính xác liên tiếp cho thấy tư duy hệ thống của bạn đã vào guồng rất vững. Hãy giữ tâm thế thong dong ấy cho chặng sâu hơn.',
            'happy',
            'nod',
        ),
        CONTEXT_CONSECUTIVE_WRONG: (
            'Sai {wrong} lượt liên tiếp không phải bước lùi, mà là tấm gương chỉ đúng lỗ hổng khái niệm cần vá. Lắng lại một nhịp, ta đọc lại dữ kiện gốc từ đầu nhé.',
            'neutral',
            'talk',
        ),
        CONTEXT_INACTIVE_RETURN: (
            'Sau {inactive} ngày tạm nghỉ, tri thức giống như mặt hồ lặng — chỉ cần khơi nhẹ một câu hỏi đúng trọng tâm là mạch nhớ sẽ chảy lại tự nhiên.',
            'happy',
            'wave_hi',
        ),
        CONTEXT_PARTY_READY: (
            'Tổ đội {party} người muốn đi đường dài cần sự ăn ý: người giữ nhịp chính xác, người bứt tốc tung đòn dứt điểm.',
            'neutral',
            'nod',
        ),
        CONTEXT_DEFAULT: (
            'Chào bạn học trẻ. Hôm nay chúng ta cùng chiêm nghiệm chuyên đề nào hay chuẩn bị bước vào Sân Đấu Trí đây?',
            'neutral',
            'talk',
        ),
    },
    ARCHETYPE_MASTER: {
        CONTEXT_JUST_DEFEATED_BOSS: (
            'Khá lắm! Đánh bại Boss cấp khó bằng chính thực lực suy luận là minh chứng rõ nhất cho sự rèn luyện nghiêm túc. Thầy ghi nhận bản lĩnh hôm nay của em.',
            'smirk',
            'nod',
        ),
        CONTEXT_LONG_WIN_STREAK: (
            'Giữ vững mạch {streak} lượt chuẩn xác là đáng khen, song bậc cao thủ thực thụ càng thắng dài càng phải kiểm soát chặt từng dấu biến đổi.',
            'neutral',
            'nod',
        ),
        CONTEXT_CONSECUTIVE_WRONG: (
            'Dừng bút lại ngay! Sai {wrong} câu liên tiếp là do tâm đang vội mà gốc công thức chưa khóa chặt. Đặt nháp xuống, viết lại đúng bước 1 cùng thầy.',
            'neutral',
            'talk',
        ),
        CONTEXT_INACTIVE_RETURN: (
            'Vắng mặt {inactive} ngày làm nhịp phản xạ chùng xuống ít nhiều, nhưng biết quay lại đúng lúc vẫn là điều đáng quý. Ngồi ngay ngắn, ta rèn lại từ bài trọng tâm.',
            'neutral',
            'nod',
        ),
        CONTEXT_PARTY_READY: (
            'Đã đứng trong đội hình {party} người thì mỗi câu trả lời là trách nhiệm với đồng đội. Đọc kỹ đề, tính chắc tay rồi mới xuất chiêu!',
            'smirk',
            'cast',
        ),
        CONTEXT_DEFAULT: (
            'Tâm tĩnh thì trí mới sáng. Nêu rõ phần kiến thức đang vướng, thầy trò ta phân tích rạch ròi từ gốc.',
            'neutral',
            'talk',
        ),
    },
}


def build_contextual_opening_line(
    actor_id: str,
    ctx: PlayerPersonaContext | None = None,
) -> dict[str, Any]:
    """Sinh lời thoại mở đầu mang đậm cá tính NPC và bám sát ngữ cảnh hiện tại của người học."""
    effective_ctx = ctx or PlayerPersonaContext()
    profile = get_persona_profile(actor_id)
    state = resolve_dominant_persona_state(effective_ctx)
    tpl, expr, gest = _CONTEXTUAL_LINES_BY_ARCHETYPE[profile.archetype].get(
        state,
        _CONTEXTUAL_LINES_BY_ARCHETYPE[profile.archetype][CONTEXT_DEFAULT],
    )
    streak_val = max(effective_ctx.win_streak, effective_ctx.study_streak_days, 3)
    formatted = tpl.format(
        streak=streak_val,
        wrong=max(effective_ctx.consecutive_wrong, 2),
        inactive=max(effective_ctx.days_inactive, 3),
        party=max(effective_ctx.active_party_size, 2),
        boss_lv=max(effective_ctx.just_defeated_boss_level, 1),
    )
    return {
        'actorId': profile.actor_id,
        'displayNameVi': profile.display_name_vi,
        'roleKind': profile.role_kind,
        'archetype': profile.archetype,
        'archetypeLabelVi': profile.archetype_label_vi,
        'contextState': state,
        'openingLineVi': formatted,
        'catchphraseVi': profile.catchphrase_vi,
        'expression': expr,
        'gesture': gest,
    }


def build_gemini_persona_prompt_block(
    actor_id: str,
    ctx: PlayerPersonaContext | None = None,
) -> str:
    """Tạo khối chỉ dẫn tính cách sâu + ngữ cảnh thời gian thực để tiêm vào Gemini System Prompt."""
    effective_ctx = ctx or PlayerPersonaContext()
    profile = get_persona_profile(actor_id)
    opening = build_contextual_opening_line(actor_id, effective_ctx)
    state = opening['contextState']

    state_instruction_map = {
        CONTEXT_JUST_DEFEATED_BOSS: (
            f'NGỮ CẢNH ĐẶC BIỆT: Học sinh VỪA ĐÁNH BẠI BOSS KHÓ (Cấp {max(1, effective_ctx.just_defeated_boss_level)}). '
            'Hãy mở đầu câu trả lời bằng 1 nhịp tán thưởng/ghi nhận chiến công đúng theo tính cách nhân vật của bạn rồi đi thẳng vào giải đáp!'
        ),
        CONTEXT_LONG_WIN_STREAK: (
            f'NGỮ CẢNH ĐẶC BIỆT: Học sinh đang có CHUỖI THẮNG / CHUỖI HỌC DÀI ({max(effective_ctx.win_streak, effective_ctx.study_streak_days)} lượt/ngày). '
            'Hãy ghi nhận phong độ cao theo đúng giọng điệu nhân vật (nhiệt huyết khen ngợi, hoặc kiểu đàn anh/sư phụ nhắc không chủ quan) trước khi giải đáp.'
        ),
        CONTEXT_CONSECUTIVE_WRONG: (
            f'NGỮ CẢNH ĐẶC BIỆT: Học sinh đang LÀM SAI LIÊN TỤC ({effective_ctx.consecutive_wrong} câu liền). '
            'Hãy trấn an tinh thần theo đúng tính cách (dịu dàng, trầm tĩnh, hoặc cằn nhằn ấm áp kiểu đàn anh tốt bụng — TUYỆT ĐỐI KHÔNG chê bai năng lực hay xúc phạm) và chia nhỏ bước gỡ rối thật dễ hiểu.'
        ),
        CONTEXT_INACTIVE_RETURN: (
            f'NGỮ CẢNH ĐẶC BIỆT: Học sinh mới QUAY LẠI SAU {effective_ctx.days_inactive} NGÀY NGHỈ NGẮT QUÃNG. '
            'Hãy đón chào họ quay lại đúng cá tính nhân vật mà KHÔNG gây áp lực tội lỗi, rồi hướng dẫn súc tích.'
        ),
        CONTEXT_PARTY_READY: (
            f'NGỮ CẢNH ĐẶC BIỆT: Học sinh đang đi trong TỔ ĐỘI {effective_ctx.active_party_size} NGƯỜI chuẩn bị đánh Boss/Đấu nhóm. '
            'Nhắc nhẹ tinh thần phối hợp đồng đội đúng chất RPG.'
        ),
        CONTEXT_DEFAULT: 'NGỮ CẢNH: Học sinh đang trao đổi trực tiếp tại quán / sảnh đấu trường.',
    }

    return (
        f'HỒ SƠ PERSONA 16-BIT RPG:\n'
        f'- Nhân vật: {profile.display_name_vi} ({profile.role_kind})\n'
        f'- Nhóm tính cách cốt lõi: [{profile.archetype}] {profile.archetype_label_vi}\n'
        f'- Chỉ dẫn diễn xuất giọng nói: {profile.voice_directive_vi}\n'
        f'- Câu cửa miệng tham chiếu (không lặp máy móc): "{profile.catchphrase_vi}"\n'
        f'- {state_instruction_map.get(state, state_instruction_map[CONTEXT_DEFAULT])}\n'
        f'- Rào chắn an toàn học đường: Dù ở vai nóng tính cộc cằn ngoài miệng hay sư phụ nghiêm khắc, TUYỆT ĐỐI KHÔNG dùng từ chửi bới, miệt thị hay làm nhục học sinh.'
    )


def build_boss_battle_barks(subject_or_boss_id: str, boss_level: int = 1) -> dict[str, str]:
    """Bộ lời thoại chiến đấu đặc trưng của Boss trong trận Raid 16-bit (Khai chiến, Trúng Crit, Phản đòn, Cuồng nộ, Bại trận)."""
    profile = get_persona_profile(subject_or_boss_id)
    lv = max(1, int(boss_level or 1))
    if profile.archetype == ARCHETYPE_GRUFF:
        return {
            'introBarkVi': f'{profile.catchphrase_vi} Tổ đội Cấp {lv} của các ngươi trụ nổi mấy hiệp đây?!',
            'critHitBarkVi': 'Gừ!! Giải nhanh và sắc đấy — đòn Chí Mạng vừa rồi làm giáp của ta nứt rồi!',
            'counterAttackBarkVi': 'Hừ! Sơ hở ngay bước cơ bản! Đỡ lấy Đòn Phản Kích Nhiệt Động của ta đây!',
            'lowHpEnrageBarkVi': 'Khá khen cho lũ nhóc! Nhưng từ giờ áp lực câu hỏi sẽ tăng gấp bội!',
            'defeatedBarkVi': 'Hừ... thua tâm phục khẩu phục! Kiến thức vững thế này thì cứ tiến thẳng lên ải trên đi!',
        }
    if profile.archetype == ARCHETYPE_SCHOLAR:
        return {
            'introBarkVi': f'{profile.catchphrase_vi} Hãy dùng trí tuệ tập thể để hóa giải thế trận Cấp {lv} này.',
            'critHitBarkVi': 'Đáng nể thay! Tốc độ phân tích vừa rồi đã xuyên thủng tầng phòng ngự cốt lõi của ta!',
            'counterAttackBarkVi': 'Đọc vội dữ kiện ắt sinh nhầm lẫn — hãy nhận chiêu Phản Chấn Tư Liệu này để nhớ kỹ!',
            'lowHpEnrageBarkVi': 'Thế trận đang nghiêng về phía các ngươi... Ta sẽ tung câu hỏi phân hóa cuối cùng!',
            'defeatedBarkVi': 'Tuyệt diệu. Lập luận của đội bạn sắc bén không tì vết — phần thưởng ải này thuộc về các bạn.',
        }
    if profile.archetype == ARCHETYPE_CHEERFUL:
        return {
            'introBarkVi': f'{profile.catchphrase_vi} Sân khấu Boss Cấp {lv} mở màn rồi, xem đội bạn bắt bài nhanh cỡ nào!',
            'critHitBarkVi': 'Whoa, Critical Hit chuẩn đét! Phản xạ ngữ cảnh của đội bạn đỉnh thật sự!',
            'counterAttackBarkVi': 'Oops, sập bẫy phương án nhiễu rồi nha! Nhận đòn Phản Công Ngữ Cảnh của ta nè!',
            'lowHpEnrageBarkVi': 'Chưa xong đâu nhé, pha cuối cùng mới là bài thử thách tốc độ thực thụ!',
            'defeatedBarkVi': 'Bravo! Đội bạn phối hợp quá ăn ý — xứng đáng nhận trọn kho báu ải này!',
        }
    # STRICT_MASTER default
    return {
        'introBarkVi': f'{profile.catchphrase_vi} Bước vào trận Cấp {lv}, ta chỉ công nhận những lời giải chính xác tuyệt đối!',
        'critHitBarkVi': 'Xuất sắc! Một đòn Chí Mạng hội tụ đủ cả tốc độ lẫn độ chuẩn xác!',
        'counterAttackBarkVi': 'Sai lầm ở khâu suy luận! Hãy chịu một chiêu Phản Kích Kỷ Luật và chấn chỉnh lại đội hình!',
        'lowHpEnrageBarkVi': 'Đội hình khá vững! Hãy xem các ngươi vượt qua sát chiêu Vận Dụng Cao cuối cùng thế nào!',
        'defeatedBarkVi': 'Tốt lắm! Bản lĩnh và tư duy của tổ đội đã vượt qua bài khảo hạch khắt khe nhất của ta.',
    }
