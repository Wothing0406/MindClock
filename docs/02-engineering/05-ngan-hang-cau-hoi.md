# Ngân hàng câu hỏi nhiều môn và quyền nguồn

**Quy tắc P0:** câu chấm/cho XP đến từ ngân hàng **đã được đội và người có chuyên môn duyệt**, không sinh trực tiếp khi chuông reo/ghép trận. EduSkills-VN + Gemini có thể đề xuất câu, rubric, gợi ý và mở màn dưới dạng bản nháp; không tự publish. `data/sources/registry.json` là metadata; corpus nghiên cứu local không phải ngân hàng đã tích hợp. [AI/chấm](06-ai-va-cham-bai.md), [SQL](03-du-lieu-sql.md), [EduSkills adapter](11-eduskills-vn-tich-hop.md).

## 1. Một item xuất bản cần gì

```json
{
  "questionId": "team-math9-001",
  "revision": 1,
  "locale": "vi-VN",
  "subjectCode": "TOAN",
  "gradeBand": "9",
  "curriculumId": "vietnam-2026-reviewed",
  "topicId": "linear_equation",
  "learningOutcome": "Giải phương trình một ẩn đơn giản",
  "difficultyBand": 1,
  "formatType": "short_answer",
  "stem": "Giải 2x + 4 = 10.",
  "reasoningPromptVi": "Viết một bước biến đổi bạn đã làm.",
  "answerSpec": { "canonicalValue": "3", "acceptedVariants": ["x=3"] },
  "rubric": { "requiredCheckpoints": ["trừ 4 hai vế", "chia 2 hai vế"] },
  "modeEligibility": ["practice", "alarm"],
  "source": { "kind": "team_authored", "licenseScope": "team_owned" },
  "status": "draft"
}
```

Ví dụ **chỉ là bản nháp minh họa**, không tự được coi đã có reviewer. Bản published cần `editorId`, `reviewerId`, `approvedAt`, `rubricRevision`, `contentHash`, `scoringPolicyVersion`, bằng chứng quyền. Answer/rubric giữ server-only trước reveal. Sửa stem/đáp án/rubric tạo revision bất biến; phiên/trận ghim revision.

## 2. Taxonomy và format

`subject → gradeBand → curriculumId → topicId → learningOutcome → difficultyBand(1–4) → formatType`. Cohort đầu THPT 10–12 dùng catalog có nguồn Bộ GD&ĐT/reviewer; môn người dùng chọn phải khớp lớp và chương trình, trường hợp môn riêng có lịch nhưng chưa chắc có pool. Hỗ trợ `single_choice`, `true_false_4`, `short_answer`, `open_response` với UI/rubric riêng; không tự biến câu cũ 4 lựa chọn thành đúng/sai. Toán/Lý/Hóa có đáp số, đơn vị, tolerance và bước giải; Anh có accepted variants/ngữ pháp, phát âm chỉ nghiên cứu; Sử/Địa/Sinh/Tin/Kinh tế pháp luật cần nguồn/thuật ngữ; Ngữ văn/đọc hiểu mở dùng feedback, **không chấm nhị phân ranked** khi chưa kiểm định. Một câu khoanh đúng nhưng lý do sai rõ không được coi hiểu đúng trong luồng yêu cầu trình bày. [Catalog](10-catalog-chuong-trinh-va-ke-hoach.md).

Trong alarm và PvP, ngân hàng xuất bản phải có phiên bản **tự luận ngắn đã được người duyệt chuyển thể**: prompt, đáp án, checkpoint trình bày, cách giải tương đương, thời gian ước lượng và rubric. Gemini có thể tạo bản nháp chuyển trắc nghiệm thành tự luận để biên tập viên xem, nhưng không publish/chấm điểm tự động từ câu chuyển thể chưa duyệt. Điều này giảm gọi model đúng giây reo/ghép trận và tránh câu mơ hồ. Ảnh chụp mới từ camera có thể yêu cầu trong mode cụ thể, song vẫn có đường nhập chữ và không chống điện thoại thứ hai; tốc độ/ảnh không tự là nhãn gian lận.

Lượt sáng có thêm `MorningCard` published gắn `hook` 6–12 giây, `questionRevision` và `reveal` như [hợp đồng EduSkills](11-eduskills-vn-tich-hop.md). Hook có thể bỏ qua, **câu không thể bỏ qua để nhận EXP/chuỗi**. Kiểm `MorningCard.learningOutcome == question.learningOutcome` và reviewer xác nhận cảnh minh họa đúng outcome; fallback chữ/Reduce Motion, asset quyền và độ dài; đoạn kết xem sau lượt dù người dùng bỏ lượt. Không dùng sự tò mò để che đáp án, kéo dài chuông hoặc yêu cầu xem quảng cáo.

Mỗi asset video/ảnh/âm của hook phải qua [sổ nguồn và đường duyệt](../01-product/11-canh-mo-man-va-nguon-video.md). Link stock là **ứng viên**, không tự thành `published` vì có chữ “free”; asset retire không được làm mất câu hoặc làm chậm chuông.

Mỗi môn có trạng thái `not_available`, `practice_only`, `friendly_enabled`, `ranked_enabled` theo chất lượng nội dung/chấm, không theo nhu cầu marketing. Tổ hợp thi là tập môn người học chọn, không ép toàn bộ; trong PvP chỉ ghép khi có **một môn chung cùng khối/chương trình/pool**. Không có câu đã duyệt: UI nói rõ, cho chọn môn khác/ôn sau/chỉ chuông.

## 3. Chọn câu và adaptive

Ưu tiên môn trong TKB hôm nay đã được người dùng xác nhận, sau đó môn ưu tiên/chủ đề yếu/câu chưa lặp. Ba **phiên có bài chấm hợp lệ** đầu của mỗi người ở band 1, không phải ba ngày liên tục. Từ phiên 4, xét 5 phiên cùng môn/chủ đề: ≥4 đúng và ít uncertain → đề xuất +1 band; ≤1 đúng → −1; còn lại giữ. Tối đa +1 band sau 7 phiên hợp lệ; không vượt trần Dễ/Vừa/Thử thách do người dùng chọn. Bài sáng đầu tiên ưu tiên câu ước lượng 1–3 phút, không mặc định tăng khó vì người dùng dậy đúng giờ. Thiếu câu đủ chất lượng thì giữ band/chọn môn khác, không phát AI draft cho XP. Rank không quyết định độ khó báo thức. PvP dùng cùng bộ/rubric cho hai bên, không áp adaptive riêng trong trận.

## 4. Pipeline nội dung và dữ liệu ngoài

`registry + quyền → raw local cách ly → parse → normalize → quarantine lỗi/trùng/quyền → người dạy duyệt đáp án/rubric/độ khó → publish revision → pool theo mode`. Import mặc định `dry_run`, không có `publish_all`. Báo cáo số `seen/parsed/quarantined/awaiting_rights/awaiting_rubric/reviewed/published` và hash/adapter version. Raw corpus/ảnh bên thứ ba không commit, không đưa lên cloud/app khi chưa có quyền từng nguồn/item/ảnh. Repo VNHSGE/VMLU/ViMMRC được nêu trong tài liệu cũ chỉ là **nguồn nghiên cứu**, không tự có giấy phép phát hành câu/ảnh; không suy nhãn độ khó từng câu từ tên dataset. Item mơ hồ, đáp án thiếu, hình/LaTeX lỗi, không hợp chương trình → quarantine.

## 5. QA nội dung

Hai người (biên tập/reviewer) độc lập kiểm stem, đáp án, giải thích, rubric, phương án nhiễu, câu chữ `vi-VN`, bản quyền, khối/năm, thời gian ước lượng và mọi cách giải hợp lệ. Content test cho variant trùng, đơn vị, dấu thập phân, bốn ý đúng/sai đủ, đáp án thuộc lựa chọn, script injection trong stem, asset tồn tại, publish không reviewer, retire revision đang dùng. Trước ranked cần thử với người học để hiệu chuẩn tỷ lệ đúng/thời gian và đánh giá chấm công bằng. [Test matrix](../03-quality/01-ke-hoach-kiem-thu.md).

## 6. Engine tiến hóa đa môn theo năm học & Vòng lặp đào thải câu dễ (`T136`)

- **Khuôn mẫu tham khảo `vnhsge_templates` ([`ingest_vnhsge.py`](../../scripts/ingest_vnhsge.py), [`firestore.rules`](../../firestore.rules)):** chỉ lưu khung kiến thức đã ẩn số liệu thành `<NUM>` và loại bỏ toàn bộ lựa chọn A/B/C/D gốc (`neverServeVerbatim = true`, `allow read, write: if false;` đối với client). Tuyệt đối không phục vụ nguyên văn câu hỏi cũ từ dataset nghiên cứu cho người dùng cuối.
- **Đồng bộ tiến độ & xu hướng năm học ([`sync_curriculum_and_blueprint.py`](../../scripts/sync_curriculum_and_blueprint.py)):** tự tính `target_exam_year = N + 1` (khi tháng `>= 9`) hoặc `N`, tuần học từ `05/09`, gọi `gemini-3.5-flash` kèm Google Search Grounding (có fallback deterministic GDPT 2018 35 tuần khi quota `HTTP 429`) lưu vào `curriculum_pacing/latest` (đủ khối `10, 11, 12`) và `exam_blueprints/{target_exam_year}`.
- **Chuẩn định dạng QĐ 764/QĐ-BGDĐT & phân hóa độ khó ([`question_generator.py`](../../services/api/app/services/question_generator.py)):**
  - `TOAN`, `VAT_LY`, `HOA_HOC`, `SINH_HOC`, `TIN_HOC`, `CONG_NGHE`: đủ 3 phần (`MULTIPLE_CHOICE`, `TRUE_FALSE` 4 mệnh đề `a–d`, `SHORT_ANSWER` tối đa 4 ký tự gồm chữ số, `-`, `,` kèm `roundingRuleVi`).
  - `LICH_SU`, `DIA_LY`, `GDKT_PL`: đúng 2 phần (`MULTIPLE_CHOICE` và `TRUE_FALSE` bắt buộc có `contextPassageVi` dẫn nhập tư liệu/bảng số liệu/tình huống pháp luật; không có `SHORT_ANSWER`).
  - `TIENG_ANH`: `MULTIPLE_CHOICE` chuẩn đề mới (`Announcement/Leaflet Cloze`, `Dialogue/Paragraph Arrangement a–e`, `Reading Comprehension`).
  - Chủ đề đang học giữ mức `7,0–8,5 điểm`; chủ đề đã học khi ôn lại tự nâng lên `8,5–9,5+ điểm` gắn bối cảnh thực tế năm hiện hành.
- **Vòng lặp đào thải câu quá dễ ([`quality_feedback_loop.py`](../../services/api/app/services/quality_feedback_loop.py)):** mỗi item trong `generated_questions` theo dõi `examYear`, `attemptCount`, `correctCount`, `status`; khi `attemptCount >= 20` và `correctCount / attemptCount > 0.85`, hệ thống chuyển sang `ARCHIVED_EASY` và đưa tối đa 2 mẫu vào `negative_examples` ở lần sinh tiếp theo.

## 7. Live Gemini 3 Flash, 9+ Boss Đa Môn THPT, Tỷ lệ 60/40 Tiến độ Thực, AI Vision Chấm Viết Tay & Chống Trùng Lặp 100% (`T137`)

- **Pipeline Live Gemini 3 Flash có failover 3 tầng ([`config.py`](../../services/api/app/config.py), [`gemini_service.py`](../../services/api/app/services/gemini_service.py), [`question_generator.py`](../../services/api/app/services/question_generator.py)):**
  - Chuyển model mặc định sang chuỗi **`gemini-3-flash-preview` → `gemini-3.5-flash-lite` → `gemini-flash-lite-latest`** (`maxOutputTokens=4096`, `thinkingLevel: low`) và bật mặc định `prefer_live_gemini = True` khi có API key để sinh câu hỏi và chấm điểm động thời gian thực thay vì kẹt ở fallback tĩnh.
- **Mở khóa đầy đủ Hệ thống Boss 9+ Môn THPT ([`boss_arena_service.py`](../../services/api/app/services/boss_arena_service.py), [`v1.py`](../../services/api/app/routes/v1.py), [`subject_catalog.dart`](../../app/lib/domain/models/subject_catalog.dart), [`cafe_state.gd`](../../game_godot/scripts/cafe_state.gd), [`cafe_main_controller.gd`](../../game_godot/scripts/cafe_main_controller.gd), [`cafe_in_game_overlays.dart`](../../app/lib/ui/features/cafe/views/cafe_in_game_overlays.dart), [`portal.js`](../../services/api/app/web/portal.js)):**
  - Cung cấp `GET /v1/bosses/roster` và `POST /v1/bosses/encounter` cho đầy đủ 9 môn cốt lõi (`Toán`, `Vật lí`, `Hóa học`, `Sinh học`, `Ngữ văn`, `Lịch sử`, `Địa lí`, `Tin học`, `Tiếng Anh`, kèm `GDKT&PL`), mỗi Boss có sprite và tuyệt kỹ chuyên đề riêng (xóa bỏ lỗi gán trùng `boss-ngu-phap` của Tiếng Anh).
- **Đồng bộ tiến độ thực năm học `2026–2027` & chia tỷ lệ `60% / 40%` ([`subject_memory_service.py`](../../services/api/app/services/subject_memory_service.py), [`morning_question_selector.dart`](../../app/lib/domain/services/morning_question_selector.dart)):**
  - Tự động tiến hóa `SubjectMemory` theo tuần học thực tế tính từ `05/09` (ví dụ ngày `05/12/2026` ứng với Tuần 14 Học kì I — môn Toán lớp 12 tự động lên chương **`Vectơ và hệ tọa độ trong không gian Oxyz`**, không kẹt ở `"Tính đơn điệu của hàm số"`).
  - Hàm `select_60_40_topic_plan` phân bổ **`60%`** câu hỏi đúng tuần học hiện tại trên lớp (`CURRENT_WEEK_60`) và **`40%`** câu hỏi ôn tập ngắt quãng các chương đã học hoặc chuyên đề người dùng hay làm sai (`SPACED_REVIEW_40`).
- **Thang độ khó Anti-Triviality theo Level, Chấm ảnh viết tay AI Vision & Chống trùng `100%` (`user_question_history`):**
  - `compute_challenge_difficulty_tier(player_level, boss_level)` leo thang từ Tier 1 đến Tier 4 (`8,5–9,75+ điểm`); `validate_anti_triviality` chặn câu nhận biết 1 bước ở cấp cao và yêu cầu mô hình hóa thực tế (kỹ thuật, kinh tế, đời sống).
  - Phần III (`SHORT_ANSWER`) trên [`diagnostic_practice_sheet.dart`](../../app/lib/ui/features/guest_shell/views/diagnostic_practice_sheet.dart) tích hợp nút **Chụp ảnh bài giải viết tay (AI Vision chấm)** song song với ô nhập bàn phím; `grade_handwritten_solution_with_vision` đọc chữ viết tay trên RAM qua Gemini Vision, trích đáp số cuối cùng + chẩn đoán bước nhầm và **không lưu/log ảnh gốc** đúng quy tắc `AGENTS.md §3`.
  - Mọi câu đã phát cho người dùng được lưu chữ ký `exactHash` (`SHA-256`), `skeletonHash` (ẩn tham số số học) và vector `embedding64` chuẩn hóa L2 vào collection `user_question_history` (`allow read, write: if false;` trên [`firestore.rules`](../../firestore.rules)), loại bỏ `100%` câu trùng hoặc tương tự ngữ nghĩa (`cosine >= 0.92`).

## 8. Pipeline phân tích ~17k VNHSGE, Hồ sơ Lỗi sai/Ưu điểm & Bộ đề chuyển (`T149`)

- **Runtime Corpus Analyzer tự chứa (`services/api/app/services/vnhsge_corpus_analyzer.py`):**
  - Đóng gói hoàn toàn trong `services/api/app/` (không import `scripts/ingest_vnhsge.py` để chạy sạch trong Docker container).
  - Khi thư mục raw `data/research/raw/vnhsge/Dataset/VNHSGE-V/JSON format` tồn tại cục bộ, chỉ đọc metadata cấu trúc (môn, khối, độ dài `stem`/`explanation`, `hasDiagramInSource`, phân bậc `THONG_HIEU`/`VAN_DUNG`/`VAN_DUNG_CAO` và từ khóa khái niệm `conceptKeywords`). **Tuyệt đối không** lưu hoặc trả nguyên văn `Question`, `Choice`, `Explanation` (`neverServeVerbatim = True`, tuân thủ `local_research_only` trong [`data/sources/registry.json`](../../data/sources/registry.json)).
  - Khi môi trường deploy/CI không có raw corpus trên đĩa, tự động dùng fallback tất định từ `services/api/app/data/vnhsge_blueprint_index.json` và [`data/research/research-manifest.json`](../../data/research/research-manifest.json) (`17.054` mục / `406` file). Lưu profile tại `vnhsge_corpus_profiles/latest` và mở qua `GET /v1/exams/corpus-insights?subject=...&grade=...`.
- **Hồ sơ Lỗi sai & Ưu điểm từng môn (`services/api/app/services/learning_profile_service.py`):**
  - Tổng hợp liên tục 3 nguồn: `SubjectMemory`/`TopicProgress`, kết quả luyện đề (`record_practice_outcome_signal`) và lịch sử hỏi NPC chuyên môn tại Quán Cafe (`/v1/cafe/npc/ask` → `record_npc_question_signal`).
  - Lưu bền trong `user_learning_profiles` với khóa bắt buộc `doc_id = f"{user_id}_{subject_code}"` (sử dụng UUID nội bộ `User.id` 36 ký tự để đảm bảo tổng chiều dài dưới ngưỡng `String(96)` của `EvolvingFirestoreDoc.id`), cung cấp endpoint `GET /v1/learning/subject-profile?subject=...&grade=...` trả về `weakTopics`, `strongTopics`, `npcAskedTopics`, `masteryPercent` và `recommendedTargetTier`.
- **Tái cấu trúc Luyện đề thành "Bộ đề chuyển" trên mẫu sẵn có (`DiagnosticPracticeSheet` + `/v1/exams/*`):**
  - Giữ nguyên contract cũ của `POST /v1/exams/generate` và `POST /v1/exams/generate-practice`, đồng thời hỗ trợ `adaptiveMode = "transition" | "standard"` và `timedExam: bool`.
  - `select_60_40_topic_plan` và trình sinh đề kết hợp `vnhsge_corpus_profiles` + `user_learning_profiles`: **~60%** câu tập trung vào `weakTopics` + `npcAskedTopics` (vá lỗi sai & kiến thức vừa hỏi NPC), **~40%** câu từ `strongTopics` + tuần học hiện tại để giữ ưu điểm và nâng tầm `+0,5–1,0` điểm.
  - **Thời lượng chuẩn QĐ 764 (`transitionExamMeta`):** `TOAN = 90` phút, `NGU_VAN = 120` phút, các môn thi trắc nghiệm còn lại = `50` phút (`fullExamDurationMinutes`); đề chuyển rút gọn tính `examDurationMinutes = max(5, round(fullExamDurationMinutes * questionCount / fullQuestionCount))`. Khi `adaptiveMode == "transition"` và `timedExam == True`, API đặt `includeSolutionForPractice = False` khi phát đề, chỉ mở đáp án, lời giải và `effectivenessDelta` khi nộp qua `POST /v1/exams/grade-and-review`.
