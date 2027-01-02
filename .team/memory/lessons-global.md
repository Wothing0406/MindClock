# Bài học dài hạn — MindClock (Quán Học Bình Minh)

Tổng hợp 7 quy tắc xương máu và các lỗi hệ thống/quy ước kỹ thuật đã từng trả giá thật trong repo (đọc trước mỗi phiên):

## A. 7 quy tắc xương máu (Team Operating Rules)

1. **Có Mắt mới kết luận (Evidence Gate):** Không chạy thật = không kết luận pass/ổn. Mọi bug trong `.team/qa_report.json` và mục `[DONE]` trong `DONE.md` phải kèm bằng chứng sinh từ phiên chạy hiện tại (ảnh `1280x800` & `390x844`, log/JSON/HTTP/pytest). Thiếu môi trường thì ghi `UNVERIFIED` và dừng — cấm bịa.
2. **UI sạch từ kỹ thuật & dễ bấm:** Tuyệt đối cấm lộ `API`, `LLM`, `JSON`, `RAG`, `Elo`, `Prompt`, `Token`, `Debug`, `Mock`, `Fallback`, `Schema`, `Fine-tune` lên UI học sinh. Nút bấm tối đa **4 từ** tiếng Việt tự nhiên, vùng bấm `>= 36x36px` (khuyến nghị `44px` mobile), không tràn ngang `390x844`/`1280x800`, đủ 4 trạng thái (`loading/empty/error/success`).
3. **AI truy vấn lại AI (Dual-Pass QĐ 764):** Mọi câu sinh động mới phải qua `generator` -> `verifier` độc lập (sửa tối đa 2 vòng, sau đó rơi êm về `verified_bank`). Tuân thủ QĐ 764 (Phần I: 4 chọn 1; Phần II: Đúng/Sai 4 ý không lộ chữ cái ý sai; Phần III: trả lời ngắn `<= 4` ký tự).
4. **Chống lặp 30–50 câu & tách cứng `CONG_NGHE_CN` / `CONG_NGHE_NN`:** Lưu lịch sử theo `(user_id, subject_code, topic_code, question_hash, normalized_stem)` và loại câu trùng/gần giống trong cửa sổ 30–50 câu (đặc biệt Boss Hóa, Lý, Toán). Bắt buộc tách riêng Công nghệ Công nghiệp (`CONG_NGHE_CN`) và Công nghệ Nông nghiệp (`CONG_NGHE_NN`) xuyên suốt DB, enum, API, UI và prompt.
5. **Ảnh mặc định `false` & khóa cứng theo môn:** Mặc định `needs_image: false` cho câu chữ/lý thuyết thuần. Chỉ bật `true` khi học sinh thật sự cần nhìn để giải; ưu tiên render SVG/PNG cục bộ xác định (cấm AI bịa URL ngoài). Khóa chặt suy luận sơ đồ theo `subjectCode` và xử lý `onError` để không bao giờ hiện ảnh vỡ.
6. **Không mock luồng chính & dữ liệu/phòng học bền vững:** Cấm dữ liệu giả ở auth, AI, ảnh, thống kê hay nút "AI tự train realtime". Dùng chung luồng auth thật kết nối DB (`401` -> refresh đúng 1 lần), vòng đời phòng học rõ `create -> join -> heartbeat -> leave -> cleanup`, và dọn cache/phòng rỗng chống rò rỉ bộ nhớ.
7. **Kỷ luật Vertical Slice, giới hạn vòng lặp & hồ sơ:** Tối đa `2` vòng phản biện (`max_debate_rounds: 2`); quá 2 vòng còn lỗi P0/P1 thì đặt `status: "needs_human"`. Phân tách vùng file rõ giữa các builder để không đè nhau. Mọi task ghi đủ `tasks/TNNN-.../` (trạng thái đặt trong dấu backtick) và cập nhật `.team/memory/lessons-recent.md`.

## B. Quy ước kỹ thuật đặc thù đã trả giá thật trong repo

1. **Khóa suy luận hình minh họa theo đúng `subjectCode`:** Không bao giờ để heuristic từ khóa (như `"đun nóng"`, `"khối"`) gắn đồ thị Vật lí (`heating_curve`, `pv_diagram`, `magnetic_loop`, `wave_circuit`) vào đề Hóa học hay môn khác.
2. **Phục hồi LaTeX bị mất backslash từ JSON/DB:** Dữ liệu sinh cũ có thể bị đổi `\frac` -> `\f` + `rac{` hoặc `\text`/`\times` -> `\t` + `ext{`/`imes`. Phải khôi phục ở cả backend (`repair_corrupted_latex`) và client Web/Flutter (`repairCorruptedLatex`).
3. **Không sinh thanh cuộn con trên công thức inline:** `.mc-math-inline` trên Web phải dùng `display: inline; overflow: visible;` — chỉ `.mc-math-block` mới cho phép cuộn ngang.
4. **Chấm Đúng/Sai 4 ý (QĐ 764 Phần II):** Khi sai chỉ báo số ý khớp (`Đã khớp X/4 ý — còn Y ý chưa chính xác`), **không lộ chữ cái ý sai (`a/b/c/d`)**. Khi hoàn thành mới hiển thị giải thích tách từng ý `a)–d)`.
5. **Xoay vòng dạng câu hỏi & thông báo đúng khung giờ:** Trộn đều `multiple_choice` / `short_answer` / `true_false` thay vì trả liên tiếp 1 dạng. Lời chúc và sự kiện realtime dùng đúng khung giờ địa phương (`sáng / trưa / chiều / tối`).
6. **Realtime WebSocket qua Cloudflare Tunnel:** Gửi heartbeat `ping` mỗi ~25s và luôn đọc token mới nhất từ bộ nhớ phiên khi reconnect để tránh đứt kết nối nhàn rỗi.
7. **Microcopy UI chặt chẽ:** Trên Web (`apps/ios-pwa`), mọi `<button>` tối đa `4` từ tiếng Việt tự nhiên (có test tự động `t169.test.tsx`, `iosPwa.test.tsx` khóa cứng).
8. **Build APK Release trên Windows:** Sau khi chạy `flutter test`, build release **không** kèm `--no-pub` để tái tạo `GeneratedPluginRegistrant.java` (tránh lỗi thiếu `IntegrationTestPlugin`). Khi Gradle khóa thư mục, dọn `app/build/{unit_test_assets,app/intermediates,app/outputs}` và dùng `-Dorg.gradle.daemon=false -Dkotlin.compiler.execution.strategy=in-process`.
9. **SSH VPS `dell`:** Kết nối qua alias `ssh dell` (`~/.ssh/config`, user `quang`, repo `~/MindClock/deploy/selfhost/docker-compose.selfhost.yml`), không dùng `root@100.127.204.9`.
