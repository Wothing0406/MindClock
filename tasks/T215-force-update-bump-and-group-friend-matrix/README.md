# T215 — Bump Force Update (Web/SW/Android 0.3.1+4), Duyệt Kết bạn trong Nhóm & Upload Ma trận thẳng vào Nhóm

- **Trạng thái:** `done`
- **Ngày tạo:** 2026-12-28
- **Phụ trách:** MindClock Agent

## Mục tiêu
1. Bump đồng bộ phiên bản phát hành để app cũ tự nhận bản cập nhật & xóa cache Service Worker: `2026.12.28-t215`, `mindclock-ios-shell-v20`, Android `0.3.1+4` (rebuild & deploy APK khớp `androidVersionCode: 4`).
2. Thêm luồng **Lời mời kết bạn (Đồng ý / Từ chối)** ngay trong màn **Nhóm giữ chuỗi** (Web `CommitmentGroupsModal.tsx` & Flutter `CommitmentGroupScreen`), sau khi đồng ý tự nạp lại danh sách bạn bè để mời vào nhóm.
3. Sửa luồng **Upload Ma trận đề cương trong tab Nhóm học** (`ExamMatrixVaultPanel.tsx` & `exam_matrix_vault_screen.dart`): xác nhận xong tự động gửi thẳng vào `activeGroupId` và giữ nguyên ở tab `Nhóm` thay vì đá về `Cá nhân`.
4. Rà cấu hình Cloudflare Tunnel / Zero Trust & header `Cache-Control` (liệt kê rõ các rule Dashboard cần bật vì không có `CF_API_TOKEN`).
