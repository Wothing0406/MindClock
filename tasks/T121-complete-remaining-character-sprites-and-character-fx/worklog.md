# Worklog T121

- **2026-12-04:**
  - Chạy `forge_doctor.py --host-tools image_gen` theo `/generate2dsprite`, xác định 8 nhân vật placeholder 1-frame và thiếu toàn bộ thư mục `app/assets/cafe_v2/fx/`.
  - Sinh 8 sheet nhân vật 4×4 (`ms-vy-anh`, `chi-trang-hoa`, `anh-nam-sinh`, `bac-minh-su`, `co-ha-dia`, `coach-an-dgnl`, `khoi-chuyen-sinh`, `bao-thach-thuc`) + 3 sheet VFX 4×2 nền đen qua `image-generator`.
  - Viết `scripts/slice_t121_sprites_and_fx.py`: xử lý lọc bleed theo centroid từng ô lưới 4×4, căn chân `112x112` khớp `thay-kien-toan` (`y=104`), và un-premultiplied luminance-alpha trên nền đen `#000000` để tách sắc nét 24 hiệu ứng phát sáng; kiểm tra preview `t121_preview.png`.
  - Nối toàn bộ animation (`idle/walk/sit/cast/cheer`) + `playFxBurst` vào Web (`portal.js`), khai báo `assets/cafe_v2/fx/*/` trong `app/pubspec.yaml`, mở rộng `mentorForSubject`, rebuild Docker `api` và kiểm chứng đủ `pytest`, `flutter test` (`45/45`), live `66 URLs`.
