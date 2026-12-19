import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/study_ai_models.dart';
import '../services/local_id_generator.dart';
import '../services/personal_api_client.dart';

class RemoteAiQuotaBackupService {
  const RemoteAiQuotaBackupService({required PersonalApiClient apiClient})
      : _apiClient = apiClient;

  static const String localBackupsKey = 'mc_ai_work_backups_v1';
  static const int maxLocalBackups = 10;

  final PersonalApiClient _apiClient;

  Future<AiQuotaStatus> fetchQuotaStatus() async {
    final Map<String, dynamic> json =
        await _apiClient.getJson('/ai/quota-status');
    final AiQuotaStatus status = AiQuotaStatus.fromJson(json);
    await mergeServerBackupsLocally(status.activeBackups);
    return status;
  }

  Future<AiWorkBackupItem> saveWorkBackup({
    required String clientBackupId,
    required String taskType,
    required String subjectCode,
    required String titleVi,
    required Map<String, dynamic> payload,
    String status = 'saved',
    String reason = 'near_limit',
  }) async {
    final Map<String, dynamic> sanitized = _stripRawBinaryFields(payload);
    final AiWorkBackupItem localFallback = AiWorkBackupItem(
      id: 'local_$clientBackupId',
      clientBackupId: clientBackupId,
      taskType: taskType,
      subjectCode: subjectCode,
      titleVi: titleVi,
      payload: sanitized,
      status: status,
      reason: reason,
      updatedAtIso: DateTime.now().toUtc().toIso8601String(),
    );
    await saveLocalBackup(localFallback);
    try {
      final Map<String, dynamic> json = await _apiClient.postJson(
        '/ai/backups',
        idempotencyKey: clientBackupId,
        body: <String, dynamic>{
          'clientBackupId': clientBackupId,
          'taskType': taskType,
          'subjectCode': subjectCode,
          'titleVi': titleVi,
          'payload': sanitized,
          'status': status,
          'reason': reason,
        },
      );
      final Object? rawBackup = json['backup'];
      if (rawBackup is Map) {
        final AiWorkBackupItem saved =
            AiWorkBackupItem.fromJson(Map<String, dynamic>.from(rawBackup));
        await saveLocalBackup(saved);
        return saved;
      }
      return localFallback;
    } catch (_) {
      // Mạng lỗi hoặc server tạm nghỉ -> vẫn giữ nguyên bản lưu an toàn trên máy
      return localFallback;
    }
  }

  Future<AiBackupResumeResult> resumeBackup(String backupId) async {
    final Map<String, dynamic> json = await _apiClient.postJson(
      '/ai/backups/${Uri.encodeComponent(backupId)}/resume',
      idempotencyKey: LocalIdGenerator.nextUuidV4(),
      body: const <String, dynamic>{},
    );
    final AiBackupResumeResult res = AiBackupResumeResult.fromJson(json);
    if (res.resumed) {
      await removeLocalBackup(backupId);
    } else if (res.backup != null) {
      await saveLocalBackup(res.backup!);
    }
    return res;
  }

  Future<void> deleteBackup(String backupId) async {
    await removeLocalBackup(backupId);
    if (backupId.startsWith('local_')) return;
    await _apiClient.deleteJson('/ai/backups/${Uri.encodeComponent(backupId)}');
  }

  Future<List<AiWorkBackupItem>> loadLocalBackups() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? raw = prefs.getString(localBackupsKey);
    if (raw == null || raw.trim().isEmpty) return const <AiWorkBackupItem>[];
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! List) return const <AiWorkBackupItem>[];
      return decoded
          .whereType<Map>()
          .map((Map<dynamic, dynamic> e) =>
              AiWorkBackupItem.fromJson(Map<String, dynamic>.from(e)))
          .where((AiWorkBackupItem item) => item.status != 'resumed')
          .toList(growable: false);
    } catch (_) {
      return const <AiWorkBackupItem>[];
    }
  }

  Future<void> saveLocalBackup(AiWorkBackupItem entry) async {
    final List<AiWorkBackupItem> existing = await loadLocalBackups();
    final List<AiWorkBackupItem> filtered = existing
        .where((AiWorkBackupItem x) =>
            x.id != entry.id && x.clientBackupId != entry.clientBackupId)
        .toList();
    final List<AiWorkBackupItem> next = <AiWorkBackupItem>[entry, ...filtered]
        .take(maxLocalBackups)
        .toList(growable: false);
    await _persistLocal(next);
  }

  Future<void> removeLocalBackup(String idOrClientId) async {
    final List<AiWorkBackupItem> existing = await loadLocalBackups();
    final List<AiWorkBackupItem> next = existing
        .where((AiWorkBackupItem x) =>
            x.id != idOrClientId && x.clientBackupId != idOrClientId)
        .toList(growable: false);
    await _persistLocal(next);
  }

  Future<void> mergeServerBackupsLocally(
      List<AiWorkBackupItem> serverBackups) async {
    final List<AiWorkBackupItem> local = await loadLocalBackups();
    final Map<String, AiWorkBackupItem> byClient = <String, AiWorkBackupItem>{};
    for (final AiWorkBackupItem item in local) {
      if (item.status == 'saved' || item.status == 'pending_resume') {
        byClient[item.clientBackupId] = item;
      }
    }
    for (final AiWorkBackupItem item in serverBackups) {
      if (item.status == 'saved' || item.status == 'pending_resume') {
        byClient[item.clientBackupId] = item;
      } else {
        byClient.remove(item.clientBackupId);
      }
    }
    final List<AiWorkBackupItem> merged = byClient.values.toList()
      ..sort((AiWorkBackupItem a, AiWorkBackupItem b) =>
          (b.updatedAtIso ?? '').compareTo(a.updatedAtIso ?? ''));
    await _persistLocal(merged.take(maxLocalBackups).toList(growable: false));
  }

  Future<void> _persistLocal(List<AiWorkBackupItem> items) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String encoded = jsonEncode(
      items.map((AiWorkBackupItem e) => e.toJson()).toList(growable: false),
    );
    await prefs.setString(localBackupsKey, encoded);
  }

  static Map<String, dynamic> _stripRawBinaryFields(Map<String, dynamic> src) {
    const Set<String> blocked = <String>{
      'imageBase64',
      'image_base64',
      'handwrittenImageBase64',
      'audioBase64',
      'audioWavBase64',
    };
    final Map<String, dynamic> out = <String, dynamic>{};
    src.forEach((String k, dynamic v) {
      if (blocked.contains(k)) {
        out['${k}Omitted'] = v != null && v.toString().isNotEmpty;
      } else if (v is Map<String, dynamic>) {
        out[k] = _stripRawBinaryFields(v);
      } else {
        out[k] = v;
      }
    });
    return out;
  }
}
