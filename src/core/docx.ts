// Чтение файла Word (.docx): абзацы и таблицы как простой текст.

import { unzipSync, strFromU8 } from 'fflate'
import { parseXml, type XmlNode } from './xml'

export interface DocxText {
  /** абзацы вне таблиц */
  paragraphs: string[]
  /** таблицы: строки, в каждой — тексты ячеек */
  tables: string[][][]
}

function textOf(node: XmlNode): string {
  let s = ''
  for (const c of node.children) {
    if (c.name === 'w:t') s += c.text
    else if (c.name === 'w:tab') s += ' '
    else if (c.name === 'w:br' || c.name === 'w:cr') s += '\n'
    else if (c.name === 'w:p') s += (s && !s.endsWith('\n') ? '\n' : '') + textOf(c)
    else s += textOf(c)
  }
  return s
}
const clean = (s: string): string => s.replace(/[ \t ]+/g, ' ').replace(/ ?\n ?/g, '\n').trim()

export function readDocx(bytes: Uint8Array): DocxText {
  const files = unzipSync(bytes, { filter: (f) => f.name === 'word/document.xml' })
  const xml = files['word/document.xml']
  if (!xml) throw new Error('в файле нет word/document.xml — это не документ Word')
  const doc = parseXml(strFromU8(xml))
  const body = doc.children[0]?.children.find((c) => c.name === 'w:body')
  if (!body) throw new Error('в документе нет текста')
  const out: DocxText = { paragraphs: [], tables: [] }
  const walk = (node: XmlNode): void => {
    for (const c of node.children) {
      if (c.name === 'w:p') {
        const t = clean(textOf(c))
        if (t) out.paragraphs.push(t)
      } else if (c.name === 'w:tbl') {
        const rows: string[][] = []
        for (const tr of c.children) {
          if (tr.name !== 'w:tr') continue
          rows.push(tr.children.filter((x) => x.name === 'w:tc').map((tc) => clean(textOf(tc)).replace(/\n/g, ' ')))
        }
        out.tables.push(rows)
      } else if (c.name === 'w:sdt' || c.name === 'w:sdtContent') walk(c)
    }
  }
  walk(body)
  return out
}
