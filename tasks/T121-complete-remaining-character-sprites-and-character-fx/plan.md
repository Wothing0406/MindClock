# Plan T121

1. [x] Chạy `forge_doctor.py --host-tools image_gen` và kiểm kê thiếu hụt: 8 nhân vật placeholder 1-frame và thiếu toàn bộ thư mục `app/assets/cafe_v2/fx/`.
2. [x] Sinh 8 sheet 4×4 (16 poses, nền trắng `#FFFFFF`) cho 8 nhân vật còn thiếu qua `image-generator`.
3. [x] Sinh 3 sheet 4×2 (24 frame hiệu ứng, nền đen `#000000`) cho 6 chuỗi FX nhân vật & chiến đấu qua `image-generator`.
4. [x] Viết & chạy `scripts/slice_t121_sprites_and_fx.py`: lọc bleed giữa ô lưới, tách nền `#FFFFFF` & un-premultiplied luminance alpha `#000000`, căn chân `112x112` RGBA, xuất 128 character PNGs (`>= 6.8KB`) + 24 FX PNGs (`>= 4.0KB`), kiểm tra preview `t121_preview.png`.
5. [x] Khai báo 6 thư mục `assets/cafe_v2/fx/*/` trong `app/pubspec.yaml`, cập nhật `CafePlayableRoster.mentorForSubject` + `fxFramePath`, tích hợp animation 16-frame + `playFxBurst` + 8 NPC môn học thật vào `portal.js` & `index.html`.
6. [x] Cập nhật test (`t105_lobby_roster_cafe_assets_and_combat_fx_test.dart`, `test_t109_web_portal_and_auth_sync.py`), chạy `pytest`, `flutter analyze`, `flutter test` (14 suite), rebuild Docker `api`, verify 66 live URLs trên `https://api.ieltsoasis.site`, cập nhật `docs/00-start/01-hien-trang.md`, commit & push `origin/main`.
