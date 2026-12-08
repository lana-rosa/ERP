// Service Worker de Lana Rosa OS — permite que la aplicación ABRA aunque no
// haya internet en ese momento (no descarga datos nuevos sin conexión, solo
// deja entrar a la pantalla y usar lo que ya estaba cargado en memoria).
const CACHE_NAME = 'lana-rosa-os-v149';
const ARCHIVOS_APP_SHELL = ['./', './index.html', './inactividad.js', './chart.umd.min.js', './manifest.json', './icon-192.png', './icon-512.png', './favicon-32.png', './icon-maskable-192.png', './icon-maskable-512.png', './apple-touch-icon.png'];

// Librerías y fuentes que la app carga desde internet (index.html, <head>). Sin
// guardarlas, recargar la página SIN internet dejaba la app sin arrancar
// (window.supabase no existía). Si cambias una versión en index.html, cámbiala aquí
// también y sube CACHE_NAME.
const LIBRERIAS_EXTERNAS = [
  'https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2',
  'https://cdn.jsdelivr.net/npm/xlsx@0.18.5/dist/xlsx.full.min.js',
  'https://cdn.jsdelivr.net/npm/jszip@3.10.1/dist/jszip.min.js',
  'https://cdn.jsdelivr.net/npm/jsbarcode@3.11.6/dist/JsBarcode.all.min.js',
  'https://cdnjs.cloudflare.com/ajax/libs/html2canvas/1.4.1/html2canvas.min.js',
  'https://cdnjs.cloudflare.com/ajax/libs/Chart.js/4.4.4/chart.umd.min.js',
  'https://fonts.googleapis.com/css2?family=Fredoka:wght@500;600;700&family=Poppins:wght@400;500;600;700&display=swap'
];
const HOSTS_ESTATICOS_EXTERNOS = ['cdn.jsdelivr.net', 'cdnjs.cloudflare.com', 'fonts.googleapis.com', 'fonts.gstatic.com'];

self.addEventListener('install', (event) => {
  event.waitUntil(
    caches.open(CACHE_NAME).then(async (cache) => {
      await cache.addAll(ARCHIVOS_APP_SHELL);
      // Una por una: si alguna librería no se puede bajar ahora, la instalación NO falla
      // (se guardará la próxima vez que se pida con internet).
      // Y con un máximo de 10 s cada una: si una CDN está lenta, la instalación no se queda esperando.
      const conTiempo = (promesa, ms) => Promise.race([promesa, new Promise((res) => setTimeout(res, ms))]);
      await Promise.all(LIBRERIAS_EXTERNAS.map((u) => conTiempo(cache.add(u).catch(() => {}), 10000)));
    })
  );
  self.skipWaiting();
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches.keys().then((nombres) =>
      Promise.all(nombres.filter((n) => n !== CACHE_NAME).map((n) => caches.delete(n)))
    )
  );
  self.clients.claim();
});

self.addEventListener('fetch', (event) => {
  const url = new URL(event.request.url);

  // Nunca cachear llamadas al Worker (API) ni a Supabase — esas SIEMPRE
  // deben ir a la red real, o fallar limpiamente si no hay internet.
  if (url.hostname.includes('workers.dev') || url.hostname.includes('supabase.co')) {
    return; // deja pasar la petición normal, sin intervenir
  }

  // Librerías y fuentes externas (solo lectura, no cambian): primero el caché,
  // y si no está, la red (y se guarda para la próxima vez).
  if (event.request.method === 'GET' && HOSTS_ESTATICOS_EXTERNOS.includes(url.hostname)) {
    event.respondWith(
      caches.match(event.request).then((guardada) => {
        if (guardada) return guardada;
        return fetch(event.request).then((respuesta) => {
          if (respuesta && (respuesta.ok || respuesta.type === 'opaque')) {
            const copia = respuesta.clone();
            caches.open(CACHE_NAME).then((cache) => cache.put(event.request, copia));
          }
          return respuesta;
        });
      })
    );
    return;
  }

  // Solo interceptar peticiones de navegación (abrir la página) y el propio
  // archivo index.html — "network first, cache como respaldo".
  if (event.request.mode === 'navigate' || url.pathname.endsWith('index.html') || url.pathname.endsWith('/')) {
    event.respondWith(
      fetch(event.request)
        .then((respuesta) => {
          const copia = respuesta.clone();
          caches.open(CACHE_NAME).then((cache) => cache.put(event.request, copia));
          return respuesta;
        })
        .catch(() => caches.match(event.request).then((r) => r || caches.match('./index.html')))
    );
  }
});
