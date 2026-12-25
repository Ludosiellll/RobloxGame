import { createRequire } from 'module'; import fs from 'fs'
const { chromium } = createRequire('/')('playwright'), F = process.env.FONTS
const u = (p, t) => `data:${t};base64,` + fs.readFileSync(p).toString('base64')
const [img, out, word, scale = '1', dy = '0'] = process.argv.slice(2)
const html = `<style>@font-face{font-family:R;src:url(${u(F + '/BuilderMono-Bold.otf', 'font/otf')})}
*{box-sizing:border-box}body{margin:0;width:512px;height:512px;overflow:hidden;position:relative;background:#101314}
img{position:absolute;left:0;top:0;width:512px;height:512px;transform-origin:50% 0;transform:translateY(${dy}px) scale(${scale})}
.p{position:absolute;left:14px;right:14px;bottom:10px;height:112px;background:#101314;padding:10px;border-radius:26px}
.f{height:92px;background:#f2efe8;border-radius:16px;border-bottom:8px solid #b9b4a8;color:#15181a;font:82px/78px R;text-align:center;white-space:nowrap;letter-spacing:-2px}
i{display:inline-block;width:8px;height:66px;background:#f0864a;margin-left:6px;vertical-align:-8px}</style>
<img src="${u(img, 'image/png')}"><div class=p><div class=f>${word}<i></i></div></div>`
const b = await chromium.launch(), p = await b.newPage({ viewport: { width: 512, height: 512 } })
await p.setContent(html); await p.evaluate(() => document.fonts.ready); await p.screenshot({ path: out }); await b.close()
