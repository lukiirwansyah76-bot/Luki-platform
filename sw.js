/* BHA-BHAN service worker — conservative cache, live data stays online */
const CACHE_NAME = 'bha-bhan-shell-v1';
const BASE = '/Luki-platform/';
const SHELL = [BASE, BASE + 'manifest.webmanifest', BASE + 'icons/bha-bhan.svg'];

self.addEventListener('install', event => {
  event.waitUntil(
    caches.open(CACHE_NAME)
      .then(cache => cache.addAll(SHELL))
      .then(() => self.skipWaiting())
  );
});

self.addEventListener('activate', event => {
  event.waitUntil(
    caches.keys()
      .then(keys => Promise.all(keys.filter(key => key.startsWith('bha-bhan-shell-') && key !== CACHE_NAME).map(key => caches.delete(key))))
      .then(() => self.clients.claim())
  );
});

self.addEventListener('fetch', event => {
  const request = event.request;
  const url = new URL(request.url);
  if (request.method !== 'GET' || url.origin !== self.location.origin) return;

  if (request.mode === 'navigate') {
    event.respondWith(
      fetch(request).then(response => {
        if (response && response.ok) {
          const copy = response.clone();
          caches.open(CACHE_NAME).then(cache => cache.put(BASE, copy));
        }
        return response;
      }).catch(() => caches.match(BASE))
    );
    return;
  }

  if (url.pathname === BASE + 'manifest.webmanifest' || url.pathname === BASE + 'icons/bha-bhan.svg') {
    event.respondWith(
      caches.match(request).then(cached => cached || fetch(request).then(response => {
        if (response && response.ok) caches.open(CACHE_NAME).then(cache => cache.put(request, response.clone()));
        return response;
      }))
    );
  }
});
