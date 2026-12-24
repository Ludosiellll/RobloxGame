// Из слов игрока собирает бойца без всякой нейросети. Та же логика работает на Roblox.
import { tokens, wordElement, ELEMENTS, rng } from './core.js'
import { BALANCE } from './balance.js'
import { WORDS, TRAITS, ITEMS, ENDS } from './words.js'
const END = new Set(ENDS.map(e => e.replaceAll('ё', 'е')))
const index = list => list.flatMap((e, i) => e.stems.map(s => ({ s: s.replaceAll('ё', 'е').split('-'), e, i })))
const W = index(WORDS), T = index(TRAITS), I = index(ITEMS)
const latin = w => /^[a-z0-9]+$/.test(w)
// насколько слово похоже на основу: 0 — не похоже
function fit(w, s) { if (w === s) return 100 + s.length; if (!w.startsWith(s)) return 0; if (END.has(w.slice(s.length))) return 50 + s.length; return s.length >= 5 && !latin(w) ? s.length : 0 }
function find(list, ws, i) {
  let best = null, top = 0, n = 1
  for (const x of list) { let v = fit(ws[i], x.s[0]); if (v && x.s[1]) v = ws[i + 1] && ws[i + 1].startsWith(x.s[1]) ? v + 200 : 0; if (v > top) top = v, best = x.e, n = x.s.length }
  return best && { e: best, n, v: top }
}
function near(a, b) {   // отличаются не больше чем на одну букву
  if (Math.abs(a.length - b.length) > 1) return false; let i = 0, j = 0, d = 0
  while (i < a.length && j < b.length) { if (a[i] === b[j]) { i++; j++; continue } if (++d > 1) return false; if (a.length > b.length) i++; else if (a.length < b.length) j++; else if (a[i + 1] === b[j] && a[i] === b[j + 1]) { i += 2; j += 2 } else { i++; j++ } }
  return d + (a.length - i) + (b.length - j) <= 1
}
function typo(w) { let best = null, len = 0; if (w.length < 5) return null; for (const x of W) { const s = x.s[0]; if (x.s[1] || s.length < 5 || s.length <= len || latin(s) !== latin(w)) continue; for (let n = s.length - 1; n <= s.length + 1; n++) if (n <= w.length && END.has(w.slice(n)) && near(w.slice(0, n), s)) { best = x.e; len = s.length; break } } return best }
const PREP = new Set('с со в во на из из-под with in on of from wearing holding riding'.split(' ')), NOT = new Set(['без', 'without', 'no', 'не'])
const FREE = new Set('с со в во на и из к от для без а но у о за под над the a an of and with in on to'.split(' '))
export function parse(text) {
  const ws = tokens(text), out = { main: null, second: null, items: [], traits: [], el: null, en: ws.length > 0 && ws.every(latin), known: 0, typo: false }; let prep = false, was = false, skip = false, lead = null
  const nouns = []
  for (let i = 0; i < ws.length; i++) {
    const w = ws[i]; if (NOT.has(w)) { skip = true; continue } if (PREP.has(w)) { prep = was = true; continue } if ((w === 'и' || w === 'and') && was) { prep = true; continue } if (FREE.has(w)) continue
    const tr = find(T, ws, i), it = prep ? find(I, ws, i) : null, no = find(W, ws, i), el = wordElement(w)
    if (skip) { if (no || it) skip = false; continue }
    if (it && it.v >= (no?.v || 0) - 60) { out.items.push(it.e); out.known++; prep = false; continue }
    if (tr && tr.v >= (no?.v || 0)) { out.traits.push({ t: tr.e, prep }); if (el && !prep) out.el ||= el; out.known++; lead = tr.e.attacks.length ? tr.e : lead; continue }
    if (no && !(el && no.v < 50)) { nouns.push({ e: no.e, w, prep, lead: lead && !prep && nouns.length ? lead : null }); lead = null; i += no.n - 1; was = prep; prep = false; out.known++; continue }
    if (el) { out.el ||= el; out.known++; continue }
    const t = typo(w); if (t) { nouns.push({ e: t, w, prep }); prep = false; out.typo = true }
  }
  const free = nouns.filter(n => !n.prep && !n.lead), pool = free.length ? free : nouns
  let main = pool.find(n => !n.e.role) || pool[0]; if (out.en && !pool[0]?.e.role && pool.length > 1) main = [...pool].reverse().find(n => !n.e.role) || main   // по-английски главное слово последнее
  out.main = main?.e || null; const s = nouns.find(n => n !== main && n.e !== main.e); out.second = s?.e || null; out.secondWord = s?.w; out.secondLead = !!s?.lead
  return out
}
const EL_KIT = { fire: 'flames', ice: 'icicles', electric: 'sparks', water: 'bubbles', nature: 'sprouts', metal: 'plates', dark: 'shadow', light: 'halo', poison: 'ooze', wind: 'swirl' }
const SKINS = ['#f0c9a0', '#e0a878', '#b57a4c', '#8a5636'], HAIR = ['#3a2418', '#6b3f1f', '#d9a441', '#2b2b33', '#a8402a']
const light = c => { const n = parseInt(c.slice(1), 16); return (n >> 16) * .3 + (n >> 8 & 255) * .59 + (n & 255) * .11 > 150 }
export function hashOf(t) { let h = 7; for (const ch of t) h = Math.imul(h, 31) + ch.codePointAt(0) | 0; return h }
function stranger(r) {   // слова нет ни в каком словаре: существо, которого ещё не было, но у всех одинаковое
  const pick = a => a[Math.floor(r() * a.length)], tops = ['catears', 'horns', 'antenna', 'feelers', 'mohawk', 'tuft', 'roundears', 'unihorn', 'leaves', 'bullhorns', 'propeller', 'longears'], more = ['quills', 'shell', 'glasses', 'bigteeth', 'cape', 'fin', 'spots', 'tusks', 'mustache', 'shades']
  return { plan: pick(['blob', 'biped', 'beast', 'serpent', 'bird', 'dragon']), colors: [pick(['#d9573f', '#3f9b8e', '#e0a83a', '#7d5bb0', '#4d86d1', '#ff7fb0', '#5fae3f']), pick(['#fff1da', '#ffd23c', '#bfe8ff', '#ff9f5a']), '#2b2b33'], stats: { hp: 3 + r() * 6, power: 3 + r() * 6, speed: 3 + r() * 6, armor: 3 + r() * 6 },
    attacks: [{ name: 'бодание', en: 'headbutt', kind: 'melee' }, pick([{ name: 'странный звук', en: 'weird noise', kind: 'beam' }, { name: 'плевок', en: 'spit', kind: 'shot' }, { name: 'прыжок', en: 'jump', kind: 'slam' }, { name: 'малыши', en: 'little ones', kind: 'swarm' }])], kit: [pick(tops), pick(more)], extra: [], eyes: r() < .25 ? 3 : 2 }
}
export function fromWords(text) {
  text = String(text); const p = parse(text), h = hashOf(tokens(text).join(' ')), r = rng(h), m = p.main || stranger(r), s = p.second
  const f = { name: text.trim().slice(0, 26) || 'Нечто', plan: m.plan, fly: !!m.fly, scale: m.scale || 1, wide: 1, neck: m.neck || 0, nowings: !!m.nowings, body: m.body, eyes: m.eyes || 2, element: m.element, colors: [...m.colors], stats: { ...m.stats }, base: m.extra, tune: p.main ? BALANCE[p.main.stems[0]] || 0 : 0, guess: !p.main, typo: p.typo }
  if (m.role) { if (m.mon) f.skin = m.colors[0]; else if (light(m.colors[2])) { f.skin = m.colors[2] === '#f0c9a0' ? SKINS[(h >>> 3) % 4] : m.colors[2]; f.colors[2] = HAIR[(h >>> 6) % 5] } else f.skin = SKINS[(h >>> 3) % 4] }
  const own = [...m.kit], given = [], add = []
  for (const it of p.items) { if (it.kit === 'WINGS') f.fly = true; else given.push(it.kit); add.push(...it.attacks) }
  for (const { t, prep } of p.traits) {
    for (const k in t.add) f.stats[k] = Math.max(1, f.stats[k] + t.add[k]); if (t.color && !prep) { f.colors[0] = t.color; if (m.mon) f.skin = t.color } if (t.color2) f.colors[1] = t.color2; if (t.scale) f.scale *= t.scale; if (t.wide) f.wide *= t.wide; if (t.fly) f.fly = true
    if (t.element) p.el ||= t.element; given.push(...t.kit); if (!(p.secondLead && t.attacks.length)) add.push(...t.attacks)
  }
  if (s) {   // второе слово отдаёт вещь, приём и цвет: «кот робот», «торнадо из коров»
    given.push(...(s.role ? s.kit : s.kit.slice(0, 2))); f.colors[1] = s.colors[0]; const a = s.attacks[0]; add.push(p.secondLead ? { name: 'залп ' + p.secondWord, en: p.secondWord + ' volley', kind: 'shot', element: s.element } : { ...a, element: a.element || s.element }); if (!f.element && s.element) f.element = s.element
    for (const k of ['hp', 'power', 'speed', 'armor']) f.stats[k] = f.stats[k] * .65 + s.stats[k] * .35; if (s.fly && s.plan !== 'thing') f.fly = true
  }
  let at = m.attacks.map(a => ({ ...a }))
  if (p.el) { const E = ELEMENTS[p.el][1]; if (!m.element) f.colors[1] = E; else if (m.element !== p.el) f.colors[0] = E; f.element = p.el; at[0].element = p.el; if (p.el === 'metal') f.stats.armor += 2; if (m.element !== p.el || own.length === 0) given.unshift(EL_KIT[p.el]) }
  at = [at[0], ...add, ...at.slice(1)].slice(0, 3); f.attacks = at.map(a => ({ name: p.en && a.en ? a.en : a.name, kind: a.kind, element: a.element }))
  f.kit = [...own.slice(0, 1), ...given, ...own.slice(1)]; f.scale = Math.min(1.6, Math.max(.65, f.scale)); f.extra = []; return f
}
export const NOUNS = WORDS.map(w => [w.stems, w.stems[0]])
export const RIVALS = [
  { nick: 'kirill_top4', ai: 'gpd', prompt: 'злая гигантская утка', lvl: 0, patch: 'щит' },
  { nick: 'mashka.exe', ai: 'claw', prompt: 'голодный холодильник', lvl: 0, patch: 'лечение' },
  { nick: 'NoobSlayer', ai: 'gpd', prompt: 'рыцарь с мечом', lvl: 0, patch: 'быстрее' },
  { nick: 'taco_dima', ai: 'claw', prompt: 'тостер стреляет горящим хлебом', lvl: 1, patch: 'больше' },
  { nick: 'x_vika_x', ai: 'gpd', prompt: 'ядовитый слизень король', lvl: 1, patch: 'армия' },
  { nick: 'senior_pomidor', ai: 'claw', prompt: 'железный кактус в шляпе', lvl: 2, patch: 'бомба' },
  { nick: 'GPU_grandma', ai: 'gpd', prompt: 'торнадо из летающих коров', lvl: 2, patch: 'лечение' },
  { nick: 'prompt_lord', ai: 'claw', prompt: 'огромный кракен пират', lvl: 3, patch: 'щит' },
  { nick: 'AGI_already', ai: 'gpd', prompt: 'огненный дракон в короне с мечом', lvl: 4, patch: 'ракета' },
]
