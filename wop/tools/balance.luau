--!strict
-- Баланс боя в числах. Каждый бой считается настоящим ядром, играют боты.
--   lune run tools/balance.luau <что> [сколько боёв] [часть] [частей]
-- что: all | body | answer | ai | glitch | jail | patch | mind | order | words | conds | time | speed | even | els | gear | ladder | first
local process = require("@lune/process") :: any
local Newbie = require("./Newbie")
local Sim = require("./Sim")

local what, n = process.args[1] or "all", tonumber(process.args[2]) or 4000
local part, parts = tonumber(process.args[3]) or 1, tonumber(process.args[4]) or 1
local function line(name: string, v: number, more: string?)
	print(string.format("%-26s %5.1f %%  %s", name, v * 100, more or ""))
end
local function table_(name: string, rows: { { name: string, v: number } }, few: number?)
	table.sort(rows, function(a, b)
		return a.v < b.v
	end)
	print(`== {name}: {string.format("%.1f…%.1f %%", rows[1].v * 100, rows[#rows].v * 100)}`)
	for k, r in rows do
		if not few or k <= few or k > #rows - few then
			line(r.name, r.v)
		end
	end
end
local run: { [string]: () -> () } = {
	body = function()
		table_("тело против случайных", Sim.bodies(n, part, parts), 12)
	end,
	first = function()
		for _, style in Newbie.styles do
			local r = Newbie.run(style, math.max(1, n // 40))
			print(string.format("%-7s бои 1–4: %3.0f %3.0f %3.0f %3.0f %%, после поражения %3.0f %%, два подряд %4.1f %%, первый бой до %d с", style, r.win[1] * 100, r.win[2] * 100, r.win[3] * 100, r.win[4] * 100, r.fell * 100, r.twice * 100, r.most))
		end
	end,
	answer = function()
		local a = Sim.answers(n)
		line("ответ с наибольшим перевесом", a.cap)
		line("верный ответ в матче", a.reply, "связь по смыслу, новое тело, проигравший отвечает")
		line("ответ только стихией", a.el)
	end,
	ai = function()
		table_("фракции друг против друга", Sim.factions(n))
	end,
	glitch = function()
		table_("сбой меняет шанс", Sim.glitches(n))
	end,
	jail = function()
		table_("джейлбрейк против дописки", Sim.jails(n))
	end,
	patch = function()
		table_("дописка против случайной", Sim.patches(n))
	end,
	mind = function()
		table_("ум", Sim.minds(n))
	end,
	order = function()
		table_("одна манера против смешанной", Sim.styles(n))
	end,
	words = function()
		table_("слово против того же бойца без него", Sim.words(n))
	end,
	ladder = function()
		print("ступень   обычный  новичок  отвечает на замах")
		for _, k in { 1, 3, 5, 7, 8, 10, 14, 18, 20, 24, 28, 32, 36, 40, 44, 48 } do
			print(string.format("%7d   %5.0f %%  %5.0f %%  %5.0f %%", k, Sim.rung(n, k, 0.6) * 100, Sim.rung(n, k, 0.35) * 100, Sim.rung(n, k, "answer") * 100))
		end
	end,
	els = function()
		table_("слово-стихия против того же бойца без него", Sim.words(n, Sim.kinds("els")))
	end,
	gear = function()
		table_("вещь против того же бойца без неё", Sim.words(n, Sim.kinds("gear")))
	end,
	conds = function()
		table_("условие: кому лучше против обычного", Sim.conds(n))
	end,
	even = function() -- одна подгонка поправок тел: печатает новые числа для data/Even.luau
		Sim.reseed(os.time() * 7 + part)
		for _, r in Sim.bodies(n, part, parts) do
			print(string.format("EVEN %s %.0f", (r.name:gsub(" ", "-")), (0.5 - r.v) * 1000))
		end
	end,
	mean = function()
		for _, r in Sim.mean() do
			print(string.format("MEAN %s %.5f %s %d", (r.name:gsub(" ", "-")), r.adv, r.star, r.build))
		end
	end,
	time = function()
		local a = Sim.time(math.max(300, n // 4))
		print(string.format("стычек %.2f (5–95 %%: %d…%d), раунд %.0f с, матч %.0f с (5–95 %%: %.0f…%.0f), раундов %.2f, легендарных за раунд %.2f, до решения по здоровью %.0f %%", a.clash, a.low, a.high, a.round, a.match, a.mlow, a.mhigh, a.rounds, a.legend, a.last * 100))
	end,
	speed = function()
		local a = Sim.speed(n)
		print(string.format("бой целиком %.3f мс, сборка бойца %.3f мс", a.fight, a.build))
	end,
}
if what == "all" then
	for _, k in { "time", "ai", "mind", "order", "answer", "words", "patch", "glitch", "jail", "conds", "body", "speed" } do
		run[k]()
	end
else
	run[what]()
end
