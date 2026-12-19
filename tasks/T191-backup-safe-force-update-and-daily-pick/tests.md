# Tests — T191

| TC | Maps to | Kịch bản kiểm thử | Status |
|---|---|---|---|
| TC-1 | AC-1 | `/v1/app-version` và `/api/v1/app-version` trả `webBuildId = minWebBuildId = '2026.12.19-t191'`, `forceWebUpdate = true`, `backupRequiredBeforeUpdate = true` | PASS (`test_t191` + live VPS) |
| TC-2 | AC-2 | `POST /v1/app-version/backup-snapshot` lưu vào `AiWorkBackup`; Web PWA lưu `mc_pre_update_backup_v1` (loại trừ token/secret), tự khôi phục khóa thiếu sau reload và hiện modal bắt buộc cập nhật khi `isRequired = true` | PASS (`test_t191` + `t191UpdateBackup.test.tsx`) |
| TC-3 | AC-3 | `daily-pick` ưu tiên Ma trận sắp thi & TKB hôm nay; `groups/{id}/daily-subject` chỉ trả giao tập 100% thành viên (`CONG_NGHE_CN`/`NN` tách riêng) | PASS (`test_t191`) |
| TC-4 | AC-1 | Live VPS `100.127.204.9`: `/v1/app-version`, `/api/v1/app-version` đều `2026.12.19-t191`, `/sw.js` `v16`, `/v1/schedule/daily-pick` & `/v1/groups/test/daily-subject` `401` | PASS |
