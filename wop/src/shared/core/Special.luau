--!strict
-- Редкий приём: четвёртый, раз за раунд. Здесь — как он называется, а когда бьёт — Clash.
local Rng = require("./Rng")
local Specials = require("../data/Specials")

export type Special = { name: string, en: string, kind: string, el: string }
local Special = {}

-- из слов промпта: из всего, что в них нашлось, одно. Одинаковые слова всегда дают один приём
function Special.of(f: any): Special
	local pool: { { string } } = {}
	for _, x in { (Specials.char :: any)[f.char or ""], (Specials.el :: any)[f.element], (Specials.mat :: any)[f.mat or ""] } :: { any } do
		table.insert(pool, x)
	end
	for _, x in Specials.tag :: { any } do
		if f.tags[x[1]] then
			table.insert(pool, { x[2], x[3], x[4] })
			break
		end
	end
	local x = if #pool > 0 then pool[Rng.hash(`{f.id or ""} {f.char or ""} {f.element} {f.mat or ""}`) % #pool + 1] else Specials.none
	return { name = x[1], en = x[2], kind = x[3], el = f.element }
end

return Special
