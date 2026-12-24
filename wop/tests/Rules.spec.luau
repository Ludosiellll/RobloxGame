--!strict
-- Боец и причины: добавленное слово не вредит, связь всегда можно объяснить.
local Conds = require("../src/shared/data/Conds")
local English = require("../src/shared/data/en/Fight")
local Even = require("../src/shared/data/Even") :: { [string]: number }
local Links = require("../src/shared/data/Links")
local N = require("../src/shared/data/Numbers")
local Nouns = require("../src/shared/data/Nouns")
local Recipe = require("../src/shared/Recipe")
local Traits = require("../src/shared/data/Traits")
local Why = require("../src/shared/core/Why")

return function(t: any)
	local function get(s: string): any
		return Recipe.build(Recipe.new(s))
	end
	local function why(a: string, b: string, cond: string?): (any, number)
		local f, g = get(a), get(b)
		return Why.of(f, g, f.element, g.element, cond)
	end
	local KINDS = {}
	for w in ("melee slash slam kick bite charge shot throw beam cast swarm shield heal counter"):gmatch("%a+") do
		KINDS[w] = true
	end

	t.test("каждое тело собирается: здоровье, звезда, три разных приёма", function()
		local stars = { hit = 0, guard = 0, dodge = 0 }
		for _, x in Nouns do
			local f = get((x.stems[1]:gsub("%-", " ")))
			t.eq(f.id, x.id)
			t.truthy(f.build >= 90 and f.build <= 110 and f.hp == f.build, x.id)
			t.truthy(math.abs(f.even - 1) <= 0.15, x.id)
			stars[f.star] += 1
			for _, o in { "hit", "guard", "dodge" } do
				local m = f.moves[o]
				t.truthy(KINDS[m.kind] and N.elements[m.el] and #m.name > 0 and #m.en > 0, `{x.id} {o} {m.kind}`)
			end
			t.truthy(f.moves.hit.name ~= f.moves.dodge.name and f.moves.hit.name ~= f.moves.guard.name, x.id)
			t.eq(#f.colors, 3)
			for tag, v in f.tags do
				t.truthy(v == true, `{x.id}: метка {tag} = {v}`)
			end
		end
		t.truthy(math.min(stars.hit, stars.guard, stars.dodge) >= 40, `звёзды {stars.hit} {stars.guard} {stars.dodge}`)
	end)

	t.test("слово не отнимает приём и силу: вещь усиливает один приказ, цена — немного здоровья", function()
		local a, b = get("cat"), get("cat with a sword")
		t.eq(b.star, a.star)
		t.eq(b.plus.hit, N.plus)
		t.eq(b.moves.dodge.name, a.moves.dodge.name)
		t.eq(b.hp, a.hp - N.plusCost)
		local c = get("angry giant iron cat with a sword and shield from hell")
		t.truthy(c.hp >= a.hp - 3 * N.plusCost, "не больше трёх цен")
		t.truthy(c.plus.hit + c.plus.guard + c.plus.dodge <= 3 * N.plus)
	end)

	t.test("светящееся слово даёт акцент, а не заливает бойца", function()
		local a = get("рыцарь").colors
		for s, paint in { ["огненный рыцарь с мечом"] = "#ff6a2b", ["fire knight"] = "#ff6a2b", ["электрический рыцарь"] = "#ffd62e" } do
			local b = get(s).colors
			t.eq(b[2], a[2], s)
			t.eq(b[3], paint, s)
			t.eq(b[1], a[1], s)
		end
		t.eq(get("красный рыцарь").colors[1], get("red knight").colors[1])
		t.truthy(get("красный огненный рыцарь").colors[1] ~= "#ff6a2b")
		t.truthy(get("красный огненный рыцарь").painted and not get("огненный рыцарь").painted and not get("золотой рыцарь").painted)
		t.eq(get("золотой рыцарь").colors[1], "#ffc52e")
	end)

	t.test("рецепт один — боец один", function()
		t.eq(get("fire dragon"), get("fire dragon"))
		t.eq(get("блямбр").plan, get("блямбр").plan)
	end)

	t.test("очевидные ответы работают и объясняются словами", function()
		for _, x in { { "mouse", "elephant" }, { "cat", "mouse" }, { "вода", "огонь" }, { "dog", "cat" }, { "огненный кот", "снеговик" }, { "knight", "dragon" }, { "rock", "scissors" } } do
			if not Recipe.build(Recipe.new(x[2])).guess then
				local list, v = why(x[1], x[2])
				t.truthy(v > 0 and list[1] and list[1].who == 1, `{x[1]} против {x[2]}: {v}`)
			end
		end
	end)

	t.test("перевес симметричен, не больше предела и всегда с причиной", function()
		local k = 1
		for _ = 1, 4000 do
			k = (k * 48271) % 2147483647
			local a, b = Nouns[k % #Nouns + 1].id, Nouns[k // 977 % #Nouns + 1].id
			local c = Conds.list[k % #Conds.list + 1].key
			local f, g = get(a), get(b)
			local list, v = Why.of(f, g, f.element, g.element, c)
			local _, u = Why.of(g, f, g.element, f.element, c)
			t.near(v, -u, 1e-6)
			t.truthy(math.abs(v) <= N.why.cap + 1e-9)
			if v ~= 0 then
				local own = false
				for _, r in list do
					own = own or r.who == (if v > 0 then 1 else 2)
					t.truthy(English[r.text], r.text)
				end
				t.truthy(own, `{a} {b}`)
			end
		end
	end)

	t.test("связей хватает, все метки кому-то принадлежат", function()
		t.truthy(#Links.list >= 160, `{#Links.list}`)
		local used: { [string]: boolean } = {}
		for _, x in Nouns do
			for tag in x.tags:gmatch("%S+") do
				used[tag] = true
			end
			for tag in get((x.stems[1]:gsub("%-", " "))).tags do
				used[tag] = true
			end
		end
		for _, x in Traits.all do
			for tag in x.tags:gmatch("%S+") do
				used[tag] = true
			end
		end
		local none = {}
		for _, x in Links.list do
			for _, tag in { x.a, x.b } do
				if not used[tag] and not table.find(none, tag) then
					table.insert(none, tag)
				end
			end
			t.truthy(utf8.len(x.ru) :: number <= 42 and #x.en <= 42, x.ru)
		end
		for _, c in Conds.list do
			for _, list in { c.up, c.down } do
				for _, tag in list do
					if not used[tag] and not table.find(none, tag) then
						table.insert(none, tag)
					end
				end
			end
		end
		t.eq(table.concat(none, " "), "")
		t.eq(#Conds.list, 24)
	end)

	t.test("у большинства тел есть и на кого управа, и управа на него", function()
		local win, lose = {}, {}
		for _, x in Nouns do
			for _, y in Nouns do
				local _, v = why(x.id:gsub("%-", " "), y.id:gsub("%-", " "))
				if v > 0 then
					win[x.id] = (win[x.id] or 0) + 1
					lose[y.id] = (lose[y.id] or 0) + 1
				end
			end
		end
		local bad = {}
		for _, x in Nouns do
			if (win[x.id] or 0) < 8 or (lose[x.id] or 0) < 8 then
				table.insert(bad, `{x.id} {win[x.id] or 0}/{lose[x.id] or 0}`)
			end
		end
		t.eq(table.concat(bad, ", "), "")
	end)
end
