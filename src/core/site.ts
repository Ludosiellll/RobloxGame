// Страница колледжа «Расписание и замены»: ссылка на файл расписания и список выложенных замен.

import { unescapeXml } from './xml'

export interface SiteSub { title: string; url: string; publishedAt: string | null }
export interface SitePage {
  timetableUrl: string | null
  subs: SiteSub[]
  /** записи о заменах, у которых нет файла Word, который можно прочитать (pdf, старый .doc) */
  unreadable: SiteSub[]
}

const strip = (s: string): string => unescapeXml(s.replace(/<[^>]+>/g, ' ')).replace(/\s+/g, ' ').trim()

export function parseSitePage(html: string, base: string): SitePage {
  const abs = (href: string): string => new URL(unescapeXml(href), base).toString()
  const xlsx = /href="([^"]+\.xlsx)"/i.exec(html)
  const out: SitePage = { timetableUrl: xlsx ? abs(xlsx[1]) : null, subs: [], unreadable: [] }
  const seen = new Set<string>()
  // каждая запись — заголовок «Замены на …» и всё до следующего заголовка
  const heads = [...html.matchAll(/<h3[^>]*>([^<]*замен[^<]*)<\/h3>/gi)]
  heads.forEach((h, k) => {
    const from = (h.index ?? 0) + h[0].length
    const part = html.slice(from, Math.min(heads[k + 1]?.index ?? html.length, from + 4000))
    const title = strip(h[1])
    const docx = /href="([^"]+\.docx)"/i.exec(part)
    const other = /href="([^"]+\.(?:doc|pdf|rtf|odt))"/i.exec(part)
    const href = docx?.[1] ?? other?.[1]
    if (!href) return
    const url = abs(href)
    if (seen.has(url)) return
    seen.add(url)
    // точное время публикации лежит во встроенных данных страницы рядом с адресом файла
    const path = href.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')
    const at = new RegExp(`"${path}","(\\d{4}-\\d{2}-\\d{2}T[\\d:.]+Z)"`).exec(html)
    ;(docx ? out.subs : out.unreadable).push({ title, url, publishedAt: at ? at[1] : null })
  })
  return out
}
