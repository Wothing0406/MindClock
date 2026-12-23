```markdown
# WORKFLOW HỆ THỐNG MINDCLOCK (RÚT GỌN • CHUẨN BỐ CỤC)

```mermaid
%%{init: {'theme': 'base', 'flowchart': {'curve': 'linear', 'nodeSpacing': 35, 'rankSpacing': 45}, 'themeVariables': {'fontFamily': 'Times New Roman, serif', 'fontSize': '20px', 'primaryColor': '#F8FAFC', 'primaryBorderColor': '#1E293B', 'lineColor': '#1E293B'}}}%%
flowchart TD
    U["1. ĐA NỀN TẢNG (ANDROID • WEB • iOS)\nĐăng nhập → Lớp/Môn → Tải TKB tuần → Xác nhận lịch"]

    U --> L["2A. CỤC BỘ THIẾT BỊ\nHẹn giờ chính/phụ • Dừng khẩn cấp\nKhởi động 60s • Đếm giờ 25p/45p"]
    U --> S["2B. MÁY CHỦ ĐỒNG BỘ\nTài khoản • Khớp tuần học GDPT 2018\nĐiều phối 2D & Đấu Boss 10 môn"]

    L <-->|"Đồng bộ"| S

    subgraph CORE["3. LÕI CÁ NHÂN HÓA HỌC TẬP"]
        direction LR
        AI["3A. TRỢ LÝ AI\nGợi mở 3–4 bước\nKhông giải hộ"]
        EXAM["3B. LUYỆN ĐỀ QĐ 764\n17.054 khuôn mẫu • Đồ thị 1–1\n4 bậc khó • Bỏ câu dễ"]
        PROF["3C. HỒ SƠ & SỔ CÂU SAI\nĐiểm mạnh/yếu • Ôn 60/40\nChống khoanh lụi < 2,5s"]
        AI -.->|"Chủ đề hỏi"| EXAM
        PROF -.->|"Lỗ hổng 60/40"| EXAM
    end

    S --> CORE
    L --> SPACE["4. KHÔNG GIAN 2D & ĐẤU BOSS 10 MÔN\nPhòng Solo riêng • Phòng Nhóm (tắt cam/mic) • Kiểm tra 90s → Cập nhật Chuỗi & Đề hôm sau"]
    CORE --> SPACE
```

| Chặng | Nơi xử lý | Luồng chính (rút gọn) |
| :--- | :--- | :--- |
| **1. Khởi tạo** | **Android • Web • iOS** | Đăng nhập → Chọn lớp/môn → Tải ảnh TKB → Xác nhận lịch (iOS thêm MH chính + Lịch & 6 Phím tắt). |
| **2. Hẹn giờ & Đếm** | **Cục bộ thiết bị** | Hẹn giờ chính/phụ → Dừng khẩn cấp không chờ mạng → Mở câu 60s đúng môn → Đếm ca 25p/45p. |
| **3. Cá nhân hóa** | **Máy chủ & AI** | Khớp tuần học GDPT 2018 → Trợ lý AI gợi mở 3–4 bước + Sổ Câu Sai 60/40 → Sinh đề QĐ 764 & đồ thị 1–1. |
| **4. Học 2D & Boss** | **Không gian 2D** | Phòng Solo tách riêng / Phòng Nhóm tắt cam-mic → Kiểm tra cuối ca 90s → Đấu Boss 10 môn & cập nhật lộ trình. |
```
