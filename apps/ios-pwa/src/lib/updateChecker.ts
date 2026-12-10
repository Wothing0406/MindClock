export const CURRENT_WEB_BUILD_ID: string =
  typeof __MINDCLOCK_WEB_BUILD_ID__ !== 'undefined'
    ? __MINDCLOCK_WEB_BUILD_ID__
    : '2026.12.10-t175';

export interface WebUpdateStatus {
  hasUpdate: boolean;
  latestWebBuildId: string;
  releaseNotesVi: string;
  swWaiting: boolean;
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
        latestWebBuildId: CURRENT_WEB_BUILD_ID,
        releaseNotesVi: '',
        swWaiting,
      };
    }
    const json = (await res.json()) as {
      data?: { webBuildId?: string; releaseNotesVi?: string };
      webBuildId?: string;
      releaseNotesVi?: string;
    };
    const body = json.data || json;
    const latest = String(body.webBuildId || CURRENT_WEB_BUILD_ID).trim();
    const notes = String(body.releaseNotesVi || '').trim();
    const buildChanged = Boolean(latest && latest !== CURRENT_WEB_BUILD_ID);
    return {
      hasUpdate: buildChanged || swWaiting,
      latestWebBuildId: latest || CURRENT_WEB_BUILD_ID,
      releaseNotesVi: notes,
      swWaiting,
    };
  } catch {
    return {
      hasUpdate: swWaiting,
      latestWebBuildId: CURRENT_WEB_BUILD_ID,
      releaseNotesVi: '',
      swWaiting,
    };
  }
}

export async function applyWebAppUpdate(): Promise<void> {
  if (typeof navigator !== 'undefined' && 'serviceWorker' in navigator) {
    try {
      const reg = await navigator.serviceWorker.getRegistration();
      reg?.waiting?.postMessage({ type: 'SKIP_WAITING' });
      reg?.active?.postMessage({ type: 'PURGE_ALL_CACHES' });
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
  if (typeof window !== 'undefined') {
    window.location.reload();
  }
}
