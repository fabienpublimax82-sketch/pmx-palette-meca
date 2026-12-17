/* Cache hors ligne de la Palette méca. Changer VERSION a chaque nouvelle version de index.html. */
var VERSION = "pmx-palette-p2";
var FILES = ["./", "index.html", "manifest.json", "palette-192.png", "palette-512.png", "css/style.css?v=p2", "img/logo.png", "img/logo-blanc.png", "img/fond.jpg"];
self.addEventListener("install", function(e){
  e.waitUntil(caches.open(VERSION).then(function(c){ return c.addAll(FILES); }).then(function(){ return self.skipWaiting(); }));
});
self.addEventListener("activate", function(e){
  e.waitUntil(caches.keys().then(function(ks){ return Promise.all(ks.filter(function(k){ return k.indexOf("pmx-palette-") === 0 && k !== VERSION; }).map(function(k){ return caches.delete(k); })); }).then(function(){ return self.clients.claim(); }));
});
self.addEventListener("fetch", function(e){
  if (e.request.method !== "GET") return;
  if (new URL(e.request.url).origin !== self.location.origin) return;
  e.respondWith(fetch(e.request).then(function(r){
    var c = r.clone(); caches.open(VERSION).then(function(ca){ ca.put(e.request, c); }); return r;
  }).catch(function(){ return caches.match(e.request).then(function(m){ return m || caches.match("index.html"); }); }));
});
