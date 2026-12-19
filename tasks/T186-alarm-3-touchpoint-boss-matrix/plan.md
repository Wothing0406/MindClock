# Kế hoạch triển khai — T186 (chưa code)

1. Bổ sung 2 Boss `CONG_NGHE_CN` & `CONG_NGHE_NN` vào `boss_arena_service.py` + `create_matrix_boss_encounter`.
2. Thêm API `GET /v1/matrices/{id}/forecast` và `POST /v1/matrices/{id}/checkpoint-question` (`phase=unlock|mid_check|end_test`).
3. Nối `matrixId` / `sprintDay` vào lịch hẹn báo thức cá nhân & nhóm (offline fallback dùng bộ câu đã cache).
4. Cài đặt cửa sổ `mid_check` phút 18–32 trên Desk Clock UI kèm nút `Đang làm giấy, trả lời sau`.
5. Viết test unit + integration cho 3 pha, chống spam `mid_check`, và forecast trung thực.
