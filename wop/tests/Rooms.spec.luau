--!strict
-- Пристройки базы: покупка, выбор одной редкой комнаты, что они дают, сохранение и то, что их видно во Дворе.
local Economy = require("../src/shared/core/Economy")
local Kit = require("./PlayKit") :: any
local Rooms = require("../src/shared/data/Rooms")
local Stage = require("./Stage") :: any
local en = require("../src/shared/data/en/Server") :: any

return function(t: any)
	local k = Kit(t)
	local SLOTS = { ["1-compute-1"] = "c_tower", ["1-cool-1"] = "k_fan", ["1-power-1"] = "w_strip" }
	local function rich(e: any, id: number, more: any?)
		local data: any = { ai = "gpd", tokens = 1000000, floors = 4, gen = 5, fights = 9, slots = SLOTS, step = 60, goals = { offer = 1 }, bankAt = e:serverTime(), seen = e:serverTime() }
		for key, v in more or {} do
			data[key] = v
		end
		k.put(e, id, data)
	end

	t.test("у каждой пристройки есть польза и перевод; с людьми она силы не даёт", function()
		for _, r in Rooms.list do
			local x: any = r
			t.truthy(x.rate or x.cool or x.cap or x.train or x.fight, r.key)
			t.truthy(en[r.name] and en[r.about], r.key)
			t.truthy(r.floor >= 4 and r.floor <= 5 and r.price > 0, r.key)
		end
		local slots = { ["1-compute-1"] = "c_tower" }
		local a, b = Economy.base(slots), Economy.base(slots, { rooms = { lights = true, tank = true, hangar = true, old = true } })
		t.truthy(math.abs(b.rate - Economy.rate(a.compute) * 1.05) < 0.06, `{a.rate} → {b.rate}`)
		t.eq(b.cool, math.round(a.cool * 1.25))
		t.eq(b.cap, math.round(b.rate * 150))
		t.eq(b.compute, a.compute)
	end)

	t.test("купил: токены ушли, база даёт больше, соседи видят; второй раз и без этажа нельзя", function()
		local e = k.server()
		rich(e, 5)
		local c = k.enter(e, { id = 5 })
		local d = k.enter(e, { id = 6 })
		local was, rate = c.me.tokens, c.me.base.rate
		k.act(c, "room", "lights")
		t.eq(was - c.me.tokens, Rooms.by.lights.price)
		t.eq(c.me.base.rooms, { lights = true })
		t.truthy(c.me.base.rate > rate)
		t.eq(k.told(c, "reward", "room").key, "lights")
		t.eq(d.worlds[#d.worlds][3].rooms, { lights = true })
		was = c.me.tokens
		k.act(c, "room", "lights")
		k.act(c, "room", "neon") -- нужен пятый этаж
		t.eq(k.told(c, "toast"), "Сначала нужен этаж {n}")
		for _, junk in { 5, "нет такой", {}, true } :: { any } do
			k.act(c, "room", junk)
		end
		t.eq(c.me.tokens, was)
		k.act(d, "room", "lights") -- у новичка один этаж
		t.eq(d.me.base.rooms, {})
		e:leave(c)
		e:run(5)
		t.eq(k.saved(e, 5).rooms, { lights = true })
		k.clean(e)
	end)

	t.test("не хватает токенов — ничего не случилось", function()
		local e = k.server()
		rich(e, 5, { tokens = 100 })
		local c = k.enter(e, { id = 5 })
		k.act(c, "room", "lights")
		t.eq(c.me.tokens, 100)
		t.eq(c.me.base.rooms, {})
		t.eq(k.told(c, "toast"), "Не хватает токенов: {n}")
		k.clean(e)
	end)

	t.test("редкая комната одна: новая сменяет прежнюю, половина цены возвращается", function()
		local e = k.server()
		rich(e, 5)
		local c = k.enter(e, { id = 5 })
		k.act(c, "room", "lab")
		local was = c.me.tokens
		k.act(c, "room", "gym")
		t.eq(c.me.base.rooms, { gym = true })
		t.eq(was - c.me.tokens, Rooms.by.gym.price - Rooms.by.lab.price * Economy.sell)
		k.clean(e)
	end)

	t.test("лаборатория ускоряет учёбу, спортзал платит за бой", function()
		local function run(rooms: any): (number, number)
			local e = k.server()
			rich(e, 5, { rooms = rooms })
			local c = k.enter(e, { id = 5 })
			local got = k.on(e, function(need: any): any
				return need("Goals").fought(k.player(e, 5), { kind = "story", win = true, prompt = "злой кот", rung = 3 })
			end)
			k.act(c, "train")
			k.clean(e)
			return c.me.train.till - c.me.train.from, got
		end
		local time, pay = run({})
		local fast = run({ lab = true })
		local _, more = run({ gym = true })
		t.truthy(math.abs(fast / time - 0.85) < 0.01, `{fast} из {time}`)
		t.truthy(math.abs(more / pay - 1.15) < 0.03, `{more} из {pay}`)
	end)

	t.test("чужое в сохранении не проходит: незнакомые, лишняя редкая, не по этажу", function()
		local e = k.server()
		rich(e, 5, { rooms = { lights = true, lab = true, gym = true, neon = true, beacon = 1, haxx = true } })
		local c = k.enter(e, { id = 5 })
		t.eq(c.me.base.rooms, { lights = true, lab = true })
		k.clean(e)
	end)

	t.test("каждую пристройку видно на базе, ушёл хозяин — их нет", function()
		-- сеток в поддельном движке нет: вместо каждой — деталь; незнакомая модель — ошибка
		local e = k.server({ with = { "World", "Annex", "Roof", "Stock" }, patch = { ["src/server/Stock.luau"] = function()
			return [[
local Props = require("@game/ReplicatedStorage/Shared/data/Props") :: any
return { left = 0, load = function() end, put = function(name: string, at: CFrame, f: Instance, _more: any?)
	assert(Props[name], "нет модели " .. name)
	local p = Instance.new("Part")
	p.Name, p.CFrame = name, at
	p.Parent = f
end }]]
		end } })
		local all = {}
		for _, r in Rooms.list do
			if not (r.key == "vault" or r.key == "gym") then
				all[r.key] = true
			end
		end
		rich(e, 5, { floors = 5, rooms = all })
		rich(e, 6, { tokens = 90000000 })
		local function base(i: number): any
			return e.server.workspace.proxy.World:FindFirstChild(`Base{i}`)
		end
		local function size(i: number): number
			local a = base(i):FindFirstChild("Annex")
			return if a then #a:GetDescendants() else 0
		end
		local c = k.enter(e, { id = 5 })
		local d = k.enter(e, { id = 6 })
		e:run(3)
		t.truthy(size(1) > 60, `деталей {size(1)}`)
		t.eq(size(2), 0)
		k.act(d, "floor")
		for _, r in Rooms.list do
			local was = size(2)
			k.act(d, "room", r.key)
			e:run(1.5)
			t.truthy(size(2) > 0 and (size(2) ~= was), `{r.key}: было {was}, стало {size(2)}`)
			for _, x in base(2).Annex:GetDescendants() do -- не залезает к соседу
				if x:IsA("BasePart") then
					t.truthy(math.abs(x.Position.X - -20) < 21, `{r.key}: {x.Name} {x.Position}`)
				end
			end
		end
		e:leave(c)
		e:run(2)
		t.eq(size(1), 0)
		k.clean(e)
	end)

	t.test("экран: с терминала — на страницу пристроек, купил — страница закрылась, дорогое не нажать", function()
		local e = Stage.new({ published = true })
		rich(e, 5, { tokens = 16500 })
		local c = e:join({ id = 5, name = "Den", locale = "ru-ru" })
		k.wait(e, c, "story", 40)
		Stage.Engine.Scheduler.spawn(c.world, function()
			local folder = c.world:service("Players").proxy.LocalPlayer.PlayerScripts.Client
			c.world:require(folder.Hud, nil).open("floor")
		end)
		e:run(1)
		k.press(c, "rooms")
		e:run(1)
		k.has(c, "Лаборатория")
		k.has(c, "Нужен этаж 5")
		k.press(c, "room-lights")
		e:run(1)
		t.eq(k.on(e, function(need: any): any
			return need("Store").get(k.player(e, 5)).rooms
		end), { lights = true })
		k.has(c, "Построено: Гирлянды")
		t.eq(Stage.button(c, "room-tank"), nil)
		k.clean(e)
	end)
end
