// Подсказки к дню, на который колледж ещё не выложил замены: практика у группы, долгое молчание сайта.

import { addDays, dayMonth, dayName } from './dates'
import { dayOff } from './holidays'
import type { SubsDoc } from './subs'
import { calm, groupMatches } from './text'

/** Колледж даёт замены не каждый день и всегда накануне. Поэтому в сам день «ещё не выложены» — неправда: их уже не будет. */
export const noFile = (date: string, today: string): string => (date > today ? 'Замены ещё не выложены' : date === today ? 'Замен на сегодня не выкладывали' : 'Замен не выкладывали')

/** Сколько учебных дней подряд без файла похоже на каникулы. Два-три дня без замен — обычное дело (12–15 и 18–21 декабря 2026). */
const QUIET = 7

type Days = Record<string, { doc: SubsDoc }>

/** Пусто, если подсказывать нечего: файл на день есть, день прошёл или выходной. */
export function dayHint(subs: Days, group: string, date: string, today: string): string {
  if (subs[date] || date < today || dayOff(date)) return ''
  const last = Object.keys(subs).filter((d) => d < date).sort().pop()
  if (!last) return ''
  const notes = subs[last].doc.notes.filter((n) => n.groups.some((g) => groupMatches(g, group))).map((n) => calm(n.text))
  if (notes.length && addDays(last, 7) >= date) return `В последних заменах (на ${dayMonth(last)}) у группы стояло: «${notes.join('; ')}». Обычных пар может не быть.`
  // сколько учебных дней до сегодняшнего (вместе с ним) прошло без единого файла
  let quiet = 0
  for (let d = addDays(last, 1); d <= today && quiet < QUIET; d = addDays(d, 1)) if (!dayOff(d)) quiet++
  return quiet >= QUIET ? `Колледж не выкладывал замены с ${dayMonth(last)}. Возможно, сейчас каникулы, — уточните на сайте.` : ''
}

/** «завтра» или «понедельник, 28 декабря» — для фразы «на … замены ещё не выложили». */
export const onDay = (date: string, today: string): string => (date === addDays(today, 1) ? 'завтра' : `${dayMonth(date)} (${dayName(date)})`)
