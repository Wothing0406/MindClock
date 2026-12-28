from __future__ import annotations

from datetime import datetime, timedelta, timezone
import hashlib
import hmac
import os
import re
from urllib.parse import quote

import jwt

from app.config import IosWebApiSettings

LOCAL_AUTH_ISSUER = 'mindclock-local-auth'
ACCESS_COOKIE_NAME = 'mc_ios_access'
REFRESH_COOKIE_NAME = 'mc_ios_refresh'

_EMAIL_RE = re.compile(
    r'^[a-z0-9](?:[a-z0-9._+-]{0,62}[a-z0-9])?@[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?(?:\.[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?)*\.[a-z]{2,24}$'
)

_JARGON_PATTERNS: tuple[re.Pattern[str], ...] = (
    re.compile(r'Nguồn\s*:[^·\n]+', re.IGNORECASE),
    re.compile(r'Gemini[^·\n)]*', re.IGNORECASE),
    re.compile(r'Khuôn\s*mẫu[^·\n)]*', re.IGNORECASE),
    re.compile(r'VNHSGE[-A-Za-z0-9_]*', re.IGNORECASE),
    re.compile(r'(?:Chuẩn\s*)?(?:QĐ\s*764|764/QĐ(?:-BGDĐT)?|GDPT\s*2018|Chuẩn\s*Đề\s*Mới)', re.IGNORECASE),
    re.compile(r'\b(?:MULTIPLE_CHOICE|MULTIPLE CHOICE|TRUE_FALSE_4|TRUE_FALSE|SHORT_ANSWER)\b', re.IGNORECASE),
    re.compile(r'Bậc\s*\d\s*/\s*\d\s*[·:-]?\s*', re.IGNORECASE),
    re.compile(r'\bLv\.?\s*\d+\b', re.IGNORECASE),
    re.compile(r'\bBoss\s*(?:Cấp\s*\d+)?\b', re.IGNORECASE),
    re.compile(r'^\s*\[[^\]]*(?:thực\s*tiễn|ôn\s*tập|điểm|cấp\s*độ|lv\.)[^\]]*\]\s*', re.IGNORECASE),
    re.compile(r'\(?\s*(?:tối\s*đa|<=|≤)\s*4\s*ký\s*tự\s*\)?', re.IGNORECASE),
    re.compile(r'\b(?:Nhận\s*biết|Thông\s*hiểu|Vận\s*dụng\s*cao|Vận\s*dụng)\b(?:\s*[–-]\s*(?:Nhận\s*biết|Thông\s*hiểu|Vận\s*dụng\s*cao|Vận\s*dụng))?', re.IGNORECASE),
)

SUBJECT_NAMES_VI: dict[str, str] = {
    'TOAN': 'Toán',
    'VAT_LY': 'Vật lí',
    'HOA_HOC': 'Hóa học',
    'SINH_HOC': 'Sinh học',
    'NGU_VAN': 'Ngữ văn',
    'TIENG_ANH': 'Tiếng Anh',
    'LICH_SU': 'Lịch sử',
    'DIA_LY': 'Địa lí',
    'TIN_HOC': 'Tin học',
    'GDKT_PL': 'Kinh tế & Pháp luật',
    'CONG_NGHE_CN': 'Công nghệ (Công nghiệp)',
    'CONG_NGHE_NN': 'Công nghệ (Nông nghiệp)',
    'AUTO': 'Tự động theo TKB',
}


def subject_label_vi(code: str) -> str:
    clean = (code or 'TOAN').strip().upper()
    if clean in {'CONG_NGHE', 'TECHNOLOGY', 'TECHNOLOGY_IND'}:
        clean = 'CONG_NGHE_CN'
    elif clean == 'TECHNOLOGY_AGRI':
        clean = 'CONG_NGHE_NN'
    return SUBJECT_NAMES_VI.get(clean, 'Toán')


def repair_corrupted_latex(raw: str) -> str:
    if not raw:
        return ''
    s = raw
    # 1. Phục hồi lệnh LaTeX bị JSON decode thành ký tự điều khiển (\f, \t, \b, \r)
    s = re.sub(r'\x0c(rac|orall|lat)', r'\\f\1', s)
    s = re.sub(r'\x09(ext|imes|o\b|an\b|heta|au|riangle|frac|extbf|extrm|op)', r'\\t\1', s)
    s = re.sub(r'\x08(eta|inom|egin|ar|oldsymbol|igg?)', r'\\b\1', s)
    s = re.sub(r'\x0d(ightarrow|ightleftharpoons|ight|ho|floor|ceil)', r'\\r\1', s)
    # 2. Ghép lại trường hợp \f bị tách xuống dòng trong biểu thức $...$ trước "rac{"
    s = re.sub(r'(\$[^$\n]*?)\s*\r?\n\s*(rac\s*\{)', r'\1 \\f\2', s)
    # 3. Phục hồi chuỗi đã bị mất backslash trong DB cũ (rac{, ext{, imes, ightarrow...)
    s = re.sub(r'(^|[^\\A-Za-z])rac(?=\s*\{)', r'\1\\frac', s)
    s = re.sub(r'(^|[^\\A-Za-z])ext(?=\s*\{)', r'\1\\text', s)
    s = re.sub(r'(^|[^\\A-Za-z])imes(?=\s*[\dA-Za-z(\\-])', r'\1\\times ', s)
    s = re.sub(r'(\d)\s*imes(?=\s*\d)', r'\1 \\times ', s)
    s = re.sub(r'(^|[^\\A-Za-z])ightarrow\b', r'\1\\rightarrow', s)
    s = re.sub(r'(^|[^\\A-Za-z])ightleftharpoons\b', r'\1\\rightleftharpoons', s)
    return s


def clean_student_text(raw: str | None) -> str:
    txt = repair_corrupted_latex(raw or '').strip()
    if not txt:
        return ''
    for pat in _JARGON_PATTERNS:
        txt = pat.sub('', txt)
    for _ in range(4):
        txt = re.sub(
            r'\s*\([^()]*(?:điểm|bám sát|tuần học|phần\s+[i123]|gemini|vnhsge|khuôn\s*mẫu)[^()]*\)',
            '',
            txt,
            flags=re.IGNORECASE,
        )
        txt = re.sub(r'\(\s*[·,–-]?\s*\)', '', txt)
    txt = re.sub(r'^Chuyên\s*đề\s*:\s*', '', txt, flags=re.IGNORECASE)
    txt = re.sub(r'(?:\s*[·•–-]\s*){2,}', ' · ', txt)
    txt = txt.strip(' ·•–-,')
    txt = re.sub(r'[^\S\n]{2,}', ' ', txt)
    return re.sub(r'\n{3,}', '\n\n', txt).strip()


def normalize_email(raw: str) -> str:
    return raw.strip().lower()


COMMON_EMAIL_TYPOS: dict[str, str] = {
    'gmai.com': 'gmail.com',
    'gmial.com': 'gmail.com',
    'gmal.com': 'gmail.com',
    'gmail.con': 'gmail.com',
    'gmail.cm': 'gmail.com',
    'gnail.com': 'gmail.com',
    'yaho.com': 'yahoo.com',
    'yahoo.con': 'yahoo.com',
    'hotmai.com': 'hotmail.com',
    'hotmail.con': 'hotmail.com',
    'outlok.com': 'outlook.com',
    'outlook.con': 'outlook.com',
    'iclod.com': 'icloud.com',
    'icloud.con': 'icloud.com',
}

DISPOSABLE_EMAIL_DOMAINS: frozenset[str] = frozenset({
    '0-mail.com', '10minutemail.com', '10minutemail.net', '33mail.com',
    'burnermail.io', 'dispostable.com', 'dropmail.me', 'emailfake.com',
    'fakeinbox.com', 'fakemail.net', 'getairmail.com', 'getnada.com',
    'guerrillamail.com', 'guerrillamail.net', 'mailcatch.com', 'maildrop.cc',
    'mailinator.com', 'mailnesia.com', 'mohmal.com', 'mytemp.email',
    'sharklasers.com', 'temp-mail.io', 'temp-mail.org', 'tempail.com',
    'tempmail.com', 'tempr.email', 'throwawaymail.com', 'trash-mail.com',
    'trashmail.com', 'yopmail.com', 'yopmail.fr', 'yopmail.net',
})


def is_valid_email(email: str) -> bool:
    return '..' not in email and bool(_EMAIL_RE.match(email))


def validate_real_email_vi(email: str) -> tuple[bool, str, str | None]:
    if not is_valid_email(email):
        return False, 'INVALID_EMAIL', 'Vui lòng nhập email hợp lệ (VD: ten@gmail.com).'
    domain = email.rsplit('@', 1)[1]
    if domain in COMMON_EMAIL_TYPOS:
        suggest = COMMON_EMAIL_TYPOS[domain]
        return (
            False,
            'INVALID_EMAIL_TYPO',
            f'Tên miền "@{domain}" có vẻ gõ nhầm. Ý bạn là "@{suggest}"?',
        )
    parts = domain.split('.')
    for i in range(max(1, len(parts) - 1)):
        if '.'.join(parts[i:]) in DISPOSABLE_EMAIL_DOMAINS:
            return (
                False,
                'DISPOSABLE_EMAIL',
                'Vui lòng dùng địa chỉ email cá nhân đang hoạt động.',
            )
    return True, '', None


def normalize_selected_subjects(codes: list[str] | None) -> list[str]:
    valid: list[str] = []
    for raw in codes or []:
        c = (raw or '').strip().upper()
        if c in SUBJECT_NAMES_VI and c not in valid:
            valid.append(c)
    return valid or ['TOAN', 'VAT_LY', 'HOA_HOC']


def validate_password_strength(pw: str) -> tuple[bool, str | None]:
    if len(pw) < 8:
        return False, 'Mật khẩu cần ít nhất 8 ký tự.'
    if not any('A' <= c <= 'Z' for c in pw):
        return False, 'Mật khẩu cần có ít nhất 1 chữ in hoa (A–Z).'
    if not any('a' <= c <= 'z' for c in pw):
        return False, 'Mật khẩu cần có ít nhất 1 chữ thường (a–z).'
    if not any('0' <= c <= '9' for c in pw):
        return False, 'Mật khẩu cần có ít nhất 1 chữ số (0–9).'
    if not any(c in '!@#$%^&*(),.?":{}|<>_-+=[]\\/~`' for c in pw):
        return False, 'Mật khẩu cần có ít nhất 1 ký tự đặc biệt (VD: @, #, !).'
    return True, None


def hash_password(password: str) -> str:
    salt = os.urandom(16)
    derived = hashlib.scrypt(
        password.encode('utf-8'),
        salt=salt,
        n=16384,
        r=8,
        p=1,
        dklen=32,
    )
    return f'scrypt${salt.hex()}${derived.hex()}'


def verify_password(password: str, stored_hash: str) -> bool:
    parts = stored_hash.split('$')
    if len(parts) != 3 or parts[0] != 'scrypt':
        return False
    try:
        salt = bytes.fromhex(parts[1])
        expected = bytes.fromhex(parts[2])
    except ValueError:
        return False
    candidate = hashlib.scrypt(
        password.encode('utf-8'),
        salt=salt,
        n=16384,
        r=8,
        p=1,
        dklen=32,
    )
    return hmac.compare_digest(candidate, expected)


def issue_tokens(*, uid: str, email: str, cfg: IosWebApiSettings) -> tuple[str, str]:
    now = datetime.now(timezone.utc)
    secret = cfg.get_jwt_secret()
    access = jwt.encode(
        {
            'iss': LOCAL_AUTH_ISSUER,
            'sub': uid,
            'email': email,
            'typ': 'access',
            'iat': int(now.timestamp()),
            'exp': int((now + timedelta(seconds=cfg.local_auth_access_ttl_seconds)).timestamp()),
        },
        secret,
        algorithm='HS256',
    )
    refresh = jwt.encode(
        {
            'iss': LOCAL_AUTH_ISSUER,
            'sub': uid,
            'email': email,
            'typ': 'refresh',
            'iat': int(now.timestamp()),
            'exp': int((now + timedelta(seconds=cfg.local_auth_refresh_ttl_seconds)).timestamp()),
        },
        secret,
        algorithm='HS256',
    )
    return access, refresh


def decode_token(token: str, cfg: IosWebApiSettings, *, expected_type: str = 'access') -> dict[str, object]:
    payload = jwt.decode(
        token,
        cfg.get_jwt_secret(),
        algorithms=['HS256'],
        issuer=LOCAL_AUTH_ISSUER,
        options={'require': ['exp', 'iss', 'sub', 'typ']},
    )
    if payload.get('typ') != expected_type:
        raise jwt.InvalidTokenError('Sai loại phiên đăng nhập.')
    return payload


def sha256_hex(raw: str) -> str:
    return hashlib.sha256(raw.encode('utf-8')).hexdigest()


SUBJECT_TOPICS_CATALOG: dict[str, list[dict[str, str]]] = {
    'TOAN': [
        {'topicId': 'khao_sat_ham_so', 'titleVi': 'Đạo hàm & Khảo sát hàm số'},
        {'topicId': 'nguyen_ham_tich_phan', 'titleVi': 'Nguyên hàm & Tích phân ứng dụng'},
        {'topicId': 'vecto_khong_gian_oxyz', 'titleVi': 'Vectơ & Tọa độ không gian Oxyz'},
        {'topicId': 'xac_suat_thong_ke', 'titleVi': 'Xác suất có điều kiện & Thống kê'},
    ],
    'VAT_LY': [
        {'topicId': 'vat_ly_nhiet', 'titleVi': 'Vật lí nhiệt & Khí lí tưởng'},
        {'topicId': 'tu_truong', 'titleVi': 'Từ trường & Cảm ứng điện từ'},
        {'topicId': 'vat_ly_hat_nhan', 'titleVi': 'Vật lí hạt nhân & Phóng xạ'},
    ],
    'HOA_HOC': [
        {'topicId': 'este_lipid', 'titleVi': 'Este - Lipit & Xà phòng hóa'},
        {'topicId': 'carbohydrate_amine', 'titleVi': 'Carbohydrate, Amine & Protein'},
        {'topicId': 'dai_cuong_kim_loai', 'titleVi': 'Điện phân & Đại cương kim loại'},
    ],
    'TIENG_ANH': [
        {'topicId': 'grammar_habit_focus', 'titleVi': 'Cấu trúc câu & Từ vựng học thuật'},
        {'topicId': 'reading_comprehension', 'titleVi': 'Đọc hiểu điền khuyết & Sắp xếp đoạn'},
        {'topicId': 'collocations_idioms', 'titleVi': 'Cụm động từ & Giao tiếp thực tế'},
    ],
    'NGU_VAN': [
        {'topicId': 'doc_hieu_van_ban', 'titleVi': 'Đọc hiểu văn bản & Biện pháp tu từ'},
        {'topicId': 'nghi_luan_xa_hoi', 'titleVi': 'Viết đoạn nghị luận xã hội 200 chữ'},
        {'topicId': 'nghi_luan_van_hoc', 'titleVi': 'Phân tích đặc trưng thể loại văn học'},
    ],
    'SINH_HOC': [
        {'topicId': 'di_truyen_phan_tu', 'titleVi': 'Cơ chế di truyền & Biến dị cấp phân tử'},
        {'topicId': 'quy_luat_di_truyen', 'titleVi': 'Quy luật di truyền & Di truyền quần thể'},
        {'topicId': 'sinh_thai_hoc', 'titleVi': 'Hệ sinh thái & Bảo tồn sinh quyển'},
    ],
    'LICH_SU': [
        {'topicId': 'the_gioi_hien_dai', 'titleVi': 'Trật tự thế giới & ASEAN'},
        {'topicId': 'cach_mang_viet_nam', 'titleVi': 'Lịch sử bảo vệ Tổ quốc 1945 - nay'},
        {'topicId': 'doi_moi_hoi_nhap', 'titleVi': 'Công cuộc Đổi mới & Đối ngoại Việt Nam'},
    ],
    'DIA_LY': [
        {'topicId': 'dia_ly_tu_nhien', 'titleVi': 'Địa lí tự nhiên & Khí hậu Việt Nam'},
        {'topicId': 'dia_ly_nganh_kinh_te', 'titleVi': 'Chuyển dịch cơ cấu ngành kinh tế'},
        {'topicId': 'dia_ly_vung_kinh_te', 'titleVi': 'Phát triển bền vững các vùng kinh tế'},
    ],
    'TIN_HOC': [
        {'topicId': 'cau_truc_du_lieu_thuat_toan', 'titleVi': 'Tư duy từng bước, Sắp xếp & Tìm kiếm dữ liệu'},
        {'topicId': 'co_so_du_lieu_sql', 'titleVi': 'Tổ chức bảng dữ liệu & Khóa liên kết'},
        {'topicId': 'mang_may_tinh_web', 'titleVi': 'Mạng máy tính & An toàn không gian số'},
    ],
    'GDKT_PL': [
        {'topicId': 'kinh_te_vi_mo_tai_chinh', 'titleVi': 'Tăng trưởng kinh tế & Quản lý tài chính cá nhân'},
        {'topicId': 'quyen_nghia_vu_cong_dan', 'titleVi': 'Quyền và nghĩa vụ cơ bản của công dân'},
        {'topicId': 'phap_luat_kinh_doanh', 'titleVi': 'Pháp luật về doanh nghiệp & Lao động'},
    ],
    'CONG_NGHE_CN': [
        {'topicId': 'ky_thuat_dien_ba_pha', 'titleVi': 'Mạch điện xoay chiều ba pha & An toàn điện'},
        {'topicId': 'dien_tu_so_vi_dieu_khien', 'titleVi': 'Cổng logic số & Điện tử công nghiệp'},
        {'topicId': 'co_khi_che_tao', 'titleVi': 'Vật liệu cơ khí & Gia công chế tạo'},
    ],
    'CONG_NGHE_NN': [
        {'topicId': 'dat_trong_va_phan_bon', 'titleVi': 'Đất trồng, Độ pH & Phân bón N-P-K'},
        {'topicId': 'cong_nghe_trong_trot_ipm', 'titleVi': 'Kỹ thuật trồng trọt & Phòng trừ tổng hợp IPM'},
        {'topicId': 'lam_nghiep_thuy_san_ben_vung', 'titleVi': 'Lâm nghiệp & Thủy sản bền vững'},
    ],
}


def resolve_topic_title_vi(subject_code: str, topic_id: str, fallback: str = '') -> str:
    subj = (subject_code or 'TOAN').strip().upper()
    tid = (topic_id or '').strip()
    for item in SUBJECT_TOPICS_CATALOG.get(subj, []):
        if item['topicId'] == tid:
            return item['titleVi']
    clean_fb = clean_student_text(fallback).strip()
    if clean_fb:
        return clean_fb[:120]
    topics = SUBJECT_TOPICS_CATALOG.get(subj) or SUBJECT_TOPICS_CATALOG['TOAN']
    return topics[0]['titleVi']


def build_ios_shortcut_url(
    *,
    shortcut_name: str,
    local_time: str,
    label: str,
    user_id: str,
    callback_url: str = '',
) -> tuple[str, str]:
    safe_label = (label or 'Báo thức học tập').replace('|', ' - ').strip()[:80]
    raw_text = (
        f'{local_time}|{safe_label}|{user_id}|{callback_url.strip()}'
        if callback_url.strip()
        else f'{local_time}|{safe_label}|{user_id}'
    )
    encoded_name = quote(shortcut_name.strip() or 'MindClock_Alarm', safe='')
    encoded_text = quote(raw_text, safe='')
    url = f'shortcuts://run-shortcut?name={encoded_name}&input=text&text={encoded_text}'
    return url, raw_text


def build_ics_calendar_alarm(
    *,
    alarm_id: str,
    local_time: str,
    label: str,
    wake_url: str,
    local_date_ymd: str,
) -> str:
    hh, mm = (local_time.split(':') + ['06', '00'])[:2]
    ymd = local_date_ymd.replace('-', '')
    dt_start = f'{ymd}T{int(hh):02d}{int(mm):02d}00'
    end_min = (int(hh) * 60 + int(mm) + 15) % 1440
    dt_end = f'{ymd}T{end_min // 60:02d}{end_min % 60:02d}00'
    safe_summary = (label or 'Giờ học MindClock').replace('\n', ' ').replace('\r', '').strip()[:90]
    now_stamp = datetime.now(timezone.utc).strftime('%Y%m%dT%H%M%SZ')
    lines = [
        'BEGIN:VCALENDAR',
        'VERSION:2.0',
        'PRODID:-//MindClock//Study Alarm//VI',
        'CALSCALE:GREGORIAN',
        'METHOD:PUBLISH',
        'X-WR-TIMEZONE:Asia/Ho_Chi_Minh',
        'BEGIN:VTIMEZONE',
        'TZID:Asia/Ho_Chi_Minh',
        'BEGIN:STANDARD',
        'TZOFFSETFROM:+0700',
        'TZOFFSETTO:+0700',
        'TZNAME:+07',
        'DTSTART:19700101T000000',
        'END:STANDARD',
        'END:VTIMEZONE',
        'BEGIN:VEVENT',
        f'UID:mindclock-alarm-{alarm_id}@mindclock.online',
        f'DTSTAMP:{now_stamp}',
        f'DTSTART;TZID=Asia/Ho_Chi_Minh:{dt_start}',
        f'DTEND;TZID=Asia/Ho_Chi_Minh:{dt_end}',
        'RRULE:FREQ=DAILY',
        f'SUMMARY:{safe_summary}',
        f'DESCRIPTION:Mở bài tập ngay khi chuông kêu: {wake_url}',
        f'URL:{wake_url}',
        'BEGIN:VALARM',
        'TRIGGER:-PT0M',
        'ACTION:AUDIO',
        'END:VALARM',
        'BEGIN:VALARM',
        'TRIGGER:-PT0M',
        'ACTION:DISPLAY',
        f'DESCRIPTION:{safe_summary}',
        'END:VALARM',
        'END:VEVENT',
        'END:VCALENDAR',
    ]
    return '\r\n'.join(lines) + '\r\n'
