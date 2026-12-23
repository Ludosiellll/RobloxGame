// Серверная часть (Supabase Edge Function): данные для приложения, ответы бота в Telegram и слежение за сайтом колледжа.
//   GET  …/data  — расписание и замены для приложения
//   POST …/me    — группа того, кто открыл приложение в Telegram (узнать или сменить)
//   POST …/tg    — сообщения от Telegram
//   POST …/tick  — проверка сайта по расписанию (вызывает база данных)

import { addDays, minskNow, parseRuDate, weekOf } from '../core/dates'
import { bindGroups } from '../core/bind'
import { dayView } from '../core/day'
import { readDocx } from '../core/docx'
import { ASK_CHAT, dayHint, onDay } from '../core/hints'
import { dayOff, nextStudyDay } from '../core/holidays'
import { parseSitePage, type SitePage, type SiteSub } from '../core/site'
import { parseSubs } from '../core/subs'
import { parseTimetable } from '../core/timetable'
import { readXlsx } from '../core/xlsx'
import { chatKey, checkChatKey, checkInitData } from './initdata'
import { dayText, esc, subsText } from './render'
import { applySubs, emptyState, groupPart, PARSER, prune, type Event, type Letter, type State } from './watch'

declare const Deno: { env: { get(name: string): string | undefined }; serve(handler: (req: Request) => Response | Promise<Response>): void }

const SITE = 'http://www.bobruisk.belstu.by/students/schedule-substitutions'
const env = (name: string): string => Deno.env.get(name) ?? ''
const DB = env('SUPABASE_URL') + '/rest/v1'
const dbHeaders = (): Record<string, string> => ({ apikey: env('SUPABASE_SERVICE_ROLE_KEY'), authorization: `Bearer ${env('SUPABASE_SERVICE_ROLE_KEY')}`, 'content-type': 'application/json' })

interface User { chat_id: number; grp: string | null; mode: 'all' | 'mine' | 'off'; blocked?: boolean; kb?: number }
/** Версия кнопок под полем ввода: увеличивается, когда они меняются, и бот присылает их заново. */
const KB = 9

async function db(path: string, init: RequestInit = {}): Promise<unknown> {
  const res = await fetch(DB + path, { signal: AbortSignal.timeout(15000), ...init, headers: { ...dbHeaders(), ...(init.headers as Record<string, string> | undefined) } })
  if (!res.ok) throw new Error(`база данных: ${res.status} ${await res.text()}`)
  const text = await res.text()
  return text ? JSON.parse(text) : null
}
async function loadKv(): Promise<{ state: State; outbox: Letter[] }> {
  const rows = (await db('/sched_kv?key=in.(state,outbox)&select=key,value')) as { key: string; value: unknown }[]
  const get = (k: string): unknown => rows.find((r) => r.key === k)?.value
  const state = (get('state') as State | undefined) ?? emptyState()
  const outbox = [...(state.outbox ?? []), ...((get('outbox') as Letter[] | undefined) ?? [])]
  delete state.outbox
  return { state, outbox }
}
const loadState = async (): Promise<State> => (await loadKv()).state
/** Все записи сохраняются одним запросом: либо все, либо ни одной. */
const saveKv = (values: Record<string, unknown>): Promise<unknown> => db('/sched_kv', { method: 'POST', headers: { prefer: 'resolution=merge-duplicates' }, body: JSON.stringify(Object.entries(values).map(([key, value]) => ({ key, value, updated_at: new Date().toISOString() }))) })
const getUser = async (chat: number): Promise<User | null> => ((await db(`/sched_users?chat_id=eq.${chat}&select=chat_id,grp,mode,blocked,kb`)) as User[])[0] ?? null
const putUser = (u: Partial<User> & { chat_id: number }): Promise<unknown> => db('/sched_users', { method: 'POST', headers: { prefer: 'resolution=merge-duplicates' }, body: JSON.stringify(u) })

// ---------- Telegram ----------

/** Аватарка бота — файл из public. Новую картинку кладите под новым именем: бот увидит, что имя сменилось, и поставит её сам. */
const AVATAR = 'goose.jpg'

async function tg(method: string, body: unknown): Promise<{ ok: boolean; error_code?: number; description?: string }> {
  const token = env('TELEGRAM_BOT_TOKEN')
  if (!token) return { ok: false, description: 'нет токена бота' }
  const res = await fetch(`https://api.telegram.org/bot${token}/${method}`, { signal: AbortSignal.timeout(15000), method: 'POST', ...(body instanceof FormData ? { body } : { headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) }) })
  return (await res.json()) as { ok: boolean; error_code?: number; description?: string }
}
const appUrl = (params: Record<string, string>): string => {
  const u = new URL(env('APP_URL'))
  for (const [k, v] of Object.entries(params)) u.searchParams.set(k, v)
  return u.toString()
}
/** Кнопки под полем ввода. Группы в адресе нет: приложение спрашивает её у сервера по ключу, поэтому кнопка не устаревает. */
const keyboard = async (chat: number) => ({
  keyboard: [[{ text: 'Сегодня' }, { text: 'Завтра' }], [{ text: 'Замены' }, { text: 'Настройки' }], ...(env('APP_URL') ? [[{ text: 'Открыть расписание', web_app: { url: appUrl({ u: await chatKey(chat, env('WEBHOOK_SECRET')) }) } }]] : [])],
  resize_keyboard: true,
  is_persistent: true,
})
const openButton = (date: string) => (env('APP_URL') ? { inline_keyboard: [[{ text: 'Открыть расписание', web_app: { url: appUrl({ d: date }) } }]] } : undefined)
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

/** Ответ с расписанием. Тому, у кого ещё старые кнопки, вместе с ответом приходят новые. */
async function answer(u: User, text: string, date: string): Promise<void> {
  const old = (u.kb ?? 0) !== KB
  const r = await send(u.chat_id, text, old ? await keyboard(u.chat_id) : openButton(date))
  if (old && r.ok) await putUser({ chat_id: u.chat_id, kb: KB })
  u.kb = KB
}

function viewFor(state: State, group: string, date: string) {
  const tt = state.timetable!.data
  // неделя берётся из файла замен на этот день, если он есть: опечатка в другом файле её не испортит
  return dayView(tt, group, date, state.subs[date]?.doc.week ?? weekOf(date, state.anchor), state.subs[date]?.doc ?? null)
}

async function onUpdate(update: any): Promise<void> {
  const state = await loadState()
  const dayMessage = (group: string, date: string): string => dayText(viewFor(state, group, date), dayHint(state.subs, group, date, minskNow().date))
  const cb = update.callback_query
  if (cb) {
    const chat: number = cb.message?.chat?.id
    const data: string = cb.data ?? ''
    if (!chat) return
    if (data.startsWith('g:')) {
      const group = data.slice(2)
      if (!state.timetable?.data.groups.includes(group)) return void (await tg('answerCallbackQuery', { callback_query_id: cb.id, text: 'Такой группы нет в расписании' }))
      await putUser({ chat_id: chat, grp: group, blocked: false, kb: KB })
      await tg('answerCallbackQuery', { callback_query_id: cb.id })
      await send(chat, `Группа <b>${esc(group)}</b>. Когда колледж выложит замены, я напишу, есть ли они у вашей группы. Расписание — кнопками ниже.`, await keyboard(chat))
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
    user = { chat_id: chat, grp: null, mode: 'all', kb: 0 }
  }
  // человек снова пишет боту — значит, бот не заблокирован
  if (user.blocked) await putUser({ chat_id: chat, blocked: false })
  if (user.grp && !state.timetable.data.groups.includes(user.grp)) return void (await send(chat, `Группы ${esc(user.grp)} больше нет в расписании колледжа. Выберите группу заново:`, groupPicker(state)))
  if (text.startsWith('/start') || !user.grp) return void (await send(chat, 'Здесь расписание колледжа с уже учтёнными заменами. Выберите свою группу:', groupPicker(state)))
  const today = minskNow().date
  if (text === 'сегодня' || text === '/today') return answer(user, dayMessage(user.grp, today), today)
  const tomorrow = addDays(today, 1)
  // выходной, но колледж выложил файл на этот день — значит, учатся
  const study = state.subs[tomorrow] ? tomorrow : nextStudyDay(tomorrow)
  if (text === 'завтра' || text === '/tomorrow') {
    const off = study === tomorrow ? '' : dayOff(tomorrow)
    const head = !off ? '' : `${off === 'Воскресенье' ? 'Завтра воскресенье.' : `Завтра выходной: ${esc(off)}.`} Следующий учебный день:\n\n`
    return answer(user, head + dayMessage(user.grp, study), study)
  }
  if (text === 'замены' || text === '/subs') {
    // только сегодняшние и будущие: старые замены не показываем
    const dates = Object.keys(state.subs).filter((d) => d >= today).sort()
    const lost = Object.values(state.unread ?? {}).filter((u) => !u.date || u.date >= today)
    for (const u of lost) await send(chat, `«${esc(u.title || 'Замены')}»: файл выложен, но прочитать его у меня не получилось. Откройте его сами:\n${esc(u.url)}`)
    if (!dates.length && !lost.length) return void (await send(chat, `Новых замен на сайте нет. На ${onDay(study, today)} их ещё не выложили — напишу, когда появятся. ${ASK_CHAT}`))
    for (const d of dates) await answer(user, subsText(viewFor(state, user.grp, d)).replace(/^Выложили замены/, 'Замены'), d)
    return
  }
  if (text === 'настройки' || text === '/settings') return void (await send(chat, `Группа: <b>${esc(user.grp)}</b>\nУведомления о заменах:`, settings(user)))
  await send(chat, 'Нажмите кнопку ниже: «Сегодня», «Завтра» или «Замены».', await keyboard(chat))
  await putUser({ chat_id: chat, kb: KB })
}

// ---------- слежение за сайтом ----------

const sha = async (bytes: Uint8Array): Promise<string> => [...new Uint8Array(await crypto.subtle.digest('SHA-256', bytes as BufferSource))].map((b) => b.toString(16).padStart(2, '0')).join('')
const download = async (url: string): Promise<Uint8Array> => {
  const res = await fetch(url, { signal: AbortSignal.timeout(20000), headers: { 'user-agent': 'schedule-bot' } })
  if (!res.ok) throw new Error(`${url}: ${res.status}`)
  return new Uint8Array(await res.arrayBuffer())
}

class PastDate extends Error {}

async function tick(): Promise<Record<string, unknown>> {
  const { state, outbox } = await loadKv()
  state.seen ??= {}
  state.unread ??= {}
  const before = JSON.stringify(state)
  const waiting = outbox.length
  const { date: today } = minskNow()
  const now = new Date().toISOString()
  const report: Record<string, unknown> = {}
  const events: Event[] = []
  const problems: string[] = []
  let page: SitePage | null = null
  try {
    page = parseSitePage(new TextDecoder().decode(await download(SITE)), SITE)
  } catch (e) {
    problems.push(`сайт: ${String(e)}`)
  }
  if (page) {
    // основное расписание: перечитываем при смене адреса и раз в сутки; если файл не читается — остаётся прежнее
    if (page.timetableUrl && (!state.timetable || state.timetable.url !== page.timetableUrl || state.timetable.checkedAt.slice(0, 10) !== now.slice(0, 10) || state.timetable.v !== PARSER)) {
      try {
        const bytes = await download(page.timetableUrl)
        const hash = await sha(bytes)
        if (!state.timetable || state.timetable.hash !== hash || state.timetable.v !== PARSER) {
          const data = parseTimetable(readXlsx(bytes))
          if (!data.groups.length) throw new Error('в файле не нашлось ни одной группы')
          if (state.timetable && state.timetable.hash !== hash) events.push({ type: 'timetable' })
          state.timetable = { url: page.timetableUrl, hash, data, checkedAt: now, v: PARSER }
        } else state.timetable = { ...state.timetable, url: page.timetableUrl, checkedAt: now }
      } catch (e) {
        problems.push(`расписание: ${String(e)}`)
      }
    }
    // файл выложен, но прочитать его нельзя: об этом надо сказать, а не молчать как будто замен нет
    const unreadable = (s: SiteSub, dated = true): void => {
      const old = state.unread![s.url]
      if (old && old.publishedAt === s.publishedAt) return
      const date = dated ? parseRuDate(s.title, today).date : null
      state.unread![s.url] = { title: s.title, url: s.url, date, publishedAt: s.publishedAt }
      if (!date || date >= today) events.push({ type: 'unread', title: s.title, url: s.url })
    }
    for (const s of page.subs) {
      const stamp = `${PARSER}|${s.publishedAt ?? ''}`
      if (state.seen[s.url] === stamp) continue
      let bytes: Uint8Array
      try {
        bytes = await download(s.url)
      } catch (e) {
        problems.push(`${s.title}: ${String(e)}`) // сеть: попробуем при следующей проверке
        continue
      }
      try {
        const parsed = parseSubs(readDocx(bytes), s.title, today)
        const doc = state.timetable ? bindGroups(parsed, state.timetable.data) : parsed
        if (!doc.date) throw new Error('не удалось понять, на какой день замены')
        // выложили только что, а день уже прошёл: в заголовке опечатка
        if (s.publishedAt && doc.date < minskNow(new Date(s.publishedAt)).date) throw new PastDate(`дата в заголовке уже прошла: ${doc.date}`)
        const ev = applySubs(state, doc, { url: s.url, publishedAt: s.publishedAt, hash: await sha(bytes) }, today)
        if (ev) events.push(ev)
        state.seen[s.url] = stamp
        delete state.unread[s.url]
      } catch (e) {
        problems.push(`${s.title}: ${String(e)}`)
        unreadable(s, !(e instanceof PastDate))
      }
    }
    for (const s of page.unreadable) unreadable(s)
    // раньше записи на странице были, а теперь не нашлось ни одной: либо их убрали, либо сайт сменил вид
    if (!page.subs.length && !page.unreadable.length && Object.keys(state.seen).length) problems.push('на странице не нашлось ни одной записи о заменах')
    // помним только то, что сейчас есть на странице
    const live = new Set([...page.subs, ...page.unreadable].map((s) => s.url))
    for (const u of Object.keys(state.seen)) if (!live.has(u)) delete state.seen[u]
    for (const u of Object.keys(state.unread)) if (!live.has(u) || (state.unread[u].date ?? today) < today) delete state.unread[u]
  }
  prune(state, today)
  report.events = events.map((e) => (e.type === 'subs' ? `subs:${e.date}${e.again ? ':again' : ''}` : e.type))
  if (problems.length) report.problems = problems

  // письма сначала записываются в очередь и сохраняются: если рассылка оборвётся, она продолжится при следующей проверке
  if (events.length && state.timetable) {
    const users = (await db('/sched_users?grp=not.is.null&mode=neq.off&blocked=is.false&select=chat_id,grp,mode,kb')) as User[]
    for (const ev of events) {
      for (const u of users) {
        if (!u.grp || !state.timetable.data.groups.includes(u.grp)) continue
        const letter = (text: string, date?: string): void => void outbox.push({ chat: u.chat_id, text, ...(date ? { date } : {}), ...((u.kb ?? 0) !== KB ? { kb: true } : {}) })
        if (ev.type === 'timetable') letter('Колледж обновил основное расписание. В боте и приложении уже новое.')
        else if (ev.type === 'unread') letter(`Колледж выложил замены${ev.title ? ` («${esc(ev.title)}»)` : ''}, но прочитать файл у меня не получилось. Откройте его сами:\n${esc(ev.url)}`)
        else {
          const cur = state.subs[ev.date]?.doc
          if (!cur) continue
          // перевыложенный файл: пишем только тем, у кого что-то поменялось
          if (ev.again && groupPart(ev.prev, u.grp) === groupPart(cur, u.grp)) continue
          const v = viewFor(state, u.grp, ev.date)
          if (u.mode === 'mine' && v.subs !== 'yes' && !ev.again) continue
          letter(subsText(v, ev.fix ? 'fix' : ev.again ? 'again' : 'new'), ev.date)
        }
      }
    }
  }
  const changed = JSON.stringify(state) !== before
  if (changed || outbox.length !== waiting) await saveKv({ ...(changed ? { state } : {}), outbox })
  let sent = 0
  const refused: string[] = []
  if (env('TELEGRAM_BOT_TOKEN')) {
    while (outbox.length && sent < 600) {
      const m = outbox[0]
      let r: { ok: boolean; error_code?: number; description?: string }
      try {
        r = await send(m.chat, m.text, m.kb ? await keyboard(m.chat) : m.date ? openButton(m.date) : undefined)
      } catch {
        break // связь с Telegram пропала: остальное уйдёт при следующей проверке
      }
      // просят подождать или сломались на своей стороне — письмо остаётся в очереди
      if (r.error_code === 429 || (r.error_code ?? 0) >= 500) break
      outbox.shift()
      // очередь сохраняется после каждого письма: при обрыве никто не получит его дважды
      await saveKv({ outbox })
      if (r.ok) {
        sent++
        if (m.kb) await putUser({ chat_id: m.chat, kb: KB })
      } else if (r.error_code === 403) await putUser({ chat_id: m.chat, blocked: true }) // бота заблокировали; настройка уведомлений остаётся прежней
      else refused.push(`${r.error_code}: ${r.description}`)
      await new Promise((done) => setTimeout(done, 40))
    }
  }
  report.sent = sent
  if (refused.length) report.refused = refused
  if (outbox.length) report.waiting = outbox.length
  // адрес для сообщений Telegram регистрируется сам, как только появился или сменился токен бота
  if (env('TELEGRAM_BOT_TOKEN')) {
    const hook = `${env('SUPABASE_URL')}/functions/v1/sched/tg`
    const mark = `${hook}#${(await sha(new TextEncoder().encode(env('TELEGRAM_BOT_TOKEN') + env('WEBHOOK_SECRET') + env('APP_URL')))).slice(0, 16)}`
    const flags = (await db('/sched_kv?key=in.(webhook,avatar)&select=key,value')) as { key: string; value: string }[]
    const flag = (key: string): string | undefined => flags.find((f) => f.key === key)?.value
    if (flag('webhook') !== mark) {
      const r = await tg('setWebhook', { url: hook, secret_token: env('WEBHOOK_SECRET'), allowed_updates: ['message', 'callback_query'] })
      report.webhook = r.ok ? 'set' : r.description
      if (r.ok) {
        await saveKv({ webhook: mark })
        await tg('setMyCommands', { commands: [{ command: 'today', description: 'Расписание на сегодня' }, { command: 'tomorrow', description: 'Расписание на завтра' }, { command: 'subs', description: 'Замены' }, { command: 'settings', description: 'Группа и уведомления' }] })
        if (env('APP_URL')) await tg('setChatMenuButton', { menu_button: { type: 'web_app', text: 'Расписание', web_app: { url: env('APP_URL') } } })
      }
    }
    if (env('APP_URL') && flag('avatar') !== AVATAR) {
      // картинка ещё не опубликована или нет связи — попробуем при следующей проверке
      try {
        const pic = await fetch(new URL(AVATAR, env('APP_URL')).toString(), { signal: AbortSignal.timeout(15000) })
        if (pic.ok) {
          const form = new FormData()
          form.set('photo', JSON.stringify({ type: 'static', photo: 'attach://file' }))
          form.set('file', new Blob([await pic.arrayBuffer()], { type: 'image/jpeg' }), AVATAR)
          const r = await tg('setMyProfilePhoto', form)
          report.avatar = r.ok ? 'set' : `${r.error_code}: ${r.description}`
          // отказ повторять бесполезно; просьбу подождать и сбой Telegram — нужно
          if (r.ok || (r.error_code !== 429 && (r.error_code ?? 0) < 500)) await saveKv({ avatar: AVATAR })
        }
      } catch (e) {
        console.error('аватарка', e)
      }
    }
  }
  // журнал: всё, что произошло (пустые проверки не пишутся). По нему видно, что колледж выкладывал и что бот с этим сделал
  if (events.length || problems.length || sent || refused.length || outbox.length || report.webhook || report.avatar) {
    const files = page ? [...page.subs, ...page.unreadable].map((x) => ({ title: x.title, url: x.url, at: x.publishedAt })) : []
    await db('/sched_log', { method: 'POST', body: JSON.stringify({ data: { ...report, files } }) }).catch((e) => console.error('журнал', e))
  }
  return report
}

// ---------- вход ----------

const CORS = { 'access-control-allow-origin': '*', 'access-control-allow-headers': 'content-type', 'access-control-allow-methods': 'GET, POST, OPTIONS' }
const json = (body: unknown, status = 200, extra: Record<string, string> = {}): Response => new Response(JSON.stringify(body), { status, headers: { 'content-type': 'application/json; charset=utf-8', ...extra } })

Deno.serve(async (req) => {
  const route = new URL(req.url).pathname.split('/').filter(Boolean).pop()
  try {
    if (req.method === 'OPTIONS') return new Response(null, { status: 204, headers: CORS })
    if (route === 'data' && req.method === 'GET') {
      const state = await loadState()
      const today = minskNow().date
      // последний файл нужен всегда: по нему приложение подсказывает про практику и каникулы
      const last = Object.keys(state.subs).sort().pop() ?? ''
      const subs = Object.fromEntries(Object.entries(state.subs).filter(([d]) => d >= addDays(today, -6) || d === last).map(([d, s]) => [d, { doc: s.doc, url: s.url, publishedAt: s.publishedAt }]))
      const unread = Object.values(state.unread ?? {}).filter((u) => !u.date || u.date >= today)
      return json({ timetable: state.timetable?.data ?? null, timetableUrl: state.timetable?.url ?? null, subs, unread, anchor: state.anchor, today }, 200, { ...CORS, 'cache-control': 'public, max-age=60' })
    }
    if (route === 'me' && req.method === 'POST') {
      // приложение, открытое в Telegram, спрашивает или меняет группу: она одна на бота и приложение
      const body = (await req.json().catch(() => ({}))) as { initData?: string; key?: string; group?: string }
      const chat = (await checkInitData(String(body.initData ?? ''), env('TELEGRAM_BOT_TOKEN'))) ?? (await checkChatKey(String(body.key ?? ''), env('WEBHOOK_SECRET')))
      if (!chat) return json({ error: 'forbidden' }, 403, CORS)
      const state = await loadState()
      const groups = state.timetable?.data.groups ?? []
      let user = await getUser(chat)
      if (typeof body.group === 'string' && groups.includes(body.group) && body.group !== user?.grp) {
        await putUser({ chat_id: chat, grp: body.group, blocked: false })
        user = { chat_id: chat, grp: body.group, mode: user?.mode ?? 'all' }
      }
      return json({ group: user?.grp && groups.includes(user.grp) ? user.grp : null, mode: user?.mode ?? 'all' }, 200, CORS)
    }
    if (route === 'tg' && req.method === 'POST') {
      if (!env('WEBHOOK_SECRET') || req.headers.get('x-telegram-bot-api-secret-token') !== env('WEBHOOK_SECRET')) return json({ error: 'forbidden' }, 403)
      const update = await req.json()
      try {
        await onUpdate(update)
      } catch (e) {
        console.error('tg', e)
        const chat = update?.message?.chat?.id ?? update?.callback_query?.message?.chat?.id
        if (chat) await send(chat, 'Не получилось ответить. Попробуйте ещё раз через минуту.').catch(() => {})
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
