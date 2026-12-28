from __future__ import annotations

from datetime import datetime, timedelta, timezone
from typing import Any
from zoneinfo import ZoneInfo, ZoneInfoNotFoundError

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.config import IosWebApiSettings
from app.db import (
    AlarmSession,
    CommitmentGroupMember,
    CommitmentPetCare,
    FocusShiftSession,
    TimetableSlot,
    TopicProgress,
    User,
    UserWallet,
    WalletLedger,
    XpLedger,
)
from app.envelope import AppError
from app.realtime import RealtimeHub
from app.repositories.auth_repository import AuthRepository
from app.repositories.challenge_repository import ChallengeRepository
from app.schemas import (
    ChallengeSubmitBody,
    FocusShiftAnswerItem,
    FocusShiftStartBody,
    FocusShiftSubmitBody,
)
from app.security import clean_student_text, resolve_topic_title_vi, subject_label_vi


def normalize_numeric_or_text(val: str) -> str:
    clean = val.strip().lower().replace(' ', '').replace(',', '.')
    try:
        num = float(clean)
        if num.is_integer():
            return str(int(num))
        return f'{num:.4f}'.rstrip('0').rstrip('.')
    except ValueError:
        return clean


def strip_public_question(q: dict[str, Any]) -> dict[str, Any]:
    fmt = str(q.get('questionFormat') or 'multiple_choice')
    out: dict[str, Any] = {
        'questionId': q['questionId'],
        'subjectCode': q['subjectCode'],
        'subjectLabelVi': clean_student_text(str(q.get('subjectLabelVi') or '')),
        'gradeBand': q['gradeBand'],
        'topicTitleVi': clean_student_text(str(q.get('topicTitleVi') or 'Bài tập trọng tâm')) or 'Bài tập trọng tâm',
        'questionFormat': fmt,
        'formatLabelVi': clean_student_text(str(q.get('formatLabelVi') or '')) or 'Chọn đáp án đúng',
        'prompt': clean_student_text(str(q.get('prompt') or '')),
    }
    if fmt == 'multiple_choice':
        out['options'] = [clean_student_text(str(o)) for o in (q.get('options') or [])]
    elif fmt == 'true_false':
        out['statements'] = [
            {'key': s['key'], 'textVi': clean_student_text(str(s.get('textVi') or ''))}
            for s in (q.get('statements') or [])
        ]
    elif fmt == 'short_answer':
        out['unitHintVi'] = clean_student_text(str(q.get('unitHintVi') or 'Điền đáp số ngắn gọn')) or 'Điền đáp số ngắn gọn'
    return out


def grade_question_submission(
    q: dict[str, Any],
    *,
    chosen_option_index: int | None = None,
    true_false_choices: list[bool] | None = None,
    short_answer_text: str | None = None,
) -> tuple[bool, str]:
    fmt = str(q.get('questionFormat') or 'multiple_choice')
    if fmt == 'multiple_choice':
        if chosen_option_index is None:
            raise AppError(422, 'MISSING_ANSWER', 'Bạn hãy chọn 1 đáp án trước khi nộp.')
        ok = int(chosen_option_index) == int(q.get('correctIndex') or 0)
        return (
            ok,
            'Đáp án đúng!' if ok else 'Chưa đúng rồi, bạn đọc kỹ lại đề và thử lại nhé.',
        )

    if fmt == 'true_false':
        stmts = q.get('statements') or []
        if not true_false_choices or len(true_false_choices) != len(stmts):
            raise AppError(422, 'MISSING_TF_CHOICES', 'Bạn hãy chọn đủ Đúng hoặc Sai cho cả 4 ý.')
        wrong_keys = [
            stmts[i]['key']
            for i in range(len(stmts))
            if bool(true_false_choices[i]) != bool(stmts[i]['isTrue'])
        ]
        if not wrong_keys:
            return True, 'Cả 4 ý đều chính xác!'
        correct_count = len(stmts) - len(wrong_keys)
        return (
            False,
            f'Đã khớp {correct_count}/{len(stmts)} ý — còn {len(wrong_keys)} ý chưa chính xác. Bạn rà lại dữ kiện đề bài rồi bấm nộp nhé.',
        )

    raw_txt = (short_answer_text or '').strip()
    if not raw_txt:
        raise AppError(422, 'MISSING_SHORT_ANSWER', 'Bạn hãy nhập đáp số trước khi nộp.')
    norm_student = normalize_numeric_or_text(raw_txt)
    accepted = q.get('acceptedAnswers') or [q.get('shortAnswerCanonical') or '']
    norm_accepted = {normalize_numeric_or_text(str(a)) for a in accepted if str(a).strip()}
    ok = norm_student in norm_accepted
    return (
        ok,
        'Đáp số chính xác!' if ok else 'Đáp số chưa khớp, bạn kiểm tra lại phép tính hoặc dấu phẩy nhé.',
    )


class ChallengeService:
    CHECKOUT_WINDOW_SECONDS = 90

    def __init__(self, db: Session, cfg: IosWebApiSettings, hub: RealtimeHub) -> None:
        self.db = db
        self.cfg = cfg
        self.hub = hub
        self.repo = ChallengeRepository(db)
        self.auth_repo = AuthRepository(db)

    def today_local_date(self, tz_name: str = 'Asia/Ho_Chi_Minh') -> str:
        return self._now_local(tz_name).date().isoformat()

    def _now_local(self, tz_name: str = 'Asia/Ho_Chi_Minh') -> datetime:
        try:
            tz = ZoneInfo(tz_name or 'Asia/Ho_Chi_Minh')
        except ZoneInfoNotFoundError:
            tz = ZoneInfo('Asia/Ho_Chi_Minh')
        return datetime.now(timezone.utc).astimezone(tz)

    def _period_labels_vi(self, tz_name: str = 'Asia/Ho_Chi_Minh') -> tuple[str, str]:
        hour = self._now_local(tz_name).hour
        if 4 <= hour < 11:
            return ('buổi sáng', 'Đã dậy & hoàn thành')
        if 11 <= hour < 14:
            return ('buổi trưa', 'Đã mở khóa ca trưa')
        if 14 <= hour < 18:
            return ('buổi chiều', 'Đã mở khóa ca chiều')
        return ('buổi tối', 'Đã mở khóa ca tối')

    def _resolve_today_timetable_subjects(self, user: User) -> list[str]:
        try:
            tz = ZoneInfo(user.time_zone or 'Asia/Ho_Chi_Minh')
        except ZoneInfoNotFoundError:
            tz = ZoneInfo('Asia/Ho_Chi_Minh')
        today_weekday = datetime.now(timezone.utc).astimezone(tz).isoweekday()
        slots = self.db.scalars(
            select(TimetableSlot)
            .where(
                TimetableSlot.user_id == user.id,
                TimetableSlot.weekday == today_weekday,
            )
            .order_by(TimetableSlot.position.asc())
        ).all()
        from_timetable = [
            s.subject_code.strip().upper()
            for s in slots
            if s.subject_code and s.subject_code.strip()
        ]
        if from_timetable:
            return list(dict.fromkeys(from_timetable))
        return list(user.selected_subjects_json or ['TOAN'])

    def get_wake_challenge(
        self,
        user: User,
        *,
        alarm_id: str = 'morning_default',
        subject_code: str | None = None,
    ) -> dict[str, Any]:
        cleaned_subj = (subject_code or '').strip().upper()
        if cleaned_subj and cleaned_subj != 'AUTO':
            subjects = [cleaned_subj]
        else:
            subjects = self._resolve_today_timetable_subjects(user)
        matrix_ctx = self.repo.find_active_matrix_context(
            user_id=user.id,
            subject_codes=subjects,
        )
        now_local = self._now_local(user.time_zone)
        rotation_seed = now_local.toordinal() + now_local.hour + sum(ord(ch) for ch in alarm_id)
        deck = self.repo.load_challenge_deck(
            subject_codes=subjects,
            grade_band=user.grade_band or 'Lớp 12',
            limit=3,
            user_id=user.id,
            matrix_topic_ids=list(matrix_ctx['topicIds']) if matrix_ctx else None,
            rotation_seed=rotation_seed,
        )
        if not deck:
            raise AppError(404, 'NO_QUESTION_AVAILABLE', 'Chưa tải được câu hỏi. Bạn hãy bấm thử lại.')

        public_items = [strip_public_question(q) for q in deck]
        resp: dict[str, Any] = {
            'alarmId': alarm_id,
            'localDate': self.today_local_date(user.time_zone),
            'question': public_items[0],
            'backupQuestions': public_items[1:],
        }
        if matrix_ctx is not None:
            resp['activeMatrix'] = {
                'matrixId': matrix_ctx['matrixId'],
                'titleVi': matrix_ctx['titleVi'],
                'scope': matrix_ctx['scope'],
                'subjectCode': matrix_ctx['subjectCode'],
                'topicTitleVi': matrix_ctx['topicTitleVi'],
            }
        return resp

    def get_offline_deck(self, user: User) -> dict[str, Any]:
        deck = self.repo.load_challenge_deck(
            subject_codes=list(user.selected_subjects_json or ['TOAN', 'VAT_LY', 'TIENG_ANH']),
            grade_band=user.grade_band or 'Lớp 12',
            limit=6,
            user_id=user.id,
        )
        return {
            'generatedAt': datetime.now(timezone.utc).isoformat(),
            'items': deck,
        }

    async def submit_challenge(
        self,
        user: User,
        body: ChallengeSubmitBody,
        *,
        idempotency_key: str | None = None,
    ) -> dict[str, Any]:
        raw_payload = body.model_dump(by_alias=True)
        eff_key = idempotency_key or f'challenge:{body.client_attempt_id}'
        cached = self.auth_repo.lookup_idempotency(
            user_id=user.id,
            route='POST:/api/v1/challenges/submit',
            key=eff_key,
            payload=raw_payload,
        )
        if cached is not None:
            return cached

        question = self.repo.find_question_by_id(body.question_id)
        if question is None:
            raise AppError(404, 'QUESTION_NOT_FOUND', 'Không tìm thấy câu hỏi này. Bạn hãy đổi câu mới.')

        is_correct, feedback_vi = grade_question_submission(
            question,
            chosen_option_index=body.chosen_option_index,
            true_false_choices=body.true_false_choices,
            short_answer_text=body.short_answer_text,
        )
        local_date = self.today_local_date(user.time_zone)
        local_session_id = f'ios_wake_{body.alarm_id}_{local_date}'

        if not is_correct:
            sess = self.db.scalar(
                select(AlarmSession).where(
                    AlarmSession.user_id == user.id,
                    AlarmSession.local_session_id == local_session_id,
                )
            )
            if sess is None:
                sess = AlarmSession(
                    user_id=user.id,
                    alarm_id=body.alarm_id,
                    local_session_id=local_session_id,
                    question_id=body.question_id,
                    question_revision=1,
                    local_date=local_date,
                    time_zone=user.time_zone or 'Asia/Ho_Chi_Minh',
                    state='active',
                    wrong_attempts=1,
                )
                self.db.add(sess)
            else:
                sess.wrong_attempts += 1
            self.db.commit()
            wrong_count = sess.wrong_attempts
            # Gợi ý 1 bước từ lần sai rõ thứ 3, lần 5 mở bỏ lượt 0 thưởng
            return {
                'isCorrect': False,
                'completed': False,
                'wrongAttempts': wrong_count,
                'questionId': body.question_id,
                'messageVi': feedback_vi,
                'hintVi': str(question.get('hintVi') or '') if wrong_count >= 3 else None,
                'canSkipZeroReward': wrong_count >= 5,
            }

        completion = self.repo.record_completed_challenge_atomic(
            user_id=user.id,
            alarm_id=body.alarm_id,
            local_date=local_date,
            time_zone=user.time_zone or 'Asia/Ho_Chi_Minh',
            question=question,
            client_attempt_id=body.client_attempt_id,
        )
        armor_hit = completion.get('matrixArmorUpdated')
        period_vi, status_lbl_vi = self._period_labels_vi(user.time_zone)
        if period_vi == 'buổi sáng':
            base_msg = 'Chính xác! Đã báo cho nhóm học biết bạn đã dậy và hoàn thành khởi động buổi sáng.'
        else:
            base_msg = f'Chính xác! Đã báo cho nhóm học biết bạn đã mở khóa ca học {period_vi}.'
        if isinstance(armor_hit, dict) and int(armor_hit.get('damageDealt') or 0) > 0:
            base_msg = (
                f"{base_msg} Đã trừ {armor_hit['damageDealt']} giáp "
                f"\"{armor_hit.get('topicTitleVi') or ''}\" (còn {armor_hit['armorRemaining']})."
            )
        result_payload = {
            'isCorrect': True,
            'completed': True,
            'statusLabelVi': status_lbl_vi,
            'sessionPeriodVi': period_vi,
            'messageVi': base_msg,
            'explanationVi': str(question.get('explanationVi') or ''),
            'xpAwarded': completion['xpAwarded'],
            'coinsAwarded': completion['coinsAwarded'],
            'potPayoutCoins': completion.get('potPayoutCoins', 0),
            'totalCoins': completion['totalCoins'],
            'localDate': completion['localDate'],
            'matrixArmorUpdated': armor_hit,
        }
        self.auth_repo.save_idempotency(
            user_id=user.id,
            route='POST:/api/v1/challenges/submit',
            key=eff_key,
            payload=raw_payload,
            response_json=result_payload,
        )
        self.db.commit()

        await self.hub.publish_to_users(
            completion['notifyUserIds'],
            'member_awake_completed',
            {
                'userId': user.id,
                'alias': user.alias,
                'localDate': local_date,
                'sessionPeriodVi': period_vi,
                'statusLabelVi': status_lbl_vi,
                'updatedGroupIds': completion['updatedGroupIds'],
            },
        )
        return result_payload

    async def start_focus_shift(self, user: User, body: FocusShiftStartBody) -> dict[str, Any]:
        subj = body.subject_code.strip().upper()
        tid = body.topic_id.strip()
        if not tid:
            raise AppError(422, 'MISSING_TOPIC', 'Bạn hãy chọn chuyên đề đầu ca trước khi bấm giờ học.')
        topic_title = resolve_topic_title_vi(subj, tid, body.topic_label_vi)

        raw_deck = self.repo.load_challenge_deck(
            subject_codes=[subj, 'TOAN', 'VAT_LY', 'TIENG_ANH'],
            grade_band=user.grade_band or 'Lớp 12',
            limit=6,
        )
        prioritized = sorted(
            raw_deck,
            key=lambda q: (0 if q.get('topicId') == tid else (1 if q.get('subjectCode') == subj else 2)),
        )[:3]
        if not prioritized:
            raise AppError(404, 'NO_QUESTION_AVAILABLE', 'Chưa có bộ 3 câu chốt ca cho chuyên đề này.')

        for stale in self.db.scalars(
            select(FocusShiftSession).where(
                FocusShiftSession.user_id == user.id,
                FocusShiftSession.state.in_(['running', 'checkout_pending']),
            )
        ).all():
            stale.state = 'expired'

        shift = FocusShiftSession(
            user_id=user.id,
            subject_code=subj,
            topic_id=tid,
            topic_label_vi=topic_title,
            planned_minutes=body.planned_minutes,
            state='running',
            question_ids_json=[str(q['questionId']) for q in prioritized],
        )
        self.db.add(shift)
        self.db.commit()
        return self.serialize_focus_shift(shift)

    def open_focus_shift_checkout(self, user: User, shift_id: str) -> dict[str, Any]:
        shift = self.db.get(FocusShiftSession, shift_id)
        if shift is None or shift.user_id != user.id:
            raise AppError(404, 'SHIFT_NOT_FOUND', 'Không tìm thấy ca học đang chạy.')
        if shift.state in {'completed', 'expired'}:
            raise AppError(409, 'SHIFT_CLOSED', 'Ca học này đã chốt xong.')

        now = datetime.now(timezone.utc)
        if shift.state == 'running' or shift.checkout_deadline_at is None:
            shift.state = 'checkout_pending'
            shift.checkout_started_at = now
            shift.checkout_deadline_at = now + timedelta(seconds=self.CHECKOUT_WINDOW_SECONDS)
            self.db.commit()

        deadline = (
            shift.checkout_deadline_at
            if shift.checkout_deadline_at.tzinfo
            else shift.checkout_deadline_at.replace(tzinfo=timezone.utc)
        )
        rem_sec = max(0, int((deadline - now).total_seconds()))
        questions = []
        for qid in shift.question_ids_json or []:
            q = self.repo.find_question_by_id(qid)
            if q is not None:
                questions.append(strip_public_question(q))
        return {
            'shift': self.serialize_focus_shift(shift),
            'checkoutWindowSeconds': self.CHECKOUT_WINDOW_SECONDS,
            'remainingSeconds': rem_sec,
            'questions': questions,
        }

    async def submit_focus_shift_checkout(
        self,
        user: User,
        shift_id: str,
        body: FocusShiftSubmitBody,
        *,
        idempotency_key: str | None = None,
    ) -> dict[str, Any]:
        raw_payload = body.model_dump(by_alias=True)
        eff_key = idempotency_key or f'focus_checkout:{shift_id}'
        cached = self.auth_repo.lookup_idempotency(
            user_id=user.id,
            route=f'POST:/api/v1/focus-shifts/{shift_id}/submit',
            key=eff_key,
            payload=raw_payload,
        )
        if cached is not None:
            return cached

        shift = self.db.get(FocusShiftSession, shift_id)
        if shift is None or shift.user_id != user.id:
            raise AppError(404, 'SHIFT_NOT_FOUND', 'Không tìm thấy ca học cần chốt.')
        if shift.state in {'completed', 'expired'}:
            raise AppError(409, 'SHIFT_ALREADY_SETTLED', 'Ca học này đã được chốt trước đó.')

        now = datetime.now(timezone.utc)
        timed_out = body.elapsed_seconds > self.CHECKOUT_WINDOW_SECONDS
        if shift.checkout_deadline_at is not None:
            dl = (
                shift.checkout_deadline_at
                if shift.checkout_deadline_at.tzinfo
                else shift.checkout_deadline_at.replace(tzinfo=timezone.utc)
            )
            if now > dl + timedelta(seconds=5):
                timed_out = True

        answers_by_qid: dict[str, FocusShiftAnswerItem] = {
            a.question_id: a for a in body.answers
        }
        correct_count = 0
        wrong_question_ids: list[str] = []
        item_results: list[dict[str, Any]] = []

        if not timed_out:
            for qid in shift.question_ids_json or []:
                q = self.repo.find_question_by_id(qid)
                if q is None:
                    continue
                ans = answers_by_qid.get(qid)
                is_ok = False
                if ans is not None:
                    try:
                        is_ok, _ = grade_question_submission(
                            q,
                            chosen_option_index=ans.chosen_option_index,
                            true_false_choices=ans.true_false_choices,
                            short_answer_text=ans.short_answer_text,
                        )
                    except AppError:
                        is_ok = False
                if is_ok:
                    correct_count += 1
                else:
                    wrong_question_ids.append(qid)
                item_results.append(
                    {
                        'questionId': qid,
                        'isCorrect': is_ok,
                        'explanationVi': str(q.get('explanationVi') or ''),
                    }
                )

        base_coins = 15 if shift.planned_minutes < 25 else (25 if shift.planned_minutes < 45 else 40)
        if timed_out or correct_count == 0:
            ratio = 0.0
            shift.state = 'expired' if timed_out else 'completed'
        elif correct_count >= 2:
            ratio = 1.0
            shift.state = 'completed'
        else:
            ratio = 0.5
            shift.state = 'completed'

        awarded_mins = int(round(shift.planned_minutes * ratio))
        awarded_coins = int(round(base_coins * ratio))
        shift.correct_count = correct_count
        shift.awarded_minutes = awarded_mins
        shift.awarded_coins = awarded_coins
        shift.completed_at = now

        wallet = self.db.get(UserWallet, user.id)
        if wallet is None:
            wallet = UserWallet(user_id=user.id, coins=30)
            self.db.add(wallet)
            self.db.flush()

        if awarded_coins > 0:
            w_key = f'focus_shift_coin:{shift.id}'
            exists_w = self.db.scalar(
                select(WalletLedger).where(
                    WalletLedger.user_id == user.id,
                    WalletLedger.idempotency_key == w_key,
                )
            )
            if exists_w is None:
                wallet.coins += awarded_coins
                self.db.add(
                    WalletLedger(
                        user_id=user.id,
                        currency='coins',
                        delta=awarded_coins,
                        reason=f'Chốt ca học {shift.topic_label_vi} ({correct_count}/3 câu)',
                        source_type='focus_shift',
                        source_id=shift.id,
                        idempotency_key=w_key,
                    )
                )

        tp = self.db.get(TopicProgress, (user.id, shift.topic_id))
        total_q = max(1, len(shift.question_ids_json or []))
        if tp is None:
            self.db.add(
                TopicProgress(
                    user_id=user.id,
                    topic_id=shift.topic_id,
                    subject_code=shift.subject_code,
                    attempts=total_q,
                    correct=correct_count,
                )
            )
        else:
            tp.attempts += total_q
            tp.correct += correct_count

        if awarded_mins > 0:
            existing_shift_xp = self.db.scalar(
                select(XpLedger).where(
                    XpLedger.user_id == user.id,
                    XpLedger.source_type == 'focus_shift',
                    XpLedger.source_id == shift.id,
                    XpLedger.reason == 'focus_shift_completed',
                )
            )
            if existing_shift_xp is None:
                self.db.add(
                    XpLedger(
                        user_id=user.id,
                        source_type='focus_shift',
                        source_id=shift.id,
                        reason='focus_shift_completed',
                        delta=15,
                    )
                )
            local_date = self.today_local_date(user.time_zone)
            memberships = self.db.scalars(
                select(CommitmentGroupMember).where(
                    CommitmentGroupMember.user_id == user.id,
                    CommitmentGroupMember.status == 'active',
                )
            ).all()
            for m in memberships:
                existing_care = self.db.scalar(
                    select(CommitmentPetCare).where(
                        (
                            (CommitmentPetCare.group_id == m.group_id)
                            & (CommitmentPetCare.source_type == 'study_session')
                            & (CommitmentPetCare.source_id == shift.id)
                        )
                        | (
                            (CommitmentPetCare.group_id == m.group_id)
                            & (CommitmentPetCare.user_id == user.id)
                            & (CommitmentPetCare.local_date == local_date)
                            & (CommitmentPetCare.care_kind == 'study_care')
                        )
                    )
                )
                if existing_care is None:
                    self.db.add(
                        CommitmentPetCare(
                            group_id=m.group_id,
                            user_id=user.id,
                            local_date=local_date,
                            care_kind='study_care',
                            source_type='study_session',
                            source_id=shift.id,
                            xp_delta=10,
                        )
                    )

        if timed_out:
            msg_vi = 'Hết 90 giây chốt ca nên ca này không cộng phút học thật và Xu. Sẵn sàng thì mở ca mới nhé!'
        elif correct_count >= 2:
            msg_vi = f'Đạt {correct_count}/3 câu chốt ca! Cộng đủ +{awarded_mins} phút học thật và +{awarded_coins} Xu.'
        elif correct_count == 1:
            msg_vi = f'Đúng 1/3 câu chốt ca · Nhận +{awarded_mins} phút học thật và +{awarded_coins} Xu (50%). Có thể gửi câu sai lên nhóm để bạn cứu bồ!'
        else:
            msg_vi = 'Chưa đúng câu nào ở bước chốt ca nên ca này không cộng phút học và Xu. Bạn có thể gửi câu sai nhờ nhóm gỡ rối!'

        payload = {
            'shiftId': shift.id,
            'timedOut': timed_out,
            'correctCount': correct_count,
            'totalQuestions': len(shift.question_ids_json or []),
            'awardedMinutes': awarded_mins,
            'awardedCoins': awarded_coins,
            'walletCoins': wallet.coins,
            'wrongQuestionIds': wrong_question_ids,
            'results': item_results,
            'messageVi': msg_vi,
        }
        self.auth_repo.save_idempotency(
            user_id=user.id,
            route=f'POST:/api/v1/focus-shifts/{shift_id}/submit',
            key=eff_key,
            payload=raw_payload,
            response_json=payload,
        )
        self.db.commit()

        await self.hub.publish_to_users(
            [user.id],
            'focus_shift_completed',
            {
                'shiftId': shift.id,
                'awardedMinutes': awarded_mins,
                'awardedCoins': awarded_coins,
                'walletCoins': wallet.coins,
            },
        )
        return payload

    def serialize_focus_shift(self, shift: FocusShiftSession) -> dict[str, Any]:
        return {
            'shiftId': shift.id,
            'subjectCode': shift.subject_code,
            'subjectLabelVi': subject_label_vi(shift.subject_code),
            'topicId': shift.topic_id,
            'topicLabelVi': shift.topic_label_vi,
            'plannedMinutes': shift.planned_minutes,
            'state': shift.state,
            'chatLocked': shift.state == 'running',
            'startedAt': shift.started_at.isoformat(),
            'checkoutDeadlineAt': (
                shift.checkout_deadline_at.isoformat() if shift.checkout_deadline_at else None
            ),
        }
