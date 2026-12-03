# Đặc tả nhiệm vụ T096 — V2-01: 3 tab gọn, Popup câu hỏi báo thức & Cài đặt đồ họa/FPS

## Vấn đề và kết quả mong muốn

Hiện tại `MindClockShellScreen` dùng 4 tab (`Hôm nay`, `Luyện tập`, `Đấu trường`, `Tôi`), khi bấm `Mở câu hỏi` từ chuông báo thức lại chuyển sang toàn màn `PracticeSessionScreen` có quá nhiều nút chọn độ khó, tự luyện, đổi câu và thẻ tiến độ; đồng thời `pubspec.yaml` và avatar catalog vẫn đóng gói asset tu tiên `assets/game/`. Sau task `T096`:
1. App chỉ còn **3 tab gọn**: `Hôm nay` (`nav-today`), `Quán Cafe` (`nav-cafe`), `Tôi` (`nav-me`).
2. Bấm `Mở câu hỏi` khi chuông thử thách reo sẽ tắt chuông và bật **duy nhất 1 Popup câu hỏi** ngay trên màn `Hôm nay`; ẩn toàn bộ thẻ phụ; gợi ý 1 bước mở từ lần sai rõ thứ 3; nút `Bỏ cuộc` **chỉ hiện từ lần sai rõ thứ 5**; `Dừng khẩn cấp` luôn chạm được (kể cả sau khi restart app khi occurrence đang mở).
3. Tab `Quán Cafe` mở cổng MindClock Study Cafe (dùng cho đồng hồ tập trung / phòng học hiện tại, sẵn sàng chờ nhúng Unity 2D ở `V2-04`) mà không mất dữ liệu đồng hồ đang chạy.
4. Tab `Tôi` bổ sung **Cài đặt đồ họa / FPS / Reduce Motion / Chọn nhân vật Quán Cafe (`An Nhiên` / `Gia Huy`)** lưu cục bộ bền vững.
5. `pubspec.yaml` và `MindClockAvatarCatalog` không còn đóng gói hay tham chiếu `assets/game/` legacy.

## Phạm vi

- **Trong phạm vi:** Shell 3 tab Flutter, Popup câu hỏi báo thức trên `Hôm nay`, cổng `Quán Cafe` (`CafeHubScreen`), mục `Cài đặt đồ họa & Quán Cafe` trong `MeGuestScreen` lưu vào `GuestWorkspace`, dọn `assets/game/` khỏi `app/pubspec.yaml` & `mindclock_avatar_view.dart`, test widget mới & cập nhật widget test liên quan.
- **Ngoài phạm vi:** Nhúng Unity AAR (`V2-04`), Smart TKB parser mới (`V2-01b`), API/SQL `Xu Cafe` + `Khay đồ 2 slot` (`V2-02`), WebSocket Quán Cafe (`V2-03`), xóa vật lý thư mục nghiên cứu `assets/game/` ở root repo nếu còn giữ cho kiểm tra `check_game_assets.py` (chỉ ngừng đóng gói vào app Flutter).
- **Dữ liệu/role/quyền liên quan:** Toàn bộ preference đồ họa/FPS/nhân vật và trạng thái popup occurrence lưu cục bộ theo `ownerScopeKey` (`GuestWorkspace`); báo thức & `Dừng khẩn cấp` tiếp tục hoạt động offline không phụ thuộc auth.
- **Tài liệu chuẩn:** `AGENTS.md §3`, `docs/01-product/14-tai-cau-truc-cafe-2d-va-popup-bao-thuc.md §1–2, V2-AC01`, `docs/00-start/09-lo-trinh-tai-cau-truc-v2.md §V2-01`.

## Yêu cầu kiểm chứng được

| ID | Điều kiện | Hành vi hệ thống phải làm | Bằng chứng/test |
| --- | --- | --- | --- |
| AC-01 | Mở app vào màn chính sau onboarding/đăng nhập | Thanh điều hướng dưới chỉ có đúng 3 tab `Hôm nay`, `Quán Cafe`, `Tôi` (`nav-today`, `nav-cafe`, `nav-me`); không còn `nav-practice`, `nav-arena`; `today-feature-directory` hiển thị 4 lối vào gọn khớp v2 | TC-01 |
| AC-02 | Chuông thử thách reo → bấm `Mở câu hỏi` (hoặc bấm `Tiếp tục câu hỏi buổi sáng` / mở lại app khi `activeOpenOccurrenceToday` còn chờ) | Dừng âm/rung, ở lại tab `Hôm nay` và mở duy nhất 1 Popup câu hỏi (`morning-question-popup-dialog`); không hiện bộ chọn độ khó/tự luyện; có `Gửi` và `Dừng khẩn cấp` luôn chạm được | TC-02 |
| AC-03 | Trả lời sai trong Popup câu hỏi báo thức | Lần sai 1–2: không hiện gợi ý bước hay `Bỏ cuộc`; từ lần sai rõ thứ 3: hiện gợi ý phương pháp 1 bước; **chỉ từ lần sai rõ thứ 5** mới hiện `Bỏ cuộc`; `uncertain`/mạng lỗi không tăng số lần sai; trả lời đúng đóng popup và hiện banner `+EXP`/chuỗi tại `Hôm nay` | TC-03 |
| AC-04 | Mở tab `Tôi` → đổi `Chất lượng đồ họa` (`low/medium/high`), `FPS` (`30/60`), `Giảm chuyển động`, `Nhân vật Cafe` | Cập nhật UI ngay, lưu xuống `GuestWorkspace` (`SharedPreferences`) và đọc lại nguyên vẹn sau khi khởi tạo lại `GuestWorkspaceViewModel` | TC-04 |
| AC-05 | Kiểm tra layout `320dp` & `textScaleFactor 1.3`, kiểm tra `app/pubspec.yaml` & `MindClockAvatarCatalog` | Không overflow trên `320dp` ở Popup, 3 tab, `Tôi`; `pubspec.yaml` và `MindClockAvatarCatalog` không tham chiếu `assets/game/`; `CafeHubScreen` mở được `StudySpaceScreen` giữ nguyên đồng hồ đang chạy | TC-05 |

## Hợp đồng và trường hợp biên

- `GuestWorkspace` (`schemaVersion: 3` hoặc tương thích ngược JSON cũ `v2`): thêm block `cafeSettings` (`graphicsQuality`, `targetFps`, `reduceMotion`, `cafeCharacterId`) mặc định `medium`, `60`, `false`, `'an-nhien'`. Workspace JSON cũ không có `cafeSettings` vẫn parse thành công với giá trị mặc định.
- Nếu `activeOpenOccurrenceToday` khôi phục sau restart app (`_restoredOccurrenceKey`), shell vẫn ở tab `Hôm nay` và mở Popup câu hỏi tương ứng (có `Dừng khẩn cấp`). Nếu user đóng tạm popup không thể bấm nhầm nền (`barrierDismissible: false`), mọi hành động thoát an toàn đều phải đi qua trả lời đúng, `Bỏ cuộc` (từ lần sai 5), hoặc `Dừng khẩn cấp`.

## Quyết định/mâu thuẫn

- `MindClockAvatarCatalog` trước đây chứa `ha_nhan`, `tuyet_dinh`, `han_boi_phap` lấy ảnh từ `assets/game/characters/...`. Để dọn `assets/game/` khỏi `pubspec.yaml` mà không làm trắng avatar tài khoản cũ đã lỡ chọn ID tướng tu tiên, giữ `6` linh vật gốc `app/assets/avatars/` và map fallback các avatarId cũ về `'sunrise'` hoặc icon vector an toàn, đồng thời loại bỏ 3 tướng tu tiên khỏi danh sách chọn mới.
- Các test widget cũ cho màn `PracticeSessionScreen` / `ArenaScreen` nếu test trực tiếp component nội bộ sẽ giữ nguyên test unit/component nếu file vẫn còn nội bộ, nhưng mọi test flow qua `MindClockShellScreen` dùng `nav-practice`/`nav-arena` phải được cập nhật theo kiến trúc 3 tab v2 mới (`V2-01`), ghi nhận rõ trong `handoff.md`.
