# Kế hoạch và kết quả kiểm thử T116

| ID | AC | Kịch bản | Kết quả mong đợi | Kết quả thực |
| --- | --- | --- | --- | --- |
| TC-01 | AC-01 | Kiểm tra live `GET https://api.ieltsoasis.site/v1/auth/providers` | `googleEnabled: true` và khớp Client ID đã cấu hình | PASS (`googleEnabled=True`, đúng Client ID `04/12/2026`) |
| TC-02 | AC-02 | Kiểm tra script audit `portal.js`: 0 collider overlap + 100% NPC/Hero là sprite >= 5KB (>= 16 frames) + không vẽ khung vuông cyan debug | 0 overlap, 0 sprite giả | PASS (`AUDIT OK, errors= 0` `04/12/2026`) |
| TC-03 | AC-03 | Kiểm tra `pytest` DOM IDs (`hero-picker-strip`, `study-subject-select`, `study-minutes-select`, `vietsub-roleplay-actions`, `room-hub-dialog`, `btn-open-rooms-hub`) | `pytest` PASS | PASS (`6 passed, 1 warning in 13.49s` `04/12/2026`) |
| TC-04 | AC-01..03 | Rebuild Docker `api-api-1` & kiểm thử E2E live trên `https://api.ieltsoasis.site` | Live PASS & cleanup sạch | PASS (`googleEnabled=True`, `mailinator->422`, `NXDOMAIN->422`, DB sync & `DELETE /v1/me` `202` `04/12/2026`) |
