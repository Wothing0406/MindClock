import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../data/services/personal_api_client.dart';
import '../../../../domain/models/auth_session.dart';
import '../../../core/theme/mindclock_theme.dart';
import '../../../core/widgets/mindclock_cards.dart';
import '../../../core/widgets/mindclock_icon.dart';
import '../../../core/widgets/mindclock_pressable.dart';
import '../view_models/personal_flow_view_model.dart';

class AccountAuthCard extends StatefulWidget {
  const AccountAuthCard({
    super.key,
    required this.viewModel,
  });

  final PersonalFlowViewModel viewModel;

  @override
  State<AccountAuthCard> createState() => _AccountAuthCardState();
}

class _AccountAuthCardState extends State<AccountAuthCard> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _verifyOtpController = TextEditingController();
  bool _isSignUp = false;
  bool _verifyBusy = false;
  bool? _emailVerifiedState;
  String? _verifyNoticeVi;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _verifyOtpController.dispose();
    super.dispose();
  }

  Future<void> _sendVerificationCode(String token) async {
    if (_verifyBusy || token.isEmpty) return;
    setState(() {
      _verifyBusy = true;
      _verifyNoticeVi = null;
    });
    final HttpClient client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 8);
    try {
      final Uri uri = Uri.parse(
        '${PersonalApiClient.effectiveBaseUrlString}/v1/auth/email/send-verification',
      );
      final HttpClientRequest req = await client.postUrl(uri);
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      req.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      final HttpClientResponse res = await req.close();
      final String raw = await utf8.decodeStream(res);
      final Object? decoded = raw.isNotEmpty ? jsonDecode(raw) : null;
      if (!mounted) return;
      if (decoded is Map<String, dynamic>) {
        if (decoded['alreadyVerified'] == true) {
          setState(() {
            _emailVerifiedState = true;
            _verifyNoticeVi = 'Hộp thư đã được xác thực.';
          });
          return;
        }
        final String? instant =
            (decoded['instantVerifyCode'] ?? decoded['devPreviewCode']) as String?;
        if (instant != null && instant.trim().length == 6) {
          _verifyOtpController.text = instant.trim();
        }
        setState(() {
          _verifyNoticeVi = (decoded['messageVi'] as String?) ??
              'Đã cấp mã xác thực 6 số.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _verifyNoticeVi = 'Chưa gửi được mã lúc này. Bạn thử lại nhé.');
      }
    } finally {
      client.close(force: true);
      if (mounted) setState(() => _verifyBusy = false);
    }
  }

  Future<void> _confirmVerificationCode(String token) async {
    final String code = _verifyOtpController.text.trim();
    if (_verifyBusy || token.isEmpty || code.length != 6) return;
    setState(() {
      _verifyBusy = true;
      _verifyNoticeVi = null;
    });
    final HttpClient client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 8);
    try {
      final Uri uri = Uri.parse(
        '${PersonalApiClient.effectiveBaseUrlString}/v1/auth/email/verify',
      );
      final HttpClientRequest req = await client.postUrl(uri);
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      req.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      req.write(jsonEncode(<String, dynamic>{'code': code}));
      final HttpClientResponse res = await req.close();
      final String raw = await utf8.decodeStream(res);
      final Object? decoded = raw.isNotEmpty ? jsonDecode(raw) : null;
      if (!mounted) return;
      if (res.statusCode >= 200 && res.statusCode < 300) {
        setState(() {
          _emailVerifiedState = true;
          _verifyNoticeVi = 'Đã xác thực hộp thư thành công!';
        });
      } else if (decoded is Map<String, dynamic>) {
        setState(() {
          _verifyNoticeVi = 'Mã 6 số chưa đúng hoặc đã hết hạn.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _verifyNoticeVi = 'Chưa xác nhận được mã lúc này.');
      }
    } finally {
      client.close(force: true);
      if (mounted) setState(() => _verifyBusy = false);
    }
  }

  Future<void> _submit() async {
    final String email = _emailController.text.trim();
    final String password = _passwordController.text;
    final bool ok = _isSignUp
        ? await widget.viewModel.signUp(email: email, password: password)
        : await widget.viewModel.signIn(email: email, password: password);
    if (ok) {
      _passwordController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    final AuthSession session = widget.viewModel.authSession;

    return MindClockCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: mc.space8,
            runSpacing: mc.space8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text('Tài khoản MindClock', style: mc.sectionTitleStyle),
              if (widget.viewModel.isDebugFixture)
                const MindClockStatusPill(
                  label: 'Chế độ thử nghiệm',
                  accentWarm: true,
                ),
            ],
          ),
          SizedBox(height: mc.space8),
          if (session.status == AuthStatus.reauthRequired) ...<Widget>[
            MindClockNoticeBanner(
              message: session.statusMessageVi ??
                  'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại để tiếp tục đồng bộ.',
            ),
            SizedBox(height: mc.space12),
          ],
          if (session.isAuthenticated) ...<Widget>[
            Text(
              'Đang đăng nhập: ${session.email ?? session.uid}',
              key: const ValueKey<String>('auth-logged-in-email'),
              style: mc.bodyStrongStyle,
            ),
            SizedBox(height: mc.space4),
            Text(
              'Tiến độ học tập và lịch sử được lưu riêng cho tài khoản này.',
              style: mc.captionStyle,
            ),
            if (!widget.viewModel.isDebugFixture &&
                _emailVerifiedState != true &&
                (session.idToken?.isNotEmpty ?? false)) ...<Widget>[
              SizedBox(height: mc.space12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      key: const ValueKey<String>('auth-verify-otp-field'),
                      controller: _verifyOtpController,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      decoration: const InputDecoration(
                        labelText: 'Mã xác thực 6 số',
                        counterText: '',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  SizedBox(width: mc.space8),
                  MindClockButton(
                    key: const ValueKey<String>('auth-send-verify-btn'),
                    label: 'Lấy mã',
                    expand: false,
                    variant: MindClockButtonVariant.subtle,
                    onPressed: _verifyBusy
                        ? null
                        : () => _sendVerificationCode(session.idToken!),
                  ),
                  SizedBox(width: mc.space8),
                  MindClockButton(
                    key: const ValueKey<String>('auth-confirm-verify-btn'),
                    label: 'Xác nhận',
                    expand: false,
                    onPressed: _verifyBusy
                        ? null
                        : () => _confirmVerificationCode(session.idToken!),
                  ),
                ],
              ),
            ],
            if (_verifyNoticeVi != null) ...<Widget>[
              SizedBox(height: mc.space8),
              MindClockNoticeBanner(
                message: _verifyNoticeVi!,
                isWarm: _emailVerifiedState != true,
              ),
            ],
            SizedBox(height: mc.space12),
            MindClockButton(
              key: const ValueKey<String>('auth-sign-out-button'),
              label: 'Đăng xuất',
              icon: MindClockIconKind.user,
              variant: MindClockButtonVariant.secondary,
              onPressed: widget.viewModel.isBusy
                  ? null
                  : () => widget.viewModel.signOut(),
            ),
          ] else ...<Widget>[
            Text(
              'Đăng nhập bằng email để đồng bộ câu hỏi, chấm bài và XP của bạn.',
              style: mc.captionStyle,
            ),
            SizedBox(height: mc.space12),
            TextField(
              key: const ValueKey<String>('auth-email-field'),
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: mc.space12),
            TextField(
              key: const ValueKey<String>('auth-password-field'),
              controller: _passwordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Mật khẩu',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: mc.space12),
            Wrap(
              spacing: mc.space8,
              runSpacing: mc.space8,
              children: <Widget>[
                MindClockPressable(
                  key: const ValueKey<String>('auth-mode-toggle'),
                  onPressed: () => setState(() => _isSignUp = !_isSignUp),
                  semanticLabel: _isSignUp
                      ? 'Chuyển sang đăng nhập'
                      : 'Chuyển sang tạo tài khoản',
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: mc.space12,
                      vertical: mc.space8,
                    ),
                    decoration: BoxDecoration(
                      color: mc.paper,
                      borderRadius: BorderRadius.circular(mc.radiusChip),
                      border: Border.all(color: mc.outline),
                    ),
                    child: Text(
                      _isSignUp
                          ? 'Đã có tài khoản? Đăng nhập'
                          : 'Chưa có tài khoản? Tạo mới',
                      style: mc.chipLabelStyle,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: mc.space12),
            MindClockButton(
              key: const ValueKey<String>('auth-submit-button'),
              label: _isSignUp ? 'Tạo tài khoản online' : 'Đăng nhập online',
              icon: MindClockIconKind.user,
              onPressed: widget.viewModel.isBusy ? null : _submit,
            ),
            SizedBox(height: mc.space8),
            MindClockButton(
              key: const ValueKey<String>('account-card-google-btn'),
              label: 'Tiếp tục với Google',
              variant: MindClockButtonVariant.secondary,
              onPressed: widget.viewModel.isBusy
                  ? null
                  : () => widget.viewModel.signInWithGoogle(),
            ),
          ],
          if (widget.viewModel.errorMessageVi != null &&
              !session.isAuthenticated) ...<Widget>[
            SizedBox(height: mc.space12),
            MindClockNoticeBanner(
              message: widget.viewModel.errorMessageVi!,
            ),
          ],
        ],
      ),
    );
  }
}
