import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const String kMindClockVersionName = '0.2.0';
const int kMindClockBuildNumber = 2;
const String kDefaultApkDownloadUrl =
    'https://mindclock.online/download/mindclock-android.apk';

class AppUpdateStatus {
  const AppUpdateStatus({
    required this.hasUpdate,
    required this.isRequired,
    required this.latestVersionName,
    required this.latestBuildNumber,
    required this.apkDownloadUrl,
    required this.releaseNotesVi,
  });

  final bool hasUpdate;
  final bool isRequired;
  final String latestVersionName;
  final int latestBuildNumber;
  final String apkDownloadUrl;
  final String releaseNotesVi;
}

class AppUpdateService {
  AppUpdateService({
    HttpClient Function()? httpClientFactory,
  }) : _httpClientFactory = httpClientFactory ?? HttpClient.new;

  final HttpClient Function() _httpClientFactory;
  static const MethodChannel _appLinksChannel =
      MethodChannel('com.mindclock.app/app_links');

  Future<AppUpdateStatus?> checkForUpdate({
    required Uri baseUri,
    Duration timeout = const Duration(seconds: 6),
  }) async {
    final HttpClient client = _httpClientFactory();
    client.connectionTimeout = timeout;
    try {
      final String cleanPath = baseUri.path.endsWith('/')
          ? baseUri.path.substring(0, baseUri.path.length - 1)
          : baseUri.path;
      final Uri endpoint = baseUri.replace(path: '$cleanPath/v1/app-version');
      final HttpClientRequest req = await client.getUrl(endpoint).timeout(timeout);
      req.headers.set('Accept', 'application/json');
      final HttpClientResponse res = await req.close().timeout(timeout);
      if (res.statusCode < 200 || res.statusCode >= 300) {
        return null;
      }
      final String raw = await utf8.decodeStream(res).timeout(timeout);
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return null;
      }
      final Map<String, dynamic> body = decoded['data'] is Map<String, dynamic>
          ? decoded['data'] as Map<String, dynamic>
          : decoded;
      final int latestCode = (body['androidVersionCode'] as num?)?.toInt() ??
          kMindClockBuildNumber;
      final int minCode =
          (body['minAndroidVersionCode'] as num?)?.toInt() ?? 1;
      final String latestName =
          (body['androidVersionName'] as String? ?? kMindClockVersionName)
              .trim();
      final String apkUrl =
          (body['apkDownloadUrl'] as String? ?? kDefaultApkDownloadUrl).trim();
      final String notes = (body['releaseNotesVi'] as String? ?? '').trim();
      return AppUpdateStatus(
        hasUpdate: latestCode > kMindClockBuildNumber,
        isRequired: kMindClockBuildNumber < minCode,
        latestVersionName: latestName,
        latestBuildNumber: latestCode,
        apkDownloadUrl: apkUrl.isNotEmpty ? apkUrl : kDefaultApkDownloadUrl,
        releaseNotesVi: notes,
      );
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  static Future<bool> openApkUpdateUrl([
    String url = kDefaultApkDownloadUrl,
  ]) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return false;
    }
    try {
      final bool? launched = await _appLinksChannel.invokeMethod<bool>(
        'openExternalUrl',
        <String, String>{'url': url},
      );
      return launched == true;
    } catch (_) {
      return false;
    }
  }
}
