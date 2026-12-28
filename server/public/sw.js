// App shell only, network first. API calls are not touched; the page keeps its own copy of the last data.
const SHELL = ["/", "/app.js", "/time.js", "/style.css", "/manifest.webmanifest", "/icon-180.png"];

self.addEventListener("install", (e) => {
  e.waitUntil(caches.open("shell").then((c) => c.addAll(SHELL)));
  self.skipWaiting();
});

self.addEventListener("activate", (e) => e.waitUntil(self.clients.claim()));

self.addEventListener("fetch", (e) => {
  const url = new URL(e.request.url);
  if (e.request.method !== "GET" || url.pathname.startsWith("/api/")) return;
  e.respondWith(
    fetch(e.request)
      .then((r) => {
        const copy = r.clone();
        caches.open("shell").then((c) => c.put(e.request, copy));
        return r;
      })
      .catch(() => caches.match(e.request, { ignoreSearch: true }))
  );
});
