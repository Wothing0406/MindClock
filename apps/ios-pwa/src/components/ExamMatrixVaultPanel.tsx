import React, { useEffect, useState } from 'react';
import { iosApi } from '../lib/apiClient';
import { ALL_THPT_SUBJECTS, GRADE_LEVELS_VI } from '../lib/catalog';
import { ExamMatrixForecast, ExamMatrixItem } from '../types';

interface ExamMatrixVaultPanelProps {
  defaultGradeLevel?: string;
  defaultSubjectCode?: string;
  activeGroupId?: string | null;
  onSelectActiveMatrix?: (matrix: ExamMatrixItem) => void;
}

const DIFF_LABEL_VI: Record<string, string> = {
  easy: 'Dễ',
  medium: 'Vừa',
  hard: 'Khó',
};

export const ExamMatrixVaultPanel: React.FC<ExamMatrixVaultPanelProps> = ({
  defaultGradeLevel = 'Lớp 12',
  defaultSubjectCode = 'TOAN',
  activeGroupId,
  onSelectActiveMatrix,
}) => {
  const [scope, setScope] = useState<'personal' | 'group' | 'community'>('personal');
  const [items, setItems] = useState<ExamMatrixItem[]>([]);
  const [loadingVault, setLoadingVault] = useState<boolean>(false);

  const [gradeLevel, setGradeLevel] = useState<string>(defaultGradeLevel);
  const [subjectCode, setSubjectCode] = useState<string>(defaultSubjectCode);
  const [titleVi, setTitleVi] = useState<string>('');
  const [examDate, setExamDate] = useState<string>('');
  const [rawText, setRawText] = useState<string>('');
  const [selectedFile, setSelectedFile] = useState<File | null>(null);
  const [submitting, setSubmitting] = useState<boolean>(false);
  const [errorVi, setErrorVi] = useState<string | null>(null);
  const [noticeVi, setNoticeVi] = useState<string | null>(null);

  const [draftMatrix, setDraftMatrix] = useState<ExamMatrixItem | null>(null);
  const [checkedIds, setCheckedIds] = useState<Record<string, boolean>>({});
  const [forecasts, setForecasts] = useState<Record<string, ExamMatrixForecast>>({});

  const loadVault = (targetScope: 'personal' | 'group' | 'community') => {
    setLoadingVault(true);
    iosApi
      .fetchExamMatricesVault(targetScope, targetScope === 'group' ? activeGroupId || undefined : undefined)
      .then((list) => setItems(list))
      .catch((err) => setErrorVi(err instanceof Error ? err.message : 'Chưa tải được kho đề cương.'))
      .finally(() => setLoadingVault(false));
  };

  useEffect(() => {
    loadVault(scope);
  }, [scope, activeGroupId]);

  const handleParse = async (e: React.FormEvent) => {
    e.preventDefault();
    if (submitting) return;
    setErrorVi(null);
    setNoticeVi(null);
    if (!selectedFile && rawText.trim().length < 15) {
      setErrorVi('Bạn chọn file đề cương hoặc dán ít nhất 1 dòng danh sách chủ đề cần ôn nhé.');
      return;
    }
    setSubmitting(true);
    try {
      const res = selectedFile
        ? await iosApi.uploadExamMatrixFile({
            subjectCode,
            gradeLevel,
            titleVi: titleVi.trim() || selectedFile.name,
            examDate: examDate || undefined,
            file: selectedFile,
          })
        : await iosApi.parseExamMatrixText({
            subjectCode,
            gradeLevel,
            titleVi: titleVi.trim(),
            rawText: rawText.trim(),
            examDate: examDate || undefined,
          });
      setDraftMatrix(res.matrix);
      const nextMap: Record<string, boolean> = {};
      for (const c of res.matrix.cells) {
        nextMap[c.id] = c.verifyState === 'matched' || res.matrix.cells.length <= 2;
      }
      setCheckedIds(nextMap);
      setNoticeVi('Đã đọc xong đề cương. Bạn tick xác nhận các bài khớp rồi bấm kích hoạt nhé.');
    } catch (err) {
      setErrorVi(err instanceof Error ? err.message : 'Chưa kiểm tra được đề cương này.');
    } finally {
      setSubmitting(false);
    }
  };

  const handleConfirmDraft = async () => {
    if (!draftMatrix) return;
    const ids = Object.entries(checkedIds)
      .filter(([, ok]) => ok)
      .map(([id]) => id);
    if (ids.length === 0) {
      setErrorVi('Bạn chọn ít nhất 1 ô chủ đề khớp với đề cương nhé.');
      return;
    }
    setSubmitting(true);
    setErrorVi(null);
    try {
      const res = await iosApi.confirmExamMatrix(draftMatrix.id, ids);
      setDraftMatrix(null);
      setRawText('');
      setSelectedFile(null);
      setTitleVi('');
      setNoticeVi('Đã lưu và kích hoạt ma trận ôn tập.');
      loadVault('personal');
      setScope('personal');
      onSelectActiveMatrix?.(res.matrix);
    } catch (err) {
      setErrorVi(err instanceof Error ? err.message : 'Chưa lưu xác nhận được.');
    } finally {
      setSubmitting(false);
    }
  };

  const handleForecast = async (matrixId: string) => {
    try {
      const res = await iosApi.fetchExamMatrixForecast(matrixId);
      setForecasts((prev) => ({ ...prev, [matrixId]: res }));
    } catch (err) {
      setErrorVi(err instanceof Error ? err.message : 'Chưa xem được dự đoán.');
    }
  };

  const handleShareGroup = async (matrixId: string) => {
    if (!activeGroupId) {
      setErrorVi('Bạn chưa vào nhóm học tập nào để gửi ma trận.');
      return;
    }
    setErrorVi(null);
    try {
      await iosApi.shareExamMatrixToGroup(matrixId, activeGroupId);
      setNoticeVi('Đã gửi ma trận vào kho nhóm học chung.');
      if (scope === 'group') loadVault('group');
    } catch (err) {
      setErrorVi(err instanceof Error ? err.message : 'Chưa gửi được cho nhóm.');
    }
  };

  const handleArchiveClean = async (matrixId: string) => {
    setErrorVi(null);
    try {
      await iosApi.archiveAndCleanExamMatrix(matrixId);
      setNoticeVi('Đã lưu kết quả và dọn sạch tài liệu gốc.');
      loadVault(scope);
    } catch (err) {
      setErrorVi(err instanceof Error ? err.message : 'Chưa dọn được tài liệu cũ.');
    }
  };

  return (
    <section className="card" data-testid="exam-matrix-vault-panel">
      <div className="row-between" style={{ marginBottom: 10 }}>
        <h3 className="section-heading" style={{ marginBottom: 0 }}>
          Đề cương &amp; Ma trận
        </h3>
      </div>

      <div className="segmented-control" style={{ marginBottom: 12 }}>
        {(
          [
            { key: 'personal', label: 'Của tôi' },
            { key: 'group', label: 'Kho nhóm' },
            { key: 'community', label: 'Mẫu chung' },
          ] as const
        ).map((tab) => (
          <button
            key={tab.key}
            type="button"
            className={`segmented-btn ${scope === tab.key ? 'segmented-btn-active' : ''}`}
            onClick={() => setScope(tab.key)}
          >
            {tab.label}
          </button>
        ))}
      </div>

      {errorVi && (
        <div
          className="sub-box-amber"
          role="alert"
          data-testid="matrix-error-banner"
          style={{ marginBottom: 10, fontSize: '0.88rem' }}
        >
          {errorVi}
        </div>
      )}

      {noticeVi && (
        <div
          className="sub-box"
          style={{ background: 'var(--green-soft)', marginBottom: 10, fontSize: '0.88rem' }}
        >
          {noticeVi}
        </div>
      )}

      <form onSubmit={handleParse} className="sub-box-soft" style={{ display: 'grid', gap: 8, marginBottom: 14 }}>
        <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
          <select
            className="input-field"
            style={{ flex: 1, minWidth: 110 }}
            aria-label="Chọn khối lớp"
            value={gradeLevel}
            onChange={(e) => setGradeLevel(e.target.value)}
          >
            {GRADE_LEVELS_VI.map((g) => (
              <option key={g} value={g}>
                {g}
              </option>
            ))}
          </select>
          <select
            className="input-field"
            style={{ flex: 2, minWidth: 160 }}
            aria-label="Chọn môn khóa"
            value={subjectCode}
            onChange={(e) => setSubjectCode(e.target.value)}
          >
            {ALL_THPT_SUBJECTS.map((s) => (
              <option key={s.code} value={s.code}>
                {s.labelVi}
              </option>
            ))}
          </select>
        </div>

        <input
          className="input-field"
          placeholder="Tên đợt kiểm tra (VD: Giữa kì 1 Vật lí)"
          value={titleVi}
          onChange={(e) => setTitleVi(e.target.value)}
        />

        <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap', alignItems: 'center' }}>
          <input
            type="file"
            accept=".pdf,.docx,.txt,.md"
            onChange={(e) => setSelectedFile(e.target.files?.[0] || null)}
            aria-label="Tải file đề cương"
            style={{ flex: 1, fontSize: '0.82rem' }}
          />
          <input
            type="date"
            className="input-field"
            style={{ width: 150 }}
            aria-label="Ngày thi"
            value={examDate}
            onChange={(e) => setExamDate(e.target.value)}
          />
        </div>

        <textarea
          className="input-field"
          rows={3}
          placeholder="Hoặc dán nội dung đề cương / danh sách chủ đề cần ôn..."
          value={rawText}
          onChange={(e) => setRawText(e.target.value)}
        />

        <button type="submit" className="btn btn-primary btn-compact" disabled={submitting}>
          {submitting ? 'Đang kiểm tra...' : 'Kiểm tra đề cương'}
        </button>
      </form>

      {draftMatrix && (
        <div className="sub-box-amber" data-testid="matrix-draft-confirm" style={{ marginBottom: 14 }}>
          <strong style={{ display: 'block', marginBottom: 6 }}>
            Xác nhận ô ma trận ({draftMatrix.subjectLabelVi} · {draftMatrix.gradeLevel})
          </strong>
          <div style={{ display: 'grid', gap: 6, marginBottom: 10 }}>
            {draftMatrix.cells.map((cell) => (
              <label
                key={cell.id}
                style={{
                  display: 'flex',
                  alignItems: 'center',
                  gap: 8,
                  padding: '6px 8px',
                  background: 'var(--bg-card)',
                  borderRadius: 8,
                  fontSize: '0.88rem',
                }}
              >
                <input
                  type="checkbox"
                  checked={Boolean(checkedIds[cell.id])}
                  onChange={(e) =>
                    setCheckedIds((prev) => ({ ...prev, [cell.id]: e.target.checked }))
                  }
                />
                <span style={{ flex: 1 }}>{cell.topicTitleVi}</span>
                <span className="pill pill-green">
                  {DIFF_LABEL_VI[cell.difficultyBand] || 'Vừa'}
                </span>
              </label>
            ))}
          </div>
          <div style={{ display: 'flex', gap: 8 }}>
            <button
              type="button"
              className="btn btn-primary btn-compact"
              disabled={submitting}
              onClick={() => void handleConfirmDraft()}
            >
              Xác nhận ma trận
            </button>
            <button
              type="button"
              className="btn btn-ghost btn-compact"
              onClick={() => setDraftMatrix(null)}
            >
              Hủy
            </button>
          </div>
        </div>
      )}

      {loadingVault ? (
        <div style={{ fontSize: '0.88rem', color: 'var(--ink-muted)' }}>Đang tải kho đề cương...</div>
      ) : items.length === 0 ? (
        <div className="sub-box-soft" style={{ fontSize: '0.88rem', color: 'var(--ink-muted)' }}>
          Chưa có ma trận nào trong mục này.
        </div>
      ) : (
        <div style={{ display: 'grid', gap: 10 }}>
          {items.map((m) => {
            const fc = forecasts[m.id];
            return (
              <div key={m.id} className="sub-box" style={{ display: 'grid', gap: 6 }}>
                <div className="row-between" style={{ gap: 8, flexWrap: 'wrap' }}>
                  <strong>{m.titleVi}</strong>
                  <span className="pill pill-green">
                    {m.subjectLabelVi} · {m.cells.length} ô
                  </span>
                </div>
                <div style={{ fontSize: '0.8rem', color: 'var(--ink-muted)' }}>
                  {m.gradeLevel} · Máu giáp: {m.bossRemainingHp}/{m.bossTotalHp}
                  {m.sourceCleaned ? ' · Đã dọn tài liệu gốc' : ''}
                </div>
                {fc && (
                  <div
                    className="sub-box-soft"
                    data-testid={`forecast-${m.id}`}
                    style={{ fontSize: '0.82rem', padding: '6px 10px' }}
                  >
                    {fc.summaryVi}
                  </div>
                )}
                <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
                  <button
                    type="button"
                    className="btn btn-secondary btn-compact"
                    onClick={() => void handleForecast(m.id)}
                  >
                    Xem dự đoán
                  </button>
                  {m.scope === 'personal' && m.status === 'active' && activeGroupId && (
                    <button
                      type="button"
                      className="btn btn-primary btn-compact"
                      onClick={() => void handleShareGroup(m.id)}
                    >
                      Gửi cho nhóm
                    </button>
                  )}
                  {m.scope === 'personal' && !m.sourceCleaned && (
                    <button
                      type="button"
                      className="btn btn-ghost btn-compact"
                      onClick={() => void handleArchiveClean(m.id)}
                    >
                      Dọn tài liệu
                    </button>
                  )}
                </div>
              </div>
            );
          })}
        </div>
      )}
    </section>
  );
};
