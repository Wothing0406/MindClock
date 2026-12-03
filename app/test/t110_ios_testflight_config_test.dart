import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('T110 — Cấu hình iOS TestFlight & Pipeline Android APK', () {
    test('TC-01: Đồng bộ Bundle ID com.mindclock.app, ITSAppUsesNonExemptEncryption & ExportOptions', () {
      final String pbx =
          File('ios/Runner.xcodeproj/project.pbxproj').readAsStringSync();
      expect(pbx, contains('PRODUCT_BUNDLE_IDENTIFIER = com.mindclock.app;'));
      expect(pbx, isNot(contains('com.mindclock.mindclockApp;')));

      final String plist = File('ios/Runner/Info.plist').readAsStringSync();
      expect(plist, contains('<key>ITSAppUsesNonExemptEncryption</key>'));
      expect(plist, contains('<false/>'));

      final File exportOptions = File('ios/ExportOptions.plist');
      expect(exportOptions.existsSync(), isTrue);
      final String exportSrc = exportOptions.readAsStringSync();
      expect(exportSrc, contains('<string>app-store-connect</string>'));
      expect(exportSrc, contains('<key>com.mindclock.app</key>'));
    });

    test('TC-02: Tồn tại workflow iOS TestFlight & giữ nguyên Android APK Release', () {
      final File iosWf = File('../.github/workflows/ios-testflight.yml');
      final File androidWf = File('../.github/workflows/android-release-apk.yml');

      expect(iosWf.existsSync(), isTrue);
      expect(androidWf.existsSync(), isTrue);

      final String iosYaml = iosWf.readAsStringSync();
      expect(iosYaml, contains('macos-latest'));
      expect(iosYaml, contains('flutter build ipa --release'));
      expect(iosYaml, contains('xcrun altool --upload-app'));
      expect(iosYaml, contains('--no-codesign'));

      final String androidYaml = androidWf.readAsStringSync();
      expect(androidYaml, contains('flutter build apk --release'));
      expect(androidYaml, contains('mindclock-android.apk'));
    });
  });
}
