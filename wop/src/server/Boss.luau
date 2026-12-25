--!strict
-- Босс Двора: три минуты все пишут вместе. Раунд 25 секунд: 15 на промпт, 10 на удары. Попал в слабость — вдвое, новый боец — на четверть больше, повтор — вполовину.
-- Здоровье растёт с каждым, кто пришёл драться. Состояния: gather (ждём площадку), write, fight, won, lost.
local Ask = require("@game/ReplicatedStorage/Shared/core/Ask")
local Bosses = require("@game/ReplicatedStorage/Shared/data/Bosses")
local Config = require("@game/ReplicatedStorage/Shared/Config")
local Cycle = require("@game/ReplicatedStorage/Shared/core/Cycle")
local Economy = require("@game/ReplicatedStorage/Shared/core/Economy")
local Public = require("@game/ReplicatedStorage/Shared/core/Public")
local Text = require("@game/ReplicatedStorage/Shared/core/Text")
local Types = require("@game/ReplicatedStorage/Shared/Types")

local Base = require("./Base")
local Bout = require("./Bout")
local Daily = require("./Daily")
local Dream = require("./Dream")
local Filter = require("./Filter")
local Goals = require("./Goals")
local Match = require("./Match")
local Seat = require("./Seat")
local Store = require("./Store")

export type Hit = { user: number, nick: string, p: string, d: number, t: number, weak: boolean, fresh: boolean, again: boolean } -- t: секунд от начала ударов
type Fighter = { player: Player, dealt: number, best: number, text: string?, recipe: Types.Recipe?, down: number, hp: number, checking: boolean, words: number } -- down: до какого раунда лежит; hp: сколько здоровья добавил боссу

local Boss = {}
Boss.WRITE, Boss.FIGHT, Boss.PER, Boss.HIT = 15, 10, 650, 100
Boss.view = nil :: any
Boss.stop = 0 -- когда бой с боссом кончится
Boss.touch = function() end -- ставит Yard
local on = false
local crew: { [Player]: Fighter } = {}
local bodies: { [string]: number } = {} -- кем уже били в этом бою

local function now(): number
	return workspace:GetServerTimeNow()
end
local function size(): number
	local n = 0
	for _ in crew do
		n += 1
	end
	return n
end

-- Сила удара — чистая функция: её же показываем игроку по частям.
function Boss.damage(weak: Ask.Ask, text: string, used: number): (number, boolean)
	local hit = Ask.fits(weak, text)
	local d = Boss.HIT * (if hit then 2 else 1) * (if used == 0 then 1.25 elseif used == 1 then 0.5 else 0.3) * (if #Text.words(text) >= 3 then 1.1 else 1)
	return math.floor(d + 0.5), hit
end

local function grow(f: Fighter) -- пришёл новый: боссу прибавилось здоровья
	if f.hp == 0 and Boss.view then
		-- пришёл к середине — и здоровья добавил меньше: один новый боец в раунд валит босса и без его слабости
		local left = (Boss.stop - now()) / (Boss.WRITE + Boss.FIGHT) + 1
		f.hp = math.floor(Boss.PER * math.clamp(left / 6, 0.2, 1) / 10) * 10
		Boss.view.max += f.hp
		Boss.view.hp += f.hp
	end
end
function Boss.awake(): boolean
	return on and Boss.view ~= nil
end
function Boss.isDown(player: Player): boolean
	local f = crew[player]
	return on and f ~= nil and f.down >= Boss.view.round
end
local function downs()
	Boss.view.down = {}
	for player in crew do
		if Boss.isDown(player) then
			table.insert(Boss.view.down, player.UserId)
		end
	end
	Boss.touch()
end
function Boss.revive(player: Player)
	local f = crew[player]
	if on and f then
		f.down = 0
		downs()
	end
end
-- Свой промпт игрок видит целиком, остальные — словами словаря.
function Boss.seen(player: Player): any
	local f, v = crew[player], Boss.view
	if v then
		for i, r in v.fighters do
			local masked = Dream.mask(player, r)
			if masked ~= r then
				v = table.clone(v)
				v.fighters = table.clone(v.fighters)
				v.fighters[i] = masked
			end
		end
	end
	if not v or not f or not f.text or not f.recipe or f.recipe.prompt == f.text then
		return v
	end
	local out = table.clone(v)
	out.fighters, out.hits = table.clone(v.fighters), table.clone(v.hits)
	for i, r in out.fighters do
		if r == f.recipe then
			out.fighters[i] = table.clone(r)
			out.fighters[i].prompt = f.text
		end
	end
	for i, h in out.hits do
		if h.user == player.UserId then
			out.hits[i] = table.clone(h)
			out.hits[i].p = f.text
		end
	end
	return out
end
function Boss.word(text: string, nick: string)
	if Boss.view then
		Boss.view.word = { text = text, nick = nick }
		Boss.touch()
	end
end

function Boss.enter(player: Player): boolean
	local seat, p = Seat.of(player), Store.get(player)
	if not on or not seat or not p or not p.ai or crew[player] or seat.busy then
		return crew[player] ~= nil
	elseif p.fights == 0 then
		Seat.toast(player, "Сначала проведи первый бой на базе.")
		return false
	end
	crew[player] = { player = player, dealt = 0, best = 0, text = nil, recipe = nil, down = 0, hp = 0, checking = false, words = 0 }
	Seat.busy(player, "boss")
	Boss.view.crew = size()
	Boss.touch()
	return true
end
function Boss.leave(player: Player)
	local f = crew[player]
	if not f then
		return
	end
	crew[player] = nil
	local seat = Seat.of(player)
	if seat and seat.busy == "boss" then
		Seat.busy(player, nil)
	end
	local v = Boss.view
	if on and v and f.hp > 0 and v.hp > 0 and v.max > f.hp then -- ушедший уносит свою долю здоровья, сколько от неё осталось
		local k = v.hp / v.max
		v.max -= f.hp
		v.hp = math.max(1, math.floor(v.max * k + 0.5))
	end
	if v then
		v.crew = size()
		Boss.touch()
	end
end

-- Промпт против босса. true — слово наше, разобрались.
function Boss.write(player: Player, raw: any): boolean
	if not on or not crew[player] and not Boss.enter(player) then
		return false
	end
	local f, v = crew[player], Boss.view
	if v.state ~= "write" or f.text or f.checking then
		return true
	elseif Boss.isDown(player) then
		Seat.toast(player, "Твой боец лежит этот раунд. Вставай в следующем.")
		return true
	end
	local round = v.round
	f.checking = true
	local text = Filter(player, raw, Config.prompt, Base.words(player, true))
	if text then
		Dream.order(player, text)
		Dream.settle()
	end
	f.checking = false
	if not text or crew[player] ~= f or not on or v.round ~= round or v.state ~= "write" then
		return true
	end
	f.text = text
	f.recipe = Base.recipe(player, text, nil, true)
	f.words += 1
	grow(f)
	table.insert(v.fighters, f.recipe)
	Boss.touch()
	return true
end

-- Все сдавшие бьют по очереди; самого слабого босс роняет на раунд, если рядом есть кому драться.
local function strike(weak: Ask.Ask): { Hit }
	local hits: { Hit }, worst, low = {}, nil :: Fighter?, math.huge
	local order: { Fighter } = {}
	for _, f in crew do
		if f.text then
			table.insert(order, f)
		end
	end
	table.sort(order, function(a: Fighter, b: Fighter)
		return a.player.UserId < b.player.UserId
	end)
	for i, f in order do
		local text = f.text :: string
		local key = Bout.bodyOf(text) or text:lower()
		local used = bodies[key] or 0
		bodies[key] = used + 1
		local d, hit = Boss.damage(weak, text, used)
		f.dealt += d
		f.best = math.max(f.best, d)
		table.insert(hits, { user = f.player.UserId, nick = Seat.nick(f.player), p = Public.text(text), d = d, t = 0.6 + (i - 1) * math.min(1, 6 / #order), weak = hit, fresh = used == 0, again = used > 0 })
		if d < low and not hit then
			worst, low = f, d
		end
	end
	if worst and #order >= 2 then
		worst.down = Boss.view.round + 1
		Seat.toast(worst.player, "Босс уронил твоего бойца. Раунд лежишь.")
	end
	return hits
end

local function sleep(till: number, ready: (() -> boolean)?)
	while now() < till and not (ready and ready()) do
		task.wait(0.1)
	end
end
local function everyone(): boolean
	local any = false
	for player, f in crew do
		if not f.text and not Boss.isDown(player) then
			return false
		end
		any = any or f.text ~= nil
	end
	return any
end

local function finish(b: Bosses.Boss, won: boolean)
	local v = Boss.view
	v.state, v.won, v.till, on = if won then "won" else "lost", won, now() + 8, false
	local best, sum, n = nil :: Fighter?, 0, 0
	for _, f in crew do
		if f.dealt > 0 then
			sum += f.dealt
			n += 1
			best = if not best or f.dealt > best.dealt then f else best
		end
	end
	v.best = if best then { nick = Seat.nick(best.player), d = best.dealt } else nil
	for player, f in table.clone(crew) do
		local p = Store.get(player)
		if p and f.dealt > 0 then
			-- половина всем поровну, половина по вкладу
			local k = (0.5 + 0.5 * math.min(2, f.dealt * n / sum)) * (1 + Economy.rooms(p.rooms, "fight"))
			local tokens = Base.pay(player, Economy.fight("boss", won, nil, Base.sum(player).rate) * k, "boss")
			local shadow = if won then 2 + (if f == best then 1 else 0) else 0
			p.shadow += shadow
			Goals.count(player, "boss")
			Daily.point(player, if won then 2 else 1)
			Seat.tell(player, "reward", { kind = "boss", key = b.key, win = won, tokens = tokens, shadow = shadow, dealt = f.dealt, share = f.dealt / sum, top = f == best })
		end
		Boss.leave(player)
	end
	Boss.touch()
	sleep(now() + 8)
	if Boss.view == v then
		Boss.view = nil
		Boss.touch()
	end
end

function Boss.run(c: Cycle.Now)
	local b = Bosses.list[c.boss]
	local weak = b.weak[c.weak]
	crew, bodies, on = {}, {}, true
	Boss.stop = c.till
	local v: any = {
		key = b.key, name = b.name, hp = 0, max = 0, weak = weak.say, round = 0, state = "gather", till = math.min(c.till, now() + 40), fighters = {}, hits = {}, down = {}, crew = 0,
	}
	Boss.view = v
	Boss.touch()
	sleep(v.till, function() -- на площадке ещё дерутся
		return Match.at(0) == nil
	end)
	while on and now() + Boss.WRITE + Boss.FIGHT <= c.till + 5 do
		v.round += 1
		v.state, v.till, v.fighters, v.hits = "write", now() + Boss.WRITE, {}, {}
		for _, f in crew do
			f.text, f.recipe = nil, nil
		end
		downs()
		sleep(v.till, everyone)
		v.hits = strike(weak.ask)
		v.state, v.till = "fight", now() + Boss.FIGHT
		for _, h in v.hits do
			v.hp = math.max(0, v.hp - h.d)
		end
		downs()
		sleep(if #v.hits > 0 then v.till else now() + 1)
		if v.max > 0 and v.hp <= 0 then
			finish(b, true)
			return
		end
	end
	finish(b, false)
end

return Boss
