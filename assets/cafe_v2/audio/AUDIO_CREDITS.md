# MindClock Cafe Audio Sources & License Ledger

Tài liệu đối soát bản quyền và nguồn âm thanh dùng cho MindClock Quán Cafe 2D (BGM, SFX, Chime & Voice).

## 1. Âm thanh đã có sẵn trong repo (`assets/cafe_v2/audio/`)

| Nhóm | Tệp | Nguồn & Giấy phép | Ghi chú sử dụng |
| --- | --- | --- | --- |
| BGM Loop | `bgm/lofi_cafe_loop.wav`, `bgm/boss_focus_loop.wav`, `bgm/pvp_duel_loop.wav` | **Procedural Original** (MindClock Python `wave/math`, **CC0 / Toàn quyền sở hữu nội bộ**) | Không lo bản quyền / Content ID trên mọi store và YouTube/TikTok |
| SFX | `sfx_*.wav` (12 hiệu ứng: `alarm_chime`, `order_drink`, `shield_save`, `skill_hit`, `jukebox_on`, `boss_roar`, `combo_burst`, `boss_hit`, `victory_fanfare`, `defeat_warn`, `footstep`, `chat_pop`) | **Procedural Original** | Mix vào bus `SFX`, kèm variation pitch +-5% cho `footstep` |
| NPC Chimes & Blips | `npc_chimes/chime_*.wav` (14 NPC) & `dialogue_blips/blip_*.wav` (6 giọng pixel) | **Procedural Original** | Mix vào bus `Voice`, kích hoạt `MusicDuck` (-12 dB) khi phát |

## 2. Nguồn âm thanh bên thứ 3 uy tín & hợp lệ thương mại (khi nâng cấp bản thu âm thật)

1. **Kenney Game Assets — Interface Sounds, UI Audio, RPG Audio, Impact Sounds**
   - **URL:** https://kenney.nl/assets (chuyên mục Audio)
   - **Giấy phép:** **CC0 1.0 Universal (Public Domain)** — miễn phí thương mại, không bắt buộc ghi credit (vẫn khuyến khích ghi vào file này để đối soát store).
   - **Phù hợp thay thế/bổ sung:** tiếng lật trang vở (`bookFlip`), tiếng đặt cốc sứ, bấm nút gỗ pixel, mở hòm/vé thưởng, footstep gỗ mềm.
2. **OpenGameArt (CHỈ lọc mục đánh dấu `CC0`)**
   - **URL:** https://opengameart.org/art-search-advanced?field_art_type_tid[]=13&field_art_licenses_tid[]=4
   - **Giấy phép bắt buộc kiểm từng file:** CHỈ tải tệp có badge **CC0 1.0**; tuyệt đối tránh `CC-BY-NC` (cấm thương mại) hoặc file không rõ tác giả.
3. **Pixabay Music (Lo-fi & Study Beats)**
   - **URL:** https://pixabay.com/music/search/lofi%20study/
   - **Giấy phép:** **Pixabay Content License** — dùng miễn phí trong app/game thương mại không cần attribution, **nhưng** không phân phối lại file MP3/WAV thô; tải kèm **License Certificate** từng bài để kháng nghị nhanh nếu hệ thống YouTube Content ID nhận nhầm.
4. **Nguyên tắc Jukebox YouTube trong quán (`jukebox-music-pass`)**
   - Chỉ phát qua YouTube Official Player / IFrame hoặc audio stream chính chủ theo URL người dùng tự nhập; **không rip hoặc đóng gói nhạc có bản quyền vào APK**.
