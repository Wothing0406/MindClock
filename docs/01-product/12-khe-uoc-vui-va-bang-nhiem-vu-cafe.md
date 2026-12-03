# Khế ước Vui, Quỹ Trà Sữa, Cảm xúc Nhân vật & Bảng Nhiệm vụ Xu Cafe

**Trạng thái:** `canonical-draft` (liên kết `T100`, đồng bộ [phòng học](08-phong-hoc-ai-va-ban-be.md), [bộ quy tắc kinh tế game](../04-game/03-rank-mua-va-kinh-te.md) & [đồ họa/nhân vật](../01-product/03-he-thiet-ke.md)).

## 1. Chiến dịch Content Hoàn chỉnh: "Học Nhóm × Contrarian"

**Thông điệp lõi:** *"Đừng phạt nặng người học yếu, hãy cho bạn giỏi quyền giải cứu cả nhóm."*

### Kịch bản bài đăng mạng xã hội (TikTok / Threads / Facebook Reels 30–45s)

- **Hook (0–3s):** *"90% app học nhóm tan rã vì một lỗi ngớ ngẩn: bắt cả nhóm gánh phạt khi 1 bạn làm sai — rồi ai cũng ngại mở cam lần sau."*
- **Contrarian Shift (3–12s):** *"MindClock làm ngược lại: Trước giờ học, cả bàn góp chung Quỹ Trà Sữa (2 Xu/bạn — Xu ảo, không nạp tiền). Cuối chặng làm chung 1 đề ngắn đúng môn Toán/Văn/Anh Lớp 10–12. Nếu 1 bạn chẳng may dưới 60%..."*
- **Khoảnh khắc Anh Hùng (12–28s):** *"...bạn đạt >= 80% trên bàn KHÔNG phải ngồi nhìn quỹ bay màu hay trách móc đồng đội. Nút **[Gánh bạn 1 câu gỡ]** bật sáng! Chỉ cần giải đúng 1 câu chốt đúng lớp, bạn giữ nguyên quỹ bàn cho cả nhóm và quán khao thêm +6 Xu Cafe."*
- **Thoại Pixel trực tiếp trong game (<= 44 ký tự/dòng):**
  - `Minh Barista`: `"Bàn 3 bạn: 2 người qua, 1 bạn hụt!"` / `"Thu 6 Xu quỹ trà sữa hay ai gánh 1 câu?"`
  - Khi gánh thành công (`heroic_save`): `"Gánh cực gắt! Quỹ bàn bảo toàn, quán khao +6 Xu!"`
  - Nếu cả bàn chưa gỡ được (`relieved`): `"Hóa đơn thanh toán đủ! Uống tạm rồi làm tiếp."`
- **CTA (28–38s):** *"Học nhóm vui là khi người giỏi có lý do bảo kê bạn yếu, chứ không phải làm giám thị. Trải nghiệm ngay bàn Cafe 2D trong MindClock."*

---

## 2. Cơ chế 3 luồng Khế ước Vui (tự nguyện, bật/tắt bất kỳ lúc nào)

> **Bất biến an toàn (`AGENTS.md §3`):** Mọi Khế ước Vui đều tự nguyện (opt-in), dùng **Xu Cafe ảo** (`0 VND`), tuyệt đối không trừ EXP/chuỗi, không mắng học sinh và có nút **Tạm tắt / Hủy khế ước** tức thì.

| Luồng | Điều kiện kích hoạt | Nội dung đề & trình độ | Kết quả đạt | Khi chưa đạt & Cách gỡ êm ái |
| --- | --- | --- | --- | --- |
| **A. Học một mình · Chuyên sâu (`deep60`)** | Xong chặng sâu (`25p`/`45p`/`60p`) hoặc mở Chốt sổ | Mini-quiz **3 câu** đúng **môn** + **lớp 10/11/12** từ ngân hàng chuẩn | Đạt **>= 60%** (`>= 2/3` câu): `+15 Xu Cafe` (`proud`) | Dưới `60%`: chọn **Giải gỡ 1 câu** hoặc **Mời NPC Bạc Xỉu (`5 Xu`)** -> `relieved` |
| **B. Học một mình · Ngắt quãng (`intervalBreak5m`)** | Chuyển sang **5 phút nghỉ** sau block 25p | **1 câu nhanh 30s** đúng môn + lớp từ `Linh Bạn Học` / `Anh Khoa IT` | Đúng: `+5 Xu Cafe` (`happy`), hết giờ nghỉ NPC rút lui | Sai: NPC càm ràm vui **tối đa 3 câu** xoay vòng trong giờ nghỉ (`nagging`) — tắt ngay khi **Mời Bánh sừng bò (`3 Xu`)** hoặc vào block học mới |
| **C. Học nhóm (`milkTeaGroupFund`)** | Bàn học nhóm góp **2 Xu/bạn** (tổng `4–8 Xu`) | Cả nhóm giải đề ngắn **>= 60%** đúng môn & lớp đã chọn | Cả bàn `>= 60%`: chia đôi thưởng quỹ (`+4 Xu/người`, `proud`) | Có 1 bạn `< 60%`: bạn đạt `>= 80%` được bấm **"Gánh đồng đội"** (giải 1 câu gỡ -> bảo toàn quỹ + quán khao `+6 Xu`, `heroic_save`) hoặc thu quỹ chung |

---

## 3. Content đúng môn học & đúng trình độ (THPT Lớp 10–12)

- Hệ thống đọc trực tiếp `gradeLevel` (`Lớp 10`, `Lớp 11`, `Lớp 12`) và `subjectCode` (`math`, `literature`, `english`, `physics`, `chemistry`, `biology`, `history`, `geography`, `informatics`, `civic_econ`, `technology`) của học sinh.
- Bộ rút đề `CafeSubjectQuizService` ưu tiên ghép đúng **100% `(subjectCode, gradeLevel)`** từ `SoloTrainingQuestionBank` cộng kho câu hỏi bổ sung chuẩn chương trình **GDPT 2018**; chỉ mở rộng sang lớp khác trong cùng môn khi bộ lọc môn+lớp đó hết câu chưa làm (và hiển thị nhãn lớp thực tế ngay trên thẻ đề để học sinh kiểm chứng).
- Toàn bộ bong bóng thoại pixel phải đi qua bộ ngắt dòng **<= 44 ký tự/dòng** (`wrapPixelLines44`).

---

## 4. Ma trận 8 Cảm xúc Nhân vật (`CafeCharacterEmotion`)

| Mã cảm xúc | Nhãn hiển thị | Tình huống kích hoạt | Animation clip gợi ý |
| --- | --- | --- | --- |
| `neutral` | Bình tĩnh | Đứng chờ tại bàn hoặc sảnh Cafe | `idle` |
| `focused` | Tập trung | Đang trong chặng học / mở tờ đề | `cast` |
| `proud` | Tự hào | Chốt sổ `>= 60%` hoặc nhận thưởng nhiệm vụ | `talk_emote` |
| `happy` | Vui vẻ | Giải đúng câu cầu cứu 5p nghỉ / dậy đúng giờ | `talk_emote` |
| `pleading` | Nhắc nhẹ | Dưới `60%` đang gợi ý Bạc Xỉu hoặc làm gỡ | `talk_emote` |
| `nagging` | Càm ràm vui | Sai câu 5p nghỉ, xoay vòng tối đa 3 câu trêu nhẹ | `talk_emote` |
| `relieved` | Nhẹ nhõm | Sau khi khao NPC Bạc Xỉu/Bánh hoặc thu quỹ êm | `idle` |
| `heroic_save` | Anh hùng | Bấm **Gánh đồng đội (`>= 80%`)** cứu Quỹ Trà Sữa | `cast` |

---

## 5. Cơ chế kiếm Xu Cafe & Bảng Nhiệm vụ

Xu Cafe (`cafeCoins`) là đơn vị kinh tế nội bộ quán Cafe (**không quy đổi tiền thật, không mua sức mạnh PvP**):

1. **Dậy đúng giờ (`wake_on_time`):** Khi hoàn thành báo thức sáng trong `alarmOccurrences` hôm nay -> tự động ghi nhận **+10 Xu** (thêm **+5 Xu** nếu là báo thức Thử thách) — tối đa **1 lần/ngày** theo khóa `wake:<dateKey>`.
2. **Chăm vào phòng học (`study_room_checkin`):** Mỗi phiên học hoàn tất từ 5 phút tập trung trở lên -> cộng **+8 Xu/chặng** (tối đa **4 chặng/ngày** theo `study:<dateKey>:<sessionId>` để giữ nhịp học bền vững).
3. **Bảng Nhiệm Vụ Quán Cafe (Nhận thưởng 1 chạm với idempotency):**
   - `daily_wake_on_time` (Ngày): Dậy đúng giờ sáng (tiến độ `0/1`) -> **+10 Xu**.
   - `daily_study_checkin` (Ngày): Chăm vào phòng học hoàn thành chặng `>= 5p` (`0/1`) -> **+10 Xu**.
   - `daily_pact_60` (Ngày): Vượt Chốt sổ `>= 60%` hoặc Giải cứu giờ nghỉ (`0/1`) -> **+12 Xu**.
   - `weekly_milk_tea_hero` (Tuần): Tham gia Quỹ Trà Sữa bàn học hoặc Gánh đồng đội (`0/1`) -> **+25 Xu**.
4. **Điểm tiêu Xu tự nhiên trong Quán Cafe:** Mời Bạc Xỉu (`5 Xu`), Mời Bánh sừng bò (`3 Xu`), Góp Quỹ Trà Sữa Bàn Học (`2 Xu`), hoặc chi tiêu mỹ thuật tại Cửa hàng Đấu trường (`ArenaCosmeticStore`).
