# MindClock v2 GDD — Quán Cafe Pixel 2D & Thế Giới Song Song (Boss / PvP)

**Vai trò:** tài liệu thiết kế game cho **Unity 2D URP** tích hợp trong MindClock Android. Thay thế hoàn toàn mô hình Đấu trường tu tiên cũ. PRD tổng thể xem tại [Tái cấu trúc Cafe 2D](../01-product/14-tai-cau-truc-cafe-2d-va-popup-bao-thuc.md), cầu nối kỹ thuật xem tại [Kiến trúc Unity/WS/LiveKit](../02-engineering/14-kien-truc-unity-bridge-websocket-va-livekit.md), quy tắc PvP gốc xem tại [PvP GDD gốc](01-pvp-gdd.md).

## 1. Thẩm mỹ & Bố cục Map 2D Pixel (Màn hình ngang)

- **Thế giới:** 2D Pixel Art top-down/isometric nhẹ (`Y-Sort` theo trục Y), tông màu quán cafe học bài ấm áp, vibe học sinh GenZ hiện đại.
- **5 khu vực trên một bản đồ liền mạch:**
  1. **Cửa & Quầy Barista (Minh):** nơi xuất hiện khi vào quán, menu chọn Học 1 mình / Ghép nhóm mở, quầy Order nước & Shop vật phẩm.
  2. **Khu Bàn Solo (Yên tĩnh):** các bàn 1 chỗ ngồi cạnh cửa sổ cho phiên Học một mình.
  3. **Khu Bàn Nhóm / Ghép Mở:** bàn 2–4 chỗ có bảng môn học, trạng thái khóa/mở và biểu tượng loa (tắt mặc định).
  4. **Góc Chuyên Môn:** khu vực đứng của **10 NPC bộ môn THPT & ĐGNL**, có bảng tên + biểu tượng môn rõ ràng để user đi tới hỏi hoặc bấm nút gọi tới bàn.
  5. **Cổng Thế Giới Song Song (Khôi Chuyển Sinh & Bảo Thách Thức):** lối vào Boss Raid và PvP.

## 2. HUD & Điều khiển trong quán

- **Góc trái dưới:** Joystick ảo mượt để di chuyển 8 hướng (hỗ trợ cả phím mũi tên/WASD khi test giả lập), kèm nút tương tác ngữ cảnh (hiện khi đứng gần bàn học hoặc NPC).
- **Góc phải dưới:** Hàng nút nhanh gồm **Bảng Emoji** (vẫy tay, cố lên, đang cháy máy, buồn ngủ...), nút **Gọi NPC chuyên môn**, nút **Mic thoại nhóm** (tắt mặc định, hiện rõ trạng thái tắt/bật).
- **Thanh trên cùng:** Đồng hồ phiên học realtime (`MM:SS`, trạng thái Ngắt quãng/Chuyên sâu), số dư `Xu Cafe` + `Vé Thử Thách`, nút **Tạm dừng / Kết thúc & Rời quán**.
- **Góc trái trên (thu gọn được):** Khung Chat realtime của bàn/quán và nút mở nhanh **Cài đặt đồ họa/FPS**.

## 3. Thế giới song song — Chế độ Boss Raid (Nhóm & Solo)

- **Đồ uống trận đấu (tùy chọn):** Trước khi khóa đội hình, mỗi người chơi được chọn tối đa **1 đồ uống/trận** đã mua bằng `Xu Cafe` (`Cold Brew Tốc Độ` +3s thời gian trả lời mỗi lượt, hoặc `Matcha Tập Trung` +10% sát thương combo); biểu tượng đồ uống hiển thị công khai trên HUD đồng đội và server tính/clamp toàn bộ chỉ số.
- **Cách vào:** Sau khi xong phiên học qua **NPC Chuyển Sinh** hoặc vào thẳng qua **NPC Thách Thức** trong quán (tiêu tốn `Vé Thử Thách` theo quy định).
- **Cơ chế Boss (Server-authoritative):**
  - Mỗi Boss đại diện cho một chủ đề ôn luyện THPT/ĐGNL (ví dụ: *Boss Giải Tích*, *Boss Ngữ Pháp*, *Boss Tổ Hợp*).
  - **Cơ chế ra đề:** Boss tung ra loạt câu hỏi theo 4 nấc **Nhận biết → Thông hiểu → Vận dụng → Vận dụng cao**, khớp đúng lớp và môn của phòng.
  - **Co-op Nhóm (2–4 người):** Trên màn hình hiện bảng câu hỏi của lượt; mỗi thành viên chủ động chọn 1 câu phù hợp sức mình để giải. Khi **tất cả thành viên trong nhóm đều trả lời đúng** trong lượt:
    - Trừ lượng máu lớn của Boss theo tổng độ khó câu hỏi vừa giải.
    - Kích hoạt **Combo Skill đồng đội** (hiệu ứng pixel toàn màn hình).
    - Nếu có người sai/hết giờ, Boss phản đòn nhẹ vào thanh khiên chung và hiện giải thích ngắn để cả nhóm rút kinh nghiệm.
  - **Solo (1 người):** Boss tung chuỗi 3–5 câu tăng dần độ khó; người chơi giải liên tiếp đúng để tích **Combo** và tung chiêu kết liễu Boss.

## 4. Thế giới song song — Chế độ PvP (Solo 1v1 & Đội)

- **Loại bỏ hoàn toàn chủ đề tu tiên / kiếm hiệp.** Thiết kế theo chủ đề **Thi đấu Học Bá trực diện**: 2 bên đối đầu bằng tốc độ tư duy, sát thương chính xác và kỹ năng phản xạ.
- **3 trụ cột chiến đấu:**
  1. **Tốc độ trả lời:** cùng nhận 1 câu hỏi và rubric từ server; trả lời đúng càng nhanh, lực sát thương cơ bản và điểm tích nộ càng cao.
  2. **Sát thương & Combo:** trả lời đúng liên tiếp mở khóa kỹ năng công (Đòn chuẩn, Đột phá, Combo dồn sát thương).
  3. **Né chiêu / Khiên (Phản xạ thực):** khi đối thủ tung chiêu mạnh, người chơi có cửa sổ ngắn trả lời câu phản xạ nhanh hoặc dùng kỹ năng Khiên đã tích để né/giảm sát thương.
- **Công bằng, Đồ uống trận đấu & Ghép trận (Bắt buộc):**
  - Ghép cặp theo **Rank Elo, Level tài khoản, Lớp đang học (10/11/12/ĐGNL) và cùng môn thi đấu**.
  - Hai bên luôn nhận **cùng 1 bộ câu hỏi + rubric** do backend chốt; AI không tự sửa rubric giữa trận.
  - Được phép mang tối đa **1 đồ uống/trận/người** (kể cả PvP Ranked: `Cold Brew Tốc Độ` +3s mỗi lượt hoặc `Matcha Tập Trung` +10% sát thương combo). `Xu Cafe` mua đồ uống chỉ kiếm từ học thật (không bán tiền thật), loại đồ uống hiển thị **công khai trên HUD đối thủ** ngay đầu trận và server kiểm soát trần/tính toán 100%.
  - Chế độ **Ranked** chỉ mở sau khi kiểm chứng đủ: ghép trận 2–4 máy thật, chấm bài server ổn định và test cân bằng sát thương/né chiêu (xem cổng ở [PvP GDD gốc](01-pvp-gdd.md)).

## 5. Asset Pipeline, Gán Khung xương User Nam/Nữ & Cấu hình Đồ họa / FPS

- **Phân biệt User Nam / Nữ & Tùy biến nhiều người (`user_customization_catalog.json`):**
  - Ngay từ Onboarding (và đổi lại tại tab `Tôi`), mỗi tài khoản chọn **`bodyType` (`female` — dáng váy/cardigan An Nhiên · `male` — dáng quần/hoodie Gia Huy)** + **`presetId`** (màu áo/tóc, mở khóa bằng `Xu Cafe`) + **Huy hiệu Học Bá**.
  - Trong Unity 2D URP, mọi học sinh & NPC dùng chung **1 `AnimatorController` (`StudentAvatar.controller`)** với 4 tham số (`Speed`, `IsSitting`, `IsTalking`, `Cast`) và lật hướng bằng `SpriteRenderer.flipX`. Để đổi Nam/Nữ và trang phục cho từng user khi vào phòng (`initSession` & WebSocket `room_roster`), Unity đổi **`SpriteLibraryAsset`** (hoặc Palette Swap Material) theo `bodyType + presetId`, đảm bảo 4 người cùng bàn có hình dáng Nam/Nữ và màu sắc khác biệt mà không phải nhân bản code Animator.
- **Sprite & TileMap:**
  - Nhân vật (User & 14 NPC): sprite sheet/khung xương pixel `64×64` (`PPU = 32`, `Filter = Point`, `Pivot` chân `[32, 59]`) với đủ 5 clip `idle`, `walk` (8f IK), `sit`, `talk`, `cast`.
  - Map Quán Cafe, Phòng Solo, Phòng Nhóm & Sân Boss/PvP: Unity TileMap URP 2D + `2D Light` nhẹ cho đèn quán.
- **Cài đặt đồ họa & FPS (đặt trong tab `Tôi` và truy cập nhanh trong Unity):**
  - **Chất lượng đồ họa:** `Thấp` (tắt đèn 2D/hạt, giảm shader) · `Trung bình` (mặc định) · `Cao` (đầy đủ ánh sáng quán và hiệu ứng skill).
  - **Giới hạn FPS:** `30 FPS` (tiết kiệm pin máy yếu) · `60 FPS` (mượt).
  - **Giảm chuyển động (Reduce Motion):** đồng bộ cờ từ app chính để tắt rung màn hình và hạt lấp lánh khi cần.

## 6. Bộ Asset & Âm thanh MindClock v2 (Thay thế hoàn toàn dàn Tu tiên cũ)

- **Chấm dứt dùng bộ Tu tiên cũ:** Thư mục `assets/game/` (`ha-nhan`, `han-boi-phap`, `tuyet-dinh`) chỉ còn giữ tạm cho bản legacy trong `pubspec.yaml` cho tới khi dọn sạch Đấu trường cũ ở `V2-01`. Toàn bộ asset mới đặt tại `assets/cafe_v2/`.
- **Danh sách Nhân vật & Boss mới:**
  - **Học sinh chơi được (Playable):** **An Nhiên** (nữ sinh cardigan xanh teal MindClock, tai nghe cổ), **Gia Huy** (nam sinh bomber kem-teal đeo balo). Có thể mở khóa thêm skin bằng `Xu Cafe`.
  - **4 NPC điều phối:** **Minh Barista** (Quầy nước & Jukebox), **Linh Bạn Học** (Kiểm tra phiên học), **Khôi Chuyển Sinh** (Cổng Boss/PvP), **Bảo Thách Thức** (Trọng tài đấu ngay).
  - **10 NPC bộ môn THPT & ĐGNL:** **Thầy Kiên** (Toán), **Ông Hòa Hoài Cổ** (Ngữ văn — ngôn ngữ ông cụ hoài cổ), **Ms. Vy** (Tiếng Anh), **Anh Hải** (Vật lí), **Chị Trang** (Hóa học), **Anh Nam** (Sinh học), **Bác Minh** (Lịch sử), **Cô Hà** (Địa lí), **Anh Khoa IT** (Tin học — anh IT ngồi cafe quanh năm với laptop), **Coach An** (ĐGNL).
  - **Boss Học Tập (thay Boss ma/kiếm hiệp):** *Hộ Vệ Đạo Hàm* (Boss Giải Tích dạng cổ máy hologram toán học), *Kiến Trúc Sư Ngữ Pháp*, *Hạch Phản Ứng*.
- **Bộ Đồng hồ & Huy hiệu Danh hiệu (`Profile Tab Tôi`):**
  - **Đồng hồ MindClock:** Đồng hồ treo tường Quán Cafe, Đồng hồ Báo thức thử thách, Đồng hồ Pomodoro 25p, Đồng hồ cát Chuyên sâu.
  - **6 Huy hiệu Danh hiệu Học Bá:** *Tân Binh Quán Cafe*, *Thợ Săn Bình Minh*, *Chiến Thần Ngắt Quãng*, *Học Bá Chuyên Sâu*, *Cao Thủ Giải Đề*, *Huyền Thoại Học Bá*.
- **Cấu hình Chuyển động, Multimodal & Musical AI (`assets/cafe_v2/npc_ai_config.json`):**
  - Mỗi nhân vật/NPC có bộ trạng thái hoạt ảnh chuẩn: `idle` (thở nhẹ 4 frame, ~5 FPS), `walk` (bước 4 frame + `step_l`/`step_r`, 8–10 FPS), `sit` (ngồi bàn ghi chép/uống nước), `talk_emote` (gật đầu/nháy sáng khi Voice AI nói), `cast` (tung chiêu tại Thế giới song song).
  - Mỗi NPC có **Musical Leitmotif (`signatureChime`)** riêng (`assets/cafe_v2/audio/npc_chimes/`), **giọng TTS (`voiceProfile`)** riêng, **ngữ điệu nhân vật (`speechRegister`)**, và cấu hình **Multimodal** (nhận text + ảnh đề + audio thoại, trả lời Voice + Vietsub).
- **Âm thanh & Jukebox trong quán:**
  - **BGM gốc (`assets/cafe_v2/audio/`):** `lofi_cafe_loop.wav` (nhạc nền Lo-fi ấm), `boss_focus_loop.wav` (nhạc trận đấu tốc độ).
  - **SFX & NPC Chimes:** `sfx_alarm_chime.wav`, `sfx_order_drink.wav`, `sfx_shield_save.wav`, `sfx_skill_hit.wav`, `sfx_jukebox_on.wav`, cùng nhạc hiệu chào từng NPC.
  - **Jukebox YouTube (mua theo thời lượng bằng `Xu Cafe`):** Máy Jukebox cạnh quầy Barista mở **YouTube Official Player / IFrame** cho phép nghe nhạc theo gói `30p / 60p / Cả phiên` với cơ chế tự `ducking` khi có Voice NPC hoặc Mic nhóm.
