// Замены из файла Word: одна таблица «группа — пара — аудитория — кто заменяет — кого заменяет».

import { parseRuDate, type Week } from './dates'
import type { DocxText } from './docx'
import { isNone, squash } from './text'

export interface SubRow {
  group: string
  /** как написано в файле: «2», «3/1», «4лр» */
  pairRaw: string
  n: number
  /** 0 — вся пара, 1 и 2 — первый и второй урок по 45 минут */
  half: 0 | 1 | 2
  /** пометка после номера: «лр», «кп» */
  kind: string
  room: string
  subject: string
  teacher: string
  /** что было по расписанию; пусто — пару поставили на свободное место */
  oldSubject: string
  oldTeacher: string
}
export interface SubNote { groups: string[]; text: string }
export interface SubsDoc {
  title: string
  date: string | null
  week: Week | null
  rows: SubRow[]
  /** объявления на всю группу: практика, обучение вне колледжа */
  notes: SubNote[]
}

const PAIR = /^(\d)\s*(?:\/\s*([12]))?\s*([а-яё.]*)$/i

export function parseSubs(doc: DocxText, siteTitle = '', today?: string): SubsDoc {
  const title = doc.paragraphs.find((p) => /замен/i.test(p)) ?? siteTitle
  const fromDoc = parseRuDate(title, today)
  const fromSite = parseRuDate(siteTitle, today)
  const out: SubsDoc = { title: squash(title), date: fromDoc.date ?? fromSite.date, week: fromDoc.week ?? fromSite.week, rows: [], notes: [] }
  let group = ''
  for (const table of doc.tables) {
    for (const raw of table) {
      const cells = raw.map(squash)
      if (!cells.some(Boolean) || /^группа$/i.test(cells[0] ?? '')) continue
      const first = cells[0] ?? ''
      const sameGroup = /^-\s*\/\/\s*-$/.test(first) || first === ''
      const m = PAIR.exec((cells[1] ?? '').toLowerCase())
      if (cells.length >= 7 && m) {
        if (!sameGroup) group = first
        if (!group) continue
        const none = (s: string): string => (isNone(s) ? '' : s)
        out.rows.push({
          group,
          pairRaw: cells[1],
          n: Number(m[1]),
          half: (m[2] ? Number(m[2]) : 0) as 0 | 1 | 2,
          kind: m[3].replace(/\./g, ''),
          room: none(cells[2]),
          subject: none(cells[3]),
          teacher: none(cells[4]),
          oldSubject: none(cells[5]),
          oldTeacher: none(cells[6]),
        })
      } else {
        // объявление: «ТЭ13-23, ДП03-24с | ПРЕДДИПЛОМНАЯ ПРАКТИКА»
        const text = cells.slice(1).filter((c) => !isNone(c)).join(' ').replace(/^[-–—\s]+/, '').trim()
        const groups = sameGroup ? (group ? [group] : []) : first.split(/[,;]/).map((g) => g.trim()).filter(Boolean)
        if (!sameGroup) group = groups[groups.length - 1] ?? group
        if (text && groups.length) out.notes.push({ groups, text })
      }
    }
  }
  return out
}
