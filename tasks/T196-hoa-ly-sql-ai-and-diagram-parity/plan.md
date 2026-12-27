# Kế hoạch thực hiện — T196

| Bước | Việc làm và file dự kiến | Điều kiện xong | Trạng thái |
| --- | --- | --- | --- |
| 1 | Đồng bộ Godot statistics nội suy `Q₁/Q₃` + `MINDCLOCK_API_BASE` (`eeab288`) | Headless pass + WebGL2 export | [x] |
| 2 | Sửa typo & xuất seed `VNHSGE` 16.910 + random sampling (`236db4e`) | `pytest` pass + seed JSONL gitignored | [x] |
| 3 | Scan 17 PDF `data_hoa_ly/` → SQLite + `science_verifier.py` + `verified_fewshots` + `hoa_ly_pitfall_catalog.json` (`b352123`) | 24/24 verified + Ollama Iter 1 | [x] |
| 4 | Mở rộng `(NB/TH/VD/VDC)` + `formula_notes` + gộp VNHSGE (19.572 templates) + 111 verified SFT + benchmark 24 slot leak-free + chặn ảo giác (`e13b7cc`) | `pytest` 13/13 pass + báo cáo trung thực | [x] |
| 5 | Thêm 4 renderer vector Backend + Godot + GPU capture (`0ebff43`) | 4 ảnh GPU 0 lỗi runtime + WebGL2 export | [x] |
| 6 | Đồng bộ 4 renderer lên Web PWA (`QuestionDiagramCard.tsx`) & Flutter (`question_diagram_card.dart`, `morning_question_popup_dialog.dart`) (`2eb5824`) | `vitest` 8/8, `vite build`, `flutter analyze` sạch | [x] |
