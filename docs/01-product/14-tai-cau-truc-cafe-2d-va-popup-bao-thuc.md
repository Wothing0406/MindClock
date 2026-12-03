# MindClock v2 — Tái cấu trúc Quán Cafe 2D & Popup Báo thức

**Vai trò:** tài liệu chuẩn hành vi và UX cho đợt tái cấu trúc MindClock v2. Hợp nhất Không gian học + Học cùng AI rời rạc + Đấu trường tu tiên cũ thành **MindClock Study Cafe 2D (Unity 2D URP)**, đồng thời rút gọn luồng báo thức sáng thành **Popup trực tiếp trên màn hình chính**. Kiến trúc kỹ thuật xem ở [Kiến trúc Unity/WS/LiveKit](../02-engineering/14-kien-truc-unity-bridge-websocket-va-livekit.md), thiết kế game xem ở [GDD Cafe 2D & Boss/PvP](../04-game/06-cafe-pixel-2d-boss-pvp-va-unity-gdd.md), chia lát cắt ở [Lộ trình v2](../00-start/09-lo-trinh-tai-cau-truc-v2.md).

## 1. Tuyên bố tái cấu trúc

- **Bãi bỏ:**
  - Màn Không gian học dạng form cũ và chế độ Học cùng AI rời rạc.
  - Tab `Luyện tập` rườm rà nhiều nút chọn câu.
  - Đấu trường phong cách tu tiên/nhân vật cũ.
- **Giữ nguyên bản chất MindClock (`AGENTS.md §3`):**
  - Báo thức chạy local, ưu tiên cao nhất, luôn có `Dừng khẩn cấp` 1 chạm.
  - Dậy đúng giờ → học tập thực chất → ghi danh tiến độ & thi đấu công bằng theo lớp/môn THPT & ĐGNL.
  - AI chỉ đề xuất câu hỏi, gợi mở và đọc/chấm nháp; server quyết định `correct | incorrect | uncertain`, EXP, Xu Cafe, Vé Thử Thách, HP và Elo.

## 2. Điều hướng chính 3 tab gọn

| Tab | Chức năng chính | Ghi chú tối giản |
| --- | --- | --- |
| **Hôm nay** | Đồng hồ realtime, danh sách báo thức (Hẹn giờ thường / Dậy học), lịch học ngày và **Popup câu hỏi buổi sáng** | Bấm `Mở câu hỏi` từ màn chuông → vào thẳng màn chính bật **duy nhất 1 Popup** chứa đúng câu hỏi đó |
| **Quán Cafe** | Cổng vào thế giới 2D Pixel màn hình ngang (Unity 2D URP) | Tự xoay ngang khi vào, tự xoay dọc lại khi thoát |
| **Tôi** | Hồ sơ (lớp 10–12 / ĐGNL), TKB, **Chọn nhân vật Nam/Nữ & Trang phục**, **Huy hiệu Danh hiệu Học Bá**, Túi đồ Cafe, **Cài đặt đồ họa / FPS** và Quyền thiết bị | Phân biệt rõ dáng Nam/Nữ, màu tóc/trang phục; chỉnh Low/Medium/High, 30/60 FPS, Reduce Motion và gắn danh hiệu hiển thị trên thẻ Học Bá |

### Luồng Popup câu hỏi báo thức

1. Chuông thử thách reo → màn hình chỉ hiển thị nút `Mở câu hỏi` và `Dừng khẩn cấp` (không có Hoãn).
2. Bấm `Mở câu hỏi` → dừng âm/rung, mở app ở tab `Hôm nay` và bật **1 Popup câu hỏi duy nhất** (mặc định ẩn hết thẻ giải thích, thanh chọn độ khó, nút đổi câu hay các bước phụ; chỉ hiện nút `Đổi câu (1 lượt)` nếu tối hôm trước đã gắn `Trà Sữa Tỉnh Táo`).
3. Chỉ có đúng câu hỏi, 1 vùng trả lời (hoặc chọn đáp án), nút `Gửi` và `Dừng khẩn cấp`.
4. Trả lời sai rõ nhiều lần: mặc định gợi ý 1 bước từ lần sai thứ 3 (hoặc từ lần sai thứ 2 nếu có `Trà Sữa Tỉnh Táo`); nút `Bỏ cuộc` (`Bỏ lượt`, 0 thưởng) **chỉ xuất hiện từ lần sai rõ thứ 5**. `uncertain` hoặc lỗi mạng/AI không tăng số lần sai và không phạt thêm.
5. Trả lời đúng → đóng Popup, hiện thông báo chúc mừng `+EXP` (có nhân hệ số nếu gắn `Espresso Đậm` / `Bánh Sừng Bò Năng Lượng`) / `+Xu Cafe` / chuỗi ngày tại `Hôm nay`. Tối đa 1 báo thức tính hoàn thành mỗi ngày theo [Lịch ngủ và báo thức](09-giac-ngu-va-bao-thuc.md). Nếu lỡ báo thức, bấm `Dừng khẩn cấp` hoặc `Bỏ cuộc` khi đã gắn `Khiên Giữ Lửa`, hệ thống tự kích hoạt cứu chuỗi (tối đa 2 lần/tuần).

## 3. Hành trình trong Quán Cafe 2D

### Vào cửa & Ghép bàn
- Ngay khi bước vào Quán Cafe, **NPC Phục vụ (Barista)** đón tại quầy và hỏi nhanh 3 việc:
  1. **Chọn chế độ học:** `Học một mình` hay `Học cùng nhóm / Ghép bàn mở` (vào thẳng bàn trống hoặc rủ bạn qua mã, không cần bộ lọc phức tạp).
  2. **Chọn nhịp học:** `Ngắt quãng` hoặc `Chuyên sâu`, chọn môn đang học (THPT 10–12 / ĐGNL).
  3. **Order nước / Mua vật phẩm** (tùy chọn) bằng `Xu Cafe`.

### Hai chế độ học trong Quán Cafe

| Chế độ | Nhịp đồng hồ realtime | Sự kiện kiểm tra học thật |
| --- | --- | --- |
| **Học ngắt quãng** | Mặc định 25 phút tập trung + nghỉ (tùy chỉnh) | Mỗi khoảng thời gian định sẵn / vào lúc nghỉ, **NPC Bạn Học** tới bàn hỏi nhanh kiến thức, công thức hoặc cách vận hành môn đang học |
| **Học chuyên sâu** | Phiên tập trung dài không ngắt giữa chừng | Khi xong mục tiêu phiên học, **NPC Bạn Học** tới hỏi 1 đề ngắn hoặc chuỗi vài câu kiểm tra để chốt phiên |

Sau khi hoàn thành phiên học, **NPC Chuyển Sinh** xuất hiện tại bàn để hỏi: có muốn bước qua **Thế giới song song** tiêu diệt Boss (solo hoặc cùng nhóm vừa học) hay thách thức đối thủ khác không. Ngoài ra, trong quán luôn có **NPC Thách Thức** đứng sẵn cho người muốn vào đấu ngay.

## 4. Dàn nhân vật NPC (10+ môn THPT & ĐGNL)

Tên nhân vật gần gũi phong cách GenZ, không đặt tên lố, mỗi NPC có vai trò và cốt truyện ngắn:

### NPC điều phối & dịch vụ
- **Minh Barista** (Phục vụ quán): đón khách, điều phối bàn solo/nhóm/ghép mở, bán nước và vật phẩm.
- **Linh Bạn Học** (Bạn đồng hành): nhắc nhịp nghỉ, kiểm tra câu hỏi ngắt quãng / cuối phiên.
- **Khôi Chuyển Sinh** (Người gác cổng): mở Thế giới song song sau khi chốt phiên học.
- **Bảo Thách Thức** (Trọng tài đấu trường): tiếp nhận thách đấu Boss/PvP trực tiếp tại quán.

### 10 NPC chuyên môn hỏi bài (Multimodal + Musical AI từng nhân vật)
Người học dùng joystick/phím di chuyển tới góc chuyên môn chào hỏi, hoặc bấm **gọi NPC tới bàn** để hỏi bài qua chat, ảnh đề bài hoặc thoại (**Multimodal Gemini Voice + Vietsub tiếng Việt + đọc ảnh/chỉ bước**). Mỗi NPC có **nhạc hiệu chào riêng (`signatureChime`)**, **chất giọng TTS riêng (`voiceProfile`)** và **văn phong xưng hô đặc trưng** không lẫn nhau:

| STT | Môn / Khối | Nhân vật NPC | Tính cách & Văn phong AI | Âm sắc / Nhạc hiệu (`Musical AI`) |
| --- | --- | --- | --- | --- |
| 1 | Toán | **Thầy Kiên** | Gọn gàng, điềm tĩnh; giải từng bước từ công thức gốc | Giọng nam chuẩn, ấm; chime piano C-E-G chắc nhịp |
| 2 | Ngữ văn | **Ông Hòa Hoài Cổ** | Ông cụ nhà văn mặc gile, nhâm nhi trà sen; dùng **ngôn ngữ ông cụ hoài cổ** (*"ta – trò/con"*, giàu hình ảnh văn chương) | Giọng nam trầm chậm rãi, sâu lắng; chime đàn tranh/ngũ cung ấm |
| 3 | Tiếng Anh | **Ms. Vy** | Trẻ trung, năng động; giảng song ngữ Anh–Việt chuẩn phát âm | Giọng nữ sáng, phát âm chuẩn; chime chuông gió nhẹ |
| 4 | Vật lí | **Anh Hải** | Kỹ sư thực nghiệm; ví dụ đời sống, bấm giờ & công thức nhanh | Giọng nam dứt khoát; chime điện tử tick-tock rõ ràng |
| 5 | Hóa học | **Chị Trang** | Tỉ mỉ, sôi nổi; hay nhắc mẹo cân bằng & màu kết tủa | Giọng nữ rõ ràng, nhấn ý; chime thủy tinh trong |
| 6 | Sinh học | **Anh Nam** | Yêu thiên nhiên; kể bài học như câu chuyện tế bào sống | Giọng nam nhẹ nhàng; chime marimba gỗ ấm |
| 7 | Lịch sử | **Bác Minh** | Kể chuyện sử mạch lạc theo mốc sự kiện, không khô khan | Giọng nam trung niên truyền cảm; chime trống đồng/nhịp vang |
| 8 | Địa lí | **Cô Hà** | Phóng khoáng, thích bản đồ & số liệu thực tế vùng miền | Giọng nữ ấm áp; chime sáo gỗ nhẹ |
| 9 | Tin học | **Anh Khoa IT** | **Anh lập trình viên ngồi cafe quanh năm** với laptop & cold brew; nói văn phong dev ngắn gọn, thực chiến thuật toán/CSDL | Giọng nam nhanh nhạy, hiện đại; chime synth chiptune 8-bit |
| 10 | ĐGNL / Tư duy | **Coach An** | Huấn luyện viên chốt mẹo giải nhanh, loại trừ đáp án trong 30s | Giọng trẻ trung giàu năng lượng; chime đồng hồ bấm giờ |

## 5. Kinh tế 2 loại tiền, Vật phẩm tác động & Công bằng

- **Xu Cafe:** 100% kiếm từ hoàn thành báo thức sáng, phiên học thật, đánh Boss (**tuyệt đối không bán bằng tiền thật / không IAP**). Dùng để mua nhóm **Cosmetic** (trang phục pixel, trang trí bàn, danh hiệu hiển thị), nhóm **6 vật phẩm tiêu hao lõi**, và **Thẻ Nhạc Jukebox**.
- **Vé Thử Thách:** kiếm từ hoàn thành báo thức sáng hoặc phiên học đạt chuẩn (có trần ngày chống cày ảo). Dùng làm vé tham gia lượt Boss Raid / Thách thức có thưởng.
- **Danh hiệu & Bảng Học Bá:** ghi danh theo EXP tích lũy, chuỗi ngày học và thành tích theo môn/khối lớp; không xếp hạng dựa trên giờ dậy sớm.
- **Tài sản & Giao tiếp trong quán:** Mic thoại nhóm mặc định **TẮT**, chỉ bật khi user chủ động chạm và đã cấp quyền hệ điều hành. Di chuyển bằng joystick rõ ràng, gửi emoji biểu cảm, chat chữ realtime, đồng hồ phiên học realtime.

### Nguồn kiếm tiền & Lộ trình cày/tiêu rõ ràng

| Hoạt động thực tế | Thưởng dự kiến | Trần chống cày ảo |
| --- | --- | --- |
| Hoàn thành Popup Báo thức sáng (đúng câu) | `+30 Xu Cafe` + `+1 Vé Thử Thách` (+EXP) | Tối đa **1 lần/ngày** |
| Hoàn thành phiên Học ngắt quãng (25p + trả lời NPC Bạn Học) | `+20 Xu Cafe` | Tối đa **4 phiên/ngày** (80 Xu) |
| Hoàn thành phiên Học chuyên sâu (≥ 50p + trả lời đề Bạn Học) | `+45 Xu Cafe` + `+1 Vé Thử Thách` | Tối đa **2 phiên/ngày** |
| Chiến thắng Boss Raid (Solo hoặc Co-op) | `+40–70 Xu Cafe` | Theo số `Vé Thử Thách` hợp lệ |
| Thắng / Hoàn thành trận PvP công bằng | `+25 Xu Cafe` (thắng) / `+10 Xu` (cố gắng hết trận) | Tối đa **5 trận thưởng/ngày** |
| Cột mốc chuỗi học thật (7 ngày / 14 ngày / 30 ngày) | `+100 / +220 / +500 Xu Cafe` | 1 lần mỗi cột mốc |

- **Lộ trình quy đổi thực tế (người học bình thường ~1–2h/ngày):**
  - **Ngày 1 (~90–130 Xu):** Đủ mua ngay 1 ly **Trà Sữa Tỉnh Táo** (`50 Xu`), **Espresso Đậm** (`60 Xu`), **Cold Brew / Matcha** (`55 Xu`) hoặc **Thẻ Jukebox 30 phút** (`30 Xu`).
  - **Ngày 2–3 (~220–300 Xu):** Đủ trang bị **Khiên Giữ Lửa** (`150 Xu`, tối đa 2/tuần) để bảo vệ chuỗi + vẫn dư Xu mua nước mỗi tối.
  - **Tuần 1 (~700+ Xu):** Đủ mở khóa 1 skin/trang trí bàn pixel (`300–500 Xu`) đồng thời duy trì đủ combo 2 slot Khay đồ báo thức hằng ngày.

### Bộ vật phẩm tiêu hao lõi & Nhạc Jukebox (mua bằng `Xu Cafe`)

| Mã vật phẩm | Tên hiển thị | Giá gợi ý | Phạm vi / Slot | Tác dụng cụ thể | Giới hạn chống lạm phát |
| --- | --- | --- | --- | --- | --- |
| `streak_shield` | **Khiên Giữ Lửa** | `150 Xu` | Báo thức · Slot `Bảo vệ/Hỗ trợ` | Tự kích hoạt cứu chuỗi 1 ngày nếu lỡ báo thức, bấm `Dừng khẩn cấp` hoặc `Bỏ cuộc` | Tối đa **2 lần/tuần** |
| `morning_ease_tea` | **Trà Sữa Tỉnh Táo** | `50 Xu` | Báo thức · Slot `Bảo vệ/Hỗ trợ` | Giảm áp lực sáng: mở gợi ý 1 bước sớm từ lần sai rõ thứ 2 + cấp **1 lượt đổi câu cùng môn** | Tối đa 1/báo thức |
| `hard_mode_espresso` | **Espresso Đậm** | `60 Xu` | Báo thức · Slot `Thử thách/Nhân thưởng` | Nâng +1 bậc độ khó câu hỏi sáng (`Thông hiểu → Vận dụng / Vận dụng cao`) đổi **x2 EXP** + thưởng thêm `Xu Cafe` nếu đúng | Tối đa 1/báo thức |
| `exp_croissant` | **Bánh Sừng Bò Năng Lượng** | `45 Xu` | Báo thức · Slot `Thử thách/Nhân thưởng` | **x1.5 EXP** khi hoàn thành báo thức sáng mà **không** tăng độ khó câu hỏi | Tối đa 1/báo thức |
| `battle_cold_brew` | **Cold Brew Tốc Độ** | `55 Xu` | Boss Raid & PvP | **+3 giây** thời gian trả lời mỗi lượt | **1 đồ uống/trận/người** |
| `battle_matcha` | **Matcha Tập Trung** | `55 Xu` | Boss Raid & PvP | **+10% sát thương combo** trong trận | **1 đồ uống/trận/người** |
| `jukebox_music_30m` | **Thẻ Jukebox Nhạc 30p** | `30 Xu` | Quán Cafe (Audio/Jukebox) | Mở nhạc Lo-fi nội bộ hoặc **dán link YouTube phát nhạc nền trong 30 phút** (hoặc gói `60 Xu / 60p`, `90 Xu / Cả phiên`) qua **YouTube Official Player / IFrame** hợp lệ; hết giờ tự fade-out và tự động hạ nhỏ âm (`ducking`) khi NPC Voice AI nói hoặc khi bật Mic nhóm | Chỉ phát khi mở app (không download/rip lậu); dùng chung hay cá nhân tùy bàn |

### Khay đồ báo thức (2 slot) & cơ chế chạy Offline

- **Gắn sẵn từ tối hôm trước:** Tại tab `Hôm nay` (cài đặt báo thức) hoặc quầy Barista, người dùng gắn sẵn tối đa **2 slot** cho đồng hồ báo thức (`1 slot Bảo vệ/Hỗ trợ` + `1 slot Thử thách/Nhân thưởng`) để sáng dậy Popup vẫn gọn nhẹ. Riêng `Khiên Giữ Lửa` tự kích hoạt âm thầm nếu lỡ chuông/bỏ cuộc/dừng khẩn cấp — không bắt người dùng bấm lúc ngái ngủ.
- **Chạy kể cả khi mất mạng (Offline-safe):** Khi gắn đồ lúc có mạng, server giữ chỗ (`reserved`) trên kho đồ và app lưu snapshot Khay đồ vào **SQLite local**. Sáng hôm sau kể cả **offline**, báo thức vẫn áp dụng đúng độ khó/gợi ý/đổi câu từ snapshot local; khi có mạng lại, app gửi kết quả kèm `idempotency_key` để server chốt tiêu hao vật phẩm, cộng `x1.5/x2 EXP` hoặc ghi nhận cứu chuỗi đúng 1 lần.
- **Ranh giới công bằng:** Không thêm cơ chế phạt trừ EXP/Xu khi trả lời sai (`uncertain`, `Bỏ cuộc` và `Dừng khẩn cấp` vẫn không bị phạt thêm). Ở Boss Raid & PvP (kể cả Ranked), mỗi người chỉ mang tối đa **1 đồ uống/trận**, hiển thị công khai trên HUD đối thủ và chỉ mua được bằng `Xu Cafe` kiếm từ học thật.

### Tái cấu trúc Smart TKB & Công việc trong ngày (thay bản upload cũ)

Bản TKB cũ khóa cứng 10 tiết (`position 1..10`), tự bịa giờ bắt đầu `07:00 + (pos - 1) * 50p`, bỏ qua công việc ngoài 12 môn THPT và ghi đè toàn bộ 7 ngày khi lưu. Phiên bản v2 chuẩn hóa thành **Lịch Học & Công Việc Ngày** như sau:
1. **Hai loại block trên cùng 1 dòng thời gian (00:00–23:59, Sáng / Chiều / Tối):**
   - `subject_period`: Tiết học chính khóa / học thêm gắn `subject_code` THPT/ĐGNL.
   - `personal_task`: Tự học, làm đề, CLB, lịch việc cá nhân có `title` tự do, thời lượng và mức ưu tiên (`normal | high`).
2. **Upload & Nhập liệu thông minh (3 nguồn):**
   - **Quét ảnh TKB (Gemini Vision):** trích xuất **giờ bắt đầu – giờ kết thúc thật**, tiêu đề môn/việc, phân biệt Sáng/Chiều/Tối và tự gộp tiết đôi liên tiếp (không giới hạn 10 tiết).
   - **Dán nhanh text / tin nhắn lịch học:** dán đoạn ghi chú "Thứ 2: 7h-8h30 Toán, 19h30-21h Làm đề Anh" → AI/parser tách block chuẩn trong 1 chạm.
   - **Chọn nhanh mẫu khối 10/11/12:** tạo khung sẵn rồi chỉnh nhẹ.
3. **Sửa trực tiếp trên bản nháp & Chế độ lưu an toàn:**
   - Người dùng chạm trực tiếp block trong bản nháp để sửa giờ, đổi môn/tên việc, hoặc xóa bỏ các tiết rác (`Chào cờ/SHL` nếu không muốn ôn).
   - Khi bấm Lưu, cho chọn **Hợp nhất thêm vào lịch hiện tại** hoặc **Chỉ thay thế ngày đang chọn**, tuyệt đối không tự ý xóa sạch lịch công việc đã cài ở các ngày khác.

## 6. Tiêu chí nghiệm thu (Acceptance Criteria)

| ID | Khi | Phải xảy ra |
| --- | --- | --- |
| V2-AC01 | Bấm `Mở câu hỏi` khi chuông thử thách reo | Vào thẳng tab `Hôm nay` và bật duy nhất 1 Popup câu hỏi; không qua tab Luyện tập; `Bỏ cuộc` ẩn cho tới lần sai rõ thứ 5; `Dừng khẩn cấp` luôn chạm được |
| V2-AC02 | Bấm tab `Quán Cafe` | Mở cảnh Unity 2D xoay ngang; xoay dọc lại mượt mà khi thoát; không mất dữ liệu đồng hồ đang chạy |
| V2-AC03 | Vào quán gặp Barista → chọn Học 1 mình / Ghép nhóm mở | Barista phân luồng rõ, ghép bàn mở không cần nhập filter phức tạp; order nước trừ đúng `Xu Cafe` trên server |
| V2-AC04 | Học ngắt quãng (25p) hoặc Chuyên sâu | Hết chu kỳ/phiên, NPC Bạn Học tới hỏi đúng môn/lớp hiện tại; trả lời xong mới ghi nhận phiên học |
| V2-AC05 | Chạm/gọi 1 trong 10 NPC chuyên môn | Nghe được câu trả lời Voice kèm Vietsub đúng môn/lớp; mic người học vẫn tắt mặc định cho tới khi tự bật |
| V2-AC06 | Mua đồ bằng `Xu Cafe` hoặc dùng đồ uống Boss/PvP | Giao dịch idempotent, khóa hoàn toàn IAP tiền thật; kiểm tra đúng trần tuần (`Khiên Giữ Lửa` max 2/tuần) và giới hạn cứng **1 đồ uống/trận/người** hiển thị công khai trên HUD Boss/PvP |
| V2-AC07 | Gắn vật phẩm vào Khay đồ báo thức (2 slot) và báo thức kêu khi Offline | Server giữ chỗ (`reserved`) và SQLite local cache đúng snapshot; sáng hôm sau mất mạng vẫn áp dụng đúng nâng/giảm độ khó, gợi ý sớm (sai lần 2) hoặc đổi câu; có mạng lại đồng bộ chốt tiêu hao, x1.5/x2 EXP hoặc tự kích hoạt `Khiên Giữ Lửa` đúng 1 lần |
| V2-AC08 | Mua `Thẻ Jukebox Nhạc 30p/60p` và dán link YouTube tại Quán Cafe | Trừ đúng `Xu Cafe` (idempotent), chạy đồng hồ đếm ngược thời lượng nhạc; phát qua YouTube Official Player / IFrame hợp lệ, tự động giảm âm (`ducking`) khi NPC Voice nói hoặc Mic nhóm bật |
| V2-AC09 | Upload ảnh TKB nhiều môn + lịch tối hoặc dán text công việc | Trích xuất đúng giờ thật Sáng/Chiều/Tối lẫn `personal_task` ngoài 12 môn; cho sửa block ngay trên bản nháp và hợp nhất mà không mất lịch các ngày khác |
