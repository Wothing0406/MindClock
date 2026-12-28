# Spec — T219

- **AC-1:** Flutter `MathFormulaText` phục hồi chuỗi LaTeX bị nuốt `\` (`\f`→`rac{`, `\t`→`ext{`/`imes`).
- **AC-2:** Flutter `QuestionDiagramCard.inferFromPrompt` & `DiagnosticQuestionBank` khóa `heating_curve`/`pv_diagram`/`magnetic_loop` chỉ cho `VAT_LY` (không vẽ đồ thị nhiệt cho đề Hóa học).
- **AC-3:** Flutter `WellbeingAndReviewCard` bỏ khối toy `Ý a/b/c/d`, đồng bộ UX gọn nhẹ với Web (3 nút chọn nhanh + thu gọn chi tiết nhịp ngủ).
- **AC-4:** Flutter `MorningQuestionPopupModal` + `MindClockShellScreen` + `CafeHubScreen` + `GodotCafeFullscreenHost` hiển thị đúng buổi (`sáng/trưa/chiều/tối`) và truyền thẳng `subjectCode` đã giải vào Godot bàn học (`solo-study-room`).
- **AC-5:** Nâng đồng bộ `webBuildId = 2026.12.28-t219`, `mindclock-ios-shell-v21`, `androidVersionCode = 5` (`0.3.2+5`), build APK release và đẩy lên `/download/mindclock-android.apk` + rebuild VPS containers.
