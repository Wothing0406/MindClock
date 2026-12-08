# Đặc tả nhiệm vụ — T155

## [Phân tích & Mở rộng] (Theo `AGENTS.md §3`)

### 1. Luồng dữ liệu thật (`Input -> Xử lý -> Lưu / Trả về`)
- **Tự động nối Phím tắt & Thông báo iPhone PWA:**
  - *Input:* Người dùng bấm đặt chuông / nhận kèo hoặc bấm **"Cài & Nối tự động"** / **"Bật thông báo"** trên `apps/ios-pwa`.
  - *Xử lý:* `ios_web_api` sinh URL `shortcuts://run-shortcut?name=MindClock_Alarm&input=text&text=HH:MM|Nhãn|USER_ID|CALLBACK_URL` (kèm endpoint `GET /api/v1/alarms/{id}/calendar.ics` có `VALARM` âm thanh cho người chưa cài Phím tắt và `GET /api/v1/shortcuts/recipe` trả kịch bản tự động). Khi Phím tắt chạy xong và mở lại `CALLBACK_URL` (`/?shortcutConfirmed=1&alarmId=...`), PWA tự gọi `POST /api/v1/alarms/{id}/ios-status` chuyển sang `synced`. Với thông báo, sự kiện WebSocket (`group_schedule_invited`, `group_pot_updated`, `mistake_bounty_created`, `mistake_bounty_rescued`, `member_awake_completed`) đẩy qua `sw.js` `registration.showNotification(...)` + danh sách thông báo có trạng thái đã đọc trong app.
- **Lát 1 (Chọn chuyên đề đầu ca → Khóa chat → Chốt Ca 3 câu 90 giây):**
  - *Input:* Chọn `subjectCode` + `topicId` + `plannedMinutes` trước khi bấm **"Vào ca học"** trên PWA, Android `CafeBurnClockDock` hoặc Godot Cafe.
  - *Xử lý:* `POST /api/v1/focus-shifts/start` (và `/v1/focus-shifts/start`) tạo bản ghi `focus_shift_sessions` (`state='running'`) và trả kèm gói 3 câu chốt ca đúng chuyên đề đã lọc đáp án. Trong suốt thời gian `running`, khung chat ở Godot Cafe (`input_cafe_chat` / `btn_send_chat`), Android và PWA bị khóa cứng. Khi hết giờ, ca chuyển sang `checkout_pending` mở đồng hồ đếm ngược **90 giây** làm **3 câu chốt ca**:
    - Đúng `>= 2/3` câu trong `<= 90s`: cộng **100% Phút Học Thật + 100% Xu ca học** vào `user_wallets`, `wallet_ledgers` (idempotent) và `topic_progress`.
    - Đúng `1/3` câu: cộng **50% Phút Học Thật + 50% Xu**.
    - Quá `90s` hoặc `0/3` / bỏ qua: cộng **`0` phút & `0` Xu** (chặn triệt để treo máy cày giờ ảo).
- **Lát 2 (Hũ Kèo 20 Xu & Bảng Cứu Bồ Lỗi Sai `+15 Xu`):**
  - *Input:* Tạo lịch hẹn nhóm hoặc bấm **"Nhận kèo · Góp 20 Xu"**; đăng câu vừa làm sai lên nhóm hoặc bấm **"Cứu bồ (+15 Xu)"** giải câu của bạn cùng nhóm.
  - *Xử lý:*
    - *Hũ Kèo:* Transaction ACID trừ `20 Xu` từ `user_wallets` (ghi `wallet_ledgers` key `pact_stake:{schedule_id}:{user_id}`) và cộng `+20 Xu` vào `group_study_schedules.pot_total_coins`. Khi thành viên hoàn thành bài báo thức/ca học nhóm trong ngày, hệ thống hoàn `20 Xu` gốc + thưởng hoàn thành kèo (`+10 Xu`, key `pact_payout:{schedule_id}:{user_id}:{local_date}`).
    - *Bảng Cứu Bồ:* Lưu vào `group_mistake_bounties` (`status='open'`, `reward_coins=15`). Khi thành viên khác (`rescuer_user_id != author_user_id`) gửi đáp án + lời giải ngắn (`>= 8` ký tự), server chấm đáp án thật và khóa dòng chống race condition; nếu đúng mới chuyển `status='rescued'`, cộng `+15 Xu` vào `user_wallets` của người cứu và phát thông báo realtime cho tác giả.

### 2. Bốn trạng thái UI bắt buộc
- **(a) Đang tải:** Khung skeleton sáng cho Hub/Ca học/Bảng cứu bồ; khóa nút kèm chữ ngắn (`Đang mở ca...`, `Đang góp kèo...`, `Đang chấm...`).
- **(b) Chưa có dữ liệu:** Nhóm chưa có câu cầu cứu hiện *"Chưa có câu hỏi nào cần cứu trong nhóm"*; chưa có thông báo hiện *"Chưa có thông báo mới"*; chưa chọn chuyên đề thì nút *"Vào ca học"* nhắc chọn 1 chuyên đề rõ ràng.
- **(c) Lỗi / mất mạng:** Banner ấm kèm nút **"Thử lại"**; khi mất mạng giữa lúc hết ca hoặc tắt chuông sáng, dùng bộ 3 câu lưu sẵn trên máy (`offlineStore` / `SoloTrainingQuestionBank`) và xếp hàng đồng bộ bù có `Idempotency-Key`.
- **(d) Dữ liệu dài / bấm liên tục:** Cắt tràn `ellipsis` cho biệt danh, tên nhóm, tên chuyên đề; chặn bấm đúp bằng cờ `busyActionId` / `_saving` + `Idempotency-Key` + `UniqueConstraint` ở PostgreSQL.

### 3. Điểm mù / Rủi ro & Cách xử lý
1. **Không đủ 20 Xu khi nhận kèo nhóm:** Kiểm tra số dư ở boundary; nếu `< 20 Xu`, trả thông báo thân thiện *"Cần 20 Xu để góp Hũ Kèo (hiện có X Xu)"* và giữ nguyên ví không bị âm, đồng thời cho phép trưởng nhóm chọn kèo `0 Xu` khi mời bạn mới.
2. **Hai bạn cùng bấm "Cứu bồ (+15 Xu)" một câu hoặc tự cứu bài của chính mình:** Chặn `rescuer_user_id == author_user_id` ở boundary (`422 SELF_RESCUE_FORBIDDEN`) và kiểm tra điều kiện `status == 'open'` nguyên tử trong transaction DB để chỉ người giải đúng đầu tiên nhận `+15 Xu`.
3. **Giới hạn iOS Safari với thông báo & Phím tắt:** `Notification.requestPermission()` chỉ hoạt động khi gọi trực tiếp trong sự kiện chạm của người dùng trên bản đã Thêm ra Màn hình chính (`standalone`); trên Safari thường hiện rõ chỉ dẫn 1 bước đưa ra MH chính thay vì gọi ngầm gây lỗi im lặng.

## Yêu cầu kiểm chứng được

| ID | Điều kiện | Hành vi hệ thống phải làm | Bằng chứng/test |
| --- | --- | --- | --- |
| AC-01 | Clean Web (`apps/ios-pwa`, `services/ios_web_api`) theo `poteto/how` & `AGENTS.md` | Tái sử dụng component câu hỏi chung (`QuestionFields`), xóa dead helpers/comment thừa (`/no-comments`), đẩy kiểm tra dữ liệu ra boundary, 0 nhãn kỹ thuật bị cấm trên UI | TC-01 |
| AC-02 | Luồng tự động nối Phím tắt iPhone & Thông báo rõ ràng | Payload Phím tắt kèm `callbackUrl` tự xác nhận `synced`, có tải lịch chuông `.ics` dự phòng + mở nhanh `shortcuts://create-shortcut`, và Trung tâm Thông báo hiển thị đúng trạng thái quyền + bắn thông báo qua `sw.js` & banner realtime | TC-02 |
| AC-03 | Lát 1: Chọn chuyên đề đầu ca → Khóa chat → Chốt Ca 3 câu (90 giây) | Bắt buộc có chuyên đề đầu ca; khóa hoàn toàn gửi chat khi đồng hồ đang chạy; hết ca phải giải 3 câu trong 90 giây mới cộng đủ Phút Học Thật & Xu trên Backend, PWA, Android và Godot Cafe (`0/3` hoặc bỏ cuộc = `0` phút, `0` Xu) | TC-03 |
| AC-04 | Lát 2: Hũ Kèo 20 Xu & Bảng Cứu Bồ Lỗi Sai (`+15 Xu`) | Tạo/Nhận kèo nhóm trừ `20 Xu` góp vào Hũ Kèo chung và thưởng lại khi hoàn thành trong ngày; đăng câu sai lên nhóm, bạn cùng nhóm giải đúng + ghi lời giải ngắn nhận `+15 Xu`, chặn tự cứu bài mình và chặn nhận trùng | TC-04 |
| AC-05 | Kiểm thử & build thực tế đa nền tảng | `pytest` (`ios_web_api` + `services/api`), `vitest` + `tsc && vite build` (`ios-pwa`), `flutter analyze` + `flutter test` (`app`), Godot headless check và `check_task_records.py` / `check_docs_links.py` đều PASS | TC-05 |
