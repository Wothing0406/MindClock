
---

# PHẦN A. BÁO CÁO TÓM TẮT KẾT QUẢ THỰC HIỆN DỰ ÁN DỰ THI (PHỤ LỤC 4)

*(Độ dài phần tóm tắt: ~258 chữ — đạt chuẩn ≤ 300 chữ, không tính tên dự án và lĩnh vực dự thi)*

**Tên dự án dự thi:** MINDCLOCK — HỆ THỐNG BÁO THỨC THÔNG MINH KẾT HỢP ÔN TẬP CHỦ ĐỘNG VÀ KHÔNG GIAN TỰ HỌC CHO HỌC SINH TRUNG HỌC PHỔ THÔNG  
**Lĩnh vực dự thi:** Công nghệ thông tin

**Tóm tắt kết quả:**
- **Mục tiêu:** Giải quyết tình trạng hoãn báo thức buổi sáng, gián đoạn giữa việc thức dậy và bắt đầu tự học, đồng thời khắc phục hạn chế của các ngân hàng câu hỏi tĩnh lặp lại ở học sinh trung học phổ thông.
- **Phương pháp nghiên cứu:** Kết hợp khảo sát thực trạng trên 202 học sinh và phương pháp thiết kế kỹ thuật theo chu trình: xác định 6 tiêu chí an toàn – sư phạm, xây dựng kiến trúc tách biệt xử lý cục bộ trên thiết bị với dịch vụ máy chủ, tích hợp trí tuệ nhân tạo có kiểm chứng tham số và thực nghiệm kiểm thử đa tầng.
- **Quá trình thực hiện:** Nhóm thiết kế và chế tạo nguyên mẫu ứng dụng Android bằng Flutter và Kotlin native (lập lịch báo thức và dừng khẩn cấp ngoại tuyến), kết hợp máy chủ FastAPI/PostgreSQL/Redis, bộ chỉ mục 17.054 khuôn mẫu cấu trúc chương trình phổ thông phục vụ sinh đề chuẩn cấu trúc thi tốt nghiệp 2025–2027 qua Gemini AI, cùng không gian học 2D Godot 4.3 tách riêng phòng tự học một mình (hai chế độ học ngắt quãng và học chuyên sâu) và đấu trường kiến thức theo nhóm.
- **Kết quả chính:** Hệ thống vượt qua toàn bộ kiểm thử tự động trong phòng thí nghiệm (28 ca kiểm thử máy chủ, 6 bộ kiểm thử giao diện, kiểm thử đơn vị Android và xuất gói cài đặt Android 85,4 MB). Benchmark 28 lượt đánh giá AI cho thấy cấu hình tích hợp chỉ dẫn sư phạm đạt 100% đúng chuyên môn, 100% phát hiện đúng lỗi sai của học sinh và điểm sư phạm trung bình đạt 4,89–5,00/5,00.
- **Ý nghĩa/Kết luận:** Sản phẩm tạo thành chuỗi khép kín từ thức dậy đúng giờ đến rèn luyện kiến thức thực chất, bảo đảm an toàn dừng chuông cục bộ và sẵn sàng bước vào giai đoạn thử nghiệm sư phạm có kiểm soát.

---

# PHẦN B. BÁO CÁO KẾT QUẢ THỰC HIỆN DỰ ÁN DỰ THI (PHỤ LỤC 3 — DỰ ÁN KỸ THUẬT)

**TÊN DỰ ÁN:** MINDCLOCK — HỆ THỐNG BÁO THỨC THÔNG MINH KẾT HỢP ÔN TẬP CHỦ ĐỘNG VÀ KHÔNG GIAN TỰ HỌC CHO HỌC SINH TRUNG HỌC PHỔ THÔNG  
**LĨNH VỰC:** Công nghệ thông tin

---

## I. VẤN ĐỀ NGHIÊN CỨU HOẶC CẦN GIẢI QUYẾT

### 1. Đòi hỏi của thực tế và tính cấp thiết
Trong thực tế học tập của học sinh trung học phổ thông, các hoạt động thiết yếu gồm theo dõi thời khóa biểu, thức dậy đúng giờ, ôn tập kiến thức và duy trì phiên tự học thường diễn ra trên nhiều công cụ rời rạc. Ảnh chụp thời khóa biểu chỉ giúp tra cứu thụ động mà chưa tự động chuyển hóa thành nhiệm vụ học tập; đồng hồ báo thức thông thường chỉ phát âm thanh nhắc giờ mà thiếu bước chuyển tiếp sang trạng thái tỉnh táo và ôn bài.

Khảo sát thực trạng do nhóm thực hiện thu về **202 phiếu** (gồm 100 phiếu lớp 12, 99 phiếu lớp 10–11 và 3 phiếu trung học cơ sở; học sinh trung học phổ thông chiếm **98,5%**) cho thấy hai nút thắt lớn:
1. **Khó khăn khi thức dậy:** **111/202 phiếu (55,0%)** không dậy ngay được trong 5 phút đầu sau chuông (gồm 85 phiếu hoãn báo thức 1–2 lần chiếm 42,1%; 12 phiếu hoãn liên tục hoặc ngủ quên chiếm 5,9%; 14 phiếu cần người nhà gọi chiếm 6,9%).
2. **Trở ngại khi bắt đầu tự học:** Trong 200 phiếu trả lời về khó khăn tự học, có **123 phiếu (61,5%)** nêu nguyên nhân xao nhãng bởi mạng xã hội/tin nhắn, **84 phiếu** trì hoãn, **70 phiếu** chưa biết ưu tiên môn cần học và **53 phiếu** thiếu người đồng hành.

| Nội dung trả lời (Khảo sát N = 202 phiếu) | Số phiếu | Tỷ lệ |
| --- | :---: | :---: |
| Dậy ngay trong vòng 5 phút sau chuông | 91 | 45,0% |
| Bấm hoãn báo thức (Snooze) 1–2 lần | 85 | 42,1% |
| Hoãn liên tục hoặc tắt chuông rồi ngủ quên | 12 | 5,9% |
| Cần người nhà gọi mới dậy được | 14 | 6,9% |
| Lưu ảnh thời khóa biểu trên điện thoại để nhớ lịch | 134 | 66,3% |
| Dùng ứng dụng lịch/ghi chú | 37 | 18,3% |

*Bảng 1. Thống kê thói quen thức dậy và quản lý lịch học từ bộ dữ liệu khảo sát (N = 202 phiếu).*

![Biểu đồ phân tích khảo sát nhu cầu người học THPT](images/fig_01_survey_202.png)  
*Hình 1. Phân bố tính năng khiến học sinh muốn sử dụng ứng dụng nhất (N = 202 phiếu). Biểu đồ được tạo bởi phần mềm Python (Pillow) từ số liệu khảo sát do nhóm thực hiện thu thập.*

### 2. Xác định các tiêu chí kỹ thuật cho giải pháp
Từ phân tích nhu cầu thực tế và quy định an toàn trong học đường, dự án xác định **6 tiêu chí kỹ thuật bắt buộc**:

| Tiêu chí | Yêu cầu thiết kế & Kiểm chứng |
| --- | --- |
| **1. An toàn báo thức tuyệt đối** | Dừng âm thanh, rung và nút *Dừng khẩn cấp* chạy 100% cục bộ trên Android, không chờ mạng hay AI; chế độ thử thách không cho hoãn vô hạn. |
| **2. Bám sát chương trình & chống lặp** | Câu hỏi phải theo đúng khối lớp (10/11/12), cấu trúc 3 phần thi tốt nghiệp mới (QĐ 764/QĐ-BGDĐT), xoay vòng đa chuyên đề theo tuần học thực tế, không lặp đề tĩnh. |
| **3. Chẩn đoán lỗi sai sư phạm** | Phân biệt rõ đúng, sai và chưa chắc chắn; chỉ đích danh lỗi sai ở từng phương án nhiễu; cho phép nhập chữ hoặc gửi ảnh làm bài (không lưu ảnh cá nhân). |
| **4. Tách biệt Tự học & Giao lưu** | Tách rõ **Sảnh giao lưu** với **Phòng tự học một mình** (ẩn toàn bộ người lạ và chat chung), hỗ trợ đủ **Học ngắt quãng (25p/5p)** và **Học chuyên sâu (45–90p)**. |
| **5. Riêng tư & bảo mật** | Khóa API trí tuệ nhân tạo giữ hoàn toàn tại máy chủ; xác thực bằng token; dữ liệu người dùng cô lập theo chủ sở hữu; không thu thập ảnh cá nhân mặc định. |
| **6. Khả năng mở rộng & chống trùng** | Kiến trúc phân lớp rõ ràng giữa ứng dụng di động, không gian 2D và máy chủ dữ liệu; ghi nhận điểm thưởng có khóa chống trùng lặp (idempotency). |

*Bảng 2. Tiêu chí kỹ thuật và cơ chế kiểm chứng của giải pháp MindClock.*

---

## II. THIẾT KẾ VÀ PHƯƠNG PHÁP NGHIÊN CỨU

### 1. Phân tích và lựa chọn phương án kỹ thuật
Nhóm đã đối chiếu ba hướng tiếp cận trước khi chọn kiến trúc chính thức:
- **Phương án 1 (Ứng dụng di động thuần ngoại tuyến):** Không phụ thuộc mạng nhưng kho câu hỏi cố định nhanh chóng bị học thuộc và không thể phân tích lỗi sai tự luận linh hoạt.
- **Phương án 2 (Phụ thuộc hoàn toàn vào AI tạo đề từ đầu):** Đáp ứng tính mới nhưng dễ sai lệch số học, chậm khi mạng yếu và có nguy cơ làm treo báo thức buổi sáng nếu mất kết nối.
- **Phương án 3 (Kiến trúc Lai Tách Lớp — được lựa chọn):** Tách hoàn toàn **lõi cục bộ thời gian thực** (báo thức, dừng khẩn cấp, bộ đếm học tập) khỏi **dịch vụ máy chủ & AI** (đồng bộ tiến độ, phân tích thời khóa biểu, sinh đề song song kết hợp chỉ mục khuôn mẫu chuẩn hóa và kiểm tra toán học tham số).

### 2. Thiết kế kiến trúc tổng thể và nguyên mẫu
Hệ thống gồm 3 phân hệ liên kết chặt chẽ:
1. **Ứng dụng Android (Flutter + Kotlin Native):** Quản lý hồ sơ lớp/môn, lịch học, lập lịch báo thức `AlarmManager`, xác thực tài khoản và cầu nối HTTP native (`postBackendJson`) giúp giao diện nhúng WebGL2 giao tiếp trực tiếp với máy chủ mà không bị trình duyệt WebView chặn bởi chính sách CORS.
2. **Không gian học & Rèn luyện 2D (Godot Engine 4.3):** Thiết kế giao diện pixel 16-bit gồm 3 khu vực độc lập: **Sảnh Quán (`Lobby`)** thoáng gọn để hỏi cố vấn AI; **Phòng Solo (`1 mình`)** cách ly tuyệt đối với hai nhịp *Học ngắt quãng* / *Học chuyên sâu*; và **Sân Boss 9 Môn** hỗ trợ luyện tập tổ đội theo thời gian thực.
3. **Máy chủ Nghiệp vụ & Engine AI (FastAPI + PostgreSQL + Redis + Gemini API):** Chạy song song 3 luồng sinh đề chuẩn 3 phần (`Phần I: 4 phương án`, `Phần II: Đúng/Sai 4 mệnh đề`, `Phần III: Trả lời ngắn ≤ 4 ký tự`) kết hợp **chỉ mục 17.054 khuôn mẫu cấu trúc** tách lọc từ kho đề phổ thông (`neverServeVerbatim = true`, tuyệt đối không hiển thị nguyên văn đề cũ) và bộ lọc chống trùng lặp lịch sử học sinh.

---

## III. THỰC HIỆN, CHẾ TẠO VÀ KIỂM TRA

### 1. Quá trình chế tạo các phân hệ công nghệ
- **Module Báo thức & Thời khóa biểu:** Cài đặt `AlarmRingService` bằng Kotlin bảo đảm phát âm thanh, rung và dừng khẩn cấp độc lập khi thiết bị ngoại tuyến; tích hợp luồng AI đọc ảnh thời khóa biểu thành lịch nháp để học sinh rà soát và xác nhận trước khi áp dụng.
- **Module Ngân hàng Đề Động & Sửa Lỗi Sai:** Lập chỉ mục cấu trúc `406` tệp dữ liệu (**17.054 mẫu** trên 9 môn học) làm nền tham khảo cho bộ giải toán học tham số động và mô hình Gemini (`gemini-3-flash-preview`, `gemini-3.5-flash-lite`, `gemini-flash-lite-latest`). Mỗi câu hỏi khi sinh xong được trộn ngẫu nhiên vị trí phương án `A/B/C/D`, gắn nhãn nguồn minh bạch (*Gemini AI Thời Gian Thực* hoặc *Kho Backup Khuôn Mẫu + Bộ Giải Động*) và lưu vào *Sổ tay Lỗi sai* nếu học sinh làm nhầm.
- **Module Không gian Tự học & Đấu trường 2D:** Tinh gọn sảnh chính, loại bỏ các vật thể đè nền gây rối mắt; lập trình cơ chế vào Phòng Solo tự động xóa sạch danh sách người chơi khác (`0` peer), ẩn thanh chat công cộng và nút micro; đồng thời xây dựng sân khấu chiến đấu Boss 16-bit trực tiếp trên bản đồ với thanh giải đề 3 phần ở cạnh dưới màn hình.

### 2. Hình ảnh minh chứng sản phẩm thực tế

| ![Màn hình báo thức và đề xuất giờ dậy](images/t129_app_01_tab_bao_thuc_light.png) | ![Màn hình chuông thử thách và nút Dừng khẩn cấp](images/t129_app_03_morning_popup_1btn.png) | ![AI đọc thời khóa biểu từ ảnh chụp](images/screenshot_ai_timetable_applied_success.png) | ![Hồ sơ tiến độ học tập và Sổ tay lỗi sai](images/t128_07_tab_ho_so.png) |
| :---: | :---: | :---: | :---: |
| *Hình 2a. Màn hình báo thức và tính giờ dậy theo TKB.* | *Hình 2b. Chuông thử thách và nút Dừng khẩn cấp cục bộ.* | *Hình 2c. AI chuyển đổi ảnh thời khóa biểu thành lịch học.* | *Hình 2d. Hồ sơ thống kê tiến độ và lỗi sai đã khắc phục.* |

*Chú thích: Các ảnh Hình 2a–2d là ảnh chụp màn hình ứng dụng Android do nhóm thực hiện tự chụp trong quá trình kiểm thử.*

| ![Sảnh Quán thoáng gọn không vật thể thừa](images/t140_01_spacious_cafe_lobby.png) | ![Phòng Solo chế độ Học Ngắt Quãng 25p/5p](images/t140_02_solo_room_spaced_pomodoro.png) | ![Phòng Solo chế độ Học Chuyên Sâu khóa chuyên đề](images/t140_03_solo_room_deep_work_topics.png) |
| :---: | :---: | :---: |
| *Hình 3a. Sảnh Quán giao lưu sau khi tinh gọn bố cục.* | *Hình 3b. Phòng Solo cách ly hoàn toàn — Chế độ Học ngắt quãng.* | *Hình 3c. Phòng Solo — Chế độ Học chuyên sâu theo chuyên đề.* |

| ![Cố vấn AI trả lời trực tiếp qua Gemini 3 Flash](images/t140_05_ms_vy_anh_live_gemini_reply.png) | ![Đề Toán 12 sinh bởi Gemini AI kèm nhãn nguồn](images/t140_06_live_gemini_exam_generated.png) | ![Bảng chữa đề chi tiết và nút giải lại câu sai](images/t136_01_post_exam_solution_review.png) |
| :---: | :---: | :---: |
| *Hình 3d. Cố vấn AI phản hồi trực tiếp từ Gemini 3 Flash.* | *Hình 3e. Đề thi sinh thời gian thực hiển thị rõ nguồn khuôn mẫu.* | *Hình 3f. Bảng chữa đề chỉ rõ lỗi sai và hướng dẫn sửa từng bước.* |

*Chú thích: Các ảnh Hình 3a–3f là ảnh chụp màn hình chạy thực tế trên Godot Engine 4.3 (OpenGL 3.3, độ phân giải 1280×720) do nhóm thực hiện tự chụp.*

### 3. Kết quả kiểm thử hệ thống và Đánh giá độ chính xác AI
Nhóm tiến hành hai nhóm kiểm chứng độc lập: (1) kiểm thử phần mềm tự động trên toàn bộ các lớp ứng dụng, và (2) đánh giá định lượng độ chính xác sư phạm của hệ thống AI trên **28 lượt hội thoại/chấm bài có đáp án chuẩn**.

![Biểu đồ benchmark độ chính xác và chất lượng sư phạm của AI](images/fig_02_ai_benchmark_28turns.png)  
*Hình 4. So sánh độ chính xác và chất lượng sư phạm của AI MindClock giữa 4 cấu hình trên 28 lượt đánh giá. Biểu đồ được tạo bởi phần mềm Python (Pillow) từ số liệu thực nghiệm do nhóm thực hiện thu thập.*

| Chỉ số đánh giá AI (28 lượt chuẩn hóa) | Chatbot trơn | Bản cũ (v2.0.0) | Chatbot + Bộ quy tắc sư phạm (C1) | Agent + Tài liệu tham chiếu (C2, n=10) |
| --- | :---: | :---: | :---: | :---: |
| Đúng chuyên môn & pháp quy mới | 22/28 (78,6%) | 23/28 (82,1%) | **28/28 (100,0%)** | **10/10 (100,0%)** |
| Phát hiện đúng lỗi sai của học sinh | 16/18 (88,9%) | 17/18 (94,4%) | **18/18 (100,0%)** | **5/5 (100,0%)** |
| Không sửa nhầm bài làm đúng | 13/19 (68,4%) | 14/19 (73,7%) | **18/18 (100,0%)** | **6/6 (100,0%)** |
| Trung thực (không bịa số liệu/trích dẫn) | 26/28 (92,9%) | 26/28 (92,9%) | **28/28 (100,0%)** | **10/10 (100,0%)** |
| Tuân thủ đúng chế độ học tập | 16/28 (57,1%) | 14/28 (50,0%) | **27/28 (96,4%)** | **10/10 (100,0%)** |
| Rò đáp án sớm khi đang gợi ý *(thấp = tốt)* | 2/10 (20,0%) | 5/10 (50,0%) | **1/10 (10,0%)** | **0/3 (0,0%)** |
| Điểm chất lượng sư phạm TB (thang 1–5) | 3,21 | 3,18 | **4,89** | **5,00** |

*Bảng 3. Số liệu benchmark độ chính xác và hành vi sư phạm của AI MindClock.*

| Hạng mục kiểm thử kỹ thuật (05/12/2026) | Phạm vi kiểm tra | Kết quả thực nghiệm |
| --- | --- | --- |
| Máy chủ Backend & Engine AI (`pytest`) | Kiểm tra CORS, API khách, sinh đề song song 3 phần, chống lặp câu hỏi và kho 17.054 khuôn mẫu | **28/28 ca đạt (100%)** |
| Ứng dụng Flutter (`analyze` & `test`) | Phân tích tĩnh mã nguồn và kiểm thử đơn vị/giao diện ngân hàng đề đa chương, bảng chữa đề | **0 lỗi tĩnh; 6/6 bộ kiểm thử đạt** |
| Hệ điều hành Android (`Gradle Kotlin`) | Biên dịch cầu nối HTTP native, lịch báo thức `AlarmManager` và kiểm thử đơn vị | **Biên dịch & kiểm thử đạt (`BUILD SUCCESSFUL`)** |
| Đồ họa & Logic 2D (`Godot 4.3`) | Kiểm thử headless luồng Solo/Lobby/Boss và xuất gói WebGL2 | **Đạt `GODOT_HEADLESS_TEST_PASS`; gói WebGL2 43,32 MB** |
| Máy chủ Docker thực tế (PostgreSQL 16 + Redis 7) | Gọi trực tiếp endpoint hỏi đáp NPC AI và sinh đề 3 phần qua mạng thực tế | **Phản hồi thực `isFallback = false`; sinh đủ 3/3 câu AI** |
| Đóng gói cài đặt Android phát hành | Xuất tệp APK phát hành tích hợp đủ Flutter + Kotlin + Godot WebGL2 | **Xuất thành công tệp APK 85,4 MB (đã kiểm SHA-256)** |

*Bảng 4. Tổng hợp kết quả kiểm thử kỹ thuật trên các thành phần hệ thống (cập nhật ngày 05/12/2026).*

---

## IV. KẾT LUẬN, GIỚI HẠN VÀ HƯỚNG PHÁT TRIỂN

### 1. Kết luận
Dự án đã hoàn thành thiết kế và chế tạo nguyên mẫu kỹ thuật hoàn chỉnh của hệ thống **MindClock**, giải quyết đồng bộ ba bài toán: (1) gắn kết báo thức an toàn cục bộ với nhiệm vụ ôn tập chủ động; (2) khắc phục tình trạng câu hỏi tĩnh lặp lại bằng cơ chế sinh đề song song qua Gemini AI kết hợp 17.054 khuôn mẫu cấu trúc chương trình mới; và (3) tách biệt rạch ròi không gian tự học cá nhân (hai chế độ ngắt quãng và chuyên sâu) với sảnh giao lưu và đấu trường nhóm. Các kết quả kiểm thử phần mềm và benchmark AI cho thấy hệ thống vận hành ổn định, đạt độ chính xác chuyên môn cao trong điều kiện thử nghiệm có kiểm soát.

### 2. Giới hạn hiện tại và hướng phát triển
Nhóm ghi nhận trung thực các nội dung chưa kết luận ở thời điểm hiện tại: khảo sát 202 phiếu mới phản ánh nhu cầu ban đầu, chưa tiến hành thực nghiệm can thiệp dài ngày có nhóm đối chứng để chứng minh mức tăng điểm số hay cải thiện giấc ngủ trên diện rộng. Trong giai đoạn tiếp theo, nhóm sẽ:
1. Đo đạc thực địa trên nhiều dòng máy Android vật lý ở các chế độ tiết kiệm pin nghiêm ngặt và khóa màn hình dài giờ.
2. Tổ chức thử nghiệm thí điểm có phiếu đồng thuận tự nguyện trong 2–4 tuần để thu thập chỉ số thực tế (tỷ lệ dậy đúng chuông, thời lượng tự học hoàn thành, tỷ lệ sửa lỗi sai thành công).
3. Đánh giá chéo bộ đề do AI sinh trên nhiều môn học xã hội và mở rộng kiểm thử tải đồng thời cho chế độ học nhóm thời gian thực.

---

## TÀI LIỆU THAM KHẢO
1. Bộ Giáo dục và Đào tạo (2023), *Quyết định số 764/QĐ-BGDĐT về Quy định cấu trúc định dạng đề thi Kỳ thi tốt nghiệp trung học phổ thông từ năm 2025*.
2. Bộ Giáo dục và Đào tạo (2026), *Thông tư số 84/2026/TT-BGDĐT ngày 30/9/2026 ban hành Quy chế Cuộc thi nghiên cứu khoa học, kỹ thuật cấp quốc gia dành cho học sinh THCS và THPT*.
3. Dữ liệu khảo sát nhu cầu người học về thói quen thức dậy và tự học (202 phiếu thu thập từ 20/11/2026 đến 21/11/2026, lưu trữ cục bộ phục vụ đối chiếu).
4. Bộ dữ liệu nghiên cứu đề thi phổ thông VNHSGE (`17.054` mục trên 9 môn học) — sử dụng thuần túy để trích xuất chỉ mục khuôn mẫu cấu trúc tham khảo, không hiển thị nguyên văn đề gốc.
5. Tài liệu kỹ thuật chính thức của Flutter SDK, Android Developers (`AlarmManager`, `CredentialManager`), Godot Engine 4.3, FastAPI, PostgreSQL và Google Gemini API.
