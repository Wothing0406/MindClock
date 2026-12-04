# Nhật ký làm việc — T132

## 04/12/2026 — Khởi tạo & Triển khai Chặng 3 (`T132`) + Online-First & Cải thiện Lời thoại NPC

1. **Rà soát khung asset & lỗi hiển thị `TIENG_ANH`:**
   - Đo biên hoa văn của `dialogue-box-frame.png`, `menu-order-board-frame.png`, `order-card-frame.png`, `boss-hud-frame.png`, `stage-clear-frame.png`, `victory-banner-frame.png` để cấu hình `StyleBoxTexture` chuẩn biên.
   - Sửa `portal.js` + `portal.css` và `cafe_main_controller.gd` để đổi triệt để mã thô `TIENG_ANH`/`TOAN` sang nhãn tiếng Việt chuẩn (`Tiếng Anh`, `Toán`) và chống tràn dòng `.vietsub-box__line`.
2. **Chốt kiến trúc Online-First (chỉ Báo thức có offline backup):**
   - Nối `apiBaseUrl` (`https://api.ieltsoasis.site`), `authToken` và `userId` từ `PersonalFlowViewModel` xuống `GodotCafeFullscreenHost` ở cả chế độ dọc lẫn xoay ngang `16:9`.
   - Thêm cổng đăng nhập trực tuyến `cafe-online-auth-gate` trên `CafeHubScreen` khi chưa đăng nhập ở môi trường production, và khóa nhánh fallback câu hỏi ngoại tuyến trong `PersonalFlowViewModel.startSession` chỉ kích hoạt cho Báo thức Sáng (`_activeAlarmId != null`).
   - Gỡ bỏ hoàn toàn hàm `_seed_default_channel_peers` trong `cafe_state.gd` để không còn bot người chơi giả offline.
3. **Nâng cấp lời thoại 14 NPC & FSM sinh hoạt trong quán:**
   - Tạo `services/api/app/services/npc_dialogue_enhancer.py` phủ 14 giọng văn nhân vật + 26+ chuyên đề THPT GDPT 2018 & tâm lý học tập + bộ nhớ hội thoại nhiều lượt `recentTurns`.
   - Viết lại `npc_actor.gd` thành FSM đa điểm đi dạo, dừng làm việc, xoay mặt chào khi người chơi lại gần và bật bong bóng suy nghĩ trên đầu.
4. **Kiểm tra trực quan 2 vòng qua ảnh OpenGL thực tế:**
   - Vòng 1 chụp `t132_01..04.png` phát hiện 3 điểm cần tinh chỉnh thẩm mỹ: chữ trắng trên nền giấy kem `order-card-frame.png` hơi nhạt, chân dung NPC `0.50x` còn nhỏ, và bong bóng suy nghĩ `-118px` chạm nhẹ `NameTag`.
   - Vòng 2 nâng chân dung NPC lên `0.86x`, đổi màu chữ thực đơn sang nâu espresso `Color(0.18, 0.11, 0.06)`, nâng vị trí bong bóng lên `-138px`, xuất lại WebGL2 và chụp xác nhận cả 4 ảnh sắc nét, không đè chữ.
