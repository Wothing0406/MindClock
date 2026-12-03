import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/app.dart';
import 'package:mindclock_app/data/services/method_channel_study_focus_bridge.dart';
import 'package:mindclock_app/domain/services/alarm_scheduler_service.dart';

void main() {
  group('T109 — iOS Platform Wiring, Swift Bridges & Ranh giới', () {
    test('TC-01: app.dart bật MethodChannel cho cả TargetPlatform.iOS & giữ localhost cho Simulator', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      expect(
        createDefaultAlarmSchedulerService(),
        isA<AndroidMethodChannelAlarmSchedulerService>(),
      );
      expect(
        createDefaultStudyFocusBridge(),
        isA<MethodChannelStudyFocusBridge>(),
      );
      expect(
        resolveDefaultApiBaseUri().toString(),
        'http://127.0.0.1:8000',
      );
    });

    test('TC-02: Cấu trúc app/ios/Runner chứa đủ 4 MethodChannel Swift & quyền Info.plist', () {
      final File appDelegate = File('ios/Runner/AppDelegate.swift');
      final File alarmSwift = File('ios/Runner/MindClockAlarmSchedulerIos.swift');
      final File bridgesSwift = File('ios/Runner/MindClockPlatformBridgesIos.swift');
      final File infoPlist = File('ios/Runner/Info.plist');
      final File pbxproj = File('ios/Runner.xcodeproj/project.pbxproj');

      expect(appDelegate.existsSync(), isTrue);
      expect(alarmSwift.existsSync(), isTrue);
      expect(bridgesSwift.existsSync(), isTrue);
      expect(infoPlist.existsSync(), isTrue);
      expect(pbxproj.existsSync(), isTrue);

      final String appDelSrc = appDelegate.readAsStringSync();
      expect(appDelSrc, contains('mindclock/study_speech'));
      expect(appDelSrc, contains('mindclock/study_focus'));
      expect(appDelSrc, contains('mindclock/media_picker'));

      final String alarmSrc = alarmSwift.readAsStringSync();
      expect(alarmSrc, contains('mindclock/alarm_scheduler'));
      expect(alarmSrc, contains('"supportsFullScreenIntent": false'));
      expect(alarmSrc, contains('UNUserNotificationCenter'));

      final String plistSrc = infoPlist.readAsStringSync();
      expect(plistSrc, contains('NSPhotoLibraryUsageDescription'));
      expect(plistSrc, contains('NSMicrophoneUsageDescription'));
      expect(plistSrc, contains('UIBackgroundModes'));

      final String pbxSrc = pbxproj.readAsStringSync();
      expect(pbxSrc, contains('MindClockAlarmSchedulerIos.swift in Sources'));
      expect(pbxSrc, contains('MindClockPlatformBridgesIos.swift in Sources'));
    });
  });
}
