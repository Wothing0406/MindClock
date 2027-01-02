export const CURRENT_WEB_BUILD_ID: string =
  typeof __MINDCLOCK_WEB_BUILD_ID__ !== 'undefined'
    ? __MINDCLOCK_WEB_BUILD_ID__
    : '2027.01.03-t224';

const UPDATE_LOOP_GUARD_KEY = 'mc_update_attempted_build_v1';
const UPDATE_LOOP_COOLDOWN_MS = 60_000;

const PRE_UPDATE_BACKUP_KEY = 'mc_pre_update_backup_v1';
const SAFE_BACKUP_PREFIXES = ['mindclock_', 'mc_'];
const EXCLUDED_KEY_FRAGMENTS = ['token', 'password', 'secret', 'session', PRE_UPDATE_BACKUP_KEY];

export interface WebUpdateStatus {
  hasUpdate: boolean;
  isRequired: boolean;
  latestWebBuildId: string;
  minWebBuildId: string;
  backupRequired: boolean;
  releaseNotesVi: string;
  swWaiting: boolean;
}

export interface PreUpdateBackupResult {
  savedLocal: boolean;
  savedRemote: boolean;
  itemCount: number;
}

function compareBuildIds(currentId: string, minId: string): boolean {
  if (!minId || !currentId) return false;
  if (currentId === minId) return false;
  // So sánh số học tự nhiên để tránh lỗi 't9' > 't10' khi dùng localeCompare.
  return currentId.localeCompare(minId, undefined, { numeric: true, sensitivity: 'base' }) < 0;
}

function collectSafeLocalSnapshot(): Record<string, string> {
  const snapshot: Record<string, string> = {};
  if (typeof localStorage === 'undefined') return snapshot;
  try {
    for (let i = 0; i < localStorage.length; i += 1) {
      const key = localStorage.key(i);
      if (!key) continue;
      const lower = key.toLowerCase();
      if (!SAFE_BACKUP_PREFIXES.some((p) => lower.startsWith(p))) continue;
      if (EXCLUDED_KEY_FRAGMENTS.some((frag) => lower.includes(frag))) continue;
      const val = localStorage.getItem(key);
      if (val !== null && val.length <= 20_000) {
        snapshot[key] = val;
      }
    }
  } catch {
    // ignore storage read error
  }
  return snapshot;
}

export async function backupLocalStateBeforeUpdate(idToken?: string | null): Promise<PreUpdateBackupResult> {
  const snapshot = collectSafeLocalSnapshot();
  const itemCount = Object.keys(snapshot).length;
  let savedLocal = false;
  try {
    if (typeof localStorage !== 'undefined') {
      localStorage.setItem(
        PRE_UPDATE_BACKUP_KEY,
        JSON.stringify({
          fromBuildId: CURRENT_WEB_BUILD_ID,
          savedAtIso: new Date().toISOString(),
          snapshot,
        })
      );
      savedLocal = true;
    }
  } catch {
    savedLocal = false;
  }

  let savedRemote = false;
  if (idToken && idToken !== 'local_guest_alarm_only') {
    const controller = typeof AbortController !== 'undefined' ? new AbortController() : null;
    const timer = controller ? setTimeout(() => controller.abort(), 4000) : null;
    try {
      const res = await fetch('/v1/app-version/backup-snapshot', {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          Authorization: `Bearer ${idToken}`,
        },
        body: JSON.stringify({
          fromBuildId: CURRENT_WEB_BUILD_ID,
          snapshot,
        }),
        signal: controller?.signal,
      });
      savedRemote = res.ok;
    } catch {
      savedRemote = false;
    } finally {
      if (timer) clearTimeout(timer);
    }
  }

  return { savedLocal, savedRemote, itemCount };
}

export function restorePreUpdateBackupIfNeeded(): number {
  if (typeof localStorage === 'undefined') return 0;
  try {
    const raw = localStorage.getItem(PRE_UPDATE_BACKUP_KEY);
    if (!raw) return 0;
    const parsed = JSON.parse(raw) as { snapshot?: Record<string, string> };
    const snap = parsed.snapshot;
    if (!snap || typeof snap !== 'object') return 0;
    let restored = 0;
    for (const [key, val] of Object.entries(snap)) {
      if (localStorage.getItem(key) === null && typeof val === 'string') {
        localStorage.setItem(key, val);
        restored += 1;
      }
    }
    return restored;
  } catch {
    return 0;
  }
}

export async function checkWebAppUpdate(): Promise<WebUpdateStatus> {
  let swWaiting = false;
  if (typeof navigator !== 'undefined' && 'serviceWorker' in navigator) {
    try {
      const reg = await navigator.serviceWorker.getRegistration();
      if (reg) {
        await reg.update().catch(() => undefined);
        swWaiting = Boolean(reg.waiting || reg.installing);
      }
    } catch {
      // ignore SW lookup error
    }
  }

  try {
    const res = await fetch('/api/v1/app-version', { cache: 'no-store' });
    if (!res.ok) {
      return {
        hasUpdate: swWaiting,
        isRequired: false,
        latestWebBuildId: CURRENT_WEB_BUILD_ID,
        minWebBuildId: CURRENT_WEB_BUILD_ID,
        backupRequired: false,
        releaseNotesVi: '',
        swWaiting,
      };
    }
    const json = (await res.json()) as {
      data?: {
        webBuildId?: string;
        minWebBuildId?: string;
        forceWebUpdate?: boolean;
        backupRequiredBeforeUpdate?: boolean;
        releaseNotesVi?: string;
      };
      webBuildId?: string;
      minWebBuildId?: string;
      forceWebUpdate?: boolean;
      backupRequiredBeforeUpdate?: boolean;
      releaseNotesVi?: string;
    };
    const body = json.data || json;
    const latest = String(body.webBuildId || CURRENT_WEB_BUILD_ID).trim();
    const minId = String(body.minWebBuildId || '').trim();
    const notes = String(body.releaseNotesVi || '').trim();
    const buildChanged = Boolean(latest && latest !== CURRENT_WEB_BUILD_ID);
    if (buildChanged && typeof sessionStorage !== 'undefined') {
      try {
        const rawGuard = sessionStorage.getItem(UPDATE_LOOP_GUARD_KEY);
        if (rawGuard) {
          const parsed = JSON.parse(rawGuard) as { buildId?: string; ts?: number };
          if (
            parsed.buildId === latest &&
            typeof parsed.ts === 'number' &&
            Date.now() - parsed.ts < UPDATE_LOOP_COOLDOWN_MS
          ) {
            return {
              hasUpdate: false,
              isRequired: false,
              latestWebBuildId: latest,
              minWebBuildId: minId || latest,
              backupRequired: false,
              releaseNotesVi: notes,
              swWaiting: false,
            };
          }
        }
      } catch {
        // ignore storage parse issues
      }
    }
    const isRequired = Boolean(
      buildChanged && (body.forceWebUpdate || compareBuildIds(CURRENT_WEB_BUILD_ID, minId))
    );
    return {
      hasUpdate: buildChanged || swWaiting,
      isRequired,
      latestWebBuildId: latest || CURRENT_WEB_BUILD_ID,
      minWebBuildId: minId || latest || CURRENT_WEB_BUILD_ID,
      backupRequired: Boolean(body.backupRequiredBeforeUpdate || isRequired),
      releaseNotesVi: notes,
      swWaiting,
    };
  } catch {
    return {
      hasUpdate: swWaiting,
      isRequired: false,
      latestWebBuildId: CURRENT_WEB_BUILD_ID,
      minWebBuildId: CURRENT_WEB_BUILD_ID,
      backupRequired: false,
      releaseNotesVi: '',
      swWaiting,
    };
  }
}

export async function applyWebAppUpdate(
  idToken?: string | null,
  targetBuildId?: string
): Promise<PreUpdateBackupResult> {
  const backup = await backupLocalStateBeforeUpdate(idToken);
  const nextId = (targetBuildId || CURRENT_WEB_BUILD_ID).trim();
  if (typeof sessionStorage !== 'undefined') {
    try {
      sessionStorage.setItem(
        UPDATE_LOOP_GUARD_KEY,
        JSON.stringify({ buildId: nextId, ts: Date.now() })
      );
    } catch {
      // ignore
    }
  }
  if (typeof navigator !== 'undefined' && 'serviceWorker' in navigator) {
    try {
      const regs = await navigator.serviceWorker.getRegistrations();
      await Promise.all(
        regs.map(async (r) => {
          try {
            r.waiting?.postMessage({ type: 'SKIP_WAITING' });
            r.active?.postMessage({ type: 'PURGE_ALL_CACHES' });
            await r.unregister();
          } catch {
            // ignore
          }
        })
      );
      navigator.serviceWorker.controller?.postMessage({ type: 'PURGE_ALL_CACHES' });
    } catch {
      // ignore
    }
  }
  if (typeof caches !== 'undefined') {
    try {
      const keys = await caches.keys();
      await Promise.all(keys.map((k) => caches.delete(k)));
    } catch {
      // ignore
    }
  }
  await new Promise((resolve) => window.setTimeout(resolve, 120));
  if (typeof window !== 'undefined') {
    const bust = `${window.location.pathname}?v=${encodeURIComponent(nextId)}`;
    window.location.replace(bust);
  }
  return backup;
}
