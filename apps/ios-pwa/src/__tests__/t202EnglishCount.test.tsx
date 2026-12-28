import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { AiPracticeAndTutorScreen } from '../components/AiPracticeAndTutorScreen';
import * as apiModule from '../lib/apiClient';

const user = {
  userId: 'test', uid: 'test', email: 'test@example.invalid', alias: 'Học sinh',
  gradeBand: 'Lớp 12', selectedSubjects: ['TIENG_ANH'], coins: 0, streakShields: 0,
};

afterEach(() => { vi.restoreAllMocks(); localStorage.clear(); });

describe('English 40-question exam', () => {
  it('selects 40 questions and the full-year scope, while allowing either grading mode', async () => {
    vi.spyOn(apiModule.iosApi, 'fetchCafeNpcs').mockResolvedValue([]);
    vi.spyOn(apiModule.iosApi, 'fetchSubjectLearningProfile').mockRejectedValue(new Error('offline'));
    const gen = vi.spyOn(apiModule.iosApi, 'generateAiPracticeExam').mockResolvedValue({questions: []});
    render(<AiPracticeAndTutorScreen user={user} onRefreshHub={async () => undefined} />);
    fireEvent.click(screen.getByRole('button', { name: '40 câu' }));
    fireEvent.click(screen.getByRole('button', { name: 'Bắt đầu làm đề' }));
    await waitFor(() => expect(gen).toHaveBeenCalledWith(expect.objectContaining({
      subjectCode: 'TIENG_ANH', questionCount: 40, pacingScope: 'full_year', timedExam: false,
    })));
  });

  it('does not invent a local correct answer when server grading fails', async () => {
    vi.spyOn(apiModule.iosApi, 'fetchCafeNpcs').mockResolvedValue([]);
    vi.spyOn(apiModule.iosApi, 'fetchSubjectLearningProfile').mockRejectedValue(new Error('offline'));
    vi.spyOn(apiModule.iosApi, 'generateAiPracticeExam').mockResolvedValue({questions: [{
      id: 'vne1_12345678901234567890123456789012_0', subject: 'TIENG_ANH', grade: 'Lớp 12',
      topic: 'english_review', topicTitleVi: 'Tiếng Anh', questionFormat: 'MULTIPLE_CHOICE',
      stem: 'Chọn từ chỉ trái cây.', options: ['apple', 'chair', 'door', 'window'],
    }]});
    vi.spyOn(apiModule.iosApi, 'gradeAiPracticeExam').mockRejectedValue(new Error('Máy chủ chưa chấm được'));
    const record = vi.spyOn(apiModule.iosApi, 'recordLearningAttempt').mockResolvedValue({} as never);
    render(<AiPracticeAndTutorScreen user={user} onRefreshHub={async () => undefined} />);
    fireEvent.click(screen.getByRole('button', { name: '40 câu' }));
    fireEvent.click(screen.getByRole('button', { name: 'Bắt đầu làm đề' }));
    await screen.findByTestId('exam-arena-fullscreen');
    fireEvent.click(screen.getByText('apple'));
    fireEvent.click(screen.getByRole('button', { name: 'Chấm câu này' }));
    await screen.findByText('Máy chủ chưa chấm được');
    expect(screen.queryByText(/Chính xác/)).toBeNull();
    expect(record).not.toHaveBeenCalled();
  });

  it('restores a reviewed exam using server question IDs and submitted feedback', async () => {
    const qid = 'vne1_12345678901234567890123456789012_0';
    const backup = { id: 'server-backup', clientBackupId: 'backup-1', taskType: 'exam_generate',
      subjectCode: 'TIENG_ANH', titleVi: 'Đề đã lưu', status: 'saved', reason: 'manual_safe',
      payload: { subjectCode: 'TIENG_ANH', gradeLevel: 'Lớp 12', timedExam: false, pacingScope: 'full_year' } };
    localStorage.setItem('mc_ai_work_backups_v1', JSON.stringify([backup]));
    vi.spyOn(apiModule.iosApi, 'fetchCafeNpcs').mockResolvedValue([]);
    vi.spyOn(apiModule.iosApi, 'resumeAiWorkBackup').mockResolvedValue({
      resumed: true, status: 'resumed', backup, quotaStatus: undefined,
      result: { questions: [{ questionId: qid, subject: 'TIENG_ANH', grade: 'Lớp 12', topic: 'english',
        topicTitleVi: 'Tiếng Anh', questionFormat: 'MULTIPLE_CHOICE', stem: 'Câu đã khôi phục',
        options: ['apple', 'chair', 'door', 'window'] }],
        restoredAnswers: [{questionId: qid, chosenOptionIndex: 0,
          review: {isCorrect: true, earnedPoints: 0.25, maxPoints: 0.25,
            correctAnswerVi: 'A. apple', explanationVi: 'Apple là quả táo.'}}] }
    } as never);
    render(<AiPracticeAndTutorScreen user={user} onRefreshHub={async () => undefined} />);
    fireEvent.click(await screen.findByRole('button', {name: 'Làm tiếp ngay'}));
    await screen.findByText('Câu đã khôi phục');
    expect(screen.getByText(/Apple là quả táo/)).toBeTruthy();
    expect(screen.queryByRole('button', {name: 'Chấm câu này'})).toBeNull();
  });

});
