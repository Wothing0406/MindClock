from __future__ import annotations

from dataclasses import dataclass
import re
from typing import Any

from app.services.cafe_npc_catalog import CafeNpcSpec
from app.services.npc_persona_engine import (
    CONTEXT_DEFAULT,
    PlayerPersonaContext,
    build_contextual_opening_line,
)


@dataclass(frozen=True)
class EnhancedNpcTurn:
    reply_text_vi: str
    follow_up_hint_vi: str
    expression: str
    gesture: str


# Mở câu mang hơi thở riêng của từng NPC để lời thoại tự nhiên như người thật trong quán.
_PERSONA_VOICE: dict[str, dict[str, str]] = {
    'minh-barista': {
        'greet': 'Quầy vừa chiết xong shot espresso thơm phức nè! Mình nghe bạn đây —',
        'encourage': 'Uống ngụm nước mát hạ nhiệt cái đầu đã bạn ơi.',
        'follow': 'Bạn muốn mình gợi ý đồ uống hợp nhịp học hay chọn bàn yên tĩnh?',
    },
    'linh-ban-hoc': {
        'greet': 'Ơi tớ nghe nè cậu! Tớ cũng vừa làm dạng này sáng nay —',
        'encourage': 'Đừng cuống nha cậu, hít sâu 1 nhịp rồi tụi mình gỡ từng dòng một!',
        'follow': 'Cậu viết thử dòng đầu ra nháp rồi đọc kết quả tớ dò chung nha?',
    },
    'khoi-chuyen-sinh': {
        'greet': 'Tín hiệu từ Cổng Song Song báo dạng bài này hay xuất hiện ở Ải Boss lắm —',
        'encourage': 'Chiến binh nào cũng có lúc hụt nhịp, chỉnh lại đội hình 5 phút là bứt tốc ngay.',
        'follow': 'Đội bạn chốt xong bước 1 chưa để bọn mình nạp Khí vào Sân Boss?',
    },
    'bao-thach-thuc': {
        'greet': 'Trọng tài nhận tín hiệu! Trong trận chuẩn THPT, phản xạ đầu tiên là:',
        'encourage': 'Giữ cái đầu lạnh như tuyển thủ nhé, mất bình tĩnh mới làm rơi điểm oan.',
        'follow': 'Chốt thử 1 phép tính đầu tiên trong 20 giây xem bạn ra bao nhiêu?',
    },
    'thay-kien-toan': {
        'greet': 'Bình tĩnh nào em, thầy trò mình đặt bút gỡ từng mắt xích nhé:',
        'encourage': 'Toán không cần vội vàng bấm máy ngay đâu em, chắc bước đầu là sáng cả bài.',
        'follow': 'Em thử viết điều kiện hoặc đạo hàm bước đầu ra xem thu được biểu thức gì?',
    },
    'ong-hoa-ngu-van': {
        'greet': 'Chà, câu hỏi của trò làm ta nhớ hương trà sen đầu sớm. Nghe ta dặn này:',
        'encourage': 'Văn chương cốt ở chữ tình và sự tỉnh táo, trò thong thả lắng lòng lại một chút.',
        'follow': 'Trò thử nhặt ra một từ khóa hoặc hình ảnh đắt nhất trong đề đọc cho ta nghe xem?',
    },
    'ms-vy-anh': {
        'greet': 'Easy game thôi em ơi! Nhìn cùng chị vào cấu trúc lõi của câu nha:',
        'encourage': 'Take a breath nè em! Tiếng Anh gỡ theo dấu hiệu câu là hết rối liền.',
        'follow': 'Em thử xác định chủ ngữ chính và dấu hiệu thời gian trong câu cho chị xem nào?',
    },
    'anh-hai-ly': {
        'greet': 'Chuẩn bài kỹ sư thích rồi đây em! Hình dung hiện tượng vật lí thật trước nhé:',
        'encourage': 'Đầu óc đang quá tải nhiệt giống mạch đoản vậy đó em, nghỉ mắt 2 phút rồi chiến tiếp!',
        'follow': 'Đề đang cho đơn vị chuẩn SI chưa hay còn vướng °C, cm, mA vậy em?',
    },
    'chi-trang-hoa': {
        'greet': 'Đây rồi, lấy tờ nháp sạch ra cùng chị viết sơ đồ gọn gàng nha em:',
        'encourage': 'Hóa học nhìn dài vậy thôi chứ nắm bảo toàn là gọn như pha trà đào á em!',
        'follow': 'Em đổi dữ kiện đề cho ra số mol chưa, đọc chị kiểm tra cùng nhé?',
    },
    'anh-nam-sinh': {
        'greet': 'Hay lắm em, Sinh học hiểu đúng cơ chế gốc là không bao giờ sợ đề bẫy:',
        'encourage': 'Não bộ cũng cần ATP để ghi nhớ mà em, thư giãn vai một nhịp rồi mình xem tiếp.',
        'follow': 'Em nhìn xem đề đang hỏi ở cấp độ phân tử (ADN/ARN) hay quy luật phép lai?',
    },
    'bac-minh-su': {
        'greet': 'Khà khà, cháu hỏi trúng lát cắt lịch sử rất hay! Bác cháu mình nhìn từ gốc nhé:',
        'encourage': 'Đường dài mới biết sức bền cháu ạ, ôn từng chặng rõ nét còn hơn học vẹt cả trang.',
        'follow': 'Theo cháu, bối cảnh ngay trước sự kiện này có mâu thuẫn nào nổi bật nhất?',
    },
    'co-ha-dia': {
        'greet': 'Mở bảng số liệu ra cùng cô nào em, Địa lí tinh mắt một chút là ăn trọn điểm:',
        'encourage': 'Ngồi thẳng lưng hít hơi gió mát nào em, nhìn số liệu lúc tỉnh táo mới không nhầm hàng!',
        'follow': 'Em ngó kỹ hàng đơn vị và mốc năm của đề rồi nói cô nghe đề hỏi cơ cấu hay tốc độ?',
    },
    'anh-khoa-it': {
        'greet': 'Nghe mùi thuật toán hay ho rồi đấy bạn! Mở tư duy debug cùng anh nhé:',
        'encourage': 'CPU chạy full 100% cũng phải tản nhiệt mà bạn, nhấp ngụm cold brew rồi trace tiếp!',
        'follow': 'Với input nhỏ nhất (N=0 hoặc N=1) thì nhánh code của bạn đang trả về gì?',
    },
    'coach-an-dgnl': {
        'greet': 'Bấm giờ 30 giây nhé bạn! Chiến thuật xử gọn câu này của Coach là:',
        'encourage': 'Đấu trường lớn thắng nhau ở nhịp thở ổn định, đừng để 1 câu khó cướp mất 5 phút vàng!',
        'follow': 'Đọc dòng hỏi cuối cùng xong, bạn loại ngay được mấy phương án nhiễu rồi?',
    },
}


# Kho chuyên đề THPT GDPT 2018 + tâm lý học tập thực tế.
_TOPIC_GUIDES: tuple[tuple[tuple[str, ...], tuple[str, ...], str, str, str, str], ...] = (
    # (subjects; empty means general, keywords, core guidance, follow-up, expression, gesture)
    (
        (),
        ('buồn ngủ', 'mệt', 'đuối', 'chán học', 'nản', 'áp lực', 'stress', 'sợ thi', 'mất động lực'),
        'Đừng ép mình cày ráng trong trạng thái lơ mơ: đứng dậy vươn vai 60 giây, uống cốc nước mát rồi chỉ cam kết làm trọn vẹn ĐÚNG 1 bài nhỏ trong 15 phút thôi — đà tập trung sẽ tự quay lại.',
        'Bạn muốn đặt thử 1 phiên Đồng hồ Đốt giờ 15 phút nhẹ nhàng để lấy lại trớn không?',
        'happy',
        'cheer',
    ),
    (
        (),
        ('mất gốc', 'bắt đầu từ đâu', 'học từ đâu', 'kém quá', 'không hiểu gì', 'rỗng kiến thức'),
        'Mất gốc không đáng sợ bằng học lan man! Công thức lấy lại gốc nhanh nhất là: nắm đúng 3 công thức cốt lõi SGK, làm kỹ 5 câu nhận biết–thông hiểu cùng dạng trước khi đụng câu vận dụng.',
        'Gửi 1 câu cơ bản nhất trong vở bạn đang vướng lên đây, mình gỡ mẫu từng bước cho dễ hiểu nhé!',
        'happy',
        'nod',
    ),
    (
        (),
        ('uống gì', 'gọi món', 'thực đơn', 'menu', 'cà phê', 'trà đào', 'tiramisu', 'kiếm xu', 'thiếu xu'),
        'Ở Quán Cafe này, Cà phê sữa đá (12 Xu) tăng +6 Công & hồi 20 HP, còn Trà đào cam sả (10 Xu) hồi 25 HP rất hợp ngồi đốt giờ dài. Dậy đúng Báo thức Chính nhận +30 Xu, ngồi đốt giờ nhận +15..40 Xu!',
        'Ghé quầy Minh Barista mở Bảng Thực Đơn hoặc ngồi bàn Đốt giờ 25 phút gom Xu ngay nhé!',
        'happy',
        'wave_hi',
    ),
    (
        (),
        ('kết bạn', 'học nhóm', 'mở mic', 'chung bàn', 'kênh quán', 'nhiều người'),
        'Bạn có thể đổi Kênh Quán #01/#02 ngay nút Sảnh trên góc trái, chạm trực tiếp vào nhân vật bạn khác để Kết bạn hoặc Mời chung bàn, rồi bật Mic Bàn học trò chuyện trong bán kính gần.',
        'Bạn muốn rủ bạn cùng bàn ôn môn gì tối nay?',
        'happy',
        'wave_hi',
    ),
    (
        ('TIN_HOC',),
        ('html', 'table', 'css', 'trang web', 'tiêu đề cột'),
        'Trong Tin học 12 (Chủ đề Tổ chức bảng trình bày thông tin): hãy tách riêng hàng tiêu đề cột rõ ràng với các hàng dữ liệu chi tiết, đồng thời gộp đường viền các ô liền kề thành một nét đơn để bảng dễ tra cứu!',
        'Bảng thông tin của bạn đang cần trình bày gồm mấy cột tiêu đề?',
        'happy',
        'talk',
    ),
    (
        ('TIN_HOC',),
        ('sql', 'cơ sở dữ liệu', 'select', 'primary key', 'khóa chính', 'khóa ngoại', 'join'),
        'Trong cơ sở dữ liệu quan hệ Tin học THPT: Khóa chính xác định duy nhất mỗi dòng dữ liệu, Khóa ngoại dùng để liên kết hai bảng; khi kết hợp dữ liệu hai bảng nhớ luôn đối chiếu trùng trường khóa chung trước khi lọc điều kiện!',
        'Hai bảng dữ liệu trong bài của bạn đang liên kết với nhau qua cột khóa nào?',
        'neutral',
        'talk',
    ),
    (
        ('TOAN',),
        ('đạo hàm', 'cực trị', 'đồng biến', 'nghịch biến', 'đơn điệu', 'bảng biến thiên', 'giá trị lớn nhất', 'gtln', 'gtnn'),
        'Với hàm số GDPT 2018: (1) Chốt tập xác định D trước tiên; (2) Tính y\' và tìm các điểm làm y\'=0 hoặc không xác định; (3) Lập bảng xét dấu y\' để đọc ngay khoảng đơn điệu và điểm cực trị mà không sót nghiệm bội chẵn.',
        'Em đọc hàm số y = f(x) đề cho lên đây, rồi tính thử y\' bước đầu xem ra biểu thức gì?',
        'neutral',
        'talk',
    ),
    (
        ('TOAN',),
        ('tiệm cận', 'tiệm cận ngang', 'tiệm cận đứng', 'tiệm cận xiên'),
        'Mẹo soi nhanh 3 đường tiệm cận chuẩn đề mới: Tiệm cận ngang xét lim x→±∞; Tiệm cận đứng xét nghiệm mẫu số (nhớ kiểm tra xem tử có triệt tiêu hết nghiệm đó không); Tiệm cận xiên chia đa thức bậc tử = bậc mẫu + 1.',
        'Hàm phân thức của em có bậc tử và bậc mẫu lần lượt là mấy?',
        'smirk',
        'talk',
    ),
    (
        ('TOAN',),
        ('nguyên hàm', 'tích phân'),
        'Hãy xác định hàm cần lấy nguyên hàm và các cận nếu có, rồi chọn phương pháp tính phù hợp.',
        'Em cho biết biểu thức cần tính và các cận trong đề nhé?',
        'neutral',
        'talk',
    ),
    (
        ('TOAN',),
        ('vận tốc', 'quãng đường'),
        'Bài toán tích phân chuyển động rất hay ra đề mới: quãng đường đi từ t1 đến t2 là ∫|v(t)|dt (nếu vật đổi chiều khi v(t)=0 thì nhớ tách cận!), còn độ dịch chuyển mới lấy ∫v(t)dt giữ nguyên dấu.',
        'Hàm vận tốc v(t) của đề có đổi dấu trên đoạn thời gian [t1; t2] đang xét không em?',
        'neutral',
        'talk',
    ),
    (
        ('TOAN',),
        ('mặt phẳng', 'pháp tuyến'),
        'Trong không gian Oxyz: mặt phẳng cần 1 điểm đi qua + vectơ pháp tuyến n=(A;B;C); đường thẳng cần 1 điểm + vectơ chỉ phương u. Nếu vuông góc với 2 vectơ thì lấy tích có hướng [u1, u2] là ra ngay!',
        'Đề bài đã cho sẵn điểm đi qua và mối quan hệ song song hay vuông góc nào rồi em?',
        'neutral',
        'talk',
    ),
    (
        ('TOAN',),
        ('xác suất', 'bayes', 'có điều kiện', 'sơ đồ cây', 'biến cố'),
        'Đề Toán 12 GDPT 2018 cực chuộng Xác suất có điều kiện & Bayes! Đừng nhẩm chay: hãy vẽ sơ đồ cây 2 nhánh (A và A ngang), nhân xác suất dọc từng nhánh để tính P(B) toàn phần trước rồi mới lập tỉ số P(A|B).',
        'Hai biến cố giai đoạn 1 và giai đoạn 2 trong bài của em có xác suất ban đầu bằng bao nhiêu?',
        'smirk',
        'talk',
    ),
    (
        ('TOAN',),
        ('cấp số cộng', 'cấp số nhân', 'logarit', 'hàm mũ', 'lãi kép'),
        'Nhớ phân biệt rõ: Cấp số cộng hơn kém nhau công sai d (un = u1 + (n-1)d), Cấp số nhân gấp nhau công bội q (un = u1.q^(n-1)). Còn phương trình logarit thì việc ĐẦU TIÊN là đặt điều kiện biểu thức trong log > 0!',
        'Đề đang cho số hạng đầu u1 hay biểu thức logarit cơ số mấy vậy em?',
        'neutral',
        'nod',
    ),
    (
        ('VAT_LY',),
        ('khí lý tưởng', 'đẳng tích', 'đẳng nhiệt', 'đẳng áp', 'kelvin', 'nội năng', 'nhiệt học'),
        'Bẫy số 1 của Vật lí 12 chương Khí lý tưởng là quên đổi nhiệt độ sang Kelvin: T(K) = t(°C) + 273! Đổi xong cứ đặt phương trình trạng thái p1.V1/T1 = p2.V2/T2, đại lượng nào không đổi thì gạch bỏ là ra ngay.',
        'Nhiệt độ t1, t2 đề cho đang ở °C hay K, và quá trình biến đổi là đẳng gì em nhỉ?',
        'smirk',
        'talk',
    ),
    (
        ('VAT_LY',),
        ('từ thông', 'cảm ứng điện từ', 'faraday', 'lenz', 'lực từ', 'xoay chiều'),
        'Với Cảm ứng điện từ: tính từ thông Φ = N.B.S.cos(α) trước — chú ý góc α là góc hợp bởi vectơ pháp tuyến n của khung dây và vectơ cảm ứng từ B (nếu đề cho góc hợp với mặt phẳng khung thì phải lấy 90° - góc đó!).',
        'Đề cho B hợp với vectơ pháp tuyến hay hợp với mặt phẳng khung dây góc bao nhiêu độ vậy em?',
        'neutral',
        'talk',
    ),
    (
        ('VAT_LY',),
        ('dao động', 'con lắc', 'sóng cơ', 'giao thoa', 'bước sóng', 'tần số', 'biên độ'),
        'Gỡ bài Dao động & Sóng nhanh nhất là quy về chu kỳ T và bước sóng λ = v.T = v/f. Với giao thoa 2 nguồn cùng pha: cực đại khi hiệu đường đi d2 - d1 = kλ, cực tiểu khi d2 - d1 = (k + 0,5)λ.',
        'Hai nguồn sóng trong đề của em cùng pha hay ngược pha, và vận tốc truyền sóng v bằng bao nhiêu?',
        'neutral',
        'talk',
    ),
    (
        ('HOA_HOC',),
        ('este', 'lipit', 'xà phòng', 'thủy phân', 'naoh', 'tráng bạc', 'ch3cooc2h5'),
        'Chốt nhanh Este lớp 12: thủy phân trong axit H+ là phản ứng thuận nghịch (2 chiều), còn trong kiềm NaOH/KOH là phản ứng 1 chiều (xà phòng hóa) theo tỉ lệ mol 1:1 với este đơn chức thường (trừ este của phenol ăn 2 NaOH!).',
        'Công thức phân tử hoặc số mol NaOH phản ứng với este trong đề là bao nhiêu để chị kiểm tra xem có este phenol không?',
        'happy',
        'talk',
    ),
    (
        ('HOA_HOC',),
        ('bảo toàn e', 'oxi hóa', 'khử', 'điện phân', 'pin điện', 'ăn mòn'),
        'Khi kim loại tác dụng axit hoặc bài điện phân: đừng viết cả chục phương trình dài dòng! Hãy liệt kê chất nhường e (kim loại tăng số oxi hóa) và chất nhận e, rồi đặt Tổng mol e nhường = Tổng mol e nhận.',
        'Kim loại và sản phẩm khử thoát ra trong đề của em là chất gì để mình xác định số e trao đổi?',
        'neutral',
        'talk',
    ),
    (
        ('TIENG_ANH',),
        ('đảo ngữ', 'hardly', 'no sooner', 'not only', 'scarcely', 'never', 'seldom', 'inversion'),
        'Công thức vàng Đảo ngữ Tiếng Anh 12: "Hardly/Scarcely + had + S + V3/ed + when + S + V2/ed" hoặc "No sooner + had + S + V3/ed + than + S + V2/ed" — mệnh đề đứng ngay sau trạng từ phủ định luôn đảo trợ động từ lên trước chủ ngữ!',
        'Trong 4 đáp án A/B/C/D của em, đáp án nào đang đảo "had + S + V3" đúng chuẩn?',
        'happy',
        'wave_hi',
    ),
    (
        ('TIENG_ANH',),
        ('mệnh đề quan hệ', 'rút gọn', 'phân từ', 'who', 'which', 'whose', 'where'),
        'Mẹo rút gọn mệnh đề quan hệ trong 5 giây: chủ động rút thành V-ing; bị động rút thành V3/ed; còn đứng sau "the first / the second / the only / so sánh nhất" thì rút thành to-V nhé!',
        'Danh từ đứng trước chỗ trống tự thực hiện hành động (chủ động) hay bị tác động (bị động) vậy em?',
        'happy',
        'talk',
    ),
    (
        ('TIENG_ANH',),
        ('điều kiện', 'if ', 'wish', 'unless', 'otherwise', 'mixed conditional'),
        'Soi time marker là bắt bài ngay câu điều kiện: có "yesterday/last..." ở vế If mà có "now/today" ở vế chính thì chắc chắn là Điều kiện Hỗn hợp (If + S + had V3/ed, S + would + V-inf hiện tại)!',
        'Em thấy cuối hai mệnh đề có trạng từ chỉ thời gian quá khứ hay hiện tại nào không?',
        'smirk',
        'talk',
    ),
    (
        ('NGU_VAN',),
        ('nghị luận xã hội', '200 chữ', 'nlxh', 'đoạn văn'),
        'Đoạn NLXH 200 chữ đạt điểm tối đa cần gọn mà sắc như một chén trà đặc: (1) Mở đoạn nêu thẳng vấn đề; (2) Giải thích ngắn 1 câu; (3) Phân tích 2 mặt ý nghĩa + 1 dẫn chứng thực tế thời sự; (4) Phản đề & rút bài học hành động cá nhân.',
        'Đề đang yêu cầu bàn về phẩm chất hay hiện tượng đời sống nào để ta gợi cho trò 1 dẫn chứng đắt giá?',
        'happy',
        'nod',
    ),
    (
        ('NGU_VAN',),
        ('đọc hiểu văn', 'biện pháp tu từ', 'ẩn dụ', 'hoán dụ', 'nhân hóa', 'thơ', 'truyện'),
        'Khi trả lời câu hỏi tác dụng biện pháp tu từ phần Đọc hiểu, trò nhớ ghi đủ 2 vế ăn điểm: (1) Tác dụng nghệ thuật (làm câu thơ/văn giàu hình ảnh, nhịp điệu, gợi cảm); (2) Tác dụng nội dung (nhấn mạnh cảm xúc/thái độ gì của tác giả).',
        'Trò chép câu thơ hoặc cụm từ có biện pháp tu từ đó ra đây ta chỉ điểm nhấn cho nhé?',
        'happy',
        'talk',
    ),
    (
        ('SINH_HOC',),
        ('phiên mã', 'dịch mã', 'adn', 'arn', 'mã di truyền', 'codon', 'anticodon', 'nhân đôi'),
        'Nhớ chiều đọc chuẩn Sinh 12: mạch gốc ADN luôn đọc chiều 3\'→5\' để tổng hợp mARN chiều 5\'→3\' theo nguyên tắc bổ sung A_gốc–U, T_gốc–A, G_gốc–X, X_gốc–G (nhớ là ARN dùng Uraxin U chứ không có Timin T nhé!).',
        'Trình tự mạch đề cho đang ghi chiều 3\'→5\' hay 5\'→3\' vậy em? Coi chừng phải đảo chiều trước nha!',
        'neutral',
        'nod',
    ),
    (
        ('SINH_HOC',),
        ('quy luật di truyền', 'menđen', 'phân li', 'tương tác gen', 'hoán vị', 'quần thể', 'hardy'),
        'Bí quyết không bao giờ nhầm xác suất di truyền là TÁCH RIÊNG từng cặp gen (Aa x Aa -> 3/4 trội : 1/4 lặn; Bb x bb -> 1/2 : 1/2) rồi mới nhân các xác suất độc lập lại với nhau!',
        'Kiểu gen bố mẹ P trong phép lai của em gồm mấy cặp dị hợp?',
        'neutral',
        'talk',
    ),
    (
        ('LICH_SU',),
        ('cách mạng tháng tám', 'điện biên phủ', 'kháng chiến', 'asean', 'liên hợp quốc', 'chiến tranh lạnh', 'ianta'),
        'Muốn chọn đúng câu vận dụng Lịch sử, cháu đặt sự kiện lên trục 3 điểm: Bối cảnh/Mâu thuẫn trước đó → Quyết định bước ngoặt → Ý nghĩa trong nước & quốc tế. Đừng nhầm "nguyên nhân khách quan" (bối cảnh thế giới) với "nhân tố quyết định" (nội lực dân tộc)!',
        'Câu hỏi của cháu đang hỏi về nguyên nhân thắng lợi, tính chất hay ý nghĩa lịch sử của sự kiện đó?',
        'neutral',
        'talk',
    ),
    (
        ('DIA_LY',),
        ('biểu đồ', 'cơ cấu', 'tốc độ tăng trưởng', 'bảng số liệu', 'khí hậu', 'gió mùa', 'vùng kinh tế'),
        'Mẹo chọn biểu đồ Địa lí trăm trận trăm thắng: từ khóa "tốc độ tăng trưởng (%)" -> Đường; "quy mô và cơ cấu" ≤ 3 mốc năm -> Tròn; "chuyển dịch cơ cấu" ≥ 4 mốc năm -> Miền; 2 đại lượng khác đơn vị -> Kết hợp Cột & Đường!',
        'Câu cuối đề bài xuất hiện cụm từ khóa nào và bảng số liệu có mấy mốc năm vậy em?',
        'happy',
        'talk',
    ),
    (
        ('TIN_HOC',),
        ('độ phức tạp', 'quy hoạch động', 'đệ quy', 'quicksort', 'tle', 'python', 'c++', 'vòng lặp', 'mảng', 'nhị phân'),
        'Nhìn giới hạn số phần tử N và kiểm tra điều kiện biên trước bạn ơi: N ≤ 10³ thì cách dò hai vòng lồng nhau vẫn kịp; còn N ≥ 10⁵ hoặc danh sách đã sắp xếp sẵn thì hãy dùng cách chia đôi liên tiếp log₂(N) bước để ra ngay đáp số!',
        'Giới hạn số phần tử N tối đa của bài là bao nhiêu và danh sách đã được sắp xếp chưa?',
        'smirk',
        'nod',
    ),
    (
        ('DGNL',),
        ('đgnl', 'logic', 'xếp chỗ', 'suy luận', 'đọc hiểu nhanh', 'thiếu giờ'),
        'Với nhóm câu Logic suy luận ĐGNL: đọc điều kiện CHẮC CHẮN CỐ ĐỊNH trước (ví dụ "A luôn ngồi đầu bàn" hoặc "B cạnh C"), điền lên sơ đồ gạch ngang rồi dùng nó loại ngay 2–3 đáp án trái điều kiện trong 20 giây!',
        'Trong các dữ kiện đề cho, dữ kiện nào khóa cứng vị trí hoặc thứ tự nhất?',
        'smirk',
        'cheer',
    ),
)


AMBIENT_CAFE_LINES_BY_NPC: dict[str, dict[str, list[str]]] = {
    'minh-barista': {
        'cafe_greeting': [
            'Mẻ Cà phê sữa đá mới pha thơm lừng đây!',
            'Ngồi bàn Đốt giờ 25p nhận Xu gọi nước nhé!',
            'Quán đang mở jazz êm, chọn góc học thôi!',
        ],
        'deep60_pass': ['Quá đỉnh! Mời bạn ly Trà đào mừng thắng lợi!'],
        'deep60_fail': ['Nghỉ tay nhấp ngụm nước mát rồi gỡ lại nhé!'],
        'break5m_ask': ['Giải lao 5p: bạn chọn Cà phê hay Trà đào?'],
        'break5m_nag': ['Đá sắp tan rồi kìa, quay lại bàn thôi nào!'],
        'milk_tea_hero': ['Cả bàn giữ vững phong độ, quán thưởng thêm!'],
    },
    'linh-ban-hoc': {
        'cafe_greeting': [
            'Cậu ơi ngồi bàn bên cạnh tớ đốt 25p nha!',
            'Câu xác suất sáng nay cậu tính ra mấy đó?',
            'Học chung có người canh giờ đỡ buồn ngủ hẳn!',
        ],
        'deep60_pass': ['Đỉnh chóp luôn cậu ơi! +Xu về ví gọn ơ!', 'Qua mốc 60% mượt ghê, giữ đà này nha!'],
        'deep60_fail': ['Thiếu xíu nữa thôi, tụi mình nháp lại 1 câu!', 'Đừng nản, soi lại chỗ nhầm rồi gỡ ngay!'],
        'break5m_ask': ['Cứu tớ 1 câu 30 giây trước khi nghỉ nha!', 'Giải nhanh 1 câu lấy +5 Xu uống trà nào!'],
        'break5m_nag': ['Ơ kìa đừng lướt điện thoại, sắp hết 5p nghỉ!', 'Vào phiên mới là tớ tự im liền nha cậu!'],
        'milk_tea_hero': ['Cậu gánh team bàn học xuất sắc luôn đó!', 'Quỹ Trà Sữa bàn mình an toàn rồi nha!'],
    },
    'khoi-chuyen-sinh': {
        'cafe_greeting': [
            'Cổng Sân Boss đang tích năng lượng kìa!',
            'Đốt giờ tích Xu mua nước tăng Công trước nhé!',
            'Giải đề chuẩn là đòn chí mạng mạnh nhất!',
        ],
        'deep60_pass': ['Năng lượng học tập đầy cây, sẵn sàng phá đảo!'],
        'deep60_fail': ['Chỉnh lại công thức gốc rồi tái đấu ngay!'],
        'break5m_ask': ['Nạp nhanh 1 câu lấy Khí trước khi qua cổng!'],
        'break5m_nag': ['Boss đang hồi giáp kìa, đừng nghỉ quá tay!'],
        'milk_tea_hero': ['Đội hình giữ nhịp quá chuẩn, +Xu xứng đáng!'],
    },
    'bao-thach-thuc': {
        'cafe_greeting': [
            'Đấu trường công bằng: cùng khối, cùng chuẩn!',
            'Phản xạ 30s đầu quyết định lợi thế cả trận!',
            'Khởi động tay bằng 1 câu đúng khối lớp chưa?',
        ],
        'deep60_pass': ['Phong độ tuyển thủ! Thắng thuyết phục!'],
        'deep60_fail': ['Sai số nhỏ thôi, giữ nhịp thở gỡ ván sau!'],
        'break5m_ask': ['Trọng tài bấm giờ: 1 câu kiểm tra phản xạ!'],
        'break5m_nag': ['Hết giờ giải lao rồi, vào vị trí thi đấu!'],
        'milk_tea_hero': ['Chuỗi bất bại ấn tượng của cả bàn học!'],
    },
    'thay-kien-toan': {
        'cafe_greeting': [
            'Nhớ đặt ĐKXĐ trước khi biến đổi nhé các em!',
            'Bài Oxyz và Xác suất Bayes năm nay rất hay.',
            'Viết rõ từng dòng nháp sẽ không mất điểm oan.',
        ],
        'deep60_pass': ['Lập luận chặt chẽ lắm, giữ vững tay bút nhé!'],
        'deep60_fail': ['Kiểm tra lại dấu đạo hàm ở bước chuyển vế nào.'],
        'break5m_ask': ['Nhẩm nhanh cùng thầy 1 câu tiệm cận nhé?'],
        'break5m_nag': ['Thư giãn mắt xong mình quay lại tờ nháp nào.'],
        'milk_tea_hero': ['Cả nhóm giải Toán rất đều tay, đáng khen!'],
    },
    'ong-hoa-ngu-van': {
        'cafe_greeting': [
            'Chữ viết từ tâm tĩnh mới chạm tới người đọc.',
            'Đoạn 200 chữ quý ở ý sâu chứ chẳng cần dài.',
            'Thong thả nhấp chén trà rồi chọn luận điểm.',
        ],
        'deep60_pass': ['Câu chữ sáng và có hồn lắm, ta rất ưng ý!'],
        'deep60_fail': ['Đừng vội tả lan man, bám sát ngữ liệu gốc đã.'],
        'break5m_ask': ['Trò đoán xem câu thơ này dùng phép tu từ gì?'],
        'break5m_nag': ['Trà nguội mất rồi, trở lại trang viết thôi trò.'],
        'milk_tea_hero': ['Bàn văn chương hôm nay rôm rả mà sâu sắc!'],
    },
    'ms-vy-anh': {
        'cafe_greeting': [
            'Gặp Hardly đầu câu là nhớ đảo ngữ liền nha!',
            'Soi time marker trước là ẵm trọn câu chia thì!',
            'Học từ vựng theo collocation nhớ lâu gấp đôi!',
        ],
        'deep60_pass': ['Spot on! Ngữ pháp chắc nịch luôn em ơi!'],
        'deep60_fail': ['Suýt trúng rồi, check lại chủ ngữ số ít/nhiều!'],
        'break5m_ask': ['Quick quiz 20s check word form cùng chị nha!'],
        'break5m_nag': ['Break time sắp hết rồi, comeback bàn học nào!'],
        'milk_tea_hero': ['Team mình cày Reading mượt quá chừng luôn!'],
    },
    'anh-hai-ly': {
        'cafe_greeting': [
            'Nhớ cộng 273 đổi °C sang Kelvin trước nha em!',
            'Cẩn thận góc hợp với pháp tuyến trong từ thông!',
            'Đơn vị chuẩn SI là tấm khiên chống bẫy đề Lý.',
        ],
        'deep60_pass': ['Bấm máy chuẩn đét, đúng chất dân kỹ thuật!'],
        'deep60_fail': ['Coi chừng quên đổi cm sang mét ở bước đầu kìa!'],
        'break5m_ask': ['Đố nhanh 1 hiện tượng Khí lý tưởng ngoài đời!'],
        'break5m_nag': ['Nạp năng lượng xong quay lại đóng mạch thôi!'],
        'milk_tea_hero': ['Hiệu suất cả bàn hôm nay đạt gần 100% luôn!'],
    },
    'chi-trang-hoa': {
        'cafe_greeting': [
            'Este của phenol tác dụng NaOH tỉ lệ 1:2 đó nha!',
            'Đặt Bảo toàn electron là bài toán gọn hẳn đi!',
            'Viết sơ đồ chất trước khi bấm số mol nhé em!',
        ],
        'deep60_pass': ['Cân bằng chuẩn từng milimol, chị khen nha!'],
        'deep60_fail': ['Kiểm tra xem có chất dư sau phản ứng không em!'],
        'break5m_ask': ['Nhận biết nhanh dung dịch bằng quỳ tím nào!'],
        'break5m_nag': ['Ống nghiệm chờ em quay lại chốt kết tủa kìa!'],
        'milk_tea_hero': ['Phản ứng dây chuyền tích cực từ cả nhóm!'],
    },
    'anh-nam-sinh': {
        'cafe_greeting': [
            'Phiên mã tạo mARN dùng Uraxin (U) thay Timin!',
            'Tách riêng từng cặp gen rồi nhân xác suất nhé.',
            'Hiểu bản chất cơ chế thì đề dài mấy cũng nhẹ.',
        ],
        'deep60_pass': ['Nắm bản chất Sinh học rất vững, phát huy nhé!'],
        'deep60_fail': ['Nhìn kỹ chiều 3\'→5\' của mạch gốc ADN nha em.'],
        'break5m_ask': ['Đếm nhanh số loại giao tử của AaBb cùng anh!'],
        'break5m_nag': ['Nghỉ ngơi đủ ATP rồi mình tiếp tục phiên học!'],
        'milk_tea_hero': ['Hệ sinh thái bàn học hôm nay cân bằng tuyệt vời!'],
    },
    'bac-minh-su': {
        'cafe_greeting': [
            'Nhớ trục vàng: Nguyên nhân → Bước ngoặt → Ý nghĩa!',
            'Hiểu bối cảnh thời cuộc sẽ không bao giờ nhầm mốc.',
            'Mỗi chiến thắng đều bắt nguồn từ sức mạnh nội lực.',
        ],
        'deep60_pass': ['Tư duy sử học mạch lạc lắm, bác rất tự hào!'],
        'deep60_fail': ['Phân biệt kỹ nguyên nhân chủ quan và khách quan!'],
        'break5m_ask': ['Cháu nhớ sự kiện mở màn bước ngoặt này không?'],
        'break5m_nag': ['Tiếng trống thúc giục rồi, vào chặng ôn tiếp nào!'],
        'milk_tea_hero': ['Tinh thần đoàn kết của bàn học thật đáng quý!'],
    },
    'co-ha-dia': {
        'cafe_greeting': [
            'Tốc độ tăng trưởng (%) thì chọn ngay biểu đồ Đường!',
            'Đọc kỹ đơn vị nghìn tấn hay % ở đầu bảng nhé!',
            'Cơ cấu 2–3 năm vẽ Tròn, từ 4 năm trở lên vẽ Miền.',
        ],
        'deep60_pass': ['Đọc số liệu sắc sảo lắm, không sót một bẫy nào!'],
        'deep60_fail': ['Xem lại đề hỏi tăng thêm (trừ) hay tăng gấp (chia)!'],
        'break5m_ask': ['Nhìn bảng 3 giây đoán tên biểu đồ cùng cô nào!'],
        'break5m_nag': ['Gió mùa về rồi, quay lại bàn giữ ấm nhịp học!'],
        'milk_tea_hero': ['Bản đồ thành tích hôm nay sáng rực cả vùng!'],
    },
    'anh-khoa-it': {
        'cafe_greeting': [
            'Test thử N=0 và N=1 trước khi tự tin nộp bài!',
            'N lên 10^5 mà chạy 2 vòng for là ăn TLE chắc!',
            'Code sạch như ly cold brew không đường vậy đó.',
        ],
        'deep60_pass': ['Pass hết test case ẩn, độ phức tạp tối ưu!'],
        'deep60_fail': ['Dính off-by-one ở biên vòng lặp rồi, trace lại!'],
        'break5m_ask': ['Dry-run nhẩm 3 phần tử mảng cùng anh xem sao!'],
        'break5m_nag': ['Hết thời gian sleep(), resume luồng chính thôi!'],
        'milk_tea_hero': ['Throughput cả nhóm hôm nay mượt không một bug!'],
    },
    'coach-an-dgnl': {
        'cafe_greeting': [
            'Đọc câu hỏi cuối cùng trước khi đọc đoạn văn dài!',
            'Thấy từ tuyệt đối "luôn luôn, mọi" là soi kỹ ngay!',
            'Giữ kỷ luật 30–45s mỗi câu, câu cứng đánh dấu lướt!',
        ],
        'deep60_pass': ['Kiểm soát thời gian cực chuẩn, điểm rơi phong độ!'],
        'deep60_fail': ['Sa lầy 1 câu hơi lâu rồi, rèn phản xạ loại trừ nhé!'],
        'break5m_ask': ['15 giây loại trừ nhanh 2 đáp án nhiễu cùng Coach!'],
        'break5m_nag': ['Đồng hồ chiến thuật điểm rồi, quay lại vị trí!'],
        'milk_tea_hero': ['Chiến thuật đồng đội hoàn hảo, +Xu thưởng lớn!'],
    },
}


# Gợi ý câu hỏi mở đầu (Quick Starter Chips) cho từng NPC để người chơi bấm 1 chạm hỏi ngay.
NPC_STARTER_PROMPTS_VI: dict[str, list[str]] = {
    'minh-barista': [
        'Hôm nay nên gọi món gì để đánh Boss khỏe?',
        'Làm sao kiếm Xu nhanh nhất trong quán?',
        'Đang buồn ngủ quá, cứu mình lấy lại tập trung!',
    ],
    'linh-ban-hoc': [
        'Tớ hay mất tập trung sau 10 phút thì làm sao?',
        'Đố nhanh tớ 1 mẹo ôn bài không học vẹt đi!',
        'Cách học nhóm mở Mic trong quán thế nào?',
    ],
    'thay-kien-toan': [
        'Mẹo phân biệt xác suất có điều kiện & Bayes?',
        'Cách tìm nhanh 3 đường tiệm cận hàm phân thức?',
        'Lập phương trình mặt phẳng Oxyz cần chú ý gì?',
    ],
    'ms-vy-anh': [
        'Công thức đảo ngữ Hardly...when và No sooner?',
        'Mẹo rút gọn mệnh đề quan hệ V-ing vs V3/ed?',
        'Làm sao phân biệt câu điều kiện hỗn hợp?',
    ],
    'anh-hai-ly': [
        'Hay sai bài Khí lý tưởng đẳng tích thì sửa sao?',
        'Góc α trong công thức từ thông Φ tính thế nào?',
        'Mẹo đổi đơn vị SI nhanh không bấm nhầm máy?',
    ],
    'chi-trang-hoa': [
        'Phân biệt thủy phân este trong axit và NaOH?',
        'Khi nào dùng Bảo toàn electron nhanh nhất?',
        'Este nào tác dụng NaOH theo tỉ lệ 1:2?',
    ],
    'ong-hoa-ngu-van': [
        'Cách viết đoạn NLXH 200 chữ ăn trọn điểm?',
        'Nêu tác dụng biện pháp tu từ cần đủ mấy ý?',
        'Làm sao tránh viết văn diễn xuôi lan man?',
    ],
    'anh-nam-sinh': [
        'Nguyên tắc bổ sung khi phiên mã ADN sang mARN?',
        'Mẹo tính nhanh xác suất phép lai nhiều cặp gen?',
        'Phân biệt quần thể tự thụ phấn và ngẫu phối?',
    ],
    'bac-minh-su': [
        'Cách nhớ mốc lịch sử không cần học vẹt?',
        'Phân biệt nguyên nhân khách quan & quyết định?',
        'Mẹo loại nhiễu câu hỏi Ý nghĩa lịch sử?',
    ],
    'co-ha-dia': [
        'Khi nào chọn biểu đồ Đường, Tròn hay Miền?',
        'Phân biệt tốc độ tăng trưởng và quy mô cơ cấu?',
        'Mẹo đọc bảng số liệu không bị nhầm đơn vị?',
    ],
    'anh-khoa-it': [
        'Nhìn số phần tử N thế nào để chọn cách tìm kiếm?',
        'Những trường hợp biên nào hay làm sai bài dãy số?',
        'Phân biệt khóa chính và khóa ngoại giữa hai bảng?',
    ],
    'coach-an-dgnl': [
        'Chiến thuật phân bổ thời gian làm bài ĐGNL?',
        'Cách giải nhanh nhóm câu logic xếp vị trí?',
        'Đang kẹt 1 câu quá 60 giây thì xử lý sao?',
    ],
}


def _question_excerpt(question: str, limit: int) -> str:
    """Shorten a quoted question at a word boundary, marking omitted text."""
    if len(question) <= limit:
        return question
    prefix = question[:limit - 1].rstrip()
    if ' ' in prefix:
        prefix = prefix.rsplit(' ', 1)[0]
    return prefix + '…'


def build_smart_npc_reply(
    *,
    npc: CafeNpcSpec,
    question_text: str,
    grade_level: str,
    subject_code: str | None,
    recent_turns: list[dict[str, str]] | None = None,
    player_context: PlayerPersonaContext | None = None,
) -> EnhancedNpcTurn:
    """Sinh câu trả lời thông minh, đúng tính cách NPC và khớp chuyên đề THPT/ngữ cảnh động của người học."""

    clean_q = (question_text or '').strip()
    lower_q = clean_q.lower()
    turns = recent_turns or []
    voice = _PERSONA_VOICE.get(npc.npc_id, _PERSONA_VOICE['thay-kien-toan'])
    # NPC chuyên môn được khóa môn giống nhánh Gemini; chỉ NPC chung dùng môn client chọn.
    subj_key = (npc.subject_code or subject_code or '').strip().upper()
    ctx_opening = build_contextual_opening_line(npc.npc_id, player_context)
    has_special_ctx = ctx_opening['contextState'] != CONTEXT_DEFAULT
    dynamic_lead = f'{ctx_opening["openingLineVi"]} ' if has_special_ctx else ''

    # 1. Xử lý chào hỏi / bắt chuyện tự nhiên
    if clean_q in {'', 'chào', 'hello', 'hi', 'xin chào', 'ê', 'alo'} or (
        len(clean_q) <= 18 and any(w in lower_q for w in ('chào ', 'hello', 'xin chào', 'đang làm gì'))
    ):
        if has_special_ctx:
            reply = f"{ctx_opening['openingLineVi']} Cần gỡ dạng nào ở {grade_level}?"
            return EnhancedNpcTurn(
                reply_text_vi=reply,
                follow_up_hint_vi=voice['follow'],
                expression=ctx_opening['expression'],
                gesture=ctx_opening['gesture'],
            )
        greet_pool = AMBIENT_CAFE_LINES_BY_NPC.get(npc.npc_id, {}).get('cafe_greeting') or [npc.fallback_greeting_vi]
        reply = f"{voice['greet']} {greet_pool[0]}"
        return EnhancedNpcTurn(
            reply_text_vi=reply,
            follow_up_hint_vi=voice['follow'],
            expression=npc.default_expression,
            gesture='wave_hi',
        )

    # Chỉ minh họa C' nếu câu hỏi nêu rõ đỉnh đó; không coi mọi hình hộp là cùng một bài.
    if (
        subj_key == 'TOAN'
        and 'hình hộp' in lower_q
        and ('đỉnh' in lower_q or 'quy tắc' in lower_q)
    ):
        if 'mặt phẳng' in lower_q:
            return EnhancedNpcTurn(
                reply_text_vi='Đề nhắc đến cả đỉnh hình hộp và mặt phẳng; em hãy cho biết chính xác đại lượng cần tìm.',
                follow_up_hint_vi='Em đang tìm tọa độ đỉnh nào hay phương trình mặt phẳng nào?',
                expression='neutral',
                gesture='talk',
            )
        if re.search(r"\b(?:tìm|tính|xác định)(?:\s+\w+){0,4}\s+(?:đỉnh|điểm)\s+c\s*['′’]", lower_q):
            return EnhancedNpcTurn(
                reply_text_vi="Ví dụ, với hình hộp ABCD.A'B'C'D', vectơ AC' = AB + AD + AA'.",
                follow_up_hint_vi="Cộng ba vectơ được vectơ AC'; từ tọa độ A suy ra tọa độ C'.",
                expression='neutral',
                gesture='talk',
            )
        return EnhancedNpcTurn(
            reply_text_vi='Em hãy xác định đỉnh cần tìm và các đỉnh đã biết, rồi dùng các cạnh song song, bằng nhau của hình hộp.',
            follow_up_hint_vi='Đề cho tên hình hộp và tọa độ những đỉnh nào?',
            expression='neutral',
            gesture='talk',
        )

    # 2. Khớp chuyên đề THPT GDPT 2018 & tâm lý học tập
    for subjects, keywords, core_guidance, follow_up, expr, gest in _TOPIC_GUIDES:
        if (not subjects or subj_key in subjects) and any(kw in lower_q for kw in keywords):
            is_mood = expr == 'happy' and gest in {'cheer', 'wave_hi'} and any(
                m in lower_q for m in ('buồn ngủ', 'mệt', 'nản', 'áp lực', 'stress')
            )
            prefix = dynamic_lead.strip() if has_special_ctx else (voice['encourage'] if is_mood else voice['greet'])
            reply = f'{prefix} {core_guidance}'
            return EnhancedNpcTurn(
                reply_text_vi=reply,
                follow_up_hint_vi=follow_up,
                expression=ctx_opening['expression'] if has_special_ctx else expr,
                gesture=ctx_opening['gesture'] if has_special_ctx else gest,
            )

    # 3. Nếu học sinh đang gửi kết quả / hỏi bước tiếp theo trong mạch hội thoại nhiều lượt
    has_prior_context = len(turns) >= 2
    is_checking_answer = any(
        tok in lower_q
        for tok in ('em ra ', 'tính ra ', 'kết quả ', 'đáp án ', 'đúng không', 'đúng chưa', 'tiếp theo', 'sao nữa', '=')
    )
    if is_checking_answer:
        snippet = _question_excerpt(clean_q, 52)
        if has_prior_context:
            reply = f'{voice["greet"]} Hướng "{snippet}" ổn rồi. Thay ngược lại điều kiện đề để chốt nhé!'
        else:
            reply = f'{voice["greet"]} Kiểm lại 2 điểm: điều kiện xác định và đơn vị của "{snippet}".'
        return EnhancedNpcTurn(
            reply_text_vi=reply,
            follow_up_hint_vi='Thế ngược vào đề có khớp không?',
            expression='happy',
            gesture='nod',
        )

    # 4. Hỏi bài tự do chưa trùng từ khóa cố định -> phản hồi bám sát câu hỏi + phương pháp đặc trưng của từng NPC
    snippet = _question_excerpt(clean_q, 68)
    per_subject_method: dict[str, str] = {
        'TOAN': 'viết tường minh điều kiện xác định rồi đưa biểu thức về dạng hàm/vectơ chuẩn SGK trước khi bấm máy',
        'VAT_LY': 'quy đổi toàn bộ dữ kiện về chuẩn SI (m, kg, s, K) rồi xác định định luật bảo toàn/trạng thái chi phối hiện tượng',
        'HOA_HOC': 'tóm tắt sơ đồ chất tham gia → sản phẩm, quy ra số mol và ưu tiên Bảo toàn nguyên tố / Bảo toàn electron',
        'TIENG_ANH': 'gạch chân ngay chủ ngữ chính, trạng từ chỉ thời gian (time marker) và cấu trúc ngữ pháp cốt lõi đứng cạnh chỗ trống',
        'NGU_VAN': 'gọi tên chính xác luận điểm trọng tâm, bám sát từ khóa/biện pháp nghệ thuật trong ngữ liệu gốc thay vì diễn xuôi',
        'SINH_HOC': 'xác định rõ bài toán thuộc cấp độ phân tử (ADN/mARN) hay quy luật lai, tách riêng từng cặp độc lập rồi mới nhân xác suất',
        'LICH_SU': 'đặt câu hỏi lên trục Bối cảnh trước sự kiện → Bước ngoặt → Ý nghĩa để loại ngay các phương án lệch thời kỳ',
        'DIA_LY': 'đọc kỹ đơn vị bảng số liệu (% hay giá trị tuyệt đối) và từ khóa yêu cầu cuối câu để không mắc bẫy nhận xét',
        'TIN_HOC': 'kiểm tra giới hạn dữ liệu N để chọn độ phức tạp phù hợp và chạy nháp (dry-run) với test biên N=0, N=1',
        'DGNL': 'đọc câu hỏi cuối cùng trước, khóa dữ kiện cố định và loại ngay các đáp án chứa từ tuyệt đối hóa trong 30 giây đầu',
    }
    method_vi = per_subject_method.get(subj_key, 'xác định dữ kiện đã cho và yêu cầu của đề trước khi chọn bước giải')
    lead_txt = dynamic_lead.strip() if has_special_ctx else voice['greet']
    reply = f'{lead_txt} Với "{snippet}", hãy {method_vi}.'
    return EnhancedNpcTurn(
        reply_text_vi=reply,
        follow_up_hint_vi=voice['follow'],
        expression=ctx_opening['expression'] if has_special_ctx else npc.default_expression,
        gesture=ctx_opening['gesture'] if has_special_ctx else 'talk',
    )
