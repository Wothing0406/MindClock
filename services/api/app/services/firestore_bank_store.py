from __future__ import annotations

from datetime import datetime, timezone
import logging
import os
from typing import Any

from sqlalchemy import create_engine, select
from sqlalchemy.orm import Session, sessionmaker

from app.config import Settings, get_settings
from app.db.base import Base
from app.db.models import EvolvingFirestoreDoc

logger = logging.getLogger(__name__)
_INITIALIZED_BINDS: set[str] = set()


def _utc_iso() -> str:
    return datetime.now(timezone.utc).isoformat()


def _try_build_cloud_firestore_client(
    *,
    project_id: str,
    database_id: str,
    enabled: bool,
) -> Any | None:
    """Khởi tạo Google Cloud Firestore Python Server SDK (`google.cloud.firestore.Client`)
    khi `firestore_sync_enabled=True` và môi trường đã cấu hình ADC / Service Account."""
    if not enabled or not project_id:
        return None
    try:
        from google.cloud import firestore  # type: ignore[import-untyped]

        kwargs: dict[str, Any] = {'project': project_id}
        if database_id and database_id != '(default)':
            kwargs['database'] = database_id
        return firestore.Client(**kwargs)
    except Exception as exc:
        logger.warning('Cloud Firestore SDK unavailable, using SQL mirror only: %s', exc)
        return None


class FirestoreBankStore:
    """Tầng lưu trữ Dual-Backend cho hệ thống ngân hàng câu hỏi tiến hóa theo năm (`T136`).

    Hỗ trợ đầy đủ 4 collections chuẩn Firestore:
    - `vnhsge_templates/{templateId}`
    - `curriculum_pacing/{docId}` (`latest` + snapshots theo tuần)
    - `exam_blueprints/{targetExamYear}`
    - `generated_questions/{questionId}`

    Khi `FIRESTORE_SYNC_ENABLED=true` và có Cloud Firestore instance + ADC, mọi thao tác đọc/ghi
    đồng bộ trực tiếp với `google.cloud.firestore.Client` (sử dụng `FieldFilter` & transaction),
    đồng thời lưu bền vững có chỉ mục vào SQLAlchemy (`PostgreSQL` / `SQLite`) để truy vấn tốc độ cao
    và hoạt động 100% độc lập ngay cả khi chưa khởi tạo Cloud Firestore instance.
    """

    def __init__(
        self,
        db: Session,
        *,
        settings: Settings | None = None,
        firestore_client: Any | None = None,
    ) -> None:
        self.db = db
        self.settings = settings or get_settings()
        # Chỉ chạy DDL create checkfirst 1 lần duy nhất cho mỗi engine bind (không chạy lại mỗi request)
        bind = db.get_bind()
        bind_sig = f'{id(bind)}:{getattr(bind, "url", "")}'
        if bind_sig not in _INITIALIZED_BINDS:
            EvolvingFirestoreDoc.__table__.create(bind=bind, checkfirst=True)
            _INITIALIZED_BINDS.add(bind_sig)
        proj = (
            self.settings.firebase_project_id
            or os.environ.get('FIREBASE_PROJECT_ID', '')
            or os.environ.get('GOOGLE_CLOUD_PROJECT', '')
        ).strip()
        db_id = (
            os.environ.get('FIRESTORE_DATABASE_ID', '').strip()
            or self.settings.firestore_database_id
        )
        sync_flag = self.settings.firestore_sync_enabled or (
            os.environ.get('FIRESTORE_SYNC_ENABLED', '').lower() in {'1', 'true', 'yes'}
        )
        self._fs_client = (
            firestore_client
            if firestore_client is not None
            else _try_build_cloud_firestore_client(
                project_id=proj,
                database_id=db_id,
                enabled=sync_flag,
            )
        )

    @classmethod
    def from_default_engine(cls, settings: Settings | None = None) -> tuple['FirestoreBankStore', Session]:
        cfg = settings or get_settings()
        connect_args = {'check_same_thread': False} if cfg.is_sqlite else {}
        engine = create_engine(cfg.database_url, connect_args=connect_args)
        Base.metadata.create_all(bind=engine)
        session = sessionmaker(bind=engine, autoflush=False, autocommit=False)()
        return cls(session, settings=cfg), session

    @property
    def has_cloud_firestore(self) -> bool:
        return self._fs_client is not None

    def set_document(
        self,
        collection: str,
        doc_id: str,
        data: dict[str, Any],
        *,
        merge: bool = True,
        commit: bool = True,
    ) -> dict[str, Any]:
        clean_col = collection.strip()
        clean_id = str(doc_id).strip()
        now_dt = datetime.now(timezone.utc)

        row = self.db.scalar(
            select(EvolvingFirestoreDoc).where(
                EvolvingFirestoreDoc.collection_name == clean_col,
                EvolvingFirestoreDoc.doc_id == clean_id,
            )
        )
        merged_payload: dict[str, Any]
        if row is not None and merge:
            merged_payload = dict(row.payload_json or {})
            merged_payload.update(data)
        else:
            merged_payload = dict(data)

        merged_payload.setdefault('updatedAt', now_dt.isoformat())
        if row is None:
            merged_payload.setdefault('createdAt', now_dt.isoformat())
            row = EvolvingFirestoreDoc(
                id=f'{clean_col}::{clean_id}'[:96],
                collection_name=clean_col,
                doc_id=clean_id,
            )
            self.db.add(row)

        row.subject = str(merged_payload.get('subject', '') or '').strip().upper()[:32]
        row.grade = str(merged_payload.get('grade', '') or '').strip()[:16]
        row.topic = str(merged_payload.get('topic', '') or '').strip()[:96]
        row.status = str(merged_payload.get('status', 'ACTIVE') or 'ACTIVE').strip().upper()[:32]
        row.exam_year = int(merged_payload.get('examYear', merged_payload.get('targetExamYear', 0)) or 0)
        row.attempt_count = int(merged_payload.get('attemptCount', 0) or 0)
        row.correct_count = int(merged_payload.get('correctCount', 0) or 0)
        row.payload_json = merged_payload
        row.updated_at = now_dt

        if commit:
            self.db.commit()
        else:
            self.db.flush()

        if self._fs_client is not None:
            try:
                ref = self._fs_client.collection(clean_col).document(clean_id)
                ref.set(merged_payload, merge=merge)
            except Exception as exc:
                logger.warning('Cloud Firestore write failed for %s/%s: %s', clean_col, clean_id, exc)

        return merged_payload

    def batch_upsert(
        self,
        collection: str,
        items: list[tuple[str, dict[str, Any]]],
    ) -> int:
        if not items:
            return 0
        count = 0
        for doc_id, payload in items:
            self.set_document(collection, doc_id, payload, merge=True, commit=False)
            count += 1
        self.db.commit()

        if self._fs_client is not None:
            try:
                batch = self._fs_client.batch()
                ops_in_batch = 0
                for doc_id, payload in items:
                    ref = self._fs_client.collection(collection).document(doc_id)
                    batch.set(ref, payload, merge=True)
                    ops_in_batch += 1
                    if ops_in_batch >= 400:
                        batch.commit()
                        batch = self._fs_client.batch()
                        ops_in_batch = 0
                if ops_in_batch > 0:
                    batch.commit()
            except Exception as exc:
                logger.warning('Cloud Firestore batch commit failed for %s: %s', collection, exc)
        return count

    def get_document(self, collection: str, doc_id: str) -> dict[str, Any] | None:
        clean_col = collection.strip()
        clean_id = str(doc_id).strip()
        row = self.db.scalar(
            select(EvolvingFirestoreDoc).where(
                EvolvingFirestoreDoc.collection_name == clean_col,
                EvolvingFirestoreDoc.doc_id == clean_id,
            )
        )
        if row is not None:
            return dict(row.payload_json or {})

        if self._fs_client is not None:
            try:
                snap = self._fs_client.collection(clean_col).document(clean_id).get()
                if snap.exists:
                    data = snap.to_dict() or {}
                    self.set_document(clean_col, clean_id, data, merge=True, commit=True)
                    return data
            except Exception as exc:
                logger.warning('Cloud Firestore read failed for %s/%s: %s', clean_col, clean_id, exc)
        return None

    def query_documents(
        self,
        collection: str,
        *,
        subject: str | None = None,
        grade: str | None = None,
        topic: str | None = None,
        status: str | None = None,
        exam_year: int | None = None,
        min_attempts: int | None = None,
        user_id: str | None = None,
        limit: int = 50,
        order_desc_updated: bool = True,
    ) -> list[dict[str, Any]]:
        stmt = select(EvolvingFirestoreDoc).where(
            EvolvingFirestoreDoc.collection_name == collection.strip()
        )
        if subject is not None:
            stmt = stmt.where(EvolvingFirestoreDoc.subject == subject.strip().upper())
        if grade is not None:
            stmt = stmt.where(EvolvingFirestoreDoc.grade == str(grade).strip())
        if topic is not None:
            stmt = stmt.where(EvolvingFirestoreDoc.topic == topic.strip())
        if status is not None:
            stmt = stmt.where(EvolvingFirestoreDoc.status == status.strip().upper())
        if exam_year is not None:
            stmt = stmt.where(EvolvingFirestoreDoc.exam_year == int(exam_year))
        if min_attempts is not None:
            stmt = stmt.where(EvolvingFirestoreDoc.attempt_count >= int(min_attempts))
        if user_id is not None:
            stmt = stmt.where(EvolvingFirestoreDoc.doc_id.like(f'{user_id.strip()}_%'))

        if order_desc_updated:
            stmt = stmt.order_by(EvolvingFirestoreDoc.updated_at.desc())
        else:
            stmt = stmt.order_by(EvolvingFirestoreDoc.updated_at.asc())
        stmt = stmt.limit(max(1, min(2000, int(limit))))

        rows = list(self.db.scalars(stmt))
        if rows:
            out_rows = [dict(r.payload_json or {}) for r in rows]
            if user_id is not None:
                clean_uid = user_id.strip()
                out_rows = [d for d in out_rows if str(d.get('userId') or '') == clean_uid]
            return out_rows

        if self._fs_client is not None:
            try:
                from google.cloud.firestore import FieldFilter  # type: ignore[import-untyped]

                q = self._fs_client.collection(collection.strip())
                if user_id is not None:
                    q = q.where(filter=FieldFilter('userId', '==', user_id.strip()))
                if subject is not None:
                    q = q.where(filter=FieldFilter('subject', '==', subject.strip().upper()))
                if grade is not None:
                    q = q.where(filter=FieldFilter('grade', '==', str(grade).strip()))
                if topic is not None:
                    q = q.where(filter=FieldFilter('topic', '==', topic.strip()))
                if status is not None:
                    q = q.where(filter=FieldFilter('status', '==', status.strip().upper()))
                if min_attempts is not None:
                    q = q.where(filter=FieldFilter('attemptCount', '>=', int(min_attempts)))
                q = q.limit(max(1, min(200, int(limit))))
                results: list[dict[str, Any]] = []
                for snap in q.stream():
                    d = snap.to_dict() or {}
                    self.set_document(collection.strip(), snap.id, d, merge=True, commit=False)
                    results.append(d)
                if results:
                    self.db.commit()
                return results
            except Exception as exc:
                logger.warning('Cloud Firestore query failed on %s: %s', collection, exc)

        return []

    def count_documents(self, collection: str, *, subject: str | None = None) -> int:
        stmt = select(EvolvingFirestoreDoc).where(
            EvolvingFirestoreDoc.collection_name == collection.strip()
        )
        if subject is not None:
            stmt = stmt.where(EvolvingFirestoreDoc.subject == subject.strip().upper())
        return len(list(self.db.scalars(stmt)))
