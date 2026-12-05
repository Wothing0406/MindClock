import 'package:flutter/material.dart';

/// Bảng màu thống nhất cho Game Cafe Học Tập MindClock (`T143`),
/// ánh xạ trực tiếp từ `MindClockTheme` ("Bình minh trên trang vở" - `docs/01-product/03-he-thiet-ke.md`):
/// - Lớp khung / thanh HUD / sân đấu 2D dùng Midnight Study Indigo (`#101A30` / `#1C2944`).
/// - Lớp đọc đề / form thiết lập / phương án A-B-C-D dùng Notebook Paper (`#F7F7F2` / `#FFFFFF` + mực `#1B2741`) dịu mắt.
/// - Màu chức năng đồng bộ Study Teal (`#126F73`), Sunrise Gold (`#F4B95F`) và Coral (`#B23A48`).
class CafeStudyPalette {
  const CafeStudyPalette._();

  // Lớp khung & sân đấu 2D (Midnight Study Indigo)
  static const Color backdropNight = Color(0xFF101A30);
  static const Color hudSurface = Color(0xFF1C2944);
  static const Color hudSurfaceElevated = Color(0xFF243456);
  static const Color hudSurfaceTranslucent = Color(0xEC101A30);
  static const Color hudText = Color(0xFFF7FAFF);
  static const Color hudTextMuted = Color(0xFFB4C0D8);
  static const Color hudOnAccent = Color(0xFF101A30);
  static const Color hudBorderSubtle = Color(0xFF3A4E76);
  static const Color hudBorderWarm = Color(0xFFE8B86D);

  // Lớp đọc đề & form học tập (Notebook Paper)
  static const Color studyPaper = Color(0xFFF7F7F2);
  static const Color studyCard = Color(0xFFFFFFFF);
  static const Color studyInk = Color(0xFF1B2741);
  static const Color studyInkMuted = Color(0xFF526078);
  static const Color studyOutline = Color(0xFFD7DFE5);

  // Màu hành động & phản hồi học tập
  static const Color studyTeal = Color(0xFF126F73);
  static const Color studyTealBright = Color(0xFF1FA6A0);
  static const Color studyTealSoft = Color(0xFFE7F2EF);
  static const Color sunriseGold = Color(0xFFF4B95F);
  static const Color sunriseSoft = Color(0xFFFCE6BC);
  static const Color alertCoral = Color(0xFFB23A48);
  static const Color alertCoralSoft = Color(0xFFFFE9EC);
}
