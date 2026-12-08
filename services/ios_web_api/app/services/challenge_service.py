from __future__ import annotations

from datetime import datetime, timezone
from typing import Any
from zoneinfo import ZoneInfo, ZoneInfoNotFoundError

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.config import IosWebApiSettings
from app.db import AlarmSession, User
from app.envelope import AppError
from app.realtime import RealtimeHub
from app.repositories.auth_repository import AuthRepository
from app.repositories.challenge_repository import ChallengeRepository
from app.schemas import ChallengeSubmitBody


def _normalize_numeric_or_text(val: str) -> str:
    clean = val.strip().lower().replace(' ', '').replace(',', '.')
    try:
        num = float(clean)
        if num.is_integer():
            return str(int(num))
        return f'{num:.4f}'.rstrip('0').rstrip('.')
    except ValueError:
        return clean


class ChallengeService:
    def __init__(self, db: Session, cfg: IosWebApiSettings, hub: RealtimeHub) -> None:
        self.db = db
        self.cfg = cfg
        self.hub = hub
        self.repo = ChallengeRepository(db)
        self.auth_repo = AuthRepository(db)

    def today_local_date(self, tz_name: str = 'Asia/Ho_Chi_Minh') -> str:
        try:
            tz = ZoneInfo(tz_name or 'Asia/Ho_Chi_Minh')
        except ZoneInfoNotFoundError:
            tz = ZoneInfo('Asia/Ho_Chi_Minh')
        return datetime.now(timezone.utc).astimezone(tz).date().isoformat()

    def get_wake_challenge(
        self,
        user: User,
        *,
        alarm_id: str = 'morning_default',
        subject_code: str | None = None,
    ) -> dict[str, Any]:
        subjects = (
            [subject_code.strip().upper()]
            if subject_code and subject_code.strip()
            else list(user.selected_subjects_json or ['TOAN'])
        )
        deck = self.repo.load_challenge_deck(
            subject_codes=subjects,
            grade_band=user.grade_band or 'Lớp 12',
            limit=3,
        )
        if not deck:
            raise AppError(404, 'NO_QUESTION_AVAILABLE', 'Chưa tải được câu hỏi. Bạn hãy bấm thử lại.')

        # Trả câu hỏi đang mở mà KHÔNG lộ đáp án trước khi nộp
        public_items = [self._strip_answer_keys(q) for q in deck]
        return {
            'alarmId': alarm_id,
            'localDate': self.today_local_date(user.time_zone),
            'question': public_items[0],
            'backupQuestions': public_items[1:],
        }

    def get_offline_deck(self, user: User) -> dict[str, Any]:
        """Gói 5 câu hỏi đa dạng lưu sẵn trên máy để giải ngay cả khi rớt mạng lúc tắt chuông sáng."""
        deck = self.repo.load_challenge_deck(
            subject_codes=list(user.selected_subjects_json or ['TOAN', 'VAT_LY', 'TIENG_ANH']),
            grade_band=user.grade_band or 'Lớp 12',
            limit=5,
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

        is_correct, feedback_vi = self._grade_submission(question, body)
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
            # Bất biến sản phẩm MindClock: gợi ý 1 bước từ lần sai rõ thứ 3, lần 5 cho phép bỏ lượt 0 thưởng
            return {
                'isCorrect': False,
                'completed': False,
                'wrongAttempts': wrong_count,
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
        result_payload = {
            'isCorrect': True,
            'completed': True,
            'statusLabelVi': 'Đã dậy & hoàn thành',
            'messageVi': 'Chính xác! Đã báo cho nhóm học của bạn biết bạn đã dậy và hoàn thành bài sáng nay.',
            'explanationVi': str(question.get('explanationVi') or ''),
            'xpAwarded': completion['xpAwarded'],
            'coinsAwarded': completion['coinsAwarded'],
            'totalCoins': completion['totalCoins'],
            'localDate': completion['localDate'],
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
                'statusLabelVi': 'Đã dậy & hoàn thành',
                'updatedGroupIds': completion['updatedGroupIds'],
            },
        )
        return result_payload

    def _strip_answer_keys(self, q: dict[str, Any]) -> dict[str, Any]:
        fmt = str(q.get('questionFormat') or 'multiple_choice')
        out: dict[str, Any] = {
            'questionId': q['questionId'],
            'subjectCode': q['subjectCode'],
            'subjectLabelVi': q['subjectLabelVi'],
            'gradeBand': q['gradeBand'],
            'topicTitleVi': q['topicTitleVi'],
            'questionFormat': fmt,
            'formatLabelVi': q['formatLabelVi'],
            'prompt': q['prompt'],
        }
        if fmt == 'multiple_choice':
            out['options'] = list(q.get('options') or [])
        elif fmt == 'true_false':
            out['statements'] = [
                {'key': s['key'], 'textVi': s['textVi']}
                for s in (q.get('statements') or [])
            ]
        elif fmt == 'short_answer':
            out['unitHintVi'] = str(q.get('unitHintVi') or 'Điền đáp số ngắn gọn')
        return out

    def _grade_submission(
        self, q: dict[str, Any], body: ChallengeSubmitBody
    ) -> tuple[bool, str]:
        fmt = str(q.get('questionFormat') or 'multiple_choice')
        if fmt == 'multiple_choice':
            if body.chosen_option_index is None:
                raise AppError(422, 'MISSING_ANSWER', 'Bạn hãy chọn 1 đáp án trước khi nộp.')
            ok = int(body.chosen_option_index) == int(q.get('correctIndex') or 0)
            return (
                ok,
                'Đáp án đúng!' if ok else 'Chưa đúng rồi, bạn đọc kỹ lại đề và thử lại nhé.',
            )

        if fmt == 'true_false':
            stmts = q.get('statements') or []
            choices = body.true_false_choices
            if not choices or len(choices) != len(stmts):
                raise AppError(422, 'MISSING_TF_CHOICES', 'Bạn hãy chọn đủ Đúng hoặc Sai cho cả 4 ý.')
            wrong_keys = [
                stmts[i]['key']
                for i in range(len(stmts))
                if bool(choices[i]) != bool(stmts[i]['isTrue'])
            ]
            if not wrong_keys:
                return True, 'Cả 4 ý đều chính xác!'
            return (
                False,
                f"Còn nhầm ở ý {', '.join(wrong_keys)}. Bạn kiểm tra lại rồi bấm nộp nhé.",
            )

        raw_txt = (body.short_answer_text or '').strip()
        if not raw_txt:
            raise AppError(422, 'MISSING_SHORT_ANSWER', 'Bạn hãy nhập đáp số trước khi nộp.')
        norm_student = _normalize_numeric_or_text(raw_txt)
        accepted = q.get('acceptedAnswers') or [q.get('shortAnswerCanonical') or '']
        norm_accepted = {_normalize_numeric_or_text(str(a)) for a in accepted if str(a).strip()}
        ok = norm_student in norm_accepted
        return (
            ok,
            'Đáp số chính xác!' if ok else 'Đáp số chưa khớp, bạn kiểm tra lại phép tính hoặc dấu phẩy nhé.',
        )
