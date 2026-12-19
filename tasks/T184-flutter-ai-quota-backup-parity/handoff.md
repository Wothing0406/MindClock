# Bàn giao nhiệm vụ — T184

- **Trạng thái cuối:** `done`
- **Đã làm:** Đồng bộ Android Flutter với contract AI Quota Guard, Auto-Backup & Auto-Resume của T183:
  - `PersonalApiException` giữ `details` + getter `isQuotaBackedUp`, `_defaultVietnameseMessage(429, 'AI_QUOTA_BACKED_UP')` trả thông điệp tự nhiên.
  - Thêm `AiRoleOverviewItem`, `AiWorkBackupItem`, `AiQuotaStatus`, `AiBackupResumeResult` trong `study_ai_models.dart`.
  - Tạo `RemoteAiQuotaBackupService` kết nối `/ai/quota-status`, `/ai/backups`, `/ai/backups/{id}/resume`, `DELETE /ai/backups/{id}` kèm lọc bỏ ảnh base64 thô và lưu dự phòng cục bộ trên `SharedPreferences`.
- **Test đã chạy:**
  - `flutter analyze --no-pub` (5 file): `No issues found! (ran in 1.7s)`.
  - `flutter test --no-pub test/t184_ai_quota_backup_test.dart`: `+2: All tests passed!`.
- **Test chưa chạy/giới hạn:** Chưa build APK release và chưa chạy E2E Android thật nối VPS Postgres đã chạy migration `0018`/`0019`.
- **Điểm tiếp tục chính xác:** Gắn `RemoteAiQuotaBackupService` vào UI luyện đề/trợ giảng Flutter (khi cần hiển thị banner `Nguyên tắc` & nút `Làm tiếp ngay` trên màn mobile) và chạy `alembic upgrade head` khi deploy VPS.
- **Git:** Đang stage & push `T184` lên `origin/main`.
