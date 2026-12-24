import test from 'node:test'; import assert from 'node:assert/strict'
import { normalize, createFight, step, patch, words, maxWords, hallucinate, rng, BUDGET, UPGRADES, AIS } from './core.js'
import { fromWords, RIVALS, NOUNS } from './lexicon.js'
const up0 = { context: 0, size: 0, training: 0, gpu: 0 }
const run = (a, b, o) => { const F = createFight(a, b, o); let n = 0; while (!F.over && n++ < 6000) step(F, 1 / 60); return F }
test('любой мусор от модели превращается в годного бойца', () => {
  for (const raw of [null, 5, 'x', {}, { plan: 'cat', stats: { hp: 'NaN', power: 1e9 }, colors: ['red'], extra: [{ s: 'bomb' }, null, { s: 'box', at: [999, 'a'], size: [-5] }], attacks: [{ kind: 'nuke' }, null], edge: 99 }]) {
    const f = normalize(raw); assert.ok(f.attacks.length >= 2); assert.ok(Object.values(f.stats).every(v => v >= 1 && v <= 10)); assert.ok(Math.abs(f.edge) <= 2)
    for (const e of f.extra) assert.ok([...e.at, ...e.size, ...e.rot].every(Number.isFinite))
    assert.ok(run(f, normalize({})).over)
  }
})
test('сумма сил зависит от размера модели, а не от аппетита промпта', () => {
  const god = normalize({ stats: { hp: 10, power: 10, speed: 10, armor: 10 } }), weak = normalize({ stats: { hp: 2, power: 2, speed: 2, armor: 2 } })
  const s = f => Object.values(f.stats).reduce((a, b) => a + b); assert.equal(Math.round(s(god)), BUDGET[0]); assert.equal(Math.round(s(god)), Math.round(s(weak)))
})
test('контекст ограничивает слова, у Clawde на два больше', () => { assert.equal(words('злой, гигантский  кот!').length, 3); assert.equal(maxWords('gpd', up0), 3); assert.equal(maxWords('claw', up0), 5) })
test('обучение убирает галлюцинации', () => { const n = t => { let s = 0; for (let i = 0; i < 400; i++) s += hallucinate(normalize({}), 'claw', { ...up0, training: t }, rng(i)).glitches.length; return s / 400 }; assert.ok(n(0) > .9); assert.ok(n(4) < .2) })
test('бой длится от 8 до 60 секунд и всегда кончается', () => { const ts = []; for (let i = 0; i < 300; i++) { const a = fromWords(['кот', 'дракон', 'робот', 'пицца', 'йцукен'][i % 5]), b = fromWords(RIVALS[i % RIVALS.length].prompt); const F = run(normalize(a), normalize(b), { seed: i }); assert.ok(F.over); ts.push(F.t) } ts.sort((a, b) => a - b); console.log('длина боя, с: мин/медиана/макс', ts[0].toFixed(1), ts[150].toFixed(1), ts[299].toFixed(1)); assert.ok(ts[0] > 6 && ts[299] < 60) })
test('дописать промпт можно ограниченное число раз', () => { const F = createFight(normalize({}), normalize({}), { patches: 1 }); assert.equal(patch(F, 0, 'щит'), 'щит'); assert.equal(patch(F, 0, 'щит'), null) })
test('chatGPD и Clawde равны в среднем; один вид слова не выигрывает всегда', () => {
  let g = 0, n = 0; const w = {}; for (let i = 0; i < NOUNS.length; i++) for (let j = 0; j < NOUNS.length; j++) for (let s = 0; s < 6; s++) { if (i === j) continue; const sw = s % 2, F = run(normalize(NOUNS[i][1]), normalize(NOUNS[j][1]), { seed: s * 97 + i * 31 + j, aiA: sw ? 'gpd' : 'claw', aiB: sw ? 'claw' : 'gpd' }); n++; if ((F.over.win === 0) === !!sw) g++; const k = NOUNS[i][1].name; (w[k] ||= [0, 0])[1]++; if (F.over.win === 0) w[k][0]++ }
  console.log('побед chatGPD', (g / n).toFixed(2), Object.entries(w).map(([k, [a, b]]) => k + ' ' + (a / b).toFixed(2)).join(', ')); assert.ok(g / n > .4 && g / n < .6); for (const [k, [a, b]] of Object.entries(w)) assert.ok(a / b > .12 && a / b < .88, k)
})
test('бой кончается при любых сочетаниях приёмов', () => { const K = ['melee', 'slam', 'shot', 'beam', 'swarm', 'shield', 'heal']; for (const a of K) for (const b of K) for (const c of K) for (let s = 0; s < 3; s++) { const F = run(normalize({ attacks: [{ kind: a }, { kind: b }] }), normalize({ attacks: [{ kind: c }] }), { seed: s * 7 }); assert.ok(F.over, a + b + c) } })
test('после поражения побеждённый больше ничего не делает', () => { for (let i = 0; i < 200; i++) { const F = createFight(normalize(fromWords('кот')), normalize(fromWords(RIVALS[i % 9].prompt)), { seed: i }), all = []; while (!F.over) all.push(...step(F, 1 / 60)); all.push(...F.ev); const k = all.findIndex(e => e.t === 'ko'); assert.ok(k >= 0); assert.equal(all.slice(k + 1).filter(e => e.who !== F.over.win).length, 0) } })
test('слово не решает бой заранее: у большинства пар шанс есть у обоих', () => {
  let open = 0, n = 0, strong = [0, 0]; for (let i = 0; i < NOUNS.length; i++) for (let j = i + 1; j < NOUNS.length; j++) { let w = 0; for (let s = 0; s < 16; s++) w += run(normalize(NOUNS[i][1]), normalize(NOUNS[j][1]), { seed: s * 131 + i * 17 + j, aiB: 'gpd' }).over.win === 0; n++; if (w >= 2 && w <= 14) open++ }
  for (let s = 0; s < 200; s++) { const k = { plan: 'beast', attacks: [{ kind: 'melee' }, { kind: 'shot' }] }, F = run(normalize({ ...k, element: 'water' }), normalize({ ...k, element: 'fire' }), { seed: s, aiB: 'gpd' }); strong[F.over.win]++ }
  console.log('открытых пар', (open / n).toFixed(2), 'вода против огня', strong.join(':')); assert.ok(open / n > .6); assert.ok(strong[0] > 130)
})
