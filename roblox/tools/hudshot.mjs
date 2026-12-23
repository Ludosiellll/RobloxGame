// Снимает в PNG страницы, которые сделал hudshot.luau: node roblox/tools/hudshot.mjs <папка> [сцена]
import { readdirSync } from 'node:fs'
import { join, resolve } from 'node:path'
import { createRequire } from 'node:module'
const { chromium } = createRequire(import.meta.url)('playwright')
const [dir, only = ''] = process.argv.slice(2)
const browser = await chromium.launch()
for (const file of readdirSync(dir).filter((f) => f.endsWith('.html') && f.startsWith(only))) {
  const [, width, height] = file.match(/-(\d+)x(\d+)\.html$/).map(Number)
  const page = await browser.newPage({ viewport: { width, height }, deviceScaleFactor: width < 900 ? 2 : 1 })
  await page.goto('file://' + resolve(join(dir, file)))
  await page.evaluate(() => document.fonts.ready)
  await page.screenshot({ path: join(dir, file.replace('.html', '.png')) })
  await page.close()
}
await browser.close()
