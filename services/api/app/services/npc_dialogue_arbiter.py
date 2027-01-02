"""4-NPC Dialogue Arbiter cho Quán Học Bình Minh (T222).

Tuân thủ `.team/skills/skill-npc-arbiter.md`:
- Tách bạch nghiêm ngặt 4 vai:
  - `khoi` (Khôi): đồng hồ học/nghỉ, báo thức, đồ uống tâm trạng, manh mối 4:59 sáng (cooldown 30s).
    Không giải bài học thuật; sau 20:00 tuyệt đối không gợi ý cà phê.
  - `linh` (Linh): chữa đề, gợi ý từng bước Socratic, giải thích câu đã kiểm chứng (cooldown 10s).
  - `minh` (Minh): sổ K.04, lỗ hổng kiến thức, bảng phấn, Boss lỗi sai (cooldown 45s).
  - `bao` (Bảo): cổ vũ, giữ chuỗi học, phòng học nhóm, thẻ ngày 9:16 (cooldown 25s).
- Single-speaker `ACTIVE_TURN` lock + hàng đợi ưu tiên:
  `SYSTEM_ALERT=100 > DIRECT_USER_REPLY=90 > LINH_TUTOR=70 > MINH_BOSS=60 > KHOI_PACE=50 > BAO_STREAK=40`.
- FSM mỗi NPC: `IDLE -> GREETING -> ACTIVE_TURN -> COOLING_DOWN` (+ `FALLBACK_OFFLINE`).
- Ring buffer chống lặp 5 câu gần nhất theo `(user_id, npc_id)`.
- Kho thoại dự phòng offline tự nhiên tiếng Việt (3–5 câu mỗi NPC/trigger), 0 từ kỹ thuật bị cấm.
"""

from __future__ import annotations

from collections import deque
from dataclasses import dataclass, field
from datetime import datetime, timedelta, timezone
import re
import threading
import time
from typing import Any, Literal

NpcId = Literal['khoi', 'linh', 'minh', 'bao']
NpcFsmState = Literal['IDLE', 'GREETING', 'ACTIVE_TURN', 'COOLING_DOWN', 'FALLBACK_OFFLINE']

VN_TZ = timezone(timedelta(hours=7))

PRIORITY_LEVELS: dict[str, int] = {
    'SYSTEM_ALERT': 100,
    'DIRECT_USER_REPLY': 90,
    'LINH_TUTOR': 70,
    'MINH_BOSS': 60,
    'KHOI_PACE': 50,
    'BAO_STREAK': 40,
}

# Ánh xạ alias phổ biến trong quán về 4 mã NPC lõi
_NPC_ALIAS_MAP: dict[str, str] = {
    'khoi': 'khoi',
    'khoi-chuyen-sinh': 'khoi',
    'khôi': 'khoi',
    'linh': 'linh',
    'linh-ban-hoc': 'linh',
    'minh': 'minh',
    'minh-barista': 'minh',
    'bao': 'bao',
    'bao-thach-thuc': 'bao',
    'bảo': 'bao',
}

_ACADEMIC_SOLVE_RE = re.compile(
    r'(giải\s+(?:giúp|bài|phương\s*trình|hệ|tích\s*phân|đạo\s*hàm|bất\s*phương\s*trình)'
    r'|tính\s+(?:giá\s*trị|nguyên\s*hàm|thể\s*tích|diện\s*tích|xác\s*suất|mol|điện\s*trở)'
    r'|chứng\s*minh|tìm\s+x\b|cân\s*bằng\s+phản\s*ứng|biến\s*đổi\s+công\s*thức'
    r'|đáp\s*án\s+(?:câu|bài)\s*này|một\s+dao\s*động\s+điều\s*hòa)',
    re.IGNORECASE,
)

_COFFEE_KEYWORD_RE = re.compile(
    r'(cà\s*phê|cafe|coffee|espresso|americano|latte|cappuccino|bạc\s*xỉu|cafein|caffeine|cà\s*phê\s*sữa)',
    re.IGNORECASE,
)

# Các từ kỹ thuật tuyệt đối không được xuất hiện trong thoại học sinh
BANNED_TECH_JARGON_RE = re.compile(
    r'\b(api|llm|json|rag|elo|fsrs|prompt|token|debug|mock|fallback|schema|fine-tune|latex)\b',
    re.IGNORECASE,
)

LATE_EVENING_TEA_SUGGESTIONS: tuple[str, ...] = (
    'trà hoa cúc ấm',
    'sữa ấm ít đường',
    'trà gừng mật ong nhạt',
    'nước ấm pha lát chanh',
    'trà thảo mộc không caffein',
)


@dataclass(frozen=True)
class CoreNpcSpec:
    npc_id: str
    display_name: str
    role_vi: str
    cooldown_seconds: float
    default_priority_key: str
    turn_duration_seconds: float
    offline_pools: dict[str, tuple[str, ...]]


NPC_SPECS: dict[str, CoreNpcSpec] = {
    'khoi': CoreNpcSpec(
        npc_id='khoi',
        display_name='Khôi',
        role_vi='Đồng hồ học/nghỉ, báo thức, đồ uống tâm trạng và manh mối 4:59 sáng',
        cooldown_seconds=30.0,
        default_priority_key='KHOI_PACE',
        turn_duration_seconds=8.0,
        offline_pools={
            'greeting': (
                'Quán mở đèn đón bạn rồi. Hôm nay mình canh nhịp học thật êm nhé.',
                'Đồng hồ quầy vừa điểm nhịp mới, chọn bàn ngồi rồi bắt đầu thôi bạn.',
                'Chào bạn ghé Quán Học Bình Minh! Đặt giờ nghỉ ngắn trước cho đầu óc nhẹ nhàng nha.',
                'Khôi đang giữ nhịp đồng hồ ở quầy. Bạn muốn hẹn giờ báo thức hay nghỉ giải lao?',
            ),
            'pace': (
                'Bạn ngồi tập trung khá lâu rồi đó, đứng dậy vươn vai 2 phút cho mắt nghỉ nhé.',
                'Làm theo từng chặng ngắn sẽ nhớ chắc hơn cày liên tục. Thử đặt nhịp 25 phút rồi nghỉ 5 phút nha.',
                'Uống một ngụm nước ấm, hít sâu 3 nhịp rồi quay lại bàn học sẽ tỉnh táo hơn nhiều.',
                'Đồng hồ báo đã đến lúc thay đổi tư thế. Nghỉ đúng nhịp mới đi đường dài được bạn ơi.',
            ),
            'drink': (
                'Trời mát thế này làm một ly trà đào cam sả ít ngọt cho dễ tập trung nhé.',
                'Buổi sáng khởi động bằng một ly nước mát pha chanh nhẹ là vừa tỉnh vừa êm bụng.',
                'Nếu thấy hơi mỏi mắt, thử trà gạo lứt rang ấm ở quầy Khôi pha sẵn nha.',
                'Nước lọc mát và một chút nhạc nhẹ sẽ giúp bạn giữ nhịp đọc đề ổn định hơn đó.',
            ),
            'drink_late': (
                'Sau 20:00 rồi, Khôi mời bạn ly trà hoa cúc ấm để học êm và ngủ ngon giấc nhé.',
                'Tối muộn tránh đồ uống gây mất ngủ nha. Một cốc sữa ấm ít đường là lựa chọn dịu nhất lúc này.',
                'Muộn rồi đó bạn ơi, Khôi đổi sang trà gừng mật ong nhạt để cơ thể thư giãn trước giờ ngủ.',
                'Quán khóa vòi đồ uống đậm sau 20:00 rồi. Bạn nhấp chút nước ấm rồi chuẩn bị nghỉ sớm nhé.',
            ),
            'clue_459': (
                'Chiếc đồng hồ sau quầy lại khựng ở 4:59 sáng… có lẽ chỉ cần giải xong một ý nhỏ là kim lại nhích.',
                'Khôi để ý tờ giấy dưới tách trà ghi đúng giờ 4:59. Bạn có thấy vệt phấn mới trên bảng chưa?',
                'Mỗi lần bạn đi ngủ đúng giờ, ánh đèn góc cửa sổ lúc 4:59 lại sáng thêm một chút.',
                'Tiếng tích tắc lúc 4:59 không hối thúc đâu, nó nhắc mình khép lại việc hôm nay cho trọn vẹn.',
            ),
            'redirect_academic': (
                'Khôi chỉ canh đồng hồ, pha nước và giữ lịch báo thức thôi. Phần giải bài khó bạn hỏi Linh ở bàn bên nhé!',
                'Mấy phép tính và câu hỏi chuyên môn là sở trường của Linh đó. Khôi giữ nước ấm cho hai bạn nha.',
                'Bạn chuyển câu này sang Linh để được gợi ý từng bước rõ ràng nhé, còn Khôi sẽ canh giờ nghỉ giúp bạn.',
                'Khôi không giải đề thay đâu kẻo sai mất! Nhờ Linh đồng hành từng bước ở bàn chữa bài nha.',
            ),
            'alarm': (
                'Báo thức đã được Khôi đặt gọn gàng. Tối nay nghỉ sớm để sáng mai dậy thật nhẹ nhé.',
                'Nhắc nhỏ từ đồng hồ quầy: sắp đến giờ đi ngủ để giữ năng lượng sáng mai đó bạn.',
                'Khôi giữ chuông sáng mai ở chế độ êm dần rồi. Bạn yên tâm khép sách nghỉ ngơi nhé.',
            ),
            'system_alert': (
                'Kết nối hơi chập chờn nhưng đồng hồ và báo thức trên máy vẫn chạy bình thường, bạn cứ yên tâm học tiếp nha.',
                'Quầy đang chuyển sang chế độ yên tĩnh ngắn. Lịch hẹn học và báo thức của bạn vẫn được giữ an toàn.',
                'Mạng đang chậm lại một chút, Khôi giữ nguyên đồng hồ đếm ngược để bạn không bị gián đoạn nhé.',
            ),
        },
    ),
    'linh': CoreNpcSpec(
        npc_id='linh',
        display_name='Linh',
        role_vi='Chữa đề, gợi ý từng bước Socratic và giải thích câu đã kiểm chứng',
        cooldown_seconds=10.0,
        default_priority_key='LINH_TUTOR',
        turn_duration_seconds=10.0,
        offline_pools={
            'greeting': (
                'Tớ ở bàn chữa bài đây! Cậu đọc kỹ câu hỏi rồi nói cho tớ bước đầu tiên cậu nghĩ tới nhé.',
                'Chào cậu, hôm nay mình gỡ từng bước nhỏ thôi — không cần vội ra đáp số ngay đâu.',
                'Linh đã sẵn sàng cùng cậu tách nhỏ câu hỏi. Mình bắt đầu từ dữ kiện đề cho nhé.',
                'Có bước nào còn vướng cậu cứ đưa ra đây, tớ gợi ý nhẹ từng ý một nha.',
            ),
            'tutor': (
                'Trước tiên cậu gạch chân đại lượng đề hỏi rồi viết đúng điều kiện xác định ra nháp nhé.',
                'Đừng nhảy thẳng tới đáp án vội. Cậu thử kiểm tra xem hai vế đang cùng đơn vị hay chưa?',
                'Ý đầu tiên đang đi đúng hướng rồi đó! Bước kế tiếp cậu liên hệ lại công thức gốc xem sao.',
                'Tớ gợi một nhịp thôi nhé: thử thay giá trị nhỏ đặc biệt để loại nhanh hai lựa chọn nhiễu.',
                'Cậu giải thích ngắn gọn vì sao mình chọn hướng đó nha, tự nói lại sẽ nhớ sâu hơn hẳn.',
            ),
            'direct_reply': (
                'Cậu đang đi sát bản chất rồi. Thử viết lại phép biến đổi gọn hơn một dòng xem kết quả có khớp không.',
                'Mình tách đôi nhé: ý nào chắc chắn đúng giữ lại, ý còn lăn tăn thì kiểm tra ngược từ dữ kiện đề.',
                'Nếu thấy bí ở bước giữa, cậu quay lại xem đề bài có điều kiện ẩn nào chưa dùng tới không nhé.',
                'Đọc lại yêu cầu cuối câu thêm một lần nha — rất nhiều bạn hay nhầm đúng chỗ hỏi ngược đó.',
            ),
            'system_alert': (
                'Mạng đang chậm nên tớ dùng thẻ gợi ý sẵn ở bàn: gạch dữ kiện -> viết công thức gốc -> kiểm lại đơn vị nhé.',
                'Tớ vẫn ở đây cùng cậu! Khi nào đường truyền ổn định hơn mình xem chi tiết từng dòng biến đổi nha.',
                'Trong lúc chờ mạng ổn, cậu cứ tự nháp bước một ra giấy rồi đối chiếu cùng tớ nhé.',
            ),
        },
    ),
    'minh': CoreNpcSpec(
        npc_id='minh',
        display_name='Minh',
        role_vi='Giữ sổ K.04, chỉ lỗ hổng kiến thức, ghi bảng phấn và mở Boss lỗi sai',
        cooldown_seconds=45.0,
        default_priority_key='MINH_BOSS',
        turn_duration_seconds=9.0,
        offline_pools={
            'greeting': (
                'Mình vừa mở sổ K.04 ra xem lại. Hôm nay mình khoanh gọn một mảng hay nhầm nhất để dọn dứt điểm nhé.',
                'Bảng phấn góc trái vẫn còn dấu ghi chú cũ. Bạn muốn đối chiếu lại lỗi tuần trước không?',
                'Chào bạn, sổ K.04 cập nhật rồi đây. Chọn một phần còn lung lay để mình dựng lượt thử sức ngắn nhé.',
                'Minh đã đánh dấu sẵn vài chỗ cần vá trong sổ K.04. Làm chắc từng mảnh một là ổn ngay.',
            ),
            'boss': (
                'Chủ đề này trong sổ K.04 từng bị trượt hai lần. Mở một lượt Boss lỗi sai ngắn để gỡ hẳn nhé!',
                'Đã đến kỳ ôn lại điểm hổng cũ rồi đó. Chinh phục xong phần này là bạn gỡ được một dòng đỏ trong sổ.',
                'Mình vừa ghi tên phần hay nhầm lên bảng phấn. Làm thử ba câu ngắn để khóa chắc kiến thức nào.',
                'Đừng ngại lỗi cũ trong sổ K.04 — gặp lại đúng lúc mới giúp mình biến chỗ yếu thành điểm cộng.',
            ),
            'gap': (
                'Theo ghi chép ở sổ K.04, bạn thường sai ở bước đổi đơn vị hoặc quên điều kiện cuối câu.',
                'Phần lý thuyết nền bạn nắm khá ổn rồi, chỉ còn vài câu vận dụng hay vấp chỗ dấu trừ thôi.',
                'Minh khuyên bạn ôn lại đúng một mục nhỏ trước khi làm cả đề dài, tiết kiệm sức hơn nhiều.',
                'Ghi chú bảng phấn: đọc chậm lại phần giả thiết có thể tránh được hơn nửa số lần nhầm đáng tiếc.',
            ),
            'system_alert': (
                'Sổ K.04 vẫn lưu đủ ghi chú trên máy. Bạn cứ ôn tiếp những dòng đã đánh dấu trong lúc chờ mạng nhé.',
                'Đường truyền đang chập chờn nhưng bảng phấn của bạn vẫn còn nguyên danh sách phần cần ôn lại.',
                'Minh giữ nguyên vị trí đánh dấu trong sổ K.04 để lát nữa bạn quay lại không bị sót mục nào.',
            ),
        },
    ),
    'bao': CoreNpcSpec(
        npc_id='bao',
        display_name='Bảo',
        role_vi='Cổ vũ, giữ chuỗi học, điều phối phòng học nhóm và thẻ ngày 9:16',
        cooldown_seconds=25.0,
        default_priority_key='BAO_STREAK',
        turn_duration_seconds=8.0,
        offline_pools={
            'greeting': (
                'Chào bạn nha! Hôm nay giữ nhịp nhỏ thôi cũng tính là thêm một ngày đẹp trong chuỗi học rồi.',
                'Mình vừa xem góc nhóm học, mọi người đang bắt đầu phiên mới đó. Vào chung cho vui nhé!',
                'Bảo đây! Xong phiên hôm nay nhớ lưu thẻ tổng kết ngày 9:16 để nhìn lại chặng đường của mình nha.',
                'Khởi động nhẹ một lượt thôi, quan trọng là bạn đã có mặt đúng giờ ở quán hôm nay.',
            ),
            'streak': (
                'Chuỗi ngày học của bạn đang sáng lắm đó. Làm trọn một phiên ngắn hôm nay là giữ vững phong độ!',
                'Không cần học thâu đêm đâu, chỉ cần đều đặn mỗi ngày một chặng vừa sức là chuỗi đã bền rồi.',
                'Bạn làm tốt hơn mình nghĩ đấy! Nếu hôm nay bận, hoàn thành một câu mở đầu cũng giữ được nhịp rồi.',
                'Thêm một dấu tích xanh nữa vào chuỗi nào — cả nhóm đang cổ vũ bạn từ bàn bên đó.',
            ),
            'group': (
                'Phòng học nhóm đã sẵn sàng ghế trống. Rủ thêm một người bạn vào hẹn giờ chung cho có động lực nhé.',
                'Hôm nay trong nhóm có bạn vừa gỡ xong một câu khó, ghé qua chúc mừng rồi cùng tiếp tục nào.',
                'Hẹn học nhóm buổi sáng giúp ai cũng dễ thức dậy hơn hẳn. Bạn thử gửi lời mời cho bạn thân xem.',
                'Xong buổi học cùng nhóm, Bảo gói sẵn thẻ ngày 9:16 đẹp gọn để bạn lưu lại hoặc chia sẻ nha.',
            ),
            'card_916': (
                'Thẻ tổng kết ngày 9:16 của bạn gọn gàng rồi đây — nhìn lại vài phút mình đã nỗ lực thấy rất xứng đáng.',
                'Hôm nay bạn giữ nhịp ổn áp lắm! Lưu thẻ ngày 9:16 làm kỷ niệm cho hành trình ôn thi nhé.',
                'Mỗi tấm thẻ ngày 9:16 là một bậc thang nhỏ. Mai mình lại tiếp tục cùng nhau nha.',
            ),
            'system_alert': (
                'Chuỗi học của bạn được giữ an toàn ngay cả khi mạng tạm yếu. Xong phiên hệ thống sẽ tự ghi nhận nhé.',
                'Đừng lo nhé, kết nối chập chờn không làm mất ngày học hay thẻ tổng kết của bạn đâu.',
                'Nhóm học vẫn giữ chỗ chờ bạn, chỉ cần học nhẹ phần trên máy là ổn rồi.',
            ),
        },
    ),
}


def normalize_core_npc_id(raw: str | None) -> str:
    clean = (raw or '').strip().lower()
    if clean in _NPC_ALIAS_MAP:
        return _NPC_ALIAS_MAP[clean]
    if clean.startswith('khoi'):
        return 'khoi'
    if clean.startswith('linh'):
        return 'linh'
    if clean.startswith('minh'):
        return 'minh'
    if clean.startswith('bao') or clean.startswith('bảo'):
        return 'bao'
    return 'khoi'


def is_late_evening_hour(local_hour: int | None) -> bool:
    """Trả về True nếu đang sau 20:00 (20..23 hoặc 0..4 giờ sáng)."""
    if local_hour is None:
        local_hour = datetime.now(VN_TZ).hour
    h = int(local_hour) % 24
    return h >= 20 or h < 5


def is_academic_solve_request(message: str | None) -> bool:
    if not message:
        return False
    return bool(_ACADEMIC_SOLVE_RE.search(message.strip()))


def contains_coffee_suggestion(text: str | None) -> bool:
    if not text:
        return False
    return bool(_COFFEE_KEYWORD_RE.search(text))


def contains_banned_jargon(text: str | None) -> bool:
    if not text:
        return False
    return bool(BANNED_TECH_JARGON_RE.search(text))


def sanitize_no_coffee_after_20h(text: str, local_hour: int | None) -> str:
    """Rào chắn nhịp sinh học: sau 20:00 không bao giờ để Khôi gợi ý cà phê."""
    if not is_late_evening_hour(local_hour):
        return text
    if not contains_coffee_suggestion(text):
        return text
    return _COFFEE_KEYWORD_RE.sub('trà hoa cúc ấm', text)


def _infer_priority_key(event_type: str, npc_id: str) -> str:
    norm = (event_type or '').strip().upper()
    if norm in PRIORITY_LEVELS:
        return norm
    if norm in {'ALERT', 'ERROR', 'OFFLINE', 'NETWORK_ERROR'}:
        return 'SYSTEM_ALERT'
    if norm in {'USER_MESSAGE', 'DIRECT', 'ASK', 'REPLY'}:
        return 'DIRECT_USER_REPLY'
    if norm in {'TUTOR', 'HINT', 'EXPLAIN', 'STUDY'}:
        return 'LINH_TUTOR'
    if norm in {'BOSS', 'MISTAKE', 'GAP', 'CHALKBOARD', 'K04'}:
        return 'MINH_BOSS'
    if norm in {'PACE', 'DRINK', 'ALARM', 'CLOCK', 'CLUE', 'CLUE_459', 'GREETING'}:
        return 'KHOI_PACE' if npc_id == 'khoi' else NPC_SPECS[npc_id].default_priority_key
    if norm in {'STREAK', 'GROUP', 'CARD_916', 'ENCOURAGE', 'CHEER'}:
        return 'BAO_STREAK'
    return NPC_SPECS[npc_id].default_priority_key


def _resolve_trigger_pool(npc_id: str, trigger: str, local_hour: int, *, redirected: bool = False) -> str:
    pools = NPC_SPECS[npc_id].offline_pools
    norm = (trigger or '').strip().lower()
    if redirected and npc_id == 'khoi':
        return 'redirect_academic'
    if npc_id == 'khoi':
        if norm in {'drink', 'beverage', 'coffee', 'order'}:
            return 'drink_late' if is_late_evening_hour(local_hour) else 'drink'
        if norm in {'drink_late', 'late_night', 'evening_drink'}:
            return 'drink_late'
        if norm in {'clue', 'clue_459', '459', 'mystery'}:
            return 'clue_459'
        if norm in {'alarm', 'sleep', 'bedtime'}:
            return 'alarm'
        if norm in {'system_alert', 'offline', 'error'}:
            return 'system_alert'
        if norm in {'greeting', 'welcome'}:
            return 'greeting'
        return 'pace'
    if npc_id == 'linh':
        if norm in {'system_alert', 'offline', 'error'}:
            return 'system_alert'
        if norm in {'greeting', 'welcome'}:
            return 'greeting'
        if norm in {'direct_reply', 'direct', 'user_message'}:
            return 'direct_reply'
        return 'tutor'
    if npc_id == 'minh':
        if norm in {'system_alert', 'offline', 'error'}:
            return 'system_alert'
        if norm in {'greeting', 'welcome'}:
            return 'greeting'
        if norm in {'gap', 'notebook', 'k04', 'chalkboard'}:
            return 'gap'
        return 'boss'
    # bao
    if norm in {'system_alert', 'offline', 'error'}:
        return 'system_alert'
    if norm in {'greeting', 'welcome'}:
        return 'greeting'
    if norm in {'group', 'room', 'invite'}:
        return 'group'
    if norm in {'card_916', 'summary', 'card'}:
        return 'card_916'
    return 'streak'


@dataclass
class _NpcRuntimeState:
    fsm_state: NpcFsmState = 'IDLE'
    last_spoken_at: float = 0.0
    cooldown_until: float = 0.0
    recent_lines: deque[str] = field(default_factory=lambda: deque(maxlen=5))


@dataclass
class _UserArbiterState:
    active_npc_id: str | None = None
    active_priority: int = 0
    active_until: float = 0.0
    npcs: dict[str, _NpcRuntimeState] = field(
        default_factory=lambda: {npc_id: _NpcRuntimeState() for npc_id in NPC_SPECS}
    )


class NpcDialogueArbiter:
    """Bộ điều phối hội thoại 4 NPC độc quyền 1 người nói (`ACTIVE_TURN` lock)."""

    def __init__(self, *, time_fn: Any = None) -> None:
        self._lock = threading.Lock()
        self._users: dict[str, _UserArbiterState] = {}
        self._time_fn = time_fn or time.monotonic

    def _get_user_state(self, user_id: str) -> _UserArbiterState:
        st = self._users.get(user_id)
        if st is None:
            if len(self._users) > 4096:
                # Dọn bớt phiên cũ để tránh phình bộ nhớ
                oldest_key = next(iter(self._users))
                self._users.pop(oldest_key, None)
            st = _UserArbiterState()
            self._users[user_id] = st
        return st

    def _refresh_states(self, ust: _UserArbiterState, now: float) -> None:
        if ust.active_npc_id is not None and now >= ust.active_until:
            prev_npc = ust.npcs[ust.active_npc_id]
            prev_npc.fsm_state = 'COOLING_DOWN' if now < prev_npc.cooldown_until else 'IDLE'
            ust.active_npc_id = None
            ust.active_priority = 0
            ust.active_until = 0.0
        for nst in ust.npcs.values():
            if nst.fsm_state == 'COOLING_DOWN' and now >= nst.cooldown_until:
                nst.fsm_state = 'IDLE'

    def _pick_non_repeating_line(
        self,
        nst: _NpcRuntimeState,
        pool: tuple[str, ...],
        *,
        local_hour: int,
        npc_id: str,
        preferred_text: str | None = None,
    ) -> str:
        # Ưu tiên câu đã sinh từ AI nếu không bị lặp 5 câu gần nhất và sạch từ cấm
        if preferred_text:
            candidate = preferred_text.strip()
            if npc_id == 'khoi':
                candidate = sanitize_no_coffee_after_20h(candidate, local_hour)
            if candidate and not contains_banned_jargon(candidate) and candidate not in nst.recent_lines:
                return candidate

        recent_set = set(nst.recent_lines)
        fresh = [line for line in pool if line not in recent_set]
        if fresh:
            # Chọn theo vòng tròn ổn định để tránh lặp liên tiếp trong kiểm thử và thực tế
            pick_idx = len(nst.recent_lines) % len(fresh)
            chosen = fresh[pick_idx]
        else:
            # Toàn bộ pool đã nằm trong 5 câu gần nhất -> chọn câu cũ nhất (ít gần đây nhất)
            oldest = nst.recent_lines[0] if nst.recent_lines else pool[0]
            chosen = oldest
            for line in pool:
                if line != (nst.recent_lines[-1] if nst.recent_lines else ''):
                    chosen = line
                    break
        if npc_id == 'khoi':
            chosen = sanitize_no_coffee_after_20h(chosen, local_hour)
        return chosen

    def get_user_snapshot(self, user_id: str) -> dict[str, Any]:
        with self._lock:
            now = float(self._time_fn())
            ust = self._get_user_state(user_id)
            self._refresh_states(ust, now)
            return {
                'activeNpcId': ust.active_npc_id,
                'activePriority': ust.active_priority,
                'activeLockRemainingSeconds': max(0.0, round(ust.active_until - now, 2))
                if ust.active_npc_id
                else 0.0,
                'npcStates': {
                    npc_id: {
                        'fsmState': nst.fsm_state,
                        'cooldownRemainingSeconds': max(0.0, round(nst.cooldown_until - now, 2)),
                        'recentCount': len(nst.recent_lines),
                    }
                    for npc_id, nst in ust.npcs.items()
                },
            }

    def release_turn(self, user_id: str, npc_id: str | None = None) -> dict[str, Any]:
        with self._lock:
            now = float(self._time_fn())
            ust = self._get_user_state(user_id)
            if ust.active_npc_id is not None and (npc_id is None or ust.active_npc_id == normalize_core_npc_id(npc_id)):
                cur = ust.npcs[ust.active_npc_id]
                cur.fsm_state = 'COOLING_DOWN' if now < cur.cooldown_until else 'IDLE'
                ust.active_npc_id = None
                ust.active_priority = 0
                ust.active_until = 0.0
            self._refresh_states(ust, now)
            return {'released': True, 'activeNpcId': ust.active_npc_id}

    def request_turn(
        self,
        *,
        user_id: str,
        npc_id: str | None = None,
        event_type: str = 'DIRECT_USER_REPLY',
        trigger: str = 'greeting',
        message: str | None = None,
        local_hour: int | None = None,
        online_available: bool = False,
        ai_candidate_line: str | None = None,
        candidate_events: list[dict[str, Any]] | None = None,
        release_active: bool = False,
    ) -> dict[str, Any]:
        """Điều phối lượt nói duy nhất cho 1 NPC theo ưu tiên, cooldown & chống lặp 5 câu."""
        eff_hour = datetime.now(VN_TZ).hour if local_hour is None else int(local_hour) % 24

        if release_active:
            return self.release_turn(user_id, npc_id)

        # Hàng đợi sự kiện nếu có nhiều sự kiện tới cùng lúc
        queue_items: list[dict[str, Any]] = []
        if candidate_events:
            for item in candidate_events:
                if not isinstance(item, dict):
                    continue
                item_npc = normalize_core_npc_id(str(item.get('npcId') or item.get('npc_id') or npc_id or 'khoi'))
                item_evt = str(item.get('eventType') or item.get('event_type') or event_type)
                item_pri_key = _infer_priority_key(item_evt, item_npc)
                queue_items.append(
                    {
                        'npc_id': item_npc,
                        'event_type': item_evt,
                        'priority_key': item_pri_key,
                        'priority': PRIORITY_LEVELS[item_pri_key],
                        'trigger': str(item.get('trigger') or trigger),
                        'message': item.get('message') if item.get('message') is not None else message,
                        'ai_candidate_line': item.get('aiCandidateLine') or ai_candidate_line,
                    }
                )
        if not queue_items:
            chosen_npc = normalize_core_npc_id(npc_id or 'khoi')
            pri_key = _infer_priority_key(event_type, chosen_npc)
            queue_items.append(
                {
                    'npc_id': chosen_npc,
                    'event_type': event_type,
                    'priority_key': pri_key,
                    'priority': PRIORITY_LEVELS[pri_key],
                    'trigger': trigger,
                    'message': message,
                    'ai_candidate_line': ai_candidate_line,
                }
            )

        # Sắp xếp hàng đợi theo độ ưu tiên giảm dần
        queue_items.sort(key=lambda it: it['priority'], reverse=True)
        winner = queue_items[0]
        deferred_npcs = [it['npc_id'] for it in queue_items[1:] if it['npc_id'] != winner['npc_id']]

        req_npc_id: str = winner['npc_id']
        priority_key: str = winner['priority_key']
        priority: int = winner['priority']
        spec = NPC_SPECS[req_npc_id]
        req_msg = str(winner.get('message') or '')

        # Tách vai nghiêm ngặt: Khôi không giải bài học thuật -> hướng dẫn sang Linh
        redirected_to_npc: str | None = None
        if req_npc_id == 'khoi' and is_academic_solve_request(req_msg):
            redirected_to_npc = 'linh'

        with self._lock:
            now = float(self._time_fn())
            ust = self._get_user_state(user_id)
            self._refresh_states(ust, now)
            nst = ust.npcs[req_npc_id]

            bypass_lock = priority >= PRIORITY_LEVELS['SYSTEM_ALERT']
            bypass_cooldown = priority >= PRIORITY_LEVELS['DIRECT_USER_REPLY']

            # Single-speaker ACTIVE_TURN lock: không cho 2 NPC nói đè nhau
            if ust.active_npc_id is not None and ust.active_npc_id != req_npc_id:
                if priority > ust.active_priority or bypass_lock:
                    prev_nst = ust.npcs[ust.active_npc_id]
                    prev_nst.fsm_state = 'COOLING_DOWN' if now < prev_nst.cooldown_until else 'IDLE'
                    ust.active_npc_id = None
                    ust.active_priority = 0
                else:
                    return {
                        'allowed': False,
                        'reason': 'turn_locked',
                        'activeNpcId': ust.active_npc_id,
                        'requestedNpcId': req_npc_id,
                        'priorityKey': priority_key,
                        'priority': priority,
                        'retryAfterSeconds': max(1, round(ust.active_until - now)),
                        'fsmState': nst.fsm_state,
                        'deferredNpcIds': deferred_npcs,
                        'lineVi': '',
                    }

            # Cooldown per NPC (Khôi 30s, Linh 10s, Minh 45s, Bảo 25s)
            if not bypass_cooldown and now < nst.cooldown_until:
                return {
                    'allowed': False,
                    'reason': 'cooling_down',
                    'activeNpcId': ust.active_npc_id,
                    'requestedNpcId': req_npc_id,
                    'priorityKey': priority_key,
                    'priority': priority,
                    'retryAfterSeconds': max(1, round(nst.cooldown_until - now)),
                    'fsmState': 'COOLING_DOWN',
                    'deferredNpcIds': deferred_npcs,
                    'lineVi': '',
                }

            # FSM transition: IDLE -> GREETING (lần đầu gặp) -> ACTIVE_TURN (+ FALLBACK_OFFLINE khi không dùng AI)
            prev_fsm = nst.fsm_state
            fsm_path: list[str] = [prev_fsm]
            if prev_fsm == 'IDLE' and len(nst.recent_lines) == 0:
                fsm_path.append('GREETING')

            pool_key = _resolve_trigger_pool(
                req_npc_id,
                winner['trigger'],
                eff_hour,
                redirected=(redirected_to_npc is not None),
            )
            pool = spec.offline_pools.get(pool_key) or spec.offline_pools['greeting']

            used_offline = not (online_available and bool(winner.get('ai_candidate_line')))
            chosen_line = self._pick_non_repeating_line(
                nst,
                pool,
                local_hour=eff_hour,
                npc_id=req_npc_id,
                preferred_text=winner.get('ai_candidate_line') if online_available else None,
            )

            # Bảo đảm tuyệt đối không gợi ý cà phê sau 20:00
            if req_npc_id == 'khoi' and is_late_evening_hour(eff_hour):
                chosen_line = sanitize_no_coffee_after_20h(chosen_line, eff_hour)

            nst.recent_lines.append(chosen_line)
            nst.last_spoken_at = now
            nst.cooldown_until = now + spec.cooldown_seconds

            target_fsm: NpcFsmState = 'FALLBACK_OFFLINE' if used_offline else 'ACTIVE_TURN'
            fsm_path.append('ACTIVE_TURN')
            if used_offline:
                fsm_path.append('FALLBACK_OFFLINE')
            nst.fsm_state = target_fsm

            ust.active_npc_id = req_npc_id
            ust.active_priority = priority
            ust.active_until = now + spec.turn_duration_seconds

            return {
                'allowed': True,
                'reason': 'ok',
                'npcId': req_npc_id,
                'npcNameVi': spec.display_name,
                'roleVi': spec.role_vi,
                'priorityKey': priority_key,
                'priority': priority,
                'fsmState': target_fsm,
                'fsmTransitionPath': fsm_path,
                'cooldownSeconds': int(spec.cooldown_seconds),
                'turnDurationSeconds': int(spec.turn_duration_seconds),
                'activeNpcId': req_npc_id,
                'lineVi': chosen_line,
                'redirectedToNpcId': redirected_to_npc,
                'deferredNpcIds': deferred_npcs,
                'circadianGuardActive': bool(req_npc_id == 'khoi' and is_late_evening_hour(eff_hour)),
                'offlineMode': used_offline,
                'recentHistorySize': len(nst.recent_lines),
            }


DEFAULT_NPC_ARBITER = NpcDialogueArbiter()
