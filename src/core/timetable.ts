// Основное расписание из листа Excel.
// Группы — в строке над словами «Преподаватель / Учебный предмет / № Каб.»; дни — в колонке слева, пары — рядом с днём.
// Пара занимает до четырёх строк. Половины блока различаются цветом ячейки предмета (см. подпись внизу листа):
// «по 45 минут» — два урока подряд, «верхняя» и «нижняя» неделя — пара бывает через неделю, без цвета — подгруппы одновременно.

import type { Week } from './dates'
import { groupName, isNone, sentence, squash } from './text'
import { key, type Merge, type Sheet } from './xlsx'

export interface Lesson {
  subject: string
  teachers: string[]
  rooms: string[]
  /** вся пара или один из двух уроков по 45 минут */
  part: 'full' | 'first' | 'second'
  week: 'both' | Week
}
export interface Pair { n: number; start: string; end: string; lessons: Lesson[] }
export interface Bell { n: number; start: string; end: string }
export interface Timetable {
  title: string
  groups: string[]
  /** группа → шесть дней (пн…сб) → пары */
  days: Record<string, Pair[][]>
  /** звонки по дням (пн…сб) */
  bells: Bell[][]
  /** курс каждой группы — по заголовку листа, под которым она стоит */
  courses: Record<string, number>
}

const DAY_NAMES = ['ПОНЕДЕЛЬНИК', 'ВТОРНИК', 'СРЕДА', 'ЧЕТВЕРГ', 'ПЯТНИЦА', 'СУББОТА']
const FALLBACK = { half: 'FFFF66CC', upper: 'FF0066FF', lower: 'FF33CCFF' }

export function parseTimetable(sheet: Sheet): Timetable {
  const val = (r: number, c: number): string => sheet.cells.get(key(r, c))?.v ?? ''
  const mergeAt = new Map<string, Merge>()
  for (const m of sheet.merges) for (let r = m.r1; r <= m.r2; r++) for (let c = m.c1; c <= m.c2; c++) mergeAt.set(key(r, c), m)

  // строка со словами «Преподаватель»: над ней названия групп
  let headRow = 0
  const teacherCols: number[] = []
  for (let r = 1; r <= Math.min(sheet.rows, 15) && !headRow; r++) {
    const cols: number[] = []
    for (let c = 1; c <= sheet.cols; c++) if (/^преподаватель/i.test(val(r, c).trim())) cols.push(c)
    if (cols.length >= 3) {
      headRow = r
      teacherCols.push(...cols)
    }
  }
  if (!headRow) throw new Error('в расписании не нашлась строка с колонками «Преподаватель»')
  const groups: { name: string; col: number }[] = []
  for (const c of teacherCols) {
    const m = mergeAt.get(key(headRow - 1, c))
    const name = groupName(m ? val(m.r1, m.c1) : val(headRow - 1, c))
    if (name) groups.push({ name, col: c })
  }

  // курс: заголовок «1 К У Р С (1 семестр)» над группами; группе принадлежит ближайший слева
  const heads: { col: number; n: number }[] = []
  for (let r = 1; r < headRow; r++) {
    for (let c = 1; c <= sheet.cols; c++) {
      const m = /^(\d)к[уy]р[сc]/i.exec(val(r, c).replace(/\s+/g, ''))
      if (m) heads.push({ col: c, n: Number(m[1]) })
    }
  }
  heads.sort((a, b) => a.col - b.col)
  const courses: Record<string, number> = {}
  for (const g of groups) {
    // заголовок бывает на колонку правее начала первой группы
    const h = heads.filter((x) => x.col <= g.col + 3).pop()
    if (h) courses[g.name] = h.n
  }

  // цвета из подписи внизу листа
  const colors = { ...FALLBACK }
  for (const [k, cell] of sheet.cells) {
    const t = cell.v.toLowerCase()
    const what = t.includes('45 минут') ? 'half' : t.includes('верхняя неделя') ? 'upper' : t.includes('нижняя неделя') ? 'lower' : null
    if (!what) continue
    const [r, c] = k.split(',').map(Number)
    for (let d = 1; d <= 6; d++) {
      const f = sheet.cells.get(key(r, c - d))?.fill
      if (f && /^[0-9A-F]{8}$/i.test(f) && !/^FFFFFFFF$/i.test(f)) {
        colors[what] = f.toUpperCase()
        break
      }
    }
  }

  // дни и пары: колонка с названиями дней и следующая за ней колонка с номерами пар
  let dayCol = 0
  for (let c = 1; c <= 6 && !dayCol; c++) for (let r = headRow; r <= sheet.rows; r++) if (DAY_NAMES.includes(val(r, c).trim().toUpperCase())) { dayCol = c; break }
  if (!dayCol) throw new Error('в расписании не нашлись дни недели')
  const slots: { day: number; n: number; start: string; end: string; r1: number; r2: number }[] = []
  let day = -1
  let lastData = headRow
  for (let r = headRow + 1; r <= sheet.rows; r++) {
    const d = DAY_NAMES.indexOf(val(r, dayCol).trim().toUpperCase())
    if (d >= 0) day = d
    else if (val(r, dayCol).trim() && day >= 0 && !/^\d/.test(val(r, dayCol + 1))) break // после субботы идут строки «Группа», «Куратор»
    const m = /^(\d)\s+(\d{1,2})[.:](\d{2})\s*-\s*(\d{1,2})[.:](\d{2})/.exec(val(r, dayCol + 1).trim())
    if (m && day >= 0) {
      if (slots.length) slots[slots.length - 1].r2 = Math.min(slots[slots.length - 1].r2, r - 1)
      slots.push({ day, n: Number(m[1]), start: `${Number(m[2])}:${m[3]}`, end: `${Number(m[4])}:${m[5]}`, r1: r, r2: r + 3 })
      lastData = r + 3
    }
  }
  if (!slots.length) throw new Error('в расписании не нашлись пары')
  void lastData

  const bells: Bell[][] = [[], [], [], [], [], []]
  for (const s of slots) bells[s.day].push({ n: s.n, start: s.start, end: s.end })
  const days: Record<string, Pair[][]> = {}
  for (const g of groups) {
    const week: Pair[][] = [[], [], [], [], [], []]
    for (const s of slots) {
      const lessons = readBlock(sheet, mergeAt, g.col, s.r1, s.r2, colors)
      if (lessons.length) week[s.day].push({ n: s.n, start: s.start, end: s.end, lessons })
    }
    days[g.name] = week
  }
  return { title: squash(val(1, dayCol) || val(1, dayCol + 1) || ''), groups: groups.map((g) => g.name), days, bells, courses }
}

function readBlock(sheet: Sheet, mergeAt: Map<string, Merge>, col: number, r1: number, r2: number, colors: typeof FALLBACK): Lesson[] {
  const cell = (r: number, c: number) => sheet.cells.get(key(r, c))
  /** значение и строки, которые оно занимает; только если это начало ячейки или она тянется сюда с прошлой пары */
  const top = (r: number, c: number): { v: string; r2: number; fill: string | null } | null => {
    const m = mergeAt.get(key(r, c))
    if (m) {
      if (m.r1 !== r && !(m.r1 < r && r === r1)) return null
      // ячейка, растянутая на несколько колонок (общее занятие для курса), — это предмет для каждой группы под ней
      if (m.c1 !== c || m.c2 > m.c1) {
        if (c !== col + 1 || m.c2 === m.c1) return null
        const v = squash(cell(m.r1, m.c1)?.v ?? '')
        return v && !isNone(v) ? { v, r2: Math.min(m.r2, r2), fill: cell(m.r1, m.c1)?.fill ?? null } : null
      }
      const v = squash(cell(m.r1, c)?.v ?? '')
      return isNone(v) ? null : { v, r2: Math.min(m.r2, r2), fill: cell(m.r1, c)?.fill ?? null }
    }
    const v = squash(cell(r, c)?.v ?? '')
    return v && !isNone(v) ? { v, r2: r, fill: cell(r, c)?.fill ?? null } : null
  }
  // предметы задают отрезки блока
  const segs: { r1: number; r2: number; subject: string; fill: string | null }[] = []
  for (let r = r1; r <= r2; r++) {
    const s = top(r, col + 1)
    if (s && s.v) segs.push({ r1: r, r2: s.r2, subject: s.v, fill: s.fill })
  }
  // строки с преподавателем без своего предмета относятся к отрезку выше
  for (let i = 0; i < segs.length; i++) {
    const limit = i + 1 < segs.length ? segs[i + 1].r1 - 1 : r2
    for (let r = segs[i].r2 + 1; r <= limit; r++) {
      if (top(r, col)?.v || top(r, col + 2)?.v) segs[i].r2 = r
      else break
    }
  }
  const mid = r1 + 1 // последняя строка верхней половины
  /** половины с цветом, которого нет в подписи внизу листа */
  const odd = new Set<Lesson>()
  const lessons = segs.map((s): Lesson => {
    const teachers: string[] = []
    const rooms: string[] = []
    for (let r = s.r1; r <= s.r2; r++) {
      const t = top(r, col)?.v
      if (t && !teachers.includes(t)) teachers.push(t)
      const room = top(r, col + 2)?.v
      if (room && !rooms.includes(room)) rooms.push(room)
    }
    const fill = (s.fill ?? cell(s.r1, col)?.fill ?? '').toUpperCase()
    const pos = s.r2 <= mid ? 'top' : s.r1 > mid ? 'bottom' : 'full'
    let part: Lesson['part'] = 'full'
    let week: Lesson['week'] = 'both'
    if (fill === colors.upper) week = 'upper'
    else if (fill === colors.lower) week = 'lower'
    else if (fill === colors.half && pos !== 'full') part = pos === 'top' ? 'first' : 'second'
    const lesson: Lesson = { subject: sentence(s.subject), teachers, rooms, part, week }
    if (pos !== 'full' && /^[0-9A-F]{8}$/.test(fill) && fill !== 'FFFFFFFF' && !Object.values(colors).includes(fill)) odd.add(lesson)
    return lesson
  })
  // одна половина помечена неделей, а у другой цвет не из подписи: два занятия сразу у группы не бывают, значит, вторая — на другой неделе
  if (lessons.length === 2) {
    const [a, b] = lessons
    for (const [x, y] of [[a, b], [b, a]]) if (odd.has(x) && x.week === 'both' && y.week !== 'both') x.week = y.week === 'upper' ? 'lower' : 'upper'
  }
  return lessons
}
