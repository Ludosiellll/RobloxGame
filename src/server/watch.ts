// Слежение за страницей колледжа: что изменилось с прошлой проверки и кому об этом сказать.

import type { Week } from '../core/dates'
import type { SubsDoc } from '../core/subs'
import { groupMatches } from '../core/text'
import type { Timetable } from '../core/timetable'

/** Версия разбора файлов: после исправления ошибок увеличивается, и уже прочитанные файлы разбираются заново. */
export const PARSER = 2
export interface StoredSubs { doc: SubsDoc; url: string; publishedAt: string | null; hash: string; v?: number }
export interface State {
  timetable: { url: string; hash: string; data: Timetable; checkedAt: string; v?: number } | null
  /** замены по датам */
  subs: Record<string, StoredSubs>
  anchor: { date: string; week: Week } | null
  /** уже обработанные файлы: адрес → время публикации. Чтобы не скачивать их при каждой проверке */
  seen?: Record<string, string>
  /** выложенные замены, которые не удалось прочитать: адрес → запись */
  unread?: Record<string, { title: string; url: string; date: string | null; publishedAt: string | null }>
  /** прежнее место очереди писем; теперь она хранится отдельно */
  outbox?: Letter[]
}
/** Письмо в очереди. kb — вместе с ним отправить обновлённые кнопки. */
export interface Letter { chat: number; text: string; date?: string; kb?: boolean }
export type Event = { type: 'subs'; date: string; again: boolean; prev: SubsDoc | null; /** файл тот же, но раньше бот понял его неверно */ fix?: boolean } | { type: 'timetable' } | { type: 'unread'; title: string; url: string }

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
export function applySubs(state: State, doc: SubsDoc, meta: { url: string; publishedAt: string | null; hash: string }, today: string): Event | null {
  if (!doc.date) return null
  const old = state.subs[doc.date]
  // на один день выложено два файла: в силе тот, что выложен позже
  if (old && old.url !== meta.url && old.publishedAt && meta.publishedAt && meta.publishedAt < old.publishedAt) return null
  if (old && old.hash === meta.hash) {
    const stale = (old.v ?? 1) !== PARSER
    state.subs[doc.date] = { ...old, ...(stale ? { doc, v: PARSER } : {}), url: meta.url, publishedAt: meta.publishedAt ?? old.publishedAt }
    return stale && doc.date >= today ? { type: 'subs', date: doc.date, again: true, prev: old.doc, fix: true } : null
  }
  state.subs[doc.date] = { doc, ...meta, v: PARSER }
  if (doc.week && (!state.anchor || doc.date >= state.anchor.date)) state.anchor = { date: doc.date, week: doc.week }
  state.seen ??= {}
  return doc.date >= today ? { type: 'subs', date: doc.date, again: !!old, prev: old?.doc ?? null } : null
}

/** Убрать замены на давно прошедшие дни. */
export function prune(state: State, today: string, keepDays = 14): void {
  const limit = new Date(new Date(today + 'T00:00:00Z').getTime() - keepDays * 86400000).toISOString().slice(0, 10)
  for (const d of Object.keys(state.subs)) if (d < limit) delete state.subs[d]
}
