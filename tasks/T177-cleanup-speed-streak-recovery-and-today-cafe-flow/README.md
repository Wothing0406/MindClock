# T177 — Dọn Rác Repo/VPS & Tăng Tốc Tải Trang, Hồi Sinh Cảm Xúc Chuỗi Ngày (Cứu Chuỗi 24h), Tối Giản Lộ Trình Hôm Nay 3 Bước & Trật Tự Game Cafe

- **Trạng thái:** `done`
- **Owner:** AI Agent
- **Created:** 2026-12-18
- **Roadmap Slice:** R4 / Codebase Hygiene, Runtime Performance, Streak Retention Loop & Calm Daily UX

## Mục tiêu
1. Dọn sạch file build rác/APK trùng trên repo local (`~1.5 GB`) và VPS (`~16.6 GB` Docker images/build cache + APK trùng), gộp các file test task cũ chồng chéo, bật nén tĩnh `.wasm.gz`/`.pck.gz` (`gzip_static on`), cấu hình `Cache-Control: immutable` cho `/assets/*`, tách `React.lazy()` (`< 300 KB` gói đầu) và cô lập bộ đếm giây `HH:MM:SS` khỏi component cha.
2. Nâng cấp hệ thống Chuỗi ngày (`progression.py`, `/v1/streak/recover`, `StreakFlameBanner.tsx`, `mindclock_streak_badge.dart`) với 4 trạng thái cảm xúc rõ ràng (`cold_start`, `at_risk_today`, `lit_today`, `broken_recoverable`), dải lửa 7 ngày `T2..CN` và cơ chế Cứu chuỗi hôm qua trong 24h bằng Khiên Bảo Lưu hoặc 3 câu gỡ rối.
3. Tái cấu trúc màn Trang chủ trên Web và Android với thẻ dẫn đường **"Việc hôm nay (3 bước gọn)"** kèm nút **"Hôm nay bận"** (Ngày nhẹ 2 phút không ép buộc), thu gọn các khối quản lý phụ vào ngăn đóng/mở; đồng thời sắp xếp trật tự 3 chặng rõ ràng trong Game Quán Cafe (nhớ nhân vật vào thẳng quán, thanh tiến trình `1. Chọn bàn -> 2. Đốt ca -> 3. Chốt 3 câu · Xả hơi`).
