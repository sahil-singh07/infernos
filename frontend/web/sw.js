// Build workflow replaces the placeholders with a unique cache and local asset list.
const CACHE='infernos-v2-__BUILD_ID__';
const ASSETS=/*__ASSET_LIST__*/ ['/','/index.html','/manifest.json','/pwa.js'];
self.addEventListener('install',event=>event.waitUntil((async()=>{
 const cache=await caches.open(CACHE);
 // Fail installation rather than activate an incomplete offline shell.
 for(let i=0;i<ASSETS.length;i+=12)await cache.addAll(ASSETS.slice(i,i+12).map(url=>new Request(url,{cache:'reload'})));
 await self.skipWaiting();
})()));
self.addEventListener('activate',event=>event.waitUntil((async()=>{for(const name of await caches.keys()){if(name.startsWith('infernos-v2-')&&name!==CACHE)await caches.delete(name);}await self.clients.claim();})()));
self.addEventListener('fetch',event=>{
 const req=event.request,url=new URL(req.url);
 if(req.method!=='GET'||url.origin!==self.location.origin||url.pathname.startsWith('/api/')||url.pathname==='/sw.js')return;
 // Serve assets from the same build as the active shell, without a reload loop.
 if(req.mode==='navigate'){event.respondWith(caches.open(CACHE).then(async c=>await c.match('/index.html')||fetch(req)));return;}
 if(ASSETS.includes(url.pathname))event.respondWith(caches.open(CACHE).then(async c=>await c.match(url.pathname)||fetch(req)));
});
self.addEventListener('push',event=>event.waitUntil(self.registration.showNotification('Infernos MVP Arena',{body:event.data?event.data.text():'Leaderboard updated',icon:'/icons/Icon-192.png',badge:'/icons/Icon-192.png',tag:'infernos-update'})));
self.addEventListener('notificationclick',event=>{event.notification.close();event.waitUntil((async()=>{for(const c of await clients.matchAll({type:'window',includeUncontrolled:true})){if(new URL(c.url).origin===self.location.origin){await c.focus();return;}}await clients.openWindow('/');})());});
