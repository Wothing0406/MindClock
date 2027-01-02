from __future__ import annotations

from typing import Any
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.db import (
    AlarmSession,
    Attempt,
    CommitmentGroupMember,
    CommitmentPetCare,
    EvolvingFirestoreDoc,
    ExamMatrix,
    ExamMatrixCell,
    GroupStudyScheduleMember,
    Question,
    TopicProgress,
    UserWallet,
    WalletLedger,
    XpLedger,
)
from app.security import clean_student_text, subject_label_vi


# Bộ câu hỏi dự phòng chuẩn 3 dạng (Trắc nghiệm 4 lựa chọn · Đúng/Sai 4 ý · Điền đáp số ngắn)
# dùng khi DB mới khởi tạo hoặc tải gói làm bài ngoại tuyến trên iPhone.
CURATED_MULTI_FORMAT_QUESTIONS: list[dict[str, Any]] = [
    {
        'questionId': 'mc_ios_toan_mcq_01',
        'subjectCode': 'TOAN',
        'subjectLabelVi': 'Toán',
        'gradeBand': 'Lớp 12',
        'topicId': 'khao_sat_ham_so',
        'topicTitleVi': 'Đạo hàm và cực trị của hàm số',
        'questionFormat': 'multiple_choice',
        'formatLabelVi': 'Chọn 1 đáp án đúng',
        'prompt': 'Cho hàm số y = x³ - 3x + 2. Giá trị cực đại của hàm số đã cho bằng bao nhiêu?',
        'options': ['4', '0', '2', '-1'],
        'correctIndex': 0,
        'hintVi': 'Tính đạo hàm y\' = 3x² - 3 = 0 để tìm hai điểm x = -1 và x = 1, sau đó thay x = -1 vào y.',
        'explanationVi': 'Ta có y\' = 3x² - 3 = 0 ⇔ x = -1 hoặc x = 1. Bảng xét dấu đổi từ dương sang âm tại x = -1 nên giá trị cực đại là y(-1) = (-1)³ - 3(-1) + 2 = 4.',
    },
    {
        'questionId': 'mc_ios_toan_tf_02',
        'subjectCode': 'TOAN',
        'subjectLabelVi': 'Toán',
        'gradeBand': 'Lớp 12',
        'topicId': 'vecto_khong_gian_oxyz',
        'topicTitleVi': 'Hệ tọa độ trong không gian Oxyz',
        'questionFormat': 'true_false',
        'formatLabelVi': 'Chọn Đúng hoặc Sai cho từng ý',
        'prompt': 'Trong không gian Oxyz, cho điểm A(2; -1; 2) và mặt phẳng (P): x + 2y - 2z + 6 = 0.',
        'statements': [
            {'key': 'a', 'textVi': 'Hình chiếu vuông góc của điểm A lên mặt phẳng (Oxy) là điểm H(2; -1; 0).', 'isTrue': True},
            {'key': 'b', 'textVi': 'Một vectơ pháp tuyến của mặt phẳng (P) là n = (1; 2; 2).', 'isTrue': False},
            {'key': 'c', 'textVi': 'Điểm M(0; 0; 3) nằm trên mặt phẳng (P).', 'isTrue': True},
            {'key': 'd', 'textVi': 'Khoảng cách từ điểm A đến mặt phẳng (P) bằng 2/3.', 'isTrue': True},
        ],
        'hintVi': 'Mặt phẳng (P): ax + by + cz + d = 0 có vectơ pháp tuyến (a; b; c) và khoảng cách d(A,(P)) = |ax₀+by₀+cz₀+d| / √(a²+b²+c²).',
        'explanationVi': (
            'a) Đúng vì chiếu A(2; -1; 2) lên (Oxy) có z = 0 nên H(2; -1; 0).\n'
            'b) Sai vì vectơ pháp tuyến của (P) là (1; 2; -2).\n'
            'c) Đúng vì thay M(0; 0; 3) vào (P): 0 + 0 - 6 + 6 = 0.\n'
            'd) Đúng vì d(A,(P)) = |2 + 2(-1) - 2(2) + 6| / √(1² + 2² + (-2)²) = 2/3.'
        ),
    },
    {
        'questionId': 'mc_ios_vatly_short_03',
        'subjectCode': 'VAT_LY',
        'subjectLabelVi': 'Vật lí',
        'gradeBand': 'Lớp 12',
        'topicId': 'vat_ly_nhiet',
        'topicTitleVi': 'Định luật Boyle về quá trình đẳng nhiệt',
        'questionFormat': 'short_answer',
        'formatLabelVi': 'Điền đáp số ngắn',
        'prompt': 'Một lượng khí lí tưởng có thể tích 6 lít ở áp suất 1,5 atm. Nếu nén đẳng nhiệt để áp suất tăng lên 3 atm thì thể tích khí còn lại bao nhiêu lít?',
        'shortAnswerCanonical': '3',
        'acceptedAnswers': ['3', '3,0', '3.0'],
        'unitHintVi': 'Đơn vị: lít (chỉ điền số)',
        'hintVi': 'Áp dụng công thức quá trình đẳng nhiệt: p₁ · V₁ = p₂ · V₂.',
        'explanationVi': 'Theo định luật Boyle: p₁V₁ = p₂V₂ ⇒ V₂ = (1,5 × 6) / 3 = 3 lít.',
    },
    {
        'questionId': 'mc_ios_anh_mcq_04',
        'subjectCode': 'TIENG_ANH',
        'subjectLabelVi': 'Tiếng Anh',
        'gradeBand': 'Lớp 12',
        'topicId': 'grammar_habit_focus',
        'topicTitleVi': 'Cấu trúc câu và từ vựng học thuật',
        'questionFormat': 'multiple_choice',
        'formatLabelVi': 'Chọn 1 đáp án đúng',
        'prompt': 'Setting a consistent study schedule helps students ______ procrastination during exam season.',
        'options': ['overcome', 'postpone', 'hesitate', 'depend'],
        'correctIndex': 0,
        'hintVi': 'Cần động từ mang nghĩa "vượt qua / khắc phục" sự trì hoãn (procrastination).',
        'explanationVi': '"overcome procrastination" là cụm từ tự nhiên nghĩa là vượt qua thói quen trì hoãn.',
    },
    {
        'questionId': 'mc_ios_hoa_short_05',
        'subjectCode': 'HOA_HOC',
        'subjectLabelVi': 'Hóa học',
        'gradeBand': 'Lớp 12',
        'topicId': 'este_lipid',
        'topicTitleVi': 'Phản ứng xà phòng hóa este',
        'questionFormat': 'short_answer',
        'formatLabelVi': 'Điền đáp số ngắn',
        'prompt': 'Đun nóng hoàn toàn 8,8 gam etyl axetat (CH₃COOC₂H₅, M = 88) với dung dịch NaOH dư, thu được bao nhiêu gam muối natri axetat (CH₃COONa, M = 82)?',
        'shortAnswerCanonical': '8,2',
        'acceptedAnswers': ['8,2', '8.2'],
        'unitHintVi': 'Đơn vị: gam (VD: 8,2)',
        'hintVi': 'Tính số mol este n = 8,8 / 88 = 0,1 mol; số mol muối CH₃COONa bằng số mol este.',
        'explanationVi': 'n(CH₃COOC₂H₅) = 8,8 / 88 = 0,1 mol ⇒ n(CH₃COONa) = 0,1 mol ⇒ m = 0,1 × 82 = 8,2 gam.',
    },
    {
        'questionId': 'mc_ios_toan_short_06',
        'subjectCode': 'TOAN',
        'subjectLabelVi': 'Toán',
        'gradeBand': 'Lớp 12',
        'topicId': 'nguyen_ham_tich_phan',
        'topicTitleVi': 'Nguyên hàm & Tích phân ứng dụng',
        'questionFormat': 'short_answer',
        'formatLabelVi': 'Điền đáp số ngắn',
        'prompt': 'Tính tích phân I = ∫₀² (3x² + 2) dx.',
        'shortAnswerCanonical': '12',
        'acceptedAnswers': ['12', '12,0', '12.0'],
        'unitHintVi': 'Chỉ điền số nguyên',
        'hintVi': 'Nguyên hàm của 3x² + 2 là x³ + 2x, sau đó thay cận từ 0 đến 2.',
        'explanationVi': 'I = (x³ + 2x)|₀² = (8 + 4) - 0 = 12.',
    },
    {
        'questionId': 'mc_ios_vatly_mcq_07',
        'subjectCode': 'VAT_LY',
        'subjectLabelVi': 'Vật lí',
        'gradeBand': 'Lớp 12',
        'topicId': 'tu_truong',
        'topicTitleVi': 'Từ trường & Cảm ứng điện từ',
        'questionFormat': 'multiple_choice',
        'formatLabelVi': 'Chọn 1 đáp án đúng',
        'prompt': 'Đơn vị của cảm ứng từ B trong hệ SI là gì?',
        'options': ['Tesla (T)', 'Weber (Wb)', 'Henry (H)', 'Volt (V)'],
        'correctIndex': 0,
        'hintVi': 'Weber là đơn vị của từ thông Φ, còn cảm ứng từ B có đơn vị mang tên nhà bác học Tesla.',
        'explanationVi': 'Trong hệ SI, đơn vị cảm ứng từ B là Tesla (T), còn từ thông Φ là Weber (Wb).',
    },
    {
        'questionId': 'mc_ios_hoa_mcq_09',
        'subjectCode': 'HOA_HOC',
        'subjectLabelVi': 'Hóa học',
        'gradeBand': 'Lớp 12',
        'topicId': 'este_lipid',
        'topicTitleVi': 'Ester – Lipid & Phản ứng xà phòng hóa',
        'questionFormat': 'multiple_choice',
        'formatLabelVi': 'Chọn 1 đáp án đúng',
        'prompt': 'Thủy phân hoàn toàn tristearin ((C₁₇H₃₅COO)₃C₃H₅) trong dung dịch NaOH đun nóng thu được muối sodium stearate và chất nào sau đây?',
        'options': ['Glycerol (C₃H₅(OH)₃)', 'Ethanol (C₂H₅OH)', 'Methanol (CH₃OH)', 'Ethylene glycol (C₂H₄(OH)₂)'],
        'correctIndex': 0,
        'hintVi': 'Chất béo là triester của glycerol với các acid béo nên khi xà phòng hóa luôn sinh ra glycerol.',
        'explanationVi': 'Phản ứng xà phòng hóa tristearin tạo 3 phân tử muối C₁₇H₃₅COONa và 1 phân tử glycerol C₃H₅(OH)₃.',
    },
    {
        'questionId': 'mc_ios_nguvan_mcq_08',
        'subjectCode': 'NGU_VAN',
        'subjectLabelVi': 'Ngữ văn',
        'gradeBand': 'Lớp 12',
        'topicId': 'doc_hieu_van_ban',
        'topicTitleVi': 'Đọc hiểu văn bản & Biện pháp tu từ',
        'questionFormat': 'multiple_choice',
        'formatLabelVi': 'Chọn 1 đáp án đúng',
        'prompt': 'Biện pháp tu từ nào nổi bật nhất trong câu thơ: "Mặt trời xuống biển như hòn lửa"?',
        'options': ['So sánh', 'Hoán dụ', 'Nói giảm nói tránh', 'Điệp cấu trúc'],
        'correctIndex': 0,
        'hintVi': 'Chú ý từ "như" đối chiếu hình ảnh mặt trời với hòn lửa.',
        'explanationVi': 'Từ "như" tạo phép so sánh trực tiếp giữa mặt trời lúc hoàng hôn và hòn lửa.',
    },
]


class ChallengeRepository:
    def __init__(self, db: Session) -> None:
        self.db = db

    def find_active_matrix_context(
        self,
        *,
        user_id: str,
        subject_codes: list[str],
    ) -> dict[str, Any] | None:
        """Tìm ma trận `active` (cá nhân trước, sau đó nhóm user đang tham gia) khớp môn học."""
        if not user_id:
            return None
        normalized_subjs = [s.strip().upper() for s in subject_codes if s.strip()]
        if not normalized_subjs:
            return None

        personal_matrix = self.db.scalar(
            select(ExamMatrix)
            .where(
                ExamMatrix.owner_user_id == user_id,
                ExamMatrix.scope == 'personal',
                ExamMatrix.status == 'active',
                ExamMatrix.subject_code.in_(normalized_subjs),
            )
            .order_by(ExamMatrix.updated_at.desc())
            .limit(1)
        )
        chosen: ExamMatrix | None = personal_matrix
        if chosen is None:
            group_ids = list(
                self.db.scalars(
                    select(CommitmentGroupMember.group_id).where(
                        CommitmentGroupMember.user_id == user_id,
                        CommitmentGroupMember.status == 'active',
                    )
                ).all()
            )
            if group_ids:
                chosen = self.db.scalar(
                    select(ExamMatrix)
                    .where(
                        ExamMatrix.group_id.in_(group_ids),
                        ExamMatrix.scope == 'group',
                        ExamMatrix.status == 'active',
                        ExamMatrix.subject_code.in_(normalized_subjs),
                    )
                    .order_by(ExamMatrix.updated_at.desc())
                    .limit(1)
                )
        if chosen is None:
            return None

        cells = list(
            self.db.scalars(
                select(ExamMatrixCell)
                .where(
                    ExamMatrixCell.matrix_id == chosen.id,
                    ExamMatrixCell.user_confirmed.is_(True),
                )
                .order_by(ExamMatrixCell.order_index.asc())
            ).all()
        )
        if not cells:
            return None

        cells_sorted = sorted(
            cells,
            key=lambda c: (
                0 if int(c.armor_remaining or 0) > 0 else 1,
                -int(c.armor_remaining or 0),
                -float(c.weight_points or 0.0),
                int(c.order_index or 0),
            ),
        )
        topic_ids: list[str] = []
        for c in cells_sorted:
            tid = str(c.topic_id or '').strip().lower()
            if tid and tid != 'general' and tid not in topic_ids:
                topic_ids.append(tid)
        return {
            'matrixId': chosen.id,
            'titleVi': clean_student_text(str(chosen.title_vi or 'Ma trận ôn tập')),
            'scope': str(chosen.scope or 'personal'),
            'subjectCode': str(chosen.subject_code or 'TOAN').upper(),
            'topicIds': topic_ids,
            'topicTitleVi': clean_student_text(str(cells_sorted[0].topic_title_vi or '')),
        }

    @staticmethod
    def _topic_matches_matrix(item_topic_id: str, matrix_topic_ids: list[str]) -> bool:
        if not matrix_topic_ids:
            return False
        t_clean = (item_topic_id or '').strip().lower()
        if not t_clean:
            return False
        for m_tid in matrix_topic_ids:
            if m_tid == t_clean or m_tid in t_clean or t_clean in m_tid:
                return True
        return False

    @staticmethod
    def _interleave_by_format(
        items: list[dict[str, Any]],
        *,
        limit: int,
        seed_offset: int = 0,
    ) -> list[dict[str, Any]]:
        """Xoay vòng đều 3 dạng câu hỏi (Trắc nghiệm · Trả lời ngắn · Đúng/Sai) thay vì ra lặp 1 dạng."""
        if not items:
            return []
        base_order = ['multiple_choice', 'short_answer', 'true_false']
        shift = seed_offset % len(base_order)
        order = base_order[shift:] + base_order[:shift]
        buckets: dict[str, list[dict[str, Any]]] = {k: [] for k in base_order}
        extras: list[dict[str, Any]] = []
        for it in items:
            fmt = str(it.get('questionFormat') or 'multiple_choice')
            if fmt in buckets:
                buckets[fmt].append(it)
            else:
                extras.append(it)

        result: list[dict[str, Any]] = []
        while len(result) < limit:
            progressed = False
            for fmt in order:
                if buckets[fmt]:
                    result.append(buckets[fmt].pop(0))
                    progressed = True
                    if len(result) >= limit:
                        break
            if not progressed:
                break
        for ex in extras:
            if len(result) >= limit:
                break
            result.append(ex)
        return result

    def load_recent_seen_question_ids(self, user_id: str | None, *, window_size: int = 50) -> set[str]:
        """Đọc cửa sổ 30–50 câu học sinh vừa gặp gần nhất để tránh giao lặp liên tiếp."""
        if not user_id:
            return set()
        seen: set[str] = set()
        cap = max(30, min(int(window_size), 50))
        alarm_qids = self.db.scalars(
            select(AlarmSession.question_id)
            .where(AlarmSession.user_id == user_id)
            .order_by(AlarmSession.updated_at.desc())
            .limit(cap)
        ).all()
        for qid in alarm_qids:
            if qid:
                seen.add(str(qid))
        hist_rows = self.db.scalars(
            select(EvolvingFirestoreDoc)
            .where(
                EvolvingFirestoreDoc.collection_name == 'user_question_history',
                EvolvingFirestoreDoc.doc_id.like(f'{user_id}_%'),
            )
            .order_by(EvolvingFirestoreDoc.updated_at.desc())
            .limit(cap)
        ).all()
        for row in hist_rows:
            payload = row.payload_json if isinstance(row.payload_json, dict) else {}
            if str(payload.get('userId') or '') == user_id:
                qid = str(payload.get('questionId') or '').strip()
                if qid:
                    seen.add(qid)
        return seen

    def load_challenge_deck(
        self,
        *,
        subject_codes: list[str],
        grade_band: str,
        limit: int = 6,
        user_id: str | None = None,
        matrix_topic_ids: list[str] | None = None,
        rotation_seed: int = 0,
    ) -> list[dict[str, Any]]:
        """Lấy câu hỏi từ `evolving_firestore_docs` & `questions`, ưu tiên ma trận, loại câu vừa gặp 30–50 câu & trộn đều 3 dạng."""
        normalized_subjs = [s.strip().upper() for s in subject_codes if s.strip()] or ['TOAN']
        recent_seen_qids = self.load_recent_seen_question_ids(user_id, window_size=50)
        eff_matrix_topics = [t.strip().lower() for t in (matrix_topic_ids or []) if t.strip()]
        if not eff_matrix_topics and user_id:
            ctx = self.find_active_matrix_context(user_id=user_id, subject_codes=normalized_subjs)
            if ctx is not None:
                eff_matrix_topics = list(ctx.get('topicIds') or [])

        prioritized_deck: list[dict[str, Any]] = []
        fallback_deck: list[dict[str, Any]] = []
        seen_ids: set[str] = set()
        seen_stems: set[str] = set()

        def _norm_stem_key(it: dict[str, Any]) -> str:
            return ' '.join(str(it.get('prompt') or '').strip().lower().split())

        # 1. Đọc đủ rộng từ `evolving_firestore_docs` để gom đủ cả 3 dạng câu hỏi
        normalized_grade = (grade_band or 'Lớp 12').strip()
        grade_digits = ''.join(ch for ch in normalized_grade if ch.isdigit()) or '12'
        fetch_cap = max(limit * 8, 48)
        fs_rows = self.db.scalars(
            select(EvolvingFirestoreDoc)
            .where(
                EvolvingFirestoreDoc.collection_name == 'generated_questions',
                EvolvingFirestoreDoc.status == 'ACTIVE',
                EvolvingFirestoreDoc.subject.in_(normalized_subjs),
            )
            .order_by(EvolvingFirestoreDoc.updated_at.desc())
            .limit(fetch_cap)
        ).all()

        for row in fs_rows:
            row_grade = str(row.grade or '').strip()
            if row_grade and grade_digits not in row_grade:
                continue
            item = self._normalize_evolving_doc(row)
            if item is not None and item['questionId'] not in seen_ids:
                stem_k = _norm_stem_key(item)
                if stem_k and stem_k in seen_stems:
                    continue
                seen_ids.add(item['questionId'])
                if stem_k:
                    seen_stems.add(stem_k)
                if self._topic_matches_matrix(str(item.get('topicId') or ''), eff_matrix_topics):
                    prioritized_deck.append(item)
                else:
                    fallback_deck.append(item)

        # 2. Đọc thêm từ bảng `questions` đã duyệt (`published`)
        q_rows = self.db.scalars(
            select(Question)
            .where(
                Question.status == 'published',
                Question.subject_code.in_(normalized_subjs),
            )
            .order_by(Question.created_at.desc())
            .limit(max(limit * 4, 24))
        ).all()
        for q in q_rows:
            q_grade = str(q.grade_band or '').strip()
            if q_grade and grade_digits not in q_grade:
                continue
            item = self._normalize_question_table_row(q)
            if item is not None and item['questionId'] not in seen_ids:
                stem_k = _norm_stem_key(item)
                if stem_k and stem_k in seen_stems:
                    continue
                seen_ids.add(item['questionId'])
                if stem_k:
                    seen_stems.add(stem_k)
                if self._topic_matches_matrix(str(item.get('topicId') or ''), eff_matrix_topics):
                    prioritized_deck.append(item)
                else:
                    fallback_deck.append(item)

        # Đẩy câu chưa gặp gần nhất lên trước câu vừa gặp (chỉ dùng lại khi kho cạn)
        if recent_seen_qids:
            prioritized_deck.sort(key=lambda x: 1 if x['questionId'] in recent_seen_qids else 0)
            fallback_deck.sort(key=lambda x: 1 if x['questionId'] in recent_seen_qids else 0)

        # 3. Trộn đều 3 dạng (ưu tiên câu thật trong DB trước, không cho câu curated đè lên câu DB)
        picked_prio = self._interleave_by_format(
            prioritized_deck, limit=limit, seed_offset=rotation_seed
        )
        # Nếu DB prioritized toàn 1 dạng (VD chỉ toàn TRUE_FALSE) mà vẫn cần xoay vòng 3 dạng cho học sinh,
        # giữ câu đầu ưu tiên ma trận và dành slot còn lại cho dạng khác từ DB/curated cùng môn.
        prio_formats = {str(x.get('questionFormat') or '') for x in picked_prio}
        if len(picked_prio) > 1 and len(prio_formats) == 1:
            picked_prio = picked_prio[:1]

        picked_ids = {x['questionId'] for x in picked_prio}
        used_formats = {str(x.get('questionFormat') or '') for x in picked_prio}

        # Tách DB fallback & curated cùng môn để câu DB luôn đứng trước curated
        rem_db_fallback = [x for x in fallback_deck if x['questionId'] not in picked_ids]
        same_subj_curated = [
            dict(cur)
            for cur in CURATED_MULTI_FORMAT_QUESTIONS
            if cur['subjectCode'] in normalized_subjs and cur['questionId'] not in seen_ids
        ]

        deck: list[dict[str, Any]] = list(picked_prio)

        # Lấy từ DB fallback trước (ưu tiên format chưa dùng để đa dạng 3 dạng)
        if len(deck) < limit and rem_db_fallback:
            db_fb_formats = {str(x.get('questionFormat') or '') for x in rem_db_fallback}
            if len(db_fb_formats) == 1 and len(rem_db_fallback) > 1 and same_subj_curated:
                # DB cùng môn chỉ có 1 dạng (VD toàn TRUE_FALSE) -> lấy 1 câu DB + trộn các dạng còn lại từ curated cùng môn
                first_db = rem_db_fallback[0]
                if str(first_db.get('questionFormat') or '') not in used_formats or not deck:
                    deck.append(first_db)
                    picked_ids.add(first_db['questionId'])
                    used_formats.add(str(first_db.get('questionFormat') or ''))
            else:
                db_fb_ordered = sorted(
                    rem_db_fallback,
                    key=lambda x: 0 if str(x.get('questionFormat') or '') not in used_formats else 1,
                )
                for cand in self._interleave_by_format(
                    db_fb_ordered, limit=limit - len(deck), seed_offset=rotation_seed + len(deck)
                ):
                    if cand['questionId'] not in picked_ids:
                        deck.append(cand)
                        picked_ids.add(cand['questionId'])
                        used_formats.add(str(cand.get('questionFormat') or ''))

        # Bổ sung các dạng còn thiếu (Trắc nghiệm / Trả lời ngắn / Đúng-Sai) từ curated cùng môn
        if len(deck) < limit and same_subj_curated:
            cur_ordered = sorted(
                same_subj_curated,
                key=lambda x: (
                    0 if str(x.get('questionFormat') or '') not in used_formats else 1,
                    0 if self._topic_matches_matrix(str(x.get('topicId') or ''), eff_matrix_topics) else 1,
                ),
            )
            for cand in self._interleave_by_format(
                cur_ordered, limit=limit - len(deck), seed_offset=rotation_seed + len(deck)
            ):
                if cand['questionId'] not in picked_ids:
                    deck.append(cand)
                    picked_ids.add(cand['questionId'])
                    used_formats.add(str(cand.get('questionFormat') or ''))

        # Nếu vẫn chưa đủ `limit`, lấy nốt phần còn lại trong DB rồi mới tới curated khác môn
        if len(deck) < limit:
            for cand in prioritized_deck + fallback_deck:
                if cand['questionId'] not in picked_ids:
                    deck.append(cand)
                    picked_ids.add(cand['questionId'])
                    if len(deck) >= limit:
                        break
        if len(deck) >= limit:
            return deck[:limit]

        # 4. Cuối cùng mới bù từ gói chuẩn khác môn nếu kho quá ít
        ordered_curated = sorted(
            CURATED_MULTI_FORMAT_QUESTIONS,
            key=lambda x: (
                0 if self._topic_matches_matrix(str(x.get('topicId') or ''), eff_matrix_topics) else 1,
                0 if x['subjectCode'] in normalized_subjs else 1,
            ),
        )
        for cur in ordered_curated:
            if cur['questionId'] not in picked_ids:
                picked_ids.add(cur['questionId'])
                deck.append(dict(cur))
                if len(deck) >= limit:
                    break
        return deck

    def find_question_by_id(self, question_id: str) -> dict[str, Any] | None:
        for cur in CURATED_MULTI_FORMAT_QUESTIONS:
            if cur['questionId'] == question_id:
                return dict(cur)
        fs_doc = self.db.scalar(
            select(EvolvingFirestoreDoc).where(
                EvolvingFirestoreDoc.collection_name == 'generated_questions',
                EvolvingFirestoreDoc.doc_id == question_id,
            )
        )
        if fs_doc is not None:
            return self._normalize_evolving_doc(fs_doc)
        q_row = self.db.get(Question, question_id)
        if q_row is not None:
            return self._normalize_question_table_row(q_row)
        return None

    def record_completed_challenge_atomic(
        self,
        *,
        user_id: str,
        alarm_id: str,
        local_date: str,
        time_zone: str,
        question: dict[str, Any],
        client_attempt_id: str,
        xp_award: int = 20,
        coin_award: int = 30,
    ) -> dict[str, Any]:
        """Ghi nhận hoàn thành thử thách báo thức vào đúng các bảng Android đang đọc."""
        local_session_id = f'ios_wake_{alarm_id}_{local_date}'
        session_row = self.db.scalar(
            select(AlarmSession).where(
                AlarmSession.user_id == user_id,
                AlarmSession.local_session_id == local_session_id,
            )
        )
        if session_row is None:
            session_row = AlarmSession(
                user_id=user_id,
                alarm_id=alarm_id,
                local_session_id=local_session_id,
                question_id=str(question['questionId']),
                question_revision=1,
                local_date=local_date,
                time_zone=time_zone,
                state='completed',
                wrong_attempts=0,
            )
            self.db.add(session_row)
            self.db.flush()
        else:
            session_row.state = 'completed'

        existing_attempt = self.db.scalar(
            select(Attempt).where(
                Attempt.session_id == session_row.id,
                Attempt.client_attempt_id == client_attempt_id,
            )
        )
        if existing_attempt is None:
            self.db.add(
                Attempt(
                    session_id=session_row.id,
                    client_attempt_id=client_attempt_id,
                    kind='text',
                    grade_status='correct',
                    feedback_json={'messageVi': 'Đã hoàn thành bài tập báo thức.'},
                    rubric_revision=1,
                    model_version='deterministic-validator',
                )
            )

        # XP Ledger idempotent theo `(user_id, source_type, source_id, reason)`
        xp_added = 0
        existing_xp = self.db.scalar(
            select(XpLedger).where(
                XpLedger.user_id == user_id,
                XpLedger.source_type == 'alarm_session',
                XpLedger.source_id == session_row.id,
                XpLedger.reason == 'challenge_correct',
            )
        )
        if existing_xp is None:
            self.db.add(
                XpLedger(
                    user_id=user_id,
                    source_type='alarm_session',
                    source_id=session_row.id,
                    reason='challenge_correct',
                    delta=xp_award,
                )
            )
            xp_added = xp_award

        # Wallet Xu idempotent
        coins_added = 0
        wallet = self.db.get(UserWallet, user_id)
        if wallet is None:
            wallet = UserWallet(user_id=user_id, coins=30)
            self.db.add(wallet)
            self.db.flush()
        w_idemp = f'wake_coin:{session_row.id}'
        existing_w = self.db.scalar(
            select(WalletLedger).where(
                WalletLedger.user_id == user_id,
                WalletLedger.idempotency_key == w_idemp,
            )
        )
        if existing_w is None:
            wallet.coins += coin_award
            self.db.add(
                WalletLedger(
                    user_id=user_id,
                    currency='coins',
                    delta=coin_award,
                    reason='Hoàn thành bài tập mở mắt đúng giờ',
                    source_type='alarm_session',
                    source_id=session_row.id,
                    idempotency_key=w_idemp,
                )
            )
            coins_added = coin_award

        # Topic Progress
        topic_id = str(question.get('topicId') or 'general_topic')[:64]
        subj = str(question.get('subjectCode') or 'TOAN')[:32]
        tp = self.db.get(TopicProgress, (user_id, topic_id))
        if tp is None:
            self.db.add(
                TopicProgress(
                    user_id=user_id,
                    topic_id=topic_id,
                    subject_code=subj,
                    attempts=1,
                    correct=1,
                )
            )
        else:
            tp.attempts += 1
            tp.correct += 1

        # Cập nhật `commitment_pet_care` cho TẤT CẢ nhóm đang tham gia -> bạn bè Android thấy ngay!
        memberships = self.db.scalars(
            select(CommitmentGroupMember).where(
                CommitmentGroupMember.user_id == user_id,
                CommitmentGroupMember.status == 'active',
            )
        ).all()
        notified_group_ids: list[str] = []
        for m in memberships:
            notified_group_ids.append(m.group_id)
            existing_care = self.db.scalar(
                select(CommitmentPetCare).where(
                    CommitmentPetCare.group_id == m.group_id,
                    CommitmentPetCare.user_id == user_id,
                    CommitmentPetCare.local_date == local_date,
                    CommitmentPetCare.care_kind == 'morning_challenge',
                )
            )
            if existing_care is None:
                self.db.add(
                    CommitmentPetCare(
                        group_id=m.group_id,
                        user_id=user_id,
                        local_date=local_date,
                        care_kind='morning_challenge',
                        source_type='alarm_session',
                        source_id=session_row.id,
                        xp_delta=20,
                    )
                )

        sched_members = self.db.scalars(
            select(GroupStudyScheduleMember).where(
                GroupStudyScheduleMember.user_id == user_id,
                GroupStudyScheduleMember.decision == 'accepted',
            )
        ).all()
        pot_payout_coins = 0
        for sm in sched_members:
            sm.last_completed_date = local_date
            if sm.staked_coins > 0 and sm.reward_claimed_date != local_date:
                pot_idemp = f'pact_payout:{sm.schedule_id}:{user_id}:{local_date}'
                already_paid = self.db.scalar(
                    select(WalletLedger).where(
                        WalletLedger.user_id == user_id,
                        WalletLedger.idempotency_key == pot_idemp,
                    )
                )
                if already_paid is None:
                    payout = sm.staked_coins + 10
                    wallet.coins += payout
                    pot_payout_coins += payout
                    self.db.add(
                        WalletLedger(
                            user_id=user_id,
                            currency='coins',
                            delta=payout,
                            reason='Hoàn kèo + thưởng đúng hẹn Hũ Kèo Nhóm',
                            source_type='group_schedule_pot',
                            source_id=sm.schedule_id,
                            idempotency_key=pot_idemp,
                        )
                    )
                sm.reward_claimed_date = local_date

        matrix_armor_updated = self._apply_matrix_armor_hit(
            user_id=user_id,
            subject_code=str(question.get('subjectCode') or 'TOAN'),
            topic_id=str(question.get('topicId') or ''),
            damage=12,
        )

        self.db.flush()

        peer_user_ids: list[str] = [user_id]
        if notified_group_ids:
            peers = self.db.scalars(
                select(CommitmentGroupMember.user_id).where(
                    CommitmentGroupMember.group_id.in_(notified_group_ids),
                    CommitmentGroupMember.status == 'active',
                )
            ).all()
            peer_user_ids.extend(peers)

        return {
            'sessionId': session_row.id,
            'localDate': local_date,
            'xpAwarded': xp_added,
            'coinsAwarded': coins_added,
            'potPayoutCoins': pot_payout_coins,
            'totalCoins': wallet.coins,
            'matrixArmorUpdated': matrix_armor_updated,
            'updatedGroupIds': notified_group_ids,
            'notifyUserIds': sorted(set(peer_user_ids)),
        }

    def _apply_matrix_armor_hit(
        self,
        *,
        user_id: str,
        subject_code: str,
        topic_id: str,
        damage: int = 12,
    ) -> dict[str, Any] | None:
        """Tự động trừ giáp ô ma trận `active` cùng môn khi học sinh trả lời đúng báo thức."""
        clean_subj = (subject_code or '').strip().upper()
        if not user_id or not clean_subj:
            return None
        ctx = self.find_active_matrix_context(user_id=user_id, subject_codes=[clean_subj])
        if ctx is None:
            return None
        cells = list(
            self.db.scalars(
                select(ExamMatrixCell)
                .where(
                    ExamMatrixCell.matrix_id == ctx['matrixId'],
                    ExamMatrixCell.user_confirmed.is_(True),
                )
                .order_by(ExamMatrixCell.order_index.asc())
            ).all()
        )
        if not cells:
            return None
        t_clean = (topic_id or '').strip().lower()
        target: ExamMatrixCell | None = None
        if t_clean:
            for c in cells:
                c_tid = str(c.topic_id or '').strip().lower()
                if c_tid and (c_tid == t_clean or c_tid in t_clean or t_clean in c_tid):
                    target = c
                    break
        if target is None:
            target = next(
                (c for c in cells if int(c.armor_remaining or 0) > 0),
                cells[0],
            )
        prev_hp = int(target.armor_remaining or 0)
        new_hp = max(0, prev_hp - max(0, int(damage)))
        dealt = prev_hp - new_hp
        target.attempts_count = int(target.attempts_count or 0) + 1
        target.correct_count = int(target.correct_count or 0) + 1
        target.armor_remaining = new_hp
        return {
            'matrixId': ctx['matrixId'],
            'titleVi': ctx['titleVi'],
            'cellId': target.id,
            'topicTitleVi': clean_student_text(str(target.topic_title_vi or '')),
            'damageDealt': dealt,
            'armorRemaining': new_hp,
        }

    def _normalize_evolving_doc(self, row: EvolvingFirestoreDoc) -> dict[str, Any] | None:
        p = row.payload_json or {}
        raw_fmt = str(p.get('questionFormat') or 'MULTIPLE_CHOICE').upper()
        stem_raw = clean_student_text(str(p.get('stem') or p.get('prompt') or ''))
        ctx_raw = clean_student_text(str(p.get('contextPassageVi') or ''))
        blob_check = f'{ctx_raw}\n{stem_raw}'.lower()
        # Reject off-subject generic placeholder items or bare TF4 prompts missing their context/data
        if (
            'cân bằng hệ thống có tổng đầu vào' in blob_check
            or 'phần giá trị hữu ích thu được' in blob_check
            or (
                raw_fmt == 'TRUE_FALSE'
                and stem_raw.rstrip(':').strip().lower() == 'xét tính đúng / sai của 4 mệnh đề sau'
                and not ctx_raw
            )
        ):
            return None
        if ctx_raw and stem_raw and ctx_raw not in stem_raw:
            prompt = f'{ctx_raw}\n\n{stem_raw}'
        else:
            prompt = stem_raw or ctx_raw
        if not prompt:
            return None
        subj = (row.subject or str(p.get('subject') or 'TOAN')).upper()
        topic_title = clean_student_text(str(p.get('topicTitleVi') or 'Bài tập trọng tâm')) or 'Bài tập trọng tâm'
        sol = p.get('solution') if isinstance(p.get('solution'), dict) else {}
        steps = sol.get('stepByStepVi') if isinstance(sol.get('stepByStepVi'), list) else []
        explanation = '\n'.join(clean_student_text(str(s)) for s in steps if str(s).strip())
        hint = clean_student_text(str(sol.get('coreMethodVi') or sol.get('keyFormulaVi') or 'Đọc kỹ dữ kiện đề bài và kiểm tra đơn vị.'))

        if raw_fmt == 'TRUE_FALSE':
            stmts_raw = p.get('statements')
            if not isinstance(stmts_raw, list) or len(stmts_raw) < 4:
                return None
            stmts = [
                {
                    'key': str(s.get('key') or ('abcd'[idx])),
                    'textVi': clean_student_text(str(s.get('textVi') or s.get('text') or '')),
                    'isTrue': bool(s.get('isTrue')),
                    'explanationVi': clean_student_text(str(s.get('explanationVi') or s.get('reasonVi') or '')),
                }
                for idx, s in enumerate(stmts_raw[:4])
                if isinstance(s, dict)
            ]
            if len(stmts) != 4:
                return None
            # Đảm bảo câu Đúng/Sai luôn có giải thích tách rõ từng ý a), b), c), d)
            has_per_stmt_lines = all(
                f"{st['key']})" in explanation for st in stmts
            )
            if not has_per_stmt_lines:
                stmt_lines: list[str] = []
                for st in stmts:
                    verdict = 'Đúng' if st['isTrue'] else 'Sai'
                    detail = st.get('explanationVi') or ''
                    if detail:
                        stmt_lines.append(f"{st['key']}) {verdict}: {detail}")
                    else:
                        stmt_lines.append(f"{st['key']}) {verdict} — {st['textVi']}")
                tf_explanation = '\n'.join(stmt_lines)
                if explanation:
                    tf_explanation = f'{tf_explanation}\n{explanation}'
            else:
                tf_explanation = explanation
            return {
                'questionId': row.doc_id,
                'subjectCode': subj,
                'subjectLabelVi': subject_label_vi(subj),
                'gradeBand': row.grade or 'Lớp 12',
                'topicId': row.topic or 'general',
                'topicTitleVi': topic_title,
                'questionFormat': 'true_false',
                'formatLabelVi': 'Chọn Đúng hoặc Sai cho từng ý',
                'prompt': prompt,
                'statements': [
                    {'key': st['key'], 'textVi': st['textVi'], 'isTrue': st['isTrue']}
                    for st in stmts
                ],
                'hintVi': hint,
                'explanationVi': tf_explanation or 'Đối chiếu từng mệnh đề với công thức bài học.',
            }

        if raw_fmt == 'SHORT_ANSWER':
            raw_sa = p.get('shortAnswer')
            if isinstance(raw_sa, dict):
                ans = str(raw_sa.get('canonical') or raw_sa.get('answer') or '').strip()
                raw_vars = raw_sa.get('acceptedVariants') or raw_sa.get('acceptedAnswers') or []
                accepted = [str(a).strip() for a in raw_vars if str(a).strip()] or ([ans] if ans else [])
                unit_hint_raw = str(raw_sa.get('roundingRuleVi') or p.get('unitHintVi') or 'Điền đáp số ngắn gọn')
            else:
                ans = str(raw_sa or p.get('shortAnswerCanonical') or '').strip()
                raw_acc = p.get('acceptedAnswers')
                accepted = [str(a).strip() for a in raw_acc if str(a).strip()] if isinstance(raw_acc, list) else ([ans] if ans else [])
                unit_hint_raw = str(p.get('unitHintVi') or 'Điền đáp số ngắn gọn')
            if not ans:
                return None
            return {
                'questionId': row.doc_id,
                'subjectCode': subj,
                'subjectLabelVi': subject_label_vi(subj),
                'gradeBand': row.grade or 'Lớp 12',
                'topicId': row.topic or 'general',
                'topicTitleVi': topic_title,
                'questionFormat': 'short_answer',
                'formatLabelVi': 'Điền đáp số ngắn',
                'prompt': prompt,
                'shortAnswerCanonical': ans,
                'acceptedAnswers': accepted,
                'unitHintVi': clean_student_text(unit_hint_raw) or 'Điền đáp số ngắn gọn',
                'hintVi': hint,
                'explanationVi': explanation or f'Đáp số đúng là {ans}.',
            }

        opts = p.get('options')
        if not isinstance(opts, list) or len(opts) < 4:
            return None
        c_idx = int(p.get('correctIndex') or 0)
        return {
            'questionId': row.doc_id,
            'subjectCode': subj,
            'subjectLabelVi': subject_label_vi(subj),
            'gradeBand': row.grade or 'Lớp 12',
            'topicId': row.topic or 'general',
            'topicTitleVi': topic_title,
            'questionFormat': 'multiple_choice',
            'formatLabelVi': 'Chọn 1 đáp án đúng',
            'prompt': prompt,
            'options': [clean_student_text(str(o)) for o in opts[:4]],
            'correctIndex': max(0, min(3, c_idx)),
            'hintVi': hint,
            'explanationVi': explanation or 'Kiểm tra lại từng bước biến đổi để chọn đáp án đúng.',
        }

    def _normalize_question_table_row(self, q: Question) -> dict[str, Any] | None:
        spec = q.answer_spec_json or {}
        prompt = clean_student_text(q.prompt)
        if not prompt:
            return None
        opts = spec.get('options') or spec.get('choices')
        if isinstance(opts, list) and len(opts) >= 4:
            c_idx = int(spec.get('correctIndex') or spec.get('answerIndex') or 0)
            return {
                'questionId': q.id,
                'subjectCode': q.subject_code,
                'subjectLabelVi': subject_label_vi(q.subject_code),
                'gradeBand': q.grade_band,
                'topicId': q.topic_id,
                'topicTitleVi': clean_student_text(q.topic_id.replace('_', ' ').title()) or 'Bài tập ôn tập',
                'questionFormat': 'multiple_choice',
                'formatLabelVi': 'Chọn 1 đáp án đúng',
                'prompt': prompt,
                'options': [clean_student_text(str(o)) for o in opts[:4]],
                'correctIndex': max(0, min(3, c_idx)),
                'hintVi': clean_student_text(str((q.rubric_json or {}).get('hintVi') or q.reasoning_prompt_vi)),
                'explanationVi': clean_student_text(str((q.rubric_json or {}).get('explanationVi') or 'Áp dụng kiến thức trọng tâm để chọn đáp án đúng.')),
            }
        expected = str(spec.get('expected') or spec.get('canonical') or spec.get('shortAnswer') or '').strip()
        if expected:
            accepted = spec.get('accepted') if isinstance(spec.get('accepted'), list) else [expected]
            return {
                'questionId': q.id,
                'subjectCode': q.subject_code,
                'subjectLabelVi': subject_label_vi(q.subject_code),
                'gradeBand': q.grade_band,
                'topicId': q.topic_id,
                'topicTitleVi': 'Bài tập trọng tâm',
                'questionFormat': 'short_answer',
                'formatLabelVi': 'Điền đáp số ngắn',
                'prompt': prompt,
                'shortAnswerCanonical': expected,
                'acceptedAnswers': [str(a).strip() for a in accepted if str(a).strip()],
                'unitHintVi': 'Điền đáp số ngắn gọn',
                'hintVi': clean_student_text(str((q.rubric_json or {}).get('hintVi') or q.reasoning_prompt_vi)),
                'explanationVi': clean_student_text(str((q.rubric_json or {}).get('explanationVi') or f'Kết quả đúng là {expected}.')),
            }
        return None
