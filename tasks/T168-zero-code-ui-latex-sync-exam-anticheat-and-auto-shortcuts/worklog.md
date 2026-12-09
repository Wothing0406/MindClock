# Worklog T168

- **2026-12-09:**
  - Khởi tạo hồ sơ task `T168` và rà soát toàn diện App, Web, Godot, Core API và Web BFF API.
  - Xóa 100% tên ngôn ngữ lập trình, thẻ mã nguồn và chữ kỹ thuật khỏi giao diện học sinh (`HTML5`, `CSS`, `SQL`, `Python`, `C++`, `<table>`, `<tr>`, `<th>`, `border-collapse`, `O(n log n)`, `TLE`, `Anh Khoa IT`, `Mở URL`, `.apk`, và ô nhập địa chỉ máy chủ nội bộ).
  - Đồng bộ hóa bộ chuyển đổi & hiển thị công thức Toán · Lý · Hóa · Sinh giữa `MathFormulaText` (Flutter), `mathChemFormatter.ts` + KaTeX (Web), và `CafeStateModel.format_math_chem_vi` (Godot).
  - Xóa hoàn toàn ô bắt học sinh nhập lý do/công thức thủ công khi làm nhanh trên cả Web và App Android; thay bằng cơ chế **Phòng thi chuẩn tự động** (khóa đọc đề đầu câu, chặn sao chép đề, đếm rời phòng thi tự động, đồng hồ đếm ngược tự nộp bài).
  - Xây dựng bộ khởi tạo tự động tất cả phím tắt (`shortcut_bundle_service.py`, `shortcutCatalog.ts`, `ShortcutHubCard.tsx`) cung cấp tệp `.shortcut` nhị phân tải trực tiếp, nguồn lịch chuông `webcal://` tự động, `shortcuts` trong `manifest.webmanifest`, điều hướng `?action=` và lưới phím tắt mở nhanh trên Android.
  - Chạy pass toàn bộ `pytest` (`6/6` ios_web_api + `15/15` core API), `vitest` (`8/8`), `vite build`, `flutter analyze` (`0 issues`), `flutter test` (`9/9`), và `build_godot_cafe.py` (`GODOT_HEADLESS_TEST_PASS`).
