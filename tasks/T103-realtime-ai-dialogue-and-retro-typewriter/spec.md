# Đặc tả nhiệm vụ T103

## Vấn đề và kết quả mong muốn

1. Lời thoại mở màn, chốt sổ 60%, càm ràm giờ nghỉ và Quỹ Trà Sữa nếu chỉ lấy 1–3 câu cố định dễ gây nhàm chán; còn gọi Gemini trực tiếp khi bấm sẽ gây khựng 1.5–4 giây.
2. Khung thoại Vietsub hiện tại xuất toàn bộ chữ cùng lúc thay vì chạy chữ từ từ kiểu RPG cổ điển.

Sau `T103`:
- **Thoại AI Realtime Zero-Delay (`CafeRealtimeDialogueService` + `POST /v1/cafe/npc/dynamic-lines`):**
  - Pre-warm ngầm câu thoại AI đa biến thể theo `(npcId, subjectCode, gradeLevel, scenarios)` vào RAM ngay khi mở Quán Cafe / Khế ước -> sử dụng ngay trong `0ms` không trùng lặp.
  - Khi user hỏi trực tiếp NPC: hiện ngay `0ms` câu phản ứng đúng vai (`Speculative Starter`) chạy animation typewriter trong lúc chờ Gemini trả đáp án thật, rồi chuyển mượt sang câu trả lời đầy đủ.
- **Animation Vietsub Game Cổ (`RetroTypewriterVietsubBox`):**
  - Chiếu từng ký tự từ từ trên tối đa 2 dòng `<= 44` ký tự/dòng kèm con trỏ/mũi tên `▼`.
  - Tap vào khung để tua hiện đủ chữ ngay (`Tap-to-Reveal`); tôn trọng `Reduce Motion`.

## Yêu cầu kiểm chứng được

| ID | Điều kiện | Hành vi hệ thống phải làm | Bằng chứng/test |
| --- | --- | --- | --- |
| AC-01 | Render `RetroTypewriterVietsubBox` với `reduceMotion: false` | Ban đầu chỉ hiện một phần tiền tố chữ -> theo thời gian các ký tự chiếu ra từ từ tới đủ 100%; chạm vào box khi đang chiếu sẽ hiện hết ngay; với `reduceMotion: true` hiện đủ ngay lập tức | `TC-01` |
| AC-02 | Gọi `POST /v1/cafe/npc/dynamic-lines` với `npcId`, `gradeLevel`, `subjectCode`, `scenarios` | Trả về bộ biến thể thoại `<= 44` ký tự/dòng đúng tính cách vai từ Gemini (hoặc fallback đa biến thể không trùng khi offline/503) | `TC-02` |
| AC-03 | Bấm gửi câu hỏi trong `CafeNpcDialogueDialog` khi Gateway có độ trễ mạng giả lập | Hiện ngay trong `0ms` câu mở đầu đúng vai trên `RetroTypewriterVietsubBox` (không đơ trống), rồi cập nhật câu trả lời AI thật ngay khi Future hoàn tất | `TC-03` |
| AC-04 | Chuyển qua các chặng của `CafeQuestAndPactPanel` (Chốt sổ, Cầu cứu 5p, Quỹ Trà Sữa) | Toàn bộ khung thoại dùng `RetroTypewriterVietsubBox` + `CafeRealtimeDialogueService` xoay vòng biến thể tự nhiên không lặp lại y hệt ngay sau đó | `TC-04` |
