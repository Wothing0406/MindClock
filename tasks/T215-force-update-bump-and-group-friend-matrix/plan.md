# Plan — T215

1. Bump version/build ID (`2026.12.28-t215`, `mindclock-ios-shell-v20`, `0.3.1+4`) ở Web, SW, `services/api`, `services/ios_web_api`, `app/pubspec.yaml` và 2 file test liên quan.
2. Thêm hiển thị + `Đồng ý`/`Từ chối` lời mời kết bạn trong `CommitmentGroupsModal.tsx` và `CommitmentGroupScreen`.
3. Sửa `handleConfirmDraft` (`ExamMatrixVaultPanel.tsx`) và `_confirmDraft` (`exam_matrix_vault_screen.dart`) tự gửi ma trận vào `activeGroupId` khi đang ở tab `Nhóm học`.
4. Chạy `pytest`, Web PWA (`tsc -b`, `vitest`, `vite build`), Flutter (`analyze`, `test`, `build apk --release`).
5. Upload & rebuild `api`, `ios-web-api`, `ios-pwa` + APK `0.3.1+4` lên VPS, verify `/api/v1/app-version` & `/download/mindclock-android.apk`.
6. Commit & push `T215` lên `origin/main`, kèm hướng dẫn Cloudflare Zero Trust / Cache & Turnstile bypass rule cho API/APK/SW.
