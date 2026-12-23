// Проверка данных, с которыми Telegram открывает приложение: по ним понятно, кто его открыл.
// Подпись: HMAC-SHA256 от отсортированных полей; ключ — HMAC-SHA256 от токена бота со словом «WebAppData».

const enc = new TextEncoder()
async function hmac(key: BufferSource, data: string): Promise<Uint8Array> {
  const k = await crypto.subtle.importKey('raw', key, { name: 'HMAC', hash: 'SHA-256' }, false, ['sign'])
  return new Uint8Array(await crypto.subtle.sign('HMAC', k, enc.encode(data)))
}

/** Номер пользователя Telegram, если данные подписаны этим ботом и не старше суток; иначе null. */
export async function checkInitData(initData: string, token: string, nowSec = Math.floor(Date.now() / 1000)): Promise<number | null> {
  if (!initData || !token) return null
  const p = new URLSearchParams(initData)
  const hash = p.get('hash')
  if (!hash) return null
  const check = [...p.entries()].filter(([k]) => k !== 'hash').map(([k, v]) => `${k}=${v}`).sort().join('\n')
  const sig = await hmac((await hmac(enc.encode('WebAppData'), token)) as BufferSource, check)
  const hex = [...sig].map((b) => b.toString(16).padStart(2, '0')).join('')
  // сравнение без раннего выхода
  if (hex.length !== hash.length) return null
  let diff = 0
  for (let i = 0; i < hex.length; i++) diff |= hex.charCodeAt(i) ^ hash.charCodeAt(i)
  if (diff !== 0) return null
  const at = Number(p.get('auth_date'))
  if (!Number.isFinite(at) || nowSec - at > 86400) return null
  try {
    const id = (JSON.parse(p.get('user') ?? '') as { id?: unknown }).id
    return typeof id === 'number' && Number.isSafeInteger(id) ? id : null
  } catch {
    return null
  }
}

const hexOf = (b: Uint8Array): string => [...b].map((x) => x.toString(16).padStart(2, '0')).join('')
/**
 * Ключ для кнопки под полем ввода: приложение, открытое такой кнопкой, Telegram не подписывает,
 * поэтому бот подписывает номер сам. Ключ даёт только узнать и сменить группу этого человека.
 */
export async function chatKey(chat: number, secret: string): Promise<string> {
  return `${chat}.${hexOf(await hmac(enc.encode(secret), `app:${chat}`)).slice(0, 32)}`
}
export async function checkChatKey(key: string, secret: string): Promise<number | null> {
  const m = /^(\d{1,16})\.[0-9a-f]{32}$/.exec(key)
  if (!m || !secret) return null
  const want = await chatKey(Number(m[1]), secret)
  let diff = want.length ^ key.length
  for (let i = 0; i < want.length; i++) diff |= want.charCodeAt(i) ^ key.charCodeAt(i)
  return diff === 0 ? Number(m[1]) : null
}
