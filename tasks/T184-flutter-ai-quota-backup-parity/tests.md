# Tests — T184

| TC | Maps to | Description | Result (2026-12-19) | Status |
|---|---|---|---|---|
| TC-1 | AC-1 | `PersonalApiClient` preserves `details` on `429 AI_QUOTA_BACKED_UP` and returns natural Vietnamese copy | Passed via real loopback `HttpServer` (`test/t184_ai_quota_backup_test.dart`) | pass |
| TC-2 | AC-2 | `AiQuotaStatus` / `AiWorkBackupItem` / `AiBackupResumeResult` parsing & `RemoteAiQuotaBackupService` strips raw image, merges server backups & resumes | Passed (`All tests passed!`) | pass |
| TC-3 | AC-3 | `flutter analyze --no-pub` on 5 files + `flutter test --no-pub test/t184_ai_quota_backup_test.dart` | `No issues found! (ran in 1.7s)` & `+2: All tests passed!` | pass |
