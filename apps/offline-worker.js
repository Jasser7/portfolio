'use strict';
const BUILD = 'jr-portfolio-apps-v4';
const BASE = new URL(self.registration.scope);
const PAGES = ['zakat','study-planner','weight-tracker','installments','voice-notes','tickets','sleep','habits','calories','water'].map(s => new URL(s+'/', BASE).href);
const ASSETS = [400,600,700].map(w => new URL('../assets/fonts/plex-'+w+'-ar.woff2', BASE).href);
const ALLOWED = new Set([...PAGES, ...ASSETS]);
self.addEventListener('install', event => event.waitUntil((async () => {
  const cache = await caches.open(BUILD);
  await cache.addAll([...ALLOWED].map(url => new Request(url, {cache:'reload'})));
  await self.skipWaiting();
})()));
self.addEventListener('activate', event => event.waitUntil((async () => {
  for (const key of await caches.keys()) {
    if (key.startsWith('jr-portfolio-apps-') && key !== BUILD) await caches.delete(key);
  }
  await self.clients.claim();
})()));
self.addEventListener('fetch', event => {
  if (event.request.method !== 'GET') return;
  const url = new URL(event.request.url);
  url.search = ''; url.hash = '';
  if (event.request.mode === 'navigate' && url.pathname.endsWith('/index.html')) url.pathname = url.pathname.slice(0,-10);
  if (!ALLOWED.has(url.href)) return;
  event.respondWith((async () => {
    const cache = await caches.open(BUILD);
    let response;
    try { response = await fetch(event.request); } catch (_) {
      return (await cache.match(url.href)) || Response.error();
    }
    if(response.ok && response.type === 'basic') await cache.put(url.href,response.clone()).catch(()=>{});
    return response;
  })());
});
