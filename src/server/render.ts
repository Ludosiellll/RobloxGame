// Тексты сообщений бота (разметка HTML для Telegram).

import { cap, dayMonth, dayName, minskNow, weekName } from '../core/dates'
import type { DayView, Item } from '../core/day'
import { noFile } from '../core/hints'
import { calm } from '../core/text'

export const esc = (s: string): string => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;')
const plural = (n: number, one: string, few: string, many: string): string => {
  const a = n % 10
  const b = n % 100
  return a === 1 && b !== 11 ? one : a >= 2 && a <= 4 && (b < 12 || b > 14) ? few : many
}
export const pairsWord = (n: number): string => `${n} ${plural(n, 'пара', 'пары', 'пар')}`

const itemLine = (i: Item, withTime: boolean): string => {
  const head = i.mark ? `<b>${esc(i.subject)}</b>` : esc(i.subject)
  const tail = [i.rooms && `ауд. ${esc(i.rooms)}`, esc(i.teachers), i.kind && esc(i.kind), i.week && (i.week === 'upper' ? 'верхняя неделя' : 'нижняя неделя')].filter(Boolean).join(', ')
  let s = (withTime && i.start ? `${i.start}–${i.end}  ` : '') + head + (tail ? ` — ${tail}` : '')
  if (i.mark === 'sub') s += i.was ? `\n   замена вместо: ${esc(i.was)}` : '\n   замена'
  else if (i.mark === 'added') s += '\n   пару поставили'
  else if (i.mark === 'cancelled' && i.was) s += `\n   было: ${esc(i.was)}`
  return s
}

export function statusLine(v: DayView, today: string): string {
  if (v.off) return 'пар нет'
  if (v.notes.length && !v.changed) return 'Обычных пар нет'
  if (v.subs === 'pending') return noFile(v.date, today)
  if (v.subs === 'none') return 'Замен нет'
  return `Замены: ${pairsWord(v.changed)}`
}

/** Расписание группы на день. */
export function dayText(v: DayView, hint = '', today = minskNow().date): string {
  const lines = [`<b>${cap(dayName(v.date))}, ${dayMonth(v.date)}</b>${v.week ? ' · ' + weekName(v.week) : ''}`, `${esc(v.group)} · ${statusLine(v, today)}`]
  if (hint) lines.push('', esc(hint))
  for (const n of v.notes) lines.push('', `<b>${esc(calm(n))}</b>`)
  if (v.off) lines.push('', `${v.off}, пар нет.`)
  else if (!v.notes.length && !v.pairs.length) lines.push('', 'Пар нет.')
  for (const p of v.pairs) {
    const split = p.items.length > 1 && p.items.some((i) => i.start !== p.start || i.end !== p.end)
    lines.push('', `${p.n} пара${p.start && !split ? ` · ${p.start}–${p.end}` : ''}`)
    for (const i of p.items) lines.push(itemLine(i, split))
  }
  return lines.join('\n')
}

/** Сообщение о выложенных заменах: только то, что касается группы. */
export function subsText(v: DayView, kind: 'new' | 'again' | 'fix' = 'new'): string {
  const head = `${kind === 'fix' ? 'Уточнение, раньше часть замен была пропущена' : kind === 'again' ? 'Замены изменились' : 'Выложили замены'}: ${dayName(v.date)}, ${dayMonth(v.date)}${v.week ? ' (' + weekName(v.week) + ')' : ''}`
  const warn = v.warn ? '\n\nВ файле есть строки, которые не удалось разобрать, — загляните в сам файл.' : ''
  if (v.subs !== 'yes') return `${head}\n\nДля ${esc(v.group)} замен нет.${warn}`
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
