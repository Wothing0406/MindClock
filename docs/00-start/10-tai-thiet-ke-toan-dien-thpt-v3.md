# MindClock v3 — Tái Thiết Kế Toàn Diện Cho Học Sinh THPT (QĐ 764 & ĐGNL)

**Vai trò:** Tài liệu chiến lược, tâm lý học tập và kiến trúc hệ thống chuẩn cho đợt tái thiết kế **MindClock v3 (`T149`)** hướng tới học sinh THPT Việt Nam (lớp 10–12, ôn thi Tốt nghiệp THPT theo **Quyết định 764/QĐ-BGDĐT** và Đánh giá năng lực **ĐGNL**). Toàn bộ phân tích và kiến trúc dưới đây giữ nguyên tuyệt đối các bất biến an toàn về báo thức local, quyền riêng tư và bản quyền dữ liệu trong [`AGENTS.md`](../../AGENTS.md).

---

## Bước 1 — First-Principles Diagnosis (Chẩn đoán từ nguyên lý gốc)

### 1.1. 5 nguyên nhân tâm lý & môi trường khiến học sinh THPT trì hoãn hoặc bỏ dở phiên học

1. **Quá tải lựa chọn & ma sát khởi đầu (*Choice Overload & Initiation Friction*):** Khi mở app buổi tối hoặc trước giờ học, nếu phải đi qua nhiều tab (chọn môn → chọn chương → chọn độ khó → chọn kiểu phòng), vỏ não trước trán vốn đã mệt sau cả ngày học chính khóa sẽ trì hoãn ngay ở bước đầu tiên.
2. **Ảo giác học thụ động & mù tiến độ thật (*Illusion of Competence*):** Ngồi đếm đồng hồ Pomodoro 25 phút hoặc đọc lướt lời giải mẫu không cho học sinh biết mình **đã hết nhầm lỗi cũ chưa** và năng lực giải đề thực tế tăng được bao nhiêu phần trăm/điểm.
3. **Xao nhãng số & cô lập khi tự học (*Digital Distraction & Isolation*):** Học sinh THPT thường đặt điện thoại cạnh vở; chỉ một thông báo mạng xã hội hoặc cảm giác học một mình tẻ nhạt khiến phiên học gãy sau 10–15 phút. Ngược lại, vào phòng học nhóm trực tuyến lại dễ sa đà tám chuyện thay vì làm bài.
4. **Nỗi sợ sai & áp lực điểm số (*Fear of Failure / What-the-Hell Effect*):** Các cơ chế phạt nặng khi trả lời sai, gãy chuỗi oan vì lỗi kỹ thuật hay mất mạng tạo tâm lý né tránh luyện đề — sai một lần là bỏ luôn cả tuần.
5. **Lệch nhịp giữa lịch học thực tế trong tuần và app:** Trọng tâm chỉ xoay quanh báo thức `05:30` sáng khiến app gần như vô hình ở khung giờ vàng tự học buổi chiều/tối (`19:30–22:30`) hoặc lịch học thêm thay đổi theo tuần.

### 1.2. 5 anti-pattern khiến gamification gây xao nhãng việc học

1. **Kinh tế cày giờ treo máy / pay-to-win:** Cho phép nhận Xu/EXP chỉ bằng việc mở đồng hồ để đó mà không có kiểm chứng học thật tạo ra hành vi "treo máy lấy thưởng".
2. **UI lobby phức tạp, chat nổi & thông báo chen ngang giờ tập trung:** Bảng xếp hạng nhấp nháy, cửa sổ chat mở sẵn hay badge sự kiện giữa màn hình học biến công cụ tập trung thành nguồn gây nhiễu mới.
3. **Bối cảnh game lệch pha học đường (tu tiên, đánh quái phi lý):** Ngôn ngữ và hình ảnh kiếm hiệp/tu tiên tách rời cảm giác đang ôn thi THPT thật, làm học sinh coi đây là game giải trí tách biệt với sách vở.
4. **Thưởng điểm theo tốc độ "khoanh lụi":** Nếu hệ thống chỉ đo đúng/sai nhanh mà không kiểm tra thời gian suy nghĩ hợp lý hoặc bước lập luận, học sinh sẽ spam A/B/C/D để cày câu.
5. **Trừng phạt cảm xúc hoặc so sánh giờ dậy:** Chế giễu khi làm sai, hù dọa mất chuỗi để ép thức khuya dậy sớm hoặc xếp hạng theo giờ thức dậy đi ngược lại sức khỏe vị thành niên và tinh thần sư phạm.

---

## Bước 2 — Divergent Ideation (Thực dụng vs Đột phá qua 6 điểm chạm & 4 phân hệ)

Thang chấm điểm **1–5** cho 4 tiêu chí: **Tác động học tập thật (Học)** · **Chống xao nhãng (Nhiễu)** · **Tính khả thi Android/FastAPI/Godot (KT)** · **Giữ chân tự nhiên (Giữ)**.

### 2.1. Bảng so sánh 6 điểm chạm sống còn (phủ đều 4 phân hệ)

| Điểm chạm & Phân hệ | Phương án Thực dụng | Điểm (Học/Nhiễu/KT/Giữ) | Phương án Đột phá | Điểm (Học/Nhiễu/KT/Giữ) | Quyết định chốt |
| --- | --- | --- | --- | --- | --- |
| **1. Trigger hẹn giờ học cá nhân & nhóm** *(Phân hệ 1)* | Local notification nhắc giờ học + mở màn hình chính chọn bài | `3 / 4 / 5 / 3` (**15**) | Lịch tuần + To-do 1 tuần + đồng thuận giờ nhóm qua chat; popup 1 câu làm nóng tối giản mở cổng Cafe, thi đua điểm nhóm dẫn thẳng vào Cafe | `5 / 5 / 4 / 5` (**19**) | **Chọn Đột phá** (giữ báo thức sáng 5h30 là mode phụ) |
| **2. Quán Cafe 2D chống xao nhãng** *(Phân hệ 2)* | Nền ảnh tĩnh + đồng hồ đếm ngược đơn giản | `3 / 4 / 5 / 2` (**14**) | Cafe 2D Pixel sáng sủa ngang (Godot 4.3), Barista hỏi Solo/Nhóm/Ghép bàn, **chủ động rút lui chat/emoji/UI phụ** khi đồng hồ chạy | `4 / 5 / 4 / 5` (**18**) | **Chọn Đột phá** (*Active Anti-Distraction Retreat*) |
| **3. Giữ nhịp Ngắt quãng / Chuyên sâu & NPC chuyên môn** *(Phân hệ 2)* | Khung chat AI dạng form chữ tách rời màn học | `3 / 3 / 5 / 3` (**14**) | Nhịp 25p/tùy chỉnh & Chuyên sâu có NPC Bạn Học kiểm tra cuối nhịp + **10+ NPC GenZ môn/khối nói Voice/TTS thật kèm Vietsub** | `5 / 4 / 4 / 5` (**18**) | **Chọn Đột phá** (Voice/TTS + Vietsub + Fallback chữ) |
| **4. Học nhóm không tám chuyện** *(Phân hệ 2)* | Khóa chat + tắt mic hoàn toàn trong mọi lúc | `3 / 5 / 5 / 2` (**15**) | Mic tắt mặc định, **khóa chat tự do trong pha tập trung**, chỉ mở tương tác emoji nhanh & chat chốt câu ở pha nghỉ / khởi động cùng bộ câu | `5 / 5 / 4 / 4` (**18**) | **Chọn Đột phá** (*Structured Co-Study*) |
| **5. Cầu nối Boss Co-op / Solo ELO** *(Phân hệ 3)* | Quiz trắc nghiệm tách biệt ngoài sảnh game | `3 / 3 / 5 / 3` (**14**) | **Khôi Chuyển Sinh / Bảo Thách Thức** mở Đấu trường sau phiên học: Boss Co-op chọn câu theo sức + combo đồng đội; Solo ELO tốc độ, sát thương, né chiêu, khóa tấn công | `4 / 4 / 4 / 5` (**17**) | **Chọn Đột phá** (100% server-authoritative, không tu tiên) |
| **6. Tái cấu trúc Luyện đề hiện có từ lịch sử học, lỗi sai & ưu điểm** *(Phân hệ 4)* | Bộ đề tĩnh phân theo môn/chương cố định | `3 / 4 / 5 / 3` (**15**) | Nâng cấp `DiagnosticPracticeSheet` hiện có thành **"Bộ đề chuyển"**: tự tổng hợp lỗi sai + ưu điểm + phân bố ~17k VNHSGE, bấm giờ QĐ 764, chống khoanh lụi, đo Delta tiến bộ | `5 / 5 / 5 / 5` (**20**) | **Chọn Đột phá** (tái cấu trúc trực tiếp trên mẫu Luyện đề sẵn có) |

### 2.2. Đào sâu 1 phân hệ: Luyện đề cá nhân hóa ("Bộ đề chuyển") & Cầu nối Cafe — 3 cơ chế táo bạo mới

1. **Cơ chế 1 — "Bộ đề chuyển" (*Adaptive Transition Exam*) nối 3 nguồn:** Kết hợp dữ liệu phân bố độ khó/chủ đề chuẩn hóa từ **~17.054 câu VNHSGE** (`vnhsge_corpus_analyzer`, tuyệt đối không lộ nguyên văn đề cũ) + **hồ sơ lỗi sai & ưu điểm từng môn** (`user_learning_profiles`) + **tuần học thực tế**. Cấu trúc giữ tỷ lệ **`~60%` chuyên đề đang sai / vừa hỏi NPC** (vá lỗ hổng) và **`~40%` chuyên đề ưu điểm nâng thêm `+0,5 đến +1,0` điểm** theo chuẩn thời lượng QĐ 764 (`Toán 90p`, `Ngữ văn 120p`, `Môn trắc nghiệm 50p`, hoặc đề chuyển rút gọn tỷ lệ thuận).
2. **Cơ chế 2 — "Chống khoanh lụi 3 giây" (*Anti-Guessing Micro-Checkpoint*):** Ghi nhận `elapsedMs` cho từng câu. Ở chế độ luyện tập chuẩn, lần chạm nhanh bất thường đầu tiên (`< 2500ms`) chỉ ghi audit nhẹ (`guessingAuditFlagged`); khi chạm nhanh liên tiếp (`>= 2` câu liền `< 2500ms`) **hoặc** đang làm **Bộ đề chuyển bấm giờ**, app mở micro-checkpoint 1 chạm hỏi nhanh *"Bước suy nghĩ / công thức bạn vừa áp dụng là gì?"* — không trừ điểm hay quy chụp gian lận, nhưng ngăn cày XP/mastery bằng cách bấm bừa.
3. **Cơ chế 3 — "Vòng phản hồi Chuyên môn ↔ Luyện đề" (*NPC Signal Loop*):** Bất kỳ chủ đề nào học sinh vừa hỏi **Thầy Kiên**, **Chị Trang**, **Ms. Vy**... ở Quán Cafe 2D qua `/v1/cafe/npc/ask` đều được `record_npc_question_signal` gắn thẻ quan tâm vào hồ sơ môn. Ngay khi mở mục Luyện đề, chủ đề đó được ưu tiên đưa vào **Bộ đề chuyển** để học sinh kiểm chứng lại xem mình đã thật sự hiểu sau khi nghe NPC giảng chưa.

### 2.3. Kịch bản trải nghiệm thực tế 60 giây của học sinh lớp 12 (Minh Anh, 12A1, 20:00 tối)

- **`00s–10s` (Kích hoạt hẹn giờ cá nhân/nhóm):** Chuông hẹn giờ học buổi tối `20:00` (đã đồng thuận với 2 bạn cùng tổ trên to-do tuần) vang lên nhẹ nhàng. Minh Anh chạm `Mở câu hỏi` — không qua màn chờ rườm rà, popup 1 câu làm nóng môn Hóa 12 (*Pin điện & Điện phân*) hiện gọn trên màn hình chính.
- **`10s–25s` (Hoàn thành làm nóng → Mở Quán Cafe 2D):** Minh Anh chọn đáp án đúng trong `12s`, nhận `+15 Xu Cafe` + `+10 EXP` cho chuỗi nhóm rồi bấm thẳng vào **Quán Cafe 2D sáng sủa màn hình ngang**. Minh Barista ở cửa hỏi nhanh: *"Học một mình hay ghép bàn nhóm tối nay?"* — Minh Anh chạm vào bàn nhóm có sẵn 2 bạn, mic tắt mặc định, chọn nhịp `Ngắt quãng 25p`.
- **`25s–45s` (Chống xao nhãng & Hỏi NPC Voice + Vietsub):** Ngay khi đồng hồ `25:00` chạy, thanh chat và nút emoji tự thu gọn nhường không gian yên tĩnh. Gặp khúc mắc về thế điện cực chuẩn, Minh Anh chạm gọi **Chị Trang (Hóa học)** tới bàn — giọng nữ rõ ràng qua **TTS thật** vang lên kèm **Vietsub tiếng Việt chạy đồng bộ từng đoạn**, nhắc đúng mẹo xét cặp oxi hóa – khử và tự động lưu tín hiệu chủ đề `Pin điện` vào hồ sơ môn.
- **`45s–60s` (Chốt phiên → Luyện "Bộ đề chuyển" thấy rõ độ tiến bộ):** Kết thúc phiên, Minh Anh mở ngay tab Luyện đề sẵn có: hệ thống đề xuất sẵn **"Bộ đề chuyển Hóa 12 (vá lỗi Pin điện + nâng điểm Este)"** sinh từ phân bố VNHSGE & lịch sử hỏi Chị Trang. Sau khi nộp bài, màn kết quả hiển thị rõ: *Lỗi Pin điện đã vá (`+12%` độ vững), ưu điểm Este giữ tốt (`90%`), mức năng lực tăng `+0,5` điểm*.

---

## Bước 3 — Core Loop, Bản sắc riêng MindClock, 7 Bất biến & Đo hiệu quả

### 3.1. Vòng lặp cốt lõi (*Core Loop*)

```text
Lịch học tuần / To-do / Nhóm đồng thuận giờ
   │
   ▼ (Trigger tối giản)
Popup 1 câu làm nóng (Cá nhân hoặc Thi đua nhóm) ──▶ +Xu Cafe, +EXP, +Chuỗi
   │
   ▼ (Vào Quán Cafe 2D sáng sủa — Active Anti-Distraction)
Phiên học Ngắt quãng (25p/tùy chỉnh) hoặc Chuyên sâu
   ├── Hỏi 10+ NPC GenZ chuyên môn (Voice TTS thật + Vietsub + Fallback chữ)
   └── NPC Bạn Học kiểm tra kiến thức giữa/cuối phiên
   │
   ├──▶ Luyện đề "Bộ đề chuyển" (QĐ 764, từ ~17k VNHSGE + Lỗi sai + Ưu điểm, chống khoanh lụi)
   └──▶ Đấu trường hậu phiên (Khôi Chuyển Sinh / Bảo Thách Thức: Boss Co-op & Solo ELO)
   │
   ▼
Hồ sơ Lỗi sai & Ưu điểm từng môn + Delta hiệu quả thực tế ──▶ Cập nhật Lịch tuần tiếp theo
```

### 3.2. Định vị Bản sắc riêng của MindClock (Không lẫn Pomodoro hay Game thuần túy)

| Câu hỏi người dùng nhìn vào là biết ngay | Bản sắc MindClock v3 |
| --- | --- |
| **1. Học sinh HỌC ĐƯỢC GÌ?** | - Lấp đúng **lỗ hổng chuyên đề THPT QĐ 764 & ĐGNL** của chính mình qua **Hồ sơ Lỗi sai & Ưu điểm từng môn**.<br>- Nâng điểm thực chất bằng **Bộ đề chuyển** hiệu chuẩn từ phân bố ~17.054 đề thi chuẩn và giải đáp trực tiếp bằng giọng nói từ **10+ NPC bộ môn**. |
| **2. Học sinh LÀM GÌ trong app?** | - Lên **lịch học tuần / to-do / hẹn nhóm**, giải **1 câu làm nóng** để mở bàn Cafe 2D chống xao nhãng.<br>- Ngồi học theo nhịp **Ngắt quãng / Chuyên sâu**, hỏi bài NPC bằng **Voice + Vietsub**, trả lời câu kiểm tra cuối phiên, rồi bước vào **Bộ đề chuyển** hoặc **Đấu trường Boss/Solo ELO** kiểm chứng phản xạ. |

### 3.3. 7 Bất biến thiết kế (*Design Invariants*)

1. **Zero-Clutter Focus Shield:** Khi đồng hồ đếm học chạy, toàn bộ yếu tố gây nhiễu (lobby phức tạp, chat nổi, badge thừa) tự động rút lui.
2. **Local-First Alarm & Study Trigger Integrity:** Báo thức và hẹn giờ học chạy local, hoạt động khi offline/Auth lỗi; mode thử thách giữ nguyên không Hoãn, không nút Dừng khẩn cấp miễn phí, tăng âm lượng `60s` và tự tắt sau tối đa `15 phút` (`AGENTS.md §3`, `T148`).
3. **No Silent Penalty / No Guessing Reward:** `uncertain`, lỗi mạng/TTS và dừng hợp lệ không bị trừ EXP/chuỗi; ngược lại khoanh bừa `< 2,5s` không được tính điểm thành thạo (*mastery*) hay combo.
4. **Server-Authoritative Mastery, Economy & ELO:** Mọi phán quyết `correct | incorrect | uncertain`, EXP, Xu Cafe, Vé Thử Thách, sát thương Boss và Elo đều do FastAPI/PostgreSQL chốt qua transaction + idempotency.
5. **Balanced Subject Profile (Lỗi sai + Ưu điểm):** Sau mỗi phiên học/luyện đề/hỏi NPC, hệ thống luôn cập nhật song song **điểm yếu cần vá** lẫn **ưu điểm đang làm tốt** để học sinh thấy hướng đi tích cực.
6. **Copyright & Privacy Boundary:** Tuyệt đối giữ `neverServeVerbatim = True` với corpus nghiên cứu VNHSGE (`local_research_only`), không lưu ảnh bài làm mặc định, không công khai giờ dậy hay TKB chi tiết.
7. **Accessibility & Resilient Fallback:** Mọi giọng nói NPC luôn đi kèm **Vietsub tiếng Việt**; khi offline, quá quota hoặc vượt ngưỡng Binder IPC (`850 KB`), hệ thống tự động hạ cấp mượt về TTS cục bộ hoặc Vietsub chữ, không treo phiên học.

### 3.4. Cơ chế đo lường độ hiệu quả thực tế

- **Chỉ số hiển thị cho người học (tự thấy sự tiến bộ):**
  1. **Lỗi cũ đã tự sửa:** số dạng lỗi từng sai nay làm đúng lại ở Bộ đề chuyển / kiểm tra NPC.
  2. **Ưu điểm vững vàng:** các chuyên đề duy trì tỷ lệ đúng `>= 80%`.
  3. **Delta điểm quy đổi QĐ 764 (`pre_mastery → post_mastery`, mức nâng `0,0–1,0+`):** hiển thị ngay sau khi nộp Bộ đề chuyển.
  4. **Phút tập trung có kiểm chứng:** tổng phút học có vượt qua kiểm tra `Linh Bạn Học` (không tính treo máy).
- **North Star Metric (Hệ thống):** **`Weekly Verified Mastery Gains`** — *Số phiên học thật hoàn tất mỗi tuần mà học sinh sửa đúng `>= 70%` lỗi sai mục tiêu hoặc nâng được điểm Bộ đề chuyển*.
- **Chỉ số phụ trợ (Guardrail Metrics):**
  - *Session Completion Rate* (tỷ lệ phiên tập trung vượt qua kiểm tra NPC).
  - *Repeat-Mistake Reduction Rate* (tỷ lệ giảm lặp lại cùng 1 lỗi sai sau 7 ngày).
  - *Anti-Guessing Clean Rate* (tỷ lệ bài làm không kích hoạt cảnh báo khoanh lụi `< 2,5s`).

---

## Bước 4 — Kiến trúc Multi-Agent & Data Contract

### 4.1. Phân chia 5 luồng làm việc song song

| Luồng Agent | Phạm vi phụ trách | File / Module cốt lõi |
| --- | --- | --- |
| **1. Domain Logic & Ledger** | Hồ sơ lỗi sai/ưu điểm từng môn, quy tắc chống khoanh lụi, tính Delta hiệu quả, ví Xu/EXP/Elo server-authoritative | `learning_profile_service.py`, `schemas.py`, `learning_progress_models.dart` |
| **2. Game 2D & Asset (`Godot 4.3`)** | Quán Cafe 2D sáng sủa ngang, Active Anti-Distraction HUD, NPC Voice + Vietsub player/bridge exclusion, Đấu trường Boss/Solo | `game_godot/scripts/cafe_state.gd`, `cafe_main_controller.gd`, `live_boss_raid_stage.gd` |
| **3. Giao diện & Anti-Distraction UX (`Flutter/Android`)** | Popup 1 câu tối giản, Tích hợp Bộ đề chuyển + đồng hồ QĐ 764 trên `DiagnosticPracticeSheet`, sửa Bridge âm thanh `850 KB` Binder guard | `diagnostic_practice_sheet.dart`, `cafe_npc_dialogue_sheet.dart`, `godot_cafe_fullscreen_host.dart`, `StudySpeechBridgeHandler.kt` |
| **4. Nội dung THPT ~17k / AI Chấm & TTS (`FastAPI`)** | `vnhsge_corpus_analyzer` (fallback blueprint khi thiếu raw), sinh Bộ đề chuyển `60/40`, Gemini Prebuilt Voice TTS + PCM16→WAV + `vietsubSegments` | `vnhsge_corpus_analyzer.py`, `question_generator.py`, `speech_service.py`, `gemini_service.py`, `routes/v1.py` |
| **5. QA & Chống gian lận** | Unit/Integration tests `pytest`, Flutter widget tests, Godot headless checks, audit `neverServeVerbatim`, `check_docs_links`, `check_task_records` | `test_t149_*.py`, `t149_*.dart`, `test_cafe_headless.gd` |

### 4.2. Data Contract & Thứ tự bàn giao

- **Thứ tự bàn giao:** `M1 (Docs/Tasks)` và `M2 (FastAPI Backend)` chạy nền tảng trước → `M3 (Godot 4.3 + WebGL export)` và `M4 (Flutter + Android Kotlin)` tiêu thụ contract API → `Final Gate` xác minh chéo toàn bộ.
- **Contract cốt lõi (`T149`):**
  - `GET /v1/exams/corpus-insights?subject&grade` → `{ totalReferenceEntries, scannedExamFiles, neverServeVerbatim: true, topicDistribution, difficultyMix, conceptKeywords }`.
  - `GET /v1/learning/subject-profile?subject&grade` → `{ subjectCode, masteryPercent, weakTopics[], strongTopics[], npcAskedTopics[], recommendedTargetTier }`.
  - `POST /v1/exams/generate` & `POST /v1/exams/generate-practice` (hỗ trợ `adaptiveMode: "transition" | "standard"`, `timedExam: bool`) → trả thêm `transitionExamMeta: { examDurationMinutes, fullExamDurationMinutes, targetTopicsMix, corpusBackedCount }` (ẩn đáp án nếu `timedExam && transition`).
  - `POST /v1/exams/grade-and-review` (nhận `blurCount`, `totalElapsedMs`, `elapsedMs`, `reasoningNote`) → trả `summary.antiGuessingAudit` và `summary.effectivenessDelta`.
  - `POST /v1/cafe/npc/ask` & `ask-guest` → trả `audioWavBase64`, `ttsModel`, `ttsVoice`, `ttsStatus`, `vietsubSegments[]`, đồng thời ghi nhận signal chủ đề cho user đã đăng nhập.

---

## Bước 5 — Red-Team Critique (Góc nhìn học sinh lớp 12 lười học / lách luật)

| Lỗ hổng Red-Team phát hiện | Cách học sinh lớp 12 khai thác | Bản vá kỹ thuật bắt buộc |
| --- | --- | --- |
| **1. Treo đồng hồ Cafe 25p/50p đi chơi rồi bấm nhận Xu** | Bật bàn Solo `25:00`, đặt điện thoại xuống làm việc riêng, hết giờ hoặc bấm `Nghỉ/Đóng` để bỏ qua câu hỏi kiểm tra vẫn ăn Xu. | Neo đồng hồ theo `wall-clock` (`Time.get_unix_time_from_system()`), khóa nút `Đóng` lách `break_check` (đẩy thẳng vào phạt nhắc/câu chốt), bắt buộc vượt qua `Linh Bạn Học` mới ghi nhận phiên học & giới hạn trần Xu/ngày trên server ledger. |
| **2. Khoanh lụi siêu nhanh ("spam A/B/C/D") ở Luyện đề** | Bấm liên tục A/B/C/D trong 1 giây mỗi câu để hoàn thành nhanh Bộ đề chuyển, lấy EXP và làm sai lệch chỉ số sửa lỗi. | Đo `elapsedMs` từng câu ở `DiagnosticPracticeSheet` + kiểm toán server `evaluate_submission_anti_guessing`: 1 câu `< 2500ms` ghi cờ audit; `>= 2` câu `< 2500ms` liên tiếp hoặc đang ở đề bấm giờ bật ngay **micro-checkpoint bước suy nghĩ** và không cộng mastery/bonus nếu bị gắn cờ khoanh lụi. |
| **3. Tự mở phòng nhóm / cày Elo bằng tài khoản phụ hoặc thoát app tránh làm ấm** | Tắt app khi popup làm nóng bật lên để trốn học, hoặc tự ghép với tài khoản clone đấu PvP cày Elo & Xu. | Trigger báo thức/lịch học chạy local `AlarmManager` không phụ thuộc Auth; đấu PvP/Boss tiêu thụ **Vé Thử Thách** chỉ kiếm được từ học thật, ghép cặp Elo/Lớp/Môn trên server có chặn rematch spam cùng cặp và giữ `server-authoritative` toàn bộ HP/Combo/Elo. |
