--!strict
-- Первые пять минут настоящими клиентом и сервером: каждый шаг делает игрок, подсказка на экране всегда одна.
local Kit = require("./PlayKit") :: any
local Stage = require("./Stage") :: any

return function(t: any)
	local k = Kit(t)
	local function text(c: any, name: string): string?
		local d = Stage.button(c, name)
		return if d then d.proxy.Text else nil
	end
	local function press(c: any, name: string)
		local b = Stage.button(c, name)
		t.truthy(b, `кнопка {name}`)
		c:click(b)
	end
	local function spot(c: any, key: string): any -- плашка у предмета мира
		local found: any = nil
		local function walk(d: any)
			for _, x in d.children do
				if x.desc.name == "ProximityPrompt" and x.proxy:GetAttribute("Spot") == key then
					found = x
				end
				walk(x)
			end
		end
		walk(c.world.workspace)
		return found
	end
	local function wait(e: any, c: any, seconds: number, goal: string)
		local ok = e:run(seconds, function(): boolean
			return text(c, "Goal") == goal
		end)
		t.truthy(ok, `ждали «{goal}», на записке «{text(c, "Goal")}»`)
	end
	local function hints(c: any): number
		return #c:find(function(d: any): boolean
			return d.name == "Goal"
		end)
	end

	t.test("новичок проходит путь от выбора ИИ до второго поколения по подсказкам", function()
		local e = Stage.new({ published = true })
		local c = e:join({ name = "New", id = 5, locale = "ru-ru", touch = true, viewport = Stage.Engine.Data.v2(844, 390) })
		t.truthy(e:run(20, function(): boolean
			return Stage.button(c, "pick-deep") ~= nil
		end), "выбор ИИ")
		press(c, "core-claw")
		e:run(0.5)
		press(c, "pick-claw")
		-- первый боец: поле открывается само
		t.truthy(e:run(12, function(): boolean
			return Stage.button(c, "prompt") ~= nil
		end), "поле")
		c:type(Stage.button(c, "prompt"), "сонный дракон")
		e:run(0.3)
		press(c, "send")

		-- бой мог и проиграться: тогда подсказка ведёт заработать, а не к железу, на которое не хватает
		for _ = 1, 4 do
			t.truthy(e:run(150, function(): boolean
				local goal = text(c, "Goal")
				return goal == "Поставь первый компьютер" or goal == "Заработай на компьютер"
			end), `после боя на записке «{text(c, "Goal")}»`)
			if text(c, "Goal") == "Поставь первый компьютер" then
				break
			end
			press(c, "story")
			t.truthy(e:run(14, function(): boolean
				return Stage.button(c, "prompt") ~= nil
			end), "поле ещё раз")
			c:type(Stage.button(c, "prompt"), "огненный дракон")
			e:run(0.3)
			press(c, "send")
			e:run(2)
		end
		wait(e, c, 3, "Поставь первый компьютер")
		t.eq(hints(c), 1)
		t.eq(Stage.button(c, "queue") ~= nil, c.world:require(c.world:service("Players").proxy.LocalPlayer.PlayerScripts.Client.State, nil).me.fights > 1, "бой с людьми закрыт до обучения или второго боя")
		t.truthy(not Stage.button(c, "train"), "обучать пока не на чем")
		t.truthy(spot(c, "empty-compute"), "плашка у пустого места")
		-- первый компьютер — одно нажатие: сам прилетел, сам встал
		c:trigger(spot(c, "empty-compute"))
		wait(e, c, 3, "Компьютер уже летит")
		wait(e, c, 6, "Начни обучение")
		t.truthy(not spot(c, "box"))
		t.truthy(not Stage.button(c, "train"), "учить зовёт записка, вторая кнопка ни к чему")
		c:trigger(spot(c, "desk"))
		e:run(0.3)
		press(c, "start-train")
		wait(e, c, 3, "Сходи на площадку")
		t.truthy(Stage.button(c, "train"), "полоса обучения появилась")
		wait(e, c, 400, "Выбери урок")
		press(c, "train")
		e:run(2)
		press(c, "learn-1")
		wait(e, c, 5, "Выиграй ещё один бой")
		t.eq(hints(c), 1)
	end)

	-- взрослый игрок с железом и запасом товаров
	local function adult(e: any, id: number, size: { number }?): any
		k.put(e, id, { ai = "claw", gen = 5, tokens = 900, fights = 20, wins = 12, floors = 1, step = 60, rung = 6, slots = { ["1-compute-1"] = "c_tower" }, credits = { bossword = 1, bossback = 1 }, daily = { day = 0, streak = 0, gift = 0 } })
		local c = e:join({ name = "Old", id = id, locale = "ru-ru", touch = true, viewport = Stage.Engine.Data.v2((size or { 844, 390 })[1], (size or { 844, 390 })[2]) })
		t.truthy(e:run(20, function(): boolean
			return Stage.button(c, "story") ~= nil
		end), "база")
		return c
	end

	t.test("напарник здоровается репликой из своего списка и потом молчит двадцать секунд", function()
		local e = Stage.new({ published = true })
		local c = adult(e, 6)
		c.world.workspace.proxy.CurrentCamera.CFrame = Stage.Engine.Data.CFrame.new(-60, 12, 50)
		t.truthy(e:run(5, function(): boolean
			return Stage.button(c, "Line") ~= nil
		end), "реплика")
		local said, known = text(c, "Line"), false
		local Lines = require("../src/shared/data/Lines") :: any
		for _, line in Lines.all.claw.morning do
			known = known or line == said
		end
		t.truthy(known, `реплика «{said}»`)
		t.truthy(e:run(12, function(): boolean
			return Stage.button(c, "Line") == nil
		end), "пузырь убирается")
		t.eq(Stage.errors(e):find("Talk", 1, true), nil)
	end)

	t.test("у босса лежащий тратит «Снова на босса», а слово боссу пишет в поле", function()
		local e = Stage.new({ published = true })
		local c = adult(e, 7)
		k.on(e, function(need: (string) -> any)
			local player = k.player(e, 7)
			need("Seat").busy(player, "boss")
			local now = e:serverTime()
			local Net = e.server:require(e.server:service("ReplicatedStorage").proxy.Shared.Net, nil)
			Net.get("World"):FireAllClients("yard", { phase = "boss", till = now + 200, boss = { key = "captcha", name = "Капча", hp = 9, max = 10, weak = "Боится громкой музыки", round = 2, state = "fight", till = now + 9, fighters = {}, down = { 7 } } })
		end)
		e:run(0.5)
		t.truthy(Stage.button(c, "bossback"), "кнопка встать")
		press(c, "bossword")
		e:run(0.4)
		c:type(Stage.button(c, "prompt"), "огурец")
		e:run(0.3)
		press(c, "send")
		e:run(0.5)
		t.truthy(not Stage.button(c, "prompt"))
	end)

	t.test("все восемнадцать страниц открываются, кнопки на экране и под палец", function()
		local Gui = require("../../roblox/tests/engine/Gui") :: any
		for _, size in { { 844, 390 }, { 667, 375 }, { 1280, 720 } } do
			local e = Stage.new({ published = true })
			local c = adult(e, 8, size)
			local Hud = c.world:require(c.world:service("Players").proxy.LocalPlayer.PlayerScripts.Client.Hud, nil)
			for _, page in { "menu", "buy", "floor", "train", "night", "album", "ladder", "daily", "week", "shop", "cage", "dealer", "gift", "codes", "settings", "looks", "marks", "words" } do
				Hud.open(page, if page == "buy" then "1-power-1" else nil)
				e:run(1.2)
				local seen = 0
				for _, b in c:find(function(d: any): boolean
					return d.desc.isa.GuiButton
				end) do
					local r = Gui.rectOf(b)
					if r.w < 1 or r.w > size[1] - 40 or Gui.clipped and Gui.clipped(b) then
						continue -- подложка или край листаемого списка
					end
					seen += 1
					t.truthy(math.min(r.w, r.h) >= 38, `{page} {size[1]}: {b.name} мельче пальца, {r.w}×{r.h}`)
				end
				t.truthy(seen > 0, `{page}: ни одной кнопки`)
				Hud.back()
				e:run(0.4)
			end
			local bad = {}
			for line in tostring(Stage.errors(e)):gmatch("[^\n]+") do
				if not line:find("Puppet") and line:find("Pages/", 1, true) then
					table.insert(bad, line)
				end
			end
			t.eq(table.concat(bad, "\n"), "")
		end
	end)

	t.test("всё, что видит игрок, переведено", function()
		local fs = require("@lune/fs") :: any
		local en: { [string]: boolean } = {}
		for _, name in fs.readDir("src/shared/data/en") do
			for key in (fs.readFile("src/shared/data/en/" .. name) :: string):gmatch('%["(.-[^\\])"%]%s*=') do
				en[key] = true
			end
		end
		local function one(dir: string, name: string)
			for key in (fs.readFile(dir .. "/" .. name) :: string):gmatch('[^%w]tr%("(.-[^\\])"') do
				t.truthy(en[key], `{name}: нет перевода «{key}»`)
			end
		end
		local function check(dir: string)
			for _, name in fs.readDir(dir) do
				one(dir, name)
			end
		end
		-- у модулей боя своя проверка
		check("src/client/Pages")
		for _, name in { "Main.client", "State", "Ui", "Home", "Hud", "Gain", "Guide", "Base", "Crate", "Mess", "Prompt", "Pick", "Write", "Things", "Talk", "Boost", "Social" } do
			one("src/client", name .. ".luau")
		end
	end)
end
