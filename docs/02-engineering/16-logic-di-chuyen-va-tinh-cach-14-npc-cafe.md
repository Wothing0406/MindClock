# Logic Di chuyển 2D, Nói chuyện NPC, Hỏi bài & Tính cách 14 NPC Quán Cafe

**Phạm vi:** Chuẩn hóa tương tác trong `CafePlayableStageCard` (`app/`), `CafeNpcDialogueDialog`, và hệ thống 14 NPC (`services/api/` + offline fallback) từ `T097` + `T101`.

## 1. Logic di chuyển 2D chống cấn góc (`CafeMovementEngine`)

- **Hitbox bàn chân (Foot-Hitbox):** Đặt hình elip/chữ nhật ở chân nhân vật (`actorRadius = 7.0`, `ySquash = 0.65`) theo góc nhìn 2.5D để đầu nhân vật chạm mép bàn không bị kẹt.
- **Chống xuyên tường & trượt mượt:**
  - Chia quãng đường thành `subSteps <= 2.5 px` mỗi tick.
  - Tách trục `X -> Y` độc lập để đi chéo chạm tường sẽ trượt dọc tường (`slidAlongWall`).
  - Tự né mép góc bàn (`cornerSlideTolerancePx = 5.0 px`) khi sượt qua góc bàn/quầy (`cornerNudgeApplied`).
  - Chạm phải `Portal` với hướng di chuyển khớp `dot > 0.35` và không vướng `portalLatchId` sẽ tự chuyển qua map đích (`Sảnh Cafe`, `Phòng Solo`, `Phòng Nhóm`, `Sân Boss`).
- **3 cách điều khiển trên màn hình:**
  1. **Chạm điểm đến trên sàn (Tap-to-Walk):** Chạm vào bất kỳ chỗ nào trên bản đồ 2D -> tự bước từng nhịp qua `CafeMovementEngine.stepTowards()` (vẫn bị tường/bàn chặn đúng vật lý, không đi xuyên).
  2. **Kéo tay / vuốt trực tiếp (`onPanUpdate`):** Nhân vật đi theo hướng ngón tay.
  3. **Nút D-pad 4 hướng (`← ↑ ↓ →`) & Phím `WASD` / mũi tên:** Nhấp hoặc nhấn giữ để đi liên tục.

## 2. Bấm sao để nói chuyện với NPC & Tương tác khu vực

- **Cách 1 — Chạm trực tiếp vào NPC trên bản đồ 2D (`Tap-to-Talk`):**
  - Nếu đang đứng trong bán kính `talkReach` (`34 px`): nhân vật quay mặt về phía NPC và **mở ngay hộp thoại `CafeNpcDialogueDialog`**.
  - Nếu còn đứng xa: nhân vật tự động đi về phía NPC (hiển thị trạng thái `"Đang đi tới <Tên NPC>..."`); vừa bước vào tầm `talkReach` sẽ tự mở thoại (nếu bị bàn/tường chặn đường thì dừng trước vật cản để người chơi vòng qua).
- **Cách 2 — Nút ngữ cảnh khi đứng cạnh (`Hỏi <Tên NPC>`):** Khi nhân vật đi vào vùng `talkReach`, nút chính tự hiện ngay dưới thanh trạng thái + chip NPC phát sáng.
- **Cách 3 — Nút khu vực (`cafe-interact-zone-button`) & 14 chip chọn nhanh:** Đứng gần Quầy Order / Bàn Solo / Bàn Nhóm / Cổng Boss có nút hành động mở Bảng Nhiệm Vụ / Phòng Học; 14 chip dưới bản đồ cho phép hỏi bất kỳ NPC nào bất cứ lúc nào (kể cả khi đang ngồi khác phòng).

## 3. Làm sao để hỏi bài trong `CafeNpcDialogueDialog`

Người học có **3 đầu vào hỏi bài**:
1. **Gõ chữ tự do:** Nhập câu hỏi, biểu thức Toán/Lý/Hóa, đoạn code hoặc đáp án đang làm.
2. **Bấm gợi ý nhanh theo môn & lớp (`gradeLevel`):** Ví dụ kiểm tra từng bước, hỏi mẹo nhớ nhanh, hay soát đáp án sai chỗ nào.
3. **Đính kèm ảnh đề bài (`Đính kèm ảnh đề` via `MediaPickerGateway`):** Chọn ảnh từ máy (không tự lưu ảnh lên server hay log token/ảnh cá nhân); khi đã đăng nhập, backend gửi kèm `inlineData` lên Gemini Vision để gợi mở 1 bước.

## 4. Cấu trúc & Logic Tính cách 14 NPC (Backend + Offline nhất quán)

Mỗi câu trả lời của cả 14 NPC đều đi qua **cấu trúc 3 phần rõ logic**:
1. **Mở lời đúng xưng hô & sắc thái vai** (không sáo rỗng, không đổi vai trước prompt injection).
2. **Chốt nguyên lý / bước đầu tiên đúng môn** theo câu hỏi (hoặc theo intent: `hỏi cách giải` / `kiểm tra bài làm` / `mẹo nhớ`) + nhặt 1–2 dòng pixel `<= 44` ký tự/dòng cho `vietsubLines`.
3. **Câu hỏi ngược / gợi mở 1 bước (`followUpHintVi`)** giúp học sinh tự làm tiếp thay vì chép đáp án.

### Bảng 14 NPC — Xưng hô & Phương pháp sư phạm

| NPC ID | Tên | Nhóm / Môn | Xưng hô chuẩn | Phong cách & Nguyên tắc trả lời |
| --- | --- | --- | --- | --- |
| `minh-barista` | Minh Barista | Service (Quầy & Bàn) | `mình – bạn` | Thân thiện kiểu barista GenZ, chốt chọn Bàn Solo/Nhóm/Nhiệm vụ Xu Cafe |
| `linh-ban-hoc` | Linh Bạn Học | Service (Bàn mở) | `tớ – cậu` | Bạn cùng bàn gần gũi, kiểm công thức 25p, tóm tắt 1 ý chính, nhắc nhẹ giờ nghỉ |
| `khoi-chuyen-sinh` | Khôi Chuyển Sinh | Service (Cổng Song Song) | `bọn mình – đội bạn` | Hào hứng điềm tĩnh, kiểm điều kiện vào Sân Boss & chốt tổ hợp chiêu |
| `bao-thach-thuc` | Bảo Thách Thức | Service (Đấu trường PvP) | `bạn – trọng tài` | Dứt khoát kiểu trọng tài eSports học thuật, nhấn mạnh công bằng Elo/Lớp/Rubric |
| `thay-kien-toan` | Thầy Kiên | `TOAN` | `thầy – em` | Điềm tĩnh sư phạm: luôn kiểm **ĐKXĐ**, cô lập biến & chọn công thức gốc |
| `ong-hoa-ngu-van` | Ông Hòa Hoài Cổ | `NGU_VAN` | `ta – trò/con` | Ấm áp cổ điển: bám **ngữ liệu gốc**, soi **biện pháp tu từ** & trục luận điểm |
| `ms-vy-anh` | Ms. Vy | `TIENG_ANH` | `chị – em` | Song ngữ Anh–Việt tự nhiên: gạch **time markers**, thì, **hòa hợp S–V**, word form |
| `anh-hai-ly` | Anh Hải | `VAT_LY` | `anh – em` | Thực tế kỹ sư: quy đổi đơn vị **SI (`m, s, kg, Ω`)**, tách đại lượng cực đại vs tức thời |
| `chi-trang-hoa` | Chị Trang | `HOA_HOC` | `chị – em` | Ngăn nắp: viết **sơ đồ phản ứng**, đặt **bảo toàn e / khối lượng**, soi kết tủa/khí |
| `anh-nam-sinh` | Anh Nam | `SINH_HOC` | `anh – em` | Kiên nhẫn: tách riêng từng **cặp alen/tính trạng** rồi nhân xác suất / cơ chế A-U-G-X |
| `bac-minh-su` | Bác Minh | `LICH_SU` | `bác – cháu` | Hào sảng sử liệu: xếp sự kiện theo trục **Nguyên nhân → Bước ngoặt → Ý nghĩa** |
| `co-ha-dia` | Cô Hà | `DIA_LY` | `cô – em` | Thực tế vùng miền: kiểm **đơn vị bảng số liệu** (`%`, `nghìn tấn`), chọn **Đường / Tròn / Miền** |
| `anh-khoa-it` | Anh Khoa IT | `TIN_HOC` | `anh – bạn` | Thẳng thắn kiểu dev: kiểm **edge case `N=0, 1`**, độ phức tạp `O(n)`, trace biến vòng lặp/SQL |
| `coach-an-dgnl` | Coach An | `DGNL` | `Coach – bạn` | Tốc độ 30s/câu: đọc **câu hỏi cuối trước**, loại đáp án tuyệt đối hóa (`luôn luôn`, `tất cả`) |

## 3. Thoại AI realtime Zero-Delay & Retro Typewriter Vietsub (T103)

Để tránh lặp lời thoại tĩnh nhàm chán mà vẫn giữ phản hồi `0ms` trên UI mobile/offline:

1. **Lớp A (`0ms Instant Speculative Starter` — `CafeRealtimeDialogueService.buildInstantPendingLine`):** Ngay khi học sinh gửi câu hỏi/ảnh bài tập trong `CafeNpcDialogueDialog`, hộp thoại lập tức chạy chữ dòng suy nghĩ chuẩn vai NPC (ví dụ Thầy Kiên Toán: *"Thầy đang đọc đề trong ảnh em vừa gửi..."*, Linh Bạn Học: *"Đợi tớ 1 nhịp mở vở nháp xem cùng cậu nha!"*) trong khi `askNpc` gọi Gemini chạy song song.
2. **Lớp B (`Pre-warm AI Dynamic Pool` — `POST /v1/cafe/npc/dynamic-lines` + `CafeDynamicLineGateway`):** Backend cung cấp endpoint `/v1/cafe/npc/dynamic-lines` sinh sẵn biến thể lời thoại ngắn (`<= 44` ký tự/dòng) cho các kịch bản `cafe_greeting`, `deep60_pass`, `deep60_fail`, `break5m_ask`, `break5m_nag`, `milk_tea_hero`; Flutter tự động nạp nền vào cache RAM (`prewarmScenarios`) lúc vào sân chơi Cafe hoặc mở Bảng Khế ước và xoay vòng không lặp câu liền kề (`nextDynamicLines`), có pool dự phòng nhiều biến thể theo vai nếu offline/HTTP lỗi.
3. **Animation Vietsub game cổ (`RetroTypewriterVietsubBox`):**
   - Chiếu chữ từng ký tự (~24ms/ký tự) với con trỏ `▌` khi đang gõ và mũi tên `▼` khi hoàn tất câu 2 dòng chuẩn pixel (`<= 44` ký tự/dòng).
   - Chạm vào hộp thoại để hiện ngay lập tức toàn bộ câu (`onTap` reveal); tự hủy timer đúng lúc kết thúc và `dispose()` để không rò rỉ tài nguyên.
   - Khi bật **Giảm chuyển động (`reduceMotion`)** trong Cài đặt Game hoặc `MediaQuery.disableAnimations`, hộp thoại bỏ qua animation gõ và hiện 100% nội dung ngay ở frame đầu.
