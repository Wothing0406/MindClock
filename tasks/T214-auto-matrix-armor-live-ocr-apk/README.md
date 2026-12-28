# T214 — Tự động trừ giáp Ma trận từ Báo thức/Cafe, test OCR live, rà picker Android & build/deploy APK

- **Trạng thái:** `done`
- **Ngày tạo:** 2026-12-28
- **Phụ trách:** MindClock Agent

## Mục tiêu
1. Tự động trừ giáp `ExamMatrixCell` (`12` giáp/câu đúng, khớp `boss_arena_service.py`) khi học sinh trả lời đúng trong **Báo thức sáng** (`ios_web_api`) và **Quán Cafe** (`game_godot` → `/v1/matrices/{id}/checkpoint-submit`).
2. Chạy **1 phép thử OCR live** trên `selfhost-api-1` với ảnh đề cương Toán 12 sắc nét, xác nhận trích xuất đúng `cells` + `alignmentScore`, sau đó xóa dữ liệu thử.
3. Kiểm tra `MediaPickerBridgeHandler.kt` (`pickScheduleFile`), build lại `dist/apk/mindclock-android.apk` (`flutter build apk --release`), deploy lên VPS (`api`, `ios-web-api`, `ios-pwa`, Godot WebGL2 bundle, APK), commit & push `T214`.
