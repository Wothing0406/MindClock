# Tests & Bug-Check Plan — T189

| TC | Maps to | Kịch bản kiểm thử & Rủi ro bug | Status |
|---|---|---|---|
| TC-1 | AC-1 | Tạo Chặng 6 ngày từ Ma trận 4 ô → 4 ngày `focus` (70%), 2 ngày `review_mix` (30%) | PASS (`test_t189_group_sprint_alarm_sync.py`) |
| TC-2 | AC-2 | User B cùng tổ hợp bấm `enroll` → tạo `Alarm` thật và trả payload `matrixId`/`cellId` | PASS (`test_t189_group_sprint_alarm_sync.py`) |
| TC-3 | AC-2 | User C khác tổ hợp cố `enroll` → `403 TRACK_MISMATCH` | PASS (`test_t189_group_sprint_alarm_sync.py`) |
| TC-4 | AC-3 | User B có báo thức cá nhân `19:35` (±15p) → `409 ALARM_CONFLICT`; chọn override thì đăng ký thành công | PASS (`test_t189_group_sprint_alarm_sync.py`) |
| TC-5 | AC-4 | `archive-and-clean` Ma trận cũ → tự huỷ sprint và tắt `Alarm` nhóm liên kết | PASS (`test_t189_group_sprint_alarm_sync.py`) |
| TC-6 | AC-5 | Payload `enroll` đồng bộ vào bảng `alarms` dùng chung cho offline local alarm Android/iOS (`shortcutPayload`) | PASS (`test_t189_group_sprint_alarm_sync.py` — test máy thật Android deferred) |
| TC-7 | AC-2 | Rời sprint → tắt chuông nhóm, giữ nguyên chuông cá nhân đang bật | PASS (`test_t189_group_sprint_alarm_sync.py`) |
| TC-8 | AC-1 | Xin dời ca giới hạn 2 lần/tuần (`429 RESCHEDULE_LIMIT_REACHED`); khung giờ `23:45` → `streakEligible: false` | PASS (`test_t189_group_sprint_alarm_sync.py`) |

## Kết quả chạy thực tế (2026-12-19)
- Backend pytest: `Push-Location services/api; .\.venv\Scripts\pytest.exe tests/test_t189_group_sprint_alarm_sync.py tests/test_t185_matrix_anti_bypass_vault.py -v` → **`2 passed, 1 warning in 6.40s`**.
- Web PWA: `npm --prefix apps/ios-pwa run build && npm --prefix apps/ios-pwa test -- --run` → **`vite build` clean (66 modules), `8 passed (8)` files / `27 passed (27)` tests**.
