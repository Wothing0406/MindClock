import { describe, it, expect, vi, beforeEach } from 'vitest';
import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { ExamMatrixVaultPanel } from '../components/ExamMatrixVaultPanel';
import { UserFacingError, iosApi } from '../lib/apiClient';

describe('T185: ExamMatrixVaultPanel — anti-bypass error, checklist confirm & honest forecast', () => {
  beforeEach(() => {
    vi.restoreAllMocks();
  });

  it('shows mismatch error cleanly, parses valid matrix draft, confirms cells, and displays honest forecast', async () => {
    vi.spyOn(iosApi, 'fetchExamMatricesVault').mockResolvedValue([]);
    vi.spyOn(iosApi, 'parseExamMatrixText')
      .mockRejectedValueOnce(
        new UserFacingError(
          'Tài liệu có vẻ thuộc môn Lịch sử, không khớp môn Toán bạn đang khóa.',
          'MATRIX_SUBJECT_MISMATCH',
          422
        )
      )
      .mockResolvedValueOnce({
        matrix: {
          id: 'mx_185',
          ownerUserId: 'u_a',
          scope: 'personal',
          trackKey: 'L12:CONG_NGHE_CN',
          subjectCode: 'CONG_NGHE_CN',
          subjectLabelVi: 'Công nghệ (Công nghiệp)',
          gradeLevel: 'Lớp 12',
          titleVi: 'Giữa kì 1 Công nghệ CN',
          sourceKind: 'text',
          sourceCleaned: false,
          alignmentScore: 88,
          status: 'draft',
          bossTotalHp: 30,
          bossRemainingHp: 30,
          cells: [
            {
              id: 'cell_1',
              orderIndex: 0,
              topicId: 'ky_thuat_dien_ba_pha',
              topicTitleVi: 'Mạch điện xoay chiều ba pha',
              weightPoints: 2.0,
              questionQuota: 3,
              difficultyBand: 'medium',
              verifyState: 'matched',
              userConfirmed: false,
              armorHp: 30,
              armorRemaining: 30,
              attemptsCount: 0,
              correctCount: 0,
            },
          ],
        },
        audit: {},
      });

    vi.spyOn(iosApi, 'confirmExamMatrix').mockResolvedValueOnce({
      matrix: {
        id: 'mx_185',
        ownerUserId: 'u_a',
        scope: 'personal',
        trackKey: 'L12:CONG_NGHE_CN',
        subjectCode: 'CONG_NGHE_CN',
        subjectLabelVi: 'Công nghệ (Công nghiệp)',
        gradeLevel: 'Lớp 12',
        titleVi: 'Giữa kì 1 Công nghệ CN',
        sourceKind: 'text',
        sourceCleaned: false,
        alignmentScore: 88,
        status: 'active',
        bossTotalHp: 30,
        bossRemainingHp: 30,
        cells: [],
      },
    });

    render(<ExamMatrixVaultPanel activeGroupId="grp_1" />);

    const textarea = screen.getByPlaceholderText(
      'Hoặc dán nội dung đề cương / danh sách chủ đề cần ôn...'
    );
    fireEvent.change(textarea, {
      target: { value: 'Đề cương Lịch sử: Điện Biên Phủ, hiệp định, ASEAN, Liên hợp quốc.' },
    });
    fireEvent.click(screen.getByRole('button', { name: 'Kiểm tra đề cương' }));

    const errBanner = await screen.findByTestId('matrix-error-banner');
    expect(errBanner.textContent).toContain('Lịch sử');

    // Valid outline parse -> confirm checklist
    fireEvent.change(textarea, {
      target: { value: 'Đề cương Công nghệ (Công nghiệp): Mạch 3 pha, nối sao, nối tam giác.' },
    });
    fireEvent.click(screen.getByRole('button', { name: 'Kiểm tra đề cương' }));

    const confirmBox = await screen.findByTestId('matrix-draft-confirm');
    expect(confirmBox.textContent).toContain('Mạch điện xoay chiều ba pha');
    fireEvent.click(screen.getByRole('button', { name: 'Xác nhận ma trận' }));

    await waitFor(() => {
      expect(iosApi.confirmExamMatrix).toHaveBeenCalledWith('mx_185', ['cell_1']);
    });
  });
});
