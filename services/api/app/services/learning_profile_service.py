"""Dịch vụ Hồ sơ Học tập Cá nhân hóa theo Môn (`T149` — `learning_profile_service.py`).

Kết hợp dữ liệu SQL (`SubjectMemory`, `TopicProgress`) với collection Firestore/Dual-Store
`user_learning_profiles` (ghim `doc_id = f"{user_id}_{subject_code}"` dùng UUID 36 ký tự `User.id`
để an toàn dưới ngưỡng `String(96)` của `EvolvingFirestoreDoc.id`).

Chức năng cốt lõi:
1. Ghi nhận tín hiệu câu hỏi từ Quán Cafe NPC (`record_npc_question_signal`) để nối vòng phản hồi
   Chuyên môn ↔ Luyện đề (`NPC Signal Loop`).
2. Ghi nhận kết quả luyện tập & lỗi sai / ưu điểm (`record_practice_outcome_signal`).
3. Tổng hợp hồ sơ đơn môn gồm cả **Lỗi sai (`errors`/`weakTopics`)** lẫn **Ưu điểm (`strengths`/`strongTopics`)**,
   `npcAskedTopics`, `recommendedTransitionFocus`, `effectivenessSummary` (`synthesize_subject_learning_profile`).
4. Kiểm tra chống khoanh lụi (`evaluate_submission_anti_guessing`, `< 2500ms` MCQ không có giải thích).
5. Đo Delta hiệu quả tiến bộ sau làm bài (`compute_post_exam_effectiveness_delta`).
"""

from __future__ import annotations

from datetime import datetime, timezone
from typing import Any

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.db.models import SubjectMemory, TopicProgress
from app.services.firestore_bank_store import FirestoreBankStore
from app.services.vnhsge_corpus_analyzer import (
    _normalize_grade_num,
    _normalize_subject,
    classify_grade_and_topic,
)

LEARNING_PROFILES_COLLECTION = 'user_learning_profiles'
FAST_MCQ_GUESS_THRESHOLD_MS = 2500


def make_learning_profile_doc_id(user_id: str, subject_code: str) -> str:
    clean_uid = str(user_id).strip()[:36]
    clean_subj = _normalize_subject(subject_code)[:24]
    return f'{clean_uid}_{clean_subj}'


def _utc_iso() -> str:
    return datetime.now(timezone.utc).isoformat()


def _normalize_grade_label(raw: str | None) -> str:
    g = _normalize_grade_num(raw)
    if g in {'10', '11', '12'}:
        return f'Lớp {g}'
    return 'Lớp 12'


def _subject_query_aliases(subject_code: str) -> list[str]:
    canon = _normalize_subject(subject_code)
    if canon == 'GDKT_PL':
        return ['GDKT_PL', 'GDCD']
    if canon == 'CONG_NGHE_CN':
        return ['CONG_NGHE_CN']
    if canon == 'CONG_NGHE_NN':
        return ['CONG_NGHE_NN']
    return [canon]


def _estimate_score_band(mastery: int) -> float:
    clamped = max(0, min(100, int(mastery)))
    return round(5.0 + (clamped / 100.0) * 4.75, 2)


def _format_score_band_label(score_val: float) -> str:
    low = max(4.0, round(score_val - 0.35, 1))
    high = min(10.0, round(score_val + 0.45, 1))
    return f'{low:.1f}-{high:.1f}'


def _load_or_init_profile_doc(
    store: FirestoreBankStore,
    *,
    user_id: str,
    subject_code: str,
    grade_level: str,
) -> tuple[str, dict[str, Any]]:
    canon_subj = _normalize_subject(subject_code)
    doc_id = make_learning_profile_doc_id(user_id, canon_subj)
    existing = store.get_document(LEARNING_PROFILES_COLLECTION, doc_id)
    if existing is not None:
        return doc_id, dict(existing)

    fresh: dict[str, Any] = {
        'profileId': doc_id,
        'userId': str(user_id).strip(),
        'subject': canon_subj,
        'grade': _normalize_grade_num(grade_level) or '12',
        'gradeLevel': _normalize_grade_label(grade_level),
        'topicStats': {},
        'errors': [],
        'resolvedErrors': [],
        'strengths': [],
        'npcAskedTopics': [],
        'guessingEventsCount': 0,
        'updatedAt': _utc_iso(),
    }
    return doc_id, fresh


def _get_or_create_subject_memory(
    db: Session,
    *,
    user_id: str,
    subject_code: str,
    grade_level: str,
) -> SubjectMemory:
    aliases = _subject_query_aliases(subject_code)
    mem = db.scalar(
        select(SubjectMemory).where(
            SubjectMemory.user_id == user_id,
            SubjectMemory.subject_code.in_(aliases),
        )
    )
    if mem is None:
        mem = SubjectMemory(
            user_id=user_id,
            subject_code=_normalize_subject(subject_code),
            grade_level=_normalize_grade_label(grade_level),
            mastery_score=50,
            attempts_count=0,
            correct_count=0,
        )
        db.add(mem)
        db.flush()
    return mem


def record_npc_question_signal(
    store: FirestoreBankStore,
    db: Session,
    *,
    user_id: str,
    subject_code: str,
    grade_level: str,
    question_text: str,
    npc_id: str,
) -> dict[str, Any]:
    """Ghi nhận chủ đề học sinh vừa hỏi NPC tại Quán Cafe để nối vào Bộ đề chuyển."""
    clean_q = (question_text or '').strip()
    canon_subj = _normalize_subject(subject_code)
    doc_id, profile = _load_or_init_profile_doc(
        store,
        user_id=user_id,
        subject_code=canon_subj,
        grade_level=grade_level,
    )
    if not clean_q:
        return profile

    grade_num, topic_id, topic_title_vi = classify_grade_and_topic(canon_subj, clean_q, '')
    now_iso = _utc_iso()

    npc_topics: list[dict[str, Any]] = [
        dict(x) for x in (profile.get('npcAskedTopics') or []) if isinstance(x, dict)
    ]
    matched: dict[str, Any] | None = None
    for item in npc_topics:
        if str(item.get('topicId') or '') == topic_id:
            matched = item
            break

    if matched is not None:
        matched['askCount'] = int(matched.get('askCount') or 1) + 1
        matched['lastNpcId'] = npc_id
        matched['lastAskedAt'] = now_iso
        matched['topicTitleVi'] = topic_title_vi
        matched['questionSnippet'] = clean_q[:120]
    else:
        npc_topics.insert(
            0,
            {
                'topicId': topic_id,
                'topicTitleVi': topic_title_vi,
                'grade': grade_num,
                'askCount': 1,
                'lastNpcId': npc_id,
                'questionSnippet': clean_q[:120],
                'lastAskedAt': now_iso,
            },
        )

    npc_topics.sort(key=lambda x: str(x.get('lastAskedAt') or ''), reverse=True)
    profile['npcAskedTopics'] = npc_topics[:12]
    profile['subject'] = canon_subj
    profile['grade'] = _normalize_grade_num(grade_level) or grade_num
    profile['gradeLevel'] = _normalize_grade_label(grade_level)
    profile['updatedAt'] = now_iso
    store.set_document(LEARNING_PROFILES_COLLECTION, doc_id, profile, merge=True)
    return profile


def evaluate_submission_anti_guessing(
    *,
    question_format: str,
    elapsed_ms: int | None,
    reasoning_note: str | None = None,
    chosen_option_index: int | None = None,
) -> dict[str, Any]:
    """Kiểm định tự động nhịp đọc đề trong phòng thi chuẩn (không bắt người học gõ tay lý do)."""
    q_fmt = str(question_format or 'MULTIPLE_CHOICE').strip().upper()
    clean_note = (reasoning_note or '').strip()
    has_reasoning = len(clean_note) >= 3

    if (
        q_fmt == 'MULTIPLE_CHOICE'
        and chosen_option_index is not None
        and elapsed_ms is not None
        and int(elapsed_ms) < FAST_MCQ_GUESS_THRESHOLD_MS
        and not has_reasoning
    ):
        return {
            'guessingFlagged': True,
            'reasonVi': (
                f'Thao tác chọn nhanh dưới ngưỡng đọc đề ({int(elapsed_ms)}ms < {FAST_MCQ_GUESS_THRESHOLD_MS}ms); '
                'không tính cộng độ vững chuyên đề câu này.'
            ),
            'allowMasteryCredit': False,
            'elapsedMs': int(elapsed_ms),
        }

    return {
        'guessingFlagged': False,
        'reasonVi': '',
        'allowMasteryCredit': True,
        'elapsedMs': int(elapsed_ms) if elapsed_ms is not None else None,
    }


def record_practice_outcome_signal(
    store: FirestoreBankStore,
    db: Session,
    *,
    user_id: str,
    subject_code: str,
    grade_level: str,
    topic_id: str,
    topic_title_vi: str,
    is_correct: bool,
    misconception_vi: str = '',
    elapsed_ms: int | None = None,
    guessing_flagged: bool = False,
    archetype_key: str = '',
) -> dict[str, Any]:
    """Cập nhật cả lỗi sai lẫn ưu điểm theo chuyên đề sau khi làm câu luyện tập / đề chuyển."""
    canon_subj = _normalize_subject(subject_code)
    clean_tid = (topic_id or f'{canon_subj.lower()}_core').strip()[:64]
    clean_title = (topic_title_vi or clean_tid).strip()[:160]
    now_dt = datetime.now(timezone.utc)
    now_iso = now_dt.isoformat()

    # 1. Cập nhật SQL SubjectMemory & TopicProgress (chỉ cộng mastery nếu không bị gắn cờ khoanh lụi)
    mem = _get_or_create_subject_memory(
        db,
        user_id=user_id,
        subject_code=canon_subj,
        grade_level=grade_level,
    )
    tp = db.scalar(
        select(TopicProgress).where(
            TopicProgress.user_id == user_id,
            TopicProgress.topic_id == clean_tid,
        )
    )
    if tp is None:
        tp = TopicProgress(
            user_id=user_id,
            topic_id=clean_tid,
            subject_code=canon_subj,
            attempts=0,
            correct=0,
        )
        db.add(tp)

    tp.attempts += 1
    mem.attempts_count += 1
    mem.last_practiced_at = now_dt
    if clean_title:
        mem.current_topic = clean_title

    if is_correct and not guessing_flagged:
        tp.correct += 1
        mem.correct_count += 1
        mem.mastery_score = min(100, int(mem.mastery_score or 50) + 6)
    elif not is_correct:
        mem.mastery_score = max(10, int(mem.mastery_score or 50) - 4)

    db.flush()

    # 2. Cập nhật Firestore dual-store user_learning_profiles
    doc_id, profile = _load_or_init_profile_doc(
        store,
        user_id=user_id,
        subject_code=canon_subj,
        grade_level=grade_level,
    )
    topic_stats: dict[str, Any] = dict(profile.get('topicStats') or {})
    t_stat = dict(
        topic_stats.get(clean_tid)
        or {
            'topicId': clean_tid,
            'topicTitleVi': clean_title,
            'attempts': 0,
            'correct': 0,
            'creditedCorrect': 0,
            'wrongCount': 0,
            'guessingFlaggedCount': 0,
            'lastElapsedMs': None,
            'lastOutcomeAt': now_iso,
        }
    )
    t_stat['topicTitleVi'] = clean_title or t_stat.get('topicTitleVi') or clean_tid
    t_stat['attempts'] = int(t_stat.get('attempts') or 0) + 1
    if is_correct:
        t_stat['correct'] = int(t_stat.get('correct') or 0) + 1
        if not guessing_flagged:
            t_stat['creditedCorrect'] = int(t_stat.get('creditedCorrect') or 0) + 1
    else:
        t_stat['wrongCount'] = int(t_stat.get('wrongCount') or 0) + 1

    if guessing_flagged:
        t_stat['guessingFlaggedCount'] = int(t_stat.get('guessingFlaggedCount') or 0) + 1
        profile['guessingEventsCount'] = int(profile.get('guessingEventsCount') or 0) + 1

    if elapsed_ms is not None:
        t_stat['lastElapsedMs'] = int(elapsed_ms)
    t_stat['lastOutcomeAt'] = now_iso
    topic_stats[clean_tid] = t_stat
    profile['topicStats'] = topic_stats

    clean_arch = str(archetype_key or '').strip()[:64]
    if clean_arch:
        arch_stats: dict[str, Any] = dict(profile.get('archetypeStats') or {})
        a_stat = dict(
            arch_stats.get(clean_arch)
            or {'archetypeKey': clean_arch, 'topicId': clean_tid, 'attempts': 0, 'correct': 0, 'wrong': 0}
        )
        a_stat['topicId'] = clean_tid
        a_stat['attempts'] = int(a_stat.get('attempts') or 0) + 1
        if is_correct and not guessing_flagged:
            a_stat['correct'] = int(a_stat.get('correct') or 0) + 1
        elif not is_correct:
            a_stat['wrong'] = int(a_stat.get('wrong') or 0) + 1
        a_stat['lastOutcomeAt'] = now_iso
        arch_stats[clean_arch] = a_stat
        profile['archetypeStats'] = arch_stats

    errors_list: list[dict[str, Any]] = [
        dict(e) for e in (profile.get('errors') or []) if isinstance(e, dict)
    ]
    resolved_list: list[dict[str, Any]] = [
        dict(e) for e in (profile.get('resolvedErrors') or []) if isinstance(e, dict)
    ]
    strengths_list: list[dict[str, Any]] = [
        dict(s) for s in (profile.get('strengths') or []) if isinstance(s, dict)
    ]

    if not is_correct:
        note = (misconception_vi or '').strip()[:240] or f'Cần rà lại lỗi ở chuyên đề {clean_title}.'
        existing_err = next((e for e in errors_list if e.get('topicId') == clean_tid), None)
        if existing_err is not None:
            existing_err['topicTitleVi'] = clean_title
            existing_err['misconceptionVi'] = note
            existing_err['occurrences'] = int(existing_err.get('occurrences') or 1) + 1
            existing_err['lastSeenAt'] = now_iso
            existing_err['resolved'] = False
        else:
            errors_list.insert(
                0,
                {
                    'topicId': clean_tid,
                    'topicTitleVi': clean_title,
                    'misconceptionVi': note,
                    'occurrences': 1,
                    'lastSeenAt': now_iso,
                    'resolved': False,
                },
            )
        # Thu hồi ưu điểm / lỗi đã vá nếu làm sai khiến tỷ lệ đúng tụt xuống dưới ngưỡng
        att_n = max(1, int(t_stat['attempts']))
        cred_n = int(t_stat['creditedCorrect'])
        wrong_n = int(t_stat['wrongCount'])
        acc_pct = round((cred_n / att_n) * 100)
        if acc_pct < 75 or wrong_n > cred_n:
            strengths_list = [s for s in strengths_list if s.get('topicId') != clean_tid]
            resolved_list = [r for r in resolved_list if r.get('topicId') != clean_tid]
    elif not guessing_flagged:
        att_n = max(1, int(t_stat['attempts']))
        cred_n = int(t_stat['creditedCorrect'])
        wrong_n = int(t_stat['wrongCount'])
        acc_pct = round((cred_n / att_n) * 100)

        # Chỉ đánh dấu đã vá lỗi nếu đạt tỷ lệ đúng >= 75% hoặc chưa có lỗi sai nào trên chủ đề này
        if acc_pct >= 75 or wrong_n == 0:
            remaining_errors: list[dict[str, Any]] = []
            for err in errors_list:
                if err.get('topicId') == clean_tid:
                    resolved_entry = {**err, 'resolved': True, 'resolvedAt': now_iso}
                    resolved_list = [r for r in resolved_list if r.get('topicId') != clean_tid]
                    resolved_list.insert(0, resolved_entry)
                else:
                    remaining_errors.append(err)
            errors_list = remaining_errors

        # Chỉ đưa vào Ưu điểm khi tỷ lệ đúng >= 75% và (đúng >= 2 lần hoặc chưa sai câu nào)
        if acc_pct >= 75 and (cred_n >= 2 or wrong_n == 0):
            existing_str = next((s for s in strengths_list if s.get('topicId') == clean_tid), None)
            if existing_str is not None:
                existing_str['topicTitleVi'] = clean_title
                existing_str['accuracyPercent'] = acc_pct
                existing_str['creditedCorrect'] = cred_n
                existing_str['attempts'] = att_n
                existing_str['updatedAt'] = now_iso
            else:
                strengths_list.insert(
                    0,
                    {
                        'topicId': clean_tid,
                        'topicTitleVi': clean_title,
                        'accuracyPercent': acc_pct,
                        'creditedCorrect': cred_n,
                        'attempts': att_n,
                        'updatedAt': now_iso,
                    },
                )
        else:
            strengths_list = [s for s in strengths_list if s.get('topicId') != clean_tid]

    profile['errors'] = errors_list[:20]
    profile['resolvedErrors'] = resolved_list[:20]
    profile['strengths'] = strengths_list[:20]
    profile['masteryScore'] = int(mem.mastery_score or 50)
    profile['updatedAt'] = now_iso
    store.set_document(LEARNING_PROFILES_COLLECTION, doc_id, profile, merge=True)
    return profile


def synthesize_subject_learning_profile(
    store: FirestoreBankStore,
    db: Session,
    *,
    user_id: str,
    subject_code: str,
    grade_level: str = 'Lớp 12',
) -> dict[str, Any]:
    """Tổng hợp hồ sơ năng lực đơn môn: Lỗi sai + Ưu điểm + Chủ đề đã hỏi NPC + Gợi ý Bộ đề chuyển."""
    canon_subj = _normalize_subject(subject_code)
    aliases = _subject_query_aliases(canon_subj)
    doc_id = make_learning_profile_doc_id(user_id, canon_subj)

    stored = store.get_document(LEARNING_PROFILES_COLLECTION, doc_id) or {}
    mem = db.scalar(
        select(SubjectMemory).where(
            SubjectMemory.user_id == user_id,
            SubjectMemory.subject_code.in_(aliases),
        )
    )
    sql_topics = list(
        db.scalars(
            select(TopicProgress).where(
                TopicProgress.user_id == user_id,
                TopicProgress.subject_code.in_(aliases),
            )
        )
    )

    topic_stats: dict[str, dict[str, Any]] = {
        str(k): dict(v)
        for k, v in (stored.get('topicStats') or {}).items()
        if isinstance(v, dict)
    }

    # Hợp nhất thêm TopicProgress từ SQL nếu chưa có trong Firestore mirror
    for tp in sql_topics:
        tid = str(tp.topic_id)
        if tid not in topic_stats:
            topic_stats[tid] = {
                'topicId': tid,
                'topicTitleVi': tid,
                'attempts': int(tp.attempts or 0),
                'correct': int(tp.correct or 0),
                'creditedCorrect': int(tp.correct or 0),
                'wrongCount': max(0, int(tp.attempts or 0) - int(tp.correct or 0)),
                'guessingFlaggedCount': 0,
            }

    errors: list[dict[str, Any]] = [
        dict(e) for e in (stored.get('errors') or []) if isinstance(e, dict) and not e.get('resolved')
    ]
    resolved_errors: list[dict[str, Any]] = [
        dict(e) for e in (stored.get('resolvedErrors') or []) if isinstance(e, dict)
    ]
    strengths: list[dict[str, Any]] = [
        dict(s) for s in (stored.get('strengths') or []) if isinstance(s, dict)
    ]
    npc_asked_topics: list[dict[str, Any]] = [
        dict(n) for n in (stored.get('npcAskedTopics') or []) if isinstance(n, dict)
    ]

    weak_topics: list[str] = []
    strong_topics: list[str] = []

    for e in errors:
        tid = str(e.get('topicId') or '').strip()
        if tid and tid not in weak_topics:
            weak_topics.append(tid)

    for tid, st in topic_stats.items():
        att = int(st.get('attempts') or 0)
        cred = int(st.get('creditedCorrect', st.get('correct', 0)) or 0)
        wrong = int(st.get('wrongCount') or max(0, att - int(st.get('correct') or 0)))
        if att <= 0:
            continue
        acc = (cred / att) * 100.0
        if wrong > cred or acc < 70.0:
            strengths = [s for s in strengths if s.get('topicId') != tid]
            resolved_errors = [r for r in resolved_errors if r.get('topicId') != tid]
            if tid not in weak_topics:
                weak_topics.append(tid)
            if not any(e.get('topicId') == tid for e in errors):
                errors.append(
                    {
                        'topicId': tid,
                        'topicTitleVi': str(st.get('topicTitleVi') or tid),
                        'misconceptionVi': f'Tỷ lệ đúng hiện đạt {round(acc)}% ({cred}/{att} câu).',
                        'occurrences': wrong,
                        'resolved': False,
                    }
                )
        elif acc >= 75.0 and (cred >= 2 or wrong == 0):
            if tid not in strong_topics:
                strong_topics.append(tid)
            if not any(s.get('topicId') == tid for s in strengths):
                strengths.append(
                    {
                        'topicId': tid,
                        'topicTitleVi': str(st.get('topicTitleVi') or tid),
                        'accuracyPercent': round(acc),
                        'creditedCorrect': cred,
                        'attempts': att,
                    }
                )
        else:
            strengths = [s for s in strengths if s.get('topicId') != tid]

    for s in strengths:
        tid = str(s.get('topicId') or '').strip()
        if tid and tid not in strong_topics and tid not in weak_topics:
            strong_topics.append(tid)

    npc_topic_ids = [
        str(n.get('topicId') or '').strip()
        for n in npc_asked_topics
        if str(n.get('topicId') or '').strip()
    ]

    mastery_score = int(mem.mastery_score if mem is not None else stored.get('masteryScore') or 50)
    score_val = _estimate_score_band(mastery_score)
    recommended_target_tier = 4 if mastery_score >= 75 else (3 if mastery_score >= 55 else 2)

    focus_candidates: list[str] = []
    for e in errors[:2]:
        title = str(e.get('topicTitleVi') or e.get('topicId') or '').strip()
        if title and title not in focus_candidates:
            focus_candidates.append(title)
    for n in npc_asked_topics[:2]:
        title = str(n.get('topicTitleVi') or n.get('topicId') or '').strip()
        if title and title not in focus_candidates:
            focus_candidates.append(title)

    if focus_candidates:
        recommended_focus = (
            f'Ưu tiên vá {len(weak_topics)} điểm hổng & chủ đề vừa hỏi NPC: '
            + ', '.join(focus_candidates[:3])
        )
    else:
        recommended_focus = (
            f'Duy trì 60% trọng tâm tuần học & nâng mức độ thử thách môn {canon_subj}.'
        )

    total_attempts = sum(int(s.get('attempts') or 0) for s in topic_stats.values())
    total_credited = sum(int(s.get('creditedCorrect', s.get('correct', 0)) or 0) for s in topic_stats.values())
    overall_acc = round((total_credited / total_attempts) * 100) if total_attempts > 0 else 0

    effectiveness_summary = {
        'masteryScore': mastery_score,
        'masteryPercent': mastery_score,
        'estimatedScore': score_val,
        'scoreBandLabel': _format_score_band_label(score_val),
        'totalPracticed': total_attempts,
        'creditedCorrect': total_credited,
        'accuracyPercent': overall_acc,
        'activeErrorCount': len(errors),
        'resolvedErrorCount': len(resolved_errors),
        'strengthCount': len(strengths),
        'npcSignalCount': len(npc_asked_topics),
        'guessingEventsCount': int(stored.get('guessingEventsCount') or 0),
    }

    weak_archetypes: list[str] = []
    for a_key, a_stat in (stored.get('archetypeStats') or {}).items():
        if isinstance(a_stat, dict):
            w_n = int(a_stat.get('wrong') or 0)
            c_n = int(a_stat.get('correct') or 0)
            if w_n > 0 and w_n >= c_n:
                weak_archetypes.append(str(a_key))
    weak_archetypes.sort(
        key=lambda k: int(((stored.get('archetypeStats') or {}).get(k) or {}).get('wrong') or 0),
        reverse=True,
    )

    return {
        'profileId': doc_id,
        'userId': user_id,
        'subjectCode': canon_subj,
        'gradeLevel': _normalize_grade_label(grade_level or (mem.grade_level if mem else None)),
        'masteryScore': mastery_score,
        'masteryPercent': mastery_score,
        'recommendedTargetTier': recommended_target_tier,
        'scoreBandEstimate': _format_score_band_label(score_val),
        'errors': errors,
        'resolvedErrors': resolved_errors,
        'strengths': strengths,
        'weakTopics': weak_topics,
        'weakArchetypes': weak_archetypes[:12],
        'strongTopics': strong_topics,
        'npcAskedTopics': npc_asked_topics,
        'npcTopicIds': npc_topic_ids,
        'recommendedTransitionFocus': recommended_focus,
        'effectivenessSummary': effectiveness_summary,
    }


def compute_post_exam_effectiveness_delta(
    store: FirestoreBankStore,
    db: Session,
    *,
    user_id: str,
    subject_code: str,
    reviews: list[dict[str, Any]],
    pre_mastery: int,
) -> dict[str, Any]:
    """Tính mức tiến bộ (Mastery delta, lỗi đã vá, ưu điểm củng cố, delta thang điểm QĐ 764)."""
    canon_subj = _normalize_subject(subject_code)
    profile = synthesize_subject_learning_profile(
        store,
        db,
        user_id=user_id,
        subject_code=canon_subj,
    )
    post_mastery = int(profile.get('masteryScore') or pre_mastery)
    mastery_delta = post_mastery - int(pre_mastery)

    band_before = _estimate_score_band(pre_mastery)
    band_after = _estimate_score_band(post_mastery)
    score_band_delta = round(band_after - band_before, 2)

    resolved_err_ids = {
        str(e.get('topicId') or '') for e in (profile.get('resolvedErrors') or [])
    }
    resolved_in_exam: list[str] = []
    reinforced_strengths: list[str] = []
    new_errors: list[str] = []

    for rev in reviews:
        tid = str(rev.get('topic') or rev.get('topicId') or '').strip()
        title = str(rev.get('topicTitleVi') or tid).strip()
        is_ok = bool(rev.get('isCorrect'))
        guessing = bool((rev.get('antiGuessing') or {}).get('guessingFlagged'))
        if is_ok and not guessing:
            if tid and tid in resolved_err_ids and title not in resolved_in_exam:
                resolved_in_exam.append(title)
            elif title and title not in reinforced_strengths:
                reinforced_strengths.append(title)
        elif not is_ok:
            if title and title not in new_errors:
                new_errors.append(title)

    return {
        'subjectCode': canon_subj,
        'preMastery': int(pre_mastery),
        'postMastery': post_mastery,
        'masteryDelta': mastery_delta,
        'estimatedScoreBefore': band_before,
        'estimatedScoreAfter': band_after,
        'scoreBandDelta': score_band_delta,
        'resolvedErrors': resolved_in_exam,
        'reinforcedStrengths': reinforced_strengths,
        'newErrors': new_errors,
        'nextTransitionFocus': profile.get('recommendedTransitionFocus', ''),
    }
