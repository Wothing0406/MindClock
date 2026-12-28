# Kế hoạch và kết quả kiểm thử — T209

| ID | Liên kết AC | Kịch bản | Kết quả thực/ngày |
| --- | --- | --- | --- |
| TC-01 | AC-01 | `_normalize_evolving_doc()` giữ `contextPassageVi` và từ chối câu `"cân bằng hệ thống"` | PASS (2026-12-28): `test_t153_ios_web_bff.py` `3/3` |
| TC-02 | AC-02 | Sinh `TRUE_FALSE` `HOA_HOC` & `VAT_LY` qua `build_diverse_vnhsge_backup_question` | PASS (2026-12-28): `test_hoa_ly_science_verifier.py` `8/8` |
| TC-03 | AC-03 | Dọn prod PostgreSQL `evolving_firestore_docs` | PASS (2026-12-28): `DELETE 38`, `remaining_bad = 0`, `total_remaining = 343` |
| TC-04 | AC-04 | Live VPS HTTP `200` nội bộ + kiểm tra browser | PASS nội bộ VPS (`127.0.0.1:18088`): `/health`, `/v1/health`, `/api/v1/health`, `/`, `/godot-cafe/index.html`, `/godot-cafe/index.pck.gz` đều `200`. Public `https://mindclock.online` qua browser bị Cloudflare Turnstile (`HTTP 403`, dừng đúng quy tắc). |

Bổ sung: Web PWA `vitest` `13/13` (`38/38`), `tsc -b` + `vite build` (`2.46s`). Ghi nhận 1 assert cũ ngoài phạm vi tại `services/ios_web_api/tests/test_t169_parity_avatar_email_and_icons.py:223` (`2026.12.19-t195` vs `2026.12.10-t175`).
