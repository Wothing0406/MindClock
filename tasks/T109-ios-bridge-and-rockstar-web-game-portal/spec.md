# Đặc tả nhiệm vụ T109

## Vấn đề và kết quả mong muốn

1. **Web Portal & Chơi Game trên PC:** Repo hiện mới có trang tĩnh `docs/download/index.html` ở `/download`, chưa có Web Portal chuẩn Rockstar/GTA đồng bộ đăng nhập với tài khoản app (`/v1/auth/login`, `/v1/auth/register`) và chưa cho phép chơi trực tiếp Quán Cafe 2D + Đấu Boss ngay trên trình duyệt PC với đầy đủ điều khiển bàn phím/chuột.
2. **Chưa có khung iOS (`app/ios/`):** `app/` mới có `android/`, chưa khởi tạo runner iOS hay Swift MethodChannel bridges dù tài liệu `docs/05-future/01-ios.md` đã đặt hợp đồng tách adapter.
3. **Thiếu sót cần minh bạch:** Cần rà soát và báo cáo rõ phần game còn thiếu (`T104` asset còn dở 503, `T106` Boss Raid Co-op, `T107` Rank mùa giải) và phần app/iOS còn thiếu (không có Mac/Xcode/iPhone thật để compile `.ipa`, iOS không thể vượt Silent/Lock screen như Android `USE_FULL_SCREEN_INTENT`, container Docker port 8000 chưa rebuild `/v1/cafe/*`).

## Phạm vi

- **Trong phạm vi:**
  - `services/api/app/web_portal.py` + `services/api/app/web/{index.html,portal.css,portal.js}` + mount vào `services/api/app/main.py` (không đụng `/demo`, `/product` để giữ gate `test_t088_release_gates.py`).
  - Static mount an toàn `/cafe-assets/*` (từ `app/assets/cafe_v2/`) và `/cafe-audio/*` (từ `assets/cafe_v2/audio/`) chặn path traversal.
  - Khởi tạo `app/ios/` (`flutter create --platforms=ios --no-overwrite .`), Swift bridges (`AppDelegate.swift`, `MindClockAlarmSchedulerIos.swift`, `MindClockPlatformBridgesIos.swift`, `Info.plist`) & bật iOS platform check trong `app/lib/app.dart`.
- **Ngoài phạm vi:** Không compile `.ipa` trên Windows (thiếu macOS/Xcode), không tạo Web Alarm thay thế mobile app, không xuất `assets/game/` legacy.

## Yêu cầu kiểm chứng được

| ID | Điều kiện | Hành vi hệ thống phải làm | Bằng chứng/test |
| --- | --- | --- | --- |
| AC-01 | Truy cập `/`, `/play`, `/download` trên FastAPI (cả `app_env=production`) | Trả về Web Portal MindClock chuẩn Rockstar Dusk (`200 OK`), có form Login/Register gọi `/v1/auth/login` & `/v1/auth/register`, khu tải Android APK & trạng thái iOS, mục báo thức/To-do giải thích chỉ có trên App; `/demo` và `/product` vẫn `404` ở `production` | TC-01 (`pytest`) |
| AC-02 | Truy cập `/cafe-assets/maps/cafe-main.png` và `/cafe-audio/bgm/lofi_cafe_loop.wav` | Trả file thật `200 OK`, chặn `..` / truy cập ngoài thư mục an toàn (`404`/`400`) | TC-02 (`pytest`) |
| AC-03 | Game trên Web PC (`portal.js`) | Hỗ trợ chọn 6 nhân vật, đổi 4 bản đồ, `WASD`/Arrow + `Shift` + `E` + `1/2/3` + `M`, D-pad nút bấm màn hình, click chuột Tap-to-Walk/Talk NPC, khung thoại gõ chữ, đồng hồ 25p, đấu Boss mini và điều khiển BGM/SFX slider^2 | TC-03 (`pytest` contract check) |
| AC-04 | Code iOS trong `app/ios/` & `app/lib/app.dart` | Có `AppDelegate.swift`, `MindClockAlarmSchedulerIos.swift`, `MindClockPlatformBridgesIos.swift`, `Info.plist` đủ 4 MethodChannels và key quyền iOS; `app.dart` kích hoạt MethodChannel cho cả `TargetPlatform.iOS`; giữ nguyên 242+ Flutter tests PASS | TC-04 (`flutter test`) |

## Quyết định/mâu thuẫn

- `AGENTS.md §1` giữ nguyên ranh giới: Web Portal chỉ phục vụ đăng nhập đồng bộ tài khoản, tải App (cho Báo thức/To-do) và chơi Quán Cafe 2D/Boss mini trên Web PC — **không** giả lập báo thức OS trên Web, bảo toàn 100% gate `test_t088_release_gates.py`.
- Trên Windows không thể chạy `xcodebuild`; mọi file Swift iOS ghi rõ là scaffold/code chưa compile bằng Xcode.
