--!strict
-- Что игрок может сделать: выбрать ИИ, написать промпт, прокачать, взять заказ, встать в очередь. Клиенту не верим ни в чём.
local AnalyticsService = game:GetService("AnalyticsService")

local Config = require("@game/ReplicatedStorage/Shared/Config")
local Data = require("./Data")
local Desk = require("./Desk")
local Duel = require("./Duel")
local Fights = require("./Fights")
local Forge = require("./Forge")
local Net = require("@game/ReplicatedStorage/Shared/Net")
local Numbers = require("@game/ReplicatedStorage/Shared/data/Numbers") :: any
local Places = require("@game/ReplicatedStorage/Shared/Places")
local Recipe = require("@game/ReplicatedStorage/Shared/Recipe")
local Rivals = require("@game/ReplicatedStorage/Shared/Rivals")
local Rules = require("@game/ReplicatedStorage/Shared/core/Rules")
local Say = require("@game/ReplicatedStorage/Shared/Say")
local Shop = require("./Shop")
local Text = require("@game/ReplicatedStorage/Shared/core/Text")
local Work = require("@game/ReplicatedStorage/Shared/core/Work")

local Game = {}
type Ctx = { player: Player, seat: Desk.Seat, p: Data.Profile }

local function tell(player: Player, kind: string, ...: any)
	Net.get("Tell"):FireClient(player, kind, ...)
end
local function toast(player: Player, text: string, args: any?)
	tell(player, "toast", text, args)
end
-- первые шаги новичка: где люди уходят
local function step(player: Player, n: number, name: string)
	pcall(function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, n, name)
	end)
end

-- Чистые и пропущенные фильтром слова или nil: тогда игрок уже знает почему.
local function prompt(player: Player, raw: any, limit: number, most: number): string?
	local text = Text.clean(raw, limit)
	local n = #Text.words(text)
	if n == 0 then
		toast(player, "Промпт пустой: напиши, кого создать.")
		return nil
	elseif n > most then
		toast(player, "Контекст переполнен, убери слов: {n}", { n = n - most })
		return nil
	end
	local clean = Forge.filter(player, text)
	if not clean then
		toast(player, "Roblox не пропустил этот промпт. Напиши иначе.")
	end
	return clean
end

local function fightOver(c: Ctx, mine: Recipe.Recipe, foe: Recipe.Recipe, daily: boolean, level: number, win: boolean)
	local player, p = c.player, c.p
	if Desk.seats[player] ~= c.seat then
		return -- уже вышел
	end
	local gain = Config.fightPay(win, level)
	local today = Work.day(os.time())
	if daily and win then
		p.streak = if p.day == today - 1 then p.streak + 1 else 1
		p.day = today
		gain = Config.dailyPay(p.streak)
	end
	gain = math.floor(gain * Config.bonus(p.version))
	p.coins += gain
	p.fights += 1
	p.wins += if win then 1 else 0
	if p.fights == 1 then
		step(player, 4, "first fight over")
	end
	if not daily then
		p.seen = if win then -1 else p.rung
		p.rung += if win then 1 else 0
	end
	Desk.remember(player, mine, win)
	c.seat.busy = nil
	Desk.me(player)
	tell(player, "result", { win = win, gain = gain, daily = daily, foe = foe, mine = mine, streak = p.streak })
end

local ACTIONS: { [string]: (c: Ctx, ...any) -> () } = {}

ACTIONS.pick = function(c: Ctx, ai: any)
	if (ai == "gpd" or ai == "claw") and not c.seat.busy then
		if not c.p.ai then
			step(c.player, 2, "picked an AI")
		end
		c.p.ai = ai
		Data.touch(c.player)
		Desk.me(c.player)
	end
end

ACTIONS.make = function(c: Ctx, raw: any, daily: any)
	local player, p, seat = c.player, c.p, c.seat
	if seat.busy or not p.ai then
		return
	end
	seat.busy = "forge" -- пока спрашиваем фильтр, второго боя не начать
	local text = prompt(player, raw, Config.promptLimit, Desk.words(player))
	local day = daily == true
	local index, task_ = Work.daily(Work.day(os.time()))
	if text and day and (p.day == Work.day(os.time()) or not Work.fits(index, text)) then
		toast(player, if p.day == Work.day(os.time()) then "Новое задание будет завтра." else task_.hint)
		text = nil
	end
	if not text then
		seat.busy = nil
		Desk.me(player)
		return
	end
	local hint = Forge.hint(text)
	if Desk.seats[player] ~= seat then
		return
	end
	if p.fights == 0 then
		step(player, 3, "first prompt")
	end
	local mine: Recipe.Recipe = { prompt = text, hint = hint, ai = p.ai, size = p.up.size, training = p.up.training, patches = Rules.value("gpu", p.up.gpu), seed = math.random(1, 2 ^ 30), nick = Desk.nick(player), user = player.UserId }
	local rival = if day then Rivals.daily(task_.foe, p.up.size) else Rivals.at(p.rung)
	local foeText = Say.to(seat.lang, rival.prompt)
	local foe: Recipe.Recipe = { prompt = foeText, ai = rival.ai, size = rival.level, training = math.min(4, rival.level + 1), patches = 1, seed = p.rung * 31 + 5, edge = rival.edge, tune = rival.tune, nick = Say.to(seat.lang, rival.nick), bot = true }
	Desk.busy(player, "fight")
	Fights.start(seat.base, mine, foe, if day then "daily" else "rival", Say.to(seat.lang, rival.patch), function(win)
		fightOver(c, mine, foe, day, rival.level, win == 1)
	end)
end

ACTIONS.patch = function(c: Ctx, raw: any)
	if Fights.canPatch(c.player) then
		local text = prompt(c.player, raw, Config.patchLimit, 12)
		if text and not Fights.patch(c.player, text) then
			toast(c.player, "Видеокарты заняты")
		end
	end
end

ACTIONS.up = function(c: Ctx, line: any)
	local p = c.p
	local u = if type(line) == "string" then Numbers.upgrades[line] else nil
	if not u then
		return
	end
	local level = (p.up :: any)[line]
	local cost = u.cost[level + 2]
	if cost and p.coins >= cost then
		p.coins -= cost;
		(p.up :: any)[line] = level + 1
		Data.touch(c.player)
		Desk.me(c.player)
		step(c.player, 5, "first upgrade")
	end
end

-- Новая версия: прокачка с нуля, зато токенов навсегда больше и ИИ выглядит старше.
ACTIONS.version = function(c: Ctx)
	local p = c.p
	if c.seat.busy or p.up.context + p.up.size + p.up.training + p.up.gpu < 16 then
		return
	end
	p.version += 1
	p.up = { context = 0, size = 0, training = 0, gpu = 0 }
	Data.touch(c.player)
	Desk.me(c.player)
	tell(c.player, "version", p.version)
end

ACTIONS.work = function(c: Ctx)
	if c.seat.busy or not c.p.ai then
		return
	end
	local seed = math.random(1, 2 ^ 30)
	c.seat.work = { seed = seed, up = table.clone(c.p.up), at = workspace:GetServerTimeNow() }
	Desk.busy(c.player, "work")
	tell(c.player, "work", seed, c.seat.work.up)
end

-- Игрок присылает шлепки и ответы с номером шага, сервер проигрывает заказ сам и платит по своему счёту.
ACTIONS.done = function(c: Ctx, log: any)
	local w = c.seat.work
	if c.seat.busy ~= "work" or not w or type(log) ~= "table" or #log > 400 then
		return
	end
	local W = Work.new(w.seed, w.up)
	local i, spent = 1, workspace:GetServerTimeNow() - w.at
	while not W.over and W.tick < 1500 do
		while log[i] and type(log[i]) == "table" and log[i][1] == W.tick do
			local e = log[i]
			if e[2] == "a" then
				Work.answer(W, if e[3] == 2 then 2 else 1)
			elseif type(e[2]) == "number" and type(e[3]) == "number" then
				Work.slap(W, e[2], e[3], if e[4] == true then 1.35 else 1)
			end
			i += 1
		end
		Work.step(W)
	end
	if spent < W.t - 2 then
		return -- столько шлепков раньше времени не бывает
	end
	local stars, tokens = Work.pay(W)
	tokens = math.floor(tokens * Config.bonus(c.p.version) * (if Shop.has(c.player, "plus") then 2 else 1))
	c.p.coins += tokens
	c.p.orders += 1
	c.seat.work = nil
	Data.touch(c.player)
	Desk.busy(c.player, nil)
	tell(c.player, "paid", { stars = stars, tokens = tokens, hit = W.hit, eaten = W.eaten, order = W.order })
end
ACTIONS.quit = function(c: Ctx)
	if c.seat.busy == "work" then
		c.seat.work = nil
		Desk.busy(c.player, nil)
	end
end

ACTIONS.queue = function(c: Ctx, on: any)
	if on == true then
		Duel.enter(c.player)
		step(c.player, 6, "entered a duel")
	else
		Duel.exit(c.player)
		if c.seat.busy == "duel" then
			Desk.busy(c.player, nil)
		end
	end
end
ACTIONS.write = function(c: Ctx, raw: any)
	if Duel.writing(c.player) then
		local text = prompt(c.player, raw, Config.promptLimit, Config.duel.words + (if c.p.ai == "claw" then 2 else 0))
		if text then
			Duel.write(c.player, text, Forge.hint(text))
		end
	end
end
ACTIONS.guess = function(c: Ctx, who: any)
	if who == 1 or who == 2 then
		Duel.guess(c.player, who)
	end
end

ACTIONS.buy = function(c: Ctx, key: any)
	if type(key) == "string" then
		Shop.buy(c.player, key)
	end
end
local LOOKS: { [string]: { { any } } } = { skin = Config.skins, board = Config.boards, cheer = Config.cheers } :: any
ACTIONS.look = function(c: Ctx, kind: any, key: any)
	local list: any = if type(kind) == "string" then LOOKS[kind] else nil
	if list and (key == "own" or Shop.has(c.player, kind .. "s")) then
		for _, x in list do
			if x.key == key then
				(c.p :: any)[kind] = key
				Data.touch(c.player)
				Desk.me(c.player)
			end
		end
	end
end

-- Не больше стольких просьб в секунду от одного игрока.
local RATE, BURST = 8, 20
local tokens: { [Player]: { left: number, at: number } } = {}
local function allowed(player: Player): boolean
	local t = os.clock()
	local b = tokens[player] or { left = BURST, at = t }
	tokens[player] = b
	b.left = math.min(BURST, b.left + (t - b.at) * RATE)
	b.at = t
	if b.left < 1 then
		return false
	end
	b.left -= 1
	return true
end

function Game.join(player: Player)
	local seat = Desk.join(player)
	if not seat then
		return
	end
	player.CharacterAdded:Connect(function(character)
		task.wait()
		if Desk.seats[player] == seat and character.Parent then
			character:PivotTo(Places.spawn(seat.base))
		end
	end)
	local lang = player.LocaleId:sub(1, 2):lower()
	seat.lang = if Say.russian(lang) then "ru" else "en"
	local p = Data.load(player)
	if Desk.seats[player] ~= seat then
		return
	end
	Shop.load(player)
	seat.ready = true
	if p.fights == 0 and not p.ai then
		step(player, 1, "joined")
	end
	Desk.me(player)
	Desk.greet(player)
	Fights.greet(player)
end
function Game.leave(player: Player)
	Duel.exit(player)
	local seat = Desk.seats[player]
	if seat then
		local f = Fights.at(seat.base)
		if f and f.m.a.user == player.UserId and f.m.kind ~= "duel" then
			Fights.stop(f.m.id)
		end
	end
	Desk.leave(player)
	Shop.forget(player)
	tokens[player] = nil
	Data.leave(player)
end

function Game.start()
	Shop.onChange = Desk.me
	Net.get("Do").OnServerEvent:Connect(function(player: Player, action: any, ...: any)
		local seat, p = Desk.seats[player], Data.get(player)
		local fn = if type(action) == "string" then ACTIONS[action] else nil
		if fn and seat and seat.ready and p and allowed(player) then
			fn({ player = player, seat = seat, p = p }, ...)
		end
	end)
end

return Game
