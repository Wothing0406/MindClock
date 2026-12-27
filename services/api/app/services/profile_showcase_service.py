"""Profile Showcase & Opt-in Weekly Subject Leaderboard service (T085)."""
from __future__ import annotations

from datetime import datetime, timedelta, timezone
from typing import Any

from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.db.models import (
    AlarmSession,
    ConsentEvent,
    DailyReport,
    SubjectMemory,
    User,
    UserCommunityProfile,
    XpLedger,
)
from app.services.commitment_group_service import CommitmentGroupService
from app.services.eduskills_adapter import normalize_subject_code
from app.services.progression import (
    STREAK_XP_REASONS,
    build_streak_snapshot,
    progress_level,
    resolve_zone,
)

LEADERBOARD_OPT_IN_SCOPE = 'weekly_leaderboard_opt_in'

_SUBJECT_LABELS_VI: dict[str, str] = {
    'TOAN': 'Toán',
    'NGU_VAN': 'Ngữ văn',
    'TIENG_ANH': 'Tiếng Anh',
    'VAT_LY': 'Vật lý',
    'HOA_HOC': 'Hóa học',
    'SINH_HOC': 'Sinh học',
    'LICH_SU': 'Lịch sử',
    'DIA_LY': 'Địa lý',
    'GDKT_PL': 'Kinh tế & Pháp luật',
    'GDCD': 'Kinh tế & Pháp luật',
    'TIN_HOC': 'Tin học',
    'CONG_NGHE_CN': 'Công nghệ (Công nghiệp)',
    'CONG_NGHE_NN': 'Công nghệ (Nông nghiệp)',
}


def subject_label_vi(subject_code: str) -> str:
    norm = normalize_subject_code(subject_code)
    return _SUBJECT_LABELS_VI.get(norm, norm)


def compute_season_rank(xp: int) -> dict[str, Any]:
    clean_xp = max(0, int(xp))
    if clean_xp >= 1500:
        return {
            'seasonCode': '2026-S4',
            'tier': 'cao_thu',
            'labelVi': 'Học Bá · Cao thủ',
            'frameColor': '#8C3B68',
            'minXp': 1500,
            'nextMinXp': None,
        }
    if clean_xp >= 700:
        return {
            'seasonCode': '2026-S4',
            'tier': 'bach_kim',
            'labelVi': 'Bạch Kim · Tinh anh',
            'frameColor': '#126F73',
            'minXp': 700,
            'nextMinXp': 1500,
        }
    if clean_xp >= 300:
        return {
            'seasonCode': '2026-S4',
            'tier': 'vang',
            'labelVi': 'Vàng · Bình minh',
            'frameColor': '#D9932B',
            'minXp': 300,
            'nextMinXp': 700,
        }
    if clean_xp >= 100:
        return {
            'seasonCode': '2026-S4',
            'tier': 'bac',
            'labelVi': 'Bạc · Kiên trì',
            'frameColor': '#6E7F91',
            'minXp': 100,
            'nextMinXp': 300,
        }
    return {
        'seasonCode': '2026-S4',
        'tier': 'dong',
        'labelVi': 'Đồng · Khởi hành',
        'frameColor': '#A67C52',
        'minXp': 0,
        'nextMinXp': 100,
    }


def _aware_utc(dt: datetime) -> datetime:
    if dt.tzinfo is None:
        return dt.replace(tzinfo=timezone.utc)
    return dt.astimezone(timezone.utc)


def _early_bird_days_last_7(
    db: Session,
    *,
    user: User,
    now_utc: datetime,
) -> int:
    zone = resolve_zone(user.time_zone)
    today_local = now_utc.astimezone(zone).date()
    window_dates = {(today_local - timedelta(days=i)).isoformat() for i in range(7)}

    completed_dates = set(
        db.scalars(
            select(AlarmSession.local_date).where(
                AlarmSession.user_id == user.id,
                AlarmSession.state == 'completed',
                AlarmSession.local_date.in_(window_dates),
            )
        ).all()
    )
    report_morning_dates = set(
        db.scalars(
            select(DailyReport.local_date).where(
                DailyReport.user_id == user.id,
                DailyReport.challenge_completed.is_(True),
                DailyReport.local_date.in_(window_dates),
            )
        ).all()
    )
    return min(7, len(completed_dates | report_morning_dates))


BADGE_CATALOG: tuple[dict[str, Any], ...] = (
    {
        'id': 'tan_binh',
        'nameVi': 'Tân binh Bình minh',
        'unlockRuleVi': 'Mở khóa mặc định khi tham gia MindClock',
        'assetPath': '/cafe-assets/badges/tan_binh.png',
        'flutterAssetPath': 'assets/cafe_v2/badges/tan_binh.png',
    },
    {
        'id': 'tho_san_binh_minh',
        'nameVi': 'Thợ săn Bình minh',
        'unlockRuleVi': 'Đạt chuỗi >= 1 ngày hoặc 20 EXP trở lên',
        'assetPath': '/cafe-assets/badges/tho_san_binh_minh.png',
        'flutterAssetPath': 'assets/cafe_v2/badges/tho_san_binh_minh.png',
    },
    {
        'id': 'cao_thu_giai_de',
        'nameVi': 'Cao thủ Giải đề',
        'unlockRuleVi': 'Đạt >= 100 EXP hoặc đúng >= 70% từ 3 câu môn sở trường',
        'assetPath': '/cafe-assets/badges/cao_thu_giai_de.png',
        'flutterAssetPath': 'assets/cafe_v2/badges/cao_thu_giai_de.png',
    },
    {
        'id': 'chien_than_ngat_quang',
        'nameVi': 'Chiến thần Giữ chuỗi',
        'unlockRuleVi': 'Đạt chuỗi >= 3 ngày liên tiếp',
        'assetPath': '/cafe-assets/badges/chien_than_ngat_quang.png',
        'flutterAssetPath': 'assets/cafe_v2/badges/chien_than_ngat_quang.png',
    },
    {
        'id': 'hoc_ba_chuyen_sau',
        'nameVi': 'Học bá Chuyên sâu',
        'unlockRuleVi': 'Tích lũy từ 300 EXP trở lên',
        'assetPath': '/cafe-assets/badges/hoc_ba_chuyen_sau.png',
        'flutterAssetPath': 'assets/cafe_v2/badges/hoc_ba_chuyen_sau.png',
    },
    {
        'id': 'huyen_thoai_hoc_ba',
        'nameVi': 'Huyền thoại Học bá',
        'unlockRuleVi': 'Tích lũy từ 700 EXP trở lên',
        'assetPath': '/cafe-assets/badges/huyen_thoai_hoc_ba.png',
        'flutterAssetPath': 'assets/cafe_v2/badges/huyen_thoai_hoc_ba.png',
    },
)


def _badge_unlocked(badge_id: str, *, xp: int, streak: int, best_streak: int, early_bird_days: int, top_subject: dict[str, Any]) -> bool:
    if badge_id == 'tan_binh':
        return True
    if badge_id == 'tho_san_binh_minh':
        return xp >= 20 or streak >= 1 or early_bird_days >= 1
    if badge_id == 'cao_thu_giai_de':
        return xp >= 100 or (
            top_subject.get('attemptsCount', 0) >= 3 and top_subject.get('accuracyPct', 0) >= 70
        )
    if badge_id == 'chien_than_ngat_quang':
        return max(streak, best_streak) >= 3
    if badge_id == 'hoc_ba_chuyen_sau':
        return xp >= 300
    if badge_id == 'huyen_thoai_hoc_ba':
        return xp >= 700
    return False


def _build_title_catalog(
    *,
    xp: int,
    streak: int,
    best_streak: int,
    early_bird_days: int,
    top_subject: dict[str, Any],
    auto_title_vi: str,
) -> list[dict[str, Any]]:
    subj_name = top_subject.get('subjectNameVi') or 'Toán'
    defs = [
        ('auto', f'Tự động ({auto_title_vi})', 'Luôn mở — tự cập nhật theo cột mốc mới nhất', True),
        ('dong_hanh', 'Bạn đồng hành MindClock', 'Mở khóa mặc định cho mọi học sinh', True),
        ('si_tu_thpt', 'Sĩ tử Kỷ luật THPT', 'Mở khóa mặc định khi thiết lập lộ trình', True),
        ('day_som', 'Dậy sớm Chủ động', 'Đạt chuỗi >= 1 ngày hoặc 20 EXP trở lên', xp >= 20 or streak >= 1 or early_bird_days >= 1),
        ('chuyen_mon', f'Học bá {subj_name}', f'Đúng >= 70% từ 3 câu môn {subj_name} hoặc >= 100 EXP', xp >= 100 or (top_subject.get('attemptsCount', 0) >= 3 and top_subject.get('accuracyPct', 0) >= 70)),
        ('chuoi_tuan', 'Chiến thần Chuỗi bền bỉ', 'Đạt chuỗi >= 3 ngày liên tiếp', max(streak, best_streak) >= 3),
        ('tinh_anh', 'Tinh anh Bình minh', 'Tích lũy từ 300 EXP trở lên', xp >= 300),
        ('hoc_ba_legend', 'Huyền thoại MindClock', 'Tích lũy từ 700 EXP trở lên', xp >= 700),
    ]
    return [
        {
            'id': tid,
            'labelVi': label,
            'unlockRuleVi': rule,
            'unlocked': unlocked,
        }
        for tid, label, rule, unlocked in defs
    ]


def compute_user_cosmetic_unlocks(db: Session, user: User) -> dict[str, Any]:
    """Tính trạng thái danh hiệu & huy hiệu đã mở khóa và lựa chọn đang gắn của user."""
    now_utc = datetime.now(timezone.utc)
    meta = db.get(UserCommunityProfile, user.id)
    total_xp = int(
        db.scalar(
            select(func.coalesce(func.sum(XpLedger.delta), 0)).where(
                XpLedger.user_id == user.id
            )
        )
        or 0
    )
    xp_rows = db.execute(
        select(XpLedger.created_at, XpLedger.reason, XpLedger.delta).where(
            XpLedger.user_id == user.id,
            XpLedger.reason.in_(tuple(STREAK_XP_REASONS)),
            XpLedger.delta > 0,
        )
    ).all()
    report_dates = list(
        db.scalars(select(DailyReport.local_date).where(DailyReport.user_id == user.id))
    )
    streak_data = build_streak_snapshot(
        xp_events=[(row[0], row[1], int(row[2] or 0)) for row in xp_rows],
        report_dates=report_dates,
        time_zone=user.time_zone,
        now=now_utc,
    )
    streak = int(streak_data['streak'])
    best_streak = int(streak_data['bestStreak'])
    memories = list(
        db.scalars(select(SubjectMemory).where(SubjectMemory.user_id == user.id))
    )
    top_subject = _top_subject_from_memories(user, memories)
    early_bird_days = _early_bird_days_last_7(db, user=user, now_utc=now_utc)
    auto_title = _equipped_title_vi(
        early_bird_days=early_bird_days,
        streak=streak,
        xp=total_xp,
        top_subject=top_subject,
    )
    titles = _build_title_catalog(
        xp=total_xp,
        streak=streak,
        best_streak=best_streak,
        early_bird_days=early_bird_days,
        top_subject=top_subject,
        auto_title_vi=auto_title,
    )
    badges = [
        {
            **b,
            'unlocked': _badge_unlocked(
                b['id'],
                xp=total_xp,
                streak=streak,
                best_streak=best_streak,
                early_bird_days=early_bird_days,
                top_subject=top_subject,
            ),
        }
        for b in BADGE_CATALOG
    ]

    raw_title_id = (meta.equipped_title_id if meta else None) or 'auto'
    title_map = {t['id']: t for t in titles}
    if raw_title_id not in title_map or not title_map[raw_title_id]['unlocked']:
        equipped_title_id = 'auto'
        equipped_title_vi = auto_title
    elif raw_title_id == 'auto':
        equipped_title_id = 'auto'
        equipped_title_vi = auto_title
    else:
        equipped_title_id = raw_title_id
        equipped_title_vi = title_map[raw_title_id]['labelVi']

    raw_badge_id = (meta.equipped_badge_id if meta else None) or 'tan_binh'
    badge_map = {b['id']: b for b in badges}
    if raw_badge_id not in badge_map or not badge_map[raw_badge_id]['unlocked']:
        equipped_badge_id = 'tan_binh'
    else:
        equipped_badge_id = raw_badge_id

    return {
        'total_xp': total_xp,
        'streak': streak,
        'best_streak': best_streak,
        'early_bird_days': early_bird_days,
        'top_subject': top_subject,
        'auto_title_vi': auto_title,
        'equippedTitleId': equipped_title_id,
        'equippedTitleVi': equipped_title_vi,
        'equippedBadgeId': equipped_badge_id,
        'availableTitles': titles,
        'availableBadges': badges,
    }


def _equipped_title_vi(
    *,
    early_bird_days: int,
    streak: int,
    xp: int = 0,
    top_subject: dict[str, Any] | None,
) -> str:
    if xp >= 1500:
        return 'Học Bá MindClock'
    if early_bird_days >= 5:
        return 'Chiến thần Bình minh tuần'
    if streak >= 7:
        return 'Bền bỉ chuỗi tuần'
    if xp >= 700:
        return 'Tinh anh Bạch Kim'
    if (
        top_subject is not None
        and top_subject.get('attemptsCount', 0) >= 3
        and top_subject.get('accuracyPct', 0) >= 80
    ):
        return f"Học bá {top_subject['subjectNameVi']}"
    if xp >= 300:
        return 'Chiến binh Bình minh'
    if early_bird_days >= 2:
        return 'Dậy sớm chủ động'
    return 'Bạn đồng hành MindClock'


def _top_subject_from_memories(
    user: User,
    memories: list[SubjectMemory],
) -> dict[str, Any]:
    if memories:
        best = sorted(
            memories,
            key=lambda m: (
                -int(m.correct_count or 0),
                -int(m.mastery_score or 0),
                -int(m.attempts_count or 0),
                m.subject_code,
            ),
        )[0]
        attempts = int(best.attempts_count or 0)
        correct = int(best.correct_count or 0)
        accuracy = round((correct * 100) / attempts) if attempts > 0 else 0
        return {
            'subjectCode': best.subject_code,
            'subjectNameVi': subject_label_vi(best.subject_code),
            'masteryScore': int(best.mastery_score or 50),
            'attemptsCount': attempts,
            'correctCount': correct,
            'accuracyPct': accuracy,
            'currentWeek': int(best.current_week or 12),
            'currentChapter': best.current_chapter or '',
        }

    raw_subjects = list(user.selected_subjects_json or [])
    fallback_code = normalize_subject_code(raw_subjects[0] if raw_subjects else 'TOAN')
    return {
        'subjectCode': fallback_code,
        'subjectNameVi': subject_label_vi(fallback_code),
        'masteryScore': 50,
        'attemptsCount': 0,
        'correctCount': 0,
        'accuracyPct': 0,
        'currentWeek': 12,
        'currentChapter': '',
    }


def is_user_opted_in_leaderboard(db: Session, user_id: str) -> bool:
    latest = db.scalar(
        select(ConsentEvent)
        .where(
            ConsentEvent.user_id == user_id,
            ConsentEvent.scope == LEADERBOARD_OPT_IN_SCOPE,
        )
        .order_by(ConsentEvent.occurred_at.desc())
        .limit(1)
    )
    return bool(latest.granted) if latest is not None else False


def _compute_ability_score(*, mastery: int, accuracy_pct: int, total_xp: int) -> int:
    return int(round(max(0, mastery) + max(0, accuracy_pct) * 0.4 + min(40, max(0, total_xp) // 40)))


def _build_arena_badges(
    *,
    xp: int,
    streak: int,
    best_streak: int,
    top_subject: dict[str, Any],
    early_bird_days: int,
) -> list[dict[str, Any]]:
    attempts = int(top_subject.get('attemptsCount', 0) or 0)
    accuracy = int(top_subject.get('accuracyPct', 0) or 0)
    return [
        {
            'id': 'arena_challenger',
            'nameVi': 'Đấu Sĩ Khai Cuộc',
            'unlockRuleVi': 'Hoàn thành ít nhất 3 câu luyện tập có chấm điểm',
            'unlocked': attempts >= 3,
        },
        {
            'id': 'arena_sharpshooter',
            'nameVi': 'Thiện Xạ Chính Xác',
            'unlockRuleVi': 'Đạt độ chính xác >= 80% trên tối thiểu 5 câu',
            'unlocked': attempts >= 5 and accuracy >= 80,
        },
        {
            'id': 'arena_dawn_keeper',
            'nameVi': 'Ngọn Lửa Bình Minh',
            'unlockRuleVi': 'Hoàn thành thử thách sáng >= 3 ngày trong tuần',
            'unlocked': early_bird_days >= 3,
        },
        {
            'id': 'arena_persistent',
            'nameVi': 'Không Khuất Phục',
            'unlockRuleVi': 'Đạt chuỗi học >= 5 ngày hoặc tích lũy >= 200 EXP',
            'unlocked': max(streak, best_streak) >= 5 or xp >= 200,
        },
    ]


def build_matched_rival_suggestions(
    db: Session,
    *,
    viewer: User,
    subject_code: str,
    limit: int = 5,
) -> dict[str, Any]:
    """Gợi ý đối thủ ngang tầm dựa trên năng lực thực tế (SubjectMemory + XP), chỉ xét user đã đồng ý công khai."""
    norm_subject = normalize_subject_code(subject_code)
    consent_rows = list(
        db.scalars(
            select(ConsentEvent)
            .where(ConsentEvent.scope == LEADERBOARD_OPT_IN_SCOPE)
            .order_by(ConsentEvent.occurred_at.desc())
        )
    )
    opt_in_by_user: dict[str, bool] = {}
    for row in consent_rows:
        if row.user_id not in opt_in_by_user:
            opt_in_by_user[row.user_id] = bool(row.granted)

    eligible_ids = [
        uid for uid, granted in opt_in_by_user.items() if granted and uid != viewer.id
    ]
    viewer_mem = db.scalar(
        select(SubjectMemory).where(
            SubjectMemory.user_id == viewer.id,
            SubjectMemory.subject_code == norm_subject,
        )
    )
    viewer_xp = int(
        db.scalar(
            select(func.coalesce(func.sum(XpLedger.delta), 0)).where(
                XpLedger.user_id == viewer.id
            )
        )
        or 0
    )
    v_attempts = int(viewer_mem.attempts_count or 0) if viewer_mem else 0
    v_correct = int(viewer_mem.correct_count or 0) if viewer_mem else 0
    v_acc = round((v_correct * 100) / v_attempts) if v_attempts > 0 else 0
    v_mastery = int(viewer_mem.mastery_score or 50) if viewer_mem else 50
    viewer_score = _compute_ability_score(
        mastery=v_mastery,
        accuracy_pct=v_acc,
        total_xp=viewer_xp,
    )

    if not eligible_ids:
        return {
            'subjectCode': norm_subject,
            'subjectNameVi': subject_label_vi(norm_subject),
            'viewerAbilityScore': viewer_score,
            'viewerSeasonRank': compute_season_rank(viewer_xp),
            'viewerOptedIn': opt_in_by_user.get(viewer.id, False),
            'suggestions': [],
        }

    users = {
        u.id: u
        for u in db.scalars(select(User).where(User.id.in_(eligible_ids))).all()
    }
    metas = {
        m.user_id: m
        for m in db.scalars(
            select(UserCommunityProfile).where(
                UserCommunityProfile.user_id.in_(eligible_ids)
            )
        ).all()
    }
    mems = {
        m.user_id: m
        for m in db.scalars(
            select(SubjectMemory).where(
                SubjectMemory.user_id.in_(eligible_ids),
                SubjectMemory.subject_code == norm_subject,
            )
        ).all()
    }
    xp_rows = db.execute(
        select(XpLedger.user_id, func.coalesce(func.sum(XpLedger.delta), 0))
        .where(XpLedger.user_id.in_(eligible_ids))
        .group_by(XpLedger.user_id)
    ).all()
    xp_map = {uid: int(total or 0) for uid, total in xp_rows}

    candidates: list[dict[str, Any]] = []
    for uid in eligible_ids:
        u = users.get(uid)
        if u is None:
            continue
        selected = [normalize_subject_code(s) for s in (u.selected_subjects_json or [])]
        mem = mems.get(uid)
        if mem is None and norm_subject not in selected:
            continue
        attempts = int(mem.attempts_count or 0) if mem else 0
        correct = int(mem.correct_count or 0) if mem else 0
        mastery = int(mem.mastery_score or 50) if mem else 50
        acc = round((correct * 100) / attempts) if attempts > 0 else 0
        r_xp = xp_map.get(uid, 0)
        r_score = _compute_ability_score(mastery=mastery, accuracy_pct=acc, total_xp=r_xp)
        delta = abs(r_score - viewer_score)
        same_grade = (u.grade_band or '') == (viewer.grade_band or '')
        if delta <= 12:
            mode_vi = '1v1 Đấu trí'
            match_label = f'Ngang tầm · ±{delta}đ'
        elif delta <= 25:
            mode_vi = '2v2 Phối hợp'
            match_label = f'Gần trình · ±{delta}đ'
        else:
            mode_vi = 'Săn Boss Tổ đội'
            match_label = f'Thử sức · ±{delta}đ'
        meta = metas.get(uid)
        candidates.append({
            'userId': u.id,
            'alias': u.alias,
            'avatarId': (meta.avatar_id if meta else None) or 'avatar_sunrise',
            'gradeLevel': u.grade_band,
            'sameGrade': same_grade,
            'seasonRank': compute_season_rank(r_xp),
            'abilityScore': r_score,
            'abilityDelta': delta,
            'accuracyPct': acc,
            'masteryScore': mastery,
            'suggestedGameModeVi': mode_vi,
            'matchLabelVi': match_label,
        })

    candidates.sort(
        key=lambda c: (
            0 if c['sameGrade'] else 1,
            int(c['abilityDelta']),
            -int(c['masteryScore']),
            str(c['alias']).lower(),
        )
    )
    return {
        'subjectCode': norm_subject,
        'subjectNameVi': subject_label_vi(norm_subject),
        'viewerAbilityScore': viewer_score,
        'viewerSeasonRank': compute_season_rank(viewer_xp),
        'viewerOptedIn': opt_in_by_user.get(viewer.id, False),
        'suggestions': candidates[: max(1, min(limit, 20))],
    }


def build_profile_showcase(db: Session, user: User) -> dict[str, Any]:
    now_utc = datetime.now(timezone.utc)
    meta = db.get(UserCommunityProfile, user.id)
    avatar_id = (meta.avatar_id if meta else None) or 'avatar_sunrise'

    cosmetics = compute_user_cosmetic_unlocks(db, user)
    total_xp = cosmetics['total_xp']
    streak = cosmetics['streak']
    best_streak = cosmetics['best_streak']
    top_subject = cosmetics['top_subject']
    early_bird_days = cosmetics['early_bird_days']
    season_rank = compute_season_rank(total_xp)
    equipped_title = cosmetics['equippedTitleVi']
    groups_hub = CommitmentGroupService(db).hub(user.id)
    groups = list(groups_hub.get('groups') or [])

    stamps = [
        {
            'id': 'streak',
            'titleVi': 'Chuỗi bền bỉ',
            'valueVi': f'{streak} ngày',
            'subtitleVi': f'Kỷ lục {best_streak} ngày',
            'kind': 'flame',
        },
        {
            'id': 'early_bird',
            'titleVi': 'Dậy sớm tuần',
            'valueVi': f'{early_bird_days}/7 ngày',
            'subtitleVi': 'Hoàn thành thử thách sáng',
            'kind': 'sunrise',
        },
        {
            'id': 'top_subject',
            'titleVi': 'Sở trường',
            'valueVi': top_subject['subjectNameVi'],
            'subtitleVi': f"{top_subject['masteryScore']}% · Tuần {top_subject['currentWeek']}",
            'kind': 'book',
        },
    ]

    return {
        'userId': user.id,
        'alias': user.alias,
        'avatarId': avatar_id,
        'gradeLevel': user.grade_band,
        'selectedSubjects': list(user.selected_subjects_json or []),
        'goalLabel': user.goal_label,
        'xp': total_xp,
        'streak': streak,
        'bestStreak': best_streak,
        **progress_level(total_xp),
        'seasonRank': season_rank,
        'equippedTitleId': cosmetics['equippedTitleId'],
        'equippedTitleVi': equipped_title,
        'equippedBadgeId': cosmetics['equippedBadgeId'],
        'availableTitles': cosmetics['availableTitles'],
        'availableBadges': cosmetics['availableBadges'],
        'arenaBadges': _build_arena_badges(
            xp=total_xp,
            streak=streak,
            best_streak=best_streak,
            top_subject=top_subject,
            early_bird_days=early_bird_days,
        ),
        'earlyBirdDaysThisWeek': early_bird_days,
        'topSubject': top_subject,
        'stamps': stamps,
        'groups': groups,
        'leaderboardOptIn': is_user_opted_in_leaderboard(db, user.id),
    }


def build_weekly_subject_leaderboard(
    db: Session,
    *,
    viewer: User,
    subject_code: str,
    limit: int = 20,
) -> dict[str, Any]:
    norm_subject = normalize_subject_code(subject_code)
    now_utc = datetime.now(timezone.utc)
    week_ago = now_utc - timedelta(days=7)

    # Lấy consent mới nhất theo từng user đối với LEADERBOARD_OPT_IN_SCOPE.
    consent_rows = list(
        db.scalars(
            select(ConsentEvent)
            .where(ConsentEvent.scope == LEADERBOARD_OPT_IN_SCOPE)
            .order_by(ConsentEvent.occurred_at.desc())
        )
    )
    opt_in_by_user: dict[str, bool] = {}
    for row in consent_rows:
        if row.user_id not in opt_in_by_user:
            opt_in_by_user[row.user_id] = bool(row.granted)

    opted_in_ids = [uid for uid, granted in opt_in_by_user.items() if granted]
    viewer_opted_in = opt_in_by_user.get(viewer.id, False)

    if not opted_in_ids:
        return {
            'subjectCode': norm_subject,
            'subjectNameVi': subject_label_vi(norm_subject),
            'weekWindowVi': '7 ngày gần nhất',
            'currentUserOptedIn': viewer_opted_in,
            'entries': [],
        }

    users = {
        u.id: u
        for u in db.scalars(select(User).where(User.id.in_(opted_in_ids))).all()
    }
    metas = {
        m.user_id: m
        for m in db.scalars(
            select(UserCommunityProfile).where(
                UserCommunityProfile.user_id.in_(opted_in_ids)
            )
        ).all()
    }
    subject_memories = {
        m.user_id: m
        for m in db.scalars(
            select(SubjectMemory).where(
                SubjectMemory.user_id.in_(opted_in_ids),
                SubjectMemory.subject_code == norm_subject,
            )
        ).all()
    }

    total_xp_rows = db.execute(
        select(XpLedger.user_id, func.coalesce(func.sum(XpLedger.delta), 0))
        .where(XpLedger.user_id.in_(opted_in_ids))
        .group_by(XpLedger.user_id)
    ).all()
    total_xp_map = {uid: int(total or 0) for uid, total in total_xp_rows}

    weekly_xp_rows = db.execute(
        select(XpLedger.user_id, XpLedger.delta, XpLedger.created_at).where(
            XpLedger.user_id.in_(opted_in_ids)
        )
    ).all()
    weekly_xp_map: dict[str, int] = {}
    for uid, delta, created_at in weekly_xp_rows:
        if created_at is not None and _aware_utc(created_at) >= week_ago:
            weekly_xp_map[uid] = weekly_xp_map.get(uid, 0) + int(delta or 0)

    ranked_rows: list[dict[str, Any]] = []
    for uid in opted_in_ids:
        u = users.get(uid)
        if u is None:
            continue
        selected = [normalize_subject_code(s) for s in (u.selected_subjects_json or [])]
        mem = subject_memories.get(uid)
        if mem is None and norm_subject not in selected:
            continue

        attempts = int(mem.attempts_count or 0) if mem else 0
        correct = int(mem.correct_count or 0) if mem else 0
        mastery = int(mem.mastery_score or 50) if mem else 50
        accuracy = round((correct * 100) / attempts) if attempts > 0 else 0
        weekly_xp = weekly_xp_map.get(uid, 0)
        early_days = _early_bird_days_last_7(db, user=u, now_utc=now_utc)
        weekly_score = weekly_xp + (correct * 15) + (mastery // 2) + (early_days * 5)
        season_rank = compute_season_rank(total_xp_map.get(uid, 0))
        meta = metas.get(uid)
        avatar_id = (meta.avatar_id if meta else None) or 'avatar_sunrise'
        real_streak = max(int(getattr(u, 'streak_days', 0) or 0), early_days)
        custom_title_id = (meta.equipped_title_id if meta else None) or ''
        title_vi = ''
        auto_title_fallback = _equipped_title_vi(
            early_bird_days=early_days,
            streak=real_streak,
            xp=total_xp_map.get(uid, 0),
            top_subject={
                'subjectNameVi': subject_label_vi(norm_subject),
                'attemptsCount': attempts,
                'accuracyPct': accuracy,
            },
        )
        if custom_title_id and custom_title_id != 'auto':
            for t in _build_title_catalog(
                xp=total_xp_map.get(uid, 0),
                streak=real_streak,
                best_streak=real_streak,
                early_bird_days=early_days,
                top_subject={
                    'subjectNameVi': subject_label_vi(norm_subject),
                    'attemptsCount': attempts,
                    'accuracyPct': accuracy,
                },
                auto_title_vi=auto_title_fallback,
            ):
                if t['id'] == custom_title_id and t['unlocked']:
                    title_vi = t['labelVi']
                    break
        if not title_vi:
            title_vi = auto_title_fallback
        ranked_rows.append({
            'userId': u.id,
            'alias': u.alias,
            'avatarId': avatar_id,
            'gradeLevel': u.grade_band,
            'seasonRank': season_rank,
            'equippedTitleVi': title_vi,
            'subjectCode': norm_subject,
            'subjectNameVi': subject_label_vi(norm_subject),
            'weeklyScore': weekly_score,
            'accuracyPct': accuracy,
            'attemptsCount': attempts,
            'earlyBirdDaysThisWeek': early_days,
            'isCurrentUser': u.id == viewer.id,
        })

    ranked_rows.sort(
        key=lambda item: (
            -int(item['weeklyScore']),
            -int(item['accuracyPct']),
            -int(item['earlyBirdDaysThisWeek']),
            str(item['alias']).lower(),
        )
    )
    limited = ranked_rows[: max(1, min(limit, 50))]
    for idx, entry in enumerate(limited, start=1):
        entry['rank'] = idx

    return {
        'subjectCode': norm_subject,
        'subjectNameVi': subject_label_vi(norm_subject),
        'weekWindowVi': '7 ngày gần nhất',
        'currentUserOptedIn': viewer_opted_in,
        'entries': limited,
    }
