# Nhật ký làm việc — T196

- **2026-12-27 / 2026-12-28 (backfill):** Tổng hợp lại bằng chứng cho chuỗi commit `eeab288..2eb5824` để tuân thủ đúng `AGENTS.md §4` trước khi bước sang `T197–T199`.
- **Lỗi chính đã gặp và xử lý trong chuỗi:**
  1. `scripts/ingest_vnhsge.py` sai chính tả key `' dan_xuat_hydrocarbon'` và `'iada'` → sửa trong `236db4e`.
  2. Scanner PDF bỏ sót 124 câu `(NB)/(TH)/(VD)/(VDC)` và 374 câu `DCT` → sửa trong `scan_hoa_ly_to_sql.py` (`b352123`, `e13b7cc`).
  3. Bench local Ollama v1 rò rỉ từ khóa Hóa sang Lý và trùng tập mẫu → tách prompt, thêm `anti_copy_guard` Jaccard ≥ 0.78 và guard chéo môn (`e13b7cc`).
  4. GDScript không hỗ trợ format `%g` khi render GPU 4 hình vector mới → đổi sang `_fmt_num_vn()` và chỉnh vị trí nhãn (`0ebff43`).
  5. Chỉnh sửa nhầm 5 điểm trong `question_diagram_card.dart` (Flutter) → khôi phục từ git và áp dụng lại 4 edit duy nhất sạch sẽ (`2eb5824`).
- **Kết quả:** Toàn bộ test unit/static/build/GPU capture xanh; commit đã xác minh trên `origin/main`.
