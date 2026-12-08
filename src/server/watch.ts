// Слежение за страницей колледжа: что изменилось с прошлой проверки и кому об этом сказать.

import type { Week } from '../core/dates'
import type { SubsDoc } from '../core/subs'
import { groupMatches } from '../core/text'
import type { Timetable } from '../core/timetable'

export interface StoredSubs { doc: SubsDoc; url: string; publishedAt: string | null; hash: string }
export interface State {
  timetable: { url: string; hash: string; data: Timetable; checkedAt: string } | null
  /** замены по датам */
  subs: Record<string, StoredSubs>
  anchor: { date: string; week: Week } | null
  /** уже обработанные файлы: адрес → время публикации. Чтобы не скачивать их при каждой проверке */
  seen?: Record<string, string>
  /** выложенные замены, которые не удалось прочитать: адрес → запись */
  unread?: Record<string, { title: string; url: string; date: string | null; publishedAt: string | null }>
  /** письма, которые ещё не отправлены (рассылка продолжится при следующей проверке) */
  outbox?: { chat: number; text: string; date?: string; group?: string }[]
}
export type Event = { type: 'subs'; date: string; again: boolean; prev: SubsDoc | null } | { type: 'timetable' } | { type: 'unread'; title: string; url: string }

export const emptyState = (): State => ({ timetable: null, subs: {}, anchor: null })

/** Какие строки замен касаются группы — для сравнения «изменилось ли что-то для неё». */
export const groupPart = (doc: SubsDoc | null, group: string): string =>
  doc ? JSON.stringify([doc.rows.filter((r) => groupMatches(r.group, group)), doc.notes.filter((n) => n.groups.some((g) => groupMatches(g, group)))]) : '[[],[]]'

/** Учесть прочитанный файл замен. Возвращает событие, если о нём стоит сообщить. */
export function applySubs(state: State, doc: SubsDoc, meta: { url: string; publishedAt: string | null; hash: string }, today: string): Event | null {
  if (!doc.date) return null
  const old = state.subs[doc.date]
  // на один день выложено два файла: в силе тот, что выложен позже
  if (old && old.url !== meta.url && old.publishedAt && meta.publishedAt && meta.publishedAt < old.publishedAt) return null
  if (old && old.hash === meta.hash) {
    state.subs[doc.date] = { ...old, url: meta.url, publishedAt: meta.publishedAt ?? old.publishedAt }
    return null
  }
  state.subs[doc.date] = { doc, ...meta }
  if (doc.week && (!state.anchor || doc.date >= state.anchor.date)) state.anchor = { date: doc.date, week: doc.week }
  state.seen ??= {}
  return doc.date >= today ? { type: 'subs', date: doc.date, again: !!old, prev: old?.doc ?? null } : null
}

/** Убрать замены на давно прошедшие дни. */
export function prune(state: State, today: string, keepDays = 14): void {
  const limit = new Date(new Date(today + 'T00:00:00Z').getTime() - keepDays * 86400000).toISOString().slice(0, 10)
  for (const d of Object.keys(state.subs)) if (d < limit) delete state.subs[d]
}
