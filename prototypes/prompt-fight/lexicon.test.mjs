import test from 'node:test'; import assert from 'node:assert/strict'
import { fromWords, parse } from './lexicon.js'
import { WORDS, KIT } from './words.js'
import { elementOf, normalize, words } from './core.js'
const main = t => parse(t).main?.stems[0], f = t => fromWords(t)
test('слова узнаются в любом падеже и на двух языках', () => {
  for (const [t, w] of [['котиком', 'кот'], ['Котёнок', 'кот'], ['кошки', 'кот'], ['собаку', 'собак'], ['щенок', 'собак'], ['холодильника', 'холодильник'], ['драконы', 'дракон'], ['dragons', 'дракон'], ['акулой', 'акул'], ['бабушка', 'бабушк'], ['дед мороз', 'санта'], ['баба-яга', 'ведьм'], ['снежный человек', 'йети'], ['хот-дог', 'хот-дог'], ['летающая тарелка', 'нло'], ['ракета', 'ракет'], ['котлета', undefined], ['медведь', 'медвед'], ['ёжик', 'ёж'], ['ice cream', 'морожен'], ['огурец', 'огур'], ['кроссовки', 'тапок'], ['муравьи', 'мурав'], ['пчёлы', 'пчел'], ['львица', 'лев'], ['конь', 'лошад'], ['петух', 'кур'], ['рука', undefined], ['голубь', 'голуб'], ['летучая мышь', 'летуч-мыш']]) assert.equal(main(t), w, t)
})
test('опечатка в одну букву не мешает', () => { for (const [t, w] of [['халодильник', 'холодильник'], ['дрокон', 'дракон'], ['крокадил', 'крокодил'], ['drgon', 'дракон']]) assert.equal(main(t), w, t) })
test('главное слово — тело, остальные — вещи и приёмы', () => {
  assert.equal(main('король кот'), 'кот'); assert.ok(f('король кот').kit.includes('crown')); assert.equal(main('робот кот'), 'кот'); assert.equal(main('robot cat'), 'кот'); assert.equal(main('fire dragon knight'), 'дракон')
  assert.equal(main('торнадо из летающих коров'), 'торнадо'); assert.equal(main('кот на танке'), 'кот'); assert.ok(f('кот на танке').kit.includes('cannon')); assert.equal(main('тостер стреляет горящим хлебом'), 'тостер'); assert.ok(f('тостер стреляет горящим хлебом').attacks.some(a => a.name === 'залп хлебом'))
})
test('вещи после «с» и «в» надеваются, после «без» — нет', () => { const a = f('кот в шляпе с мечом'); assert.ok(a.kit.includes('tophat') && a.kit.includes('sword')); assert.ok(a.attacks.some(x => x.name === 'рубящий удар')); assert.ok(!f('рыба без зонта').kit.includes('shield')); assert.ok(f('пельмень с крыльями').fly); const c = f('холодильник с крыльями и пушкой'); assert.ok(c.fly && c.kit.includes('cannon')) })
test('признаки меняют вид и силу', () => {
  assert.equal(f('красный кот').colors[0], '#d9342b'); assert.ok(f('гигантский кот').scale > 1.3); assert.ok(f('мини кот').scale < .8); assert.ok(f('толстый кот').wide > 1.2); assert.ok(f('быстрая черепаха').stats.speed > f('черепаха').stats.speed)
  assert.equal(main('голубой'), undefined); assert.equal(f('огненный кот').element, 'fire'); assert.ok(f('огненный кот').kit.includes('flames')); assert.notEqual(f('кот в красной шляпе').colors[0], '#d9342b')
})
test('стихии не мерещатся внутри слов', () => { for (const [t, e] of [['котёнок', null], ['мороженое', null], ['морозный кот', 'ice'], ['ледяной дракон', 'ice'], ['леденец', null], ['водитель', null], ['водяной', 'water'], ['цветок', 'nature'], ['ядерный', 'poison'], ['робот', null], ['светлый', 'light']]) assert.equal(elementOf(t), e, t) })
test('незнакомое слово даёт одинаковое для всех существо', () => { const a = f('бубыль'), b = f(' Бубыль '); assert.ok(a.guess); assert.deepEqual({ ...a, name: 0 }, { ...b, name: 0 }); assert.notDeepEqual(f('кракозябра').colors.concat(f('кракозябра').plan), f('шмяк').colors.concat(f('шмяк').plan)) })
test('каждое слово словаря собирается целиком', () => {
  for (const w of WORDS) for (const st of w.stems) { const t = st.replace('-', ' '), p = parse(t); assert.ok(p.main || p.traits.length || p.el, t); if (p.main) assert.equal(p.main.stems[0], w.stems[0], t) }
  for (const w of WORDS) { const x = normalize({ ...f(w.stems[0].replace('-', ' ')) }, { size: 4 }); assert.ok(x.attacks.length >= 2); assert.ok(x.extra.every(e => /^#[0-9a-f]{6}$/i.test(e.c)), w.stems[0]) }
})
test('чем крупнее модель, тем больше вещей на бойце', () => { const n = s => normalize(f('рыцарь в шляпе с молотом и крутой'), { size: s }).kit.length; assert.equal(n(0), 2); assert.ok(n(2) > n(0)); assert.ok(n(4) >= n(2)) })
test('предлоги не тратят контекст', () => assert.equal(words('кот в шляпе с мечом').length, 3))
