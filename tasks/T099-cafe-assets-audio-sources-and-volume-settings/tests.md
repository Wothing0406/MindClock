# Kế hoạch và kết quả kiểm thử T099

| ID | Liên kết AC | Kịch bản/đầu vào | Kết quả mong đợi | Cách chạy/môi trường | Kết quả thực/ngày |
| --- | --- | --- | --- | --- | --- |
| TC-01 | AC-03 | `CafeGraphicsSettings.fromJson`/`toJson` tương thích JSON cũ + `effectiveGainFor('bgm'|'sfx'|'voice')` khi bình thường vs `audioMuted` | Default `0.65 / 0.80 / 0.85 / false`, `effectiveGainFor` dùng `v * v`, trả `0.0` khi mute | `cd app; flutter test --no-pub -j 1` | PASS `219/219` (03/12/2026) |
| TC-02 | AC-04 | Render `MeGuestScreen` ở `320dp`: đổi thanh trượt `BGM` / `SFX` / `Voice`, bấm preset `Học nhẹ 45%`, bật `me-audio-mute-toggle`, kiểm tra lưu qua `GuestWorkspaceViewModel` | Lưu đúng giá trị mới sau reload, 0 overflow ở `320dp` | `cd app; flutter test --no-pub -j 1` | PASS `219/219` (03/12/2026) |
| TC-03 | AC-04 | Render `CafeHubScreen`: chạm `cafe-quick-mute-toggle` đổi trạng thái mute ngay trên tab `Quán Cafe` & giữ đồng bộ với `CafeGraphicsSettings` | Nút `Mute` cập nhật ngay cả trạng thái chip & lưu vào `CafeGraphicsSettings` | `cd app; flutter test --no-pub -j 1` | PASS `219/219` (03/12/2026) |
| TC-04 | AC-01, AC-02 | Cắt & đóng gói `gia-huy`, `linh-ban-hoc`, `anh-khoa-it`, `items/runtime_extra` (8 items), `props/runtime_ortho` (8 props); kiểm tra `check_docs_links.py` & `check_task_records.py` | 0 warnings, `accepted: 8`, `qa: pass`, link & task records hợp lệ | `python build_animation_clips.py / export_engine.py / extract_prop_pack.py / check_docs_links.py` | PASS (`frames: 16` x 3 nhân vật, 8/8 items, 8/8 props, `841` md links OK) (03/12/2026) |
