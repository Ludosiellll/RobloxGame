// Нерабочие дни в Беларуси: воскресенья, государственные праздники (указ № 157), Радуница и переносы.

import { addDays, iso, weekday } from './dates'

const FIXED: Record<string, string> = {
  '01-01': 'Новый год',
  '01-02': 'Новый год',
  '01-07': 'Рождество (православное)',
  '03-08': 'День женщин',
  '05-01': 'Праздник труда',
  '05-09': 'День Победы',
  '07-03': 'День Независимости',
  '11-07': 'День Октябрьской революции',
  '12-25': 'Рождество (католическое)',
}
/** Дни, которые правительство сделало выходными переносом. */
const MOVED: Record<string, string> = { '2027-05-10': 'Рабочий день перенесён на субботу, 8 мая' }

/** Православная Пасха по григорианскому календарю (формула Меёса; верна для 1900–2099 годов). */
function easter(year: number): string {
  const d = (19 * (year % 19) + 15) % 30
  const e = (2 * (year % 4) + 4 * (year % 7) - d + 34) % 7
  const n = d + e + 114
  return addDays(iso(year, Math.floor(n / 31), (n % 31) + 1), 13)
}

/** Почему в этот день не учатся; пустая строка — обычный день. */
export function dayOff(date: string): string {
  const holiday = MOVED[date] ?? FIXED[date.slice(5)] ?? (date === addDays(easter(Number(date.slice(0, 4))), 9) ? 'Радуница' : '')
  return holiday || (weekday(date) === 0 ? 'Воскресенье' : '')
}
/** Ближайший учебный день, начиная с этой даты. */
export function nextStudyDay(date: string): string {
  let d = date
  for (let i = 0; i < 14 && dayOff(d); i++) d = addDays(d, 1)
  return d
}
