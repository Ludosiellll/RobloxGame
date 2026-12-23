// Замены привязываются к группам из расписания: «1 курс» раскрывается в группы курса, опечатка в названии исправляется,
// а строка или объявление с неизвестной группой не теряется молча.

import type { SubNote, SubRow, SubsDoc } from './subs'
import { findGroup } from './text'
import type { Timetable } from './timetable'

const courseOf = (s: string): number | null => {
  const m = /^(\d)\s*[-–—−]?\s*(?:й\s*)?курс$/i.exec(s.trim())
  return m ? Number(m[1]) : null
}

export function bindGroups(doc: SubsDoc, tt: Timetable): SubsDoc {
  /** группы расписания, которые имелись в виду; пусто — таких нет */
  const resolve = (name: string): string[] => {
    if (name === '*') return tt.groups
    const course = courseOf(name)
    if (course !== null) return tt.groups.filter((g) => tt.courses?.[g] === course)
    const found = findGroup(name, tt.groups)
    return found ? [found] : []
  }
  const rows: SubRow[] = []
  const notes: SubNote[] = []
  const unparsed = [...doc.unparsed]
  for (const r of doc.rows) {
    const groups = resolve(r.group)
    for (const g of groups) rows.push({ ...r, group: g })
    if (!groups.length) unparsed.push([r.group, r.pairRaw, r.room, r.subject, r.teacher].filter(Boolean).join(' · '))
  }
  for (const n of doc.notes) {
    const groups: string[] = []
    for (const name of n.groups) {
      const found = name === '*' ? ['*'] : resolve(name)
      groups.push(...found)
      if (!found.length) unparsed.push(`${name} · ${n.text}`)
    }
    if (groups.length) notes.push({ ...n, groups })
  }
  return { ...doc, rows, notes, unparsed }
}
