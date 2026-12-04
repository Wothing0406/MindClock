# Đặc tả nhiệm vụ — T138

## 1. Mục tiêu & Phạm vi

Nâng cấp trải nghiệm chiến đấu (`Battle Loop`) và hệ thống NPC của MindClock theo phong cách game nhập vai 16-bit có chiều sâu, giữ nguyên mọi bất biến an toàn của `AGENTS.md §3` (server quyết định sát thương/điểm/thưởng, không bán sức mạnh, sai trong game chỉ kích hoạt cơ chế HP/combo của ván đấu chứ không phạt điểm học tập/EXP đã có, NPC cá tính bộc trực nhưng tuyệt đối văn minh học đường — không xúc phạm người học).

## 2. Tiêu chí nghiệm thu (Acceptance Criteria)

- **AC-01 — Luồng Trận Đánh Boss Chuẩn Game RPG 16-Bit (Co-op Party 2–4 & Solo):**
  - Luồng 4 chặng rõ ràng: **Chọn Môn / Boss (`9+ môn THPT`) → Tạo phòng hoặc nhập mã Tổ đội (`Solo 1` hoặc `Party 2–4 người`, mã `#RAID-XXXX`) → Sẵn sàng (`Ready`) → Vào Màn hình Chiến đấu Boss chính thức**.
  - Màn hình chiến đấu hiển thị trực quan: **Thanh HP Boss (`currentHp / maxHp`)**, **Thanh HP (`100`) & Thanh Năng lượng (`MP 0..100`) của từng thành viên trong đội**, **Bộ đếm `COMBO xN`** và **Sát thương nhảy số thời gian thực** (kèm trauma shake / hit-stop hợp lý, tôn trọng Reduce Motion).
  - Cơ chế combat thời gian thực do server tính:
    - Trả lời **Đúng & Nhanh** (`elapsedMs <= critWindowMs` tính theo mốc server) tung **Đòn Chí Mạng (`CRIT 1.5x`)** + tích năng lượng `MP` nhanh; đủ `100 MP` kích hoạt **Tuyệt kỹ Tổ Đội (`ULTIMATE 2.0x`)**.
    - Trả lời **Sai** làm gãy chuỗi `Combo = 0` và Boss tung **Đòn Phản Kích (`Boss Counterattack`)** trừ HP cả đội; khi `uncertain` không phạt HP/combo oan.

- **AC-02 — Chế độ Thách Thức Đối Kháng & Đấu Nhóm (`1v1`, `2v2`, `3v3` Giao hữu thời gian thực):**
  - Hỗ trợ tạo/tham gia phòng đấu **`1v1`**, **`2v2`** hoặc **`3v3`** theo môn học THPT (`Đội Đỏ · Alpha` vs `Đội Xanh · Omega`), kiểm tra trạng thái `Sẵn sàng` và phát **chung một bộ đề QĐ 764** cho cả hai đội theo thời gian thực.
  - Server chấm điểm từng câu dựa trên **Độ chính xác (`accuracyPoints`) + Điểm tốc độ hoàn thành hợp lệ (`speedPoints` chỉ cộng khi làm đúng)**, tổng hợp điểm toàn đội thời gian thực, chốt **Đội Thắng Cuộc + MVP** và chia thưởng **EXP rèn luyện + Xu Cafe + Vật phẩm Quán mỹ thuật/hồi phục**.

- **AC-03 — Hệ thống Tính Cách NPC Sống Động (`Persona Engine`):**
  - Chuẩn hóa 4 archetype tính cách rõ rệt cho toàn bộ Chủ quán (`Minh Barista`), Người giao nhiệm vụ (`Khôi Chuyển Sinh`, `Bảo Thách Thức`), Cố vấn môn học và 10 Boss môn học:
    1. `CHEERFUL_ENTHUSIAST` (Vui vẻ nhiệt huyết)
    2. `GRUFF_WARMHEART` (Nóng tính bộc trực / càu nhàu ngoài miệng nhưng tốt bụng, tuyệt đối không xúc phạm)
    3. `CALM_SCHOLAR` (Trầm tĩnh uyên bác)
    4. `STRICT_MASTER` (Nghiêm khắc kiểu sư phụ)
  - Lời thoại của cả Gemini Live Prompt và bộ thoại phản hồi nhanh thay đổi rõ rệt theo 4+ ngữ cảnh động của người học:
    - `WIN_STREAK_HIGH` (thắng chuỗi dài / giữ nhịp đều)
    - `CONSECUTIVE_WRONG` (đang làm sai liên tục)
    - `INACTIVE_DAYS` (bỏ bê học tập nhiều ngày mới quay lại)
    - `JUST_DEFEATED_HARD_BOSS` (vừa đánh bại Boss khó)
    - Kèm lời thoại Boss khai chiến / phản đòn / tâm phục khi bại trận.
