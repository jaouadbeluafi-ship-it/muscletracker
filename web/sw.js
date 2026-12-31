/* Usage hors connexion.
 *
 * L'application entiere est gardee sur le telephone, une version a la fois :
 * elle s'ouvre donc sans reseau, dans une salle en sous-sol par exemple.
 * VERSION et FILES sont remplis a la compilation par tool/hors_connexion.py.
 *
 * Une nouvelle version n'est acceptee que si chaque fichier recu correspond
 * a son empreinte. Un telechargement coupe, ou une publication encore en
 * cours, laisse simplement l'ancienne version en place.
 *
 * Les seances ne passent jamais par ici : elles restent dans le stockage
 * local, que ce fichier ne touche pas.
 */
'use strict';

const VERSION = '__VERSION__';
const FILES = {/*__FILES__*/};

const PREFIX = 'muscletracker-';
const CACHE = PREFIX + VERSION;
const SCOPE = self.registration.scope;

/* Le moteur graphique depend du navigateur. On ne garde que celui qui sert,
   au lieu des 30 Mo de toutes ses variantes. */
const isEngine = (path) => path.startsWith('canvaskit/');
const pathOf = (url) => url.split(/[?#]/)[0].slice(SCOPE.length) || 'index.html';

async function fetchChecked(path) {
  const response = await fetch(new Request(SCOPE + path, { cache: 'reload' }));
  if (!response.ok) throw new Error(path + ' : ' + response.status);
  const digest = await crypto.subtle.digest('SHA-256', await response.clone().arrayBuffer());
  const hex = Array.from(new Uint8Array(digest), (b) => b.toString(16).padStart(2, '0')).join('');
  if (!hex.startsWith(FILES[path])) throw new Error(path + ' : autre version');
  return response;
}

async function store(paths) {
  const cache = await caches.open(CACHE);
  await Promise.all(paths.map(async (path) => {
    if (!(path in FILES) || (await cache.match(SCOPE + path))) return;
    await cache.put(SCOPE + path, await fetchChecked(path));
  }));
}

async function engineAlreadyUsed() {
  const used = new Set();
  for (const name of await caches.keys()) {
    if (!name.startsWith(PREFIX)) continue;
    for (const request of await (await caches.open(name)).keys()) {
      const path = pathOf(request.url);
      if (isEngine(path)) used.add(path);
    }
  }
  return [...used];
}

self.addEventListener('install', (event) => {
  event.waitUntil((async () => {
    const engine = await engineAlreadyUsed();
    await store(Object.keys(FILES).filter((path) => !isEngine(path)).concat(engine));
  })());
});

self.addEventListener('activate', (event) => {
  event.waitUntil((async () => {
    for (const name of await caches.keys()) {
      if (name.startsWith(PREFIX) && name !== CACHE) await caches.delete(name);
    }
    await self.clients.claim();
  })());
});

self.addEventListener('message', (event) => {
  const { type, urls = [] } = event.data || {};
  // L'application est affichee : on peut changer de version sans risque.
  if (type === 'activate') self.skipWaiting();
  if (type === 'engine') {
    const paths = urls.filter((url) => url.startsWith(SCOPE)).map(pathOf).filter(isEngine);
    event.waitUntil(store(paths).catch(() => {}));
  }
});

self.addEventListener('fetch', (event) => {
  const { request } = event;
  if (request.method !== 'GET' || !request.url.startsWith(SCOPE)) return;
  const path = pathOf(request.url);
  if (!(path in FILES)) return;
  event.respondWith((async () => {
    const cached = await (await caches.open(CACHE)).match(SCOPE + path);
    return cached || fetch(request);
  })());
});
