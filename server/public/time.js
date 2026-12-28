// Day boundaries in a chosen IANA time zone. Times are UTC epoch seconds, days are "YYYY-MM-DD".
const formats = {};

function parts(t, tz) {
  formats[tz] ??= new Intl.DateTimeFormat("en-CA", {
    timeZone: tz, year: "numeric", month: "2-digit", day: "2-digit",
    hour: "2-digit", minute: "2-digit", second: "2-digit", hourCycle: "h23",
  });
  const p = {};
  for (const x of formats[tz].formatToParts(new Date(t * 1000))) p[x.type] = x.value;
  return p;
}

function offset(t, tz) {
  const p = parts(t, tz);
  return Date.UTC(p.year, p.month - 1, p.day, p.hour, p.minute, p.second) / 1000 - t;
}

export function epoch(day, hhmm, tz) {
  const [y, m, d] = day.split("-").map(Number);
  const [h, mi] = hhmm.split(":").map(Number);
  const guess = Date.UTC(y, m - 1, d, h, mi) / 1000;
  return guess - offset(guess - offset(guess, tz), tz);
}

export const dayStart = (day, tz) => epoch(day, "00:00", tz);

export function dayOf(t, tz) {
  const p = parts(t, tz);
  return `${p.year}-${p.month}-${p.day}`;
}

export function clock(t, tz) {
  const p = parts(t, tz);
  return `${p.hour}:${p.minute}`;
}

export function addDays(day, n) {
  const [y, m, d] = day.split("-").map(Number);
  return new Date(Date.UTC(y, m - 1, d + n)).toISOString().slice(0, 10);
}

export function weekStart(day) {
  const wd = new Date(day + "T00:00:00Z").getUTCDay();
  return addDays(day, -((wd + 6) % 7));
}

export function overlap(s, e, from, to) {
  return Math.max(0, Math.min(e, to) - Math.max(s, from));
}

export function hm(secs) {
  const m = Math.round(secs / 60);
  return `${Math.floor(m / 60)}h ${String(m % 60).padStart(2, "0")}m`;
}

export function hms(secs) {
  const s = Math.floor(secs);
  return `${Math.floor(s / 3600)}:${String(Math.floor(s / 60) % 60).padStart(2, "0")}:${String(s % 60).padStart(2, "0")}`;
}
