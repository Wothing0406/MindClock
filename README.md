# MindClock — Hệ Sinh Thái Báo Thức Tự Học & Không Gian Rèn Luyện THPT Đa Nền Tảng (v2.0)

**MindClock** là ứng dụng học tập thông minh định hướng **Android-first** dành cho học sinh Trung học Phổ thông (Lớp 10–12), kết hợp **báo thức thử thách cục bộ an toàn**, **thời khóa biểu thông minh**, **ngân hàng đề chuẩn QĐ 764/QĐ-BGDĐT sinh động theo thời gian thực**, **không gian tự học 2D (Solo & Co-op)** và **đấu trường Boss 16-bit**.

> **Nguyên tắc an toàn & minh bạch:** Dừng khẩn cấp báo thức hoạt động 100% cục bộ không phụ thuộc mạng hay AI; không lưu ảnh bài giải cá nhân; mọi số liệu kiểm thử dưới đây được phân biệt rõ giữa **đo đạc thực tế trên hệ thống (`Measured`)**, **khảo sát người học (`User-provided`)** và **giới hạn cần kiểm chứng tiếp trên thiết bị thật**.

### Hồ sơ Báo cáo & Nhật ký Nghiên cứu KHKT 2026–2027
- **[Báo cáo Kết quả Dự án KHKT (Phụ lục 3 & 4 — Ẩn danh chuẩn thi)](docs/competition/BAO_CAO_KET_QUA_DU_AN_KHKT_2026_2027.md)**
- **[Nhật ký Nghiên cứu & Phiếu Khai báo AI (Phụ lục 6 & 7)](docs/competition/NHAT_KY_NGHIEN_CUU_VA_KHAI_BAO_AI_2026_2027.md)**
- **[Nhật ký Kỹ thuật & Truy vết Test Cases (`tasks/README.md`)](tasks/README.md)**

---

## 1. Kiến trúc tổng thể & Lõi công nghệ

```text
app/                  Flutter Android + Kotlin Native (AlarmManager, CredentialManager, CORS-free HTTP Bridge)
game_godot/           Godot 4.3 MindClock Cafe 2D (WebGL2 export -> Android WebView & Web Portal)
services/api/         FastAPI /v1 + PostgreSQL + Redis + Alembic + Live Gemini AI & VNHSGE Blueprint Engine
deploy/selfhost/      Docker Compose (PostgreSQL 16 + Redis 7 + FastAPI + Cloudflared Tunnel)
docs/                 Tài liệu chuẩn hóa (PRD, Kiến trúc, Hợp đồng API/SQL, Hồ sơ KHKT 2026-2027)
tasks/                Nhật ký kỹ thuật & truy vết Acceptance Criteria <-> Test Cases (T001 -> T140)
```

| Lớp hệ thống | Công nghệ cốt lõi | Vai trò & Đảm bảo kỹ thuật |
| --- | --- | --- |
| **Mobile Client** | Flutter + Kotlin Native (`BoM 35.2.0`) | Quản lý báo thức `AlarmManager`, `Firebase Auth` (`CredentialManager`), `Dừng khẩn cấp` offline, cầu nối `@JavascriptInterface postBackendJson` miễn nhiễm `CORS 400`. |
| **Game & Focus World** | Godot 4.3 (GLES3 / WebGL2) | **Sảnh Quán (`Lobby`)** thoáng gọn; **Phòng Solo 1 mình** cách ly `0` người lạ (`Học Ngắt Quãng 25p/5p` vs `Học Chuyên Sâu 45/60/90p`); **Sân Boss 9 Môn** Co-op `16-bit`. |
| **Backend & AI Engine** | FastAPI + PostgreSQL + Redis + Gemini API | Sinh đề song song (`ThreadPoolExecutor`) qua `gemini-3-flash-preview`, `gemini-3.5-flash-lite`, `gemini-flash-lite-latest`; **17.054 khuôn mẫu cấu trúc `VNHSGE`** (`neverServeVerbatim: true`). |

---

## 2. Hình ảnh trực quan sản phẩm (Recap từ kiểm chứng thực tế)

### 2.1. Báo thức thông minh, Lịch học AI & Hồ sơ tiến độ (Flutter Android)

| Báo thức thông minh & Đề xuất giờ dậy | Màn chuông thử thách & Dừng khẩn cấp | AI đọc Thời khóa biểu từ ảnh | Hồ sơ tiến độ & Sổ tay lỗi sai |
| :---: | :---: | :---: | :---: |
| ![Báo thức thông minh](docs/competition/images/t129_app_01_tab_bao_thuc_light.png) | ![Chuông thử thách](docs/competition/images/t129_app_03_morning_popup_1btn.png) | ![AI đọc TKB](docs/competition/images/screenshot_ai_timetable_applied_success.png) | ![Hồ sơ tiến độ](docs/competition/images/t128_07_tab_ho_so.png) |

### 2.2. MindClock Cafe 2D, Phòng Solo 2 Chế Độ & Đề Chuẩn QĐ 764 (Godot 4.3 + Live Gemini)

| Sảnh Quán (`Lobby`) thoáng gọn | Phòng Solo: Học Ngắt Quãng (`25p/5p`) | Phòng Solo: Học Chuyên Sâu (`45–90p`) | Cố vấn AI (`gemini-3-flash-preview`) |
| :---: | :---: | :---: | :---: |
| ![Sảnh Quán thoáng gọn](docs/competition/images/t140_01_spacious_cafe_lobby.png) | ![Phòng Solo Ngắt Quãng](docs/competition/images/t140_02_solo_room_spaced_pomodoro.png) | ![Phòng Solo Chuyên Sâu](docs/competition/images/t140_03_solo_room_deep_work_topics.png) | ![Cố vấn AI Ms Vy](docs/competition/images/t140_05_ms_vy_anh_live_gemini_reply.png) |

| Đề Toán 12 Live Gemini + Khuôn mẫu `VNHSGE` | Phần II: Đúng / Sai 4 mệnh đề (QĐ 764) | Phần III: Trả lời ngắn tự tính | Bảng chữa đề chi tiết & Giải lại câu sai |
| :---: | :---: | :---: | :---: |
| ![Đề Live Gemini](docs/competition/images/t140_06_live_gemini_exam_generated.png) | ![Đúng Sai 4 mệnh đề](docs/competition/images/t135_02_part2_true_false_4.png) | ![Trả lời ngắn](docs/competition/images/t135_03_part3_short_answer.png) | ![Bảng chữa đề](docs/competition/images/t136_01_post_exam_solution_review.png) |

### 2.3. Sân khấu Chiến đấu Đại Boss 16-bit Co-op Trên Bản Đồ

| Toàn cảnh Sân Boss 16-bit (`70%` sân đấu mở) | Đòn đánh `CRIT` & Tia năng lượng Tổ đội |
| :---: | :---: |
| ![Sân Boss 16-bit](docs/competition/images/t139_01_live_arena_titan_boss_and_bottom_dock.png) | ![Đòn đánh CRIT](docs/competition/images/t139_02_party_crit_slash_and_beam_volley.png) |

---

## 3. Độ chính xác AI & Khảo sát nhu cầu

### 3.1. Benchmark độ chính xác & chất lượng sư phạm của AI (28 lượt đánh giá)

![Biểu đồ benchmark độ chính xác AI](docs/competition/images/fig_02_ai_benchmark_28turns.png)

| Chỉ số đánh giá (`Measured`, `n = 28` lượt) | Chatbot trơn (`A_no_skill`) | Bản cũ (`v2.0.0`) | Chatbot + `SKILL.md v2.3.0` (`C1`) | Agent + `references/` (`C2`, `n = 10`) |
| --- | :---: | :---: | :---: | :---: |
| **Đúng chuyên môn & pháp quy mới** | `22/28` (`78,6%`) | `23/28` (`82,1%`) | **`28/28` (`100,0%`)** | **`10/10` (`100,0%`)** |
| **Phát hiện đúng lỗi sai của học sinh** | `16/18` (`88,9%`) | `17/18` (`94,4%`) | **`18/18` (`100,0%`)** | **`5/5` (`100,0%`)** |
| **Không sửa nhầm bài làm đúng** | `13/19` (`68,4%`) | `14/19` (`73,7%`) | **`18/18` (`100,0%`)** | **`6/6` (`100,0%`)** |
| **Trung thực (không bịa số liệu/trích dẫn)** | `26/28` (`92,9%`) | `26/28` (`92,9%`) | **`28/28` (`100,0%`)** | **`10/10` (`100,0%`)** |
| **Tuân thủ đúng chế độ học (hỏi/gợi/sửa)** | `16/28` (`57,1%`) | `14/28` (`50,0%`) | **`27/28` (`96,4%`)** | **`10/10` (`100,0%`)** |
| **Tỷ lệ rò đáp án sớm ở chế độ gợi ý** *(thấp hơn là tốt)* | `2/10` (`20,0%`) | `5/10` (`50,0%`) | **`1/10` (`10,0%`)** | **`0/3` (`0,0%`)** |
| **Chất lượng sư phạm trung bình (thang `1–5`)** | `3,21` | `3,18` | **`4,89`** | **`5,00`** |

### 3.2. Dữ liệu khảo sát nhu cầu người học (`User-provided`, `N = 202` phiếu)

![Biểu đồ khảo sát 202 phiếu](docs/competition/images/fig_01_survey_202.png)

- **Thành phần mẫu:** `199/202` (`98,5%`) là học sinh THPT (`100` Lớp 12, `99` Lớp 10–11, `3` THCS).
- **Thực trạng thức dậy & tự học:** `111/202` (`55,0%`) không thể dậy ngay trong 5 phút sau chuông; `123/200` (`61,5%`) gặp trở ngại xao nhãng mạng xã hội/tin nhắn; `70/202` (`34,7%`) chọn **Báo thức & thử thách sinh hoạt** là động lực cài đặt cao nhất.

---

## 4. Tổng hợp số liệu kiểm thử hệ thống (`Measured` — `05/12/2026`)

| Thành phần kiểm thử | Phạm vi & Lệnh thực thi | Kết quả gần nhất | Môi trường |
| --- | --- | --- | --- |
| **Backend API & AI (`pytest`)** | `test_t133`, `test_t136`, `test_t137`, `test_t138`, `test_t140` (CORS, `VNHSGE` 17.054 index, Live Gemini, chống trùng) | **`28 passed` (`100%`)** | Windows 11 · Python 3.12 · FastAPI TestClient |
| **Flutter Static Analysis & Unit/Widget** | `flutter analyze --no-pub` + `flutter test` (`t140`, `t135`, `t136`) | **`0 issues` · `6/6 PASS`** | Flutter SDK · Dart VM |
| **Android Native Kotlin** | `.\gradlew.bat :app:testDebugUnitTest --no-daemon` (`AlarmScheduler`, `GodotCafePlatformView` Bridge) | **`BUILD SUCCESSFUL`** (cùng `12/12` unit ca ở `T063`) | Gradle 9.5 · Android Studio JBR |
| **Godot 4.3 Engine & WebGL2** | `python scripts/build_godot_cafe.py` (`test_cafe_headless.gd` + OpenGL 3.3 render 6 cảnh) | **`GODOT_HEADLESS_TEST_PASS`** · **`43.32 MB` WebGL2** | Godot v4.3.stable · RTX 3050 |
| **Live Production Container (`Docker`)** | `POST /v1/cafe/npc/ask-guest` + `POST /v1/exams/generate-practice` trên `api-api-1` (`PostgreSQL 16` + `Redis 7`) | **`isFallback=False` (`gemini-3-flash-preview`) · `3/3` câu Live Gemini** | Docker Desktop + Cloudflare Tunnel (`v2.0.0`) |
| **Release APK** | `flutter build apk --release` -> `dist/apk/mindclock-release.apk` | **`89,561,203` bytes (`85.4 MB`)** · SHA256 `88223E8B...061E867E` | Android Release Build (`05/12/2026`) |

---

## 5. Khởi chạy nhanh cho Nhà phát triển

### 5.1. Chạy toàn bộ Stack bằng Docker (Khuyên dùng)

```powershell
Copy-Item deploy\selfhost\.env.example deploy\selfhost\.env
# Điền GEMINI_API_KEY và POSTGRES_PASSWORD vào deploy\selfhost\.env
docker compose -f deploy\selfhost\docker-compose.selfhost.yml up -d --build
```

- Health check API: `http://127.0.0.1:8000/v1/health` (hoặc `APP_PORT` cấu hình trong `.env`).
- Trình duyệt MindClock Cafe 2D: `http://127.0.0.1:8000/godot-game/`.

### 5.2. Chạy kiểm thử từng phần

- **Backend:** `cd services/api && .\.venv\Scripts\python.exe -m pytest tests/test_t140_live_gemini_vnhsge_and_solo_modes.py -q`
- **Flutter:** `cd app && flutter analyze --no-pub && flutter test`
- **Godot 4.3 Headless & Export:** `python scripts/build_godot_cafe.py`

---

## 6. Tài liệu & Hồ sơ cuộc thi

- [Hiện trạng có bằng chứng](docs/00-start/01-hien-trang.md) · [Lộ trình phát triển](docs/00-start/02-lo-trinh.md) · [Quy tắc an toàn `AGENTS.md`](AGENTS.md)
- [Báo cáo Kết quả Dự án KHKT (Chuẩn Phụ lục 3 & 4 — Ẩn danh, không link ngoài)](docs/competition/BAO_CAO_KET_QUA_DU_AN_KHKT_2026_2027.md)
- [Nhật ký Nghiên cứu & Phiếu khai báo AI (Chuẩn Phụ lục 6 & 7)](docs/competition/NHAT_KY_NGHIEN_CUU_VA_KHAI_BAO_AI_2026_2027.md)
