import { describe, it, expect, vi, beforeEach } from 'vitest';
import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { AiPracticeAndTutorScreen } from '../components/AiPracticeAndTutorScreen';
import { UserFacingError, iosApi } from '../lib/apiClient';
import { StudentUser } from '../types';

const TEST_USER: StudentUser = {
  userId: 'u_t183_1',
  uid: 'u_t183_1',
  alias: 'Minh Anh',
  email: 'minhanh@mindclock.online',
  avatarId: 'hero_gia_huy',
  gradeBand: 'Lớp 12',
  studyLevel: 'vung_vang',
  selectedSubjects: ['TOAN', 'CONG_NGHE_CN', 'CONG_NGHE_NN'],
  goalLabel: 'Đỗ nguyện vọng 1',
  coins: 120,
  streakShields: 1,
};

describe('T183: AI System Role UI, 12 Subjects, Near-Quota Auto-Backup & Resume', () => {
  beforeEach(() => {
    localStorage.clear();
    vi.restoreAllMocks();
  });

  it('shows both CONG_NGHE_CN and CONG_NGHE_NN, student-friendly Nguyên tắc, and auto-backups + resumes on 429', async () => {
    vi.spyOn(iosApi, 'fetchCafeNpcs').mockResolvedValue([]);
    vi.spyOn(iosApi, 'fetchAiQuotaStatus').mockResolvedValue({
      status: 'near_limit',
      usedToday: 68,
      dailyLimit: 80,
      remaining: 12,
      usageRatio: 0.85,
      resetAtIso: new Date(Date.now() + 60_000).toISOString(),
      retryAfterSeconds: 0,
      statusLabelVi: 'Hôm nay sắp hết lượt nhanh (còn 12 lượt) — bài đang làm sẽ tự động lưu phòng khi tạm nghỉ.',
      rolesSummaryVi: [
        {
          id: 'tutor_socratic',
          titleVi: 'Trợ giảng gợi mở từng bước',
          ruleVi: 'Chỉ gợi ý đúng 1 bước tiếp theo, không chép hộ đáp số cuối.',
        },
      ],
      activeBackups: [],
    });

    render(
      <AiPracticeAndTutorScreen
        user={TEST_USER}
        initialSubTab="tutor"
        onRefreshHub={async () => undefined}
      />
    );

    // 1. Both split Công nghệ subjects appear on UI without generic "Công nghệ"
    expect(screen.getByText('Công nghệ (Công nghiệp)')).toBeTruthy();
    expect(screen.getByText('Công nghệ (Nông nghiệp)')).toBeTruthy();

    // 2. Near-quota banner appears cleanly with zero technical jargon
    const banner = await screen.findByTestId('ai-quota-banner');
    expect(banner.textContent).toContain('Còn 12/80 lượt');
    for (const banned of ['Gemini', 'API', 'Token', 'Quota', 'Cache']) {
      expect(banner.textContent || '').not.toContain(banned);
    }

    // 3. Toggle Nguyên tắc trợ giảng panel
    fireEvent.click(screen.getByRole('button', { name: 'Nguyên tắc' }));
    const guide = await screen.findByTestId('ai-roles-guide');
    expect(guide.textContent).toContain('Trợ giảng gợi mở từng bước');

    // 4. Asking tutor when backend hits 429 automatically creates backup & clicking "Làm tiếp ngay" resumes it
    vi.spyOn(iosApi, 'askAiStudyTutor').mockRejectedValueOnce(
      new UserFacingError(
        'Trợ lý tạm nghỉ ít phút để hồi lượt.',
        'AI_QUOTA_BACKED_UP',
        429,
        {
          quotaStatus: {
            status: 'exhausted',
            usedToday: 80,
            dailyLimit: 80,
            remaining: 0,
            usageRatio: 1,
            resetAtIso: new Date(Date.now() + 45_000).toISOString(),
            retryAfterSeconds: 45,
            statusLabelVi: 'Trợ lý tạm nghỉ ít phút để hồi lượt, bài của bạn đã được lưu sẵn sàng tiếp tục.',
            rolesSummaryVi: [],
            activeBackups: [],
          },
          backup: {
            id: 'bk_srv_183',
            clientBackupId: 'tutor_sess_183',
            taskType: 'tutor_ask',
            subjectCode: 'CONG_NGHE_CN',
            titleVi: 'Hỏi trợ giảng: Tính điện áp pha nối sao',
            payload: { questionText: 'Tính điện áp pha nối sao' },
            status: 'pending_resume',
            reason: 'exhausted',
            resumeAfterIso: new Date(Date.now() + 45_000).toISOString(),
          },
        }
      )
    );

    const input = screen.getByPlaceholderText('Nhập câu hỏi hoặc bước bạn đang vướng...');
    fireEvent.change(input, { target: { value: 'Tính điện áp pha nối sao' } });
    fireEvent.submit(input.closest('form')!);

    const backupPanel = await screen.findByTestId('ai-backups-panel');
    expect(backupPanel.textContent).toContain('Hỏi trợ giảng: Tính điện áp pha nối sao');

    vi.spyOn(iosApi, 'resumeAiWorkBackup').mockResolvedValueOnce({
      resumed: true,
      status: 'resumed',
      taskType: 'tutor_ask',
      result: {
        message_vi: 'Với mạch nối sao đối xứng, ta chia điện áp dây cho căn 3.',
        next_question_vi: 'Bạn thử thế Ud = 380V xem ra bao nhiêu nhé?',
      },
      backup: {
        id: 'bk_srv_183',
        clientBackupId: 'tutor_sess_183',
        taskType: 'tutor_ask',
        subjectCode: 'CONG_NGHE_CN',
        titleVi: 'Hỏi trợ giảng: Tính điện áp pha nối sao',
        payload: {},
        status: 'resumed',
        reason: 'exhausted',
      },
      quotaStatus: {
        status: 'ok',
        usedToday: 1,
        dailyLimit: 80,
        remaining: 79,
        usageRatio: 0.012,
        resetAtIso: new Date(Date.now() + 3600_000).toISOString(),
        retryAfterSeconds: 0,
        statusLabelVi: 'Trợ lý học tập sẵn sàng (còn 79/80 lượt hôm nay).',
        rolesSummaryVi: [],
        activeBackups: [],
      },
    });

    fireEvent.click(screen.getByRole('button', { name: 'Làm tiếp ngay' }));
    await waitFor(() => {
      expect(screen.getByText(/ta chia điện áp dây cho căn 3/i)).toBeTruthy();
    });
  });
});
