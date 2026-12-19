# Đặc tả T188 — Chat 2 Tầng Pixel, Biên Lai Ca Học & QA Tổng Hợp

## Mục tiêu & Bất biến Logic
- **Chat 2 tầng 100% giao diện pixel (bỏ hết khung kính mờ u tối hiện đại):**
  1. **Sảnh Lobby:** tìm bạn **cùng khối & cùng tổ hợp**, nhận **Ma trận mẫu**, có báo cáo/tắt tiếng.
  2. **Chat Nhóm 3 pha:** Trước ca (`T-15p..T+0`: rủ kèo/ghim Ma trận) → Trong ca đốt (**khóa chat tự do**, chỉ 3 tín hiệu 1 chạm: *"Đang tập trung"*, *"Cố lên"*, *"Nghỉ 5p"*) → Sau ca (**mở bàn trà 10p**: thả câu sai & **Cứu bồ 1 bước**).
- **Hợp đồng tuần & Vé dời ca chung:** nhóm đặt `4–5 ca/tuần`, ngưỡng ≥ 60% thành viên vào đúng cửa sổ 15p đầu; xin dời ca trước 30p (tối đa 1–2 lần/tuần); **không thưởng chuỗi nhóm cho ca kết thúc sau `23h30`**.
- **Biên lai ca học (Receipt Share Card):** in thẻ tóm tắt sau mỗi ca (giờ vào/ra, môn, ô Ma trận vừa phá giáp, số câu chốt đúng, tên bạn ngồi cùng).
- **QA & Fixbug tổng hợp cuối chuỗi `T185–T188`:** rà toàn bộ bug logic trùng lặp, lỗi mạng/offline, rò rỉ dữ liệu nhóm/cá nhân, lỗi giao diện pixel vs hiện đại, và lệch đồng bộ giữa Android Flutter · Web PWA · Godot.

## Acceptance Criteria
- **AC-1:** Chat tự do bị khóa thực sự ở cả backend và UI khi đồng hồ nhóm đang chạy (chỉ nhận 3 tín hiệu 1 chạm).
- **AC-2:** Sảnh Lobby chỉ chia sẻ khung Ma trận mẫu, không lộ file gốc/thông tin riêng.
- **AC-3:** Hợp đồng tuần, Vé dời ca chung và luật `23h30` chạy đúng ở backend + test timezone `Asia/Ho_Chi_Minh`.
- **AC-4:** Hoàn tất checklist QA/Fixbug không còn lỗi đỏ (backend pytest, BFF pytest, Web build/vitest, Flutter analyze, Godot headless).
