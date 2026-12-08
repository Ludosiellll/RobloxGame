// Чтение файла Excel (.xlsx): значения ячеек первого листа, объединения и цвет заливки.

import { unzipSync, strFromU8 } from 'fflate'
import { child, findAll, parseXml, type XmlNode } from './xml'

export interface Cell {
  v: string
  /** цвет заливки: 'FF0066FF', 'theme:1', 'indexed:9' или null */
  fill: string | null
}
export interface Merge { r1: number; c1: number; r2: number; c2: number }
export interface Sheet {
  cells: Map<string, Cell>
  merges: Merge[]
  rows: number
  cols: number
}

export const key = (r: number, c: number): string => `${r},${c}`
export function colIndex(letters: string): number {
  let n = 0
  for (const ch of letters) n = n * 26 + (ch.charCodeAt(0) - 64)
  return n
}
function parseRef(ref: string): { r: number; c: number } {
  const m = /^([A-Z]+)(\d+)$/.exec(ref)
  if (!m) throw new Error(`непонятный адрес ячейки: ${ref}`)
  return { r: Number(m[2]), c: colIndex(m[1]) }
}
const runsText = (si: XmlNode): string => {
  let s = ''
  for (const c of si.children) {
    if (c.name === 't') s += c.text
    else if (c.name === 'r') s += child(c, 't')?.text ?? ''
  }
  return s
}

export function readXlsx(bytes: Uint8Array): Sheet {
  const files = unzipSync(bytes, { filter: (f) => /^xl\/(workbook\.xml|_rels\/workbook\.xml\.rels|sharedStrings\.xml|styles\.xml|worksheets\/[^/]+\.xml)$/.test(f.name) })
  const get = (name: string): XmlNode | null => (files[name] ? parseXml(strFromU8(files[name])) : null)
  // первый лист книги
  let sheetPath = 'xl/worksheets/sheet1.xml'
  const wb = get('xl/workbook.xml')
  const rels = get('xl/_rels/workbook.xml.rels')
  const first = wb ? findAll(wb, 'sheet')[0] : undefined
  if (first && rels) {
    const rel = findAll(rels, 'Relationship').find((r) => r.attrs.Id === first.attrs['r:id'])
    if (rel) sheetPath = 'xl/' + rel.attrs.Target.replace(/^\/?(xl\/)?/, '')
  }
  const sheet = get(sheetPath)
  if (!sheet) throw new Error('в файле нет листа с расписанием')
  const strings = (() => {
    const ss = get('xl/sharedStrings.xml')
    return ss ? findAll(ss, 'si').map(runsText) : []
  })()
  // заливки: стиль ячейки → номер заливки → цвет
  const fillOf: (string | null)[] = (() => {
    const st = get('xl/styles.xml')
    if (!st) return []
    const fills = findAll(child(st.children[0], 'fills') ?? st, 'fill').map((f) => {
      const pf = child(f, 'patternFill')
      if (!pf || !pf.attrs.patternType || pf.attrs.patternType === 'none') return null
      const fg = child(pf, 'fgColor')
      if (!fg) return null
      return fg.attrs.rgb ?? (fg.attrs.theme !== undefined ? `theme:${fg.attrs.theme}` : fg.attrs.indexed !== undefined ? `indexed:${fg.attrs.indexed}` : null)
    })
    const xfs = child(st.children[0], 'cellXfs')
    return (xfs?.children ?? []).filter((x) => x.name === 'xf').map((x) => fills[Number(x.attrs.fillId ?? 0)] ?? null)
  })()
  const out: Sheet = { cells: new Map(), merges: [], rows: 0, cols: 0 }
  for (const c of findAll(sheet, 'c')) {
    const { r, c: col } = parseRef(c.attrs.r)
    const t = c.attrs.t
    const raw = child(c, 'v')?.text ?? ''
    const v = t === 's' ? (strings[Number(raw)] ?? '') : t === 'inlineStr' ? runsText(child(c, 'is') ?? c) : raw
    const fill = c.attrs.s !== undefined ? (fillOf[Number(c.attrs.s)] ?? null) : null
    if (v === '' && fill === null) continue
    out.cells.set(key(r, col), { v, fill })
    if (r > out.rows) out.rows = r
    if (col > out.cols) out.cols = col
  }
  for (const m of findAll(sheet, 'mergeCell')) {
    const [a, b] = m.attrs.ref.split(':')
    const p = parseRef(a)
    const q = parseRef(b ?? a)
    out.merges.push({ r1: p.r, c1: p.c, r2: q.r, c2: q.c })
  }
  return out
}
