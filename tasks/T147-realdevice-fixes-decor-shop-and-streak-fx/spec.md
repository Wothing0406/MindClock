# Đặc tả nhiệm vụ T147

## Yêu cầu kiểm chứng được

| ID | Điều kiện | Hành vi hệ thống phải làm | Bằng chứng/test |
| --- | --- | --- | --- |
| AC-01 | Đồng hồ Solo chạy trên WebView/máy thật | Tính giờ còn lại theo `Time.get_unix_time_from_system()` (`_burn_end_unix`), về `00:00` phát `burn_clock_completed` và tự bật NPC kiểm tra | `TC-01` |
| AC-02 | Đang mở `break_check` bấm nút `Đóng` | Không cho thoát suông; tự mở `break_penalty_modal` chọn trả `-5 Xu` hoặc chịu NPC nhắc quanh bàn | `TC-02` |
| AC-03 | Trừ `-5 Xu`, mua Decor (`CafeDecorItem`), hoặc mua Khiên Chuỗi ở Godot | Lưu local + phát `emit_to_host` (`spendCafeCoins`, `buyDecorItem`, `equipDecorItem`, `buyStreakShield`) về Flutter `GuestWorkspaceViewModel` | `TC-03` |
| AC-04 | Mua & trang bị Decor Phòng Solo + Thẻ Bảo Lưu Chuỗi (`45 Xu`) | Vẽ trực quan trên bàn học Solo (`đèn ấm`, `sen đá`, `vinyl`, `mèo ngủ`), giữ trạng thái bền vững qua lần mở lại | `TC-04` |
| AC-05 | Giữ Chuỗi ở Godot & Flutter (`TodayScreen`) | Hiện `MindClockStreakFlameBanner` có nhịp lửa theo cấp Chuỗi + tiến độ mốc + số `Khiên Chuỗi` + nút mua Khiên `45 Xu` | `TC-05` |
| AC-06 | Backend `wallet_service` + Daily `05:00` AI Warmup | Giá `STREAK_SHIELD_COST_COINS = 45`; helper warmup đồng bộ các môn cốt lõi tối đa `1 lần/ngày` | `TC-06` |
