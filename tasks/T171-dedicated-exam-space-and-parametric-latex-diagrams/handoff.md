# Handoff — T171

- **Trạng thái:** `done`
- **Git Commit & Nhánh:** `2c9e497` trên `origin/main`
- **Ngày & Môi trường xác minh:** 2026-12-09 · Windows local + VPS Linux `quang@100.127.204.9` (`https://mindclock.online`)
- **Các thay đổi chính:**
  1. **Không gian Phòng thi riêng ngay khi bấm Tạo đề (Web + Android):**
     - **Web (`apps/ios-pwa/src/components/AiPracticeAndTutorScreen.tsx`, `apps/ios-pwa/src/styles.css`):** Dùng `createPortal(..., document.body)` (`100vw × 100dvh`, `z-index: 160`) kết hợp `inExamRoom = true` kích hoạt ngay khi bấm `Tạo đề ngay` / `Bắt đầu làm đề`, thoát hoàn toàn khỏi khung `.modal-sheet` có `transform`, bao phủ xuyên suốt từ lúc nạp đề, làm bài áp lực & đốt giờ thật đến bảng chữa đề cho tới khi bấm `Rời phòng`.
     - **Android (`app/lib/ui/features/guest_shell/views/diagnostic_practice_sheet.dart`, `app_settings_screen.dart`):** Tách `_AndroidExamSetupSheet` (`Cấu hình bộ đề`: chọn môn, quy mô `6 / 12 / 22 / 28 câu`, chế độ → `Tạo đề ngay`) khỏi trang `MaterialPageRoute(fullscreenDialog: true)` Phòng làm đề riêng (`inDedicatedExamRoom: true`), ẩn toàn bộ chip cấu hình phía trên đề, hiển thị thanh HUD tối màu Áp lực & Đốt giờ thật, `Bảng câu`, `Nộp bài`, `Rời phòng` và thanh điều hướng đáy `Câu trước` | `Đánh dấu` | `Câu tiếp`.
  2. **Hình vẽ tự sinh chuẩn LaTeX khớp 1-1 giả thiết & phương trình đề bài (Backend + Web + Android):**
     - **Backend (`services/api/app/services/question_generator.py`):** Mở rộng `infer_question_diagram_spec` trích xuất nhãn chuẩn TeX (`*Tex`), hàm phân thức $y = \frac{ax+b}{cx+d}$ (cả cú pháp `\frac` lẫn `/`) kèm hai tiệm cận đứng/ngang, đa thức bậc 2/3, chân đường cao hình chóp (`SA ⊥` vs `SO ⊥`), bán kính mặt cầu `Oxyz`, dao động điều hòa và biểu đồ số liệu; đảm bảo tương thích Python 3.11 trên container production.
     - **Web (`apps/ios-pwa/src/components/QuestionDiagramCard.tsx`) & Android (`app/lib/domain/services/diagnostic_question_bank.dart`, `app/lib/ui/core/widgets/question_diagram_card.dart`):** Dựng hình vector tham số động kết hợp lớp nhãn KaTeX `<MathText />` (Web) và `Math.tex` (Android) định vị chính xác cho cả 7 nhóm hình.
- **Kết quả kiểm thử & Triển khai:**
  - Backend: `pytest services/api/tests/test_t170_verified_exam_and_diagrams.py -q` → `5 passed`.
  - Web: `npm --prefix apps/ios-pwa test -- --run` → `4 test files, 17 passed`; `npm --prefix apps/ios-pwa run build` → `0 errors`.
  - Android: `flutter analyze --no-pub` → `No issues found!`; `flutter test` (`t170`, `t151`, `t158`) → `9 passed`; `flutter build apk --release` → `dist/apk/mindclock-android.apk` (86.9 MB).
  - Production VPS (`https://mindclock.online`): `docker compose --profile tunnel up -d --build` thành công, toàn bộ container `healthy`, loopback `LOCAL_PWA=200 LOCAL_BFF=200 LOCAL_API=200 LOCAL_APK=200`.
- **Rủi ro & Lưu ý:** Không có rủi ro mở; nếu người dùng bật Cloudflare Bot Fight Mode cho `/v1/*` trên Cloudflare Dashboard thì cần giữ WAF Skip Rule cho `/v1/*` và `/api/*` để Android app kết nối trực tiếp không bị chặn.
- **Điểm tiếp tục chính xác:** Sẵn sàng cho trải nghiệm người dùng thật trên `https://mindclock.online` và bản cài `https://mindclock.online/download/mindclock-android.apk`.
