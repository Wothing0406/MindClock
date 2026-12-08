# Kế hoạch thực hiện — T154

## Điểm bắt đầu

- Baseline `app/lib`: `143` file Dart, `62.106` tổng dòng (`58.826` dòng không trống), `19` file unreachable (`4.761` LOC).
- Đã chạy script phân tích đồ thị `/blast-radius` trên toàn bộ `143` file `app/lib`, `80` file `app/test` và `6` file `app/integration_test`.

## Các bước nhỏ

| Bước | Việc làm và file dự kiến | Điều kiện xong | Trạng thái |
| --- | --- | --- | --- |
| 1 | Lập bản đồ `/blast-radius`, xuất `[Phân tích & Mở rộng]` và khởi tạo hồ sơ `tasks/T154-poteto-refactor-subtract-app-lib/` | Hồ sơ task hợp lệ, xác định chính xác từng file xóa và caller bị ảnh hưởng | [x] |
| 2 | Cắt bỏ **46 file dead/superseded**: gỡ dead wiring `SoloArenaViewModel`/`PvpGateway`/`CafeNpcGateway` ở `app.dart` & `mindclock_shell_screen.dart`; hợp nhất `commitment_group_sheet.dart` vào `CommitmentGroupScreen`; gọn hóa fallback non-Android trong `cafe_hub_screen.dart` & `cafe_landscape_game_screen.dart` giữ nguyên 100% `GodotCafeFullscreenHost` trên Android; đồng bộ test bị ảnh hưởng | `0` file unreachable từ `main.dart`; giảm từ `143` xuống `97` file Dart | [x] |
| 3 | Thu gọn single-use abstractions (`MethodChannelCameraGateway` -> `CameraCaptureGateway`), gộp xử lý ngoại lệ `MethodChannel` lặp ở boundary (`method_channel_schedule_widget_bridge.dart`, `method_channel_study_focus_bridge.dart`), tỉa dead methods/models trong `solo_training_question_bank.dart`, `cafe_pact_quest_models.dart`, `cafe_playable_roster.dart`, `guest_workspace_view_model.dart` | Không gãy bất kỳ caller thật nào, sửa luôn lỗi tra cứu câu hỏi động khi bấm `Sửa lỗi (+5 Xu)` và 3 lỗi tràn `320dp @ 200%` | [x] |
| 4 | Thực thi `/no-comments` + đẩy kiểm tra điều kiện ra boundary trên `97` file `app/lib` còn lại | Chỉ giữ `16` dòng comment bất biến phần cứng/OS; tổng dòng `app/lib` giảm từ `62.106` xuống **`41.288` dòng (`-33,52%`)**, non-blank giảm **`-33,71%`** | [x] |
| 5 | Chạy kiểm chứng thực tế (`flutter analyze --no-pub`, `flutter test --no-pub --no-test-assets`, `gradlew :app:testDebugUnitTest`, `gradlew assembleRelease`, `check_task_records.py`, `check_docs_links.py`), cập nhật docs/handoff, commit & push `T154` | Tất cả lệnh PASS thực tế (`No issues found!`, `+182 -0`, `BUILD SUCCESSFUL`), có số liệu đối chiếu trước/sau rõ ràng | [x] |

## Rủi ro và đường lui

- **Rủi ro 1:** Xóa nhầm helper trong `solo_training_question_bank.dart` hoặc `solo_combat_engine.dart` đang dùng cho chấm bài sáng offline (`PersonalFlowViewModel.submitTextAnswer` / `_offlineBankChallengeQuestion`).
  - **Đã kiểm soát:** Tách `SoloGradeStatus` và bổ sung đủ `g1-chem-001`, `g1-chem-002` cho xoay vòng offline đa môn; kiểm chứng PASS qua `t062`, `t092`, `t096`, `t149`.
- **Rủi ro 2:** Xóa fallback 2D Flutter làm gãy các widget test chạy `CafeHubScreen` trên Windows.
  - **Đã kiểm soát:** `CafeBurnClockDock` (~210 dòng thay cho `11.745` dòng canvas RPG cũ) giữ đầy đủ Đồng hồ Đốt giờ, Order nước Barista, Phòng học bạn bè, Cài đặt quán & Xoay ngang; toàn bộ `182/182` test Flutter PASS.
