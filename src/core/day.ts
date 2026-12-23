// Расписание группы на конкретный день: обычное расписание с учётом недели и наложенные на него замены.

import { fromMin, toMin, weekday, type Week } from './dates'
import { dayOff } from './holidays'
import type { SubRow, SubsDoc } from './subs'
import { groupMatches, mayConcern } from './text'
import type { Lesson, Timetable } from './timetable'

export interface Item {
  subject: string
  teachers: string
  rooms: string
  start: string
  end: string
  /** 'sub' — замена, 'added' — пару поставили, 'cancelled' — пары не будет, '' — по расписанию */
  mark: '' | 'sub' | 'added' | 'cancelled'
  /** что было по расписанию */
  was: string
  /** пометка из файла замен: «лабораторная», «курсовой проект» */
  kind: string
  /** если неделя неизвестна: на какой неделе бывает эта пара */
  week: '' | Week
}
export interface ViewPair { n: number; start: string; end: string; items: Item[] }
export interface DayView {
  group: string
  date: string
  week: Week | null
  pairs: ViewPair[]
  /** объявления для группы: практика и подобное. Если есть — обычных пар нет */
  notes: string[]
  /** 'yes' — замены для группы есть, 'none' — файл выложен, но группы в нём нет, 'pending' — файла на этот день нет */
  subs: 'yes' | 'none' | 'pending'
  changed: number
  /** в файле есть непонятые строки, которые могут касаться этой группы: стоит открыть сам файл */
  warn: boolean
  /** выходной или праздник («Воскресенье», «Новый год»); пусто — учебный день */
  off: string
}

const KIND: Record<string, string> = { лр: 'лабораторная', кп: 'курсовой проект', пз: 'практическое занятие' }
const join = (xs: string[]): string => xs.join(', ')

export function dayView(tt: Timetable, group: string, date: string, week: Week | null, doc: SubsDoc | null): DayView {
  const wd = weekday(date)
  const idx = wd - 1 // пн = 0
  const out: DayView = { group, date, week, pairs: [], notes: [], subs: doc ? 'none' : 'pending', changed: 0, warn: !!doc?.unparsed?.some((line) => mayConcern(line, group, tt.groups)), off: doc ? '' : dayOff(date) }
  const rows = doc ? doc.rows.filter((r) => groupMatches(r.group, group)) : []
  if (doc) out.notes = doc.notes.filter((n) => n.groups.some((g) => groupMatches(g, group))).map((n) => n.text)
  if (rows.length || out.notes.length) out.subs = 'yes'
  // в праздник пар нет; но если колледж выложил файл на этот день, значит, учатся
  if (out.off || idx < 0 || idx > 5) return out
  // объявление (практика, выезд) отменяет обычные пары; строки замен для группы при этом остаются
  const base = out.notes.length ? [] : (tt.days[group]?.[idx] ?? [])
  const bells = tt.bells[idx] ?? []
  const numbers = [...new Set([...base.map((p) => p.n), ...rows.map((r) => r.n)])].sort((a, b) => a - b)
  for (const n of numbers) {
    const bell = bells.find((b) => b.n === n)
    const start = bell?.start ?? ''
    const end = bell?.end ?? ''
    const halves: [string, string][] = start ? [[start, fromMin(toMin(start) + 45)], [fromMin(toMin(end) - 45), end]] : [['', ''], ['', '']]
    const lessons = (base.find((p) => p.n === n)?.lessons ?? []).filter((l) => l.week === 'both' || week === null || l.week === week)
    const plain = (l: Lesson, s: string, e: string): Item => ({ subject: l.subject, teachers: join(l.teachers), rooms: join(l.rooms), start: s, end: e, mark: '', was: '', kind: '', week: week === null && l.week !== 'both' ? l.week : '' })
    const fromSub = (r: SubRow, s: string, e: string): Item => {
      const had = lessons.filter((l) => r.half === 0 || l.part === 'full' || l.part === (r.half === 1 ? 'first' : 'second'))
      const planned = [...new Set(had.map((l) => l.subject))].join(' и ')
      return {
        subject: r.subject || 'Пары нет',
        teachers: r.teacher,
        rooms: r.room,
        start: s,
        end: e,
        // «кого заменяет» пусто, но по расписанию пара была — это всё равно замена
        mark: !r.subject ? 'cancelled' : r.oldSubject || had.length ? 'sub' : 'added',
        was: [r.oldSubject || (r.subject ? '' : planned), r.oldTeacher].filter(Boolean).join(', '),
        kind: KIND[r.kind] ?? r.kind,
        week: '',
      }
    }
    const mine = rows.filter((r) => r.n === n)
    const whole = mine.filter((r) => r.half === 0)
    const items: Item[] = []
    const halved = mine.some((r) => r.half !== 0)
    if (whole.length && !halved) for (const r of whole) items.push(fromSub(r, start, end))
    else if (whole.length) {
      // на пару есть и общая строка, и строка на половину: половина без своей строки берёт общую
      for (const h of [1, 2] as const) {
        const own = mine.filter((r) => r.half === h)
        for (const r of own.length ? own : whole) items.push(fromSub(r, ...halves[h - 1]))
      }
    } else {
      for (const h of [1, 2] as const) {
        const [s, e] = halves[h - 1]
        const subs = mine.filter((r) => r.half === h)
        if (subs.length) for (const r of subs) items.push(fromSub(r, s, e))
        else if (mine.length) {
          // вторая половина пары остаётся по расписанию
          for (const l of lessons) if (l.part === 'full' || l.part === (h === 1 ? 'first' : 'second')) items.push(plain(l, s, e))
        }
      }
      if (!mine.length) for (const l of lessons) items.push(l.part === 'full' ? plain(l, start, end) : plain(l, ...halves[l.part === 'first' ? 0 : 1]))
    }
    if (items.length) out.pairs.push({ n, start, end, items })
  }
  out.changed = out.pairs.reduce((a, p) => a + (p.items.some((i) => i.mark) ? 1 : 0), 0)
  return out
}
