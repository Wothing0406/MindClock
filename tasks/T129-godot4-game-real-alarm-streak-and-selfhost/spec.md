# Đặc tả nhiệm vụ — T129

## Vấn đề và kết quả mong muốn

Qua kiểm thử thực tế trên điện thoại (`04/12/2026`, 8 ảnh chụp màn hình), người học THPT gặp 5 rào cản nghiêm trọng khiến trải nghiệm rườm rà và dễ xoá app trong 3 phút đầu:
1. **Cày Streak ảo & Setup báo thức/lịch quá rườm rà:** Thẻ `Hoàn thành 1 báo cáo = +1 ngày Streak` cho phép bấm cộng/trừ việc hoàn thành để lấy Streak giả không cần dậy học; form thêm việc ngày bắt điền 6 trường; màn đặt báo thức nhồi nhét di chuyển/chuẩn bị/giờ ngủ/preview AI; đồng thời nút `Dừng khẩn cấp` nằm ngay trên popup câu hỏi sáng làm mất ý nghĩa báo thức dậy học.
2. **Kẹt cứng 100% khi chấm câu hỏi báo thức & rò lỗi tiếng Anh Cloudflare:** Popup câu hỏi chỉ có 1 ô nhập đáp án (`reasoningText: ''`), khi tunnel `https://api.ieltsoasis.site` tắt (`HTTP 530`), nút `[Gửi]` từ chối chấm offline còn nút `[Kiểm tra đáp án]` lại đòi "ít nhất một bước làm" khiến gõ đúng đáp án (`2`) vẫn không thể nộp; đồng thời UI hiển thị nguyên văn chuỗi tiếng Anh `"The host is configured as a Cloudflare Tunnel..."`.
3. **Đề câu hỏi quá dễ như cấp 1:** Câu dự phòng (`2x = 12`, `F = m*a` thay số đơn giản) chưa bám cấu trúc đề thi tốt nghiệp THPT từ 2025 theo **Chương trình GDPT 2018** (Trắc nghiệm vận dụng 4 lựa chọn, Đúng/Sai 4 mệnh đề `a,b,c,d`, Trả lời ngắn tính giá trị) và ĐGNL.
4. **Tab `Game Cafe` vẫn giống mini-app ghép thẻ Flutter hơn là game thực thụ & APK thiếu font Material Icons:** `pubspec.yaml` đang để `uses-material-design: false` làm mất glyph icon trên APK release; người dùng yêu cầu xây dựng bằng **Godot 4 thực thụ** chạy **100% toàn màn hình** từ bộ asset `assets/cafe_v2/` sẵn có (không xóa bất kỳ asset nào).
5. **Tự vận hành trên laptop phụ:** Người dùng có 1 laptop phụ để treo host 24/7 cho PostgreSQL + FastAPI + Gemini + Godot Web + Cloudflare Tunnel, cần bộ đóng gói chạy 1 lệnh và ô đổi URL máy chủ ngay trong Cài đặt.

## Phạm vi

- **Trong phạm vi:**
  - Tách rõ **1 Báo thức Sáng Chính** (giữ Streak + cộng EXP + cộng Xu khi giải xong câu sáng; tạm im 60s khi mở đề làm bài; bỏ nút `Dừng khẩn cấp` bypass trên thử thách sáng; từ lần sai thứ 5 mới mở `Bỏ lượt không tính Streak`) và **Báo thức Phụ không giới hạn** (tạo trong 2 giây: Giờ + Nhãn ngắn + Ngày lặp, tắt chuông 1 chạm, không câu hỏi, không Streak).
  - Gỡ hoàn toàn cơ chế cộng Streak từ `DailyReportSheet` / To-do hằng ngày (cả UI Flutter và API `/v1/daily-reports` không tăng `currentStreak`); giữ cả 2 chế độ giao diện **Sáng & Tối**.
  - Tối giản Lịch trình hằng tuần (`T2..CN`): xoá form 6 trường, thay bằng ô thêm nhanh 1 dòng (`VD: 07:00 Toán, 19:30 Học thêm Lý`) + nút **`Up ảnh / Up file TKB`** tự động bóc lịch học theo ngày (hỗ trợ ảnh JPG/PNG/WebP qua Gemini Vision `/v1/timetable/parse-image` và file `.txt`/`.csv`/`.json`/`.ics` ngay cả khi offline).
  - Hợp nhất chấm bài câu hỏi sáng thành **1 nút `Nộp đáp án` duy nhất**: tự gửi server tự host khi online và tự chuyển sang bộ chấm chuẩn hóa tại máy ngay lập tức khi offline/tunnel tắt mà không bắt nhập thêm bước giải khi UI ở chế độ trả lời ngắn/trắc nghiệm/Đúng-Sai; chặn sạch chuỗi lỗi HTML/tiếng Anh Cloudflare `52x/530`.
  - Nâng cấp prompt `gemini_service.py` và ngân hàng câu hỏi THPT Lớp 10–12 (`Toán, Lý, Hóa, Sinh, Anh, Văn, Sử, Địa, Tin, ĐGNL`) theo chuẩn **GDPT 2018 (2025+)** gồm đủ 3 dạng: Trắc nghiệm vận dụng, Đúng/Sai 4 ý (`ĐSSĐ`), và Trả lời ngắn thực chiến có lời giải từng bước.
  - Xây dựng dự án **Godot 4.3 2D RPG** (`game_godot/`) dùng nguyên vẹn `assets/cafe_v2/`, kiểm thử `godot --headless`, xuất bản HTML5 WebGL2 (`Thread Support = Off`), tích hợp **100% toàn màn hình** vào Tab `Game Cafe` trên Android qua native `AndroidView` (`WebViewAssetLoader` chạy offline mượt mà ngay trong APK + cầu nối JS đồng bộ `StudyFocusViewModel`, Xu, EXP, NPC AI `/v1/cafe/npc/ask`).
  - Bật `uses-material-design: true` trong `app/pubspec.yaml` và đóng gói bộ `deploy/selfhost/` cho laptop phụ + cấu hình Server URL động trong `AppSettingsScreen`.
- **Ngoài phạm vi:** Xóa bất kỳ file nào trong `assets/` hoặc `app/assets/`; can thiệp khóa hệ điều hành Android (vẫn giữ nút điều hướng OS Home/Recents/Force-stop bình thường theo chuẩn an toàn nền tảng).
- **Dữ liệu/role/quyền liên quan:** Không lưu ảnh TKB hay bài làm mặc định trên server; API key Gemini chỉ nằm trong `.env` trên laptop phụ tự host; owner lấy từ token xác thực.
- **Tài liệu chuẩn:** `AGENTS.md §2–§5`, `docs/01-product/09-giac-ngu-va-bao-thuc.md`, `docs/02-engineering/02-bao-thuc-android.md`, `docs/00-start/01-hien-trang.md`.

## Yêu cầu kiểm chứng được

| ID | Điều kiện | Hành vi hệ thống phải làm | Bằng chứng/test |
| --- | --- | --- | --- |
| AC-01 | Mở Tab `Báo thức` và tạo/sửa chuông | Phân tách rõ **1 thẻ Báo thức Sáng Chính** (Giữ Chuỗi · +EXP · +Xu, chỉnh giờ + môn tự động/chọn nhanh -> Lưu 1 chạm) và danh sách **Báo thức Phụ** (`+ Báo thức phụ` 2 giây chỉ Giờ + Nhãn + Lặp, tắt 1 chạm). Không còn thẻ `DailyReportSheet` cộng Streak từ To-do; không còn nút `popup-emergency-stop` trên popup câu hỏi sáng. | TC-01 |
| AC-02 | Xem `Lịch trình hằng tuần` (`T2..CN`) | Hiển thị gọn dải ngày `T2..CN`, ô nhập nhanh 1 dòng tự tách giờ/môn, và nút **`Up ảnh / Up file`** nhận ảnh TKB hoặc file lịch (`.txt/.csv/.json`) tự bóc ra danh sách việc/tiết học đúng thứ mà không hiện form 6 trường. | TC-02 |
| AC-03 | Giải câu hỏi báo thức sáng khi server online hoặc khi Cloudflare Tunnel tắt (`HTTP 530` / mất mạng) | Chỉ có **1 nút `Nộp đáp án`**, chấm đúng ngay cho cả số/phân số/trắc nghiệm/Đúng-Sai (`VD: 2`, `A`, `ĐSSĐ`) mà không kẹt đòi `reasoningText`; tuyệt đối không hiển thị chuỗi tiếng Anh Cloudflare `530` lên giao diện; cộng Streak + EXP + Xu đúng 1 lần/ngày. | TC-03 |
| AC-04 | Sinh câu hỏi AI hoặc lấy câu dự phòng THPT Lớp 10–12 | Đề bám sát chương trình **GDPT 2018 (2025+) & ĐGNL** (hàm phân thức tối ưu thực tế, xác suất có điều kiện Bayes, Oxyz, cảm ứng từ, este-lipit, đọc hiểu Anh, Đúng/Sai 4 mệnh đề, Trả lời ngắn), không còn câu số học cấp 1 (`2x = 12`). | TC-04 |
| AC-05 | Mở Tab `Game Cafe` trên App hoặc truy cập `/godot-game/` trên Web | Chạy engine **Godot 4** thật **100% toàn màn hình** (không có thẻ form Flutter bên dưới), nhân vật đi lại va chạm mượt trên bản đồ `cafe_v2`, đặt & đếm ngược **Đồng hồ Đốt giờ** tại bàn học nhận Xu thật, gọi nước ở Quầy Minh Barista, hỏi NPC AI và đánh Boss theo môn; `godot --headless` kiểm thử không có `SCRIPT ERROR`. | TC-05 |
| AC-06 | Đóng gói Self-Host & Xuất Android APK Release | Có trọn bộ `deploy/selfhost/` chạy 1 lệnh trên laptop phụ + mục đổi URL Server tự host trong `Menu & Cài đặt`; `uses-material-design: true` hiển thị đầy đủ icon; giữ đủ Light/Dark mode; kiểm chứng bằng ảnh chụp render thật (Flutter + Godot 4) và xuất `dist/apk/mindclock-release.apk`. | TC-06 |

## Hợp đồng và trường hợp biên

- **API `/v1/daily-reports`:** Vẫn nhận lưu ghi chú tổng kết nếu gọi từ client cũ để giữ tương thích ngược, nhưng `streakAwarded = false` — Streak hằng ngày chỉ tăng duy nhất qua hoàn thành câu hỏi `Báo thức Sáng Chính`.
- **API `/v1/timetable/parse-file` & `/v1/timetable/parse-image`:** Chuẩn hoá đầu ra `items[{weekday, periodIndex, subjectCode, startLocalTime, rawTitle}]`; khi offline/tunnel tắt, client tự parse nội dung text/CSV/tên ảnh mẫu hoặc báo tiếng Việt ngắn gọn, không crash.
- **Godot 4 <-> Flutter Bridge (`MindClockBridge`):** Giao tiếp JSON hai chiều qua `JavascriptInterface` (`AndroidView`) và `window.MindClockHost`: truyền `initState` (`heroId`, `coins`, `xp`, `streak`, `grade`, `subjects`, `apiBaseUrl`, `authToken`, `themeMode`, `activeFocusSession`) và nhận sự kiện `burnClockStart`, `burnClockComplete`, `coinsChanged`, `askNpc`.

## Quyết định/mâu thuẫn

- **Ghi nhận cập nhật tài liệu chuẩn theo `AGENTS.md §2`:** Tài liệu cũ (`docs/01-product/09-giac-ngu-va-bao-thuc.md`, `docs/02-engineering/02-bao-thuc-android.md`) mô tả mọi báo thức thử thách đều hiện nút `Dừng khẩn cấp` ngay cạnh câu hỏi và từng ghi nhận không dùng engine ngoài Flutter/HTML5 Canvas. Trong `T129`, người dùng quyết định trực tiếp:
  1. Tách thành **1 Báo thức Sáng Chính** (không hiện nút `Dừng khẩn cấp` để lách thử thách; âm chuông tạm im 60s khi đang mở câu làm bài và tắt hẳn + cộng Streak/EXP/Xu khi giải xong, hoặc `Bỏ lượt không thưởng` sau 5 lần sai; không khoá phím điều hướng OS) và **Báo thức Phụ không giới hạn** (tắt 1 chạm bình thường).
  2. Triển khai **Game Cafe bằng Godot 4 thực thụ** (`game_godot/` xuất WebGL2 nhúng toàn màn hình qua native `WebViewAssetLoader` + phục vụ trên Self-Host), giữ nguyên 100% kho asset `assets/cafe_v2/`.
  -> Sửa đồng bộ `docs/01-product/09-giac-ngu-va-bao-thuc.md`, `docs/02-engineering/02-bao-thuc-android.md` và `docs/00-start/01-hien-trang.md` ngay trong `T129`.
