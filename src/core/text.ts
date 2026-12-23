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

/** «ПРЕДДИПЛОМНАЯ ПРАКТИКА» → «Преддипломная практика», «СЕССИЯ с 14 декабря» → «Сессия с 14 декабря». */
export const calm = (s: string): string => {
  const t = s.replace(/[А-ЯЁ]{5,}/g, (w) => w.toLowerCase())
  return t === s ? s : t.charAt(0).toUpperCase() + t.slice(1)
}

/** НАДПИСЬ ЗАГЛАВНЫМИ из файла → обычное предложение. Короткие сокращения («ФК», «ОТ») не трогаются. */
export const sentence = (s: string): string => (s.length > 8 && s === s.toUpperCase() && /[А-ЯЁ]{4}/.test(s) ? s.charAt(0) + s.slice(1).toLowerCase() : s)
