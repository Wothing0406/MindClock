import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindclock_app/app.dart';
import 'package:mindclock_app/ui/core/theme/mindclock_theme.dart';

void main() {
  test('resolveApiBaseUriFor dung HTTPS domain production cho release', () {
    final Uri? iosRelease = resolveApiBaseUriFor(
      envBaseUrl: '',
      isRelease: true,
      isWeb: false,
      platform: TargetPlatform.iOS,
    );
    final Uri? androidRelease = resolveApiBaseUriFor(
      envBaseUrl: '',
      isRelease: true,
      isWeb: false,
      platform: TargetPlatform.android,
    );
    expect(iosRelease?.toString(), 'https://api.ieltsoasis.site');
    expect(androidRelease?.toString(), 'https://api.ieltsoasis.site');

    final Uri? iosDebug = resolveApiBaseUriFor(
      envBaseUrl: '',
      isRelease: false,
      isWeb: false,
      platform: TargetPlatform.iOS,
    );
    final Uri? androidDebug = resolveApiBaseUriFor(
      envBaseUrl: '',
      isRelease: false,
      isWeb: false,
      platform: TargetPlatform.android,
    );
    expect(iosDebug?.toString(), 'http://127.0.0.1:8000');
    expect(androidDebug?.toString(), 'http://10.0.2.2:8000');
  });

  test('MindClockTheme dark & nightError giu tuong phan cao va chipTheme >=44pt', () {
    final lightTheme = MindClockTheme.buildThemeData();
    final darkTheme = MindClockTheme.buildDarkThemeData();
    expect(lightTheme.extension<MindClockTheme>()!.nightError,
        const Color(0xFFFF7A88));
    expect(darkTheme.brightness, Brightness.dark);
    expect(darkTheme.extension<MindClockTheme>()!.paper,
        const Color(0xFF101A30));
    expect(lightTheme.chipTheme.padding,
        const EdgeInsets.symmetric(horizontal: 12, vertical: 9));
  });
}
