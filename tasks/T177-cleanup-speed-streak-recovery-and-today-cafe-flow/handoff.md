# Handoff — T177

- **Trạng thái:** `done`
- **Ngày hoàn thành:** 2026-12-18
- **Môi trường đã kiểm chứng:** Local Windows (Python 3.13, Node/Vite 6, Flutter 3.x, Godot 4.3 headless) + Production VPS `quang@100.127.204.9` (`https://mindclock.online`).

## Tóm tắt thay đổi chính
1. **Dọn rác & Tăng tốc (`build_godot_cafe.py`, `nginx.conf`, `vite.config.ts`, `App.tsx`):**
   - Giải phóng **`1.958,7 MB`** trên repo local (APK debug cũ, bản sao `mindclock-release.apk`, `product/`, `test_demo_android/`, `mindclock_local.db`, `kenney_*.zip`, `.dart_tool/flutter_build/`, `build/test_cache/`).
   - Gộp 10 file test API lịch sử nhỏ lẻ vào `test_consolidated_ai_wallet_and_release.py` và dọn 3 file test prototype Flutter cũ.
   - Bật `gzip_static on` + sinh sẵn `.wasm.gz`/`.pck.gz` (giảm truyền mạng Godot từ `43.4 MB` xuống `~16.3 MB`), gắn `Cache-Control: public, max-age=31536000, immutable` cho `/assets/*`, tách `React.lazy()` + `manualChunks` (entry JS giảm từ `793.23 KB` xuống `225.39 KB`), và cô lập đồng hồ 1 giây khỏi cây UI cha.
2. **Chuỗi ngày cảm xúc & Cứu chuỗi 24h (`progression.py`, `routes/v1.py`, `StreakFlameBanner.tsx`, `mindclock_streak_badge.dart`):**
   - Bổ sung `streakState` (`cold_start` | `at_risk_today` | `lit_today` | `broken_recoverable`), `lostStreakDays`, `canRecoverWithShield`, `canRecoverWithQuest` và endpoint `POST /v1/streak/recover` (dùng 1 Khiên thật trong `UserWallet` hoặc 3 câu gỡ rối tối đa 1 lần/7 ngày).
   - Nâng cấp giao diện thẻ Chuỗi trên Web & Flutter với dải 7 ngày `T2..CN`, trạng thái than hồng nứt lửa khi vừa đứt chuỗi và nút cứu chuỗi `<= 4` từ.
3. **Trang chủ 3 bước + Ngày nhẹ 2 phút & Trật tự Quán Cafe (`TodayFocusRoadmapCard.tsx`, `TodayDashboardScreen.tsx`, `today_screen.dart`, `CafeGameScreen.tsx`, `cafe_main_controller.gd`):**
   - Đặt khối **Việc hôm nay (3 bước)** ngay đầu màn hình kèm nút **Hôm nay bận** (*Ngày nhẹ 2 phút*) và thu gọn Lịch tuần 7 ngày mặc định.
   - Quán Cafe tự vào thẳng sảnh khi đã có nhân vật và hiển thị thanh lộ trình 3 bước (`1. Chọn bàn` -> `2. Đốt ca 15p` -> `3. Chốt 3 câu · Xả hơi`).

## Rủi ro còn lại & Điểm tiếp tục chính xác
- **Rủi ro còn lại:** Trên VPS vẫn còn `~16 GB` Docker image của các dự án khác (`ielts_oasis_*`, `ichigate-*`) được giữ nguyên theo quy tắc an toàn không xóa chéo dự án; khi cần giải phóng thêm ổ đĩa có thể tự kiểm tra và dọn riêng trong cụm dự án đó.
- **Nhánh & Commit GitHub:** Nhánh `main`, commit code `8df93ff` đã push và xác minh trên `origin/main`.
- **Điểm tiếp tục chính xác:** Mở app/web kiểm tra trực tiếp cảm giác luồng 3 bước + thẻ Chuỗi trên điện thoại thật, và chọn các ô bài đăng trong `mindclock_content_matrix.md` để viết nội dung truyền thông.
