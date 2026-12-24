// Заказы и задания дня: правила без графики.
import { rng, words, elementOf, hyp, UPGRADES } from './core.js'
import { parse } from './lexicon.js'
export const ORDERS = [
  ['сайт для пиццерии', 'Почему на сайте есть кнопка «Съесть»?'], ['калькулятор', '2 + 2 = «отличный вопрос». Беру.'], ['приложение, чтобы вовремя ложиться спать', 'Оно разбудило меня в три ночи. Работает.'], ['бот для чата класса', 'Он теперь староста.'],
  ['сайт кота Бориса', 'Борис доволен. Борис сидит на клавиатуре.'], ['игра про огурец', 'Огурец победил. Как его пройти?'], ['расписание автобусов', 'Автобус теперь приходит, когда ему грустно.'], ['магазин носков', 'Продаёт только левые. Заказываю ещё.'],
]
export const ASKS = [
  ['Я случайно удалил базу данных. Сказать заказчику?', ['Сказать честно', 6, 'Заказчик тоже её не помнил.'], ['Назвать обновлением', -8, 'Заказчик прочитал новости.']],
  ['Тесты не проходят. Удалить тесты?', ['Удалить', -8, 'Теперь не проходит заказчик.'], ['Починить код', 7, 'Тесты зелёные, ИИ гордится.']],
  ['Можно перепишу всё на другой язык?', ['Не надо', 6, 'Сэкономили неделю.'], ['Давай', -5, 'Теперь багов два вида.']],
  ['Поставить пароль «пароль»?', ['Придумай сложнее', 6, 'Теперь его не знает никто. Надёжно.'], ['Ставь', -7, 'Угадали с первого раза.']],
  ['Кнопка не нажимается. Сделать её больше?', ['Проверь код', 6, 'Кнопка была картинкой.'], ['Сделай огромной', 3, 'Не нажимается, зато видно.']],
  ['Заказчик спит. Выложить без проверки?', ['Сначала проверь', 7, 'Нашёлся баг размером с кота.'], ['Выкладывай', -8, 'Заказчик проснулся.']],
  ['Я закончил! Правда, другой проект. Сойдёт?', ['Верни первый', 6, 'Нашёлся в корзине.'], ['Сойдёт', 2, 'Удивительно, но сошло.']],
]
export const WORK_TIME = 24
// Баг ползёт от пробела к монитору. Дополз — съел строчку кода.
export function createWork(seed, up, { span = 11 } = {}) {
  const r = rng(seed), total = UPGRADES ? Object.values(up).reduce((a, b) => a + b) : 0, asks = []
  while (asks.length < 2) { const a = ASKS[Math.floor(r() * ASKS.length)]; if (!asks.includes(a)) asks.push(a) }
  return { r, span, t: 0, bugs: [], id: 0, next: 1, hit: 0, eaten: 0, bonus: 0, combo: 0, best: 0, pay: 34 + total * 7, rate: Math.max(.55, 1.05 - total * .04) * (1 + up.training * .06), order: Math.floor(r() * ORDERS.length), asks, asked: 0, ask: null, over: false }
}
export function stepWork(W, dt) {
  const ev = []; if (W.over) return ev; W.t += dt
  if (W.asked < W.asks.length && !W.ask && W.t > 6 + W.asked * 8) { W.ask = W.asks[W.asked++]; W.askT = 6; ev.push({ t: 'ask', q: W.ask }) }
  if (W.ask && (W.askT -= dt) <= 0) { W.ask = null; ev.push({ t: 'askoff' }) }
  if (W.t < WORK_TIME - 2 && (W.next -= dt) <= 0) { W.next = W.rate * (.7 + W.r() * .6); const gold = W.r() < .1, b = { id: ++W.id, x: (W.r() - .5) * W.span, z: 2.6, sp: (gold ? 1.9 : .95 + W.t * .022) * (.85 + W.r() * .3), w: W.r() * 6, gold }; W.bugs.push(b); ev.push({ t: 'bug', b }) }
  for (const b of W.bugs) { b.z -= b.sp * dt; b.x += Math.sin(W.t * 3 + b.w) * dt * .9; if (b.z < -2.9) { b.dead = true; W.combo = 0; if (!b.gold) W.eaten++; ev.push({ t: 'eat', b }) } }
  W.bugs = W.bugs.filter(b => !b.dead); if (W.t >= WORK_TIME && !W.bugs.length) { W.over = true; ev.push({ t: 'done' }) } return ev
}
export function slap(W, x, z, reach = 1) { let best = null, d = reach; for (const b of W.bugs) { const k = hyp(b.x - x, b.z - z); if (k < d) { d = k; best = b } } if (!best) { W.combo = 0; return null } W.bugs = W.bugs.filter(b => b !== best); W.hit++; W.best = Math.max(W.best, ++W.combo); if (best.gold) W.bonus += 12; return best }
export function answer(W, i) { if (!W.ask) return null; const [label, gain, text] = W.ask[1 + i]; W.bonus += gain; W.ask = null; return { gain, text, label } }
export function pay(W) { const all = W.hit + W.eaten || 1, share = W.hit / all, stars = Math.max(1, Math.round(share * 5)); return { stars, tokens: Math.max(8, Math.round(W.pay * (.35 + share * .65) + W.bonus + Math.min(10, W.best))) } }

// Задание дня: одно на всех, меняется по дате.
export const FOOD = 'пицц,банан,арбуз,яблок,апельсин,клубник,ананас,тыкв,гриб,бургер,хот-дог,шаурм,суши,торт,пончик,морожен,яйц,хлеб,сыр,морков,огур,помидор,лук,кукуруз,борщ,блин,шоколад,конфет,кол,молок,картошк,пельмен,сосиск'.split(','), SMALL = 'мыш,хомяк,белк,кролик,ёж,мурав,муха,пчел,бабочк,малыш,гном,гоблин,улитк,жук'.split(','), KITCHEN = 'холодильник,тостер,чайник,кружк,микроволновк'.split(',')
const main = p => parse(p).main?.stems[0]
export const DAILY = [
  { foe: 'гигантский холодильник в броне', text: 'Победи холодильник промптом не длиннее двух слов', ok: p => words(p).length <= 2, hint: 'Слов должно быть одно или два' },
  { foe: 'огненный дракон', text: 'Победи дракона едой', ok: p => FOOD.includes(main(p)), hint: 'Нужен боец из еды' },
  { foe: 'железный робот', text: 'Победи робота без огня, воды и других стихий', ok: p => !elementOf(p), hint: 'В промпте есть стихия' },
  { foe: 'гигантский слизень', text: 'Победи гигантского слизня кем-то маленьким', ok: p => parse(p).traits.some(x => x.t.scale < 1) || SMALL.includes(main(p)), hint: 'Нужен кто-то маленький' },
  { foe: 'ядовитый змей', text: 'Победи змея предметом с кухни', ok: p => KITCHEN.includes(main(p)), hint: 'Нужен предмет с кухни' },
  { foe: 'торнадо с молниями', text: 'Победи торнадо промптом ровно из трёх слов', ok: p => words(p).length === 3, hint: 'Нужно ровно три слова' },
  { foe: 'рыцарь с короной', text: 'Победи рыцаря тем, что не умеет летать и не держит оружие', ok: p => { const x = parse(p); return !x.items.length && !x.main?.fly && !x.main?.kit.some(k => ['sword', 'axe', 'gun', 'hammer', 'trident', 'bow'].includes(k)) && !x.traits.some(y => y.t.fly) }, hint: 'Без крыльев и оружия' },
]
export const dayKey = d => `${d.getFullYear()}-${d.getMonth() + 1}-${d.getDate()}`
export const dailyOf = d => DAILY[Math.floor(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()) / 864e5) % DAILY.length]
