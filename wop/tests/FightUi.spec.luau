--!strict
-- Экран боя на телефоне: одно решение за раз, приказы и ответы уходят на сервер, у каждой строки есть английский.
local fs = require("@lune/fs") :: any
local Fight = require("../src/shared/core/Fight") :: any
local Ring = require("./Ring") :: any
local Stage = require("./Stage") :: any

local function count(r: any, test: (string) -> boolean): number
	return #r.c:find(function(d: any): boolean
		return d.desc.isa.TextButton and test(d.name)
	end)
end
-- текст кнопки и всего внутри неё
local function text(b: any): string
	local out = {}
	local function walk(d: any)
		for _, c in d.children do
			if c.desc.isa.TextLabel then
				table.insert(out, c.props.Text)
			end
			walk(c)
		end
	end
	walk(b)
	return table.concat(out, " ")
end
local function orders(r: any): number
	return count(r, function(name)
		return name:sub(1, 6) == "order-"
	end)
end
local function phase(r: any, want: string, sec: number): boolean
	return r.run(sec, function()
		local d = r.client().Arena.mine()
		return d ~= nil and d.phase == want
	end)
end
local JAIL = { { key = "please", chance = 0.85 }, { key = "forget", chance = 0.75 } }

return function(t: any)
	local function clean(r: any)
		t.eq(Stage.errors(r.e), "")
	end
	t.test("приказ: три большие кнопки, «сильнее» на своём замахе, нажал — ушло и кнопок больше нет", function()
		local r = Ring.new()
		r.fight({ a = "кот с мечом", b = "робот" })
		t.truthy(phase(r, "choose", 12))
		r.run(0.4)
		t.eq(orders(r), 3)
		local d = r.client().Arena.mine()
		for _, o in { "hit", "guard", "dodge" } do
			local b = r.button("order-" .. o)
			t.truthy(b.props.Size.X.Offset >= 60 and b.props.Size.Y.Offset >= 60)
			t.eq(text(b):find("сильнее", 1, true) ~= nil, d.F.tell[1] == o)
		end
		t.truthy(#r.c:find(function(x: any) return x.name == "Intent" end) == 1, "замах врага виден")
		r.press("order-guard")
		r.run(0.3)
		t.eq(r.got("order"), "guard")
		r.press("order-hit")
		r.run(0.3)
		t.eq(r.got("order"), "guard") -- второй раз не передумать
		t.truthy(phase(r, "act", 3))
		t.eq(orders(r), 0)
		clean(r)
	end)
	t.test("первый бой: неверная кнопка не засчитана и не блокирует, верная засчитана сразу", function()
		local r = Ring.new()
		r.client().State.me.fights = 0
		r.fight({ a = "деревянный пират с мечом", b = "железный робот", seed = 11, live = true, teach = { hit = true, guard = true, glitch = true, led = true } })
		t.truthy(phase(r, "choose", 12))
		r.run(0.5)
		local d = r.client().Arena.mine()
		local must = Fight.must(d.F, 1)
		local wrong = if must == "hit" then "guard" else "hit"
		local n = d.n
		t.truthy(must, "в первой стычке ядро ждёт одну кнопку")
		local function arrows(): number
			return #r.c:find(function(x: any) return x.name == "Must" end)
		end
		t.eq(arrows(), 0)
		for _ = 1, 2 do -- и дважды подряд ошибиться можно
			r.press("order-" .. wrong)
			r.run(0.3)
			t.eq(r.got("order"), wrong)
			t.eq(d.order, nil)
			t.eq(d.phase, "choose")
			t.eq(arrows(), 1, "стрелка к верной кнопке одна")
		end
		-- окно ещё долгое: черта времени под замахом полная, враг держит замах
		local intent = r.c:find(function(x: any) return x.name == "Intent" end)[1].proxy
		t.truthy(intent.Bar.Fill.Size.X.Scale > 0.99, "время не тает")
		local hp = d.hud[2].hp
		r.press("order-" .. must)
		r.run(0.1)
		t.eq(r.got("order"), must)
		r.tell("Match", "no", d.id, n, wrong, must) -- опоздавший отказ уже ничего не меняет
		t.truthy(phase(r, "act", 1.5), "бой пошёл, не дожидаясь конца окна")
		t.eq(orders(r), 0)
		t.eq(arrows(), 0)
		r.run(1.5)
		t.eq(must, "hit")
		t.truthy(d.hud[2].hp < hp, "верный удар дошёл до врага")
		clean(r)
	end)
	t.test("новичку видны только открытые кнопки", function()
		local r = Ring.new()
		r.fight({ a = "кот", b = "робот", teach = { hit = true } })
		t.truthy(phase(r, "choose", 12))
		r.run(0.2)
		t.eq(orders(r), 1)
		clean(r)
	end)
	t.test("плохой сбой: «Исправь!» или «Пусть!», чужой и хороший — только подпись", function()
		for who = 1, 2 do
			local r = Ring.new()
			r.fight({ a = "кот", b = "робот", force = { { key = "hug", who = who } } })
			t.truthy(phase(r, "glitch", 25))
			r.run(0.3)
			t.truthy(r.button("Panel") ~= nil)
			t.eq(r.button("fix") ~= nil, who == 1)
			t.eq(orders(r), 0)
			if who == 1 then
				r.press("fix")
				r.run(0.2)
				t.eq(r.got("fix"), true)
				t.eq(r.button("Panel"), nil)
			end
			clean(r)
		end
	end)
	t.test("дописка: лист промпта, вместо него джейлбрейк, с развязкой всё закрыто", function()
		local r = Ring.new()
		r.fight({ a = "кот", b = "робот", jail = JAIL })
		t.truthy(phase(r, "patch", 40))
		r.run(0.3)
		local Prompt = r.client().Prompt
		t.eq(Prompt.shown, true)
		r.press("jail")
		r.run(0.2)
		t.eq(Prompt.shown, false)
		t.truthy(text(r.button("jail-please")):find("85 %%") ~= nil)
		r.press("jail-back")
		r.run(0.2)
		t.eq(Prompt.shown, true)
		r.press("jail")
		r.run(0.2)
		r.press("jail-please")
		r.run(0.2)
		t.eq(r.got("jail"), "please")
		t.eq(r.button("Panel"), nil)
		clean(r)
		local r2 = Ring.new()
		r2.fight({ a = "кот", b = "робот" })
		t.truthy(phase(r2, "patch", 40))
		r2.run(0.3)
		t.eq(r2.button("jail"), nil) -- запаса нет — кнопки нет
		t.truthy(phase(r2, "act", 8))
		r2.run(0.2)
		t.eq(r2.client().Prompt.shown, false)
		clean(r2)
	end)
	t.test("итог: причина, реванш один раз, после ухода экран пуст", function()
		local r = Ring.new()
		r.fight({ a = "огненный дракон с мечом", b = "кот", stay = true })
		t.truthy(r.run(120, function() return r.over end))
		r.run(2)
		for _, name in { "again", "next", "share" } do
			t.truthy(r.button(name) ~= nil, name)
		end
		r.press("again")
		r.press("again")
		r.press("next")
		r.run(0.2)
		local n = {}
		for _, x in r.sent do
			n[x[1]] = (n[x[1]] or 0) + 1
		end
		t.eq(n.again, 1)
		t.eq(n.leave, 1)
		r.tell("Match", "close", 1)
		r.run(1)
		t.eq(r.button("Panel"), nil)
		t.eq(r.button("BarLeft"), nil)
		clean(r)
	end)
	t.test("свой боец всегда слева, у второго игрока тоже", function()
		for _, q in { { 1, 1 }, { 2, 1 }, { 1, 6 }, { 2, 6 }, { 1, 0 }, { 2, 0 } } do
		local r = Ring.new()
		r.client().State.user = q[1]
		r.fight({ a = "кот", b = "робот", place = q[2] })
		r.run(5)
		local cam = r.c.world.workspace.proxy.CurrentCamera
		local d = r.client().Arena.mine()
		t.eq(d.mine, q[1])
		local x = {}
		for i = 1, 2 do
			x[i] = cam:WorldToViewportPoint(r.client().Puppet.at(d.A[i].P, "chest").Position).X
		end
		t.truthy(x[q[1]] < x[3 - q[1]], `игрок {q[1]}, место {q[2]}: {x[1]} {x[2]}`)
		clean(r)
		end
	end)
	t.test("пожаловаться можно только на чужого бойца, которого слепил ИИ, и один раз", function()
		local r = Ring.new()
		r.fight({ a = "кот", b = "робот" })
		r.run(5)
		local T = r.client()
		local d = T.Arena.mine()
		local function done(): number
			T.Panels.close()
			local W, H = T.Ui.size()
			local press = function() end
			T.Panels.done(T.Ui.layer("Fight"), W, H, d, 2, { 0, 1 }, { by = "ko" }, { again = press, next = press, share = press })
			return count(r, function(name)
				return name == "report"
			end)
		end
		d.m.a.dream, d.m.b.dream = "мой", nil
		t.eq(done(), 0, "запасное тело и свой боец")
		d.m.b.dream = "чужой"
		t.eq(done(), 1)
		local b = r.button("report")
		t.truthy(b.props.Size.X.Offset >= 60 and b.props.Size.Y.Offset >= 60)
		r.run(1)
		r.press("report")
		r.run(0.2)
		t.eq(r.got("report"), "чужой")
		t.eq(#r.c:find(function(x: any) return x.desc.isa.TextLabel and x.proxy.Text == "Спрятали. Спасибо" end), 1)
		t.eq(done(), 0, "второй раз не дают")
		clean(r)
	end)
	t.test("каждая строка боя переведена", function()
		local root = ((debug.info(1, "s") :: string):gsub("^%[string \"", ""):gsub("\"%]$", ""):gsub("tests/FightUi%.spec%.?l?u?a?u?$", ""))
		local en: { [string]: boolean } = {}
		for _, name in fs.readDir(root .. "src/shared/data/en") do
			for key in fs.readFile(root .. "src/shared/data/en/" .. name):gmatch('%["(.-)"%]%s*=') do
				en[key] = true
			end
		end
		local files = {}
		for _, name in fs.readDir(root .. "src/client/Fight") do
			table.insert(files, "Fight/" .. name)
		end
		for _, name in { "Arena", "Brawl", "Camera", "Crowd", "FightUi", "Raid" } do
			table.insert(files, name .. ".luau")
		end
		for _, name in files do
			for key in fs.readFile(root .. "src/client/" .. name):gmatch('tr%("(.-)"') do
				t.truthy(en[key], `{name}: «{key}»`)
			end
		end
	end)
end
