import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/data/debug/debug_fixture_cafe_npc_gateway.dart';
import 'package:mindclock_app/data/repositories/guest_workspace_repository.dart';
import 'package:mindclock_app/data/services/local_key_value_store.dart';
import 'package:mindclock_app/domain/models/cafe_npc_models.dart';
import 'package:mindclock_app/domain/services/alarm_scheduler_service.dart';
import 'package:mindclock_app/domain/services/cafe_npc_gateway.dart';
import 'package:mindclock_app/domain/services/cafe_realtime_dialogue_service.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';
import 'package:mindclock_app/ui/features/cafe/views/cafe_npc_dialogue_sheet.dart';
import 'package:mindclock_app/ui/features/cafe/views/cafe_quest_and_pact_sheet.dart';
import 'package:mindclock_app/ui/features/cafe/views/retro_typewriter_vietsub_box.dart';
import 'package:mindclock_app/ui/features/guest_shell/view_models/guest_workspace_view_model.dart';

class _DelayedDynamicNpcGateway
    implements CafeNpcGateway, CafeDynamicLineGateway {
  _DelayedDynamicNpcGateway({required this.pendingAsk});

  final Completer<CafeNpcAskResult> pendingAsk;
  int dynamicLineCalls = 0;

  @override
  Future<List<CafeNpcProfile>> listNpcs() async =>
      DebugFixtureCafeNpcGateway.catalog;

  @override
  Future<CafeNpcAskResult> askNpc({
    required String npcId,
    required String questionText,
    String? gradeLevel,
    List<CafeNpcTurn> recentTurns = const <CafeNpcTurn>[],
    String? imageBase64,
  }) =>
      pendingAsk.future;

  @override
  Future<Map<String, List<String>>> fetchDynamicLines({
    required String npcId,
    String? gradeLevel,
    String? subjectCode,
    List<String> scenarios = const <String>[],
  }) async {
    dynamicLineCalls++;
    return <String, List<String>>{
      'cafe_greeting': const <String>[
        'Chào em, nay ôn Toán 12 phần nào nhỉ?',
        'Mở đề ra nha, thầy soi bước 1 cùng em!',
      ],
      'deep60_pass': const <String>[
        'Vượt 60% mượt ghê! +15 Xu Cafe!',
        'Chuẩn bài luôn, quán cộng nóng +15 Xu!',
      ],
    };
  }
}

void main() {
  setUp(() {
    CafeRealtimeDialogueService.instance.clearCacheForTest();
  });

  group('T103 — Thoại AI realtime 0ms & Retro Typewriter Vietsub', () {
    testWidgets(
      'TC-01: RetroTypewriterVietsubBox gõ từng chữ, tap-to-reveal & Reduce Motion hiện ngay',
      (WidgetTester tester) async {
        const List<String> lines = <String>[
          'Chắc tay đấy! +15 Xu Cafe.',
          'Tờ đề qua ải sạch sẽ!',
        ];
        await tester.pumpWidget(
          MaterialApp(
            theme: MindClockTheme.buildThemeData(),
            home: const Scaffold(
              body: RetroTypewriterVietsubBox(
                speakerLabel: 'Minh Barista',
                lines: lines,
                charInterval: Duration(milliseconds: 25),
              ),
            ),
          ),
        );

        // Mới mount: mới hiện 1 ký tự kèm con trỏ gõ chữ `▌`, chưa hiện đủ câu cuối
        expect(find.text('C▌'), findsOneWidget);
        expect(find.textContaining('Tờ đề qua ải sạch sẽ!'), findsNothing);

        // Chạy qua 150ms -> xuất hiện thêm nhiều ký tự dần dần
        await tester.pump(const Duration(milliseconds: 150));
        expect(find.text('C▌'), findsNothing);
        expect(find.textContaining('Tờ đề qua ải sạch sẽ! ▼'), findsNothing);

        // Chạm khung thoại -> hiện ngay toàn bộ 2 dòng + dấu `▼`
        await tester.tap(find.byType(RetroTypewriterVietsubBox));
        await tester.pumpAndSettle();
        expect(find.text('Chắc tay đấy! +15 Xu Cafe.'), findsOneWidget);
        expect(find.text('Tờ đề qua ải sạch sẽ!'), findsOneWidget);
        expect(find.text('▼'), findsOneWidget);

        // Reduce Motion bật -> hiện 100% lập tức ở frame đầu tiên
        await tester.pumpWidget(
          MaterialApp(
            theme: MindClockTheme.buildThemeData(),
            home: const Scaffold(
              body: RetroTypewriterVietsubBox(
                speakerLabel: 'Minh Barista',
                lines: lines,
                reduceMotion: true,
              ),
            ),
          ),
        );
        expect(find.text('Chắc tay đấy! +15 Xu Cafe.'), findsOneWidget);
        expect(find.text('Tờ đề qua ải sạch sẽ!'), findsOneWidget);
        expect(find.text('▼'), findsOneWidget);
      },
    );

    test(
      'TC-03: CafeRealtimeDialogueService prewarm + xoay vòng không lặp câu liền kề & 0ms pending',
      () async {
        final CafeRealtimeDialogueService svc =
            CafeRealtimeDialogueService.instance;
        final _DelayedDynamicNpcGateway gw = _DelayedDynamicNpcGateway(
          pendingAsk: Completer<CafeNpcAskResult>(),
        );

        // Layer A: 0ms thinking line đúng vai & <= 44 ký tự/dòng
        final CafeNpcProfile thayKien =
            DebugFixtureCafeNpcGateway.findById('thay-kien-toan');
        final List<String> pending = svc.buildInstantPendingLine(
          npc: thayKien,
          hasImage: false,
        );
        expect(pending, isNotEmpty);
        expect(pending.length, lessThanOrEqualTo(2));
        for (final String line in pending) {
          expect(line.length, lessThanOrEqualTo(44));
        }
        expect(pending.join(' ').toLowerCase(), contains('thầy'));

        // Layer B: pre-warm từ CafeDynamicLineGateway & xoay vòng 2 lượt liên tiếp khác nhau
        await svc.prewarmScenarios(
          gateway: gw,
          npcId: 'thay-kien-toan',
          gradeLevel: 'Lớp 12',
          subjectCode: 'TOAN',
        );
        expect(gw.dynamicLineCalls, 1);

        // Gọi lần 2 cùng key -> dùng cache, không spam API
        await svc.prewarmScenarios(
          gateway: gw,
          npcId: 'thay-kien-toan',
          gradeLevel: 'Lớp 12',
          subjectCode: 'TOAN',
        );
        expect(gw.dynamicLineCalls, 1);

        final String line1 = svc
            .nextDynamicLines(
              npcId: 'thay-kien-toan',
              scenario: 'cafe_greeting',
              subjectCode: 'TOAN',
              gradeLevel: 'Lớp 12',
            )
            .join(' ');
        final String line2 = svc
            .nextDynamicLines(
              npcId: 'thay-kien-toan',
              scenario: 'cafe_greeting',
              subjectCode: 'TOAN',
              gradeLevel: 'Lớp 12',
            )
            .join(' ');
        expect(line1, isNot(equals(line2)));
        expect(line1, contains('Toán 12'));
      },
    );

    testWidgets(
      'TC-04: CafeNpcDialogueDialog hiện 0ms pending line khi AI đang trả lời rồi thay bằng kết quả thật',
      (WidgetTester tester) async {
        final Completer<CafeNpcAskResult> completer =
            Completer<CafeNpcAskResult>();
        final _DelayedDynamicNpcGateway gw =
            _DelayedDynamicNpcGateway(pendingAsk: completer);
        final CafeNpcProfile linh =
            DebugFixtureCafeNpcGateway.findById('linh-ban-hoc');

        await tester.pumpWidget(
          MaterialApp(
            theme: MindClockTheme.buildThemeData(),
            home: Scaffold(
              body: CafeNpcDialogueDialog(
                npc: linh,
                gateway: gw,
                gradeLevel: 'Lớp 11',
                isAuthenticated: true,
                reduceMotion: true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Gửi câu hỏi khi AI server đang bận (Completer chưa xong)
        await tester.enterText(
          find.byKey(const ValueKey<String>('cafe-npc-question-input')),
          'Giúp tớ nhớ nhanh công thức đạo hàm lượng giác với!',
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('cafe-npc-send-button')),
        );
        await tester.pump();

        // Ngay lập tức thấy thoại suy nghĩ chuẩn vai Linh ('tớ – cậu') ở box Vietsub
        expect(
          find.descendant(
            of: find.byKey(const ValueKey<String>('cafe-npc-vietsub-box')),
            matching: find.textContaining('vở nháp'),
          ),
          findsOneWidget,
        );

        // Khi Gemini server trả kết quả -> thay mượt bằng lời khuyên thật
        completer.complete(
          const CafeNpcAskResult(
            npcId: 'linh-ban-hoc',
            npcName: 'Linh Bạn Học',
            replyTextVi: 'Nhớ sin đạo hàm ra cos, cos ra -sin trước nha cậu!',
            vietsubLines: <String>[
              'Nhớ sin đạo hàm ra cos,',
              'còn cos ra -sin trước nha cậu!',
            ],
            followUpHintVi: 'Thử viết lại bảng 4 hàm lượng giác xem sao.',
            expression: 'happy',
            gesture: 'nod',
            modelVersion: 'gemini-2.5-flash-lite',
            isFallback: false,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find.byKey(const ValueKey<String>('cafe-npc-vietsub-box')),
            matching: find.textContaining('sin đạo hàm ra cos'),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'TC-04b: CafeQuestAndPactPanel tích hợp RetroTypewriterVietsubBox & prewarm NPC thoại',
      (WidgetTester tester) async {
        final InMemoryKeyValueStore store = InMemoryKeyValueStore();
        final GuestWorkspaceRepository repo =
            GuestWorkspaceRepository(store: store);
        final GuestWorkspaceViewModel vm = GuestWorkspaceViewModel(
          repository: repo,
          alarmScheduler: const UnboundAlarmSchedulerService(),
          nowProvider: () => DateTime(2026, 12, 3, 8, 0),
        );
        await vm.initialize();
        final _DelayedDynamicNpcGateway gw = _DelayedDynamicNpcGateway(
          pendingAsk: Completer<CafeNpcAskResult>(),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: MindClockTheme.buildThemeData(),
            home: Scaffold(
              body: SingleChildScrollView(
                child: CafeQuestAndPactPanel(
                  viewModel: vm,
                  cafeNpcGateway: gw,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('cafe-pixel-dialogue-box')),
          findsOneWidget,
        );
        expect(find.byType(RetroTypewriterVietsubBox), findsOneWidget);
        expect(gw.dynamicLineCalls, greaterThanOrEqualTo(1));
      },
    );
  });
}
