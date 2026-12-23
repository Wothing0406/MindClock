# Kiểm thử
| TC | AC | Kịch bản | Kết quả |
|---|---|---|---|
| TC01 | AC01 | Godot 4.3, `--headless --path game_godot --script res://tests/test_npc_chemistry_font.gd` | PASS `NPC_CHEMISTRY_FONT_PASS`, Windows 23/12/2026. Kiểm font thực tế của label, chỉ số ₀–₉, số mũ, tiếng Việt và ký hiệu toán. |
| TC02 | AC02 | Kiểm font DejaVuSans bằng fontTools với công thức từ ảnh. | PASS, không thiếu glyph. |
| TC03 | AC03 | Godot 4.3 `--export-release Web build/web/index.html` | Thoát 0; PCK chứa DejaVuSans. Bản export thiếu audio nguồn, chưa dùng để deploy. |
| TC04 | AC02 | Godot 4.3 `--headless --path game_godot res://tests/test_runner.tscn` | FAIL T152 vì thiếu `assets/cafe_v2/audio/bgm/lofi_cafe_loop.wav`; thư mục nguồn chỉ có AUDIO_CREDITS.md. |
| TC05 | AC03 | SSH VPS | Timeout, Tailscale không liệt kê peer IP này; chưa deploy và chưa test browser live. |
| TC06 | AC03 | Nginx / browser | Chưa có Nginx hoặc browser local khả dụng, cần xác minh cache header và UI trên staging/live. |
- Editor Godot 4.3 ghi parse error plugin `godot_ai` có sẵn. Export thoát 0; plugin nằm ngoài phạm vi export.
