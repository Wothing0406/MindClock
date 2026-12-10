# Spec — T175

## Acceptance Criteria
- **AC1 (AI Prompt CoVe, Strict Curriculum Scope & Clean UI):**
  - Prompt Gemini đơn lẻ và batch dùng bước giải nháp + tự kiểm chứng (`_reasoningScratchpad`), bỏ ép 1 câu `<= 95` ký tự, hạ temperature (`0.35`), bật `thinkingLevel: 'medium'`, batch truyền đúng `pacing` từng câu và tráo phương án; `verify_and_reconcile_question_payload` từ chối câu mâu thuẫn thay vì tự sửa `correctIndex`.
  - Không còn rò kiến thức chưa học sang HK1/Lớp dưới (`_filter_pool_by_allowed_topics`, `resolve_slot_directive_for_topic`, `get_pacing_context`, `SHORT_ANSWER` Sinh/Tin/CN), sửa các bug toán học ở `vnhsge_dynamic_backup.py`, sửa lỗi `dict` `shortAnswer` ở `ios_web_api/app/repositories/challenge_repository.py`, và quét sạch mọi nhãn kỹ thuật (`Lv.`, `Bậc x/4`, `[Thực tiễn ...]`, `AI`, `Đốt giờ thật`, `tối đa 4 ký tự`, `({match.formatMode})`).
- **AC2 (Background Auto-Update System — Web PWA & Android):**
  - `GET /v1/app-version` và `GET /api/v1/app-version` trả `webBuildId`, `androidVersionName`, `androidVersionCode`, `minAndroidVersionCode`, `apkDownloadUrl`, `releaseNotesVi`.
  - Nginx `location /` không cache `index.html`; `sw.js` (`v15`) xử lý `SKIP_WAITING` & `PURGE_ALL_CACHES`; `main.tsx` + `App.tsx` tự kiểm tra cập nhật khi mở app/chuyển tab/định kỳ, hiện banner cập nhật & xóa cache cũ.
  - Android bump `0.2.0+2`, sửa `app.dart` không giữ `ieltsoasis.site` từ compile-time define, kiểm tra `/v1/app-version` lúc khởi động & trong Cài đặt + gợi ý nút tải APK cập nhật khi lỗi ở bản cũ.
- **AC3 (1–2 Tap Personal Schedule & Timetable UX):**
  - Web & Android cho phép thêm tiết học/việc hôm nay trong 1–2 chạm (chọn môn đang học + khung giờ mặc định hoặc chữ nhanh), gom nhập file/ảnh/dán vào 1 nút `Nhập thời khóa biểu`, tắt tự động đẻ thêm báo thức trùng, dọn chuông liên kết khi xóa việc, thu gọn `AlarmEditorModal` và `OnboardingPlanModal` khi sửa lộ trình.
- **AC4 (Game Hitbox & Logic Fixes — Godot + Web PWA):**
  - Godot tách Collision Layers/Masks, collider vật thể theo kích thước thực tế, sửa `APPROACH_PLAYER` kẹt, ellipse AoE hitbox khớp 100% hình vẽ isometric, cooldown Dodge + bỏ giật clamp `310..442`, không thưởng Boss khi `DEFEAT` hoặc luyện 0 câu đúng, fix `canonical_answer`/`answer` Part III, load `idle-0.png`, nâng `peer_actor` scale lên `1.05`, Việt hóa `HP/MP/CRIT/AoE/Lv./EXP`, export sạch qua `build_godot_cafe.py`.
  - Web PWA `CafeGameScreen` nhận `postMessage`, thêm nút `Né đòn`; `FriendlyPvpPanel` khởi tạo `tfDraft` = `[null, null, null, null]`; `FocusShiftScreen` tự mở/nộp ca khi hết giờ.
