// Приведение текста из файлов колледжа к одному виду.

const LATIN: Record<string, string> = { a: 'а', c: 'с', e: 'е', o: 'о', p: 'р', x: 'х', y: 'у', A: 'А', B: 'В', C: 'С', E: 'Е', H: 'Н', K: 'К', M: 'М', O: 'О', P: 'Р', T: 'Т', X: 'Х', Y: 'У' }

/** В файлах встречаются латинские буквы внутри русских слов («Рyдик»): заменяем на русские. */
export function fixLatin(s: string): string {
  return /[а-яё]/i.test(s) ? s.replace(/[aceopxyABCEHKMOPTX]/g, (ch) => LATIN[ch]) : s
}
/** Пробелы схлопываются; перенос слова из ячейки Excel («Общество- ведение») склеивается обратно. */
export const squash = (s: string): string => fixLatin(s.replace(/\s+/g, ' ').replace(/([а-яёa-z])- (?=[а-яё])/g, '$1').trim())

/** Название группы для сравнения: «лх02-26/1» и «ЛХ02-26/1 » — одно и то же. */
export const groupKey = (s: string): string => s.replace(/\s+/g, '').toUpperCase().replace(/[ACEOPXYBHKMT]/g, (ch) => LATIN[ch] ?? ch)

/** Замена для группы G относится к группе T, если это она сама или её подгруппа («ЛХ02-26» → «ЛХ02-26/1»). */
export const groupMatches = (subGroup: string, group: string): boolean => {
  const a = groupKey(subGroup)
  const b = groupKey(group)
  return a === b || b.startsWith(a + '/')
}

/** «---», «-», пусто — значит «ничего». */
export const isNone = (s: string): boolean => /^[-–—\s/]*$/.test(s)
