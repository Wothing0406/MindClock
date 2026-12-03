# Kế hoạch và kết quả kiểm thử T114

| ID | AC | Kịch bản | Kết quả mong đợi | Kết quả thực |
| --- | --- | --- | --- | --- |
| TC-01 | AC-01 | Kiểm tra Security Headers & `/demo=404` ở `production` + `GZip` | Header bảo mật đầy đủ, `/demo` & `/product` trả `404` | PASS (`pytest test_t109` + live `https://api.ieltsoasis.site` trả `/demo=404`, `/product=404` + CSP/XFO/nosniff `04/12/2026`) |
| TC-02 | AC-02 | Bắn vượt ngưỡng Rate Limiter trên `/v1/auth/login` ở `production` | Trả `429 RATE_LIMITED` + header `Retry-After` | PASS (`test_t114_production_rate_limit_and_apk_redirect` trả `429` + `Retry-After: 60` `04/12/2026`) |
| TC-03 | AC-03 | Kiểm tra `/robots.txt`, `/sitemap.xml`, `?v=t114` cache & `APK_DOWNLOAD_REDIRECT_URL` | `/robots.txt` & `/sitemap.xml` `200`, CDN APK redirect `302` | PASS (`pytest` + live `https://api.ieltsoasis.site` `200`; redirect `302` tested `04/12/2026`) |
| TC-04 | AC-04 | Kiểm tra CSS/JS animation hooks + `node --check` + live domain `https://api.ieltsoasis.site` | Animation có `prefers-reduced-motion`, syntax OK, live PASS | PASS (`node --check` OK; `pytest -q`: `36 passed, 1 warning in 34.61s` + live PASS `04/12/2026`) |
