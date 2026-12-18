# Spec — T177

## Acceptance Criteria (AC)
- **AC1 (Dọn rác & Hiệu năng tải):**
  - Xóa các APK debug cũ, bản sao `dist/apk/mindclock-release.apk`, thư mục legacy `product/`, `test_demo_android/`, `mindclock_local.db`, `kenney_*.zip` và cache `.dill` cũ; gộp các file test lịch sử nhỏ lẻ trùng lặp mà vẫn bảo toàn 100% kiểm thử hợp đồng.
  - `scripts/build_godot_cafe.py` sinh sẵn `index.wasm.gz` & `index.pck.gz`; `apps/ios-pwa/nginx.conf` bật `gzip_static on`, thêm `application/octet-stream` vào `gzip_types` và đặt `Cache-Control: public, max-age=31536000, immutable` cho `/assets/*`.
  - `apps/ios-pwa` tách chunk bằng `React.lazy()` + `manualChunks` sao cho gói entry JS `< 350 KB`, và tách component đồng hồ 1 giây độc lập trên cả Web lẫn Flutter.
- **AC2 (Chuỗi ngày cảm xúc & Cứu chuỗi 24h):**
  - `build_streak_snapshot` trả thêm `streakState` (`lit_today` | `at_risk_today` | `broken_recoverable` | `cold_start`), `lostStreakDays`, `canRecoverWithShield`, `canRecoverWithQuest`.
  - `POST /v1/streak/recover` (và proxy `/api/v1/streak/recover`) cho phép khôi phục ngày hôm qua bằng 1 Khiên Bảo Lưu (trừ thật trong `UserWallet`) hoặc hoàn thành 3 câu cứu chuỗi (tối đa 1 lần/7 ngày), chống cộng trùng bằng `idempotency`.
  - `StreakFlameBanner.tsx` và `mindclock_streak_badge.dart` hiển thị rõ dải 7 ngày, trạng thái than hồng mất chuỗi kèm nút hành động `<= 4` từ, không chứa từ kỹ thuật cấm.
- **AC3 (Việc hôm nay 3 bước & Trật tự Game Cafe):**
  - Màn Trang chủ (`TodayDashboardScreen.tsx` & `today_screen.dart`) hiển thị thẻ **"Việc hôm nay"** 3 bước nối dữ liệu thật + chế độ **"Hôm nay bận"** (Ngày nhẹ 2 phút), thu gọn các bảng quản lý dài.
  - Game Quán Cafe (`CafeGameScreen.tsx` & `cafe_main_controller.gd`) tự vào thẳng sảnh khi đã có nhân vật, hiển thị thanh chỉ dẫn 3 bước rõ ràng (`1. Chọn bàn -> 2. Đốt ca -> 3. Chốt 3 câu`).
- **AC4 (VPS Cleanup & Live Deploy):**
  - Giải phóng `> 15 GB` ổ đĩa trên VPS `100.127.204.9` an toàn (không ảnh hưởng container dự án khác), `6/6` container `healthy`, xác nhận `Content-Encoding: gzip` cho `.wasm`/`.pck` và `immutable` cho `/assets/*`.

## Source References
- `AGENTS.md` (§1 Copywriting, §2 No Fake Features, §3 Deep Thinking, §4 Task Workflow)
- `docs/00-start/01-hien-trang.md`, `docs/01-product/09-giac-ngu-va-bao-thuc.md`, `docs/01-product/03-he-thiet-ke.md`
