# Bài học dài hạn — MindClock (Quán Học Bình Minh)

Tổng hợp các lỗi hệ thống và quy ước kỹ thuật đã từng trả giá thật trong repo (đọc trước mỗi phiên):

1. **Khóa suy luận hình minh họa theo đúng `subjectCode`:** Không bao giờ để heuristic từ khóa (như `"đun nóng"`, `"khối"`) gắn đồ thị Vật lí (`heating_curve`, `pv_diagram`, `magnetic_loop`, `wave_circuit`) vào đề Hóa học hay môn khác.
2. **Phục hồi LaTeX bị mất backslash từ JSON/DB:** Dữ liệu sinh cũ có thể bị đổi `\frac` -> `\f` + `rac{` hoặc `\text`/`\times` -> `\t` + `ext{`/`imes`. Phải khôi phục ở cả backend (`repair_corrupted_latex`) và client Web/Flutter (`repairCorruptedLatex`).
3. **Không sinh thanh cuộn con trên công thức inline:** `.mc-math-inline` trên Web phải dùng `display: inline; overflow: visible;` — chỉ `.mc-math-block` mới cho phép cuộn ngang.
4. **Chấm Đúng/Sai 4 ý (QĐ 764 Phần II):** Khi sai chỉ báo số ý khớp (`Đã khớp X/4 ý — còn Y ý chưa chính xác`), **không lộ chữ cái ý sai (`a/b/c/d`)**. Khi hoàn thành mới hiển thị giải thích tách từng ý `a)–d)`.
5. **Xoay vòng dạng câu hỏi & thông báo đúng khung giờ:** Trộn đều `multiple_choice` / `short_answer` / `true_false` thay vì trả liên tiếp 1 dạng. Lời chúc và sự kiện realtime dùng đúng khung giờ địa phương (`sáng / trưa / chiều / tối`).
6. **Realtime WebSocket qua Cloudflare Tunnel:** Gửi heartbeat `ping` mỗi ~25s và luôn đọc token mới nhất từ bộ nhớ phiên khi reconnect để tránh đứt kết nối nhàn rỗi.
7. **Microcopy UI chặt chẽ:** Trên Web (`apps/ios-pwa`), mọi `<button>` tối đa `4` từ tiếng Việt tự nhiên (có test tự động `t169.test.tsx`, `iosPwa.test.tsx` khóa cứng).
8. **Build APK Release trên Windows:** Sau khi chạy `flutter test`, build release **không** kèm `--no-pub` để tái tạo `GeneratedPluginRegistrant.java` (tránh lỗi thiếu `IntegrationTestPlugin`). Khi Gradle khóa thư mục, dọn `app/build/{unit_test_assets,app/intermediates,app/outputs}` và dùng `-Dorg.gradle.daemon=false -Dkotlin.compiler.execution.strategy=in-process`.
9. **SSH VPS `dell`:** Kết nối qua alias `ssh dell` (`~/.ssh/config`, user `quang`, repo `~/MindClock/deploy/selfhost/docker-compose.selfhost.yml`), không dùng `root@100.127.204.9`.
