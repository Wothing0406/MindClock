# Handoff — T217

- **Trạng thái:** done
- **Thay đổi:** Thêm tìm/kết bạn trực tiếp trong `CommitmentGroupsModal.tsx`, bật/tắt nhắc đi ngủ 20 phút trước + sắp xếp mức độ khẩn câu sai (`Ôn hôm nay` / `Sắp quên` / `Mới nhầm`) trong `WellbeingAndReviewPanel.tsx`.
- **Kiểm chứng:** `npx tsc -b`, `npx vitest run` (46/46), `npm run build` (2.75s), deploy VPS cùng T218.
- **Điểm tiếp tục:** Tiếp tục P2 nếu người dùng yêu cầu (tách lazy chunk `AiPracticeAndTutorScreen.tsx` / Weekly Recap).
