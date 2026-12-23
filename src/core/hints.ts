// Подсказки к дню, на который колледж ещё не выложил замены: практика у группы, долгое молчание сайта.

import { addDays, dayMonth, dayName } from './dates'
import { dayOff, nextStudyDay } from './holidays'
import type { SubsDoc } from './subs'
import { calm, groupMatches } from './text'

/**
 * Файла на день нет. Это не значит, что нет замен: бывает, что они висят в колледже, а на сайт их не выложили.
 * Поэтому говорим только о сайте и никогда не обещаем, что пары будут по расписанию.
 */
export const noFile = (date: string, today: string): string => (date > today ? 'Замены ещё не выложены' : date === today ? 'На сайте замен на сегодня нет' : 'На сайте замен не было')
export const ASK_CHAT = 'Бывает, что замены висят в колледже, а на сайт их не выложили. Ищите в чате общаги.'

/** Сколько учебных дней подряд без файла похоже на каникулы. Два-три дня без файла на сайте — обычное дело (12–15 и 18–21 декабря 2026). */
const QUIET = 7

type Days = Record<string, { doc: SubsDoc }>

/** Подсказка к дню без файла замен. Пусто, если файл есть, день прошёл или это выходной. */
export function dayHint(subs: Days, group: string, date: string, today: string): string {
  if (subs[date] || date < today || dayOff(date)) return ''
  const last = Object.keys(subs).filter((d) => d < date).sort().pop()
  if (!last) return ''
  const notes = subs[last].doc.notes.filter((n) => n.groups.some((g) => groupMatches(g, group))).map((n) => calm(n.text))
  if (notes.length && addDays(last, 7) >= date) return `В последних заменах (на ${dayMonth(last)}) у группы стояло: «${notes.join('; ')}». Обычных пар может не быть.`
  // сколько учебных дней до сегодняшнего (вместе с ним) прошло без единого файла
  let quiet = 0
  for (let d = addDays(last, 1); d <= today && quiet < QUIET; d = addDays(d, 1)) if (!dayOff(d)) quiet++
  if (quiet >= QUIET) return `На сайте нет новых замен с ${dayMonth(last)}. Возможно, сейчас каникулы. Если нет, ищите замены в чате общаги.`
  // дальше ближайшего учебного дня напоминать рано
  return date === today || date === nextStudyDay(addDays(today, 1)) ? ASK_CHAT : ''
}

/** «завтра» или «понедельник, 28 декабря» — для фразы «на … замены ещё не выложили». */
export const onDay = (date: string, today: string): string => (date === addDays(today, 1) ? 'завтра' : `${dayMonth(date)} (${dayName(date)})`)
