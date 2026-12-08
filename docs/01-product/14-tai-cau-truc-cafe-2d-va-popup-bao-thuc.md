# MindClock v2/v3 — Tái cấu trúc Quán Cafe 2D, Lịch Học Cá Nhân/Nhóm & Popup Làm Nóng

**Vai trò:** tài liệu chuẩn hành vi và UX cho Quán Cafe 2D (**Godot 4.3**, `game_godot/`) tích hợp trong MindClock Android (`Flutter + Kotlin`), cùng luồng kích hoạt phiên học tối giản từ **Lịch học cá nhân / To-do 1 tuần / Lịch nhóm đồng thuận** và **Popup 1 câu làm nóng** trên màn hình chính. Chiến lược tổng thể v3 xem ở [Tái thiết kế toàn diện THPT v3](../00-start/10-tai-thiet-ke-toan-dien-thpt-v3.md), thiết kế game xem ở [GDD Cafe 2D & Boss/PvP](../04-game/06-cafe-pixel-2d-boss-pvp-va-unity-gdd.md), cầu nối kỹ thuật xem ở [Tài liệu Bridge/WS/LiveKit](../02-engineering/14-kien-truc-unity-bridge-websocket-va-livekit.md), chia lát cắt nền tảng v2 xem ở [Lộ trình v2](../00-start/09-lo-trinh-tai-cau-truc-v2.md).

## 1. Tuyên bố tái cấu trúc (Cập nhật `T148` & `T149`)

- **Bãi bỏ:**
  - Màn Không gian học dạng form cũ rời rạc và Đấu trường phong cách tu tiên cũ.
  - Cảm giác sảnh game u tối, lobby chật nút gây xao nhãng hoặc dồn trọng tâm duy nhất vào báo thức 05:30 sáng.
  - Mọi nút/chỉ dẫn `Dừng khẩn cấp` miễn phí trên báo thức thử thách (`T148`).
- **Trọng tâm mới (R2 & R3):**
  - Chuyển trọng tâm kích hoạt sang **Lịch hẹn giờ học cá nhân**, **To-do list 1 tuần**, và **Lịch học nhóm đồng thuận giờ qua chat**; báo thức sáng 05:30 vẫn được giữ đầy đủ như **chế độ phụ** (offline-safe).
  - Bổ sung **Luyện đề "Bộ đề chuyển"** tái cấu trúc ngay trên mẫu Luyện đề hiện có (`DiagnosticPracticeSheet`), nối với hồ sơ lỗi sai/ưu điểm và phân bố ~17k câu VNHSGE.
- **Giữ nguyên bản chất MindClock (`AGENTS.md §3`):**
  - Báo thức và hẹn giờ học chạy local, không phụ thuộc Auth/API. Ở mode thử thách (`challenge`): không có nút Hoãn và không có nút `Dừng khẩn cấp` miễn phí; âm lượng tăng dần trong `60s` và tự tắt sau tối đa **`15 phút`** reo liên tục (`AlarmRingService`, `auto_timeout_15m` = `0 Chuỗi · 0 EXP`). Mode thường (`normal`) vẫn có Hoãn và Tắt chuông 1 chạm.
  - AI chỉ đề xuất câu hỏi, gợi mở và đọc/chấm nháp; backend quyết định `correct | incorrect | uncertain`, EXP, Xu Cafe, Vé Thử Thách, HP và Elo.

## 2. Điều hướng chính 3 tab gọn & Trọng tâm Lịch Học Tuần (R2)

| Tab | Chức năng chính | Ghi chú tối giản |
| --- | --- | --- |
| **Hôm nay** | Đồng hồ realtime, **Lịch hẹn giờ học cá nhân & To-do 1 tuần**, **Lịch học nhóm đồng thuận giờ qua chat**, báo thức sáng (chế độ phụ), truy cập **Luyện đề Bộ đề chuyển** và **Popup 1 câu làm nóng** | Khi giờ học/chuông kích hoạt, màn hình chính chỉ hiện nút `Mở câu hỏi` → bật **duy nhất 1 Popup 1 câu làm nóng tối giản** |
| **Quán Cafe** | Cổng vào thế giới 2D Pixel màn hình ngang sáng sủa (**Godot 4.3**, `game_godot/`) | Tự xoay ngang khi vào, tự xoay dọc lại khi thoát; hoàn thành làm nóng dẫn thẳng vào bàn Cafe (+Xu, +EXP) |
| **Tôi** | Hồ sơ (lớp 10–12 / ĐGNL), Lịch học/TKB, **Hồ sơ Lỗi sai & Ưu điểm từng môn**, **Chọn nhân vật Nam/Nữ & Trang phục**, **Huy hiệu Danh hiệu Học Bá**, Túi đồ Cafe, **Cài đặt đồ họa / FPS** (`30/60 FPS`, `Thấp/Trung bình/Cao`, `Reduce Motion`) | Phân biệt rõ dáng Nam/Nữ, màu tóc/trang phục; gắn danh hiệu hiển thị trên thẻ Học Bá và đồng bộ vào Godot 4.3 |

### Luồng kích hoạt Lịch học cá nhân/nhóm & Popup 1 câu tối giản (R2)

1. **Lên lịch & Đồng thuận nhóm:**
   - Học sinh lập **Lịch hẹn giờ học cá nhân** và **To-do list 1 tuần** ngay trong tab `Hôm nay` (gắn môn/chủ đề mục tiêu).
   - Với **Học nhóm**: thành viên thống nhất khung giờ học chung qua chat nhóm (`multi-cal` / đồng thuận giờ); đến giờ hẹn, tất cả nhận cùng trigger làm nóng.
2. **Kích hoạt & Popup tối giản:**
   - Khi chuông hẹn giờ học (hoặc báo thức thử thách) kích hoạt, màn hình chuông **chỉ hiện nút `Mở câu hỏi`** (với mode thử thách không có Hoãn hay `Dừng khẩn cấp` miễn phí; tự tắt sau tối đa 15 phút reo liên tục).
   - Bấm `Mở câu hỏi` → dừng âm/rung ngay lập tức (`ACTION_STOP_SOUND_FOR_QUESTION`), mở app và bật **duy nhất 1 Popup 1 câu làm nóng tối giản** (ẩn hết thẻ giải thích dài, bộ lọc chọn độ khó hay các bước rườm rà; chỉ hiện nút `Đổi câu (1 lượt)` nếu đã gắn `Trà Sữa Tỉnh Táo`).
   - Trả lời sai rõ nhiều lần: gợi ý 1 bước mở từ lần `incorrect` thứ 3 (hoặc thứ 2 nếu có `Trà Sữa Tỉnh Táo`); tùy chọn **`Bỏ lượt` (`Bỏ cuộc`, 0 thưởng) chỉ mở từ lần `incorrect` rõ thứ 5**. `uncertain` hoặc lỗi mạng/AI không tăng số lần sai.
3. **Thi đua làm nóng nhóm & Nối thẳng vào Quán Cafe 2D:**
   - Khi học nhóm, các thành viên cùng làm nóng trên **1 bộ câu thi đua điểm**, tính **chuỗi học tập cá nhân và chuỗi nhóm** rồi mở thẳng cổng vào bàn **Quán Cafe 2D** để cộng `Xu Cafe` và `EXP`.
   - Tối đa 1 báo thức thử thách sáng tính hoàn thành mỗi ngày theo [Lịch ngủ và báo thức](09-giac-ngu-va-bao-thuc.md); các phiên làm nóng lịch học ban ngày/tối cộng thưởng theo trần phiên học hợp lệ trên server ledger.

## 3. Hành trình trong Quán Cafe 2D sáng sủa & Chống xao nhãng (R3)

### Không gian sáng sủa, thân thiện & Kiến trúc chống xao nhãng chủ động
- **Thẩm mỹ sáng sủa, loại bỏ u tối & phức tạp:** Thiết kế Quán Cafe 2D màn hình ngang sáng sủa theo bảng màu học tập dịu mắt (*Bình minh trên trang vở* + gỗ ấm sáng/ánh sáng cửa sổ), có hoạt ảnh bản đồ/đồng hồ/nhân vật mượt mà, **Floating/8-way Joystick rõ ràng**, bảng **Emoji** nhanh, **đồng hồ đếm giờ realtime**, **Mic thoại mặc định TẮT**, khung **Chat** gọn, quầy **Mua nước/Vật phẩm**, **Danh hiệu/Hình ảnh nhân vật** và menu **Cài đặt đồ họa/FPS mượt (`30/60 FPS`)**.
- **Rút lui yếu tố nhiễu chủ động (*Active Anti-Distraction Retreat*):** Ngay khi học sinh bấm bắt đầu đếm giờ học, giao diện tự động ẩn panel chọn phòng, thu gọn khung chat tự do và các nút/badge ngoài lề để giữ màn hình sạch tập trung vào bàn học và đồng hồ. Chat nhóm chỉ mở nhẹ ở trạng thái chờ/nghỉ để tránh tám chuyện.

### Vào cửa & Ghép bàn qua Minh Barista
- Ngay khi bước vào Quán Cafe, **Minh Barista** (tên nhân vật vibe GenZ hợp lý) đón tại cửa/quầy và hỏi rõ:
  1. **Học một mình hay Học nhóm / Đã có bàn chưa:** phân luồng nhanh vào `Bàn Solo yên tĩnh` hoặc `Ghép bàn nhóm mở / nhập mã #MC-XXXX` (hỗ trợ ghép phòng mở dễ dàng, không rườm rà bộ lọc).
  2. **Chọn nhịp học & môn:** `Ngắt quãng (25p hoặc tùy chỉnh)` hay `Chuyên sâu`, khớp môn/lớp THPT 10–12 / ĐGNL.
  3. **Order nước / Vật phẩm (tùy chọn):** bằng `Xu Cafe` kiếm từ học thật.

### Hai chế độ học trong Quán Cafe

| Chế độ | Nhịp đồng hồ realtime | Sự kiện kiểm tra học thật |
| --- | --- | --- |
| **Học ngắt quãng** | Mặc định **25 phút** tập trung + nghỉ (tùy chỉnh linh hoạt) | Trong khoảng nghỉ hoặc khi hết nhịp, **Linh Bạn Học** đi tới bàn hỏi nhanh kiểm tra kiến thức, công thức hoặc cách vận hành môn đang học (chặn bấm `Đóng` lách câu hỏi) |
| **Học chuyên sâu** | Phiên tập trung dài không ngắt giữa chừng | Khi hoàn thành phần việc/mục tiêu phiên, **Linh Bạn Học** tới hỏi bài / 1 đề ngắn để chốt phiên xác thực |

Sau khi hoàn thành phiên học, **Khôi Chuyển Sinh** xuất hiện để mời bước qua **Đấu trường hậu phiên** (Boss Co-op / Solo ELO, không dùng motif tu tiên); ngoài ra trong quán luôn có **Bảo Thách Thức** để vào đấu chuẩn hóa theo Rank ELO / Level / Lớp / Môn.

## 4. Dàn nhân vật NPC GenZ & TTS/Voice thật + Vietsub (10+ môn THPT & ĐGNL)

Tên nhân vật gần gũi phong cách GenZ hợp lý, không đặt tên lố, mỗi NPC có vai trò và giọng điệu riêng:

### 4 NPC điều phối & dịch vụ
- **Minh Barista** (Phục vụ cửa/quầy, `Puck`): hỏi solo/nhóm/đã có bàn chưa, ghép bàn mở, bán nước, Decor bàn Solo & Thẻ Jukebox.
- **Linh Bạn Học** (Bạn đồng hành, `Aoede`): nhắc nhịp nghỉ, kiểm tra kiến thức Ngắt quãng & Chuyên sâu.
- **Khôi Chuyển Sinh** (Người gác cổng Đấu trường, `Charon`): mở Đấu trường Boss Co-op / Solo sau khi chốt phiên học.
- **Bảo Thách Thức** (Trọng tài Đấu trường, `Fenrir`): ghép trận theo Rank ELO / Level / Khối lớp / Môn học.

### 10+ NPC chuyên môn theo môn/trình độ (TTS/Voice thật + Vietsub + Fallback)
Người học di chuyển tới góc chuyên môn hoặc bấm **gọi NPC tới bàn** bất kỳ lúc nào (trong lúc học hoặc di chuyển) để hỏi bài và nghe **giọng nói TTS/Voice thật (`Gemini Prebuilt Voice`) đồng bộ phụ đề tiếng Việt (`vietsubSegments`)**; khi offline, quá quota hoặc vượt ngưỡng Android Binder IPC (`850 KB`), hệ thống tự động fallback sang TTS cục bộ hoặc Vietsub chữ an toàn. Mọi câu hỏi gửi tới NPC khi đã đăng nhập đều ghi tín hiệu chủ đề vào `learning_profile_service` để liên kết sang **Bộ đề chuyển**.

| STT | Môn / Khối | Nhân vật NPC | Tính cách & Văn phong AI | Âm sắc TTS & Nhạc hiệu (`signatureChime`) |
| --- | --- | --- | --- | --- |
| 1 | Toán | **Thầy Kiên** | Gọn gàng, điềm tĩnh (`thầy – em`); giải từng bước từ ĐKXĐ & công thức gốc | Giọng nam chuẩn (`Orus`), piano C-E-G chắc nhịp |
| 2 | Ngữ văn | **Ông Hòa Hoài Cổ** | Ông cụ nhà văn mặc gile (`ta – trò/con`), dẫn chứng nguyên văn & tu từ | Giọng nam trầm sâu lắng (`Charon`), đàn tranh/ngũ cung ấm |
| 3 | Tiếng Anh | **Ms. Vy** | Trẻ trung, song ngữ Anh–Việt (`chị – em`), soi time marker & word form | Giọng nữ sáng (`Leda`), chuông gió nhẹ |
| 4 | Vật lí | **Anh Hải** | Kỹ sư thực nghiệm (`anh – em`), quy đổi chuẩn SI & hiện tượng đời sống | Giọng nam dứt khoát (`Puck`), tick-tock điện tử |
| 5 | Hóa học | **Chị Trang** | Ngăn nắp, sôi nổi (`chị – em`), bảo toàn electron & dấu hiệu kết tủa/khí | Giọng nữ rõ ý (`Kore`), thủy tinh trong |
| 6 | Sinh học | **Anh Nam** | Kiên nhẫn (`anh – em`), tách từng cặp tính trạng & cơ chế tế bào | Giọng nam nhẹ nhàng (`Zephyr`), marimba gỗ ấm |
| 7 | Lịch sử | **Bác Minh** | Hào sảng (`bác – cháu`), trục Nguyên nhân → Bước ngoặt → Ý nghĩa | Giọng nam trung niên (`Orus`), trống đồng vang |
| 8 | Địa lí | **Cô Hà** | Cởi mở (`cô – em`), soi đơn vị bảng số liệu & chọn biểu đồ Đường/Tròn/Miền | Giọng nữ ấm áp (`Aoede`), sáo gỗ nhẹ |
| 9 | Tin học | **Anh Khoa IT** | Dev ngồi cafe quanh năm (`anh – bạn`), soi edge case & độ phức tạp `O(n)` | Giọng nam nhanh nhạy (`Fenrir`), synth chiptune 8-bit |
| 10 | ĐGNL / Tư duy | **Coach An** | Sắc sảo (`Coach – bạn`), mẹo đọc cuối câu & loại trừ 30s | Giọng giàu năng lượng (`Zephyr`), stopwatch chime |

## 5. Kinh tế 2 loại tiền, Vật phẩm & Công bằng

- **Xu Cafe:** 100% kiếm từ hoàn thành làm nóng/báo thức, phiên học thật có kiểm tra NPC, Luyện đề Bộ đề chuyển và Đấu trường (**tuyệt đối không bán bằng tiền thật / không IAP**). Dùng mua Cosmetic, Danh hiệu, Đồ trang trí bàn, Jukebox và nhóm vật phẩm tiêu hao lõi.
- **Vé Thử Thách:** kiếm từ hoàn thành làm nóng/báo thức hoặc phiên học đạt chuẩn (có trần ngày chống cày ảo). Dùng làm vé vào Boss Co-op / Solo ELO có thưởng.
- **Danh hiệu & Bảng Học Bá:** minh bạch theo EXP, độ tiến bộ sửa lỗi sai, chuỗi học thật cá nhân/nhóm và ELO môn/khối; không xếp hạng theo giờ dậy sớm.

### Nguồn kiếm tiền & Trần chống cày ảo

| Hoạt động thực tế | Thưởng dự kiến | Trần chống cày ảo |
| --- | --- | --- |
| Hoàn thành Làm nóng lịch học / Báo thức sáng (đúng câu) | `+30 Xu Cafe` + `+1 Vé Thử Thách` (+EXP) | Báo thức sáng max **1 lần/ngày**; làm nóng lịch học theo slot hợp lệ |
| Hoàn thành phiên Học ngắt quãng (`25p` + qua kiểm tra `Linh Bạn Học`) | `+20 Xu Cafe` | Tối đa **4 phiên/ngày** (80 Xu) |
| Hoàn thành phiên Học chuyên sâu (`>= 50p` + đề chốt phiên) | `+45 Xu Cafe` + `+1 Vé Thử Thách` | Tối đa **2 phiên/ngày** |
| Hoàn thành Bộ đề chuyển Luyện đề (không dính khoanh lụi) | `+20–35 Xu Cafe` + cập nhật Delta năng lực | Theo quota ngày hợp lệ |
| Chiến thắng Boss Raid (Solo hoặc Co-op) / PvP ELO | `+40–70 Xu` (Boss) / `+25 Xu` (thắng PvP) | Theo `Vé Thử Thách` & max **5 trận thưởng/ngày** |
| Cột mốc chuỗi học thật (7 / 14 / 30 ngày) | `+100 / +220 / +500 Xu Cafe` | 1 lần mỗi cột mốc |

### Bộ vật phẩm tiêu hao lõi & Nhạc Jukebox (mua bằng `Xu Cafe`)

| Mã vật phẩm | Tên hiển thị | Giá gợi ý | Phạm vi / Slot | Tác dụng cụ thể | Giới hạn chống lạm phát |
| --- | --- | --- | --- | --- | --- |
| `streak_shield` | **Khiên Chuỗi / Khiên Giữ Lửa** | `45–150 Xu` *(đồng bộ `STREAK_SHIELD_COST_COINS = 45` trên Shop Solo)* | Chuỗi / Báo thức · Slot `Bảo vệ` | Tự kích hoạt cứu chuỗi 1 ngày nếu lỡ chuông, hết 15p tự tắt hoặc `Bỏ lượt` sau 5 lần sai | Tối đa **2 lần/tuần** |
| `morning_ease_tea` | **Trà Sữa Tỉnh Táo** | `50 Xu` | Làm nóng · Slot `Hỗ trợ` | Mở gợi ý 1 bước sớm từ lần sai rõ thứ 2 + cấp **1 lượt đổi câu cùng môn** | Tối đa 1/phiên làm nóng |
| `hard_mode_espresso` | **Espresso Đậm** | `60 Xu` | Làm nóng · Slot `Thử thách` | Nâng +1 bậc độ khó câu làm nóng đổi **x2 EXP** + thưởng thêm `Xu Cafe` nếu đúng | Tối đa 1/phiên |
| `exp_croissant` | **Bánh Sừng Bò Năng Lượng** | `45 Xu` | Làm nóng · Slot `Thử thách` | **x1.5 EXP** khi hoàn thành làm nóng mà **không** tăng độ khó câu hỏi | Tối đa 1/phiên |
| `battle_cold_brew` | **Cold Brew Tốc Độ** | `55 Xu` | Boss Raid & PvP | **+3 giây** thời gian trả lời mỗi lượt | **1 đồ uống/trận/người** |
| `battle_matcha` | **Matcha Tập Trung** | `55 Xu` | Boss Raid & PvP | **+10% sát thương combo** trong trận | **1 đồ uống/trận/người** |
| `jukebox_music_30m` | **Thẻ Jukebox Nhạc 30p** | `30 Xu` | Quán Cafe (Jukebox) | Mở nhạc Lo-fi nội bộ hoặc **YouTube Official Player / IFrame** hợp lệ (`30p/60p/Cả phiên`); tự hạ âm (`ducking`) khi NPC Voice nói hoặc bật Mic nhóm | Chỉ phát khi mở app (không download/rip) |

### Khay đồ làm nóng (2 slot) & chạy Offline
- Gắn sẵn tối đa **2 slot** (`1 Bảo vệ/Hỗ trợ` + `1 Thử thách/Nhân thưởng`) và lưu snapshot vào **SQLite local**; khi mất mạng vẫn chạy bình thường, có mạng lại đồng bộ qua `idempotency_key`.
- Không trừ thêm EXP/Xu khi trả lời sai, `uncertain`, `Bỏ lượt` hay hết `15 phút` chuông tự tắt. Đồ uống ở Đấu trường luôn hiển thị công khai trên HUD hai phía.

### Smart TKB, Lịch học tuần & To-do (3 nguồn nhập liệu)
1. **Hai loại block trên 1 dòng thời gian (00:00–23:59):** `subject_period` (tiết học gắn `subject_code`) và `personal_task` (tự học, làm đề, lịch cá nhân, lịch nhóm).
2. **3 nguồn nhập:** Quét ảnh TKB (Gemini Vision đọc giờ thật, không lưu ảnh), Dán nhanh text/chat lịch học, hoặc Mẫu khối 10/11/12.
3. **Lưu an toàn:** Sửa trực tiếp từng block và chọn *Hợp nhất thêm* hoặc *Chỉ thay ngày đang chọn*, không ghi đè mất lịch các ngày khác.

## 6. Tiêu chí nghiệm thu (Acceptance Criteria)

| ID | Khi | Phải xảy ra |
| --- | --- | --- |
| V2-AC01 | Chuông hẹn giờ học / báo thức thử thách reo và bấm `Mở câu hỏi` | Màn chuông không có Hoãn hay `Dừng khẩn cấp` miễn phí (tự tắt sau 15 phút nếu không mở); bấm `Mở câu hỏi` tắt âm ngay và bật **duy nhất 1 Popup 1 câu tối giản** (`Bỏ lượt` chỉ mở từ lần sai rõ thứ 5) |
| V2-AC02 | Bấm tab `Quán Cafe` (hoặc xong làm nóng cá nhân/nhóm) | Mở cảnh **Godot 4.3** (`game_godot/`) xoay ngang sáng sủa; xoay dọc lại mượt mà khi thoát; không mất đồng hồ đang chạy |
| V2-AC03 | Vào quán gặp **Minh Barista** → chọn Solo / Nhóm / Ghép bàn mở | Phân luồng rõ, ghép bàn dễ dàng; khi đếm giờ tập trung, UI nhiễu/chat tự rút lui; order nước trừ đúng `Xu Cafe` idempotent trên server |
| V2-AC04 | Học ngắt quãng (`25p`/tùy chỉnh) hoặc Chuyên sâu | Hết nhịp/phiên, **Linh Bạn Học** tới kiểm tra đúng môn/lớp; không thể bấm `Đóng` lách kiểm tra; trả lời xong mới cộng Xu/phiên hợp lệ |
| V2-AC05 | Chạm/gọi 1 trong 10+ NPC chuyên môn (khi học hoặc di chuyển) | Phát **giọng nói TTS/Voice thật** đồng bộ **Vietsub** tiếng Việt (không chồng blip đè giọng hay dội kép trên Android), rơi về text/TTS local an toàn khi offline/quá quota, mic học sinh vẫn tắt mặc định |
| V2-AC06 | Mua đồ bằng `Xu Cafe` hoặc mang đồ uống vào Đấu trường | Giao dịch idempotent, khóa IAP tiền thật; kiểm tra trần tuần (`Khiên Chuỗi` max 2/tuần) và giới hạn cứng **1 đồ uống/trận/người** công khai trên HUD |
| V2-AC07 | Mở Luyện đề với lịch sử học/NPC & lỗi sai/ưu điểm | Tự động chuẩn bị **Bộ đề chuyển** theo ~17k VNHSGE + lỗi sai/ưu điểm cá nhân, có đồng hồ chuẩn QĐ 764, chống khoanh lụi `< 2,5s` và báo cáo Delta tiến bộ sau nộp bài |
