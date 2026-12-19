# Đặc tả T184 — Flutter AI Quota, Auto-Backup & Auto-Resume Parity

## Phân tích & Mở rộng
1. **Luồng dữ liệu thật:**
   - `PersonalApiClient` giữ nguyên `details` của lỗi HTTP (`AI_QUOTA_BACKED_UP` / `429`) trong `PersonalApiException`, đồng thời hiển thị thông báo tiếng Việt tự nhiên thay vì báo chung "bạn gửi hơi nhanh".
   - `study_ai_models.dart` bổ sung model typed: `AiQuotaStatus`, `AiRoleOverviewItem`, `AiWorkBackupItem`, `AiBackupResumeResult`.
   - `RemoteAiQuotaBackupService` kết nối đủ 4 endpoint backend T183 (`/v1/ai/quota-status`, `POST /v1/ai/backups`, `POST /v1/ai/backups/{id}/resume`, `DELETE /v1/ai/backups/{id}`) và lưu bản sao dự phòng cục bộ trên thiết bị (`SharedPreferences`) khi mất mạng hoặc hết lượt.
   - Không sửa chữ ký `StudyAiGateway` để bảo toàn 100% test mock hiện có trên Flutter.
2. **4 trạng thái UI/client:** (a) Đang tải / đồng bộ, (b) Lượt dồi dào / chưa có bản lưu, (c) Gần hết lượt (`near_limit`), hết lượt (`exhausted` / `429 AI_QUOTA_BACKED_UP`) hoặc mất mạng (lưu local), (d) Dữ liệu dài / bấm trùng (`clientBackupId` idempotent, cắt gọn danh sách tối đa 10 bản cục bộ).
3. **Điểm mù / Rủi ro:**
   - `PersonalApiException.details` rỗng hoặc khác kiểu → parse an toàn `Map<String, dynamic>?`.
   - `StudyAiGateway` mock cũ → giữ nguyên interface, tách `RemoteAiQuotaBackupService` độc lập.
   - Lệch múi giờ ISO string → `DateTime.tryParse` + fallback `retryAfterSeconds`.

## Acceptance Criteria
- **AC-1:** `PersonalApiException` giữ `details` và `_defaultVietnameseMessage(429, 'AI_QUOTA_BACKED_UP')` trả thông điệp tự nhiên không từ kỹ thuật.
- **AC-2:** `AiQuotaStatus`, `AiWorkBackupItem`, `AiBackupResumeResult` và `RemoteAiQuotaBackupService` kết nối đúng hợp đồng T183 + cache cục bộ `SharedPreferences`.
- **AC-3:** Unit test `app/test/t184_ai_quota_backup_test.dart` và `flutter analyze` đều pass 100%.
