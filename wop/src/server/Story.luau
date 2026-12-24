--!strict
-- Бои с ботами: первый бой новичка, лестница, утренний боец и задание дня.
local Economy = require("@game/ReplicatedStorage/Shared/core/Economy")
local Fight = require("@game/ReplicatedStorage/Shared/core/Fight")
local Lexicon = require("@game/ReplicatedStorage/Shared/core/Lexicon") :: any
local Puzzles = require("@game/ReplicatedStorage/Shared/data/Puzzles")
local Ladder = require("@game/ReplicatedStorage/Shared/data/Story")
local Types = require("@game/ReplicatedStorage/Shared/Types")

local Actions = require("./Actions")
local Bout = require("./Bout")
local Match = require("./Match")
local Night = require("./Night")
local Queue = require("./Queue")
local Seat = require("./Seat")
local Store = require("./Store")
local Train = require("./Train")

local Story = {}
Story.DAILY = 5 -- поколение, с которого открыто задание дня
type Seed = (m: Types.Match) -> number

-- Первый бой: зерно, при котором после второй стычки игроку выпадает «Великан», а врагу ничего.
function Story.giant(m: Types.Match): number
	local x: any = table.clone(m)
	for _ = 1, 3000 do
		x.seed = math.random(1, 2 ^ 30)
		local F = Fight.new(x)
		for _ = 1, 3 do
			local b = Fight.beat(F)
			if b.kind == "glitch" then
				local g = b.glitch :: any
				if #g == 1 and g[1].key == "giant" and g[1].who == 1 then
					return x.seed
				end
				break
			end
			Fight.go(F, { { order = "hit" }, {} })
		end
	end
	return m.seed
end

local function words(pairs_: { { string } }, lang: string): { string }
	local out = {}
	for i, p in pairs_ do
		out[i] = p[if lang == "ru" then 1 else 2]
	end
	return out
end

local function tutorial(player: Player, seat: Seat.Seat)
	local boss = Ladder.chapters[1].list[6]
	Match.begin({
		kind = "tutorial", place = seat.plot, best = 1, plain = true, write = 45, teach = Bout.teach(0), seed = Story.giant,
		sides = { Queue.me(player), { nick = boss.nick, ai = boss.ai, bot = true, prompts = words(boss.prompts, seat.lang), power = 0.7, skill = 0 } },
		again = function()
			Story.play(player)
		end,
	})
end

-- ЕДИНАЯ дерётся тем, что игрок писал чаще всего.
function Story.mirror(p: Store.Profile, spare: { string }): { string }
	local list = table.clone(p.album)
	table.sort(list, function(a: any, b: any)
		return a.n > b.n or a.n == b.n and a.p < b.p
	end)
	local out = {}
	for i = 1, 3 do
		out[i] = if list[i] then list[i].p else spare[i]
	end
	return out
end

-- Лестница трудна умом бота, а не силой: до 0,6 — обычный игрок, который всё лучше читает замахи; выше всё чаще думает как сильный (core/Mind). k 0…1
function Story.skill(k: number): number
	return 0.05 + 0.95 * k
end

local function climb(player: Player, seat: Seat.Seat, p: Store.Profile)
	local r = Ladder.at(p.rung)
	local k = (r.n - 1) / (#Ladder.rungs - 1)
	local prompts = words(r.prompts, seat.lang)
	if r.key == "one" then
		prompts = Story.mirror(p, prompts)
	end
	local rung = p.rung
	Match.begin({
		kind = "story", place = seat.plot, rung = r.n, teach = Bout.teach(p.fights), jail = Night.own(player), own = true, best = if p.fights < 3 then 1 else 2,
		sides = { Queue.me(player), { nick = r.nick, ai = r.ai, bot = true, prompts = prompts, power = math.min(1, 0.85 + 0.45 * k), skill = Story.skill(k) } },
		over = function(_, _, won)
			if not won or p.rung ~= rung or rung >= #Ladder.rungs then -- лестница пройдена: дальше бои только за токены
				return nil
			end
			p.rung += 1
			if r.boss then
				p.story += 1
				p.shadow += 1
				return { page = r.ch, shadow = 1 }
			end
			return nil
		end,
		again = function()
			Story.play(player)
		end,
	})
end

-- Утро: ткань слетела, новый боец с ночным словом. Соперник — тот, кого уже побеждал.
local function morning(player: Player, seat: Seat.Seat, p: Store.Profile, word: string)
	local foe = Queue.bot(seat.lang, math.clamp((p.rung - 4) / 40, 0, 1))
	foe.power, foe.skill = 0.9, 0.2
	Match.begin({
		kind = "story", place = seat.plot, best = 1, plain = true, teach = Bout.teach(p.fights),
		sides = { { player = player, nick = Seat.nick(player), ai = p.ai or "gpd", fill = word } :: any, foe },
		over = function()
			Train.woke(player)
			return { wake = word }
		end,
		again = function()
			Story.play(player)
		end,
	})
end

function Story.play(player: Player)
	local seat, p = Seat.of(player), Store.get(player)
	if not seat or not p or not p.ai or seat.busy or Queue.invited(player) then
		return
	end
	local word = Train.waking(player)
	if p.fights == 0 then
		tutorial(player, seat)
	elseif word then
		morning(player, seat, p, word)
	else
		climb(player, seat, p)
	end
end

------------------------------------------------------------------------- задание дня

-- Чем решили другие: слово-тело → сколько раз. Копим и раз в минуту складываем в общее.
type Solved = { day: number, all: { [string]: number }, new: { [string]: number }, read: number }
local solved: Solved = { day = 0, all = {}, new = {}, read = 0 }

local function today(): number
	local d = Economy.day(workspace:GetServerTimeNow())
	if solved.day ~= d then
		solved = { day = d, all = {}, new = {}, read = 0 }
	end
	return d
end
local function answer(prompt: string): any
	today()
	local ok, main = pcall(function()
		return Lexicon.parse(prompt).main
	end)
	local key = if ok and main then main.id else nil
	if not key then
		return { rare = true, n = 1 }
	end
	solved.new[key] = (solved.new[key] or 0) + 1
	local list, total = {}, 0
	for _, t in { solved.all, solved.new } do
		for w, n in t do
			total += n
			local at = nil
			for _, x in list do
				at = if x.w == w then x else at
			end
			if at then
				at.n += n
			else
				table.insert(list, { w = w, n = n })
			end
		end
	end
	table.sort(list, function(a: any, b: any)
		return a.n > b.n or a.n == b.n and a.w < b.w
	end)
	local top, mine = {}, 0
	for i, x in list do
		if i <= 3 then
			top[i] = x.w
		end
		mine = if x.w == key then x.n else mine
	end
	return { top = top, rarest = list[#list].w, n = mine, all = total, rare = mine <= math.max(1, total * 0.02) }
end

local function daily(c: Actions.Ctx)
	local player, p, seat = c.player, c.p, c.seat
	if seat.busy or not p.ai then
		return
	elseif p.gen < Story.DAILY then
		Seat.toast(player, "Задание дня откроется на поколении {n}.", { n = Story.DAILY })
		return
	end
	local d = today()
	if p.daily.day == d then
		Seat.toast(player, "Сегодняшнее задание решено. Новое — завтра.")
		return
	end
	local puzzle = Puzzles.today(d)
	local at = if seat.lang == "ru" then 1 else 2
	Match.begin({
		kind = "daily", place = seat.plot, best = 1, plain = true, teach = Bout.teach(p.fights), rule = { ask = puzzle.ask, text = puzzle.hint, samples = { puzzle.sample } },
		sides = { Queue.me(player), { nick = "Задание дня", ai = "deep", bot = true, prompts = { puzzle.foe[at] }, skill = 0.25 } },
		over = function(x, i, won)
			if not won then
				return nil
			end
			p.daily.day = d
			Seat.did(player, "puzzle")
			return { solved = answer(x.sides[i].last) }
		end,
		again = function() -- решено — второй раз не за чем
			local s, q = Seat.of(player), Store.get(player)
			if s and q then
				daily({ player = player, seat = s, p = q })
			end
		end,
	})
end

function Story.step(now: number)
	local d = today()
	if now < solved.read then
		return
	end
	solved.read = now + 60
	local mine, new = solved, solved.new
	mine.new = {}
	local store = Store.open("WoP_daily")
	local ok, all = pcall(function()
		if not store then
			return nil
		elseif not next(new) then
			return store:GetAsync(`d{d}`) :: any
		end
		return store:UpdateAsync(`d{d}`, function(old: any)
			local sum = if type(old) == "table" then old else {}
			for w, n in new do
				sum[w] = (tonumber(sum[w]) or 0) + n
			end
			return sum
		end) :: any
	end)
	if ok and type(all) == "table" then
		mine.all = all
	else
		for w, n in new do -- не записалось: вернуть на место
			mine.new[w] = (mine.new[w] or 0) + n
		end
	end
end

function Story.start()
	Actions.on("story", function(c)
		Story.play(c.player)
	end)
	Actions.on("daily", daily)
end

return Story
