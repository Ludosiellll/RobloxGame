// Приложение с расписанием: открывается внутри Telegram и как обычная страница.
// Данные (расписание и замены) приходят с сервера; расписание на день считается здесь же, теми же функциями, что и у бота.

import './styles.css'
import { addDays, cap, dayMonth, dayName, dayShort, fromMin, minskNow, mondayOf, toMin, validIso, weekName, weekOf, weekday, type Week } from '../core/dates'
import { dayView, type DayView, type Item, type ViewPair } from '../core/day'
import { ASK_CHAT, dayStatus, downText, noFile, onDay, type Known, type NoFile, type Unread } from '../core/hints'
import { nextStudyDay } from '../core/holidays'
import type { SubsDoc } from '../core/subs'
import { calm, groupMatches } from '../core/text'
import type { Timetable } from '../core/timetable'

const API = 'https://uqgmrekwgafdmcnknqlr.supabase.co/functions/v1/sched'

interface Data {
  timetable: Timetable | null
  timetableUrl: string | null
  subs: Record<string, { doc: SubsDoc; url: string; publishedAt: string | null }>
  /** выложенные замены, которые сервер не смог прочитать */
  unread?: Unread[]
  /** с какого времени не открывается сайт колледжа */
  down?: string | null
  anchor: { date: string; week: Week } | null
  today: string
}
type Tab = 'day' | 'week' | 'subs' | 'bells'
/** at — когда данные последний раз пришли с сервера; chosen — в какой день человек выбрал показанную дату */
interface State { data: Data | null; at: number; error: boolean; group: string | null; date: string; chosen: string; tab: Tab; all: boolean; picking: boolean; follow: boolean }

const params = new URLSearchParams(location.search)
/** Память устройства; если она запрещена или переполнена — хотя бы до закрытия приложения. */
const memory = new Map<string, string>()
const store = {
  get(k: string): string | null {
    if (memory.has(k)) return memory.get(k)!
    try { return localStorage.getItem(k) } catch { return null }
  },
  set(k: string, v: string): void {
    try {
      localStorage.setItem(k, v)
      memory.delete(k)
    } catch { memory.set(k, v) }
  },
}
/** время можно подменить в адресе (?now=2026-12-08T10:20) — для проверок */
const clock = (): { date: string; minutes: number } => {
  const fake = params.get('now')
  if (fake && /^\d{4}-\d\d-\d\dT\d\d:\d\d$/.test(fake)) return { date: fake.slice(0, 10), minutes: toMin(fake.slice(11)) }
  return minskNow()
}
/** День, который показывается сам: сегодня, а в воскресенье — следующий учебный. */
const currentDay = (): string => {
  const today = clock().date
  return weekday(today) === 0 ? nextStudyDay(today) : today
}
const asked = params.get('d')
/** День из адреса; кнопка старого сообщения ведёт на прошедший день — тогда открывается сегодняшний. */
const startDate = (): string => (asked && validIso(asked) && asked >= clock().date ? asked : currentDay())
/** Сохранённые или присланные данные годятся, только если в них расписание нужного вида. */
const usable = (d: unknown): d is Data => {
  const t = (d as Data | null)?.timetable
  return !!t && Array.isArray(t.groups) && t.groups.length > 0 && typeof t.days === 'object' && Array.isArray(t.bells) && t.bells.length === 6 && typeof (d as Data).subs === 'object'
}
const cached = ((): Data | null => {
  try {
    const d: unknown = JSON.parse(store.get('sched.data') ?? 'null')
    return usable(d) ? d : null
  } catch { return null }
})()
// группа из адреса (так открывали прежние кнопки бота) нужна только тому, кто ещё не выбирал свою:
// иначе старая кнопка возвращала бы группу, которую человек уже сменил
if (params.get('g') && !store.get('sched.group')) store.set('sched.group', params.get('g')!)
const state: State = { data: cached, at: Number(store.get('sched.at')) || 0, error: false, group: store.get('sched.group') || params.get('g'), date: startDate(), chosen: clock().date, tab: 'day', all: false, picking: false, follow: startDate() === currentDay() }

const root = document.getElementById('app')!
const esc = (s: string): string => s.replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]!)
const dur = (min: number): string => (min >= 60 ? `${Math.floor(min / 60)} ч${min % 60 ? ` ${min % 60} мин` : ''}` : `${min} мин`)

/** Неделя дня: из файла замен на этот день, иначе по чередованию от последнего файла. */
const weekAt = (date: string): Week | null => state.data?.subs[date]?.doc.week ?? weekOf(date, state.data?.anchor ?? null)
/** Есть ли выбранная группа в загруженном расписании. Если нет, группа не забывается: данные на телефоне могли устареть. */
const known = (): boolean => !!state.group && !!state.data?.timetable?.groups.includes(state.group)
/** Можно ли верить, что нового файла нет: данные свежие, ещё запрашиваются или связи нет. */
const trust = (): 'yes' | 'checking' | 'offline' => (state.error ? 'offline' : Date.now() - state.at > 5 * 60000 ? 'checking' : 'yes')
const UNSURE = { checking: 'Проверяю замены…', offline: 'Нет связи: есть ли замены, неизвестно' }
/** Что сказать про день без файла. Без свежих данных не утверждаем, что замен нет: их могли выложить только что. */
function noneFor(date: string): NoFile | null {
  const d = state.data
  if (!d || !state.group) return null
  const today = clock().date
  const none = noFile(d as Known, state.group, date, today)
  if (!none) return null
  if (date < addDays(today, -6)) return { kind: '', status: 'Замены за прошлые недели не хранятся', hint: '' }
  const t = trust()
  if (t === 'yes' || date < today || none.kind === 'unread') return none
  // пока идёт проверка, «ищите в чате» остаётся: это верно в любом случае, и список не прыгает
  const keep = none.kind === 'practice' || (t === 'checking' && none.kind === 'chat')
  return { kind: keep ? none.kind : '', status: UNSURE[t], hint: keep ? none.hint : '', doubt: none.doubt }
}

function view(date: string): DayView | null {
  const d = state.data
  if (!d?.timetable || !state.group || !known()) return null
  return dayView(d.timetable, state.group, date, weekAt(date), d.subs[date]?.doc ?? null)
}
const statusText = (v: DayView): string => (v.off ? 'Выходной' : dayStatus(v, noneFor(v.date)))

function published(date: string, unclear: boolean): string {
  const s = state.data?.subs[date]
  if (!s) return ''
  let when = ''
  if (s.publishedAt) {
    const t = new Date(new Date(s.publishedAt).getTime() + 3 * 3600000)
    const day = t.toISOString().slice(0, 10)
    const today = clock().date
    when = `${day === today ? 'сегодня' : day === addDays(today, -1) ? 'вчера' : dayMonth(day)} в ${fromMin(t.getUTCHours() * 60 + t.getUTCMinutes())}`
  }
  const warn = unclear ? ' В файле есть строки, которые не удалось разобрать, — загляните в него.' : ''
  return `<p class="foot">Замены выложены${when ? ' ' + when : ''}.${warn} <a href="${esc(s.url)}" target="_blank" rel="noopener">Открыть файл</a></p>`
}

// ---------- день ----------

const noteOf = (i: Item): string => (i.mark === 'sub' ? (i.was ? `Замена вместо: ${esc(i.was)}` : 'Замена') : i.mark === 'added' ? 'Пару поставили' : i.mark === 'cancelled' ? (i.was ? `Было: ${esc(i.was)}` : 'Отменена') : '')
function itemHtml(i: Item, p: ViewPair): string {
  const split = i.start !== p.start || i.end !== p.end
  const meta = [split && i.start ? `${i.start}–${i.end}` : !split && i.start ? `${i.start}–${i.end}` : '', esc(i.teachers), esc(i.kind), i.week ? weekName(i.week) : ''].filter(Boolean).join(' · ')
  const note = noteOf(i)
  return `<div class="item"><div class="item-main"><div class="item-title">${esc(i.subject)}</div>${meta ? `<div class="item-meta">${meta}</div>` : ''}${note ? `<div class="item-note">${note}</div>` : ''}</div>${i.rooms ? `<div class="room">${esc(i.rooms)}</div>` : ''}</div>`
}
function pairHtml(p: ViewPair, past: boolean): string {
  const sub = p.items.some((i) => i.mark)
  return `<div class="pair${sub ? ' is-sub' : ''}${past ? ' is-past' : ''}"><div class="num" aria-label="${p.n} пара">${p.n}</div><div class="items">${p.items.map((i) => itemHtml(i, p)).join('')}</div></div>`
}

/** Что сейчас происходит: идёт урок, перерыв до следующего, всё закончилось. У подгрупп бывает два занятия сразу — показываем все. */
function heroHtml(v: DayView): string {
  const now = clock()
  const items = v.pairs.flatMap((p) => p.items.filter((i) => i.start && i.mark !== 'cancelled').map((i) => ({ i, p })))
  if (v.date !== now.date || !items.length) return ''
  const running = items.filter((x) => toMin(x.i.start) <= now.minutes && now.minutes < toMin(x.i.end))
  const ahead = items.filter((x) => toMin(x.i.start) > now.minutes)
  const first = Math.min(...ahead.map((x) => toMin(x.i.start)))
  const list = running.length ? running : ahead.filter((x) => toMin(x.i.start) === first)
  // у пары без времени звонка (пятая и дальше) конец неизвестен — не утверждаем, что день закончился
  if (!list.length) return v.pairs.some((p) => !p.start) ? '' : `<section class="hero"><div class="hero-top"><span>Пары на сегодня закончились</span></div></section>`
  const { i, p } = list[0]
  // у одних занятие на всю пару, у других на половину: полоса показывает всю пару
  const same = list.every((x) => x.i.start === i.start && x.i.end === i.end)
  const [from, to] = same ? [i.start, i.end] : [p.start, p.end]
  const start = toMin(from)
  const end = toMin(to)
  const one = list.length === 1
  const label = running.length ? `Сейчас · ${p.n}-я пара` : `Дальше · ${p.n}-я пара через ${dur(first - now.minutes)}`
  const cards = list.map(({ i: x }) => {
    const was = x.mark === 'sub' && x.was ? `вместо: ${esc(x.was.split(',')[0])}` : ''
    const mark = one ? was : x.mark === 'added' ? 'пару поставили' : x.mark === 'sub' ? `замена${was ? ' ' + was : ''}` : ''
    const sub = [same ? '' : `${x.start}–${x.end}`, esc(x.teachers), mark].filter(Boolean).join(' · ')
    return `<div class="hero-main"><div><div class="hero-title">${esc(x.subject)}</div>${sub ? `<div class="hero-sub">${sub}</div>` : ''}</div>${x.rooms ? `<div class="hero-room"><small>аудитория</small><b>${esc(x.rooms)}</b></div>` : ''}</div>`
  }).join('')
  const done = ((now.minutes - start) / (end - start)) * 100
  const bar = running.length
    ? `<div><div class="bar" role="progressbar" aria-valuemin="0" aria-valuemax="100" aria-valuenow="${Math.round(done)}"><i style="width:${done.toFixed(1)}%"></i></div><div class="bar-text"><span>${from}</span><span>до звонка ${dur(end - now.minutes)}</span><span>${to}</span></div></div>`
    : `<div class="bar-text"><span>${from}–${to}</span></div>`
  return `<section class="hero is-on${one ? '' : ' is-many'}"><div class="hero-top"><span>${label}</span>${one && i.mark ? `<span class="tag">${i.mark === 'added' ? 'поставили' : 'замена'}</span>` : ''}</div>${cards}${bar}</section>`
}

function stripHtml(): string {
  const today = clock().date
  const mon = mondayOf(state.date)
  const cells = [0, 1, 2, 3, 4, 5].map((k) => {
    const d = addDays(mon, k)
    const v = view(d)
    const dot = v && v.subs === 'yes' ? `<span class="dot" role="img" aria-label="есть замены"></span>` : ''
    return `<button data-date="${d}" class="${d === state.date ? 'is-on' : ''}${d === today ? ' is-today' : ''}"${d === state.date ? ' aria-current="date"' : ''}>${dayShort(d)}<b>${Number(d.slice(8))}</b>${dot}</button>`
  })
  return `<div class="strip"><button class="nav" data-date="${addDays(mon, -7)}" aria-label="Прошлая неделя">‹</button>${cells.join('')}<button class="nav" data-date="${addDays(mon, 7)}" aria-label="Следующая неделя">›</button></div>`
}

const notesHtml = (v: DayView): string => v.notes.map((n) => `<div class="note-block">${esc(calm(n))}</div>`).join('')

function dayHtml(): string {
  const v = view(state.date)
  if (!v) return ''
  const now = clock()
  const none = noneFor(state.date)
  const link = state.data?.subs[state.date]?.url ?? none?.url
  const status = `<div class="status ${v.subs === 'yes' ? 'is-yes' : v.subs === 'pending' ? 'is-wait' : ''}"><span>${statusText(v)}</span>${link ? `<a href="${esc(link)}" target="_blank" rel="noopener">Файл</a>` : ''}</div>`
  const hint = v.off ? '' : none?.hint
  const pairs = v.pairs.map((p) => pairHtml(p, v.date < now.date || (v.date === now.date && !!p.end && toMin(p.end) <= now.minutes))).join('')
  // объявление (практика, сессия) и пары из файла замен бывают в один день: показываем и то и другое
  const body = `${hint ? `<div class="hint">${esc(hint)}</div>` : ''}${notesHtml(v)}${pairs}` || `<div class="empty">${v.off ? `${esc(v.off)}, пар нет.` : 'В этот день пар нет.'}</div>`
  // на практике и в каникулы обычных пар, скорее всего, нет: «сейчас идёт» было бы неправдой
  return `${none?.doubt ? '' : heroHtml(v)}${stripHtml()}${status}<div class="list">${body}</div>${published(state.date, v.warn)}`
}

// ---------- неделя ----------

function weekHtml(): string {
  const mon = mondayOf(state.date)
  const today = clock().date
  const days = [0, 1, 2, 3, 4, 5].map((k) => {
    const d = addDays(mon, k)
    const v = view(d)!
    const notes = v.notes.length ? `<div class="row"><span class="s">${v.notes.map((n) => esc(calm(n))).join('; ')}</span></div>` : ''
    const rows = notes || v.pairs.length
        ? notes + v.pairs.map((p) => p.items.map((i) => `<div class="row${i.mark && i.mark !== 'cancelled' ? ' is-sub' : ''}"><span class="t">${i.start || p.n + ' п.'}</span><span class="s">${esc(i.subject)}${i.week ? `<small>${weekName(i.week)}</small>` : i.mark === 'cancelled' && i.was ? `<small>было: ${esc(i.was)}</small>` : ''}</span><span class="r">${esc(i.rooms)}</span></div>`).join('')).join('')
        : `<div class="row"><span class="s" style="color:var(--dim);font-weight:500">${v.off ? `${esc(v.off)}, пар нет` : 'Пар нет'}</span></div>`
    return `<h2 class="day"><span>${cap(dayName(d))}, ${dayMonth(d)}${d === today ? ' · сегодня' : ''}</span><small class="${v.subs === 'yes' ? 'is-yes' : ''}">${v.off || v.subs === 'pending' ? '' : statusText(v).toLowerCase()}</small></h2><button class="rows" data-date="${d}" data-open="day" aria-label="Открыть ${dayName(d)}">${rows}</button>`
  })
  const w = weekAt(mon)
  // практика или каникулы касаются всех оставшихся дней: говорим об этом один раз, над неделей
  const doubt = [0, 1, 2, 3, 4, 5].map((k) => noneFor(addDays(mon, k))).find((n) => (n?.kind === 'practice' || n?.kind === 'holidays') && n.hint)
  return `<div class="strip"><button class="nav" data-date="${addDays(mon, -7)}" aria-label="Прошлая неделя">‹</button><button data-date="${mon}" style="flex-direction:row;gap:6px;font-size:15px;font-weight:600;color:var(--ink)">${mon.slice(0, 7) === addDays(mon, 5).slice(0, 7) ? `${Number(mon.slice(8))}–` : `${dayMonth(mon)} – `}${dayMonth(addDays(mon, 5))}${w ? ' · ' + weekName(w) : ''}</button><button class="nav" data-date="${addDays(mon, 7)}" aria-label="Следующая неделя">›</button></div>${doubt ? `<div class="hint" style="margin-top:12px">${esc(doubt.hint)}</div>` : ''}${days.join('')}`
}

// ---------- замены ----------

function subsHtml(): string {
  const d = state.data!
  const today = clock().date
  // только сегодняшние и будущие: старые замены не показываются
  const dates = Object.keys(d.subs).filter((x) => x >= today).sort()
  const seg = `<div class="seg"><button data-all="0" class="${state.all ? '' : 'is-on'}">${esc(state.group ?? '')}</button><button data-all="1" class="${state.all ? 'is-on' : ''}">Все группы</button></div>`
  const lost = (d.unread ?? []).filter((u) => !u.date || u.date >= today).map((u) => `<div class="empty" style="margin-top:12px;color:var(--ink)">${esc(u.title || 'Замены')}: файл выложен, но ${u.gone ? 'с сайта он не открывается' : 'прочитать его не получилось'}. <a href="${esc(u.url)}" target="_blank" rel="noopener" style="font-weight:700">Открыть файл</a></div>`).join('')
  // на ближайший учебный день файла нет: почему — сайт лежит, нет связи, каникулы или просто не выложили
  const next = nextStudyDay(addDays(today, 1))
  const none = noneFor(next)
  const t = trust()
  const unsure = t !== 'yes' ? `${UNSURE[t]}${t === 'offline' ? '. Показано то, что загрузилось раньше.' : ''}` : d.down ? downText(d.down, today) : ''
  if (!dates.length) {
    if (lost) return lost
    const why = none?.kind === 'holidays' ? none.hint : `Новых замен на сайте нет. На ${onDay(next, today)} их ещё не выложили. ${none?.hint || ASK_CHAT}`
    return `<div class="empty" style="margin-top:16px">${esc(unsure || why)}</div>`
  }
  const warn = unsure && !d.subs[next] ? `<div class="hint" style="margin-top:12px">${esc(unsure)}</div>` : ''
  const blocks = dates.map((date) => {
    const head = `<h2 class="day"><span>${cap(dayName(date))}, ${dayMonth(date)}${date === today ? ' · сегодня' : ''}</span><small>${weekName(weekAt(date))}</small></h2>`
    if (!state.all) {
      const v = view(date)!
      const marked = v.pairs.filter((p) => p.items.some((i) => i.mark)).map((p) => ({ ...p, items: p.items.filter((i) => i.mark) }))
      const body = notesHtml(v) + marked.map((p) => pairHtml(p, false)).join('') || `<div class="empty">Для ${esc(v.group)} замен ${v.warn ? 'не нашлось, но файл прочитан не весь' : 'нет'}.</div>`
      return `${head}<div class="list" style="margin-top:0">${body}</div>${published(date, v.warn)}`
    }
    const doc = d.subs[date].doc
    const names = [...new Set(doc.rows.map((r) => r.group))]
    /** «Кого заменяет» пусто: была ли пара по расписанию, видно из расписания самой группы. */
    const unnamed = (r: SubsDoc['rows'][number]): string => {
      const g = d.timetable!.groups.find((x) => groupMatches(r.group, x))
      const pair = g && dayView(d.timetable!, g, date, weekAt(date), doc).pairs.find((p) => p.n === r.n)
      const item = pair ? pair.items.find((i) => i.mark && (r.subject ? i.subject === r.subject : i.mark === 'cancelled')) : undefined
      return !r.subject ? (item?.was ? `было: ${esc(item.was)}` : '') : item?.mark === 'sub' ? 'замена' : 'пару поставили'
    }
    const groups = names.map((g) => `<div class="gname">${esc(g)}</div><div class="rows">${doc.rows.filter((r) => r.group === g).map((r) => `<div class="row"><span class="t">${esc(r.pairRaw)}</span><span class="s">${esc(r.subject || 'Пары нет')}<small>${[esc(r.teacher), r.oldSubject ? `${r.subject ? 'вместо' : 'было'}: ${esc(r.oldSubject)}` : unnamed(r)].filter(Boolean).join(' · ')}</small></span><span class="r">${esc(r.room)}</span></div>`).join('')}</div>`)
    const notes = doc.notes.map((n) => `<div class="gname">${esc(n.groups.includes('*') ? 'Все группы' : n.groups.join(', '))}</div><div class="rows"><div class="row"><span class="s">${esc(calm(n.text))}</span></div></div>`)
    const odd = doc.unparsed?.length ? `<div class="gname">Не удалось разобрать</div><div class="rows">${doc.unparsed.map((t) => `<div class="row"><span class="s" style="font-weight:500">${esc(t)}</span></div>`).join('')}</div>` : ''
    return `${head}${groups.join('')}${notes.join('')}${odd}${published(date, false)}`
  })
  return seg + warn + lost + blocks.join('')
}

// ---------- звонки ----------

function bellsHtml(): string {
  const b = state.data!.timetable!.bells
  const table = (title: string, bells: typeof b[number]): string => {
    const rows: string[] = []
    bells.forEach((x, k) => {
      const a = toMin(x.start)
      const e = toMin(x.end)
      rows.push(`<div class="row"><span class="t">${x.n}</span><span class="s">${x.start}–${fromMin(a + 45)}<small>второй урок ${fromMin(e - 45)}–${x.end}</small></span><span class="r">${x.start}–${x.end}</span></div>`)
      const next = bells[k + 1]
      if (next && toMin(next.start) - e >= 20) rows.push(`<div class="row"><span class="t"></span><span class="s" style="font-weight:500;color:var(--dim)">Обед ${x.end}–${next.start}</span></div>`)
    })
    return `<h2 class="day"><span>${title}</span></h2><div class="rows">${rows.join('')}</div>`
  }
  const src = state.data!.timetableUrl
  return table('Понедельник — пятница', b[0]) + table('Суббота', b[5]) + (src ? `<p class="foot">Основное расписание колледжа: <a href="${esc(src)}" target="_blank" rel="noopener">файл Excel</a></p>` : '')
}

// ---------- оболочка ----------

const ICON: Record<Tab, string> = {
  day: '<rect x="3" y="4" width="16" height="15" rx="4" fill="currentColor" stroke="none"/>',
  week: '<path d="M4 6h14M4 11h14M4 16h14"/>',
  subs: '<path d="M5 8h11l-3-3M17 14H6l3 3"/>',
  bells: '<circle cx="11" cy="11" r="7.5"/><path d="M11 7v4l2.5 2"/>',
}
const TABS: [Tab, string][] = [['day', 'День'], ['week', 'Неделя'], ['subs', 'Замены'], ['bells', 'Звонки']]

function sheetHtml(): string {
  const groups = state.data?.timetable?.groups ?? []
  return `<div class="sheet" data-close="1"><div role="dialog" aria-modal="true" aria-label="Выбор группы"><h2>Ваша группа</h2><p>${identity() ? 'Расписание, замены и уведомления бота будут для неё.' : 'Расписание и замены будут показаны для неё.'}</p><div class="groups">${groups.map((g) => `<button data-group="${esc(g)}" class="${g === state.group ? 'is-on' : ''}">${esc(g)}</button>`).join('')}</div></div></div>`
}

function render(): void {
  const d = state.data
  if (!d) {
    root.innerHTML = `<main><div class="top"><div><h1>Расписание</h1><p>${state.error ? 'Не удалось загрузить. Проверьте интернет — попробую ещё раз сам.' : 'Загружаю…'}</p></div></div>${state.error ? '' : '<div class="skeleton"></div>'}</main>`
    return
  }
  const needGroup = !known()
  const title = state.tab === 'day' ? cap(dayName(state.date)) : state.tab === 'week' ? 'Неделя' : state.tab === 'subs' ? 'Замены' : 'Звонки'
  const w = weekAt(state.date)
  const offline = state.error ? ' · нет связи, данные могли устареть' : ''
  const sub = state.tab === 'day' ? `${dayMonth(state.date)}${w ? ' · ' + weekName(w) : ''}${offline}` : state.tab === 'subs' ? `только сегодня и дальше${offline}` : state.tab === 'week' ? offline.slice(3) : state.tab === 'bells' ? 'пары по два урока по 45 минут' : ''
  const body = needGroup ? '' : state.tab === 'day' ? dayHtml() : state.tab === 'week' ? weekHtml() : state.tab === 'subs' ? subsHtml() : bellsHtml()
  const keep = document.scrollingElement?.scrollTop ?? 0
  // что было в фокусе и как прокручен список групп — чтобы перерисовка не сбивала
  const f = document.activeElement instanceof HTMLElement ? document.activeElement.dataset : null
  const focus = f ? (['tab', 'date', 'group', 'all', 'pick'] as const).map((k) => (f[k] !== undefined ? `[data-${k}="${CSS.escape(f[k]!)}"]` : '')).find(Boolean) : ''
  const sheetScroll = root.querySelector('.sheet > div')?.scrollTop ?? 0
  root.innerHTML = `<div class="top"><div><h1>${title}</h1>${sub ? `<p>${sub}</p>` : ''}</div><button class="group" data-pick="1">${esc(needGroup ? 'Группа' : state.group!)}</button></div><main>${body}</main><nav class="tabs" aria-label="Разделы"><div>${TABS.map(([id, name]) => `<button data-tab="${id}" class="${state.tab === id ? 'is-on' : ''}"${state.tab === id ? ' aria-current="page"' : ''}><svg viewBox="0 0 22 22" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${ICON[id]}</svg>${name}</button>`).join('')}</div></nav>${needGroup || state.picking ? sheetHtml() : ''}`
  if (document.scrollingElement) document.scrollingElement.scrollTop = keep
  const sheet = root.querySelector('.sheet > div')
  if (sheet) sheet.scrollTop = sheetScroll
  if (focus) root.querySelector<HTMLElement>(focus)?.focus({ preventScroll: true })
}

root.addEventListener('click', (e) => {
  const el = (e.target as HTMLElement).closest<HTMLElement>('[data-tab],[data-date],[data-group],[data-pick],[data-all],[data-close]')
  if (!el) return
  const ds = el.dataset
  if (ds.close) {
    // щелчок по затемнению закрывает выбор группы, если группа уже выбрана
    if (e.target !== el || !known()) return
    state.picking = false
  } else if (ds.group) {
    state.group = ds.group
    state.picking = false
    store.set('sched.group', ds.group)
    picks++
    remember(ds.group)
    void syncGroup()
  } else if (ds.pick) state.picking = true
  else if (ds.all) state.all = ds.all === '1'
  else if (ds.tab) {
    state.tab = ds.tab as Tab
    window.scrollTo(0, 0)
  } else if (ds.date) {
    state.date = ds.date
    state.chosen = clock().date
    state.follow = ds.date === currentDay()
    if (ds.open) {
      state.tab = 'day'
      window.scrollTo(0, 0)
    }
  }
  safeRender()
})
document.addEventListener('keydown', (e) => {
  if (e.key === 'Escape' && state.picking && known()) {
    state.picking = false
    safeRender()
  }
})

/** Запрос к серверу с двумя повторами: он изредка отвечает ошибкой, когда просыпается. */
async function request(path: string, init: () => RequestInit): Promise<Response> {
  for (let left = 2; ; left--) {
    try {
      const res = await fetch(API + path, { ...init(), signal: typeof AbortSignal.timeout === 'function' ? AbortSignal.timeout(12000) : undefined })
      // отказ (403 и подобное) повторять бесполезно
      if (res.ok || (res.status >= 400 && res.status < 500)) {
        if (!res.ok) throw Object.assign(new Error(String(res.status)), { final: true })
        return res
      }
      throw new Error(String(res.status))
    } catch (e) {
      if (left <= 0 || (e as { final?: boolean }).final) throw e
      await new Promise((done) => setTimeout(done, 1200))
    }
  }
}

let loading = false
async function load(): Promise<void> {
  if (loading) return
  loading = true
  try {
    const text = await (await request('/data', () => ({ cache: 'no-store' }))).text()
    const data: unknown = JSON.parse(text)
    if (!usable(data)) throw new Error('пусто')
    const changed = store.get('sched.data') !== text || trust() !== 'yes'
    state.data = data
    state.error = false
    state.at = Date.now()
    store.set('sched.at', String(state.at))
    store.set('sched.data', text)
    if (changed || !root.firstChild) safeRender()
    // связь есть: самое время отправить выбор, который не дошёл
    if (pending() && !flying.size) void syncGroup()
  } catch {
    const was = state.error
    state.error = true
    if (!was) safeRender()
  } finally {
    loading = false
  }
}

type TgApp = { initData?: string; ready(): void; expand(): void; setHeaderColor?(c: string): void; setBackgroundColor?(c: string): void }
const tgApp = (): TgApp | undefined => (window as unknown as { Telegram?: { WebApp?: TgApp } }).Telegram?.WebApp

/**
 * Чем подтвердить, кто открыл приложение: подписью Telegram или ключом из кнопки бота.
 * Открытое кнопкой под полем ввода приложение Telegram не подписывает, поэтому бот кладёт в её адрес свой ключ.
 */
function identity(): { initData: string } | { key: string } | null {
  const initData = tgApp()?.initData
  const key = params.get('u')
  return initData ? { initData } : key ? { key } : null
}
/** Выбор, о котором бот ещё не знает. at — когда сделан; sent — его уже отправляли; over — id прежних выборов, про которые неизвестно, дошли ли они. */
interface Pick { id: string; group: string; at: number; sent: boolean; over: string[] }
function pending(): Pick | null {
  const raw = store.get('sched.push')
  if (!raw) return null
  let p: Partial<Pick> | null
  // прежние версии записывали просто группу или не записывали время
  try { p = JSON.parse(raw) as Partial<Pick> | null } catch { p = { group: raw } }
  if (typeof p?.group !== 'string') return null
  const at = Number(p.at) || Date.now()
  return { id: typeof p.id === 'string' ? p.id : String(at), group: p.group, at, sent: !!p.sent, over: Array.isArray(p.over) ? p.over : [] }
}
const keepPick = (p: Pick): void => store.set('sched.push', JSON.stringify(p))
function remember(group: string): void {
  const was = pending()
  const at = Date.now()
  keepPick({ id: `${at}.${Math.random().toString(36).slice(2, 8)}`, group, at, sent: false, over: was ? [...was.over, ...(was.sent ? [was.id] : [])].slice(-5) : [] })
}
/** сколько раз группу выбирали: ответ на вопрос, заданный до выбора, уже не важен */
let picks = 0
/** выборы, которые сейчас в пути; overlap — их было несколько сразу, и порядок, в котором они дошли, неизвестен */
const flying = new Set<string>()
let overlap = false
/** пока выбор был в пути, человек возвращался в приложение: в боте группу могли сменить, надо переспросить */
let again = false
/** номера запросов: ответ на прежний вопрос, пришедший после ответа на новый, уже не важен */
let turn = 0
let applied = 0
/**
 * Группа общая для бота и приложения, важнее последний выбор: сервер сравнивает время. Выбрали здесь — сообщаем сразу;
 * не получилось — выбор остаётся в памяти и уйдёт, когда появится связь. Ответ сервера — та группа, которая в силе.
 */
async function syncGroup(): Promise<void> {
  const who = identity()
  if (!who) return // открыто не из Telegram: сообщать некому
  const n = picks
  const pick = pending()
  if (pick) {
    if (flying.has(pick.id)) return void (again = true)
    if (flying.size) overlap = true
    flying.add(pick.id)
    keepPick({ ...pick, sent: true })
  }
  const no = ++turn
  let group: string | null | undefined
  try {
    // без заголовков: тогда браузер не тратит лишний запрос на разрешение, а keepalive доводит дело до конца, даже если приложение закрыли
    const res = await request('/me', () => ({ method: 'POST', keepalive: true, body: JSON.stringify(pick ? { ...who, id: pick.id, group: pick.group, age: Math.max(0, Date.now() - pick.at), over: pick.over } : who) }))
    group = ((await res.json()) as { group: string | null }).group
  } catch { /* без связи группа останется той, что запомнена на устройстве */ }
  if (pick) {
    flying.delete(pick.id)
    if (overlap) {
      if (flying.size) return
      // прежний выбор мог дойти позже нового: повторяем последний
      overlap = false
      return syncGroup()
    }
  }
  if (group === undefined || n !== picks || no < applied) return
  applied = no
  if (pick) store.set('sched.push', '')
  if (group && group !== state.group) {
    state.group = group
    store.set('sched.group', group)
    safeRender()
  } else if (!group && !pick && known()) {
    remember(state.group!)
    return syncGroup()
  }
  if (pick && again) {
    again = false
    return syncGroup()
  }
}
/** Скрипт Telegram грузится отдельно: дожидаемся его недолго. */
function whenTelegram(run: () => void, tries = 100): void {
  if (tgApp()) run()
  else if (tries > 0) setTimeout(() => whenTelegram(run, tries - 1), 150)
}
whenTelegram(() => {
  const app = tgApp()!
  try {
    app.ready()
    app.expand()
    app.setHeaderColor?.('#f1f2f4')
    app.setBackgroundColor?.('#f1f2f4')
  } catch { /* старые версии Telegram не знают части этих функций */ }
  void syncGroup()
})
// ключ из кнопки бота годится и без скрипта Telegram
if (params.get('u')) void syncGroup()
/** Перерисовка, которая не оставит пустой экран: если данные оказались негодными, они сбрасываются и запрашиваются заново. */
function safeRender(): void {
  try {
    render()
  } catch {
    state.data = null
    store.set('sched.data', 'null')
    try { render() } catch { root.textContent = 'Не удалось показать расписание. Обновите страницу.' }
  }
}
/** Наступил новый день: показываем его, если человек не выбирал другой или выбранный с тех пор прошёл. */
function tickDay(): void {
  const today = clock().date
  if (!state.follow && state.date < today && state.date >= state.chosen) state.follow = true
  if (state.follow && state.date !== currentDay()) state.date = currentDay()
}

safeRender()
void load()
// «сейчас идёт» обновляется раз в полминуты; данные — раз в две минуты и при возвращении в приложение
setInterval(() => { if (!document.hidden && !state.picking && known()) { tickDay(); safeRender() } }, 30000)
setInterval(() => { if (!document.hidden) void load() }, 120000)
document.addEventListener('visibilitychange', () => { if (!document.hidden) { tickDay(); void load(); void syncGroup(); safeRender() } })
window.addEventListener('online', () => void load())
