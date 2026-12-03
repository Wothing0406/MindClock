# MindClock v2 — Kiến trúc Unity 2D URP, Bridge, WebSocket & LiveKit

**Vai trò:** tài liệu kiến trúc kỹ thuật cho hệ thống Quán Cafe 2D & Thế giới song song trên nền **Flutter Android + Unity 2D URP (Unity as a Library) + FastAPI/PostgreSQL + LiveKit WebRTC**. Lưu ý: quyết định này cập nhật thay cho quyết định giữ Flutter 2D thuần ở `T091` theo yêu cầu mới của chủ sản phẩm, kèm đánh đổi tăng dung lượng APK và phức tạp build Gradle.

## 1. Sơ đồ tổng thể

```text
Flutter Shell (Dọc: Hôm nay + Popup Báo thức + Tôi)
   │  MethodChannel / EventChannel (mindclock/unity_cafe_bridge, bridgeVersion = 1)
   ▼
Unity 2D URP Library (Ngang: Quán Cafe 2D + Boss + PvP)
   ├── FastAPI REST + WebSocket (/ws/cafe/{roomId}, /ws/battle/{matchId}) ──▶ PostgreSQL 16
   ├── FastAPI → Gemini (Voice + Vietsub cho 10 NPC chuyên môn, sinh câu Boss/Ngắt quãng)
   └── LiveKit WebRTC SFU (Mic thoại nhóm, tắt mặc định, token từ FastAPI)
```

## 2. Hợp đồng Bridge `Flutter ↔ Unity` (`bridgeVersion = 1`)

- **Nguyên tắc an toàn tuyệt đối:**
  - **Báo thức ưu tiên cao nhất:** Khi báo thức local Android đến giờ reo, Flutter/Native gửi `pushAlarmInterrupt` lập tức để Unity tạm dừng phiên/âm thanh, nhả màn hình ngang về màn chuông Android.
  - **Unity không giữ bí mật:** Unity không lưu Firebase refresh token, không chứa API key Gemini, không tự ghi EXP/Xu Cafe/Vé Thử Thách/Elo. Mọi xác thực dùng token phiên ngắn hạn do Flutter truyền vào khi khởi tạo.

### Thông điệp chuẩn (JSON)

| Chiều | Tên message | Payload chính | Hành vi bắt buộc |
| --- | --- | --- | --- |
| Flutter → Unity | `initSession` | `accessToken`, `userId`, `alias`, `gradeLevel`, `subjectCodes`, `characterAppearance` (`bodyType: 'female'\|'male'`, `presetId`, `hairColor`, `outfitColor`, `badgeId`), `wallet` (`cafeCoins`, `challengeTickets`), `alarmLoadout` (`alarmId`, `supportItem`, `challengeItem`), `graphics` (`quality`, `targetFps`, `reduceMotion`) | Khởi tạo đúng nhân vật Nam/Nữ & skin của user, nạp cài đặt FPS/URP, đồng bộ Khay đồ báo thức ở quầy Barista, kết nối WS quán cafe |
| Flutter → Unity | `pushAlarmInterrupt` | `alarmId`, `mode` | Dừng âm game, tạm dừng timer nếu đang học, thoát cảnh về Flutter |
| Flutter → Unity | `updateGraphicsSettings` | `quality`, `targetFps`, `reduceMotion` | Áp dụng ngay `Application.targetFrameRate` & URP Asset trong phiên |
| Flutter ↔ Unity | `jukeboxState` | `action ('open'\|'pause'\|'stop'\|'duck')`, `youtubeUrl`, `expiresAtUtc`, `volumeDuckFactor` | Điều khiển YouTube Official Player / IFrame theo thẻ nhạc đã mua và tự giảm âm (`duck`) khi Voice AI / Mic nói |
| Unity → Flutter | `exitCafe` | `reason`, `elapsedSeconds` | Đóng/ẩn Unity view, xoay dọc màn hình về tab `Hôm nay` |
| Unity → Flutter | `requestMicPermission` | `roomId` | Flutter kiểm tra/xin quyền `RECORD_AUDIO` OS trước khi Unity mở mic LiveKit |
| Unity → Flutter | `syncProgressHint` | `walletChanged`, `xpChanged`, `loadoutChanged` | Báo Flutter làm mới số dư/hồ sơ ở tab `Hôm nay` & `Tôi` và đồng bộ lại snapshot SQLite Khay đồ báo thức |

## 3. FastAPI WebSocket Realtime

Mở trực tiếp trên service `services/api/` trong Docker hiện tại (hỗ trợ scale bằng Redis Pub/Sub nếu chạy nhiều worker về sau):

### A. Kênh Quán Cafe (`/ws/cafe/{room_id}`)
- **Xác thực:** Firebase ID token (tái sử dụng verifier ở [Bảo mật API](04-hop-dong-api.md)) + kiểm tra thành viên hợp lệ.
- **Sự kiện đồng bộ:**
  - `room_roster` / `table_join`: phát kèm `characterAppearance` (`bodyType`, `presetId`, `badgeId`) của từng người trong bàn để Unity render đúng dáng Nam/Nữ và trang phục khác nhau cho mỗi user (không bị nhân bản giống nhau).
  - `player_move` (giới hạn tần suất 10–15 Hz): `{x, y, dir, animState}`.
  - `table_join` / `table_leave` / `quick_match_table`: ghép bàn mở 1 chạm, cập nhật chỗ ngồi.
  - `study_timer_sync`: đồng bộ mốc bắt đầu, chế độ (`interval` / `deep`), trạng thái tạm dừng từ timestamp server.
  - `chat_message` & `emote`: chat chữ có kiểm duyệt độ dài/rate limit và emoji nhanh.
  - `heartbeat` (kế thừa vòng đời phòng `T094`): tự đóng & dọn bàn/phòng rỗng quá TTL.

### B. Kênh Thế giới song song (`/ws/battle/{match_id}`)
- **Server-authoritative 100%:** Backend phát câu hỏi, giữ bộ đếm giờ, chấm đáp án, tính sát thương / né chiêu / máu Boss / Combo / Elo và cộng thưởng duy nhất 1 lần theo `idempotency_key`.
- Hỗ trợ khôi phục trạng thái trận (`match_snapshot`) khi người chơi rớt mạng tạm thời rồi kết nối lại.

## 4. Thoại nhóm LiveKit WebRTC & NPC Voice AI

- **Mic thoại nhóm (`LiveKit SFU`):**
  - Cấp token tại `POST /v1/cafe/rooms/{room_id}/voice-token` (chỉ cấp cho thành viên đang ngồi đúng phòng/bàn).
  - Mic luôn **TẮT mặc định** khi vào quán/bàn; chỉ bật sau khi user bấm nút mic và OS đã cấp quyền `RECORD_AUDIO`.
  - Hỗ trợ `mute` cá nhân, `host mute` và báo cáo/chặn trong phòng.
  - Hạ tầng: bổ sung service LiveKit + TURN vào `services/api/docker-compose.yml` ở lát cắt V2-06.
- **NPC Chuyên Môn Voice + Vietsub (`Gemini`):**
  - `POST /v1/cafe/npc/ask`: nhận `npcId` (1 trong 10 môn THPT/ĐGNL), `gradeLevel`, `questionText` (hoặc audio ngắn STT), `recentTurns`.
  - Backend gọi Gemini theo bộ quy tắc sư phạm từng môn, trả về `{replyTextVi, vietsubSegments, audioBase64OrUrl, followUpHint}`.
  - Nếu audio/TTS chậm hoặc lỗi mạng → tự động hiện **Vietsub chữ** ngay lập tức, không treo nhân vật.

## 5. Mở rộng SQL Schema (PostgreSQL 16 + Alembic)

Kế thừa [Thiết kế SQL](03-du-lieu-sql.md), toàn bộ tiền tệ/giao dịch dùng **ledger bất biến + `idempotency_key` + transaction ACID**:

| Bảng mới | Mục đích | Ràng buộc chính |
| --- | --- | --- |
| `cafe_wallets` | Số dư `cafe_coins` & `challenge_tickets` theo user | `user_id PK/FK`, `CHECK >= 0` |
| `cafe_wallet_ledger` | Sổ cái cộng/trừ xu & vé | `UNIQUE (user_id, source_type, idempotency_key)` |
| `cafe_catalog_items` | Danh mục cosmetic & 6 vật phẩm tiêu hao lõi | `item_id PK`, `category ('cosmetic'\|'alarm_consumable'\|'battle_consumable')`, `effect_type`, `effect_payload_json`, `weekly_cap`, `price_coins`, `is_real_money_purchasable = false` |
| `user_cafe_inventory` | Kho vật phẩm đã mua & số lượng giữ chỗ | `UNIQUE (user_id, item_id)`, `quantity >= 0`, `reserved_qty >= 0` |
| `user_character_appearances` | Dáng Nam/Nữ (`bodyType`), preset, màu tóc/áo & huy hiệu đang đeo | `user_id PK/FK`, `body_type ('female'\|'male')`, `preset_id`, `badge_id`, kiểm tra quyền sở hữu preset từ `user_cafe_inventory` |
| `alarm_item_loadouts` | Khay đồ 2 slot gắn sẵn trên đồng hồ báo thức | `loadout_id PK`, `user_id FK`, `alarm_id`, `slot_type ('support'\|'challenge')`, `item_id FK`, `status ('reserved'\|'consumed'\|'released')`, `idempotency_key`, `reserved_at`, `resolved_at`, `UNIQUE (user_id, alarm_id, slot_type) WHERE status = 'reserved'` |
| `user_schedule_blocks` | TKB & công việc ngày theo giờ thật (thay giới hạn 10 tiết cũ) | `block_id PK`, `user_id FK`, `weekday (1..7)`, `block_type ('subject_period'\|'personal_task')`, `subject_code`, `title`, `start_minutes (0..1439)`, `end_minutes`, `priority`, `source ('manual'\|'ocr'\|'text')` |
| `jukebox_sessions` | Phiên nghe nhạc YouTube / Lo-fi mua bằng `Xu Cafe` | `session_id PK`, `user_id FK`, `item_id FK`, `duration_minutes`, `started_at`, `expires_at`, `idempotency_key` |
| `cafe_tables` | Trạng thái bàn solo/nhóm/ghép mở trong quán | `table_id PK`, `mode`, `subject_code`, `status`, `last_heartbeat_at` |
| `boss_raids` | Lịch sử & trạng thái trận Boss (solo/nhóm) | `raid_id PK`, `boss_hp`, `max_hp`, `state`, `seed` |
| `pvp_elo_ratings` | Điểm Elo, hạng và số trận theo môn/lớp | `UNIQUE (user_id, subject_code, grade_band)` |

### Luồng vật phẩm Báo thức Offline (`Reserve → Cache → Reconcile`)

1. `POST /v1/cafe/shop/buy`: mua bằng `Xu Cafe` với `idempotency_key`, kiểm tra trần tuần (ví dụ `streak_shield` tối đa 2 lần/tuần).
2. `PUT /v1/alarms/{alarm_id}/loadout`: gắn tối đa 2 slot (`support` + `challenge`); server chuyển 1 đơn vị từ `quantity` sang `reserved_qty` trong transaction ACID và tạo bản ghi `alarm_item_loadouts` trạng thái `reserved`, đồng thời app lưu snapshot xuống **SQLite local**.
3. **Khi báo thức kêu (kể cả Offline):** App đọc snapshot SQLite để nâng +1 bậc độ khó (`hard_mode_espresso`), mở gợi ý từ lần sai 2 + cấp 1 lượt đổi câu (`morning_ease_tea`) mà không phụ thuộc mạng.
4. `POST /v1/alarms/{alarm_id}/reconcile-loadout`: khi có mạng lại, app gửi kết quả báo thức + `idempotency_key`; server kiểm tra `alarm_item_loadouts.status = 'reserved'` để tiêu hao đúng 1 lần, cộng `x1.5/x2 EXP`, kích hoạt `streak_shield` cứu chuỗi nếu lỡ/Dừng khẩn cấp/Bỏ cuộc, hoặc hoàn `reserved_qty` nếu người dùng gỡ slot trước khi reo.
5. **Boss/PvP (`/ws/battle/{match_id}`):** server kiểm tra tối đa **1 `battle_consumable`/trận/người**, tiêu hao khi trận bắt đầu và broadcast `activeDrink` công khai trên HUD cả hai phía; không cho client tự cộng giây hoặc sát thương.
