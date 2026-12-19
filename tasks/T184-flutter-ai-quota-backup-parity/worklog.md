# Nhật ký thực hiện — T184

| Vòng/ngày | Bước và bằng chứng | Giả thuyết nguyên nhân | Thay đổi | Test chạy lại | Kết luận/bước tiếp |
| --- | --- | --- | --- | --- | --- |
| 1 / 2026-12-19 | `flutter analyze` báo thiếu `idempotencyKey` ở `postJson` và sai tên class fake auth trong test. | `PersonalApiClient.postJson` bắt buộc `idempotencyKey`, `AuthSessionGateway` dùng `AuthSession`. | Truyền `idempotencyKey` trong `RemoteAiQuotaBackupService` và khớp `_FakeAuthGateway`. | `flutter analyze`: `No issues found!`. | Clean static analysis. |
| 2 / 2026-12-19 | `flutter test` trả `400` rồi `404`. | `TestWidgetsFlutterBinding` chặn HTTP thật (cần `HttpOverrides.global = null`) và `PersonalApiClient` tự ghép `/v1` vào `baseUri`. | Reset `HttpOverrides.global` trong `setUpAll` và truyền `baseUri` không có `/v1`. | `flutter test`: `+2: All tests passed!`. | Đạt 100% unit tests T184. |
