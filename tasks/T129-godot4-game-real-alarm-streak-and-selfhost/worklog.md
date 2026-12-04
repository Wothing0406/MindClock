# Nhật ký làm việc — T129

## 04/12/2026 — Khởi tạo & Phân tích nguyên nhân gốc rễ từ 8 ảnh kiểm thử điện thoại

- **Tái hiện & Xác định nguyên nhân gốc (`Root-Cause Analysis`):**
  1. `MorningQuestionPopupModal` (`morning_question_popup_dialog.dart:253,270`) chỉ có 1 ô nhập đáp án và truyền `reasoningText: ''`; khi tunnel `api.ieltsoasis.site` trả `530`, `PersonalApiClient._decodeResponse` (`personal_api_client.dart:437`) trích nguyên văn chuỗi tiếng Anh của Cloudflare làm `messageVi`, đẩy phiên sang `isOfflineLocal: true`. Nút `[Gửi]` chặn offline còn nút `[Kiểm tra đáp án]` (`personal_flow_view_model.dart:783`) bắt `cleanReasoning.isNotEmpty` -> gây deadlock 100%.
  2. `app/pubspec.yaml:22` đang để `uses-material-design: false`, làm trình đóng gói APK loại bỏ `MaterialIcons-Regular.otf`.
  3. `DailyReportSheet` (`daily_report_sheet.dart`) cộng `+1 ngày Streak` chỉ bằng thao tác bấm cộng/trừ việc hoàn thành, làm hỏng giá trị giữ chuỗi của báo thức sáng.
  4. `DayScheduleTimelineCard` mở sheet 6 trường rườm rà; `AlarmConfigScreen` bắt cuộn qua form dài (di chuyển, chuẩn bị, đệm, ngủ, preview AI).
  5. Người dùng xác nhận 3 hướng kiến trúc (`A1`: 1 Báo thức Chính giữ chuỗi + Báo thức Phụ 2s + Lịch tuần không Streak kèm Up ảnh/file TKB; `A2`: Game Cafe bằng Godot 4 thực thụ toàn màn hình giữ nguyên `assets/cafe_v2/`; `A3`: Sửa chấm bài 1 nút + đề THPT GDPT 2018 + đóng gói Self-Host cho laptop phụ).


## 04/12/2026 — Tích hợp `Godot-MCP`, Xuất bản Godot 4.3 WebGL2, Sửa Tràn Lề 320dp & Kiểm Chứng Ảnh Thật

- **Tích hợp `Godot-MCP v5.0.24` (`addons/godot_ai` + `addons/godot_omni`):**
  - Kiểm tra `addons/godot_ai/plugin.gd` yêu cầu cứng Godot `>= 4.1`; cấu hình portable Godot `4.3-stable` tại `.local-sdk/godot/`, tạo `.agents/plugins/godot-mcp/{plugin.json,mcp_config.json,skills/godot-mcp/SKILL.md}` và `game_godot/OPEN_EDITOR_GODOT4.bat`.
  - Chạy `scripts/build_godot_cafe.py`: sinh 19 `.tres` nhân vật, 3 `.tres` đồng hồ, 6 `.tres` FX + PackedScenes `.tscn`, pass `test_cafe_headless.gd` (`GODOT_HEADLESS_TEST_PASS coins=42 stage=2`), đóng gói WebGL2 (`threads=false`, `41.24 MB`) vào `app/android/app/src/main/assets/godot_cafe/` và mount `/godot-game/` trên FastAPI.
- **Kiểm chứng trực quan & Sửa lỗi Layout phát hiện qua ảnh và test `320dp/200%`:**
  - Chụp 4 ảnh OpenGL thực từ Godot 4.3 -> phát hiện nhãn `"Sân Đấu Boss"` hẹp 8px bên phải và `toast_panel` đè tiêu đề modal -> thu gọn margin thanh HUD trên, bật `clip_text` cho `lbl_stats`, tự ẩn `toast_panel` trong `_close_all_modals()` và chỉnh `anchor_bottom = 0.76` cho modal để nằm gọn trên `boss_hud` -> chụp lại 4 ảnh sạch 100%.
  - Chạy regression tests ở `320dp/200%` -> phát hiện `Row` chọn giờ trong `alarm_config_screen.dart` và bottom sheet `_showQuickSecondaryAlarmSheet` trong `today_screen.dart` tràn ngang -> đổi sang `Wrap` co giãn an toàn -> `flutter analyze --no-pub` **0 issues**, **44/44 tests PASS**, `pytest` **6/6 PASS**, `docker compose config` **OK**.
