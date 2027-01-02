# Tests — T222 (AC <-> TC)

| AC | TC | Lệnh kiểm tra | Kết quả | Ngày / Môi trường |
|---|---|---|---|---|
| AC-1 | TC-1 | `services/api/.venv/Scripts/python.exe -m pytest services/api/tests/test_t221_ai_dedup_verifier.py services/api/tests/test_t222_adaptive_neurosymbolic.py -q` | PASS (`12 passed, 1 warning`) | 2027-01-02 / Local Windows |
| AC-2 | TC-2 | `services/api/.venv/Scripts/python.exe scripts/eval_ai_quality.py` + `scripts/export_dataset.py --include-bank` | PASS (`12/12 môn`, `sympy=6/6`, `science=6/6`, `diagram=8/8`, `sft=72`, `critic=4`) | 2027-01-02 / Local Windows |
| AC-3 | TC-3 | `services/api/.venv/Scripts/python.exe scripts/verify_ai_loop.py` + `scripts/verify_images.py` | PASS (`CONG_NGHE_CN top=11..14/30`, `VAT_LY 30/30`, `OK=698 BROKEN=0`) | 2027-01-02 / Local Windows |
| AC-4 | TC-4 | `services/api/.venv/Scripts/python.exe -m pytest services/ios_web_api/tests -q` | PASS (`18 passed, 1 warning`) | 2027-01-02 / Local Windows |
| AC-5 | TC-5 | `apps/ios-pwa`: `tsc --noEmit`, `vitest run`, `npm run build` + Live Chrome CDP `1280x800` / `390x844` | PASS (`19/19 files, 62/62 tests`, `0` console error, `0` failed, `0` `<44px`, `0` overlap, `0` jargon) | 2027-01-02 / Local Windows |
| AC-6 | TC-6 | `flutter analyze`, `flutter test test/t222_widget_and_mastery_test.dart test/t177_streak_recovery_and_today_roadmap_test.dart`, `flutter build apk --release` | PASS (`No issues found!`, `8/8 passed`, APK `93,027,878` B SHA-256 `642A7D47A3474114E50747C02CD2EE50177F5B15F9446F5E45AC55B687C626D3`) | 2027-01-02 / Local Windows |
| AC-7 | TC-7 | VPS `dell` live smoke + `check_docs_links.py` + `check_task_records.py` | PASS (`app-version` HTTP 200 `2027.01.02-t222`/`0.4.0`, APK HTTP/2 200 `93,027,878` B, 3 containers `healthy`) | 2027-01-02 / VPS `dell` |
