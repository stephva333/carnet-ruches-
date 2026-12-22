/* Service worker du carnet de ruches : fonctionne hors-ligne.
   Changez VERSION à chaque mise à jour de index.html. */
const VERSION='carnet-v5';
const CORE=['./','./index.html','./manifest.webmanifest','./icons/icon-192.png','./icons/icon-512.png','./icons/apple-touch-icon.png','./icons/favicon-32.png'];
self.addEventListener('install',e=>{e.waitUntil(caches.open(VERSION).then(c=>c.addAll(CORE)).then(()=>self.skipWaiting()))});
self.addEventListener('activate',e=>{e.waitUntil(caches.keys().then(ks=>Promise.all(ks.filter(k=>k!==VERSION).map(k=>caches.delete(k)))).then(()=>self.clients.claim()))});
self.addEventListener('fetch',e=>{
  const r=e.request;if(r.method!=='GET')return;
  /* Synchronisation Supabase : toujours le réseau, jamais le cache */
  if(new URL(r.url).hostname.endsWith('.supabase.co'))return;
  /* Pages : réseau d'abord pour recevoir les mises à jour, cache si hors-ligne */
  if(r.mode==='navigate'){e.respondWith(fetch(r).then(res=>{const cp=res.clone();caches.open(VERSION).then(c=>c.put('./index.html',cp));return res}).catch(()=>caches.match('./index.html')));return}
  /* Reste (icônes, polices, bibliothèque Excel) : cache d'abord, mis à jour en arrière-plan */
  e.respondWith(caches.open(VERSION).then(c=>c.match(r).then(hit=>{const net=fetch(r).then(res=>{if(res&&(res.ok||res.type==='opaque'))c.put(r,res.clone());return res}).catch(()=>hit);return hit||net})));
});
