--!strict
-- Поправка силы тел: пишет src/shared/data/Even.luau. Запускать после любой правки тел (Nouns), связей (Links), условий или чисел причин: lune run tools/even.luau
-- Прогон 296 тел по 400 боёв показал: шанс тела зависит от среднего перевеса над остальными, телосложения и звезды, а остаток — случайность. Поэтому поправка считается формулой.
-- Проверка: lune run tools/balance.luau body 800. Если крайние тела вышли за 45–55 %, подправить WEIGHT.
local fs = require("@lune/fs") :: any
local Sim = require("./Sim")

local WEIGHT = { adv = 1.99, build = 0.0033, guard = -0.008, dodge = -0.011 } -- на сколько каждое меняет шанс победы
local SLOPE = 1 -- сколько шанса даёт единица поправки

local rows = Sim.mean()
local sum = 0
local v: { [string]: number } = {}
for _, r in rows do
	local win = r.adv * WEIGHT.adv - (r.build - 100) * WEIGHT.build + (if r.star == "guard" then WEIGHT.guard elseif r.star == "dodge" then WEIGHT.dodge else 0)
	v[r.name] = -win / SLOPE
	sum += v[r.name]
end
table.sort(rows, function(a, b)
	return a.name < b.name
end)
local out = "--!strict\n-- Поправка силы тела в тысячных, чтобы любое тело выигрывало половину боёв. Пишет tools/even.luau, руками не править.\nreturn {\n"
for k, r in rows do
	local x = math.clamp(math.round((v[r.name] - sum / #rows) * 1000), -150, 150)
	out ..= (if k % 6 == 1 then "\t" else " ") .. `["{r.name:gsub(" ", "-")}"] = {x},` .. (if k % 6 == 0 or k == #rows then "\n" else "")
end
fs.writeFile("src/shared/data/Even.luau", out .. "} :: { [string]: number }\n")
print(`тел {#rows}`)
