// Ошибки, найденные 23 декабря 2026 на том, что бот действительно получал две недели: файлы 16, 17, 22, 23 декабря и страница сайта.
import { readFileSync } from 'node:fs'
import { describe, expect, it } from 'vitest'
import { bindGroups } from '../src/core/bind'
import { parseRuDate, weekday } from '../src/core/dates'
import { dayView } from '../src/core/day'
import { readDocx } from '../src/core/docx'
import { dayOff, nextStudyDay } from '../src/core/holidays'
import { parseSitePage } from '../src/core/site'
import { parseSubs, type SubsDoc } from '../src/core/subs'
import { groupMatches } from '../src/core/text'
import { parseTimetable } from '../src/core/timetable'
import { readXlsx } from '../src/core/xlsx'
import { dayText, subsText } from '../src/server/render'
import { applySubs, emptyState, groupPart } from '../src/server/watch'

const file = (name: string): Uint8Array => new Uint8Array(readFileSync(`tests/fixtures/${name}`))
const tt = parseTimetable(readXlsx(file('sched.xlsx')))
const read = (d: number): SubsDoc => bindGroups(parseSubs(readDocx(file(`subs-2026-12-${d}.docx`)), '', `2026-12-${d - 1}`), tt)
const view = (g: string, d: number) => { const doc = read(d); return dayView(tt, g, `2026-12-${d}`, doc.week, doc) }
const doc = (rows: string[][], title = 'Замена учебных занятий на 8 декабря (вторник) 2026г. верхняя неделя', site = '', today = '2026-12-07'): SubsDoc => parseSubs({ paragraphs: [title], tables: [rows] }, site, today)

describe('настоящие файлы замен', () => {
  it('все строки разобраны, и у каждой есть группа из расписания', () => {
    for (const d of [16, 17, 22, 23]) {
      const s = read(d)
      expect([d, s.date, s.unparsed]).toEqual([d, `2026-12-${d}`, []])
      expect(s.rows.filter((r) => !tt.groups.some((g) => groupMatches(r.group, g))).map((r) => r.group)).toEqual([])
    }
  })
  it('«-//» и «//-» с опечаткой — та же группа: замены не теряются', () => {
    expect(view('ПМ04-25', 17).pairs.slice(0, 3).map((p) => p.items[0].subject)).toEqual(['Тех.Мех.', 'Материалов МП', 'ОДП'])
    expect(view('РС02-24', 23).pairs.find((p) => p.n === 3)!.items[0]).toMatchObject({ subject: 'ОИБ', was: 'ОП, Булыго Г.Г.' })
    expect(view('РС02-24', 22).pairs.find((p) => p.n === 4)!.items[0]).toMatchObject({ mark: 'cancelled', was: 'Тест.ПО, Корчагина А.С.' })
    expect(read(22).rows.some((r) => /^[-/]+$/.test(r.group))).toBe(false)
  })
  it('объединённые ячейки: одна замена вместо двух занятий, а не две строки', () => {
    const p = view('ТЭ13-25', 16).pairs.find((x) => x.n === 3)!
    expect(p.items).toHaveLength(1)
    expect(p.items[0]).toMatchObject({ subject: 'Электротех', rooms: '304', was: 'Физкульт и ИБ, Боб/Нов/Сол и Рудик В.А.' })
  })
  it('«нет» — пары не будет, с указанием, что стояло в расписании', () => {
    const four = view('ТЭ13-24', 16).pairs.find((x) => x.n === 4)!.items
    expect(four).toHaveLength(1)
    expect(four[0]).toMatchObject({ mark: 'cancelled', subject: 'Пары нет', rooms: '', was: 'Монтаж технолог. оборуд' })
    const half = view('ЛХ02-26/2', 17).pairs.find((x) => x.n === 1)!.items
    expect(half[0]).toMatchObject({ start: '8:00', mark: 'cancelled', rooms: '' })
    expect(half[1]).toMatchObject({ start: '8:55', subject: 'Русск яз', was: 'Биология и Физкульт, Саливон Л.В. и Батрачук/Соловьева' })
  })
  it('«1 курс» относится ко всем группам первого курса и только к ним', () => {
    expect(tt.courses['ЛХ02-26/1']).toBe(1)
    expect(tt.courses['ДП03-26с']).toBe(2)
    const has = tt.groups.filter((g) => view(g, 16).pairs.some((p) => p.n === 4 && p.items.some((i) => i.subject === 'Англ яз для нач')))
    expect(has).toEqual(['ЛХ02-26/1', 'ЛХ02-26/2', 'РС02-26', 'ПМ04-26', 'ДП03-26'])
  })
  it('дата без пробела — «23декабря»', () => {
    expect(parseRuDate('Замена учебных занятий на 23декабря (среда) 2026г. верхняя неделя')).toEqual({ date: '2026-12-23', week: 'upper' })
  })
})

describe('дата замен, когда заголовки файла и сайта расходятся', () => {
  const rows = [['ЛХ02-26/1', '2', '30', 'Математика', 'Осипчик А.В.', 'Физика', 'Тесленко Б.Б.']]
  it('в файле забыли поменять дату: верим сайту', () => {
    expect(doc(rows, 'Замена учебных занятий на 17 декабря (четверг) 2026г. нижняя неделя', 'Замены на 18 декабря (пятница) нижняя неделя 2026 года', '2026-12-17').date).toBe('2026-12-18')
  })
  it('на сайте опечатка: верим файлу', () => {
    expect(doc(rows, 'Замена учебных занятий на 18 декабря (пятница) 2026г. нижняя неделя', 'Замены на 8 декабря (пятница) нижняя неделя 2026 года', '2026-12-17').date).toBe('2026-12-18')
    expect(doc(rows, 'Замена учебных занятий на 18 декабря (пятница) 2026г.', 'Замены на 18 января (пятница) 2026 года', '2026-12-17').date).toBe('2026-12-18')
  })
})

describe('страница сайта', () => {
  it('время публикации читается и в новой записи адреса (\\u002F)', () => {
    const page = parseSitePage(readFileSync('tests/fixtures/page-2026-12-23.html', 'utf8'), 'http://www.bobruisk.belstu.by/students/schedule-substitutions')
    expect(page.subs).toEqual([{ title: 'Замены на 23 декабря (среда) верхняя неделя 2026 года', url: 'http://www.bobruisk.belstu.by/uploads/schedule/c817443f-a842-4db5-8afa-e6fa8f4916cd.docx', publishedAt: '2026-12-22T14:27:58.000Z' }])
  })
  it('заголовок изменил вид: файл замен всё равно находится по адресу', () => {
    const page = parseSitePage('<div class="t">На завтра</div><a href="/uploads/schedule/z.docx">Скачать</a>', 'http://x.by/')
    expect(page.subs.map((s) => s.url)).toEqual(['http://x.by/uploads/schedule/z.docx'])
  })
})

describe('выходные и праздники', () => {
  it('знает праздники Беларуси, в том числе Радуницу и перенос 2027 года', () => {
    expect(dayOff('2026-12-25')).toMatch(/Рождество/)
    expect(dayOff('2027-01-01')).toMatch(/Новый год/)
    expect(dayOff('2027-05-11')).toBe('Радуница')
    expect(dayOff('2026-04-21')).toBe('Радуница')
    expect(dayOff('2027-05-10')).toBeTruthy()
    expect(dayOff('2026-12-27')).toBe('Воскресенье')
    expect(dayOff('2026-12-24')).toBe('')
  })
  it('следующий учебный день пропускает воскресенье и праздники', () => {
    expect(nextStudyDay('2026-12-25')).toBe('2026-12-26')
    expect(nextStudyDay('2027-01-01')).toBe('2027-01-04')
    expect(weekday(nextStudyDay('2027-01-03'))).toBe(1)
  })
  it('в праздник пар нет, пока колледж не выложил файл на этот день', () => {
    const v = dayView(tt, 'ЛХ02-24', '2026-12-25', 'upper', null)
    expect(v.pairs).toEqual([])
    expect(dayText(v)).toContain('Рождество')
    expect(dayText(v)).not.toContain('ещё не выложены')
    const sun = dayText(dayView(tt, 'ЛХ02-24', '2026-12-27', 'upper', null))
    expect(sun).not.toContain('ещё не выложены')
  })
})

describe('объявления', () => {
  it('объявление вместе с парами: бот называет и то и другое', () => {
    const d = bindGroups(doc([['ЛХ02-26/1', '2', '30', 'Математика', 'Осипчик А.В.', 'Физика', 'Тесленко Б.Б.'], ['ЛХ02-26/1', '- - СЕССИЯ']]), tt)
    const v = dayView(tt, 'ЛХ02-26/1', '2026-12-08', 'upper', d)
    expect(dayText(v)).toContain('Математика')
    expect(dayText(v)).toContain('Сессия')
    expect(subsText(v)).toContain('1 пара')
  })
  it('неизвестная группа в файле не пропадает молча', () => {
    const d = bindGroups(doc([['ХХ99-26', '2', '30', 'Математика', 'Осипчик А.В.', 'Физика', 'Тесленко Б.Б.']]), tt)
    expect(d.unparsed).toHaveLength(1)
  })
})

describe('слежение', () => {
  /** Так объект возвращается из базы (jsonb): те же данные, другой порядок полей. */
  const fromDb = <T>(x: T): T => JSON.parse(JSON.stringify(x), (_k, v) => (v && typeof v === 'object' && !Array.isArray(v) ? Object.fromEntries(Object.entries(v).reverse()) : v)) as T
  it('порядок полей из базы не делает замены «изменившимися»', () => {
    const now = read(23)
    for (const g of tt.groups) expect(groupPart(fromDb(now), g)).toBe(groupPart(now, g))
  })
  it('тот же файл после исправления разбора: одно уточнение, дальше тишина', () => {
    const st = emptyState()
    const doc = read(23)
    st.subs['2026-12-23'] = { doc: { ...doc, rows: doc.rows.slice(1) }, url: 'u', publishedAt: null, hash: 'h' }
    const meta = { url: 'u', publishedAt: '2026-12-22T14:27:58.000Z', hash: 'h' }
    expect(applySubs(st, doc, meta, '2026-12-23')).toMatchObject({ type: 'subs', again: true, fix: true })
    expect(st.subs['2026-12-23'].doc.rows).toHaveLength(doc.rows.length)
    expect(applySubs(st, doc, meta, '2026-12-23')).toBeNull()
  })
})
