# MindClock — quy tắc AI coding trong repo

# UI, Copywriting & Engineering Rules

## 1. UI Copywriting (Chống chữ kỹ thuật & văn mẫu)

- **User-facing text ONLY:** Mọi nhãn nút, tiêu đề, thông báo lỗi trên giao diện phải viết bằng ngôn ngữ tự nhiên, đời thường cho người dùng cuối.
- **BANNED on UI:** Cấm tuyệt đối các từ/nhãn kỹ thuật, tên thư viện, trạng thái hệ thống nội bộ hoặc từ đao to búa lớn trên UI (VD: cấm dùng "AI-powered", "Neural", "Syncing Engine", "Cache", "API Latency", "v1.0", "Smart Algorithm").
- **Microcopy ngắn gọn:** Nút bấm tối đa 2–4 từ chỉ hành động trực tiếp (VD: dùng "Bắt đầu học" thay vì "Khởi tạo phiên học thông minh"). Không viết subtitle giải thích dài dòng dưới mỗi tiêu đề.

## 2. Anti-Hallucination & Real Logic (Chống bốc phét tính năng)

- **No Fake Features / Dead UI:** Tuyệt đối không vẽ thêm nút bấm, tab, bộ lọc, biểu đồ hay badge chỉ để "làm đẹp" nếu chưa có backend/logic hoạt động thật đằng sau.
- **No Marketing Fluff:** Cấm tự bịa số liệu giả (VD: "99% chính xác", "1,200+ người dùng"), cấm thêm các khối "Tính năng nổi bật" mang tính quảng cáo vào màn hình chức năng của ứng dụng.
- **Scope Lock:** Chỉ làm đúng các tính năng được yêu cầu. Nếu thấy cần thêm tính năng phụ, phải hỏi ý kiến trước chứ không tự ý nhồi vào giao diện.

## 3. Deep Thinking Before Coding (Ép mở rộng tư duy)

Trước khi viết code cho bất kỳ tính năng nào, BẮT BUỘC xuất ra mục **[Phân tích & Mở rộng]** ngắn gọn gồm:

1. **Luồng dữ liệu thật:** Input từ đâu -> Xử lý thế nào -> Lưu/trả về đâu.
2. **4 trạng thái UI:** Giao diện trông thế nào khi: (a) Đang tải, (b) Chưa có dữ liệu, (c) Lỗi/mất mạng, (d) Dữ liệu quá dài hoặc người dùng bấm liên tục.
3. **Điểm mù / Rủi ro:** 2–3 trường hợp biên dễ gây bug (VD: mobile màn hình hẹp, trùng thao tác, quyền truy cập) và cách xử lý.
   Chỉ sau khi chốt xong 3 mục trên mới được viết code.

## 1. Bắt đầu đúng nguồn

Đọc [docs/README.md](docs/README.md), [hiện trạng](docs/00-start/01-hien-trang.md), [lộ trình](docs/00-start/02-lo-trinh.md) và [quy trình](docs/00-start/03-quy-trinh-vibe-code.md). Sau đó **chỉ đọc docs theo task** ở ma trận trong index. `docs/archive/` giữ lịch sử, không là nguồn coding. Mã thật: `app/` Flutter Android + Kotlin native, `services/api/` FastAPI/PostgreSQL, `assets/game/` art nghiên cứu. Có mã không đồng nghĩa đã build/test/release.

**Một sản phẩm lâu dài:** Android Flutter là client phát hành đầu tiên, cohort đầu THPT 10–12. Happy path là đăng ký/đăng nhập → lớp/môn/avatar → plan có xác nhận → dashboard → lịch/báo thức → học; báo thức local không phụ thuộc Auth. [Onboarding](docs/01-product/07-dang-ky-va-khoi-tao-lo-trinh.md), [phòng học](docs/01-product/08-phong-hoc-ai-va-ban-be.md), [lịch ngủ](docs/01-product/09-giac-ngu-va-bao-thuc.md). Không xây theo demo cuộc thi, không tạo web client thay Flutter. Hai route web `/demo`, `/product` là WIP T022/T023; trước release phải tắt/bỏ và có test. iOS là nhánh sau Android.

## 2. Nguồn thẩm quyền

Yêu cầu người dùng hiện tại → quy tắc an toàn này → docs canonical (PRD cho hành vi, API cho giao tiếp, SQL cho lưu trữ, quality cho điều kiện release) → spec task hiện hành → code. Khi docs/code mâu thuẫn, ghi quyết định trong task và sửa docs/code/test cùng lần. Không tự lấy kit/HP, model ID, web prototype hoặc trạng thái “chưa có app” trong archive làm chuẩn. [Truy vết AC](docs/03-quality/03-truy-vet-yeu-cau.md).

## 3. Bất biến sản phẩm và dữ liệu

- Báo thức, Hoãn **chỉ mode thường**, Tắt chuông 1 chạm (mode thường), âm lượng tăng dần và tự tắt sau tối đa **15 phút** reo liên tục (`AlarmRingService`) chạy local kể cả offline/API/token lỗi/app chưa mở UI. Mode thử thách **không Hoãn và không có nút Dừng khẩn cấp miễn phí**; gợi ý chỉ từ lần `incorrect` rõ thứ 3; `uncertain` không tính sai. Không khóa điện thoại/app khác, cản gỡ app hay hứa OS tự mở khóa. UI chỉ báo đã lập lịch khi Android xác nhận. [Alarm](docs/02-engineering/02-bao-thuc-android.md).
- Câu MVP đến từ ngân hàng đã duyệt có rubric/revision/quyền. EduSkills-VN hỗ trợ **biên tập nháp và hướng dẫn chấm theo môn**; Gemini đề xuất đọc/chấm/gợi ý; backend quyết định `correct|incorrect|uncertain`, XP/chuỗi/tiến độ. AI không quyết gian lận, HP/rank/coin. Sai/không chắc/dừng khẩn cấp không bị phạt thêm. Không gửi key Gemini tới client. [Content](docs/02-engineering/05-ngan-hang-cau-hoi.md), [EduSkills](docs/02-engineering/11-eduskills-vn-tich-hop.md), [AI](docs/02-engineering/06-ai-va-cham-bai.md).
- Không nạp/công bố corpus hay ảnh bên thứ ba chỉ vì repo công khai. `data/sources/registry.json` là metadata; raw nghiên cứu gitignored. Art ở `assets/game/` chưa được duyệt quyền thương mại/đóng gói release.
- Không lưu ảnh bài làm mặc định, không log ảnh/token/lời giải cá nhân. Firebase ID token được backend xác minh; owner từ token, quyền API/SQL deny-all, test A/B. Client không ghi điểm có thẩm quyền. Session/attempt/XP có idempotency/transaction; PostgreSQL là nguồn online, SQLite chỉ local. [Privacy](docs/01-product/04-tai-khoan-quyen-rieng-tu.md), [SQL](docs/02-engineering/03-du-lieu-sql.md).
- UI `vi-VN`, chữ ngắn rõ chức năng, icon vector; không emoji hệ thống, khẩu hiệu/phóng đại hoặc mắng người học trong màn thường. Có đường nhập chữ thay camera, TalkBack/chữ lớn/Reduce Motion. [Design](docs/01-product/03-he-thiet-ke.md).
- PvP tự nguyện, cùng câu/rubric/chương trình; server chốt HP/event/result/rating, không dùng giờ dậy để xếp hạng. Giao hữu trước ranked, không bán sức mạnh, không mở ranked khi chấm/cân bằng/quyền chưa đạt. [Game](docs/04-game/01-pvp-gdd.md).
- Không tuyên bố đã chạy production từ mock, storyboard, video, test file hoặc response mẫu. Emulator không thay kiểm Android thật; SQLite không thay PostgreSQL; một ảnh AI không thay evaluation. [Test](docs/03-quality/01-ke-hoach-kiem-thu.md).
- Màn mở đầu **giải thích quyền**, xin OS permission đúng lúc dùng. Đăng ký bằng email bất kỳ hợp lệ, biệt danh, mật khẩu/xác nhận; không bắt Gmail riêng/tên pháp lý. Lớp/môn/chuyên đề lấy từ catalog Bộ GD&ĐT có phiên bản/reviewer, không để Gemini bịa chương trình. AI plan là bản nháp cần user xác nhận; AI lỗi có plan rule-based. [Catalog](docs/02-engineering/10-catalog-chuong-trinh-va-ke-hoach.md).
- Lịch ngủ/giờ dậy không được khuyến khích thiếu ngủ để giữ streak. DND toàn máy chỉ sau quyền và khả năng OS, nếu không chỉ im thông báo của app. Màn khóa mặc định ẩn TKB/môn chi tiết; chuông tăng dần âm lượng và reo liên tục tối đa 15 phút tự tắt nếu không tương tác. Ảnh câu hỏi không là bằng chứng chống gian lận tuyệt đối. [Sleep/alarm](docs/01-product/09-giac-ngu-va-bao-thuc.md).
- Khi vào lượt sáng từ alarm thử thách: **không** hỏi có muốn bắt đầu, chụp ly nước hay chạm điểm sáng. Mở màn 6–12 giây gắn với câu, có bỏ qua cảnh/fallback chữ; câu có trình bày là bắt buộc **để hoàn thành và nhận thưởng**, `Mở câu` tạm im âm trong `02:00`, còn nếu không giải sau **15 phút** reo liên tục chuông tự tắt (`0 Chuỗi · 0 EXP`). Sai rõ lần 3 có hint một bước, lần 5 có Bỏ lượt không EXP/ngày chuỗi; `uncertain`/lỗi hệ thống không tăng sai hoặc làm mất chuỗi oan. [Morning](docs/01-product/09-giac-ngu-va-bao-thuc.md).
- Video mở màn phải cùng kiến thức với câu, ngắn và cache trước, có bản chữ/Reduce Motion; `Mở câu` dừng âm/rung trước khi phát cảnh. Ưu tiên asset gốc đội tạo; stock là ứng viên phải có quyền **từng clip, âm và nhân vật nhận diện được**, ghi nguồn/reviewer trước publish. Không lấy video YouTube/TikTok/phim rồi cắt vào app vì thấy công khai. [Cảnh và nguồn](docs/01-product/11-canh-mo-man-va-nguon-video.md).
- Không gian học có solo/AI/bạn, mic/cam tắt mặc định. AI avatar 2D gắn nhãn AI, không giả người thật/giám sát, không chửi/xúc phạm hay trừ điểm khi rời. Live voice/video và bạn bè cần feature flag, consent, quota, moderation, room security và máy thật. Timer/text vẫn chạy khi Live lỗi. [Room](docs/01-product/08-phong-hoc-ai-va-ban-be.md), [realtime](docs/02-engineering/09-phong-hoc-realtime.md).

## 4. Quy trình bắt buộc khi thay code/config/UI/data

1. Đọc [tasks/README.md](tasks/README.md), task liên quan và `handoff.md`/worklog/test còn thiếu. Tạo hoặc tiếp tục `tasks/TNNN-ten-ngan/` từ `_template/` **trước sửa**; điền README, spec, plan, tests với AC ↔ TC và source refs. Docs-only/đọc-only không bắt buộc folder, trừ khi người dùng yêu cầu lưu tiến độ.
2. Làm một lát cắt dọc theo [roadmap](docs/00-start/02-lo-trinh.md), ưu tiên R0/R1. Không gộp alarm, UI, AI, PvP trong một task. Giữ hợp đồng API/state, sửa docs + contract tests khi đổi. Test theo rủi ro: OS/permission, A/B, uncertain, XP trùng, migration, offline.
3. Sau mỗi lát: cập nhật plan, chạy test phù hợp, ghi kết quả thực trong `tests.md`. Lỗi lặp: tái hiện → nguyên nhân → sửa → test lại ở `worklog.md`; sau ba vòng không tiến bộ, ghi giả thuyết và điểm cần quyết định, tiếp tục phần độc lập.
4. Trước bàn giao: rà diff/secret/dữ liệu/asset, chạy `python scripts/check_docs_links.py`, `python scripts/check_task_records.py` và test code liên quan. Điền `handoff.md` với trạng thái, thay đổi, test/ngày/môi trường, rủi ro, **điểm tiếp tục chính xác**. Không gắn `done` nếu AC/test bắt buộc chưa đạt. [Mẫu](docs/00-start/03-quy-trinh-vibe-code.md).
5. **Sau mỗi task đạt AC/test:** stage đúng file của task (không dùng `git add .` khi có WIP khác), rà staged diff/secret/asset, đồng bộ remote, commit có ID task rồi push nhánh hiện hành lên GitHub; xác minh commit xuất hiện trên remote và ghi SHA/nhánh vào `handoff.md`. Không force push, không đưa file WIP/secret/ảnh học sinh vào commit. Push lỗi hoặc remote xung đột: giữ `verifying`, ghi lỗi và điểm tiếp tục, không báo đã xong hoặc tự ghi đè lịch sử. [Quy trình](docs/00-start/03-quy-trinh-vibe-code.md).

## 5. Skill và ranh giới nền tảng

Đọc [quy tắc chọn skill](docs/00-start/07-quy-tac-skills-va-ai-agent.md). Khi code Kotlin/Manifest/MethodChannel/quyền/báo thức/DND/vòng đời Android, đọc `.agents/skills/mindclock-android-native/SKILL.md`; Flutter UI/test, API, AI/content, game chọn skill tương ứng theo đúng file đang đổi. Skill không là package runtime, không tự thêm Hilt/Compose/Flutter Driver extension hay web client. iOS cần Mac/Xcode/iPhone và task riêng; không mô tả AlarmKit như cách khóa nút Dừng OS. [iOS](docs/05-future/01-ios.md).
