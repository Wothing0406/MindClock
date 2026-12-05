import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../../../data/repositories/remote_personal_flow_repository.dart';
import '../../../../data/services/firebase_auth_gateway.dart';
import '../../../../data/services/local_id_generator.dart';
import '../../../../data/services/offline_text_draft_store.dart';
import '../../../../domain/game/solo_combat_engine.dart';
import '../../../../domain/game/solo_training_question_bank.dart';
import '../../../../domain/models/auth_session.dart';
import '../../../../domain/models/personal_flow_models.dart';
import '../../../../domain/models/xp_history.dart';
import '../../../../domain/models/study_profile.dart';
import '../../../../domain/models/timetable.dart';
import '../../../../domain/services/answer_normalizer.dart';
import '../../../../domain/services/auth_session_gateway.dart';
import '../../../../domain/services/camera_capture_gateway.dart';
import '../../../../domain/services/personal_flow_repository.dart';

/// ViewModel điều phối luồng học tập cá nhân online/offline (`docs/07, 17, 18, 24, 25, 39`).
///
/// Tách biệt hoàn toàn khỏi `AlarmSchedulerService` để lỗi mạng hoặc hết hạn token
/// tuyệt đối không làm hỏng báo thức local hoặc Dừng khẩn cấp.
class PersonalFlowViewModel extends ChangeNotifier {
  PersonalFlowViewModel({
    required AuthSessionGateway authGateway,
    required PersonalFlowRepository repository,
    required CameraCaptureGateway cameraGateway,
    required OfflineTextDraftStore draftStore,
    Future<String?> Function()? googleIdTokenProvider,
    DateTime Function()? nowProvider,
  })  : _authGateway = authGateway,
        _repository = repository,
        _cameraGateway = cameraGateway,
        _draftStore = draftStore,
        _googleIdTokenProvider = googleIdTokenProvider,
        _nowProvider = nowProvider ?? DateTime.now;

  static const MethodChannel _googleAuthChannel =
      MethodChannel('com.mindclock.app/google_auth');
  static const String _compiledGoogleWebClientId = String.fromEnvironment(
    'MINDCLOCK_GOOGLE_WEB_CLIENT_ID',
  );
  static const String defaultFirebaseGoogleWebClientId =
      '357973416738-f7tjs798n28il77ach29n84jjqqpj2nc.apps.googleusercontent.com';

  final AuthSessionGateway _authGateway;
  final PersonalFlowRepository _repository;
  final CameraCaptureGateway _cameraGateway;
  final OfflineTextDraftStore _draftStore;
  final Future<String?> Function()? _googleIdTokenProvider;
  final DateTime Function() _nowProvider;

  AuthSession _authSession = const AuthSession.guest();
  ChallengeQuestion? _currentQuestion;
  StudySessionRecord? _activeSession;
  GradingResult? _lastResult;
  ProgressSummary _progressSummary = const ProgressSummary.unauthenticated();
  List<SessionHistoryItem> _sessionHistory = const <SessionHistoryItem>[];
  List<XpHistoryEntry> _xpHistory = const [];
  int? _xpNextOffset;
  bool _xpHistoryLoaded = false;
  bool _xpHistoryBusy = false;
  String? _xpHistoryError;
  List<DailyReportRecord> _dailyReports = const <DailyReportRecord>[];
  bool _dailyReportsLoaded = false;
  bool _dailyReportBusy = false;
  String? _dailyReportError;
  DateTime? _progressSyncedAt;
  String? _progressError;
  ProfileShowcase? _profileShowcase;
  WeeklySubjectLeaderboard? _weeklyLeaderboard;
  bool _showcaseBusy = false;
  bool _leaderboardBusy = false;
  int _progressEpoch = 0;
  int _historyEpoch = 0;

  List<XpHistoryEntry> get xpHistory => List.unmodifiable(_xpHistory);
  bool get xpHistoryHasMore => _xpNextOffset != null;
  bool get xpHistoryLoaded => _xpHistoryLoaded;
  bool get xpHistoryBusy => _xpHistoryBusy;
  String? get xpHistoryError => _xpHistoryError;
  List<DailyReportRecord> get dailyReports => List.unmodifiable(_dailyReports);
  bool get dailyReportsLoaded => _dailyReportsLoaded;
  bool get dailyReportBusy => _dailyReportBusy;
  String? get dailyReportError => _dailyReportError;
  DateTime? get progressSyncedAt => _progressSyncedAt;
  String? get progressError => _progressError;
  ProfileShowcase? get profileShowcase => _profileShowcase;
  WeeklySubjectLeaderboard? get weeklyLeaderboard => _weeklyLeaderboard;
  bool get showcaseBusy => _showcaseBusy;
  bool get leaderboardBusy => _leaderboardBusy;
  OfflineTextDraft? _savedDraft;
  PhotoAttemptUpload? _pendingPhotoPreview;
  FeedbackReportResult? _lastFeedbackReport;

  bool _isBusy = false;
  bool _challengeModeSession = false;
  String? _activeAlarmId;
  bool _morningHookCompletedOrSkipped = false;

  /// Callback đồng bộ trạng thái occurrence báo thức cục bộ (`T092`).
  void Function({
    required String alarmId,
    required String event,
    String? sessionId,
    String? questionId,
    bool hasSyncError,
  })? onAlarmOccurrenceEvent;

  String? get activeAlarmId => _activeAlarmId;

  void _emitAlarmOccurrence(String event, {bool hasSyncError = false}) {
    final String? alarmId = _activeAlarmId;
    if (alarmId == null || alarmId.isEmpty) return;
    onAlarmOccurrenceEvent?.call(
      alarmId: alarmId,
      event: event,
      sessionId: _activeSession?.sessionId,
      questionId: _currentQuestion?.questionId,
      hasSyncError: hasSyncError,
    );
  }
  int _clearWrongCount = 0;
  int _offlineRotationOffset = 0;
  static const int maxRerollsPerAlarm = 2;
  int _rerollsRemaining = maxRerollsPerAlarm;
  String? _rerollScopeKey;
  String? _activeGradeLevel;
  final List<String> _seenQuestionIdsInCurrentAlarm = <String>[];
  String? _postAttemptRevealVi;
  String? _bannerMessageVi;
  String? _errorMessageVi;

  // Giữ khóa idempotency ổn định xuyên suốt các lần retry cùng nội dung
  String? _pendingClientAttemptId;
  String? _pendingIdempotencyKey;
  String _preparedAnswerSnapshot = '';
  String _preparedReasoningSnapshot = '';
  bool _hasRetryableTextFailure = false;
  bool _hasRetryablePhotoFailure = false;

  bool get isDebugFixture =>
      _repository.isDebugFixture || _authGateway.isDebugFixture;
  AuthSession get authSession => _authSession;
  ChallengeQuestion? get currentQuestion => _currentQuestion;
  StudySessionRecord? get activeSession => _activeSession;
  GradingResult? get lastResult => _lastResult;
  ProgressSummary get progressSummary => _progressSummary;
  List<SessionHistoryItem> get sessionHistory => _sessionHistory;
  OfflineTextDraft? get savedDraft => _savedDraft;
  PhotoAttemptUpload? get pendingPhotoPreview => _pendingPhotoPreview;
  FeedbackReportResult? get lastFeedbackReport => _lastFeedbackReport;

  bool get isBusy => _isBusy;
  bool _initialized = false;
  bool get isInitialized => _initialized;
  bool get isChallengeModeSession => _challengeModeSession;
  bool get isMorningHookVisible =>
      _currentQuestion?.morningCard != null && !_morningHookCompletedOrSkipped;
  int get clearWrongCount => _clearWrongCount;
  int get rerollsRemaining => _rerollsRemaining;
  List<String> get seenQuestionIdsInCurrentAlarm =>
      List<String>.unmodifiable(_seenQuestionIdsInCurrentAlarm);
  String? get postAttemptRevealVi =>
      _postAttemptRevealVi ?? _lastResult?.revealVi;
  bool get canAbandonCurrentSession =>
      _clearWrongCount >= 5 || (_lastResult?.canAbandon ?? false);
  String? get bannerMessageVi => _bannerMessageVi;
  String? get errorMessageVi => _errorMessageVi;
  bool get hasRetryableTextFailure => _hasRetryableTextFailure;
  bool get hasRetryablePhotoFailure => _hasRetryablePhotoFailure;
  String? get activeIdempotencyKey => _pendingIdempotencyKey;
  String? get activeClientAttemptId => _pendingClientAttemptId;

  /// Bỏ qua đoạn mở màn (6–12 giây) để vào thẳng câu hỏi của cùng lượt học (`MORNING-01`).
  void skipOrFinishMorningHook() {
    if (_morningHookCompletedOrSkipped) return;
    _morningHookCompletedOrSkipped = true;
    notifyListeners();
  }

  /// Theo `docs/31` & `docs/07 §6`: chế độ thử thách chỉ hiện gợi ý phương pháp từ lần sai rõ thứ 3.
  bool get canRevealMethodHint {
    final GradingResult? result = _lastResult;
    if (result == null || result.hintVi == null || result.hintVi!.isEmpty) {
      return false;
    }
    if (!_challengeModeSession) return true;
    return _clearWrongCount >= 3;
  }

  Future<void> initialize() async {
    _authSession = await _authGateway.loadSavedSession();
    _savedDraft = await _draftStore.loadDraft(_authSession.ownerScopeKey);
    if (_authSession.isAuthenticated) {
      await _loadOnlineProgressQuietly();
    } else {
      _progressSummary = const ProgressSummary.unauthenticated();
      _sessionHistory = const <SessionHistoryItem>[];
    }
    _initialized = true;
    notifyListeners();
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    return _runAuthOperation(
      () => _authGateway.signInWithEmail(email: email, password: password),
      successMessage: 'Đã đăng nhập tài khoản học tập.',
    );
  }

  Future<bool> signUp({
    required String email,
    required String password,
  }) async {
    return _runAuthOperation(
      () => _authGateway.signUpWithEmail(email: email, password: password),
      successMessage: 'Đã tạo tài khoản và đăng nhập thành công.',
    );
  }

  Future<bool> signInWithGoogle({String? alias}) async {
    final AuthSessionGateway gateway = _authGateway;
    if (gateway is! GoogleAuthCapableGateway) {
      _errorMessageVi =
          'Chế độ hiện tại chưa bật đăng nhập Google. Vui lòng dùng email thật.';
      notifyListeners();
      return false;
    }
    final GoogleAuthCapableGateway googleGateway =
        gateway as GoogleAuthCapableGateway;
    String? idToken;
    try {
      if (_googleIdTokenProvider != null) {
        idToken = await _googleIdTokenProvider();
      } else {
        String serverClientId = _compiledGoogleWebClientId.trim();
        if (serverClientId.isEmpty && googleGateway is FirebaseAuthGateway) {
          serverClientId =
              (await googleGateway.fetchGoogleWebClientId()) ?? '';
        }
        if (serverClientId.isEmpty) {
          serverClientId = defaultFirebaseGoogleWebClientId;
        }
        idToken = await _googleAuthChannel.invokeMethod<String>(
          'signInWithGoogle',
          <String, dynamic>{'serverClientId': serverClientId},
        );
      }
    } on MissingPluginException {
      _errorMessageVi =
          'Đăng nhập Google trên bản mobile cần cấu hình Google OAuth Client ID cho thiết bị. Bạn có thể đăng nhập/đăng ký bằng email thật ở trên hoặc đăng nhập Google trên Web.';
      notifyListeners();
      return false;
    } on PlatformException catch (e) {
      _errorMessageVi = e.message?.trim().isNotEmpty == true
          ? e.message!
          : 'Không hoàn tất được xác thực Google trên thiết bị.';
      notifyListeners();
      return false;
    }
    final String cleanToken = (idToken ?? '').trim();
    if (cleanToken.isEmpty) {
      _errorMessageVi = 'Bạn đã hủy hoặc chưa hoàn tất chọn tài khoản Google.';
      notifyListeners();
      return false;
    }
    return _runAuthOperation(
      () => googleGateway.signInWithGoogleIdToken(idToken: cleanToken, alias: alias),
      successMessage: 'Đã đăng nhập tài khoản MindClock qua Google.',
    );
  }

  Future<bool> _runAuthOperation(
    Future<AuthSession> Function() operation, {
    required String successMessage,
  }) async {
    _isBusy = true;
    _errorMessageVi = null;
    _bannerMessageVi = null;
    notifyListeners();

    try {
      final String previousOwner = _authSession.ownerScopeKey;
      final AuthSession next = await operation();
      if (next.ownerScopeKey != previousOwner) {
        _resetAccountScopedMemory();
      }
      _authSession = next;
      _savedDraft = await _draftStore.loadDraft(_authSession.ownerScopeKey);
      _bannerMessageVi = isDebugFixture
          ? '$successMessage (Chế độ cục bộ trên máy).'
          : successMessage;
      await _loadOnlineProgressQuietly();
      return true;
    } on AuthException catch (e) {
      _errorMessageVi = e.messageVi;
      return false;
    } on Exception catch (e) {
      _errorMessageVi =
          'Không thể hoàn tất xác thực lúc này (${e.runtimeType}). Báo thức trên máy vẫn chạy bình thường.';
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<StudyProfile?> fetchRemoteProfileIfSignedIn() async {
    if (!_authSession.isAuthenticated) return null;
    try {
      return await _repository.fetchProfileSnapshot();
    } on Exception {
      return null;
    }
  }

  Future<void> signOut() async {
    await _authGateway.signOut();
    try {
      await _googleAuthChannel.invokeMethod<Object?>('signOut');
    } catch (_) {
      // Bỏ qua trong môi trường test widget hoặc nền tảng không có kênh native Android.
    }
    _authSession = const AuthSession.guest();
    _resetAccountScopedMemory();
    _savedDraft = await _draftStore.loadDraft(_authSession.ownerScopeKey);
    _bannerMessageVi =
        'Đã đăng xuất và xóa dữ liệu phiên khỏi bộ nhớ hiển thị. Báo thức local trên máy vẫn được giữ nguyên.';
    notifyListeners();
  }

  void _resetAccountScopedMemory() {
    _progressEpoch++;
    _historyEpoch++;
    _xpHistory = const [];
    _xpNextOffset = null;
    _xpHistoryLoaded = false;
    _xpHistoryBusy = false;
    _xpHistoryError = null;
    _dailyReports = const <DailyReportRecord>[];
    _dailyReportsLoaded = false;
    _dailyReportBusy = false;
    _dailyReportError = null;
    _progressSyncedAt = null;
    _progressError = null;
    _profileShowcase = null;
    _weeklyLeaderboard = null;
    _showcaseBusy = false;
    _leaderboardBusy = false;
    _currentQuestion = null;
    _activeSession = null;
    _activeAlarmId = null;
    _lastResult = null;
    _progressSummary = const ProgressSummary.unauthenticated();
    _sessionHistory = const <SessionHistoryItem>[];
    _pendingPhotoPreview = null;
    _lastFeedbackReport = null;
    _morningHookCompletedOrSkipped = false;
    _postAttemptRevealVi = null;
    _clearWrongCount = 0;
    _clearSubmissionKeys();
  }

  Future<void> _loadOnlineProgressQuietly() async {
    if (!_authSession.isAuthenticated) {
      _progressSummary = const ProgressSummary.unauthenticated();
      _sessionHistory = const <SessionHistoryItem>[];
      return;
    }
    final epoch = ++_progressEpoch;
    final owner = _authSession.ownerScopeKey;
    bool current() =>
        epoch == _progressEpoch &&
        _authSession.isAuthenticated &&
        owner == _authSession.ownerScopeKey;
    try {
      final summary = await _repository.fetchProgressSummary();
      if (!current()) return;
      _progressSummary = summary;
      _progressSyncedAt = _nowProvider();
      _progressError = null;
      final history = await _repository.fetchSessionHistory(limit: 10);
      if (current()) _sessionHistory = history;
      try {
        final reports = await _repository.fetchDailyReports(limit: 14);
        if (current()) {
          _dailyReports = reports;
          _dailyReportsLoaded = true;
          _dailyReportError = null;
        }
      } on PersonalApiException catch (e) {
        if (current()) _dailyReportError = e.messageVi;
      }
    } on PersonalApiException catch (e) {
      if (!current()) return;
      _progressError = e.messageVi;
      await _handleApiError(e, preservePendingSubmission: true);
    }
    if (current()) {
      try {
        final showcase = await _repository.fetchProfileShowcase();
        if (current()) _profileShowcase = showcase;
      } on Exception {
        // Giữ nguyên giao diện cơ bản nếu backend cũ hoặc offline.
      }
    }
  }

  Future<void> refreshProgressAndHistory() async {
    if (!_authSession.isAuthenticated) {
      _progressSummary = const ProgressSummary.unauthenticated();
      _sessionHistory = const <SessionHistoryItem>[];
      _bannerMessageVi =
          'Đăng nhập để xem XP và lịch sử phiên đồng bộ từ server.';
      notifyListeners();
      return;
    }
    _isBusy = true;
    _errorMessageVi = null;
    notifyListeners();
    try {
      await _loadOnlineProgressQuietly();
    } on PersonalApiException catch (e) {
      await _handleApiError(e, preservePendingSubmission: true);
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Tải dữ liệu Profile Showcase (`GET /v1/profile/showcase`) cho tab Tôi (`T085`).
  Future<void> loadProfileShowcase() async {
    if (!_authSession.isAuthenticated) return;
    _showcaseBusy = true;
    notifyListeners();
    try {
      _profileShowcase = await _repository.fetchProfileShowcase();
    } on PersonalApiException catch (e) {
      await _handleApiError(e, preservePendingSubmission: true);
    } catch (_) {
      // Giữ lại dữ liệu cục bộ trên máy khi ngoại tuyến.
    } finally {
      _showcaseBusy = false;
      notifyListeners();
    }
  }

  /// Tuỳ chỉnh Biệt danh, Mục tiêu, Lớp, Danh hiệu và Huy hiệu trưng bày (`T112`).
  Future<bool> updateProfileCustomization({
    String? alias,
    String? gradeLevel,
    String? goalLabel,
    String? equippedTitleId,
    String? equippedBadgeId,
  }) async {
    if (!_authSession.isAuthenticated) return false;
    _showcaseBusy = true;
    _errorMessageVi = null;
    notifyListeners();
    try {
      await _repository.syncProfileCustomization(
        alias: alias,
        gradeLevel: gradeLevel,
        goalLabel: goalLabel,
        equippedTitleId: equippedTitleId,
        equippedBadgeId: equippedBadgeId,
      );
      _profileShowcase = await _repository.fetchProfileShowcase();
      return true;
    } on PersonalApiException catch (e) {
      await _handleApiError(e, preservePendingSubmission: true);
      return false;
    } catch (_) {
      _errorMessageVi = 'Không thể lưu tùy chỉnh hồ sơ lúc này.';
      return false;
    } finally {
      _showcaseBusy = false;
      notifyListeners();
    }
  }

  /// Tải bảng xếp hạng Học bá tuần theo môn (`GET /v1/leaderboard/weekly`).
  Future<void> loadWeeklyLeaderboard({String subjectCode = 'TOAN'}) async {
    if (!_authSession.isAuthenticated) return;
    _leaderboardBusy = true;
    notifyListeners();
    try {
      _weeklyLeaderboard = await _repository.fetchWeeklySubjectLeaderboard(
        subjectCode: subjectCode,
      );
    } on PersonalApiException catch (e) {
      await _handleApiError(e, preservePendingSubmission: true);
    } catch (_) {
      // Giữ trạng thái cũ nếu mất mạng.
    } finally {
      _leaderboardBusy = false;
      notifyListeners();
    }
  }

  /// Bật/tắt quyền hiển thị công khai trên BXH Học bá tuần rồi tải lại BXH.
  Future<bool> setWeeklyLeaderboardOptIn(
    bool granted, {
    String subjectCode = 'TOAN',
  }) async {
    final bool ok = await recordConsent(
      scope: 'weekly_leaderboard_opt_in',
      version: '2026-11',
      granted: granted,
    );
    if (ok) {
      await Future.wait(<Future<void>>[
        loadProfileShowcase(),
        loadWeeklyLeaderboard(subjectCode: subjectCode),
      ]);
    }
    return ok;
  }

  Future<void> loadXpHistory({bool refresh = false}) async {
    if (!_authSession.isAuthenticated || isDebugFixture) return;
    if (_xpHistoryBusy && !refresh) return;
    if (!refresh && _xpHistoryLoaded && _xpNextOffset == null) return;
    final owner = _authSession.ownerScopeKey;
    final epoch = ++_historyEpoch;
    bool current() =>
        epoch == _historyEpoch &&
        _authSession.isAuthenticated &&
        owner == _authSession.ownerScopeKey;
    final offset = refresh ? 0 : _xpNextOffset ?? 0;
    _xpHistoryBusy = true;
    _xpHistoryError = null;
    notifyListeners();
    try {
      final page = await _repository.fetchXpHistory(offset: offset);
      if (!current()) return;
      final byId = <String, XpHistoryEntry>{
        if (!refresh)
          for (final entry in _xpHistory) entry.id: entry,
        for (final entry in page.items) entry.id: entry,
      };
      _xpHistory = List.unmodifiable(byId.values);
      _xpNextOffset = page.nextOffset;
      _xpHistoryLoaded = true;
    } on PersonalApiException catch (e) {
      if (!current()) return;
      _xpHistoryError = e.messageVi;
      await _handleApiError(e, preservePendingSubmission: true);
    } finally {
      if (epoch == _historyEpoch) {
        _xpHistoryBusy = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadDailyReports({int limit = 14}) async {
    if (!_authSession.isAuthenticated) return;
    _dailyReportBusy = true;
    _dailyReportError = null;
    notifyListeners();
    try {
      _dailyReports = await _repository.fetchDailyReports(limit: limit);
      _dailyReportsLoaded = true;
    } on PersonalApiException catch (e) {
      _dailyReportError = e.messageVi;
      await _handleApiError(e, preservePendingSubmission: true);
    } catch (_) {
      _dailyReportError = 'Không thể tải báo cáo ngày lúc này.';
    } finally {
      _dailyReportBusy = false;
      notifyListeners();
    }
  }

  Future<DailyReportSubmitResult?> submitDailyReport({
    required int tasksCompleted,
    required String feeling,
    required String reflectionNote,
  }) async {
    if (!_authSession.isAuthenticated) {
      _dailyReportError = 'Đăng nhập để gửi báo cáo ngày và nhận XP.';
      notifyListeners();
      return null;
    }
    _dailyReportBusy = true;
    _dailyReportError = null;
    notifyListeners();
    try {
      final DailyReportSubmitResult result =
          await _repository.submitDailyReport(
        tasksCompleted: tasksCompleted,
        feeling: feeling,
        reflectionNote: reflectionNote,
        idempotencyKey: LocalIdGenerator.nextUuidV4(),
      );
      _progressSummary = result.summary;
      _dailyReports = await _repository.fetchDailyReports(limit: 14);
      _dailyReportsLoaded = true;
      await _loadOnlineProgressQuietly();
      return result;
    } on PersonalApiException catch (e) {
      _dailyReportError = e.messageVi;
      await _handleApiError(e, preservePendingSubmission: true);
      return null;
    } catch (_) {
      _dailyReportError = 'Chưa gửi được báo cáo ngày. Vui lòng thử lại.';
      return null;
    } finally {
      _dailyReportBusy = false;
      notifyListeners();
    }
  }

  /// Khôi phục phiên câu hỏi sáng đang mở cho cùng `alarmId` mà không tạo attempt mới thừa.
  Future<void> resumeOrOpenAlarmQuestion({
    required String alarmId,
    String? subjectCode,
    String? gradeLevel,
    bool challengeMode = true,
    String? difficulty,
  }) async {
    if (gradeLevel != null && gradeLevel.trim().isNotEmpty) {
      _activeGradeLevel = SoloTrainingQuestionBank.normalizeGradeBand(gradeLevel);
    }
    if (_activeAlarmId == alarmId &&
        _currentQuestion != null &&
        _activeSession != null &&
        _activeSession!.state != 'completed' &&
        _activeSession!.state != 'abandoned' &&
        _lastResult?.verdict != GradingVerdict.correct) {
      // Nếu lớp của câu hỏi cũ lệch với lớp hồ sơ mới sửa, tự đổi sang đúng lớp!
      final String wantedGrade = _activeGradeLevel ?? 'Lớp 12';
      final String? curQGrade = _currentQuestion!.gradeBand;
      if (curQGrade == null || curQGrade == wantedGrade) {
        notifyListeners();
        return;
      }
    }
    final String today = _formatYmd(_nowProvider());
    final saved = await _draftStore.loadActiveChallenge(
      ownerScopeKey: _authSession.ownerScopeKey,
      alarmId: alarmId,
      localDate: today,
    );
    if (saved != null &&
        saved.session.state != 'completed' &&
        saved.session.state != 'abandoned') {
      final String wantedGrade = _activeGradeLevel ?? 'Lớp 12';
      final String? savedGrade = saved.question.gradeBand;
      if (savedGrade == null || savedGrade == wantedGrade) {
        _activeAlarmId = alarmId;
        _currentQuestion = saved.question;
        _activeSession = saved.session;
        _challengeModeSession = saved.challengeMode;
        _lastResult = null;
        _errorMessageVi = null;
        final String scopeKey = '$alarmId:$today';
        if (_rerollScopeKey != scopeKey) {
          _rerollScopeKey = scopeKey;
          _rerollsRemaining = maxRerollsPerAlarm;
          _seenQuestionIdsInCurrentAlarm
            ..clear()
            ..add(saved.question.questionId);
        }
        notifyListeners();
        return;
      }
    }
    await startSession(
      alarmId: alarmId,
      subjectCode: subjectCode,
      gradeLevel: gradeLevel,
      challengeMode: challengeMode,
      preferAiRegen: difficulty == null,
      difficulty: difficulty,
    );
  }

  void clearFinishedSession() {
    _currentQuestion = null;
    _activeSession = null;
    _lastResult = null;
    _activeAlarmId = null;
    _bannerMessageVi = null;
    _errorMessageVi = null;
    _postAttemptRevealVi = null;
    notifyListeners();
  }

  /// Tải câu hỏi từ `/v1/challenges/next` (hoặc lấy câu hỏi + đáp án có sẵn trong kho cục bộ khi offline/mất mạng).
  Future<void> startSession({
    String alarmId = 'practice_manual',
    String? subjectCode,
    String? gradeLevel,
    bool challengeMode = false,
    bool preferAiRegen = false,
    String? difficulty,
    bool isReroll = false,
  }) async {
    _isBusy = true;
    _errorMessageVi = null;
    _bannerMessageVi = null;
    _lastResult = null;
    _lastFeedbackReport = null;
    _pendingPhotoPreview = null;
    _challengeModeSession = challengeMode;
    _activeAlarmId = alarmId == 'practice_manual' ? null : alarmId;
    _morningHookCompletedOrSkipped = false;
    _postAttemptRevealVi = null;
    _clearWrongCount = 0;
    if (gradeLevel != null && gradeLevel.trim().isNotEmpty) {
      _activeGradeLevel = SoloTrainingQuestionBank.normalizeGradeBand(gradeLevel);
    }
    final String effectiveGrade = _activeGradeLevel ?? 'Lớp 12';
    final DateTime now = _nowProvider();
    final String localDate = _formatYmd(now);
    final String scopeKey = '$alarmId:$localDate';
    if (!isReroll && _rerollScopeKey != scopeKey) {
      _rerollScopeKey = scopeKey;
      _rerollsRemaining = maxRerollsPerAlarm;
      _seenQuestionIdsInCurrentAlarm.clear();
    }
    _clearSubmissionKeys();
    notifyListeners();

    final String localSessionId = LocalIdGenerator.nextUuidV4();
    final bool isAlarmBackupEligible = _activeAlarmId != null || isDebugFixture;

    if (!_authSession.isAuthenticated) {
      if (!isAlarmBackupEligible) {
        _currentQuestion = null;
        _activeSession = null;
        _errorMessageVi =
            'Bạn hãy đăng nhập để luyện đề trực tuyến nhé! (Báo thức Sáng vẫn hoạt động khi mất mạng).';
        _isBusy = false;
        notifyListeners();
        return;
      }
      final ChallengeQuestion offlineQ = _offlineBankChallengeQuestion(
        localDate: localDate,
        subjectCode: subjectCode,
        gradeLevel: effectiveGrade,
      );
      _currentQuestion = offlineQ;
      if (!_seenQuestionIdsInCurrentAlarm.contains(offlineQ.questionId)) {
        _seenQuestionIdsInCurrentAlarm.add(offlineQ.questionId);
      }
      _activeSession = StudySessionRecord(
        sessionId: 'local_$localSessionId',
        localSessionId: localSessionId,
        state: 'offline_ungraded',
        version: 1,
        isOfflineLocal: true,
      );
      _bannerMessageVi =
          'Đề ôn Báo thức Sáng ($effectiveGrade · chạy trên máy).';
      _emitAlarmOccurrence('question_open', hasSyncError: false);
      _isBusy = false;
      notifyListeners();
      return;
    }

    try {
      final ChallengeQuestion question = await _repository.fetchNextChallenge(
        localDate: localDate,
        subjectCode: subjectCode,
        mode: preferAiRegen ? 'ai_regen' : 'bank',
        difficulty: difficulty,
        gradeLevel: effectiveGrade,
        excludeQuestionIds: _seenQuestionIdsInCurrentAlarm,
      );
      if (!_seenQuestionIdsInCurrentAlarm.contains(question.questionId)) {
        _seenQuestionIdsInCurrentAlarm.add(question.questionId);
      }
      final StudySessionRecord session = await _repository.createOrSyncSession(
        alarmId: alarmId,
        localSessionId: localSessionId,
        localDate: localDate,
        questionId: question.questionId,
        questionRevision: question.questionRevision,
        startedAtUtc: now.toUtc(),
        idempotencyKey: LocalIdGenerator.nextUuidV4(),
      );
      _currentQuestion = question;
      _activeSession = session;
      if (_activeAlarmId != null) {
        await _draftStore.saveActiveChallenge(
          ownerScopeKey: _authSession.ownerScopeKey,
          alarmId: _activeAlarmId!,
          localDate: localDate,
          question: question,
          session: session,
          challengeMode: challengeMode,
        );
      }
      _emitAlarmOccurrence('question_open', hasSyncError: false);
      if (isDebugFixture) {
        _bannerMessageVi = 'Chế độ thử nghiệm trên máy.';
      } else if (isReroll) {
        _bannerMessageVi =
            'Đã đổi sang câu khác cùng $effectiveGrade (còn $_rerollsRemaining/$maxRerollsPerAlarm lượt).';
      } else if (preferAiRegen) {
        _bannerMessageVi =
            'Đã nạp câu mới tạo từ đề gốc vào phiên học hiện tại.';
      }
    } on PersonalApiException catch (e) {
      await _handleApiError(e, preservePendingSubmission: false);
      if (!isAlarmBackupEligible) {
        _currentQuestion = null;
        _activeSession = null;
        _errorMessageVi =
            'Mạng hơi chập chờn, bạn kiểm tra kết nối rồi thử lại nhé! (Báo thức Sáng vẫn hoạt động bình thường).';
        return;
      }
      if (e.isNetworkError ||
          e.isTimeout ||
          (e.httpStatus != null && e.httpStatus! >= 500)) {
        _errorMessageVi = null;
      }
      final ChallengeQuestion fallbackQ = _offlineBankChallengeQuestion(
        localDate: localDate,
        subjectCode: subjectCode,
        gradeLevel: effectiveGrade,
      );
      _currentQuestion = fallbackQ;
      if (!_seenQuestionIdsInCurrentAlarm.contains(fallbackQ.questionId)) {
        _seenQuestionIdsInCurrentAlarm.add(fallbackQ.questionId);
      }
      _activeSession = StudySessionRecord(
        sessionId: 'local_$localSessionId',
        localSessionId: localSessionId,
        state: 'offline_ungraded',
        version: 1,
        isOfflineLocal: true,
      );
      _bannerMessageVi =
          'Đề ôn Báo thức Sáng ($effectiveGrade · tự động chấm trên máy).';
      _emitAlarmOccurrence('question_open', hasSyncError: true);
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Đổi sang câu hỏi khác **cùng khối lớp** (tối đa `2` lần mỗi lượt báo thức sáng, không lặp lại câu cũ — `T130`).
  Future<bool> rerollCurrentAlarmQuestion({
    String? subjectCode,
    String? gradeLevel,
  }) async {
    if (_isBusy) return false;
    if (_rerollsRemaining <= 0) {
      _errorMessageVi =
          'Bạn đã dùng hết $maxRerollsPerAlarm lượt Đổi câu khác cho chuông sáng nay.';
      notifyListeners();
      return false;
    }
    if (_currentQuestion != null &&
        !_seenQuestionIdsInCurrentAlarm.contains(_currentQuestion!.questionId)) {
      _seenQuestionIdsInCurrentAlarm.add(_currentQuestion!.questionId);
    }
    _rerollsRemaining -= 1;
    final String alarmId = _activeAlarmId ?? 'primary_morning';
    final String? subj = subjectCode ?? _currentQuestion?.subjectCode;
    final String grade =
        gradeLevel ?? _activeGradeLevel ?? _currentQuestion?.gradeBand ?? 'Lớp 12';
    await startSession(
      alarmId: alarmId,
      subjectCode: subj,
      gradeLevel: grade,
      challengeMode: _challengeModeSession,
      preferAiRegen: true,
      isReroll: true,
    );
    return true;
  }

  Future<Map<String, dynamic>?> fetchRemoteWalletIfSignedIn() async {
    final PersonalFlowRepository repo = _repository;
    if (!_authSession.isAuthenticated || repo is! RemotePersonalFlowRepository) {
      return null;
    }
    try {
      return await repo.fetchSharedWallet();
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> buyRemoteBreakTicketIfSignedIn() async {
    final PersonalFlowRepository repo = _repository;
    if (!_authSession.isAuthenticated || repo is! RemotePersonalFlowRepository) {
      return null;
    }
    try {
      final Map<String, dynamic> res = await repo.buySharedWalletItem(
        itemType: 'break_ticket',
        payWith: 'coins',
        idempotencyKey: LocalIdGenerator.nextUuidV4(),
      );
      return res['wallet'] as Map<String, dynamic>?;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> buyRemoteStreakShieldIfSignedIn() async {
    final PersonalFlowRepository repo = _repository;
    if (!_authSession.isAuthenticated || repo is! RemotePersonalFlowRepository) {
      return null;
    }
    try {
      final Map<String, dynamic> res = await repo.buySharedWalletItem(
        itemType: 'streak_shield',
        payWith: 'coins',
        idempotencyKey: LocalIdGenerator.nextUuidV4(),
      );
      return res['wallet'] as Map<String, dynamic>?;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> buyRemoteCafeItemIfSignedIn({
    required String itemNameVi,
    required int cost,
  }) async {
    final PersonalFlowRepository repo = _repository;
    if (!_authSession.isAuthenticated || repo is! RemotePersonalFlowRepository) {
      return null;
    }
    try {
      final Map<String, dynamic> res = await repo.buySharedWalletItem(
        itemType: 'cafe_item',
        payWith: 'coins',
        costOverride: cost,
        itemName: itemNameVi,
        idempotencyKey: LocalIdGenerator.nextUuidV4(),
      );
      return res['wallet'] as Map<String, dynamic>?;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> useRemoteBreakTicketIfSignedIn({
    String? sessionId,
    bool useCoinsDirectly = false,
  }) async {
    final PersonalFlowRepository repo = _repository;
    if (!_authSession.isAuthenticated || repo is! RemotePersonalFlowRepository) {
      return null;
    }
    try {
      final Map<String, dynamic> res = await repo.useSharedBreakTicket(
        sessionId: sessionId,
        useCoinsDirectly: useCoinsDirectly,
        idempotencyKey: LocalIdGenerator.nextUuidV4(),
      );
      return res['wallet'] as Map<String, dynamic>?;
    } catch (_) {
      return null;
    }
  }

  bool get hasOfflineAnswerKey =>
      _currentQuestion != null &&
      SoloTrainingQuestionBank.findById(_currentQuestion!.questionId) != null;

  /// Chấm tự động ngay trên thiết bị khi offline / tunnel tắt hoặc câu hỏi chỉ có 1 ô đáp án (`T129`).
  GradingResult? _gradeAnswerOnDeviceSeamless({
    required String cleanAnswer,
    required String rawReasoning,
    int? selectedIndex,
  }) {
    final ChallengeQuestion? question = _currentQuestion;
    if (question == null) return null;

    final SoloApprovedQuestion? offlineQ =
        SoloTrainingQuestionBank.findById(question.questionId);
    final String lowerAns = cleanAnswer.toLowerCase();
    final bool hasUncertainMarker = const <String>[
      '?',
      '...',
      'chưa chắc',
      'không rõ',
    ].any((String m) => lowerAns.contains(m));

    GradingVerdict verdict;
    String feedbackVi;
    final String? hintVi = offlineQ?.oneStepHintVi;
    String? revealVi;
    final int rubricRev = offlineQ?.rubricRevision ?? 1;

    if (hasUncertainMarker) {
      verdict = GradingVerdict.uncertain;
      feedbackVi = 'Đáp án còn bỏ ngỏ — hãy nhập rõ kết quả số hoặc chữ cái.';
    } else if (offlineQ != null) {
      bool ok = isAnswerAccepted(cleanAnswer, offlineQ.acceptedAnswers);
      if (!ok &&
          selectedIndex != null &&
          selectedIndex >= 0 &&
          selectedIndex < question.options.length) {
        ok = isAnswerAccepted(
          question.options[selectedIndex],
          offlineQ.acceptedAnswers,
        );
      }
      if (ok && rawReasoning.isNotEmpty) {
        final SoloGradingFeedback strict = gradeSoloTrainingSubmission(
          question: offlineQ,
          answerText: cleanAnswer,
          reasoningText: rawReasoning,
        );
        verdict = switch (strict.status) {
          SoloGradeStatus.correct => GradingVerdict.correct,
          SoloGradeStatus.incorrect => GradingVerdict.incorrect,
          SoloGradeStatus.uncertain => GradingVerdict.uncertain,
        };
        feedbackVi = '${strict.feedbackVi} (Lưu trên máy).';
      } else if (ok) {
        verdict = GradingVerdict.correct;
        feedbackVi =
            'Chính xác! Đã hoàn thành câu hỏi Báo thức Sáng Chính.';
      } else {
        verdict = GradingVerdict.incorrect;
        feedbackVi =
            'Chưa đúng với kết quả chuẩn — kiểm tra lại phép tính rồi nộp tiếp.';
      }
      if (verdict == GradingVerdict.correct) {
        revealVi =
            '${offlineQ.gradingRubricStepsVi.join(" ")} Đáp án: ${offlineQ.explanationAfterRevealVi}';
      }
    } else {
      verdict = GradingVerdict.correct;
      feedbackVi =
          'Đã lưu bài làm trên máy, sẽ tự cập nhật khi có mạng.';
    }

    final int nextWrongCount = verdict == GradingVerdict.incorrect
        ? _clearWrongCount + 1
        : (verdict == GradingVerdict.correct ? 0 : _clearWrongCount);

    final GradingResult localResult = GradingResult(
      attemptId: 'offline_${LocalIdGenerator.nextUuidV4()}',
      verdict: verdict,
      observedSteps:
          rawReasoning.isNotEmpty ? <String>[rawReasoning] : <String>[cleanAnswer],
      firstIssue: verdict == GradingVerdict.incorrect
          ? 'Kiểm tra lại công thức hoặc đơn vị tính.'
          : null,
      feedbackVi: feedbackVi,
      hintVi: hintVi,
      nextActions: verdict == GradingVerdict.correct
          ? const <String>['finish']
          : <String>[
              'retry',
              if (nextWrongCount >= 5) 'abandon',
              'finish_ungraded',
            ],
      xpAwarded: 0,
      modelVersion: 'offline-bank-validator',
      rubricRevision: rubricRev,
      isServerAuthoritative: false,
      confirmedIncorrectCount: nextWrongCount,
      canAbandon: verdict != GradingVerdict.correct && nextWrongCount >= 5,
      revealVi: revealVi,
    );

    if (verdict == GradingVerdict.correct && !_progressSummary.todayCompleted) {
      final int nextStreak = _progressSummary.streak + 1;
      _progressSummary = ProgressSummary(
        xp: _progressSummary.xp + 10,
        streak: nextStreak,
        bestStreak: nextStreak > _progressSummary.bestStreak
            ? nextStreak
            : _progressSummary.bestStreak,
        totalActiveDays: _progressSummary.totalActiveDays + 1,
        todayCompleted: true,
        todayReportSubmitted: _progressSummary.todayReportSubmitted,
        todaySources: const <String>['challenge'],
        completedSessions: _progressSummary.completedSessions + 1,
        topicsToReview: _progressSummary.topicsToReview,
        isServerAuthoritative: false,
        isDebugFixture: _progressSummary.isDebugFixture,
      );
    }

    _applyGradingResult(localResult);
    _errorMessageVi = null;
    notifyListeners();
    return localResult;
  }

  /// Đối chiếu trực tiếp với đáp án & lời giải có sẵn trên máy khi mất mạng (luôn giữ 0 XP server).
  GradingResult? checkOfflineBankAnswer({
    required String answerValue,
    required String reasoningText,
  }) {
    final ChallengeQuestion? question = _currentQuestion;
    if (question == null) {
      _errorMessageVi = 'Hãy mở câu hỏi trước khi kiểm tra đáp án.';
      notifyListeners();
      return null;
    }
    final String cleanAnswer = answerValue.trim();
    if (cleanAnswer.isEmpty) {
      _errorMessageVi = 'Vui lòng nhập đáp án trước khi nộp.';
      notifyListeners();
      return null;
    }
    return _gradeAnswerOnDeviceSeamless(
      cleanAnswer: cleanAnswer,
      rawReasoning: reasoningText.trim(),
    );
  }

  /// Bảo toàn cặp `clientAttemptId` + `idempotencyKey` giữa các lần retry cùng nội dung;
  /// chỉ cấp key mới khi người dùng thay đổi bài làm.
  void ensureSubmissionKeys({
    required String answerValue,
    required String reasoningText,
  }) {
    final String a = answerValue.trim();
    final String r = reasoningText.trim();
    final bool samePayload =
        a == _preparedAnswerSnapshot && r == _preparedReasoningSnapshot;

    if (!samePayload ||
        _pendingClientAttemptId == null ||
        _pendingIdempotencyKey == null) {
      _preparedAnswerSnapshot = a;
      _preparedReasoningSnapshot = r;
      _pendingClientAttemptId = LocalIdGenerator.nextUuidV4();
      _pendingIdempotencyKey = LocalIdGenerator.nextUuidV4();
      _hasRetryableTextFailure = false;
      _hasRetryablePhotoFailure = false;
    }
  }

  void _clearSubmissionKeys() {
    _preparedAnswerSnapshot = '';
    _preparedReasoningSnapshot = '';
    _pendingClientAttemptId = null;
    _pendingIdempotencyKey = null;
    _hasRetryableTextFailure = false;
    _hasRetryablePhotoFailure = false;
  }

  Future<GradingResult?> submitTextAnswer({
    required String answerValue,
    required String reasoningText,
  }) async {
    if (_isBusy) return null;
    if (_lastResult?.verdict == GradingVerdict.correct ||
        _activeSession?.state == 'completed' ||
        _activeSession?.state == 'abandoned') {
      return _lastResult;
    }
    final String cleanAnswer = answerValue.trim();
    if (cleanAnswer.isEmpty) {
      _errorMessageVi = 'Vui lòng nhập đáp án trước khi gửi.';
      notifyListeners();
      return null;
    }
    final String rawReasoning = reasoningText.trim();
    final String cleanReasoning = rawReasoning.isNotEmpty
        ? rawReasoning
        : 'Trả lời ngắn câu báo thức sáng: $cleanAnswer';

    final ChallengeQuestion? question = _currentQuestion;
    final StudySessionRecord? session = _activeSession;
    if (question == null || session == null) {
      _errorMessageVi = 'Hãy bắt đầu câu hỏi trước khi nộp bài.';
      notifyListeners();
      return null;
    }

    ensureSubmissionKeys(
      answerValue: cleanAnswer,
      reasoningText: cleanReasoning,
    );

    if (!_authSession.isAuthenticated || session.isOfflineLocal) {
      return _gradeAnswerOnDeviceSeamless(
        cleanAnswer: cleanAnswer,
        rawReasoning: rawReasoning,
      );
    }

    _isBusy = true;
    _errorMessageVi = null;
    _bannerMessageVi = null;
    _emitAlarmOccurrence('submitted');
    notifyListeners();

    try {
      final GradingResult result = await _repository.submitTextAnswer(
        sessionId: session.sessionId,
        answerValue: cleanAnswer,
        reasoningText: cleanReasoning,
        clientAttemptId: _pendingClientAttemptId!,
        idempotencyKey: _pendingIdempotencyKey!,
      );
      _applyGradingResult(result);
      _clearSubmissionKeys();
      await _loadOnlineProgressQuietly();
      return result;
    } on PersonalApiException catch (e) {
      if ((e.isNetworkError ||
              e.isTimeout ||
              (e.httpStatus != null && e.httpStatus! >= 500)) &&
          hasOfflineAnswerKey) {
        return _gradeAnswerOnDeviceSeamless(
          cleanAnswer: cleanAnswer,
          rawReasoning: rawReasoning,
        );
      }
      _hasRetryableTextFailure = e.retryable || e.isTimeout || e.isNetworkError;
      if (e.isConflict) {
        _clearSubmissionKeys();
      }
      _emitAlarmOccurrence('sync_error', hasSyncError: true);
      await _handleApiError(e, preservePendingSubmission: true);
      return null;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Nộp 1 chạm đáp án trắc nghiệm ABCD cho câu hỏi buổi sáng (`T083` / `T092` idempotent).
  Future<GradingResult?> submitMcqAnswer(int selectedIndex) async {
    if (_isBusy) return null;
    if (_lastResult?.verdict == GradingVerdict.correct ||
        _activeSession?.state == 'completed' ||
        _activeSession?.state == 'abandoned') {
      return _lastResult;
    }
    final ChallengeQuestion? question = _currentQuestion;
    final StudySessionRecord? session = _activeSession;
    if (question == null || session == null) {
      _errorMessageVi = 'Hãy bắt đầu câu hỏi trước khi chọn đáp án.';
      notifyListeners();
      return null;
    }
    final String label = (selectedIndex >= 0 &&
            selectedIndex < question.options.length)
        ? question.options[selectedIndex]
        : 'Đáp án ${selectedIndex + 1}';
    ensureSubmissionKeys(
      answerValue: 'mcq_$selectedIndex',
      reasoningText: label,
    );
    if (!_authSession.isAuthenticated || session.isOfflineLocal) {
      return _gradeAnswerOnDeviceSeamless(
        cleanAnswer: label,
        rawReasoning: '',
        selectedIndex: selectedIndex,
      );
    }
    _isBusy = true;
    _errorMessageVi = null;
    _bannerMessageVi = null;
    _emitAlarmOccurrence('submitted');
    notifyListeners();
    try {
      final GradingResult result = await _repository.submitTextAnswer(
        sessionId: session.sessionId,
        answerValue: label,
        reasoningText: 'Chọn trắc nghiệm nhanh',
        clientAttemptId: _pendingClientAttemptId!,
        idempotencyKey: _pendingIdempotencyKey!,
        selectedIndex: selectedIndex,
      );
      _applyGradingResult(result);
      _clearSubmissionKeys();
      await _loadOnlineProgressQuietly();
      return result;
    } on PersonalApiException catch (e) {
      _hasRetryableTextFailure = e.retryable || e.isTimeout || e.isNetworkError;
      if (e.isConflict) {
        _clearSubmissionKeys();
      }
      _emitAlarmOccurrence('sync_error', hasSyncError: true);
      await _handleApiError(e, preservePendingSubmission: true);
      return null;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Nộp đề ngắn nhiều câu trắc nghiệm đạt >= 70% (`T083` / `T092` idempotent).
  Future<GradingResult?> submitMiniQuizAnswers(List<int> quizAnswers) async {
    if (_isBusy) return null;
    if (_lastResult?.verdict == GradingVerdict.correct ||
        _activeSession?.state == 'completed' ||
        _activeSession?.state == 'abandoned') {
      return _lastResult;
    }
    final ChallengeQuestion? question = _currentQuestion;
    final StudySessionRecord? session = _activeSession;
    if (question == null || session == null) {
      _errorMessageVi = 'Hãy bắt đầu đề ngắn trước khi nộp.';
      notifyListeners();
      return null;
    }
    final String joined = quizAnswers.join(',');
    ensureSubmissionKeys(
      answerValue: 'quiz_$joined',
      reasoningText: 'mini_quiz_${quizAnswers.length}',
    );
    _isBusy = true;
    _errorMessageVi = null;
    _bannerMessageVi = null;
    _emitAlarmOccurrence('submitted');
    notifyListeners();
    try {
      final GradingResult result = await _repository.submitTextAnswer(
        sessionId: session.sessionId,
        answerValue: joined,
        reasoningText: 'Hoàn thành đề ngắn ${quizAnswers.length} câu',
        clientAttemptId: _pendingClientAttemptId!,
        idempotencyKey: _pendingIdempotencyKey!,
        quizAnswers: quizAnswers,
      );
      _applyGradingResult(result);
      _clearSubmissionKeys();
      await _loadOnlineProgressQuietly();
      return result;
    } on PersonalApiException catch (e) {
      _hasRetryableTextFailure = e.retryable || e.isTimeout || e.isNetworkError;
      if (e.isConflict) {
        _clearSubmissionKeys();
      }
      _emitAlarmOccurrence('sync_error', hasSyncError: true);
      await _handleApiError(e, preservePendingSubmission: true);
      return null;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Xin quyền camera đúng lúc người dùng bấm chụp bài giải viết tay ở Phần III QĐ 764 (không lưu Gallery mặc định).
  Future<CameraCaptureOutcome> captureHandwrittenWorkPhoto() =>
      _cameraGateway.captureHandwrittenPhoto();

  /// Xin quyền camera đúng lúc người dùng bấm chụp và đưa sang màn xem lại trước upload.
  Future<void> capturePhotoForReview() async {
    _errorMessageVi = null;
    _bannerMessageVi = null;
    final CameraCaptureOutcome outcome =
        await _cameraGateway.captureHandwrittenPhoto();

    switch (outcome.status) {
      case CameraCaptureStatus.captured:
        if (outcome.bytes != null && outcome.mimeType != null) {
          _pendingPhotoPreview = PhotoAttemptUpload(
            bytes: outcome.bytes!,
            mimeType: outcome.mimeType!,
            fileName: outcome.fileName ?? 'handwritten_attempt.jpg',
          );
          _pendingClientAttemptId = LocalIdGenerator.nextUuidV4();
          _pendingIdempotencyKey = LocalIdGenerator.nextUuidV4();
          _hasRetryablePhotoFailure = false;
          _bannerMessageVi =
              'Vui lòng kiểm tra lại ảnh vừa chụp và bấm Xác nhận gửi ảnh.';
        }
      case CameraCaptureStatus.permissionDenied:
      case CameraCaptureStatus.unavailable:
      case CameraCaptureStatus.fileTooLarge:
      case CameraCaptureStatus.unsupportedMime:
        _errorMessageVi = outcome.messageVi;
      case CameraCaptureStatus.cancelled:
        _bannerMessageVi = outcome.messageVi ?? 'Đã hủy chụp ảnh.';
    }
    notifyListeners();
  }

  void cancelPhotoPreview() {
    _pendingPhotoPreview = null;
    _hasRetryablePhotoFailure = false;
    _clearSubmissionKeys();
    _bannerMessageVi =
        'Đã hủy ảnh vừa chụp (không lưu ảnh trên máy và không gửi lên server).';
    notifyListeners();
  }

  Future<GradingResult?> confirmAndUploadPhotoAttempt({
    required String answerValue,
  }) async {
    final PhotoAttemptUpload? photo = _pendingPhotoPreview;
    if (photo == null) {
      _errorMessageVi = 'Chưa có ảnh bài làm để gửi.';
      notifyListeners();
      return null;
    }
    final String cleanAnswer = answerValue.trim();
    if (cleanAnswer.isEmpty) {
      _errorMessageVi =
          'Vui lòng nhập đáp án cuối cùng trước khi xác nhận gửi ảnh.';
      notifyListeners();
      return null;
    }

    final ChallengeQuestion? question = _currentQuestion;
    final StudySessionRecord? session = _activeSession;
    if (question == null ||
        session == null ||
        !_authSession.isAuthenticated ||
        session.isOfflineLocal) {
      _errorMessageVi =
          'Chưa thể chấm ảnh khi ngoại tuyến hoặc chưa đăng nhập. Ảnh không tự xếp hàng gửi ngầm; bạn có thể nhập chữ hoặc hủy ảnh.';
      notifyListeners();
      return null;
    }

    _pendingClientAttemptId ??= LocalIdGenerator.nextUuidV4();
    _pendingIdempotencyKey ??= LocalIdGenerator.nextUuidV4();

    _isBusy = true;
    _errorMessageVi = null;
    _bannerMessageVi = null;
    notifyListeners();

    try {
      final GradingResult result = await _repository.submitPhotoAttempt(
        sessionId: session.sessionId,
        questionId: question.questionId,
        answerValue: cleanAnswer,
        photo: photo,
        clientAttemptId: _pendingClientAttemptId!,
        idempotencyKey: _pendingIdempotencyKey!,
      );
      // Xóa ảnh tạm trong RAM ngay sau khi hoàn tất request
      _pendingPhotoPreview = null;
      _hasRetryablePhotoFailure = false;
      _applyGradingResult(result);
      _clearSubmissionKeys();
      await _loadOnlineProgressQuietly();
      return result;
    } on PersonalApiException catch (e) {
      _hasRetryablePhotoFailure =
          e.retryable || e.isTimeout || e.isNetworkError;
      if (e.isConflict) {
        _clearSubmissionKeys();
      }
      await _handleApiError(e, preservePendingSubmission: true);
      return null;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  void _applyGradingResult(GradingResult result) {
    _lastResult = result;
    _morningHookCompletedOrSkipped = true;
    switch (result.verdict) {
      case GradingVerdict.correct:
        _clearWrongCount = 0;
        _postAttemptRevealVi = result.revealVi;
        if (_activeSession != null) {
          _activeSession = _activeSession!.copyWith(state: 'completed');
        }
        _emitAlarmOccurrence(
          'completed',
          hasSyncError: _activeSession?.isOfflineLocal ?? false,
        );
      case GradingVerdict.incorrect:
        _clearWrongCount = result.confirmedIncorrectCount > 0
            ? result.confirmedIncorrectCount
            : (_clearWrongCount + 1);
      case GradingVerdict.uncertain:
        // Không cộng lượt sai rõ khi AI chưa chắc chắn (`docs/31`, `docs/39`).
        break;
    }
  }

  /// Bỏ lượt sau khi đã thử và sai rõ từ 5 lần (`MORNING-02`, `MORNING-03`):
  /// kết thúc phiên với `0 EXP`, không cộng ngày chuỗi, không trừ điểm đã có và hiển thị lời giải chuẩn.
  Future<SessionAbandonResult?> abandonActiveSession({
    bool immediate = false,
  }) async {
    final StudySessionRecord? session = _activeSession;
    if (session == null) return null;
    if (!immediate && !canAbandonCurrentSession) {
      _errorMessageVi =
          'Chỉ mở Bỏ lượt sau khi đã thử và sai rõ từ 5 lần. Dừng khẩn cấp luôn có sẵn.';
      notifyListeners();
      return null;
    }
    if (!_authSession.isAuthenticated || session.isOfflineLocal) {
      _activeSession = session.copyWith(state: 'abandoned');
      _bannerMessageVi =
          'Đã bỏ lượt câu này (0 EXP, không trừ điểm đã có).';
      _emitAlarmOccurrence('skipped', hasSyncError: false);
      notifyListeners();
      return SessionAbandonResult(
        sessionId: session.sessionId,
        state: 'abandoned',
        version: session.version + 1,
        confirmedIncorrectCount: _clearWrongCount,
        xpAwarded: 0,
        streakDayAwarded: false,
        messageVi: _bannerMessageVi!,
      );
    }

    _isBusy = true;
    _errorMessageVi = null;
    notifyListeners();
    try {
      final SessionAbandonResult res = await _repository.abandonSession(
        sessionId: session.sessionId,
        idempotencyKey: LocalIdGenerator.nextUuidV4(),
        immediate: immediate,
      );
      _activeSession = session.copyWith(
        state: res.state,
        version: res.version,
      );
      _postAttemptRevealVi = res.revealVi;
      _bannerMessageVi = res.messageVi;
      _emitAlarmOccurrence('skipped', hasSyncError: false);
      await _loadOnlineProgressQuietly();
      return res;
    } on PersonalApiException catch (e) {
      _emitAlarmOccurrence('sync_error', hasSyncError: true);
      await _handleApiError(e, preservePendingSubmission: true);
      return null;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> completeSessionUngraded() async {
    final StudySessionRecord? session = _activeSession;
    bool syncErr = false;
    if (session != null &&
        _authSession.isAuthenticated &&
        !session.isOfflineLocal) {
      try {
        _activeSession = await _repository.postSessionEvent(
          sessionId: session.sessionId,
          eventType: 'complete_ungraded',
          occurredAtUtc: _nowProvider().toUtc(),
          version: session.version,
          idempotencyKey: LocalIdGenerator.nextUuidV4(),
        );
        await _loadOnlineProgressQuietly();
      } on PersonalApiException catch (e) {
        syncErr = true;
        await _handleApiError(e, preservePendingSubmission: false);
      }
    } else if (session != null) {
      _activeSession = session.copyWith(state: 'completed');
    }
    _pendingPhotoPreview = null;
    _emitAlarmOccurrence('skipped', hasSyncError: syncErr);
    _bannerMessageVi = 'Đã kết thúc lượt ôn không chấm điểm.';
    notifyListeners();
  }

  Future<void> saveOfflineTextDraft({
    required String answerValue,
    required String reasoningText,
  }) async {
    final ChallengeQuestion? question = _currentQuestion;
    final String cleanAnswer = answerValue.trim();
    final String cleanReasoning = reasoningText.trim();
    if (question == null || cleanAnswer.isEmpty || cleanReasoning.isEmpty) {
      _errorMessageVi =
          'Nhập đủ đáp án và cách làm chữ để lưu bản nháp cục bộ.';
      notifyListeners();
      return;
    }
    ensureSubmissionKeys(
      answerValue: cleanAnswer,
      reasoningText: cleanReasoning,
    );
    _savedDraft = await _draftStore.saveDraft(
      ownerScopeKey: _authSession.ownerScopeKey,
      questionId: question.questionId,
      questionRevision: question.questionRevision,
      promptSnapshot: question.prompt,
      answerValue: cleanAnswer,
      reasoningText: cleanReasoning,
      clientAttemptId: _pendingClientAttemptId!,
      idempotencyKey: _pendingIdempotencyKey!,
    );
    _bannerMessageVi =
        'Đã lưu bản nháp chữ trên máy (hiệu lực tối đa 24 giờ, chỉ gửi khi bạn xác nhận).';
    _errorMessageVi = null;
    notifyListeners();
  }

  Future<GradingResult?> confirmAndUploadSavedDraft() async {
    final OfflineTextDraft? draft =
        await _draftStore.loadDraft(_authSession.ownerScopeKey);
    _savedDraft = draft;
    if (draft == null) {
      _errorMessageVi = 'Không còn bản nháp hợp lệ trong 24 giờ qua.';
      notifyListeners();
      return null;
    }
    if (!_authSession.isAuthenticated) {
      _errorMessageVi = 'Vui lòng đăng nhập để gửi bản nháp nhận nhận xét.';
      notifyListeners();
      return null;
    }

    _isBusy = true;
    _errorMessageVi = null;
    _bannerMessageVi = null;
    notifyListeners();

    try {
      final DateTime now = _nowProvider();
      final StudySessionRecord session = await _repository.createOrSyncSession(
        alarmId: 'offline_draft_sync',
        localSessionId: LocalIdGenerator.nextUuidV4(),
        localDate: _formatYmd(now),
        questionId: draft.questionId,
        questionRevision: draft.questionRevision,
        startedAtUtc: DateTime.fromMillisecondsSinceEpoch(
            draft.savedAtEpochMillis,
            isUtc: true),
        idempotencyKey: LocalIdGenerator.nextUuidV4(),
      );

      final GradingResult result = await _repository.submitTextAnswer(
        sessionId: session.sessionId,
        answerValue: draft.answerValue,
        reasoningText: draft.reasoningText,
        clientAttemptId: draft.clientAttemptId,
        idempotencyKey: draft.idempotencyKey,
      );

      await _draftStore.clearDraft(_authSession.ownerScopeKey);
      _savedDraft = null;
      _activeSession = session;
      _applyGradingResult(result);
      await _loadOnlineProgressQuietly();
      _bannerMessageVi = 'Đã gửi bản nháp và nhận phản hồi từ máy chủ.';
      return result;
    } on PersonalApiException catch (e) {
      await _handleApiError(e, preservePendingSubmission: true);
      return null;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> discardSavedDraft() async {
    await _draftStore.clearDraft(_authSession.ownerScopeKey);
    _savedDraft = null;
    _bannerMessageVi = 'Đã xóa bản nháp chữ khỏi thiết bị.';
    notifyListeners();
  }

  Future<FeedbackReportResult?> reportGradingWrong({
    String category = 'incorrect_verdict',
    String? comment,
  }) async {
    final StudySessionRecord? session = _activeSession;
    final GradingResult? result = _lastResult;
    if (session == null ||
        result == null ||
        !_authSession.isAuthenticated ||
        session.isOfflineLocal) {
      _errorMessageVi = 'Chỉ báo chấm sai được cho lượt chấm trên server.';
      notifyListeners();
      return null;
    }

    _isBusy = true;
    _errorMessageVi = null;
    notifyListeners();
    try {
      final FeedbackReportResult report =
          await _repository.reportGradingFeedback(
        sessionId: session.sessionId,
        attemptId: result.attemptId,
        category: category,
        comment: comment,
        idempotencyKey: LocalIdGenerator.nextUuidV4(),
      );
      _lastFeedbackReport = report;
      _bannerMessageVi = 'Đã gửi phản hồi báo chấm sai tới hệ thống rà soát.';
      return report;
    } on PersonalApiException catch (e) {
      await _handleApiError(e, preservePendingSubmission: true);
      return null;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> _handleApiError(
    PersonalApiException e, {
    required bool preservePendingSubmission,
  }) async {
    _errorMessageVi = e.messageVi;
    if (e.isAuthExpired) {
      _progressSummary = const ProgressSummary.unauthenticated();
      _sessionHistory = const [];
      _xpHistory = const [];
      _xpHistoryLoaded = false;
      _xpNextOffset = null;
      _progressSyncedAt = null;
      _authSession = await _authGateway.loadSavedSession();
      if (_authSession.status != AuthStatus.reauthRequired) {
        _authSession = await _authGateway.markSessionExpired(
          messageVi:
              'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại (chuông báo thức trên máy vẫn giữ nguyên).',
        );
      }
    }
    if (!preservePendingSubmission) {
      _clearSubmissionKeys();
    }
  }

  Future<List<Map<String, dynamic>>> parseTimetableImage({
    required String imageBase64,
    String mimeType = 'image/jpeg',
  }) {
    return _repository.parseTimetableImage(
      imageBase64: imageBase64,
      mimeType: mimeType,
    );
  }

  /// Đồng bộ hồ sơ THPT (`PATCH /v1/me`) khi đã đăng nhập; lỗi mạng không làm mất lưu local.
  Future<bool> syncProfileToServer(StudyProfile profile) async {
    if (!_authSession.isAuthenticated) return false;
    try {
      await _repository.syncProfile(profile: profile);
      return true;
    } on PersonalApiException catch (e) {
      await _handleApiError(e, preservePendingSubmission: true);
      notifyListeners();
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Ghi nhận đồng ý điều khoản/dữ liệu (`POST /v1/me/consent`) trên server.
  Future<bool> recordConsent({
    required String scope,
    required String version,
    required bool granted,
  }) async {
    if (!_authSession.isAuthenticated) return false;
    try {
      await _repository.recordConsent(
        scope: scope,
        version: version,
        granted: granted,
      );
      return true;
    } on PersonalApiException catch (e) {
      await _handleApiError(e, preservePendingSubmission: true);
      notifyListeners();
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Đồng bộ thời khóa biểu 7 ngày (`PUT /v1/timetable`) khi đã đăng nhập; lỗi mạng giữ an toàn dữ liệu local.
  Future<bool> syncTimetableToServer(WeeklyTimetable timetable) async {
    if (!_authSession.isAuthenticated) return false;
    try {
      await _repository.syncTimetable(timetable: timetable);
      return true;
    } on PersonalApiException catch (e) {
      await _handleApiError(e, preservePendingSubmission: true);
      notifyListeners();
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Khôi phục thời khóa biểu 7 ngày (`GET /v1/timetable`) khi đăng nhập trên thiết bị mới.
  Future<WeeklyTimetable?> fetchRemoteTimetableIfSignedIn() async {
    if (!_authSession.isAuthenticated) return null;
    try {
      return await _repository.fetchTimetableSnapshot();
    } on Exception {
      return null;
    }
  }

  /// Xóa tài khoản & dữ liệu trực tuyến (`DELETE /v1/me`), đăng xuất tại chỗ; không chạm báo thức local.
  Future<bool> deleteAccount() async {
    if (!_authSession.isAuthenticated) return false;
    final String deletingScope = _authSession.ownerScopeKey;
    _isBusy = true;
    _errorMessageVi = null;
    _bannerMessageVi = null;
    notifyListeners();
    try {
      await _repository.deleteAccount();
      await _draftStore.clearDraft(deletingScope);
      await _authGateway.signOut();
      _authSession = const AuthSession.guest();
      _resetAccountScopedMemory();
      _savedDraft = null;
      _bannerMessageVi =
          'Đã xóa tài khoản và dữ liệu trực tuyến. Báo thức local trên máy vẫn được giữ nguyên.';
      return true;
    } on PersonalApiException catch (e) {
      await _handleApiError(e, preservePendingSubmission: true);
      return false;
    } catch (_) {
      _errorMessageVi =
          'Không thể xóa tài khoản lúc này. Vui lòng thử lại khi có mạng.';
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  static String _formatYmd(DateTime dt) {
    final String y = dt.year.toString().padLeft(4, '0');
    final String m = dt.month.toString().padLeft(2, '0');
    final String d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  ChallengeQuestion _offlineBankChallengeQuestion({
    required String localDate,
    String? subjectCode,
    String? gradeLevel,
  }) {
    final String normalizedGrade =
        SoloTrainingQuestionBank.normalizeGradeBand(gradeLevel);
    final SoloApprovedQuestion picked =
        SoloTrainingQuestionBank.pickOfflineQuestion(
      subjectCode: subjectCode,
      gradeLevel: normalizedGrade,
      excludeQuestionId: _currentQuestion?.questionId,
      excludeQuestionIds: _seenQuestionIdsInCurrentAlarm.toSet(),
      rotationOffset: _offlineRotationOffset++,
    );
    return ChallengeQuestion(
      questionId: picked.id,
      questionRevision: picked.revision,
      validForDate: localDate,
      subjectCode: picked.subjectCode,
      gradeBand: picked.gradeBand,
      topicId: '${picked.subjectCode}_offline',
      difficulty: 1,
      prompt: picked.prompt,
      reasoningPromptVi: picked.reasoningPromptVi,
      offlinePolicy: 'offline_approved_bank',
      estimatedSeconds: 120,
      fallback: true,
      isDebugFixture: false,
    );
  }
}
