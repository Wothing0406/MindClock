# Kế hoạch triển khai — T186

1. [x] Bổ sung 2 Boss `CONG_NGHE_CN` & `CONG_NGHE_NN` vào `THPT_SUBJECT_BOSS_ROSTER` (đủ 12 Boss) + `create_matrix_boss_encounter` & `submit_matrix_checkpoint_result` trong `boss_arena_service.py`.
2. [x] Thêm endpoint `POST /v1/matrices/{id}/checkpoint-question` (`unlock | mid_check | end_test`) và `POST /v1/matrices/{id}/checkpoint-submit` (giáp Boss + số lượt thật cho `forecast`).
3. [x] Nối API client (`fetchMatrixCheckpointQuestion`, `submitMatrixCheckpointResult`) và cửa sổ `mid_check` phút `18–32` kèm nút `Đang làm giấy, trả lời sau` (không phạt) trên `FocusShiftScreen.tsx`.
4. [x] Chạy test pytest backend và build/test Web PWA.
