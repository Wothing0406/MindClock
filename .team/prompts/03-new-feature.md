# Prompt 03 — Tạo tính năng mới chuẩn Vertical Slice (`mode: "FEATURE"`)

Dùng khi thêm một tính năng hoặc cơ chế học/game mới theo luồng `IDEA_UX -> BUILDER -> QA_EYES`.

```text
Áp dụng quy chuẩn MindClock trong `AGENTS.md`, `.team/memory/lessons-global.md`, `.team/memory/lessons-recent.md`, `.team/rules/01..05` và `.team/skills/skill-new-feature-slice.md`.

Chế độ: `FEATURE` (Vertical Slice end-to-end: DB -> API -> UI/Client -> Kiểm chứng thật).
Tính năng cần làm: [MÔ TẢ TÍNH NĂNG MỚI, NGƯỜI DÙNG MỤC TIÊU, PHẠM VI NỀN TẢNG].

Thực hiện đủ 6 bước (không bỏ bước):
1. Chốt bài toán & ranh giới (`IDEA_UX`):
   - Giải quyết pain point nào của học sinh THPT 10–12?
   - Đụng nhân vật nào trong Khôi / Linh / Minh / Bảo (theo `.team/skills/skill-npc-arbiter.md`)?
   - Có thực sự cần ảnh không (`needs_image: false` mặc định)?
   - Nếu liên quan môn học, tách rõ `CONG_NGHE_CN` và `CONG_NGHE_NN`.
2. Thiết kế contract & task record trước khi code:
   - Tạo `tasks/TNNN-ten-ngan/{README,spec,plan,tests,worklog,handoff}.md` từ `tasks/_template/` (`**Trạng thái:** \`in_progress\``).
   - Chốt schema DB/migration, Pydantic schema, endpoint FastAPI, 4 trạng thái UI (`loading/empty/error/success`), microcopy tiếng Việt (nút `<= 4` từ, 0 nhãn kỹ thuật) và bảng `AC <-> TC`.
3. Phân tích case biên:
   - Mất mạng, bấm đúp/idempotency, chưa đăng nhập/`401` refresh 1 lần, phân quyền A/B, chuyển khối/năm học, AI lỗi/hết quota, ảnh lỗi `onError`, xung đột thoại NPC cùng giây.
4. Dựng Backend (DB -> Service -> API -> Test) trước:
   - Không tạo UI giả chờ API; validate chặt ở rìa hệ thống; bọc transaction cho thao tác phụ thuộc.
   - Viết và chạy pytest/contract tests thực tế cho đường chính + đường lỗi/edge case.
5. Nối Client (Web `apps/ios-pwa`, Flutter `app/`, hoặc Godot `game_godot/` theo đúng phạm vi yêu cầu):
   - Vùng bấm `>= 36x36px` (khuyến nghị `44x44px` trên mobile), không tràn ngang `390x844`/`1280x800`, có micro-interactions nhẹ nhàng (tôn trọng `Reduce Motion`).
6. Kiểm chứng bằng mắt (`Evidence Gate`):
   - Chụp ảnh desktop `1280x800` + mobile `390x844` vào `.team/screenshots/`, chạy script verify liên quan, `python scripts/check_docs_links.py` và `python scripts/check_task_records.py`.
   - Ghi bằng chứng vào `DONE.md`, cập nhật `tasks/TNNN-.../handoff.md` và `.team/memory/lessons-recent.md`.
   - Giao `QA_EYES` xác nhận trước khi đặt `status: "completed"`.
```
