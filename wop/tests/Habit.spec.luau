--!strict
-- Привычка врага, вид раунда и совет проигравшему.
local Climb = require("../src/shared/core/Climb") :: any
local Bot = require("../src/shared/core/Bot")
local Fight = require("../src/shared/core/Fight")
local Foes = require("../src/shared/data/Foes") :: any
local Habit = require("../src/shared/core/Habit")
local Habits = require("../src/shared/data/Habits")
local Pace = require("../src/shared/core/Pace")
local Paces = require("../src/shared/data/Paces")
local Recipe = require("../src/shared/Recipe")

local function match(n: number, more: any?, foe: any?): any
	local b: any = { bot = true }
	for k, v in foe or {} do
		b[k] = v
	end
	local m: any = { id = n, place = 0, kind = "duel", seed = n * 7919, round = 1, best = 1, score = { 0, 0 }, a = Recipe.new("кот"), b = Recipe.new("рыцарь", b), jail = {} }
	for k, v in more or {} do
		m[k] = v
	end
	return m
end
-- провести бой; see смотрит каждый такт до приказов
local function run(m: any, see: (any, any) -> (), order: ((any) -> string?)?): (any, any)
	local F: any = Fight.new(m)
	local win: any = nil
	while true do
		local b = Fight.beat(F)
		if b.kind == "over" then
			return F, win
		end
		see(F, b)
		local o: any = if order then order(F) else ({ "hit", "guard", "dodge" })[(m.id + F.clash * 5) % 3 + 1]
		for _, e in Fight.go(F, { { order = o }, Fight.bot(F, 2, 0.5) }) do
			win = if e.k == "win" then e else win
		end
	end
end

return function(t: any)
	t.test("первые тринадцать ступеней привычки не знают", function()
		for r = 0, 47 do
			local lie = Bot.lies(Climb.at(0, r).skill)
			local sly = Habit.sly({ lie = lie } :: any)
			if r < 13 then
				t.truthy(sly == nil, `ступень {r + 1}`)
			else
				t.truthy(sly, `ступень {r + 1}`)
			end
		end
		run(match(3, nil, { lie = 0.5 }), function(_, b)
			t.eq(b.say, nil)
		end)
	end)

	t.test("привычка у соперника одна и та же, все четыре встречаются", function()
		local got = {}
		for n = 1, 80 do
			local key = Habit.of(`Боец {n}`, "gpd")
			t.eq(key, Habit.of(`Боец {n}`, "gpd"))
			got[key] = (got[key] or 0) + 1
		end
		for _, key in Habits.list do
			t.truthy((got[key] or 0) >= 8, `{key}: {got[key]}`)
		end
	end)

	t.test("привычка честная: в свой час врёт гораздо чаще, чем в прочие, и реплика приходит в первом такте", function()
		for _, key in Habits.list do
			local on, onLie, off, offLie = 0, 0, 0, 0
			for n = 1, 260 do
				local said = 0
				run(match(n, { round = n % 3 + 1, best = 3 }, { lie = 0.7, habit = key }), function(F, b)
					said += if b.say then 1 else 0
					if b.say then
						t.truthy(b.say.who == 2 and #b.say.ru > 0 and not b.say.en:find("[\208\209]"))
					end
					if b.kind == "clash" and b.tells[2].order and not F.ask[2].blind then
						local me = F.who[2]
						if Habit.plan(F, me) then
							on, onLie = on + 1, onLie + if me.fake then 1 else 0
						else
							off, offLie = off + 1, offLie + if me.fake then 1 else 0
						end
					end
				end)
				t.eq(said, 1)
			end
			t.truthy(on > 60 and onLie / on > 0.55 and onLie / on > 1.6 * offLie / off, `{key}: {onLie}/{on} против {offLie}/{off}`)
		end
	end)

	t.test("новое приходит по одному: с одиннадцатой слабеет примета, с четырнадцатой крепнет привычка", function()
		local seen: { number } = {}
		for rung = 8, 18 do
			local lie, fakes, cues = Bot.lies(Climb.at(0, rung - 1).skill), 0, 0
			for n = 1, 150 do
				run(match(n, nil, { lie = lie, habit = "sore" }), function(F, b)
					if b.kind == "clash" and F.who[2].fake then
						fakes += 1
						cues += if b.tells[2].cue then 1 else 0
					end
				end)
			end
			seen[rung] = cues / fakes
			local grown = if Habit.sly({ lie = lie } :: any) then Habit.grown({ lie = lie } :: any) else 0
			t.truthy(if rung < 14 then grown == 0 elseif rung < 18 then grown > 0.35 and grown < 1 else grown == 1, `ступень {rung}: {grown}`)
		end
		t.truthy(seen[8] > 0.85 and seen[10] > 0.85, `{seen[8]} {seen[10]}`)
		t.truthy(seen[11] < seen[10] and seen[12] < seen[11] and seen[13] < seen[12] and seen[13] > 0.35, `{seen[11]} {seen[12]} {seen[13]}`)
	end)

	t.test("поправка соперников: только с девятой ступени и небольшая", function()
		for rung = 1, 48 do
			local own = Foes[Climb.at(0, rung - 1).foe.nick]
			t.eq(own ~= nil, rung > Climb.EASY, `ступень {rung}`)
			t.truthy(not own or math.abs(own.power) < 0.1 and own.lie >= 0.5 and own.lie <= 1.05, `ступень {rung}`)
		end
	end)

	t.test("намёк не называет приказ и одинаков на двух языках по числу строк", function()
		for _, key in Habits.list do
			local x = Habits.by[key].hint
			t.eq(#x, 3)
			for _, line in x do
				t.truthy(#line == 2 and not line[2]:find("[\208\209]"), line[1])
				for _, word in { "обман", "привычк", "вру" } do
					t.truthy(not line[1]:lower():find(word), line[1])
				end
			end
		end
	end)

	t.test("вид раунда меняет ритм и объявлен в первом такте", function()
		for key, p in Paces.by do
			local turned, clashes, stakes = {}, 0, 0
			for n = 1, 40 do
				local first = true
				local F = run(match(n, { pace = key }), function(F, b)
					t.eq(b.pace, if first then key else nil)
					first = false
					if b.kind == "clash" then
						clashes = math.max(clashes, F.clash)
						if b.stake then
							stakes += 1
							t.eq(F.clash, p.stake)
						end
					elseif b.kind == "glitch" then
						turned[F.clash] = true
					end
				end)
				t.truthy(F.win)
			end
			t.truthy(clashes <= (p.last or 8), key)
			t.eq(stakes > 0, p.stake ~= nil)
		end
		run(match(1), function(_, b)
			t.truthy(b.pace == nil and not b.stake)
		end)
	end)

	t.test("необычный раунд выпадает примерно через раз и не повторяется подряд", function()
		local n, was = 0, nil
		for k = 1, 2000 do
			local key = Pace.pick(k * 7919, was)
			t.truthy(key == nil or key ~= was)
			n += if key then 1 else 0
			was = key
		end
		t.truthy(n > 800 and n < 1200, tostring(n))
	end)

	t.test("совет проигравшему есть всегда, на двух языках, и причины бывают разные", function()
		local got, kinds = {}, 0
		for n = 1, 200 do
			local mode = n % 4
			local _, win = run(match(n, nil, { lie = if mode == 1 then 0.8 else nil }), function() end, function(F)
				return if mode == 0 then nil elseif mode == 1 then Fight.answer(F, 1) elseif mode == 2 then "hit" else ({ "hit", "guard", "dodge" })[(n + F.clash) % 3 + 1]
			end)
			local tip = win and win.v.tip
			t.truthy(tip and #tip.ru > 10 and not tip.en:find("[\208\209]"), tip and tip.en)
			t.truthy(utf8.len(tip.ru) :: number <= 100, tip.ru)
			if not got[tip.key] then
				got[tip.key], kinds = true, kinds + 1
			end
		end
		t.truthy(kinds >= 4, tostring(kinds))
	end)
end
