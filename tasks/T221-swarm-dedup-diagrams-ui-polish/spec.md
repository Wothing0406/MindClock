# Đặc tả nhiệm vụ — T221

## Vấn đề và kết quả mong muốn

Học sinh THPT đang gặp 3 nhóm vấn đề lớn:
1. **Lặp câu hỏi & lẫn nhánh môn Công nghệ:** Đề luyện/Boss Arena (nhất là Hóa, Lý, Toán) còn bị lặp câu gần giống trong cửa sổ ngắn; môn Công nghệ cần tách cứng `CONG_NGHE_CN` (Công nghiệp) và `CONG_NGHE_NN` (Nông nghiệp) xuyên suốt DB, enum, API, UI và prompt.
2. **Sơ đồ/hình minh họa thiếu kỷ luật:** Một số bài không cần hình vẫn bị vẽ hình rác/sai môn, bài có hình bị sai dạng/tham số, hoặc bài thực sự cần hình (đồ thị, BBT, mạch, giản đồ, pin, hình chóp, Oxyz) lại thiếu hình chuẩn.
3. **Giao diện chưa đồng bộ & thiếu micro-interactions:** Cần đồng bộ hiệu ứng phản hồi nhẹ nhàng (tôn trọng `Reduce Motion`), vùng bấm `>= 36x36px`, không tràn ngang `390x844`/`1280x800`, nút `<= 4` từ tiếng Việt tự nhiên, 0 nhãn kỹ thuật lộ UI.

## Phạm vi

- **Trong phạm vi:**
  - Bộ prompt mẫu `.team/prompts/`, cập nhật `lessons-global.md` & `lessons-recent.md`.
  - Slice `S1-DEDUP-AI` (`ai-dedup-builder`): Chống lặp 30–50 câu, tách `CONG_NGHE_CN` / `CONG_NGHE_NN`, chuẩn QĐ 764 & Dual-Pass `generator -> verifier`.
  - Slice `S2-DIAGRAMS-STRICT` (`diagram-builder`): Ma trận `needs_image` nghiêm ngặt theo môn, khóa `subjectCode`, kiểm chứng/sinh SVG/PNG cục bộ chuẩn tham số, fallback `onError`.
  - Slice `S3-UI-POLISH-SYNC` (`ui-polish-builder`): Micro-interactions, vùng bấm/overflow, đồng bộ copy tiếng Việt tự nhiên (`<= 4` từ, 0 nhãn kỹ thuật).
- **Ngoài phạm vi:** Đập bỏ kiến trúc hiện tại, tạo mock ở luồng chính, tự thêm tính năng ngoài 3 slice, hoặc đốt quota `GEMINI_API_KEY` hàng loạt trong unit test.
- **Tài liệu chuẩn:** `AGENTS.md`, `.team/rules/01..05`, `.team/skills/skill-*.md`.

## Yêu cầu kiểm chứng được

| ID | Điều kiện | Hành vi hệ thống phải làm | Bằng chứng/test |
| --- | --- | --- | --- |
| AC-01 | Khi học sinh làm/đấu Boss liên tiếp 30–50 câu trong cùng môn | Không lặp `question_hash` hoặc `normalized_stem` gần giống trong cửa sổ chống lặp | TC-01 (`pytest` / `verify_ai_loop.py`) |
| AC-02 | Khi chọn `CONG_NGHE_CN` hoặc `CONG_NGHE_NN` | Dữ liệu/enum/API/UI/prompt giữ đúng nhánh, không trộn CN sang NN | TC-02 (`pytest` / contract check) |
| AC-03 | Khi câu hỏi thuần chữ/lý thuyết (`needs_image: false`) | Không tự suy luận hay vẽ hình trang trí/sai môn | TC-03 (`verify_images.py` / `pytest`) |
| AC-04 | Khi câu hỏi yêu cầu quan sát hình/đồ thị/mạch/Oxyz (`needs_image: true`) | Sinh/trả sơ đồ chuẩn đúng môn & tham số khớp đề; lỗi ảnh có fallback sạch | TC-04 (`verify_images.py` / ảnh chụp) |
| AC-05 | Khi mở Web trên `1280x800` và `390x844` | `overflowX = false`, nút `>= 36x36px`, nút `<= 4` từ, 0 nhãn kỹ thuật lộ UI, có hiệu ứng phản hồi mượt (tôn trọng `Reduce Motion`) | TC-05 (Playwright `after_*.png` + `npm test`) |
| AC-06 | Khi hoàn tất task record & tài liệu `.team/` | `check_task_records.py` và JSON `.team/*.json` đều hợp lệ | TC-06 |

## Hợp đồng và trường hợp biên

- **Chi tiết từ `.team/qa_report.json` vòng 1 (`#13`):** Đã chuyển toàn bộ `QA-001`..`QA-006` vào `.team/backlog.json` với phân vùng file không chồng chéo giữa 3 builder:
  - `S1-DEDUP-AI` (`ai-dedup-builder`): `services/api/**`, `services/ios_web_api/**`, `scripts/verify_ai_loop.py` (bao gồm cả phần backend của `QA-002` trong `diagram_spec_service.py`, `QA-003` từ `LaTeX` trong `v1.py`/`routers.py`, `QA-004` HTTP 500 `/v1/cafe/channels`, `QA-006` duplicate check & raid exclude IDs).
  - `S2-DIAGRAMS-STRICT` (`diagram-builder`): `QuestionDiagramCard.tsx`, `question_diagram_card.dart`, `diagnostic_question_bank.dart`, `scripts/verify_images.py`.
  - `S3-UI-POLISH-SYNC` (`ui-polish-builder`): `styles.css`, `TodayDashboardScreen.tsx`, `WakeChallengeScreen.tsx`, `AiPracticeAndTutorScreen.tsx`, `CafeGameScreen.tsx`, `StreakFlameBanner.tsx`, `App.tsx`. (Ghi chú riêng 3 file ngoài phạm vi `vite.config.ts:11`, `AuthScreen.tsx`, `FloatingMiniPetOverlay.tsx` nếu cần xin `@coordinator` duyệt mở rộng.)
- **Case biên chính:** `existing_spec` sai môn; dữ liệu cũ `'CONG_NGHE'` không nhánh; `aSign < 0` ở BBT; `\frac{1}{3}` và `\cos` có pha `φ`; iframe Cafe tự nhúng ngược chính SPA; viewport mobile `390x844` thẻ nổi đè chữ; nút cập nhật `> 4` từ/gãy 3 dòng; mất quota Gemini -> fallback `verified_bank`.

## Quyết định/mâu thuẫn

- `CONG_NGHE_CN` / `CONG_NGHE_NN` được khóa làm hai mã nhánh tách biệt xuyên suốt backend/AI/UI; tương thích ngược với giá trị cũ `CONG_NGHE` sẽ được chốt rõ trong `S1-DEDUP-AI` dựa trên hiện trạng DB/API từ `qa-eyes`.
- Kiểm chứng AI ưu tiên fixture/mock unit test cô lập + tối đa số lượt gọi tối thiểu nếu cần live verify, tránh đốt quota `GEMINI_API_KEY`.
