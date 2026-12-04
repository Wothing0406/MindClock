# Spec T120 — Khung Chiến Thắng, Vượt Ải, Random Boss theo Môn-NPC & Luồng Loading Đầy Đủ

## Tiêu chí nghiệm thu (AC)
- **AC1 — Bộ Asset Khung Chiến Thắng, Vượt Ải, Thất Bại & VS Crest (`> 2KB` RGBA):**
  - Sinh và tách nền sạch 4 PNG dưới `app/assets/cafe_v2/ui/`:
    - `victory-banner-frame.png`
    - `stage-clear-frame.png`
    - `defeat-banner-frame.png`
    - `match-vs-crest.png`
- **AC2 — Màn Khởi động Game (`Boot Splash + Asset Preloader`) & Loading Vào Trận (`VS Match Loading`):**
  - Khi mở game Web (`#stage-boot-overlay`), chạy sequence khởi động engine 2D (hiển thị MindClock Engine, tiến trình nạp thật `Image` map + hero + boss + SFX `0% -> 100%`, thanh progress mượt, tự hoàn tất hoặc có nút `Bỏ qua`).
  - Khi bấm Đấu Boss / chuyển ải (`#stage-loading-overlay`), hiển thị đầy đủ màn **VS Match Intro**: Avatar người chơi vs Boss ngẫu nhiên theo môn, số Ải hiện tại, Môn học, Trọng tài NPC đồng hành, mẹo chiến thuật, thanh nạp dữ liệu AI + asset thật trước khi mở bảng chiến đấu.
- **AC3 — Random Boss Theo Đúng Từng Môn & Đồng Bộ NPC Trọng Tài:**
  - Chọn môn ở `#boss-subject-select` (10 môn THPT) hoặc qua ải sẽ quay **ngẫu nhiên danh hiệu Boss, kỹ năng & sprite Boss (`boss-dao-ham`, `boss-ngu-phap`, `boss-phan-ung`) đúng nhóm môn** và tự đồng bộ **NPC Trọng tài / Cố vấn đúng môn trên sân** (`thay-kien-toan` Toán, `ong-hoa-ngu-van` Văn, `anh-hai-ly` Lý, `anh-khoa-it` Tin, `linh-ban-hoc` Hóa/Sinh, `an-nhien`/`gia-huy` Anh/Sử/Địa/GDCD).
  - Bổ sung mapping tương ứng trong Flutter `CafePlayableRoster.bossForSubject(subjectCode, seed)` + hiển thị Boss theo môn trong `ArenaScreen` (`_buildLoading` & `_buildSummary`).
- **AC4 — Khung Chiến Thắng & Vượt Ải (`#victory-modal` / Flutter `_buildSummary`):**
  - Khi hạ Boss (`bossHp <= 0`), hiển thị Khung Chiến thắng / Vượt ải dùng `victory-banner-frame.png` & `stage-clear-frame.png`, chấm **1–3 Sao** theo HP còn lại, hiển thị thưởng Xu Cafe + XP + số Ải đã vượt (`unlockedStage`), kèm nút **`Vượt Ải Tiếp Theo`**, **`Đổi Boss Khác`** và **`Về Quán Cafe`**. Khi `playerHp <= 0`, hiển thị Khung Thử Lại dùng `defeat-banner-frame.png` cho phép hồi sức đấu lại.
  - Trên Flutter `arena_screen.dart`, nâng cấp `_buildLoading` hiển thị Boss/Huy hiệu VS (`match-vs-crest.png`) + `_buildSummary` dùng khung Chiến thắng / Thất bại (`victory-banner-frame.png` / `stage-clear-frame.png` / `defeat-banner-frame.png`) kèm nút **Vượt ải tiếp**!
- **AC5 — Kiểm chứng & Phát hành:**
  - Pass `node --check`, backend `pytest`, `flutter analyze --no-pub`, `flutter test --no-pub`, `check_docs_links.py`, `check_task_records.py`, rebuild Docker `api` và verify live `https://api.ieltsoasis.site`.
