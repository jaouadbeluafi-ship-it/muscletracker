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

const VERSION = 'adeb58a72690';
const FILES = {"assets/AssetManifest.bin": "7addb918f1a3fc0d", "assets/AssetManifest.bin.json": "1c7203def6c5716d", "assets/FontManifest.json": "d04cc748bcff0dc2", "assets/assets/body/female_back.png": "b0b9921ff5526f65", "assets/assets/body/female_front.png": "d1c6a84bc326dea1", "assets/assets/body/male_back.png": "a6ed17afff45380c", "assets/assets/body/male_front.png": "641dc174a5793761", "assets/assets/fonts/Onest-400.ttf": "8c3ee220d86d569f", "assets/assets/fonts/Onest-500.ttf": "fa7e60099c7cbdb4", "assets/assets/fonts/Onest-600.ttf": "103b1540b392273c", "assets/assets/fonts/Onest-700.ttf": "37782226c1ae6132", "assets/assets/fonts/Onest-800.ttf": "1f5b6b58795e0a60", "assets/assets/icon/logo.png": "1dcefd94daae993b", "assets/assets/icon/logo_foreground.png": "3fe9f388a1be41dc", "assets/fonts/MaterialIcons-Regular.otf": "ae842f2bf5836e1f", "assets/fonts/fallback/Roboto-Regular.ttf": "79e851404657dac2", "assets/shaders/ink_sparkle.frag": "2dca5ab93d4ec29e", "assets/shaders/stretch_effect.frag": "ab412f07a5b9b50b", "canvaskit/canvaskit.js": "4719b51c8e2a4e23", "canvaskit/canvaskit.wasm": "f3c2ff164f324217", "canvaskit/chromium/canvaskit.js": "b836e30a284ba783", "canvaskit/chromium/canvaskit.wasm": "e269e717aad84898", "canvaskit/skwasm.js": "02e82120e4ebcc45", "canvaskit/skwasm.wasm": "eee8d9962314004a", "canvaskit/skwasm_heavy.js": "545e678be9cdb965", "canvaskit/skwasm_heavy.wasm": "7f038b46cf04e023", "canvaskit/webparagraph/canvaskit.js": "6a95972eb213d410", "canvaskit/webparagraph/canvaskit.wasm": "01f0337c620a2afe", "canvaskit/wimp.js": "7a8fd95fc849389c", "canvaskit/wimp.wasm": "ff8c68c4930436f8", "confidentialite.html": "b85949ff01a22599", "favicon.png": "d8890c29ebbe68c2", "flutter.js": "d2e7708f08b4a5b2", "flutter_bootstrap.js": "d4ed27449ed8a631", "icons/Icon-192.png": "c3de15d13309f9ac", "icons/Icon-512.png": "dcd5a5abd4c33de0", "icons/Icon-maskable-192.png": "fd74189e95d7a33a", "icons/Icon-maskable-512.png": "a091b53fba857037", "icons/apple-touch-icon.png": "ef5c798e15b2cb75", "index.html": "235fbd69e4b8c370", "main.dart.js": "866c262d24e154b5", "manifest.json": "c16cb53335dec7f3", "privacy.html": "e4eb8b654b07ec37"};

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
