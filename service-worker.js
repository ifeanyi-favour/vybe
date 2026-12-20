'use strict';

const CACHE_NAME = 'vybe-shell-v1';
const APP_URL = new URL('./', self.registration.scope).href;
const OFFLINE_URL = new URL('offline.html', APP_URL).href;
const STATIC_ASSETS = [
  new URL('assets/vybe-mark.svg', APP_URL).href,
  new URL('assets/vybe-icon-180.png', APP_URL).href,
  new URL('assets/vybe-icon-192.png', APP_URL).href,
  new URL('assets/vybe-icon-512.png', APP_URL).href
];
const PRECACHE_URLS = [APP_URL, OFFLINE_URL, ...STATIC_ASSETS];

self.addEventListener('install', event => {
  event.waitUntil((async () => {
    const cache = await caches.open(CACHE_NAME);
    await cache.addAll(PRECACHE_URLS);
    await self.skipWaiting();
  })());
});

self.addEventListener('activate', event => {
  event.waitUntil((async () => {
    const cacheNames = await caches.keys();
    await Promise.all(cacheNames
      .filter(name => name.startsWith('vybe-shell-') && name !== CACHE_NAME)
      .map(name => caches.delete(name)));
    await self.clients.claim();
  })());
});

self.addEventListener('fetch', event => {
  const request = event.request;
  if (request.method !== 'GET') return;

  const url = new URL(request.url);
  if (url.origin !== self.location.origin) return;

  if (STATIC_ASSETS.includes(url.href)) {
    event.respondWith(caches.match(url.href).then(cached => cached || fetch(request)));
    return;
  }

  if (request.mode !== 'navigate') return;
  if (url.pathname !== new URL(APP_URL).pathname || url.search) return;

  event.respondWith((async () => {
    try {
      const response = await fetch(request);
      if (response.ok) {
        const cache = await caches.open(CACHE_NAME);
        await cache.put(APP_URL, response.clone());
      }
      return response;
    } catch {
      return await caches.match(APP_URL)
        || await caches.match(OFFLINE_URL)
        || Response.error();
    }
  })());
});
