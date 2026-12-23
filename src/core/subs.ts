// Замены из файла Word: одна таблица «группа — пара — аудитория — кто заменяет — кого заменяет».

import { minskNow, pickDate, pickWeek, type Week } from './dates'
import type { DocxText } from './docx'
import { dropNoneParts, isNone, oneSubgroup, squash } from './text'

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
const MANY = /^(\d)\s*([-–—−,;]|и)\s*(\d)\s*\(?([а-яё.]*)\)?$/i
/** «-//-» и всё, во что оно превращается от опечаток: «-//», «//-», «-/-», кавычки */
const sameAsAbove = (s: string): boolean => isNone(s) || /^[-–—−/\\"'«»”“„\s]+$/.test(s)
/** «нет», «пары нет», «отмена» вместо предмета или аудитории: пары не будет. Прочерки рядом — от соседних объединённых ячеек */
const NO = /^[-–—−\s]*(?:(?:пар[аы]?|занят(?:ие|ия|ий))\s+)?(?:нет|не будет|отмен[а-яё]*)(?:\s+(?:пар[аы]?|занят(?:ие|ия|ий)))?[-–—−\s.]*$/i
const COURSE = /^\d\s*[-–—−]?\s*(?:й\s*)?курс$/i
/** Похоже на название группы, пусть и с ошибкой: «РС0224», «РС_02-24». */
const LIKE = /^[а-яёa-z]{2,3}[^а-яёa-z]*\d/i
const GROUP = /^[а-яёa-z]{2,3}\s?\d{1,2}(?:[-–—−]\d{2})?[а-яё]?(?:\/\d)?$/i

/** Строка с объединёнными ячейками → семь обычных ячеек; занятые, но не первые колонки пусты. null — раскладка непонятна. */
function spread(cells: string[], starts: number[] | undefined, columns: number[] | undefined): string[] | null {
  if (!starts || !columns || starts[1] !== columns[1]) return null
  const out = Array<string>(7).fill('')
  for (let i = 0; i < cells.length; i++) {
    const k = columns.indexOf(starts[i])
    if (k < 0) return null
    out[k] = cells[i]
  }
  // «Экскурсия на завод» на несколько колонок сразу — это занятие, а не аудитория
  if (!starts.includes(columns[3]) && !isNone(out[2]) && !NO.test(out[2])) [out[2], out[3]] = ['', out[2]]
  return out
}

export function parseSubs(doc: DocxText, siteTitle = '', today = minskNow().date, anchor: { date: string; week: Week } | null = null): SubsDoc {
  const title = doc.paragraphs.find((p) => /замен/i.test(p)) ?? siteTitle
  const date = pickDate(title, siteTitle, today)
  const out: SubsDoc = { title: squash(title), date, week: pickWeek(title, siteTitle, date, today, anchor), rows: [], notes: [], unparsed: [] }
  /** чья сейчас строка: группы из последней строки, где они названы; «*» — все */
  let own: string[] = []
  const none = (x: string): string => (isNone(x) || NO.test(x) ? '' : dropNoneParts(x))
  const plus = (a: string, b: string): string => (!b || a.split(' и ').includes(b) ? a : a ? `${a} и ${b}` : b)
  const lastOf = (group: string): SubRow | undefined => { for (let k = out.rows.length - 1; k >= 0; k--) if (out.rows[k].group === group) return out.rows[k] }
  const add = (r: SubRow): void => {
    // одна замена вместо двух занятий: в файле это две строки, где общие ячейки объединены
    const p = lastOf(r.group)
    if (p && p.n === r.n && p.half === r.half && p.subject === r.subject && p.teacher === r.teacher && p.room === r.room && p.kind === r.kind) {
      p.oldSubject = plus(p.oldSubject, r.oldSubject)
      p.oldTeacher = plus(p.oldTeacher, r.oldTeacher)
    } else out.rows.push(r)
  }
  /** Строка на одну пару, на её половину («3/2») или на несколько пар сразу («1-2», «3,4»). */
  const addAll = (base: Omit<SubRow, 'n' | 'half' | 'kind'>, one: RegExpExecArray | null, many: RegExpExecArray | null): void => {
    if (one) return add({ ...base, n: Number(one[1]), half: (one[2] ? Number(one[2]) : 0) as 0 | 1 | 2, kind: one[3].replace(/\./g, '') })
    if (!many) return
    const [a, b] = [Number(many[1]), Number(many[3])]
    const kind = many[4].replace(/\./g, '')
    const prev = lastOf(base.group)
    // «3,2» и «4-2» — опечатка в «3/2» и «4/2»; «1-2» сразу после «1/1» — тоже половина
    if (many[2] !== 'и' && (b === 1 || b === 2) && (b <= a || (prev?.n === a && prev.half === 1))) return add({ ...base, pairRaw: `${a}/${b}${kind}`, n: a, half: b, kind })
    const list = /[-–—−]/.test(many[2]) && b > a ? Array.from({ length: b - a + 1 }, (_, k) => a + k) : [a, b]
    for (const n of list) add({ ...base, n, half: 0, kind })
  }
  doc.tables.forEach((table, t) => {
    const grid = doc.grid?.[t]
    const columns = grid?.find((g) => g.length === 7)
    table.forEach((raw, k) => {
      let cells = raw.map(squash)
      if (!cells.some((c) => c && !isNone(c))) return
      // шапка таблицы (в том числе повторённая на новой странице)
      if (/^группа$/i.test(cells[0] ?? '') || cells.some((c) => /^(учебный предмет|ф\.?\s?и\.?\s?о\.?|кто заменяет|кого заменяет)$/i.test(c))) return
      const first = cells[0] ?? ''
      const sameGroup = sameAsAbove(first)
      const pairCell = (cells[1] ?? '').toLowerCase()
      const one = PAIR.exec(pairCell)
      const many = MANY.exec(pairCell)
      const everyone = /^(все группы|всем группам|для всех групп)$/i.test(first)
      // «1 и 2 курс», «1-й и 2-й курс» — это «1 курс» и «2 курс»
      const names = first.split(/[,;]|\sи\s/).map((g) => g.trim()).filter(Boolean).map((g) => (/^\d(?:\s*[-–—−]?\s*й)?$/i.test(g) && /курс$/i.test(first) ? `${g[0]} курс` : g))
      // чьи это строки, запоминаем до разбора: ошибка в строке не должна отдать следующие «-//-» соседней группе.
      // Хватает одного понятного названия: остальные bindGroups назовёт непонятыми, а эта группа замену получит
      if (!sameGroup) own = everyone ? ['*'] : names.some((g) => LIKE.test(g) || COURSE.test(g)) ? names : [first]
      // в строке замены бывают объединены ячейки: она короче, но во второй колонке стоит номер пары
      if (cells.length < 7 && (one || many)) cells = spread(cells, grid?.[k], columns) ?? cells
      const pairs = one || many
      if (cells.length >= 7 && pairs && own.length) {
        for (const group of own) addAll({ group, pairRaw: cells[1], room: none(cells[2]), subject: isNone(cells[3]) || NO.test(cells[3]) ? '' : oneSubgroup(cells[3]), teacher: none(cells[4]), oldSubject: none(cells[5]), oldTeacher: none(cells[6]) }, one, many)
        return
      }
      // объявление на всю группу: «ТЭ13-23, ДП03-24с | ПРЕДДИПЛОМНАЯ ПРАКТИКА»
      const text = cells.slice(1).filter((c) => !isNone(c)).join(' ').replace(/^[-–—−\s]+/, '').trim()
      const groups = everyone ? ['*'] : sameGroup ? own : names
      const looksLikeNote = cells.length < 7 && !pairs && text && groups.length && (everyone || sameGroup || names.some((g) => GROUP.test(g) || COURSE.test(g)))
      if (looksLikeNote) {
        out.notes.push({ groups, text })
      } else out.unparsed.push([sameGroup ? own.join(', ') || 'без группы' : first, ...cells.slice(1)].filter((c) => c && !isNone(c)).join(' · '))
    })
  })
  return out
}
