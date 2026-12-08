import { readFileSync } from 'node:fs'
import { describe, expect, it } from 'vitest'
import { parseRuDate, weekOf } from '../src/core/dates'
import { dayView } from '../src/core/day'
import { readDocx } from '../src/core/docx'
import { parseSitePage } from '../src/core/site'
import { parseSubs } from '../src/core/subs'
import { groupMatches } from '../src/core/text'
import { parseTimetable } from '../src/core/timetable'
import { readXlsx } from '../src/core/xlsx'

const file = (name: string): Uint8Array => new Uint8Array(readFileSync(`tests/fixtures/${name}`))
const tt = parseTimetable(readXlsx(file('sched.xlsx')))
const subs = parseSubs(readDocx(file('subs-2026-12-08.docx')))

describe('даты', () => {
  it('читает дату и неделю из заголовка замен', () => {
    expect(parseRuDate('Замена учебных занятий на 8 декабря (вторник) 2026г. верхняя неделя')).toEqual({ date: '2026-12-08', week: 'upper' })
    expect(parseRuDate('Замены на 3 января (суббота) нижняя неделя', '2026-12-30')).toEqual({ date: '2027-01-03', week: 'lower' })
    expect(parseRuDate('без даты')).toEqual({ date: null, week: null })
  })
  it('недели чередуются от опорной даты, внутри недели не меняются', () => {
    const a = { date: '2026-12-08', week: 'upper' as const }
    expect(weekOf('2026-12-12', a)).toBe('upper')
    expect(weekOf('2026-12-07', a)).toBe('upper')
    expect(weekOf('2026-12-14', a)).toBe('lower')
    expect(weekOf('2026-12-01', a)).toBe('lower')
    expect(weekOf('2026-12-22', a)).toBe('upper')
    expect(weekOf('2026-12-08', null)).toBeNull()
  })
})

describe('расписание из Excel', () => {
  it('находит все группы и звонки, в субботу третья пара раньше', () => {
    expect(tt.groups).toHaveLength(22)
    expect(tt.groups).toContain('ЛХ02-26/1')
    expect(tt.bells[1].map((b) => b.start)).toEqual(['8:00', '9:50', '12:10', '14:00'])
    expect(tt.bells[5][2]).toEqual({ n: 3, start: '11:50', end: '13:30' })
  })
  it('уроки по 45 минут — две половины пары', () => {
    const p = tt.days['ЛХ02-26/1'][1][0]
    expect(p.lessons.map((l) => [l.subject, l.part])).toEqual([['Физическая культура', 'first'], ['Информатика', 'second']])
    expect(p.lessons[1].rooms).toEqual(['205', '210'])
  })
  it('цвет ячейки задаёт верхнюю и нижнюю неделю', () => {
    const p = tt.days['ТЭ13-24'][1].find((x) => x.n === 4)!
    expect(p.lessons.map((l) => [l.subject, l.week])).toEqual([['Технология д/о', 'upper'], ['Оборудование д/о', 'lower']])
  })
  it('подгруппы без цвета идут одновременно, латинские буквы в фамилиях исправлены', () => {
    const p = tt.days['РС02-26'][1][0]
    expect(p.lessons.map((l) => [l.part, l.week])).toEqual([['full', 'both'], ['full', 'both']])
    expect(JSON.stringify(tt)).not.toMatch(/[А-Яа-я][a-z][а-я]/)
  })
  it('слово, перенесённое в ячейке по слогам, склеивается', () => {
    expect(tt.days['ЛХ02-26/1'][0][2].lessons[0].subject).toBe('Обществоведение')
  })
})

describe('замены из Word', () => {
  it('читает дату, строки и объявления', () => {
    expect(subs.date).toBe('2026-12-08')
    expect(subs.week).toBe('upper')
    expect(subs.rows).toHaveLength(41)
    expect(subs.rows[1]).toMatchObject({ group: 'ЛХ02-26/1', n: 3, half: 0, room: '30', subject: 'Математика', teacher: 'Осипчик А.В.', oldSubject: 'Бел.яз.' })
    expect(subs.rows.find((r) => r.pairRaw === '4лр')).toMatchObject({ group: 'ТЭ13-25', n: 4, kind: 'лр' })
    expect(subs.rows.find((r) => r.group === 'ПМ04-26' && r.half === 2)).toMatchObject({ subject: 'Рус.яз.', oldSubject: '' })
    expect(subs.notes.map((n) => n.groups)).toEqual([['ПМ04-24'], ['ТЭ13-23', 'ДП03-24с'], ['РС02-25', 'РС02-24']])
    expect(subs.notes[1].text).toBe('ПРЕДДИПЛОМНАЯ ПРАКТИКА')
  })
  it('то, что заменяют, действительно стоит в расписании (сверка двух файлов)', () => {
    const miss: string[] = []
    for (const r of subs.rows) {
      if (!r.oldTeacher) continue
      const g = tt.groups.find((x) => groupMatches(r.group, x))!
      const pair = tt.days[g][1].find((p) => p.n === r.n)
      const names = (pair?.lessons ?? []).filter((l) => l.week !== 'lower').flatMap((l) => l.teachers).join(' ')
      const want = r.oldTeacher.split('/')[0].split(' ')[0]
      if (!names.includes(want)) miss.push(`${r.group} ${r.pairRaw}: ждали ${r.oldTeacher}, в расписании «${names}»`)
    }
    expect(miss).toEqual([])
  })
})

describe('страница колледжа', () => {
  it('находит файл расписания и выложенные замены', () => {
    const page = parseSitePage(readFileSync('tests/fixtures/page.html', 'utf8'), 'http://www.bobruisk.belstu.by/students/schedule-substitutions')
    expect(page.timetableUrl).toBe('http://www.bobruisk.belstu.by/uploads/schedule/16489a48-b0f5-45ca-81ad-e9fb27c18e3d.xlsx')
    expect(page.unreadable).toEqual([])
    expect(page.subs).toEqual([{ title: 'Замены на 8 декабря (вторник) верхняя неделя 2026 года', url: 'http://www.bobruisk.belstu.by/uploads/schedule/06fe27b5-9967-4956-a285-2d70a738b84b.docx', publishedAt: '2026-12-07T12:57:45.000Z' }])
  })
})

describe('расписание на день', () => {
  it('накладывает замены на обычное расписание', () => {
    const v = dayView(tt, 'ЛХ02-26/1', '2026-12-08', 'upper', subs)
    expect(v.subs).toBe('yes')
    expect(v.changed).toBe(2)
    expect(v.pairs.map((p) => p.items.map((i) => `${i.start} ${i.subject}${i.mark ? ' !' + i.mark : ''}`))).toEqual([
      ['8:00 Физическая культура', '8:55 Информатика'],
      ['9:50 Биология !sub'],
      ['12:10 Математика !sub'],
      ['14:00 Английский для начинающих'],
    ])
    expect(v.pairs[1].items[0]).toMatchObject({ rooms: '226', teachers: 'Саливон Л.В.', was: 'Физика, Тесленко Б.Б.' })
  })
  it('замена половины пары: вторая половина остаётся, поставленная пара помечена', () => {
    const v = dayView(tt, 'ПМ04-26', '2026-12-08', 'upper', subs)
    const p = v.pairs.find((x) => x.n === 3)!
    expect(p.items.map((i) => [i.start, i.end, i.subject, i.mark])).toEqual([['12:10', '12:55', 'ФК', 'sub'], ['13:05', '13:50', 'Рус.яз.', 'sub']])
  })
  it('неделя выбирает нужную пару; без недели показываются обе с пометкой', () => {
    const at = (w: 'upper' | 'lower' | null) => dayView(tt, 'ТЭ13-24', '2026-12-15', w, null).pairs.find((p) => p.n === 4)!.items.map((i) => i.subject + (i.week ? ` (${i.week})` : ''))
    expect(at('upper')).toEqual(['Технология д/о'])
    expect(at('lower')).toEqual(['Оборудование д/о'])
    expect(at(null)).toEqual(['Технология д/о (upper)', 'Оборудование д/о (lower)'])
  })
  it('нет файла замен — «ещё не выложены»; файл есть, группы нет — «замен нет»; практика — только объявление', () => {
    expect(dayView(tt, 'ЛХ02-26/2', '2026-12-09', 'upper', null).subs).toBe('pending')
    const quiet = dayView(tt, 'ЛХ02-26/2', '2026-12-08', 'upper', subs)
    expect([quiet.subs, quiet.changed]).toEqual(['none', 0])
    const practice = dayView(tt, 'РС02-24', '2026-12-08', 'upper', subs)
    expect(practice.notes).toEqual(['ПРАКТИКА'])
    expect(practice.pairs).toEqual([])
    expect(practice.subs).toBe('yes')
  })
  it('в воскресенье пар нет', () => {
    expect(dayView(tt, 'ЛХ02-26/1', '2026-12-13', 'upper', null).pairs).toEqual([])
  })
})
