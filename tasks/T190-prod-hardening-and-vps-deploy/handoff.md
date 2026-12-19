# Bàn giao — T190

- **Trạng thái cuối:** `done` (hardening + deploy live trên VPS Production `100.127.204.9`).
- **Commits trên `origin/main`:** `6d4b5c7` (hardening + compose fix + Redis + UI wiring), `1306ca0` (`0018` column check), `ec8dba2` (`alembic_version` `VARCHAR(64)`).
- **Backup DB trước migration trên VPS:** `/tmp/mindclock_pre_t190.sql.gz` (`151K`).
- **Trạng thái Live VPS (`/home/quang/MindClock`, project `selfhost`):**
  - 7/7 container đang chạy (`postgres`, `redis`, `postgres-backup`, `api`, `ios-web-api`, `ios-pwa`, `tunnel`).
  - `alembic current`: `0021_study_sprints_and_alarm_sync (head)`.
  - `127.0.0.1:18000/v1/health`: `{"status":"ok","db":"ok","redis":"ok","env":"production","dbDialect":"postgresql","geminiConfigured":true}`.
  - `127.0.0.1:18010/api/v1/health`: `{"success":true,"data":{"status":"ok","db":"ok","redis":"ok"}}`.
  - `127.0.0.1:18088`: `/` (`200`), `/sw.js` (`200`), `/godot-cafe/index.html` (`200`), `/download/mindclock-android.apk` (`200`), `/v1/lobby/matrix-templates` (`401`), `/v1/matrices/vault` (`401`).
  - Live Python check: `12` Bosses (`CONG_NGHE_CN` & `CONG_NGHE_NN`), `three_phase_circuit` & `ph_scale_bar`.
- **Hành động thủ công còn lại bên Cloudflare Dashboard:**
  - `https://mindclock.online/v1/health` hiện trả `403` trang *"Just a moment..."* do **Bot Fight Mode** trên Cloudflare Dashboard — hãy tắt **Bot Fight Mode** (hoặc thêm WAF Skip Rule cho `/v1/*` và `/download/*`) để app Android gốc và client ngoài trình duyệt gọi API trực tiếp không bị chặn.
