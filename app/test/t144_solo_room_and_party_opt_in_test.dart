import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/debug/debug_fixture_cafe_npc_gateway.dart';
import 'package:mindclock_app/domain/models/guest_workspace.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/features/cafe/views/cafe_in_game_overlays.dart';
import 'package:mindclock_app/ui/features/cafe/views/cafe_playable_canvas.dart';

void main() {
  testWidgets(
    'T144: Phòng Tổ Đội mặc định Solo 1 (0 bot tự chèn) và Phòng Solo chỉ hiện đúng 1 NPC theo môn đã chọn',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // 1. Sảnh Tổ Đội Săn Boss mở mặc định ở Solo (1), không tự ghép Gia Huy / Linh / Khôi
      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: const Scaffold(
            body: CafeRpgBattleAndTeamPvpDialog(
              initialSubjectCode: 'TOAN',
              bossLevel: 1,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('raid-member-card-0')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('raid-member-card-1')), findsNothing);
      expect(find.textContaining('Gia Huy'), findsNothing);

      // Chuyển sang Tổ đội 2 người -> hiện ô chờ bạn bè, vẫn không tự chèn AI khi chưa bật
      await tester.tap(find.byKey(const ValueKey<String>('raid-party-size-2')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('raid-member-card-1')), findsOneWidget);
      expect(find.textContaining('CHỜ BẠN'), findsOneWidget);
      expect(find.textContaining('Gia Huy'), findsNothing);

      // Bấm + Ghép AI Đồng hành -> mới thêm Gia Huy [AI]
      await tester.tap(find.byKey(const ValueKey<String>('raid-ai-allies-toggle')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Gia Huy [AI]'), findsOneWidget);

      // 2. Vào Phòng Solo môn Hóa học -> chỉ hiện đúng 1 NPC Cố vấn Hóa học (không hiện lẫn Toán/Văn/Sinh)
      await tester.pumpWidget(
        MaterialApp(
          theme: MindClockTheme.buildThemeData(),
          home: const Scaffold(
            body: SingleChildScrollView(
              child: CafePlayableStageCard(
                cafeSettings: CafeGraphicsSettings(reduceMotion: true),
                npcGateway: DebugFixtureCafeNpcGateway(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey<String>('cafe-map-tab-solo-study-room')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('cafe-room-subject-HOA_HOC')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('cafe-room-setup-start')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('cafe-npc-sprite-chi-trang-hoa')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('cafe-npc-sprite-thay-kien-toan')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('cafe-npc-sprite-linh-ban-hoc')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('cafe-npc-sprite-ong-hoa-ngu-van')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('cafe-npc-sprite-anh-nam-sinh')),
        findsNothing,
      );
    },
  );
}
