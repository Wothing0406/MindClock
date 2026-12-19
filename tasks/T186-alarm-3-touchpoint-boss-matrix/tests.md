# Tests & Bug-Check Plan — T186

| TC | Maps to | Kịch bản kiểm thử & Rủi ro bug | Status |
|---|---|---|---|
| TC-1 | AC-1 | `THPT_SUBJECT_BOSS_ROSTER` đủ 12 môn, tách riêng `CONG_NGHE_CN` và `CONG_NGHE_NN`, không còn `CONG_NGHE` | PASS (`test_t186_boss_matrix_3_touchpoints.py`) |
| TC-2 | AC-2 | Hẹn `VAT_LY` → cả 3 pha `unlock | mid_check | end_test` trả đúng câu `VAT_LY` từ `matrixId` | PASS (`test_t186_boss_matrix_3_touchpoints.py`) |
| TC-3 | AC-3 | 1 ca chỉ sinh `mid_check` đúng 1 lần (`409 MID_CHECK_ALREADY_USED` lần 2); `deferredPaper` trả `penaltyXp=0`, `streakLost=False` | PASS (`test_t186_boss_matrix_3_touchpoints.py`) |
| TC-4 | AC-4 | `forecast` trả `insufficient_data` ở 0–1 lượt, chuyển `estimated` khi `>= 2` lượt thật & trừ giáp Boss | PASS (`test_t186_boss_matrix_3_touchpoints.py`) |
| TC-5 | AC-2 | Đổi sang `matrixId` mới (`CONG_NGHE_NN`) → trả ngay Boss & câu `CONG_NGHE_NN` | PASS (`test_t186_boss_matrix_3_touchpoints.py`) |

## Kết quả chạy thực tế (2026-12-19)
- Backend pytest: `Push-Location services/api; .\.venv\Scripts\pytest.exe tests/test_t186_boss_matrix_3_touchpoints.py -v` → **`1 passed, 1 warning in 12.42s`**.
- Web PWA: `npm --prefix apps/ios-pwa run build && npm --prefix apps/ios-pwa test -- --run` → **`vite build` clean (66 modules), `8 passed (8)` files / `27 passed (27)` tests**.
