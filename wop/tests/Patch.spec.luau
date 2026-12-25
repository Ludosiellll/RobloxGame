--!strict
-- Дописка по делу, редкий приём и лента прошлых стычек.
local Fight = require("../src/shared/core/Fight") :: any
local N = require("../src/shared/data/Numbers") :: any
local Patch = require("../src/shared/core/Patch") :: any
local Recipe = require("../src/shared/Recipe") :: any
local Sim = require("../tools/Sim") :: any

local function match(a: string, b: string, more: any?): any
	local m: any = { id = 1, place = 0, kind = "duel", seed = 7, round = 1, best = 1, score = { 0, 0 }, a = Recipe.new(a), b = Recipe.new(b), jail = {}, force = {} }
	for k, v in more or {} do
		m[k] = v
	end
	return m
end
local function till(F: any)
	while Fight.beat(F).kind ~= "patch" do
		Fight.go(F, { {}, {} })
	end
	for _, me in F.who do
		me.hp, me.meter, me.shield = 70, 30, 0
	end
end
local function find(ev: any, k: string, who: number): any
	for _, e in ev do
		if e.k == k and e.who == who then
			return e
		end
	end
	return nil
end

return function(t: any)
	-- { слово, что поправить у себя, что у врага, ждём }
	local CASES: { any } = {
		{ "щит", {}, { meter = 90 }, "good" }, { "щит", {}, { meter = 10 }, "ok" },
		{ "лечение", { hp = 25 }, {}, "good" }, { "лечение", { hp = 95 }, {}, "bad" },
		{ "молот", {}, { hp = 30 }, "good" }, { "молот", {}, { shield = 9 }, "bad" },
		{ "больше", { hp = 80 }, { hp = 80 }, "good" }, { "больше", { hp = 12 }, {}, "bad" },
		{ "быстрее", { meter = 50 }, {}, "good" }, { "быстрее", { meter = 95 }, {}, "bad" },
		{ "друзья", { hp = 40 }, {}, "good" }, { "друзья", {}, {}, "ok" },
		{ "вода", {}, { el = "fire" }, "good" }, { "огонь", {}, { el = "water" }, "bad" },
		{ "абырвалг", {}, {}, "joke" },
	}
	t.test("дописка решает по делу, и причина названа одной короткой фразой", function()
		for _, x in CASES do
			local F = Fight.new(match("стул", "облако"))
			till(F)
			for k, v in x[2] do
				F.who[1][k] = v
			end
			for k, v in x[3] do
				F.who[2][k] = v
			end
			local v = find(Fight.go(F, { { patch = x[1] }, {} }), "patch", 1).v
			t.eq(v.grade, x[4], `{x[1]}: {v.why.ru}`)
			t.truthy(#v.why.ru > 0 and (utf8.len(v.why.ru) :: number) <= 42 and #v.why.en <= 46 and not v.why.en:find("[\208\209]"), v.why.ru)
		end
	end)

	t.test("смысл слова тоже считается: кошка против мыши", function()
		local F = Fight.new(match("стул", "мышь"))
		till(F)
		local v = find(Fight.go(F, { { patch = "кот" }, {} }), "patch", 1).v
		t.eq(v.grade, "good")
	end)

	t.test("удачная дописка заметно полезнее, непонятная слабее обычной", function()
		-- один и тот же бой с разными дописками: разница только от слова
		local ALL = { "щит", "молот", "лечение", "больше", "быстрее", "друзья" }
		local win, n = { none = 0, best = 0, any = 0, joke = 0 }, 500
		for k = 1, n do
			for who in win do
				Sim.reseed(k * 7717)
				local F = Sim.fight(Sim.body(), Sim.body(), {
					play = function(F: any)
						if F.kind ~= "patch" then
							return nil
						end
						return { patch = if who == "best" then Patch.best(F, F.who[1]) elseif who == "any" then ALL[k % #ALL + 1] elseif who == "joke" then "блямбр" else "" }
					end,
					foe = function(F: any, i: number)
						return if F.kind == "patch" then {} else Fight.bot(F, i, 0.6)
					end,
				});
				(win :: any)[who] += if F.win == 1 then 100 / n else 0
			end
		end
		local said = `без дописки {win.none}, непонятная {win.joke}, любая {win.any}, лучшая {win.best}`
		t.truthy(win.best >= win.any + 5 and win.any >= win.joke + 2 and win.joke >= win.none, said)
		t.truthy(win.best >= win.none + 13, said)
	end)

	t.test("редкий приём есть у каждого бойца, назван по его словам и бывает раз за раунд", function()
		local names = {}
		for _, p in { "кот", "злой хомяк", "золотой дракон", "робот с мечом", "пицца", "зюмбрик", "быстрый унитаз", "акула", "огненный рыцарь на коне", "ghost pirate" } do
			local x = (Recipe.build(Recipe.new(p)) :: any).special
			t.truthy(x and #x.name > 0 and #x.en > 0 and not x.en:find("[\208\209]") and x.kind and x.el, p)
			names[x.name] = (names[x.name] or 0) + 1
		end
		local n = 0
		for _ in names do
			n += 1
		end
		t.truthy(n >= 8, `разных {n}`)
		local rounds, with = 0, 0
		for k = 1, 400 do
			local got = { 0, 0 }
			local m = match("злой хомяк", "рыцарь", { seed = k * 7919 })
			m.force = nil
			local F = Fight.new(m)
			while Fight.beat(F).kind ~= "over" do
				for _, e in Fight.go(F, { Fight.bot(F, 1, 0.6), Fight.bot(F, 2, 0.6) }) do
					if e.k == "special" then
						got[e.who] += 1
						t.truthy(e.v.name and e.v.en and e.v.kind)
					end
				end
			end
			t.truthy(got[1] <= 1 and got[2] <= 1)
			rounds += 2
			with += got[1] + got[2]
		end
		t.truthy(with / rounds > 0.12 and with / rounds < 0.45, `в {with} из {rounds}`)
	end)

	t.test("лента: показал и сделал — то же, что в тактах и событиях", function()
		for k = 1, 60 do
			local m = match("кот", "рыцарь", { seed = k * 104729 })
			m.force = nil
			m.b.bot, m.b.lie = true, 0.9
			local F, n = Fight.new(m), 0
			while true do
				local b = Fight.beat(F)
				if b.kind == "over" then
					break
				end
				local ev = Fight.go(F, { Fight.bot(F, 1, 0.6), Fight.bot(F, 2, 0.5) })
				if b.kind == "clash" and find(ev, "strike", 1) then
					n += 1
					local x = F.past[n]
					t.eq(x.clash, F.clash)
					for i = 1, 2 do
						t.eq(x[i].tell, b.tells[i].order)
						t.eq(x[i].order, find(ev, "strike", i).v.order)
						t.eq(x[i].cue, b.tells[i].cue ~= nil)
					end
				end
			end
			t.eq(#F.past, n)
		end
	end)
end
