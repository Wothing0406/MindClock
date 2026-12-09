# Tests — T171

| AC | Test Case | File kiểm thử | Kết quả |
| --- | --- | --- | --- |
| AC1 | Web mở Phòng làm đề qua `createPortal(document.body)` ngay khi bấm Tạo đề; Android tách màn Cấu hình đề → bấm `Tạo đề ngay` vào `Scaffold` Phòng thi riêng toàn màn hình | `apps/ios-pwa/src/__tests__/t170ExamArenaAndDiagrams.test.tsx` & `app/test/t170_android_auth_and_diagram_parity_test.dart` | **PASS** (`17/17` Vitest, `9/9` Flutter widget tests) |
| AC2 | Hình tự sinh chuẩn LaTeX (`.katex` / `Math.tex`) khớp phương trình hàm phân thức, đa thức, hình chóp `SA ⊥`, trụ-nón, mặt cầu `Oxyz`, biểu đồ số liệu | `services/api/tests/test_t170_verified_exam_and_diagrams.py`, `vitest`, `flutter test` | **PASS** (`5/5` Pytest, `17/17` Vitest, `9/9` Flutter tests) |
| AC3 | Nhãn nút `<= 4` từ, 0 từ kỹ thuật, build production Web & APK Android sạch, VPS loopback `200` | `vitest`, `vite build`, `flutter analyze`, `flutter build apk --release`, VPS health | **PASS** (`vite build` 0 errors, `flutter analyze` 0 issues, `app-release.apk` 86.9MB, VPS `LOCAL_PWA/BFF/API/APK=200`) |
