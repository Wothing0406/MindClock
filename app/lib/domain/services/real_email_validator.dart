/// Bộ kiểm tra email thật phía client khớp chuẩn backend MindClock.
///
/// Chặn lỗi cú pháp, lỗi gõ nhầm phổ biến (@gmail.con, @gmai.com...) và các
/// tên miền email rác dùng một lần (mailinator, tempmail, 10minutemail, yopmail...).
class RealEmailValidator {
  RealEmailValidator._();

  static final RegExp _emailRegex = RegExp(
    r'^[a-z0-9](?:[a-z0-9._+-]{0,62}[a-z0-9])?@[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?(?:\.[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?)*\.[a-z]{2,24}$',
  );

  static const Set<String> disposableDomains = <String>{
    '0-mail.com',
    '10minutemail.com',
    '10minutemail.net',
    '33mail.com',
    'burnermail.io',
    'crazymailing.com',
    'dispostable.com',
    'dropmail.me',
    'emailfake.com',
    'emailondeck.com',
    'fakeinbox.com',
    'fakemail.net',
    'getairmail.com',
    'getnada.com',
    'guerrillamail.com',
    'guerrillamail.net',
    'guerrillamail.org',
    'harakirimail.com',
    'inboxbear.com',
    'incognitomail.org',
    'mailcatch.com',
    'maildrop.cc',
    'mailinator.com',
    'mailnesia.com',
    'mintemail.com',
    'moakt.com',
    'mohmal.com',
    'mytemp.email',
    'sharklasers.com',
    'spambog.com',
    'spamgourmet.com',
    'temp-mail.io',
    'temp-mail.org',
    'tempail.com',
    'tempmail.com',
    'tempmailo.com',
    'tempr.email',
    'throwawaymail.com',
    'trash-mail.com',
    'trashmail.com',
    'trashmail.net',
    'wegwerfemail.de',
    'yopmail.com',
    'yopmail.fr',
    'yopmail.net',
  };

  static const Map<String, String> commonTypos = <String, String>{
    'gmai.com': 'gmail.com',
    'gmial.com': 'gmail.com',
    'gmal.com': 'gmail.com',
    'gmail.con': 'gmail.com',
    'gmail.cm': 'gmail.com',
    'gmail.co': 'gmail.com',
    'gnail.com': 'gmail.com',
    'yaho.com': 'yahoo.com',
    'yahoo.con': 'yahoo.com',
    'hotmai.com': 'hotmail.com',
    'hotmail.con': 'hotmail.com',
    'outlok.com': 'outlook.com',
    'outlook.con': 'outlook.com',
    'iclod.com': 'icloud.com',
    'icloud.con': 'icloud.com',
  };

  /// Trả `null` nếu hợp lệ, hoặc thông báo lỗi tiếng Việt ngắn gọn.
  static String? validate(String rawEmail) {
    final String email = rawEmail.trim().toLowerCase();
    if (email.isEmpty || email.contains('..') || !_emailRegex.hasMatch(email)) {
      return 'Vui lòng nhập địa chỉ email hợp lệ (VD: tenban@gmail.com).';
    }
    final String domain = email.split('@').last;
    final String? suggested = commonTypos[domain];
    if (suggested != null) {
      return 'Tên miền "@$domain" có vẻ bị gõ nhầm. Ý bạn là "@$suggested"?';
    }
    if (domain.endsWith('.invalid') ||
        domain.endsWith('.local') ||
        domain.endsWith('.localhost')) {
      return 'Không chấp nhận email dùng một lần hoặc email rác. Vui lòng dùng email thật.';
    }
    final List<String> parts = domain.split('.');
    for (int i = 0; i < parts.length - 1; i++) {
      final String suffix = parts.sublist(i).join('.');
      if (disposableDomains.contains(suffix)) {
        return 'Không chấp nhận email dùng một lần hoặc email rác. Vui lòng dùng email thật.';
      }
    }
    return null;
  }
}
