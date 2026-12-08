// Замены из файла Word: одна таблица «группа — пара — аудитория — кто заменяет — кого заменяет».

import { parseRuDate, type Week } from './dates'
import type { DocxText } from './docx'
import { dropNoneParts, isNone, squash } from './text'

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
  /** строки таблицы, которые не удалось понять: их показывают как есть, с просьбой открыть файл */
  unparsed: string[]
}

const PAIR = /^(\d)\s*(?:\/\s*([12]))?\s*\(?([а-яё.]*)\)?$/i
/** несколько пар в одной строке: «1-2», «1,2», «3 и 4» */
const MANY = /^(\d)\s*(?:[-–—−,;]|и)\s*(\d)\s*\(?([а-яё.]*)\)?$/i
const SAME = /^[-–—−]\s*\/{1,2}\s*[-–—−]$/
const GROUP = /^[а-яёa-z]{2,3}\s?\d{1,2}(?:[-–—−]\d{2})?[а-яё]?(?:\/\d)?$/i

export function parseSubs(doc: DocxText, siteTitle = '', today?: string): SubsDoc {
  const title = doc.paragraphs.find((p) => /замен/i.test(p)) ?? siteTitle
  const fromDoc = parseRuDate(title, today)
  const fromSite = parseRuDate(siteTitle, today)
  const out: SubsDoc = { title: squash(title), date: fromDoc.date ?? fromSite.date, week: fromDoc.week ?? fromSite.week, rows: [], notes: [], unparsed: [] }
  let group = ''
  const none = (x: string): string => (isNone(x) ? '' : dropNoneParts(x))
  for (const table of doc.tables) {
    for (const raw of table) {
      const cells = raw.map(squash)
      if (!cells.some((c) => c && !isNone(c))) continue
      // шапка таблицы (в том числе повторённая на новой странице)
      if (/^группа$/i.test(cells[0] ?? '') || cells.some((c) => /^(учебный предмет|ф\.?\s?и\.?\s?о\.?|кто заменяет|кого заменяет)$/i.test(c))) continue
      const first = cells[0] ?? ''
      const sameGroup = SAME.test(first) || first === ''
      const pairCell = (cells[1] ?? '').toLowerCase()
      const one = PAIR.exec(pairCell)
      const many = MANY.exec(pairCell)
      if (cells.length >= 7 && (one || many)) {
        if (!sameGroup) group = first
        if (!group) continue
        const base = { group, pairRaw: cells[1], room: none(cells[2]), subject: none(cells[3]), teacher: none(cells[4]), oldSubject: none(cells[5]), oldTeacher: none(cells[6]) }
        if (one) out.rows.push({ ...base, n: Number(one[1]), half: (one[2] ? Number(one[2]) : 0) as 0 | 1 | 2, kind: one[3].replace(/\./g, '') })
        else if (many) {
          const [a, b] = [Number(many[1]), Number(many[2])]
          const list = /[-–—−]/.test(pairCell) && b > a ? Array.from({ length: b - a + 1 }, (_, k) => a + k) : [a, b]
          for (const n of list) out.rows.push({ ...base, n, half: 0, kind: many[3].replace(/\./g, '') })
        }
        continue
      }
      // объявление на всю группу: «ТЭ13-23, ДП03-24с | ПРЕДДИПЛОМНАЯ ПРАКТИКА»
      const text = cells.slice(1).filter((c) => !isNone(c)).join(' ').replace(/^[-–—−\s]+/, '').trim()
      const everyone = /^(все группы|всем группам|для всех групп)$/i.test(first)
      const names = first.split(/[,;]|\sи\s/).map((g) => g.trim()).filter(Boolean)
      const groups = everyone ? ['*'] : sameGroup ? (group ? [group] : []) : names
      const looksLikeNote = cells.length < 7 && text && groups.length && (everyone || sameGroup || names.every((g) => GROUP.test(g)))
      if (looksLikeNote) {
        if (!sameGroup && !everyone) group = names[names.length - 1]
        out.notes.push({ groups, text })
      } else out.unparsed.push(cells.filter(Boolean).join(' · '))
    }
  }
  return out
}
