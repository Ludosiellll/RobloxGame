import { KIT } from './words.js'
// Правила боя промптов. Без графики: то же самое потом переносится в Roblox.
export const rng = seed => () => { seed |= 0; seed = seed + 0x6D2B79F5 | 0; let t = Math.imul(seed ^ seed >>> 15, 1 | seed); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296 }
export const hyp = (x, y) => Math.sqrt(x * x + y * y)   // не hypot: на Roblox должно выйти то же число до последнего знака
const clamp = (v, a, b) => Math.min(b, Math.max(a, v)), num = (v, d) => Number.isFinite(+v) && v !== null && v !== '' ? +v : d

export const PLANS = ['beast', 'dragon', 'biped', 'bird', 'serpent', 'blob', 'machine', 'thing']
export const KINDS = ['melee', 'shot', 'beam', 'slam', 'swarm', 'shield', 'heal']
export const SHAPES = ['box', 'ball', 'cone', 'cyl', 'ring']
export const ELEMENTS = {
  normal: ['обычный', '#f3e9d6'], fire: ['огонь', '#ff6a2b'], water: ['вода', '#2f9bff'], ice: ['лёд', '#a5e8ff'], electric: ['молния', '#ffd62e'],
  nature: ['природа', '#59b83c'], metal: ['металл', '#aab4bd'], dark: ['тьма', '#5b3f86'], light: ['свет', '#fff3a8'], poison: ['яд', '#a4d11f'], wind: ['ветер', '#cfe9e4'],
}
export const STRONG = { fire: ['nature', 'ice', 'metal'], water: ['fire', 'metal'], ice: ['nature', 'wind', 'water'], electric: ['water', 'metal'], nature: ['water', 'electric'], metal: ['ice', 'light'], dark: ['light', 'normal'], light: ['dark', 'poison'], poison: ['nature', 'normal'], wind: ['fire', 'poison'] }
export const against = (a, b) => STRONG[a]?.includes(b) ? 1.2 : STRONG[b]?.includes(a) ? 0.87 : 1

// Прокачка своей ИИ. Каждая линия видна в бойце, а не только в числе.
export const UPGRADES = {
  context: { name: 'Контекст', what: 'сколько слов влезает в промпт', cost: [0, 60, 140, 280, 500], val: [3, 5, 8, 12, 18], unit: 'слов' },
  size: { name: 'Параметры', what: 'сколько вещей на бойце и сколько в нём силы', cost: [0, 70, 160, 320, 560], val: [2, 3, 4, 6, 9], parts: [6, 10, 14, 20, 26], unit: 'вещей' },
  training: { name: 'Обучение', what: 'меньше галлюцинаций', cost: [0, 60, 150, 300, 480], val: [1, 0.7, 0.45, 0.25, 0.1], unit: 'ошибок на бойца' },
  gpu: { name: 'Видеокарты', what: 'сколько раз можно дописать промпт в бою', cost: [0, 90, 220, 420, 700], val: [1, 2, 3, 4, 5], unit: 'раз' },
}
export const BUDGET = [20, 22, 24, 26, 28]
export const AIS = {
  gpd: { name: 'chatGPD', about: 'Попугай. Уверен во всём, даже когда выдумывает.', plus: 'бьёт на 4 % сильнее', minus: 'чаще галлюцинирует' },
  claw: { name: 'Clawde', about: 'Кот с когтями. Очень вежливый, делает точно по промпту.', plus: 'ещё 2 слова в промпте', minus: 'в начале боя тратит время на вежливость' },
}
export const words = s => tokens(s).filter(w => !FREE.has(w))
const FREE = new Set('с со в во на и из к от для без а но у о за под над the a an of and with in on to'.split(' '))
export const maxWords = (ai, up) => UPGRADES.context.val[up.context] + (ai === 'claw' ? 2 : 0)

const HEX = /^#[0-9a-f]{6}$/i
const v3 = (a, d, lo, hi) => [0, 1, 2].map(i => clamp(num(a?.[i], d[i]), lo, hi))
// Что бы ни прислала модель, на выходе всегда годный боец.
export function normalize(raw, { size = 0, name = 'Боец' } = {}) {
  raw = raw && typeof raw === 'object' ? raw : {}
  const st = raw.stats || {}, keys = ['hp', 'power', 'speed', 'armor']
  let s = keys.map(k => clamp(num(st[k], 5), 1, 10)); const sum = s.reduce((a, b) => a + b), k = BUDGET[size] / sum, mean = BUDGET[size] / 4
  s = s.map(v => clamp(mean + (v * k - mean) * .7, 1, 10))   // крайности сглажены: слово помогает, но не решает бой
  const element = ELEMENTS[raw.element] ? raw.element : 'normal'
  const colors = [0, 1, 2].map(i => HEX.test(raw.colors?.[i]) ? raw.colors[i] : [ELEMENTS[element][1], '#fff6e6', '#2b2b33'][i])
  const paint = c => HEX.test(c) ? c : colors[+c] || colors[1], fromKit = (p, on) => ({ s: p.s, on, at: [...p.at], size: [...p.size], rot: [...p.rot], c: paint(p.c), glow: !!p.glow })
  const kit = (Array.isArray(raw.kit) ? raw.kit : []).filter((k, i, a) => KIT[k] && a.indexOf(k) === i).slice(0, UPGRADES.size.val[size])   // вещей тем больше, чем крупнее модель
  const base = (Array.isArray(raw.base) ? raw.base : []).map(p => fromKit(p, 'body')).concat(kit.flatMap(k => KIT[k].parts.map(p => fromKit(p, KIT[k].on))))
  const extra = base.concat((Array.isArray(raw.extra) ? raw.extra : []).filter(e => e && SHAPES.includes(e.s)).slice(0, UPGRADES.size.parts[size]).map(e => ({
    s: e.s, on: e.on === 'head' ? 'head' : 'body', at: v3(e.at, [0, 1, 0], -2.2, 2.8), size: v3(e.size, [.4, .4, .4], .05, 2.4), rot: v3(e.rot, [0, 0, 0], -360, 360), c: HEX.test(e.c) ? e.c : colors[1], glow: !!e.glow })))
  const attacks = (Array.isArray(raw.attacks) ? raw.attacks : []).filter(a => a && KINDS.includes(a.kind)).slice(0, 3)
    .map(a => ({ name: String(a.name || 'удар').slice(0, 28), kind: a.kind, el: ELEMENTS[a.element] ? a.element : element }))
  if (!attacks.some(a => !['shield', 'heal'].includes(a.kind))) attacks.unshift({ name: 'удар с разбега', kind: 'melee', el: element })
  if (attacks.length < 2) attacks.push({ name: 'прыжок', kind: 'slam', el: element })
  return { name: String(raw.name || name).slice(0, 26), plan: PLANS.includes(raw.plan) ? raw.plan : 'blob', fly: !!raw.fly, scale: clamp(num(raw.scale, 1), .65, 1.6), wide: clamp(num(raw.wide, 1), .8, 1.4), neck: clamp(num(raw.neck, 0), 0, 1.4), nowings: !!raw.nowings, body: ['fish', 'puddle'].includes(raw.body) ? raw.body : 'round', skin: HEX.test(raw.skin) ? raw.skin : null, eyes: raw.eyes === 3 ? 3 : 2, element, colors, kit, extra,
    stats: Object.fromEntries(keys.map((key, i) => [key, s[i]])), attacks: attacks.slice(0, 3), line: String(raw.line || '').slice(0, 70), edge: clamp(Math.round(num(raw.edge, 0)), -2, 2), tune: clamp(num(raw.tune, 0), -.4, .5), why: String(raw.why || '').slice(0, 90), glitches: [] }
}

export const GLITCHES = [
  ['вместо головы дорожный конус', f => { f.headless = 'cone' }], ['вместо головы тостер', f => { f.headless = 'toaster' }],
  ['лишняя нога на спине', f => { f.extra.push({ s: 'cyl', on: 'body', at: [.1, 2.05, -.2], size: [.24, .9, .24], rot: [0, 0, 12], c: f.colors[0], glow: false }, { s: 'box', on: 'body', at: [.0, 2.5, -.1], size: [.3, .16, .46], rot: [0, 0, 12], c: f.colors[1], glow: false }) }],
  ['глаза смотрят в разные стороны', f => { f.derp = true }], ['голова перевёрнута', f => { f.flip = true }],
  ['три глаза', f => { f.eyes = 3 }], ['половина бойца розовая', f => { f.colors = [f.colors[0], '#ff8fc0', '#ff8fc0'] }],
  ['ноги разной длины', f => { f.limp = true }], ['крошечная голова', f => { f.headScale = .5 }], ['огромная голова', f => { f.headScale = 1.6 }],
]
export function hallucinate(f, ai, up, r) {
  let want = UPGRADES.training.val[up.training] + (ai === 'gpd' ? .5 : 0); const pool = [...GLITCHES]
  while (want > 0 && pool.length) { if (r() < Math.min(1, want)) { const [text, fn] = pool.splice(Math.floor(r() * pool.length), 1)[0]; fn(f); f.glitches.push(text) } want -= 1 }
  return f
}

// ——— бой ———
export function createFight(a, b, { seed = 1, aiA = 'gpd', aiB = 'claw', patches = 1 } = {}) {
  const r = rng(seed), mk = (f, i, ai) => ({ f, i, ai, x: i ? 4.6 : -4.6, z: 0, y: 0, hpMax: 115 + f.stats.hp * 13, hp: 115 + f.stats.hp * 13, shield: 0, el: f.element, power: f.stats.power, speed: f.stats.speed, armor: f.stats.armor,
    boost: 1 + (ai === 'gpd' ? .04 : 0) + f.edge * .08 + f.tune + (r() - .5) * .3, state: 'idle', t: ai === 'claw' ? 1.3 : .9, cd: [0, 0, 0], atk: null, side: r() < .5 ? 1 : -1, grow: 1, patches: i ? 1 : patches, minis: [] })
  return { r, t: 0, who: [mk(a, 0, aiA), mk(b, 1, aiB)], shots: [], ev: [], over: null, id: 0 }
}
const RANGE = { melee: 3, slam: 3.4, shot: 7, beam: 6, swarm: 8, shield: 99, heal: 99 }; export const BASE = { melee: 14.4, slam: 15.6, shot: 8.7, beam: 13.7, swarm: 4.9 }; const CD = { melee: 1.5, slam: 4, shot: 2, beam: 3.4, swarm: 5.5, shield: 8, heal: 9 }
const push = (F, t, o) => F.ev.push({ t, ...o })
function hurt(F, from, to, base, el) {
  if (F.over || to.hp <= 0) return
  const m = against(el, to.el), late = 1 + Math.max(0, F.t - 26) * .07
  const many = from.f.attacks.filter(a => !['shield', 'heal'].includes(a.kind)).length
  let d = base * [1, 1.35, 1, .86][many] * (from.f.attacks.length > many ? .9 : 1) * (.62 + from.power * .075) * from.boost * m * (1 - to.armor * .056) * late * (.88 + F.r() * .24) * (from.hp < from.hpMax * .35 && from.hp < to.hp ? 1.3 : 1), crit = F.r() < .13; if (crit) d *= 1.9
  if (to.shield > 0) { const eat = Math.min(to.shield, d); to.shield -= eat; d -= eat; if (to.shield <= 0) push(F, 'break', { who: to.i }) }
  d = Math.round(d); to.hp = Math.max(0, to.hp - d)
  push(F, 'hit', { who: to.i, d, el, m, crit, x: to.x, z: to.z, y: to.y })
  if (to.hp <= 0) { F.over = { win: from.i }; push(F, 'ko', { who: to.i }) }
}
function fire(F, me, foe, atk) {
  const p = BASE[atk.kind]; push(F, 'act', { who: me.i, atk })
  if (atk.kind === 'melee') { if (hyp(foe.x - me.x, foe.z - me.z) < 4) { hurt(F, me, foe, p, atk.el); foe.x += Math.sign(foe.x - me.x || 1) * .7 } }
  else if (atk.kind === 'slam') { if (hyp(foe.x - me.x, foe.z - me.z) < 4.6) { hurt(F, me, foe, p, atk.el); foe.x += Math.sign(foe.x - me.x || 1) * 1.2 } }
  else if (atk.kind === 'beam') { if (Math.abs(foe.z - me.z) < 2.4) hurt(F, me, foe, p, atk.el) }
  else if (atk.kind === 'shot') F.shots.push({ id: ++F.id, from: me.i, x: me.x, z: me.z, y: 1.3, vx: Math.sign(foe.x - me.x) * 9, vz: (foe.z - me.z) / Math.max(.3, Math.abs(foe.x - me.x) / 9), el: atk.el, p, life: 1.6 })
  else if (atk.kind === 'swarm') for (let k = 0; k < 4; k++) F.shots.push({ id: ++F.id, mini: true, from: me.i, x: me.x, z: me.z + (k - 1.5) * .8, y: .3, vx: 0, vz: 0, sp: 2.6 + F.r() * 1.4, el: atk.el, p, life: 5 })
  else if (atk.kind === 'shield') me.shield = Math.max(me.shield, 16 + me.power * 1.6)
  else if (atk.kind === 'heal') me.hp = Math.min(me.hpMax, me.hp + me.hpMax * .13)
}
export function step(F, dt) {
  if (F.over) return F.ev.splice(0)
  F.t += dt
  for (const me of F.who) {
    if (F.over) break
    const foe = F.who[1 - me.i], dx = foe.x - me.x, dz = foe.z - me.z, dist = hyp(dx, dz); me.t -= dt; me.cd = me.cd.map(c => c - dt)
    if (me.state === 'wind') { if (me.t <= 0) { fire(F, me, foe, me.atk); me.state = 'rest'; me.t = .55 - me.speed * .025 } continue }
    if (me.t > 0) continue
    const ready = me.f.attacks.map((a, k) => ({ a, k })).filter(({ a, k }) => me.cd[k] <= 0 && !(a.kind === 'heal' && me.hp > me.hpMax * .75) && !(a.kind === 'shield' && me.shield > 0))
    const can = ready.filter(({ a }) => dist < RANGE[a.kind] && (a.kind !== 'beam' || Math.abs(dz) < 1.6))
    if (can.length) { const { a, k } = can[Math.floor(F.r() * can.length)]; me.atk = a; me.state = 'wind'; me.t = .5 - me.speed * .02; me.cd[k] = CD[a.kind] * (1.15 - me.speed * .04); push(F, 'wind', { who: me.i, atk: a }); continue }
    me.state = 'walk'; const v = (1.5 + me.speed * .28) * dt, close = me.f.attacks.some(a => a.kind === 'melee' || a.kind === 'slam'), near = !close ? 5 : ready.length ? 2.6 : 4, go = dist > near ? 1 : -.7
    me.x += dx / (dist || 1) * v * go; me.z += (dz / (dist || 1) * go + (ready.some(({ a }) => a.kind === 'beam') ? Math.sign(dz) * .9 : me.side * .55)) * v; if (Math.abs(me.z) > 1.7) me.side = -Math.sign(me.z)
  }
  { const [p, q] = F.who, gap = 1.15 * (p.f.scale * p.grow + q.f.scale * q.grow) - Math.abs(p.x - q.x); if (gap > 0) { const d = p.x <= q.x ? 1 : -1; p.x -= d * gap / 2; q.x += d * gap / 2 } }   // не стоят друг в друге
  if (F.t > 55) for (const m of F.who) if (!F.over) { m.hp -= 12 * dt; if (m.hp <= 0) { m.hp = 0; F.over = { win: 1 - m.i }; push(F, 'ko', { who: m.i }) } }   // затянувшийся бой кончается сам
  for (const m of F.who) { m.x = clamp(m.x, -6.2, 6.2); m.z = clamp(m.z, -1.9, 1.9) }
  for (const s of F.shots) {
    const foe = F.who[1 - s.from]; s.life -= dt
    if (s.mini) { const dx = foe.x - s.x, dz = foe.z - s.z, d = hyp(dx, dz) || 1; s.vx = dx / d * s.sp; s.vz = dz / d * s.sp }
    else s.vz += clamp((foe.z - s.z) * 9 - s.vz * 2, -14, 14) * dt   // снаряд немного доворачивает
    s.x += s.vx * dt; s.z += s.vz * dt
    if (hyp(foe.x - s.x, foe.z - s.z) < (s.mini ? .8 : 1.1)) { s.life = 0; s.hit = true; hurt(F, F.who[s.from], foe, s.p, s.el) }
  }
  F.shots = F.shots.filter(s => s.life > 0)
  return F.ev.splice(0)
}
export const PATCH = [
  ['щит,защи,брон,стен,купол,shield,armor,wall', 'щит', (F, me) => { me.shield += 45 }],
  ['леч,вылеч,исцел,аптеч,здоров,жизн,бинт,heal,hp', 'лечение', (F, me) => { me.hp = Math.min(me.hpMax, me.hp + me.hpMax * .22) }],
  ['быстр,скор,уско,турбо,реактив,fast,speed,faster', 'скорость', (F, me) => { me.speed = Math.min(14, me.speed + 4) }],
  ['больш,огромн,гигант,вырос,вырас,раст,велик,big,giant,huge,grow', 'рост', (F, me) => { me.grow *= 1.25; me.power += 1.5; me.hp = Math.min(me.hpMax, me.hp + 14) }],
  ['клон,копи,арми,друз,друг,толп,рой,ста,army,clone,friends', 'подмога', (F, me, foe) => fire(F, me, foe, { name: 'подмога', kind: 'swarm', el: me.el })],
  ['бомб,ракет,взрыв,взорв,меч,лазер,пушк,пулем,молот,топор,метеор,удар,bomb,laser,sword,gun,punch,rocket', 'удар', (F, me, foe) => { push(F, 'act', { who: me.i, atk: { name: 'внезапный удар', kind: 'beam', el: me.el } }); hurt(F, me, foe, 24, me.el) }],
].map(([k, ...v]) => [k.split(','), ...v])
export const EWORDS = Object.entries({ fire: 'огн,огон,пламен,пламя,горя,горящ,лав,раскал,fire,lava,flam,burn', ice: 'лед,ледян,снег,снеж,мороз,холодн,замерз,замороз,ice,icy,snow,frozen,frost', electric: 'молни,электр,ток,током,гроз,electr,thunder,lightning', water: 'вод,водян,морск,море,дожд,волн,мокр,water,sea,wet', nature: 'трав,дерев,лес,цвет,раст,plant,forest,nature', metal: 'металл,желез,сталь,стальн,титан,metal,iron,steel', dark: 'тьм,темн,тень,тенев,мрач,зомб,призрачн,проклят,dark,shadow,ghost,cursed', light: 'свет,солн,ангел,свят,радуж,сия,light,sun,holy,rainbow', poison: 'яд,ядов,токс,слиз,кисл,poison,toxic,acid', wind: 'ветер,ветр,торнад,ураган,воздуш,буря,wind,tornado,storm' }).map(([k, v]) => [k, v.split(',')])
export const NOT_EL = ['ледене', 'леден', 'мороже', 'цветн', 'лесорол', 'водите', 'водо', 'лавк', 'токар', 'гроз-', 'растол', 'icecream', 'светоф']
export const tokens = s => String(s).toLowerCase().replaceAll('ё', 'е').split(/[^a-zа-я0-9]+/).filter(Boolean)
const starts = (w, list) => list.some(k => w.startsWith(k))
export const wordElement = w => starts(w, NOT_EL) ? null : EWORDS.find(([, l]) => l.some(k => k.length < 4 ? w === k || w.startsWith(k) && w.length <= k.length + 5 && !(k === 'лав' && w.length < 4) : w.startsWith(k)))?.[0] || null
export const elementOf = s => { for (const w of tokens(s)) { const e = wordElement(w); if (e) return e } return null }
export function patch(F, i, text) {
  const me = F.who[i], foe = F.who[1 - i]; if (F.over || me.patches <= 0 || !words(text).length) return null
  me.patches--; const ws = tokens(text), hit = PATCH.find(([l]) => ws.some(w => starts(w, l))), el = elementOf(text); let label
  if (hit) { label = hit[1]; if (el) me.el = el; hit[2](F, me, foe) } else if (el) { me.el = el; me.power += 2; label = 'стихия: ' + ELEMENTS[el][0] } else { me.hp = Math.min(me.hpMax, me.hp + 8); label = 'галлюцинация: выросла шляпа' }
  push(F, 'patch', { who: i, text, label, el: me.el, hat: label.startsWith('галл') }); return label
}
