# Kế hoạch thực hiện — T129

## Điểm bắt đầu

- Nhánh `main` sạch tại `92e847c` (`T128` đã xoá 7.820 dòng UI cũ trùng lặp).
- Đã xác định chính xác nguyên nhân gốc của cả 5 vấn đề từ 8 ảnh chụp màn hình điện thoại thật của người dùng; công cụ `docker`, `cloudflared`, `flutter`, `python` có sẵn trên máy và đang nạp Godot 4.3 CLI + Web export templates vào `.local-sdk/godot/`.

## Các bước nhỏ

| Bước | Việc làm và file dự kiến | Điều kiện xong | Trạng thái |
| --- | --- | --- | --- |
| 1 | Khởi tạo hồ sơ `T129`, nạp Godot 4.3 CLI portable vào `.local-sdk/godot/`, bật `uses-material-design: true` trong `app/pubspec.yaml`, cập nhật `.gitignore` và tài liệu chuẩn báo thức | `check_task_records.py` OK, `godot --version` chạy được | [x] |
| 2 | Làm lại **1 Báo thức Sáng Chính** (Giữ Chuỗi + EXP + Xu, setup 1 chạm, bỏ nút bypass `Dừng khẩn cấp` trên thử thách sáng, tạm im 60s khi làm bài) + **Báo thức Phụ 2 giây** + gỡ hoàn toàn Streak ảo khỏi To-do / `DailyReportSheet` (Flutter + Kotlin + FastAPI) | AC-01 pass unit/widget/Kotlin tests | [x] |
| 3 | Tối giản `DayScheduleTimelineCard` (`Lịch trình hằng tuần` `T2..CN`, không tính Streak): bỏ form 6 trường, thêm ô nhập nhanh 1 dòng tự nhận giờ/môn + nút **`Up ảnh / Up file TKB`** tự bóc lịch học (Flutter + FastAPI `/v1/timetable/parse-file` & `/v1/timetable/parse-image`) | AC-02 pass widget + API tests | [x] |
| 4 | Sửa chấm bài **1 nút `Nộp đáp án` duy nhất** (online + tự chấm local tức thì khi offline, không kẹt `reasoningText`), chặn rò chuỗi lỗi tiếng Anh Cloudflare `530`, thêm đổi URL Server tự host trong `AppSettingsScreen`, nâng cấp đề AI & ngân hàng câu hỏi lên chuẩn **GDPT 2018 (2025+) & ĐGNL** | AC-03 & AC-04 pass Dart + Python `pytest` | [x] |
| 5 | Xây dựng dự án **Godot 4.3 2D RPG** (`game_godot/`) dùng 100% asset `assets/cafe_v2/`, kiểm thử `godot --headless`, xuất bản HTML5 WebGL2 (`web_nothreads`), nhúng **100% toàn màn hình** vào Tab `Game Cafe` qua Kotlin `GodotCafeWebViewFactory` (`WebViewAssetLoader` + JS Bridge đồng bộ Đốt giờ/Xu/NPC/Boss) & phục vụ `/godot-game/` trên FastAPI | AC-05 pass `godot --headless` test + Flutter/API tests | [x] |
| 6 | Đóng gói bộ Self-Host 1 lệnh cho laptop phụ (`deploy/selfhost/`), chạy toàn bộ test gates, chụp & soi ảnh render thật (Light/Dark + Godot 4 frames), build `dist/apk/mindclock-release.apk`, cập nhật `handoff.md` và commit/push `origin/main` | AC-06 pass toàn diện, commit xuất hiện trên `origin/main` | [x] |

## Rủi ro và đường lui

- **WebGL2 / CORS trong Android WebView:** Dùng `androidx.webkit.WebViewAssetLoader` (`https://appassets.androidplatform.net/assets/godot_cafe/index.html`) kèm bản xuất `threads=false` của Godot 4.3 để WASM + `.pck` nạp trực tiếp từ APK offline 100% mà không vướng lỗi `file://` CORS hay `SharedArrayBuffer` COOP/COEP.
- **Kích thước file `.wasm`/`.pck` trên Git:** Nguồn Godot (`game_godot/*.godot`, `scenes/`, `scripts/`) được lưu gọn sạch trên Git kèm script `scripts/build_godot_cafe.py` và multi-stage `Dockerfile` tự build trên laptop phụ; thư mục sinh nhị phân trung gian `.godot/` và `godot_cafe/` được gitignore để không đẩy nhị phân nặng >50MB làm nghẽn GitHub, nhưng luôn được đóng gói đầy đủ vào `dist/apk/mindclock-release.apk`.
