# Bàn giao nhiệm vụ — T129

- **Trạng thái cuối:** `done`
- **Đã làm:**
  - Tích hợp `Godot-MCP v5.0.24` (`.agents/plugins/godot-mcp/`, `game_godot/addons/{godot_ai,godot_omni}`) + dự án Godot 4.3 `game_godot/` (19 nhân vật `.tres`, 3 đồng hồ `.tres`, 6 FX `.tres`, xuất WebGL2 `41.24 MB` nhúng qua `GodotCafePlatformView.kt` và `/godot-game/`).
  - Tách 1 Báo thức Sáng Chính + Báo thức phụ 2 giây, bỏ cày Streak ảo từ Daily Report, rút gọn Lịch tuần kèm `Up ảnh / Up file`, gom 1 nút `Nộp đáp án` chặn lỗi Cloudflare `530`, bật `uses-material-design: true` và đóng gói `deploy/selfhost/`.
  - Thực hiện phỏng vấn `/grill-me` 6 nhánh với người dùng để chốt nâng cấp sâu theo 3 chặng: **Chặng 1 (`T130` — Báo thức Kỷ luật thép `02:00` + chống vuốt tắt app `10s` + khóa cứng `Lớp 12` + Ví chung `Xu`/`Sao` tối đa 1 `Vé Phá Chuông`)** → **Chặng 2 (`T131` — Sảnh Lobby Godot 4 Chọn Nhân vật + Kênh Quán WebSocket + Bong bóng Chat + Kết bạn + Mic Bàn học)** → **Chặng 3 (`T132` — NPC AI khung asset thật + Vietsub + Giọng đọc TTS)**.
- **File/code/docs thay đổi:** `game_godot/*`, `.agents/plugins/godot-mcp/*`, `scripts/build_godot_cafe.py`, `deploy/selfhost/*`, `app/pubspec.yaml`, `app/lib/*`, `app/android/*`, `services/api/*`.
- **Test đã chạy:** `04/12/2026` (Windows 11): `python scripts/build_godot_cafe.py` (`GODOT_HEADLESS_TEST_PASS`), `docker compose config` (`OK`), `pytest` (`6 passed`), `flutter analyze --no-pub` (`0 issues`), `flutter test --no-pub` (`44 passed`), `check_docs_links.py` (`PASS`).
- **Test chưa chạy/giới hạn:** Xuất `dist/apk/mindclock-release.apk` và kiểm chứng máy vật lý cho luật Kỷ luật thép chuyển sang cổng kết thúc của `T130`.
- **Rủi ro còn lại:** Trên Windows cần tắt tiến trình giữ khóa thư mục `merged_native_libs` trước khi chạy `assembleRelease` ở cuối `T130`.
- **Điểm tiếp tục chính xác:** Triển khai `tasks/T130-iron-alarm-grade-lock-and-shared-wallet/plan.md` Bước 1–6.
- **Git:** Sẽ commit gộp sạch cùng `T130` sau khi hoàn thành Chặng 1.
- **Quyết định phải xin người phụ trách:** Không còn (đã chốt đủ 6/6 quyết định qua `/grill-me`).
