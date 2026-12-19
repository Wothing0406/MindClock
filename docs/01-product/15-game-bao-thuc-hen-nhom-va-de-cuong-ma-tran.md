# 15 · Game Báo Thức · Hẹn Giờ Nhóm · Chat Quán · Ôn Theo Đề Cương & Ma Trận

> **Trạng thái:** Tài liệu ý tưởng & thiết kế sản phẩm (docs-first, **chưa chuyển sang code**).  
> **Mục tiêu:** Làm nổi bản sắc riêng của **đồng hồ đốt giờ + game báo thức + học nhóm + ôn theo đề cương ma trận** cho học sinh THPT (GDPT 2018, cả nước dùng chung khung chương trình với *Kết nối tri thức với cuộc sống* chính khóa từ năm học 2026–2027, cùng *Chân trời sáng tạo* và *Cánh diều* làm học liệu bổ trợ). Thoát hoàn toàn cảm giác "giữ chuỗi kiểu Duolingo".

---

## 1. Vì sao vẫn giữ tên `MindClock` & bản sắc khác hẳn Duolingo

- **Clock (Đồng hồ):** Hẹn giờ học, chuông báo thức reo đồng loạt, màn ngang **Desk Clock** nhìn thời gian cháy dần thật sự.
- **Mind (Trí nhớ thật):** Mỗi ca đều gắn với **đề cương / ma trận cụ thể** và khép lại bằng **đề ngắn chốt ca**, không bấm giờ ảo cho có.
- **Tagline chốt:** **MindClock · Đúng giờ vào bàn, xong ca nhớ bài.**

| Duolingo / app chuỗi cũ | Hướng mới của MindClock |
|---|---|
| Bắt mở app mỗi ngày để khỏi mất ngọn lửa | **Đánh kèo ca học có giờ cụ thể** (hẹn giờ → chuông kêu → mở đèn bàn → đốt giờ → chốt ca) |
| Chơi bài lẻ tẻ 3 phút cho xong nghĩa vụ | **Chặng 3–7 ngày** theo 1 chủ đề hoặc theo **Đề cương ma trận** kiểm tra/thi |
| Nhắc nhở đơn điệu 1 chiều từ app | **Chuông reo đồng loạt cho cả nhóm bạn** → ai vào trước bật đèn bàn, ai vào sau thấy phòng sáng thật |
| Khoe con số chuỗi ngày khô khan | In **Biên lai ca học** (giờ vào, giờ ra, chủ đề, số câu chốt đúng, tên bạn ngồi cùng, dấu vết lỗi đã gỡ) |
| Chatbot giải bài chiếm màn hình chính | **Đồng hồ đốt giờ + Game báo thức là nhân vật chính**; chỉ dùng AI hậu trường để bóc đề cương & tạo biến thể |

---

## 2. Vòng lặp Game Báo Thức (Chính thức)

```mermaid
flowchart TD
    A["Setup 1 lần: Chọn Chặng / Đề cương + Giờ hẹn + Solo hoặc Nhóm"] --> B["Tới giờ: Chuông báo thức reo đồng loạt"]
    B --> C["Giải 1 câu mở khóa (đúng chủ đề ngày đó)"]
    C --> D["Vào bàn / Bật đèn quán (Solo hoặc Cả nhóm cùng sáng đèn)"]
    D --> E["Đốt giờ thật (Desk Clock ngang · Khóa chat xao nhãng)"]
    E --> F["Hết giờ: Giải đề ngắn chốt ca (3–5 câu)"]
    F --> G["In Biên lai ca học + Mở khóa chat nhóm + Ghi vết lỗi sai"]
    G --> H["Tự chuyển sang mốc tiếp theo của Chặng / Ma trận cho hôm sau"]
```

### Quy tắc chi tiết từng pha trong Game
1. **Pha 1 · Trước giờ hẹn (Setup nhanh 1 lần):**
   - Chọn chế độ **1 mình** hoặc **Nhóm (2–5 bạn)**.
   - Chọn nội dung chạy xuyên suốt: **Chặng chủ đề (3 / 5 / 7 ngày)** hoặc **Đề cương ma trận**.
   - Đặt khung giờ học hợp lý (khuyến nghị trước `22h30`, không khuyến khích thức khuya để giữ chuỗi).
2. **Pha 2 · Tới giờ hẹn (Chuông reo + Mở khóa vào bàn):**
   - Chuông reo trên máy từng thành viên (local Android / iOS Shortcut / Web alarm).
   - **1 câu mở khóa** ngắn đúng chủ đề hôm nay để tắt chuông thử thách và chuyển thẳng vào bàn học.
   - *(An toàn bất biến: luôn giữ phương án Dừng/Hoãn theo mode thường đã chốt trong `09-giac-ngu-va-bao-thuc.md`, lỗi mạng/chấm không chắc không tính sai oan).*
3. **Pha 3 · Vào bàn đốt giờ (Game Pixel Quán Cafe):**
   - Khi ai đó mở khóa xong → nhân vật người đó **đi vào bàn và đèn bàn bật sáng**.
   - Bạn bè vào sau nhìn thấy ngay trạng thái bàn: **Chờ mở đèn · Đang đốt phút thứ X · Vừa chốt ca**.
   - Màn hình xoay ngang biến thành **Đồng hồ bàn (Desk Clock)** có hiệu ứng thời gian cháy dần (nến/thanh nhiệt pixel).
4. **Pha 4 · Đề ngắn chốt ca:**
   - Hết giờ đốt, bắt buộc làm **3 câu** (ngày thường) hoặc **5 câu** (ngày chốt chặng / kiểm tra ma trận).
   - Ưu tiên nhét lại **1 câu dạng bạn vừa sai ở ca trước** để tự cảm nhận tiến bộ thật.
5. **Pha 5 · Biên lai ca học & Chuyển ngày:**
   - Hết đề ngắn → xuất **Biên lai ca học** (lưu vào lịch sử & xuất ảnh chia sẻ story).
   - Tự đẩy tiến độ Chặng/Ma trận lên bước tiếp theo cho ngày mai.

---

## 3. Cơ chế Nhóm · Giữ chuỗi nhóm · Chat gắn với ca học

### A. Giữ chuỗi nhóm không ép độc hại
- **Định nghĩa "Ca nhóm đạt":** Nhóm đặt ngưỡng tối thiểu **60% thành viên** (hoặc tối thiểu `2/3`, `2/4`) hoàn thành đủ 3 bước: *vào bàn đúng cửa sổ 15 phút đầu → đốt đủ giờ → nộp đề ngắn cuối ca*.
- **Giữ nhịp bằng "Hợp đồng tuần" thay vì ép 7/7 ngày:** Nhóm tự chọn mục tiêu tuần (VD: `4 ca/tuần` hoặc `5 ca/tuần`). Nghỉ đúng ngày không hẹn **không bị mất chuỗi**.
- **Vé dời ca chung (khi bận đột xuất):** Cả nhóm bấm **Xin dời ca** trước giờ hẹn tối thiểu 30 phút (giới hạn 1–2 lần/tuần) → cả nhóm tự động lùi sang khung giờ mới, không ai kéo tụt ai.
- **Không thức khuya để giữ chuỗi:** Các ca kết thúc sau `23h30` vẫn ghi nhận giờ học nhưng **không cộng thưởng giữ chuỗi nhóm** để bảo vệ giấc ngủ học sinh.

### B. Hệ thống Chat 2 tầng (Sảnh Lobby + Nhóm 3 pha, 100% Pixel)
Vấn đề hay gặp của chat học nhóm là **ngồi chém gió suốt giờ học**, **không có chỗ tìm bạn mới** và **khung chat hiện đại lạc quẻ với game pixel**. Tách rõ làm 2 tầng:

1. **Sảnh cộng đồng (Lobby · mở tự do):**
   - Nơi trò chuyện, tìm bạn cùng lớp/cùng môn để **ghép kèo giờ học**, xem danh sách bàn đang sáng đèn.
   - Kênh **Chia sẻ Ma trận mẫu** (chỉ chia sẻ khung chủ đề/tỷ trọng đã duyệt, ẩn thông tin cá nhân & file gốc học sinh).
   - Có **bộ lọc nội dung cơ bản + nút Báo cáo / Tắt tiếng** để giữ môi trường học tập sạch.
2. **Chat Nhóm theo 3 pha (chỉ cho thành viên trong nhóm):**
   - **Trước giờ hẹn (T-15p đến T+0):** Mở **Kênh rủ ca** — gửi tin ngắn, sticker pixel, ghim **Ma trận của ca này** và nút **Chốt kèo / Dời ca**.
   - **Trong giờ đốt (Đồng hồ đang chạy):** **Khóa chat tự do**, chỉ giữ **3 tín hiệu pixel 1 chạm**: *"Đang tập trung"*, *"Cố lên"*, *"Nghỉ 5p"* (chống xao nhãng triệt để, không trôi tin nhắn).
   - **Sau khi chốt ca (Mở bàn trà 10 phút):** Mở khóa **Chat đầy đủ + chia sẻ câu sai** — học sinh tự thả **1 câu vừa sai lên bảng** để bạn cùng nhóm bấm **Cứu bồ / Gợi ý 1 bước** và nhận xu thưởng pixel trong quán.
3. **Đồng bộ giao diện pixel 100%:** Toàn bộ khung chat Sảnh/Nhóm, nút bấm, thanh mic (tắt mặc định) và bong bóng thoại dùng **font pixel/viền cứng/bảng màu gỗ ấm** đồng nhất với quán cafe, bỏ hết khung kính mờ u tối hiện đại.

---

## 4. Upload file Đề Cương · Ma Trận dùng chung cho cả nhóm & Kho Lưu Trữ

Đây là khác biệt thực dụng nhất cho học sinh THPT trước mỗi đợt kiểm tra giữa kì, cuối kì và thi tốt nghiệp.

### A. 4 cách đưa Đề cương / Ma trận vào MindClock
1. **Upload file (PDF / Word `.docx` / TXT):** tải trực tiếp file đề cương cô phát trên nhóm lớp.
2. **Chụp / chọn ảnh bảng Ma trận:** bóc tách các dòng chủ đề và tỷ trọng điểm.
3. **Dán văn bản:** copy nhanh từ Zalo/tin nhắn lớp.
4. **Chọn mẫu có sẵn** theo 12 môn GDPT 2018 (tách rõ **Công nghệ (Công nghiệp)** và **Công nghệ (Nông nghiệp)**) → *Giữa kì 1 · Cuối kì 1 · Giữa kì 2 · Cuối kì 2 · Tổng ôn*.

*(Ranh giới an toàn file: giới hạn dung lượng/định dạng, quét dữ liệu ở server, chỉ giữ cấu trúc Ma trận đã xác nhận nếu người dùng không bật lưu file gốc dài hạn, không công khai file cá nhân ra Sảnh Lobby).*

### A2. Chống nhận diện ngoài lề & chống sai môn (Cổng kiểm 3 lớp)
Để AI không bóc nhầm môn, không nhận ảnh rác/tài liệu ngoài lề:
1. **Khóa môn & lớp trước khi bóc:** Học sinh chọn sẵn `Khối lớp` + `Môn` (12 môn tách rõ **Công nghệ (Công nghiệp)** / **Công nghệ (Nông nghiệp)**) rồi mới tải file.
2. **Kiểm tra khớp môn & lọc ngoài lề:** Server đối chiếu từ khóa/cấu trúc của tài liệu với danh mục chương/bài hợp lệ của đúng môn/lớp đã chọn. Nếu lệch môn (VD: chọn Toán nhưng tải đề Sử) hoặc là ảnh/file ngoài lề → **từ chối gọn kèm lý do rõ**, tuyệt đối không bịa chủ đề giả.
3. **Bắt buộc học sinh tick xác nhận:** Mỗi ô bóc ra mang nhãn `Khớp đề cương` hoặc `Cần kiểm tra lại`; chỉ khi học sinh xác nhận xong mới kích hoạt báo thức và gửi cho nhóm.

### A3. Phân tích & Tiên đoán khả năng làm chủ Ma trận (chỉ dựa trên dữ liệu thật)
- Mỗi ô Ma trận có: **tỷ trọng điểm dự kiến**, **độ khó (`Dễ · Vừa · Khó`)**, và **kết quả thực làm** từ các ca đốt giờ + đề test ngắn.
- Sau khi có đủ dữ liệu làm bài (tối thiểu 2–3 lượt test/ô), hệ thống ước tính:
  - Ô nào đã **Khá vững** (ít mất điểm).
  - Ô nào **Dễ hổng** (cần ưu tiên xếp lịch báo thức trước ngày thi).
  - **Khoảng điểm dự kiến theo Ma trận** (chỉ ghi rõ là *ước tính tham khảo từ các ca đã làm trong app*; nếu chưa đủ dữ liệu thì hiển thị thẳng `"Chưa đủ bài để dự đoán"` — cấm bịa số giả).

### A4. Đề test ngắn phân tầng độ khó & Xóa/Thay tài liệu khi xong
- **Không bắt giải hết 1 đề dài** mỗi lần học. Cuối ca đốt giờ chỉ mở **Đề test ngắn đúng ô Ma trận hôm nay** gồm 3 nấc rõ ràng: `Dễ (lấy gốc)` → `Vừa (đúng trọng tâm)` → `Khó (ăn điểm phân hóa)`.
- **Khi học xong 1 phần / 1 Ma trận:** Nhóm hoặc cá nhân có nút **Lưu kết quả & Xóa tài liệu cũ** (chỉ xóa file/đề cương cũ để gọn kho, giữ lại điểm số và dấu vết lỗi sai) rồi **Tải tài liệu/Ma trận mới** cho chặng kế tiếp.

### B. 1 người upload → Gửi sẵn 1 Ma trận cho cả nhóm CÙNG TỔ HỢP
- **Ràng buộc cùng tổ hợp:** Nhóm học chung kiểm tra **cùng Khối lớp + cùng Tổ hợp môn** (VD: `Toán–Lí–Hóa`, `Toán–Lí–Anh`, `Văn–Sử–Địa`, `Toán–Hóa–Sinh`, `Công nghệ CN` vs `Công nghệ NN`) để mọi người trong phòng đều dùng chung 1 Ma trận & đánh chung 1 Boss không bị lệch môn.
- Người tạo nhóm (hoặc thành viên được cấp quyền) upload file → **xem lại & tick xác nhận bảng Ma trận**.
- Bấm **Gửi cho nhóm** → sinh **1 thẻ Chặng Ma trận chung** ghim thẳng lên phòng nhóm.
- Mọi thành viên bấm **Nhận lịch cùng nhóm** → toàn bộ báo thức giờ hẹn, câu mở khóa đầu giờ và đề test ngắn của cả nhóm **tự đồng bộ chung 1 Ma trận** (trong khi dự đoán điểm/lỗi sai cá nhân vẫn theo dõi riêng từng người).

### C. Kho lưu trữ riêng: Cá nhân vs Nhóm

| Khu vực | Ai xem / sửa | Chứa gì |
|---|---|---|
| **Kho cá nhân (`Của tôi`)** | Chỉ riêng chủ tài khoản | Đề cương/ma trận tự upload, bộ câu sai riêng, biên lai ca học, bản sao lưu bài đang làm dở |
| **Kho nhóm (`Kho nhóm`)** | Thành viên nhóm (chỉ trưởng nhóm/người tạo được sửa hoặc gỡ) | Ma trận dùng chung đã chốt, bộ đề ngắn từng ca của nhóm, bảng câu sai cả nhóm cần **Cứu bồ**, lịch sử các ca nhóm đã hoàn thành |
| **Sảnh công khai (`Mẫu cộng đồng`)** | Mọi học sinh | Chỉ khung Ma trận mẫu (tên bài + tỷ trọng điểm), **không chứa file gốc, ảnh học sinh hay tên trường/thông tin riêng** |

### D. Chuẩn hóa Đề cương → Ma trận học tập (Checklist 4 mức)
Hệ thống bóc tách (và **bắt buộc học sinh xem lại + tick xác nhận**) thành **Bảng Ma Trận Ca Học**:

| Cột dữ liệu | Ý nghĩa thực tế |
|---|---|
| **Chủ đề / Bài** | Đúng tên bài trong đề cương (theo khung chung GDPT 2018) |
| **Tỷ trọng / Số câu dự kiến** | VD: *4 câu trắc nghiệm · 1 câu Đúng/Sai · 1 câu trả lời ngắn* |
| **Mức độ trọng tâm** | *Nền tảng · Vận dụng · Phân hóa* (không lộ chữ kỹ thuật nội bộ) |
| **Trạng thái từng ô** | `Chưa đốt` · `Đang cày` · `Còn hổng` · `Đã vững` |

### E. Lập lịch tự động từ Đề cương & Ma trận tới ngày thi
- Học sinh nhập **Ngày kiểm tra** (VD: còn `6 ngày`) + **Số ca/ngày** (`1 ca 45p`).
- App tự xếp **Lịch Chặng theo Ma trận**:
  - **70% thời gian đầu:** ưu tiên ô có **tỷ trọng điểm cao + trạng thái `Chưa đốt` / `Còn hổng`**.
  - **30% thời gian cuối (1–2 ngày sát thi):** tự chuyển sang **Tổng hợp ngẫu nhiên theo đúng tỷ lệ Ma trận** (tạo đúng áp lực phòng thi).
- Mọi buổi sáng/tối khi **báo thức reo**, câu mở khóa và đề ngắn cuối ca **rút thẳng từ ô Ma trận của ngày hôm đó** — học sinh không bao giờ phải nghĩ *"Tối nay học bài gì?"*.

---

## 5. Nội dung & Nguồn dữ liệu nghiên cứu an toàn

1. **Khung chương trình:** Bám Yêu cầu cần đạt GDPT 2018 (lấy mục lục *Kết nối tri thức với cuộc sống* làm trục mặc định từ 2026–2027, đối chiếu thêm *Chân trời sáng tạo* và *Cánh diều* khi cần).
2. **Dữ liệu nghiên cứu cục bộ ([registry.json](../../data/sources/registry.json)):**
   - `VNHSGE`, `VMLU`: chỉ dùng nghiên cứu cấu trúc dạng câu, độ khó và phân bố ma trận; **không xuất bản nguyên văn** câu hỏi chưa rõ bản quyền.
   - Các câu môn KHXH (Địa lí, Lịch sử, Kinh tế & Pháp luật) gắn cờ phiên bản `2026-2027` để rà soát dữ liệu/địa giới hành chính mới.
3. **Phát hành trong app:** Kết hợp câu tự biên soạn chuẩn + biến thể mới sinh từ khung ma trận (đổi số liệu, bối cảnh) có kiểm chứng đáp án trước khi chạy tính điểm.

---

## 6. Đánh Boss kiểu Gen Z & Social riêng của MindClock

### A. Boss Chương = Thanh máu gắn thẳng với Ma trận thật
- Mỗi **Ma trận đề cương** tạo thành **1 Boss** (VD: *Boss Đạo Hàm*, *Boss Sóng Cơ*, *Boss Este*).
- **Mảnh giáp Boss = các ô Ma trận:** Đốt xong ca giờ học + vượt đề test phân tầng (`Dễ / Vừa / Khó`) → **bắn vỡ mảnh giáp tương ứng**, thanh máu tụt theo dữ liệu học thật của cá nhân hoặc nhóm.
- **Ngôn ngữ tự nhiên, chất Gen Z vừa phải (không trẻ con, không mắng):** *“Lên kèo 20h00”*, *“Sáng đèn bàn”*, *“Phá giáp”*, *“Cứu bồ 1 bước”*, *“Chốt ca”*, *“In biên lai giờ đốt”*.

### B. Social riêng trong Quán Pixel (tách khỏi mạng xã hội ồn ào)
MindClock có đúng **3 không gian social khép kín, gắn với việc học thật**:
1. **Sảnh Lobby:** Tìm bạn **cùng khối & cùng tổ hợp**, nhận **Ma trận mẫu**, chốt kèo giờ học.
2. **Bảng Boss Nhóm:** Xem thanh máu Boss của nhóm, bàn nào đang **Sáng đèn**, ai vừa **Phá giáp** ô khó.
3. **Bàn Trà 10 phút sau ca:** Mở khóa chat tự do, thả câu vừa sai lên bảng để bạn **Cứu bồ 1 bước**, xuất **Biên lai ca học** gọn đẹp để chia sẻ.

### C. 4 series content chủ lực
1. **“Lên kèo 20h00 · Ai bật đèn bàn trước?”** (POV nhóm cùng tổ hợp, chuông reo đồng loạt).
2. **“Upload đề cương giấy → Phá giáp Boss Giữa kì trong 6 ngày”** (từ file/ảnh chụp thành bảng Ma trận + Boss).
3. **“Góc bàn Pixel · Desk Clock 45p”** (quay ngang đồng hồ đốt giờ thật, khóa chat tự do).
4. **“Cứu bồ 10 phút sau ca”** (mở bàn trà thả câu sai, gợi ý 1 bước, in Biên lai ca học).

---

## 7. Đề xuất thứ tự chuyển sang code (sau khi bạn duyệt docs này)

1. **Lát 1 · Upload Đề cương → Ma trận & Kho lưu trữ (Cá nhân / Nhóm):** bảng `study_sprints`, `exam_matrices`, `exam_matrix_cells`, `vault_items` + upload PDF/DOCX/ảnh/text, xác nhận bảng ma trận và ghim **Gửi cho nhóm**.
2. **Lát 2 · Nối Báo thức → 1 câu mở khóa → Đồng hồ đốt giờ → Đề ngắn cuối ca:** gắn `sprintId` / `matrixCellId` vào lịch báo thức cá nhân & nhóm để cả nhóm đồng bộ chung 1 Ma trận.
3. **Lát 3 · Chat 2 tầng Pixel (Sảnh Lobby + Nhóm 3 pha) & Sáng đèn bàn:** lobby tìm bạn/chia sẻ ma trận mẫu, khóa chat nhóm trong giờ đốt, mở bàn trà 10p cuối ca + chia sẻ câu sai.
4. **Lát 4 · Biên lai ca học (Desk Clock + Receipt Share Card):** xuất thẻ tổng kết gọn đẹp để học sinh lưu và chia sẻ.

---

### Quyết định chốt trước khi chuyển sang spec kỹ thuật & code
- Đã chốt giữ tên **`MindClock`** với tagline **“Đúng giờ vào bàn, xong ca nhớ bài.”**
- Khi bạn gật đầu bản docs này, mình sẽ tạo task `T185` và triển khai **Lát 1 (Upload Đề cương → Ma trận dùng chung & Kho Cá nhân/Nhóm)**.
