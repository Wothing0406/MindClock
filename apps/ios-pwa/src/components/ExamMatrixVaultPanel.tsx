import React, { useEffect, useState } from 'react';
import { iosApi } from '../lib/apiClient';
import { ALL_THPT_SUBJECTS, GRADE_LEVELS_VI } from '../lib/catalog';
import {
  ChallengeQuestion,
  ExamMatrixForecast,
  ExamMatrixItem,
  GeneratedExamQuestion,
  QuestionAnswerDraft,
  StudySprintItem,
} from '../types';
import { MathText } from './MathText';
import { QuestionFields, createEmptyAnswerDraft } from './QuestionFields';

interface ExamMatrixVaultPanelProps {
  defaultGradeLevel?: string;
  defaultSubjectCode?: string;
  activeGroupId?: string | null;
  initialScope?: 'personal' | 'group' | 'community';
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
  initialScope = 'personal',
  onSelectActiveMatrix,
}) => {
  const [scope, setScope] = useState<'personal' | 'group' | 'community'>(initialScope);
  const [subjectFilter, setSubjectFilter] = useState<string>('ALL');
  const [confirmDeleteId, setConfirmDeleteId] = useState<string | null>(null);
  const [activeCheckpoint, setActiveCheckpoint] = useState<{
    matrix: ExamMatrixItem;
    cellId: string;
    cellTitleVi: string;
    phase: 'unlock' | 'end_test';
    questions: GeneratedExamQuestion[];
    drafts: Record<string, QuestionAnswerDraft>;
    startedAt: number;
    resultVi: string | null;
  } | null>(null);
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
  const [sprintTime, setSprintTime] = useState<string>('19:30');
  const [activeSprint, setActiveSprint] = useState<StudySprintItem | null>(null);

  const handleCreateSprint = async (m: ExamMatrixItem) => {
    const gid = m.groupId || activeGroupId;
    if (!gid) return;
    setErrorVi(null);
    setNoticeVi(null);
    try {
      const res = await iosApi.createGroupSprint(gid, {
        matrixId: m.id,
        alarmTime: sprintTime,
        examDate: m.examDate || undefined,
        daysCount: m.examDate ? undefined : 6,
      });
      setActiveSprint(res.sprint);
      setNoticeVi(
        res.sprint.lateNightNoticeVi ||
          `Đã rải ${res.sprint.days.length} ca học lúc ${res.sprint.alarmTime} cho nhóm.`
      );
    } catch (err) {
      setErrorVi(err instanceof Error ? err.message : 'Chưa tạo được chặng học nhóm.');
    }
  };

  const handleEnrollSprint = async (sprintId: string, overrideConflict = false) => {
    setErrorVi(null);
    setNoticeVi(null);
    try {
      const res = await iosApi.enrollGroupSprint(sprintId, overrideConflict);
      setNoticeVi(`Đã nhận lịch lúc ${res.alarmTime}. Chuông đã đồng bộ cho bạn.`);
    } catch (err) {
      setErrorVi(err instanceof Error ? err.message : 'Chưa nhận được lịch nhóm.');
    }
  };

  const handleOpenMatrixCheckpoint = async (
    matrix: ExamMatrixItem,
    phase: 'unlock' | 'end_test'
  ) => {
    setErrorVi(null);
    setNoticeVi(null);
    try {
      const res = await iosApi.fetchMatrixCheckpointQuestion(matrix.id, { phase });
      const rawQs = Array.isArray(res.questions) ? (res.questions as GeneratedExamQuestion[]) : [];
      if (rawQs.length === 0) {
        setErrorVi('Ma trận này chưa sinh được câu hỏi phù hợp.');
        return;
      }
      const targetCell = (res.targetCell || {}) as { cellId?: string; topicTitleVi?: string };
      const initDrafts: Record<string, QuestionAnswerDraft> = {};
      for (const q of rawQs) {
        const qid = q.id || (q as unknown as { questionId?: string }).questionId || '';
        const fmt = (q.questionFormat || '').toUpperCase();
        const mapped: ChallengeQuestion = {
          questionId: qid,
          subjectCode: q.subject || matrix.subjectCode,
          subjectLabelVi: matrix.subjectLabelVi,
          gradeBand: q.grade || matrix.gradeLevel,
          topicTitleVi: q.topicTitleVi || targetCell.topicTitleVi || matrix.titleVi,
          questionFormat: fmt.includes('TRUE_FALSE')
            ? 'true_false'
            : fmt.includes('SHORT')
              ? 'short_answer'
              : 'multiple_choice',
          formatLabelVi: '',
          prompt: q.stem || '',
          options: q.options,
          statements: q.statements?.map((s, sIdx) => ({
            key: s.key || s.label || 'abcd'[sIdx] || String(sIdx),
            textVi: s.textVi || s.text || '',
          })),
        };
        initDrafts[qid] = createEmptyAnswerDraft(mapped);
      }
      setActiveCheckpoint({
        matrix,
        cellId: targetCell.cellId || matrix.cells[0]?.id || '',
        cellTitleVi: targetCell.topicTitleVi || matrix.titleVi,
        phase,
        questions: rawQs,
        drafts: initDrafts,
        startedAt: Date.now(),
        resultVi: null,
      });
      if (onSelectActiveMatrix) onSelectActiveMatrix(matrix);
    } catch (err) {
      setErrorVi(err instanceof Error ? err.message : 'Chưa mở được câu hỏi từ ma trận.');
    }
  };

  const handleSubmitCheckpoint = async () => {
    if (!activeCheckpoint) return;
    setSubmitting(true);
    setErrorVi(null);
    try {
      const elapsed = Math.max(1000, Date.now() - activeCheckpoint.startedAt);
      const submissions = activeCheckpoint.questions.map((q) => {
        const qid = q.id || (q as unknown as { questionId?: string }).questionId || '';
        const d = activeCheckpoint.drafts[qid] || createEmptyAnswerDraft(null);
        return {
          questionId: qid,
          chosenOptionIndex: d.chosenOptionIndex ?? undefined,
          trueFalseChoices: d.trueFalseChoices,
          shortAnswerText: d.shortAnswerText || undefined,
          elapsedMs: Math.round(elapsed / Math.max(1, activeCheckpoint.questions.length)),
        };
      });
      const graded = await iosApi.gradeAiPracticeExam({
        submissions,
        blurCount: 0,
        totalElapsedMs: elapsed,
      });
      const armor = await iosApi.submitMatrixCheckpointResult(activeCheckpoint.matrix.id, {
        cellId: activeCheckpoint.cellId,
        correctCount: graded.correctCount,
        totalCount: graded.totalQuestions,
      });
      setActiveCheckpoint((prev) =>
        prev
          ? {
              ...prev,
              resultVi: `Đúng ${graded.correctCount}/${graded.totalQuestions} câu · Trừ ${armor.damageDealt} giáp (còn ${armor.armorRemaining}).`,
            }
          : null
      );
      loadVault(scope);
    } catch (err) {
      setErrorVi(err instanceof Error ? err.message : 'Chưa chấm được bài ôn ma trận.');
    } finally {
      setSubmitting(false);
    }
  };

  const handleDeleteMatrix = async (matrixId: string) => {
    setErrorVi(null);
    setNoticeVi(null);
    setSubmitting(true);
    try {
      await iosApi.deleteExamMatrix(matrixId);
      setConfirmDeleteId(null);
      setNoticeVi('Đã xóa ma trận khỏi kho.');
      if (activeCheckpoint?.matrix.id === matrixId) setActiveCheckpoint(null);
      loadVault(scope);
    } catch (err) {
      setErrorVi(err instanceof Error ? err.message : 'Chưa xóa được ma trận này.');
    } finally {
      setSubmitting(false);
    }
  };

  const loadVault = (targetScope: 'personal' | 'group' | 'community') => {
    setLoadingVault(true);
    if (targetScope === 'community') {
      iosApi
        .fetchLobbyMatrixTemplates()
        .then((tpls) =>
          setItems(
            tpls.map((t) => ({
              id: String(t.matrixId || ''),
              ownerUserId: '',
              scope: 'community_template',
              trackKey: '',
              subjectCode: String(t.subjectCode || 'TOAN'),
              subjectLabelVi:
                ALL_THPT_SUBJECTS.find((s) => s.code === String(t.subjectCode || ''))?.labelVi ||
                String(t.subjectCode || ''),
              gradeLevel: String(t.gradeLevel || 'Lớp 12'),
              titleVi: String(t.titleVi || 'Mẫu ma trận'),
              sourceKind: 'community',
              sourceCleaned: true,
              alignmentScore: 100,
              status: 'active',
              bossTotalHp: 0,
              bossRemainingHp: 0,
              cells: Array.isArray(t.cellTopics)
                ? (t.cellTopics as Array<Record<string, unknown>>).map((c, idx) => ({
                    id: `tpl_${idx}`,
                    orderIndex: idx,
                    topicId: `tpl_${idx}`,
                    topicTitleVi: String(c.topicTitleVi || ''),
                    weightPoints: Number(c.weightPoints || 1),
                    questionQuota: 2,
                    difficultyBand: String(c.difficultyBand || 'medium'),
                    verifyState: 'matched',
                    userConfirmed: true,
                    armorHp: 30,
                    armorRemaining: 30,
                    attemptsCount: 0,
                    correctCount: 0,
                  }))
                : [],
            }))
          )
        )
        .catch((err) => setErrorVi(err instanceof Error ? err.message : 'Chưa tải được mẫu chung.'))
        .finally(() => setLoadingVault(false));
      return;
    }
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
      const sendToGroup = scope === 'group' && Boolean(activeGroupId);
      if (sendToGroup && activeGroupId) {
        await iosApi.shareExamMatrixToGroup(res.matrix.id, activeGroupId);
      }
      setDraftMatrix(null);
      setRawText('');
      setSelectedFile(null);
      setTitleVi('');
      if (sendToGroup) {
        setNoticeVi('Đã xác nhận và đưa ma trận vào kho nhóm học chung.');
        loadVault('group');
        setScope('group');
      } else {
        setNoticeVi('Đã lưu và kích hoạt ma trận ôn tập.');
        loadVault('personal');
        setScope('personal');
      }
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

      <div className="segmented-control" style={{ marginBottom: 10 }}>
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

      <div style={{ display: 'flex', gap: 8, alignItems: 'center', marginBottom: 12, flexWrap: 'wrap' }}>
        <label style={{ fontSize: '0.82rem', color: 'var(--ink-muted)' }} htmlFor="matrix-subj-filter">
          Lọc môn:
        </label>
        <select
          id="matrix-subj-filter"
          className="input-field"
          style={{ width: 'auto', minWidth: 160, padding: '6px 10px' }}
          value={subjectFilter}
          onChange={(e) => setSubjectFilter(e.target.value)}
        >
          <option value="ALL">Tất cả môn</option>
          {ALL_THPT_SUBJECTS.map((s) => (
            <option key={s.code} value={s.code}>
              {s.labelVi}
            </option>
          ))}
        </select>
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
            accept=".pdf,.docx,.txt,.md,.jpg,.jpeg,.png,.webp,image/*"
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
      ) : items.filter((m) => subjectFilter === 'ALL' || m.subjectCode === subjectFilter).length === 0 ? (
        <div className="sub-box-soft" style={{ fontSize: '0.88rem', color: 'var(--ink-muted)' }}>
          Chưa có ma trận nào trong mục này.
        </div>
      ) : (
        <div style={{ display: 'grid', gap: 10 }}>
          {items
            .filter((m) => subjectFilter === 'ALL' || m.subjectCode === subjectFilter)
            .map((m) => {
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
                {m.bossTotalHp > 0 && (
                  <div
                    aria-label="Thanh máu giáp theo ma trận"
                    style={{
                      width: '100%',
                      height: 8,
                      borderRadius: 4,
                      background: '#e5e7eb',
                      overflow: 'hidden',
                    }}
                  >
                    <div
                      style={{
                        width: `${Math.max(0, Math.min(100, Math.round((m.bossRemainingHp / m.bossTotalHp) * 100)))}%`,
                        height: '100%',
                        background: m.bossRemainingHp > 0 ? '#126f73' : '#15803d',
                      }}
                    />
                  </div>
                )}
                {m.cells.length > 0 && (
                  <div style={{ display: 'flex', gap: 4, flexWrap: 'wrap' }}>
                    {m.cells.map((c) => (
                      <span
                        key={c.id}
                        style={{
                          fontSize: '0.72rem',
                          padding: '2px 6px',
                          borderRadius: 6,
                          background: c.armorRemaining <= 0 ? '#dcfce7' : '#f1f5f9',
                          color: c.armorRemaining <= 0 ? '#14532d' : '#334155',
                        }}
                      >
                        {c.topicTitleVi}: {c.armorRemaining}/{c.armorHp}
                      </span>
                    ))}
                  </div>
                )}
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
                  {m.status === 'active' && (
                    <>
                      <button
                        type="button"
                        className="btn btn-primary btn-compact"
                        onClick={() => void handleOpenMatrixCheckpoint(m, 'unlock')}
                      >
                        Mở khóa ca
                      </button>
                      <button
                        type="button"
                        className="btn btn-amber btn-compact"
                        onClick={() => void handleOpenMatrixCheckpoint(m, 'end_test')}
                      >
                        Phá giáp
                      </button>
                    </>
                  )}
                  <button
                    type="button"
                    className="btn btn-secondary btn-compact"
                    onClick={() => void handleForecast(m.id)}
                  >
                    Xem dự đoán
                  </button>
                  {m.scope === 'group' && m.status === 'active' && (m.groupId || activeGroupId) && (
                    <>
                      <input
                        type="time"
                        value={sprintTime}
                        aria-label="Giờ hẹn nhóm"
                        onChange={(e) => setSprintTime(e.target.value)}
                        style={{
                          padding: '4px 8px',
                          borderRadius: 8,
                          border: '1px solid var(--border-warm)',
                          fontSize: '0.82rem',
                        }}
                      />
                      <button
                        type="button"
                        className="btn btn-primary btn-compact"
                        onClick={() => void handleCreateSprint(m)}
                      >
                        Lập chặng nhóm
                      </button>
                    </>
                  )}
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
                  {(m.scope === 'personal' || m.scope === 'group') &&
                    (confirmDeleteId === m.id ? (
                      <>
                        <button
                          type="button"
                          className="btn btn-amber btn-compact"
                          disabled={submitting}
                          onClick={() => void handleDeleteMatrix(m.id)}
                        >
                          Xác nhận xóa
                        </button>
                        <button
                          type="button"
                          className="btn btn-ghost btn-compact"
                          onClick={() => setConfirmDeleteId(null)}
                        >
                          Hủy
                        </button>
                      </>
                    ) : (
                      <button
                        type="button"
                        className="btn btn-ghost btn-compact"
                        style={{ color: 'var(--danger-main)' }}
                        onClick={() => setConfirmDeleteId(m.id)}
                      >
                        Xóa
                      </button>
                    ))}
                </div>
              </div>
            );
          })}
        </div>
      )}

      {activeCheckpoint && (
        <div className="sub-box" data-testid="matrix-checkpoint-runner" style={{ marginTop: 12, display: 'grid', gap: 10 }}>
          <div className="row-between" style={{ gap: 8, flexWrap: 'wrap' }}>
            <strong>
              {activeCheckpoint.phase === 'unlock' ? 'Ôn nhanh' : 'Phá giáp'}: {activeCheckpoint.cellTitleVi}
            </strong>
            <button
              type="button"
              className="btn btn-ghost btn-compact"
              onClick={() => setActiveCheckpoint(null)}
            >
              Đóng
            </button>
          </div>
          {activeCheckpoint.questions.map((q, qi) => {
            const qid = q.id || (q as unknown as { questionId?: string }).questionId || `q_${qi}`;
            const fmt = (q.questionFormat || '').toUpperCase();
            const cQ: ChallengeQuestion = {
              questionId: qid,
              subjectCode: q.subject || activeCheckpoint.matrix.subjectCode,
              subjectLabelVi: activeCheckpoint.matrix.subjectLabelVi,
              gradeBand: q.grade || activeCheckpoint.matrix.gradeLevel,
              topicTitleVi: q.topicTitleVi || activeCheckpoint.cellTitleVi,
              questionFormat: fmt.includes('TRUE_FALSE')
                ? 'true_false'
                : fmt.includes('SHORT')
                  ? 'short_answer'
                  : 'multiple_choice',
              formatLabelVi: '',
              prompt: [q.contextPassageVi, q.stem].filter(Boolean).join('\n\n'),
              diagramSpec: q.diagramSpec ?? null,
              options: q.options,
              statements: q.statements?.map((s, sIdx) => ({
                key: s.key || s.label || 'abcd'[sIdx] || String(sIdx),
                textVi: s.textVi || s.text || '',
              })),
            };
            const draft = activeCheckpoint.drafts[qid] || createEmptyAnswerDraft(cQ);
            return (
              <div key={qid} className="sub-box-soft" style={{ display: 'grid', gap: 8 }}>
                <div style={{ fontWeight: 700, fontSize: '0.92rem' }}>
                  Câu {qi + 1}: <MathText text={cQ.prompt} />
                </div>
                <QuestionFields
                  question={cQ}
                  draft={draft}
                  disabled={Boolean(activeCheckpoint.resultVi) || submitting}
                  onChange={(nextDraft) =>
                    setActiveCheckpoint((prev) =>
                      prev ? { ...prev, drafts: { ...prev.drafts, [qid]: nextDraft } } : null
                    )
                  }
                />
              </div>
            );
          })}
          {activeCheckpoint.resultVi ? (
            <div className="notice-banner notice-ok">{activeCheckpoint.resultVi}</div>
          ) : (
            <div>
              <button
                type="button"
                className="btn btn-primary btn-compact"
                disabled={submitting}
                onClick={() => void handleSubmitCheckpoint()}
              >
                {submitting ? 'Đang chấm...' : 'Nộp đáp án'}
              </button>
            </div>
          )}
        </div>
      )}

      {activeSprint && (
        <div className="sub-box" style={{ display: 'grid', gap: 6 }}>
          <div className="row-between" style={{ gap: 8, flexWrap: 'wrap' }}>
            <strong>{activeSprint.titleVi}</strong>
            <span className="pill pill-green">
              {activeSprint.alarmTime} · {activeSprint.days.length} ngày
            </span>
          </div>
          {activeSprint.lateNightNoticeVi && (
            <div style={{ fontSize: '0.8rem', color: '#9a5b00' }}>
              {activeSprint.lateNightNoticeVi}
            </div>
          )}
          <div style={{ display: 'grid', gap: 4, fontSize: '0.82rem' }}>
            {activeSprint.days.map((d) => (
              <div key={d.dayIndex}>
                Ngày {d.dayIndex} ({d.localDate}) ·{' '}
                {d.phase === 'focus' ? 'Trọng tâm' : 'Tổng hợp'}: {d.topicTitleVi}
              </div>
            ))}
          </div>
          <div>
            <button
              type="button"
              className="btn btn-primary btn-compact"
              onClick={() => void handleEnrollSprint(activeSprint.id)}
            >
              Nhận lịch nhóm
            </button>
          </div>
        </div>
      )}
    </section>
  );
};
