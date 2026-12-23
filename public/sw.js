// Garde l'interface pour l'ouvrir sans réseau.
const APP = 'nby-app-12';
const BASE = ['/', 'app.js', 'champs.js', 'styles.css', 'config.js', 'theme.js', 'vendor/supabase-2.86.0.js', 'favicon.svg', 'fonts/figtree.woff2', 'img/logo.svg', 'manifest.webmanifest', 'img/agence.webp', 'img/connexion.webp', 'img/icone-192.png', 'img/icone-512.png', 'img/intro/comptes-barre1.webp', 'img/intro/comptes-barre2.webp', 'img/intro/comptes-barre3.webp', 'img/intro/comptes-barre4.webp', 'img/intro/comptes-coche.webp', 'img/intro/comptes-pieces.webp', 'img/intro/comptes-recu.webp', 'img/intro/comptes-sol.webp', 'img/intro/comptes-vol1.webp', 'img/intro/comptes-vol2.webp', 'img/intro/villa-arbres.webp', 'img/intro/villa-cle.webp', 'img/intro/villa-nuage.webp', 'img/intro/villa-repere.webp', 'img/intro/villa-sol.webp', 'img/intro/villa-villa.webp', 'img/intro/ville-lune.webp', 'img/intro/ville-maison.webp', 'img/intro/ville-nuage1.webp', 'img/intro/ville-nuage2.webp', 'img/intro/ville-sol.webp', 'img/intro/ville-tour1.webp', 'img/intro/ville-tour2.webp', 'img/intro/ville-tour3.webp'];
self.addEventListener('install', e => e.waitUntil(caches.open(APP).then(c => c.addAll(BASE)).then(() => self.skipWaiting())));
self.addEventListener('activate', e => e.waitUntil(caches.keys().then(k => Promise.all(k.filter(x => x !== APP).map(x => caches.delete(x)))).then(() => self.clients.claim())));

// Le réseau d'abord, pour toujours servir la dernière version ; la copie seulement s'il manque
async function reseau(req, cle) {
  const c = await caches.open(APP), copie = await c.match(cle);
  const net = fetch(req).then(r => { if (r.ok) c.put(cle, r.clone()); return r; });
  if (!copie) return net;
  net.catch(() => {});
  return Promise.race([net, new Promise(r => setTimeout(r, 2000, copie))]).catch(() => copie);
}
// Seuls les fichiers du site sont gardés. Rien de ce qui vient de Supabase (connexion, données, photos) ne passe par ici.
self.addEventListener('fetch', e => {
  const u = new URL(e.request.url);
  if (e.request.method === 'GET' && u.origin === location.origin) e.respondWith(reseau(e.request, e.request.mode === 'navigate' && u.pathname === '/' ? '/' : u.origin + u.pathname));
});
