# Bàn giao nhiệm vụ — T159

- **Trạng thái cuối:** `done`
- **Các thay đổi chính:**
  1. **Phần II Đúng / Sai trong Game (`game_godot/scripts/cafe_main_controller.gd`, `game_godot/scripts/cafe_state.gd`, `app/lib/ui/features/cafe/views/godot_cafe_fullscreen_host.dart`):** Bỏ khởi tạo sẵn `[true, false, true, false]`, khởi tạo `[null, null, null, null]`, tách 2 nút `Đúng` / `Sai` độc lập trên từng ý `a, b, c, d`, khóa nộp khi chưa chọn đủ `4/4` ý, tô kết quả `[Đúng ✓]` / `[Sai ✗ · Đáp án: ĐÚNG/SAI]` ngay trên từng ý sau khi chấm, tính sát thương Boss theo tỷ lệ ý đúng (`>= 3/4` vẫn gây sát thương) và đưa nút `Thu gọn / Xoay ngang` lên góc phải trên không che câu hỏi.
  2. **Sảnh Chờ (`Lobby`) & Mua đồ (`cafe_main_controller.gd`, `cafe_state.gd`, `apps/ios-pwa/src/components/CafeGameScreen.tsx`, `godot_cafe_fullscreen_host.dart`):** Hiện rõ nút `Sảnh Chờ · #01` góc trái trên và nút `Về Sảnh` trong trận Boss; giữ nguyên toast + thêm banner xác nhận `_lbl_menu_status` ngay trong `menu_modal`, gắn nhãn `[Đang đặt trên bàn ✓]` / `[Đã mua · Bấm đặt]` / `(Thiếu X Xu)`, hiển thị ly nước & decor ngay trên bàn ở cả `cafe-main` và `solo-study-room`, khớp cầu nối `emitToNative` / `_godotReceiveHostState` trên Web PWA và bỏ trừ ví trùng 2 lần trên Android.
  3. **Hiển thị NPC & Chuẩn hóa Toán/LaTeX thoại NPC (`cafe_main_controller.gd`, `npc_actor.gd`, `cafe_state.gd`):** Đặt đủ 6 NPC cố vấn/quầy nước tại `cafe-main` kèm nhãn `[Hỏi bài]` / `[Gọi món]` chạm mở từ mọi cự ly, dựng lại NPC khi rời trận Boss, thêm nút `Cố Vấn` thanh dưới + dải chọn nhanh 9 môn trong `npc_modal`, và chuẩn hóa Toán/LaTeX cho toàn bộ thoại/bong bóng NPC (`x ∈ [1; 80]`, `p₁⁄T₁`, `x₀; y₀; z₀`, `H⁺`, phân số, căn thức, vectơ, chỉ số hóa học).
- **Bằng chứng kiểm thử & đóng gói (`2026-12-08`, Windows 11):**
  - `python scripts/build_godot_cafe.py`: `GODOT_HEADLESS_TEST_PASS` + WebGL2 `43.40 MB`.
  - `flutter analyze --no-pub`: `No issues found!` · `flutter test`: `14/14` Cafe/LaTeX/T158 regression tests PASS.
  - `apps/ios-pwa`: `vitest run` `5/5` PASS, `tsc -b && vite build` thành công, redeploy `api-ios-pwa-1` (`https://mindclock.ieltsoasis.site/sw.js` `v4` & `/godot-cafe/index.html?v=t159` `200 OK`).
  - Release APK: `dist/apk/mindclock-release.apk` (`91,262,462` bytes / `87.03 MB`, SHA256 `1A24EEDFED1ADB70F60138BE6376BBDDE649B809FDC0B978BCC3CA91D78A7A5F`).
- **Rủi ro còn lại:** Cần cài lại bản APK mới (`SHA256: 1A24EEDF...`) trên máy Android hoặc tải lại trang `https://mindclock.ieltsoasis.site` để nhận bundle Godot `?v=t159` & ServiceWorker `v4`.
- **Git / GitHub sync:** Đã push lên nhánh `origin/main` tại commit `5af498b` (`feat(T159): fix game true/false choices, lobby & shop feedback/sync, and display full mentor NPCs with math formatting`).
- **Điểm tiếp tục chính xác:** Kiểm thử thực tế trên điện thoại hoặc triển khai yêu cầu tiếp theo của người dùng.
