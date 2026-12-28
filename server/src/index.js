export default {
  async fetch(req, env) {
    const url = new URL(req.url);
    if (req.method === "POST" && url.pathname === "/watch/sync") {
      if (req.headers.get("Authorization") !== `Bearer ${env.WATCH_TOKEN}`) {
        return new Response("unauthorized", { status: 401 });
      }
      return watchSync(await req.json(), env);
    }
    return new Response("not found", { status: 404 });
  },
};

// Body: { at, blocks: [{ id, cat, start, end }], running: { id, cat, start } | null }
// Duplicate block ids are ignored, so resends are safe.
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
  return Response.json({ ok: body.blocks.map((b) => b.id) });
}
