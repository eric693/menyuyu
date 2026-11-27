/* 會議室預約系統 Service Worker
 * - 頁面（HTML）一律走網路，避免後台看到舊資料；斷線時顯示離線頁
 * - /static/ 的靜態檔走「先給快取、背景更新」
 * - 所有 /api/、/admin/api/ 與非 GET 請求完全不碰
 * 改了這支檔案要把 VERSION 加一，舊快取才會清掉。 */
const VERSION = 'v1';
const CACHE = 'seat-booking-' + VERSION;
const PRECACHE = ['/offline.html', '/static/icons/icon-192.png'];

self.addEventListener('install', e => {
  e.waitUntil(caches.open(CACHE).then(c => c.addAll(PRECACHE)).then(() => self.skipWaiting()));
});

self.addEventListener('activate', e => {
  e.waitUntil(
    caches.keys().then(keys => Promise.all(keys.filter(k => k.startsWith('seat-booking-') && k !== CACHE).map(k => caches.delete(k))))
      .then(() => self.clients.claim())
  );
});

self.addEventListener('fetch', e => {
  const req = e.request;
  if (req.method !== 'GET') return;
  const url = new URL(req.url);
  if (url.origin !== location.origin) return;
  if (url.pathname.startsWith('/api/') || url.pathname.startsWith('/admin/api/')) return;

  if (req.mode === 'navigate') {
    e.respondWith(fetch(req).catch(() => caches.match('/offline.html')));
    return;
  }
  if (url.pathname.startsWith('/static/') && !url.pathname.startsWith('/static/uploads/')) {
    e.respondWith(caches.open(CACHE).then(async cache => {
      const hit = await cache.match(req);
      const net = fetch(req).then(res => { if (res.ok) cache.put(req, res.clone()); return res; }).catch(() => hit);
      return hit || net;
    }));
  }
});
