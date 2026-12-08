# Kế hoạch thực hiện — T156

| Bước | Việc làm | Điều kiện xong | Trạng thái |
| --- | --- | --- | --- |
| 1 | Khởi tạo `T156`, cài `katex` trong `apps/ios-pwa` và xây dựng `<MathText />` + bộ phân tích công thức Toán – Lý – Hóa gắn vào toàn bộ câu hỏi/đáp án/lời giải trên Web | KaTeX render chuẩn cả LaTeX & công thức Hóa/Vật lí/Toán tự động | [x] |
| 2 | Hoàn thiện `WebAlarmRingerModal.tsx` (chuông Web Audio 15p + chuyển thẳng sang câu hỏi của báo thức) & `CafeGameScreen.tsx` (nhúng Godot 4.3 WebGL2 `/godot-cafe/` + cầu nối `MindClockHost`) trên Web | Mở báo thức -> mở thẳng câu hỏi rõ ràng; Game Cafe chạy trên Web | [x] |
| 3 | Nâng cấp `MathFormulaText` trên Android Flutter (phân số 2 tầng, căn có gạch đỉnh, mũi tên vectơ, công thức Hóa) trên toàn bộ màn câu hỏi/đáp án + vá cuộn `CafeLandscapeGameScreen` + chuẩn hóa công thức & khung sáng ấm `quiz_modal` trên Godot Cafe | `flutter analyze`, `flutter test` 100% PASS, `GODOT_HEADLESS_TEST_PASS` | [x] |
| 4 | Cấu hình DNS `mindclock.ieltsoasis.site` / `web.ieltsoasis.site` trên Cloudflare Tunnel `mindclock-exam` tách riêng khỏi `api.ieltsoasis.site`, chạy migration `0015`–`0016` & dựng cụm Docker `ios-web-api` + `ios-pwa` | `curl https://mindclock.ieltsoasis.site` & `/api/v1/health` & `/godot-cafe/index.html` trả `200 OK` | [x] |
| 5 | Build lại APK release, cập nhật `01-hien-trang.md` + `tests.md` + `handoff.md`, kiểm tra `check_task_records.py` / `check_docs_links.py`, commit & push `origin/main` | Đủ bằng chứng thực thi và SHA trên `origin/main` | [x] |
