// Приведение текста из файлов колледжа к одному виду.

const LATIN: Record<string, string> = { a: 'а', c: 'с', e: 'е', o: 'о', p: 'р', x: 'х', y: 'у', A: 'А', B: 'В', C: 'С', E: 'Е', H: 'Н', K: 'К', M: 'М', O: 'О', P: 'Р', T: 'Т', X: 'Х', Y: 'У' }

/** В файлах встречаются латинские буквы внутри русских слов («Рyдик»): заменяем на русские. */
export function fixLatin(s: string): string {
  return /[а-яё]/i.test(s) ? s.replace(/[aceopxyABCEHKMOPTX]/g, (ch) => LATIN[ch]) : s
}
/** Пробелы схлопываются; перенос слова из ячейки Excel («Общество- ведение») склеивается обратно. */
export const squash = (s: string): string => fixLatin(s.replace(/\s+/g, ' ').replace(/([а-яёa-z])- (?=[а-яё])/g, '$1').trim())

/** Название группы для сравнения: «лх02-26/1» и «ЛХ02-26/1 » — одно и то же. */
export const groupKey = (s: string): string => s.replace(/\s+/g, '').replace(/[–—−‑]/g, '-').toUpperCase().replace(/[ACEOPXYBHKMT]/g, (ch) => LATIN[ch] ?? ch)

/** Название группы в том виде, в каком его пишет колледж: «рс 02–24» → «РС02-24», «ДП03-26С» → «ДП03-26с». */
export const groupName = (s: string): string => {
  const m = /^([А-ЯЁ]+)(.*)$/.exec(groupKey(s))
  return m && /\d/.test(m[2]) ? m[1] + m[2].toLowerCase() : squash(s)
}
/** Название без знаков и с нулём вместо буквы О: «РСО2-24», «РС0224», «РС-02-24,» — одна и та же группа. */
const looseKey = (s: string): string => groupKey(s).replace(/[^А-ЯЁ0-9/]/g, '').replace(/О(?=\d)/g, '0')
/** Какая группа расписания имелась в виду. null — такой нет. Подгруппы («ЛХ02-26» для «ЛХ02-26/1») тоже подходят. */
export function findGroup(name: string, groups: string[]): string | null {
  if (groups.some((g) => groupMatches(name, g))) return name
  const k = looseKey(name)
  if (!k) return null
  const same = groups.filter((g) => looseKey(g) === k)
  if (same.length === 1) return same[0]
  const parent = groups.find((g) => looseKey(g.split('/')[0]) === k)
  return parent ? parent.split('/')[0] : null
}
/** Сколько ошибок отделяет одно название от другого: замена, пропуск, лишний знак или две соседние цифры местами. */
function typos(a: string, b: string): number {
  const d = Array.from({ length: a.length + 1 }, (_, i) => [i, ...Array<number>(b.length).fill(0)])
  for (let j = 1; j <= b.length; j++) d[0][j] = j
  for (let i = 1; i <= a.length; i++) {
    for (let j = 1; j <= b.length; j++) {
      d[i][j] = Math.min(d[i - 1][j] + 1, d[i][j - 1] + 1, d[i - 1][j - 1] + (a[i - 1] === b[j - 1] ? 0 : 1))
      if (i > 1 && j > 1 && a[i - 1] === b[j - 2] && a[i - 2] === b[j - 1]) d[i][j] = Math.min(d[i][j], d[i - 2][j - 2] + 1)
    }
  }
  return d[a.length][b.length]
}
/** Может ли непонятая строка файла («РС02-42 · 2 · …») касаться этой группы. Если неясно, чья она, — касается всех. */
export function mayConcern(line: string, group: string, groups: string[]): boolean {
  const names = line.split(' · ')[0].split(/[,;]|\sи\s/).map((x) => x.trim()).filter(Boolean)
  return names.some((n) => {
    const known = findGroup(n, groups)
    if (known) return groupMatches(known, group)
    const near = groups.filter((g) => typos(looseKey(n), looseKey(g)) <= 2)
    return !near.length || near.includes(group)
  })
}

/** Замена для группы G относится к группе T, если это она сама или её подгруппа («ЛХ02-26» → «ЛХ02-26/1»). */
export const groupMatches = (subGroup: string, group: string): boolean => {
  if (subGroup === '*') return true // объявление для всех групп
  const a = groupKey(subGroup)
  const b = groupKey(group)
  return a === b || b.startsWith(a + '/')
}

/** «---», «-», пусто — значит «ничего». */
export const isNone = (s: string): boolean => /^[-–—−‑\s/]*$/.test(s)

/** «---/КС» → «КС»: прочерки среди частей, разделённых косой чертой, убираются. */
export const dropNoneParts = (s: string): string => (s.includes('/') && s.split('/').some(isNone) ? s.split('/').filter((p) => !isNone(p)).join('/') : s)

/** «---/КС» в колонке предмета — занятие у одной подгруппы: вторая половина записи пуста. */
export const oneSubgroup = (s: string): string => {
  const parts = s.split('/')
  const own = parts.filter((p) => !isNone(p))
  return parts.length === 2 && own.length === 1 ? `${own[0].trim()} (одна подгруппа)` : dropNoneParts(s)
}

const plural = (n: number, one: string, few: string, many: string): string => {
  const a = n % 10
  const b = n % 100
  return a === 1 && b !== 11 ? one : a >= 2 && a <= 4 && (b < 12 || b > 14) ? few : many
}
export const pairsWord = (n: number): string => `${n} ${plural(n, 'пара', 'пары', 'пар')}`

/** «ПРЕДДИПЛОМНАЯ ПРАКТИКА» → «Преддипломная практика», «СЕССИЯ с 14 декабря» → «Сессия с 14 декабря». */
export const calm = (s: string): string => {
  const t = s.replace(/[А-ЯЁ]{5,}/g, (w) => w.toLowerCase())
  return t === s ? s : t.charAt(0).toUpperCase() + t.slice(1)
}

/** НАДПИСЬ ЗАГЛАВНЫМИ из файла → обычное предложение. Короткие сокращения («ФК», «ОТ») не трогаются. */
export const sentence = (s: string): string => (s.length > 8 && s === s.toUpperCase() && /[А-ЯЁ]{4}/.test(s) ? s.charAt(0) + s.slice(1).toLowerCase() : s)
