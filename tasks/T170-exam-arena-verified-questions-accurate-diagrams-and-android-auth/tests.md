# Tests — T170

| AC | Test Case | File / Lệnh kiểm thử | Kết quả thực tế (2026-12-09) |
| --- | --- | --- | --- |
| AC1 | Đề 22 câu không lặp kịch bản, chặn bài tối ưu bồn trụ-nón thiếu dữ liệu `R`, tự đối chiếu `correctIndex` với kết luận lời giải | `.\services\api\.venv\Scripts\pytest.exe services/api/tests/test_t170_verified_exam_and_diagrams.py -q` | `4 passed` |
| AC2 | `diagramSpec` trích xuất đúng dữ liệu bài (`cylinder_cone` cho bồn trụ-nón, `space_oxyz` có tọa độ thật `M(1; 2; 3)`, `None` cho câu không hình; sửa cả dữ liệu cũ không mang `params`) | `pytest` (`test_t170_verified_exam_and_diagrams.py`) + `vitest` (`t170ExamArenaAndDiagrams.test.tsx`) + `flutter test` (`t170_android_auth_and_diagram_parity_test.dart`) | `Pass 100%` |
| AC3 | Chấm điểm Đúng/Sai giữ `null` cho câu bỏ trống (`0.0` điểm thay vì `0.25`), Trả lời ngắn `4` / `4,0` / `4.0` / `4 m`, lời giải tách dòng sạch không còn `.,Bước 2:`, KaTeX hiển thị `V_trụ` và `(1/3)πR²` | `pytest` (`test_t170_verified_exam_and_diagrams.py`) + `vitest` (`17 passed / 4 files`) | `Pass 100%` |
| AC4 | Phòng thi riêng toàn màn hình (`exam-arena-fullscreen`) ẩn sạch mảng setup chọn môn, có thanh áp lực đếm ngược, nhịp từng câu & thanh đốt giờ thật tiến tới mốc Xu, toàn bộ nhãn nút `<= 4` từ, `0` chữ kỹ thuật | `npm --prefix apps/ios-pwa test -- --run` & `npm --prefix apps/ios-pwa run build` | `17 passed`, `vite build` thành công |
| AC5 | Android tự dọn URL cũ `ieltsoasis.site`, fallback Firebase Auth chính thức, đồng bộ vẽ `cylinder_cone`, đóng gói `mindclock-android.apk` release | `flutter analyze --no-pub` + `flutter test` + `flutter build apk --release` | `0 issues`, `5/5 tests passed`, `dist/apk/mindclock-android.apk` (`86.7 MB`) |
