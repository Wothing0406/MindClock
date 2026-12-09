# Worklog — T171

- **2026-12-09:** Phân tích 2 điểm người dùng yêu cầu hoàn thiện trên cả Web và App:
  1. Trên Web, `.exam-arena-fullscreen` nằm bên trong thẻ cha có animation `transform` (`.modal-sheet` / `.mc-enter`) khiến `position: fixed` không thoát ra toàn màn hình trình duyệt và chưa mở phòng ngay khoảnh khắc bấm `Tạo đề`; trên Android, `showDiagnosticPracticeSheet` mở bottom sheet `0.94` vẫn để nguyên dãy chip 10 môn và cấu hình số câu phía trên đề.
  2. Trên hình vẽ của Web (SVG `<text>`) và Android (`QuestionDiagramCard` chưa nhận `diagramParams`), các ký hiệu chưa render đồng bộ bằng LaTeX và một số hình (hàm phân thức có tiệm cận, hình chóp $SA \perp$ đáy, mặt cầu $Oxyz$) chưa tự biến đổi hình học theo đúng phương trình/giả thiết của đề.
- **2026-12-09 (Triển khai & Kiểm thử):**
  - Mở rộng regex trích xuất hàm phân thức để bắt được cả cú pháp LaTeX `\frac{ax+b}{cx+d}` lẫn `(ax+b)/(cx+d)` trên cả Backend Python, Web TypeScript và Flutter Dart.
  - Khắc phục bản sao trùng hàm `_buildDedicatedArenaHeader` / `_buildDedicatedArenaBottomBar` trong `diagnostic_practice_sheet.dart`; `flutter analyze --no-pub` báo `No issues found!`.
  - Toàn bộ kiểm thử tự động đạt 100%: Backend `5 passed`, Web `4 files / 17 tests passed` + `vite build` sạch, Flutter `9 tests passed`.
