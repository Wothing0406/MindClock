# Kế hoạch và kết quả kiểm thử T118

| ID | AC | Kịch bản | Kết quả mong đợi | Kết quả thực |
| --- | --- | --- | --- | --- |
| TC-01 | AC-01 | Kiểm tra header `/` (`no-store`) & ma trận Web/Android/iOS trong `index.html` | `Cache-Control: no-store`, đủ nội dung 3 nền tảng | PASS (`pytest test_t109` + live `https://api.ieltsoasis.site` `04/12/2026`) |
| TC-02 | AC-02 | Gọi `POST /v1/cafe/npc/ask` với `npcId="minh-barista"`, `subjectCode="HOA_HOC"`, `gradeLevel="Lớp 12"` & check `portal.js` (`ecoStorageKey`, `getStoryChapters`, `npc-subject-select`) | Trả `subjectCode == "HOA_HOC"` & gợi ý đúng môn Hóa; JS syntax OK | PASS (`test_t118_npc_accepts_any_study_subject_override` + `node --check` `04/12/2026`) |
| TC-03 | AC-03 | Kiểm tra Flutter (`flutter analyze`, `t097` hitbox ở debug vẫn pass, `t115` & chọn môn `cafe-npc-subject-HOA_HOC`, bỏ chữ `Foot-Hitbox`) | `0 issues`, all Flutter tests PASS | PASS (`flutter analyze 0 issues`, `19/19 PASS` `04/12/2026`) |
| TC-04 | AC-01..03 | Rebuild Docker & verify live `https://api.ieltsoasis.site` | Live PASS & cleanup sạch | PASS (`no-store`, `googleEnabled=True`, `mailinator->422`, cleanup `202` `04/12/2026`) |
