// Кладёт на рендер поле промпта и кнопку в том же виде, что в игре. node overlay.mjs кадр.png выход.png режим текст [текст2]
// режим: bar — поле и кнопка снизу; vs — два поля сверху и VS; line — крупная строка сверху
import { createRequire } from 'module'; import fs from 'fs'
const { chromium } = createRequire('/')('playwright')
const [img, out, mode, a, b = ''] = process.argv.slice(2), F = process.env.FONTS
const u = (p, t) => `data:${t};base64,` + fs.readFileSync(p).toString('base64')
const field = (t, s = '') => `<div class=f style="${s}">${t}<i></i></div>`
const body = {
  bar: `<div class=bar>${field(a)}<div class=b>Bring to life</div></div>`,
  vs: `<div class=l>${field(a)}</div><div class=r>${field(b)}</div><div class=vs>VS</div>`,
  line: `<div class=top>${a}</div>`,
}[mode]
const html = `<style>
@font-face{font-family:M;src:url(${u(F + '/Montserrat-Black.ttf', 'font/ttf')})}
@font-face{font-family:R;src:url(${u(F + '/BuilderMono-Bold.otf', 'font/otf')})}
*{box-sizing:border-box}body{margin:0;width:1920px;height:1080px;background:url(${u(img, 'image/png')}) 0 0/100% 100%;position:relative;overflow:hidden}
.f{background:#f2efe8;color:#15181a;font:92px R;padding:0 44px;height:168px;line-height:160px;border-radius:26px;border-bottom:12px solid #b9b4a8;white-space:nowrap}
.f i{display:inline-block;width:8px;height:96px;background:#15181a;margin-left:10px;vertical-align:-16px}
.b{background:#f0864a;color:#15181a;font:76px M;height:168px;line-height:156px;border-radius:26px;border-bottom:12px solid #a9552a;padding:0 52px;white-space:nowrap}
.bar{position:absolute;left:44px;right:44px;bottom:40px;display:flex;gap:24px;background:#101314;padding:24px;border-radius:40px}.bar .f{flex:1}
.l,.r{position:absolute;top:44px;background:#101314;padding:18px;border-radius:38px}.l{left:44px}.r{right:44px}.l .f,.r .f{font-size:84px}
.vs{position:absolute;left:50%;top:430px;transform:translate(-50%,-50%);font:230px M;color:#fff;-webkit-text-stroke:28px #101314;paint-order:stroke fill;letter-spacing:-12px}
.top{position:absolute;left:0;right:0;top:50px;text-align:center;font:170px M;color:#fff;-webkit-text-stroke:30px #101314;paint-order:stroke fill;letter-spacing:-4px}
</style>${body}`
const br = await chromium.launch(), p = await br.newPage({ viewport: { width: 1920, height: 1080 } })
await p.setContent(html); await p.evaluate(() => document.fonts.ready); await p.screenshot({ path: out }); await br.close()
