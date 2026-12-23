// Даты: колледж живёт по минскому времени (UTC+3, без перевода часов).

export type Week = 'upper' | 'lower'

const MONTHS = ['января', 'февраля', 'марта', 'апреля', 'мая', 'июня', 'июля', 'августа', 'сентября', 'октября', 'ноября', 'декабря']
const DAYS = ['воскресенье', 'понедельник', 'вторник', 'среда', 'четверг', 'пятница', 'суббота']
const DAYS_SHORT = ['вс', 'пн', 'вт', 'ср', 'чт', 'пт', 'сб']

/** Дата без времени как 'ГГГГ-ММ-ДД'. */
export const iso = (y: number, m: number, d: number): string => `${y}-${String(m).padStart(2, '0')}-${String(d).padStart(2, '0')}`
const utc = (date: string): Date => new Date(date + 'T00:00:00Z')
/** Такой день есть в календаре (30 февраля — нет). */
export const valid = (y: number, m: number, d: number): boolean => {
  const t = new Date(Date.UTC(y, m - 1, d))
  return t.getUTCFullYear() === y && t.getUTCMonth() === m - 1 && t.getUTCDate() === d
}
export const validIso = (date: string): boolean => /^\d{4}-\d\d-\d\d$/.test(date) && valid(Number(date.slice(0, 4)), Number(date.slice(5, 7)), Number(date.slice(8, 10)))
/** День недели: 0 — воскресенье … 6 — суббота. */
export const weekday = (date: string): number => utc(date).getUTCDay()
export const addDays = (date: string, n: number): string => new Date(utc(date).getTime() + n * 86400000).toISOString().slice(0, 10)
/** Понедельник той недели, в которую попадает дата. */
export const mondayOf = (date: string): string => addDays(date, -((weekday(date) + 6) % 7))

/** Сегодняшняя дата и минуты от полуночи в Минске. */
export function minskNow(now: Date = new Date()): { date: string; minutes: number } {
  const t = new Date(now.getTime() + 3 * 3600000)
  return { date: t.toISOString().slice(0, 10), minutes: t.getUTCHours() * 60 + t.getUTCMinutes() }
}

/** «8 декабря (вторник) 2026г. верхняя неделя» → дата и неделя. Год берётся из текста, иначе — подходящий к today. */
export function parseRuDate(text: string, today?: string): { date: string | null; week: Week | null } {
  const low = text.toLowerCase()
  const week: Week | null = /верхн/.test(low) ? 'upper' : /нижн/.test(low) ? 'lower' : null
  // дата цифрами: 09.12.2026
  const num = /(\d{1,2})\.(\d{1,2})\.(20\d{2})/.exec(low)
  if (num && valid(Number(num[3]), Number(num[2]), Number(num[1]))) return { date: iso(Number(num[3]), Number(num[2]), Number(num[1])), week }
  const m = new RegExp(`(\\d{1,2})(?:-?(?:е|го|ое))?\\s*(${MONTHS.join('|')})`).exec(low)
  if (!m) return { date: null, week }
  const month = MONTHS.indexOf(m[2]) + 1
  const day = Number(m[1])
  const ym = /(20\d{2})/.exec(low.slice(m.index))
  let year = ym ? Number(ym[1]) : Number((today ?? minskNow().date).slice(0, 4))
  if (!ym && today) {
    // без года: берём ближайшую к сегодняшнему дню дату (замены на январь выкладывают в декабре)
    const best = [year - 1, year, year + 1].map((y) => iso(y, month, day)).sort((a, b) => Math.abs(utc(a).getTime() - utc(today).getTime()) - Math.abs(utc(b).getTime() - utc(today).getTime()))[0]
    year = Number(best.slice(0, 4))
  }
  return { date: valid(year, month, day) ? iso(year, month, day) : null, week }
}

/** Названный в тексте день недели: 0 — воскресенье … 6 — суббота; -1 — не назван. */
export const namedDay = (text: string): number => { const low = text.toLowerCase(); return DAYS.findIndex((d) => low.includes(d.slice(0, -1))) }

/** Дата из заголовка о заменах с поправкой на частые ошибки: не сменили год, дата выпала на воскресенье. */
export function titleDate(text: string, today: string): string | null {
  const { date } = parseRuDate(text, today)
  if (!date) return null
  const named = namedDay(text)
  if (date < today && named >= 0) {
    // в январе забыли сменить год: верный подсказывает день недели
    const next = `${Number(date.slice(0, 4)) + 1}${date.slice(4)}`
    if (validIso(next) && next >= today && next <= addDays(today, 14) && weekday(next) === named) return next
  }
  if (weekday(date) === 0 && named !== 0) {
    // замен на воскресенье не бывает: берём названный день, если он сразу после; не назван — дата непонятна
    for (let k = 1; k <= 3; k++) if (weekday(addDays(date, k)) === named) return addDays(date, k)
    return null
  }
  return date
}
/**
 * На какой день замены, если заголовок файла и заголовок на сайте говорят разное.
 * Колледж делает файл из вчерашнего и набирает заголовок на сайте руками, так что ошибка бывает и там и там.
 * Замены выкладывают вперёд: верим дате, которая ещё впереди, недалеко и совпадает с названным днём недели.
 */
export function pickDate(docTitle: string, siteTitle: string, today: string): string | null {
  const a = titleDate(docTitle, today)
  const b = titleDate(siteTitle, today)
  if (!a || !b || a === b) return a ?? b
  const score = (text: string, d: string): number => {
    const ahead = (utc(d).getTime() - utc(today).getTime()) / 86400000
    return (ahead >= 1 && ahead <= 7 ? 4 : ahead === 0 ? 2 : ahead > 7 ? 1 : 0) + (namedDay(text) === weekday(d) ? 1 : 0)
  }
  return score(siteTitle, b) > score(docTitle, a) ? b : a
}
/**
 * Верхняя или нижняя неделя у выбранной даты. Заголовок, где стоит другая дата, — вчерашний, и неделя в нём вчерашняя.
 * Если два заголовка спорят, решает чередование от последнего файла; если согласны — верим им, даже когда чередование сбилось.
 */
export function pickWeek(docTitle: string, siteTitle: string, date: string | null, today: string, anchor: { date: string; week: Week } | null): Week | null {
  const read = (t: string) => ({ date: titleDate(t, today), week: parseRuDate(t, today).week })
  const [doc, site] = [read(docTitle), read(siteTitle)]
  if (!date) return doc.week ?? site.week
  const own = (x: { date: string | null; week: Week | null }): Week | null => (x.date === null || x.date === date ? x.week : null)
  const [a, b] = [own(doc), own(site)]
  const turn = weekOf(date, anchor)
  if (a && b && a !== b) return turn ?? a
  if (a || b) return a ?? b
  const stale = [doc, site].find((x) => x.date && x.week)
  return turn ?? (stale ? weekOf(date, { date: stale.date!, week: stale.week! }) : null)
}

/** Какая неделя у даты, если известно, какая была у опорной даты. Недели чередуются. */
export function weekOf(date: string, anchor: { date: string; week: Week } | null): Week | null {
  if (!anchor) return null
  const diff = Math.round((utc(mondayOf(date)).getTime() - utc(mondayOf(anchor.date)).getTime()) / (7 * 86400000))
  return Math.abs(diff) % 2 === 0 ? anchor.week : anchor.week === 'upper' ? 'lower' : 'upper'
}

export const dayName = (date: string): string => DAYS[weekday(date)]
export const dayShort = (date: string): string => DAYS_SHORT[weekday(date)]
/** «8 декабря» */
export const dayMonth = (date: string): string => `${Number(date.slice(8, 10))} ${MONTHS[Number(date.slice(5, 7)) - 1]}`
export const weekName = (w: Week | null): string => (w === 'upper' ? 'верхняя неделя' : w === 'lower' ? 'нижняя неделя' : '')
export const cap = (s: string): string => s.charAt(0).toUpperCase() + s.slice(1)

/** '8:00' → минуты от полуночи. */
export const toMin = (hm: string): number => {
  const [h, m] = hm.split(':').map(Number)
  return h * 60 + m
}
export const fromMin = (min: number): string => `${Math.floor(min / 60)}:${String(min % 60).padStart(2, '0')}`
