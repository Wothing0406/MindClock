# Spec — T214: Auto Matrix Armor, Live OCR Smoke, Android Picker Audit & APK Release

## Phân tích & Mở rộng
1. **Luồng dữ liệu thật:**
   - **Báo thức sáng (`ios_web_api`):** `POST /api/v1/challenges/submit` → `record_completed_challenge_atomic()` cập nhật `attempts_count`, `correct_count`, `armor_remaining = max(0, armor_remaining - 12)` trên ô khớp `topic_id` (hoặc ô còn giáp đầu tiên) của ma trận `active` cùng môn trong cùng DB transaction. Không có ma trận thì bỏ qua an toàn.
   - **Quán Cafe (`apps/ios-pwa` & `app/lib` → `game_godot`):** truyền `cellId` kèm mỗi mục `activeMatrixTopics`; khi trả lời câu trong `_emit_learning_attempt()`, nếu online và khớp `active_matrix_subject`, Godot gửi `POST /v1/matrices/{id}/checkpoint-submit` (`{ cellId, correctCount: is_ok ? 1 : 0, totalCount: 1 }`).
   - **Live OCR smoke:** tạo 1 ảnh PNG tiếng Việt rõ nét môn Toán 12, gọi live `extract_matrix_text_from_image` + `create_draft_matrix` trong `selfhost-api-1` (tốn đúng 1 request Gemini), kiểm tra `sourceKind='image_ocr'`, `alignmentScore > 0`, `cells >= 1`, rồi xóa bản ghi thử.
2. **4 trạng thái UI:**
   - Không đổi layout; khi `matrixArmorUpdated` trả về trên màn Báo thức sáng, hiển thị gọn số giáp vừa trừ/còn lại. Mất mạng trên Godot Cafe không chặn gameplay hay hiện popup lỗi.
3. **Điểm mù / Rủi ro:**
   - Tránh trừ giáp trùng khi client retry `submit` báo thức: idempotency cache ở `challenge_service.py` đã chặn trước khi vào `record_completed_challenge_atomic`.
   - `adb devices` trống: không có máy Android vật lý để bấm thử tay `pickScheduleFileOrImage()`, phải báo trung thực giới hạn này sau khi rà mã Kotlin và build APK thành công.

## Acceptance Criteria
- **AC-1:** Trả lời đúng báo thức khi có ma trận `active` khớp môn → `attempts_count + 1`, `correct_count + 1`, `armor_remaining - 12`; không có ma trận hoặc trả lời lại idempotent không lỗi / không trừ kép.
- **AC-2:** `cafe_state.gd` giữ `cellId`, gửi `POST /v1/matrices/{id}/checkpoint-submit` khi online & đúng môn (test headless pass).
- **AC-3:** Live OCR trên `selfhost-api-1` trả text + parse draft ma trận Toán 12 thành công và đã dọn bản ghi thử.
- **AC-4:** `MediaPickerBridgeHandler.kt` hỗ trợ đủ `PDF/DOCX/TXT/JPEG/PNG/WebP`, `flutter build apk --release` thành công và cập nhật APK lên VPS `dist/apk/mindclock-android.apk`.
- **AC-5:** Deploy VPS (`api`, `ios-web-api`, `ios-pwa`, Godot WebGL2, APK), `HTTP 200`, `check_task_records.py` OK, commit & push `T214`.
