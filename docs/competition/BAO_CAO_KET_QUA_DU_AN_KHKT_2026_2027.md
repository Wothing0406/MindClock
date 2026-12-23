---

# PHẦN A. BÁO CÁO TÓM TẮT KẾT QUẢ THỰC HIỆN DỰ ÁN DỰ THI (PHỤ LỤC 4)

*(Độ dài phần tóm tắt: 296 chữ — đạt chuẩn ≤ 300 chữ, không tính tên dự án và lĩnh vực dự thi)*

**Tên dự án dự thi:** MINDCLOCK — HỆ THỐNG BÁO THỨC TỈNH NÃO, QUÁN HỌC 2D GIỮ CHUỖI NHÓM VÀ ÔN TẬP CÁ NHÂN HÓA CHO HỌC SINH TRUNG HỌC PHỔ THÔNG  
**Lĩnh vực dự thi:** Công nghệ thông tin

**Tóm tắt kết quả:**
- **Mục tiêu:** Giải quyết bài toán mất kiểm soát thời gian tự học của học sinh trung học phổ thông: hoãn báo thức sáng, chuyển qua lại giữa nhiều ứng dụng dễ lạc sang mạng xã hội, tự học một mình nhanh nản và ôn đề tĩnh lặp lại không khắc phục được phần hay sai.
- **Phương pháp:** Khảo sát 202 học sinh kết hợp thiết kế thực nghiệm theo chu trình: xác lập 6 tiêu chí an toàn – sư phạm, tách phần báo thức chạy độc lập trên điện thoại khỏi phần luyện đề – cố vấn trực tuyến, rồi kiểm chứng thực tế.
- **Quá trình thực hiện:** Xây dựng ứng dụng Android và web gồm bốn mạch trải nghiệm: báo thức sáng 60 giây tỉnh táo kèm chuông hẹn nhóm và quét ảnh thời khóa biểu; Quán học 2D ấm sáng tách người lạ có cố vấn từng môn nói tiếng Việt kèm phụ đề; bộ đề 3 phần đổi số từ 17.054 khuôn mẫu kèm hình vẽ trực quan, Sổ Lỗi và chống khoanh bừa; cùng Đấu Boss 9 môn, đua tốc độ và hệ thống Danh hiệu – Huy hiệu hành vi, Xu học trang trí góc bàn và Khiên bảo vệ chuỗi giúp ghi nhận và duy trì kỷ luật học thật.
- **Kết quả:** Đối chứng 28 tình huống cho thấy cố vấn AI đạt 100% đúng chuyên môn, 100% bắt đúng lỗi sai, giảm lộ đáp án còn 0%–10% và đạt 4,89–5,00/5,00 điểm sư phạm; ứng dụng chạy thực tế ổn định trên toàn bộ kịch bản kiểm chứng.
- **Kết luận:** Sản phẩm gom trọn một ngày tự học vào một ứng dụng nhất quán, giúp học sinh làm chủ thời gian và sẵn sàng thử nghiệm sư phạm có kiểm soát.

---

# PHẦN B. BÁO CÁO KẾT QUẢ THỰC HIỆN DỰ ÁN DỰ THI (PHỤ LỤC 3 — DỰ ÁN KỸ THUẬT)

**TÊN DỰ ÁN:** MINDCLOCK — HỆ THỐNG BÁO THỨC TỈNH NÃO, QUÁN HỌC 2D GIỮ CHUỖI NHÓM VÀ ÔN TẬP CÁ NHÂN HÓA CHO HỌC SINH TRUNG HỌC PHỔ THÔNG  
**LĨNH VỰC:** Công nghệ thông tin

---

## I. VẤN ĐỀ NGHIÊN CỨU HOẶC CẦN GIẢI QUYẾT

### 1. Nỗi đau thực tế của học sinh THPT: Không thiếu tài liệu, mà đang mất kiểm soát thời gian
Học sinh trung học phổ thông hiện nay có rất nhiều nguồn bài giảng và đề thi trên mạng, nhưng trở ngại lớn nhất ảnh hưởng trực tiếp tới kết quả học tập lại nằm ở **cách vận hành quỹ thời gian mỗi ngày**:

- **Vỡ nhịp ngay từ buổi sáng:** Đồng hồ báo thức thông thường chỉ reo âm thanh mà không tạo bước chuyển sang trạng thái tỉnh táo, khiến học sinh dễ bấm hoãn liên tục rồi ngủ quên.
- **Thời gian buổi tối bị xé vụn vì phải nhảy qua 4–5 công cụ rời rạc:** Thời khóa biểu nằm trong thư viện ảnh chỉ để xem thụ động, đồng hồ đếm giờ mở ở một ứng dụng khác, bài luyện tập ở trên trang web, còn khi vướng bài lại mở công cụ trò chuyện khác. Mỗi lần chuyển ứng dụng là một lần tin nhắn và mạng xã hội cắt ngang sự tập trung.
- **Ngồi vào bàn lâu nhưng hiệu quả thấp:** Học một mình dễ thấy cô đơn và bỏ cuộc sớm; kho đề tĩnh trên mạng dễ học thuộc đáp án và hay thiếu hình vẽ minh họa ở các bài đồ thị, hình không gian; trong khi nhiều bạn mất hàng giờ ôn lại phần đã nắm chắc mà chỗ hay sai vẫn lặp lại ở lần kiểm tra sau.

Khảo sát thực trạng do nhóm thực hiện thu về **202 phiếu hợp lệ** (gồm 100 phiếu lớp 12, 99 phiếu lớp 10–11 và 3 phiếu trung học cơ sở; học sinh trung học phổ thông chiếm **98,5%**) xác nhận rõ các nút thắt thời gian này:
1. **Khó khăn khi thức dậy:** **111/202 phiếu (55,0%)** không dậy ngay được trong 5 phút đầu sau chuông (gồm 85 phiếu hoãn báo thức 1–2 lần chiếm 42,1%; 12 phiếu hoãn liên tục hoặc ngủ quên chiếm 5,9%; 14 phiếu cần người nhà gọi chiếm 6,9%).
2. **Đứt gãy khi tự học (N = 200 phiếu trả lời đầy đủ):** **123 phiếu (61,5%)** bị mạng xã hội và tin nhắn làm xao nhãng; **84 phiếu (42,0%)** trì hoãn đến sát giờ ngủ; **70 phiếu (35,0%)** chưa biết ưu tiên môn cần học; **53 phiếu (26,5%)** thiếu bạn học đồng hành; và **134/202 phiếu (66,3%)** đang lưu thời khóa biểu dưới dạng ảnh chụp rời rạc trên điện thoại.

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

### 2. Xác định 6 tiêu chí cốt lõi cho giải pháp
Từ dữ liệu khảo sát và yêu cầu an toàn trong môi trường học đường, dự án chốt **6 tiêu chí bắt buộc**:

| Tiêu chí | Yêu cầu thiết kế & Kiểm chứng |
| --- | --- |
| **1. An toàn báo thức và hẹn giờ độc lập** | Chuông báo thức sáng và chuông hẹn giờ học nhóm chạy hoàn toàn cục bộ trên máy, hoạt động kể cả khi tắt mạng. Âm lượng tăng dần và tự tắt an toàn sau tối đa 15 phút nếu không tương tác; chế độ thử thách không cho bấm hoãn hay tắt miễn phí. |
| **2. Trả lại sự tập trung, tách biệt giao lưu** | Không gian tự học 2D tách rõ phòng học một mình với bàn học nhóm bạn quen (**0 người lạ**); tự động thu gọn khung trò chuyện và yếu tố gây nhiễu khi đồng hồ bắt đầu chạy; có kiểm tra cuối phiên để tránh tình trạng mở đồng hồ để đó không học. |
| **3. Ôn tập đúng trọng tâm, đủ hình vẽ, chống học vẹt** | Đề luyện bám sát cấu trúc 3 phần kỳ thi tốt nghiệp THPT mới (chọn 1 đáp án, đúng/sai 4 ý, điền đáp số), tự đổi số liệu mỗi lượt từ bộ chỉ mục cấu trúc, tự vẽ hình minh họa trực quan cho bài cần đồ thị/không gian/bảng biến thiên và tập trung làm lại đúng dạng hay sai của từng môn. |
| **4. Hỗ trợ sư phạm chuẩn mực, không giải hộ** | Cố vấn theo từng môn chỉ gợi mở từng bước giúp học sinh tự tìm cách làm thay vì đọc sẵn đáp án; hỗ trợ giọng nói tiếng Việt kèm phụ đề để dễ tiếp thu mà vẫn thân thiện với môi trường yên tĩnh. |
| **5. Thi đua công bằng, đo tiến bộ thật** | Kết hợp giữ chuỗi cá nhân, giữ chuỗi nhóm, Đấu Boss 9 môn và đua tốc độ giải đề gắn liền với bài làm thật; chống khoanh bừa siêu nhanh nhưng không phạt oan khi gặp lỗi mạng; không bán sức mạnh, không quảng cáo rác. |
| **6. Riêng tư, minh bạch và ngôn ngữ gần gũi** | Không lưu ảnh chụp bài làm mặc định; bảo vệ dữ liệu theo từng tài khoản; toàn bộ giao diện người học dùng ngôn ngữ tiếng Việt đời thường, dễ hiểu, không lẫn thuật ngữ kỹ thuật hay mã hệ thống. |

*Bảng 2. Sáu tiêu chí thiết kế và kiểm chứng của hệ thống MindClock.*

---

## II. THIẾT KẾ GIẢI PHÁP VÀ PHƯƠNG PHÁP NGHIÊN CỨU

### 1. Lựa chọn hướng giải quyết
Nhóm đã đối chiếu ba phương án trước khi thiết kế sản phẩm:
- **Phương án 1 (Ứng dụng thuần ngoại tuyến):** Ổn định khi mất mạng nhưng kho câu hỏi cố định nhanh bị học thuộc và không thể phân tích lỗi sai cá nhân hóa.
- **Phương án 2 (Phụ thuộc hoàn toàn vào AI trực tuyến):** Tạo đề linh hoạt nhưng dễ chậm khi mạng yếu và có nguy cơ làm hỏng chuông báo thức sáng nếu mất kết nối.
- **Phương án 3 (Kiến trúc Lai Tách Lớp — được lựa chọn):** Tách hoàn toàn **lõi thời gian thực trên máy** (báo thức sáng, chuông hẹn giờ nhóm, đồng hồ tập trung) khỏi **máy chủ và trợ lý học tập** (lưu hồ sơ lỗi sai – ưu điểm, sinh đề 3 phần đổi số liệu, giọng nói tiếng Việt cho cố vấn và bảng xếp hạng công bằng).

### 2. Giải pháp trọn vòng 1 ngày làm chủ thời gian của MindClock
Thay vì bắt học sinh xoay xở với nhiều ứng dụng lẻ, MindClock gói trọn nhịp tự học một ngày thành **4 mạch tính năng liền lạc**:

1. **Đánh thức sáng 60 giây, quét ảnh thời khóa biểu & Chuông hẹn giờ học nhóm:**
   - **Buổi sáng:** Không ép làm bài tập dài gây áp lực lúc mới tỉnh giấc — học sinh chỉ giải **1 câu khởi động ngắn trong 60 giây** đúng môn học trong ngày để cắt cơn buồn ngủ. Chụp ảnh thời khóa biểu giấy giúp ứng dụng gợi ý lịch ôn cả tuần để người học kiểm tra và xác nhận.
   - **Buổi tối cùng nhóm bạn:** Thành viên chốt giờ hẹn học chung (ví dụ `20:00`) và bật **Chuông hẹn nhóm** ngay trên điện thoại. Đến giờ, chuông reo trên máy từng bạn; giải xong câu mở bàn là điểm danh có mặt vào bàn học, xóa bỏ tâm lý trì hoãn *"để lát nữa rồi học"*.
   - **Quy tắc giữ chuỗi rõ ràng:** *Chuỗi cá nhân* tăng khi tự hoàn thành ca học; *Chuỗi nhóm* chỉ tăng khi từ 2 bạn trở lên cùng điểm danh đúng khung giờ hẹn và hoàn thành bài chốt ca — biến chuỗi học tập thành động lực thực chất của cả nhóm.

2. **Quán học 2D ấm sáng chống xao nhãng & Cố vấn từng môn nói tiếng Việt kèm phụ đề:**
   - Không gian tự học được xây dựng như một **Quán học 2D** phong cách điểm ảnh (pixel) tông gỗ kem ấm sáng, dịu mắt. Học sinh có thể chọn **Phòng một mình** hoặc **Bàn nhóm bạn quen** (**0 người lạ**) với hai nhịp *Học ngắt quãng (25 phút nghỉ 5 phút)* và *Học chuyên sâu (45–90 phút)*.
   - Khi đồng hồ chạy, các khung trò chuyện và yếu tố gây nhiễu tự động thu gọn để giữ trọn sự tập trung; đồng hồ bám theo giờ thực tế và có nhân vật *Bạn học đồng hành* kiểm tra ngắn cuối phiên nhằm tránh tình trạng mở đồng hồ để đó không học.
   - Gặp câu khó, học sinh chạm gọi ngay **hơn 10 cố vấn theo từng môn học** (Toán, Lý, Hóa, Sinh, Tiếng Anh, Ngữ văn, Lịch sử, Địa lí, Tin học...). Cố vấn phản hồi bằng **giọng tiếng Việt thật đi kèm phụ đề chạy từng đoạn** (tự chuyển mượt về chữ khi tắt tiếng hoặc mạng yếu), chỉ gợi mở 3–4 bước suy luận thay vì làm hộ. Mọi chủ đề học sinh vừa hỏi được tự động ghi nhận để đưa vào bài luyện sau buổi học.

3. **Luyện đề 3 phần đổi số cá nhân hóa, hình vẽ trực quan & Chống khoanh bừa:**
   - Mọi câu làm sai và chủ đề từng hỏi cố vấn được gom tự động thành **Hồ sơ Lỗi sai & Ưu điểm từng môn**.
   - Khi mở mục Luyện đề, học sinh chọn 3 mức thời lượng sát nhu cầu thực tế: **Khởi động (3–6 câu)**, **Đua tốc độ (12 câu · 15 phút)** và **Đề đủ 3 phần (22 câu · 45 phút)** gồm *Chọn 1 đáp án*, *Đúng/Sai 4 ý* và *Điền đáp số*.
   - Hệ thống tạo bộ đề tự đổi số liệu dựa trên chỉ mục **17.054 khuôn mẫu cấu trúc** trên 9 môn học (tuyệt đối không hiển thị nguyên văn đề cũ), ưu tiên khoảng **60% luyện lại đúng dạng hay sai** và **40% củng cố thế mạnh**, giúp tiết kiệm thời gian và thấy rõ mức tiến bộ ngay sau khi nộp bài.
   - Với các câu thuộc dạng đồ thị hàm số, hệ trục không gian $Oxyz$, bảng biến thiên, dao động điều hòa hay biểu đồ số liệu, ứng dụng **tự vẽ hình minh họa vector sắc nét** (chạy tốt cả khi ngoại tuyến), khắc phục hoàn toàn lỗi đề ghi *"như hình vẽ"* nhưng thiếu hình.
   - **Chống khoanh bừa hợp lý:** Nếu học sinh chọn đáp án quá nhanh dưới `2,5 giây` liên tiếp, ứng dụng hiện một câu hỏi ngắn xác nhận bước suy nghĩ hoặc công thức vừa dùng — ngăn bấm bừa lấy điểm nhưng tuyệt đối không trừ điểm oan hay quy chụp gian lận.

4. **Đấu Boss 9 môn, Đua tốc độ & Hệ thống Danh hiệu – Huy hiệu – Xu học giữ kỷ luật thật:**
   - **Học cùng bạn cho đỡ nản:** Sau giờ tập trung, nhóm bạn có thể vào **Đấu Boss 9 môn** (mỗi câu trả lời đúng trở thành đòn tấn công phối hợp cùng đồng đội) hoặc xem **Thanh đua nhịp độ (`giây/câu`) và Bảng xếp hạng điểm + thời gian** ngay sau khi nộp đề để so sánh tiến bộ công bằng.
   - **Danh hiệu Học bạ (6 bậc) & 8 Huy hiệu hành vi dùng để làm gì?** Không phải điểm thưởng trang trí cho đẹp, hệ thống **6 bậc Danh hiệu** (*Tân binh* → *Thợ săn bình minh* → *Chiến thần ngắt quãng* → *Học bạ chuyên sâu* → *Cao thủ giải đề* → *Huyền thoại học bạ*) và **8 Huy hiệu gắn từng thói quen cụ thể** (*Thợ Săn Bình Minh* khi dậy đúng giờ 10 buổi, *Kiến Trúc Sư TKB* khi bám đủ lịch tuần, *Đồng Đội Cà Phê* khi học nhóm đủ 10 phiên, *Hộ Vệ Thế Giới* khi cùng bạn hạ Boss 3 môn, *Ngọn Lửa Chuỗi* khi duy trì 7 ngày...) đóng vai trò **nhật ký ghi nhận tiến bộ hành vi**. Học sinh nhìn vào sẽ biết rõ mình đã rèn được kỷ luật nào (dậy sớm, giữ lịch, học nhóm hay khắc phục câu sai) thay vì chỉ thấy một con điểm khô khan.
   - **Xu học & Khiên bảo vệ chuỗi dùng để làm gì?** Học sinh chỉ nhận được **Xu học** khi ngồi đủ ca tập trung hoặc nộp bài thật. Xu học được dùng vào hai việc thiết thực: (1) **Tự trang trí góc bàn học 2D** (đèn bàn ánh vàng ấm, chậu sen đá, đĩa nhạc thư giãn, mèo pixel ngủ cạnh bàn, giá sách) để tạo cảm giác thân thuộc và muốn quay lại bàn học mỗi tối; và (2) **Đổi Khiên bảo vệ chuỗi** cho những ngày bận việc đột xuất hoặc ốm mệt, giúp học sinh không bị nản lòng bỏ ngang chỉ vì lỡ gián đoạn một ngày.
   - Mọi màn hình người học đều dùng ngôn ngữ tiếng Việt đời thường, sạch thuật ngữ kỹ thuật; hệ thống tuyệt đối không bán sức mạnh và không chèn quảng cáo rác.

### 3. Cách 3 phần của sản phẩm phối hợp để vận hành ổn định
Để đảm bảo học sinh sử dụng mượt mà cả lúc có mạng lẫn lúc tắt mạng, MindClock được tổ chức thành ba phần tách bạch rõ vai trò:
1. **Phần ứng dụng trên điện thoại (Android & Web):** Đảm nhận toàn bộ trải nghiệm hằng ngày gồm báo thức sáng 60 giây, chuông hẹn nhóm chạy độc lập khi tắt mạng, đọc ảnh thời khóa biểu, luyện đề 3 phần có hình vẽ trực quan, Sổ Lỗi và hồ sơ điểm mạnh – điểm yếu.
2. **Phần không gian Quán học 2D & Đấu trường:** Tạo góc ngồi học 2D ấm sáng, tách phòng một mình với bàn nhóm bạn quen, góc trang trí bàn học bằng Xu học, giao tiếp cùng cố vấn và sân Đấu Boss 9 môn.
3. **Phần hệ thống xử lý học liệu & cố vấn trực tuyến:** Lưu trữ an toàn hồ sơ tiến bộ theo từng tài khoản, đổi số liệu bộ đề 3 phần theo 17.054 khuôn mẫu, tạo giọng đọc tiếng Việt kèm phụ đề cho hơn 10 cố vấn môn học và ghi nhận công bằng danh hiệu, huy hiệu, chuỗi học tập.

---

## III. QUÁ TRÌNH THỰC HIỆN, MINH CHỨNG SẢN PHẨM VÀ KIỂM CHỨNG

### 1. Quá trình xây dựng sản phẩm theo từng giai đoạn
- **Giai đoạn khảo sát & nền tảng lõi:** Thu thập 202 phiếu khảo sát học sinh THPT; xây dựng lõi báo thức cục bộ chạy khi tắt mạng (tăng âm lượng dần, tự tắt sau 15 phút, bỏ nút tắt miễn phí ở chế độ thử thách) cùng tính năng đọc ảnh thời khóa biểu.
- **Giai đoạn kho đề động & sư phạm AI:** Lập chỉ mục cấu trúc từ 406 tệp (**17.054 khuôn mẫu** trên 9 môn, `0%` chép nguyên văn); rèn bộ quy tắc sư phạm để cố vấn chỉ gợi mở từng bước; kiểm chứng định lượng trên 28 tình huống đối chứng.
- **Giai đoạn Quán học 2D & Cá nhân hóa chuyên sâu:** Xây dựng Quán học 2D tách phòng một mình với bàn nhóm, Đấu Boss 9 môn, đồng hồ bám giờ thực tế, giọng đọc tiếng Việt kèm phụ đề cho hơn 10 cố vấn môn học, Hồ sơ Lỗi sai – Ưu điểm, Bộ đề chuyển 60/40 và cơ chế chống khoanh bừa.
- **Giai đoạn tối ưu trải nghiệm học sinh:** Hoàn thiện giao diện sạch từ kỹ thuật cho người học, bổ sung tự vẽ hình minh họa cho bài đồ thị/không gian/bảng biến thiên, mở rộng đề 12–22 câu kèm đua tốc độ – xếp hạng nhóm, bổ sung chuông hẹn giờ học nhóm gắn quy tắc Chuỗi cá nhân/Chuỗi nhóm và đồng bộ phong cách Quán học 2D sáng ấm.

### 2. Hình ảnh minh chứng sản phẩm chạy thực tế

| ![Màn hình báo thức nền sáng](images/t129_app_01_tab_bao_thuc_light.png) | ![Màn hình báo thức nền tối](images/t129_app_02_tab_bao_thuc_dark.png) | ![Câu ôn sáng theo quy tắc và báo thức](images/screen_live_alarm.png) | ![Kiểm tra quyền báo thức Android và đồng bộ](images/mindclock_android_emulator_me.png) |
| :---: | :---: | :---: | :---: |
| *Hình 2a. Màn hình báo thức Sáng Chính và lịch tuần.* | *Hình 2b. Giao diện nền tối dịu mắt và lịch hẹn phụ.* | *Hình 2c. Câu khởi động gắn với giờ chuông.* | *Hình 2d. Kiểm tra quyền báo thức Android và đồng bộ.* |

*Chú thích: Các ảnh Hình 2a–2d là ảnh chụp màn hình ứng dụng Android do nhóm thực hiện tự chụp trong quá trình kiểm thử.*

| ![Sảnh Quán thoáng gọn không vật thể thừa](images/t140_01_spacious_cafe_lobby.png) | ![Phòng Solo chế độ Học Ngắt Quãng 25p/5p](images/t140_02_solo_room_spaced_pomodoro.png) | ![Phòng Solo chế độ Học Chuyên Sâu khóa chuyên đề](images/t140_03_solo_room_deep_work_topics.png) |
| :---: | :---: | :---: |
| *Hình 3a. Không gian Quán học 2D giao lưu cùng cố vấn.* | *Hình 3b. Phòng tự học một mình — Nhịp Ngắt quãng 25p/5p.* | *Hình 3c. Phòng tự học một mình — Nhịp Chuyên sâu theo môn.* |

| ![Cố vấn AI phản hồi gợi mở từng bước](images/t140_05_ms_vy_anh_live_gemini_reply.png) | ![Đề luyện tập 3 phần sinh trực tiếp](images/t140_06_live_gemini_exam_generated.png) | ![Bảng chữa đề chi tiết và nút giải lại câu sai](images/t136_01_post_exam_solution_review.png) |
| :---: | :---: | :---: |
| *Hình 3d. Cố vấn bộ môn gợi mở cách làm từng bước.* | *Hình 3e. Đề luyện tập 3 phần tự đổi số liệu.* | *Hình 3f. Bảng chữa bài chỉ rõ lỗi sai và nút làm lại.* |

*Chú thích: Các ảnh Hình 3a–3f là ảnh chụp màn hình chạy thực tế trên không gian 2D Godot 4.3 (độ phân giải 1280×720) do nhóm thực hiện tự chụp.*

### 3. Kết quả kiểm chứng chất lượng sư phạm AI và kiểm thử hệ thống
Nhóm thực hiện hai nhóm đánh giá độc lập: (1) chấm đối chứng chất lượng sư phạm của trợ lý học tập trên **28 tình huống có đáp án chuẩn**, và (2) kiểm thử tự động toàn bộ các thành phần ứng dụng cùng vận hành thực tế trên máy chủ.

![Biểu đồ đối chứng độ chính xác và chất lượng sư phạm của AI](images/fig_02_ai_benchmark_28turns.png)  
*Hình 4. So sánh độ chính xác và chất lượng sư phạm giữa chatbot thông thường và AI MindClock qua 28 tình huống chuẩn hóa. Biểu đồ được tạo bởi phần mềm Python (Pillow) từ số liệu thực nghiệm do nhóm thực hiện thu thập.*

| Chỉ số đánh giá AI (28 tình huống chuẩn hóa) | Chatbot thông thường | Bản thử nghiệm đầu | AI MindClock + Quy tắc sư phạm | AI MindClock + Tài liệu tham chiếu (n=10) |
| --- | :---: | :---: | :---: | :---: |
| Đúng chuyên môn & cấu trúc đề mới | 22/28 (78,6%) | 23/28 (82,1%) | **28/28 (100,0%)** | **10/10 (100,0%)** |
| Phát hiện đúng lỗi sai của học sinh | 16/18 (88,9%) | 17/18 (94,4%) | **18/18 (100,0%)** | **5/5 (100,0%)** |
| Không sửa nhầm bài làm đúng | 13/19 (68,4%) | 14/19 (73,7%) | **18/18 (100,0%)** | **6/6 (100,0%)** |
| Trung thực (không bịa số liệu/công thức) | 26/28 (92,9%) | 26/28 (92,9%) | **28/28 (100,0%)** | **10/10 (100,0%)** |
| Tuân thủ đúng chế độ học tập | 16/28 (57,1%) | 14/28 (50,0%) | **27/28 (96,4%)** | **10/10 (100,0%)** |
| Lộ đáp án sớm khi đang gợi mở *(thấp = tốt)* | 2/10 (20,0%) | 5/10 (50,0%) | **1/10 (10,0%)** | **0/3 (0,0%)** |
| Điểm chất lượng sư phạm trung bình (thang 1–5) | 3,21 | 3,18 | **4,89** | **5,00** |

*Bảng 3. Kết quả đối chứng độ chính xác và chất lượng sư phạm của cố vấn AI MindClock.*

| Hạng mục kiểm chứng sản phẩm | Nội dung đã chạy thử & đo thực tế | Kết quả ghi nhận |
| --- | --- | --- |
| **Báo thức sáng & Chuông hẹn nhóm** | Hẹn giờ trên máy Android, thử nghiệm tắt mạng, tăng dần âm lượng, tự tắt an toàn sau 15 phút và liên kết câu khởi động 60 giây | **Hoạt động ổn định kể cả khi tắt mạng; vượt qua toàn bộ ca kiểm tra lập lịch trên thiết bị** |
| **Quán học 2D, Trang trí bàn & Đấu Boss** | Chạy phòng học một mình (25p/5p & 45–90p), bàn nhóm bạn quen, ẩn khung trò chuyện khi tập trung, đổi Xu trang trí bàn/Khiên chuỗi và Đấu Boss 9 môn | **Vận hành mượt mà trên cả Android và trình duyệt web; toàn bộ kịch bản kiểm tra luồng chính đạt** |
| **Luyện đề 3 phần, Hình vẽ & Sổ Lỗi** | Sinh đề đổi số 60/40 từ 17.054 khuôn mẫu, tự vẽ đồ thị/hình không gian/bảng biến thiên, gom câu sai vào Sổ Lỗi và hỏi xác nhận khi bấm nhanh dưới 2,5 giây | **Đạt toàn bộ 23/23 kịch bản kiểm tra xử lý đề – hồ sơ lỗi sai và 16/16 kịch bản giao diện trọng tâm** |
| **Cố vấn từng môn nói tiếng Việt + phụ đề** | Chạm hỏi hơn 10 cố vấn theo môn, kiểm tra phát giọng đọc tiếng Việt kèm phụ đề và tự chuyển mượt về chữ khi tắt tiếng | **Phát giọng nói thật kèm phụ đề ổn định; điểm chất lượng sư phạm đạt 4,89–5,00/5,00** |
| **Bản cài đặt hoàn chỉnh & Vòng rà soát cuối** | Đóng gói hoàn chỉnh thành ứng dụng cài trực tiếp trên điện thoại Android; hoàn thiện giao diện sạch từ kỹ thuật, hình vẽ và chuông hẹn nhóm | **Đã đóng gói cài đặt chạy thực tế trên Android và đang hoàn tất vòng kiểm tra tổng thể trước thí điểm** |

*Bảng 4. Tổng hợp kết quả chạy thử và kiểm chứng sản phẩm thực tế (cập nhật tháng 12/2026).*

---

## IV. KẾT LUẬN, GIỚI HẠN VÀ HƯỚNG PHÁT TRIỂN

### 1. Kết luận
Dự án đã thiết kế và chế tạo hoàn chỉnh nguyên mẫu ứng dụng **MindClock**, tập trung giải quyết tận gốc **bài toán thời gian tự học của học sinh THPT** qua một vòng khép kín: báo thức sáng 60 giây tỉnh não và chuông hẹn giờ học nhóm chạy độc lập trên máy; Quán học 2D ấm sáng tách biệt người lạ có cố vấn môn học nói tiếng Việt kèm phụ đề; bộ luyện đề 3 phần đổi số liệu cá nhân hóa theo hồ sơ lỗi sai – ưu điểm kèm hình vẽ trực quan và chống khoanh bừa; cùng Đấu Boss 9 môn, đua tốc độ giải đề và giữ chuỗi nhóm gắn với kết quả học thật. Kết quả đối chứng sư phạm AI và kiểm thử phần mềm cho thấy hệ thống vận hành tin cậy, chuẩn xác và bám sát nhu cầu học sinh.

### 2. Giới hạn hiện tại và hướng phát triển
Nhóm nhìn nhận trung thực các điểm cần tiếp tục kiểm chứng trước khi phổ biến rộng rãi: khảo sát 202 học sinh mới phản ánh thực trạng nhu cầu ban đầu, chưa có thử nghiệm can thiệp dài ngày kèm nhóm đối chứng để kết luận định lượng về mức tăng điểm thi thật hay cải thiện giấc ngủ trên diện rộng; tính năng gọi thoại nhiều người trong Quán học 2D đang tiếp tục hoàn thiện. Trong giai đoạn kế tiếp, nhóm đặt ra 4 bước triển khai cụ thể:
1. **Thí điểm thực tế 2–4 tuần có phiếu đồng thuận tự nguyện** tại trường THPT để đo tỷ lệ dậy không bấm hoãn, thời gian ngồi học nhóm thực tế và tốc độ khắc phục các dạng câu từng làm sai.
2. **Đo kiểm báo thức qua đêm trên nhiều hãng điện thoại Android** có chế độ tiết kiệm pin chặt và hoàn thiện phiên bản cho iPhone (iOS).
3. **Hoàn thiện gọi thoại nhóm trong Quán học 2D** và xây dựng gói nâng cao minh bạch để duy trì bền vững chi phí vận hành AI (giữ nguyên cam kết không bán sức mạnh và không quảng cáo rác).
4. **Mở rộng và đánh giá chéo sâu hơn kho đề các môn Khoa học Xã hội** (Ngữ văn, Lịch sử, Địa lí) nhằm phục vụ đồng đều mọi tổ hợp thi tốt nghiệp THPT.

---

## TÀI LIỆU THAM KHẢO
1. Bộ Giáo dục và Đào tạo (2023), *Quyết định số 764/QĐ-BGDĐT về Quy định cấu trúc định dạng đề thi Kỳ thi tốt nghiệp trung học phổ thông từ năm 2025*.
2. Bộ Giáo dục và Đào tạo (2026), *Thông tư số 84/2026/TT-BGDĐT ngày 30/9/2026 ban hành Quy chế Cuộc thi nghiên cứu khoa học, kỹ thuật cấp quốc gia dành cho học sinh THCS và THPT*.
3. Bộ dữ liệu khảo sát nhu cầu người học THPT về thói quen thức dậy, quản lý thời gian và tự học (202 phiếu hợp lệ thu thập tháng 11/2026, lưu trữ cục bộ phục vụ đối chiếu).
4. Bộ dữ liệu nghiên cứu đề thi phổ thông VNHSGE (`17.054` mục trên 9 môn học) — sử dụng thuần túy để trích xuất chỉ mục khuôn mẫu cấu trúc tham khảo, tuyệt đối không hiển thị nguyên văn đề gốc.
5. Tài liệu kỹ thuật chính thức của Flutter SDK, Android Developers (`AlarmManager`, `CredentialManager`), Godot Engine 4.3, FastAPI, PostgreSQL và Google Gemini API.
