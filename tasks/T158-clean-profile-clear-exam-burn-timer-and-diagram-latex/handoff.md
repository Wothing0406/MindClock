# Bàn giao nhiệm vụ — T158

- **Trạng thái cuối:** `done`
- **Các thay đổi chính:**
  1. **Thu gọn Hồ sơ (`app/lib/ui/features/guest_shell/views/me_guest_screen.dart`):** Gom 4 hộp thống kê dọc khổng lồ thành 1 thanh chỉ số ngang 4 cột gọn sạch (`Đã làm`, `Đúng`, `Giờ học`, `Đã sửa`; tự xuống lưới 2×2 ở `320dp @ 200%`), xóa nhãn `"Phút tập trung MindClock"` và dòng môn học lặp thừa, ẩn khối chuyên đề rỗng `0/0` và thu gọn dòng chuyên đề.
  2. **Chuẩn hóa LaTeX Hình vẽ, Số, Tọa độ & Ký hiệu (`math_formula_text.dart`, `question_diagram_card.dart`, `diagnostic_question_bank.dart`, `apps/ios-pwa/src/lib/mathChemFormatter.ts`, `apps/ios-pwa/src/components/QuestionDiagramCard.tsx`, `game_godot/scripts/cafe_state.gd`):** Chuyển toàn bộ nhãn hình vẽ sang lớp phủ KaTeX `Math.tex`, thêm hình chóp không gian `space_pyramid` + trích xuất chip tọa độ/vectơ thật từ đề; tự động chuẩn hóa phân số phương án (`-3/5`), số khoa học (`3·10^8`), tọa độ điểm (`M(1; 2; 3)`), phương trình vectơ (`u = (1; -2; 2)`), ký hiệu hình học (`△ABC`, `SA ⊥ (ABCD)`, `d ∥ (P)`, `∠ABC`, `60°`, `|v|`) và chữ cái Hy Lạp độc lập (`Δ`, `π`, `Ω`, `α`...).
  3. **Tinh gọn Luyện Đề + Đếm Giờ Đốt Giờ Học Thật & Dọn sạch Cache cũ (`diagnostic_practice_sheet.dart`, `game_godot/scripts/cafe_main_controller.gd`, `apps/ios-pwa/public/sw.js`, `apps/ios-pwa/nginx.conf`, `apps/ios-pwa/src/components/CafeGameScreen.tsx`):** Xóa các banner chữ dài và dòng chuyên đề lặp đôi trước đề, tách huy hiệu tròn `A/B/C/D` khỏi công thức KaTeX, ẩn `chat_bar` khi mở đề trong Godot Cafe, gắn đồng hồ đếm giây sống chống AFK (`<= 180s`/câu, yêu cầu `answered > 0`) cộng trực tiếp vào `focusMinutes`; làm sạch `71/71` bản ghi `generated_questions` cũ trong PostgreSQL (`remaining_dirty = 0`) và nâng `sw.js` lên `mindclock-ios-shell-v3` (network-first cho `/godot-cafe/`).
- **Bằng chứng kiểm thử & đóng gói (`2026-12-08`, Windows 11):**
  - `flutter analyze --no-pub`: `No issues found!`.
  - `flutter test --no-pub`: `192/192 passed` (`app/test/t158_clean_profile_exam_timer_and_diagram_latex_test.dart` + toàn bộ suite).
  - `python scripts/build_godot_cafe.py`: `GODOT_HEADLESS_TEST_PASS` + WebGL2 `43.39 MB`.
  - `apps/ios-pwa` (`npm test -- --run` + `npm run build` + Docker redeploy): `5/5 passed`, live `https://mindclock.ieltsoasis.site` & `/godot-cafe/index.html?v=t158` `200 OK` (`sw.js` `v3`).
  - Release APK: `dist/apk/mindclock-release.apk` (`91,251,550` bytes / `87.02 MB`, SHA256 `93226D1209C7FBC9B58FC951D5875F023D30530B9F08C70E7F42BC93D1DF3D0F`).
- **Rủi ro còn lại:** Chưa có; cần cài lại bản APK mới (`SHA256: 93226D12...`) trên điện thoại Android hoặc tải lại trang `https://mindclock.ieltsoasis.site` để nhận ServiceWorker `v3`.
- **Git / GitHub sync:** Đã commit và push lên `origin/main` (commit `00d7735`, nhánh `main`).
- **Điểm tiếp tục chính xác:** Cài APK mới lên thiết bị thật để kiểm tra trực quan trải nghiệm một tay hoặc chuyển sang tính năng tiếp theo theo yêu cầu người dùng.
