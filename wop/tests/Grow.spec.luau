--!strict
-- База растёт на глазах: польза железа словами, силуэт следующей покупки, первый компьютер одним нажатием. И запасные имена ИИ.
local fs = require("@lune/fs") :: any
local LookKit = require("./LookKit") :: any
local Stage = require("./Stage") :: any
local Economy = require("../src/shared/core/Economy") :: any
local Factions = require("../src/shared/data/Factions") :: any
local Tours = require("../src/shared/data/Tours") :: any

return function(t: any)
	local L = LookKit(t)
	local k = L.k
	local function each(root: any, fn: (any) -> ())
		for _, x in root.children do
			fn(x)
			each(x, fn)
		end
	end
	local function plans(c: any): { [string]: any }
		local out: any = {}
		each(c.world.workspace, function(x: any)
			local slot = x.desc.name == "Model" and x.proxy:GetAttribute("Plan")
			if slot then
				out[slot] = x
			end
		end)
		return out
	end

	t.test("покупка: сколько токенов в минуту и насколько быстрее учёба, как посчитает сервер", function()
		for _, lang in { "ru-ru", "en-us" } do
			local e = L.game()
			local c = L.join(e, 1, { bank = 0, tokens = 90000, floors = 2 }, lang)
			local S, Next = L.need(c, "State"), L.need(c, "Next")
			local was = S.me.base.rate
			for _, x in { { "1-compute-2", "c_gaming" }, { "1-compute-1", "c_mine" } } do
				local got = Next.gain(x[1], x[2])
				L.need(c, "Hud").open("buy", x[1])
				e:run(0.8)
				L.readable(c, "покупка")
				k.has(c, if lang == "ru-ru" then "токенов в минуту" else "tokens a minute")
				k.has(c, if lang == "ru-ru" then "учёба" else "raining")
				L.press(e, c, "buy-" .. x[2])
				e:run(1)
				t.truthy(math.abs(S.me.base.rate - was - got.rate) < 0.2, `обещано +{got.rate}, вышло +{S.me.base.rate - was}`)
				was = S.me.base.rate
				e:run(8)
			end
			-- питание и холод: сколько компьютеров потянет
			for _, slot in { "2-power-1", "2-cool-1" } do
				L.need(c, "Hud").open("buy", slot)
				e:run(0.6)
				L.readable(c, slot)
				k.has(c, if lang == "ru-ru" then "компьютеров" else "computers")
				L.need(c, "Hud").back()
			end
			t.eq(Stage.errors(e), "")
		end
	end)

	t.test("закрытое железо видно светлым, а не чёрным пятном", function()
		local e = L.game()
		local c = L.join(e, 1)
		L.need(c, "Hud").open("buy", "2-compute-1")
		e:run(0.8)
		for _, v in c:find(function(d: any): boolean
			return d.name == "Portrait"
		end) do
			local a = v.proxy.Ambient
			t.truthy(a.R > 0.7, `свет {a.R}`)
			local back = v.proxy.Parent.BackgroundColor3
			t.truthy(back.R + back.G + back.B > 2.2, "фон светлый")
		end
	end)

	t.test("новичок после первого боя: силуэты на пустых местах, цена на одном, первый компьютер одним нажатием", function()
		for _, by in { "price", "note" } do
			local e = L.game()
			local c = L.join(e, 1, { gen = 1, fights = 1, wins = 1, step = 2, rung = 0, tokens = 168, floors = 1, slots = {}, bank = 0, album = {}, guards = {} })
			e:run(1)
			local seen = plans(c)
			local n = 0
			for _, x in seen do
				n += 1
				each(x, function(p: any)
					if p.desc.isa.BasePart then
						t.truthy(p.proxy.Transparency >= 0.4 and not p.proxy.CanCollide and not p.proxy.CanQuery, "полупрозрачный и не мешает")
					end
				end)
			end
			t.eq(n, 6, "четыре компьютера, питание и холод")
			local tag = Stage.button(c, "plan")
			t.truthy(tag, "ценник")
			t.truthy(k.texts(c):find("150", 1, true), "цена")
			if by == "price" then
				c:click(tag)
			else
				L.press(e, c, "goal")
			end
			t.truthy(e:run(9, function(): boolean
				local m = L.need(c, "Crate").waiting["1-compute-1"]
				return L.need(c, "State").me.base.slots["1-compute-1"] == "c_laptop" and m == nil
			end), "встал сам, без коробки")
			e:run(0.5)
			t.eq(plans(c)["1-compute-1"], nil, "силуэта на занятом месте нет")
			t.eq(Stage.errors(e), "")
		end
	end)
	t.test("взрослому силуэты только на пустых местах; цена одна и ведёт к выбору", function()
		local e = L.game()
		local c = L.join(e, 1)
		e:run(1)
		local slots = L.need(c, "State").me.base.slots
		for slot in plans(c) do
			t.eq(slots[slot], nil, slot)
		end
		local tag = Stage.button(c, "plan")
		t.truthy(tag)
		c:click(tag)
		e:run(0.5)
		t.eq(L.need(c, "Hud").page, "buy")
		t.eq(Stage.button(c, "plan"), nil, "под страницей ценника нет")
	end)
	t.test("силуэты лёгкие: не больше 200 деталей на своей базе", function()
		local e = L.game()
		local c = L.join(e, 1, { floors = 6, slots = {} })
		e:run(1)
		local n = 0
		for _, x in plans(c) do
			each(x, function(p: any)
				n += if p.desc.isa.BasePart then 1 else 0
			end)
		end
		t.truthy(n > 0 and n <= 200, `деталей {n}`)
	end)

	---------------------------------------------------------------- запасные имена
	local OLD = { "chatgpd", "clawde", "deepsik", "gemeni", "grokk" }
	local function clean(c: any, e: any, where: string)
		local function look(root: any)
			each(root, function(x: any)
				if x.desc.isa.TextLabel or x.desc.isa.TextButton or x.desc.isa.TextBox then
					local s = (x.proxy.Text :: string):lower()
					for _, name in OLD do
						t.eq(s:find(name, 1, true), nil, `{where}: «{x.proxy.Text}»`)
					end
				end
			end)
		end
		look(c.world.playerGui)
		look(c.world.workspace)
		look(e.server.workspace)
	end
	local function spare(): any
		local p = L.patch()
		p["src/shared/Config.luau"] = function(text: string): string
			local out, n = text:gsub("spareNames = false", "spareNames = true")
			assert(n == 1, "нет переключателя")
			return out
		end
		return Stage.new({ published = true, owns = {}, patch = p })
	end
	t.test("запасные имена выключены, набор полный на двух языках", function()
		t.eq((require("../src/shared/Config") :: any).spareNames, false)
		local all: { [string]: boolean } = {}
		for _, key in Factions.list do
			local s = Factions[key].spare
			for _, lang in { "ru", "en" } do
				t.truthy(type(s[lang]) == "string" and #s[lang] > 2, `{key} {lang}`)
				t.eq(all[s[lang]], nil, "имя повторяется")
				all[s[lang]] = true
			end
			t.eq(s.en:match("^[%a ]+$"), s.en)
		end
	end)
	t.test("имена стоят только в Factions: в остальных файлах игры их нет", function()
		local function walk(dir: string)
			for _, name in fs.readDir(dir) do
				local path = dir .. "/" .. name
				if fs.isDir(path) then
					walk(path)
				elseif name:match("%.luau$") and name ~= "Factions.luau" then
					for line in (fs.readFile(path) :: string):gmatch("[^\n]+") do
						local code = line:gsub("%-%-.*$", ""):lower()
						for _, old in OLD do
							t.eq(code:find('"[^"]*' .. old .. '[^"]*"'), nil, `{path}: {line:sub(1, 120)}`)
						end
					end
				end
			end
		end
		walk("src")
	end)
	for _, lang in { "ru-ru", "en-us" } do
		t.test(`переключатель имён: старых нет ни на одном экране: {lang}`, function()
			local e = spare()
			local short = lang:sub(1, 2)
			local new = e:join({ name = "New", id = 5, locale = lang, touch = true, viewport = Stage.Engine.Data.v2(844, 390) })
			t.truthy(e:run(20, function(): boolean
				return Stage.button(new, "pick-deep") ~= nil
			end))
			e:run(1)
			for _, key in Factions.list do
				k.has(new, Factions[key].spare[short])
				L.press(e, new, "core-" .. key)
				clean(new, e, "подробности " .. key)
				L.readable(new, "подробности " .. key)
				k.has(new, Factions[key].spare[short])
				L.press(e, new, "all")
			end
			clean(new, e, "выбор")
			L.readable(new, "выбор")
			local c = L.join(e, 1, nil, lang)
			local S, Hud, Cup = L.need(c, "State"), L.need(c, "Hud"), L.need(c, "Cup")
			S.week = { week = 1, till = S.now() + 200000, war = { gpd = 1240, claw = 1610, deep = 980, gem = 455, grok = 1377 }, top = { { user = 7, nick = "Kira", points = 96 } } }
			clean(c, e, "база")
			for _, x in L.PAGES do
				Hud.open(x[1], x[2])
				e:run(0.4)
				clean(c, e, x[1])
				if x[1] == "week" or x[1] == "settings" then
					for _, key in Factions.list do
						k.has(c, Factions[key].spare[short])
					end
					L.readable(c, x[1])
				end
				Hud.back()
			end
			local tour: any = { rule = Tours.rules[1].name, key = "food", text = Tours.rules[1].text, state = "fight", till = S.now() + 60, round = 1, names = {}, prize = {}, pairs = {
				{ a = "P1", b = "A", aa = "claw", ab = "gpd" }, { a = "B", b = "C", aa = "deep", ab = "gem" }, { a = "D", b = "E", aa = "grok", ab = "gpd" }, { a = "F", b = "G", aa = "claw", ab = "gem" } } }
			S.yard = { phase = "tour", till = S.now() + 180, tour = tour }
			Cup.see(tour)
			Hud.open("tour")
			e:run(0.6)
			clean(c, e, "сетка")
			L.readable(c, "сетка")
			k.has(c, Factions.grok.spare[short])
			Hud.back()
			-- бой живых: у соперника подписана ИИ
			L.need(new, "State").go("pick", "gem")
			L.press(e, c, "story")
			t.truthy(e:run(14, function(): boolean
				return Stage.button(c, "prompt") ~= nil
			end))
			clean(c, e, "промпт")
			for _ = 1, 8 do
				e:run(5)
				clean(c, e, "бой")
			end
			t.eq(Stage.errors(e), "")
		end)
	end
end
