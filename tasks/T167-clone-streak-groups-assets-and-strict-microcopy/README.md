# T167 — Clone 1:1 Hệ Thống Giữ Chuỗi, Nhóm Học Tập, Thú Cưng Mầm Sáng & Asset Gốc Từ App Android Sang Web Kèm Chuẩn Hóa Microcopy 2–4 Từ

- **Trạng thái:** `done`
- **Mục tiêu:**
  1. **Clone 1:1 toàn bộ hệ thống Giữ Chuỗi cá nhân & Chuỗi nhóm (`MindClockStreakFlameBanner`, `CommitmentGroupScreen`, `FloatingMiniPetOverlay`, `MamPetView`) từ App Android sang Web:**
     - Kết nối trực tiếp bản Web với cụm endpoint chuẩn `/v1/commitment-groups/*` dùng chung với App Android (`GET /v1/commitment-groups/me`, `POST /v1/commitment-groups`, `POST /v1/commitment-group-join-requests`, `POST /v1/commitment-groups/{id}/join-requests/{reqId}/respond`, `POST /v1/commitment-groups/{id}/invites`, `POST /v1/commitment-group-invites/{id}/respond`, `DELETE /v1/commitment-groups/{id}/members/{uid}`, `POST /v1/commitment-groups/{id}/leave`, `DELETE /v1/commitment-groups/{id}`, `POST /v1/commitment-groups/{id}/primary`, `POST /v1/commitment-groups/{id}/busy-today`).
     - Hiển thị thẻ Ngọn lửa giữ chuỗi cá nhân (`StreakFlameBanner`: hiệu ứng lửa nhịp thở tôn trọng `prefers-reduced-motion`, danh hiệu bậc chuỗi `1/3/7/14/30` ngày, thanh tiến độ mốc kế tiếp, số Khiên bảo lưu và nút `Mua Khiên`).
     - Nút nổi Thú cưng Mầm Sáng **kéo thả tự do** trên màn hình Tab `Báo thức` (`FloatingMiniPetOverlay`), hiện cả khi chưa có nhóm (`Nhóm · Tạo / Vào`), bấm mở hộp xem nhanh thú cưng và thu gọn vào mép phải.
     - Màn Nhóm Giữ Chuỗi đầy đủ 1:1 với App Android: Màn trống có hình `MamPetView`, chuyển đổi tối đa `3` nhóm (`4` người/nhóm), tiến hóa thú cưng 4 giai đoạn (`Mầm non → Mầm khỏe → Mầm vươn → Mầm bền bỉ`), thanh tiến độ `Hôm nay X/Y người`, `Báo bận` hiện hạn mức tháng (`2` lượt/tháng: `Đi thi`, `Việc gia đình`, `Nghỉ ốm`), `Yêu cầu xin vào nhóm` có nút `Duyệt` / `Từ chối` cho trưởng nhóm, `Mời ra` thành viên, `Giải tán nhóm` (cho trưởng nhóm) / `Rời nhóm` (cho thành viên), chip giờ hẹn nhanh (`19:30, 20:00, 20:30, 21:00`), `Bật chuông nhóm`, `Làm đề nhóm`, `Bảng Cứu Bồ` và thẻ `Quy tắc chuỗi`.
  2. **Clone 1:1 Không gian Phòng Học Bạn Bè & AI 2D (`StudyCommunitySheet` / `MeetStudyRoomGrid`) + Lịch Tuần Nhập Tệp/Văn Bản & Asset Minh Họa Gốc:**
     - Sao chép trọn bộ asset gốc từ `app/assets/` sang `apps/ios-pwa/public/assets/` (`pet-mam/*.webp`, `avatars/avatar_*.png`, `companions/mindclock-ai/*.webp`, `cafe_v2/badges/*.png`, `game/ui/rank/badges/*.svg`).
     - Phòng học hỗ trợ lọc theo Môn, Khối (`Lớp 10/11/12`), `Còn chỗ`, ô tìm phòng, chọn sức chứa `2 / 4 / 6 / 8` bạn, lưới bàn học nền đêm ấm (`#1C2944`) kèm `MindClock AI` 2D chuyển động nhẹ có nhãn `AI`, chạm thẻ bạn học mở Hồ sơ công khai (`Kết bạn`, `Đồng ý`, `Chặn`), trưởng phòng có nút `Mời ra` / `Bật AI` / `Tắt AI` / `Xóa phòng`, và danh sách lời mời kết bạn đã gửi có nút `Thu hồi`.
     - Lịch tuần hỗ trợ dán nhiều dòng (`T2: 07:00 Toán, 19:30 Lý`) hoặc nhập tệp `.txt/.csv/.json` và chip giờ hẹn nhanh `14:00..21:00` trong `AlarmEditorModal`.
     - Trang Hồ sơ có thêm nút `Hồ sơ công khai` xem trước trang cá nhân của mình và hiển thị ảnh huy hiệu/hạng mùa thật.
  3. **Thực thi nghiêm ngặt Quy tắc UI, Copywriting & Engineering trên toàn bộ Web:**
     - `100%` tiếng Việt tự nhiên cho học sinh, `0` từ kỹ thuật/thư viện/trạng thái hệ thống nội bộ, `0` câu quảng cáo/viên thuốc giới thiệu thừa trên `AuthScreen`.
     - Mọi nhãn nút hành động dài tối đa **2–4 từ** trực diện, xóa bỏ toàn bộ dòng giải thích phụ (subtitle) dài dòng dưới tiêu đề các thẻ.
- **Nguồn yêu cầu:** Yêu cầu trực tiếp của người dùng ngày `2026-12-09` kèm bộ quy tắc `UI, Copywriting & Engineering Rules`.
- **Liên quan:** `T164`, `T165`, `T166`.
