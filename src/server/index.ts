// Серверная часть (Supabase Edge Function): данные для приложения, ответы бота в Telegram и слежение за сайтом колледжа.
//   GET  …/data  — расписание и замены для приложения
//   POST …/tg    — сообщения от Telegram
//   POST …/tick  — проверка сайта по расписанию (вызывает база данных)

import { addDays, minskNow, weekOf, weekday } from '../core/dates'
import { dayView } from '../core/day'
import { readDocx } from '../core/docx'
import { parseSitePage } from '../core/site'
import { parseSubs } from '../core/subs'
import { parseTimetable } from '../core/timetable'
import { readXlsx } from '../core/xlsx'
import { dayText, esc, subsText } from './render'
import { applySubs, emptyState, groupPart, prune, type Event, type State } from './watch'

declare const Deno: { env: { get(name: string): string | undefined }; serve(handler: (req: Request) => Response | Promise<Response>): void }

const SITE = 'http://www.bobruisk.belstu.by/students/schedule-substitutions'
const env = (name: string): string => Deno.env.get(name) ?? ''
const DB = env('SUPABASE_URL') + '/rest/v1'
const dbHeaders = (): Record<string, string> => ({ apikey: env('SUPABASE_SERVICE_ROLE_KEY'), authorization: `Bearer ${env('SUPABASE_SERVICE_ROLE_KEY')}`, 'content-type': 'application/json' })

interface User { chat_id: number; grp: string | null; mode: 'all' | 'mine' | 'off' }

async function db(path: string, init: RequestInit = {}): Promise<unknown> {
  const res = await fetch(DB + path, { ...init, headers: { ...dbHeaders(), ...(init.headers as Record<string, string> | undefined) } })
  if (!res.ok) throw new Error(`база данных: ${res.status} ${await res.text()}`)
  const text = await res.text()
  return text ? JSON.parse(text) : null
}
async function loadState(): Promise<State> {
  const rows = (await db('/sched_kv?key=eq.state&select=value')) as { value: State }[]
  return rows[0]?.value ?? emptyState()
}
const saveState = (state: State): Promise<unknown> => db('/sched_kv', { method: 'POST', headers: { prefer: 'resolution=merge-duplicates' }, body: JSON.stringify({ key: 'state', value: state, updated_at: new Date().toISOString() }) })
const getUser = async (chat: number): Promise<User | null> => ((await db(`/sched_users?chat_id=eq.${chat}&select=chat_id,grp,mode`)) as User[])[0] ?? null
const putUser = (u: Partial<User> & { chat_id: number }): Promise<unknown> => db('/sched_users', { method: 'POST', headers: { prefer: 'resolution=merge-duplicates' }, body: JSON.stringify(u) })

// ---------- Telegram ----------

async function tg(method: string, body: unknown): Promise<{ ok: boolean; error_code?: number; description?: string }> {
  const token = env('TELEGRAM_BOT_TOKEN')
  if (!token) return { ok: false, description: 'нет токена бота' }
  const res = await fetch(`https://api.telegram.org/bot${token}/${method}`, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) })
  return (await res.json()) as { ok: boolean; error_code?: number; description?: string }
}
const appUrl = (group: string | null, date?: string): string => {
  const u = new URL(env('APP_URL'))
  if (group) u.searchParams.set('g', group)
  if (date) u.searchParams.set('d', date)
  return u.toString()
}
const keyboard = (group: string | null) => ({
  keyboard: [[{ text: 'Сегодня' }, { text: 'Завтра' }], [{ text: 'Замены' }, { text: 'Настройки' }], ...(env('APP_URL') ? [[{ text: 'Открыть расписание', web_app: { url: appUrl(group) } }]] : [])],
  resize_keyboard: true,
  is_persistent: true,
})
const openButton = (group: string, date: string) => (env('APP_URL') ? { inline_keyboard: [[{ text: 'Открыть расписание', web_app: { url: appUrl(group, date) } }]] } : undefined)
const send = (chat: number, text: string, markup?: unknown) => tg('sendMessage', { chat_id: chat, text, parse_mode: 'HTML', link_preview_options: { is_disabled: true }, ...(markup ? { reply_markup: markup } : {}) })

function groupPicker(state: State) {
  const groups = state.timetable?.data.groups ?? []
  const rows: { text: string; callback_data: string }[][] = []
  for (let i = 0; i < groups.length; i += 3) rows.push(groups.slice(i, i + 3).map((g) => ({ text: g, callback_data: `g:${g}` })))
  return { inline_keyboard: rows }
}
const MODES: Record<User['mode'], string> = { all: 'Сообщать о каждых заменах', mine: 'Только когда есть замены у моей группы', off: 'Не присылать' }
const settings = (u: User) => ({
  inline_keyboard: [...(Object.keys(MODES) as User['mode'][]).map((m) => [{ text: (u.mode === m ? '● ' : '') + MODES[m], callback_data: `m:${m}` }]), [{ text: 'Сменить группу', callback_data: 'pick' }]],
})

function viewFor(state: State, group: string, date: string) {
  const tt = state.timetable!.data
  return dayView(tt, group, date, weekOf(date, state.anchor), state.subs[date]?.doc ?? null)
}

async function onUpdate(update: any): Promise<void> {
  const state = await loadState()
  const cb = update.callback_query
  if (cb) {
    const chat: number = cb.message?.chat?.id
    const data: string = cb.data ?? ''
    if (!chat) return
    if (data.startsWith('g:')) {
      const group = data.slice(2)
      if (!state.timetable?.data.groups.includes(group)) return void (await tg('answerCallbackQuery', { callback_query_id: cb.id, text: 'Такой группы нет в расписании' }))
      await putUser({ chat_id: chat, grp: group })
      await tg('answerCallbackQuery', { callback_query_id: cb.id })
      await send(chat, `Группа <b>${esc(group)}</b>. Когда колледж выложит замены, я напишу, есть ли они у вашей группы. Расписание — кнопками ниже.`, keyboard(group))
    } else if (data.startsWith('m:')) {
      const mode = data.slice(2) as User['mode']
      if (!(mode in MODES)) return
      await putUser({ chat_id: chat, mode })
      await tg('answerCallbackQuery', { callback_query_id: cb.id, text: MODES[mode] })
      const u = await getUser(chat)
      if (u && cb.message?.message_id) await tg('editMessageReplyMarkup', { chat_id: chat, message_id: cb.message.message_id, reply_markup: settings(u) })
    } else if (data === 'pick') {
      await tg('answerCallbackQuery', { callback_query_id: cb.id })
      await send(chat, 'Выберите группу:', groupPicker(state))
    }
    return
  }
  const msg = update.message
  const chat: number | undefined = msg?.chat?.id
  if (!chat || msg.chat.type !== 'private') return
  const text: string = (msg.text ?? '').trim().toLowerCase()
  if (!state.timetable) return void (await send(chat, 'Расписание ещё не загружено с сайта колледжа. Попробуйте через несколько минут.'))
  let user = await getUser(chat)
  if (!user) {
    await putUser({ chat_id: chat, mode: 'all' })
    user = { chat_id: chat, grp: null, mode: 'all' }
  }
  if (text.startsWith('/start') || !user.grp) return void (await send(chat, 'Здесь расписание колледжа с уже учтёнными заменами. Выберите свою группу:', groupPicker(state)))
  const today = minskNow().date
  if (text === 'сегодня' || text === '/today') return void (await send(chat, dayText(viewFor(state, user.grp, today)), openButton(user.grp, today)))
  if (text === 'завтра' || text === '/tomorrow') {
    let d = addDays(today, 1)
    const sunday = weekday(d) === 0
    if (sunday) d = addDays(d, 1)
    return void (await send(chat, (sunday ? 'Завтра воскресенье. Понедельник:\n\n' : '') + dayText(viewFor(state, user.grp, d)), openButton(user.grp, d)))
  }
  if (text === 'замены' || text === '/subs') {
    // только сегодняшние и будущие: старые замены не показываем
    const dates = Object.keys(state.subs).filter((d) => d >= today).sort()
    if (!dates.length) {
      const next = weekday(addDays(today, 1)) === 0 ? addDays(today, 2) : addDays(today, 1)
      return void (await send(chat, `Новых замен на сайте нет. На ${next === addDays(today, 1) ? 'завтра' : 'понедельник'} их ещё не выложили — напишу, когда появятся.`))
    }
    for (const d of dates) await send(chat, subsText(viewFor(state, user.grp, d)).replace(/^Выложили замены/, 'Замены'), openButton(user.grp, d))
    return
  }
  if (text === 'настройки' || text === '/settings') return void (await send(chat, `Группа: <b>${esc(user.grp)}</b>\nУведомления о заменах:`, settings(user)))
  await send(chat, 'Нажмите кнопку ниже: «Сегодня», «Завтра» или «Замены».', keyboard(user.grp))
}

// ---------- слежение за сайтом ----------

const sha = async (bytes: Uint8Array): Promise<string> => [...new Uint8Array(await crypto.subtle.digest('SHA-256', bytes as BufferSource))].map((b) => b.toString(16).padStart(2, '0')).join('')
const download = async (url: string): Promise<Uint8Array> => {
  const res = await fetch(url, { headers: { 'user-agent': 'schedule-bot' } })
  if (!res.ok) throw new Error(`${url}: ${res.status}`)
  return new Uint8Array(await res.arrayBuffer())
}

async function tick(): Promise<Record<string, unknown>> {
  const state = await loadState()
  const { date: today } = minskNow()
  const report: Record<string, unknown> = {}
  const events: Event[] = []
  const page = parseSitePage(new TextDecoder().decode(await download(SITE)), SITE)
  // основное расписание: перечитываем при смене адреса и раз в сутки
  const now = new Date().toISOString()
  if (page.timetableUrl && (!state.timetable || state.timetable.url !== page.timetableUrl || state.timetable.checkedAt.slice(0, 10) !== now.slice(0, 10))) {
    const bytes = await download(page.timetableUrl)
    const hash = await sha(bytes)
    if (!state.timetable || state.timetable.hash !== hash) {
      const data = parseTimetable(readXlsx(bytes))
      if (state.timetable) events.push({ type: 'timetable' })
      state.timetable = { url: page.timetableUrl, hash, data, checkedAt: now }
    } else state.timetable = { ...state.timetable, url: page.timetableUrl, checkedAt: now }
  }
  const failed: string[] = []
  for (const s of page.subs) {
    const known = Object.values(state.subs).find((x) => x.url === s.url && x.publishedAt === s.publishedAt)
    if (known) continue
    try {
      const bytes = await download(s.url)
      const doc = parseSubs(readDocx(bytes), s.title, today)
      const ev = applySubs(state, doc, { url: s.url, publishedAt: s.publishedAt, hash: await sha(bytes) }, today)
      if (ev) events.push(ev)
    } catch (e) {
      failed.push(`${s.title}: ${String(e)}`)
    }
  }
  prune(state, today)
  await saveState(state)
  report.events = events.map((e) => (e.type === 'subs' ? `${e.type}:${e.date}${e.again ? ':again' : ''}` : e.type))
  if (failed.length) report.failed = failed

  // рассылка
  let sent = 0
  if (events.length && state.timetable && env('TELEGRAM_BOT_TOKEN')) {
    const users = (await db('/sched_users?grp=not.is.null&mode=neq.off&select=chat_id,grp,mode')) as User[]
    for (const ev of events) {
      for (const u of users) {
        if (!u.grp || !state.timetable.data.groups.includes(u.grp)) continue
        let text: string
        let markup: unknown
        if (ev.type === 'timetable') text = 'Колледж обновил основное расписание. В боте и приложении уже новое.'
        else {
          const cur = state.subs[ev.date].doc
          // перевыложенный файл: пишем только тем, у кого что-то поменялось
          if (ev.again && groupPart(ev.prev, u.grp) === groupPart(cur, u.grp)) continue
          const v = viewFor(state, u.grp, ev.date)
          if (u.mode === 'mine' && v.subs !== 'yes' && !ev.again) continue
          text = subsText(v, ev.again)
          markup = openButton(u.grp, ev.date)
        }
        const r = await send(u.chat_id, text, markup)
        if (r.ok) sent++
        else if (r.error_code === 403) await putUser({ chat_id: u.chat_id, mode: 'off' }) // бота заблокировали
        await new Promise((done) => setTimeout(done, 40))
      }
    }
  }
  report.sent = sent
  // адрес для сообщений Telegram регистрируется сам, как только появился токен бота
  if (env('TELEGRAM_BOT_TOKEN')) {
    const hook = `${env('SUPABASE_URL')}/functions/v1/sched/tg`
    const flag = (await db('/sched_kv?key=eq.webhook&select=value')) as { value: string }[]
    if (flag[0]?.value !== hook) {
      const r = await tg('setWebhook', { url: hook, secret_token: env('WEBHOOK_SECRET'), allowed_updates: ['message', 'callback_query'] })
      report.webhook = r.ok ? 'set' : r.description
      if (r.ok) {
        await db('/sched_kv', { method: 'POST', headers: { prefer: 'resolution=merge-duplicates' }, body: JSON.stringify({ key: 'webhook', value: hook, updated_at: now }) })
        await tg('setMyCommands', { commands: [{ command: 'today', description: 'Расписание на сегодня' }, { command: 'tomorrow', description: 'Расписание на завтра' }, { command: 'subs', description: 'Замены' }, { command: 'settings', description: 'Группа и уведомления' }] })
        if (env('APP_URL')) await tg('setChatMenuButton', { menu_button: { type: 'web_app', text: 'Расписание', web_app: { url: env('APP_URL') } } })
      }
    }
  }
  return report
}

// ---------- вход ----------

const CORS = { 'access-control-allow-origin': '*', 'access-control-allow-headers': 'content-type', 'access-control-allow-methods': 'GET, OPTIONS' }
const json = (body: unknown, status = 200, extra: Record<string, string> = {}): Response => new Response(JSON.stringify(body), { status, headers: { 'content-type': 'application/json; charset=utf-8', ...extra } })

Deno.serve(async (req) => {
  const route = new URL(req.url).pathname.split('/').filter(Boolean).pop()
  try {
    if (req.method === 'OPTIONS') return new Response(null, { status: 204, headers: CORS })
    if (route === 'data' && req.method === 'GET') {
      const state = await loadState()
      const today = minskNow().date
      const subs = Object.fromEntries(Object.entries(state.subs).filter(([d]) => d >= addDays(today, -6)).map(([d, s]) => [d, { doc: s.doc, url: s.url, publishedAt: s.publishedAt }]))
      return json({ timetable: state.timetable?.data ?? null, timetableUrl: state.timetable?.url ?? null, subs, anchor: state.anchor, today, bot: env('BOT_NAME') || null }, 200, { ...CORS, 'cache-control': 'public, max-age=60' })
    }
    if (route === 'tg' && req.method === 'POST') {
      if (!env('WEBHOOK_SECRET') || req.headers.get('x-telegram-bot-api-secret-token') !== env('WEBHOOK_SECRET')) return json({ error: 'forbidden' }, 403)
      const update = await req.json()
      try {
        await onUpdate(update)
      } catch (e) {
        console.error('tg', e)
      }
      return json({ ok: true }) // Telegram не должен повторять сообщение из-за нашей ошибки
    }
    if (route === 'tick' && req.method === 'POST') {
      if (!env('CRON_SECRET') || req.headers.get('x-cron-secret') !== env('CRON_SECRET')) return json({ error: 'forbidden' }, 403)
      return json(await tick())
    }
    return json({ error: 'not found' }, 404)
  } catch (e) {
    console.error(route, e)
    return json({ error: String(e) }, 500)
  }
})
