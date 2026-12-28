# Spec — T215: Force Update Bump, Group Friend Accept & Direct Group Matrix Upload

## Phân tích & Mở rộng
1. **Luồng dữ liệu thật:**
   - **Update:** `updateChecker.ts` + `vite.config.ts` (`CURRENT_WEB_BUILD_ID = 2026.12.28-t215`) + `sw.js` (`mindclock-ios-shell-v20`) + `services/api` `/v1/app-version` & `/v1/health` + `services/ios_web_api` `/api/v1/app-version` & `/api/v1/health` (`androidVersionName = 0.3.1`, `androidVersionCode = 4`) + `app/pubspec.yaml` (`0.3.1+4`).
   - **Kết bạn trong nhóm:** `CommitmentGroupsModal.tsx` gọi `iosApi.fetchFriendRequests()` → `respondFriendRequest(id, 'accept'|'decline')` → reload `friends`. `CommitmentGroupScreen` gọi `repository.fetchFriendRequests()` → `respondFriendRequest(id, 'accept'|'decline')` → reload `_friends`.
   - **Upload ma trận thẳng vào nhóm:** khi `scope == 'group'` và có `activeGroupId`, `handleConfirmDraft()` / `_confirmDraft()` gọi `share-to-group` ngay sau `confirm` và tải lại kho `group`.
2. **4 trạng thái UI:**
   - (a) Đang tải: khóa nút `Đồng ý`/`Từ chối` khi gửi.
   - (b) Trống: ẩn khung lời mời kết bạn khi `incoming.length == 0`.
   - (c) Lỗi/mất mạng: báo lỗi ngắn tiếng Việt, giữ dữ liệu cũ.
   - (d) Tên dài/bấm lặp: `TextOverflow.ellipsis` + cờ `_saving`/`busy`.
3. **Điểm mù / Rủi ro:**
   - Phải rebuild và deploy APK `0.3.1+4` đồng bộ với `androidVersionCode: 4` trên server để tránh vòng lặp báo cập nhật mãi.
   - Không có `CF_API_TOKEN` trên server → chỉ hướng dẫn cấu hình Cloudflare Zero Trust/WAF/Cache Rules an toàn, không tự bịa đã sửa Dashboard Cloudflare.

## Acceptance Criteria
- **AC-1:** Đồng bộ `2026.12.28-t215`, `mindclock-ios-shell-v20`, `0.3.1+4` trên Web, SW, `api`, `ios_web_api`, `pubspec.yaml` và pass test `t191`/`t173`.
- **AC-2:** `CommitmentGroupsModal.tsx` và `CommitmentGroupScreen` hiện lời mời kết bạn đến và cho phép `Đồng ý` / `Từ chối` trực tiếp.
- **AC-3:** `ExamMatrixVaultPanel.tsx` và `exam_matrix_vault_screen.dart` tự động gửi ma trận vào `activeGroupId` khi xác nhận trong tab `Nhóm học`.
- **AC-4:** Rebuild APK `0.3.1+4`, export/deploy Web PWA + `api` + `ios-web-api` + APK lên VPS `100.127.204.9`, verify `HTTP 200` + JSON `/api/v1/app-version` trả `2026.12.28-t215` & `androidVersionCode: 4`.
- **AC-5:** Pass `check_task_records.py`, commit & push `T215` lên `origin/main`.
