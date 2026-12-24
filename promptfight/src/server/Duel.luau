--!strict
-- Бой с живыми: до двух побед, у обоих поровну слов и уровней, промпты видно после раунда. Никого нет — против тебя бот.
local Config = require("@game/ReplicatedStorage/Shared/Config")
local Data = require("./Data")
local Desk = require("./Desk")
local Fights = require("./Fights")
local Numbers = require("@game/ReplicatedStorage/Shared/data/Numbers") :: any
local Recipe = require("@game/ReplicatedStorage/Shared/Recipe")
local Say = require("@game/ReplicatedStorage/Shared/Say")
local Net = require("@game/ReplicatedStorage/Shared/Net")

type Side = { player: Player?, nick: string, ai: string, text: string?, hint: string?, wins: number, last: string?, gone: boolean }
type Duel = { sides: { Side }, place: number, round: number, state: string, till: number, guesses: { [Player]: number }, bots: { string } }

local Duel = {}
local queue: { Player } = {}
local running: { [Player]: Duel } = {}
local central: Duel? = nil

local BOT_PROMPTS = { "злой гигантский хомяк", "ледяной рыцарь с мечом", "огненная пицца", "робот кот", "дракон с пушкой", "торнадо из уток", "единорог ниндзя", "танк с крыльями", "ядовитый гриб король", "золотая акула", "бабушка на танке", "скелет пират", "молния и туча", "кракен в короне", "железный медведь", "призрачный поезд" }

local function now(): number
	return workspace:GetServerTimeNow()
end

local function stage(d: Duel)
	local guess = { 0, 0 }
	for _, who in d.guesses do
		guess[who] += 1
	end
	local sides = {}
	for i, s in d.sides do
		sides[i] = { nick = s.nick, ai = s.ai, wins = s.wins, last = s.last or false, ready = s.text ~= nil, user = if s.player then s.player.UserId else 0 }
	end
	local view = { place = d.place, round = d.round, state = d.state, till = d.till, sides = sides, guess = guess, words = Config.duel.words }
	if d.place == 0 then
		Desk.stage = view
		Desk.touch()
	end
	for _, s in d.sides do
		if s.player and not s.gone then
			Net.get("Tell"):FireClient(s.player, "duel", view)
		end
	end
end

local function finish(d: Duel, win: number)
	d.state = "end"
	local bot = d.sides[1].player == nil or d.sides[2].player == nil
	for i, s in d.sides do
		local player = s.player
		if player and running[player] == d then
			running[player] = nil
			local p = Data.get(player)
			if p and not s.gone then
				local won = i == win
				local pay = Config.duelPay
				local gain = math.floor((if bot then (if won then pay.botWin else pay.botLose) else (if won then pay.win else pay.lose)) * Config.bonus(p.version))
				local cups = if bot then (if won then Config.cups.bot else 0) else (if won then Config.cups.win else Config.cups.lose)
				p.coins += gain
				cups = math.max(-p.cups, cups)
				p.cups += cups
				Data.touch(player)
				Desk.busy(player, nil)
				Net.get("Tell"):FireClient(player, "duelover", { win = won, gain = gain, cups = cups, left = d.sides[3 - i].gone, foe = d.sides[3 - i].nick, score = { s.wins, d.sides[3 - i].wins } })
			end
		end
	end
	if central == d then
		central = nil
		Desk.stage = nil
		Desk.touch()
	end
end

local function leftOne(d: Duel): number?
	for i, s in d.sides do
		if s.gone then
			return 3 - i
		end
	end
	return nil
end

local function run(d: Duel)
	while true do
		local out = leftOne(d)
		if out then
			finish(d, out)
			return
		end
		d.round += 1
		d.state, d.till, d.guesses = "write", now() + Config.duel.write, {}
		for _, s in d.sides do
			s.text, s.hint = nil, nil
			if not s.player then
				s.text = table.remove(d.bots, math.random(#d.bots)) or "кот"
			end
		end
		stage(d)
		while now() < d.till and not leftOne(d) do
			if d.sides[1].text and d.sides[2].text then
				break
			end
			task.wait(0.1)
		end
		if leftOne(d) then
			continue
		end
		local recipes: { Recipe.Recipe } = {}
		for i, s in d.sides do
			-- промолчал — дерётся прошлый боец, а в первый раз сонный кот
			local text = s.text or s.last or (if s.player and Desk.seats[s.player] then Say.to(Desk.seats[s.player].lang, "сонный кот") else "сонный кот")
			s.text = text
			recipes[i] = { prompt = text, hint = s.hint, ai = s.ai, size = Config.duel.level, training = Config.duel.level, patches = Config.duel.patches, seed = math.random(1, 2 ^ 30), nick = s.nick, user = if s.player then s.player.UserId else nil, bot = s.player == nil }
		end
		d.state = "fight"
		stage(d)
		local won = 0
		local bot = d.sides[2].player == nil
		Fights.start(d.place, recipes[1], recipes[2], "duel", if bot then ({ "щит", "ракета", "лечение", "быстрее" })[math.random(4)] else nil, function(win)
			won = win
		end)
		local limit = now() + 90
		while won == 0 and now() < limit and not leftOne(d) do
			task.wait(0.1)
		end
		if leftOne(d) then
			local f = Fights.at(d.place)
			if f then
				Fights.stop(f.m.id)
			end
			continue
		end
		won = math.max(1, won)
		d.sides[won].wins += 1
		for i, s in d.sides do
			s.last = s.text
			if s.player then
				local p = Data.get(s.player)
				if p then
					p.fights += 1
					p.wins += if i == won then 1 else 0
				end
				Desk.remember(s.player, recipes[i], i == won)
			end
		end
		for player, who in d.guesses do
			local p = Data.get(player)
			if p and who == won then
				p.coins += Config.duelPay.guess
				Data.touch(player)
				Desk.me(player)
				Net.get("Tell"):FireClient(player, "toast", "Угадал: +{n} токенов", { n = Config.duelPay.guess })
			end
		end
		if d.sides[won].wins >= Config.duel.wins then
			finish(d, won)
			return
		end
		d.state, d.till = "look", now() + Config.duel.look
		stage(d)
		while now() < d.till and not leftOne(d) do
			task.wait(0.1)
		end
	end
end

local function side(player: Player): Side
	return { player = player, nick = Desk.nick(player), ai = (Data.get(player) :: Data.Profile).ai :: string, text = nil, hint = nil, wins = 0, last = nil, gone = false }
end

local function begin(a: Player, b: Player?)
	local bots = {}
	local lang = Desk.seats[a].lang
	for _, p in BOT_PROMPTS do
		table.insert(bots, Say.to(lang, p))
	end
	local other: Side? = nil
	if b then
		other = side(b)
	else
		local r = Numbers.rivals[math.random(#Numbers.rivals)]
		other = { player = nil, nick = Say.to(lang, r.nick), ai = r.ai, text = nil, hint = nil, wins = 0, last = nil, gone = false } :: any
	end
	-- большая клавиатура занята — дерутся за ноутбуком первого
	local d: Duel = { sides = { side(a), other } :: { Side }, place = if central then Desk.seats[a].base else 0, round = 0, state = "write", till = 0, guesses = {}, bots = bots }
	if d.place == 0 then
		central = d
	end
	for _, s in d.sides do
		if s.player then
			running[s.player] = d
			Desk.seats[s.player].queued = nil
			Desk.busy(s.player, "duel")
		end
	end
	task.spawn(run, d)
end

function Duel.enter(player: Player)
	local s, p = Desk.seats[player], Data.get(player)
	if not s or not p or not p.ai or s.busy or s.queued then
		return
	end
	s.queued = now()
	table.insert(queue, player)
	Desk.me(player)
end
function Duel.exit(player: Player)
	local i = table.find(queue, player)
	if i then
		table.remove(queue, i)
	end
	local s = Desk.seats[player]
	if s and s.queued then
		s.queued = nil
		Desk.me(player)
	end
	local d = running[player]
	if d then
		for _, x in d.sides do
			if x.player == player then
				x.gone = true
			end
		end
		running[player] = nil
	end
end

-- Сдал промпт на этот раунд. false — поздно или не тот раунд.
function Duel.write(player: Player, text: string, hint: string?): boolean
	local d = running[player]
	if not d or d.state ~= "write" then
		return false
	end
	for _, s in d.sides do
		if s.player == player and not s.text then
			s.text, s.hint = text, hint
			stage(d)
			return true
		end
	end
	return false
end
function Duel.writing(player: Player): boolean
	local d = running[player]
	return d ~= nil and d.state == "write"
end

function Duel.guess(player: Player, who: number)
	local d = central
	if d and not running[player] and d.guesses[player] == nil and (d.state == "write" or d.state == "fight") then
		local f = Fights.at(0)
		if d.state == "fight" and (not f or now() > f.m.start) then
			return -- угадывать можно, пока не начали бить
		end
		d.guesses[player] = who
		stage(d)
	end
end

function Duel.step()
	-- заняты другим делом — в очереди не стоят
	for i = #queue, 1, -1 do
		local s = Desk.seats[queue[i]]
		if not s or s.busy then
			if s then
				s.queued = nil
			end
			table.remove(queue, i)
		end
	end
	if #queue >= 2 then
		local a, b = table.remove(queue, 1) :: Player, table.remove(queue, 1) :: Player
		begin(a, b)
	elseif queue[1] then
		local s = Desk.seats[queue[1]]
		if now() - (s.queued :: number) > Config.duel.wait then
			begin(table.remove(queue, 1) :: Player, nil)
		end
	end
end

return Duel
