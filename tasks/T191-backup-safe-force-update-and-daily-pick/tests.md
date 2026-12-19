# Tests — T191

| TC | Maps to | Kịch bản kiểm thử | Status |
|---|---|---|---|
| TC-1 | AC-1 | `/v1/app-version` và `/api/v1/app-version` trả `webBuildId = minWebBuildId = '2026.12.19-t191'`, `forceWebUpdate = true` | pending |
| TC-2 | AC-2 | `POST /v1/app-version/backup-snapshot` lưu vào `AiWorkBackup`, Web PWA `backupLocalStateBeforeUpdate` lưu `mc_pre_update_backup_v1` và chặn đóng modal khi `isRequired = true` | pending |
| TC-3 | AC-3 | `daily-pick` ưu tiên Ma trận sắp thi & TKB ngày mai; `groups/{id}/daily-subject` chỉ trả môn giao tập 100% thành viên (tách `CONG_NGHE_CN`/`NN`) | pending |
| TC-4 | AC-1 | Live VPS `100.127.204.9` xác nhận `webBuildId` mới & 7/7 container healthy | pending |
