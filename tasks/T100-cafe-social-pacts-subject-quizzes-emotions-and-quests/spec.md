# Đặc tả nhiệm vụ T100

## Vấn đề và kết quả mong muốn

Người học cần thấy rõ mục đích quay lại hàng ngày trong MindClock Study Cafe:
1. Câu hỏi kiểm tra chốt sổ / cầu cứu 5p / học nhóm phải **đúng môn học & đúng lớp THPT (10/11/12)** của học sinh thay vì chỉ 4 câu mẫu cứng.
2. Trải nghiệm **3 luồng Khế ước Vui & Quỹ Trà Sữa Bàn Học ("Gánh đồng đội >= 80%")** phải trực quan ngay trong StudySpace & CafeHub, có mua chuộc nhẹ nhàng bằng **Xu Cafe** (`5 Xu` Bạc Xỉu, `3 Xu` Bánh sừng bò, `2 Xu` Quỹ Trà Sữa) và lời thoại pixel `<= 44` ký tự/dòng.
3. **Cảm xúc nhân vật** thay đổi trực tiếp theo diễn biến học tập (`neutral`, `focused`, `proud`, `happy`, `pleading`, `nagging`, `relieved`, `heroic_save`).
4. **Cơ chế kiếm tiền (`Xu Cafe`) & Bảng Nhiệm Vụ** thưởng minh bạch cho hành vi tích cực (**Dậy đúng giờ**, **Chăm vào phòng học**, **Vượt đề 60%**, **Gánh đồng đội**), chống cộng trùng trong ngày.
5. Hoàn chỉnh bài content truyền thông **Học Nhóm × Contrarian** trong docs chuẩn.

## Phạm vi

- **Trong phạm vi:**
  - Tài liệu `docs/01-product/12-khe-uoc-vui-va-bang-nhiem-vu-cafe.md` (gồm cả chiến dịch *Học Nhóm × Contrarian*).
  - Domain models `cafe_pact_quest_models.dart` + `CafeSubjectQuizService` (rút câu theo `subjectCode` + `gradeLevel` 10/11/12 + bổ sung câu GDPT 2018).
  - Lưu trữ `CafeEconomyState` trong `GuestWorkspace` + `GuestWorkspaceViewModel` (idempotency thưởng dậy đúng giờ, chăm vào phòng học, quest board, chi tiêu Xu Cafe).
  - UI Bảng Nhiệm Vụ, Khế ước 3 luồng & Cảm xúc nhân vật gắn tại `CafeHubScreen`, `StudySpaceScreen`, `MeGuestScreen` và tự động tick dậy đúng giờ từ `MindClockShellScreen`.
- **Ngoài phạm vi:**
  - Chưa thêm bảng SQL mới trên FastAPI backend (giữ offline-first local scope qua `GuestWorkspace` theo từng `ownerScopeKey`; không chạm báo thức OS/Kotlin).
  - Không đổi logic chấm EXP/RP chính thức của PvP (`PvpGateway`) và không dùng Xu Cafe mua sức mạnh PvP.
- **Tài liệu chuẩn:** `docs/01-product/12-khe-uoc-vui-va-bang-nhiem-vu-cafe.md`, `AGENTS.md §3`.

## Yêu cầu kiểm chứng được

| ID | Điều kiện | Hành vi hệ thống phải làm | Bằng chứng/test |
| --- | --- | --- | --- |
| AC-01 | User chọn `gradeLevel` (`Lớp 10`/`Lớp 11`/`Lớp 12`) và `subjectCode` (`math`/`literature`/`english`/...) | Rút đúng bộ đề **3 câu Chốt sổ** hoặc **1 câu Cầu cứu 5p** ưu tiên khớp 100% môn + lớp; mọi dòng thoại `wrapPixelLines44` có độ dài `<= 44` ký tự | `TC-01` |
| AC-02 | User hoàn thành Chốt sổ Chuyên sâu (`deep60`) đạt `>= 60%` (`>= 2/3`) | Nhận `+15 Xu Cafe`, nhân vật chuyển cảm xúc `proud`, câu thoại chốt sổ khích lệ; nếu `< 60%`, NPC chuyển `pleading` và cho chọn **Giải gỡ 1 câu** hoặc **Mời Bạc Xỉu (`5 Xu`)** -> `relieved` | `TC-02` |
| AC-03 | User bật Khế ước Ngắt quãng 5p nghỉ (`intervalBreak5m`) và trả lời sai | NPC chuyển `nagging` xoay vòng 3 câu càm ràm vui (`<= 44` ký tự/dòng); trả `3 Xu` bánh sừng bò hoặc tắt nghỉ ngắt càm ràm tức thì -> `relieved`; trả lời đúng -> `+5 Xu`, `happy` | `TC-03` |
| AC-04 | User chạy Quỹ Trà Sữa Bàn Học (`milkTeaGroupFund`) khi có 1 bạn `< 60%` và có đồng đội `>= 80%` | Hiện nút **Gánh đồng đội (1 câu gỡ)**; giải đúng câu gỡ bảo toàn Quỹ Trà Sữa + quán khao `+6 Xu`, cảm xúc chuyển `heroic_save` và hoàn thành Quest tuần `weekly_milk_tea_hero` | `TC-04` |
| AC-05 | User hoàn thành báo thức sáng (`wake`) hoặc phiên học tập trung (`>= 5p`), rồi mở Bảng Nhiệm Vụ | Tự động cộng thưởng Xu đúng định mức (`+10` / `+15` Dậy đúng giờ; `+8` Chăm vào phòng học) không trùng trong ngày (idempotent), tích tiến độ Quest và cho phép Claim thưởng 1 lần, persist JSON qua `GuestWorkspace` | `TC-05` |
| AC-06 | Mở UI trên `CafeHubScreen`, `StudySpaceScreen`, `MeGuestScreen` ở màn hình hẹp `320dp` | Hiển thị Xu Cafe, 8 trạng thái cảm xúc nhân vật, Bảng nhiệm vụ & Khế ước 3 luồng không lỗi layout/overflow | `TC-06` |

## Hợp đồng và trường hợp biên

- `GuestWorkspace` `schemaVersion` giữ tương thích ngược (nếu JSON cũ chưa có `cafeEconomy` thì mặc định `CafeEconomyState.initial()` với `20 Xu Cafe` khởi đầu để trải nghiệm Quỹ Trà Sữa ngay).
- Chi tiêu Xu khi số dư không đủ (`< 5` hoặc `< 3` hoặc `< 2`) bị từ chối nhẹ nhàng và vẫn cho giải gỡ 1 câu hoặc tạm tắt (không bao giờ kẹt học sinh).
- Offline 100%: toàn bộ đề theo môn/lớp, Khế ước 3 luồng, Quỹ Trà Sữa mô phỏng/nhóm và Bảng Nhiệm Vụ chạy offline ngay trên máy.

## Quyết định/mâu thuẫn

- `SoloTrainingQuestionBank` được giữ nguyên số câu gốc để không phá vỡ các unit test hiện tại đang kiểm danh sách tĩnh của Đấu trường; bộ câu bổ sung chuẩn GDPT 2018 cho đủ Lớp 10–12 mọi môn đặt trong `CafeSubjectQuizService` kết hợp kế thừa `SoloTrainingQuestionBank`.
