// Рисует атлас значков: node tools/icons.mjs <куда png>. Имена и места пишет в src/client/Icons.luau (числа картинок сохраняет).
import { readFileSync, writeFileSync, existsSync } from 'node:fs'
import { createRequire } from 'node:module'
const { chromium } = createRequire(import.meta.url)('playwright')
const W = 'fill="none" stroke="#fff" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"'
const T = 'fill="none" stroke="#fff" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"'
const cut = (id, shape, hole) => `<mask id="${id}"><rect width="24" height="24" fill="#fff"/>${hole.replaceAll('#fff', '#000')}</mask><g mask="url(#${id})">${shape}</g>`
const f = (d) => `<path fill="#fff" d="${d}"/>`
const icons = {
  // токен: круглая фишка с курсором печати
  token: cut('a1', '<circle cx="12" cy="12" r="10" fill="#fff"/>', `<circle cx="12" cy="12" r="7.6" ${T.replace('2.2', '1.3')}/><path ${T} d="M9.6 8.2h4.8M12 8.2v7.6M9.6 15.8h4.8"/>`),
  compute: cut('a2', `<rect x="5" y="5" width="14" height="14" rx="2.4" fill="#fff"/><path ${T} d="M8.5 1.8v3M12 1.8v3M15.5 1.8v3M8.5 19.2v3M12 19.2v3M15.5 19.2v3M1.8 8.5h3M1.8 12h3M1.8 15.5h3M19.2 8.5h3M19.2 12h3M19.2 15.5h3"/>`, '<rect x="9" y="9" width="6" height="6" rx="1" fill="#fff"/>'),
  power: f('M13.8 1.6 4.4 13.4h6L9.2 22.4l10.4-12.6h-6.4z'),
  heat: `<path ${W} d="M14.6 13.6V5a3.1 3.1 0 0 0-6.2 0v8.6a5 5 0 1 0 6.2 0z"/><circle cx="11.5" cy="17.4" r="2.5" fill="#fff"/><path ${T} d="M11.5 9v8M18.4 5h2.6M18.4 9h2.6"/>`,
  cool: `<path ${T} d="M12 2v20M3.4 7l17.2 10M20.6 7 3.4 17M9.4 3.4 12 6l2.6-2.6M9.4 20.6 12 18l2.6 2.6M3 10.6l3.4-1L5.6 6M21 13.4l-3.4 1 .8 3.6M21 10.6l-3.4-1 .8-3.6M3 13.4l3.4 1-.8 3.6"/>`,
  pen: f('M3 21l1.3-5.6L15.9 3.8a2.3 2.3 0 0 1 3.2 0l1.1 1.1a2.3 2.3 0 0 1 0 3.2L8.6 19.7z') ,
  fight: `<path ${W} d="M3.6 3.6l12 12M20.4 3.6l-12 12"/><path ${W} d="M18.6 13.4l-5 5M5.4 13.4l5 5M17.4 17.4l3 3M6.6 17.4l-3 3"/>`,
  menu: ['3.4 3.4', '13.4 3.4', '3.4 13.4', '13.4 13.4'].map((p) => `<rect x="${p.split(' ')[0]}" y="${p.split(' ')[1]}" width="7.2" height="7.2" rx="1.8" fill="#fff"/>`).join(''),
  album: cut('a3', '<rect x="6.5" y="2" width="13.5" height="17" rx="2" fill="#fff" transform="rotate(7 13 10)"/>', `<path ${T} d="M10.4 8.4h.01M15.6 9h.01M10.6 13c1.6 1.6 3.4 1.7 5 .5"/>`) + `<path ${T} d="M4.6 6.8 3 17.6a2 2 0 0 0 1.7 2.3l9 1.4"/>`,
  shop: cut('a4', f('M4.4 8h15.2l1 11.6a2.2 2.2 0 0 1-2.2 2.4H5.6a2.2 2.2 0 0 1-2.2-2.4z'), `<path ${T} d="M8.6 12.2a3.4 3.4 0 0 0 6.8 0"/>`) + `<path ${T} d="M8.4 8V6.2a3.6 3.6 0 0 1 7.2 0V8"/>`,
  ladder: `<path ${W} d="M3 21h4.6v-4.4h4.6v-4.4h4.6V7.8H21"/><path fill="#fff" d="M4 11.4V2.2l7 2.6-5 2.2v4.4z"/>`,
  cup: f('M6.6 2.6h10.8v6.8a5.4 5.4 0 0 1-10.8 0zM10.6 14h2.8v3.6h3.4V21H7.2v-3.4h3.4z') + `<path ${T} d="M6.4 5H3v1.6a3.6 3.6 0 0 0 3.6 3.6M17.6 5H21v1.6a3.6 3.6 0 0 1-3.6 3.6"/>`,
  gift: f('M3 7.4h8v4H3zM13 7.4h8v4h-8zM4.2 13h6.8v8.4H6a1.8 1.8 0 0 1-1.8-1.8zM13 13h6.8v6.6a1.8 1.8 0 0 1-1.8 1.8h-5z') + `<path ${T} d="M12 7C10.4 2.6 6.4 2 6 4.4 5.7 6.4 9 7 12 7zM12 7c1.6-4.4 5.6-5 6-2.6.3 2-3 2.6-6 2.6z"/>`,
  gear: cut('a5', f('M10.2 1.8h3.6l.6 2.9 1.8.8 2.5-1.6 2.5 2.5-1.6 2.5.8 1.8 2.9.6v3.6l-2.9.6-.8 1.8 1.6 2.5-2.5 2.5-2.5-1.6-1.8.8-.6 2.9h-3.6l-.6-2.9-1.8-.8-2.5 1.6-2.5-2.5 1.6-2.5-.8-1.8-2.9-.6v-3.6l2.9-.6.8-1.8L2.8 6.4l2.5-2.5 2.5 1.6 1.8-.8z'), '<circle cx="12" cy="13" r="3.5" fill="#fff"/>'),
  friend: '<circle cx="9.4" cy="7.4" r="4.4" fill="#fff"/>' + f('M1.6 21c0-5 3.2-7.8 7.8-7.8 2.4 0 4.4.8 5.8 2.2-1.6 1-2.6 2.8-2.4 5.6z') + `<path ${W} d="M19 13.6v7M15.5 17.1h7"/>`,
  code: cut('a6', f('M3.6 5h16.8A1.6 1.6 0 0 1 22 6.6v3a2.6 2.6 0 0 0 0 4.8v3a1.6 1.6 0 0 1-1.6 1.6H3.6A1.6 1.6 0 0 1 2 17.4v-3a2.6 2.6 0 0 0 0-4.8v-3A1.6 1.6 0 0 1 3.6 5z'), `<path ${T} d="M9 9h.01M9 12h.01M9 15h.01"/>`),
  lock: cut('a7', '<rect x="4" y="10" width="16" height="12" rx="2.4" fill="#fff"/>', `<path ${W} d="M12 14.6v2.6"/>`) + `<path ${W} d="M7.6 10V7a4.4 4.4 0 0 1 8.8 0v3"/>`,
  check: `<path ${W.replace('2.6', '3.4')} d="M4 12.8l5.4 5.4L20.4 6.4"/>`,
  close: `<path ${W.replace('2.6', '3.2')} d="M5 5l14 14M19 5 5 19"/>`,
  back: `<path ${W.replace('2.6', '3.2')} d="M20 12H5M11 5l-7 7 7 7"/>`,
  next: `<path ${W.replace('2.6', '3.2')} d="M4 12h15M13 5l7 7-7 7"/>`,
  moon: f('M20.6 14.6A9 9 0 0 1 9.4 3.4a9.2 9.2 0 1 0 11.2 11.2z'),
  broom: `<path ${W} d="M20.4 3.6 13 11"/>` + f('M11 8.8l4.2 4.2c-1.4 5-5 8-12.4 8.4l1.8-2.6-2.6.8c1.2-6 4-9.8 9-10.8z'),
  guard: cut('a8', f('M12 1.8l8.6 3v6.4c0 5.4-3.6 9-8.6 11-5-2-8.6-5.6-8.6-11V4.8z'), `<path ${W} d="M8 11.8l2.8 2.8L16 9.4"/>`),
  cage: `<path ${W} d="M4.4 21V11.4a7.6 7.6 0 0 1 15.2 0V21M2.6 21h18.8M4.4 14.6h15.2"/><path ${T.replace('2.2', '1.9')} d="M9.5 5v16M14.5 5v16"/><circle cx="12" cy="2.4" r="1.5" fill="#fff"/>`,
  clock: `<circle cx="12" cy="12" r="9" ${W}/><path ${W} d="M12 7v5.4l3.6 2"/>`,
  star: f('M12 1.8l3 6.6 7.2.8-5.4 4.8 1.6 7L12 17.4 5.6 21l1.6-7L1.8 9.2l7.2-.8z'),
  sound: f('M3 8.8h4L13 3.6v16.8L7 15.2H3z') + `<path ${T} d="M16.4 8.6a5 5 0 0 1 0 6.8M19.2 5.6a9 9 0 0 1 0 12.8"/>`,
  mute: f('M3 8.8h4L13 3.6v16.8L7 15.2H3z') + `<path ${W} d="M16.4 9.4l5.2 5.2M21.6 9.4l-5.2 5.2"/>`,
  crate: cut('a9', f('M2.6 7.6 12 3l9.4 4.6v9.6L12 21.6l-9.4-4.4z'), `<path ${T.replace('2.2', '1.6')} d="M3 8l9 4.2L21 8M12 12.4v9M7.4 5.6l9.2 4.4v4"/>`),
  up: `<path ${W.replace('2.6', '3.4')} d="M12 20V5M5 11.4 12 4.4l7 7"/>`,
  floor: f('M2.6 15.4h18.8V21H2.6zM2.6 9.2h11.6v4.4H2.6z') + `<path ${W} d="M18.4 11.6V3M15 6.2 18.4 3l3.4 3.2"/>`,
  learn: cut('b1', f('M12 3 23 8.4 12 13.8 1 8.4zM5.4 12.4l6.6 3.2 6.6-3.2v4.4c-1.6 2-4 3-6.6 3s-5-1-6.6-3z'), '') + `<path ${T} d="M21.6 9.4v6.4"/>`,
  day: cut('b2', '<rect x="3" y="4.4" width="18" height="17" rx="2.4" fill="#fff"/>', `<path ${T} d="M4 9.4h16M8.4 15l2.6 2.6 4.6-4.6"/>`) + `<path ${W} d="M8 2.2v4M16 2.2v4"/>`,
  war: `<path ${W} d="M4.4 22V3"/>` + f('M5.4 3.4c4-2 6.6 2 14.6-.6l-2.6 5.4L20 13.6c-8 2.6-10.6-1.4-14.6.6z'),
  share: `<path ${W} d="M8.6 13.4l6.8 4M15.4 6.6l-6.8 4"/><circle cx="5.8" cy="12" r="3.4" fill="#fff"/><circle cx="18.2" cy="5" r="3.4" fill="#fff"/><circle cx="18.2" cy="19" r="3.4" fill="#fff"/>`,
  crown: f('M2.4 6.4l5 4L12 3l4.6 7.4 5-4L19.8 18H4.2zM4.4 19.4h15.2v2.4H4.4z'),
  boss: cut('b3', f('M3 11a9 9 0 0 1 18 0v4.4l-2.8 1.8V21a1 1 0 0 1-1 1H6.8a1 1 0 0 1-1-1v-3.8L3 15.4z'), '<circle cx="8.2" cy="12" r="2.3" fill="#fff"/><circle cx="15.8" cy="12" r="2.3" fill="#fff"/>' + `<path ${T.replace('2.2', '1.5')} d="M10 19v3M14 19v3"/>`),
  spark: f('M12 1.6l1.9 7 7-2.7-4.4 6.1 4.4 6.1-7-2.7-1.9 7-1.9-7-7 2.7L7.5 12 3.1 5.9l7 2.7z'),
  bag: cut('b4', f('M8.4 6.4h7.2C20 10 21.6 13.6 21.6 16.4c0 3.6-2.6 5.4-9.6 5.4s-9.6-1.8-9.6-5.4c0-2.8 1.6-6.4 6-10zM7.6 1.8h8.8l-1.8 3.4H9.4z'), `<path ${T} d="M10 11.4h4M12 11.4v6M10 17.4h4"/>`),
  dice: cut('b5', '<rect x="3" y="3" width="18" height="18" rx="4" fill="#fff"/>', '<circle cx="8" cy="8" r="1.9" fill="#fff"/><circle cx="16" cy="16" r="1.9" fill="#fff"/><circle cx="12" cy="12" r="1.9" fill="#fff"/>'),
  home: f('M12 2.4 22.4 11h-3v9.4a1 1 0 0 1-1 1h-4v-6.6H9.6v6.6h-4a1 1 0 0 1-1-1V11h-3z'),
  board: `<path ${W} d="M4.4 21V12M12 21V3M19.6 21v-6"/>`,
  shadow: cut('b6', f('M12 2.4c4.4 0 6.4 3.4 6.4 7.4 0 4.6 3 7.6 3 11.8l-3.4-1.6-3 1.8-3-1.8-3 1.8-3-1.8-3.4 1.6c0-4.2 3-7.2 3-11.8 0-4 2-7.4 6.4-7.4z'), '<circle cx="9.4" cy="9.6" r="1.6" fill="#fff"/><circle cx="14.6" cy="9.6" r="1.6" fill="#fff"/>'),
  leave: `<path ${W} d="M10 3.4H4.4v17.2H10M9.4 12H21M16 6.6l5.2 5.4-5.2 5.4"/>`,
  down: f('M12 21.4 2.6 10.6h5.6V2.6h7.6v8h5.6z'),
  key: `<circle cx="7.4" cy="12" r="4.4" ${W.replace('2.6', '3')}/><path ${W.replace('2.6', '3')} d="M12 12h9.4M17.6 12v4"/>`,
}
const cell = 128, cols = 8, names = Object.keys(icons)
const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024"><filter id="ink" x="-5%" y="-5%" width="110%" height="110%"><feTurbulence type="fractalNoise" baseFrequency=".03" numOctaves="2" seed="3"/><feDisplacementMap in="SourceGraphic" scale="9" xChannelSelector="R" yChannelSelector="G"/></filter><g filter="url(#ink)">${names.map((n, i) => `<svg x="${(i % cols) * cell + 8}" y="${Math.floor(i / cols) * cell + 8}" width="112" height="112" viewBox="0 0 24 24">${icons[n]}</svg>`).join('')}</g></svg>` // фильтр — дрожь руки: значок нарисован маркером
const out = process.argv[2]
const b = await chromium.launch(), p = await b.newPage({ viewport: { width: 1024, height: 1024 } })
await p.setContent(`<body style="margin:0;background:transparent">${svg}`)
await p.screenshot({ path: out, omitBackground: true })
if (process.argv[3]) { await p.setContent(`<body style="margin:0;background:#222">${svg}`); await p.screenshot({ path: process.argv[3] }) }
await b.close()
const file = new URL('../src/client/Icons.luau', import.meta.url), old = existsSync(file) ? readFileSync(file, 'utf8') : ''
const keep = (k) => old.match(new RegExp(`\\b${k} = "([^"]*)"`))?.[1] ?? ''
const art = 'double night gold album skins scenes starter pile1 pile2 pile3 hurry cloth retry boss rain gift plus'.split(' ') // порядок — как в tools/art.mjs
writeFileSync(file, `--!strict
-- Создаёт tools/icons.mjs. Номера картинок ставит загрузка: id — белые значки, artId — цветные картинки товаров.
return {
	id = "${keep('id')}", artId = "${keep('artId')}",
	cell = ${cell}, artCell = 204,
	at = { ${names.map((n, i) => `${n} = { ${i % cols}, ${Math.floor(i / cols)} }`).join(', ')} },
	art = { ${art.map((n, i) => `${n} = { ${i % 5}, ${Math.floor(i / 5)} }`).join(', ')} },
}
`)
console.log(names.length)
