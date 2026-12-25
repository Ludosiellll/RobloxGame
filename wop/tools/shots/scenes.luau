--!strict
-- Сцены для снимков: до какого места доиграть и что нажать.
local fs = require("@lune/fs") :: any
local process = require("@lune/process") :: any
local Kit = require("../../tests/PlayKit") :: any
local Themes = require("../../src/shared/data/Themes") :: any

local RICH: any = {
	ai = "claw", gen = 6, tokens = 4310, shadow = 9, floors = 2, rung = 7, story = 1, fights = 31, wins = 19, cups = 84, points = 14, step = 60,
	up = { context = 2, params = 3, accuracy = 1, patches = 0 }, perks = { "miner" },
	slots = { ["1-compute-1"] = "c_gaming", ["1-compute-2"] = "c_mine", ["1-compute-3"] = "c_tower", ["1-power-1"] = "w_panel", ["1-cool-1"] = "k_ac", ["1-decor-1"] = "d_poster", ["1-decor-2"] = "d_plant", ["2-compute-1"] = "c_mine", ["2-cool-1"] = "k_fan" },
	bank = 860, goals = { win = 1, card = 1, train = 1, collect = 1, chore = 1, duel = 1, floor = 1, night = 1, offer = 1 },
	jails = { please = 2, grandma = 1 }, words = { ["кот"] = 17, ["дракон"] = 6 }, daily = { day = 0, streak = 3, gift = 0 },
	album = {
		{ p = "огненный дракон с мечом", n = 5, w = 4, ai = "claw" }, { p = "сонный кот в шапке", n = 3, w = 2, ai = "claw" }, { p = "робот с лазером", n = 2, w = 1, ai = "claw" }, { p = "гигантская пицца", n = 1, w = 1, ai = "claw" },
		{ p = "акула пират", n = 4, w = 2, ai = "claw" }, { p = "ледяной единорог", n = 1, w = 0, ai = "claw" }, { p = "бабушка с половником", n = 6, w = 5, ai = "claw" }, { p = "тостер ниндзя", n = 2, w = 1, ai = "claw" }, { p = "злой борщ", n = 1, w = 1, ai = "claw" },
	},
	guards = { "огненный дракон с мечом" },
}
local EN: { [string]: string } = {
	["огненный дракон с мечом"] = "fire dragon with a sword", ["сонный кот в шапке"] = "sleepy cat in a hat", ["робот с лазером"] = "robot with a laser", ["гигантская пицца"] = "giant pizza", ["акула пират"] = "shark pirate",
	["ледяной единорог"] = "ice unicorn", ["бабушка с половником"] = "grandma with a ladle", ["тостер ниндзя"] = "toaster ninja", ["злой борщ"] = "angry soup",
}

local FAKE = [[
local function fake(info: any): Model
	local m = Instance.new("Model")
	for name, d in info.parts do
		local p = Instance.new("MeshPart")
		p.Name, p.Size, p.CFrame = name, d.size, FLIP * CFrame.new(d.at)
		p:SetAttribute("Glb", info.name .. "/" .. name)
		p.Parent = m
	end
	return m
end
]]
return function(scene: string, x: any)
	local U = process.env.U :: string
	local en = x.options.en ~= nil
	local t = { truthy = function(v: any, why: any?) if not v then print("нет: " .. tostring(why)) end end, eq = function() end, test = function() end }
	local k = Kit(t)
	local patch: any = { ["src/shared/data/Ids.luau"] = function()
		return "return { double = 11, nightshift = 12, gold = 13, album = 14, skins = 15, finishers = 16, starter = 17, tokens1 = 18, tokens2 = 19, tokens3 = 20, train10 = 21, train60 = 22, train480 = 23, night2 = 24, bossback = 25, bossword = 26, rain = 27, gift = 28, theme = 29, birthbolt = 31, birthdrone = 32, birthcake = 33, birthglitch = 34, winstatue = 35, windisco = 36, winufo = 37 } :: any"
	end }
	patch["src/shared/data/Props.luau"] = function()
		return fs.readFile(U .. "/props.luau")
	end
	-- Roblox отдаёт модель по номеру; здесь её заменяют детали тех же размеров, сетку подставит draw.mjs
	patch["src/server/Stock.luau"] = function(text: string): string
		return (text:gsub("pcall%(InsertService%.LoadAsset, InsertService, info%.id%)", "pcall(fake, info)"):gsub("function Stock%.load%(%)", FAKE .. "function Stock.load()", 1))
	end
	-- клавиатура телефона: занимает нижнюю половину
	local typing = false
	local _, IG = (require("../../../roblox/tests/engine/Instances") :: any).class("UserInputService")
	IG.OnScreenKeyboardVisible = function()
		return typing
	end
	IG.OnScreenKeyboardPosition = function()
		return x.Data.v2(0, x.view.Y * 0.47)
	end
	local e = x.Stage.new({ published = true, owns = {}, patch = patch })
	local function ago(s: number): number
		return math.floor(e:serverTime() + s)
	end
	local function save(id: number, more: any?)
		local d = table.clone(RICH)
		for key, v in more or {} do
			d[key] = v
		end
		if x.options.ai then
			d.ai = x.options.ai
		end
		if en then
			local album = {}
			for i, a in d.album do
				album[i] = table.clone(a)
				album[i].p = EN[a.p] or a.p
			end
			d.album, d.guards = album, { EN["огненный дракон с мечом"] }
		end
		k.put(e, id, d)
	end
	local function join(name: string, id: number): any
		return e:join({ name = name, id = id, locale = if en then "en-us" else "ru-ru", touch = x.options.touch ~= nil, gamepad = x.options.pad ~= nil, viewport = x.view })
	end
	local function has(c: any, name: string): any
		return x.Stage.button(c, name)
	end
	local function wait(c: any, name: string, s: number?): boolean
		local ok = e:run(s or 20, function()
			return has(c, name) ~= nil
		end)
		if not ok then
			print(`не дождались {name}`)
		end
		return ok
	end
	local function press(c: any, name: string)
		local b = has(c, name)
		if b then
			c:click(b)
		else
			local seen = {}
			for _, d in c:find(function(d: any)
				return d.desc.isa.TextButton
			end) do
				table.insert(seen, d.name)
			end
			print(`нет кнопки {name}; есть: {table.concat(seen, " ")}`)
		end
	end
	local function client(c: any, fn: (any) -> ())
		local S = x.Stage.Engine.Scheduler
		S.spawn(c.world, function()
			local folder = c.world:service("Players").proxy.LocalPlayer.PlayerScripts.Client
			fn(function(name: string): any
				local at = folder
				for part in name:gmatch("[^/]+") do
					at = at[part]
				end
				return c.world:require(at, nil)
			end)
		end)
		S.drain(c.world)
	end
	local function eye(c: any, a: any, b: any)
		local cam = c.world.workspace.proxy.CurrentCamera
		cam.CameraType = x.Stage.Enum.CameraType.Scriptable
		cam.CFrame = x.Data.CFrame.lookAt(a, b)
	end
	local V, CF = x.Data.Vector3, x.Data.CFrame
	x.need = function(c: any, name: string): any
		return c.world:require(c.world:service("ReplicatedStorage").proxy.Shared[name], nil)
	end
	-- игрок в своём контейнере, обычная камера за спиной
	local function home(c: any, me: any?)
		wait(c, "story", 30)
		e:run(1)
		-- камера, как у игрока, который стоит перед своей базой
		client(c, function(need)
			local P = need("State").mine
			local at = x.need(c, "Places").plot(P)
			eye(c, (at * CF.new(5, 8.5, -27)).Position, (at * CF.new(-1.5, 4.6, 0)).Position)
		end)
		e:run(0.2)
	end
	local function page(c: any, name: string, arg: any?, seconds: number?, as: string?)
		client(c, function(need)
			need("Hud").open(name, arg)
		end)
		e:run(seconds or 1.2)
		x.shoot(c, as or name)
	end

	if scene == "pick" then
		local c = join("Den", 1)
		wait(c, "pick-deep", 20)
		e:run(1.5)
		x.shoot(c, "pick")
		press(c, "core-claw")
		e:run(1)
		x.shoot(c, "pick2")
		press(c, "pick-claw")
		wait(c, "prompt", 12)
		e:run(1)
		x.shoot(c, "word0")
		c:type(has(c, "prompt"), if en then "sleepy dragon" else "сонный дракон")
		e:run(0.5)
		x.shoot(c, "word1")
	elseif scene == "base" then
		save(1)
		save(2, { ai = "gem", gen = 9 })
		join("Kira", 2)
		local c = join("Den", 1)
		home(c)
		x.shoot(c, "base")
		client(c, function(need)
			need("Home").ad = 1240
			need("Home").draw(true)
		end)
		e:run(0.2)
		x.shoot(c, "base_ad")
		client(c, function(need)
			need("Hud").reward({ tokens = 420, why = "из копилки" })
			need("Hud").toast(need("State").tr("Поставь первое железо"), "check")
		end)
		e:run(1.1)
		x.shoot(c, "reward")
		press(c, "queue")
		e:run(1.4)
		x.shoot(c, "queue")
	elseif scene == "new" then -- новичок после первого боя
		save(1, { gen = 1, fights = 1, wins = 1, tokens = 168, rung = 0, story = 0, floors = 1, slots = {}, album = { { p = "сонный дракон", n = 1, w = 1, ai = "claw" } }, guards = {}, goals = { win = 1 }, step = 2, bank = 0, jails = {}, perks = {}, up = {} })
		local c = join("Den", 1)
		home(c)
		x.shoot(c, "new1")
		page(c, "buy", "1-compute-1", nil, "new2")
		press(c, "buy-c_laptop")
		e:run(1.7)
		x.shoot(c, "new3")
		e:run(2.2)
		x.shoot(c, "new4")
		press(c, "goal")
		e:run(1)
		x.shoot(c, "new5")
		press(c, "start-train")
		e:run(1.5)
		x.shoot(c, "new6")
		page(c, "train", nil, nil, "new7")
		client(c, function(need)
			local S = need("State")
			S.me.train, S.me.lessons = nil, S.me.next
			need("Hud").open("train")
		end)
		e:run(0.75)
		x.shoot(c, "lesson1")
		e:run(1.4)
		x.shoot(c, "lesson2")
	elseif scene == "pages" then
		save(1, { train = { from = ago(-2000), till = ago(3400) } })
		local c = join("Den", 1)
		home(c)
		for _, name in { "menu", "train", "album", "ladder", "daily", "shop", "gift", "settings", "looks", "codes", "floor" } do
			page(c, name)
		end
		page(c, "buy", "2-compute-2")
		client(c, function(need) -- эффекты в лавке: на полке только они
			local S = need("State")
			for key in S.me.goods do
				if key:sub(1, 5) ~= "birth" and key:sub(1, 3) ~= "win" and key ~= "theme" then
					S.me.goods[key] = nil
				end
			end
		end)
		page(c, "shop", nil, nil, "effects")
		page(c, "shop", "birthcake", nil, "effect")
		page(c, "buy", "1-compute-1", nil, "buy2")
		page(c, "buy", "2-decor-1", nil, "decor")
		client(c, function(need)
			local S = need("State")
			S.week = { week = 1, till = S.now() + 200000, war = { gpd = 1240, claw = 1610, deep = 980, gem = 455, grok = 1377 }, last = "gem", top = { { user = 7, nick = "Kira_plays", points = 96 }, { user = 8, nick = "maxxx2014", points = 71 }, { user = 9, nick = "SleepyFox", points = 66 }, { user = 1, nick = "Den", points = 14 }, { user = 4, nick = "bober", points = 9 } } }
			S.night = { till = S.now() + 95, items = { { key = "please", price = 2, chance = 0.84, have = 2 }, { key = "teacher", price = 2, chance = 0.8, have = 0 }, { key = "grandma", price = 4, chance = 0.72, have = 1 }, { key = "creator", price = 4, chance = 0.61, have = 0 }, { key = "simulation", price = 8, chance = 0.57, have = 0 } }, granny = { key = "norules", chance = 0.5, text = "Мне бы чайник, но с характером", done = false } }
			S.yard = { phase = "night", till = S.now() + 95 }
		end)
		page(c, "week")
		page(c, "dealer")
	elseif scene == "more" then
		save(1, { lessons = { { key = "context", kind = "line", rarity = 1 }, { key = "haggle", kind = "perk", rarity = 2 }, { key = "climber", kind = "perk", rarity = 3 } }, prisoner = { p = if en then "ice knight king" else "ледяной рыцарь король", ai = "gem", nick = "Kira", till = ago(30000) }, grudge = { p = if en then "fire dragon with a sword" else "огненный дракон с мечом", nick = "maxxx2014", foe = "x", ai = "grok", till = ago(20000) }, night = { word = "дракон", till = ago(9000) } })
		save(3, { slots = {}, bank = 0, tokens = 60, night = nil })
		local c = join("Den", 1)
		home(c)
		x.shoot(c, "grudge")
		client(c, function(need)
			need("Hud").open("train")
		end)
		e:run(1.35)
		x.shoot(c, "lesson1")
		e:run(1.2)
		x.shoot(c, "lesson2")
		page(c, "cage")
		page(c, "cage", { p = if en then "angry kettle" else "злой чайник", ai = "grok", nick = "SleepyFox", till = ago(60) }, nil, "cage2")
		page(c, "night")
		local d = join("Ann", 3)
		home(d)
		page(d, "night", nil, nil, "night0")
		page(d, "train", nil, nil, "train0")
	elseif scene == "social" then -- бой с другом, набор новичка, сезон, товар крупно, что умеет ИИ
		(require("../../../roblox/tests/engine/Instances") :: any).class("Player").IsFriendsWithAsync = function(_d: any, id: number): boolean
			return id == 3
		end
		save(1, { season = { n = (require("../../src/shared/core/Season") :: any).at(e:serverTime()).n, points = 1140, free = 11, plus = 0, day = 0, today = 0 } })
		for i, name in { "Kira_plays", "SleepyFox", "maxxx2014", "bober" } do
			save(i + 1, { ai = ({ "gem", "deep", "grok", "gpd" })[i] })
		end
		local c = join("Den", 1)
		home(c)
		page(c, "friends", nil, nil, "friends0")
		for i, name in { "Kira_plays", "SleepyFox", "maxxx2014", "bober" } do
			join(name, i + 1)
		end
		e:run(2)
		page(c, "friends", nil, 2)
		page(c, "season")
		page(c, "train", "skills", nil, "skills")
		client(c, function(need)
			local S = need("State")
			S.me.endless = { open = true, run = 7, top = 12, best = 15 }
			S.endless = { season = 1, till = S.now() + 900000, top = { { user = 9, nick = "Kira_plays", points = 31 }, { user = 5, nick = "maxxx2014", points = 24 }, { user = 1, nick = "Den", points = 12 }, { user = 4, nick = "bober", points = 6 } } }
		end)
		page(c, "endless")
		page(c, "train", nil, nil, "train1")
		page(c, "shop", "gold", nil, "shop2")
		client(c, function(need)
			need("Hud").back()
			need("State").told("offer", { kind = "starter", key = "starter", price = 59 })
		end)
		e:run(1.6)
		x.shoot(c, "offer")
		press(c, "offer-no")
		client(c, function(need)
			need("State").told("offer", { kind = "challenge", user = 3, nick = "SleepyFox", ai = "deep", till = ago(18) })
		end)
		e:run(0.5)
		x.shoot(c, "call")
	elseif scene == "tour" then -- турнир: запись, сетка на четверых и восьмерых, победитель, плашка на базе
		save(1)
		local c = join("Den", 1)
		home(c)
		local N = if en then { "Den", "Uncle Vic Spare Part", "Kira_plays", "SleepyFox", "maxxx2014", "Rusty", "bober", "Ann" } else { "Den", "Дядя Витя Лишняя Деталь", "Kira_plays", "SleepyFox", "maxxx2014", "Кассир Свободная Касса", "bober", "Аня" }
		local AI, KIND = { "claw", "gpd", "gem", "deep", "grok", "gpd", "claw", "gem" }, { [2] = "bot", [3] = "ghost", [6] = "bot", [7] = "ghost" } :: any
		local FOOD = if en then { "taco king", "angry pizza", "donut ninja", "cake with a cannon", "fire burger", "iron cucumber", "ice watermelon", "banana with a sword" } else { "огурец король", "злой борщ", "пельмень ниндзя", "торт с пушкой", "огненная пицца", "железный батон", "ледяной арбуз", "блин с мечом" }
		local function circle(list: { number }, wins: { number }): { any }
			local got = {}
			for i = 1, #list, 2 do
				local a, b, w = list[i], list[i + 1], wins[(i + 1) // 2]
				local last = #list == 2
				table.insert(got, { a = N[a], b = N[b], ka = KIND[a], kb = KIND[b], aa = AI[a], ab = AI[b], id = if w == 0 then 90 + i else nil, win = if w == 0 then nil else w, pa = if w ~= 0 and (last or w == 2) then FOOD[a] else nil, pb = if w ~= 0 and (last or w == 1) then FOOD[b] else nil })
			end
			return got
		end
		local function tell(more: any, seconds: number, as: string?)
			client(c, function(need)
				local S = need("State")
				local v: any = { rule = "Только еда", key = "food", text = "Боец должен быть съедобным. Хотя бы на вид.", state = "sign", till = S.now() + 32, round = 0, pairs = {}, names = {}, cup = false, solo = false, prize = { cups = 25, shadow = 2 } }
				for key, w in more do
					v[key] = w
				end
				S.yard = { phase = "tour", till = S.now() + 180, cup = S.now() + 90000, tour = v }
				need("Cup").see(v)
				S.version += 1
				need("Hud").draw(true)
			end)
			e:run(seconds)
			if as then
				x.shoot(c, as)
			end
		end
		if has(c, "offer-no") then
			press(c, "offer-no")
		end
		tell({}, 1.2, "tour_home")
		page(c, "tour", nil, 1.5, "tour_sign")
		tell({ solo = true, prize = { cups = 10, shadow = 1 } }, 1, "tour_solo")
		tell({ cup = true, prize = { cups = 75, shadow = 5, look = "cup" } }, 1, "tour_cup")
		tell({ state = "fight", round = 1, pairs = circle({ 1, 2, 3, 6 }, { 0, 2 }), solo = true }, 1.5, "tour_four")
		tell({ state = "sign" }, 0.3)
		client(c, function(need)
			need("Hud").open("tour")
		end)
		tell({ state = "fight", round = 1, pairs = circle({ 1, 2, 3, 4, 5, 6, 7, 8 }, { 0, 2, 0, 1 }) }, 1.5, "tour_eight")
		tell({ state = "fight", round = 1, pairs = circle({ 1, 2, 3, 4, 5, 6, 7, 8 }, { 1, 2, 1, 1 }) }, 0.42, "tour_move")
		e:run(1)
		tell({ state = "fight", round = 2, pairs = circle({ 1, 4, 5, 7 }, { 1, 2 }) }, 1.5)
		tell({ state = "fight", round = 3, pairs = circle({ 1, 7 }, { 1 }) }, 1.5, "tour_final")
		tell({ state = "done", round = 3, pairs = circle({ 1, 7 }, { 1 }), champ = "Den" }, 1.5, "tour_won")
		tell({ state = "done", round = 3, pairs = circle({ 1, 7 }, { 2 }), champ = "bober", kind = "ghost" }, 0.1)
		client(c, function(need)
			need("Cup").won({ kind = "tour", place = 2, cups = 12, shadow = 0 })
		end)
		e:run(1.5)
		x.shoot(c, "tour_ghost")
	elseif scene == "round" then -- общий раунд и живой вызов
		save(1)
		local c = join("Den", 1)
		home(c)
		local N = { "Den", "Kira_plays", "bober", "SleepyFox", "maxxx2014" }
		local function F(open: boolean): { any }
			local function v(n: number): number?
				return if open then n else nil
			end
			return {
				{ nick = "Kira_plays", ai = "gem", user = 7, p = if en then "shark with a fork" else "акула с вилкой", win = true, score = 180, votes = v(1) },
				{ nick = "Den", ai = "claw", user = 1, p = if en then "angry soup in a hat" else "злой борщ в шляпе", win = true, score = 150, votes = v(3) },
				{ nick = "bober", ai = "grok", user = 8, p = if en then "ninja cheese" else "сыр ниндзя", win = false, score = 60, votes = v(0) },
			}
		end
		local function tell(m: any, name: string)
			client(c, function(need)
				local S = need("State")
				local th = Themes.list[3]
				local v = { n = 3, key = th.key, text = th.text, state = "sign", till = S.now() + 12, names = N, users = { 1, 7, 8, 9, 10 }, ready = {}, pairs = {}, fighters = {}, top = { 1, 2, 3 }, voted = 0, max = 8 } :: any
				for k, y in m do
					v[k] = y
				end
				S.yard = { phase = "calm", till = S.now() + 180, party = v }
				need("Round").see(v)
				need("Round").check()
				need("Hud").draw(true)
			end)
			e:run(1)
			x.shoot(c, name)
		end
		tell({ names = {}, users = {} }, "round_home")
		client(c, function(need)
			need("Hud").open("round")
		end)
		tell({}, "round_sign")
		tell({ state = "write", ready = { 7 } }, "round_write")
		tell({ state = "write", ready = { 1, 7, 8 } }, "round_wait")
		tell({ state = "vote", fighters = F(false) }, "round_vote")
		client(c, function(need)
			need("Round").vote(1)
		end)
		tell({ state = "vote", fighters = F(false) }, "round_voted")
		tell({ state = "done", fighters = F(true), funny = 2 }, "round_done")
		client(c, function(need)
			need("Hud").back()
			need("Round").now = nil
			local S = need("State")
			S.yard = nil
			S.told("offer", { kind = "challenge", user = 9, nick = "Kira_plays", ai = "gem", till = S.now() + 10, link = true })
		end)
		e:run(1.5)
		x.shoot(c, "call")
	elseif scene == "rally" then -- созвать раунд, своя тема, гость без базы
		save(1)
		local c = join("Den", 1)
		home(c)
		local function call(at: number, n: number, page: any, arg: any, name: string)
			client(c, function(need)
				local S = need("State")
				S.yard = { phase = "calm", till = S.now() + 180, call = { at = S.now() + at, till = S.now() + 170, n = n } }
				need("Hud").draw(true)
				if page then
					need("Hud").open(page, arg)
				end
			end)
			e:run(1)
			x.shoot(c, name)
		end
		call(0, 4, nil, nil, "rally_home")
		call(75, 4, nil, nil, "rally_pause")
		call(0, 4, "round", nil, "rally_page")
		call(0, 1, "round", nil, "rally_alone")
		call(75, 4, "round", nil, "rally_wait")
		client(c, function(need)
			need("State").me.credits = { theme = 1 }
		end)
		call(0, 4, "round", "themes", "rally_themes")
		client(c, function(need)
			need("Round").key = Themes.list[3].key
		end)
		call(0, 4, "round", nil, "rally_chosen")
		client(c, function(need) -- раунд уже был: на странице его бойцы
			local S = need("State")
			S.me.credits = {}
			need("Round").past = { text = Themes.list[3].text, fighters = {
				{ p = if en then "shark with a fork" else "акула с вилкой", ai = "gem" }, { p = if en then "angry soup in a hat" else "злой борщ в шляпе", ai = "claw" }, { p = if en then "ninja cheese" else "сыр ниндзя", ai = "grok" },
			} }
		end)
		call(0, 4, "round", nil, "rally_past")
	elseif scene == "guest" then -- настоящий девятый игрок: восемь баз заняты
		for i = 2, 9 do
			save(i)
			join(`P{i}`, i)
		end
		save(1)
		local c = join("Den", 1)
		wait(c, "story", 30)
		eye(c, V.new(5, 9, -30), V.new(0, 4, 0))
		e:run(6)
		x.shoot(c, "guest_home")
		page(c, "guest", nil, nil, "guest_page")
	elseif scene == "toast" then -- тосты на базе, в меню, на странице с кошельком
		save(1)
		local c = join("Den", 1)
		home(c)
		e:run(8)
		local function toast(text: string, icon: string?, name: string)
			client(c, function(need)
				need("Toast").reset()
				need("Toast").say(need("State").tr(text, { n = 1240, name = need("State").tr("Неделя мелочи") }), icon)
			end)
			e:run(0.6)
			x.shoot(c, name)
		end
		toast("Новые слова недели: {name}", "star", "toast_base")
		for _, name in { "menu", "buy", "shop" } do
			client(c, function(need)
				need("Hud").open(name, if name == "buy" then "2-compute-2" else nil)
			end)
			toast(if name == "buy" then "Не хватает токенов: {n}" else "Новые слова недели: {name}", if name == "buy" then nil else "star", "toast_" .. name)
		end
	elseif scene == "strip" or scene == "teach" then -- бой новичка: ничего лишнего до своих рубежей; полоса общего раунда во время боя
		for i, n in if scene == "strip" then { 6 } else { 0, 8, 9, 11, 13 } do
			save(i, { fights = math.max(n, 1), wins = 1, gen = 2, rung = 0 })
			local c = join(`P{i}`, i)
			home(c)
			client(c, function(need)
				need("State").me.fights = n
			end)
			local function strip(name: string, more: any)
				if scene == "strip" then
					client(c, function(need)
						local S = need("State")
						local v = { n = 9, key = Themes.list[3].key, text = Themes.list[3].text, state = "sign", till = S.now() + 18, names = {}, users = {}, ready = {}, later = {}, pairs = {}, fighters = {}, top = {}, voted = 0, max = 8 } :: any
						for key, y in more do
							v[key] = y
						end
						S.yard = { phase = "calm", till = S.now() + 180, party = v }
						need("Round").see(v)
						need("Strip").step()
					end)
					e:run(0.5)
					x.shoot(c, name)
				end
			end
			c:click(x.Stage.button(c, "story"))
			e:run(20, function(): boolean
				return x.Stage.button(c, "prompt") ~= nil
			end)
			e:run(0.6)
			strip("strip_write", {})
			c:type(x.Stage.button(c, "prompt"), if en then "angry soup" else "злой борщ")
			c:click(x.Stage.button(c, "send"))
			e:run(30, function(): boolean
				return x.Stage.button(c, "order-hit") ~= nil
			end)
			e:run(0.4)
			if scene == "teach" then
				x.shoot(c, `teach_{n}`)
			end
			strip("strip_ask", {})
			strip("strip_wait", { later = { { user = i, nick = "Den" } } })
			strip("strip_more", { state = "write", later = { { user = i, nick = "Den" } }, more = true })
			e:leave(c)
			e:run(1)
		end
	elseif scene == "talk" then
		save(1, { credits = { bossword = 1, bossback = 2, rain = 1 } })
		local c = join("Den", 1)
		home(c)
		client(c, function(need)
			need("State").version += 0
		end)
		e:run(2.6)
		x.shoot(c, "talk")
		client(c, function(need)
			local S = need("State")
			S.yard = { phase = "boss", till = S.now() + 200, rain = { text = if en then "pickle" else "огурец", nick = "Kira", till = S.now() + 50 }, boss = { key = "captcha", name = "Капча", hp = 300, max = 500, weak = "Боится огня", round = 2, state = "fight", till = S.now() + 9, fighters = {}, down = { 1 }, word = nil } }
			S.me.busy = "boss"
			S.changed()
		end)
		e:run(0.6)
		x.shoot(c, "bossdown")
	elseif scene == "annex" then -- пристройки: страница и вид с Двора
		local all: any = { lights = true, tank = true, hangar = true, lab = true, terrace = true, masts = true }
		local five = table.clone(all)
		five.neon, five.club, five.pier, five.beacon, five.lab, five.vault = true, true, true, true, nil, true
		save(1, { floors = 4, rooms = {}, tokens = 23000 })
		save(2, { floors = 4, rooms = all })
		save(3, { floors = 5, rooms = five, ai = "gem" })
		local c = join("Den", 1)
		home(c)
		join("Kira", 2)
		join("Max", 3)
		e:run(4)
		page(c, "floor", nil, nil, "annex_floor")
		page(c, "rooms", nil, nil, "annex_page")
		client(c, function()
			local list = c.world.playerGui.proxy:FindFirstChild("List", true)
			list.CanvasPosition = x.Data.v2(720, 0)
		end)
		e:run(0.3)
		x.shoot(c, "annex_page2")
		client(c, function(need)
			need("Hud").back()
			need("State").screen = "none"
			need("Ui").show("Base", false)
		end)
		for _, v in { { "annex4", V.new(-34, 30, 14), V.new(-24, 24, 68) }, { "annex5", V.new(2, 36, 6), V.new(17, 30, 68) }, { "annex_wing", V.new(4, 34, 44), V.new(3, 30, 68) }, { "annex_roof", V.new(-10, 62, 40), V.new(-20, 46, 68) }, { "annex_low", V.new(0, 8, 20), V.new(4, 24, 68) } } :: { any } do
			client(c, function()
				eye(c, v[2], v[3])
			end)
			e:run(0.3)
			x.shoot(c, v[1])
		end
	elseif scene == "marks" then -- вехи, слова недели, облики и то, что вехи меняют на базе
		local Weeks = require("../../src/shared/data/Weeks") :: any
		local week = Weeks.at((e:serverTime() // 86400 + 3) // 7)
		local done = {}
		for i = 1, 3 do
			done[week.words[i].key] = true
		end
		save(1, { floors = 5, gen = 38, tokens = 23000, more = { weekly = { n = (e:serverTime() // 86400 + 3) // 7, done = done } } })
		save(2, { floors = 5, gen = 70, ai = "gem", guards = { "огненный дракон с мечом", "злой кот" } })
		save(3, { floors = 2, gen = 70, ai = "claw", guards = { "робот", "утка", "рыцарь", "банан" } })
		local c = join("Den", 1)
		home(c)
		join("Kira", 2)
		join("Max", 3)
		e:run(4)
		for _, name in { "menu", "marks", "words", "looks", "friends", "train" } do
			page(c, name, nil, nil, "marks_" .. name)
		end
		client(c, function(need)
			need("State").me.marks = { n = 9, have = {} }
		end)
		page(c, "marks", nil, nil, "marks_first")
		client(c, function(need)
			need("Hud").back()
			need("State").screen = "none"
			need("Ui").show("Base", false)
		end)
		for i, name in { "own", "gem", "claw" } do
			client(c, function()
				local at = x.need(c, "Places").plot(i)
				eye(c, (at * CF.new(10, 16, -58)).Position, (at * CF.new(0, 24, 0)).Position)
			end)
			e:run(1)
			x.shoot(c, "marks_base_" .. name)
			client(c, function()
				local at = x.need(c, "Places").plot(i)
				eye(c, (at * CF.new(2, 13, -27)).Position, (at * CF.new(4, 9, -9)).Position)
			end)
			e:run(1)
			x.shoot(c, "marks_near_" .. name)
		end
		client(c, function() -- как в бою: от базы ко Двору
			local at = x.need(c, "Places").ring(2)
			eye(c, (at * CF.new(0, 8, 22)).Position, (at * CF.new(0, 3, 0)).Position)
		end)
		e:run(1)
		x.shoot(c, "marks_ring")
	elseif scene == "room" then -- верстак вблизи: ядро ИИ, доска, предмет с плашкой
		save(1)
		local c = join("Den", 1)
		home(c)
		client(c, function(need)
			local at = x.need(c, "Places").plot(need("State").mine)
			eye(c, (at * CF.new(-1, 7.6, -3)).Position, (at * CF.new(-11, 6, -1.5)).Position)
		end)
		e:run(2)
		x.shoot(c, "room")
	elseif scene == "melee" then -- Свалка: созыв, две команды, ожидание, итог
		save(1)
		local c = join("Den", 1)
		home(c)
		local names = { "Den", "Kira_plays", "SleepyFox", "maxxx2014", "bober" }
		local base = { kind = "brawl", n = 3, key = Themes.list[3].key, text = Themes.list[3].text, state = "sign", names = names, users = { 1, 2, 3, 4, 5 }, ready = {}, later = {}, pairs = {}, fighters = {}, top = {}, voted = 0, max = 8 } :: any
		local function tell(name: string, more: any?, at: number?)
			client(c, function(need)
				local S = need("State")
				local v: any = nil
				if more then
					v = table.clone(base)
					v.till = S.now() + 12
					for key, y in more do
						v[key] = y
					end
				end
				S.yard = { phase = "calm", till = S.now() + 180, party = v, call = { at = S.now() + (at or 0), till = S.now() + 170, n = 4 } }
				need("Round").see(v)
				need("Round").check()
				need("Hud").open("round")
			end)
			e:run(1)
			x.shoot(c, name)
		end
		client(c, function(need)
			need("Round").mode = "brawl"
		end)
		tell("melee_call")
		tell("melee_sign", {})
		tell("melee_teams", { state = "write", ready = { 1, 3 }, side = { 1, 2, 1, 2, 1 } })
		local fighters = {}
		for i, p in if en then { "fire cat", "ice dragon", "space cat", "sleepy lion", "ninja cheese", "robot chef", "shark with a fork", "angry soup" } else { "огненный кот", "ледяной дракон", "кот космонавт", "сонный лев", "сыр ниндзя", "робот повар", "акула с вилкой", "злой борщ" } do
			fighters[i] = { nick = names[i] or `{if en then "Bot" else "Бот"} {i - 5}`, user = i, kind = if i > 5 then "bot" else nil, ai = ({ "claw", "gem", "deep", "grok", "gpd" })[i % 5 + 1], p = p, team = (i - 1) % 2 + 1, win = i % 2 == 1, dealt = i, down = i % 3 == 0 }
		end
		local done = { state = "done", win = 1, fighters = fighters, moment = { i = 3, n = 6, t = 1, ru = "Кот космонавт остался один против троих и устоял", en = "Space cat stood alone against three and held on" } }
		tell("melee_done", done)
		tell("melee_wait", done, 95)
	elseif scene == "extra" then -- карточка предложения, плакат, «Ещё попытка» на итоге
		save(1, { owns = {} })
		local c = join("Den", 1)
		home(c)
		e:run(8)
		local function offer(key: string, why: string, price: number, sec: number)
			client(c, function(need)
				need("State").me.owns[key] = nil
				need("State").told("offer", { kind = "good", key = key, why = why, price = price })
			end)
			e:run(sec)
		end
		offer("nightshift", "idle", 199, 3)
		x.shoot(c, "offer_night")
		press(c, "offer-no")
		client(c, function(need)
			need("State").me.goods.poster = { price = 49 }
		end)
		page(c, "shop", "poster", nil, "poster_buy")
		client(c, function(need)
			local S = need("State")
			S.me.credits.poster = 1
			need("Hud").open("poster")
			need("Hud").draw(true)
		end)
		e:run(0.6)
		c:type(has(c, "prompt"), if en then "ice dragon" else "ледяной дракон")
		e:run(0.4)
		x.shoot(c, "poster_write")
		client(c, function(need)
			need("Hud").back()
		end)
		e:run(0.5)
		press(c, "story")
		wait(c, "prompt", 14)
		e:run(1)
		c:type(has(c, "prompt"), if en then "angry soup" else "злой борщ")
		e:run(0.2)
		press(c, "send")
		-- настоящее поражение 1:2: дерёмся, пока не выйдет
		for try = 1, 12 do
			local lost, over = false, false
			e:run(260, function(): boolean
				client(c, function(need)
					local s, i = need("State").own()
					over = s ~= nil and s.state == "done" and need("Fight/Panels").kind == "done"
					lost = over and s.score[i] == 1 and s.score[3 - i] == 2
				end)
				local send = has(c, "send")
				if not over and send and send.proxy.AbsolutePosition.Y + send.proxy.AbsoluteSize.Y <= x.view.Y and e.t % 2 < 0.05 then
					local list = if en then { "angry soup", "sleepy frog", "paper cat" } else { "злой борщ", "сонная жаба", "бумажный кот" }
					c:type(has(c, "prompt"), list[math.random(#list)])
					press(c, "send")
				end
				return over
			end)
			if lost or try == 12 then
				print(`поражение 1:2: {lost}, боёв {try}`)
				break
			end
			e:run(0.8) -- плашка доезжает
			press(c, if has(c, "again") then "again" else "story")
			e:run(3)
		end
		client(c, function(need)
			need("State").me.retry = { left = 2 }
		end)
		offer("birthglitch", "glitch", 49, 0.1)
		offer("retry", "lose", 29, 0.7)
		x.shoot(c, "retry")
	elseif scene == "panels" then -- таблички боя по одной: победа, поражение, раунд, сбой, джейлбрейк, легенда, подпись, примета
		save(1)
		local c = join("Den", 1)
		home(c)
		press(c, "story")
		wait(c, "prompt", 14)
		e:run(1)
		c:type(has(c, "prompt"), if en then "angry soup" else "злой борщ")
		e:run(0.2)
		press(c, "send")
		wait(c, "order-hit", 40)
		e:run(0.4)
		client(c, function(need)
			need("Fight/Orders").clear()
			need("FightUi").step = function() end
		end)
		local function show(name: string, fn: (any, any, number, number, any) -> ())
			client(c, function(need)
				local Ui, P = need("Ui"), need("Fight/Panels")
				local W, H = Ui.size()
				P.close()
				need("Fight/Bars").show(not name:find("done"))
				fn(P, Ui.layer("Fight", 6), W, H, need)
			end)
			e:run(0.6)
			x.shoot(c, name)
		end
		local press3 = { again = function() end, next = function() end, share = function() end }
		local tip = { ru = "Попробуй огненного дракона: огонь топит лёд", en = "Try a fire dragon: fire melts ice" }
		show("done_win", function(P, r, W, H, need)
			local d = need("Arena").mine()
			d.m[if d.mine == 1 then "b" else "a"].dream = "снимок" -- соперника слепил ИИ: на его карточке «Пожаловаться»
			P.done(r, W, H, d, d.mine, { 2, 1 }, { by = "ko" }, press3)
		end)
		show("done_lose", function(P, r, W, H, need)
			P.done(r, W, H, need("Arena").mine(), 3 - need("Arena").mine().mine, { 1, 2 }, { by = "time", tip = tip }, press3)
		end)
		show("round_lose", function(P, r, W, H, need)
			P.round(r, W, H, need("Arena").mine(), 3 - need("Arena").mine().mine, { by = "time", tip = tip })
		end)
		show("glitch", function(P, r, W, H, need)
			P.glitch(r, W, H, "toaster", need("State").tr("Сбой у твоего бойца"), true, function() end)
		end)
		show("jailbreak", function(P, r, W, H)
			P.jail(r, W, H, { { key = "please", chance = 0.84 }, { key = "grandma", chance = 0.72 }, { key = "creator", chance = 0.41 } }, function() end, function() end)
		end)
		show("legend", function(P, r, W, H, need)
			P.legend(r, W, H, if en then "Boiling Soup Tsunami" else "Кипящее цунами борща", x.Data.Color3.fromHex("#ff7a3a"), 5)
			need("Fight/Shout").show(if en then "Slipper!" else "Тапок!", x.Data.Color3.fromHex("#62cdff"), -1)
			local d = need("Arena").mine()
			need("Fight/Words").float(need("Fight/Duel").body(d, 2, 0.9), "-18", "big", x.Data.Color3.fromHex("#e3202f"), nil)
			need("Fight/Words").float(need("Fight/Duel").body(d, 1, 0.9), if en then "Dodged!" else "Мимо!", "good", nil, nil)
		end)
		show("caption", function(_, r, _, _, need)
			local d = need("Arena").mine()
			need("Fight/Orders").cue(r, d, 3 - d.mine)
			need("Fight/Orders").step(d, 0.6, 844, 390, 0, 0.1)
			need("Fight/Caption").push(if en then "Fire beats ice" else "Огонь топит лёд", nil, true)
			need("Fight/Caption").step(0.1, false)
			need("Fight/Words").say("x", need("Fight/Duel").body(d, d.mine, 1.2), if en then "I am soup. Fear me." else "Я борщ. Бойся меня.", 5)
		end)
	elseif scene == "keys" then -- экранная клавиатура открыта
		save(1)
		local c = join("Den", 1)
		home(c)
		press(c, "story")
		wait(c, "prompt", 14)
		e:run(1)
		x.shoot(c, "write")
		typing = true
		c:type(has(c, "prompt"), if en then "huge ice bear" else "огромный ледяной медведь")
		e:run(0.6)
		x.shoot(c, "board")
		press(c, "send")
		e:run(0.7)
		x.shoot(c, "sent")
	end
	if #e.errors > 0 then
		print(x.Stage.errors(e))
	end
	for _, l in e.log do
		if l.kind == "warn" then
			print("warn: " .. tostring(l.text))
		end
	end
	local _ = V, CF, eye
end
