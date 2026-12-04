# Spec T121 — Full 19 Character 16-Frame Sprites & Character VFX Pack

## Tiêu chí nghiệm thu (AC)
- **AC1 — Đủ 16 frame pixel-art thật cho toàn bộ 19 nhân vật/boss:**
  - Tất cả 8 nhân vật còn thiếu (`chi-trang-hoa`, `anh-nam-sinh`, `bac-minh-su`, `co-ha-dia`, `ms-vy-anh`, `coach-an-dgnl`, `khoi-chuyen-sinh`, `bao-thach-thuc`) đều có đủ **16 file PNG RGBA** (`idle-0..3`, `walk-0..3`, `sit-0..1`, `talk-0..1`, `cast-0..1`, `cheer-0..1`), kích thước `128x128` đăng ký đồng tâm theo chân, nền trong suốt, mỗi frame `> 2KB`.
  - Không còn bất kỳ file character PNG nào `< 1KB` trong `app/assets/cafe_v2/characters/`.
- **AC2 — Bộ Hiệu ứng Nhân vật & Chiến đấu (`app/assets/cafe_v2/fx/`):**
  - Tạo đầy đủ **6 chuỗi FX** × 4 frame = **24 frame PNG RGBA** (nền trong suốt tách từ `#000000` black additive/chroma-clean, `128x128` hoặc `96x96`, mỗi frame `> 2KB`):
    - `slash_teal/fx-0..3.png` (chiêu thức kiến thức chém trăng khuyết xanh ngọc)
    - `counter_amber/fx-0..3.png` (phản đòn / vỡ giáp hổ phách)
    - `heal_emerald/fx-0..3.png` (hồi máu / buff đồ uống lá xanh)
    - `victory_burst/fx-0..3.png` (nổ sao chiến thắng / cheer)
    - `focus_halo/fx-0..3.png` (hào quang tập trung khi ngồi học / cast)
    - `walk_dust/fx-0..3.png` (bụi bước chân nhân vật & khói nhẹ)
- **AC3 — Tích hợp Animation & FX rõ nét vào Game Web & Flutter:**
  - Web `portal.js`: render animation `idle-0..3` cho NPC/Boss (thay vì đứng im 1 frame), kích hoạt `cast-0..1` + `cheer-0..1` + vẽ chuỗi frame PNG thật (`slash_teal`, `counter_amber`, `heal_emerald`, `victory_burst`, `focus_halo`, `walk_dust`) thay cho chấm tròn `ctx.arc`, và gắn đúng **8 NPC môn học thật** (`chi-trang-hoa` cho Hóa, `anh-nam-sinh` cho Sinh, `bac-minh-su` cho Sử, `co-ha-dia` cho Địa, `ms-vy-anh` cho Anh, `coach-an-dgnl` cho GDCD) vào `SUBJECT_BOSS_POOLS` & bản đồ Quán Cafe!
  - Flutter `app/pubspec.yaml` & `cafe_playable_roster.dart`: khai báo 6 thư mục `assets/cafe_v2/fx/*/` và cập nhật `mentorForSubject` dùng đúng cô/chú/anh/chị từng môn thật.
- **AC4 — Kiểm chứng & Phát hành:** Pass `pytest`, `flutter analyze`, `flutter test`, `check_docs_links.py`, `check_task_records.py`, rebuild Docker `api` và verify live `https://api.ieltsoasis.site`.
