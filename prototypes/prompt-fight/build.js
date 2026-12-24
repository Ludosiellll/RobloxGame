// Собирает бойца из описания. Лицом боец смотрит в +Z, ступни на y=0, рост около 2,4.
import * as THREE from 'three'
import { RoundedBoxGeometry } from 'three/addons/geometries/RoundedBoxGeometry.js'
const G = {
  box: new RoundedBoxGeometry(1, 1, 1, 3, .09), ball: new THREE.SphereGeometry(.5, 28, 20), cone: new THREE.ConeGeometry(.5, 1, 24), ring: new THREE.TorusGeometry(.42, .1, 12, 32),
  cyl: new THREE.LatheGeometry([[0, -.5], [.44, -.5], [.485, -.485], [.5, -.45], [.5, .45], [.485, .485], [.44, .5], [0, .5]].map(p => new THREE.Vector2(...p)), 28),
}
export const mat = (c, o = {}) => new THREE.MeshStandardMaterial({ color: c, roughness: .48, metalness: 0, ...o })
export function part(s, c, at, size, rot = [0, 0, 0], glow) {
  const m = new THREE.Mesh(G[s] || G.box, mat(c, glow ? { emissive: c, emissiveIntensity: 1.5 } : {}))
  m.position.set(...at); m.scale.set(...size); m.rotation.set(...rot.map(v => v * Math.PI / 180)); m.castShadow = m.receiveShadow = true; return m
}
const grp = (p, x = 0, y = 0, z = 0) => { const g = new THREE.Group(); g.position.set(x, y, z); p.add(g); return g }
function eyes(head, f, y, z, gap, r = .2) {
  const n = f.eyes || 2, out = []
  for (let i = 0; i < n; i++) {
    const x = n === 3 ? (i - 1) * gap * 1.15 : (i ? 1 : -1) * gap, e = grp(head, x, y + (n === 3 && i === 1 ? .16 : 0), z)
    e.add(part('ball', '#ffffff', [0, 0, 0], [r * 2, r * 2.2, r * 1.3])); const p = grp(e, 0, 0, r * .42)
    if (f.derp) p.position.x = (i ? 1 : -1) * r * .4, p.position.y = (i ? 1 : -1) * r * .3
    p.add(part('ball', '#17181c', [0, -.02, 0], [r * 1.05, r * 1.25, r * .7]), part('ball', '#ffffff', [r * .2, r * .24, r * .3], [r * .36, r * .36, r * .2], [0, 0, 0], true))
    out.push(e)
  }
  const calm = f.calm ? -.45 : 1, bc = new THREE.Color(f.colors[0]).multiplyScalar(.38).getStyle(), brows = [-1, 1].map(s => { const b = part('box', bc, [s * gap, y + r * (f.calm ? 1.6 : 1.35), z + r * .4], [r * 2.3, r * .55, r * .7], [0, 0, s * 20 * calm]); head.add(b); return b })
  return { eyes: out, brows }
}
function mouth(head, y, z, w, calm) { const m = grp(head, 0, y, z); m.add(part('box', '#4a1420', [0, 0, 0], [w, w * .42, .1])); if (!calm) for (const s of [-1, 1]) m.add(part('cone', '#fffdf4', [s * w * .3, w * .1, .05], [w * .17, w * .26, .08], [180, 0, 0])); return m }

export function buildFighter(f) {
  const root = new THREE.Group(), rig = grp(root), [c0, c1, c2] = f.colors, R = { root, rig, legs: [], arms: [], wings: [], tail: [], f }
  const leg = (x, y, z, r, h, foot = 1) => { const g = grp(rig, x, y, z); g.add(part('cyl', c0, [0, -h / 2, 0], [r, h, r])); if (foot) g.add(part('box', c2, [0, -h + .09, .09], [r * 1.25, .18, r * 1.7])); R.legs.push(g); return g }
  const wing = (s, x, y, z, k = 1) => { const g = grp(R.body, s * x, y, z); for (let i = 0; i < 4; i++) g.add(part('box', i % 2 ? c1 : c0, [s * (.35 + i * .3) * k, .18 - i * .03, -.1 - i * .13], [.42 * k, .09, (1.15 - i * .17) * k], [0, s * (18 + i * 7), s * 10])); R.wings.push(g) }
  const P = f.plan, H = o => { R.head = grp(R.body, ...o.at); return R.head }
  let e
  if (P === 'beast') {
    R.body = grp(rig, 0, 1.05, 0); R.body.add(part('box', c0, [0, 0, 0], [1.1, 1, 1.75]), part('box', c1, [0, -.32, .05], [.9, .45, 1.5]))
    for (const z of [.55, -.55]) for (const x of [-.36, .36]) leg(x, .75, z, .32, .75)
    H({ at: [0, .62, .95] }).add(part('box', c0, [0, 0, 0], [1.15, .95, .9]), part('box', c1, [0, -.22, .46], [.62, .42, .4]), part('ball', c2, [0, -.06, .7], [.22, .16, .14])); e = eyes(R.head, f, .16, .46, .28); R.mouth = mouth(R.head, -.36, .64, .4, f.calm)
    let p = grp(R.body, 0, .3, -.85); for (let i = 0; i < 4; i++) { p.add(part('box', i === 3 ? c1 : c0, [0, .12, -.14], [.24, .24, .4], [35, 0, 0])); R.tail.push(p); p = grp(p, 0, .26, -.24) }
  } else if (P === 'dragon') {
    R.body = grp(rig, 0, 1.2, 0); R.body.add(part('ball', c0, [0, 0, 0], [1.35, 1.5, 1.6]), part('ball', c1, [0, -.08, .22], [1, 1.25, 1.35]))
    for (const x of [-.42, .42]) leg(x, .8, 0, .42, .8); for (const s of [-1, 1]) { const g = grp(R.body, s * .6, .15, .45); g.add(part('cyl', c0, [0, -.22, .1], [.2, .5, .2], [-35, 0, 0]), part('cone', c1, [0, -.46, .3], [.18, .22, .18], [120, 0, 0])); R.arms.push(g) }
    R.body.add(part('cyl', c0, [0, .75, .3], [.62, .8, .62], [22, 0, 0])); H({ at: [0, 1.3, .55] }).add(part('box', c0, [0, 0, 0], [.95, .8, .85]), part('box', c0, [0, -.12, .6], [.66, .42, .75]), part('ball', c2, [.16, .06, .97], [.1, .1, .08]), part('ball', c2, [-.16, .06, .97], [.1, .1, .08])); e = eyes(R.head, f, .18, .42, .27); R.mouth = mouth(R.head, -.34, .92, .46, f.calm)
    for (const s of [-1, 1]) wing(s, .55, .45, -.25, 1.25); let p = grp(R.body, 0, -.35, -.65); for (let i = 0; i < 5; i++) { p.add(part('box', c0, [0, 0, -.2], [.55 - i * .09, .5 - i * .08, .5]), part('cone', c1, [0, .34 - i * .04, -.2], [.2, .3, .24])); R.tail.push(p); p = grp(p, 0, .02, -.4) } p.add(part('cone', c1, [0, 0, 0], [.4, .5, .16], [-90, 0, 0]))
    for (let i = 0; i < 3; i++) R.body.add(part('cone', c1, [0, .72 - i * .3, -.62 - i * .1], [.24, .36, .3], [-35, 0, 0]))
  } else if (P === 'biped') {
    R.body = grp(rig, 0, .85, 0); R.body.add(part('box', c0, [0, .5, 0], [1.15, 1.1, .8]), part('box', c1, [0, .02, 0], [1.05, .28, .84]))
    for (const x of [-.32, .32]) leg(x, .85, 0, .38, .85); for (const s of [-1, 1]) { const g = grp(R.body, s * .74, .92, 0); g.add(part('ball', c1, [0, 0, 0], [.46, .46, .46]), part('cyl', c0, [s * .04, -.4, 0], [.3, .7, .3]), part('ball', c1, [s * .04, -.82, .04], [.44, .44, .44])); R.arms.push(g) }
    H({ at: [0, 1.5, .03] }).add(part('box', c2 === '#f0c9a0' ? c2 : c0, [0, 0, 0], [.95, .85, .85])); e = eyes(R.head, f, .06, .4, .23, .17); R.mouth = mouth(R.head, -.26, .42, .4, f.calm)
  } else if (P === 'bird') {
    R.body = grp(rig, 0, 1.05, 0); R.body.add(part('ball', c0, [0, 0, 0], [1.5, 1.45, 1.75]), part('ball', c1 === '#ff8a24' ? '#fff0b0' : c1, [0, -.14, .28], [1.1, 1.05, 1.3]), part('cone', c0, [0, .28, -.95], [.7, .8, .3], [-60, 0, 0]))
    for (const x of [-.3, .3]) leg(x, .5, .05, .13, .5).add(part('box', '#ff8a24', [0, -.45, .16], [.42, .1, .52]))
    H({ at: [0, .95, .5] }).add(part('ball', c0, [0, 0, 0], [1.05, 1, 1]), part('cone', '#ff8a24', [0, -.1, .66], [.62, .6, .36], [90, 0, 0])); e = eyes(R.head, f, .14, .38, .27); R.mouth = mouth(R.head, -.24, .58, .26, f.calm); for (const s of [-1, 1]) wing(s, .6, .15, -.05, f.fly ? 1.1 : .7)
  } else if (P === 'serpent') {
    R.body = grp(rig, 0, .42, 0); let p = grp(R.body, 0, 0, -1.5); const seg = 7; for (let i = 0; i < seg; i++) { const w = .42 + i * .09; p.add(part('ball', i % 2 ? c0 : new THREE.Color(c0).lerp(new THREE.Color(c1), .28).getStyle(), [0, 0, 0], [w, w, w * 1.25])); R.tail.push(p); p = grp(p, 0, i > 3 ? .42 : .03, i > 3 ? .16 : .42) }
    R.head = p; p.add(part('ball', c0, [0, .1, .1], [1.2, .95, 1.25]), part('ball', c1, [0, -.12, .16], [1.05, .62, 1.12]), part('box', '#ff4d6a', [0, -.12, .85], [.1, .05, .4])); e = eyes(R.head, f, .3, .46, .3, .19); R.mouth = mouth(R.head, -.08, .68, .5, f.calm)
  } else if (P === 'machine') {
    R.body = grp(rig, 0, .75, 0); R.body.add(part('box', c0, [0, .1, 0], [1.6, .75, 2.2]), part('box', c1, [0, .5, -.2], [1.2, .55, 1.2])); for (const x of [-.8, .8]) for (const z of [-.72, 0, .72]) { const w = grp(rig, x, .4, z); w.add(part('cyl', c2, [0, 0, 0], [.8, .34, .8], [0, 0, 90]), part('cyl', c1, [Math.sign(x) * .1, 0, 0], [.4, .3, .4], [0, 0, 90]), part('box', c1, [Math.sign(x) * .19, 0, 0], [.08, .56, .14])); (R.wheels ||= []).push(w) }
    H({ at: [0, .12, 1.08] }); e = eyes(R.head, f, .12, .06, .36, .22); R.mouth = mouth(R.head, -.2, .1, .6, f.calm)
  } else if (P === 'thing') {
    R.body = grp(rig, 0, .0, 0); for (const x of [-.34, .34]) leg(x, .62, 0, .22, .62); for (const s of [-1, 1]) { const g = grp(R.body, s * .95, 1.35, .1); g.add(part('cyl', c2, [s * .16, -.22, .05], [.13, .55, .13], [0, 0, s * 34]), part('ball', c1, [s * .34, -.5, .08], [.36, .36, .36])); R.arms.push(g) }
    R.shape = grp(R.body)
    if (!f.extra.some(x => x.on === 'body')) R.shape.add(part('box', c0, [0, 1.45, 0], [1.4, 1.6, 1.1]))
    R.head = grp(R.body, 0, 1.6, .5)
  } else {
    R.body = grp(rig, 0, 0, 0); R.body.add(part('ball', c0, [0, 1.02, 0], [2, 2.04, 1.9]), part('ball', c0, [0, .28, 0], [2.3, .6, 2.2]), part('ball', c1, [.42, 1.62, .5], [.3, .2, .12], [-30, 25, -20])); H({ at: [0, 1.15, .62] }); e = eyes(R.head, f, .16, .26, .33, .25); R.mouth = mouth(R.head, -.28, .36, .6, f.calm)
  }
  for (const x of f.extra) { const m = part(x.s, x.c, x.at, x.size, x.rot, x.glow); (x.on === 'head' && P !== 'thing' ? R.head : R.shape || (P === 'thing' ? R.body : bodyFrame(R))).add(m) }
  if (P === 'thing') {   // лицо ложится на переднюю поверхность предмета
    root.updateMatrixWorld(true); const ray = new THREE.Raycaster(new THREE.Vector3(0, 1.55, 6), new THREE.Vector3(0, 0, -1)), hit = ray.intersectObject(R.shape, true)[0]; R.head.position.set(0, 1.55, hit ? hit.point.z : .5); e = eyes(R.head, f, .14, .06, .27, .2); R.mouth = mouth(R.head, -.24, .07, .44, f.calm)
    const b = new THREE.Box3().setFromObject(R.shape); R.arms.forEach((g, i) => g.position.x = (i ? 1 : -1) * Math.min(1.25, Math.max(.45, b.max.x * .92)))
  }
  if (f.fly && !R.wings.length) for (const s of [-1, 1]) wing(s, .55, P === 'thing' ? 1.7 : P === 'blob' ? 1.4 : .5, -.35, .9)
  if (f.headless && R.head) { const keep = R.head; for (const c of [...keep.children]) c.visible = false; const k = P === 'thing' || P === 'blob' || P === 'machine' ? [0, .9, -.4] : [0, 0, 0], g = grp(keep, ...k); if (f.headless === 'cone') g.add(part('cone', '#ff6a1f', [0, .3, 0], [.95, 1.3, .95]), part('cyl', '#ffffff', [0, .3, 0], [.56, .2, .56]), part('box', '#ff6a1f', [0, -.36, 0], [1.15, .12, 1.15])); else g.add(part('box', '#cfd6d8', [0, 0, 0], [1.1, .75, .7]), part('box', '#c98a44', [-.2, .48, 0], [.5, .5, .12]), part('box', '#d79a52', [.25, .42, .1], [.5, .5, .12])); e = eyes(g, f, .02, .4, .22, .16) }
  if (f.flip && R.head) R.head.rotation.z = Math.PI; if (f.headScale && R.head) R.head.scale.setScalar(f.headScale)
  if (f.limp) R.legs.forEach((l, i) => l.scale.y = i % 2 ? .62 : 1.15)
  R.eyes = e?.eyes || []; R.brows = e?.brows || []
  root.scale.setScalar(f.scale); R.height = new THREE.Box3().setFromObject(root).max.y; R.mats = []; root.traverse(o => o.isMesh && R.mats.push(o.material)); return R
}
// дополнительные детали считаются от земли, а не от центра туловища
function bodyFrame(R) { if (!R.frame) { R.frame = new THREE.Group(); R.frame.position.y = -R.body.position.y; R.body.add(R.frame) } return R.frame }

export function animate(R, t, dt, s) {   // s: {walk, wind, act, hurt, dead, win, y}
  const w = s.walk * Math.sin(t * 11), f = R.f; R.legs.forEach((l, i) => l.rotation.x = w * .75 * ((R.legs.length > 2 ? (i === 0 || i === 3) : i) ? 1 : -1)); R.wheels?.forEach(l => l.rotation.x += dt * 7 * s.walk)
  const fly = f.fly ? 1 : 0, hop = f.plan === 'blob' || (f.plan === 'thing' && f.fly === false && 0) ? Math.abs(Math.sin(t * 6)) * .32 * s.walk : Math.abs(Math.sin(t * 11)) * .07 * s.walk
  R.rig.position.y = hop + fly * (.45 + Math.sin(t * 3) * .12) + s.y; const breathe = Math.sin(t * 3.2) * .018, sq = s.squash || 0
  R.rig.scale.set(1 - breathe + sq * .22, 1 + breathe - sq * .28, 1 - breathe + sq * .22)
  R.rig.rotation.x = s.wind * -.28 + s.act * .42 - s.hurt * .35; R.rig.rotation.z = Math.sin(t * 40) * .05 * s.hurt; R.rig.position.z = s.act * .75 - s.wind * .3 - s.hurt * .25
  R.wings.forEach((g, i) => g.rotation.z = (i ? 1 : -1) * (Math.sin(t * (fly ? 13 : 5)) * (fly ? .55 : .14) + .1 + s.wind * .5)); R.tail.forEach((g, i) => g.rotation.y = Math.sin(t * 4 - i * .7) * (f.plan === 'serpent' ? .3 : .22))
  R.arms.forEach((g, i) => { g.rotation.x = -w * .6 * (i ? 1 : -1) - s.wind * 1.9 * (i ? 1 : .4) - s.act * 1.3 - s.win * 2.7; g.rotation.z = (i ? 1 : -1) * (.12 + s.win * .3) }); if (R.head && !f.flip) R.head.rotation.x = s.wind * .3 - s.act * .3 + Math.sin(t * 2.1) * .04
  if (R.mouth) R.mouth.scale.y = .5 + s.wind * 1.2 + s.act * 1.5 + s.win; const bl = (t * .37 % 1) > .965 ? .1 : 1; R.eyes.forEach(e => e.scale.y = s.dead ? .12 : bl); for (const m of R.mats) if (!m.userData.e) { m.userData.e = m.emissive.clone(); m.userData.i = m.emissiveIntensity } else { const h = s.flash || 0; m.emissive.copy(m.userData.e).lerp(WHITE, h); m.emissiveIntensity = m.userData.i + (h ? .7 * h : 0) }
}
const WHITE = new THREE.Color('#ffffff')
