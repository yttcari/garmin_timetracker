export default {
  async fetch(req, env) {
    const url = new URL(req.url);
    const auth = req.headers.get("Authorization");
    if (req.method === "POST" && url.pathname === "/watch/sync") {
      if (auth !== `Bearer ${env.WATCH_TOKEN}`) return new Response("unauthorized", { status: 401 });
      return watchSync(await req.json(), env);
    }
    if (url.pathname.startsWith("/api/")) {
      if (auth !== `Bearer ${env.PHONE_TOKEN}`) return new Response("unauthorized", { status: 401 });
      return phoneApi(req, url, env);
    }
    return new Response("not found", { status: 404 });
  },
};

// Body: { at, blocks: [{ id, cat, start, end }], running: { id, cat, start } | null }
// Duplicate block ids are ignored, so resends are safe. The reply carries the category list for the watch.
async function watchSync(body, env) {
  const now = Math.floor(Date.now() / 1000);
  const insert = env.DB.prepare(
    "INSERT OR IGNORE INTO blocks (id, category, start, end, updated) VALUES (?, ?, ?, ?, ?)"
  );
  const r = body.running;
  const stmts = body.blocks.map((b) => insert.bind(b.id, b.cat, b.start, b.end, now));
  stmts.push(
    env.DB.prepare(
      `INSERT INTO running (k, id, category, start, at) VALUES (1, ?, ?, ?, ?)
       ON CONFLICT (k) DO UPDATE SET id = excluded.id, category = excluded.category,
         start = excluded.start, at = excluded.at
       WHERE excluded.at >= running.at`
    ).bind(r ? r.id : null, r ? r.cat : null, r ? r.start : null, body.at)
  );
  await env.DB.batch(stmts);
  return Response.json({ ok: body.blocks.map((b) => b.id), cats: await categories(env) });
}

async function categories(env) {
  const { results } = await env.DB.prepare("SELECT name FROM categories ORDER BY position").all();
  return results.map((r) => r.name);
}

async function phoneApi(req, url, env) {
  const now = Math.floor(Date.now() / 1000);
  const id = url.pathname.match(/^\/api\/blocks\/([^/]+)$/)?.[1];

  if (req.method === "GET" && url.pathname === "/api/blocks") {
    const from = Number(url.searchParams.get("from"));
    const to = Number(url.searchParams.get("to"));
    const { results } = await env.DB.prepare(
      "SELECT id, category, start, end FROM blocks WHERE deleted = 0 AND start < ? AND end > ? ORDER BY start"
    ).bind(to, from).all();
    const running = await env.DB.prepare(
      "SELECT id, category, start FROM running WHERE k = 1 AND id IS NOT NULL"
    ).first();
    return Response.json({ blocks: results, running, categories: await categories(env), now });
  }
  if (req.method === "PUT" && url.pathname === "/api/categories") {
    const { names } = await req.json();
    const insert = env.DB.prepare("INSERT INTO categories (name, position) VALUES (?, ?)");
    await env.DB.batch([env.DB.prepare("DELETE FROM categories"), ...names.map((n, i) => insert.bind(n, i))]);
    return Response.json({ categories: names });
  }
  if (req.method === "POST" && url.pathname === "/api/blocks") {
    const b = await req.json();
    const newId = crypto.randomUUID();
    await env.DB.prepare("INSERT INTO blocks (id, category, start, end, updated) VALUES (?, ?, ?, ?, ?)")
      .bind(newId, b.category, b.start, b.end, now).run();
    return Response.json({ id: newId });
  }
  if (req.method === "PUT" && id) {
    const b = await req.json();
    await env.DB.prepare("UPDATE blocks SET category = ?, start = ?, end = ?, updated = ? WHERE id = ? AND deleted = 0")
      .bind(b.category, b.start, b.end, now, id).run();
    return Response.json({ id });
  }
  if (req.method === "DELETE" && id) {
    await env.DB.prepare("UPDATE blocks SET deleted = 1, updated = ? WHERE id = ?").bind(now, id).run();
    return Response.json({ id });
  }
  return new Response("not found", { status: 404 });
}
