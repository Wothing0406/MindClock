import { AiQuotaStatus, AiWorkBackupItem } from '../types';

const AI_BACKUP_STORAGE_KEY = 'mc_ai_work_backups_v1';
const MAX_LOCAL_BACKUPS = 10;

export function loadLocalAiBackups(): AiWorkBackupItem[] {
  try {
    const raw = localStorage.getItem(AI_BACKUP_STORAGE_KEY);
    if (!raw) return [];
    const parsed = JSON.parse(raw) as AiWorkBackupItem[];
    return Array.isArray(parsed)
      ? parsed.filter((item) => item && item.status !== 'resumed')
      : [];
  } catch {
    return [];
  }
}

function persistLocalAiBackups(items: AiWorkBackupItem[]): void {
  try {
    localStorage.setItem(
      AI_BACKUP_STORAGE_KEY,
      JSON.stringify(items.filter((x) => x.status !== 'resumed').slice(0, MAX_LOCAL_BACKUPS))
    );
  } catch {
    return;
  }
}

export function saveLocalAiBackup(entry: AiWorkBackupItem): AiWorkBackupItem[] {
  const cur = loadLocalAiBackups().filter(
    (item) => item.id !== entry.id && item.clientBackupId !== entry.clientBackupId
  );
  const next = [{ ...entry, updatedAtIso: entry.updatedAtIso || new Date().toISOString() }, ...cur].slice(
    0,
    MAX_LOCAL_BACKUPS
  );
  persistLocalAiBackups(next);
  return next;
}

export function removeLocalAiBackup(idOrClientId: string): AiWorkBackupItem[] {
  const cur = loadLocalAiBackups().filter(
    (item) => item.id !== idOrClientId && item.clientBackupId !== idOrClientId
  );
  persistLocalAiBackups(cur);
  return cur;
}

export function mergeServerAndLocalBackups(serverBackups: AiWorkBackupItem[]): AiWorkBackupItem[] {
  const local = loadLocalAiBackups();
  const byClientId = new Map<string, AiWorkBackupItem>();
  for (const item of local) {
    if (item.status === 'saved' || item.status === 'pending_resume') {
      byClientId.set(item.clientBackupId || item.id, item);
    }
  }
  for (const item of serverBackups) {
    if (item.status === 'saved' || item.status === 'pending_resume') {
      byClientId.set(item.clientBackupId || item.id, item);
    } else {
      byClientId.delete(item.clientBackupId || item.id);
    }
  }
  const merged = Array.from(byClientId.values()).sort((a, b) =>
    String(b.updatedAtIso || '').localeCompare(String(a.updatedAtIso || ''))
  );
  persistLocalAiBackups(merged);
  return merged;
}

export function formatRemainingWaitVi(quota: AiQuotaStatus | null, nowEpochMs = Date.now()): string {
  if (!quota || quota.status !== 'exhausted') return '';
  const resetMs = quota.resetAtIso ? Date.parse(quota.resetAtIso) : NaN;
  const secFromReset = Number.isFinite(resetMs)
    ? Math.max(0, Math.ceil((resetMs - nowEpochMs) / 1000))
    : quota.retryAfterSeconds;
  if (secFromReset <= 0) return 'Sẵn sàng tiếp tục ngay';
  const mins = Math.floor(secFromReset / 60);
  const secs = secFromReset % 60;
  if (mins >= 60) {
    const hrs = Math.floor(mins / 60);
    const remM = mins % 60;
    return `Tự tiếp tục sau ${hrs}g ${remM}p`;
  }
  return `Tự tiếp tục sau ${String(mins).padStart(2, '0')}:${String(secs).padStart(2, '0')}`;
}
