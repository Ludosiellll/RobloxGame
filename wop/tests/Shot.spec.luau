--!strict
-- Чем летит приём: у бросков и выстрелов есть модель, и эта модель слеплена.
local Clashes = require("../src/shared/data/Clashes") :: any
local Cues = require("../src/shared/data/Cues") :: any
local Fight = require("../src/shared/core/Fight") :: any
local Guards = require("../src/shared/data/Guards") :: any
local Lexicon = require("../src/shared/core/Lexicon") :: any
local Public = require("../src/shared/core/Public") :: any
local Recipe = require("../src/shared/Recipe") :: any
local Rigs = require("./Rigs") :: any
local Shot = require("../src/shared/core/Shot") :: any
local Shots = require("../src/shared/data/Shots") :: any
local Traits = require("../src/shared/data/Traits") :: any
local Words = require("../src/shared/core/Words") :: any

return function(t: any)
	local Kit = Rigs.load("src/shared/data/Kit")
	local function real(thing: string, who: string)
		local look = Shot.look(thing)
		t.truthy(look and #look > 0, `{who}: нет вещи {thing}`)
		for _, m in look do
			t.truthy(Kit[m.n], `{who}: нет сетки {m.n}`)
			t.truthy(not m.color or m.color:match("^#%x%x%x%x%x%x$"), `{who}: цвет {m.color}`)
		end
	end

	t.test("у каждого броска и выстрела без стихии есть вещь, у любой вещи — модель", function()
		for id, noun in Words.byId do
			local f = Recipe.build(Recipe.new((id:gsub("%-", " "))))
			for _, a in noun.attacks do
				t.truthy(a.thing or (a.kind ~= "throw" and a.kind ~= "shot") or a.element or noun.element, `{id}: {a.name}`)
				if a.thing then
					real(a.thing, `{id}: {a.name}`)
				end
			end
			for _, m in f.moves do
				t.truthy(m.thing or (m.kind ~= "throw" and m.kind ~= "shot") or m.el ~= "normal", `{id}: {m.name}`)
			end
		end
		for _, x in Traits.all do
			local a = x.move
			t.truthy(not a or a.thing or (a.kind ~= "throw" and a.kind ~= "shot") or a.element, x.id)
			if a and a.thing then
				real(a.thing, x.id)
			end
		end
		for name, thing in Shots.by do
			real(thing, name)
		end
	end)

	t.test("летит то, что написано: тапок, бананы, ножи, морковка", function()
		local function thing(prompt: string): { [string]: boolean }
			local out = {}
			for _, m in Recipe.build(Recipe.new(prompt)).moves do
				if m.thing then
					out[m.thing] = true
				end
			end
			return out
		end
		t.truthy(thing("бабушка").slipper)
		t.truthy(thing("кот который стреляет бананами")["банан"])
		t.truthy(thing("cat that throws pizza")["пицц"])
		t.truthy(thing("кот бросает бумеранг").boomerang)
		t.truthy(thing("ледяной кролик")["морков"])
	end)

	t.test("шестьдесят детских фраз: четыре из пяти поняты целиком", function()
		local bad, all = {}, 0
		for line in require("./Fresh3"):gmatch("[^\n]+") do
			local prompt, id, want = line:match("^(.-)|(.-)|(.*)$")
			local f = Recipe.build(Recipe.new(prompt))
			local miss = if f.id == id and #Lexicon.parse(prompt).unknown == 0 then nil else `тело {f.id}`
			for w in want:gmatch("%S+") do
				local key, v = w:match("^(%w+)=(.*)$")
				local good = false
				if key == "kit" then
					good = table.find(f.kit, v) ~= nil
				elseif key == "move" then
					for _, m in f.moves do
						good = good or m.name:find(v, 1, true) ~= nil
					end
				elseif key == "el" then
					good = f.element == v
				elseif w == "big" or w == "small" then
					good = if w == "big" then f.scale > 1.2 else f.scale < 0.95
				elseif key then
					good = tostring(f[key]) == v
				else
					good = f[w] ~= nil and f[w] ~= false
				end
				miss = miss or if good then nil else w
			end
			all += 1
			if miss then
				table.insert(bad, `{prompt}: {miss}`)
			end
		end
		t.eq(all, 60)
		t.truthy(#bad <= 12, table.concat(bad, "; "))
	end)

	t.test("верхом, прозрачный, сам игрок, две вещи: свои поля, облик бойца не меняется", function()
		local function f(prompt: string): any
			return Recipe.build(Recipe.new(prompt))
		end
		local shrek, plain = f("тролль на осле"), f("тролль")
		t.eq({ shrek.mount, shrek.kit, shrek.colors }, { "лошад", plain.kit, plain.colors })
		t.eq({ f("cat with a duck on his head").mount, f("робот на луне").mount, f("кот с собакой").mount }, {})
		t.eq({ f("кот на велике").mount, f("dog riding a bicycle").mount, f("кот на мотоцикле").mount, f("dog on a motorbike").mount }, { "велосипед", "велосипед", "мотоцикл", "мотоцикл" })
		t.eq({ f("невидимый кот").clear, f("кот с прозрачным щитом").clear }, { 0.75 })
		t.eq({ f("кот с двумя мечами").count, f("два кота").count, f("кот с двумя пистолетами").pair }, { 1, 2, "gun" })
		t.truthy(f("ниндзя телепортируется").moves.dodge.blink)
		t.eq(f("пицца которая ест людей").kit, f("пицца").kit)
		-- слов «я» и «me» другим не видно, но боец у всех один
		for _, prompt in { "я", "me", "я на драконе", "i am a ninja" } do
			local r = Public.recipe(Recipe.new(prompt))
			local mine = table.clone(r)
			mine.prompt = prompt
			local a, b = Recipe.build(r), Recipe.build(mine)
			t.truthy(a.me and b.me and a.id == b.id, prompt)
			t.eq({ a.kit, a.mount, a.hp }, { b.kit, b.mount, b.hp })
		end
		t.eq(f("кот").me, nil)
	end)

	t.test("ответный удар у каждого тела свой, на двух языках", function()
		local seen = {}
		for id in Words.byId do
			local m = Recipe.build(Recipe.new((id:gsub("%-", " ")))).moves.guard
			t.truthy(m.name ~= "ответный удар", id)
		end
		for id, x in Guards do
			t.truthy(Words.byId[id] and not seen[x[1]] and not seen[x[2]] and x[2]:match("^[%w ]+$"), `{id}: {x[1]}`)
			seen[x[1]], seen[x[2]] = true, true
		end
	end)

	t.test("каждая стычка объяснена: ключ у обоих бойцов, фраза на двух языках", function()
		local got = {}
		for n = 1, 1500 do
			local m: any = { id = n, place = 0, kind = "duel", seed = n * 7919, round = 1, best = 1, score = { 0, 0 }, a = Recipe.new(if n % 2 == 0 then "кот" else "призрак"), b = Recipe.new("рыцарь", { bot = true, lie = 0.8 }), jail = {} }
			local F = Fight.new(m)
			while true do
				local b = Fight.beat(F)
				if b.kind == "over" then
					break
				end
				for _, e in Fight.go(F, { { order = ({ "hit", "guard", "dodge" })[(n + F.clash * 5) % 3 + 1] :: any }, Fight.bot(F, 2, 0.5) }) do
					if e.k == "strike" or e.k == "draw" and e.v.mute then
						local x = Clashes[e.v.why or "?"]
						t.truthy(x and #x == 2 and not x[2]:find("[\128-\255]"), tostring(e.v.why))
						got[e.v.why] = true
					end
				end
			end
		end
		for key in Clashes do
			if key ~= "mute" and key ~= "asleep" and key ~= "sleeping" and key ~= "bored" and key ~= "tired" then
				t.truthy(got[key], key)
			end
		end
	end)

	t.test("примета обмана видна только у ложных замахов и есть у каждого нрава", function()
		for _, x in Cues do
			t.truthy(#x == 2 and not x[2]:find("[\128-\255]"))
		end
		local lies, seen, honest, wrong = 0, 0, 0, 0
		for n = 1, 300 do
			local m: any = { id = n, place = 0, kind = "duel", seed = n * 104729, round = 1, best = 1, score = { 0, 0 }, a = Recipe.new("кот"), b = Recipe.new("рыцарь", { bot = true, lie = 0.5 }), jail = {} }
			local F = Fight.new(m)
			while true do
				local b = Fight.beat(F)
				if b.kind == "over" then
					break
				end
				if b.kind == "clash" and b.tells[2].order then
					local cue, fake = b.tells[2].cue, (F.who[2] :: any).fake
					t.eq(b.tells[1].cue, nil) -- у живого игрока приметы нет: врёт он сам
					lies += if fake then 1 else 0
					seen += if fake and cue then 1 else 0
					honest += if fake then 0 else 1
					wrong += if cue and not fake then 1 else 0
				end
				Fight.go(F, { { order = F.tell[1] }, Fight.bot(F, 2, 0.2) })
			end
		end
		t.truthy(lies > 200 and seen / lies > 0.85 and wrong / honest < 0.09, `{lies} {seen} {honest} {wrong}`)
	end)
end
