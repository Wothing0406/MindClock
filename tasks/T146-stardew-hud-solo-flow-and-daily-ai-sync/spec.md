# Đặc tả nhiệm vụ T146

## Vấn đề và kết quả mong muốn

1. **Bảng chọn Solo không tự đóng & thiếu kỷ luật nhẹ lúc nghỉ/tạm dừng:** Hiện tại khi bấm chạy đồng hồ ở `PHÒNG SOLO 1 MÌNH`, bảng thiết lập vẫn nằm che màn hình; khi bấm `Nghỉ 5p` hoặc `Tạm dừng`, đồng hồ chỉ nhảy số mà không có NPC tương tác. Sau `T146`, bấm bắt đầu đếm giờ sẽ **tự ẩn ngay** bảng chọn để chừa lại mặt bàn/đồng hồ gọn trên màn hình; khi bấm `Nghỉ 5p` hoặc `Tạm dừng`, NPC Cố vấn tự đi lại gần bàn nói chuyện và mở nhanh **1 câu kiểm tra** — làm đúng qua lượt vui vẻ, chưa đạt/bỏ qua có lựa chọn **mời trà bánh bằng Xu Cafe trong game (`-5 Xu`)** hoặc để NPC **làm phiền nhẹ quanh bàn** cho tới khi làm lại đúng hoặc quay lại phiên học (không trừ EXP/Chuỗi, không thu tiền thật theo `AGENTS.md §3`).
2. **Thanh đỉnh choán chỗ & giao diện chưa tối ưu góc nhìn:** Thanh `top_nav_bar` cũ kéo dài hết chiều ngang che khuất nền quán. Chuyển sang bố cục ngoại vi kiểu **Stardew Valley**: góc trái trên chỉ giữ pill `Phòng #02 (2/24)` gọn; góc phải trên đặt **Thẻ Trạng Thái Stardew** (Khối/Môn + `!` nhiệm vụ/đổi đề, Đồng hồ đếm ngược + nút Tạm dừng/Cài đặt, ví `Xu Cafe` + Chuỗi); mép đáy giữa đặt **Hotbar 1 chạm** gọn nhẹ (`Sảnh`, `Solo`, `Nhóm`, `Boss`, `Quầy Nước`).
3. **Tư thế ngồi ghế bị lệch & chồng nhãn tên lên đồng hồ/ly nước + NPC còn tĩnh:** Đưa đồng hồ bàn & ly nước sang 2 góc trái/phải mặt bàn (`-66, -42` và `+66, -40`), căn tọa độ ngồi của nhân vật khớp mặt ghế (`Vector2(640, 342)`), dịch `NameTag` xuống dưới chân khi đang ngồi để không đè lên đồng hồ/ly nước; giữ NPC đi tuần (`stroll`) và thực hiện động tác đọc/pha chế (`WORK_GESTURE`) tự nhiên hơn.
4. **Joystick cố định bất tiện trên màn hình cảm ứng:** Nâng cấp sang **Floating Joystick** — chạm bất kỳ điểm nào trong vùng điều khiển góc trái dưới đều nổi vòng tròn điều khiển ngay dưới ngón tay (hỗ trợ cả cảm ứng lẫn kéo chuột test web), tự thu gọn khi thả tay.
5. **Sinh câu hỏi còn cứng nhắc & gắn nhãn Bloom (`Nhận biết / Thông hiểu / Vận dụng`):** Bổ sung cơ chế **AI tự đồng bộ chương trình tuần học 1 lần/ngày** (cache theo ngày trên store để không gọi thừa); xóa bỏ toàn bộ nhãn phân loại khô cứng (`Mức: Nhận biết`, `Thông hiểu`, `Vận dụng`, `Vận dụng cao`) khỏi nhãn hiển thị và yêu cầu AI ngẫu nhiên hóa đa dạng độ khó/tình huống thực tế.
6. **Chiến lược giữ chân & Content Matrix:** Soạn chiến lược tạo hứng thú học tập cho học sinh THPT dựa trên cozy study game research và hoàn thành bảng `/content-matrix`.

## Phạm vi

- **Trong phạm vi:** Godot 4.3 (`cafe_main_controller.gd`, `player_controller.gd`, `npc_actor.gd`, `cafe_state.gd`, `test_cafe_headless.gd`), FastAPI (`subject_memory_service.py`, `question_generator.py`, `v1.py`, `pytest`), docs + content matrix.
- **Ngoài phạm vi:** Không thay đổi Android native alarm Kotlin hay cơ chế thanh toán tiền thật IAP.
- **Tài liệu chuẩn:** `AGENTS.md §3`, `docs/01-product/08-phong-hoc-ai-va-ban-be.md`, `docs/02-engineering/06-ai-va-cham-bai.md`.

## Yêu cầu kiểm chứng được

| ID | Điều kiện | Hành vi hệ thống phải làm | Bằng chứng/test |
| --- | --- | --- | --- |
| AC-01 | Bắt đầu chạy đồng hồ Solo (`25p` hoặc `45-90p`) | Tự ẩn `focus_room_panel`, hiện đồng hồ đếm trên Stardew HUD góc phải trên + bàn học | `TC-01` |
| AC-02 | Bấm `Nghỉ 5p` hoặc `Tạm dừng` | NPC tiến sát bàn học, thoại kiểm tra & mở câu hỏi 1 câu; nếu sai/skip cho phép trả `-5 Xu` hoặc kích hoạt trạng thái NPC làm phiền quanh bàn (0 trừ EXP) | `TC-02` |
| AC-03 | Giao diện quán ở chế độ bình thường | Ẩn thanh dài cũ, hiện Stardew Status Card góc phải trên + Room pill góc trái trên + Hotbar đáy gọn | `TC-03` |
| AC-04 | Học sinh ngồi bàn học Solo | Nhân vật ngồi khớp ghế, `NameTag` không đè lên đồng hồ/ly nước, NPC có tuần tra/thao tác sống động | `TC-04` |
| AC-05 | Chạm/kéo trong vùng trái dưới | `joy_base_pos` dời linh hoạt tới vị trí ngón tay và tính đúng vector `virtual_joy_vector` | `TC-05` |
| AC-06 | Gọi `sync_daily_curriculum_with_ai_if_needed` nhiều lần cùng ngày & sinh đề ngẫu nhiên | Chỉ gọi AI tối đa `1 lần/ngày/(lớp, môn)` theo cache ngày; `difficultyLabelVi` & prompt không chứa `Nhận biết / Thông hiểu / Vận dụng` | `TC-06` |

## Hợp đồng và trường hợp biên

- Khi offline hoặc không có Gemini key: `sync_daily_curriculum_with_ai_if_needed` rơi êm về `curriculum_pacing` / `_CURRICULUM_TOPICS` theo tuần thực tế mà không lỗi 500.
- Khi ví Xu Cafe về `0`: NPC làm phiền bằng bong bóng thoại nhắc nhẹ vui vẻ quanh bàn (`is_annoying_player = true`), học sinh vẫn bấm `Quay lại học` hoặc `Dừng khẩn cấp` thoát được ngay.
