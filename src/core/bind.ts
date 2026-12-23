// Замены привязываются к группам из расписания: «1 курс» раскрывается в группы курса, а строка с неизвестной группой не теряется молча.

import type { SubRow, SubsDoc } from './subs'
import { groupMatches } from './text'
import type { Timetable } from './timetable'

const courseOf = (s: string): number | null => {
  const m = /^(\d)\s*[-–—−]?\s*(?:й\s*)?курс$/i.exec(s.trim())
  return m ? Number(m[1]) : null
}

export function bindGroups(doc: SubsDoc, tt: Timetable): SubsDoc {
  const inCourse = (n: number): string[] => tt.groups.filter((g) => tt.courses?.[g] === n)
  const rows: SubRow[] = []
  const unparsed = [...doc.unparsed]
  for (const r of doc.rows) {
    const course = courseOf(r.group)
    if (course !== null) {
      const groups = inCourse(course)
      if (groups.length) {
        for (const g of groups) rows.push({ ...r, group: g })
        continue
      }
    } else if (tt.groups.some((g) => groupMatches(r.group, g))) {
      rows.push(r)
      continue
    }
    unparsed.push([r.group, r.pairRaw, r.room, r.subject, r.teacher].filter(Boolean).join(' · '))
  }
  const notes = doc.notes.map((n) => ({ ...n, groups: n.groups.flatMap((g) => { const c = courseOf(g); return c === null ? [g] : inCourse(c) }) }))
  return { ...doc, rows, notes, unparsed }
}
