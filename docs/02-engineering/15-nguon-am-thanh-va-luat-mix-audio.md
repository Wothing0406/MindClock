# Nguồn Âm thanh Uy tín & Kiến trúc Mix Bus 2D MindClock

**Phạm vi:** Hướng dẫn mix âm lượng cho MindClock Quán Cafe 2D (Flutter settings + Unity/Android Audio). Áp dụng quy chuẩn từ `audio-design`.

## 1. Cấu trúc 4 Bus & Ánh xạ Slider Cài đặt

Toàn bộ âm thanh trong Quán Cafe phải đi qua 4 nhóm kiểm soát rõ ràng (tách hoàn toàn khỏi kênh chuông Báo thức Android `STREAM_ALARM` để tắt nhạc game **không bao giờ** làm câm báo thức sáng):

| Bus | Slider trong `CafeGraphicsSettings` | Công thức Gain tuyến tính thực | Mục đích & Giới hạn |
| --- | --- | --- | --- |
| **Music (`BGM`)** | `bgmVolume` (mặc định `0.65`) | `audioMuted ? 0 : bgmVolume^2` | Nhạc nền Lo-fi Quán Cafe, Boss Focus, PvP Loop; có lớp `MusicDuck` |
| **SFX** | `sfxVolume` (mặc định `0.80`) | `audioMuted ? 0 : sfxVolume^2` | Tiếng bước chân (`footstep`), gọi nước (`order_drink`), đụng tường nhẹ, nổ combo, chat pop |
| **Voice & Chimes** | `voiceVolume` (mặc định `0.85`) | `audioMuted ? 0 : voiceVolume^2` | Tiếng bíp thoại NPC (`dialogueBlips`), nhạc hiệu chào 14 NPC (`npc_chimes`) & TTS Gemini |
| **Master Game Mute** | `audioMuted` (mặc định `false`) | Ghi đè `0.0` cho 3 bus trên | Tắt nhanh âm Quán Cafe 1 chạm ngay tại tab `Quán Cafe` hoặc `Tôi` |

## 2. Đường cong âm lượng & Loudness mục tiêu

- **Tại sao dùng đường cong bình phương (`slider * slider`):** Tai người cảm nhận âm lượng theo thang logarit (dB). Nếu dùng hệ số nhân tuyến tính `gain = slider`, 80% sự thay đổi âm lượng bị dồn ở đoạn `0.0..0.2`. Dùng `gain = slider^2` (tương đương chuyển sang dB hợp lý, `0.0` = ngắt hoàn toàn) giúp thanh kéo `0%..100%` mượt đều từ đầu tới cuối.
- **Ducking khi NPC nói (`MusicDuck`):** Khi `Voice & Chimes` phát, tự hạ bus `Music` xuống `-12 dB` trong `10 ms` rồi hồi lại `350 ms` sau khi dứt câu để lời NPC luôn rõ mà không bị ngắt nhạc đột ngột.
- **Mức âm lượng chuẩn phát hành di động:** Integrated loudness mục tiêu **-18 LUFS (±2 LU)**, True Peak **<= -1 dBTP** (chừa headroom để ghép đồng thời BGM + SFX + TTS không bị rè loa điện thoại).

## 3. Nguồn âm thanh chuẩn pháp lý

Xem sổ theo dõi chi tiết từng tệp và nguồn **CC0 / Pixabay Content License / Original** tại [AUDIO_CREDITS.md](../../assets/cafe_v2/audio/AUDIO_CREDITS.md).
