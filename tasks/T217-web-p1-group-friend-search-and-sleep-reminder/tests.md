# Tests — T217

| AC | Test Case | Kết quả |
|---|---|---|
| AC-1 | Tìm & gửi lời mời kết bạn trực tiếp trong `CommitmentGroupsModal` (`<= 4` từ/nút) | PASS (`t217P1GroupFriendAndSleepReminder.test.tsx`) |
| AC-2 | Bật/Tắt nhắc ngủ trước 20 phút qua Web Notification + fallback trình duyệt chưa hỗ trợ | PASS (`t217P1GroupFriendAndSleepReminder.test.tsx`) |
| AC-3 | `Câu sai cần ôn lại` sắp xếp cũ nhất trước kèm nhãn `Ôn hôm nay` / `Sắp quên` / `Mới nhầm` | PASS (`t217P1GroupFriendAndSleepReminder.test.tsx`) |
| Build | `npx tsc -b`, `npx vitest run` (16/16 file, 46/46 test), `npm run build` | PASS (2026-12-28) |
