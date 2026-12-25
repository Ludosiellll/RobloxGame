--!strict
-- Общий раунд: одна смешная тема на весь сервер, дважды за круг (спокойное время и ночь) и по кнопке любого игрока. Кто захотел, пишет 25 секунд, бои идут разом на своих кольцах,
-- потом каждый на сервере отдаёт голос самому смешному. Пустые места — записи и боты. Дела остальных не прерывает.
-- kind: "pairs" — бои парами с голосованием (днём), "brawl" — Свалка, все на одном ринге (ночью, server/Melee). Созвать можно любой.
-- Состояния: sign, write, fight, vote, done, few (не зашёл никто). Поля — docs/SERVER.md.
local Ask = require("@game/ReplicatedStorage/Shared/core/Ask")
local Brawl = require("@game/ReplicatedStorage/Shared/core/Brawl")
local Brawls = require("@game/ReplicatedStorage/Shared/data/Brawls")
local Config = require("@game/ReplicatedStorage/Shared/Config")
local Public = require("@game/ReplicatedStorage/Shared/core/Public")
local Themes = require("@game/ReplicatedStorage/Shared/data/Themes")

local Avatar = require("./Avatar")
local Base = require("./Base")
local Bout = require("./Bout")
local Dream = require("./Dream")
local Filter = require("./Filter")
local Goals = require("./Goals")
local Match = require("./Match")
local Melee = require("./Melee")
local Queue = require("./Queue")
local Rivals = require("./Rivals")
local Seat = require("./Seat")
local Shop = require("./Shop")
local Store = require("./Store")

type Entry = { nick: string, ai: string, kind: string?, user: number, p: string, face: any?, win: boolean, score: number, votes: number, player: Player?, team: number?, i: number?, dealt: number?, down: boolean? }
local Party = {}
Party.SIGN, Party.QUICK, Party.WRITE, Party.FIGHT, Party.VOTE, Party.DONE = 15, 5, 25, 70, 12, 10
Party.NEED, Party.PAUSE = 110, 180 -- столько секунд нужно до босса или турнира; созывать не чаще
Party.stop = nil :: number? -- до какого времени раунд должен кончиться; nil — идёт босс или турнир. Ставит Yard
Party.MORE = 15 -- на столько один раз продлеваем письмо ради тех, кто дописывает бой
Party.SEATS, Party.LEAST = 8, 4 -- мест; меньше четырёх бойцов не бывает
Party.PAY = { best = 60, funny = 60, moment = 60 } -- токенов лучшему, самому смешному и герою лучшего момента, если это живой игрок
Party.view = nil :: any
Party.touch = function() end -- ставит Yard
local crew: { Player } = {}
local gone: { [Player]: boolean } = {}
local soon: { { player: Player, done: number? } } = {} -- записались из боя: придут, когда он кончится; done — когда увидели итог боя
local came: { [Player]: number } = {} -- когда пришёл из боя
local texts: { [Player]: string } = {}
local checking: { [Player]: boolean } = {}
local list: { Entry } = {}
local voted: { [Player]: number } = {}
local recent: { number } = {} -- последние темы: созванный раунд их не повторяет
local nextCall = 0
local team: { [Player]: number } = {} -- Свалка: команды решены, когда начали писать
local ais: { string }? = nil

-- Свалка: места в командах для записавшихся. Кто уже в команде, тот в ней и остаётся.
local function deal(): { number }
	local out: { Brawl.Who } = {}
	for i, player in crew do
		local p = Store.get(player)
		out[i] = { ai = if p then p.ai or "gpd" else "gpd", living = true, power = if p then math.min(p.fights, 100) else 0, team = team[player] }
	end
	if next(team) == nil then
		ais = Brawl.ais(out, Brawls.seats)
	end
	local at = Brawl.teams(out, Brawls.seats, ais)
	for i, player in crew do
		team[player] = at[i]
	end
	return at
end

local function now(): number
	return workspace:GetServerTimeNow()
end
local function sleep(till: number, ready: (() -> boolean)?)
	while now() < till and not (ready and ready()) do
		task.wait(0.1)
	end
end
local function names()
	local v = Party.view
	v.names, v.users, v.ready, v.later = {}, {}, {}, {}
	if v.kind == "brawl" and v.state == "write" then
		v.side = deal()
		v.teams = { { ai = if ais then ais[1] else nil }, { ai = if ais then ais[2] else nil } }
	elseif v.side then -- вышел: остальные на своих местах
		v.side = {}
		for i, player in crew do
			v.side[i] = team[player]
		end
	end
	for i, x in soon do
		v.later[i] = { user = x.player.UserId, nick = Seat.nick(x.player) }
	end
	for i, x in crew do
		v.names[i], v.users[i] = Seat.nick(x), x.UserId
		if texts[x] then
			table.insert(v.ready, x.UserId)
		end
	end
	Party.touch()
end

-- Сколько стоит бой: победители выше проигравших, дальше — у кого больше осталось или кто больше снёс. Чистая функция, 0…200.
function Party.score(won: boolean, hp: number, foe: number): number
	return math.floor(if won then 100 + math.clamp(hp, 0, 1) * 100 else math.clamp(1 - foe, 0, 1) * 99)
end
-- Кто собрал больше голосов; поровну — кто выше по очкам. Никто не голосовал — nil. Чистая функция.
function Party.funny(entries: { any }): number?
	local best: number? = nil
	for i, x in entries do
		local b = if best then entries[best] else nil
		if x.votes > 0 and (not b or x.votes > b.votes or x.votes == b.votes and x.score > b.score) then
			best = i
		end
	end
	return best
end

local function booked(player: Player): number?
	for i, x in soon do
		if x.player == player then
			return i
		end
	end
	return nil
end
-- Записан из боя и ещё не пришёл: после боя зовём сюда, а не в следующий бой.
function Party.waits(player: Player): boolean
	return booked(player) ~= nil
end
-- Свободный — сразу в раунд; из своего боя — «записан, приду». on = false — передумал приходить.
function Party.enter(player: Player, on: any)
	local v, seat, p = Party.view, Seat.of(player), Store.get(player)
	local at = booked(player)
	if on == false then
		if at then
			table.remove(soon, at)
			names()
		end
		return
	end
	local busy = seat and Bout.inside[player] ~= nil
	if not v or at or not seat or not p or not p.ai or #crew + #soon >= Party.SEATS or v.state ~= "sign" and not (busy and v.state == "write") or seat.busy and not busy then
		return
	elseif p.fights == 0 then
		Seat.toast(player, "Общий раунд — после первого боя на базе.")
		return
	end
	if busy then
		table.insert(soon, { player = player })
		Seat.toast(player, "Ты записан в раунд. Доиграй бой, и позовём.")
	else
		table.insert(crew, player)
		gone[player] = nil
		Seat.busy(player, "party")
	end
	names()
end
-- Кто доиграл, тот в раунде. Итог боя две секунды на экране, награда уже выдана.
local function gather()
	for i = #soon, 1, -1 do
		local x = soon[i]
		local seat, d = Seat.of(x.player), Bout.inside[x.player]
		if d and d.state == "done" then
			x.done = x.done or now()
			if now() - x.done :: number >= 2 then
				Match.leave(x.player, true)
			end
		elseif not d then
			table.remove(soon, i)
			if seat and not seat.busy then
				table.insert(crew, x.player)
				gone[x.player], came[x.player] = nil, now()
				Seat.busy(x.player, "party")
			end
			names()
		else
			x.done = nil
		end
	end
end
function Party.leave(player: Player) -- вышел из игры
	Party.enter(player, false)
	Party.out(player)
end
function Party.out(player: Player)
	local i = table.find(crew, player)
	if not i then
		return
	end
	table.remove(crew, i)
	gone[player], texts[player] = true, nil
	local seat = Seat.of(player)
	if seat and seat.busy == "party" and not Bout.inside[player] then
		Seat.busy(player, nil)
	end
	if Party.view then
		names()
	end
end

-- Слово на тему. true — оно наше.
function Party.write(player: Player, raw: any): boolean
	local v = Party.view
	if not v or v.state ~= "write" or not table.find(crew, player) then
		return false
	elseif texts[player] or checking[player] then
		return true
	end
	checking[player] = true
	local text = Filter(player, raw, Config.prompt, Base.words(player, true))
	checking[player] = nil
	if not text or Party.view ~= v or v.state ~= "write" or not table.find(crew, player) then
		return true
	end
	local theme = Themes.list[v.n]
	if not Ask.fits(theme.ask, text) then
		local seat = Seat.of(player)
		local hint = Themes.hint(theme, if seat then seat.lang else "ru")
		Seat.toast(player, if hint then "Не по теме. Засчитаем: {list}." else "Не по теме. Прочти её ещё раз.", { list = hint })
		return true
	end
	texts[player] = text
	Dream.order(player, text)
	names()
	return true
end

-- Один голос с человека, не за себя.
function Party.vote(player: Player, i: any)
	local v, x = Party.view, if type(i) == "number" then list[i] else nil
	if v and v.state == "vote" and x and not voted[player] and x.user ~= player.UserId then
		voted[player] = i
		x.votes += 1
		v.voted += 1
		Seat.toast(player, "Голос принят.")
		Party.touch()
	end
end

local function publish(open: boolean) -- голоса до конца не показываем: чтобы не жались к победителю
	local v = Party.view
	v.fighters = {}
	for i, x in list do
		v.fighters[i] = { nick = x.nick, ai = x.ai, kind = x.kind, user = x.user, p = x.p, face = x.face, win = x.win, score = x.score, votes = if open then x.votes else nil, team = x.team, i = x.i, dealt = x.dealt, down = x.down }
	end
	Party.touch()
end

local function able(): number
	local n = 0
	for _, s in Seat.list() do
		local p = Store.get(s.player)
		n += if p and p.ai and p.fights > 0 and (not s.busy or s.busy == "party") then 1 else 0
	end
	return n
end

-- живой в своём бою, который ещё не ответил: ради него набор идёт до конца
local function fighting(): boolean
	for _, s in Seat.list() do
		local p = Store.get(s.player)
		if p and p.fights > 0 and Bout.inside[s.player] and not booked(s.player) then
			return true
		end
	end
	return false
end
-- все, кого можно позвать: свободные и те, кто в бою
local function living(): number
	local n = 0
	for _, s in Seat.list() do
		local p = Store.get(s.player)
		n += if p and p.ai and p.fights > 0 then 1 else 0
	end
	return n
end

local function collect(pairs_: { Rivals.Pair })
	list = {}
	for _, x in pairs_ do
		local F = if x.live then x.live.F else x.F
		for i, w in { x.a, x.b } do
			local me, foe = if F then F.who[i] else nil, if F then F.who[3 - i] else nil
			local shown, face = Public.portrait(w.given or (w.prompts :: { string })[1], if w.player then Avatar.of(w.player) else w.avatar)
			table.insert(list, {
				nick = w.nick, ai = w.ai, kind = Rivals.kind(w), user = if w.player then w.player.UserId elseif w.ghost then w.user or 0 else 0, player = w.player,
				p = shown, face = face, win = x.win == i, votes = 0,
				score = Party.score(x.win == i, if me then me.hp / me.max else 1, if foe then foe.hp / foe.max else 1),
			})
		end
	end
	table.sort(list, function(a: Entry, b: Entry)
		return a.score > b.score
	end)
end

local function prize(x: Entry?, kind: string)
	local player = if x then x.player else nil
	if player and Seat.of(player) then
		local tokens = Base.pay(player, (Party.PAY :: any)[kind], "party")
		Goals.count(player, "party")
		Seat.tell(player, "reward", { kind = "party", place = kind, tokens = tokens })
	end
end

-- Свалка: все на одном ринге, потом сразу итог
local function brawl(stop: number, theme: Themes.Theme, people: { Match.Who }, players: { Player })
	local v = Party.view
	local seats: { Brawl.Who } = {}
	for i, w in people do -- люди — в своих командах (кто вышел, пока ждали фильтр, за того бот), записи и боты — на свободные места
		seats[i] = { ai = w.ai, living = w.player ~= nil, power = 20, team = if players[i] then team[players[i]] else nil }
	end
	local at = Brawl.teams(seats, Brawls.seats, ais)
	for i, w in people do
		if ais and w.bot then -- бот — из ИИ своей команды
			w.ai = ais[at[i]]
		end
	end
	v.state, v.till = "fight", stop - Party.DONE - 4
	Party.touch()
	local out = Melee.run(people, at, ais, theme.text, function(player)
		return gone[player] == true or Seat.of(player) == nil
	end, v.till - Brawls.time.over - 4)
	if not out then
		return
	end
	list = {}
	for i, w in people do
		local shown, face = Public.portrait(w.given or (w.prompts :: { string })[1], if w.player then Avatar.of(w.player) else w.avatar)
		local m = out.men[i]
		local dealt = math.floor(m.dealt + 0.5)
		table.insert(list, {
			nick = w.nick, ai = w.ai, kind = Rivals.kind(w), user = if w.player then w.player.UserId elseif w.ghost then w.user or 0 else 0, player = if m.living then w.player else nil,
			p = shown, face = face, win = m.team == out.win, votes = 0, score = dealt, team = m.team, i = i, dealt = dealt, down = m.down,
		})
	end
	table.sort(list, function(a: Entry, b: Entry)
		return if a.win ~= b.win then a.win else a.score > b.score
	end)
	v.state, v.till, v.win, v.moment, v.top = "done", now() + Party.DONE, out.win, out.moment, { 1, 2, 3 }
	publish(false)
	if out.moment then
		for _, x in list do
			if x.i == out.moment.i then
				prize(x, "moment")
				Seat.shout("Лучший момент Свалки: {nick}!", { nick = x.nick })
			end
		end
	end
	sleep(v.till)
end

local function fight(stop: number, theme: Themes.Theme)
	local v = Party.view
	local people: { Match.Who } = {}
	for i = #crew, 1, -1 do
		if not texts[crew[i]] then
			local player = crew[i]
			Party.out(player)
			Seat.toast(player, "Не успел написать. В следующий раз выйдет.")
		end
	end
	if #crew == 0 then
		return
	end
	local all = v.kind == "brawl"
	local count = if all then Brawls.seats else math.max(Party.LEAST, #crew + #crew % 2)
	local first = Seat.of(crew[1])
	local rest = Rivals.fill(theme, count - #crew, if first then first.lang else "ru", crew[1]) -- ждёт фильтр: кто-то мог выйти
	local players = table.clone(crew)
	for i, player in players do
		people[i] = Queue.me(player)
		people[i].given = texts[player]
	end
	for i = #people + 1, count do
		people[i] = table.remove(rest, 1) or Rivals.fill(theme, 1, if first then first.lang else "ru")[1]
	end
	if all then
		brawl(stop, theme, people, players)
		return
	end
	v.state, v.till = "fight", math.min(now() + Party.FIGHT, stop - Party.VOTE - Party.DONE - 8)
	local function show(pairs_: { Rivals.Pair })
		v.pairs = {}
		for i, x in pairs_ do
			v.pairs[i] = { a = x.a.nick, b = x.b.nick, ka = Rivals.kind(x.a), kb = Rivals.kind(x.b), aa = x.a.ai, ab = x.b.ai, win = x.win, place = if x.live then x.live.place else nil, id = if x.live then x.live.id else nil }
		end
		Party.touch()
	end
	local pairs_ = Rivals.fight(people, gone, function(x)
		local living = {}
		for _, w in { x.a, x.b } do
			if w.player then
				table.insert(living, w.player)
			end
		end
		return Match.begin({
			kind = "party", best = 1, plain = true, rule = { ask = theme.ask, text = theme.text, samples = theme.prompts }, limit = v.till - 4, done = 3,
			teach = Queue.teach(living), sides = { x.a, x.b }, again = function() end,
		})
	end, show)
	collect(pairs_)
	local shut = now() + 4 -- последний итог дочитывают; голосование — когда все бои закрылись, и на нём все его секунды
	sleep(shut, function()
		for _, x in pairs_ do
			if x.live and Match.runs(x.live) then
				return false
			end
		end
		return true
	end)
	-- голосуют все, кто на сервере
	v.state, v.till, v.voted = "vote", now() + Party.VOTE, 0
	v.top = { 1, 2, 3 }
	publish(false)
	sleep(v.till, function()
		for _, s in Seat.list() do
			if not voted[s.player] then
				return false
			end
		end
		return true
	end)
	local funny = Party.funny(list)
	v.state, v.till, v.funny = "done", now() + Party.DONE, funny
	publish(true)
	prize(list[1], "best")
	prize(if funny then list[funny] else nil, "funny")
	Seat.shout("Лучший боец раунда: {nick}!", { nick = list[1].nick })
	if funny then
		Seat.shout("Самый смешной боец: {nick}!", { nick = list[funny].nick })
	end
	sleep(v.till)
end

-- Можно ли созвать раунд и сколько на сервере свободных живых. nil — нельзя: босс, турнир, другой раунд или мало времени.
function Party.open(): { at: number, till: number, n: number }?
	local stop = Party.stop
	if Party.view or not stop or stop - math.max(now(), nextCall) < Party.NEED then
		return nil
	end
	return { at = nextCall, till = stop - Party.NEED, n = living() }
end

-- Созвать раунд. alone — согласен играть с записями и ботами; key — своя тема из data/Themes, тратит товар theme; kind — "brawl" или пары.
function Party.call(player: Player, alone: any, key: any, kind: any)
	local seat, p = Seat.of(player), Store.get(player)
	if not seat or not p or not p.ai or seat.busy then
		return
	elseif p.fights == 0 then
		Seat.toast(player, "Общий раунд — после первого боя на базе.")
		return
	elseif Party.view then -- кто-то успел раньше
		Party.enter(player)
		return
	end
	local stop, wait_ = Party.stop, math.ceil(nextCall - now())
	if not stop or stop - now() < Party.NEED then
		Seat.toast(player, "Раунд созовёшь, когда закончатся босс и турнир.")
		return
	elseif wait_ > 0 then
		Seat.toast(player, "Раунд недавно созывали. Снова можно через {n} с.", { n = wait_ })
		return
	elseif living() < 2 and alone ~= true then
		Seat.toast(player, "Ты сейчас один. Можно сыграть с записями и ботами.")
		return
	end
	local n: number? = nil
	if key ~= nil then
		for i, x in Themes.list do
			n = if x.key == key then i else n
		end
		if not n then
			return
		elseif not Shop.take(player, "theme") then
			Seat.toast(player, "Нужна «Своя тема раунда» из магазина.")
			return
		end
	end
	while not n do
		local i = math.random(#Themes.list)
		n = if table.find(recent, i) then nil else i
	end
	nextCall = now() + Party.PAUSE
	task.spawn(Party.run, n :: number, stop, player, key ~= nil, if kind == "brawl" then "brawl" else "pairs")
end

-- by — кто созвал: он уже в раунде; own — тему выбрал сам
function Party.run(n: number, stop: number, by: Player?, own: boolean?, kind: string?)
	local theme = Themes.list[n]
	table.insert(recent, 1, n)
	table.remove(recent, 11)
	crew, soon, came, gone, texts, checking, list, voted = {}, {}, {}, {}, {}, {}, {}, {}
	team, ais = {}, nil
	local v: any = {
		kind = kind or "pairs", n = n, key = theme.key, text = theme.text, groups = theme.ask.any, state = "sign", till = now() + Party.SIGN,
		names = {}, users = {}, ready = {}, later = {}, pairs = {}, fighters = {}, top = {}, voted = 0, max = Party.SEATS,
		by = if by then Seat.nick(by) else nil, own = own or nil,
	}
	Party.view = v
	if by then
		Party.enter(by)
	end
	Party.touch()
	for _, s in Seat.list() do
		local p = Store.get(s.player)
		if p and p.fights > 0 and not s.busy then
			if kind == "brawl" then
				Seat.toast(s.player, "Свалка: все на одном ринге! Жми и заходи.")
			else
				Seat.toast(s.player, "Общий раунд: тема одна на всех! Жми и заходи.")
			end
		end
	end
	local quick = now() + Party.QUICK
	sleep(v.till, function()
		gather()
		return #crew >= Party.SEATS or #crew > 0 and #crew >= able() and now() >= quick and not fighting()
	end)
	if #crew + #soon > 0 then
		v.state, v.till = "write", now() + Party.WRITE
		names()
		local function all(): boolean
			gather()
			for _, player in crew do
				if not texts[player] then
					return false
				end
			end
			return #soon == 0
		end
		sleep(v.till + 0.6, all) -- в последний миг клиент сам шлёт набранное
		local waits = #soon > 0
		for _, player in crew do -- пришёл из боя только что: и ему нужно время
			waits = waits or not texts[player] and now() - (came[player] or 0) < Party.MORE
		end
		if waits and stop - now() - Party.MORE - Party.VOTE - Party.DONE - 8 >= 40 then
			v.till, v.more = now() + Party.MORE, true
			Party.touch()
			sleep(v.till + 0.6, all)
		end
		for _, x in table.clone(soon) do
			Party.enter(x.player, false)
			Seat.toast(x.player, "Бой затянулся: этот раунд пройдёт без тебя. Ничего не потеряно.")
		end
		fight(stop, theme)
	end
	for _, player in table.clone(crew) do
		Party.out(player)
	end
	if v.state ~= "done" then
		v.state, v.till = "few", now() + 3
		Party.touch()
		sleep(v.till)
	end
	if Party.view == v then
		Party.view = nil
		Party.touch()
	end
end

return Party
