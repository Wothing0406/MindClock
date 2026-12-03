# Kế hoạch và kết quả kiểm thử T113

| ID | AC | Kịch bản | Kết quả mong đợi | Kết quả thực |
| --- | --- | --- | --- | --- |
| TC-01 | AC-01 | Kiểm tra HTML `/` & `/download` | Có SVG `viewBox="0 0 512 512"` (`class="brand__svg"`) MindClock, không chứa `M★` | PASS (`pytest test_t109` + live `https://api.ieltsoasis.site` `04/12/2026`) |
| TC-02 | AC-02 | Kiểm tra spawn/NPC/seat không đè lên colliders trong `portal.js` + `node --check` | 0 spawn/NPC chồng collider trên cả 4 map | PASS (`node --check` OK; `cafe-main: 20 colliders`, `solo: 11`, `group: 9`, `boss: 10`, 0 overlap `04/12/2026`) |
| TC-03 | AC-03..05 | Kiểm tra DOM IDs & endpoint JS (`questionText:`, `replyTextVi`, `/v1/cafe/npc/dynamic-lines`, `/v1/questions/personalized`, `/v1/leaderboard/weekly`, `KeyF`, `KeyB`) | Đủ toàn bộ hợp đồng & endpoints | PASS (`pytest -q`: `9 passed, 1 warning in 13.25s` `04/12/2026`) |
| TC-04 | AC-01..05 | Rebuild Docker `api-api-1` & test live `https://api.ieltsoasis.site` | `200 OK` mọi route + AI `/v1/cafe/npc/ask` + `/v1/questions/personalized` + `/v1/leaderboard/weekly` + cleanup | PASS (rebuild `api-api-1`; live `/v1/cafe/npc/ask` trả Gemini reply thật, `/v1/questions/personalized` `ai_personalized_draft`, `DELETE /v1/me` `202`) |
