"""Munich Chronotype Questionnaire (MCTQ), Sleep Regularity Index (SRI) & If–Then Plans (U2).

Cơ sở khoa học:
- MCTQ (Roenneberg et al.): tính TST (Tổng thời gian ngủ), SOL (Độ trễ vào giấc),
  MSF (Điểm giữa giấc ngủ ngày nghỉ), SDweek (Thời lượng ngủ TB tuần),
  MSFsc (Điểm giữa giấc ngủ hiệu chỉnh nợ ngủ), và Social Jetlag (|MSF - MSW|).
- SRI (Sleep Regularity Index, 0–100): ước lượng độ đều đặn giờ ngủ/thức trên chuỗi ngày gần đây.
- Implementation Intentions ("Nếu–Thì"): hỗ trợ học sinh tự đặt kịch bản giữ giờ ngủ & buổi sáng.
- LƯU Ý TRUNG THỰC: chỉ phản ánh tương quan tự theo dõi và hỗ trợ tự điều chỉnh;
  KHÔNG thay thế tư vấn y khoa và KHÔNG tuyên bố "chữa mất ngủ".
"""

from __future__ import annotations

from datetime import datetime, timezone
import math
from typing import Any


def parse_hhmm_minutes(raw: str) -> int:
    parts = str(raw or '').strip().split(':')
    if len(parts) != 2:
        raise ValueError(f'Giờ phải đúng định dạng HH:MM (nhận {raw!r}).')
    hh, mm = int(parts[0]), int(parts[1])
    if not (0 <= hh <= 23 and 0 <= mm <= 59):
        raise ValueError(f'Giờ ngoài khoảng hợp lệ 00:00–23:59 (nhận {raw!r}).')
    return hh * 60 + mm


def _forward_diff_minutes(start_min: int, end_min: int) -> float:
    return float((end_min - start_min) % 1440)


def _format_clock_minutes(total_min: float) -> str:
    wrapped = int(round(total_min)) % 1440
    return f'{wrapped // 60:02d}:{wrapped % 60:02d}'


def _circular_minute_diff(a_min: float, b_min: float) -> float:
    diff = abs((a_min - b_min) % 1440.0)
    return min(diff, 1440.0 - diff)


def compute_mctq_metrics(
    *,
    school_bed_time: str,
    school_sleep_onset_latency_min: int,
    school_wake_time: str,
    free_bed_time: str,
    free_sleep_onset_latency_min: int,
    free_wake_time: str,
    school_days_per_week: int = 5,
) -> dict[str, Any]:
    """Tính chỉ số MCTQ chuẩn từ giờ đi ngủ/thức ngày đi học và ngày nghỉ."""
    w_days = max(1, min(6, int(school_days_per_week)))
    f_days = 7 - w_days

    s_bed = parse_hhmm_minutes(school_bed_time)
    s_wake = parse_hhmm_minutes(school_wake_time)
    s_sol = max(0, min(180, int(school_sleep_onset_latency_min)))
    s_onset = (s_bed + s_sol) % 1440
    sd_work = _forward_diff_minutes(s_onset, s_wake)
    msw = (s_onset + sd_work / 2.0) % 1440

    f_bed = parse_hhmm_minutes(free_bed_time)
    f_wake = parse_hhmm_minutes(free_wake_time)
    f_sol = max(0, min(180, int(free_sleep_onset_latency_min)))
    f_onset = (f_bed + f_sol) % 1440
    sd_free = _forward_diff_minutes(f_onset, f_wake)
    msf = (f_onset + sd_free / 2.0) % 1440

    sd_week = (sd_work * w_days + sd_free * f_days) / 7.0
    if sd_free > sd_work:
        msf_sc = (msf - 0.5 * (sd_free - sd_week)) % 1440
    else:
        msf_sc = msf

    social_jetlag_min = _circular_minute_diff(msf, msw)

    # Phân loại gợi ý lành mạnh (không chẩn đoán y khoa)
    tst_hours = sd_work / 60.0
    if tst_hours < 6.5:
        sleep_band_vi = 'Đang thiếu ngủ trong tuần (<6,5h)'
        guidance_vi = 'Ưu tiên dời giờ đi ngủ sớm hơn 20–30 phút và giảm màn hình trước khi ngủ; không cắt giấc ngủ để giữ chuỗi.'
    elif tst_hours < 8.0:
        sleep_band_vi = 'Tạm đủ, có thể tối ưu (6,5–8h)'
        guidance_vi = 'Cố gắng giữ giờ đi ngủ & thức dậy ổn định giữa ngày học và cuối tuần.'
    else:
        sleep_band_vi = 'Ổn định lành mạnh (≥8h)'
        guidance_vi = 'Duy trì nhịp hiện tại để đầu óc tỉnh táo vào buổi sáng.'

    return {
        'tstWorkMinutes': round(sd_work, 1),
        'tstWorkHours': round(sd_work / 60.0, 2),
        'tstFreeMinutes': round(sd_free, 1),
        'tstFreeHours': round(sd_free / 60.0, 2),
        'sdWeekHours': round(sd_week / 60.0, 2),
        'solWorkMinutes': s_sol,
        'solFreeMinutes': f_sol,
        'mswTime': _format_clock_minutes(msw),
        'msfTime': _format_clock_minutes(msf),
        'msfScTime': _format_clock_minutes(msf_sc),
        'socialJetlagMinutes': round(social_jetlag_min, 1),
        'socialJetlagHours': round(social_jetlag_min / 60.0, 2),
        'sleepBandVi': sleep_band_vi,
        'guidanceVi': guidance_vi,
        'disclaimerVi': 'Số liệu nhịp ngủ chỉ mang tính tự theo dõi thói quen và tương quan hành vi, không thay thế tư vấn y khoa.',
    }


def compute_sleep_regularity_index(daily_logs: list[dict[str, str]]) -> dict[str, Any]:
    """Tính ước lượng Sleep Regularity Index (0–100) từ tối thiểu 2 ngày `[{bedTime, wakeTime}]`."""
    if len(daily_logs) < 2:
        return {
            'sriScore': None,
            'daysCompared': 0,
            'noteVi': 'Cần ít nhất 2 ngày ghi nhận giờ ngủ/thức để tính chỉ số đều đặn.',
        }

    # So khớp từng cặp ngày liên tiếp trên lưới 15 phút (96 slot/ngày)
    def _day_mask(bed_str: str, wake_str: str) -> list[int]:
        b = parse_hhmm_minutes(bed_str)
        w = parse_hhmm_minutes(wake_str)
        slots = [0] * 96
        for i in range(96):
            cur = i * 15
            if b <= w:
                asleep = b <= cur < w
            else:
                asleep = cur >= b or cur < w
            slots[i] = 1 if asleep else 0
        return slots

    masks = [_day_mask(d['bedTime'], d['wakeTime']) for d in daily_logs]
    matches = 0
    total = 0
    for idx in range(len(masks) - 1):
        m1, m2 = masks[idx], masks[idx + 1]
        for s1, s2 in zip(m1, m2):
            matches += 1 if s1 == s2 else 0
            total += 1
    p_agree = matches / max(1, total)
    # Chuẩn Phillips et al.: SRI = 200 * (p_agree - 0.5) clamped [0, 100]
    sri = max(0.0, min(100.0, 200.0 * (p_agree - 0.5)))
    return {
        'sriScore': round(sri, 1),
        'daysCompared': len(masks),
        'agreementPct': round(p_agree * 100.0, 1),
        'noteVi': (
            'Nhịp ngủ rất đều đặn.'
            if sri >= 80.0
            else ('Nhịp ngủ tương đối ổn, nên cố định thêm giờ ngủ tối.' if sri >= 60.0 else 'Giờ ngủ/thức dao động mạnh — ưu tiên giữ cố định một mốc thức dậy.')
        ),
    }


def build_if_then_sleep_plan(
    *,
    trigger_cue: str,
    action_response: str,
    target_bed_time: str = '23:00',
) -> dict[str, Any]:
    """Tạo kế hoạch 'Nếu–Thì' (Implementation Intentions) trước giờ ngủ."""
    parse_hhmm_minutes(target_bed_time)
    cue = (trigger_cue or '').strip()
    action = (action_response or '').strip()
    if len(cue) < 3 or len(action) < 3:
        raise ValueError('Tình huống (Nếu...) và hành động (Thì...) cần ít nhất 3 ký tự.')
    statement = f'Nếu {cue}, thì mình sẽ {action}.'
    return {
        'triggerCue': cue,
        'actionResponse': action,
        'targetBedTime': target_bed_time,
        'planStatementVi': statement,
        'createdAt': datetime.now(timezone.utc).isoformat().replace('+00:00', 'Z'),
        'reminderNoteVi': f'Gợi ý đặt nhắc nhẹ lúc {_format_clock_minutes((parse_hhmm_minutes(target_bed_time) - 20) % 1440)} (trước giờ ngủ 20 phút).',
    }
