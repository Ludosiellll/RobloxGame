// Чтение файла Word (.docx): абзацы и таблицы как простой текст.

import { unzipSync, strFromU8 } from 'fflate'
import { child, parseXml, type XmlNode } from './xml'

export interface DocxText {
  /** абзацы вне таблиц */
  paragraphs: string[]
  /** таблицы: строки, в каждой — тексты ячеек */
  tables: string[][][]
  /** колонка сетки, с которой начинается каждая ячейка: по ней видно объединённые ячейки */
  grid?: number[][][]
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
/** Строки таблицы. Ячейка, объединённая по вертикали, повторяется в каждой строке, которую она занимает. */
function tableRows(tbl: XmlNode): { rows: string[][]; grid: number[][] } {
  const rows: string[][] = []
  const grid: number[][] = []
  let above = new Map<number, string>()
  for (const tr of tbl.children) {
    if (tr.name !== 'w:tr') continue
    const row: string[] = []
    const starts: number[] = []
    const here = new Map<number, string>()
    let col = 0
    for (const tc of tr.children) {
      if (tc.name !== 'w:tc') continue
      const pr = child(tc, 'w:tcPr')
      const span = Number(child(pr, 'w:gridSpan')?.attrs['w:val'] ?? 1) || 1
      const merge = child(pr, 'w:vMerge')
      const text = merge && merge.attrs['w:val'] !== 'restart' ? (above.get(col) ?? '') : clean(textOf(tc)).replace(/\n/g, ' ')
      row.push(text)
      starts.push(col)
      here.set(col, text)
      col += span
    }
    rows.push(row)
    grid.push(starts)
    above = here
  }
  return { rows, grid }
}
const clean = (s: string): string => s.replace(/[ \t ]+/g, ' ').replace(/ ?\n ?/g, '\n').trim()

export function readDocx(bytes: Uint8Array): DocxText {
  const files = unzipSync(bytes, { filter: (f) => f.name === 'word/document.xml' })
  const xml = files['word/document.xml']
  if (!xml) throw new Error('в файле нет word/document.xml — это не документ Word')
  const doc = parseXml(strFromU8(xml))
  const body = doc.children[0]?.children.find((c) => c.name === 'w:body')
  if (!body) throw new Error('в документе нет текста')
  const out = { paragraphs: [] as string[], tables: [] as string[][][], grid: [] as number[][][] }
  const walk = (node: XmlNode): void => {
    for (const c of node.children) {
      if (c.name === 'w:p') {
        const t = clean(textOf(c))
        if (t) out.paragraphs.push(t)
      } else if (c.name === 'w:tbl') {
        const t = tableRows(c)
        out.tables.push(t.rows)
        out.grid.push(t.grid)
      } else if (c.name === 'w:sdt' || c.name === 'w:sdtContent') walk(c)
    }
  }
  walk(body)
  return out
}
