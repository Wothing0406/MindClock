# Tests — T221

| Hạng mục | Lệnh / Bằng chứng | Kết quả (2027-01-02) |
|---|---|---|
| `S1-DEDUP-AI` | `scripts/verify_ai_loop.py` | PASS (`exit 0`): `HOA_HOC 30/30`, `TOAN 30/30`, `CONG_NGHE_CN 30/30`, `CONG_NGHE_NN 30/30`, `VAT_LY 29/30`; 3/3 bad payloads bị đánh trượt |
| `S2-DIAGRAMS-STRICT` | `scripts/verify_images.py` & `probe_diagrams.py` | PASS (`OK=698 BROKEN=0 MISSING_WHEN_REQUIRED=0 VIOLATIONS=0`; `29/29` khớp đúng) |
| `services/ios_web_api` | `pytest services/ios_web_api/tests` | PASS (`15 passed`, 15.51s) |
| `services/api` | `pytest` (T221/T191/T182/T186/T187/science) | `19 passed, 1 failed` (`QA-008` P2: assert phân bố ngẫu nhiên `CONG_NGHE_CN` `16/30 > 15`) |
| Web `apps/ios-pwa` | `npx tsc -b; npx vitest run; npm run build` | PASS (`tsc=0`, `18 files / 55 passed`, `vite build 4.14s`) |
| Flutter `app/` | `flutter analyze` & `flutter test` (`t221`, `t170`, `t219`) | PASS (`0` lỗi analyze, `12/12 passed`) |
| Live CDP Chrome | `1280x800` & `390x844` + `after_*.png` | PASS (`register=201`, `login_wrong=401`, `login_ok=200`, `core_cafe_channels=200`, `modal=False`, `ovX=False`, `<36px=0`, `banned=[]`, `iframes=0`, `console_errors=[]`) |
| Chưa kiểm chứng | Gemini API live, Godot 2D Xvfb, cài APK qua `adb` | `UNVERIFIED` |
