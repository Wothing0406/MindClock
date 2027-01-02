const SHELL_CACHE = 'mindclock-ios-shell-v24';
const CORE_URLS = [
  '/',
  '/index.html',
  '/manifest.webmanifest',
  '/apple-touch-icon.png?v=173',
  '/icons/icon-192.png?v=173',
];

function offlineResponse(req) {
  if (req && req.mode === 'navigate') {
    return new Response(
      '<!doctype html><html lang="vi"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>MindClock</title></head><body style="font-family:sans-serif;padding:24px;text-align:center;color:#1b2741;background:#f7f7f2"><h2>Đang ngoại tuyến</h2><p>Kết nối mạng chưa sẵn sàng. Bạn thử tải lại sau vài giây nhé.</p></body></html>',
      { status: 503, statusText: 'Offline', headers: { 'Content-Type': 'text/html; charset=utf-8' } }
    );
  }
  return new Response('', { status: 504, statusText: 'Offline' });
}

function safeCacheMatch(req, fallbackKey) {
  return caches
    .match(req)
    .then((hit) => hit || (fallbackKey ? caches.match(fallbackKey) : undefined))
    .then((hit) => hit || offlineResponse(req))
    .catch(() => offlineResponse(req));
}

self.addEventListener('install', (event) => {
  event.waitUntil(
    caches.open(SHELL_CACHE).then((cache) => cache.addAll(CORE_URLS)).catch(() => undefined)
  );
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches.keys().then((keys) =>
      Promise.all(keys.filter((k) => k !== SHELL_CACHE).map((k) => caches.delete(k)))
    )
  );
  self.clients.claim();
});

self.addEventListener('message', (event) => {
  const payload = event.data;
  if (!payload) return;
  if (payload.type === 'SKIP_WAITING') {
    self.skipWaiting();
    return;
  }
  if (payload.type === 'PURGE_ALL_CACHES') {
    event.waitUntil(
      caches.keys().then((keys) => Promise.all(keys.map((k) => caches.delete(k)))).catch(() => undefined)
    );
    return;
  }
  if (payload.type !== 'SHOW_NOTIFICATION') return;
  const title = payload.title || 'MindClock';
  const options = {
    body: payload.body || '',
    icon: '/icons/icon-192.png?v=173',
    badge: '/icons/icon-192.png?v=173',
    tag: payload.tag || `mc-${Date.now()}`,
    data: { url: payload.url || '/' },
  };
  event.waitUntil(self.registration.showNotification(title, options).catch(() => undefined));
});

self.addEventListener('push', (event) => {
  let payload = {};
  try {
    payload = event.data ? event.data.json() : {};
  } catch {
    payload = { body: event.data ? String(event.data.text() || '') : '' };
  }
  const title = payload.title || 'MindClock';
  const options = {
    body: payload.body || 'Đến giờ vào bàn học rồi!',
    icon: '/icons/icon-192.png?v=173',
    badge: '/icons/icon-192.png?v=173',
    tag: payload.tag || `mc-push-${Date.now()}`,
    data: { url: payload.url || '/' },
  };
  event.waitUntil(self.registration.showNotification(title, options).catch(() => undefined));
});

self.addEventListener('notificationclick', (event) => {
  event.notification.close();
  const targetUrl = (event.notification.data && event.notification.data.url) || '/';
  event.waitUntil(
    self.clients.matchAll({ type: 'window', includeUncontrolled: true }).then((clientList) => {
      for (const client of clientList) {
        if ('focus' in client) {
          client.navigate(targetUrl).catch(() => undefined);
          return client.focus();
        }
      }
      return self.clients.openWindow(targetUrl);
    })
  );
});

self.addEventListener('fetch', (event) => {
  const req = event.request;
  if (req.method !== 'GET') return;
  const url = new URL(req.url);

  // Không bao giờ chặn API, WebSocket, file tải APK Android, tệp lịch .ics hay phím tắt .shortcut
  if (
    url.pathname.startsWith('/api/') ||
    url.pathname.startsWith('/ws/') ||
    url.pathname.startsWith('/v1/') ||
    url.pathname === '/download' ||
    url.pathname.startsWith('/download/') ||
    url.pathname.endsWith('.apk') ||
    url.pathname.endsWith('.ics') ||
    url.pathname.endsWith('.shortcut') ||
    url.pathname.endsWith('.mobileconfig')
  ) {
    return;
  }

  // Luôn lấy bản Godot Cafe, manifest & bundle JS/CSS mới nhất từ mạng trước (chỉ dùng cache khi mất mạng)
  if (
    url.pathname.startsWith('/godot-cafe/') ||
    url.pathname.startsWith('/assets/') ||
    url.pathname === '/manifest.webmanifest'
  ) {
    event.respondWith(
      fetch(req)
        .then((res) => {
          if (res && res.status === 200 && url.origin === self.location.origin) {
            const clone = res.clone();
            caches.open(SHELL_CACHE).then((c) => c.put(req, clone)).catch(() => undefined);
          }
          return res;
        })
        .catch(() => safeCacheMatch(req))
    );
    return;
  }

  // Luôn mở được ?action=start-challenge kể cả khi rớt mạng lúc tắt chuông sáng; chỉ cache khi thật sự là HTML 200
  if (req.mode === 'navigate') {
    event.respondWith(
      fetch(req)
        .then((res) => {
          const ct = (res && res.headers && res.headers.get('content-type')) || '';
          if (res && res.status === 200 && ct.includes('text/html')) {
            const clone = res.clone();
            caches.open(SHELL_CACHE).then((c) => c.put('/index.html', clone)).catch(() => undefined);
          }
          return res;
        })
        .catch(() => safeCacheMatch(req, '/index.html'))
    );
    return;
  }

  event.respondWith(
    caches.match(req).then((hit) => {
      const fetchPromise = fetch(req)
        .then((res) => {
          if (res && res.status === 200 && url.origin === self.location.origin) {
            const clone = res.clone();
            caches.open(SHELL_CACHE).then((c) => c.put(req, clone)).catch(() => undefined);
          }
          return res;
        })
        .catch(() => hit || offlineResponse(req));
      return hit || fetchPromise;
    }).catch(() => offlineResponse(req))
  );
});
