# Ma trận truy vết: yêu cầu → mã → test → cổng

Ma trận này giúp AI không “làm đẹp một màn” rồi báo xong sản phẩm. Trạng thái ở đây là **chưa xác nhận qua cổng** trừ khi task có bằng chứng cập nhật [hiện trạng](../00-start/01-hien-trang.md). Khi code thay đổi, chủ task cập nhật hàng tương ứng và `tests.md` với lệnh/máy/ngày.

| ID | Yêu cầu nguồn | Mã hiện có / vị trí đích | Test bắt buộc | Cổng |
| --- | --- | --- | --- | --- |
| P-01 | [PRD §4](../01-product/01-prd.md) đăng ký/hồ sơ học/avatar/plan | `app/lib` Auth/onboarding hiện có một phần; catalog/plan cần mở | UX-01, AUTH-01, ON-01–06 | R2 |
| P-02 | Lưu alarm, quyền OS, gợi giờ cần xác nhận | `app/lib/domain/services/alarm_scheduler_service.dart`, `app/android/` | AL-01–04, AD01/04/07, bridge/unit | R1 |
| P-03 | Chuông thử thách/Dừng khẩn cấp, mở màn→câu | `app/android/AlarmRing*` (T032 dừng âm khi `Mở câu`), Flutter ring UI + `MorningHookCard` (T033) | AL-05–09, MORNING-01, MEDIA-01–03, AD02/03/05/06/09 | R1/R3, release blocker |
| P-04 | Chuông thường/Hoãn local | Android alarm mode + UI | AL-10, AD06 | R1 |
| P-05 | Không có câu/mất mạng | local cache/content resolver | LEARN-01, AL-07 | R3 |
| P-06 | Nộp chữ/ảnh, chấm ba trạng thái; EduSkills hỗ trợ | `/v1/sessions/{id}/answers|attempts`, Gemini service, `eduskills_adapter.py` (T033) | LEARN-02–05, AI-01, EDU-01/03/04, idempotency, eval | R3/R4 |
| P-07 | Sai bài và gợi mở/bỏ lượt sau 5 sai rõ | challenge UI + `/v1/sessions/{id}/abandon` (T033) + study help service | LEARN-06, AI-02, MORNING-02, EDU-02 | R3/R4 |
| P-08 | Tiến độ riêng, XP/chuỗi server, bỏ lượt không thưởng | `xp_ledger`, progress query; streak day policy cần migration | DATA-01, MORNING-03, A/B, duplicate | R3/R4 |
| P-09 | Không gian học, gợi mục tiêu/recap, học sâu im lặng | Flutter study focus + `/v1/study/*` | FOCUS-01–09, Android lifecycle/audio | R5 |
| P-10 | Xóa/rút consent | Auth/consent API + local state | AUTH-04, PRIV-01, SQL purge/ẩn bảng | R2/R9 |
| P-11 | TKB/việc hôm nay/nhắc opt-in | timetable repo + local notifications; AI suggestion sau | PLAN-01–05 | R3/R4 |
| P-12 | Hồ sơ/tiến độ/chia sẻ opt-in | progress API; avatar/moderation/public projection chưa mở | PROFILE-01–04 | R2/R7+ |
| P-13 | Nhiều chuông/lịch ngủ/DND có trạng thái thật | Android alarm hiện có; sleep UI/DND chưa xác nhận | SLEEP-01–05, AD01–09 | R1 |
| P-14 | Solo/AI/bạn; QR/link, chat/ảnh chọn đích, avatar AI nói theo audio thật | study timer/API có phần mã; room media/chat/avatar chưa có production | ROOM-01–11, FOCUS-01–09, A/B/2 máy | R5/R7 |
| P-16 | EXP theo thời gian phiên đã hoàn thành | Chưa có ledger thời gian được xác minh; cần API/SQL task riêng | FOCUS-10, ROOM-08, DATA-01 | R5 |
| P-17 | [MultiCal và tìm phòng](../01-product/12-lich-chung-ghep-phong-va-pet-nhom.md) | Chưa có; đích Flutter availability UI, FastAPI matching/vote, PostgreSQL, room security | GROUP-01–05/08, A/B, 2–4 máy | R7b |
| P-18 | [Nhóm cam kết, chuỗi đúng giờ và pet](../01-product/12-lich-chung-ghep-phong-va-pet-nhom.md) | Chưa có; đích group invite/membership, on-time day, AI consent, morning/study care ledger | GROUP-05–09, idempotency, Android alarm, privacy | R7b |
| P-15 | [Luyện đơn, đấu đơn và đấu đội](../04-game/04-che-do-don-doi-va-asset-gap.md) | `assets/game` art nghiên cứu; arena/networking chưa có production | GAME-01–10; một/hai/bốn Android, PostgreSQL, art QA | R8 G1–G4 |
| P-19 | [Tái thiết kế THPT v3 — Chiến lược, Bản sắc & Đo hiệu quả](../00-start/10-tai-thiet-ke-toan-dien-thpt-v3.md) (R1) | Docs chiến lược 5 bước, 7 Bất biến, Data Contract, Red-Team & hồ sơ [`T149`](../../tasks/T149-redesign-thpt-pipeline-and-npc-voice/README.md) | `check_docs_links.py`, `check_task_records.py` | R0/T149 |
| P-20 | [Lịch học cá nhân/nhóm & Popup làm nóng tối giản](../01-product/14-tai-cau-truc-cafe-2d-va-popup-bao-thuc.md) (R2) | Spec lịch học tuần, đồng thuận giờ nhóm, popup 1 câu tối giản nối Quán Cafe 2D (giữ nguyên bất biến [`T148`](../../tasks/T148-alarm-5m-autostop-no-emergency-bypass/README.md)) | `t148_alarm_autostop_and_clean_ring_test.dart`, `t147_*`, widget tests | R1/R3 |
| P-21 | [Quán Cafe 2D Godot 4.3 & NPC TTS/Voice + Vietsub](../04-game/06-cafe-pixel-2d-boss-pvp-va-unity-gdd.md) (R3) | `services/api/app/services/speech_service.py`, `gemini_service.py`, `routes/v1.py`, `game_godot/scripts/{cafe_state,cafe_main_controller}.gd`, `app/lib/ui/features/cafe/`, `StudySpeechBridgeHandler.kt` | `test_t149_vnhsge_pipeline_and_npc_tts.py`, `test_reply_speech.py`, `test_cafe_headless.gd`, `t149_practice_transition_and_npc_tts_test.dart` | R5/T149 |
| P-22 | [Pipeline ~17k VNHSGE, Hồ sơ Lỗi sai/Ưu điểm & Bộ đề chuyển](../02-engineering/05-ngan-hang-cau-hoi.md) (R4) | `vnhsge_corpus_analyzer.py`, `learning_profile_service.py`, `question_generator.py`, `diagnostic_practice_sheet.dart`, [AI/chấm bài §5](../02-engineering/06-ai-va-cham-bai.md) | `pytest` (`test_t149_*`, `test_t136_*`, `test_t137_*`, `test_t142_*`), `flutter test` (`t149_*`, `t133_*`, `t136_*`), `neverServeVerbatim` audit | R4/T149 |
| G-01 | Ranked/rank/coin sau [GDD](../04-game/01-pvp-gdd.md) | Đặc tả/asset nghiên cứu, chưa có ranked production | hai máy/reconnect/ledger/playtest/rights | R8+ |
| Q-01 | Môi trường/release | `app/`, `services/api/`, `.github/workflows/ci.yml` (T029–T031 đã xác nhận `pytest` 19 pass, `flutter analyze`, Kotlin unit test 6/6, `app-debug.apk`, backup/restore rehearsal) | chạy CI `postgres:16-alpine` + `flutter test`, build ký, secret scan, rollback | R0/R9 |

## Cách dùng trong task

Spec ghi `source_refs` tới ID/section này và một hành vi cụ thể; AC mới nối TC trong `tests.md`. Plan nêu code/docs/test sửa; handoff nói test thật hay chưa, phiên bản/máy. Với lỗi production, thêm hàng/ràng buộc nếu ma trận chưa phủ. Không đánh dấu R1/R3/R4 chỉ vì API/web mock trả 200 hoặc code test tồn tại.
