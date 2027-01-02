# Spec — T224

## Yêu cầu bắt buộc
1. **Console sạch:** 0 `TypeError` ở `sw.js`, 0 WebSocket `403` lặp vô hạn ở `/ws/realtime`.
2. **AI Anti-Bypass:** Strip đáp án trước khi chấm, khóa nộp đúp 1 câu, gắn cờ đoán nhanh (`<1800ms` → 0 thưởng bonus).
3. **Godot 2D thật chuẩn chỉnh:** Collider chính xác cho quầy L, bàn học, tường bao; `y_sort_enabled`; bóng thoại không cắt mép phải; ly nước chỉ hiện trên bàn khi phục vụ; ẩn thanh chat mặc định; sửa contrast đáp án `A/B/C/D`; 0 chữ `Elo`; TF4 giữ rõ lựa chọn học sinh + **giải thích inline ngay dưới từng ý `a, b, c, d`** + không cắt nút `SAI`/`Sang hiệp tiếp theo`; sửa modal cố vấn; tách **`Đấu Solo`** (combat 1v1/Boss thật) khỏi **`Bàn Học`**.
4. **Game ra Game, App ra App (Web + Android):** Bấm `Game Cafe` mở thẳng Godot 2D nằm ngang; dời `Bảng vàng & Danh hiệu` vào `Hồ sơ → Danh hiệu`; inline TF4 trên cả Web lẫn Android; APK `0.5.1+8`.
5. **Kiểm chứng & Deploy:** Headless Godot test + export HTML5 WebGL + `vitest`/`tsc`/`build` + `flutter analyze`/test/APK + Chrome CDP desktop/mobile + deploy live `mindclock.online`.
