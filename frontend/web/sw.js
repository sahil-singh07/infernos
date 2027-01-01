const CACHE = 'infernos-v2-navfix1-__BUILD_ID__';
const ASSETS = /*__ASSET_LIST__*/
[ '/', '/index.html', '/manifest.json', '/pwa.js' ];
const PATHS = [...new Set( ASSETS.map(path => path === '/index.html' ? '/' : path) )];
self.addEventListener(
  'install',
  event => {
    event.waitUntil(
      (
        async () => {
          const cache = await caches.open(CACHE);
          for (let i = 0; i < PATHS.length; i += 12) {
            await cache.addAll(
              PATHS.slice(i, i + 12).map( url => new Request(url, {cache: 'reload'}) )
            );
          }
          await self.skipWaiting();
        }
      )()
    );
  }
);
self.addEventListener(
  'activate',
  event => {
    event.waitUntil(
      (
        async () => {
          for (const name of await caches.keys()) {
            if (name.startsWith('infernos-v2-') && name !== CACHE) {
              await caches.delete(name);
            }
          }
          await self.clients.claim();
        }
      )()
    );
  }
);
async function navigation(request) {
  try {
    const cache = await caches.open(CACHE);
    const cached = await cache.match('/');
    if (cached && cached.ok && !cached.redirected) {
      return cached;
    }
  } catch (error) {
    console.warn('Infernos navigation cache:', error);
  } try {
    return await fetch(request);
  } catch (error) {
    return new Response(
      '<html><body style="background:#101318;color:white;font-family:system-ui;padding:24px">' + '<h1>Infernos is offline</h1>' + '<p>Connect to the internet and reopen the app.</p>' + '<button onclick="location.reload()">Retry</button>' + '</body></html>',
      {
        status: 503,
        headers: { 'Content-Type': 'text/html; charset=utf-8', 'Cache-Control': 'no-store' }
      }
    );
  }
}
self.addEventListener(
  'fetch',
  event => {
    const req = event.request;
    const url = new URL(req.url);
    if (
      req.method !== 'GET' || url.origin !== self.location.origin || url.pathname.startsWith(
        '/api/'
      ) || url.pathname === '/sw.js' || req.headers.has('range')
    ) return;
    if (req.mode === 'navigate') {
      event.respondWith(navigation(req));
      return;
    }
    if (PATHS.includes(url.pathname)) {
      event.respondWith(
        (
          async () => {
            try {
              const cache = await caches.open(CACHE);
              const cached = await cache.match(url.pathname);
              if (cached) return cached;
            } catch (error) {
              console.warn('Infernos asset cache:', error);
            }
            return fetch(req);
          }
        )()
      );
    }
  }
);
self.addEventListener(
  'push',
  event => {
    event.waitUntil(
      self.registration.showNotification(
        'Infernos MVP Arena',
        {
          body: event.data ? event.data.text() : 'Leaderboard updated',
          icon: '/icons/Icon-192.png',
          badge: '/icons/Icon-192.png',
          tag: 'infernos-update'
        }
      )
    );
  }
);
self.addEventListener(
  'notificationclick',
  event => {
    event.notification.close();
    event.waitUntil(
      (
        async () => {
          const windows = await clients.matchAll({ type: 'window', includeUncontrolled: true });
          for (const client of windows) {
            if (new URL(client.url).origin === self.location.origin) {
              await client.focus();
              return;
            }
          }
          await clients.openWindow('/');
        }
      )()
    );
  }
);
