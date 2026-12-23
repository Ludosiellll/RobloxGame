import { readFileSync } from 'node:fs'
import { describe, expect, it } from 'vitest'
import { dayView } from '../src/core/day'
import { readDocx } from '../src/core/docx'
import { parseSubs } from '../src/core/subs'
import { parseTimetable } from '../src/core/timetable'
import { readXlsx } from '../src/core/xlsx'
import { dayText, pairsWord, subsText } from '../src/server/render'
import { applySubs, emptyState, groupPart, prune } from '../src/server/watch'

const file = (name: string): Uint8Array => new Uint8Array(readFileSync(`tests/fixtures/${name}`))
const tt = parseTimetable(readXlsx(file('sched.xlsx')))
const subs = parseSubs(readDocx(file('subs-2026-12-08.docx')))

describe('тексты бота', () => {
  it('склоняет «пара»', () => {
    expect([1, 2, 5, 11, 21, 22].map(pairsWord)).toEqual(['1 пара', '2 пары', '5 пар', '11 пар', '21 пара', '22 пары'])
  })
  it('расписание на день: замены выделены, половины пары со своим временем', () => {
    const t = dayText(dayView(tt, 'ЛХ02-26/1', '2026-12-08', 'upper', subs))
    expect(t).toContain('<b>Вторник, 8 декабря</b> · верхняя неделя')
    expect(t).toContain('ЛХ02-26/1 · Замены: 2 пары')
    expect(t).toContain('1 пара\n8:00–8:45  Физическая культура — ауд. с/з, Батрачук Е.И., Соловьева Т.И.')
    expect(t).toContain('2 пара · 9:50–11:30\n<b>Биология</b> — ауд. 226, Саливон Л.В.\n   замена вместо: Физика, Тесленко Б.Б.')
  })
  it('сообщение о заменах говорит прямо, есть они для группы или нет', () => {
    expect(subsText(dayView(tt, 'ЛХ02-26/2', '2026-12-08', 'upper', subs))).toBe('Выложили замены: вторник, 8 декабря (верхняя неделя)\n\nДля ЛХ02-26/2 замен нет.')
    const mine = subsText(dayView(tt, 'ЛХ02-26/1', '2026-12-08', 'upper', subs))
    expect(mine).toContain('<b>ЛХ02-26/1</b> — 2 пары')
    expect(mine).not.toContain('Английский')
    expect(subsText(dayView(tt, 'РС02-24', '2026-12-08', 'upper', subs))).toContain('Практика')
  })
})

describe('слежение за заменами', () => {
  const meta = { url: 'u1', publishedAt: null, hash: 'h1' }
  it('новый файл — событие; тот же файл второй раз — тишина; старый день не объявляется', () => {
    const st = emptyState()
    expect(applySubs(st, subs, meta, '2026-12-07')).toMatchObject({ type: 'subs', date: '2026-12-08', again: false })
    expect(st.anchor).toEqual({ date: '2026-12-08', week: 'upper' })
    expect(applySubs(st, subs, meta, '2026-12-07')).toBeNull()
    expect(applySubs(emptyState(), subs, meta, '2026-12-09')).toBeNull()
  })
  it('файл перевыложили: событие «изменились», и видно, для каких групп', () => {
    const st = emptyState()
    applySubs(st, subs, meta, '2026-12-07')
    const next = { ...subs, rows: subs.rows.filter((r) => !(r.group === 'ЛХ02-26/1' && r.n === 3)) }
    const ev = applySubs(st, next, { ...meta, hash: 'h2' }, '2026-12-07')
    expect(ev).toMatchObject({ type: 'subs', again: true })
    const prev = ev && ev.type === 'subs' ? ev.prev : null
    expect(groupPart(prev, 'ЛХ02-26/1')).not.toBe(groupPart(next, 'ЛХ02-26/1'))
    expect(groupPart(prev, 'РС02-26')).toBe(groupPart(next, 'РС02-26'))
  })
  it('замены старше двух недель удаляются, кроме последнего прошедшего файла', () => {
    const st = emptyState()
    applySubs(st, subs, meta, '2026-12-07')
    prune(st, '2026-12-20')
    expect(Object.keys(st.subs)).toEqual(['2026-12-08'])
    prune(st, '2026-12-23')
    expect(Object.keys(st.subs)).toEqual(['2026-12-08'])
    st.subs['2026-12-22'] = st.subs['2026-12-08']
    prune(st, '2026-12-23')
    expect(Object.keys(st.subs)).toEqual(['2026-12-22'])
  })
})
