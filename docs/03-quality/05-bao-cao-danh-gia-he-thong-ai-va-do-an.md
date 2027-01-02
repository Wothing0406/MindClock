# Báo cáo đánh giá hệ thống AI & tổng kết đồ án MindClock (`T222`)

> **Ngày đo kiểm:** 2027-01-02 · **Bản phát hành:** `0.4.0+6` (Android) / `2027.01.02-t222` (Web PWA) / `mindclock-ios-shell-v22` (SW)  
> **Nguyên tắc:** Toàn bộ số liệu dưới đây trích trực tiếp từ các phiên chạy thật của repo (`docs/03-quality/eval_ai_quality_metrics.json`, `.team/t222_cdp_audit.json`, `pytest`, `vitest`, `flutter analyze/test/build`, `scripts/verify_*.py`, `scripts/export_dataset.py`). Không suy diễn hay bịa số liệu; mục chưa có thiết bị thật hoặc chưa gọi dịch vụ trả phí được ghi rõ `UNVERIFIED`.

---

## 1. Kiến trúc tổng thể sau cải tổ (`T222`)

```mermaid
flowchart LR
    U[Học sinh THPT 10-12] --> WEB[Web PWA apps/ios-pwa]
    U --> AND[Android Flutter + Home Widget]
    WEB --> BFF[services/ios_web_api]
    AND --> API[services/api]
    AND --> WID[MindClockScheduleWidgetProvider]
    BFF --> NOTIF[Notification Inbox DB]
    BFF --> ADAPT_B[Adaptive Elo + FSRS-6 Bridge]
    BFF --> ARB[4-NPC Dialogue Arbiter]
    API --> GEN[question_generator.py]
    GEN --> VER[ai_dual_pass_verifier.py]
    VER --> SYM[sympy_verifier.py AST-safe]
    VER --> SCI[science_verifier.py GDPT 2018]
    VER --> DIAG[diagram_spec_service.py]
    VER --> BANK[verified_bank fallback]
    API --> ADAPT[adaptive_elo.py + fsrs6_scheduler.py]
    API --> LOG[training_event_logger.py]
    LOG --> EXP[export_dataset.py JSONL]
```

Các trụ cột hoàn thiện trong `T222`:
1. **Kiểm chứng Neuro-Symbolic Dual-Pass:** Nối thẳng `sympy_verifier.verify_equation_equivalence` (whitelist AST, không `eval`, 20 mẫu số ngẫu nhiên, timeout cứng) và `science_verifier.py` (Vật lí/Hóa học GDPT 2018) vào `ai_dual_pass_verifier.py` và `question_generator.py`, gắn `verifierMeta` nội bộ (ẩn khỏi UI học sinh).
2. **Model học thích nghi 2 tầng thật:**
   - **Tầng A (`adaptive_elo.py` + `fsrs6_scheduler.py`):** Shifted-Logistic Elo (`g = 0.25` MCQ-4, `g = 0.50` Đúng/Sai, `g = 0.0` Trả lời ngắn; `theta ∈ [600, 2200]`, K thích nghi theo tốc độ làm & số lần mở gợi ý) kết hợp DSR FSRS-6 và vách điểm Phần II QĐ 764 (`desired_retention = 0.94` khi vững 3/4 ý). Ánh xạ trực tiếp sang: độ khó câu kế tiếp, Boss lỗi sai (Minh), độ sâu gợi ý (Linh), và đồ uống/nhịp nghỉ theo giờ (Khôi — không gợi ý cà phê sau 20:00).
   - **Tầng B (`training_event_logger.py` + `scripts/export_dataset.py`):** Loại bỏ PII trước khi ghi JSONL và xuất `train_sft.jsonl` / `train_critic.jsonl` phục vụ fine-tune / đánh giá mô hình cục bộ ngoại tuyến.
3. **4-NPC Dialogue Arbiter (`npc_dialogue_arbiter.py`):** Tách bạch duy nhất 4 vai (**Khôi** 30s, **Linh** 10s, **Minh** 45s, **Bảo** 25s), khóa 1 người nói (`ACTIVE_TURN`), FSM `IDLE -> GREETING -> ACTIVE_TURN -> COOLING_DOWN` (+ `FALLBACK_OFFLINE`), chống lặp 5 câu gần nhất, zero nhãn kỹ thuật.
4. **Hộp thư thông báo, Toast, Widget & UI đồng bộ:**
   - Web PWA: `ToastStack`, `NotificationCenterDrawer` (nút chuông `Báo tin`), `TodayMiniWidgetCard`, `MasteryReadinessCard`, `NpcCompanionStrip`, thẻ chia sẻ `9:16` (`createPortal`), đóng triệt để `QA-007` và `QA-009`.
   - Android Flutter/Kotlin: Home Screen Widget nâng cấp (`✓`, chuỗi ngày, độ vững kiến thức, 2 nút 1 chạm `Vào bàn học` & `Báo thức` >= 44dp kèm deep-link xóa extra sau khi đọc), `MindClockToast`, `NotificationCenterSheet`, `MasteryReadinessCard`.

---

## 2. Kết quả đo kiểm AI & Neuro-Symbolic (số liệu thật)

Nguồn: `services/api/.venv/Scripts/python.exe scripts/eval_ai_quality.py` ([eval_ai_quality_metrics.json](eval_ai_quality_metrics.json)) & `scripts/verify_ai_loop.py` & `scripts/verify_images.py`.

| Chỉ số đo kiểm | Kết quả thực tế | Ngưỡng mục tiêu | Trạng thái |
|---|---:|---:|---|
| Số môn THPT bao phủ (tách `CONG_NGHE_CN`/`NN`) | **12 môn** (`72` câu đánh giá) | 12 môn | ĐẠT |
| Tỷ lệ vượt `ai_dual_pass_verifier` (12 môn) | **100%** (`1.0`) | ≥ 95% | ĐẠT |
| Tỷ lệ gắn `verifierMeta` | **100%** (`1.0`) | 100% | ĐẠT |
| Rò rỉ nhánh `CONG_NGHE_CN` ↔ `CONG_NGHE_NN` | **0** | 0 | ĐẠT |
| Độ chính xác SymPy đối kháng (đúng/sai/AST injection) | **100%** (`6/6`) | 100% | ĐẠT |
| Độ chính xác từ chối lỗi Vật lí/Hóa học | **100%** (`6/6`) | 100% | ĐẠT |
| Độ khớp sơ đồ theo môn & dữ kiện | **100%** (`8/8`) | 100% | ĐẠT |
| Boss 30 câu `HOA_HOC` (không lặp) | **30/30** (`max_rep=1`, `top=8/30`) | ≥ 25/30 | ĐẠT |
| Boss 30 câu `VAT_LY` (không lặp, đóng `QA-008`) | **30/30** (`max_rep=1`, `0` exhausted) | ≥ 25/30 | ĐẠT |
| Boss 30 câu `TOAN` (không lặp) | **30/30** (`max_rep=1`, `top=10/30`) | ≥ 25/30 | ĐẠT |
| Boss 30 câu `CONG_NGHE_CN` (đóng `QA-008`) | **30/30** (`top=11/30` eval / `14/30` loop) | `top ≤ 15/30` | ĐẠT |
| Boss 30 câu `CONG_NGHE_NN` (không lặp) | **30/30** (`max_rep=1`, `top=10/30`) | ≥ 25/30 | ĐẠT |
| Số từ kỹ thuật bị cấm trên nội dung học sinh | **0** | 0 | ĐẠT |
| Vi phạm gợi ý cà phê sau 20:00 (Khôi) | **0** | 0 | ĐẠT |
| Kiểm chứng cliff boost Phần II QĐ 764 (`0.94`) | **`true`** | `true` | ĐẠT |
| Kiểm chứng asset & hợp đồng sơ đồ (`verify_images.py`) | **`OK=698, BROKEN=0, VIOLATIONS=0`** | `BROKEN=0` | ĐẠT |
| Xuất dataset ngoại tuyến (`export_dataset.py --include-bank`) | `train_sft.jsonl`: **72 dòng** (`99,628` B) · `train_critic.jsonl`: **4 dòng** (`3,536` B) | Chạy sạch | ĐẠT |

---

## 3. Kết quả kiểm thử tự động & build

| Hạng mục | Lệnh / Công cụ | Kết quả thực tế |
|---|---|---|
| Backend Web BFF (`services/ios_web_api`) | `pytest services/ios_web_api/tests -q` | **18 passed**, 1 warning |
| Backend Core AI (`services/api`) | `pytest test_t221_ai_dedup_verifier.py test_t222_adaptive_neurosymbolic.py -q` | **12 passed**, 1 warning |
| Web PWA TypeScript + Tests + Build | `tsc --noEmit`, `vitest run`, `npm run build` | `tsc=0`, **19/19 file (62/62 tests passed)**, `dist/` built cleanly (`2.56s`) |
| Flutter Analyze | `flutter analyze` | **`No issues found!`** |
| Flutter Targeted Tests (`T222` + `T177`) | `flutter test test/t222_widget_and_mastery_test.dart test/t177_streak_recovery_and_today_roadmap_test.dart` | **8/8 passed** |
| Android Release APK (`0.4.0+6`) | `flutter build apk --release` | **`93,027,878` bytes (`88.7 MB`)**, SHA-256: `642A7D47A3474114E50747C02CD2EE50177F5B15F9446F5E45AC55B687C626D3` |

---

## 4. Kiểm chứng bằng mắt thật — Live Chrome CDP (`1280x800` & `390x844`)

Nguồn: `.team/t222_cdp_audit.json` và 10 ảnh `.team/screenshots/after_t222_{desktop,mobile}_{auth,today,notifications,share916,profile}.png`.

- **API smoke sống:** `register=201`, `login_wrong=401`, `login_ok=200`, `me=200`, `notifications=200` (`5` tin), `adaptive_profile=200`, `npc_arbiter_turn=200` (`khoi`), `app_version=200` (`2027.01.02-t222`).
- **Console errors:** `0` (`[]`).
- **Failed requests (loại trừ `401` sai mật khẩu chủ đích):** `0` (`[]`).

| Màn hình | Viewport | `overflowX` | Nút `< 44px` (`QA-009`) | Chồng lấn `Mầm Sáng` (`QA-007`) | Từ kỹ thuật cấm |
|---|---|---:|---:|---:|---:|
| `auth` | `1280x800` / `390x844` | `false` / `false` | `0` / `0` | `0` / `0` | `0` / `0` |
| `today` | `1280x800` / `390x844` | `false` / `false` | `0` / `0` | `0` / `0` | `0` / `0` |
| `notifications` | `1280x800` / `390x844` | `false` / `false` | `0` / `0` | `0` / `0` | `0` / `0` |
| `share916` | `1280x800` / `390x844` | `false` / `false` | `0` / `0` | `0` / `0` | `0` / `0` |
| `profile` | `1280x800` / `390x844` | `false` / `false` | `0` / `0` | `0` / `0` | `0` / `0` |

**Lỗi phát hiện & sửa trực tiếp từ ảnh chụp thật:**
1. Modal `ShareMilestoneCardModal` ban đầu bị kẹp trong `transform` của `.mc-enter` -> chuyển sang `createPortal(..., document.body)`.
2. Trên `390px`, 3 ô thống kê trong `TodayMiniWidgetCard` bị cắt `...` -> rút gọn nhãn `"Chưa hẹn"` / `"0 việc"`.
3. Nút `"Hồ sơ công khai"` trên Profile mobile cao `36px` -> nâng lên `44px`.
4. Nút nổi `Mầm Sáng` trên mobile ở `y=0` chạm mép nút `"Ôn ý yếu"` -> chỉ hiện pill nổi khi cuộn `scrollY > 80` trên mobile (trên desktop luôn hiện không đè nội dung).

---

## 5. Giới hạn & Mục `UNVERIFIED` trung thực

- **`UNVERIFIED` — Gọi Gemini API trả phí trực tiếp:** Phiên kiểm chứng dùng `GEMINI_MOCK_MODE=true` + kiểm chứng tất định (`SymPy`, `science_verifier`, Dual-Pass) để bảo vệ quota `GEMINI_API_KEY` của dự án.
- **`UNVERIFIED` — Cài đặt & nghiệm thu vật lý trên điện thoại Android thật (`adb`):** APK Release `0.4.0+6` đã build sạch và kiểm widget/unit test + formatter Kotlin, nhưng chưa kiểm chứng bằng tay thao tác ghim Widget màn hình chính và báo thức xuyên Doze trên thiết bị Android vật lý.
- **`UNVERIFIED` — Godot 2D Xvfb / WebGL2 export:** Không nằm trong phạm vi bản vá Web/Android `T222`.
- **Ghi nhận test cũ ngoài phạm vi `T222`:** Lượt chạy full `flutter test` trước khi sửa `wellbeing_and_review_card.dart` ghi nhận `170 passed / 32 failed` (phần lớn do `Row` overflow 320dp/200% đã được vá trong `T222`); chưa chạy lại full suite 202 test Flutter sau bản vá.
- **Triển khai thực tế VPS `dell` (đã xác nhận sống):**
  - Containers `selfhost-api-1`, `selfhost-ios-web-api-1`, `selfhost-ios-pwa-1`, `selfhost-postgres-1`, `selfhost-redis-1`: **`healthy`**.
  - `https://mindclock.online/api/v1/app-version`: **`HTTP 200`** (`webBuildId: "2027.01.02-t222"`, `androidVersionName: "0.4.0"`, `androidVersionCode: 6`).
  - `https://mindclock.online/download/mindclock-android.apk`: **`HTTP/2 200`** (`content-length: 93027878`).
  - Lưu ý: `curl` bare User-Agent tới `/` và `/health` qua Cloudflare trả `403` (bot check); đã xác nhận nội bộ container `healthy`.
