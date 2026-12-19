# Đặc tả T186 — Báo Thức 3 Điểm Chạm · Boss Ma Trận · Tiên Đoán Điểm

## Mục tiêu & Bất biến Logic
- **Đủ 12 Boss độc lập:** Bổ sung `CONG_NGHE_CN` và `CONG_NGHE_NN` vào `THPT_SUBJECT_BOSS_ROSTER` (`boss_arena_service.py`).
- **Mảnh giáp Boss = ô Ma trận:** Máu Boss = tổng `armor_hp` các ô Ma trận. Đốt xong ca + qua đề test phân tầng (`Dễ / Vừa / Khó`) → phá đúng mảnh giáp ô đó.
- **Vòng lặp 3 điểm chạm trên 1 ca hẹn giờ (đúng môn ngày hôm đó):**
  1. **Đầu ca (khi chuông reo):** 1 câu mở khóa ngẫu nhiên từ Ma trận môn đã hẹn để tắt chuông thử thách & bật đèn bàn (báo thức local vẫn hoạt động offline).
  2. **Giữa ca (chống treo máy, không phá flow):** tối đa **1 câu siêu gọn (20–30s)** trong khoảng phút `18–32` của ca 45–50p. Kèm nút **`Đang làm giấy, trả lời sau`** (tạm dừng cộng giờ thưởng, **không trừ điểm/mất chuỗi**).
  3. **Cuối ca (chốt kiến thức):** đề test ngắn phân tầng (`3–5 câu`, ưu tiên câu vừa vấp) cập nhật thanh máu Boss & chuyển Chặng sang ngày hôm sau.
- **Tiên đoán điểm thật (`GET /v1/matrices/{id}/forecast`):** chỉ tính dựa trên bài làm thật (`attempts >= 2` mỗi ô); nếu thiếu dữ liệu trả `insufficient_data` (`"Chưa đủ bài để dự đoán"`), cấm bịa `%`.
- **Chặng 3–7 ngày không phạt kiểu Duolingo:** nếu nghỉ 1 ngày thì tạm dừng đúng ngày đó (không "giết" chuỗi); ca sau `23h30` ghi nhận giờ học nhưng không thưởng chuỗi nhóm.

## Acceptance Criteria
- **AC-1:** Đủ 12 Boss độc lập trong `THPT_SUBJECT_BOSS_ROSTER`.
- **AC-2:** 3 điểm chạm (`unlock`, `mid_check`, `end_test`) rút đúng câu biến thể từ `matrixId` đang gắn.
- **AC-3:** Nút `Đang làm giấy, trả lời sau` không trừ điểm hay mất chuỗi; `mid_check` chỉ xuất hiện tối đa 1 lần/ca.
- **AC-4:** Forecast trả `insufficient_data` khi `< 2` lượt làm, tính đúng trọng số ô khi đủ dữ liệu.
