# Kế hoạch và kết quả kiểm thử T117

| ID | AC | Kịch bản | Kết quả mong đợi | Kết quả thực |
| --- | --- | --- | --- | --- |
| TC-01 | AC-01 | Kiểm tra HTML `/` & JS `portal.js` không còn chữ/nút dev (`btn-hitbox-toggle`, `email rác`, `Chơi thử ngay`, `Tối ưu tài nguyên Web`) | Không còn chuỗi dev/demo | PASS (`pytest test_t109` + live `https://api.ieltsoasis.site` `04/12/2026`) |
| TC-02 | AC-02 | Kiểm tra chặn `mailinator.com` trả `422` & thông báo tự nhiên trên Backend + Flutter | `pytest` + `flutter test` PASS | PASS (`pytest 6 passed`, `flutter test 3/3 PASS` `04/12/2026`) |
| TC-03 | AC-03 | Rebuild Docker & kiểm tra live `https://api.ieltsoasis.site` | Live PASS & cleanup sạch | PASS (`googleEnabled=True`, `mailinator->422`, `NXDOMAIN->422`, cleanup `202` `04/12/2026`) |
