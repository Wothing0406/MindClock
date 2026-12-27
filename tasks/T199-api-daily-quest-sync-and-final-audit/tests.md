# Kế hoạch và kết quả kiểm thử — T199

| ID | Liên kết AC | Kịch bản/đầu vào | Kết quả mong đợi | Cách chạy/môi trường | Kết quả thực/ngày |
| --- | --- | --- | --- | --- | --- |
| TC-01 | AC-01 | `GET /v1/sync/daily-quests?localDate=2026-12-28` | Trả 3 quest đúng `target`/`rewardCoins` | `pytest services/api/tests/test_migration_0022_rank_sync.py` | PASS (2026-12-28) |
| TC-02 | AC-02 | Claim đủ tiến độ 2 lần liên tiếp + đọc lại từ user B | Lần 1 cộng 15 Xu (`30→45`); lần 2 idempotent `0` Xu; user B `progress=0, claimed=False` | `pytest services/api/tests/test_migration_0022_rank_sync.py` | PASS (2026-12-28) |
| TC-03 | AC-03 | Claim khi `progress < target` & `questId` lạ | Trả `400` / `404`, số dư Xu giữ nguyên | `pytest services/api/tests/test_migration_0022_rank_sync.py` | PASS (2026-12-28) |

## Kiểm toán chéo toàn stack (2026-12-28)
- **API `pytest`** (`test_migration_0022_rank_sync.py` + `test_hoa_ly_science_verifier.py`): **`10 passed, 1 warning in 6.43s`**.
- **Godot** (`test_runner.tscn` + GPU RTX 3050 + WebGL2 gzip): **`GODOT_HEADLESS_TEST_PASS`**; `index.pck.gz` `10,892,583 B` (tại T198).
- **Web PWA** (`tsc -b && vite build`): **`✓ built in 2.03s`**.
- **Web PWA** (`npx vitest run`): `11/12` file (`34/35` test) PASS; **1 lỗi có sẵn ngoài phạm vi** tại `apps/ios-pwa/src/__tests__/t169.test.tsx:293` (`Unable to find an element with the text: Cài đặt` trên `ProfileScreen`, không sửa trong `T196–T199`).
- **Flutter Android** (`flutter analyze --no-pub`): **`No issues found! (ran in 17.5s)`**.
- **Quét từ kỹ thuật cấm** (`apps/ios-pwa/src/components`, `game_godot/scripts`): **`0 hits`**.
