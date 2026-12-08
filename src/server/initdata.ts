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
