// Слежение за страницей колледжа: что изменилось с прошлой проверки и кому об этом сказать.

import { addDays, weekday, type Week } from '../core/dates'
import type { SubsDoc } from '../core/subs'
import { groupMatches } from '../core/text'
import type { Timetable } from '../core/timetable'

/** Версия разбора файлов: после исправления ошибок увеличивается, и уже прочитанные файлы разбираются заново. */
export const PARSER = 5
/**
 * Откуда файл: title — заголовок на сайте; day — названный в заголовке день недели, если он не сходится с датой;
 * raw — замены, как они записаны в файле, до привязки к группам: когда меняется расписание, привязка делается по ним заново.
 */
export interface Source { url: string; publishedAt: string | null; hash: string; title?: string; day?: number; raw?: SubsDoc }
export interface StoredSubs extends Source { doc: SubsDoc; v?: number }
export interface Lost { title: string; url: string; date: string | null; publishedAt: string | null; gone?: boolean }
export interface State {
  timetable: { url: string; hash: string; data: Timetable; checkedAt: string; v?: number } | null
  /** замены по датам */
  subs: Record<string, StoredSubs>
  anchor: { date: string; week: Week } | null
  /** уже обработанные файлы: адрес → время публикации. Чтобы не скачивать их при каждой проверке */
  seen?: Record<string, string>
  /** выложенные замены, которые не удалось прочитать: адрес → запись */
  unread?: Record<string, Lost>
  /** о каких нечитаемых файлах уже написали: адрес → время публикации и день, когда написали. Запись может исчезнуть со страницы и вернуться */
  told?: Record<string, { at: string | null; on: string; /** писали, что файл не открывается, а не что он не читается */ gone?: boolean }>
  /** файлы, которые не скачиваются: адрес → с какого времени */
  failed?: Record<string, string>
  /** прежнее место очереди писем; теперь она хранится отдельно */
  outbox?: Letter[]
}
export type Kind = 'new' | 'again' | 'fix'
/**
 * Письмо в очереди. date — о каком дне оно (позже этого дня не нужно); kb — вместе с ним отправить обновлённые кнопки;
 * grp и kind — для какой группы написано: если человек сменил группу, письмо составляется заново; pick — просьба выбрать группу.
 */
export interface Letter { chat: number; text: string; date?: string; kb?: boolean; grp?: string; kind?: Kind; pick?: boolean }
export type Event = { type: 'subs'; date: string; again: boolean; prev: SubsDoc | null; /** файл тот же, но раньше бот понял его неверно */ fix?: boolean } | { type: 'timetable' } | { type: 'unread'; file: Lost }

export const emptyState = (): State => ({ timetable: null, subs: {}, anchor: null })

/** Какие строки замен касаются группы — для сравнения «изменилось ли что-то для неё». */
export const groupPart = (doc: SubsDoc | null, group: string): string =>
  // значения перечислены по порядку: база данных меняет порядок полей, и сравнивать объекты целиком нельзя
  doc
    ? JSON.stringify([
        doc.rows.filter((r) => groupMatches(r.group, group)).map((r) => [r.n, r.half, r.kind, r.room, r.subject, r.teacher, r.oldSubject, r.oldTeacher]),
        doc.notes.filter((n) => n.groups.some((g) => groupMatches(g, group))).map((n) => n.text),
      ])
    : '[[],[]]'

/** Учесть прочитанный файл замен. Возвращает событие, если о нём стоит сообщить. */
export function applySubs(state: State, doc: SubsDoc, meta: Source, today: string): Event | null {
  if (!doc.date) return null
  const setWeek = (): void => { if (doc.week && (!state.anchor || doc.date! >= state.anchor.date)) state.anchor = { date: doc.date!, week: doc.week } }
  const old = state.subs[doc.date]
  // на один день выложено два файла: в силе тот, что выложен позже
  if (old && old.url !== meta.url && old.publishedAt && meta.publishedAt && meta.publishedAt < old.publishedAt) return null
  if (old && old.hash === meta.hash) {
    const stale = (old.v ?? 1) !== PARSER
    if (stale) setWeek()
    state.subs[doc.date] = { ...old, ...meta, ...(stale ? { doc, v: PARSER } : {}), url: meta.url, publishedAt: meta.publishedAt ?? old.publishedAt }
    return stale && doc.date >= today ? { type: 'subs', date: doc.date, again: true, prev: old.doc, fix: true } : null
  }
  state.subs[doc.date] = { doc, ...meta, v: PARSER }
  setWeek()
  return doc.date >= today ? { type: 'subs', date: doc.date, again: !!old, prev: old?.doc ?? null } : null
}

/**
 * Колледж исправил неверную дату: прежняя запись с теми же заменами не должна остаться на чужом дне.
 * Лишней она считается, если выложенного тогда файла на сайте больше нет (или по его адресу лежит новый), а строки те же
 * либо в его заголовке был назван именно тот день недели, на который выложен новый файл. Прошедшие дни не трогаем.
 */
export function dropMoved(state: State, doc: SubsDoc, from: Source, live: Set<string>, today: string): void {
  const body = (d: SubsDoc): string => JSON.stringify(d.rows.map((r) => [r.group, r.n, r.half, r.room, r.subject, r.teacher, r.oldSubject, r.oldTeacher]))
  for (const [d, x] of Object.entries(state.subs)) {
    if (d === doc.date || d < today || (x.url !== from.url && live.has(x.url))) continue
    if (x.hash !== from.hash && !(doc.rows.length && body(x.doc) === body(doc)) && x.day !== weekday(doc.date!)) continue
    delete state.subs[d]
    if (state.anchor?.date === d && doc.week) state.anchor = { date: doc.date!, week: doc.week }
  }
}

/** Убрать замены на давно прошедшие дни. Последний прошедший файл остаётся: по нему видно практику и каникулы. */
export function prune(state: State, today: string, keepDays = 14): void {
  const limit = addDays(today, -keepDays)
  const last = Object.keys(state.subs).filter((d) => d <= today).sort().pop()
  for (const d of Object.keys(state.subs)) if (d < limit && d !== last) delete state.subs[d]
  for (const [u, t] of Object.entries(state.told ?? {})) if (t.on < limit) delete state.told![u]
}
