// Страница колледжа «Расписание и замены»: ссылка на файл расписания и список выложенных замен.

import { unescapeXml } from './xml'

export interface SiteSub { title: string; url: string; publishedAt: string | null }
export interface SitePage { timetableUrl: string | null; subs: SiteSub[] }

const strip = (s: string): string => unescapeXml(s.replace(/<[^>]+>/g, ' ')).replace(/\s+/g, ' ').trim()

export function parseSitePage(html: string, base: string): SitePage {
  const abs = (href: string): string => new URL(unescapeXml(href), base).toString()
  const xlsx = /href="([^"]+\.xlsx?)"/i.exec(html)
  const subs: SiteSub[] = []
  const seen = new Set<string>()
  // заголовок замены, за ним — ссылка на файл Word
  const re = /<h3[^>]*>([^<]*замен[^<]*)<\/h3>([\s\S]{0,3000}?)href="([^"]+\.docx?)"/gi
  let m: RegExpExecArray | null
  while ((m = re.exec(html))) {
    const url = abs(m[3])
    if (seen.has(url)) continue
    seen.add(url)
    // точное время публикации лежит во встроенных данных страницы рядом с адресом файла
    const path = m[3].replace(/[.*+?^${}()|[\]\\]/g, '\\$&')
    const at = new RegExp(`"${path}","(\\d{4}-\\d{2}-\\d{2}T[\\d:.]+Z)"`).exec(html)
    subs.push({ title: strip(m[1]), url, publishedAt: at ? at[1] : null })
  }
  return { timetableUrl: xlsx ? abs(xlsx[1]) : null, subs }
}
