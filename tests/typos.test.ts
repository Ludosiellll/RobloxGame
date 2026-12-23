// Опечатки и небрежности в настоящих файлах колледжа: строка либо понята верно, либо названа непонятой, но не теряется молча.
import { readFileSync } from 'node:fs'
import { describe, expect, it } from 'vitest'
import { bindGroups } from '../src/core/bind'
import { dayView } from '../src/core/day'
import { parseRuDate, pickDate } from '../src/core/dates'
import { readDocx, type DocxText } from '../src/core/docx'
import { noFile } from '../src/core/hints'
import { parseSubs, type SubsDoc } from '../src/core/subs'
import { groupName } from '../src/core/text'
import { parseTimetable } from '../src/core/timetable'
import { readXlsx } from '../src/core/xlsx'
import { dayText } from '../src/server/render'

const file = (n: string): Uint8Array => new Uint8Array(readFileSync(`tests/fixtures/${n}`))
const tt = parseTimetable(readXlsx(file('sched.xlsx')))
type Edit = (rows: string[][], grid: number[][]) => void
/** Настоящий файл, в который внесли правку, — как если бы ошиблась рука. */
const typo = (day: string, edit: Edit): SubsDoc => {
  const d: DocxText = readDocx(file(`subs-2026-12-${day}.docx`))
  edit(d.tables[0], d.grid![0])
  return bindGroups(parseSubs(d, '', '2026-12-21'), tt)
}
const at = (rows: string[][], group: string, k = 0): number => rows.findIndex((r) => r[0] === group) + k
const shown = (doc: SubsDoc, group: string, date = '2026-12-22'): string[] => dayView(tt, group, date, doc.week, doc).pairs.flatMap((p) => p.items.map((i) => `${p.n} ${i.subject}${i.mark ? ' *' : ''}`))
const whole = typo('22', () => {})

describe('строка группы с ошибкой не отдаёт свои замены соседней группе', () => {
  for (const cell of ['', '1,2,3', 'I', '3/4']) {
    it(`номер пары «${cell}»`, () => {
      const d = typo('22', (rows) => { rows[at(rows, 'РС02-26')][1] = cell })
      expect(shown(d, 'ЛХ02-26/2')).toEqual(shown(whole, 'ЛХ02-26/2'))
      expect(d.rows.filter((r) => r.group === 'РС02-26')).toHaveLength(whole.rows.filter((r) => r.group === 'РС02-26').length - 1)
      expect(d.unparsed).toHaveLength(1)
      expect(d.unparsed[0]).toContain('РС02-26')
      expect(dayView(tt, 'РС02-26', '2026-12-22', 'upper', d).warn).toBe(true)
      expect(dayView(tt, 'ЛХ02-24', '2026-12-22', 'upper', d).warn).toBe(false)
    })
  }
  it('первая строка таблицы без группы: замены названы непонятыми', () => {
    const n = whole.rows.filter((r) => r.group === 'ЛХ02-26/1').length
    const d = typo('22', (rows) => { rows[at(rows, 'ЛХ02-26/1')][0] = '-//-' })
    expect(d.unparsed).toHaveLength(n)
    expect(dayView(tt, 'ЛХ02-26/1', '2026-12-22', 'upper', d).warn).toBe(true)
  })
})

describe('объединённые ячейки', () => {
  const merge = (rows: string[][], grid: number[][], r: number, c: number, text: string, count = 2): void => { rows[r].splice(c, count, text); grid[r].splice(c + 1, count - 1) }
  it('строка замены с объединёнными ячейками остаётся заменой, обычные пары не пропадают', () => {
    const d = typo('22', (rows, grid) => { merge(rows, grid, at(rows, 'ПМ04-23'), 5, '---') })
    expect(d.notes).toEqual(whole.notes)
    expect(shown(d, 'ПМ04-23').map((s) => s[0])).toEqual(shown(whole, 'ПМ04-23').map((s) => s[0]))
  })
  it('одно «нет» на аудиторию, предмет и преподавателя — пары не будет', () => {
    const d = typo('22', (rows, grid) => {
      const r = rows.findIndex((x, k) => k >= at(rows, 'РС02-24') && x[1].startsWith('4'))
      merge(rows, grid, r, 2, 'нет', 3)
    })
    expect(shown(d, 'РС02-24')).toContain('4 Пары нет *')
    expect(d.notes).toEqual(whole.notes)
  })
  for (const text of ['нет ---', '--- нет ---', 'Пары нет', 'нет занятий', 'пары не будет', 'отмена', 'Пара отменена']) {
    it(`«${text}» — тоже отмена: и в объединённой ячейке, и в обычной`, () => {
      const row = (rows: string[][]): number => rows.findIndex((x, k) => k >= at(rows, 'РС02-24') && x[1].startsWith('4'))
      const wide = typo('22', (rows, grid) => merge(rows, grid, row(rows), 2, text, 3))
      const plain = typo('22', (rows) => { rows[row(rows)][3] = text })
      for (const d of [wide, plain]) {
        const r = d.rows.find((x) => x.group === 'РС02-24' && x.n === 4)!
        expect([r.subject, r.room]).toEqual(['', ''])
        expect(shown(d, 'РС02-24')).toContain('4 Пары нет *')
      }
    })
  }
})

describe('одна строка на несколько групп', () => {
  const own = (d: SubsDoc, g: string): string[] => d.rows.filter((r) => r.group === g).map((r) => `${r.n} ${r.subject}`)
  it('замену получает каждая из названных групп, вместе со строками «-//-» под ней', () => {
    const d = typo('22', (rows) => { const r = at(rows, 'РС02-26'); rows[r][0] = 'РС02-26, РС02-25'; rows.splice(r + 1, 0, ['-//-', '6', '7', 'История', 'Рудик В.А.', '---', '---']) })
    for (const g of ['РС02-26', 'РС02-25']) expect(own(d, g)).toContain('6 История')
    // свои строки у РС02-25 в файле тоже есть: к ним добавились чужие
    expect(own(d, 'РС02-25').length).toBe(own(whole, 'РС02-25').length + own(d, 'РС02-26').length)
    expect(d.unparsed).toEqual([])
  })
  it('«Все группы» и «1 и 2 курс» с номером пары — замена у всех, кого назвали, а не у группы выше', () => {
    const all = typo('22', (rows) => { rows.push(['Все группы', '4', 'акт. зал', 'Собрание', 'Рудик В.А.', '---', '---']) })
    expect(tt.groups.filter((g) => !own(all, g).includes('4 Собрание'))).toEqual([])
    const two = typo('22', (rows) => { rows.push(['1 и 2 курс', '4', 'акт. зал', 'Собрание', 'Рудик В.А.', '---', '---']) })
    expect(tt.groups.filter((g) => own(two, g).includes('4 Собрание'))).toEqual(tt.groups.filter((g) => [1, 2].includes(tt.courses![g])))
  })
  it('в списке есть незнакомая группа: остальные получают замену, о ней предупреждение', () => {
    const d = typo('22', (rows) => { rows.push(['РС02-25, РС02-52', '6', '7', 'История', 'Рудик В.А.', '---', '---']) })
    expect(own(d, 'РС02-25')).toContain('6 История')
    expect(d.unparsed).toEqual(['РС02-52 · 6 · 7 · История · Рудик В.А.'])
  })
  for (const [cell, good, bad] of [['ТМЗ, ЛХ02-23', ['ЛХ02-23'], 'ТМЗ'], ['С02-26, ЛХ02-23', ['ЛХ02-23'], ''], ['РС-О2-26, РС02-25', ['РС02-26', 'РС02-25'], ''], ['Группы РС02-26, РС02-25', ['РС02-25'], '']] as [string, string[], string][]) {
    it(`«${cell}»: ошибка в одном названии не отнимает замену у остальных`, () => {
      const d = typo('22', (rows) => { rows.push([cell, '6', '7', 'История', 'Рудик В.А.', '---', '---']) })
      for (const g of good) expect(own(d, g)).toContain('6 История')
      if (bad) expect(d.unparsed).toEqual([`${bad} · 6 · 7 · История · Рудик В.А.`])
      const note = typo('22', (rows, grid) => { rows.push([cell, 'ЭКСКУРСИЯ']); grid.push([0, 1]) })
      if (bad) { expect(note.notes.at(-1)).toEqual({ groups: good, text: 'ЭКСКУРСИЯ' }); expect(note.unparsed).toEqual([`${bad} · ЭКСКУРСИЯ`]) }
    })
  }
  it('«1-й и 2-й курс» — то же, что «1 и 2 курс»', () => {
    for (const cell of ['1-й и 2-й курс', '1й, 2й курс', '1, 2 курс']) {
      const d = typo('22', (rows) => { rows.push([cell, '4', 'акт. зал', 'Собрание', 'Рудик В.А.', '---', '---']) })
      expect(tt.groups.filter((g) => own(d, g).includes('4 Собрание'))).toEqual(tt.groups.filter((g) => [1, 2].includes(tt.courses![g])))
      expect(d.unparsed).toEqual([])
    }
  })
  it('объединённая ячейка с текстом — это занятие, а не «Пары нет»', () => {
    for (const count of [3, 5]) {
      const d = typo('22', (rows, grid) => {
        const r = rows.findIndex((x, k) => k >= at(rows, 'РС02-24') && x[1].startsWith('4'))
        rows[r].splice(2, count, 'Экскурсия на завод'); grid[r].splice(3, count - 1)
      })
      expect(shown(d, 'РС02-24')).toContain('4 Экскурсия на завод *')
    }
  })
})

describe('группа написана с ошибкой', () => {
  it('объявление для незнакомой группы не теряется, остальные группы строки его видят', () => {
    for (const bad of ['ТЭ13-42', 'ПМ4-24']) {
      const d = typo('22', (rows) => { const r = rows.find((x) => x[0].includes('ПМ04-24'))!; r[0] = r[0].replace(/\s/g, '').replace('ПМ04-24', bad) })
      expect(d.unparsed).toHaveLength(1)
      expect(d.unparsed[0]).toMatch(new RegExp(`^${bad} · `))
      expect(dayView(tt, 'ТЭ13-23', '2026-12-22', 'upper', d).notes).toHaveLength(1)
    }
  })
  it('пропущенный дефис, буква О вместо нуля, лишняя запятая: группа узнаётся', () => {
    for (const bad of ['РС0224', 'РСО2-24', 'РС-02-24', 'РС02-24,', 'РС02_24']) {
      const d = typo('22', (rows) => { rows[at(rows, 'РС02-24')][0] = bad })
      expect([bad, shown(d, 'РС02-24')]).toEqual([bad, shown(whole, 'РС02-24')])
      expect(d.unparsed).toEqual([])
    }
  })
  it('незнакомая группа: предупреждение видят похожие группы, а не весь колледж', () => {
    const d = typo('23', (rows) => { rows[at(rows, 'РС02-24')][0] = 'РС02-42' })
    const v = dayView(tt, 'РС02-24', '2026-12-23', 'upper', d)
    expect(v.warn).toBe(true)
    expect(dayText(v)).toContain('прочитан не весь')
    expect(dayText(v)).not.toContain('Замен нет')
    expect(dayView(tt, 'ЛХ02-24', '2026-12-23', 'upper', d).warn).toBe(false)
  })
  it('названия групп в расписании приводятся к одному виду', () => {
    expect(tt.groups.map(groupName)).toEqual(tt.groups)
    for (const s of ['РС 02-24', 'РС02–24', 'рс02-24', 'PC02-24', ' РС02 - 24']) expect(groupName(s)).toBe('РС02-24')
    expect(groupName('дп03-26С')).toBe('ДП03-26с')
  })
})

describe('номер пары', () => {
  const pairOf = (cell: string, before?: string): [number, number][] => {
    const row = (g: string, n: string): string[] => [g, n, '7', 'ФК', 'Батрачук', '---', '---']
    const d = parseSubs({ paragraphs: ['Замены на 22 декабря 2026'], tables: [[...(before ? [row('РС02-24', before)] : []), row(before ? '-//-' : 'РС02-24', cell)]] })
    return d.rows.map((r) => [r.n, r.half])
  }
  it('«3,2», «4-2», «2-1» — половина пары, а не список пар', () => {
    expect(pairOf('3,2')).toEqual([[3, 2]])
    expect(pairOf('4-2')).toEqual([[4, 2]])
    expect(pairOf('2-1лр')).toEqual([[2, 1]])
    expect(pairOf('1-1')).toEqual([[1, 1]])
  })
  it('«1-2», «3,4», «3 и 2» — список; «1-2» сразу после «1/1» — вторая половина', () => {
    expect(pairOf('1-2')).toEqual([[1, 0], [2, 0]])
    expect(pairOf('3,4')).toEqual([[3, 0], [4, 0]])
    expect(pairOf('3 и 2')).toEqual([[3, 0], [2, 0]])
    expect(pairOf('1-2', '1/1')).toEqual([[1, 1], [1, 2]])
  })
  it('«---/КС» — занятие одной подгруппы', () => {
    const doc = bindGroups(parseSubs(readDocx(file('subs-2026-12-08.docx')), '', '2026-12-07'), tt)
    expect(doc.rows.filter((r) => r.group === 'РС02-23').map((r) => r.subject)).toEqual(expect.arrayContaining(['КС (одна подгруппа)', 'ПСС (одна подгруппа)']))
  })
})

describe('дата и неделя', () => {
  const t = [['ПМ04-23', '1', '7', 'ФК', 'Батрачук', '---', '---']]
  const parse = (doc: string, site: string, today: string, anchor: { date: string; week: 'upper' | 'lower' } | null = null): SubsDoc => parseSubs({ paragraphs: [doc], tables: [t] }, site, today, anchor)
  it('неделя берётся из того заголовка, чья дата выбрана', () => {
    const d = parse('Замены на 26 декабря (суббота) верхняя неделя 2026г.', 'Замены на 28 декабря (понедельник) нижняя неделя 2026 года', '2026-12-27')
    expect([d.date, d.week]).toEqual(['2026-12-28', 'lower'])
  })
  it('заголовки спорят о неделе: решает чередование', () => {
    const a = { date: '2026-12-23', week: 'upper' as const }
    expect(parse('28 декабря (понедельник) верхняя неделя замены', 'Замены на 28 декабря нижняя неделя', '2026-12-27', a).week).toBe('lower')
    // оба говорят одно — верим им: в новом семестре чередование может начаться заново
    expect(parse('28 декабря (понедельник) верхняя неделя замены', 'Замены на 28 декабря верхняя неделя', '2026-12-27', a).week).toBe('upper')
    expect(parse('28 декабря (понедельник) замены', '', '2026-12-27', a).week).toBe('lower')
  })
  it('в январе забыли сменить год: день недели подсказывает верный', () => {
    expect(pickDate('4 января (понедельник) 2026г.', 'Замены на 4 января (понедельник) 2026 года', '2027-01-03')).toBe('2027-01-04')
    expect(pickDate('8 декабря (вторник) 2026г.', '', '2026-12-22')).toBe('2026-12-08')
  })
  it('дата выпала на воскресенье, а назван другой день: берём названный', () => {
    expect(pickDate('27 декабря (понедельник) 2026г.', 'Замены на 27 декабря (понедельник)', '2026-12-26')).toBe('2026-12-28')
    expect(pickDate('27 декабря 2026г.', '', '2026-12-26')).toBeNull()
    expect(pickDate('27 декабря (воскресенье) 2026г.', '', '2026-12-26')).toBe('2026-12-27')
    expect(parseRuDate('27 декабря', '2026-12-26').date).toBe('2026-12-27')
  })
})

describe('расписание Excel', () => {
  it('занятие на весь день (ЛХ02-25с, суббота) видно на всех трёх парах', () => {
    const v = dayView(tt, 'ЛХ02-25с', '2026-12-26', 'upper', null)
    expect(v.pairs.map((p) => p.n)).toEqual([1, 2, 3])
    expect(new Set(v.pairs.map((p) => p.items[0].subject)).size).toBe(1)
  })
  it('ТМ3, пятница, третья пара: на каждой неделе одно занятие', () => {
    const on = (w: 'upper' | 'lower'): string[] => dayView(tt, 'ТМ3', '2026-12-18', w, null).pairs.find((p) => p.n === 3)!.items.map((i) => i.subject)
    expect(on('upper')).toHaveLength(1)
    expect(on('lower')).toHaveLength(1)
    expect(on('upper')).not.toEqual(on('lower'))
  })
  it('занятие только во второй половине пары: бот пишет его настоящее время', () => {
    const t = dayText(dayView(tt, 'РС02-24', '2026-12-28', 'lower', null))
    expect(t).toContain('8:55–9:40')
    expect(t).not.toContain('8:00–9:40')
  })
})

describe('день без файла', () => {
  const day = (doc: Partial<SubsDoc>) => ({ doc: { title: '', date: null, week: null, rows: [], notes: [], unparsed: [], ...doc } })
  const note = (text: string) => day({ notes: [{ groups: ['ПМ04-24'], text }] })
  const kind = (k: Parameters<typeof noFile>[0], date: string, today = date): string | undefined => noFile(k, 'ПМ04-24', date, today)?.kind
  it('практика помнится, пока не кончилась и пока не похоже на каникулы', () => {
    const k = { subs: { '2026-12-08': note('ПРАКТИКА') } }
    expect(kind(k, '2026-12-16', '2026-12-15')).toBe('practice')
    expect(kind(k, '2026-12-17')).toBe('holidays')
    const until = { subs: { '2026-12-08': note('с 28 ноября по 11 декабря 2026г. Обучение') } }
    expect(kind(until, '2026-12-11')).toBe('practice')
    expect(kind(until, '2026-12-12')).toBe('chat')
  })
  it('файл не читается или сайт не открывается: так и сказано, без «на сайте нет»', () => {
    const subs = { '2026-12-22': day({}) }
    const u = noFile({ subs, unread: [{ title: '', url: 'http://x/a.pdf', date: '2026-12-23' }] }, 'ПМ04-24', '2026-12-23', '2026-12-22')!
    expect([u.kind, u.status, u.hint, u.url]).toEqual(['unread', 'Замены выложены, но файл не читается', '', 'http://x/a.pdf'])
    const d = noFile({ subs, down: '2026-12-22T14:30:00.000Z' }, 'ПМ04-24', '2026-12-23', '2026-12-22')!
    expect(d.status).toBe('Сайт колледжа не открывается')
    expect(d.hint).toMatch(/с 17:30[\s\S]*чате общаги/)
  })
  it('практика: на далёкие даты не распространяется; сайт лежит или файл не читается — пары всё равно под вопросом', () => {
    const subs = { '2026-12-22': note('ПРАКТИКА') }
    expect(kind({ subs }, '2026-12-29', '2026-12-22')).toBe('practice')
    expect(noFile({ subs }, 'ПМ04-24', '2027-03-10', '2026-12-22')!.hint).toBe('')
    for (const more of [{}, { down: '2026-12-22T14:30:00.000Z' }, { unread: [{ title: '', url: 'u', date: '2026-12-23' }] }]) expect(noFile({ subs, ...more }, 'ПМ04-24', '2026-12-23', '2026-12-22')!.doubt).toBe(true)
    expect(noFile({ subs: { '2026-12-22': day({}) } }, 'ПМ04-24', '2026-12-23', '2026-12-22')!.doubt).toBeFalsy()
  })
  it('после каникул выложили файл, а он не читается: колледж работает, пары не под вопросом', () => {
    const k = { subs: { '2026-12-23': day({}) }, unread: [{ title: '', url: 'u', date: '2027-01-11' }] }
    expect(noFile(k, 'РС02-24', '2027-01-11', '2027-01-11')).toMatchObject({ kind: 'unread', doubt: false })
    expect(noFile({ subs: k.subs }, 'РС02-24', '2027-01-11', '2027-01-11')).toMatchObject({ kind: 'holidays', doubt: true })
  })
  it('файлов нет вообще: без выдумок про каникулы', () => {
    expect(kind({ subs: {} }, '2027-02-01')).toBe('chat')
    expect(noFile({ subs: {} }, 'ПМ04-24', '2027-02-01', '2027-02-01')!.hint).not.toContain('каникулы')
  })
})
