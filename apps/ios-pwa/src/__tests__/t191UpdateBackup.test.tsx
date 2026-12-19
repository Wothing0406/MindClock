import { beforeEach, describe, expect, it, vi } from 'vitest';
import {
  backupLocalStateBeforeUpdate,
  checkWebAppUpdate,
  restorePreUpdateBackupIfNeeded,
} from '../lib/updateChecker';

describe('T191 — Backup-safe force update checker', () => {
  beforeEach(() => {
    localStorage.clear();
    vi.restoreAllMocks();
  });

  it('backs up safe local keys (never tokens) and restores missing keys after reload', async () => {
    localStorage.setItem('mc_last_subject', 'CONG_NGHE_CN');
    localStorage.setItem('mindclock_confirmed_plan', '{"grade":"12"}');
    localStorage.setItem('mc_auth_token_secret', 'SHOULD_NOT_BACKUP');

    const res = await backupLocalStateBeforeUpdate(null);
    expect(res.savedLocal).toBe(true);
    expect(res.itemCount).toBe(2);

    const rawBackup = localStorage.getItem('mc_pre_update_backup_v1') || '';
    expect(rawBackup).toContain('CONG_NGHE_CN');
    expect(rawBackup).not.toContain('SHOULD_NOT_BACKUP');

    // Simulate cache/localStorage key lost during update -> restore fills it back
    localStorage.removeItem('mc_last_subject');
    const restored = restorePreUpdateBackupIfNeeded();
    expect(restored).toBe(1);
    expect(localStorage.getItem('mc_last_subject')).toBe('CONG_NGHE_CN');
  });

  it('flags isRequired=true when server minWebBuildId is newer than current build', async () => {
    vi.stubGlobal(
      'fetch',
      vi.fn().mockResolvedValue({
        ok: true,
        json: async () => ({
          data: {
            webBuildId: '2099.01.01-next',
            minWebBuildId: '2099.01.01-next',
            forceWebUpdate: true,
            backupRequiredBeforeUpdate: true,
            releaseNotesVi: 'Bản cập nhật bắt buộc.',
          },
        }),
      })
    );
    const status = await checkWebAppUpdate();
    expect(status.hasUpdate).toBe(true);
    expect(status.isRequired).toBe(true);
    expect(status.backupRequired).toBe(true);
  });
});
