# Tests & Fixbug QA Plan — T188

| TC | Maps to | Kịch bản kiểm thử & Bug thường gặp | Status |
|---|---|---|---|
| TC-1 | AC-1 | Gửi tin chat tự do khi đồng hồ nhóm đang chạy → backend trả `403 CHAT_LOCKED_DURING_FOCUS` | planned |
| TC-2 | AC-1 | Gửi 1 trong 3 tín hiệu pixel (`focusing|cheer|break5`) → truyền realtime tới cả nhóm | planned |
| TC-3 | AC-2 | Đăng Ma trận mẫu ra Lobby → kiểm payload không chứa `source_text`, email, hay ảnh gốc | planned |
| TC-4 | AC-3 | Ca kết thúc lúc `23h45` (VN) → vẫn lưu giờ học nhưng `streakBonusAwarded == false` | planned |
| TC-5 | AC-3 | Dùng quá số **Vé dời ca chung** trong tuần → từ chối lịch sự `429` | planned |
| TC-6 | AC-4 | Fixbug Regression: mất mạng giữa ca, double-click nộp đề, xoay ngang mobile `390px`, 2 tab mở cùng lúc | planned |
| TC-7 | AC-4 | Fixbug Visual: rà 0 khung kính mờ hiện đại lạc tông trong màn Quán Pixel, 0 từ kỹ thuật trên UI | planned |
