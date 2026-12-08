# MindClock v2/v3 GDD — Quán Cafe Pixel 2D (Godot 4.3) & Đấu Trường Boss / Solo ELO

**Vai trò:** tài liệu thiết kế game cho **Godot 4.3 2D** (`game_godot/`) tích hợp trong MindClock Android (`Flutter + Kotlin WebView/Native Bridge`). Thay thế hoàn toàn mô hình Đấu trường tu tiên/kiếm hiệp cũ và cập nhật đồng bộ từ giai đoạn nghiên cứu Unity ban đầu sang engine thực tế **Godot 4.3**. PRD tổng thể xem tại [Tái cấu trúc Cafe 2D & Popup](../01-product/14-tai-cau-truc-cafe-2d-va-popup-bao-thuc.md), chiến lược v3 xem tại [Tái thiết kế toàn diện THPT v3](../00-start/10-tai-thiet-ke-toan-dien-thpt-v3.md), quy tắc PvP gốc xem tại [PvP GDD gốc](01-pvp-gdd.md).

## 1. Thẩm mỹ sáng sủa & Bố cục Map 2D Pixel (Màn hình ngang, R3)

- **Thế giới sáng sủa, thân thiện (loại bỏ u tối & lobby phức tạp):** 2D Pixel Art màn hình ngang (`Y-Sort` theo trục Y) sử dụng bảng màu học tập sáng sủa và dịu mắt (*Bình minh trên trang vở* + gỗ ấm sáng, ánh đèn cửa sổ ban ngày/tối), tạo cảm giác bước vào quán cafe học bài quen thuộc của học sinh THPT GenZ.
- **Chuyển động map & 5 khu vực liền mạch:**
  1. **Cửa & Quầy Minh Barista:** Điểm xuất hiện đầu tiên; **Minh Barista** hỏi rõ *Học một mình* hay *Học nhóm / Đã có bàn chưa* để mở bàn solo hoặc ghép phòng mở (`#MC-XXXX`) dễ dàng; kèm quầy Order nước, Decor bàn Solo, `Khiên Chuỗi` và máy **Jukebox**.
  2. **Khu Bàn Solo (Yên tĩnh):** Bàn 1 chỗ ngồi cạnh cửa sổ cho phiên Ngắt quãng/Chuyên sâu; hiển thị đồng hồ bàn, ly nước đã order và các vật phẩm Decor đang trang bị (`_solo_decor_group`).
  3. **Khu Bàn Nhóm / Ghép Mở:** Bàn 2–4 chỗ có bảng môn học, trạng thái khóa/mở, danh sách thành viên thật (không tự chèn bot khi đang ở Solo) và trạng thái Mic (tắt mặc định).
  4. **Góc Chuyên Môn:** Khu đứng của **10+ NPC bộ môn THPT & ĐGNL** với chuyển động `idle/walk/talk` sống động; học sinh di chuyển tới hỏi hoặc bấm nút gọi thẳng NPC tới bàn trong lúc học/di chuyển.
  5. **Cổng Đấu Trường (Khôi Chuyển Sinh & Bảo Thách Thức):** Lối vào **Boss Co-op / Solo** và **PvP ELO** hậu phiên học (tuyệt đối không dùng motif tu tiên).

## 2. HUD, Điều khiển & Chống xao nhãng chủ động (*Active Anti-Distraction*, R3)

- **Góc trái dưới:** **Floating Dynamic Joystick** mượt (nhận chạm/kéo linh hoạt ở góc trái dưới, hỗ trợ WASD/phím mũi tên khi chạy desktop/test) + nút tương tác ngữ cảnh khi đứng cạnh bàn hoặc NPC.
- **Góc phải dưới:** Hàng nút nhanh gồm **Bảng Emoji** (vẫy tay, cố lên, tập trung, buồn ngủ...), nút **Gọi NPC chuyên môn**, nút **Mic thoại nhóm** (luôn **TẮT mặc định**, chỉ bật khi user chủ động chạm và có quyền `RECORD_AUDIO`).
- **Thanh trên cùng / Thẻ Trạng Thái gọn:** Đồng hồ phiên học realtime neo theo `wall-clock` (`MM:SS`, trạng thái `Ngắt quãng` / `Chuyên sâu`), số dư `Xu Cafe` + `Vé Thử Thách` + Chuỗi ngày, nút **Tạm dừng / Nghỉ 5p / Kết thúc**.
- **Góc trái trên:** Pill mã phòng (`Phòng #02`), khung **Chat chữ realtime** thu gọn được và nút **Cài đặt đồ họa / FPS**.
- **Rút lui yếu tố nhiễu khi đếm giờ học:** Ngay khi học sinh bắt đầu đếm giờ phiên tập trung (`burn_clock`), `focus_room_panel`, khung chat tự do và các badge thừa tự động thu ẩn để bảo vệ sự tập trung.
- **Nhịp kiểm tra học thật:**
  - *Ngắt quãng (`25p` hoặc tùy chỉnh):* Khi vào quãng nghỉ hoặc bấm `Nghỉ 5p`/`Tạm dừng`, **Linh Bạn Học** tới bàn hỏi nhanh kiến thức/công thức/cách vận hành môn đang học (chặn nút `Đóng` lách kiểm tra).
  - *Chuyên sâu:* Sau khi hoàn thành phần việc/mục tiêu, **Linh Bạn Học** kiểm tra 1 đề ngắn trước khi chốt phiên + thưởng.
- **Cài đặt đồ họa & FPS (đồng bộ tab `Tôi` ↔ Godot):**
  - Chất lượng: `Thấp` (giảm hiệu ứng hạt/ánh sáng) · `Trung bình` (mặc định) · `Cao` (đầy đủ ánh sáng quán và hiệu ứng skill).
  - Tốc độ khung hình: `30 FPS` (tiết kiệm pin) · `60 FPS` (mượt mà).
  - `Reduce Motion`: tắt rung camera (`trauma shake`) và hạt lấp lánh khi bật.

## 3. Hệ thống NPC Voice TTS thật + Vietsub (`cafe_state.gd` & `cafe_main_controller.gd`)

- **10+ NPC GenZ chuyên môn & 4 NPC điều phối:** `Minh Barista`, `Linh Bạn Học`, `Khôi Chuyển Sinh`, `Bảo Thách Thức` cùng `Thầy Kiên` (Toán), `Ông Hòa Hoài Cổ` (Ngữ văn), `Ms. Vy` (Tiếng Anh), `Anh Hải` (Vật lí), `Chị Trang` (Hóa học), `Anh Nam` (Sinh học), `Bác Minh` (Lịch sử), `Cô Hà` (Địa lí), `Anh Khoa IT` (Tin học), `Coach An` (ĐGNL).
- **Kỹ thuật phát Audio & Vietsub đồng bộ (không dội 2 tiếng, không lỗi offset):**
  - Mỗi phản hồi từ `/v1/cafe/npc/ask` hoặc `/v1/cafe/npc/ask-guest` (khi `includeAudio: true`) trả về `audioWavBase64`, `ttsVoice`, `ttsStatus` và `vietsubSegments[]`.
  - **Loại trừ phát kép (Mutual Exclusion):** Trên Web/Desktop không có native bridge (`not has_native_http_bridge()`), Godot giải mã `audioWavBase64` qua `parse_wav_bytes_to_stream()` (duyệt chuẩn từng RIFF subchunk `"fmt "` và `"data"`, **không** hardcode offset `44` byte) để phát trên `_npc_tts_player: AudioStreamPlayer`. Trên Android APK (`has_native_http_bridge()`), Godot ủy quyền hoàn toàn qua `emit_to_host("npcSpeakVi", ...)` để `StudySpeechBridgeHandler.kt` phát sạch, không phát trùng ở Godot và không phát tiếng blip đè lên giọng TTS.
  - **Fallback an toàn:** Khi offline, quá quota hoặc WAV vượt ngưỡng Android Binder IPC (`850 KB`), hệ thống tự chuyển sang TTS cục bộ (`speak`) hoặc hiển thị sạch `Vietsub` tiếng Việt.

## 4. Đấu trường hậu phiên — Boss Co-op & Solo ELO (R4, không tu tiên)

- **Cổng vào & Đồ uống trận đấu:**
  - Vào qua **Khôi Chuyển Sinh** sau khi hoàn thành phiên học hoặc trực tiếp qua **Bảo Thách Thức** trong quán (tiêu thụ `Vé Thử Thách`).
  - Mỗi người mang tối đa **1 đồ uống/trận** mua bằng `Xu Cafe` (`Cold Brew Tốc Độ` +3s trả lời mỗi lượt, hoặc `Matcha Tập Trung` +10% sát thương combo), hiển thị **công khai trên HUD** hai phía và server tính/clamp chỉ số 100%.
  - Mọi bất biến báo thức (`T148` — không có nút `Dừng khẩn cấp` miễn phí trên báo thức thử thách, tự tắt sau 15 phút) luôn ưu tiên cắt ngang phiên game sạch sẽ qua `pushAlarmInterrupt` khi chuông kêu.
- **Ghép trận công bằng (`Matchmaking`):**
  - Ghép cặp dựa trên **Rank ELO**, **Level tài khoản**, **Khối lớp (`10 / 11 / 12 / ĐGNL`)** và **cùng Môn thi đấu**. Hai bên nhận **cùng 1 bộ câu hỏi QĐ 764 + rubric** từ backend.
- **Cơ chế Boss Co-op (2–4 người) & Boss Solo:**
  - **Loạt câu hỏi chuẩn THPT:** Boss tung hàng loạt câu hỏi theo mức độ và chủ đề môn học (`live_boss_raid_stage.gd`, prefetch 10 câu chống trùng).
  - **Co-op đồng đội & Combo Skill:** Mỗi thành viên chọn câu phù hợp trong lượt để giải; khi **cả đội / các thành viên cùng trả lời đúng**, trừ lượng HP lớn của Boss theo tổng độ khó và kích hoạt **Combo Skill Tổ Đội** (`2.0x` sát thương + hồi HP/tạo khiên). Nếu sai hoặc đứng trong **Vòng Đỏ AoE** đến `100%`, Boss phản đòn trừ HP đội trong trận và gãy chuỗi Combo (`= 0`), **không** trừ EXP học tập.
- **Cơ chế Solo ELO / Đối kháng tốc độ:**
  - **4 trụ cột rõ ràng:** (1) **Tốc độ trả lời** đúng càng nhanh sát thương cơ bản càng cao (`<= 18s` nổ `CRIT 1.5x`); (2) **Sát thương & Nạp nộ MP (`0..100`)** tung kỹ năng; (3) **Né chiêu / Khiên (`Lướt Né / Khiên Đỡ`)** trong cửa sổ cảnh báo phản đòn của đối thủ/Boss; (4) **Khóa tấn công / Phá chiêu** khi giải đúng câu phản xạ nhanh cắt nhịp tung skill của đối phương.
  - Chế độ **Ranked ELO** chỉ mở khi đạt đủ test cân bằng, kiểm chứng 2–4 thiết bị Android thật và chống rematch spam cùng cặp.
- **Bảng xếp hạng minh bạch, Vai trò, Danh hiệu & Thông báo:**
  - **Bảng xếp hạng minh bạch:** Tách rõ theo **Khối + Môn**, hiển thị ELO, tỷ lệ trả lời chính xác, số lỗi sai đã vá (tuyệt đối không xếp hạng theo giờ dậy sớm).
  - **Phân công vai trò Tổ đội:** Gắn vai trò hiển thị rõ trên HUD phòng Co-op (`Trưởng nhóm`, `Chủ công tốc độ`, `Chốt câu khó`, `Giữ nhịp khiên`).
  - **6 Danh hiệu Học Bá:** *Tân Binh Quán Cafe*, *Thợ Săn Bình Minh*, *Chiến Thần Ngắt Quãng*, *Học Bá Chuyên Sâu*, *Cao Thủ Giải Đề*, *Huyền Thoại Học Bá*.
  - **Thông báo trận & tiến độ:** Thông báo rõ khi mở cổng Đấu trường hậu phiên, có bạn bè mời vào bàn/tổ đội `#MC-XXXX` hoặc `#RAID-XXXX`, lên bậc ELO mới và nhận danh hiệu mới.

## 5. Asset Pipeline Godot 4.3, Nhân vật Nam/Nữ & Âm thanh

- **Nhân vật chơi được & Tùy biến (`An Nhiên` / `Gia Huy`):**
  - `bodyType` (`female` — An Nhiên · `male` — Gia Huy) + `presetId` + `badgeId` đồng bộ từ tab `Tôi` vào Godot qua `initSession`, dùng `AnimatedSprite2D` + `SpriteFrames` (`idle`, `walk`, `sit`, `talk`, `cast`) và `Y-Sort`.
- **Bộ Asset `assets/cafe_v2/` & Headless Test:**
  - Chấm dứt hoàn toàn sử dụng bộ Tu tiên cũ trong `assets/game/`. Mọi sprite 16-bit, nhạc nền Lo-fi/Boss (`lofi_cafe_loop.wav`, `boss_focus_loop.wav`), nhạc hiệu 14 NPC (`audio/npc_chimes/`) và cấu hình nằm trong `app/assets/cafe_v2/` & `game_godot/`.
  - Kiểm chứng tự động qua `game_godot/tests/test_cafe_headless.gd` và script xuất WebGL2 `scripts/build_godot_cafe.py`.
