# Handoff — T219

- **Trạng thái:** `done`
- **Thay đổi chính:**
  - Android Flutter (`app/lib/`): `MathFormulaText.repairCorruptedLatex`, khóa `QuestionDiagramCard.inferFromPrompt` + `DiagnosticQuestionBank` theo môn (`VAT_LY`/`HOA_HOC`), viết gọn `WellbeingAndReviewCard` bỏ khối toy `Ý a–d`, cập nhật tiêu đề/lời chúc theo buổi thực ở `MorningQuestionPopupModal` + `MindClockShellScreen`, truyền thẳng `subjectCode` + `initialZone: 'solo-study-room'` từ báo thức vào `CafeHubScreen` → `GodotCafeFullscreenHost`.
  - Đồng bộ bản phát hành `2026.12.28-t219` / `mindclock-ios-shell-v21` / Android `0.3.2+5`, build `app-release.apk` (`92,535,742` B) và đẩy lên VPS `/download/mindclock-android.apk`.
- **Kiểm chứng:** Flutter `analyze` sạch + `7/7` test, Web `46/46` test + build, Backend `14/14` pytest, VPS `healthy` & `HTTP 200`.
- **Điểm tiếp tục:** Tiếp tục P2 nếu người dùng yêu cầu (tách lazy chunk Web hoặc kiểm thử trên máy Android vật lý khi cắm `adb`).
