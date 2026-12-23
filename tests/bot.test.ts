// Бот целиком: настоящий код сервера, а сайт колледжа, база и Telegram — поддельные.
import { readFileSync } from 'node:fs'
import { strFromU8, strToU8, unzipSync, zipSync } from 'fflate'
import { beforeEach, describe, expect, it, vi } from 'vitest'

const file = (name: string): Uint8Array => new Uint8Array(readFileSync(`tests/fixtures/${name}`))
/** Настоящий файл колледжа, в котором исправлен текст: файл Office — это zip с xml внутри. */
const edited = (name: string, inside: string, edit: (xml: string) => string): Uint8Array => {
  const zip = unzipSync(file(name))
  const was = strFromU8(zip[inside])
  const now = edit(was)
  if (was === now) throw new Error('правка ничего не изменила')
  return zipSync({ ...zip, [inside]: strToU8(now) })
}
const docx = (name: string, edit: (xml: string) => string): Uint8Array => edited(name, 'word/document.xml', edit)
const SITE = 'http://www.bobruisk.belstu.by/students/schedule-substitutions'
type Row = Record<string, any>
type Call = { method: string; body: Row }

let handler: (req: Request) => Promise<Response>
let kv: Map<string, any>
let kvAt: Map<string, number>
let users: Map<number, Row>
let log: Row[]
let calls: Call[]
let photos: FormData[]
let site: { page: string; files: Record<string, Uint8Array>; down?: boolean }
/** какие запросы к базе срываются */
let broken: (url: URL, init: RequestInit) => boolean
let telegram: (method: string, body: Row) => { status?: number; json: Row } | 'offline'
const jsonb = <T>(x: T): T => JSON.parse(JSON.stringify(x), (_k, v) => (v && typeof v === 'object' && !Array.isArray(v) ? Object.fromEntries(Object.entries(v).reverse()) : v)) as T
const entry = (title: string, name: string, at = ''): string => `<h3 class="t">${title}</h3><a href="/uploads/schedule/${name}">Скачать</a><script>["\\u002Fuploads\\u002Fschedule\\u002F${name}","${at}"]</script>`
const page = (...entries: string[]): string => `<a href="/uploads/schedule/main.xlsx">Excel</a>${entries.join('')}`

const ENV: Record<string, string> = { SUPABASE_URL: 'https://db.test', SUPABASE_SERVICE_ROLE_KEY: 'k', TELEGRAM_BOT_TOKEN: 'T', WEBHOOK_SECRET: 'W', CRON_SECRET: 'C', APP_URL: 'https://app.test/' }
vi.stubGlobal('Deno', { env: { get: (n: string) => ENV[n] }, serve: (h: typeof handler) => { handler = h } })
vi.stubGlobal('fetch', async (input: string, init: RequestInit = {}) => {
  const url = new URL(String(input))
  const body = init.body instanceof FormData ? init.body : init.body ? JSON.parse(String(init.body)) : null
  if (url.hostname === 'api.telegram.org') {
    const method = url.pathname.split('/').pop()!
    const r = telegram(method, body)
    if (r === 'offline') throw new TypeError('fetch failed')
    if (method === 'setMyProfilePhoto') photos.push(body)
    else if (method !== 'setWebhook' && method !== 'setMyCommands' && method !== 'setChatMenuButton' && r.json.ok) calls.push({ method, body })
    return new Response(JSON.stringify(r.json), { status: r.status ?? 200 })
  }
  if (url.hostname === 'db.test') {
    if (broken(url, init)) return new Response('upstream connect error', { status: 503 })
    const table = url.pathname.split('/').pop()
    const list = (x: any): any[] => (Array.isArray(x) ? x : [x])
    if (table === 'sched_kv') {
      const prefer = String((init.headers as Record<string, string>)?.prefer ?? '')
      const put = (r: Row): void => { if ('value' in r) kv.set(r.key, jsonb(r.value)); kvAt.set(r.key, Date.parse(r.updated_at)) }
      if (init.method === 'POST') {
        const rows = list(body).filter((r) => !(prefer.includes('ignore-duplicates') && kv.has(r.key)))
        rows.forEach(put)
        return new Response(prefer.includes('return=representation') ? JSON.stringify(rows) : '')
      }
      if (init.method === 'PATCH') {
        const key = url.searchParams.get('key')!.slice(3)
        const [, op, when] = /^(lt|eq)\.(.*)$/.exec(url.searchParams.get('updated_at')!)!
        const has = kvAt.get(key) ?? NaN
        const hit = op === 'lt' ? has < Date.parse(when) : has === Date.parse(when)
        if (hit) put({ key, ...body })
        return new Response(JSON.stringify(hit ? [{ key }] : []))
      }
      const want = /in\.\((.*)\)/.exec(url.searchParams.get('key')!)?.[1].split(',') ?? [url.searchParams.get('key')!.slice(3)]
      return new Response(JSON.stringify(want.filter((k) => kv.has(k)).map((k) => ({ key: k, value: kv.get(k) }))))
    }
    if (table === 'sched_users') {
      if (init.method === 'POST') { for (const r of list(body)) users.set(r.chat_id, { grp: null, mode: 'all', blocked: false, kb: 0, ...users.get(r.chat_id), ...r }); return new Response('') }
      const id = url.searchParams.get('chat_id')
      if (id) return new Response(JSON.stringify([...users.values()].filter((u) => `eq.${u.chat_id}` === id || (id.startsWith('in.') && id.slice(4, -1).split(',').includes(String(u.chat_id))))))
      const only = url.searchParams
      return new Response(JSON.stringify([...users.values()].filter((u) => u.grp && (only.get('mode') !== 'neq.off' || u.mode !== 'off') && (only.get('blocked') !== 'is.false' || !u.blocked))))
    }
    if (table === 'sched_log') { if (init.method === 'POST') log.push(...list(body)); return new Response('') }
  }
  if (site.down) throw new TypeError('connect timeout')
  if (String(input) === SITE) return new Response(site.page)
  const f = site.files[url.pathname.split('/').pop()!]
  return f ? new Response(f as BodyInit) : new Response('нет', { status: 404 })
})
await import('../src/server/index')

const at = (t: string): void => { vi.setSystemTime(new Date(`${t}:00+03:00`)) }
const tick = async (): Promise<Row> => (await handler(new Request('https://f/sched/tick', { method: 'POST', headers: { 'x-cron-secret': 'C' } }))).json() as Promise<Row>
const update = (u: Row): Promise<Response> => handler(new Request('https://f/sched/tg', { method: 'POST', headers: { 'x-telegram-bot-api-secret-token': 'W' }, body: JSON.stringify(u) }))
const say = async (chat: number, text: string): Promise<Row[]> => { const n = calls.length; await update({ message: { chat: { id: chat, type: 'private' }, text } }); return calls.slice(n).map((c) => c.body) }
const press = async (chat: number, data: string): Promise<Row[]> => { const n = calls.length; await update({ callback_query: { id: 'q', data, message: { message_id: 1, chat: { id: chat, type: 'private' } } } }); return calls.slice(n).filter((c) => c.method === 'sendMessage').map((c) => c.body) }
const me = async (body: Row): Promise<{ status: number; json: Row }> => { const r = await handler(new Request('https://f/sched/me', { method: 'POST', body: JSON.stringify(body) })); return { status: r.status, json: (await r.json()) as Row } }
const appKey = (m: Row): string => { const b = m.reply_markup.keyboard.flat().find((x: Row) => x.web_app); return new URL(b.web_app.url).searchParams.get('u')! }

beforeEach(() => {
  vi.useFakeTimers({ toFake: ['Date'] })
  broken = () => false
  kv = new Map(); kvAt = new Map(); users = new Map(); log = []; calls = []; photos = []
  telegram = () => ({ json: { ok: true, result: {} } })
  site = { page: page(entry('Замены на 22 декабря (вторник) верхняя неделя 2026 года', 'a22.docx', '2026-12-21T14:10:00.000Z')), files: { 'main.xlsx': file('sched.xlsx'), 'a22.docx': file('subs-2026-12-22.docx'), 'a23.docx': file('subs-2026-12-23.docx') } }
  at('2026-12-21T17:20')
})
const publish23 = (): void => { site.page = page(entry('Замены на 23 декабря (среда) верхняя неделя 2026 года', 'a23.docx', '2026-12-22T14:27:58.000Z')); at('2026-12-22T17:30') }

describe('уведомления', () => {
  it('новые замены приходят каждому один раз и по его группе', async () => {
    await tick()
    users.set(1, { chat_id: 1, grp: 'РС02-24', mode: 'all', blocked: false, kb: 9 })
    users.set(2, { chat_id: 2, grp: 'ТЭ13-23', mode: 'mine', blocked: false, kb: 9 })
    users.set(3, { chat_id: 3, grp: 'ТМ3', mode: 'mine', blocked: false, kb: 9 })
    users.set(4, { chat_id: 4, grp: 'РС02-24', mode: 'off', blocked: false, kb: 9 })
    publish23()
    expect((await tick()).sent).toBe(2)
    expect(calls.map((c) => c.body.chat_id)).toEqual([1, 2])
    expect(calls[0].body.text).toContain('3 пара · 12:10–13:50\n<b>ОИБ</b>')
    expect(calls[1].body.text).toMatch(/практика/i)
    expect((await tick()).sent).toBe(0)
  })
  it('перезалитый файл без изменений для группы никого не беспокоит', async () => {
    await tick(); publish23(); await tick()
    users.set(1, { chat_id: 1, grp: 'РС02-24', mode: 'all', blocked: false, kb: 9 })
    site.files['b23.docx'] = new Uint8Array([...file('subs-2026-12-23.docx')])
    site.page = page(entry('Замены на 23 декабря (среда) верхняя неделя 2026 года', 'b23.docx', '2026-12-22T15:00:00.000Z'))
    expect((await tick()).sent).toBe(0)
  })
  it('Telegram недоступен или сломался: письма ждут и уходят при следующей проверке', async () => {
    await tick()
    users.set(1, { chat_id: 1, grp: 'РС02-24', mode: 'all', blocked: false, kb: 9 })
    users.set(2, { chat_id: 2, grp: 'РС02-23', mode: 'all', blocked: false, kb: 9 })
    publish23()
    telegram = () => ({ status: 502, json: { ok: false, error_code: 502, description: 'Bad Gateway' } })
    expect(await tick()).toMatchObject({ sent: 0, waiting: 2 })
    telegram = () => 'offline'
    expect(await tick()).toMatchObject({ sent: 0, waiting: 2 })
    telegram = () => ({ json: { ok: true } })
    expect((await tick()).sent).toBe(2)
    expect((await tick()).sent).toBe(0)
  })
  it('один заблокировал бота — остальные получают; вернулся — получает снова', async () => {
    await tick()
    for (const id of [1, 2]) users.set(id, { chat_id: id, grp: 'РС02-24', mode: 'all', blocked: false, kb: 9 })
    publish23()
    telegram = (_m, b) => (b.chat_id === 1 ? { status: 403, json: { ok: false, error_code: 403 } } : { json: { ok: true } })
    expect((await tick()).sent).toBe(1)
    expect(users.get(1)!.blocked).toBe(true)
    telegram = () => ({ json: { ok: true } })
    await say(1, 'Сегодня')
    expect(users.get(1)!.blocked).toBe(false)
  })
  it('файл не читается или дата в нём прошла: бот присылает ссылку, а не молчит', async () => {
    await tick()
    users.set(1, { chat_id: 1, grp: 'РС02-24', mode: 'all', blocked: false, kb: 9 })
    site.files['bad.docx'] = new Uint8Array([1, 2, 3])
    site.page = page(entry('Замены на 23 декабря (среда)', 'bad.docx', '2026-12-22T14:00:00.000Z')); at('2026-12-22T17:30')
    expect((await tick()).sent).toBe(1)
    expect(calls.at(-1)!.body.text).toContain('bad.docx')
    expect((await tick()).sent).toBe(0)
    // в обоих заголовках опечатка: дата, которая давно прошла
    site.files['old.docx'] = file('subs-2026-12-08.docx')
    site.page = page(entry('Замены на 8 декабря', 'old.docx', '2026-12-22T16:00:00.000Z'))
    expect((await tick()).sent).toBe(1)
    expect(calls.at(-1)!.body.text).toContain('old.docx')
    expect((await tick()).sent).toBe(0)
  })
  it('сайт недоступен: ничего не ломается, в журнале остаётся запись, потом всё догоняется', async () => {
    await tick()
    users.set(1, { chat_id: 1, grp: 'РС02-24', mode: 'all', blocked: false, kb: 9 })
    publish23(); site.down = true
    expect((await tick()).problems).toHaveLength(1)
    expect(log.at(-1)!.data.problems[0]).toMatch(/сайт/)
    site.down = false
    expect((await tick()).sent).toBe(1)
    expect(log.at(-1)!.data.events).toEqual(['subs:2026-12-23'])
  })
  it('пустая проверка не пишет ни в журнал, ни в базу', async () => {
    await tick()
    const n = log.length
    const before = kv.get('state')
    await tick()
    expect(log.length).toBe(n)
    expect(kv.get('state')).toBe(before)
  })
})

describe('сбои и ошибки колледжа', () => {
  const sub = (id: number, grp: string, mode = 'all'): void => void users.set(id, { chat_id: id, grp, mode, blocked: false, kb: 9 })
  const texts = (id: number): string[] => calls.filter((c) => c.body.chat_id === id && c.method === 'sendMessage').map((c) => c.body.text)
  const T22 = 'Замены на 22 декабря (вторник) верхняя неделя 2026 года'
  const T23 = 'Замены на 23 декабря (среда) верхняя неделя 2026 года'

  it('группу в расписании набрали иначе — уведомления идут; группы не стало — просьба выбрать заново, один раз', async () => {
    await tick(); sub(1, 'РС02-24'); sub(2, 'ТЭ13-23')
    site.files['v2.xlsx'] = edited('sched.xlsx', 'xl/sharedStrings.xml', (x) => x.replace('РС02-24', 'рс 02–24').replace('ТЭ13-23', 'ТЭ13-33'))
    publish23(); site.page = site.page.replace('main.xlsx', 'v2.xlsx')
    await tick()
    expect(texts(1)).toHaveLength(2)
    expect(texts(1)[1]).toContain('ОИБ')
    expect(texts(2)).toHaveLength(1)
    expect(texts(2)[0]).toContain('ТЭ13-23')
    expect(calls.find((c) => c.body.chat_id === 2)!.body.reply_markup.inline_keyboard.flat()).toHaveLength(22)
    await tick()
    expect(texts(2)).toHaveLength(1)
  })
  it('колледж исправил неверную дату: замены не остаются на чужом дне', async () => {
    await tick(); sub(1, 'РС02-24')
    site.files['bad.docx'] = docx('subs-2026-12-23.docx', (x) => x.replace(/23(?=\s*декабря|<)/, '24'))
    site.page = page(entry('Замены на 24 декабря (среда) верхняя неделя 2026 года', 'bad.docx', '2026-12-22T14:00:00.000Z')); at('2026-12-22T17:05')
    await tick()
    expect(Object.keys(kv.get('state').subs)).toContain('2026-12-24')
    publish23(); await tick()
    expect(Object.keys(kv.get('state').subs).sort()).toEqual(['2026-12-22', '2026-12-23'])
    expect((await say(1, 'Завтра'))[0].text).toContain('Замены: 3 пары')
  })
  it('исправили файл на сегодня, когда уже был файл на завтра: завтрашний остаётся', async () => {
    await tick(); publish23(); await tick()
    site.files['a24.docx'] = docx('subs-2026-12-22.docx', (x) => x.replace(/22(?=\s*декабря|<)/, '24').replace('вторник', 'четверг'))
    site.page = page(entry('Замены на 24 декабря (четверг) верхняя неделя 2026 года', 'a24.docx', '2026-12-23T05:00:00.000Z')); at('2026-12-23T08:05'); await tick()
    site.files['c23.docx'] = docx('subs-2026-12-23.docx', (x) => x.replace('Довнар', 'Иванов'))
    site.page = page(entry(T23, 'c23.docx', '2026-12-23T06:00:00.000Z')); at('2026-12-23T09:05'); await tick()
    expect(Object.keys(kv.get('state').subs).sort()).toEqual(['2026-12-22', '2026-12-23', '2026-12-24'])
  })
  it('«только мои замены»: строку группы не разобрали — человек узнаёт об этом и получает ссылку', async () => {
    await tick(); sub(1, 'РС02-24', 'mine'); sub(2, 'ЛХ02-24', 'mine')
    site.files['a23.docx'] = docx('subs-2026-12-23.docx', (x) => x.replace('РС02-24', 'РС02-42'))
    publish23(); await tick()
    expect(texts(1)[0]).toMatch(/не нашлось[\s\S]*a23\.docx/)
    expect((await say(1, 'Завтра'))[0].text).toMatch(/прочитан не весь[\s\S]*a23\.docx/)
    expect(texts(2).join()).not.toContain('не нашлось')
  })
  it('сайт не открывается: бот не утверждает, что замен нет; журнал не забивается повторами', async () => {
    await tick(); sub(1, 'РС02-24')
    site.down = true
    at('2026-12-22T17:30'); await tick()
    const n = log.length
    expect((await say(1, 'Завтра'))[0].text).toContain('ещё не выложены')
    for (const t of ['17:35', '17:40', '18:20', '18:25']) { at(`2026-12-22T${t}`); await tick() }
    expect(log.length).toBe(n)
    const eve = (await say(1, 'Завтра'))[0].text
    expect(eve).toMatch(/Сайт колледжа не открывается[\s\S]*с 17:30[\s\S]*чате общаги/)
    expect((await say(1, 'Замены')).at(-1)!.text).toContain('Замены: вторник')
    at('2026-12-23T07:00')
    expect((await say(1, 'Сегодня'))[0].text).toContain('с 22 декабря')
    expect((await say(1, 'Замены'))[0].text).toContain('не открывается')
    const data = await (await handler(new Request('https://f/sched/data'))).json() as Row
    expect(data.down).toBeTruthy()
    site.down = false; await tick()
    expect(log.at(-1)!.data.site).toBe('up')
    expect((await say(1, 'Сегодня'))[0].text).toContain('На сайте замен на сегодня нет')
  })
  it('файл не читается: «Завтра» говорит то же, что и уведомление', async () => {
    await tick(); sub(1, 'РС02-24')
    site.page = page(entry(T23, 'a23.pdf', '2026-12-22T14:00:00.000Z')); at('2026-12-22T17:30'); await tick()
    const t = (await say(1, 'Завтра'))[0].text
    expect(t).toMatch(/Замены выложены, но файл не читается[\s\S]*a23\.pdf/)
    expect(t).not.toMatch(/ещё не выложены|чате общаги/)
    at('2026-12-28T12:00')
    expect((await say(1, 'Сегодня'))[0].text).not.toContain('не читается')
  })
  it('запись без даты относится к следующему учебному дню и потом исчезает без новых писем', async () => {
    await tick(); sub(1, 'РС02-24')
    site.page = page(entry('Замены на завтра', 'x.pdf', '2026-12-22T14:00:00.000Z')); at('2026-12-22T17:30'); await tick()
    expect((await say(1, 'Завтра'))[0].text).toContain('не читается')
    const n = texts(1).length
    at('2026-12-24T12:00'); await tick(); await tick()
    expect(texts(1)).toHaveLength(n)
    expect((await say(1, 'Замены'))[0].text).not.toContain('x.pdf')
    expect((await say(1, 'Сегодня'))[0].text).toContain('На сайте замен на сегодня нет')
  })
  it('запись исчезла и вернулась: о нечитаемом файле второй раз не пишем', async () => {
    await tick(); sub(1, 'РС02-24')
    site.files['bad.docx'] = new Uint8Array([1])
    const p = page(entry(T23, 'bad.docx', '2026-12-22T14:00:00.000Z')); at('2026-12-22T17:30')
    site.page = p; await tick()
    site.page = page(); await tick()
    site.page = p; await tick()
    expect(texts(1)).toHaveLength(1)
  })
  it('файл не скачивается: через полчаса сказано, что он не открывается; открылся — приходят сами замены', async () => {
    await tick(); sub(1, 'РС02-24')
    const f = site.files['a23.docx']; delete site.files['a23.docx']
    publish23(); await tick()
    expect(texts(1)).toHaveLength(0)
    at('2026-12-22T18:05'); await tick(); await tick()
    expect(texts(1)).toHaveLength(1)
    expect(texts(1)[0]).toContain('не открывается')
    site.files['a23.docx'] = f; at('2026-12-22T18:10'); await tick()
    expect(texts(1)[1]).toContain('Выложили замены')
    expect((await say(1, 'Завтра'))[0].text).toContain('Замены: 3 пары')
  })
  it('старую запись поправили на следующий день: никто не получает ложное «не прочитал»', async () => {
    await tick(); publish23(); await tick(); sub(1, 'РС02-24')
    site.page = page(entry(T23 + '.', 'a23.docx', '2026-12-24T07:00:00.000Z')); at('2026-12-24T10:05')
    expect((await tick()).sent).toBe(0)
  })
  it('разбор исправлен, а файла на странице уже нет: сохранённый день всё равно перечитывается, один раз', async () => {
    await tick(); publish23(); await tick(); sub(1, 'РС02-24')
    const st = kv.get('state')
    for (const d of ['2026-12-22', '2026-12-23']) { st.subs[d].v = 1; st.subs[d].doc.rows = [] }
    site.page = page(); at('2026-12-22T18:00')
    expect((await tick()).sent).toBe(1)
    expect(texts(1)[0]).toContain('Уточнение')
    expect(kv.get('state').subs['2026-12-22'].doc.rows.length).toBeGreaterThan(10)
    expect((await tick()).sent).toBe(0)
  })
  it('письмо ждало в очереди: сменил группу — придёт для новой, выключил — не придёт, день прошёл — не придёт', async () => {
    await tick(); sub(1, 'РС02-24'); sub(2, 'РС02-24'); sub(3, 'РС02-24')
    publish23(); telegram = () => 'offline'; await tick()
    telegram = () => ({ json: { ok: true } })
    users.get(1)!.grp = 'РС02-23'; users.get(2)!.mode = 'off'
    await tick()
    expect(texts(1)).toHaveLength(1)
    expect(texts(1)[0]).toContain('РС02-23')
    expect(texts(2)).toHaveLength(0)
    expect(texts(3)[0]).toContain('РС02-24')
    kv.set('outbox', [{ chat: 3, text: 'старое', date: '2026-12-23' }]); at('2026-12-24T08:00'); await tick()
    expect(texts(3)).toHaveLength(1)
    expect(kv.get('outbox')).toEqual([])
  })
  it('токен бота меняют: письма ждут, а не выбрасываются', async () => {
    await tick(); sub(1, 'РС02-24'); publish23()
    telegram = () => ({ status: 401, json: { ok: false, error_code: 401, description: 'Unauthorized' } })
    expect(await tick()).toMatchObject({ sent: 0, waiting: 1 })
    telegram = () => ({ json: { ok: true } })
    expect((await tick()).sent).toBe(1)
  })
  it('база не ответила во время обновления расписания: следующая проверка всё доделает', async () => {
    await tick(); sub(1, 'РС02-24'); sub(2, 'ТЭ13-23')
    site.files['v2.xlsx'] = edited('sched.xlsx', 'xl/sharedStrings.xml', (x) => x.replace('ТЭ13-23', 'ТЭ13-33'))
    site.page = site.page.replace('main.xlsx', 'v2.xlsx')
    broken = (u, i) => u.pathname.endsWith('sched_users') && !i.method
    await tick().catch(() => null)
    broken = () => false
    await tick()
    expect(texts(1)).toEqual([expect.stringContaining('обновил основное расписание')])
    expect(texts(2)).toEqual([expect.stringContaining('больше нет')])
  })
  it('группу переименовали, а замены на завтра уже лежат: они не пропадают', async () => {
    await tick(); publish23(); await tick(); sub(1, 'РС02-24')
    site.files['v2.xlsx'] = edited('sched.xlsx', 'xl/sharedStrings.xml', (x) => x.replace('РС02-24', 'РСО2-24'))
    site.page = site.page.replace('main.xlsx', 'v2.xlsx'); await tick()
    expect(users.get(1)!.grp).toBe('РСО2-24')
    expect((await say(1, 'Завтра'))[0].text).toContain('Замены: 3 пары')
  })
  it('в новом расписании опечатка в группе, потом её исправили: прочитанные замены и практика возвращаются', async () => {
    await tick(); publish23(); await tick(); sub(1, 'РС02-24'); sub(2, 'ТЭ13-23')
    site.files['v2.xlsx'] = edited('sched.xlsx', 'xl/sharedStrings.xml', (x) => x.replace('РС02-24', 'РС02-42').replace('ТЭ13-23', 'ТЭ13-32')); site.files['v3.xlsx'] = file('sched.xlsx')
    site.page = site.page.replace('main.xlsx', 'v2.xlsx'); await tick()
    await press(3, 'g:РС02-42')
    expect((await say(3, 'Завтра'))[0].text).toContain('прочитан не весь') // замен «нет» утверждать нельзя
    site.page = site.page.replace('v2.xlsx', 'v3.xlsx'); await tick()
    expect((await say(1, 'Завтра'))[0].text).toContain('Замены: 3 пары')
    expect((await say(2, 'Завтра'))[0].text).toMatch(/практика/i)
    const before = texts(1).length
    site.files['b23.docx'] = docx('subs-2026-12-23.docx', (x) => x.replaceAll('СУБД', 'История')); site.page = page(entry(T23, 'b23.docx', '2026-12-22T15:30:00.000Z')).replace('main.xlsx', 'v3.xlsx'); at('2026-12-22T18:35'); await tick()
    expect(texts(1)).toHaveLength(before)
  })
  it('база сорвалась посреди перевода групп на новые названия: замены из той же проверки получают все', async () => {
    site.files['v2.xlsx'] = edited('sched.xlsx', 'xl/sharedStrings.xml', (x) => x.replace('РС02-24', 'РСО2-24').replace('РС02-23', 'РСО2-23'))
    for (const fail of [1, 2]) {
      kv.clear(); kvAt.clear(); users.clear(); calls = []
      at('2026-12-21T17:20'); site.page = page(entry(T22, 'a22.docx', '2026-12-21T14:10:00.000Z')); await tick(); sub(1, 'РС02-24'); sub(2, 'РС02-23')
      publish23(); site.page = site.page.replace('main.xlsx', 'v2.xlsx')
      let n = 0
      broken = (u, i) => u.pathname.endsWith('sched_users') && i.method === 'POST' && ++n === fail
      await tick(); broken = () => false; await tick()
      for (const id of [1, 2]) expect(texts(id).filter((t) => t.includes('23 декабря')), `сбой ${fail}, человек ${id}`).toHaveLength(1)
      expect([users.get(1)!.grp, users.get(2)!.grp]).toEqual(['РСО2-24', 'РСО2-23'])
    }
  })
  it('пятая пара без времени в расписании звонков: поправка к ней приходит и после конца четвёртой', async () => {
    for (const edit of ['аудитория', 'убрали']) {
      kv.clear(); kvAt.clear(); calls = []
      at('2026-12-21T17:20'); site.page = page(entry(T22, 'a22.docx', '2026-12-21T14:10:00.000Z')); await tick(); sub(1, 'РС02-23')
      expect((await say(1, 'Завтра'))[0].text).toMatch(/5 пара[^]*СУБД/)
      site.files['b22.docx'] = docx('subs-2026-12-22.docx', (x) => {
        const [head, ...rows] = x.split(/(?=<w:tr[ >])/)
        const from = rows.findIndex((r) => r.includes('РС02-23')); const k = rows.findIndex((r, i) => i >= from && r.includes('СУБД') && /<w:t[^>]*>5<\/w:t>/.test(r))
        if (k < 0) throw new Error('нет строки пятой пары')
        return [head, ...(edit === 'убрали' ? rows.filter((_, i) => i !== k) : rows.map((r, i) => (i === k ? r.replace(/(<w:t[^>]*>)3к/, '$1' + '8к') : r)))].join('')
      })
      site.page = page(entry(T22, 'b22.docx', '2026-12-22T12:40:00.000Z')); at('2026-12-22T15:45'); await tick()
      expect(texts(1).at(-1), edit).toContain('Замены изменились')
    }
  })
  it('нечитаемый файл то скачивается, то нет: письмо о нём одно', async () => {
    await tick(); sub(1, 'РС02-24')
    site.files['bad.docx'] = new Uint8Array([1]); site.page = page(entry(T23, 'bad.docx', '2026-12-22T14:00:00.000Z')); at('2026-12-22T17:30'); await tick()
    for (const h of ['18', '20']) {
      const f = site.files['bad.docx']; delete site.files['bad.docx']; kv.get('state').seen = {}
      at(`2026-12-22T${h}:00`); await tick(); at(`2026-12-22T${h}:40`); await tick()
      site.files['bad.docx'] = f; at(`2026-12-22T${h}:50`); await tick()
    }
    expect(texts(1)).toHaveLength(1)
  })
  it('последнюю пару, которую ставили, убрали: письмо приходит, хотя оставшиеся пары уже кончились', async () => {
    const T16 = 'Замены на 16 декабря (среда) нижняя неделя 2026 года'
    site.files['a16.docx'] = file('subs-2026-12-16.docx')
    site.page = page(entry(T16, 'a16.docx', '2026-12-15T14:00:00.000Z')); at('2026-12-15T17:05'); await tick(); sub(1, 'ЛХ02-25')
    expect((await say(1, 'Завтра'))[0].text).toContain('4 пара')
    site.files['b16.docx'] = docx('subs-2026-12-16.docx', (x) => { const [head, ...rows] = x.split(/(?=<w:tr[ >])/); const k = rows.findIndex((r) => r.includes('Охрана труда')); return [head, ...rows.filter((_, i) => i !== k)].join('') })
    site.page = page(entry(T16, 'b16.docx', '2026-12-16T10:50:00.000Z')); at('2026-12-16T13:55'); await tick()
    expect(texts(1).at(-1)).toContain('Замены изменились')
    expect(texts(1).at(-1)).not.toContain('Охрана труда')
  })
  it('в очереди два письма об одном дне, а группу сменили: придёт одно', async () => {
    await tick(); sub(1, 'РС02-24'); publish23(); telegram = () => 'offline'; await tick()
    site.files['b23.docx'] = docx('subs-2026-12-23.docx', (x) => x.replaceAll('Довнар', 'Иванов')); site.page = page(entry(T23, 'b23.docx', '2026-12-22T15:00:00.000Z')); at('2026-12-22T18:05'); await tick()
    expect(kv.get('outbox')).toHaveLength(2)
    telegram = () => ({ json: { ok: true } }); users.get(1)!.grp = 'РС02-23'; await tick()
    expect(texts(1)).toHaveLength(1)
  })
  it('две проверки одновременно: каждый получает одно письмо', async () => {
    await tick(); sub(1, 'РС02-24'); publish23()
    const both = await Promise.all([tick(), tick()])
    expect(both.filter((r) => r.busy)).toHaveLength(1)
    expect(texts(1)).toHaveLength(1)
    expect((await tick()).busy).toBeUndefined()
  })
  it('проверка оборвалась на полпути: следующая через пять минут работает', async () => {
    await tick(); kv.set('lock', ''); kvAt.set('lock', Date.parse('2026-12-22T17:25:00+03:00')); sub(1, 'РС02-24'); publish23()
    expect((await tick()).sent).toBe(1)
  })
  it('разблокировал бота и включил уведомления кнопкой: они приходят', async () => {
    await tick(); sub(1, 'РС02-24'); users.get(1)!.blocked = true
    await press(1, 'm:all'); publish23()
    expect((await tick()).sent).toBe(1)
  })
  it('каникулы: подсказка не пропадает и через месяц, данные для приложения её тоже дают', async () => {
    await tick(); publish23(); await tick(); sub(1, 'РС02-24')
    for (const d of ['2027-01-05', '2027-01-15', '2027-02-02']) {
      at(`${d}T12:00`); await tick()
      expect([d, (await say(1, 'Сегодня'))[0].text.includes('каникулы')]).toEqual([d, true])
      const data = await (await handler(new Request('https://f/sched/data'))).json() as Row
      expect(Object.keys(data.subs)).toEqual(['2026-12-23'])
    }
  })
})

describe('группу выбирают и в боте, и в приложении: важнее последний выбор', () => {
  const min = 60000
  const group = async (chat: number, body: Row = {}): Promise<string | null> => (await me({ key: appKey((await say(chat, 'что'))[0]), ...body })).json.group
  it('отложенный выбор приложения против выбора в боте', async () => {
    await tick(); await press(1, 'g:РС02-24')
    at('2026-12-21T18:00'); await press(1, 'g:ЛХ02-24')
    at('2026-12-21T18:10')
    expect(await group(1, { group: 'РС02-23', age: 30 * min })).toBe('ЛХ02-24') // выбрал раньше, чем в боте
    expect(await group(1, { group: 'РС02-23', age: 5 * min })).toBe('РС02-23') // позже
    expect(await group(1)).toBe('РС02-23')
  })
  it('промахнулся и сразу исправился: первый выбор дошёл позже второго, но важнее второй', async () => {
    await tick(); await press(1, 'g:РС02-24')
    expect(await group(1, { group: 'РС02-23', age: 0, id: 'a' })).toBe('РС02-23')
    expect(await group(1, { group: 'ПМ04-24', age: 2000, id: 'b' })).toBe('РС02-23')
    expect(await group(1, { group: 'ПМ04-24', age: 2000, id: 'b', over: ['a'] })).toBe('ПМ04-24')
  })
  it('от группы в приложении отказались, а потом выбрали её же в боте: важнее бот', async () => {
    await tick(); await press(1, 'g:РС02-24')
    expect(await group(1, { group: 'РС02-23', age: 0, id: 'a' })).toBe('РС02-23')
    await press(1, 'g:РС02-23')
    expect(await group(1, { group: 'ПМ04-24', age: 2000, id: 'b', over: ['a'] })).toBe('РС02-23')
  })
  it('выбрали ту же группу, что уже стоит: прежний выбор, застрявший в пути, её не сменит', async () => {
    await tick(); await press(1, 'g:РС02-24')
    at('2026-12-21T18:00')
    expect(await group(1, { group: 'РС02-24', age: 0, id: 'b', over: ['a'] })).toBe('РС02-24')
    expect(await group(1, { group: 'РС02-23', age: 1000, id: 'a' })).toBe('РС02-24')
  })
  it('прежняя версия приложения и мусор вместо времени: выбор принимается как сделанный сейчас', async () => {
    await tick(); await press(1, 'g:РС02-24')
    expect(await group(1, { group: 'РС02-23' })).toBe('РС02-23')
    expect(await group(1, { group: 'ПМ04-24', age: 'x', over: 5 })).toBe('ПМ04-24')
    expect(await group(1, { group: 'нет такой' })).toBe('ПМ04-24')
  })
})

describe('аватарка', () => {
  it('бот ставит её себе сам один раз, а если картинка ещё не опубликована — при следующей проверке', async () => {
    await tick()
    expect(photos).toHaveLength(0)
    site.files['goose.jpg'] = new Uint8Array([255, 216, 255])
    expect((await tick()).avatar).toBe('set')
    await tick()
    expect(photos).toHaveLength(1)
    const photo = JSON.parse(String(photos[0].get('photo')))
    expect(photo).toEqual({ type: 'static', photo: 'attach://file' })
    expect((photos[0].get('file') as File).size).toBe(3)
  })
  it('Telegram не принял картинку: запись в журнале, без повторов каждые 5 минут, письма уходят', async () => {
    site.files['goose.jpg'] = new Uint8Array([1])
    telegram = (m) => (m === 'setMyProfilePhoto' ? { status: 400, json: { ok: false, error_code: 400, description: 'PHOTO_INVALID' } } : { json: { ok: true } })
    await tick()
    expect(log.at(-1)!.data.avatar).toContain('PHOTO_INVALID')
    users.set(1, { chat_id: 1, grp: 'РС02-24', mode: 'all', blocked: false, kb: 9 })
    publish23()
    expect((await tick()).sent).toBe(1)
    expect(photos).toHaveLength(1)
  })
})

describe('кнопки бота', () => {
  it('путь нового человека: старт, выбор группы, сегодня, завтра, замены, настройки', async () => {
    await tick(); publish23(); await tick()
    const start = await say(7, '/start')
    expect(start[0].reply_markup.inline_keyboard.flat()).toHaveLength(22)
    expect((await press(7, 'g:РС02-24'))[0].text).toContain('РС02-24')
    expect((await say(7, 'Сегодня'))[0].text).toContain('Вторник, 22 декабря')
    expect((await say(7, 'Завтра'))[0].text).toContain('Замены: 3 пары')
    const subs = await say(7, 'Замены')
    expect(subs.map((m) => m.text.split('\n')[0])).toEqual(['Замены: вторник, 22 декабря (верхняя неделя)', 'Замены: среда, 23 декабря (верхняя неделя)'])
    expect((await say(7, 'Настройки'))[0].reply_markup.inline_keyboard).toHaveLength(4)
    await press(7, 'm:mine')
    expect(users.get(7)).toMatchObject({ grp: 'РС02-24', mode: 'mine' })
    expect((await say(7, 'привет'))[0].text).toContain('Нажмите кнопку')
  })
  it('завтра праздник или воскресенье: сказано прямо и показан следующий учебный день', async () => {
    await tick()
    users.set(1, { chat_id: 1, grp: 'РС02-24', mode: 'all', blocked: false, kb: 9 })
    at('2026-12-24T18:00')
    const eve = (await say(1, 'Завтра'))[0].text
    expect(eve).toContain('Рождество')
    expect(eve).toContain('Суббота, 26 декабря')
    expect((await say(1, 'Замены'))[0].text).toContain('26 декабря')
    at('2026-12-26T18:00')
    expect((await say(1, 'Завтра'))[0].text).toMatch(/Завтра воскресенье[\s\S]*Понедельник, 28 декабря/)
    at('2026-12-27T12:00')
    expect((await say(1, 'Сегодня'))[0].text).toContain('Воскресенье, пар нет')
  })
  it('на практике: если файла на завтра ещё нет, бот напоминает о практике, а не обещает обычные пары', async () => {
    await tick(); publish23(); await tick()
    users.set(1, { chat_id: 1, grp: 'ТЭ13-23', mode: 'all', blocked: false, kb: 9 })
    at('2026-12-23T12:00')
    expect((await say(1, 'Завтра'))[0].text).toMatch(/23 декабря[\s\S]*практика/i)
  })
  it('на сайте файла нет, а в колледже замены могут висеть: бот не обещает пары по расписанию', async () => {
    await tick(); publish23(); await tick()
    users.set(1, { chat_id: 1, grp: 'РС02-24', mode: 'all', blocked: false, kb: 9 })
    at('2026-12-23T12:00')
    const tomorrow = (await say(1, 'Завтра'))[0].text
    expect(tomorrow).toContain('Замены ещё не выложены')
    expect(tomorrow).toContain('Ищите в чате общаги')
    // три учебных дня подряд без файла (24, 26 и 28 декабря) — так бывало 12–15 и 18–21 декабря
    for (const t of ['2026-12-24T09:00', '2026-12-28T09:00']) {
      at(t)
      const text = (await say(1, 'Сегодня'))[0].text
      expect(text).toContain('На сайте замен на сегодня нет')
      expect(text).toContain('Ищите в чате общаги')
      expect(text).not.toMatch(/ещё не выложены|каникулы/)
    }
    const subs = (await say(1, 'Замены'))[0].text
    expect(subs).toContain('Ищите в чате общаги')
    expect(subs).not.toContain('по расписанию')
    // файл на сайте есть — про чат не напоминаем
    at('2026-12-23T08:00')
    expect((await say(1, 'Сегодня'))[0].text).not.toContain('общаги')
  })
  it('файлов нет больше учебной недели: бот предупреждает, что могут быть каникулы', async () => {
    await tick(); publish23(); await tick()
    users.set(1, { chat_id: 1, grp: 'РС02-24', mode: 'all', blocked: false, kb: 9 })
    at('2027-01-05T12:00')
    expect((await say(1, 'Сегодня'))[0].text).toContain('каникулы')
  })
  it('база не отвечает: человек видит ответ, а не тишину', async () => {
    users.set(1, { chat_id: 1, grp: 'РС02-24', mode: 'all', blocked: false, kb: 9 })
    kv.set('state', { timetable: { data: null, v: 1 }, subs: null })
    expect((await say(1, 'Сегодня'))[0].text).toContain('Не получилось')
  })
})

describe('группа общая для бота и приложения', () => {
  it('приложение, открытое кнопкой под полем ввода, узнаёт человека по подписанному ключу', async () => {
    await tick()
    await say(5, '/start')
    const key = appKey((await press(5, 'g:РС02-24'))[0])
    expect((await me({ key })).json.group).toBe('РС02-24')
    expect((await me({ key, group: 'РС02-23' })).json.group).toBe('РС02-23')
    expect(users.get(5)!.grp).toBe('РС02-23')
    expect((await say(5, 'Сегодня'))[0].text).toContain('РС02-23')
  })
  it('чужой или испорченный ключ не подходит', async () => {
    await tick()
    const key = appKey((await press(5, 'g:РС02-24'))[0])
    expect((await me({ key: key.replace(/^5\./, '6.') })).status).toBe(403)
    expect((await me({ key: '5.' })).status).toBe(403)
    expect((await me({})).status).toBe(403)
  })
  it('у прежних подписчиков кнопка заменяется на новую сама, один раз', async () => {
    await tick(); publish23()
    users.set(1, { chat_id: 1, grp: 'РС02-24', mode: 'all', blocked: false, kb: 0 })
    await tick()
    expect(appKey(calls[0].body)).toMatch(/^1\./)
    expect((await say(1, 'Сегодня'))[0].reply_markup.inline_keyboard).toBeTruthy()
  })
  it('в адресах кнопок нет группы: старое сообщение не вернёт прежнюю группу', async () => {
    await tick()
    users.set(1, { chat_id: 1, grp: 'РС02-24', mode: 'all', blocked: false, kb: 9 })
    const url = new URL((await say(1, 'Сегодня'))[0].reply_markup.inline_keyboard[0][0].web_app.url)
    expect([...url.searchParams.keys()]).toEqual(['d'])
  })
})
