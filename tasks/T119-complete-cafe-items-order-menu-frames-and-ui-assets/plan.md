# Plan T119

1. [x] Kiểm kê toàn bộ asset thật vs placeholder trong `app/assets/cafe_v2/` & `assets/cafe_v2/` và lập hồ sơ `T119`.
2. [x] Sinh 4 sheet pixel-art 16-bit SNES gốc nền trắng `#FFFFFF` qua `image-generator`.
3. [x] Viết và chạy `scripts/slice_t119_cafe_assets.py` (flood-fill biên + lọc bụi `<=16px` + tách khe hở vòng nguyệt quế) xuất PNG RGBA sạch (`>= 31KB/file`) vào `app/assets/cafe_v2/{ui,items,badges}/` và `assets/cafe_v2/{ui,badges}/`.
4. [x] Khai báo `- assets/cafe_v2/ui/` trong `app/pubspec.yaml`; gắn Khung Menu Order (`menu-order-board-frame.png`), phân tab danh mục + mở rộng `SHOP_ITEMS` lên 18 món trên Web (`index.html`, `portal.css`, `portal.js`) + cache-buster `?v=t119` cho badges & static assets.
5. [x] Cập nhật test (`test_t109_web_portal_and_auth_sync.py`, `t105_lobby_roster_cafe_assets_and_combat_fx_test.dart`), chạy `pytest`, `flutter analyze --no-pub`, `flutter test --no-pub`, rebuild Docker & verify 27 live HTTPS URLs trên `https://api.ieltsoasis.site`.
6. [x] Cập nhật `docs/00-start/01-hien-trang.md`, kiểm tra `check_docs_links.py` & `check_task_records.py`, stage đúng file `T119`, commit, push `origin/main` và ghi SHA vào `handoff.md`.
