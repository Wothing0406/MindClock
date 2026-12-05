# Đặc tả yêu cầu (Spec) — T141

| AC | Điều kiện (EARS) | Tiêu chí kiểm chứng |
| --- | --- | --- |
| **AC-01** | Khi người dùng mở màn hình Tạo phòng học (`_showStudyRoomSetupSheet`) trên màn hình nhỏ (`320–360dp`) | Container có padding ngang `>= 20dp`; mọi nhãn trái (`Chế độ phòng`, `Môn học`, `Thời lượng (25p / 45p / 60p)`, `Mục tiêu buổi học`) hiển thị trọn vẹn **không bị cắt chữ cái đầu**; có `maxLines` + `TextOverflow.ellipsis`. |
| **AC-02** | Trong form Tạo phòng học | Đã xóa hoàn toàn mục `"Chọn Item Đồng hồ đặt trên bàn"` gây trùng lặp; form chỉ giữ đúng 3 trường: (1) `[Chế độ phòng] + [Môn học]`, (2) `[Thời lượng (25p / 45p / 60p)]`, (3) `[Mục tiêu buổi học]`. |
| **AC-03** | Khi chiến đấu Boss (Flutter `CafeRpgBattleAndTeamPvpDialog`, `cafe_playable_canvas`, và Godot `live_boss_dock` / `quiz_modal`) | Tất cả nút đáp án A, B, C, D và nút gửi đáp án có chiều cao `>= 48dp` (`custom_minimum_size.y = 48` trong Godot, `minimumSize: Size.fromHeight(48)` trong Flutter) và khoảng cách giữa các nút `>= 10dp` (`spacing/runSpacing >= 10`). |
| **AC-04** | Về giao diện màu sắc & hiệu ứng Boss theo môn | Toàn bộ hộp thoại Tạo phòng và Đánh Boss sử dụng bảng màu gỗ ấm Cafe – Vàng đồng – Ngọc bích đồng bộ; mỗi môn học hiển thị sprite & vầng hào quang nguyên tố động (`AnimationController` trong Flutter / `AnimatedSprite2D` + `LiveBossRaidStage` aura runes trong Godot), không còn đứng đơ 1 hình cố định. |
