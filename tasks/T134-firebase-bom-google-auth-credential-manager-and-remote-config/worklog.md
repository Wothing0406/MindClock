# Nhật ký làm việc — T134

## 05/12/2026 — Khắc phục gốc rễ AI giả & Nâng cấp Firebase Android BoM `35.2.0` + `FirebaseAuth` + `Remote Config` + GIS 3P

1. **Điều tra Root-Cause câu trả lời `"Với bài "cách tạo bảng html": Kiểm tra độ phức tạp thời gian & điều kiện dừng đệ quy..."`:**
   - **Nguyên nhân #1 (`portal.js:710` & cổng đăng nhập Web):** Hàm `buildContextualNpcReply` trong `services/api/app/web/portal.js` có một nhánh cứng `if (id === 'anh-khoa-it' ...)` trả về câu thuật toán đệ quy cho mọi câu hỏi khi chưa đăng nhập trên Web hoặc khi backend trả lỗi. Đã xóa bỏ hoàn toàn câu giả AI này; khi chưa đăng nhập sẽ mở ngay hộp thoại Đăng nhập Google 1 chạm / Email và báo rõ ràng.
   - **Nguyên nhân #2 (Model ID cũ bị `ReadTimeout` & `HTTP 404` trên Google Gemini API):** Benchmark trực tiếp với `GEMINI_API_KEY` thật cho thấy `gemini-3.1-flash-lite` bị `ReadTimeout`, `gemini-3-flash-preview` bị `503 High demand`, còn `gemini-2.5-flash` trả `HTTP 404 (no longer available to new users)` khiến 100% lệnh gọi Gemini rơi vào `except` fallback! Trong khi đó **`gemini-3.5-flash`** (`thinkingLevel: low`) phản hồi **`HTTP 200` trong `1.62s`**.
   - **Nguyên nhân #3 (`_parse_json_object` làm rơi kết quả mảng JSON):** Khi bật `responseMimeType: application/json`, `gemini-3.5-flash` đôi lúc trả về mảng 1 phần tử `[{"replyTextVi": "..."}]`; hàm `_parse_json_object` cũ chỉ nhận `isinstance(parsed, dict)` nên trả `{}` làm mất câu trả lời thật của AI. Đã sửa giải bọc `parsed[0]` và bỏ dừng sớm `RATE_LIMITED` của từng model lẻ.
   - **Kiểm chứng thực tế live API:** Gọi trực tiếp `GeminiService.ask_cafe_npc` câu `"cách tạo bảng html"` -> `is_fallback = False`, `model = gemini-3.5-flash`, trả lời chuẩn xác thẻ `<table>`, `<tr>`, `<th>`, `<td>`!
2. **Firebase BoM `35.2.0` + `firebase-auth` + `CredentialManager` + `firebase-config` + GIS 3P:**
   - Cài đủ 15 `firebase/agent-skills` cho Antigravity; đối chiếu khớp 100% `SHA-1` (`FD:7C:A4:64:73:9F:AE:28:21:09:25:24:45:3E:D8:B4:FE:20:3C:94`) và `SHA-256` trên dự án `mindclock`.
   - Nâng cấp `app/android/app/build.gradle.kts`, `GoogleAuthBridgeHandler.kt`, `FirebaseRemoteConfigBridgeHandler.kt`, `remote_config_defaults.xml`, `remote_config.json`, `firebase.json` và thẻ `<script id="gsi-client-script" src="https://accounts.google.com/gsi/client" async></script>` trong `index.html`.
