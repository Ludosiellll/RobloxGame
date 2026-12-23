// Тексты сообщений бота (разметка HTML для Telegram).

import { cap, dayMonth, dayName, weekName } from '../core/dates'
import type { DayView, Item } from '../core/day'
import { dayStatus, type NoFile } from '../core/hints'
import { calm, pairsWord } from '../core/text'

export { pairsWord }

export const esc = (s: string): string => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;')
const itemLine = (i: Item, withTime: boolean): string => {
  const head = i.mark ? `<b>${esc(i.subject)}</b>` : esc(i.subject)
  const tail = [i.rooms && `ауд. ${esc(i.rooms)}`, esc(i.teachers), i.kind && esc(i.kind), i.week && (i.week === 'upper' ? 'верхняя неделя' : 'нижняя неделя')].filter(Boolean).join(', ')
  let s = (withTime && i.start ? `${i.start}–${i.end}  ` : '') + head + (tail ? ` — ${tail}` : '')
  if (i.mark === 'sub') s += i.was ? `\n   замена вместо: ${esc(i.was)}` : '\n   замена'
  else if (i.mark === 'added') s += '\n   пару поставили'
  else if (i.mark === 'cancelled' && i.was) s += `\n   было: ${esc(i.was)}`
  return s
}

const warnText = (url?: string): string => `Часть строк в файле не удалось разобрать, загляните в него сами${url ? `:\n${esc(url)}` : '.'}`

/** Расписание группы на день. none — что известно, когда файла на этот день нет; url — файл замен. */
export function dayText(v: DayView, none: NoFile | null = null, url?: string): string {
  const lines = [`<b>${cap(dayName(v.date))}, ${dayMonth(v.date)}</b>${v.week ? ' · ' + weekName(v.week) : ''}`, `${esc(v.group)} · ${v.off ? 'пар нет' : dayStatus(v, none)}`]
  if (none?.url) lines.push('', `Откройте файл сами:\n${esc(none.url)}`)
  if (none?.hint) lines.push('', esc(none.hint))
  if (v.warn) lines.push('', warnText(url))
  for (const n of v.notes) lines.push('', `<b>${esc(calm(n))}</b>`)
  if (v.off) lines.push('', `${v.off}, пар нет.`)
  else if (!v.notes.length && !v.pairs.length) lines.push('', 'Пар нет.')
  for (const p of v.pairs) {
    // занятие бывает только в одной половине пары: тогда важно его время, а не время всей пары
    const split = p.items.some((i) => i.start !== p.start || i.end !== p.end)
    lines.push('', `${p.n} пара${p.start && !split ? ` · ${p.start}–${p.end}` : ''}`)
    for (const i of p.items) lines.push(itemLine(i, split))
  }
  return lines.join('\n')
}

/** Сообщение о выложенных заменах: только то, что касается группы. */
export function subsText(v: DayView, kind: 'new' | 'again' | 'fix' = 'new', url?: string): string {
  const head = `${kind === 'fix' ? 'Уточнение, раньше часть замен была пропущена' : kind === 'again' ? 'Замены изменились' : 'Выложили замены'}: ${dayName(v.date)}, ${dayMonth(v.date)}${v.week ? ' (' + weekName(v.week) + ')' : ''}`
  const warn = v.warn ? `\n\n${warnText(url)}` : ''
  if (v.subs !== 'yes') return `${head}\n\n${v.warn ? `Замен для ${esc(v.group)} в файле не нашлось, но прочитан он не весь.` : `Для ${esc(v.group)} замен нет.`}${warn}`
  const lines = [head, '', !v.changed ? `<b>${esc(v.group)}</b>` : `<b>${esc(v.group)}</b> — ${pairsWord(v.changed)}`]
  for (const n of v.notes) lines.push(esc(calm(n)))
  for (const p of v.pairs) {
    const marked = p.items.filter((i) => i.mark)
    if (!marked.length) continue
    const split = marked.some((i) => i.start !== p.start || i.end !== p.end)
    lines.push('', `${p.n} пара${p.start && !split ? ` · ${p.start}–${p.end}` : ''}`)
    for (const i of marked) lines.push(itemLine(i, split))
  }
  return lines.join('\n') + warn
}
