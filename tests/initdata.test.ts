import { createHmac } from 'node:crypto'
import { describe, expect, it } from 'vitest'
import { checkInitData } from '../src/server/initdata'

const TOKEN = '123456:TEST-TOKEN'
/** Подписать данные так, как это делает Telegram. */
function sign(fields: Record<string, string>, token = TOKEN): string {
  const check = Object.keys(fields).sort().map((k) => `${k}=${fields[k]}`).join('\n')
  const secret = createHmac('sha256', 'WebAppData').update(token).digest()
  const hash = createHmac('sha256', secret).update(check).digest('hex')
  return new URLSearchParams({ ...fields, hash }).toString()
}
const now = 1_800_000_000
const fields = { auth_date: String(now - 60), query_id: 'q', user: JSON.stringify({ id: 777, first_name: 'Тест' }) }

describe('данные входа из Telegram', () => {
  it('верная подпись даёт номер пользователя', async () => {
    expect(await checkInitData(sign(fields), TOKEN, now)).toBe(777)
  })
  it('чужой токен, подправленные данные, старые данные и мусор отклоняются', async () => {
    expect(await checkInitData(sign(fields, 'other'), TOKEN, now)).toBeNull()
    expect(await checkInitData(sign(fields).replace('777', '778'), TOKEN, now)).toBeNull()
    expect(await checkInitData(sign({ ...fields, auth_date: String(now - 3 * 86400) }), TOKEN, now)).toBeNull()
    expect(await checkInitData('', TOKEN, now)).toBeNull()
    expect(await checkInitData('hash=abc', TOKEN, now)).toBeNull()
    expect(await checkInitData(sign({ auth_date: String(now), user: 'не json' }), TOKEN, now)).toBeNull()
  })
})
