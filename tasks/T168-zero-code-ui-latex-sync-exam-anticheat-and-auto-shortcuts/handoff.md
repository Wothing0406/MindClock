# Handoff T168

- **Trạng thái:** `done`
- **Ngày & Môi trường xác minh:** `2026-12-09` trên Windows dev + VPS Ubuntu 24.04 (`100.127.204.9` phục vụ `https://mindclock.online`, 6 container `healthy`).
- **Thay đổi chính:**
  1. **Xóa 100% ngôn ngữ lập trình & nhãn kỹ thuật trên UI (App + Web + Game + API):** Loại bỏ toàn bộ tên ngôn ngữ lập trình, thẻ mã nguồn và cú pháp kỹ thuật (`HTML5`, `CSS3`, `SQL`, `Python`, `C++`, `<table>`, `<tr>`, `<th>`, `border-collapse`, `JOIN`, `Primary Key`, `O(n log n)`, `TLE`, `Anh Khoa IT`, `Mở URL`, `.apk`, và ô nhập URL máy chủ nội bộ trong Cài đặt học sinh).
  2. **Đồng bộ LaTeX Toán · Lý · Hóa · Sinh 3 nền tảng:** Chuẩn hóa đồng nhất `căn(...)`, `sqrt(...)`, `log2(...)`, `⌊log₂(N)⌋`, `floor(...)`, `lim(x→...)`, phân số đa thức `[...] / (...)`, chỉ số hóa học & ion trên `MathFormulaText` (Flutter), `mathChemFormatter.ts` + KaTeX (Web), và `CafeStateModel.format_math_chem_vi` (Godot); bọc `<MathText />` cho nhãn đáp án chấm đề và gợi ý đơn vị.
  3. **Chuẩn hóa Phòng thi chống gian lận tự động:** Xóa bỏ hoàn toàn ô bắt học sinh nhập lý do/công thức thủ công trên cả Web (`AiPracticeAndTutorScreen.tsx`) và App Android (`diagnostic_practice_sheet.dart`); thay bằng khóa đọc đề tự động đầu câu, chặn sao chép đề, tự động đếm rời màn hình và đồng hồ đếm ngược tự nộp bài.
  4. **Bộ khởi tạo tự động (`src`) & liên kết 1 chạm tới tất cả phím tắt:** Tạo `shortcut_bundle_service.py`, `shortcutCatalog.ts` và `ShortcutHubCard.tsx` tự sinh trọn bộ 5 phím tắt (`Đặt chuông báo thức`, `Mở câu hỏi sáng`, `Vào bàn đốt giờ`, `Vào phòng thi chuẩn`, `Mở nhóm giữ chuỗi`) kèm tệp `.shortcut` nhị phân cài trực tiếp, nguồn lịch chuông `webcal://` tự động (`/api/v1/shortcuts/alarms-feed.ics`), `shortcuts` trong `manifest.webmanifest`, xử lý `?action=` và lưới phím tắt mở nhanh trên Android.
- **Kết quả kiểm thử thực tế:**
  - `pytest services/ios_web_api/tests`: `6/6 PASS`
  - `pytest services/api/tests/test_t149_vnhsge_pipeline_and_npc_tts.py test_t151_clean_labels_diagrams_and_22q.py test_t134_real_gemini_json_unwrap_and_models.py`: `15/15 PASS`
  - `npx vitest run` & `npm run build` (`apps/ios-pwa`): `8/8 PASS`, build sạch
  - `flutter analyze --no-pub` & `flutter test test/t157_flutter_full_latex_test.dart test/t149_practice_transition_and_npc_tts_test.dart`: `0 issues`, `9/9 PASS`
  - `python scripts/build_godot_cafe.py`: `GODOT_HEADLESS_TEST_PASS`, xuất WebGL2 sạch
  - `flutter build apk --release`: `app-release.apk` (`90.874.806 bytes`) đã cập nhật lên VPS `/download/mindclock-android.apk`
  - VPS origin check: `sw.js` `v11`, `manifest.webmanifest` `5 shortcuts`, `exam_room.shortcut` `645 bytes`, `index.pck` `200 OK`, `mindclock-android.apk` `200 OK`
- **Nhánh & Đồng bộ GitHub:** Nhánh `main` (`origin/main`), commit SHA `6462014`.
- **Rủi ro & Điểm tiếp tục chính xác:** Nếu bổ sung chứng chỉ ký Apple Shortcut riêng trong tương lai, chỉ cần gắn khóa ký vào `generate_apple_shortcut_plist_bytes` trong `services/ios_web_api/app/services/shortcut_bundle_service.py` mà không cần sửa UI.
