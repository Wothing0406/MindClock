# Đặc tả nhiệm vụ — T196

## Vấn đề và kết quả mong muốn
Cần hợp nhất nguồn khuôn mẫu đề thực tế (`VNHSGE` + `data_hoa_ly/`), khóa chất lượng sinh đề Hóa–Lý 12 bằng kiểm chứng tất định, đo thực nghiệm model local mà không đốt quota MindClock, và hiển thị hình vector đúng số liệu trong đề đồng đều trên Godot, Web PWA và Flutter App (luyện đề + báo thức sáng).

## Phạm vi
- **Trong phạm vi:** ingest/SQLite nghiên cứu gitignored, `science_verifier.py`, pitfall catalog, verified few-shots, benchmark Ollama local, 4 renderer vector (`pv_diagram`, `heating_curve`, `magnetic_loop`, `electrochem_cell`) trên API/Godot/Web/Flutter.
- **Ngoài phạm vi:** deploy VPS `100.127.204.9`, dùng `GEMINI_API_KEY` production của MindClock, commit PDF gốc hoặc raw text bên thứ ba.
- **Tài liệu chuẩn:** `AGENTS.md §3–§4`, `data/sources/registry.json`, `docs/02-engineering/05-ngan-hang-cau-hoi.md`, `docs/02-engineering/06-ai-va-cham-bai.md`.

## Yêu cầu kiểm chứng được
| ID | Điều kiện | Hành vi hệ thống phải làm | Bằng chứng/test |
| --- | --- | --- | --- |
| AC-01 | Khi chạy `ingest_vnhsge.py --all` và `scan_hoa_ly_to_sql.py` | Quét 406 file VNHSGE (16.910 templates) + 17/17 PDF duy nhất Hóa–Lý (2.662 raw items, 53 formula notes), loại trùng SHA-256, `never_serve_verbatim = 1`, gitignored | TC-01 |
| AC-02 | Khi câu hỏi Hóa/Lý sai `T<0K`, `H>100%`, dấu `ΔU=Q+A`, `pH`, ảo giác chéo môn, lặp đáp án vào `stem`, hoặc biuret/glucose sai bản chất | `science_verifier.py` và `question_generator.py` từ chối rõ nguyên nhân | TC-02 |
| AC-03 | Khi chạy benchmark local `mindclock-hoa-ly:v2` | Lưu kết quả vào SQLite `model_benchmark_runs`, không rò rỉ few-shot (`anti_copy_guard`), 0 đụng quota `GEMINI_API_KEY` của MindClock | TC-03 |
| AC-04 | Khi đề Hóa/Lý chứa dữ kiện `p–V`, đun nóng/chuyển thể, từ thông khung dây hoặc pin điện hóa | API/Godot/Web/Flutter đều vẽ đúng hình vector theo số liệu thật và ẩn đáp án đang hỏi (`p₂ = ?`, `E°pin=?`) | TC-04 |
