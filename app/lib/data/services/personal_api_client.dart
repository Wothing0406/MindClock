import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../domain/models/auth_session.dart';
import '../../domain/models/personal_flow_models.dart';
import '../../domain/services/auth_session_gateway.dart';
import '../../domain/services/camera_capture_gateway.dart';

class PersonalApiClient {
  PersonalApiClient({
    required this.baseUri,
    required AuthSessionGateway authGateway,
    HttpClient Function()? httpClientFactory,
    this.requestTimeout = const Duration(seconds: 15),
  })  : _authGateway = authGateway,
        _httpClientFactory = httpClientFactory ?? HttpClient.new;

  final Uri? baseUri;
  final AuthSessionGateway _authGateway;
  final HttpClient Function() _httpClientFactory;
  final Duration requestTimeout;

  static const String selfHostUrlPrefsKey = 'mindclock.selfhost_api_base_url';
  static const String compiledDefaultApiBaseUrl = String.fromEnvironment(
    'MINDCLOCK_API_BASE_URL',
    defaultValue: 'https://mindclock.online',
  );
  static Uri? _runtimeOverrideBaseUri;

  static Uri? get runtimeOverrideBaseUri => _runtimeOverrideBaseUri;

  static String? get runtimeOverrideUrlString =>
      _runtimeOverrideBaseUri?.toString();

  static String get effectiveBaseUrlString {
    final String? override = runtimeOverrideUrlString;
    if (override != null && override.trim().isNotEmpty) {
      return override.trim();
    }
    return compiledDefaultApiBaseUrl.trim().isNotEmpty
        ? compiledDefaultApiBaseUrl.trim()
        : 'https://mindclock.online';
  }

  static bool isRetiredApiHost(String? rawUrl) {
    final String clean = (rawUrl ?? '').trim().toLowerCase();
    if (clean.isEmpty) return false;
    final Uri? parsed = Uri.tryParse(clean);
    final String host = parsed?.host.toLowerCase() ?? clean;
    return host.contains('ieltsoasis.site');
  }

  static bool setRuntimeOverrideUrl(String? rawUrl) {
    final String clean = (rawUrl ?? '').trim();
    if (clean.isEmpty) {
      _runtimeOverrideBaseUri = null;
      return true;
    }
    if (isRetiredApiHost(clean)) {
      _runtimeOverrideBaseUri = null;
      return false;
    }
    final Uri? parsed = Uri.tryParse(clean);
    if (parsed == null ||
        !(parsed.scheme == 'http' || parsed.scheme == 'https') ||
        parsed.host.isEmpty) {
      return false;
    }
    String normalized = parsed.toString();
    if (normalized.endsWith('/')) {
      normalized = normalized.substring(0, normalized.length - 1);
    }
    if (normalized.endsWith('/v1')) {
      normalized = normalized.substring(0, normalized.length - 3);
    }
    _runtimeOverrideBaseUri = Uri.parse(normalized);
    return true;
  }

  Uri? get effectiveBaseUri => _runtimeOverrideBaseUri ?? baseUri;

  Uri _resolvePath(String relativePath,
      [Map<String, String>? queryParameters]) {
    final Uri? base = effectiveBaseUri;
    if (base == null || base.host.isEmpty) {
      throw const PersonalApiException(
        code: 'BACKEND_NOT_CONFIGURED',
        messageVi:
            'Chưa kết nối được máy chủ lúc này. Bạn vẫn dùng được báo thức offline bình thường nhé.',
        isNetworkError: true,
      );
    }
    final String normalizedBase = base.path.endsWith('/')
        ? base.path.substring(0, base.path.length - 1)
        : base.path;
    final String cleanRel =
        relativePath.startsWith('/') ? relativePath : '/$relativePath';
    return base.replace(
      path: '$normalizedBase/v1$cleanRel',
      queryParameters: (queryParameters == null || queryParameters.isEmpty)
          ? null
          : queryParameters,
    );
  }

  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String>? queryParameters,
  }) {
    return _executeWithSingleAuthRefresh<Map<String, dynamic>>(
      method: 'GET',
      path: path,
      queryParameters: queryParameters,
      sender: (String token) => _sendJson(
        method: 'GET',
        uri: _resolvePath(path, queryParameters),
        token: token,
      ),
    );
  }

  Future<Map<String, dynamic>> postJson(
    String path, {
    required Map<String, dynamic> body,
    required String idempotencyKey,
    Duration? timeout,
  }) {
    return _executeWithSingleAuthRefresh<Map<String, dynamic>>(
      method: 'POST',
      path: path,
      sender: (String token) => _sendJson(
        method: 'POST',
        uri: _resolvePath(path),
        token: token,
        idempotencyKey: idempotencyKey,
        body: body,
        timeoutOverride: timeout,
      ),
    );
  }

  Future<Map<String, dynamic>> parseTimetableImage({
    required String imageBase64,
    String mimeType = 'image/jpeg',
    String? idempotencyKey,
  }) {
    return postJson(
      '/timetable/parse-image',
      idempotencyKey:
          idempotencyKey ?? 'ocr_${DateTime.now().microsecondsSinceEpoch}',
      body: <String, dynamic>{
        'imageBase64': imageBase64,
        'mimeType': mimeType,
      },
    );
  }

  Future<Map<String, dynamic>> putJson(
    String path, {
    required Map<String, dynamic> body,
    String? idempotencyKey,
  }) {
    return _executeWithSingleAuthRefresh<Map<String, dynamic>>(
      method: 'PUT',
      path: path,
      sender: (String token) => _sendJson(
        method: 'PUT',
        uri: _resolvePath(path),
        token: token,
        idempotencyKey: idempotencyKey,
        body: body,
      ),
    );
  }

  Future<Map<String, dynamic>> patchJson(
    String path, {
    required Map<String, dynamic> body,
    String? idempotencyKey,
  }) {
    return _executeWithSingleAuthRefresh<Map<String, dynamic>>(
      method: 'PATCH',
      path: path,
      sender: (String token) => _sendJson(
        method: 'PATCH',
        uri: _resolvePath(path),
        token: token,
        idempotencyKey: idempotencyKey,
        body: body,
      ),
    );
  }

  Future<void> deleteNoContent(String path) async {
    await _executeWithSingleAuthRefresh<Map<String, dynamic>>(
      method: 'DELETE',
      path: path,
      sender: (String token) => _sendJson(
        method: 'DELETE',
        uri: _resolvePath(path),
        token: token,
      ),
    );
  }

  Future<Map<String, dynamic>> deleteJson(
    String path, {
    String? idempotencyKey,
  }) {
    return _executeWithSingleAuthRefresh<Map<String, dynamic>>(
      method: 'DELETE',
      path: path,
      sender: (String token) => _sendJson(
        method: 'DELETE',
        uri: _resolvePath(path),
        token: token,
        idempotencyKey: idempotencyKey,
      ),
    );
  }

  Future<Map<String, dynamic>> postMultipartAttempt({
    required String path,
    required Map<String, String> fields,
    required PhotoAttemptUpload photo,
    required String idempotencyKey,
  }) {
    if (photo.bytes.lengthInBytes > CameraCaptureGateway.maxImageBytes) {
      throw const PersonalApiException(
        code: 'PAYLOAD_TOO_LARGE',
        messageVi:
            'Ảnh vượt quá giới hạn 5 MB. Vui lòng chụp lại hoặc nhập chữ.',
        httpStatus: 413,
      );
    }
    if (!CameraCaptureGateway.allowedMimeTypes.contains(photo.mimeType)) {
      throw const PersonalApiException(
        code: 'UNSUPPORTED_MEDIA_TYPE',
        messageVi:
            'Định dạng ảnh chưa được hỗ trợ. Vui lòng chọn ảnh JPEG/PNG/WebP hoặc nhập chữ.',
        httpStatus: 415,
      );
    }

    return _executeWithSingleAuthRefresh<Map<String, dynamic>>(
      method: 'POST',
      path: path,
      sender: (String token) => _sendMultipart(
        uri: _resolvePath(path),
        token: token,
        idempotencyKey: idempotencyKey,
        fields: fields,
        photo: photo,
      ),
    );
  }

  Future<Map<String, dynamic>> postMultipartFile({
    required String path,
    required Map<String, String> fields,
    required List<int> bytes,
    required String fileName,
    required String mimeType,
    String fileFieldName = 'file',
    int maxBytes = 5 * 1024 * 1024,
    String? idempotencyKey,
  }) {
    if (bytes.length > maxBytes) {
      throw const PersonalApiException(
        code: 'PAYLOAD_TOO_LARGE',
        messageVi: 'File vượt quá 5 MB. Bạn nén gọn hoặc dán văn bản nhé.',
        httpStatus: 413,
      );
    }
    final String effKey =
        idempotencyKey ?? 'upload_${DateTime.now().microsecondsSinceEpoch}';
    return _executeWithSingleAuthRefresh<Map<String, dynamic>>(
      method: 'POST',
      path: path,
      sender: (String token) => _sendMultipart(
        uri: _resolvePath(path),
        token: token,
        idempotencyKey: effKey,
        fields: fields,
        fileFieldName: fileFieldName,
        fileName: fileName,
        mimeType: mimeType,
        bytes: bytes,
      ),
    );
  }

  Future<T> _executeWithSingleAuthRefresh<T>({
    required String method,
    required String path,
    Map<String, String>? queryParameters,
    required Future<T> Function(String token) sender,
  }) async {
    AuthSession current = await _authGateway.loadSavedSession();
    if (!current.isAuthenticated) {
      if (current.refreshToken != null && current.refreshToken!.isNotEmpty) {
        final AuthSession refreshed = await _authGateway.refreshIdToken();
        if (refreshed.isAuthenticated && refreshed.idToken != null) {
          current = refreshed;
        } else {
          throw const PersonalApiException(
            code: 'AUTH_REQUIRED',
            messageVi:
                'Cần đăng nhập để đồng bộ hoặc chấm online. Báo thức trên máy vẫn hoạt động bình thường.',
            httpStatus: 401,
          );
        }
      } else {
        throw const PersonalApiException(
          code: 'AUTH_REQUIRED',
          messageVi:
              'Cần đăng nhập để đồng bộ hoặc chấm online. Báo thức trên máy vẫn hoạt động bình thường.',
          httpStatus: 401,
        );
      }
    }

    try {
      return await sender(current.idToken!);
    } on PersonalApiException catch (e) {
      if (e.httpStatus != 401) rethrow;
    }

    final AuthSession refreshed = await _authGateway.refreshIdToken();
    if (!refreshed.isAuthenticated) {
      throw PersonalApiException(
        code: 'AUTH_EXPIRED',
        messageVi: refreshed.statusMessageVi ??
            'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại (chuông báo thức trên máy vẫn giữ nguyên).',
        httpStatus: 401,
      );
    }

    try {
      return await sender(refreshed.idToken!);
    } on PersonalApiException catch (e) {
      if (e.httpStatus == 401) {
        await _authGateway.markSessionExpired(
          messageVi:
              'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại (chuông báo thức trên máy vẫn hoạt động).',
        );
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>> _sendJson({
    required String method,
    required Uri uri,
    required String token,
    String? idempotencyKey,
    Map<String, dynamic>? body,
    Duration? timeoutOverride,
  }) async {
    final HttpClient client = _httpClientFactory();
    final timeout = timeoutOverride ?? requestTimeout;
    client.connectionTimeout = timeout;
    try {
      final HttpClientRequest request =
          await client.openUrl(method, uri).timeout(timeout);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      if (idempotencyKey != null && idempotencyKey.isNotEmpty) {
        request.headers.set('Idempotency-Key', idempotencyKey);
      }
      if (body != null) {
        final List<int> encoded = utf8.encode(jsonEncode(body));
        request.headers.set(
          HttpHeaders.contentTypeHeader,
          'application/json; charset=utf-8',
        );
        request.contentLength = encoded.length;
        request.add(encoded);
      }

      final HttpClientResponse response =
          await request.close().timeout(timeout);
      final String rawBody = await utf8.decodeStream(response).timeout(
            timeout,
          );
      return _decodeResponse(response.statusCode, rawBody);
    } on TimeoutException {
      throw const PersonalApiException(
        code: 'CLIENT_TIMEOUT',
        messageVi:
            'Quá thời gian chờ phản hồi từ máy chủ. Chuông và Dừng khẩn cấp vẫn hoạt động bình thường.',
        httpStatus: 504,
        retryable: true,
        isTimeout: true,
      );
    } on SocketException {
      throw const PersonalApiException(
        code: 'NETWORK_UNAVAILABLE',
        messageVi:
            'Không có kết nối mạng tới máy chủ. Bạn có thể hoàn thành không chấm hoặc lưu nháp chữ.',
        retryable: true,
        isNetworkError: true,
      );
    } on HttpException {
      throw const PersonalApiException(
        code: 'NETWORK_PROTOCOL_ERROR',
        messageVi:
            'Kết nối máy chủ bị gián đoạn. Bạn có thể thử lại với cùng mã gửi.',
        retryable: true,
        isNetworkError: true,
      );
    } finally {
      client.close(force: true);
    }
  }

  Future<Map<String, dynamic>> _sendMultipart({
    required Uri uri,
    required String token,
    required String idempotencyKey,
    required Map<String, String> fields,
    PhotoAttemptUpload? photo,
    String fileFieldName = 'image',
    String? fileName,
    String? mimeType,
    List<int>? bytes,
  }) async {
    final HttpClient client = _httpClientFactory();
    client.connectionTimeout = requestTimeout;
    final String boundary =
        '----MindClockBoundary${DateTime.now().microsecondsSinceEpoch}';
    try {
      final HttpClientRequest request =
          await client.openUrl('POST', uri).timeout(requestTimeout);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      request.headers.set('Idempotency-Key', idempotencyKey);
      request.headers.set(
        HttpHeaders.contentTypeHeader,
        'multipart/form-data; boundary=$boundary',
      );

      final List<int> payload = <int>[];
      fields.forEach((String key, String value) {
        payload.addAll(utf8.encode(
          '--$boundary\r\n'
          'Content-Disposition: form-data; name="$key"\r\n\r\n'
          '$value\r\n',
        ));
      });

      final String rawFileName = fileName ?? photo?.fileName ?? 'upload.bin';
      final String effMime = mimeType ?? photo?.mimeType ?? 'application/octet-stream';
      final List<int> effBytes = bytes ?? photo?.bytes ?? const <int>[];
      final String safeFileName =
          rawFileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      payload.addAll(utf8.encode(
        '--$boundary\r\n'
        'Content-Disposition: form-data; name="$fileFieldName"; filename="$safeFileName"\r\n'
        'Content-Type: $effMime\r\n\r\n',
      ));
      payload.addAll(effBytes);
      payload.addAll(utf8.encode('\r\n--$boundary--\r\n'));

      request.contentLength = payload.length;
      request.add(payload);

      final HttpClientResponse response =
          await request.close().timeout(requestTimeout);
      final String rawBody = await utf8.decodeStream(response).timeout(
            requestTimeout,
          );
      return _decodeResponse(response.statusCode, rawBody);
    } on TimeoutException {
      throw const PersonalApiException(
        code: 'CLIENT_TIMEOUT',
        messageVi:
            'Quá thời gian chờ chấm ảnh (15 giây). Chưa thể chấm, bạn có thể thử lại hoặc nhập chữ.',
        httpStatus: 504,
        retryable: true,
        isTimeout: true,
      );
    } on SocketException {
      throw const PersonalApiException(
        code: 'NETWORK_UNAVAILABLE',
        messageVi:
            'Mất kết nối khi gửi ảnh. Ảnh không tự xếp hàng tải ngầm; bạn có thể nhập bài chữ.',
        retryable: true,
        isNetworkError: true,
      );
    } finally {
      client.close(force: true);
    }
  }

  Map<String, dynamic> _decodeResponse(int statusCode, String rawBody) {
    Map<String, dynamic> parsed = const <String, dynamic>{};
    if (rawBody.trim().isNotEmpty) {
      try {
        final Object? decoded = jsonDecode(rawBody);
        if (decoded is Map<String, dynamic>) {
          parsed = decoded;
        } else if (decoded is List<dynamic>) {
          parsed = <String, dynamic>{'items': decoded};
        }
      } on FormatException {
        if (statusCode >= 200 && statusCode < 300) {
          throw PersonalApiException(
            code: 'INVALID_JSON_RESPONSE',
            httpStatus: statusCode,
            messageVi: 'Dữ liệu phản hồi từ máy chủ không hợp lệ.',
          );
        }
      }
    }

    if (statusCode >= 200 && statusCode < 300) {
      return parsed;
    }

    final Object? rawErr = parsed['error'] ?? parsed['detail'];
    final Map<String, dynamic>? err =
        rawErr is Map<String, dynamic> ? rawErr : null;
    final String code = err?['code']?.toString().trim().isNotEmpty == true
        ? err!['code'].toString().trim()
        : 'HTTP_$statusCode';
    final bool retryable =
        err?['retryable'] == true || (statusCode >= 500 || statusCode == 429);
    final String serverMessage =
        (err?['message']?.toString() ?? (rawErr is String ? rawErr : ''))
            .trim();
    final String lowerRaw = '${rawBody.toLowerCase()} ${serverMessage.toLowerCase()}';
    final bool isCloudflareOrHtmlGatewayError = statusCode >= 520 ||
        lowerRaw.contains('cloudflare') ||
        lowerRaw.contains('<!doctype') ||
        lowerRaw.contains('<html') ||
        lowerRaw.contains('bad gateway') ||
        lowerRaw.contains('unable to reach');

    if (isCloudflareOrHtmlGatewayError) {
      throw PersonalApiException(
        code: 'SERVER_TUNNEL_OFFLINE',
        httpStatus: statusCode,
        retryable: true,
        isNetworkError: true,
        messageVi:
            'Mạng hơi chập chờn — đã chuyển sang dùng bộ đề trên máy nhé!',
      );
    }

    final Object? rawDetails = err?['details'];
    final Map<String, dynamic>? details = rawDetails is Map<String, dynamic>
        ? rawDetails
        : (rawDetails is Map
            ? Map<String, dynamic>.from(rawDetails)
            : null);

    throw PersonalApiException(
      code: code,
      httpStatus: statusCode,
      retryable: retryable,
      isTimeout: statusCode == 504,
      messageVi: serverMessage.isNotEmpty
          ? serverMessage
          : _defaultVietnameseMessage(statusCode, code),
      details: details,
    );
  }

  static String _defaultVietnameseMessage(int statusCode, String code) {
    switch (statusCode) {
      case 401:
        return 'Phiên đăng nhập đã hết hạn hoặc chưa hợp lệ.';
      case 403:
        return 'Bạn không có quyền truy cập tài nguyên này.';
      case 409:
        return code == 'IDEMPOTENCY_CONFLICT'
            ? 'Yêu cầu trước đó dùng cùng mã gửi nhưng nội dung đã thay đổi. Vui lòng gửi lại phiên mới.'
            : 'Dữ liệu đã thay đổi trên máy chủ, đang cần tải lại trạng thái mới.';
      case 413:
        return 'Ảnh vượt quá dung lượng cho phép (tối đa 5 MB).';
      case 415:
        return 'Định dạng tệp ảnh không được hỗ trợ.';
      case 429:
        if (code == 'AI_QUOTA_BACKED_UP') {
          return 'Trợ lý tạm nghỉ ít phút để hồi lượt. Phần bài của bạn đã được lưu an toàn và sẽ tự làm tiếp khi hồi.';
        }
        return 'Bạn gửi hơi nhanh, vui lòng đợi một lát hoặc chuyển sang nhập chữ / hoàn thành không chấm.';
      case 502:
      case 503:
      case 504:
        return 'Mạng hơi chập chờn, thử lại nhé! Bạn vẫn có thể kết thúc báo thức bình thường.';
      default:
        return 'Kết nối hơi gián đoạn, thử lại nhé! Báo thức trên máy vẫn chạy bình thường.';
    }
  }
}
