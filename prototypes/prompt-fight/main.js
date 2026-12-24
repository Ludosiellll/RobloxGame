import * as THREE from 'three'
import { makeStage } from './stage.js'
import { buildFighter, animate, part, mat } from './build.js'
import { AIS, UPGRADES, ELEMENTS, words, maxWords, normalize, hallucinate, createFight, step, patch, rng } from './core.js'
import { fromWords, RIVALS } from './lexicon.js'
import { ask } from './prompt.js'
import { ORDERS, WORK_TIME, createWork, stepWork, slap, answer, pay, dailyOf, dayKey } from './work.js'
const $ = id => document.getElementById(id), show = (id, on) => $(id).hidden = !on, txt = (tag, s, cls) => { const e = document.createElement(tag); e.textContent = s; if (cls) e.className = cls; return e }
const S = Object.assign({ ai: null, coins: 0, up: { context: 0, size: 0, training: 0, gpu: 0 }, rung: 0, fights: 0, draft: '', mute: false, album: [], day: '', streak: 0, seen: -1 }, (() => { try { return JSON.parse(localStorage.pf1 || '{}') } catch { return {} } })()), save = () => { try { localStorage.pf1 = JSON.stringify(S) } catch {} }
const Q = new URLSearchParams(location.search), G = window.GAME = { ready: false, phase: '', S }, st = makeStage($('c')), { sc, cam, ren } = st
let sample = null, sampleTried = false; const claudeReady = (async () => { try { sample = await window.claude?.use?.('sample') || null } catch {} sampleTried = true; G.sample = !!sample; if (G.phase === 'lab') labText() })()

// звук: короткие щелчки и удары, без файлов
let ac; const beep = (f, d = .12, type = 'square', v = .05, to = f * .5) => { if (S.mute || !ac) return; const o = ac.createOscillator(), g = ac.createGain(), t = ac.currentTime; o.type = type; o.frequency.setValueAtTime(f, t); o.frequency.exponentialRampToValueAtTime(Math.max(30, to), t + d); g.gain.setValueAtTime(v, t); g.gain.exponentialRampToValueAtTime(.0001, t + d); o.connect(g).connect(ac.destination); o.start(t); o.stop(t + d) }
const noise = (d = .2, v = .12, fr = 900) => { if (S.mute || !ac) return; const b = ac.createBuffer(1, ac.sampleRate * d, ac.sampleRate), a = b.getChannelData(0); for (let i = 0; i < a.length; i++) a[i] = (Math.random() * 2 - 1) * (1 - i / a.length) ** 2; const s = ac.createBufferSource(), f = ac.createBiquadFilter(), g = ac.createGain(); f.type = 'lowpass'; f.frequency.value = fr; g.gain.value = v; s.buffer = b; s.connect(f).connect(g).connect(ac.destination); s.start() }
addEventListener('pointerdown', () => { try { ac ||= new AudioContext(); ac.resume() } catch {} }, { capture: true })

// ——— экран монитора ———
let scrLines = [], scrTitle = '', scrDirty = true
const setScreen = (title, lines) => { scrTitle = title; scrLines = lines; scrDirty = true }
function drawScreen(t) {
  const p = S.ai ? { gpd: '#8ff0b4', claw: '#ffb59f' }[S.ai] : '#fff1cf'
  st.screen((g, w, h) => {
    g.fillStyle = '#232826'; g.fillRect(0, 0, w, h); g.fillStyle = '#323936'; g.fillRect(0, 0, w, 62); g.font = '700 30px Rubik, sans-serif'; g.fillStyle = '#cfd8d2'; g.textBaseline = 'middle'; g.fillText(S.ai ? AIS[S.ai].name : 'новая папка (3)', 34, 33)
    g.textBaseline = 'alphabetic'; const vis = scrLines.slice(-(G.phase === 'gen' ? 8 : 4)); const port = cam.aspect < 1, X = port ? w / 2 : 34, W = port ? (G.phase === 'pick' ? 640 : G.phase === 'gen' ? 1200 : 470) : w - 70; g.textAlign = port ? 'center' : 'left'; let y = G.phase === 'gen' ? 140 : h - 34 - vis.length * 44 - (port ? (G.phase === 'pick' ? 130 : 215) : G.phase === 'pick' ? 105 : 0); if (scrTitle) { g.fillStyle = '#fffaf0'; let fs = 62; do { g.font = `900 ${fs}px Rubik, sans-serif`; fs -= 3 } while (g.measureText(scrTitle).width > W && fs > 22); g.fillText(scrTitle, X, y); y += 62 }
    g.font = '500 32px Rubik, sans-serif'; g.fillStyle = p; for (const l of vis) { g.fillText(l.slice(0, 74), X, y, W); y += 44 } if (Math.floor(t * 2) % 2 && y < h && !port) g.fillRect(34, y - 26, 18, 32)
  })
}

// ——— бойцы на сцене ———
const actors = [null, null]; let debris = []
const newState = () => ({ walk: 0, wind: 0, act: 0, hurt: 0, flash: 0, win: 0, dead: 0, y: 0, squash: 0, w: 0, a: 0 })
function put(i, f, x, drop = true) { drop && noise(.1, .05, 500); if (actors[i]) sc.remove(actors[i].root); const R = buildFighter(f); R.s = newState(); R.s.y = drop ? 9 + i * 2.5 : 0; R.vy = 0; R.drop = drop; R.root.position.set(x, 0, 0); R.yaw = i ? -Math.PI / 2 : Math.PI / 2; R.root.rotation.y = R.yaw; R.grow = 1; sc.add(R.root)
  const sh = new THREE.Mesh(new THREE.SphereGeometry(1.85, 32, 24), new THREE.MeshPhysicalMaterial({ color: '#7cc8ff', transparent: true, opacity: 0, roughness: .1, depthWrite: false })); sh.position.y = 1.35; R.root.add(sh); R.shield = sh; actors[i] = R; return R }
const drop = i => { if (actors[i]) { sc.remove(actors[i].root); actors[i] = null } }
function shatter(i) { const R = actors[i]; R.root.updateMatrixWorld(true); const list = []; R.root.traverse(o => o.isMesh && o !== R.shield && o.visible && list.push(o)); for (const m of list) { sc.attach(m); debris.push({ m, v: new THREE.Vector3((Math.random() - .5) * 9, 3 + Math.random() * 7, (Math.random() - .5) * 7), w: new THREE.Vector3(Math.random() * 8, Math.random() * 8, Math.random() * 8), t: 0 }) } sc.remove(R.root); actors[i] = null }
const clearDebris = () => { for (const d of debris) sc.remove(d.m); debris = [] }

// ——— надписи поверх сцены ———
const floats = [], V = new THREE.Vector3()
const floatText = (s, x, y, z, cls = '', life = .9) => { const e = txt('div', s, 'dmg ' + cls); $('ui').append(e); const lane = floats.filter(f => f.t < .55 && Math.abs(f.x - x) < 2.4).length % 4; floats.push({ e, x, y, z, t: 0, life, lane, vx: (Math.random() - .5) * 1.2 }) }
const says = [null, null]; const say = (i, s, life = 2.6) => { says[i]?.e.remove(); says[i] = null; if (!s) return; const e = txt('div', s, 'say'); $('ui').append(e); says[i] = { e, t: life } }
const place = (e, x, y, z, lane = 0) => { V.set(x, y, z).project(cam); const w = innerWidth, h = innerHeight, r = e.offsetWidth / 2; e.style.transform = `translate(${Math.min(w - r - 8, Math.max(r + 8, (V.x + 1) / 2 * w)) - r}px,${Math.max(F ? $('top').offsetHeight + 16 : cam.aspect < 1 && !$('side').hidden ? 116 : cam.aspect < 1 || innerHeight < 480 && !$('side').hidden ? 64 : 6, (1 - V.y) / 2 * h - e.offsetHeight) + lane * 30}px)` }

// ——— ход игры ———
let F = null, rival = null, mine = null, foeSpec = null, shots = new Map(), beams = [], slow = 1, shake = 0, phaseT = 0, botPatch = false, ctl = null, simT = 0
const PH = ['pick', 'lab', 'gen', 'fight', 'work', 'album', 'res']; let daily = null, W = null
const phase = p => { G.phase = p; phaseT = 0; for (const id of PH) show(id, id === p); show('top', !!F && (p === 'fight' || p === 'res')); show('coin', p === 'lab' || p === 'work'); show('side', p === 'lab' && !daily && S.fights > 0); $('money').textContent = S.coins + ' токенов'; layout() }
let dock = 0; function layout() { const e = PH.map($).find(e => !e.hidden); dock = e ? (innerHeight - e.getBoundingClientRect().top) / innerHeight : 0 } addEventListener('resize', layout)
const MASCOT = {
  gpd: normalize({ name: 'chatGPD', plan: 'bird', colors: ['#2fa862', '#c9f0a4', '#ffcf33'], extra: [{ s: 'cone', on: 'head', at: [0, .62, -.1], size: [.2, .6, .2], rot: [-20, 0, 0], c: '#ffcf33' }, { s: 'cone', on: 'head', at: [.15, .56, -.2], size: [.18, .5, .18], rot: [-34, 0, -18], c: '#ff6a4d' }, { s: 'cone', on: 'head', at: [-.15, .56, -.2], size: [.18, .5, .18], rot: [-34, 0, 18], c: '#ff6a4d' }, { s: 'box', on: 'body', at: [0, .98, .93], size: [.62, .3, .12], rot: [0, 0, 0], c: '#2b2b33' }] }, { size: 4 }),
  claw: normalize({ name: 'Clawde', plan: 'biped', colors: ['#c4512f', '#ffe6cf', '#3a1c14'], extra: [{ s: 'cone', on: 'head', at: [.3, .55, 0], size: [.34, .46, .2], rot: [0, 0, -10], c: '#c4512f' }, { s: 'cone', on: 'head', at: [-.3, .55, 0], size: [.34, .46, .2], rot: [0, 0, 10], c: '#c4512f' }, { s: 'box', on: 'body', at: [.18, 1.8, .45], size: [.32, .24, .12], rot: [0, 0, 20], c: '#1f7d74' }, { s: 'box', on: 'body', at: [-.18, 1.8, .45], size: [.32, .24, .12], rot: [0, 0, -20], c: '#1f7d74' }, ...[-1, 1].flatMap(s => [-.12, 0, .12].map(d => ({ s: 'cone', on: 'body', at: [s * .82 + d, .78, .28], size: [.09, .34, .09], rot: [115, 0, 0], c: '#fffaf0' })))] }, { size: 4 }),
}
function toPick() {
  clearDebris(); setScreen('Кем будет твоя ИИ?', ['chatGPD всё знает. Иногда даже правильно.', 'Clawde сначала поблагодарит за вопрос.']); put(0, MASCOT.gpd, -2.6).yaw = .12; put(1, MASCOT.claw, 2.6).yaw = -.12; phase('pick')
  $('ais').replaceChildren(...Object.entries(AIS).map(([k, a]) => { const b = txt('button', '', k); b.id = 'ai-' + k; b.append(txt('b', a.name), txt('small', a.about), txt('small', 'Плюс: ' + a.plus), txt('small', 'Минус: ' + a.minus)); b.onclick = () => { S.ai = k; save(); beep(520, .2, 'triangle', .1, 900); toLab() }; return b })); layout()
}
const rivalNow = () => { const i = S.rung % RIVALS.length, r = RIVALS[i]; return { ...r, lvl: Math.min(4, r.lvl + Math.floor(S.rung / RIVALS.length) * 2) } }
const TIPS = ['злой кот', 'огненный дракон', 'робот с лазером', 'гигантская пицца', 'ледяной рыцарь', 'чайник ниндзя']
// ——— кнопки сбоку, альбом ———
function drawSide() {
  const mk = (id, s, fn, hot) => { const b = txt('button', s, hot ? 'hot' : ''); b.id = id; b.onclick = fn; return b }, done = S.day === dayKey(new Date())
  $('side').replaceChildren(mk('b-work', 'Взять заказ', toWork), mk('b-day', done ? 'Задание сделано' : 'Задание дня', () => done ? say(0, 'Новое задание будет завтра.', 3) : toLab(true), !done), mk('b-album', `Альбом: ${S.album.length}`, toAlbum))
}
const tsc = new THREE.Scene(), tcam = new THREE.PerspectiveCamera(30, 1, .1, 60); { const l = new THREE.DirectionalLight('#fff0d2', 2.7); l.position.set(-3, 6, 6); tsc.add(l, new THREE.HemisphereLight('#fff3dc', '#b5763c', .9)); tsc.environment = sc.environment; tsc.environmentIntensity = .38 }
function shootThumb(f) {
  try { const R = buildFighter(f), N = 220; R.root.rotation.y = .5; R.root.scale.setScalar(1); tsc.background = new THREE.Color(ELEMENTS[f.element]?.[1] || '#d9c696').lerp(new THREE.Color('#fff6e4'), .55); tsc.add(R.root); R.root.updateMatrixWorld(true); const box = new THREE.Box3().setFromObject(R.root), c = box.getCenter(new THREE.Vector3()), r = Math.max(1, box.getSize(new THREE.Vector3()).length() / 2); tcam.position.set(c.x, c.y + r * .5, c.z + r / Math.sin(15 * Math.PI / 180) * .82); tcam.lookAt(c)
    ren.setPixelRatio(1); ren.setSize(N, N, false); ren.render(tsc, tcam); const k = document.createElement('canvas'); k.width = k.height = N; k.getContext('2d').drawImage(ren.domElement, 0, 0); tsc.remove(R.root); return k.toDataURL('image/jpeg', .82) } catch { return '' } finally { st.size() }
}
function remember(win) { const o = S.album.find(a => a.prompt === mine.prompt); const e = { prompt: mine.prompt, name: mine.name, pic: mine.pic, n: (o?.n || 0) + 1, win: (o?.win || 0) + (win ? 1 : 0) }; S.album = [e, ...S.album.filter(a => a !== o)].slice(0, 20) }
function toAlbum() {
  const back = txt('button', 'Назад', 'plain'); back.id = 'back'; back.onclick = () => toLab(); const h = txt('div', '', 'row ah'); h.append(txt('h1', 'Альбом бойцов'), back); const g = txt('div', '', 'al')
  g.append(...S.album.map(a => { const b = txt('button', ''), i = new Image(); i.src = a.pic; i.alt = ''; b.append(i, txt('b', a.name), txt('small', `побед ${a.win} из ${a.n}`)); b.onclick = () => { S.draft = a.prompt; save(); toLab() }; return b })); $('album').replaceChildren(h, txt('p', S.album.length ? 'Нажми на бойца, чтобы собрать его заново на нынешней модели.' : 'Пока пусто.'), g); say(0); phase('album')
}

// ——— заказ: ИИ пишет код, баги лезут, тапок решает ———
const bugs = new Map(), clearBugs = () => { for (const m of bugs.values()) sc.remove(m); bugs.clear(); slipper.visible = false }
const CODE = ['сделать_красиво()', 'if (не работает) { перезапусти }', 'const баги = 0 // проверено', 'while (true) { кофе++ }', 'спасибо_за_вопрос()', 'return "у меня работает"', 'delete прошлая_версия', 'цена = цена * 2', 'не_трогать() // сломается', 'пароль = "пароль1"'], ERR = ['undefined', 'NaN', '404', 'null', 'ой', 'баг', '-1', 'фича']
function makeBug(gold) { const g = new THREE.Group(), c = gold ? '#ffcf33' : ['#7d5bb0', '#3f9b8e', '#d9573f', '#5a7fd1'][Math.floor(Math.random() * 4)]; g.add(part('ball', c, [0, .34, .05], [.86, .56, 1]), part('box', '#2d241d', [0, .56, .1], [.05, .16, .8]), part('ball', '#2d241d', [0, .3, -.52], [.56, .42, .46])); for (const s of [-1, 1]) { g.add(part('ball', '#fffdf4', [s * .16, .42, -.7], [.24, .26, .16]), part('ball', '#2d241d', [s * .15, .42, -.78], [.11, .13, .08]), part('cyl', '#2d241d', [s * .16, .62, -.62], [.05, .34, .05], [-30, 0, s * -20])); for (const z of [-.25, .05, .35]) { const l = part('cyl', '#2d241d', [s * .5, .16, z], [.09, .5, .09], [0, 0, s * 58]); l.userData.leg = z * 9 + s; g.add(l) } } g.scale.setScalar(1.15); return g }
const slipper = new THREE.Group(); slipper.add(part('box', '#e4492b', [0, 0, 0], [1.15, .2, 2.3]), part('box', '#fff1da', [0, .14, .1], [1, .1, 2.1]), part('box', '#2f8f86', [0, .42, -.4], [1.2, .5, .85])); slipper.visible = false; sc.add(slipper); let slT = 0, wLines = 0
function toWork() {
  const port = cam.aspect < 1; F = null; daily = null; clearBugs(); clearDebris(); drop(1); W = createWork(Date.now() | 0, S.up, { span: port ? 5.2 : 11 }); G.work = W; wLines = 0; put(0, MASCOT[S.ai], 0).root.position.z = -3.1; actors[0].yaw = 0; const o = ORDERS[W.order]; setScreen(o[0], ['> начинаю']); phase('work'); $('wt').textContent = 'Заказ: ' + o[0]; quiz(null); say(0, 'Пишу код. Баги бей тапком.', 3); $('money').textContent = S.coins + ' токенов'
}
function quiz(q) {
  $('work').classList.toggle('ask', !!q); if (!q) return $('wq').replaceChildren(txt('span', matchMedia('(pointer:coarse)').matches ? 'Бей жуков, пока они не добежали до ИИ.' : 'Бей жуков мышкой или клавишей, на которой они сидят.'))
  $('wq').replaceChildren(txt('b', q[0]), ...[0, 1].map(i => { const b = txt('button', q[1 + i][0], 'plain'); b.onclick = () => { const a = answer(W, i); if (!a) return; say(0, a.text, 3); beep(a.gain > 0 ? 660 : 200, .2, 'triangle', .1, a.gain > 0 ? 990 : 90); floatText((a.gain > 0 ? '+' : '') + a.gain, 0, 3, -2.6, a.gain > 0 ? 'big' : ''); quiz(null) }; return b }))
}
function hitAt(x, z, reach) {
  if (!W || W.over) return; slT = .3; slipper.position.set(x, 1, z); slipper.rotation.y = Math.random() * .8 - .4; const b = slap(W, x, z, reach); for (const d of [-.5, .5]) st.pressAt(x, z + d, .3); noise(.1, .16, 500); if (!b) return
  slipper.position.x = b.x; slipper.position.z = b.z; sc.remove(bugs.get(b.id)); bugs.delete(b.id); st.burst(b.x, .4, b.z, b.gold ? '#ffcf33' : '#9ad13c', 16, 5); shake = Math.min(.25, shake + .1); beep(240 + W.combo * 25, .1, 'square', .05, 90); floatText(b.gold ? '+12' : W.combo > 2 && W.combo % 3 === 0 ? `подряд: ${W.combo}` : ERR[b.id % ERR.length], b.x, 1, b.z, b.gold ? 'big' : 'word', .7)
}
const ray = new THREE.Raycaster(), floor = new THREE.Plane(new THREE.Vector3(0, 1, 0), -.3)
$('c').addEventListener('pointerdown', e => { if (!W) return; ray.setFromCamera({ x: e.clientX / innerWidth * 2 - 1, y: 1 - e.clientY / innerHeight * 2 }, cam); if (ray.ray.intersectPlane(floor, V)) hitAt(V.x, V.z, e.pointerType === 'mouse' ? 1 : 1.35) })
addEventListener('keydown', e => { if (!W || e.repeat || e.ctrlKey || e.metaKey) return; const c = e.code.replace(/^(Key|Digit)/, ''), ch = { Comma: ',', Period: '.', Slash: '/', Semicolon: ';', Quote: "'", BracketLeft: '[', BracketRight: ']', Minus: '-', Equal: '=' }[c] || c, k = st.keys.find(k => k.ch === ch); if (k) hitAt(k.x, k.z, 1.1) })
function tickWork(dt) {
  if (G.phase === 'work') for (const e of stepWork(W, dt)) {
    if (e.t === 'bug') { const m = makeBug(e.b.gold); bugs.set(e.b.id, m); sc.add(m) }
    if (e.t === 'eat') { sc.remove(bugs.get(e.b.id)); bugs.delete(e.b.id); if (!e.b.gold) { floatText('баг в коде', e.b.x, 1, e.b.z, 'word'); actors[0].s.hT = .3; beep(160, .2, 'sawtooth', .05, 60); scrLines.push('ОШИБКА в строке ' + (wLines + 7)); scrDirty = true } }
    if (e.t === 'ask') { quiz(e.q); beep(780, .15, 'triangle', .1, 1000) } if (e.t === 'askoff') { quiz(null); say(0, 'Ладно, решил сам.', 2) } if (e.t === 'done') return workDone()
  }
  for (const b of W.bugs) { const m = bugs.get(b.id); if (!m) continue; m.position.set(b.x, Math.abs(Math.sin(T * 13 + b.w)) * .06, b.z); m.rotation.y = Math.cos(W.t * 3 + b.w) * -.45; for (const l of m.children) if (l.userData.leg !== undefined) l.rotation.x = Math.sin(T * 26 * b.sp + l.userData.leg * 2) * .5 }
  slT = Math.max(0, slT - dt); slipper.visible = slT > 0; slipper.position.y = slT > .24 ? .4 + (slT - .24) * 40 : .4 + Math.max(0, .1 - slT) * 26; slipper.rotation.x = slT > .24 ? -.5 : 0
  if (G.phase !== 'work') return; const n = Math.floor(W.t / 2); if (n > wLines) { wLines = n; scrLines.push(CODE[(n + W.order) % CODE.length]); scrDirty = true; actors[0].s.aT = .2 } $('wb').style.transform = `scaleX(${Math.max(0, 1 - W.t / WORK_TIME)})`; $('ws').textContent = `багов убито: ${W.hit}`
}
function workDone() {
  const p = pay(W), o = ORDERS[W.order]; S.coins += p.tokens; save(); quiz(null); say(0); const again = txt('button', 'Ещё заказ', 'plain'), b = txt('button', 'К бойцам', 'go'), r = txt('div', '', 'row'); b.id = 'next'; b.onclick = () => toLab(); again.onclick = toWork; r.append(b, again)
  $('res').replaceChildren(txt('h1', `Заказ сдан, оценка ${p.stars} из 5`), txt('p', `Заказчик: «${p.stars > 2 ? o[1] : 'Открыл. Закрыл. Оно моргает.'}»`), txt('p', `Токенов: +${p.tokens}, всего ${S.coins}. Багов убито ${W.hit}, в код пролезло ${W.eaten}.`), r); phase('res'); [523, 659, 784].slice(0, Math.max(1, p.stars - 2)).forEach((f, i) => setTimeout(() => beep(f, .2, 'triangle', .1, f), i * 110)); if (p.stars > 3) st.burst(0, 2, -2, '#ffd23c', 36, 7)
}
function toLab(asDaily) {
  daily = asDaily === true ? dailyOf(new Date()) : null; F = null; W = null; clearBugs(); clearDebris(); for (const s of shots.values()) sc.remove(s); shots.clear(); say(0); say(1); rival = daily ? { nick: 'Задание дня', ai: 'gpd', prompt: daily.foe, lvl: Math.floor(S.up.size / 2), patch: 'щит' } : rivalNow(); drop(1); put(0, MASCOT[S.ai], 0).yaw = .05
  const hidden = words(rival.prompt); $('foe').replaceChildren(txt('b', `Соперник ${S.rung + 1}: ${rival.nick}`), txt('span', `его ИИ — ${AIS[rival.ai].name}, ` + (S.seen === S.rung ? `его промпт: «${rival.prompt}»` : `промпт из ${hidden.length} слов: «${hidden[0]} …»`)))
  if (daily) { const x = txt('button', 'Назад', 'plain'); x.type = 'button'; x.onclick = () => toLab(); $('foe').replaceChildren(txt('b', daily.text), txt('span', `против тебя: ${daily.foe}`), x) }
  drawSide()
  $('p').value = S.draft; $('p').placeholder = 'Например: ' + TIPS[S.fights % TIPS.length]; phase('lab'); labText(); drawUps(); say(0, S.fights ? ['Ещё промпт?', 'Я стал умнее. Проверь.', 'Напиши, кого создать.'][S.fights % 3] : S.ai === 'gpd' ? 'Напиши любого бойца. Я всё умею.' : 'Отличный выбор. Кого создаём?', 5)
}
function labText() {
  const n = words($('p').value).length, m = maxWords(S.ai, S.up), over = n - m, bad = daily && n && !daily.ok($('p').value) ? daily.hint : ''; $('cnt').textContent = over > 0 ? `Контекст переполнен, убери слов: ${over}` : bad || `Слов в контексте: ${n} из ${m}`; $('cnt').className = over > 0 || bad ? 'over' : ''; $('make').disabled = !n || over > 0 || !!bad
  $('mode').textContent = !sampleTried ? '' : sample ? 'Поймёт любой промпт, собирает Claude' : 'Работает словарь: знает около 40 существ и предметов'
  setScreen($('p').value.trim() || (innerWidth < innerHeight ? '' : 'Кого создать?'), n ? [`слов: ${n} из ${m}`] : ['> жду промпт'])
}
function drawUps() {
  $('ups').replaceChildren(...Object.entries(UPGRADES).map(([k, u]) => { const l = S.up[k], c = u.cost[l + 1], b = txt('button', ''); b.id = 'up-' + k; const v = i => k === 'context' ? u.val[i] + (S.ai === 'claw' ? 2 : 0) : u.val[i]; b.append(txt('b', u.name), txt('i', u.what, 'what'), txt('span', c ? `${v(l)} → ${v(l + 1)}`.replaceAll('.', ',') : String(v(l)).replace('.', ',')), txt('em', c ? c + ' токенов' : 'максимум')); b.className = c && S.coins >= c ? 'can' : ''; b.disabled = !c || S.coins < c
    b.onclick = () => { S.coins -= c; S.up[k]++; save(); beep(420, .25, 'triangle', .12, 1300); st.burst(0, 2, 0, '#ffd23c', 26, 6); say(0, { context: 'Помню больше слов.', size: 'Теперь вещей на бойце больше.', training: 'Обещаю меньше выдумывать.', gpu: 'Думаю прямо во время боя.' }[k], 3); $('money').textContent = S.coins + ' токенов'; labText(); drawUps() }; return b })); layout()
}
$('p').addEventListener('input', () => { S.draft = $('p').value; save(); beep(900 + Math.random() * 300, .03, 'square', .015); if (st.keys.length) st.keys[Math.floor(Math.random() * st.keys.length)].to = .22; labText() }); $('p').addEventListener('keydown', e => { if (e.key === 'Enter' && !e.shiftKey) { e.preventDefault(); $('form').requestSubmit() } })
$('snd').onclick = () => { S.mute = !S.mute; save(); $('snd').textContent = S.mute ? 'Без звука' : 'Звук' }; $('snd').textContent = S.mute ? 'Без звука' : 'Звук'
$('form').onsubmit = async e => {
  e.preventDefault(); if ($('make').disabled || G.phase !== 'lab') return; const prompt = $('p').value.trim(); document.activeElement?.blur(); say(0); drop(0); st.burst(0, 1.5, 0, '#fffaf0', 20, 5); phase('gen'); show('skip', !!sample); $('gtext').textContent = AIS[S.ai].name + ' собирает бойца…'; layout()
  let raw = null, note = ''; const seed = (Date.now() ^ S.fights * 7919) | 0
  if (sample) { ctl = new AbortController(); $('skip').onclick = () => ctl.abort(); const wait = ['читаю промпт', 'думаю, как это выглядит', 'спорю сам с собой', 'подбираю детали', 'крашу', 'почти готово']; let k = 0; setScreen(prompt, ['> ' + wait[0]]); const iv = setInterval(() => { k++; if (G.phase === 'gen' && k < wait.length) { scrLines.push('> ' + wait[k]); scrDirty = true } }, 3500)
    try { raw = await sample.json(ask({ prompt, rival: rival.prompt, ai: S.ai, up: S.up }), { signal: ctl.signal, effort: 'low', onText: ({ text }) => { setScreen(prompt, text.replace(/\s+/g, ' ').match(/.{1,66}/g) || []) } }) } catch (err) { G.err = err?.code; note = { not_granted: 'Без разрешения на Claude боец собран из словаря.', rate_limited: 'Лимит Claude на сейчас закончился, боец собран из словаря.', refused: 'Этот промпт Claude собирать не стал, боец собран из словаря.', cancelled: 'Собрано из словаря.' }[err?.code] || 'Claude не ответил, боец собран из словаря.'; if (['not_granted', 'sampling_disabled', 'not_declared'].includes(err?.code)) sample = null } finally { clearInterval(iv) } }
  if (!raw) { const w = fromWords(prompt); raw = w; note ||= w.guess ? 'Этого слова нет в словаре, поэтому вышло что-то своё.' : ''; for (let i = 0; i < 3; i++) { setScreen(prompt, ['> читаю промпт', '> собираю детали', '> готово'].slice(0, i + 1)); await new Promise(r => setTimeout(r, 420)) } }
  if (G.phase !== 'gen') return
  mine = hallucinate(normalize(raw, { size: S.up.size, name: prompt }), S.ai, S.up, rng(seed)); mine.note = note; mine.prompt = prompt; S.lastRaw = raw; const l = rival.lvl; foeSpec = hallucinate(normalize(fromWords(rival.prompt), { size: Math.min(4, l) }), rival.ai, { context: 4, size: l, training: Math.min(4, l + 1), gpu: 0 }, rng(S.rung * 31 + 5)); if (S.rung < 2) foeSpec.tune -= .22 - S.rung * .1; toFight(seed)
}
function toFight(seed) {
  for (const f of [mine, foeSpec]) f.name = f.name[0].toUpperCase() + f.name.slice(1); S.pic = null; const pic = shootThumb(mine); if (daily) foeSpec.edge = -3; else if (S.rung < 2) foeSpec.edge = S.rung - 3; G.mine = mine; F = createFight(mine, foeSpec, { seed, aiA: S.ai, aiB: rival.ai, patches: UPGRADES.gpu.val[S.up.gpu] }); mine.pic = pic; botPatch = false; slow = 1; simT = -3.4; put(0, mine, -4.6); put(1, foeSpec, 4.6); setScreen(`${mine.name} против: ${foeSpec.name}`, [`> ${mine.prompt}`, `> ${rival.prompt}   (${rival.nick})`, ...mine.glitches.map(g => 'галлюцинация: ' + g)])
  $('top').replaceChildren(...[[mine, 'ты: ' + mine.prompt], [foeSpec, rival.nick + ': ' + rival.prompt]].map(([f, s]) => { const d = txt('div', '', 'f'), b = txt('div', '', 'bar'); b.append(document.createElement('i'), document.createElement('u')); d.append(txt('b', f.name), b, txt('small', s)); return d })); phase('fight'); chips(); $('pp').value = ''; bars()
}
const bars = () => [...$('top').children].forEach((d, i) => { const w = F.who[i]; d.querySelector('i').style.transform = `scaleX(${w.hp / w.hpMax})`; d.querySelector('u').style.transform = `scaleX(${Math.min(1, w.shield / 60)})` })
function chips() { const n = F.who[0].patches; $('pp').placeholder = n ? 'Допиши промпт прямо в бою' : 'Видеокарты заняты'; $('pp').disabled = !n; $('pform').lastElementChild.disabled = !n; $('pform').lastElementChild.textContent = n ? `Дописать (${n})` : 'Дописать'; $('chips').replaceChildren(...(n ? ['+ щит', '+ лечение', '+ быстрее', '+ больше', '+ ракета'] : []).map(c => { const b = txt('button', c, 'plain'); b.type = 'button'; b.onclick = () => doPatch(c.slice(2)); return b })); layout() }
const doPatch = t => { if (!F || F.over || simT < 0) return; const r = patch(F, 0, t); if (r) { $('pp').value = ''; $('pp').blur(); chips() } }; $('pform').onsubmit = e => { e.preventDefault(); doPatch($('pp').value) }
function result() {
  const win = F.over.win === 0, lvl = rival.lvl, today = dayKey(new Date()), was = daily; let gain = win ? 60 + lvl * 25 : 30 + lvl * 8; if (was && win) { const y = new Date(); y.setDate(y.getDate() - 1); S.streak = S.day === dayKey(y) ? S.streak + 1 : 1; S.day = today; gain = 150 + Math.min(6, S.streak - 1) * 25 } S.coins += gain; S.fights++; if (!was) { S.seen = win ? -1 : S.rung; if (win) S.rung++ } if (win) S.draft = ''; remember(win); save(); const b = txt('button', win ? (was ? 'К соперникам' : 'Следующий соперник') : 'Переписать промпт', 'go'); b.id = 'next'; b.onclick = () => toLab(!!was && !win)
  const kids = [txt('h1', win ? `Победа: ${mine.name}` : `В этот раз сильнее ${foeSpec.name}`), txt('p', `Токенов: +${gain}, всего ${S.coins}.` + (was && win ? ` Дней подряд: ${S.streak}.` : ''))]; if (!win && !was) kids.push(txt('p', `Его промпт: «${rival.prompt}». Теперь можно написать ответ.`)); if (mine.why) kids.push(txt('p', 'Почему так: ' + mine.why)); if (mine.glitches.length) kids.push(txt('p', 'Галлюцинации: ' + mine.glitches.join(', ') + '. Их убирает «Обучение».')); if (mine.note) kids.push(txt('p', mine.note)); const r = txt('div', '', 'row'); r.append(b); kids.push(r); $('res').replaceChildren(...kids); phase('res'); if (win) for (let i = 0; i < 5; i++) st.burst((Math.random() - .5) * 8, 3 + Math.random() * 3, 0, ['#ffd23c', '#ef5b3a', '#2f8f86', '#fffaf0'][i % 4], 24, 6); win ? [523, 659, 784].forEach((f, i) => setTimeout(() => beep(f, .25, 'triangle', .12, f), i * 120)) : beep(300, .6, 'triangle', .1, 90)
}

// ——— события боя в картинку ———
const EC = el => ELEMENTS[el]?.[1] || '#fff'
function onEvent(e) {
  const w = F.who[e.who], R = actors[e.who], O = actors[1 - e.who], o = F.who[1 - e.who]; if (!R) return
  if (e.t === 'wind') { R.s.wT = .5; R.s.wL = .5; floatText(e.atk.name, w.x, R.height + .5, w.z, 'word', 1) }
  if (e.t === 'act') { R.s.aT = .32; const c = EC(e.atk.el || w.el), dir = Math.sign(o.x - w.x) || 1; if (e.atk.kind === 'melee') { beep(260, .1, 'square', .04, 120) } if (e.atk.kind === 'slam') { R.vy = 7.5; R.drop = true; R.s.y = .01; R.slam = c }
    if (e.atk.kind === 'beam') { const m = new THREE.Mesh(new THREE.CylinderGeometry(.26, .2, 1, 18, 1), new THREE.MeshStandardMaterial({ color: c, emissive: c, emissiveIntensity: 2.2, transparent: true })); sc.add(m); beams.push({ m, a: e.who, t: .42 }); beep(700, .35, 'sawtooth', .05, 160) } if (e.atk.kind === 'shot') beep(620, .14, 'square', .05, 240); if (e.atk.kind === 'heal') { st.burst(w.x, 1.4, w.z, '#6fe08a', 18, 3, .2, 2); floatText('лечение', w.x, R.height + .3, w.z, 'word'); beep(500, .3, 'triangle', .1, 900) } if (e.atk.kind === 'shield') { floatText('щит', w.x, R.height + .3, w.z, 'word'); beep(300, .3, 'triangle', .1, 600) } }
  if (e.t === 'hit') { R.s.hT = .3; R.s.fT = .13; st.burst(e.x, 1.3, e.z, EC(e.el), e.d > 18 ? 22 : 12, 5); floatText(e.d ? String(e.d) : 'щит держит', e.x, R.height + .1, e.z, !e.d ? 'word' : e.crit || e.m > 1 ? 'big' : ''); if (e.crit && e.d) { floatText('в точку', e.x, R.height + 1, e.z, 'word'); shake += .15 } else if (e.m > 1 && Math.random() < .5) floatText('стихия сильнее', e.x, R.height + 1, e.z, 'word'); shake = Math.min(.5, shake + e.d * .012); noise(.14, .12, 700); beep(150, .12, 'square', .05, 60); st.pressAt(e.x, e.z, .3) }
  if (e.t === 'break') { st.burst(w.x, 1.4, w.z, '#9ed8ff', 26, 6); noise(.25, .1, 4000) }
  if (e.t === 'patch') { floatText(e.label, w.x, R.height + .8, w.z, 'word', 1.7); st.burst(w.x, 1.5, w.z, EC(e.el), 26, 5); beep(440, .3, 'triangle', .12, 1200); scrLines.push('> + ' + e.text); scrDirty = true; if (e.hat) { const h = new THREE.Group(); h.add(part('cyl', '#2b2b33', [0, 0, 0], [1.2, .1, 1.2]), part('cyl', '#2b2b33', [0, .4, 0], [.75, .8, .75]), part('cyl', '#e4492b', [0, .16, 0], [.78, .16, .78])); h.position.y = R.height / R.f.scale - .1; R.rig.add(h) } }
  if (e.t === 'ko') { slow = .22; shake = .7; st.burst(w.x, 1.4, w.z, '#fff3c0', 44, 9, .3); shatter(e.who); o.shield = 0; noise(.6, .25, 500); setTimeout(() => { slow = 1 }, 900); setTimeout(() => { if (G.phase === 'fight') result() }, 2300) }
}
const camP = new THREE.Vector3(0, 8, 17), camL = new THREE.Vector3(0, 1.5, 0), wantP = new THREE.Vector3(), wantL = new THREE.Vector3()
function camera(dt) {
  const asp = cam.aspect, port = asp < 1; let half = 4.2, x = 0, y = 2.1, tilt = .3
  if (F && (G.phase === 'fight' || G.phase === 'res')) { const A = F.who[0], B = F.who[1]; if (F.over) { x = F.who[F.over.win].x; half = 3.6 } else { x = (A.x + B.x) / 2; half = Math.max(3.4, Math.abs(A.x - B.x) / 2 + 2.3) } y = 1.6; tilt = port ? .42 : .3 } else if (W) { half = port ? 4 : 7.4; y = -.4; tilt = port ? 1 : .86 } else if (G.phase === 'gen') { half = 8; y = 4.4; tilt = .16 } else if (G.phase === 'lab') { half = port ? 3.4 : 6; y = 2.9; tilt = .1 } else { half = port ? 4.7 : 5.6; y = 2.2; tilt = .1 }
  const tan = Math.tan(cam.fov * Math.PI / 360), free = 1 - dock * (G.phase === 'fight' ? .75 : 1), d = Math.max(half / (tan * asp), (G.phase === 'gen' ? 4.6 : 3.1) / (tan * free)); wantL.set(x, y - tan * d * dock * .98 * (G.phase === 'fight' ? .6 : 1), 0); wantP.set(x + Math.sin(performance.now() / 5200) * .5, wantL.y + d * Math.sin(tilt) , d * Math.cos(tilt)); wantL.y += 0
  const k = G.snap ? 1 : 1 - Math.exp(-dt * 3.2); camP.lerp(wantP, k); camL.lerp(wantL, k); shake *= Math.exp(-dt * 7); cam.position.copy(camP).add(V.set((Math.random() - .5) * shake, (Math.random() - .5) * shake, 0)); if (cam.position.y < .8) cam.position.y = .8; cam.lookAt(camL)
}
let last = performance.now(), T = 0
function frame(now) {
  requestAnimationFrame(frame); let dt = Math.min(.05, (now - last) / 1000); last = now; tick(dt)
  if (G.noRender) return; ren.render(sc, cam)
}
function tick(real) {
  const dt = real * slow; T += dt; phaseT += real
  if (W) tickWork(dt)
  if (F && G.phase === 'fight') { simT += dt; if (simT > -2.2 && !F.said) { F.said = 1; say(0, mine.line || 'Сейчас будет больно.', 2.2); say(1, foeSpec.line || ['Мой промпт длиннее.', 'Я обучался на этом.', 'Кто это сгенерировал?'][S.rung % 3], 2.2) } if (simT > 0 && !F.over) { let left = dt; while (left > 0) { const s = Math.min(left, 1 / 60); left -= s; for (const e of step(F, s)) onEvent(e); if (F.over) break } const b = F.who[1]; if (!botPatch && b.hp < b.hpMax * .45 && b.hp > 0) { botPatch = true; patch(F, 1, rival.patch) } } for (const e of F.ev.splice(0)) onEvent(e); bars() }
  for (const i of [0, 1]) { const R = actors[i]; if (!R) continue; const s = R.s, w = F?.who[i], lerp = (a, b, k) => a + (b - a) * Math.min(1, dt * k)
    if (R.drop) { R.vy = (R.vy || 0) - 30 * dt; s.y += R.vy * dt; if (s.y <= 0) { s.y = 0; const hard = R.vy < -5; R.drop = false; R.vy = 0; s.squash = 1; if (hard) { const p = R.root.position; shake += .25; noise(.2, .18, 350); beep(110, .18, 'square', .06, 45); for (let a = 0; a < 8; a++) st.pressAt(p.x + Math.cos(a) * 1.1, p.z + Math.sin(a) * 1.1, .34); st.burst(p.x, .2, p.z, R.slam || '#fffaf0', 18, 6, .2, .4) } R.slam = null } } s.squash = lerp(s.squash, 0, 7)
    const tm = (k, L) => { s[k] = Math.max(0, (s[k] || 0) - dt); return s[k] / L }; s.wind = lerp(s.wind, tm('wT', .5) > 0 ? 1 : 0, 14); s.act = lerp(s.act, tm('aT', .32) > 0 ? 1 : 0, 22); s.hurt = lerp(s.hurt, tm('hT', .3) > 0 ? 1 : 0, 18); s.flash = tm('fT', .13) > 0 ? .8 : 0
    if (w && (G.phase === 'fight' || G.phase === 'res')) { const p = R.root.position, ox = p.x, oz = p.z; p.x = lerp(p.x, w.x, 16); p.z = lerp(p.z, w.z, 16); const sp = Math.hypot(p.x - ox, p.z - oz) / (dt || 1); s.walk = lerp(s.walk, F.over ? 0 : Math.min(1, sp / 1.6), 10); if (sp > .4) st.pressAt(p.x + Math.sin(T * 11) * .3, p.z + .4, .13); const o = F.who[1 - i]; let yaw = F.over ? .1 : Math.atan2(o.x - w.x, o.z - w.z); yaw += F.over ? 0 : (yaw > 0 ? -.32 : .32); R.yaw = R.yaw + (yaw - R.yaw) * Math.min(1, dt * 7); s.win = lerp(s.win, F.over ? 1 : 0, 5); if (F.over && !R.drop && T % .8 < dt) { R.vy = 6; R.drop = true; s.y = .01 } R.grow = lerp(R.grow, w.grow, 5); R.root.scale.set(R.f.scale * R.grow * (R.f.wide || 1), R.f.scale * R.grow, R.f.scale * R.grow * (R.f.wide || 1)); R.shield.material.opacity = lerp(R.shield.material.opacity, w.shield > 0 ? .34 : 0, 10) }
    R.shield.visible = R.shield.material.opacity > .02; R.root.rotation.y = R.yaw; animate(R, T + i * 1.7, dt, s) }
  if (F) { const seen = new Set(); for (const s of F.shots) { seen.add(s.id); let m = shots.get(s.id); if (!m) { if (s.mini) { const r = buildFighter({ ...F.who[s.from].f, extra: F.who[s.from].f.extra.slice(0, 8) }); m = r.root; m.scale.setScalar(.32); m.userData.R = r } else m = part('ball', EC(s.el), [0, 0, 0], [.62, .62, .62], [0, 0, 0], true); shots.set(s.id, m); sc.add(m) } m.position.set(s.x, s.mini ? Math.abs(Math.sin(T * 14 + s.id)) * .3 : 1.35 + Math.sin(s.life * 5) * .1, s.z); if (s.mini) m.rotation.y = Math.atan2(s.vx, s.vz); else if (Math.random() < .6) st.burst(s.x, 1.35, s.z, EC(s.el), 1, 1, .2) } for (const [id, m] of shots) if (!seen.has(id)) { sc.remove(m); shots.delete(id) } }
  beams = beams.filter(b => { b.t -= dt; const A = actors[b.a], B = actors[1 - b.a]; if (b.t <= 0 || !A) { sc.remove(b.m); return false } const a = F.who[b.a], o = F.who[1 - b.a], ay = Math.min(2.1, A.height * .65), dx = o.x - a.x, dz = o.z - a.z, L = Math.hypot(dx, dz) || 1, x0 = a.x + dx / L * .8, z0 = a.z + dz / L * .8, len = Math.max(.3, L - .9); b.m.position.set(x0 + dx / L * len / 2, ay - .15, z0 + dz / L * len / 2); b.m.rotation.set(0, -Math.atan2(dz, dx), Math.PI / 2, 'YXZ'); const th = Math.sin(b.t / .42 * Math.PI) * (1 + Math.sin(T * 70) * .2); b.m.scale.set(th, len, th); if (Math.random() < .7) st.burst(o.x, ay, o.z, b.m.material.color, 2, 4, .2); return true })
  for (const d of debris) { d.t += dt; if (d.t > 5) continue; d.v.y -= 15 * dt; d.m.position.addScaledVector(d.v, dt); d.m.rotation.x += d.w.x * dt; d.m.rotation.y += d.w.y * dt; const fl = Math.abs(d.m.position.x) < 8 && Math.abs(d.m.position.z) < 3.2 ? .18 : -.95; if (d.m.position.y < fl) { d.m.position.y = fl; d.v.y *= -.38; d.v.x *= .72; d.v.z *= .72; d.w.multiplyScalar(.6) } }
  st.tickParts(dt); st.tickKeys(real); camera(real); cam.updateMatrixWorld()
  for (let i = floats.length - 1; i >= 0; i--) { const f = floats[i]; f.t += real; if (f.t > f.life) { f.e.remove(); floats.splice(i, 1); continue } const k = f.t / f.life; place(f.e, f.x + f.vx * k, f.y + k * 1.3, f.z, f.lane); f.e.style.opacity = k > .7 ? (1 - k) / .3 : 1 }
  says.forEach((s, i) => { if (!s) return; s.t -= real; const R = actors[i]; if (s.t < 0 || !R) { s.e.remove(); says[i] = null; return } place(s.e, R.root.position.x, R.height + .5 + R.s.y, R.root.position.z) })
  if (scrDirty || Math.floor(T * 2) !== Math.floor((T - dt) * 2)) { scrDirty = false; drawScreen(T) }
}
for (const m of Object.values(MASCOT)) m.calm = true
Object.assign(G, { build: buildFighter, st, normalize, fromWords, put, actors });G.toLab = toLab; G.toWork = toWork; G.hitAt = hitAt; G.tick = tick; G.fight = () => F; G.say = say
try { await Promise.race([document.fonts.load('900 40px Rubik', 'Аб'), new Promise(r => setTimeout(r, 2500))]) } catch {}
S.ai && AIS[S.ai] ? toLab() : toPick(); G.ready = true; requestAnimationFrame(frame)
