# Handoff T119

- **Trạng thái:** `done`
- **Tóm tắt thay đổi:**
  - Sinh và tách nền RGBA sạch **26 asset pixel-art mới** qua `scripts/slice_t119_cafe_assets.py`:
    - `app/assets/cafe_v2/ui/` (4 khung): `menu-order-board-frame.png`, `dialogue-box-frame.png`, `boss-hud-frame.png`, `order-card-frame.png` (kèm nâng cấp các frame placeholder trong `assets/cafe_v2/ui/{dialogue_runtime,runtime}/`).
    - `app/assets/cafe_v2/items/` (+16 món, tổng 32 món): 8 món Menu Order Quán (`ca-phe-sua-da`, `tra-dao-cam-sa`, `soda-viet-quat`, `banh-mi-cafe`, `tiramisu-cup`, `combo-morning-tray`, `order-receipt-ticket`, `barista-service-bell`) và 8 vật phẩm Đấu trường (`morning-alarm-clock`, `logic-quiz-card`, `cyan-defense-rune`, `mindcoin-double-stack`, `duel-challenge-ticket`, `hint-feather-quill`, `bronze-challenge-scroll`, `sunrise-elixir-cup`).
    - `app/assets/cafe_v2/badges/` (nâng cấp cả 6 huy hiệu từ `~320B` lên `43KB–57KB` RGBA): `tan_binh`, `tho_san_binh_minh`, `hoc_ba_chuyen_sau`, `chien_than_ngat_quang`, `cao_thu_giai_de`, `huyen_thoai_hoc_ba`.
  - Tích hợp Khung Menu Order & 18 món Shop có phân tab (`Tất cả`, `Menu Order Quán`, `Buff Đấu Trường`) vào Web (`index.html`, `portal.css`, `portal.js`) và khai báo `assets/cafe_v2/ui/` trong `app/pubspec.yaml`.
  - Bổ sung kiểm tra kích thước asset trong `test_t109_web_portal_and_auth_sync.py` và `t105_lobby_roster_cafe_assets_and_combat_fx_test.dart`.
- **Cách kiểm tra:**
  - `node --check services/api/app/web/portal.js`
  - `services/api/.venv/Scripts/python.exe -m pytest -q services/api/tests/test_t109_web_portal_and_auth_sync.py services/api/tests/test_t115_real_email_and_google_auth.py services/api/tests/test_t085_profile_showcase_and_weekly_leaderboard.py services/api/tests/test_t088_release_gates.py services/api/tests/test_cafe_npc_gemini.py` (`13 passed`)
  - `flutter analyze --no-pub` (`0 issues`) & `flutter test --no-pub test/t076_mvp_hub_and_backend_auth_test.dart test/t105_lobby_roster_cafe_assets_and_combat_fx_test.dart test/t108_cafe_friend_room_and_asset_cache_test.dart test/t112_profile_title_customization_test.dart test/t115_real_email_and_google_login_test.dart` (`15/15 PASS`)
  - Live `https://api.ieltsoasis.site` (27 URLs mới): `200 OK`, `> 2KB`.
- **Commit & Nhánh:** `a672543` (`a67254366ea4a425c62168b9b51d2c3862546c91`) trên nhánh `main` (`origin/main`).
- **Điểm tiếp tục chính xác:** Toàn bộ asset Item, Khung Menu Order, UI Frame và 6 Huy hiệu đã hoàn thiện trên live Web & repo Flutter; nếu tiếp tục mở rộng, có thể dùng pipeline tương tự để thay nốt 8 sprite nhân vật phụ chưa dùng ở Sảnh chính (`anh-nam-sinh`, `bac-minh-su`, `co-ha-dia`, `coach-an-dgnl`, `chi-trang-hoa`, `ms-vy-anh`, `khoi-chuyen-sinh`, `bao-thach-thuc`) trong một task riêng.
