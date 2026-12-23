// Что сказать про день, на который у нас нет файла замен: не прочитали, сайт лежит, практика, каникулы или просто не выложили.

import { addDays, dayMonth, dayName, fromMin, minskNow, parseRuDate } from './dates'
import type { DayView } from './day'
import { dayOff, nextStudyDay } from './holidays'
import type { SubsDoc } from './subs'
import { calm, groupMatches, pairsWord } from './text'

export interface Unread { title: string; url: string; date: string | null; /** файл не скачивается (а не «скачался, но не прочитался») */ gone?: boolean }
/** Что известно о заменах к этой минуте. */
export interface Known {
  subs: Record<string, { doc: SubsDoc }>
  /** выложенные файлы, которые не удалось прочитать */
  unread?: Unread[]
  /** с какого времени не открывается сайт колледжа; пусто — открывается */
  down?: string | null
}
export interface NoFile {
  kind: '' | 'unread' | 'down' | 'practice' | 'holidays' | 'chat'
  status: string
  hint: string
  /** обычных пар, скорее всего, нет: практика или каникулы */
  doubt?: boolean
  /** ссылка на файл, который не прочитали */
  url?: string
}

export const ASK_CHAT = 'Бывает, что замены висят в колледже, а на сайт их не выложили. Ищите в чате общаги.'
/** Сколько учебных дней подряд без файла похоже на каникулы. Два-три дня без файла на сайте — обычное дело (12–15 и 18–21 декабря 2026). */
const QUIET = 7

/** «с 17:30» — если сегодня, иначе «с 22 декабря». */
export function sinceWhen(at: string, today: string): string {
  const t = minskNow(new Date(at))
  return `с ${t.date === today ? fromMin(t.minutes) : dayMonth(t.date)}`
}
export const downText = (down: string, today: string): string => `Сайт колледжа не открывается ${sinceWhen(down, today)}, поэтому о новых заменах я могу не знать. Ищите в чате общаги.`

/** Срок из объявления прошёл: «с 7 по 11 декабря 2026г. Обучение» — после 11 декабря уже неважно. */
function over(note: string, date: string, near: string): boolean {
  const m = /(?:^|\s)(?:по|до)\s+(\d.*)$/i.exec(note)
  const end = m && parseRuDate(m[1], near).date
  return !!end && end < date
}

/**
 * Файла на день нет. Это не значит, что нет замен: бывает, что они висят в колледже, а на сайт их не выложили.
 * Поэтому говорим только о сайте и никогда не обещаем, что пары будут по расписанию. null — файл есть.
 */
export function noFile(k: Known, group: string, date: string, today: string): NoFile | null {
  if (k.subs[date]) return null
  const status = date > today ? 'Замены ещё не выложены' : date === today ? 'На сайте замен на сегодня нет' : 'На сайте замен не было'
  if (date < today || dayOff(date)) return { kind: '', status, hint: '' }
  const last = Object.keys(k.subs).filter((d) => d < date).sort().pop()
  // сколько учебных дней до сегодняшнего (вместе с ним) прошло без единого файла
  let quiet = 0
  if (last) for (let d = addDays(last, 1); d <= today && quiet < QUIET; d = addDays(d, 1)) if (!dayOff(d)) quiet++
  const holidays = quiet >= QUIET
  // на недели вперёд не загадываем
  const notes = !last || holidays || date > addDays(today, 7) ? [] : k.subs[last].doc.notes.filter((n) => n.groups.some((g) => groupMatches(g, group)) && !over(n.text, date, last)).map((n) => calm(n.text))
  const practice = notes.length ? `В последних заменах (на ${dayMonth(last!)}) у группы стояло: «${notes.join('; ')}». Обычных пар может не быть.` : ''
  const doubt = holidays || !!practice
  // дальше ближайшего учебного дня напоминать рано
  const near = date === today || date === nextStudyDay(addDays(today, 1))
  // файл на этот день выложен, пусть и не читается: значит, не каникулы
  const lost = k.unread?.find((u) => u.date === date)
  if (lost) return { kind: 'unread', status: `Замены выложены, но файл не ${lost.gone ? 'открывается' : 'читается'}`, hint: practice, url: lost.url, doubt: !!practice }
  if (k.down && near) return { kind: 'down', status: 'Сайт колледжа не открывается', hint: practice || downText(k.down, today), doubt }
  if (holidays) return { kind: 'holidays', status, hint: `На сайте нет новых замен с ${dayMonth(last!)}. Возможно, сейчас каникулы. Если нет, ищите замены в чате общаги.`, doubt }
  if (practice) return { kind: 'practice', status, hint: practice, doubt }
  return near ? { kind: 'chat', status, hint: ASK_CHAT } : { kind: '', status, hint: '' }
}

/** Есть ли замены — одной строкой, одинаково в боте и приложении. */
export function dayStatus(v: DayView, none: NoFile | null): string {
  if (v.subs === 'pending') return none?.status ?? ''
  if (v.notes.length && !v.changed) return 'Обычных пар нет'
  if (v.subs === 'yes') return `Замены: ${pairsWord(v.changed)}`
  return v.warn ? 'Замен не нашлось, но файл прочитан не весь' : 'Замен нет'
}

/** «завтра» или «понедельник, 28 декабря» — для фразы «на … замены ещё не выложили». */
export const onDay = (date: string, today: string): string => (date === addDays(today, 1) ? 'завтра' : `${dayMonth(date)} (${dayName(date)})`)
