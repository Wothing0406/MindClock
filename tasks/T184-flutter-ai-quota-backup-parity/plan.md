# Kế hoạch thực hiện — T184

1. Bổ sung trường tùy chọn `details` vào `PersonalApiException` (`personal_flow_models.dart`) và parse `err?['details']` + thông điệp `AI_QUOTA_BACKED_UP` trong `personal_api_client.dart`.
2. Thêm `AiQuotaStatus`, `AiRoleOverviewItem`, `AiWorkBackupItem`, `AiBackupResumeResult` vào `study_ai_models.dart`.
3. Tạo `app/lib/data/repositories/remote_ai_quota_backup_service.dart` (tích hợp `/v1/ai/quota-status`, `/v1/ai/backups`, `/resume`, `DELETE` + local backup).
4. Viết `app/test/t184_ai_quota_backup_test.dart`, chạy `flutter analyze` và `flutter test`, rồi commit/push lên `origin/main`.
