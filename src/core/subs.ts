// Замены из файла Word: одна таблица «группа — пара — аудитория — кто заменяет — кого заменяет».

import { minskNow, parseRuDate, pickDate, type Week } from './dates'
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
/** «-//-» и всё, во что оно превращается от опечаток: «-//», «//-», «-/-», кавычки */
const sameAsAbove = (s: string): boolean => isNone(s) || /^[-–—−/\\"'«»”“„\s]+$/.test(s)
/** «нет» вместо предмета или аудитории: пары не будет */
const NO = /^нет(?:\s+пары?)?$/i
const COURSE = /^\d\s*[-–—−]?\s*(?:й\s*)?курс$/i
const GROUP = /^[а-яёa-z]{2,3}\s?\d{1,2}(?:[-–—−]\d{2})?[а-яё]?(?:\/\d)?$/i

export function parseSubs(doc: DocxText, siteTitle = '', today?: string): SubsDoc {
  const title = doc.paragraphs.find((p) => /замен/i.test(p)) ?? siteTitle
  const fromDoc = parseRuDate(title, today)
  const fromSite = parseRuDate(siteTitle, today)
  const out: SubsDoc = { title: squash(title), date: pickDate(title, siteTitle, today ?? minskNow().date), week: fromDoc.week ?? fromSite.week, rows: [], notes: [], unparsed: [] }
  let group = ''
  const none = (x: string): string => (isNone(x) || NO.test(x) ? '' : dropNoneParts(x))
  const plus = (a: string, b: string): string => (!b || a.split(' и ').includes(b) ? a : a ? `${a} и ${b}` : b)
  const add = (r: SubRow): void => {
    // одна замена вместо двух занятий: в файле это две строки, где общие ячейки объединены
    const p = out.rows[out.rows.length - 1]
    if (p && p.group === r.group && p.n === r.n && p.half === r.half && p.subject === r.subject && p.teacher === r.teacher && p.room === r.room && p.kind === r.kind) {
      p.oldSubject = plus(p.oldSubject, r.oldSubject)
      p.oldTeacher = plus(p.oldTeacher, r.oldTeacher)
    } else out.rows.push(r)
  }
  for (const table of doc.tables) {
    for (const raw of table) {
      const cells = raw.map(squash)
      if (!cells.some((c) => c && !isNone(c))) continue
      // шапка таблицы (в том числе повторённая на новой странице)
      if (/^группа$/i.test(cells[0] ?? '') || cells.some((c) => /^(учебный предмет|ф\.?\s?и\.?\s?о\.?|кто заменяет|кого заменяет)$/i.test(c))) continue
      const first = cells[0] ?? ''
      const sameGroup = sameAsAbove(first)
      const pairCell = (cells[1] ?? '').toLowerCase()
      const one = PAIR.exec(pairCell)
      const many = MANY.exec(pairCell)
      if (cells.length >= 7 && (one || many)) {
        if (!sameGroup) group = first
        if (!group) continue
        const base = { group, pairRaw: cells[1], room: none(cells[2]), subject: none(cells[3]), teacher: none(cells[4]), oldSubject: none(cells[5]), oldTeacher: none(cells[6]) }
        if (one) add({ ...base, n: Number(one[1]), half: (one[2] ? Number(one[2]) : 0) as 0 | 1 | 2, kind: one[3].replace(/\./g, '') })
        else if (many) {
          const [a, b] = [Number(many[1]), Number(many[2])]
          const list = /[-–—−]/.test(pairCell) && b > a ? Array.from({ length: b - a + 1 }, (_, k) => a + k) : [a, b]
          for (const n of list) add({ ...base, n, half: 0, kind: many[3].replace(/\./g, '') })
        }
        continue
      }
      // объявление на всю группу: «ТЭ13-23, ДП03-24с | ПРЕДДИПЛОМНАЯ ПРАКТИКА»
      const text = cells.slice(1).filter((c) => !isNone(c)).join(' ').replace(/^[-–—−\s]+/, '').trim()
      const everyone = /^(все группы|всем группам|для всех групп)$/i.test(first)
      const names = first.split(/[,;]|\sи\s/).map((g) => g.trim()).filter(Boolean)
      const groups = everyone ? ['*'] : sameGroup ? (group ? [group] : []) : names
      const looksLikeNote = cells.length < 7 && text && groups.length && (everyone || sameGroup || names.every((g) => GROUP.test(g) || COURSE.test(g)))
      if (looksLikeNote) {
        if (!sameGroup && !everyone) group = names[names.length - 1]
        out.notes.push({ groups, text })
      } else out.unparsed.push(cells.filter(Boolean).join(' · '))
    }
  }
  return out
}
