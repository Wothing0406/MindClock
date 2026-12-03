# Đặc tả nhiệm vụ T101

## Vấn đề và kết quả mong muốn

1. Trên bản đồ Quán Cafe 2D, người chơi mới chỉ kéo tay hoặc bấm nút D-pad; khi **chạm thẳng vào NPC** hoặc **chạm lên sàn** chưa tự bước tới/nói chuyện, và khi đứng ở Quầy Order/Bàn Học chưa có nút tương tác mở Bảng Nhiệm Vụ/Phòng Học.
2. Trong hộp thoại `CafeNpcDialogueDialog`, người học chưa có nút **Đính kèm ảnh đề** (dù backend Gemini Vision & gateway đã hỗ trợ `imageBase64`) và chưa thấy thẻ **Tính cách & Cách hỏi hiệu quả** của từng NPC.
3. Tính cách 14 NPC chưa đồng nhất hoàn toàn giữa client offline (`DebugFixtureCafeNpcGateway`) và backend Gemini (`cafe_npc_catalog.py` / `gemini_service.py`), đặc biệt `Ms. Vy` bị lệch xưng hô và 6 NPC môn chuyên bị gộp chung 1 câu mẫu.

## Yêu cầu kiểm chứng được

| ID | Điều kiện | Hành vi hệ thống phải làm | Bằng chứng/test |
| --- | --- | --- | --- |
| AC-01 | User chạm trực tiếp lên NPC trên bản đồ 2D (trong tầm `talkReach` hoặc ngoài tầm `talkReach`) hoặc chạm điểm sàn trống | Trong tầm -> quay mặt & mở thoại ngay; ngoài tầm -> tự bước qua `stepTowards` (tôn trọng va chạm/chống cấn) tới khi vào tầm `talkReach` rồi mở thoại; chạm sàn -> đi từng nhịp an toàn | `TC-01` |
| AC-02 | User đi tới `CafeInteractionZone` (Quầy Order / Bàn Học) | Hiện nút tương tác vùng (`cafe-interact-zone-button`) dẫn mở Quầy Nhiệm Vụ hoặc Phòng Học | `TC-02` |
| AC-03 | User mở `CafeNpcDialogueDialog` | Thấy rõ thẻ **Phong cách & Tính cách**, chip gợi ý hỏi đúng môn/lớp, và nút **Đính kèm ảnh đề** (gắn `MediaPickerGateway`) không làm vỡ UI 320dp | `TC-03` |
| AC-04 | Gọi hỏi đủ **14/14 NPC** ở offline fallback (`DebugFixtureCafeNpcGateway`) và backend `_fallback_result` + `system_prompt` (`GeminiService`) với các dạng câu hỏi (`từng bước`, `kiểm tra bài`, `mẹo nhớ`) | 100% NPC trả đúng xưng hô chuẩn (`Ms. Vy` dùng `chị – em`), giữ nguyên cấu trúc 3 phần theo tính cách & môn chuyên, không rơi vào câu chung chung giống nhau | `TC-04` |

## Hợp đồng và trường hợp biên

- Giữ nguyên contract `CafeNpcGateway.askNpc` và `/v1/cafe/npc/ask`; chỉ làm giàu `system_prompt`, fallback theo vai và hỗ trợ thêm `MediaPickerGateway` optional ở client.
- Không lưu hay log `imageBase64` đề bài ra disk.
