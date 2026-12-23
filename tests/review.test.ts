// Ошибки, найденные независимой проверкой кода: каждая сначала воспроизведена здесь.
import { readFileSync } from 'node:fs'
import { describe, expect, it } from 'vitest'
import { parseRuDate } from '../src/core/dates'
import { dayView } from '../src/core/day'
import { readDocx } from '../src/core/docx'
import { parseSitePage } from '../src/core/site'
import { parseSubs, type SubsDoc } from '../src/core/subs'
import { groupMatches, isNone } from '../src/core/text'
import { parseTimetable } from '../src/core/timetable'
import { readXlsx } from '../src/core/xlsx'
import { applySubs, emptyState } from '../src/server/watch'

const file = (name: string): Uint8Array => new Uint8Array(readFileSync(`tests/fixtures/${name}`))
const tt = parseTimetable(readXlsx(file('sched.xlsx')))
const real = parseSubs(readDocx(file('subs-2026-12-08.docx')))
const doc = (rows: string[][], title = 'Замена учебных занятий на 8 декабря (вторник) 2026г. верхняя неделя'): SubsDoc => parseSubs({ paragraphs: [title], tables: [[['Группа', 'Пара', 'Ауд.', 'Кто заменяет', 'Кого заменяет'], ...rows]] })

describe('расписание', () => {
  it('ячейка, объединённая на несколько групп, достаётся каждой группе', () => {
    const thu = tt.days['ЛХ02-26/1'][3].find((p) => p.n === 4)
    expect(thu?.lessons.map((l) => l.subject)).toEqual(['Кураторский и информационный часы'])
    expect(tt.days['ТЭ13-23'][3].some((p) => p.n === 4)).toBe(true)
    expect(tt.days['ЛХ02-25с'][5].length).toBeGreaterThan(0)
  })
  it('прочерк в ячейке — не предмет', () => {
    expect(isNone('−')).toBe(true)
    const all = Object.values(tt.days).flatMap((w) => w.flatMap((d) => d.flatMap((p) => p.lessons)))
    expect(all.filter((l) => isNone(l.subject) || l.teachers.some(isNone) || l.rooms.some(isNone))).toEqual([])
    expect(tt.days['РС02-24'][0][0].lessons.map((l) => l.subject)).toEqual(['Физическая культура'])
  })
})

describe('замены: непонятные строки', () => {
  it('строка с несколькими парами раскладывается на пары, а не превращается в объявление', () => {
    const d = doc([['ЛХ02-26/1', '1-2', '30', 'Математика', 'Осипчик А.В.', 'Физика', 'Тесленко Б.Б.'], ['-//-', '3,4', '', 'ФК', 'Новик', '---', '---']])
    expect(d.notes).toEqual([])
    expect(d.rows.map((r) => r.n)).toEqual([1, 2, 3, 4])
  })
  it('строка, которую не удалось понять, не стирает расписание группы, а попадает в предупреждения', () => {
    const d = doc([['ЛХ02-26/1', 'после обеда', '30', 'Математика', 'Осипчик А.В.', 'Физика', 'Тесленко Б.Б.'], ['Учебный предмет', 'Ф.И.О.'], ['', '', '', '', '', '', '']])
    expect(d.notes).toEqual([])
    expect(d.unparsed).toHaveLength(1)
    const v = dayView(tt, 'ЛХ02-26/1', '2026-12-08', 'upper', d)
    expect(v.pairs.length).toBe(4)
  })
  it('объявление и строки одной группы показываются вместе', () => {
    const d = doc([['ЛХ02-26/1', '2', '30', 'Математика', 'Осипчик А.В.', 'Физика', 'Тесленко Б.Б.'], ['ЛХ02-26/1', '-', '-', 'С 3-й пары экскурсия']])
    const v = dayView(tt, 'ЛХ02-26/1', '2026-12-08', 'upper', d)
    expect(v.notes).toEqual(['С 3-й пары экскурсия'])
    expect(v.pairs.map((p) => p.n)).toEqual([2])
  })
  it('разные тире и «все группы» понимаются', () => {
    const d = doc([['ЛХ02–26/1', '2', '30', 'Математика', 'Осипчик А.В.', 'Физика', 'Тесленко Б.Б.'], ['–//–', '3', '30', 'Химия', 'Петрушина В.Н.', '---', '---'], ['РС02-25 и РС02-24', 'ПРАКТИКА'], ['Все группы', 'Собрание в 15:00']])
    expect(d.rows.map((r) => r.group)).toEqual(['ЛХ02–26/1', 'ЛХ02–26/1'])
    expect(groupMatches('ЛХ02–26/1', 'ЛХ02-26/1')).toBe(true)
    expect(d.notes[0].groups).toEqual(['РС02-25', 'РС02-24'])
    expect(dayView(tt, 'ТЭ13-25', '2026-12-08', 'upper', d).notes).toEqual(['Собрание в 15:00'])
  })
  it('дата цифрами и с окончанием тоже читается', () => {
    expect(parseRuDate('Замены на 09.12.2026 (среда) нижняя неделя')).toEqual({ date: '2026-12-09', week: 'lower' })
    expect(parseRuDate('Замены на 9-е декабря 2026')).toEqual({ date: '2026-12-09', week: null })
  })
})

describe('расписание на день', () => {
  it('«---/КС» — занятие одной подгруппы; пара поверх обычной — замена, а не «поставили»', () => {
    const v = dayView(tt, 'РС02-23', '2026-12-08', 'upper', real)
    const three = v.pairs.find((p) => p.n === 3)!.items[0]
    expect(three.subject).toBe('КС (одна подгруппа)')
    const had = tt.days['РС02-23'][1].some((p) => p.n === 3)
    expect(three.mark).toBe(had ? 'sub' : 'added')
  })
  it('замена на всю пару и на её половину вместе: половина не теряется', () => {
    const d = doc([['ЛХ02-26/1', '2', '30', 'Математика', 'Осипчик А.В.', 'Физика', 'Тесленко Б.Б.'], ['-//-', '2/2', '16', 'Биология', 'Овсяник Д.В.', 'Физика', 'Тесленко Б.Б.']])
    const p = dayView(tt, 'ЛХ02-26/1', '2026-12-08', 'upper', d).pairs.find((x) => x.n === 2)!
    expect(p.items.map((i) => [i.start, i.subject])).toEqual([['9:50', 'Математика'], ['10:45', 'Биология']])
  })
})

describe('слежение', () => {
  it('два файла на один день: побеждает выложенный позже, старый не затирает новый', () => {
    const st = emptyState()
    const older = { ...real, rows: real.rows.slice(0, 5) }
    expect(applySubs(st, real, { url: 'new', publishedAt: '2026-12-07T15:00:00.000Z', hash: 'h-new' }, '2026-12-07')).not.toBeNull()
    expect(applySubs(st, older, { url: 'old', publishedAt: '2026-12-07T09:00:00.000Z', hash: 'h-old' }, '2026-12-07')).toBeNull()
    expect(st.subs['2026-12-08'].url).toBe('new')
  })
})

describe('страница колледжа', () => {
  it('заголовок без файла Word не забирает файл следующей записи; .xls не считается расписанием', () => {
    const html = '<a href="/uploads/schedule/a.xls">старое</a><a href="/uploads/schedule/b.xlsx">Excel</a><h3>Замены на 9 декабря</h3><a href="/x.pdf">pdf</a><h3>Замены на 8 декабря</h3><a href="/uploads/schedule/c.docx">Скачать</a>'
    const page = parseSitePage(html, 'http://www.bobruisk.belstu.by/students/schedule-substitutions')
    expect(page.timetableUrl).toBe('http://www.bobruisk.belstu.by/uploads/schedule/b.xlsx')
    expect(page.subs.map((s) => [s.title, s.url.split('/').pop()])).toEqual([['Замены на 8 декабря', 'c.docx']])
    expect(page.unreadable.map((s) => s.title)).toEqual(['Замены на 9 декабря'])
  })
})

describe('пара без записи «кого заменяет»', () => {
  it('поставлена на пустое место — «поставили»; поверх обычной пары — «замена»', () => {
    const d = doc([['ЛХ02-26/1', '5', '30', 'Химия', 'Петрушина В.Н.', '---', '---'], ['-//-', '2', '30', 'Химия', 'Петрушина В.Н.', '---', '---']])
    const v = dayView(tt, 'ЛХ02-26/1', '2026-12-08', 'upper', d)
    expect(v.pairs.find((p) => p.n === 5)!.items[0].mark).toBe('added')
    expect(v.pairs.find((p) => p.n === 2)!.items[0]).toMatchObject({ mark: 'sub', was: '' })
  })
})
