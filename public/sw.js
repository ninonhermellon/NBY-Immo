// Garde l'application et les photos des biens pour les consulter sans réseau. Les données, elles, ne passent jamais par ici.
const APP = 'nby-app-1', PHOTOS = 'nby-photos-1';
const BASE = ['/', 'app.js', 'styles.css', 'config.js', 'theme.js', 'vendor/supabase-2.86.0.js', 'favicon.svg', 'fonts/figtree.woff2', 'img/logo.svg', 'manifest.webmanifest', 'img/agence.webp', 'img/connexion.webp', 'img/icone-192.png'];
self.addEventListener('install', e => e.waitUntil(caches.open(APP).then(c => c.addAll(BASE)).then(() => self.skipWaiting())));
self.addEventListener('activate', e => e.waitUntil(caches.keys().then(k => Promise.all(k.filter(x => x !== APP && x !== PHOTOS).map(x => caches.delete(x)))).then(() => self.clients.claim())));

// Le réseau d'abord, pour toujours servir la dernière version ; la copie seulement s'il manque
async function reseau(req, cle) {
  const c = await caches.open(APP), copie = await c.match(cle);
  const net = fetch(req).then(r => { if (r.ok) c.put(cle, r.clone()); return r; });
  if (!copie) return net;
  net.catch(() => {});
  return Promise.race([net, new Promise(r => setTimeout(r, 5000, copie))]).catch(() => copie);
}
async function photo(req) {
  const c = await caches.open(PHOTOS), copie = await c.match(req);
  if (copie) return copie;
  const r = await fetch(req);
  if (r.ok || r.type === 'opaque') { await c.put(req, r.clone()); const k = await c.keys(); if (k.length > 150) await c.delete(k[0]); }
  return r;
}
self.addEventListener('fetch', e => {
  const u = new URL(e.request.url);
  if (e.request.method !== 'GET') return;
  if (u.origin === location.origin) e.respondWith(reseau(e.request, e.request.mode === 'navigate' ? '/' : u.origin + u.pathname));
  else if (u.pathname.startsWith('/storage/v1/object/public/photos/')) e.respondWith(photo(e.request));
});
