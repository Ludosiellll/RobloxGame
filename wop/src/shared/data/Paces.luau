--!strict
-- Вид раунда: чем он не похож на обычный. Объявляется сразу. turn — после какой стычки приходит сбой (дописка — ещё через одну), last — сколько стычек,
-- late — с какой урон в полтора раза больше, stake — стычка с двойным уроном приказов. w — как часто выпадает из ста.
export type Pace = { key: string, w: number, ru: string, en: string, say: string, sayEn: string, turn: number?, last: number?, late: number?, stake: number? }
local list: { Pace } = {
	{ key = "early", w = 14, ru = "Ранний сбой", en = "Early glitch", say = "Сбой придёт сразу после первой стычки", sayEn = "The glitch comes right after the first clash", turn = 1 },
	{ key = "late", w = 14, ru = "Поздний сбой", en = "Late glitch", say = "Сбой придёт только после третьей стычки", sayEn = "The glitch waits until the third clash", turn = 3 },
	{ key = "short", w = 13, ru = "Короткий раунд", en = "Short round", say = "Всего пять стычек, с третьей урон в полтора раза больше", sayEn = "Only five clashes, damage ×1.5 from the third", last = 5, late = 3 },
	{ key = "double", w = 13, ru = "Двойная ставка", en = "Double stakes", say = "В третьей стычке приказы бьют вдвое сильнее", sayEn = "Orders hit twice as hard in the third clash", stake = 3 },
}
local by: { [string]: Pace } = {}
for _, p in list do
	by[p.key] = p
end
return { list = list, by = by }
