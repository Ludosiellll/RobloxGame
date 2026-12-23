// Собрано из src/server/index.ts командой npm run build. Не править вручную.

// src/core/dates.ts
var MONTHS = ["\u044F\u043D\u0432\u0430\u0440\u044F", "\u0444\u0435\u0432\u0440\u0430\u043B\u044F", "\u043C\u0430\u0440\u0442\u0430", "\u0430\u043F\u0440\u0435\u043B\u044F", "\u043C\u0430\u044F", "\u0438\u044E\u043D\u044F", "\u0438\u044E\u043B\u044F", "\u0430\u0432\u0433\u0443\u0441\u0442\u0430", "\u0441\u0435\u043D\u0442\u044F\u0431\u0440\u044F", "\u043E\u043A\u0442\u044F\u0431\u0440\u044F", "\u043D\u043E\u044F\u0431\u0440\u044F", "\u0434\u0435\u043A\u0430\u0431\u0440\u044F"];
var DAYS = ["\u0432\u043E\u0441\u043A\u0440\u0435\u0441\u0435\u043D\u044C\u0435", "\u043F\u043E\u043D\u0435\u0434\u0435\u043B\u044C\u043D\u0438\u043A", "\u0432\u0442\u043E\u0440\u043D\u0438\u043A", "\u0441\u0440\u0435\u0434\u0430", "\u0447\u0435\u0442\u0432\u0435\u0440\u0433", "\u043F\u044F\u0442\u043D\u0438\u0446\u0430", "\u0441\u0443\u0431\u0431\u043E\u0442\u0430"];
var iso = (y, m, d) => `${y}-${String(m).padStart(2, "0")}-${String(d).padStart(2, "0")}`;
var utc = (date) => /* @__PURE__ */ new Date(date + "T00:00:00Z");
var valid = (y, m, d) => {
  const t = new Date(Date.UTC(y, m - 1, d));
  return t.getUTCFullYear() === y && t.getUTCMonth() === m - 1 && t.getUTCDate() === d;
};
var validIso = (date) => /^\d{4}-\d\d-\d\d$/.test(date) && valid(Number(date.slice(0, 4)), Number(date.slice(5, 7)), Number(date.slice(8, 10)));
var weekday = (date) => utc(date).getUTCDay();
var addDays = (date, n) => new Date(utc(date).getTime() + n * 864e5).toISOString().slice(0, 10);
var mondayOf = (date) => addDays(date, -((weekday(date) + 6) % 7));
function minskNow(now = /* @__PURE__ */ new Date()) {
  const t = new Date(now.getTime() + 3 * 36e5);
  return { date: t.toISOString().slice(0, 10), minutes: t.getUTCHours() * 60 + t.getUTCMinutes() };
}
function parseRuDate(text, today) {
  const low = text.toLowerCase();
  const week = /верхн/.test(low) ? "upper" : /нижн/.test(low) ? "lower" : null;
  const num = /(\d{1,2})\.(\d{1,2})\.(20\d{2})/.exec(low);
  if (num && valid(Number(num[3]), Number(num[2]), Number(num[1]))) return { date: iso(Number(num[3]), Number(num[2]), Number(num[1])), week };
  const m = new RegExp(`(\\d{1,2})(?:-?(?:\u0435|\u0433\u043E|\u043E\u0435))?\\s*(${MONTHS.join("|")})`).exec(low);
  if (!m) return { date: null, week };
  const month = MONTHS.indexOf(m[2]) + 1;
  const day = Number(m[1]);
  const ym = /(20\d{2})/.exec(low.slice(m.index));
  let year = ym ? Number(ym[1]) : Number((today ?? minskNow().date).slice(0, 4));
  if (!ym && today) {
    const best = [year - 1, year, year + 1].map((y) => iso(y, month, day)).sort((a, b) => Math.abs(utc(a).getTime() - utc(today).getTime()) - Math.abs(utc(b).getTime() - utc(today).getTime()))[0];
    year = Number(best.slice(0, 4));
  }
  return { date: valid(year, month, day) ? iso(year, month, day) : null, week };
}
var namedDay = (text) => {
  const low = text.toLowerCase();
  return DAYS.findIndex((d) => low.includes(d.slice(0, -1)));
};
function titleDate(text, today) {
  const { date } = parseRuDate(text, today);
  if (!date) return null;
  const named = namedDay(text);
  if (date < today && named >= 0) {
    const next = `${Number(date.slice(0, 4)) + 1}${date.slice(4)}`;
    if (validIso(next) && next >= today && next <= addDays(today, 14) && weekday(next) === named) return next;
  }
  if (weekday(date) === 0 && named !== 0) {
    for (let k = 1; k <= 3; k++) if (weekday(addDays(date, k)) === named) return addDays(date, k);
    return null;
  }
  return date;
}
function pickDate(docTitle, siteTitle, today) {
  const a = titleDate(docTitle, today);
  const b = titleDate(siteTitle, today);
  if (!a || !b || a === b) return a ?? b;
  const score = (text, d) => {
    const ahead = (utc(d).getTime() - utc(today).getTime()) / 864e5;
    return (ahead >= 1 && ahead <= 7 ? 4 : ahead === 0 ? 2 : ahead > 7 ? 1 : 0) + (namedDay(text) === weekday(d) ? 1 : 0);
  };
  return score(siteTitle, b) > score(docTitle, a) ? b : a;
}
function pickWeek(docTitle, siteTitle, date, today, anchor) {
  const read = (t) => ({ date: titleDate(t, today), week: parseRuDate(t, today).week });
  const [doc, site] = [read(docTitle), read(siteTitle)];
  if (!date) return doc.week ?? site.week;
  const own = (x2) => x2.date === null || x2.date === date ? x2.week : null;
  const [a, b] = [own(doc), own(site)];
  const turn = weekOf(date, anchor);
  if (a && b && a !== b) return turn ?? a;
  if (a || b) return a ?? b;
  const stale = [doc, site].find((x2) => x2.date && x2.week);
  return turn ?? (stale ? weekOf(date, { date: stale.date, week: stale.week }) : null);
}
function weekOf(date, anchor) {
  if (!anchor) return null;
  const diff = Math.round((utc(mondayOf(date)).getTime() - utc(mondayOf(anchor.date)).getTime()) / (7 * 864e5));
  return Math.abs(diff) % 2 === 0 ? anchor.week : anchor.week === "upper" ? "lower" : "upper";
}
var dayName = (date) => DAYS[weekday(date)];
var dayMonth = (date) => `${Number(date.slice(8, 10))} ${MONTHS[Number(date.slice(5, 7)) - 1]}`;
var weekName = (w) => w === "upper" ? "\u0432\u0435\u0440\u0445\u043D\u044F\u044F \u043D\u0435\u0434\u0435\u043B\u044F" : w === "lower" ? "\u043D\u0438\u0436\u043D\u044F\u044F \u043D\u0435\u0434\u0435\u043B\u044F" : "";
var cap = (s) => s.charAt(0).toUpperCase() + s.slice(1);
var toMin = (hm) => {
  const [h, m] = hm.split(":").map(Number);
  return h * 60 + m;
};
var fromMin = (min) => `${Math.floor(min / 60)}:${String(min % 60).padStart(2, "0")}`;

// src/core/text.ts
var LATIN = { a: "\u0430", c: "\u0441", e: "\u0435", o: "\u043E", p: "\u0440", x: "\u0445", y: "\u0443", A: "\u0410", B: "\u0412", C: "\u0421", E: "\u0415", H: "\u041D", K: "\u041A", M: "\u041C", O: "\u041E", P: "\u0420", T: "\u0422", X: "\u0425", Y: "\u0423" };
function fixLatin(s) {
  return /[а-яё]/i.test(s) ? s.replace(/[aceopxyABCEHKMOPTX]/g, (ch) => LATIN[ch]) : s;
}
var squash = (s) => fixLatin(s.replace(/\s+/g, " ").replace(/([а-яёa-z])- (?=[а-яё])/g, "$1").trim());
var groupKey = (s) => s.replace(/\s+/g, "").replace(/[–—−‑]/g, "-").toUpperCase().replace(/[ACEOPXYBHKMT]/g, (ch) => LATIN[ch] ?? ch);
var groupName = (s) => {
  const m = /^([А-ЯЁ]+)(.*)$/.exec(groupKey(s));
  return m && /\d/.test(m[2]) ? m[1] + m[2].toLowerCase() : squash(s);
};
var looseKey = (s) => groupKey(s).replace(/[^А-ЯЁ0-9/]/g, "").replace(/О(?=\d)/g, "0");
function findGroup(name, groups) {
  if (groups.some((g) => groupMatches(name, g))) return name;
  const k = looseKey(name);
  if (!k) return null;
  const same = groups.filter((g) => looseKey(g) === k);
  if (same.length === 1) return same[0];
  const parent = groups.find((g) => looseKey(g.split("/")[0]) === k);
  return parent ? parent.split("/")[0] : null;
}
function typos(a, b) {
  const d = Array.from({ length: a.length + 1 }, (_, i2) => [i2, ...Array(b.length).fill(0)]);
  for (let j = 1; j <= b.length; j++) d[0][j] = j;
  for (let i2 = 1; i2 <= a.length; i2++) {
    for (let j = 1; j <= b.length; j++) {
      d[i2][j] = Math.min(d[i2 - 1][j] + 1, d[i2][j - 1] + 1, d[i2 - 1][j - 1] + (a[i2 - 1] === b[j - 1] ? 0 : 1));
      if (i2 > 1 && j > 1 && a[i2 - 1] === b[j - 2] && a[i2 - 2] === b[j - 1]) d[i2][j] = Math.min(d[i2][j], d[i2 - 2][j - 2] + 1);
    }
  }
  return d[a.length][b.length];
}
function mayConcern(line, group, groups) {
  const names = line.split(" \xB7 ")[0].split(/[,;]|\sи\s/).map((x2) => x2.trim()).filter(Boolean);
  return names.some((n) => {
    const known = findGroup(n, groups);
    if (known) return groupMatches(known, group);
    const near = groups.filter((g) => typos(looseKey(n), looseKey(g)) <= 2);
    return !near.length || near.includes(group);
  });
}
var groupMatches = (subGroup, group) => {
  if (subGroup === "*") return true;
  const a = groupKey(subGroup);
  const b = groupKey(group);
  return a === b || b.startsWith(a + "/");
};
var isNone = (s) => /^[-–—−‑\s/]*$/.test(s);
var dropNoneParts = (s) => s.includes("/") && s.split("/").some(isNone) ? s.split("/").filter((p) => !isNone(p)).join("/") : s;
var oneSubgroup = (s) => {
  const parts = s.split("/");
  const own = parts.filter((p) => !isNone(p));
  return parts.length === 2 && own.length === 1 ? `${own[0].trim()} (\u043E\u0434\u043D\u0430 \u043F\u043E\u0434\u0433\u0440\u0443\u043F\u043F\u0430)` : dropNoneParts(s);
};
var plural = (n, one, few, many) => {
  const a = n % 10;
  const b = n % 100;
  return a === 1 && b !== 11 ? one : a >= 2 && a <= 4 && (b < 12 || b > 14) ? few : many;
};
var pairsWord = (n) => `${n} ${plural(n, "\u043F\u0430\u0440\u0430", "\u043F\u0430\u0440\u044B", "\u043F\u0430\u0440")}`;
var calm = (s) => {
  const t = s.replace(/[А-ЯЁ]{5,}/g, (w) => w.toLowerCase());
  return t === s ? s : t.charAt(0).toUpperCase() + t.slice(1);
};
var sentence = (s) => s.length > 8 && s === s.toUpperCase() && /[А-ЯЁ]{4}/.test(s) ? s.charAt(0) + s.slice(1).toLowerCase() : s;

// src/core/bind.ts
var courseOf = (s) => {
  const m = /^(\d)\s*[-–—−]?\s*(?:й\s*)?курс$/i.exec(s.trim());
  return m ? Number(m[1]) : null;
};
function bindGroups(doc, tt) {
  const resolve = (name) => {
    if (name === "*") return tt.groups;
    const course = courseOf(name);
    if (course !== null) return tt.groups.filter((g) => tt.courses?.[g] === course);
    const found = findGroup(name, tt.groups);
    return found ? [found] : [];
  };
  const rows = [];
  const notes = [];
  const unparsed = [...doc.unparsed];
  for (const r of doc.rows) {
    const groups = resolve(r.group);
    for (const g of groups) rows.push({ ...r, group: g });
    if (!groups.length) unparsed.push([r.group, r.pairRaw, r.room, r.subject, r.teacher].filter(Boolean).join(" \xB7 "));
  }
  for (const n of doc.notes) {
    const groups = [];
    for (const name of n.groups) {
      const found = name === "*" ? ["*"] : resolve(name);
      groups.push(...found);
      if (!found.length) unparsed.push(`${name} \xB7 ${n.text}`);
    }
    if (groups.length) notes.push({ ...n, groups });
  }
  return { ...doc, rows, notes, unparsed };
}

// src/core/holidays.ts
var FIXED = {
  "01-01": "\u041D\u043E\u0432\u044B\u0439 \u0433\u043E\u0434",
  "01-02": "\u041D\u043E\u0432\u044B\u0439 \u0433\u043E\u0434",
  "01-07": "\u0420\u043E\u0436\u0434\u0435\u0441\u0442\u0432\u043E (\u043F\u0440\u0430\u0432\u043E\u0441\u043B\u0430\u0432\u043D\u043E\u0435)",
  "03-08": "\u0414\u0435\u043D\u044C \u0436\u0435\u043D\u0449\u0438\u043D",
  "05-01": "\u041F\u0440\u0430\u0437\u0434\u043D\u0438\u043A \u0442\u0440\u0443\u0434\u0430",
  "05-09": "\u0414\u0435\u043D\u044C \u041F\u043E\u0431\u0435\u0434\u044B",
  "07-03": "\u0414\u0435\u043D\u044C \u041D\u0435\u0437\u0430\u0432\u0438\u0441\u0438\u043C\u043E\u0441\u0442\u0438",
  "11-07": "\u0414\u0435\u043D\u044C \u041E\u043A\u0442\u044F\u0431\u0440\u044C\u0441\u043A\u043E\u0439 \u0440\u0435\u0432\u043E\u043B\u044E\u0446\u0438\u0438",
  "12-25": "\u0420\u043E\u0436\u0434\u0435\u0441\u0442\u0432\u043E (\u043A\u0430\u0442\u043E\u043B\u0438\u0447\u0435\u0441\u043A\u043E\u0435)"
};
var MOVED = { "2027-05-10": "\u0420\u0430\u0431\u043E\u0447\u0438\u0439 \u0434\u0435\u043D\u044C \u043F\u0435\u0440\u0435\u043D\u0435\u0441\u0451\u043D \u043D\u0430 \u0441\u0443\u0431\u0431\u043E\u0442\u0443, 8 \u043C\u0430\u044F" };
function easter(year) {
  const d = (19 * (year % 19) + 15) % 30;
  const e = (2 * (year % 4) + 4 * (year % 7) - d + 34) % 7;
  const n = d + e + 114;
  return addDays(iso(year, Math.floor(n / 31), n % 31 + 1), 13);
}
function dayOff(date) {
  const holiday = MOVED[date] ?? FIXED[date.slice(5)] ?? (date === addDays(easter(Number(date.slice(0, 4))), 9) ? "\u0420\u0430\u0434\u0443\u043D\u0438\u0446\u0430" : "");
  return holiday || (weekday(date) === 0 ? "\u0412\u043E\u0441\u043A\u0440\u0435\u0441\u0435\u043D\u044C\u0435" : "");
}
function nextStudyDay(date) {
  let d = date;
  for (let i2 = 0; i2 < 14 && dayOff(d); i2++) d = addDays(d, 1);
  return d;
}

// src/core/day.ts
var KIND = { \u043B\u0440: "\u043B\u0430\u0431\u043E\u0440\u0430\u0442\u043E\u0440\u043D\u0430\u044F", \u043A\u043F: "\u043A\u0443\u0440\u0441\u043E\u0432\u043E\u0439 \u043F\u0440\u043E\u0435\u043A\u0442", \u043F\u0437: "\u043F\u0440\u0430\u043A\u0442\u0438\u0447\u0435\u0441\u043A\u043E\u0435 \u0437\u0430\u043D\u044F\u0442\u0438\u0435" };
var join = (xs) => xs.join(", ");
function dayView(tt, group, date, week, doc) {
  const wd = weekday(date);
  const idx = wd - 1;
  const out = { group, date, week, pairs: [], notes: [], subs: doc ? "none" : "pending", changed: 0, warn: !!doc?.unparsed?.some((line) => mayConcern(line, group, tt.groups)), off: doc ? "" : dayOff(date) };
  const rows = doc ? doc.rows.filter((r) => groupMatches(r.group, group)) : [];
  if (doc) out.notes = doc.notes.filter((n) => n.groups.some((g) => groupMatches(g, group))).map((n) => n.text);
  if (rows.length || out.notes.length) out.subs = "yes";
  if (out.off || idx < 0 || idx > 5) return out;
  const base = out.notes.length ? [] : tt.days[group]?.[idx] ?? [];
  const bells = tt.bells[idx] ?? [];
  const numbers = [.../* @__PURE__ */ new Set([...base.map((p) => p.n), ...rows.map((r) => r.n)])].sort((a, b) => a - b);
  for (const n of numbers) {
    const bell = bells.find((b) => b.n === n);
    const start = bell?.start ?? "";
    const end = bell?.end ?? "";
    const halves = start ? [[start, fromMin(toMin(start) + 45)], [fromMin(toMin(end) - 45), end]] : [["", ""], ["", ""]];
    const lessons = (base.find((p) => p.n === n)?.lessons ?? []).filter((l) => l.week === "both" || week === null || l.week === week);
    const plain = (l, s, e) => ({ subject: l.subject, teachers: join(l.teachers), rooms: join(l.rooms), start: s, end: e, mark: "", was: "", kind: "", week: week === null && l.week !== "both" ? l.week : "" });
    const fromSub = (r, s, e) => {
      const had = lessons.filter((l) => r.half === 0 || l.part === "full" || l.part === (r.half === 1 ? "first" : "second"));
      const planned = [...new Set(had.map((l) => l.subject))].join(" \u0438 ");
      return {
        subject: r.subject || "\u041F\u0430\u0440\u044B \u043D\u0435\u0442",
        teachers: r.teacher,
        rooms: r.room,
        start: s,
        end: e,
        // «кого заменяет» пусто, но по расписанию пара была — это всё равно замена
        mark: !r.subject ? "cancelled" : r.oldSubject || had.length ? "sub" : "added",
        was: [r.oldSubject || (r.subject ? "" : planned), r.oldTeacher].filter(Boolean).join(", "),
        kind: KIND[r.kind] ?? r.kind,
        week: ""
      };
    };
    const mine = rows.filter((r) => r.n === n);
    const whole = mine.filter((r) => r.half === 0);
    const items = [];
    const halved = mine.some((r) => r.half !== 0);
    if (whole.length && !halved) for (const r of whole) items.push(fromSub(r, start, end));
    else if (whole.length) {
      for (const h of [1, 2]) {
        const own = mine.filter((r) => r.half === h);
        for (const r of own.length ? own : whole) items.push(fromSub(r, ...halves[h - 1]));
      }
    } else {
      for (const h of [1, 2]) {
        const [s, e] = halves[h - 1];
        const subs = mine.filter((r) => r.half === h);
        if (subs.length) for (const r of subs) items.push(fromSub(r, s, e));
        else if (mine.length) {
          for (const l of lessons) if (l.part === "full" || l.part === (h === 1 ? "first" : "second")) items.push(plain(l, s, e));
        }
      }
      if (!mine.length) for (const l of lessons) items.push(l.part === "full" ? plain(l, start, end) : plain(l, ...halves[l.part === "first" ? 0 : 1]));
    }
    if (items.length) out.pairs.push({ n, start, end, items });
  }
  out.changed = out.pairs.reduce((a, p) => a + (p.items.some((i2) => i2.mark) ? 1 : 0), 0);
  return out;
}

// node_modules/fflate/esm/browser.js
var u8 = Uint8Array;
var u16 = Uint16Array;
var i32 = Int32Array;
var fleb = new u8([
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  1,
  1,
  1,
  1,
  2,
  2,
  2,
  2,
  3,
  3,
  3,
  3,
  4,
  4,
  4,
  4,
  5,
  5,
  5,
  5,
  0,
  /* unused */
  0,
  0,
  /* impossible */
  0
]);
var fdeb = new u8([
  0,
  0,
  0,
  0,
  1,
  1,
  2,
  2,
  3,
  3,
  4,
  4,
  5,
  5,
  6,
  6,
  7,
  7,
  8,
  8,
  9,
  9,
  10,
  10,
  11,
  11,
  12,
  12,
  13,
  13,
  /* unused */
  0,
  0
]);
var clim = new u8([16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15]);
var freb = function(eb, start) {
  var b = new u16(31);
  for (var i2 = 0; i2 < 31; ++i2) {
    b[i2] = start += 1 << eb[i2 - 1];
  }
  var r = new i32(b[30]);
  for (var i2 = 1; i2 < 30; ++i2) {
    for (var j = b[i2]; j < b[i2 + 1]; ++j) {
      r[j] = j - b[i2] << 5 | i2;
    }
  }
  return { b, r };
};
var _a = freb(fleb, 2);
var fl = _a.b;
var revfl = _a.r;
fl[28] = 258, revfl[258] = 28;
var _b = freb(fdeb, 0);
var fd = _b.b;
var revfd = _b.r;
var rev = new u16(32768);
for (i = 0; i < 32768; ++i) {
  x = (i & 43690) >> 1 | (i & 21845) << 1;
  x = (x & 52428) >> 2 | (x & 13107) << 2;
  x = (x & 61680) >> 4 | (x & 3855) << 4;
  rev[i] = ((x & 65280) >> 8 | (x & 255) << 8) >> 1;
}
var x;
var i;
var hMap = (function(cd, mb, r) {
  var s = cd.length;
  var i2 = 0;
  var l = new u16(mb);
  for (; i2 < s; ++i2) {
    if (cd[i2])
      ++l[cd[i2] - 1];
  }
  var le = new u16(mb);
  for (i2 = 1; i2 < mb; ++i2) {
    le[i2] = le[i2 - 1] + l[i2 - 1] << 1;
  }
  var co;
  if (r) {
    co = new u16(1 << mb);
    var rvb = 15 - mb;
    for (i2 = 0; i2 < s; ++i2) {
      if (cd[i2]) {
        var sv = i2 << 4 | cd[i2];
        var r_1 = mb - cd[i2];
        var v = le[cd[i2] - 1]++ << r_1;
        for (var m = v | (1 << r_1) - 1; v <= m; ++v) {
          co[rev[v] >> rvb] = sv;
        }
      }
    }
  } else {
    co = new u16(s);
    for (i2 = 0; i2 < s; ++i2) {
      if (cd[i2]) {
        co[i2] = rev[le[cd[i2] - 1]++] >> 15 - cd[i2];
      }
    }
  }
  return co;
});
var flt = new u8(288);
for (i = 0; i < 144; ++i)
  flt[i] = 8;
var i;
for (i = 144; i < 256; ++i)
  flt[i] = 9;
var i;
for (i = 256; i < 280; ++i)
  flt[i] = 7;
var i;
for (i = 280; i < 288; ++i)
  flt[i] = 8;
var i;
var fdt = new u8(32);
for (i = 0; i < 32; ++i)
  fdt[i] = 5;
var i;
var flrm = /* @__PURE__ */ hMap(flt, 9, 1);
var fdrm = /* @__PURE__ */ hMap(fdt, 5, 1);
var max = function(a) {
  var m = a[0];
  for (var i2 = 1; i2 < a.length; ++i2) {
    if (a[i2] > m)
      m = a[i2];
  }
  return m;
};
var bits = function(d, p, m) {
  var o = p / 8 | 0;
  return (d[o] | d[o + 1] << 8) >> (p & 7) & m;
};
var bits16 = function(d, p) {
  var o = p / 8 | 0;
  return (d[o] | d[o + 1] << 8 | d[o + 2] << 16) >> (p & 7);
};
var shft = function(p) {
  return (p + 7) / 8 | 0;
};
var slc = function(v, s, e) {
  if (s == null || s < 0)
    s = 0;
  if (e == null || e > v.length)
    e = v.length;
  return new u8(v.subarray(s, e));
};
var ec = [
  "unexpected EOF",
  "invalid block type",
  "invalid length/literal",
  "invalid distance",
  "stream finished",
  "no stream handler",
  ,
  // determined by compression function
  "no callback",
  "invalid UTF-8 data",
  "invalid extra field",
  "date not in range 1980-2099",
  "filename too long",
  "stream finishing",
  "invalid zip data",
  // determined by unknown compression method
  "comment too long"
];
var err = function(ind, msg, nt) {
  var e = new Error(msg || ec[ind]);
  e.code = ind;
  if (Error.captureStackTrace)
    Error.captureStackTrace(e, err);
  if (!nt)
    throw e;
  return e;
};
var inflt = function(dat, st, buf, dict) {
  var sl = dat.length, dl = dict ? dict.length : 0, tbts = sl * 8;
  var noBuf = !buf, fst = st.i;
  var resize = noBuf || fst != 2;
  var final = st.f || 0, pos = st.p || 0, bt = st.b || 0, lm = st.l, dm = st.d, lbt = st.m, dbt = st.n;
  if (!sl || final && !lm)
    return noBuf ? new u8(0) : buf.subarray(0, st.b || 0);
  if (noBuf)
    buf = new u8(sl * 3);
  var cbuf = function(l2) {
    var bl = buf.length;
    if (l2 > bl) {
      var nbuf = new u8(Math.max(bl * 2, l2));
      nbuf.set(buf);
      buf = nbuf;
    }
  };
  do {
    if (!lm) {
      final = bits(dat, pos, 1);
      var type = bits(dat, pos + 1, 3);
      pos += 3;
      if (!type) {
        var s = shft(pos) + 4, l = dat[s - 4] | dat[s - 3] << 8, t = s + l;
        if (t > sl) {
          if (fst)
            err(0);
          break;
        }
        if (resize)
          cbuf(bt + l);
        buf.set(dat.subarray(s, Math.min(t, s + buf.length - bt)), bt);
        st.b = bt += l, st.p = pos = t * 8, st.f = final;
        continue;
      } else if (type == 1)
        lm = flrm, dm = fdrm, lbt = 9, dbt = 5;
      else if (type == 2) {
        var hLit = bits(dat, pos, 31) + 257, hcLen = bits(dat, pos + 10, 15) + 4;
        var tl = hLit + bits(dat, pos + 5, 31) + 1;
        pos += 14;
        var ldt = new u8(tl);
        var clt = new u8(19);
        for (var i2 = 0; i2 < hcLen; ++i2) {
          clt[clim[i2]] = bits(dat, pos + i2 * 3, 7);
        }
        pos += hcLen * 3;
        var clb = max(clt), clbmsk = (1 << clb) - 1;
        var clm = hMap(clt, clb, 1);
        for (var i2 = 0; i2 < tl; ) {
          var r = clm[bits(dat, pos, clbmsk)];
          pos += r & 15;
          var s = r >> 4;
          if (s < 16) {
            ldt[i2++] = s;
          } else {
            var c = 0, n = 0;
            if (s == 16)
              n = 3 + bits(dat, pos, 3), pos += 2, c = ldt[i2 - 1];
            else if (s == 17)
              n = 3 + bits(dat, pos, 7), pos += 3;
            else if (s == 18)
              n = 11 + bits(dat, pos, 127), pos += 7;
            while (n--)
              ldt[i2++] = c;
          }
        }
        var lt = ldt.subarray(0, hLit), dt = ldt.subarray(hLit);
        lbt = max(lt);
        dbt = max(dt);
        lm = hMap(lt, lbt, 1);
        dm = hMap(dt, dbt, 1);
      } else
        err(1);
      if (pos > tbts) {
        if (fst)
          err(0);
        break;
      }
    }
    if (resize)
      cbuf(bt + 131072);
    var lms = (1 << lbt) - 1, dms = (1 << dbt) - 1;
    var lpos = pos;
    for (; ; lpos = pos) {
      var c = lm[bits16(dat, pos) & lms], sym = c >> 4;
      pos += c & 15;
      if (pos > tbts) {
        if (fst)
          err(0);
        break;
      }
      if (!c)
        err(2);
      if (sym < 256)
        buf[bt++] = sym;
      else if (sym == 256) {
        lpos = pos, lm = null;
        break;
      } else {
        var add = sym - 254;
        if (sym > 264) {
          var i2 = sym - 257, b = fleb[i2];
          add = bits(dat, pos, (1 << b) - 1) + fl[i2];
          pos += b;
        }
        var d = dm[bits16(dat, pos) & dms], dsym = d >> 4;
        if (!d)
          err(3);
        pos += d & 15;
        var dt = fd[dsym];
        if (dsym > 3) {
          var b = fdeb[dsym];
          dt += bits16(dat, pos) & (1 << b) - 1, pos += b;
        }
        if (pos > tbts) {
          if (fst)
            err(0);
          break;
        }
        if (resize)
          cbuf(bt + 131072);
        var end = bt + add;
        if (bt < dt) {
          var shift = dl - dt, dend = Math.min(dt, end);
          if (shift + bt < 0)
            err(3);
          for (; bt < dend; ++bt)
            buf[bt] = dict[shift + bt];
        }
        for (; bt < end; ++bt)
          buf[bt] = buf[bt - dt];
      }
    }
    st.l = lm, st.p = lpos, st.b = bt, st.f = final;
    if (lm)
      final = 1, st.m = lbt, st.d = dm, st.n = dbt;
  } while (!final && (resize || bt < buf.length));
  return bt != buf.length && noBuf ? slc(buf, 0, bt) : buf.subarray(0, bt);
};
var et = /* @__PURE__ */ new u8(0);
var b2 = function(d, b) {
  return d[b] | d[b + 1] << 8;
};
var b4 = function(d, b) {
  return (d[b] | d[b + 1] << 8 | d[b + 2] << 16 | d[b + 3] << 24) >>> 0;
};
var b8 = function(d, b) {
  return b4(d, b) + b4(d, b + 4) * 4294967296;
};
function inflateSync(data, opts) {
  return inflt(data, { i: 2 }, opts && opts.out, opts && opts.dictionary);
}
var td = typeof TextDecoder != "undefined" && /* @__PURE__ */ new TextDecoder();
var tds = 0;
try {
  td.decode(et, { stream: true });
  tds = 1;
} catch (e) {
}
var dutf8 = function(d) {
  for (var r = "", i2 = 0; ; ) {
    var c = d[i2++];
    var eb = (c > 127) + (c > 223) + (c > 239);
    if (i2 + eb > d.length)
      return { s: r, r: slc(d, i2 - 1) };
    if (!eb)
      r += String.fromCharCode(c);
    else if (eb == 3) {
      c = ((c & 15) << 18 | (d[i2++] & 63) << 12 | (d[i2++] & 63) << 6 | d[i2++] & 63) - 65536, r += String.fromCharCode(55296 | c >> 10, 56320 | c & 1023);
    } else if (eb & 1)
      r += String.fromCharCode((c & 31) << 6 | d[i2++] & 63);
    else
      r += String.fromCharCode((c & 15) << 12 | (d[i2++] & 63) << 6 | d[i2++] & 63);
  }
};
function strFromU8(dat, latin1) {
  if (latin1) {
    var r = "";
    for (var i2 = 0; i2 < dat.length; i2 += 16384)
      r += String.fromCharCode.apply(null, dat.subarray(i2, i2 + 16384));
    return r;
  } else if (td) {
    return td.decode(dat);
  } else {
    var _a2 = dutf8(dat), s = _a2.s, r = _a2.r;
    if (r.length)
      err(8);
    return s;
  }
}
var slzh = function(d, b) {
  return b + 30 + b2(d, b + 26) + b2(d, b + 28);
};
var dzs = function(d, u, c) {
  return u ? strFromU8(d) : c ? c(d) : strFromU8(d, true);
};
var rzd = function(e) {
  return new Date((e >> 25) + 1980, (e >> 21 & 15) - 1, e >> 16 & 31, e >> 11 & 31, e >> 5 & 63, (e & 31) << 1);
};
var zh = function(d, b, c) {
  var fnl = b2(d, b + 28), efl = b2(d, b + 30), fn = dzs(d.subarray(b + 46, b + 46 + fnl), b2(d, b + 8) & 2048, c), es = b + 46 + fnl;
  var _a2 = z64hs(d, es, efl, b4(d, b + 20), b4(d, b + 24), b4(d, b + 42)), sc = _a2[0], su = _a2[1], off = _a2[2];
  return [b2(d, b + 10), rzd(b4(d, b + 12)), sc, su, fn, es + efl + b2(d, b + 32), b4(d, b + 38), off];
};
var z64hs = function(d, b, l, sc, su, off) {
  var nsc = sc == 4294967295, nsu = su == 4294967295, noff = off == 4294967295, e = b + l;
  var nf = nsc + nsu + noff;
  if (nf) {
    for (; b + 4 < e; b += 4 + b2(d, b + 2)) {
      if (b2(d, b) == 1) {
        return [
          nsc ? b8(d, b + 4 + 8 * nsu) : sc,
          nsu ? b8(d, b + 4) : su,
          noff ? b8(d, b + 4 + 8 * (nsu + nsc)) : off,
          1
        ];
      }
    }
  }
  return [sc, su, off, 0];
};
function unzipSync(data, opts) {
  var files = /* @__PURE__ */ Object.create(null);
  var l = data.length;
  var e = l - 22;
  for (; b4(data, e) != 101010256; --e) {
    if (e < 0 || l - e > 65558)
      err(13);
  }
  ;
  var c = b2(data, e + 8);
  var o = b4(data, e + 16);
  if (b4(data, e - 20) == 117853008) {
    var ze = b8(data, e - 12);
    if (b4(data, ze) == 101075792) {
      c = b4(data, ze + 32);
      o = b8(data, ze + 48);
    }
  }
  if (!c)
    return files;
  var fltr = opts && opts.filter;
  var fnd = opts && opts.filenameDecoder;
  for (var i2 = 0; i2 < c; ++i2) {
    var _a2 = zh(data, o, fnd), c_1 = _a2[0], mtm = _a2[1], sc = _a2[2], su = _a2[3], fn = _a2[4], no = _a2[5], ea = _a2[6], off = _a2[7], b = slzh(data, off);
    o = no;
    if (o > l || b + sc > l || c_1 == 8 && su > sc * 1032)
      err(13);
    if (!fltr || fltr({
      name: fn,
      compression: c_1,
      mtime: mtm,
      attrs: ea,
      size: sc,
      originalSize: su
    })) {
      if (!c_1)
        files[fn] = slc(data, b, b + sc);
      else if (c_1 == 8)
        files[fn] = inflateSync(data.subarray(b, b + sc), { out: new u8(su) });
      else
        err(14, "unknown compression type " + c_1);
    }
  }
  return files;
}

// src/core/xml.ts
var ENT = { amp: "&", lt: "<", gt: ">", quot: '"', apos: "'" };
var unescapeXml = (s) => s.replace(/&(#x[0-9a-fA-F]+|#\d+|[a-z]+);/g, (m, e) => e[0] === "#" ? String.fromCodePoint(e[1] === "x" ? parseInt(e.slice(2), 16) : parseInt(e.slice(1), 10)) : ENT[e] ?? m);
function parseXml(src) {
  const root = { name: "#root", attrs: {}, children: [], text: "" };
  const stack = [root];
  const re = /<!--[\s\S]*?-->|<\?[\s\S]*?\?>|<!\[CDATA\[([\s\S]*?)\]\]>|<(\/?)([^\s>\/]+)([^>]*?)(\/?)>|([^<]+)/g;
  let m;
  while (m = re.exec(src)) {
    const top = stack[stack.length - 1];
    if (m[1] !== void 0) top.text += m[1];
    else if (m[6] !== void 0) top.text += unescapeXml(m[6]);
    else if (m[3]) {
      if (m[2]) {
        if (stack.length > 1) stack.pop();
        continue;
      }
      const attrs = {};
      const ar = /([^\s=]+)\s*=\s*("([^"]*)"|'([^']*)')/g;
      let a;
      while (a = ar.exec(m[4])) attrs[a[1]] = unescapeXml(a[3] ?? a[4] ?? "");
      const node = { name: m[3], attrs, children: [], text: "" };
      top.children.push(node);
      if (!m[5]) stack.push(node);
    }
  }
  return root;
}
function findAll(node, name, out = []) {
  for (const c of node.children) {
    if (c.name === name) out.push(c);
    findAll(c, name, out);
  }
  return out;
}
var child = (node, name) => node?.children.find((c) => c.name === name);

// src/core/docx.ts
function textOf(node) {
  let s = "";
  for (const c of node.children) {
    if (c.name === "w:t") s += c.text;
    else if (c.name === "w:tab") s += " ";
    else if (c.name === "w:br" || c.name === "w:cr") s += "\n";
    else if (c.name === "w:p") s += (s && !s.endsWith("\n") ? "\n" : "") + textOf(c);
    else s += textOf(c);
  }
  return s;
}
function tableRows(tbl) {
  const rows = [];
  const grid = [];
  let above = /* @__PURE__ */ new Map();
  for (const tr of tbl.children) {
    if (tr.name !== "w:tr") continue;
    const row = [];
    const starts = [];
    const here = /* @__PURE__ */ new Map();
    let col = 0;
    for (const tc of tr.children) {
      if (tc.name !== "w:tc") continue;
      const pr = child(tc, "w:tcPr");
      const span = Number(child(pr, "w:gridSpan")?.attrs["w:val"] ?? 1) || 1;
      const merge = child(pr, "w:vMerge");
      const text = merge && merge.attrs["w:val"] !== "restart" ? above.get(col) ?? "" : clean(textOf(tc)).replace(/\n/g, " ");
      row.push(text);
      starts.push(col);
      here.set(col, text);
      col += span;
    }
    rows.push(row);
    grid.push(starts);
    above = here;
  }
  return { rows, grid };
}
var clean = (s) => s.replace(/[ \t ]+/g, " ").replace(/ ?\n ?/g, "\n").trim();
function readDocx(bytes) {
  const files = unzipSync(bytes, { filter: (f) => f.name === "word/document.xml" });
  const xml = files["word/document.xml"];
  if (!xml) throw new Error("\u0432 \u0444\u0430\u0439\u043B\u0435 \u043D\u0435\u0442 word/document.xml \u2014 \u044D\u0442\u043E \u043D\u0435 \u0434\u043E\u043A\u0443\u043C\u0435\u043D\u0442 Word");
  const doc = parseXml(strFromU8(xml));
  const body = doc.children[0]?.children.find((c) => c.name === "w:body");
  if (!body) throw new Error("\u0432 \u0434\u043E\u043A\u0443\u043C\u0435\u043D\u0442\u0435 \u043D\u0435\u0442 \u0442\u0435\u043A\u0441\u0442\u0430");
  const out = { paragraphs: [], tables: [], grid: [] };
  const walk = (node) => {
    for (const c of node.children) {
      if (c.name === "w:p") {
        const t = clean(textOf(c));
        if (t) out.paragraphs.push(t);
      } else if (c.name === "w:tbl") {
        const t = tableRows(c);
        out.tables.push(t.rows);
        out.grid.push(t.grid);
      } else if (c.name === "w:sdt" || c.name === "w:sdtContent") walk(c);
    }
  };
  walk(body);
  return out;
}

// src/core/hints.ts
var ASK_CHAT = "\u0411\u044B\u0432\u0430\u0435\u0442, \u0447\u0442\u043E \u0437\u0430\u043C\u0435\u043D\u044B \u0432\u0438\u0441\u044F\u0442 \u0432 \u043A\u043E\u043B\u043B\u0435\u0434\u0436\u0435, \u0430 \u043D\u0430 \u0441\u0430\u0439\u0442 \u0438\u0445 \u043D\u0435 \u0432\u044B\u043B\u043E\u0436\u0438\u043B\u0438. \u0418\u0449\u0438\u0442\u0435 \u0432 \u0447\u0430\u0442\u0435 \u043E\u0431\u0449\u0430\u0433\u0438.";
var QUIET = 7;
function sinceWhen(at, today) {
  const t = minskNow(new Date(at));
  return `\u0441 ${t.date === today ? fromMin(t.minutes) : dayMonth(t.date)}`;
}
var downText = (down, today) => `\u0421\u0430\u0439\u0442 \u043A\u043E\u043B\u043B\u0435\u0434\u0436\u0430 \u043D\u0435 \u043E\u0442\u043A\u0440\u044B\u0432\u0430\u0435\u0442\u0441\u044F ${sinceWhen(down, today)}, \u043F\u043E\u044D\u0442\u043E\u043C\u0443 \u043E \u043D\u043E\u0432\u044B\u0445 \u0437\u0430\u043C\u0435\u043D\u0430\u0445 \u044F \u043C\u043E\u0433\u0443 \u043D\u0435 \u0437\u043D\u0430\u0442\u044C. \u0418\u0449\u0438\u0442\u0435 \u0432 \u0447\u0430\u0442\u0435 \u043E\u0431\u0449\u0430\u0433\u0438.`;
function over(note, date, near) {
  const m = /(?:^|\s)(?:по|до)\s+(\d.*)$/i.exec(note);
  const end = m && parseRuDate(m[1], near).date;
  return !!end && end < date;
}
function noFile(k, group, date, today) {
  if (k.subs[date]) return null;
  const status = date > today ? "\u0417\u0430\u043C\u0435\u043D\u044B \u0435\u0449\u0451 \u043D\u0435 \u0432\u044B\u043B\u043E\u0436\u0435\u043D\u044B" : date === today ? "\u041D\u0430 \u0441\u0430\u0439\u0442\u0435 \u0437\u0430\u043C\u0435\u043D \u043D\u0430 \u0441\u0435\u0433\u043E\u0434\u043D\u044F \u043D\u0435\u0442" : "\u041D\u0430 \u0441\u0430\u0439\u0442\u0435 \u0437\u0430\u043C\u0435\u043D \u043D\u0435 \u0431\u044B\u043B\u043E";
  if (date < today || dayOff(date)) return { kind: "", status, hint: "" };
  const last = Object.keys(k.subs).filter((d) => d < date).sort().pop();
  let quiet = 0;
  if (last) {
    for (let d = addDays(last, 1); d <= today && quiet < QUIET; d = addDays(d, 1)) if (!dayOff(d)) quiet++;
  }
  const holidays = quiet >= QUIET;
  const notes = !last || holidays || date > addDays(today, 7) ? [] : k.subs[last].doc.notes.filter((n) => n.groups.some((g) => groupMatches(g, group)) && !over(n.text, date, last)).map((n) => calm(n.text));
  const practice = notes.length ? `\u0412 \u043F\u043E\u0441\u043B\u0435\u0434\u043D\u0438\u0445 \u0437\u0430\u043C\u0435\u043D\u0430\u0445 (\u043D\u0430 ${dayMonth(last)}) \u0443 \u0433\u0440\u0443\u043F\u043F\u044B \u0441\u0442\u043E\u044F\u043B\u043E: \xAB${notes.join("; ")}\xBB. \u041E\u0431\u044B\u0447\u043D\u044B\u0445 \u043F\u0430\u0440 \u043C\u043E\u0436\u0435\u0442 \u043D\u0435 \u0431\u044B\u0442\u044C.` : "";
  const doubt = holidays || !!practice;
  const near = date === today || date === nextStudyDay(addDays(today, 1));
  const lost = k.unread?.find((u) => u.date === date);
  if (lost) return { kind: "unread", status: `\u0417\u0430\u043C\u0435\u043D\u044B \u0432\u044B\u043B\u043E\u0436\u0435\u043D\u044B, \u043D\u043E \u0444\u0430\u0439\u043B \u043D\u0435 ${lost.gone ? "\u043E\u0442\u043A\u0440\u044B\u0432\u0430\u0435\u0442\u0441\u044F" : "\u0447\u0438\u0442\u0430\u0435\u0442\u0441\u044F"}`, hint: practice, url: lost.url, doubt: !!practice };
  if (k.down && near) return { kind: "down", status: "\u0421\u0430\u0439\u0442 \u043A\u043E\u043B\u043B\u0435\u0434\u0436\u0430 \u043D\u0435 \u043E\u0442\u043A\u0440\u044B\u0432\u0430\u0435\u0442\u0441\u044F", hint: practice || downText(k.down, today), doubt };
  if (holidays) return { kind: "holidays", status, hint: `\u041D\u0430 \u0441\u0430\u0439\u0442\u0435 \u043D\u0435\u0442 \u043D\u043E\u0432\u044B\u0445 \u0437\u0430\u043C\u0435\u043D \u0441 ${dayMonth(last)}. \u0412\u043E\u0437\u043C\u043E\u0436\u043D\u043E, \u0441\u0435\u0439\u0447\u0430\u0441 \u043A\u0430\u043D\u0438\u043A\u0443\u043B\u044B. \u0415\u0441\u043B\u0438 \u043D\u0435\u0442, \u0438\u0449\u0438\u0442\u0435 \u0437\u0430\u043C\u0435\u043D\u044B \u0432 \u0447\u0430\u0442\u0435 \u043E\u0431\u0449\u0430\u0433\u0438.`, doubt };
  if (practice) return { kind: "practice", status, hint: practice, doubt };
  return near ? { kind: "chat", status, hint: ASK_CHAT } : { kind: "", status, hint: "" };
}
function dayStatus(v, none) {
  if (v.subs === "pending") return none?.status ?? "";
  if (v.notes.length && !v.changed) return "\u041E\u0431\u044B\u0447\u043D\u044B\u0445 \u043F\u0430\u0440 \u043D\u0435\u0442";
  if (v.subs === "yes") return `\u0417\u0430\u043C\u0435\u043D\u044B: ${pairsWord(v.changed)}`;
  return v.warn ? "\u0417\u0430\u043C\u0435\u043D \u043D\u0435 \u043D\u0430\u0448\u043B\u043E\u0441\u044C, \u043D\u043E \u0444\u0430\u0439\u043B \u043F\u0440\u043E\u0447\u0438\u0442\u0430\u043D \u043D\u0435 \u0432\u0435\u0441\u044C" : "\u0417\u0430\u043C\u0435\u043D \u043D\u0435\u0442";
}
var onDay = (date, today) => date === addDays(today, 1) ? "\u0437\u0430\u0432\u0442\u0440\u0430" : `${dayMonth(date)} (${dayName(date)})`;

// src/core/site.ts
var strip = (s) => unescapeXml(s.replace(/<[^>]+>/g, " ")).replace(/\s+/g, " ").trim();
function parseSitePage(html, base) {
  const abs = (href) => new URL(unescapeXml(href), base).toString();
  const xlsx = /href="([^"]+\.xlsx)"/i.exec(html);
  const out = { timetableUrl: xlsx ? abs(xlsx[1]) : null, subs: [], unreadable: [] };
  const seen = /* @__PURE__ */ new Set();
  const heads = [...html.matchAll(/<h3[^>]*>([^<]*замен[^<]*)<\/h3>/gi)];
  heads.forEach((h, k) => {
    const from = (h.index ?? 0) + h[0].length;
    const part = html.slice(from, Math.min(heads[k + 1]?.index ?? html.length, from + 4e3));
    const title = strip(h[1]);
    const docx = /href="([^"]+\.docx)"/i.exec(part);
    const other = /href="([^"]+\.(?:doc|pdf|rtf|odt))"/i.exec(part);
    const href = docx?.[1] ?? other?.[1];
    if (!href) return;
    const url = abs(href);
    if (seen.has(url)) return;
    seen.add(url);
    const path = href.replace(/[.*+?^${}()|[\]\\]/g, "\\$&").replace(/\//g, "(?:/|\\\\u002F)");
    const at = new RegExp(`"${path}","(\\d{4}-\\d{2}-\\d{2}T[\\d:.]+Z)"`).exec(html);
    (docx ? out.subs : out.unreadable).push({ title, url, publishedAt: at ? at[1] : null });
  });
  if (!heads.length) {
    for (const m of html.matchAll(/href="([^"]*\/uploads\/schedule\/[^"]+\.docx)"/gi)) {
      const url = abs(m[1]);
      if (!seen.has(url)) out.subs.push({ title: "", url, publishedAt: null });
      seen.add(url);
    }
  }
  return out;
}

// src/core/subs.ts
var PAIR = /^(\d)\s*(?:\/\s*([12]))?\s*\(?([а-яё.]*)\)?$/i;
var MANY = /^(\d)\s*([-–—−,;]|и)\s*(\d)\s*\(?([а-яё.]*)\)?$/i;
var sameAsAbove = (s) => isNone(s) || /^[-–—−/\\"'«»”“„\s]+$/.test(s);
var NO = /^[-–—−\s]*(?:(?:пар[аы]?|занят(?:ие|ия|ий))\s+)?(?:нет|не будет|отмен[а-яё]*)(?:\s+(?:пар[аы]?|занят(?:ие|ия|ий)))?[-–—−\s.]*$/i;
var COURSE = /^\d\s*[-–—−]?\s*(?:й\s*)?курс$/i;
var LIKE = /^[а-яёa-z]{2,3}[^а-яёa-z]*\d/i;
var GROUP = /^[а-яёa-z]{2,3}\s?\d{1,2}(?:[-–—−]\d{2})?[а-яё]?(?:\/\d)?$/i;
function spread(cells, starts, columns) {
  if (!starts || !columns || starts[1] !== columns[1]) return null;
  const out = Array(7).fill("");
  for (let i2 = 0; i2 < cells.length; i2++) {
    const k = columns.indexOf(starts[i2]);
    if (k < 0) return null;
    out[k] = cells[i2];
  }
  if (!starts.includes(columns[3]) && !isNone(out[2]) && !NO.test(out[2])) [out[2], out[3]] = ["", out[2]];
  return out;
}
function parseSubs(doc, siteTitle = "", today = minskNow().date, anchor = null) {
  const title = doc.paragraphs.find((p) => /замен/i.test(p)) ?? siteTitle;
  const date = pickDate(title, siteTitle, today);
  const out = { title: squash(title), date, week: pickWeek(title, siteTitle, date, today, anchor), rows: [], notes: [], unparsed: [] };
  let own = [];
  const none = (x2) => isNone(x2) || NO.test(x2) ? "" : dropNoneParts(x2);
  const plus = (a, b) => !b || a.split(" \u0438 ").includes(b) ? a : a ? `${a} \u0438 ${b}` : b;
  const lastOf = (group) => {
    for (let k = out.rows.length - 1; k >= 0; k--) if (out.rows[k].group === group) return out.rows[k];
  };
  const add = (r) => {
    const p = lastOf(r.group);
    if (p && p.n === r.n && p.half === r.half && p.subject === r.subject && p.teacher === r.teacher && p.room === r.room && p.kind === r.kind) {
      p.oldSubject = plus(p.oldSubject, r.oldSubject);
      p.oldTeacher = plus(p.oldTeacher, r.oldTeacher);
    } else out.rows.push(r);
  };
  const addAll = (base, one, many) => {
    if (one) return add({ ...base, n: Number(one[1]), half: one[2] ? Number(one[2]) : 0, kind: one[3].replace(/\./g, "") });
    if (!many) return;
    const [a, b] = [Number(many[1]), Number(many[3])];
    const kind = many[4].replace(/\./g, "");
    const prev = lastOf(base.group);
    if (many[2] !== "\u0438" && (b === 1 || b === 2) && (b <= a || prev?.n === a && prev.half === 1)) return add({ ...base, pairRaw: `${a}/${b}${kind}`, n: a, half: b, kind });
    const list = /[-–—−]/.test(many[2]) && b > a ? Array.from({ length: b - a + 1 }, (_, k) => a + k) : [a, b];
    for (const n of list) add({ ...base, n, half: 0, kind });
  };
  doc.tables.forEach((table, t) => {
    const grid = doc.grid?.[t];
    const columns = grid?.find((g) => g.length === 7);
    table.forEach((raw, k) => {
      let cells = raw.map(squash);
      if (!cells.some((c) => c && !isNone(c))) return;
      if (/^группа$/i.test(cells[0] ?? "") || cells.some((c) => /^(учебный предмет|ф\.?\s?и\.?\s?о\.?|кто заменяет|кого заменяет)$/i.test(c))) return;
      const first = cells[0] ?? "";
      const sameGroup = sameAsAbove(first);
      const pairCell = (cells[1] ?? "").toLowerCase();
      const one = PAIR.exec(pairCell);
      const many = MANY.exec(pairCell);
      const everyone = /^(все группы|всем группам|для всех групп)$/i.test(first);
      const names = first.split(/[,;]|\sи\s/).map((g) => g.trim()).filter(Boolean).map((g) => /^\d(?:\s*[-–—−]?\s*й)?$/i.test(g) && /курс$/i.test(first) ? `${g[0]} \u043A\u0443\u0440\u0441` : g);
      if (!sameGroup) own = everyone ? ["*"] : names.some((g) => LIKE.test(g) || COURSE.test(g)) ? names : [first];
      if (cells.length < 7 && (one || many)) cells = spread(cells, grid?.[k], columns) ?? cells;
      const pairs = one || many;
      if (cells.length >= 7 && pairs && own.length) {
        for (const group of own) addAll({ group, pairRaw: cells[1], room: none(cells[2]), subject: isNone(cells[3]) || NO.test(cells[3]) ? "" : oneSubgroup(cells[3]), teacher: none(cells[4]), oldSubject: none(cells[5]), oldTeacher: none(cells[6]) }, one, many);
        return;
      }
      const text = cells.slice(1).filter((c) => !isNone(c)).join(" ").replace(/^[-–—−\s]+/, "").trim();
      const groups = everyone ? ["*"] : sameGroup ? own : names;
      const looksLikeNote = cells.length < 7 && !pairs && text && groups.length && (everyone || sameGroup || names.some((g) => GROUP.test(g) || COURSE.test(g)));
      if (looksLikeNote) {
        out.notes.push({ groups, text });
      } else out.unparsed.push([sameGroup ? own.join(", ") || "\u0431\u0435\u0437 \u0433\u0440\u0443\u043F\u043F\u044B" : first, ...cells.slice(1)].filter((c) => c && !isNone(c)).join(" \xB7 "));
    });
  });
  return out;
}

// src/core/xlsx.ts
var key = (r, c) => `${r},${c}`;
function colIndex(letters) {
  let n = 0;
  for (const ch of letters) n = n * 26 + (ch.charCodeAt(0) - 64);
  return n;
}
function parseRef(ref) {
  const m = /^([A-Z]+)(\d+)$/.exec(ref);
  if (!m) throw new Error(`\u043D\u0435\u043F\u043E\u043D\u044F\u0442\u043D\u044B\u0439 \u0430\u0434\u0440\u0435\u0441 \u044F\u0447\u0435\u0439\u043A\u0438: ${ref}`);
  return { r: Number(m[2]), c: colIndex(m[1]) };
}
var runsText = (si) => {
  let s = "";
  for (const c of si.children) {
    if (c.name === "t") s += c.text;
    else if (c.name === "r") s += child(c, "t")?.text ?? "";
  }
  return s;
};
function readXlsx(bytes) {
  const files = unzipSync(bytes, { filter: (f) => /^xl\/(workbook\.xml|_rels\/workbook\.xml\.rels|sharedStrings\.xml|styles\.xml|worksheets\/[^/]+\.xml)$/.test(f.name) });
  const get = (name) => files[name] ? parseXml(strFromU8(files[name])) : null;
  let sheetPath = "xl/worksheets/sheet1.xml";
  const wb = get("xl/workbook.xml");
  const rels = get("xl/_rels/workbook.xml.rels");
  const first = wb ? findAll(wb, "sheet")[0] : void 0;
  if (first && rels) {
    const rel = findAll(rels, "Relationship").find((r) => r.attrs.Id === first.attrs["r:id"]);
    if (rel) sheetPath = "xl/" + rel.attrs.Target.replace(/^\/?(xl\/)?/, "");
  }
  const sheet = get(sheetPath);
  if (!sheet) throw new Error("\u0432 \u0444\u0430\u0439\u043B\u0435 \u043D\u0435\u0442 \u043B\u0438\u0441\u0442\u0430 \u0441 \u0440\u0430\u0441\u043F\u0438\u0441\u0430\u043D\u0438\u0435\u043C");
  const strings = (() => {
    const ss = get("xl/sharedStrings.xml");
    return ss ? findAll(ss, "si").map(runsText) : [];
  })();
  const fillOf = (() => {
    const st = get("xl/styles.xml");
    if (!st) return [];
    const fills = findAll(child(st.children[0], "fills") ?? st, "fill").map((f) => {
      const pf = child(f, "patternFill");
      if (!pf || !pf.attrs.patternType || pf.attrs.patternType === "none") return null;
      const fg = child(pf, "fgColor");
      if (!fg) return null;
      return fg.attrs.rgb ?? (fg.attrs.theme !== void 0 ? `theme:${fg.attrs.theme}` : fg.attrs.indexed !== void 0 ? `indexed:${fg.attrs.indexed}` : null);
    });
    const xfs = child(st.children[0], "cellXfs");
    return (xfs?.children ?? []).filter((x2) => x2.name === "xf").map((x2) => fills[Number(x2.attrs.fillId ?? 0)] ?? null);
  })();
  const out = { cells: /* @__PURE__ */ new Map(), merges: [], rows: 0, cols: 0 };
  for (const c of findAll(sheet, "c")) {
    const { r, c: col } = parseRef(c.attrs.r);
    const t = c.attrs.t;
    const raw = child(c, "v")?.text ?? "";
    const v = t === "s" ? strings[Number(raw)] ?? "" : t === "inlineStr" ? runsText(child(c, "is") ?? c) : raw;
    const fill = c.attrs.s !== void 0 ? fillOf[Number(c.attrs.s)] ?? null : null;
    if (v === "" && fill === null) continue;
    out.cells.set(key(r, col), { v, fill });
    if (r > out.rows) out.rows = r;
    if (col > out.cols) out.cols = col;
  }
  for (const m of findAll(sheet, "mergeCell")) {
    const [a, b] = m.attrs.ref.split(":");
    const p = parseRef(a);
    const q = parseRef(b ?? a);
    out.merges.push({ r1: p.r, c1: p.c, r2: q.r, c2: q.c });
  }
  return out;
}

// src/core/timetable.ts
var DAY_NAMES = ["\u041F\u041E\u041D\u0415\u0414\u0415\u041B\u042C\u041D\u0418\u041A", "\u0412\u0422\u041E\u0420\u041D\u0418\u041A", "\u0421\u0420\u0415\u0414\u0410", "\u0427\u0415\u0422\u0412\u0415\u0420\u0413", "\u041F\u042F\u0422\u041D\u0418\u0426\u0410", "\u0421\u0423\u0411\u0411\u041E\u0422\u0410"];
var FALLBACK = { half: "FFFF66CC", upper: "FF0066FF", lower: "FF33CCFF" };
function parseTimetable(sheet) {
  const val = (r, c) => sheet.cells.get(key(r, c))?.v ?? "";
  const mergeAt = /* @__PURE__ */ new Map();
  for (const m of sheet.merges) for (let r = m.r1; r <= m.r2; r++) for (let c = m.c1; c <= m.c2; c++) mergeAt.set(key(r, c), m);
  let headRow = 0;
  const teacherCols = [];
  for (let r = 1; r <= Math.min(sheet.rows, 15) && !headRow; r++) {
    const cols = [];
    for (let c = 1; c <= sheet.cols; c++) if (/^преподаватель/i.test(val(r, c).trim())) cols.push(c);
    if (cols.length >= 3) {
      headRow = r;
      teacherCols.push(...cols);
    }
  }
  if (!headRow) throw new Error("\u0432 \u0440\u0430\u0441\u043F\u0438\u0441\u0430\u043D\u0438\u0438 \u043D\u0435 \u043D\u0430\u0448\u043B\u0430\u0441\u044C \u0441\u0442\u0440\u043E\u043A\u0430 \u0441 \u043A\u043E\u043B\u043E\u043D\u043A\u0430\u043C\u0438 \xAB\u041F\u0440\u0435\u043F\u043E\u0434\u0430\u0432\u0430\u0442\u0435\u043B\u044C\xBB");
  const groups = [];
  for (const c of teacherCols) {
    const m = mergeAt.get(key(headRow - 1, c));
    const name = groupName(m ? val(m.r1, m.c1) : val(headRow - 1, c));
    if (name) groups.push({ name, col: c });
  }
  const heads = [];
  for (let r = 1; r < headRow; r++) {
    for (let c = 1; c <= sheet.cols; c++) {
      const m = /^(\d)к[уy]р[сc]/i.exec(val(r, c).replace(/\s+/g, ""));
      if (m) heads.push({ col: c, n: Number(m[1]) });
    }
  }
  heads.sort((a, b) => a.col - b.col);
  const courses = {};
  for (const g of groups) {
    const h = heads.filter((x2) => x2.col <= g.col + 3).pop();
    if (h) courses[g.name] = h.n;
  }
  const colors = { ...FALLBACK };
  for (const [k, cell] of sheet.cells) {
    const t = cell.v.toLowerCase();
    const what = t.includes("45 \u043C\u0438\u043D\u0443\u0442") ? "half" : t.includes("\u0432\u0435\u0440\u0445\u043D\u044F\u044F \u043D\u0435\u0434\u0435\u043B\u044F") ? "upper" : t.includes("\u043D\u0438\u0436\u043D\u044F\u044F \u043D\u0435\u0434\u0435\u043B\u044F") ? "lower" : null;
    if (!what) continue;
    const [r, c] = k.split(",").map(Number);
    for (let d = 1; d <= 6; d++) {
      const f = sheet.cells.get(key(r, c - d))?.fill;
      if (f && /^[0-9A-F]{8}$/i.test(f) && !/^FFFFFFFF$/i.test(f)) {
        colors[what] = f.toUpperCase();
        break;
      }
    }
  }
  let dayCol = 0;
  for (let c = 1; c <= 6 && !dayCol; c++) for (let r = headRow; r <= sheet.rows; r++) if (DAY_NAMES.includes(val(r, c).trim().toUpperCase())) {
    dayCol = c;
    break;
  }
  if (!dayCol) throw new Error("\u0432 \u0440\u0430\u0441\u043F\u0438\u0441\u0430\u043D\u0438\u0438 \u043D\u0435 \u043D\u0430\u0448\u043B\u0438\u0441\u044C \u0434\u043D\u0438 \u043D\u0435\u0434\u0435\u043B\u0438");
  const slots = [];
  let day = -1;
  let lastData = headRow;
  for (let r = headRow + 1; r <= sheet.rows; r++) {
    const d = DAY_NAMES.indexOf(val(r, dayCol).trim().toUpperCase());
    if (d >= 0) day = d;
    else if (val(r, dayCol).trim() && day >= 0 && !/^\d/.test(val(r, dayCol + 1))) break;
    const m = /^(\d)\s+(\d{1,2})[.:](\d{2})\s*-\s*(\d{1,2})[.:](\d{2})/.exec(val(r, dayCol + 1).trim());
    if (m && day >= 0) {
      if (slots.length) slots[slots.length - 1].r2 = Math.min(slots[slots.length - 1].r2, r - 1);
      slots.push({ day, n: Number(m[1]), start: `${Number(m[2])}:${m[3]}`, end: `${Number(m[4])}:${m[5]}`, r1: r, r2: r + 3 });
      lastData = r + 3;
    }
  }
  if (!slots.length) throw new Error("\u0432 \u0440\u0430\u0441\u043F\u0438\u0441\u0430\u043D\u0438\u0438 \u043D\u0435 \u043D\u0430\u0448\u043B\u0438\u0441\u044C \u043F\u0430\u0440\u044B");
  void lastData;
  const bells = [[], [], [], [], [], []];
  for (const s of slots) bells[s.day].push({ n: s.n, start: s.start, end: s.end });
  const days = {};
  for (const g of groups) {
    const week = [[], [], [], [], [], []];
    for (const s of slots) {
      const lessons = readBlock(sheet, mergeAt, g.col, s.r1, s.r2, colors);
      if (lessons.length) week[s.day].push({ n: s.n, start: s.start, end: s.end, lessons });
    }
    days[g.name] = week;
  }
  return { title: squash(val(1, dayCol) || val(1, dayCol + 1) || ""), groups: groups.map((g) => g.name), days, bells, courses };
}
function readBlock(sheet, mergeAt, col, r1, r2, colors) {
  const cell = (r, c) => sheet.cells.get(key(r, c));
  const top = (r, c) => {
    const m = mergeAt.get(key(r, c));
    if (m) {
      if (m.r1 !== r && !(m.r1 < r && r === r1)) return null;
      if (m.c1 !== c || m.c2 > m.c1) {
        if (c !== col + 1 || m.c2 === m.c1) return null;
        const v3 = squash(cell(m.r1, m.c1)?.v ?? "");
        return v3 && !isNone(v3) ? { v: v3, r2: Math.min(m.r2, r2), fill: cell(m.r1, m.c1)?.fill ?? null } : null;
      }
      const v2 = squash(cell(m.r1, c)?.v ?? "");
      return isNone(v2) ? null : { v: v2, r2: Math.min(m.r2, r2), fill: cell(m.r1, c)?.fill ?? null };
    }
    const v = squash(cell(r, c)?.v ?? "");
    return v && !isNone(v) ? { v, r2: r, fill: cell(r, c)?.fill ?? null } : null;
  };
  const segs = [];
  for (let r = r1; r <= r2; r++) {
    const s = top(r, col + 1);
    if (s && s.v) segs.push({ r1: r, r2: s.r2, subject: s.v, fill: s.fill });
  }
  for (let i2 = 0; i2 < segs.length; i2++) {
    const limit = i2 + 1 < segs.length ? segs[i2 + 1].r1 - 1 : r2;
    for (let r = segs[i2].r2 + 1; r <= limit; r++) {
      if (top(r, col)?.v || top(r, col + 2)?.v) segs[i2].r2 = r;
      else break;
    }
  }
  const mid = r1 + 1;
  const odd = /* @__PURE__ */ new Set();
  const lessons = segs.map((s) => {
    const teachers = [];
    const rooms = [];
    for (let r = s.r1; r <= s.r2; r++) {
      const t = top(r, col)?.v;
      if (t && !teachers.includes(t)) teachers.push(t);
      const room = top(r, col + 2)?.v;
      if (room && !rooms.includes(room)) rooms.push(room);
    }
    const fill = (s.fill ?? cell(s.r1, col)?.fill ?? "").toUpperCase();
    const pos = s.r2 <= mid ? "top" : s.r1 > mid ? "bottom" : "full";
    let part = "full";
    let week = "both";
    if (fill === colors.upper) week = "upper";
    else if (fill === colors.lower) week = "lower";
    else if (fill === colors.half && pos !== "full") part = pos === "top" ? "first" : "second";
    const lesson = { subject: sentence(s.subject), teachers, rooms, part, week };
    if (pos !== "full" && /^[0-9A-F]{8}$/.test(fill) && fill !== "FFFFFFFF" && !Object.values(colors).includes(fill)) odd.add(lesson);
    return lesson;
  });
  if (lessons.length === 2) {
    const [a, b] = lessons;
    for (const [x2, y] of [[a, b], [b, a]]) if (odd.has(x2) && x2.week === "both" && y.week !== "both") x2.week = y.week === "upper" ? "lower" : "upper";
  }
  return lessons;
}

// src/server/initdata.ts
var enc = new TextEncoder();
async function hmac(key2, data) {
  const k = await crypto.subtle.importKey("raw", key2, { name: "HMAC", hash: "SHA-256" }, false, ["sign"]);
  return new Uint8Array(await crypto.subtle.sign("HMAC", k, enc.encode(data)));
}
async function checkInitData(initData, token, nowSec = Math.floor(Date.now() / 1e3)) {
  if (!initData || !token) return null;
  const p = new URLSearchParams(initData);
  const hash = p.get("hash");
  if (!hash) return null;
  const check2 = [...p.entries()].filter(([k]) => k !== "hash").map(([k, v]) => `${k}=${v}`).sort().join("\n");
  const sig = await hmac(await hmac(enc.encode("WebAppData"), token), check2);
  const hex = [...sig].map((b) => b.toString(16).padStart(2, "0")).join("");
  if (hex.length !== hash.length) return null;
  let diff = 0;
  for (let i2 = 0; i2 < hex.length; i2++) diff |= hex.charCodeAt(i2) ^ hash.charCodeAt(i2);
  if (diff !== 0) return null;
  const at = Number(p.get("auth_date"));
  if (!Number.isFinite(at) || nowSec - at > 86400) return null;
  try {
    const id = JSON.parse(p.get("user") ?? "").id;
    return typeof id === "number" && Number.isSafeInteger(id) ? id : null;
  } catch {
    return null;
  }
}
var hexOf = (b) => [...b].map((x2) => x2.toString(16).padStart(2, "0")).join("");
async function chatKey(chat, secret) {
  return `${chat}.${hexOf(await hmac(enc.encode(secret), `app:${chat}`)).slice(0, 32)}`;
}
async function checkChatKey(key2, secret) {
  const m = /^(\d{1,16})\.[0-9a-f]{32}$/.exec(key2);
  if (!m || !secret) return null;
  const want = await chatKey(Number(m[1]), secret);
  let diff = want.length ^ key2.length;
  for (let i2 = 0; i2 < want.length; i2++) diff |= want.charCodeAt(i2) ^ key2.charCodeAt(i2);
  return diff === 0 ? Number(m[1]) : null;
}

// src/server/render.ts
var esc = (s) => s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
var itemLine = (i2, withTime) => {
  const head = i2.mark ? `<b>${esc(i2.subject)}</b>` : esc(i2.subject);
  const tail = [i2.rooms && `\u0430\u0443\u0434. ${esc(i2.rooms)}`, esc(i2.teachers), i2.kind && esc(i2.kind), i2.week && (i2.week === "upper" ? "\u0432\u0435\u0440\u0445\u043D\u044F\u044F \u043D\u0435\u0434\u0435\u043B\u044F" : "\u043D\u0438\u0436\u043D\u044F\u044F \u043D\u0435\u0434\u0435\u043B\u044F")].filter(Boolean).join(", ");
  let s = (withTime && i2.start ? `${i2.start}\u2013${i2.end}  ` : "") + head + (tail ? ` \u2014 ${tail}` : "");
  if (i2.mark === "sub") s += i2.was ? `
   \u0437\u0430\u043C\u0435\u043D\u0430 \u0432\u043C\u0435\u0441\u0442\u043E: ${esc(i2.was)}` : "\n   \u0437\u0430\u043C\u0435\u043D\u0430";
  else if (i2.mark === "added") s += "\n   \u043F\u0430\u0440\u0443 \u043F\u043E\u0441\u0442\u0430\u0432\u0438\u043B\u0438";
  else if (i2.mark === "cancelled" && i2.was) s += `
   \u0431\u044B\u043B\u043E: ${esc(i2.was)}`;
  return s;
};
var warnText = (url) => `\u0427\u0430\u0441\u0442\u044C \u0441\u0442\u0440\u043E\u043A \u0432 \u0444\u0430\u0439\u043B\u0435 \u043D\u0435 \u0443\u0434\u0430\u043B\u043E\u0441\u044C \u0440\u0430\u0437\u043E\u0431\u0440\u0430\u0442\u044C, \u0437\u0430\u0433\u043B\u044F\u043D\u0438\u0442\u0435 \u0432 \u043D\u0435\u0433\u043E \u0441\u0430\u043C\u0438${url ? `:
${esc(url)}` : "."}`;
function dayText(v, none = null, url) {
  const lines = [`<b>${cap(dayName(v.date))}, ${dayMonth(v.date)}</b>${v.week ? " \xB7 " + weekName(v.week) : ""}`, `${esc(v.group)} \xB7 ${v.off ? "\u043F\u0430\u0440 \u043D\u0435\u0442" : dayStatus(v, none)}`];
  if (none?.url) lines.push("", `\u041E\u0442\u043A\u0440\u043E\u0439\u0442\u0435 \u0444\u0430\u0439\u043B \u0441\u0430\u043C\u0438:
${esc(none.url)}`);
  if (none?.hint) lines.push("", esc(none.hint));
  if (v.warn) lines.push("", warnText(url));
  for (const n of v.notes) lines.push("", `<b>${esc(calm(n))}</b>`);
  if (v.off) lines.push("", `${v.off}, \u043F\u0430\u0440 \u043D\u0435\u0442.`);
  else if (!v.notes.length && !v.pairs.length) lines.push("", "\u041F\u0430\u0440 \u043D\u0435\u0442.");
  for (const p of v.pairs) {
    const split = p.items.some((i2) => i2.start !== p.start || i2.end !== p.end);
    lines.push("", `${p.n} \u043F\u0430\u0440\u0430${p.start && !split ? ` \xB7 ${p.start}\u2013${p.end}` : ""}`);
    for (const i2 of p.items) lines.push(itemLine(i2, split));
  }
  return lines.join("\n");
}
function subsText(v, kind = "new", url) {
  const head = `${kind === "fix" ? "\u0423\u0442\u043E\u0447\u043D\u0435\u043D\u0438\u0435, \u0440\u0430\u043D\u044C\u0448\u0435 \u0447\u0430\u0441\u0442\u044C \u0437\u0430\u043C\u0435\u043D \u0431\u044B\u043B\u0430 \u043F\u0440\u043E\u043F\u0443\u0449\u0435\u043D\u0430" : kind === "again" ? "\u0417\u0430\u043C\u0435\u043D\u044B \u0438\u0437\u043C\u0435\u043D\u0438\u043B\u0438\u0441\u044C" : "\u0412\u044B\u043B\u043E\u0436\u0438\u043B\u0438 \u0437\u0430\u043C\u0435\u043D\u044B"}: ${dayName(v.date)}, ${dayMonth(v.date)}${v.week ? " (" + weekName(v.week) + ")" : ""}`;
  const warn = v.warn ? `

${warnText(url)}` : "";
  if (v.subs !== "yes") return `${head}

${v.warn ? `\u0417\u0430\u043C\u0435\u043D \u0434\u043B\u044F ${esc(v.group)} \u0432 \u0444\u0430\u0439\u043B\u0435 \u043D\u0435 \u043D\u0430\u0448\u043B\u043E\u0441\u044C, \u043D\u043E \u043F\u0440\u043E\u0447\u0438\u0442\u0430\u043D \u043E\u043D \u043D\u0435 \u0432\u0435\u0441\u044C.` : `\u0414\u043B\u044F ${esc(v.group)} \u0437\u0430\u043C\u0435\u043D \u043D\u0435\u0442.`}${warn}`;
  const lines = [head, "", !v.changed ? `<b>${esc(v.group)}</b>` : `<b>${esc(v.group)}</b> \u2014 ${pairsWord(v.changed)}`];
  for (const n of v.notes) lines.push(esc(calm(n)));
  for (const p of v.pairs) {
    const marked = p.items.filter((i2) => i2.mark);
    if (!marked.length) continue;
    const split = marked.some((i2) => i2.start !== p.start || i2.end !== p.end);
    lines.push("", `${p.n} \u043F\u0430\u0440\u0430${p.start && !split ? ` \xB7 ${p.start}\u2013${p.end}` : ""}`);
    for (const i2 of marked) lines.push(itemLine(i2, split));
  }
  return lines.join("\n") + warn;
}

// src/server/watch.ts
var PARSER = 5;
var emptyState = () => ({ timetable: null, subs: {}, anchor: null });
var groupPart = (doc, group) => (
  // значения перечислены по порядку: база данных меняет порядок полей, и сравнивать объекты целиком нельзя
  doc ? JSON.stringify([
    doc.rows.filter((r) => groupMatches(r.group, group)).map((r) => [r.n, r.half, r.kind, r.room, r.subject, r.teacher, r.oldSubject, r.oldTeacher]),
    doc.notes.filter((n) => n.groups.some((g) => groupMatches(g, group))).map((n) => n.text)
  ]) : "[[],[]]"
);
function applySubs(state, doc, meta, today) {
  if (!doc.date) return null;
  const setWeek = () => {
    if (doc.week && (!state.anchor || doc.date >= state.anchor.date)) state.anchor = { date: doc.date, week: doc.week };
  };
  const old = state.subs[doc.date];
  if (old && old.url !== meta.url && old.publishedAt && meta.publishedAt && meta.publishedAt < old.publishedAt) return null;
  if (old && old.hash === meta.hash) {
    const stale = (old.v ?? 1) !== PARSER;
    if (stale) setWeek();
    state.subs[doc.date] = { ...old, ...meta, ...stale ? { doc, v: PARSER } : {}, url: meta.url, publishedAt: meta.publishedAt ?? old.publishedAt };
    return stale && doc.date >= today ? { type: "subs", date: doc.date, again: true, prev: old.doc, fix: true } : null;
  }
  state.subs[doc.date] = { doc, ...meta, v: PARSER };
  setWeek();
  return doc.date >= today ? { type: "subs", date: doc.date, again: !!old, prev: old?.doc ?? null } : null;
}
function dropMoved(state, doc, from, live, today) {
  const body = (d) => JSON.stringify(d.rows.map((r) => [r.group, r.n, r.half, r.room, r.subject, r.teacher, r.oldSubject, r.oldTeacher]));
  for (const [d, x2] of Object.entries(state.subs)) {
    if (d === doc.date || d < today || x2.url !== from.url && live.has(x2.url)) continue;
    if (x2.hash !== from.hash && !(doc.rows.length && body(x2.doc) === body(doc)) && x2.day !== weekday(doc.date)) continue;
    delete state.subs[d];
    if (state.anchor?.date === d && doc.week) state.anchor = { date: doc.date, week: doc.week };
  }
}
function prune(state, today, keepDays = 14) {
  const limit = addDays(today, -keepDays);
  const last = Object.keys(state.subs).filter((d) => d <= today).sort().pop();
  for (const d of Object.keys(state.subs)) if (d < limit && d !== last) delete state.subs[d];
  for (const [u, t] of Object.entries(state.told ?? {})) if (t.on < limit) delete state.told[u];
}

// src/server/index.ts
var SITE = "http://www.bobruisk.belstu.by/students/schedule-substitutions";
var env = (name) => Deno.env.get(name) ?? "";
var DB = env("SUPABASE_URL") + "/rest/v1";
var dbHeaders = () => ({ apikey: env("SUPABASE_SERVICE_ROLE_KEY"), authorization: `Bearer ${env("SUPABASE_SERVICE_ROLE_KEY")}`, "content-type": "application/json" });
var KB = 9;
async function db(path, init = {}) {
  const res = await fetch(DB + path, { signal: AbortSignal.timeout(15e3), ...init, headers: { ...dbHeaders(), ...init.headers } });
  if (!res.ok) throw new Error(`\u0431\u0430\u0437\u0430 \u0434\u0430\u043D\u043D\u044B\u0445: ${res.status} ${await res.text()}`);
  const text = await res.text();
  return text ? JSON.parse(text) : null;
}
function longDown(since) {
  if (!since) return null;
  const m = minskNow().minutes;
  const idle = m > 1375 ? m - 1375 : m < 360 ? m + 65 : 0;
  return Date.now() - idle * 6e4 - Date.parse(since) >= 30 * 6e4 ? since : null;
}
async function loadKv() {
  const rows = await db("/sched_kv?key=in.(state,outbox,down)&select=key,value");
  const get = (k) => rows.find((r) => r.key === k)?.value;
  const state = get("state") ?? emptyState();
  const outbox = [...state.outbox ?? [], ...get("outbox") ?? []];
  delete state.outbox;
  return { state, outbox, down: get("down") ?? "" };
}
var loadState = async () => (await loadKv()).state;
var saveKv = (values) => db("/sched_kv", { method: "POST", headers: { prefer: "resolution=merge-duplicates" }, body: JSON.stringify(Object.entries(values).map(([key2, value]) => ({ key: key2, value, updated_at: (/* @__PURE__ */ new Date()).toISOString() }))) });
var getUser = async (chat) => (await db(`/sched_users?chat_id=eq.${chat}&select=chat_id,grp,mode,blocked,kb,grp_at,grp_pick`))[0] ?? null;
var putUser = (u) => db("/sched_users", { method: "POST", headers: { prefer: "resolution=merge-duplicates" }, body: JSON.stringify(u) });
var AVATAR = "goose.jpg";
async function tg(method, body) {
  const token = env("TELEGRAM_BOT_TOKEN");
  if (!token) return { ok: false, description: "\u043D\u0435\u0442 \u0442\u043E\u043A\u0435\u043D\u0430 \u0431\u043E\u0442\u0430" };
  const res = await fetch(`https://api.telegram.org/bot${token}/${method}`, { signal: AbortSignal.timeout(15e3), method: "POST", ...body instanceof FormData ? { body } : { headers: { "content-type": "application/json" }, body: JSON.stringify(body) } });
  return await res.json();
}
var appUrl = (params) => {
  const u = new URL(env("APP_URL"));
  for (const [k, v] of Object.entries(params)) u.searchParams.set(k, v);
  return u.toString();
};
var keyboard = async (chat) => ({
  keyboard: [[{ text: "\u0421\u0435\u0433\u043E\u0434\u043D\u044F" }, { text: "\u0417\u0430\u0432\u0442\u0440\u0430" }], [{ text: "\u0417\u0430\u043C\u0435\u043D\u044B" }, { text: "\u041D\u0430\u0441\u0442\u0440\u043E\u0439\u043A\u0438" }], ...env("APP_URL") ? [[{ text: "\u041E\u0442\u043A\u0440\u044B\u0442\u044C \u0440\u0430\u0441\u043F\u0438\u0441\u0430\u043D\u0438\u0435", web_app: { url: appUrl({ u: await chatKey(chat, env("WEBHOOK_SECRET")) }) } }]] : []],
  resize_keyboard: true,
  is_persistent: true
});
var openButton = (date) => env("APP_URL") ? { inline_keyboard: [[{ text: "\u041E\u0442\u043A\u0440\u044B\u0442\u044C \u0440\u0430\u0441\u043F\u0438\u0441\u0430\u043D\u0438\u0435", web_app: { url: appUrl({ d: date }) } }]] } : void 0;
var send = (chat, text, markup) => tg("sendMessage", { chat_id: chat, text, parse_mode: "HTML", link_preview_options: { is_disabled: true }, ...markup ? { reply_markup: markup } : {} });
function groupPicker(state) {
  const groups = state.timetable?.data.groups ?? [];
  const rows = [];
  for (let i2 = 0; i2 < groups.length; i2 += 3) rows.push(groups.slice(i2, i2 + 3).map((g) => ({ text: g, callback_data: `g:${g}` })));
  return { inline_keyboard: rows };
}
var MODES = { all: "\u0421\u043E\u043E\u0431\u0449\u0430\u0442\u044C \u043E \u043A\u0430\u0436\u0434\u044B\u0445 \u0437\u0430\u043C\u0435\u043D\u0430\u0445", mine: "\u0422\u043E\u043B\u044C\u043A\u043E \u043A\u043E\u0433\u0434\u0430 \u0435\u0441\u0442\u044C \u0437\u0430\u043C\u0435\u043D\u044B \u0443 \u043C\u043E\u0435\u0439 \u0433\u0440\u0443\u043F\u043F\u044B", off: "\u041D\u0435 \u043F\u0440\u0438\u0441\u044B\u043B\u0430\u0442\u044C" };
var settings = (u) => ({
  inline_keyboard: [...Object.keys(MODES).map((m) => [{ text: (u.mode === m ? "\u25CF " : "") + MODES[m], callback_data: `m:${m}` }]), [{ text: "\u0421\u043C\u0435\u043D\u0438\u0442\u044C \u0433\u0440\u0443\u043F\u043F\u0443", callback_data: "pick" }]]
});
async function answer(u, text, date) {
  const old = (u.kb ?? 0) !== KB;
  const r = await send(u.chat_id, text, old ? await keyboard(u.chat_id) : openButton(date));
  if (old && r.ok) await putUser({ chat_id: u.chat_id, kb: KB });
  u.kb = KB;
}
var lostText = (u) => `\xAB${esc(u.title || "\u0417\u0430\u043C\u0435\u043D\u044B")}\xBB: \u0444\u0430\u0439\u043B \u0432\u044B\u043B\u043E\u0436\u0435\u043D, \u043D\u043E ${u.gone ? "\u0441 \u0441\u0430\u0439\u0442\u0430 \u043E\u043D \u043D\u0435 \u043E\u0442\u043A\u0440\u044B\u0432\u0430\u0435\u0442\u0441\u044F. \u041F\u043E\u043F\u0440\u043E\u0431\u0443\u0439\u0442\u0435 \u043F\u043E\u0437\u0436\u0435" : "\u043F\u0440\u043E\u0447\u0438\u0442\u0430\u0442\u044C \u0435\u0433\u043E \u0443 \u043C\u0435\u043D\u044F \u043D\u0435 \u043F\u043E\u043B\u0443\u0447\u0438\u043B\u043E\u0441\u044C. \u041E\u0442\u043A\u0440\u043E\u0439\u0442\u0435 \u0435\u0433\u043E \u0441\u0430\u043C\u0438"}:
${esc(u.url)}`;
function viewFor(state, group, date) {
  const tt = state.timetable.data;
  return dayView(tt, group, date, state.subs[date]?.doc.week ?? weekOf(date, state.anchor), state.subs[date]?.doc ?? null);
}
function subsLetter(state, u, date, kind, prev = null) {
  const v = viewFor(state, u.grp, date);
  if (kind === "new" && u.mode === "mine" && v.subs !== "yes" && !v.warn) return null;
  const was = prev ? dayView(state.timetable.data, u.grp, date, v.week, prev).pairs : [];
  const items = [...v.pairs, ...was].flatMap((p) => p.items);
  const now = minskNow();
  if (kind !== "new" && date === now.date && items.length && items.every((i2) => i2.end && now.minutes > toMin(i2.end))) return null;
  return subsText(v, kind, state.subs[date].url);
}
async function onUpdate(update) {
  const { state, down: since } = await loadKv();
  const down = longDown(since);
  const known = { subs: state.subs, unread: Object.values(state.unread ?? {}), down };
  const dayMessage = (group, date) => dayText(viewFor(state, group, date), noFile(known, group, date, minskNow().date), state.subs[date]?.url);
  const cb = update.callback_query;
  if (cb) {
    const chat2 = cb.message?.chat?.id;
    const data = cb.data ?? "";
    if (!chat2) return;
    if (data.startsWith("g:")) {
      const group = data.slice(2);
      if (!state.timetable?.data.groups.includes(group)) return void await tg("answerCallbackQuery", { callback_query_id: cb.id, text: "\u0422\u0430\u043A\u043E\u0439 \u0433\u0440\u0443\u043F\u043F\u044B \u043D\u0435\u0442 \u0432 \u0440\u0430\u0441\u043F\u0438\u0441\u0430\u043D\u0438\u0438" });
      await putUser({ chat_id: chat2, grp: group, grp_at: (/* @__PURE__ */ new Date()).toISOString(), grp_pick: null, blocked: false, kb: KB });
      await tg("answerCallbackQuery", { callback_query_id: cb.id });
      await send(chat2, `\u0413\u0440\u0443\u043F\u043F\u0430 <b>${esc(group)}</b>. \u041A\u043E\u0433\u0434\u0430 \u043A\u043E\u043B\u043B\u0435\u0434\u0436 \u0432\u044B\u043B\u043E\u0436\u0438\u0442 \u0437\u0430\u043C\u0435\u043D\u044B, \u044F \u043D\u0430\u043F\u0438\u0448\u0443, \u0435\u0441\u0442\u044C \u043B\u0438 \u043E\u043D\u0438 \u0443 \u0432\u0430\u0448\u0435\u0439 \u0433\u0440\u0443\u043F\u043F\u044B. \u0420\u0430\u0441\u043F\u0438\u0441\u0430\u043D\u0438\u0435 \u2014 \u043A\u043D\u043E\u043F\u043A\u0430\u043C\u0438 \u043D\u0438\u0436\u0435.`, await keyboard(chat2));
    } else if (data.startsWith("m:")) {
      const mode = data.slice(2);
      if (!(mode in MODES)) return;
      await putUser({ chat_id: chat2, mode, blocked: false });
      await tg("answerCallbackQuery", { callback_query_id: cb.id, text: MODES[mode] });
      const u = await getUser(chat2);
      if (u && cb.message?.message_id) await tg("editMessageReplyMarkup", { chat_id: chat2, message_id: cb.message.message_id, reply_markup: settings(u) });
    } else if (data === "pick") {
      await putUser({ chat_id: chat2, blocked: false });
      await tg("answerCallbackQuery", { callback_query_id: cb.id });
      await send(chat2, "\u0412\u044B\u0431\u0435\u0440\u0438\u0442\u0435 \u0433\u0440\u0443\u043F\u043F\u0443:", groupPicker(state));
    }
    return;
  }
  const msg = update.message;
  const chat = msg?.chat?.id;
  if (!chat || msg.chat.type !== "private") return;
  const text = (msg.text ?? "").trim().toLowerCase();
  if (!state.timetable) return void await send(chat, "\u0420\u0430\u0441\u043F\u0438\u0441\u0430\u043D\u0438\u0435 \u0435\u0449\u0451 \u043D\u0435 \u0437\u0430\u0433\u0440\u0443\u0436\u0435\u043D\u043E \u0441 \u0441\u0430\u0439\u0442\u0430 \u043A\u043E\u043B\u043B\u0435\u0434\u0436\u0430. \u041F\u043E\u043F\u0440\u043E\u0431\u0443\u0439\u0442\u0435 \u0447\u0435\u0440\u0435\u0437 \u043D\u0435\u0441\u043A\u043E\u043B\u044C\u043A\u043E \u043C\u0438\u043D\u0443\u0442.");
  let user = await getUser(chat);
  if (!user) {
    await putUser({ chat_id: chat, mode: "all" });
    user = { chat_id: chat, grp: null, mode: "all", kb: 0 };
  }
  if (user.blocked) await putUser({ chat_id: chat, blocked: false });
  if (user.grp && !state.timetable.data.groups.includes(user.grp)) return void await send(chat, `\u0413\u0440\u0443\u043F\u043F\u044B ${esc(user.grp)} \u0431\u043E\u043B\u044C\u0448\u0435 \u043D\u0435\u0442 \u0432 \u0440\u0430\u0441\u043F\u0438\u0441\u0430\u043D\u0438\u0438 \u043A\u043E\u043B\u043B\u0435\u0434\u0436\u0430. \u0412\u044B\u0431\u0435\u0440\u0438\u0442\u0435 \u0433\u0440\u0443\u043F\u043F\u0443 \u0437\u0430\u043D\u043E\u0432\u043E:`, groupPicker(state));
  if (text.startsWith("/start") || !user.grp) return void await send(chat, "\u0417\u0434\u0435\u0441\u044C \u0440\u0430\u0441\u043F\u0438\u0441\u0430\u043D\u0438\u0435 \u043A\u043E\u043B\u043B\u0435\u0434\u0436\u0430 \u0441 \u0443\u0436\u0435 \u0443\u0447\u0442\u0451\u043D\u043D\u044B\u043C\u0438 \u0437\u0430\u043C\u0435\u043D\u0430\u043C\u0438. \u0412\u044B\u0431\u0435\u0440\u0438\u0442\u0435 \u0441\u0432\u043E\u044E \u0433\u0440\u0443\u043F\u043F\u0443:", groupPicker(state));
  const today = minskNow().date;
  if (text === "\u0441\u0435\u0433\u043E\u0434\u043D\u044F" || text === "/today") return answer(user, dayMessage(user.grp, today), today);
  const tomorrow = addDays(today, 1);
  const study = state.subs[tomorrow] ? tomorrow : nextStudyDay(tomorrow);
  if (text === "\u0437\u0430\u0432\u0442\u0440\u0430" || text === "/tomorrow") {
    const off = study === tomorrow ? "" : dayOff(tomorrow);
    const head = !off ? "" : `${off === "\u0412\u043E\u0441\u043A\u0440\u0435\u0441\u0435\u043D\u044C\u0435" ? "\u0417\u0430\u0432\u0442\u0440\u0430 \u0432\u043E\u0441\u043A\u0440\u0435\u0441\u0435\u043D\u044C\u0435." : `\u0417\u0430\u0432\u0442\u0440\u0430 \u0432\u044B\u0445\u043E\u0434\u043D\u043E\u0439: ${esc(off)}.`} \u0421\u043B\u0435\u0434\u0443\u044E\u0449\u0438\u0439 \u0443\u0447\u0435\u0431\u043D\u044B\u0439 \u0434\u0435\u043D\u044C:

`;
    return answer(user, head + dayMessage(user.grp, study), study);
  }
  if (text === "\u0437\u0430\u043C\u0435\u043D\u044B" || text === "/subs") {
    const dates = Object.keys(state.subs).filter((d) => d >= today).sort();
    const lost = Object.values(state.unread ?? {}).filter((u) => !u.date || u.date >= today);
    for (const u of lost) await send(chat, lostText(u));
    if (down && !state.subs[study]) await send(chat, downText(down, today));
    else if (!dates.length && !lost.length) {
      const none = noFile(known, user.grp, study, today);
      return void await send(chat, `\u041D\u043E\u0432\u044B\u0445 \u0437\u0430\u043C\u0435\u043D \u043D\u0430 \u0441\u0430\u0439\u0442\u0435 \u043D\u0435\u0442. \u041D\u0430 ${onDay(study, today)} \u0438\u0445 \u0435\u0449\u0451 \u043D\u0435 \u0432\u044B\u043B\u043E\u0436\u0438\u043B\u0438 \u2014 \u043D\u0430\u043F\u0438\u0448\u0443, \u043A\u043E\u0433\u0434\u0430 \u043F\u043E\u044F\u0432\u044F\u0442\u0441\u044F. ${esc(none?.hint || ASK_CHAT)}`);
    }
    for (const d of dates) await answer(user, subsText(viewFor(state, user.grp, d), "new", state.subs[d].url).replace(/^Выложили замены/, "\u0417\u0430\u043C\u0435\u043D\u044B"), d);
    return;
  }
  if (text === "\u043D\u0430\u0441\u0442\u0440\u043E\u0439\u043A\u0438" || text === "/settings") return void await send(chat, `\u0413\u0440\u0443\u043F\u043F\u0430: <b>${esc(user.grp)}</b>
\u0423\u0432\u0435\u0434\u043E\u043C\u043B\u0435\u043D\u0438\u044F \u043E \u0437\u0430\u043C\u0435\u043D\u0430\u0445:`, settings(user));
  await send(chat, "\u041D\u0430\u0436\u043C\u0438\u0442\u0435 \u043A\u043D\u043E\u043F\u043A\u0443 \u043D\u0438\u0436\u0435: \xAB\u0421\u0435\u0433\u043E\u0434\u043D\u044F\xBB, \xAB\u0417\u0430\u0432\u0442\u0440\u0430\xBB \u0438\u043B\u0438 \xAB\u0417\u0430\u043C\u0435\u043D\u044B\xBB.", await keyboard(chat));
  await putUser({ chat_id: chat, kb: KB });
}
var sha = async (bytes) => [...new Uint8Array(await crypto.subtle.digest("SHA-256", bytes))].map((b) => b.toString(16).padStart(2, "0")).join("");
var Refused = class extends Error {
};
var download = async (url) => {
  const res = await fetch(url, { signal: AbortSignal.timeout(2e4), headers: { "user-agent": "schedule-bot" } });
  if (!res.ok) throw new Refused(`${url}: ${res.status}`);
  return new Uint8Array(await res.arrayBuffer());
};
var LEASE = 4 * 6e4;
var lockAt = (cond, at) => db(`/sched_kv?key=eq.lock&updated_at=${cond}`, { method: "PATCH", headers: { prefer: "return=representation" }, body: JSON.stringify({ updated_at: at }) });
async function tick() {
  const at = (/* @__PURE__ */ new Date()).toISOString();
  const added = await db("/sched_kv?on_conflict=key", { method: "POST", headers: { prefer: "resolution=ignore-duplicates,return=representation" }, body: JSON.stringify([{ key: "lock", value: "", updated_at: at }]) });
  const taken = added?.length ? added : await lockAt(`lt.${new Date(Date.now() - LEASE).toISOString()}`, at);
  if (!taken?.length) return { busy: true };
  try {
    return await check();
  } finally {
    await lockAt(`eq.${at}`, (/* @__PURE__ */ new Date(0)).toISOString()).catch((e) => console.error("\u0437\u0430\u043C\u043E\u043A", e));
  }
}
async function regroup(groups, was) {
  const letters = [];
  const moved = [];
  const users = await db("/sched_users?grp=not.is.null&select=chat_id,grp,mode,blocked,kb");
  for (const u of users) {
    if (!u.grp || groups.includes(u.grp)) continue;
    const to = findGroup(u.grp, groups);
    if (to && groups.includes(to)) moved.push({ chat_id: u.chat_id, grp: to });
    else if (was.includes(u.grp) && u.mode !== "off" && !u.blocked) letters.push({ chat: u.chat_id, pick: true, grp: u.grp, text: `\u041A\u043E\u043B\u043B\u0435\u0434\u0436 \u043E\u0431\u043D\u043E\u0432\u0438\u043B \u0440\u0430\u0441\u043F\u0438\u0441\u0430\u043D\u0438\u0435, \u0438 \u0433\u0440\u0443\u043F\u043F\u044B ${esc(u.grp)} \u0432 \u043D\u0451\u043C \u0431\u043E\u043B\u044C\u0448\u0435 \u043D\u0435\u0442. \u0412\u044B\u0431\u0435\u0440\u0438\u0442\u0435 \u0433\u0440\u0443\u043F\u043F\u0443 \u0437\u0430\u043D\u043E\u0432\u043E, \u0438\u043D\u0430\u0447\u0435 \u044F \u043D\u0435 \u0441\u043C\u043E\u0433\u0443 \u043F\u0440\u0438\u0441\u044B\u043B\u0430\u0442\u044C \u0437\u0430\u043C\u0435\u043D\u044B:` });
  }
  if (moved.length) await db("/sched_users", { method: "POST", headers: { prefer: "resolution=merge-duplicates" }, body: JSON.stringify(moved) });
  return letters;
}
function renew(state, m, u, today) {
  if (!u || u.mode === "off" || u.blocked || m.date && m.date < today) return null;
  if (m.pick) return u.grp && !state.timetable?.data.groups.includes(u.grp) ? m.text : null;
  if (!m.grp || !m.date || u.grp === m.grp) return m.text;
  return u.grp && state.subs[m.date] && state.timetable?.data.groups.includes(u.grp) ? subsLetter(state, u, m.date, "new") : null;
}
async function check() {
  const started = Date.now();
  const { state, outbox, down } = await loadKv();
  state.seen ??= {};
  state.unread ??= {};
  state.told ??= {};
  state.failed ??= {};
  const before = JSON.stringify(state);
  const waiting = outbox.length;
  const { date: today } = minskNow();
  const now = (/* @__PURE__ */ new Date()).toISOString();
  const report = {};
  const events = [];
  const problems = [];
  let page = null;
  try {
    page = parseSitePage(new TextDecoder().decode(await download(SITE)), SITE);
  } catch (e) {
    if (!down) {
      problems.push(`\u0441\u0430\u0439\u0442: ${String(e)}`);
      await saveKv({ down: now });
    }
  }
  if (page && down) {
    report.site = "up";
    await saveKv({ down: "" });
  }
  if (page) {
    if (page.timetableUrl && (!state.timetable || state.timetable.url !== page.timetableUrl || state.timetable.checkedAt.slice(0, 10) !== now.slice(0, 10) || state.timetable.v !== PARSER)) {
      try {
        const bytes = await download(page.timetableUrl);
        const hash = await sha(bytes);
        if (!state.timetable || state.timetable.hash !== hash || state.timetable.v !== PARSER) {
          const data = parseTimetable(readXlsx(bytes));
          if (!data.groups.length) throw new Error("\u0432 \u0444\u0430\u0439\u043B\u0435 \u043D\u0435 \u043D\u0430\u0448\u043B\u043E\u0441\u044C \u043D\u0438 \u043E\u0434\u043D\u043E\u0439 \u0433\u0440\u0443\u043F\u043F\u044B");
          const old = state.timetable;
          if (old) outbox.push(...await regroup(data.groups, old.data.groups));
          state.timetable = { url: page.timetableUrl, hash, data, checkedAt: now, v: PARSER };
          for (const x2 of Object.values(state.subs)) x2.doc = bindGroups(x2.raw ?? x2.doc, data);
          if (old && old.hash !== hash) events.push({ type: "timetable" });
        } else state.timetable = { ...state.timetable, url: page.timetableUrl, checkedAt: now };
      } catch (e) {
        problems.push(`\u0440\u0430\u0441\u043F\u0438\u0441\u0430\u043D\u0438\u0435: ${String(e)}`);
      }
    }
    const day = (at) => at ? minskNow(new Date(at)).date : today;
    const guess = (s) => {
      const from = day(s.publishedAt);
      const d = titleDate(s.title, from);
      return d && d >= from ? d : nextStudyDay(addDays(from, 1));
    };
    const unreadable = (s, gone = false) => {
      const old = state.unread[s.url];
      const same = old && old.publishedAt === s.publishedAt;
      const file = { title: s.title, url: s.url, date: same && old.date || guess(s), publishedAt: s.publishedAt, ...gone ? { gone } : {} };
      state.unread[s.url] = file;
      const told = state.told[s.url];
      if (same || told && told.at === s.publishedAt) {
        state.told[s.url] ??= { at: s.publishedAt, on: today };
        return;
      }
      state.told[s.url] = { at: s.publishedAt, on: today, ...gone ? { gone } : {} };
      if (file.date >= today) events.push({ type: "unread", file });
    };
    const live = new Set([...page.subs, ...page.unreadable].map((s) => s.url));
    for (const s of page.subs) {
      const stamp = `${PARSER}|${s.publishedAt ?? ""}`;
      if (state.seen[s.url] === stamp) continue;
      let bytes;
      try {
        bytes = await download(s.url);
      } catch (e) {
        if (!state.failed[s.url]) {
          state.failed[s.url] = now;
          problems.push(`${s.title}: ${String(e)}`);
        } else if (longDown(state.failed[s.url])) unreadable(s, true);
        continue;
      }
      delete state.failed[s.url];
      if (state.told[s.url]?.gone) {
        delete state.unread[s.url];
        delete state.told[s.url];
      } else if (state.unread[s.url]) delete state.unread[s.url].gone;
      try {
        const hash = await sha(bytes);
        const from = day(s.publishedAt);
        const parsed = parseSubs(readDocx(bytes), s.title, from, state.anchor);
        const doc = state.timetable ? bindGroups(parsed, state.timetable.data) : parsed;
        if (!doc.date) throw new Error("\u043D\u0435 \u0443\u0434\u0430\u043B\u043E\u0441\u044C \u043F\u043E\u043D\u044F\u0442\u044C, \u043D\u0430 \u043A\u0430\u043A\u043E\u0439 \u0434\u0435\u043D\u044C \u0437\u0430\u043C\u0435\u043D\u044B");
        if (s.publishedAt && doc.date < from && state.subs[doc.date]?.hash !== hash) throw new Error(`\u0434\u0430\u0442\u0430 \u0432 \u0437\u0430\u0433\u043E\u043B\u043E\u0432\u043A\u0435 \u0443\u0436\u0435 \u043F\u0440\u043E\u0448\u043B\u0430: ${doc.date}`);
        const named = [s.title, doc.title].filter((t) => titleDate(t, from) === doc.date).map(namedDay).filter((d) => d >= 0);
        const odd = named.length && !named.includes(weekday(doc.date)) ? named[0] : void 0;
        const source = { url: s.url, publishedAt: s.publishedAt, hash, title: s.title, raw: parsed, ...odd === void 0 ? {} : { day: odd } };
        const ev = applySubs(state, doc, source, today);
        if (ev) events.push(ev);
        if (state.subs[doc.date]?.url === s.url) dropMoved(state, doc, source, live, today);
        state.seen[s.url] = stamp;
        delete state.unread[s.url];
      } catch (e) {
        if (!state.unread[s.url]) problems.push(`${s.title}: ${String(e)}`);
        unreadable(s);
      }
    }
    for (const s of page.unreadable) unreadable(s);
    if (!page.subs.length && !page.unreadable.length && Object.keys(state.seen).length) problems.push("\u043D\u0430 \u0441\u0442\u0440\u0430\u043D\u0438\u0446\u0435 \u043D\u0435 \u043D\u0430\u0448\u043B\u043E\u0441\u044C \u043D\u0438 \u043E\u0434\u043D\u043E\u0439 \u0437\u0430\u043F\u0438\u0441\u0438 \u043E \u0437\u0430\u043C\u0435\u043D\u0430\u0445");
    for (const known of [state.seen, state.unread, state.failed]) for (const u of Object.keys(known)) if (!live.has(u)) delete known[u];
    for (const [d, x2] of Object.entries(state.subs)) {
      if ((x2.v ?? 1) === PARSER || live.has(x2.url)) continue;
      try {
        const bytes = await download(x2.url);
        if (await sha(bytes) !== x2.hash) throw new Refused("\u043F\u043E \u044D\u0442\u043E\u043C\u0443 \u0430\u0434\u0440\u0435\u0441\u0443 \u0442\u0435\u043F\u0435\u0440\u044C \u0434\u0440\u0443\u0433\u043E\u0439 \u0444\u0430\u0439\u043B");
        const parsed = parseSubs(readDocx(bytes), x2.title ?? "", x2.publishedAt ? day(x2.publishedAt) : addDays(d, -1), state.anchor);
        const raw = { ...parsed, date: d, week: parsed.date === d && parsed.week || x2.doc.week };
        const ev = applySubs(state, state.timetable ? bindGroups(raw, state.timetable.data) : raw, { url: x2.url, publishedAt: x2.publishedAt, hash: x2.hash, raw }, today);
        if (ev) events.push(ev);
      } catch (e) {
        problems.push(`\u043F\u0435\u0440\u0435\u0447\u0438\u0442\u0430\u0442\u044C ${d}: ${String(e)}`);
        if (e instanceof Refused) x2.v = PARSER;
      }
    }
  }
  prune(state, today);
  report.events = events.map((e) => e.type === "subs" ? `subs:${e.date}${e.again ? ":again" : ""}` : e.type);
  if (problems.length) report.problems = problems;
  if (events.length && state.timetable) {
    const users = await db("/sched_users?grp=not.is.null&mode=neq.off&blocked=is.false&select=chat_id,grp,mode,kb");
    for (const ev of events) {
      for (const u of users) {
        if (!u.grp || !state.timetable.data.groups.includes(u.grp)) continue;
        const letter = (text, more = {}) => void outbox.push({ chat: u.chat_id, text, ...more, ...(u.kb ?? 0) !== KB ? { kb: true } : {} });
        if (ev.type === "timetable") letter("\u041A\u043E\u043B\u043B\u0435\u0434\u0436 \u043E\u0431\u043D\u043E\u0432\u0438\u043B \u043E\u0441\u043D\u043E\u0432\u043D\u043E\u0435 \u0440\u0430\u0441\u043F\u0438\u0441\u0430\u043D\u0438\u0435. \u0412 \u0431\u043E\u0442\u0435 \u0438 \u043F\u0440\u0438\u043B\u043E\u0436\u0435\u043D\u0438\u0438 \u0443\u0436\u0435 \u043D\u043E\u0432\u043E\u0435.");
        else if (ev.type === "unread") letter(`\u041A\u043E\u043B\u043B\u0435\u0434\u0436 \u0432\u044B\u043B\u043E\u0436\u0438\u043B \u0437\u0430\u043C\u0435\u043D\u044B${ev.file.title ? ` (\xAB${esc(ev.file.title)}\xBB)` : ""}, \u043D\u043E ${ev.file.gone ? "\u0444\u0430\u0439\u043B \u0441 \u0441\u0430\u0439\u0442\u0430 \u043D\u0435 \u043E\u0442\u043A\u0440\u044B\u0432\u0430\u0435\u0442\u0441\u044F. \u041A\u0430\u043A \u0442\u043E\u043B\u044C\u043A\u043E \u043E\u0442\u043A\u0440\u043E\u0435\u0442\u0441\u044F, \u043D\u0430\u043F\u0438\u0448\u0443. \u041F\u0440\u043E\u0432\u0435\u0440\u0438\u0442\u044C \u0441\u0430\u043C\u043E\u043C\u0443" : "\u043F\u0440\u043E\u0447\u0438\u0442\u0430\u0442\u044C \u0444\u0430\u0439\u043B \u0443 \u043C\u0435\u043D\u044F \u043D\u0435 \u043F\u043E\u043B\u0443\u0447\u0438\u043B\u043E\u0441\u044C. \u041E\u0442\u043A\u0440\u043E\u0439\u0442\u0435 \u0435\u0433\u043E \u0441\u0430\u043C\u0438"}:
${esc(ev.file.url)}`, { date: ev.file.date });
        else {
          const cur = state.subs[ev.date]?.doc;
          if (!cur) continue;
          if (ev.again && groupPart(ev.prev, u.grp) === groupPart(cur, u.grp)) continue;
          const kind = ev.fix ? "fix" : ev.again ? "again" : "new";
          const text = subsLetter(state, u, ev.date, kind, ev.prev);
          if (text) letter(text, { date: ev.date, grp: u.grp, kind });
        }
      }
    }
  }
  const changed = JSON.stringify(state) !== before;
  if (changed || outbox.length !== waiting) await saveKv({ ...changed ? { state } : {}, outbox });
  let sent = 0;
  const refused = [];
  if (env("TELEGRAM_BOT_TOKEN")) {
    const readers = /* @__PURE__ */ new Map();
    for (let k = 0; outbox.length && sent < 600 && Date.now() - started < 1e5; k++) {
      if (k % 50 === 0) {
        const chats = [...new Set(outbox.slice(0, 50).map((x2) => x2.chat))];
        readers.clear();
        for (const u of await db(`/sched_users?chat_id=in.(${chats.join(",")})&select=chat_id,grp,mode,blocked,kb`)) readers.set(u.chat_id, u);
      }
      const m = outbox[0];
      const reader = readers.get(m.chat);
      const twin = !!m.grp && reader?.grp !== m.grp && outbox.some((x2, i2) => i2 > 0 && x2.chat === m.chat && x2.date === m.date && !!x2.grp);
      const fresh = twin ? null : renew(state, m, reader, today);
      if (!fresh) {
        outbox.shift();
        await saveKv({ outbox });
        continue;
      }
      m.text = fresh;
      let r;
      try {
        r = await send(m.chat, m.text, m.pick ? groupPicker(state) : m.kb ? await keyboard(m.chat) : m.date ? openButton(m.date) : void 0);
      } catch {
        break;
      }
      if ([401, 404, 429].includes(r.error_code ?? 0) || (r.error_code ?? 0) >= 500) {
        report.telegram = `${r.error_code}: ${r.description}`;
        break;
      }
      outbox.shift();
      await saveKv({ outbox });
      if (r.ok) {
        sent++;
        if (m.kb && !m.pick) await putUser({ chat_id: m.chat, kb: KB });
      } else if (r.error_code === 403) await putUser({ chat_id: m.chat, blocked: true });
      else refused.push(`${r.error_code}: ${r.description}`);
      await new Promise((done) => setTimeout(done, 40));
    }
  }
  report.sent = sent;
  if (refused.length) report.refused = refused;
  if (outbox.length) report.waiting = outbox.length;
  if (env("TELEGRAM_BOT_TOKEN")) {
    const hook = `${env("SUPABASE_URL")}/functions/v1/sched/tg`;
    const mark = `${hook}#${(await sha(new TextEncoder().encode(env("TELEGRAM_BOT_TOKEN") + env("WEBHOOK_SECRET") + env("APP_URL")))).slice(0, 16)}`;
    const flags = await db("/sched_kv?key=in.(webhook,avatar)&select=key,value");
    const flag = (key2) => flags.find((f) => f.key === key2)?.value;
    if (flag("webhook") !== mark) {
      const r = await tg("setWebhook", { url: hook, secret_token: env("WEBHOOK_SECRET"), allowed_updates: ["message", "callback_query"] });
      report.webhook = r.ok ? "set" : r.description;
      if (r.ok) {
        await saveKv({ webhook: mark });
        await tg("setMyCommands", { commands: [{ command: "today", description: "\u0420\u0430\u0441\u043F\u0438\u0441\u0430\u043D\u0438\u0435 \u043D\u0430 \u0441\u0435\u0433\u043E\u0434\u043D\u044F" }, { command: "tomorrow", description: "\u0420\u0430\u0441\u043F\u0438\u0441\u0430\u043D\u0438\u0435 \u043D\u0430 \u0437\u0430\u0432\u0442\u0440\u0430" }, { command: "subs", description: "\u0417\u0430\u043C\u0435\u043D\u044B" }, { command: "settings", description: "\u0413\u0440\u0443\u043F\u043F\u0430 \u0438 \u0443\u0432\u0435\u0434\u043E\u043C\u043B\u0435\u043D\u0438\u044F" }] });
        if (env("APP_URL")) await tg("setChatMenuButton", { menu_button: { type: "web_app", text: "\u0420\u0430\u0441\u043F\u0438\u0441\u0430\u043D\u0438\u0435", web_app: { url: env("APP_URL") } } });
      }
    }
    if (env("APP_URL") && flag("avatar") !== AVATAR) {
      try {
        const pic = await fetch(new URL(AVATAR, env("APP_URL")).toString(), { signal: AbortSignal.timeout(15e3) });
        if (pic.ok) {
          const form = new FormData();
          form.set("photo", JSON.stringify({ type: "static", photo: "attach://file" }));
          form.set("file", new Blob([await pic.arrayBuffer()], { type: "image/jpeg" }), AVATAR);
          const r = await tg("setMyProfilePhoto", form);
          report.avatar = r.ok ? "set" : `${r.error_code}: ${r.description}`;
          if (r.ok || r.error_code !== 429 && (r.error_code ?? 0) < 500) await saveKv({ avatar: AVATAR });
        }
      } catch (e) {
        console.error("\u0430\u0432\u0430\u0442\u0430\u0440\u043A\u0430", e);
      }
    }
  }
  if (events.length || problems.length || sent || refused.length || outbox.length || report.webhook || report.avatar || report.site) {
    const files = page ? [...page.subs, ...page.unreadable].map((x2) => ({ title: x2.title, url: x2.url, at: x2.publishedAt })) : [];
    await db("/sched_log", { method: "POST", body: JSON.stringify({ data: { ...report, files } }) }).catch((e) => console.error("\u0436\u0443\u0440\u043D\u0430\u043B", e));
  }
  return report;
}
var CORS = { "access-control-allow-origin": "*", "access-control-allow-headers": "content-type", "access-control-allow-methods": "GET, POST, OPTIONS" };
var json = (body, status = 200, extra = {}) => new Response(JSON.stringify(body), { status, headers: { "content-type": "application/json; charset=utf-8", ...extra } });
Deno.serve(async (req) => {
  const route = new URL(req.url).pathname.split("/").filter(Boolean).pop();
  try {
    if (req.method === "OPTIONS") return new Response(null, { status: 204, headers: CORS });
    if (route === "data" && req.method === "GET") {
      const { state, down } = await loadKv();
      const today = minskNow().date;
      const last = Object.keys(state.subs).filter((d) => d < today).sort().pop() ?? "";
      const subs = Object.fromEntries(Object.entries(state.subs).filter(([d]) => d >= addDays(today, -6) || d === last).map(([d, s]) => [d, { doc: s.doc, url: s.url, publishedAt: s.publishedAt }]));
      const unread = Object.values(state.unread ?? {}).filter((u) => !u.date || u.date >= today);
      return json({ timetable: state.timetable?.data ?? null, timetableUrl: state.timetable?.url ?? null, subs, unread, down: longDown(down), anchor: state.anchor, today }, 200, { ...CORS, "cache-control": "public, max-age=60" });
    }
    if (route === "me" && req.method === "POST") {
      const body = await req.json().catch(() => ({}));
      const chat = await checkInitData(String(body.initData ?? ""), env("TELEGRAM_BOT_TOKEN")) ?? await checkChatKey(String(body.key ?? ""), env("WEBHOOK_SECRET"));
      if (!chat) return json({ error: "forbidden" }, 403, CORS);
      const state = await loadState();
      const groups = state.timetable?.data.groups ?? [];
      let user = await getUser(chat);
      const at = Date.now() - Math.min(Math.max(Number(body.age) || 0, 0), 1e11);
      const last = !user?.grp || !user.grp_at || at >= Date.parse(user.grp_at) || !!user.grp_pick && Array.isArray(body.over) && body.over.includes(user.grp_pick);
      const id = typeof body.id === "string" ? body.id.slice(0, 40) : null;
      if (typeof body.group === "string" && groups.includes(body.group) && last && (body.group !== user?.grp || id !== user.grp_pick)) {
        await putUser({ chat_id: chat, grp: body.group, grp_at: new Date(at).toISOString(), grp_pick: id, blocked: false });
        user = { chat_id: chat, grp: body.group, mode: user?.mode ?? "all" };
      }
      return json({ group: user?.grp && groups.includes(user.grp) ? user.grp : null, mode: user?.mode ?? "all" }, 200, CORS);
    }
    if (route === "tg" && req.method === "POST") {
      if (!env("WEBHOOK_SECRET") || req.headers.get("x-telegram-bot-api-secret-token") !== env("WEBHOOK_SECRET")) return json({ error: "forbidden" }, 403);
      const update = await req.json();
      try {
        await onUpdate(update);
      } catch (e) {
        console.error("tg", e);
        const chat = update?.message?.chat?.id ?? update?.callback_query?.message?.chat?.id;
        if (chat) await send(chat, "\u041D\u0435 \u043F\u043E\u043B\u0443\u0447\u0438\u043B\u043E\u0441\u044C \u043E\u0442\u0432\u0435\u0442\u0438\u0442\u044C. \u041F\u043E\u043F\u0440\u043E\u0431\u0443\u0439\u0442\u0435 \u0435\u0449\u0451 \u0440\u0430\u0437 \u0447\u0435\u0440\u0435\u0437 \u043C\u0438\u043D\u0443\u0442\u0443.").catch(() => {
        });
      }
      return json({ ok: true });
    }
    if (route === "tick" && req.method === "POST") {
      if (!env("CRON_SECRET") || req.headers.get("x-cron-secret") !== env("CRON_SECRET")) return json({ error: "forbidden" }, 403);
      return json(await tick());
    }
    return json({ error: "not found" }, 404);
  } catch (e) {
    console.error(route, e);
    return json({ error: String(e) }, 500);
  }
});
