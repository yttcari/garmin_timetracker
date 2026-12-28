import { epoch, dayStart, dayOf, clock, addDays, weekStart, overlap, hm, hms } from "/time.js";

const FIXED = ["Work", "Study", "Meal", "Break"];
const app = document.querySelector("#app");
const sheet = document.querySelector("#sheet");
const now = () => Math.floor(Date.now() / 1000);
const tz = () => localStorage.tz || "Asia/Tokyo";
const esc = (s) => String(s).replace(/[&<>"']/g, (c) => `&#${c.charCodeAt(0)};`);
let day = dayOf(now(), tz());
let data = null;
let ticker;

navigator.serviceWorker?.register("/sw.js");

async function api(path, method = "GET", body) {
  const r = await fetch("/api" + path, {
    method,
    headers: { Authorization: `Bearer ${localStorage.token}`, "Content-Type": "application/json" },
    body: body && JSON.stringify(body),
  });
  if (!r.ok) throw Object.assign(new Error(`Server error ${r.status}`), { status: r.status });
  return r.json();
}

function failed(e) {
  if (e.status === 401) {
    delete localStorage.token;
    signIn("The server rejected the token. Sign in again.");
    return null;
  }
  return e.status ? e.message : "Offline: nothing was changed.";
}

async function load() {
  if (!localStorage.token) return signIn();
  const ws = weekStart(day);
  const from = dayStart(ws, tz());
  const to = dayStart(addDays(ws, 7), tz());
  const key = `week:${tz()}:${ws}`;
  try {
    data = { ...(await api(`/blocks?from=${from}&to=${to}`)), ws, from, to, loaded: now() };
    localStorage[key] = JSON.stringify(data);
  } catch (e) {
    if (failed(e) === null) return;
    data = localStorage[key]
      ? { categories: [], ...JSON.parse(localStorage[key]), offline: true }
      : { blocks: [], running: null, categories: [], ws, from, to, offline: true };
  }
  render();
}

function color(cat) {
  const extra = JSON.parse(localStorage.extra || "[]");
  if (!FIXED.includes(cat) && !extra.includes(cat)) {
    extra.push(cat);
    localStorage.extra = JSON.stringify(extra);
  }
  const i = [...FIXED, ...extra].indexOf(cat);
  return i < 8 ? `var(--s${i + 1})` : "var(--other)";
}

function order() {
  return [...FIXED, ...JSON.parse(localStorage.extra || "[]")];
}

function label(d) {
  const s = new Date(d + "T00:00:00Z").toLocaleDateString("en-GB", { weekday: "short", day: "numeric", month: "short", timeZone: "UTC" });
  return d === dayOf(now(), tz()) ? `Today · ${s}` : s;
}

function items() {
  const r = data.running;
  return [...data.blocks, ...(r ? [{ ...r, end: Math.max(now(), r.start), running: true }] : [])];
}

function sums(list, from, to) {
  const out = {};
  for (const b of list) {
    const s = overlap(b.start, b.end, from, to);
    if (s > 0) out[b.category] = (out[b.category] || 0) + s;
  }
  return out;
}

function render() {
  clearInterval(ticker);
  const all = items();
  all.forEach((b) => color(b.category));
  const from = dayStart(day, tz());
  const to = dayStart(addDays(day, 1), tz());
  const today = all.filter((b) => overlap(b.start, b.end, from, to) > 0);
  app.innerHTML = `
    ${data.offline ? `<p class="banner">${data.loaded ? `Offline · showing data from ${esc(dayOf(data.loaded, tz()))} ${clock(data.loaded, tz())}` : "Offline · no saved data for this week"}</p>` : ""}
    ${current()}
    <nav class="days">
      <button data-go="-1" aria-label="Previous day">‹</button>
      <button data-go="0" class="date">${label(day)}</button>
      <button data-go="1" aria-label="Next day">›</button>
    </nav>
    <section>
      <h2>Timeline</h2>
      ${timeline(today, from, to)}
      ${rows(today, from, to)}
      <button class="wide" data-add>Add block</button>
    </section>
    <section>
      <h2>Day totals</h2>
      ${totals(sums(all, from, to))}
    </section>
    <section>
      <h2>Week from ${label(data.ws).replace("Today · ", "")}</h2>
      ${chart(all)}
      ${totals(sums(all, data.from, data.to))}
    </section>
    <section>
      <h2>Watch categories</h2>
      ${categoryList()}
    </section>
    <section class="settings">
      <button class="wide" data-csv>Export CSV</button>
      <label>Time zone
        <select id="tz">${Intl.supportedValuesOf("timeZone").map((z) => `<option${z === tz() ? " selected" : ""}>${z}</option>`).join("")}</select>
      </label>
      <button class="wide quiet" data-signout>Sign out</button>
    </section>`;
  ticker = setInterval(tick, 1000);
}

function categoryList() {
  const cats = data.categories;
  return `<ul class="cats">${cats.map((c) => `<li>
      <span class="label"><span class="dot" style="background:${color(c)}"></span>${esc(c)}</span>
      ${cats.length > 1 ? `<button class="quiet" data-remove="${esc(c)}" aria-label="Remove ${esc(c)}">Remove</button>` : ""}
    </li>`).join("")}</ul>
    <form class="addcat">
      <input name="cat" placeholder="New category" required autocomplete="off">
      <button class="primary">Add</button>
    </form>
    <p class="error" id="cat-error"></p>
    <p class="muted">The watch gets this list the next time you open the app on it.</p>`;
}

async function saveCategories(names) {
  try {
    await api("/categories", "PUT", { names });
    load();
  } catch (e) {
    const m = failed(e);
    if (m !== null) app.querySelector("#cat-error").textContent = m;
  }
}

function current() {
  const r = data.running;
  if (!r) return `<section class="now"><p class="muted">Nothing running on the watch</p></section>`;
  return `<section class="now">
    <p class="cat"><span class="dot" style="background:${color(r.category)}"></span>${esc(r.category)}</p>
    <p class="elapsed">${hms(now() - r.start)}</p>
    <p class="muted">since ${clock(r.start, tz())}${dayOf(r.start, tz()) === dayOf(now(), tz()) ? "" : ` on ${esc(dayOf(r.start, tz()))}`}</p>
  </section>`;
}

function tick() {
  const el = app.querySelector(".elapsed");
  if (el) el.textContent = hms(now() - data.running.start);
}

function timeline(list, from, to) {
  const len = to - from;
  const segs = list.map((b) => {
    const s = Math.max(b.start, from);
    const e = Math.min(b.end, to);
    return `<span class="seg${b.running ? " running" : ""}" style="left:${((s - from) / len) * 100}%;width:${((e - s) / len) * 100}%;background:${color(b.category)}" title="${esc(b.category)}"></span>`;
  });
  return `<div class="strip">${segs.join("")}</div>
    <div class="hours"><span>0</span><span>6</span><span>12</span><span>18</span><span>24</span></div>`;
}

function rows(list, from, to) {
  if (!list.length) return `<p class="muted">No blocks on this day</p>`;
  return `<ul class="rows">${list.map((b) => {
    const when = `${b.start < from ? "‹ " : ""}${clock(b.start, tz())}–${b.running ? "now" : clock(b.end, tz())}${b.end > to ? " ›" : ""}`;
    const inner = `<span class="dot" style="background:${color(b.category)}"></span>
      <span class="name">${esc(b.category)}</span>
      <span class="when">${when}</span>
      <span class="dur">${hm(b.end - b.start)}</span>`;
    return b.running
      ? `<li><div class="row">${inner}</div></li>`
      : `<li><button class="row" data-edit="${esc(b.id)}">${inner}</button></li>`;
  }).join("")}</ul>`;
}

function totals(sum) {
  const cats = Object.keys(sum).sort((a, b) => sum[b] - sum[a]);
  if (!cats.length) return `<p class="muted">No time recorded</p>`;
  const total = cats.reduce((n, c) => n + sum[c], 0);
  return `<table class="totals">
    ${cats.map((c) => `<tr><td><span class="label"><span class="dot" style="background:${color(c)}"></span>${esc(c)}</span></td><td>${hm(sum[c])}</td></tr>`).join("")}
    <tr class="sum"><td>Total</td><td>${hm(total)}</td></tr>
  </table>`;
}

function chart(all) {
  const W = 340, H = 190, L = 34, B = 24, T = 8;
  const days = [...Array(7)].map((_, i) => addDays(data.ws, i));
  const per = days.map((d) => sums(all, dayStart(d, tz()), dayStart(addDays(d, 1), tz())));
  const maxH = Math.max(1, ...per.map((s) => Object.values(s).reduce((a, b) => a + b, 0) / 3600));
  const step = maxH <= 4 ? 1 : maxH <= 8 ? 2 : maxH <= 16 ? 4 : 6;
  const top = Math.ceil(maxH / step) * step;
  const y = (h) => H - B - (h / top) * (H - B - T);
  const col = (W - L) / 7;
  const bw = Math.min(28, col * 0.6);
  let svg = "";
  for (let h = 0; h <= top; h += step) {
    svg += `<line x1="${L}" x2="${W}" y1="${y(h)}" y2="${y(h)}" class="grid"/><text x="${L - 6}" y="${y(h) + 4}" class="axis" text-anchor="end">${h}h</text>`;
  }
  days.forEach((d, i) => {
    const x = L + col * i + (col - bw) / 2;
    const cats = order().filter((c) => per[i][c]);
    let acc = 0;
    let bars = "";
    cats.forEach((c, j) => {
      const h0 = acc / 3600;
      acc += per[i][c];
      const y0 = y(h0);
      const y1 = y(acc / 3600) + (j < cats.length - 1 ? 2 : 0);
      if (y0 - y1 <= 0) return;
      const r = j === cats.length - 1 ? Math.min(4, y0 - y1) : 0;
      bars += `<path fill="${color(c)}" d="M${x},${y0} V${y1 + r} Q${x},${y1} ${x + r},${y1} H${x + bw - r} Q${x + bw},${y1} ${x + bw},${y1 + r} V${y0} Z"/>`;
    });
    const total = Object.values(per[i]).reduce((a, b) => a + b, 0);
    const name = new Date(d + "T00:00:00Z").toLocaleDateString("en-GB", { weekday: "short", timeZone: "UTC" });
    svg += `<g data-day="${d}" class="${d === day ? "sel" : ""}">
      <title>${name}: ${hm(total)}</title>
      <rect x="${L + col * i}" y="0" width="${col}" height="${H}" class="hit"/>
      ${bars}
      <text x="${x + bw / 2}" y="${H - 6}" class="axis day" text-anchor="middle">${name}</text>
    </g>`;
  });
  return `<svg class="chart" viewBox="0 0 ${W} ${H}" role="img" aria-label="Hours per day this week, by category">${svg}</svg>`;
}

function local(t) {
  return `${dayOf(t, tz())}T${clock(t, tz())}`;
}

function edit(block) {
  const t = now();
  const b = block || (day === dayOf(t, tz())
    ? { category: data.running?.category || "Work", start: t - 3600, end: t }
    : { category: "Work", start: epoch(day, "12:00", tz()), end: epoch(day, "13:00", tz()) });
  sheet.innerHTML = `<form>
    <h2 tabindex="-1" autofocus>${block ? "Edit block" : "Add block"}</h2>
    <label>Category <input name="category" list="cats" required autocomplete="off" value="${esc(b.category)}"></label>
    <datalist id="cats">${[...new Set([...data.categories, ...order()])].map((c) => `<option value="${esc(c)}">`).join("")}</datalist>
    <label>Start <input name="start" type="datetime-local" required value="${local(b.start)}"></label>
    <label>End <input name="end" type="datetime-local" required value="${local(b.end)}"></label>
    <p class="muted">Times in ${esc(tz())}</p>
    <p class="error"></p>
    <div class="actions">
      ${block ? `<button type="button" class="danger" data-del>Delete</button>` : ""}
      <button type="button" data-cancel>Cancel</button>
      <button class="primary">Save</button>
    </div>
  </form>`;
  const form = sheet.querySelector("form");
  const error = (m) => (form.querySelector(".error").textContent = m);
  // datetime-local has no seconds; keep the original value when a field wasn't touched.
  const read = (name, orig) => (form[name].value === local(orig) ? orig : epoch(form[name].value.slice(0, 10), form[name].value.slice(11, 16), tz()));
  form.querySelector("[data-cancel]").onclick = () => sheet.close();
  form.querySelector("[data-del]")?.addEventListener("click", async () => {
    if (!confirm("Delete this block?")) return;
    try {
      await api(`/blocks/${encodeURIComponent(block.id)}`, "DELETE");
      sheet.close();
      load();
    } catch (e) {
      const m = failed(e);
      if (m === null) sheet.close(); else error(m);
    }
  });
  form.onsubmit = async (e) => {
    e.preventDefault();
    const body = { category: form.category.value.trim(), start: read("start", b.start), end: read("end", b.end) };
    if (body.end <= body.start) return error("End must be after start.");
    try {
      if (block) await api(`/blocks/${encodeURIComponent(block.id)}`, "PUT", body);
      else await api("/blocks", "POST", body);
      sheet.close();
      load();
    } catch (e) {
      const m = failed(e);
      if (m === null) sheet.close(); else error(m);
    }
  };
  sheet.showModal();
}

async function exportCsv() {
  const z = tz();
  // A leading ' stops spreadsheet apps from running a category name like "=..." as a formula.
  const cell = (v) => {
    const s = /^[=+\-@\t\r]/.test(v) ? `'${v}` : String(v);
    return /[",\n]/.test(s) ? `"${s.replace(/"/g, '""')}"` : s;
  };
  try {
    const r = await api(`/blocks?from=0&to=${now() + 86400}`);
    const lines = [["category", "start", "end", "minutes", "timezone", "id"]].concat(
      r.blocks.map((b) => [b.category, `${dayOf(b.start, z)} ${clock(b.start, z)}`, `${dayOf(b.end, z)} ${clock(b.end, z)}`, ((b.end - b.start) / 60).toFixed(1), z, b.id])
    );
    const file = new File([lines.map((l) => l.map(cell).join(",")).join("\n") + "\n"], `timetracker-${dayOf(now(), z)}.csv`, { type: "text/csv" });
    if (navigator.canShare?.({ files: [file] })) {
      await navigator.share({ files: [file] });
    } else {
      const a = document.createElement("a");
      a.href = URL.createObjectURL(file);
      a.download = file.name;
      a.click();
    }
  } catch (e) {
    if (e.name === "AbortError") return;
    const m = failed(e);
    if (m !== null) alert(m);
  }
}

function signIn(message = "") {
  clearInterval(ticker);
  app.innerHTML = `<form class="signin">
    <h1>Time Tracker</h1>
    <label>Phone token <input name="token" type="password" autocomplete="current-password" required></label>
    <p class="error">${esc(message)}</p>
    <button class="primary wide">Sign in</button>
  </form>`;
  const form = app.querySelector("form");
  form.onsubmit = async (e) => {
    e.preventDefault();
    localStorage.token = form.token.value.trim();
    try {
      await api("/blocks?from=0&to=0");
      load();
    } catch (err) {
      delete localStorage.token;
      signIn(err.status === 401 ? "Wrong token." : "Can't reach the server.");
    }
  };
}

app.addEventListener("click", (e) => {
  const el = e.target.closest("[data-go],[data-edit],[data-add],[data-csv],[data-signout],[data-day],[data-remove]");
  if (!el) return;
  if (el.dataset.go !== undefined || el.dataset.day) {
    day = el.dataset.day || (el.dataset.go === "0" ? dayOf(now(), tz()) : addDays(day, Number(el.dataset.go)));
    return weekStart(day) === data.ws ? render() : load();
  }
  if (el.dataset.edit) return edit(data.blocks.find((b) => b.id === el.dataset.edit));
  if (el.dataset.add !== undefined) return edit(null);
  if (el.dataset.csv !== undefined) return exportCsv();
  if (el.dataset.remove) return saveCategories(data.categories.filter((c) => c !== el.dataset.remove));
  delete localStorage.token;
  signIn();
});

app.addEventListener("submit", (e) => {
  if (!e.target.matches(".addcat")) return;
  e.preventDefault();
  const name = e.target.cat.value.trim();
  if (name && !data.categories.includes(name)) saveCategories([...data.categories, name]);
});

app.addEventListener("change", (e) => {
  if (e.target.id !== "tz") return;
  localStorage.tz = e.target.value;
  day = dayOf(now(), tz());
  load();
});

document.addEventListener("visibilitychange", () => {
  if (document.visibilityState === "visible") load();
});

load();
