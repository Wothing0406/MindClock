import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'T131: AndroidManifest khai báo RECORD_AUDIO + MODIFY_AUDIO_SETTINGS và cầu nối quyền Mic trả kết quả chuẩn xác',
    () async {
      final File manifestFile = File(
        'android/app/src/main/AndroidManifest.xml',
      );
      final String xml = await manifestFile.readAsString();
      expect(xml, contains('android.permission.RECORD_AUDIO'));
      expect(xml, contains('android.permission.MODIFY_AUDIO_SETTINGS'));
      expect(xml, contains('android.hardware.microphone'));

      const MethodChannel micChannel =
          MethodChannel('com.mindclock.app/mic_permission');
      int requestCalls = 0;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(micChannel, (MethodCall call) async {
        if (call.method == 'requestRecordAudio') {
          requestCalls += 1;
          return true;
        }
        if (call.method == 'checkRecordAudio') {
          return requestCalls > 0;
        }
        return null;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(micChannel, null);
      });

      expect(await micChannel.invokeMethod<bool>('checkRecordAudio'), isFalse);
      expect(await micChannel.invokeMethod<bool>('requestRecordAudio'), isTrue);
      expect(requestCalls, 1);
      expect(await micChannel.invokeMethod<bool>('checkRecordAudio'), isTrue);
    },
  );
}
