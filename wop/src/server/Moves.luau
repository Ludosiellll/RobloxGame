--!strict
-- Просьбы игроков в бою: промпт, замена слова, приказ, дописка, джейлбрейк, «Исправь!», догадка зрителя, реванш, выход.
local Ask = require("@game/ReplicatedStorage/Shared/core/Ask")
local Cards = require("@game/ReplicatedStorage/Shared/Cards")
local Config = require("@game/ReplicatedStorage/Shared/Config")
local Fight = require("@game/ReplicatedStorage/Shared/core/Fight")
local Lexicon = require("@game/ReplicatedStorage/Shared/core/Lexicon") :: any
local Net = require("@game/ReplicatedStorage/Shared/Net")
local Public = require("@game/ReplicatedStorage/Shared/core/Public")
local Text = require("@game/ReplicatedStorage/Shared/core/Text")
local Types = require("@game/ReplicatedStorage/Shared/Types")

local Actions = require("./Actions")
local Base = require("./Base")
local Bout = require("./Bout")
local Dream = require("./Dream")
local Filter = require("./Filter")
local Goals = require("./Goals")
local Match = require("./Match")
local Seat = require("./Seat")
local Store = require("./Store")

type Live = Bout.Live
type Side = Bout.Side
local Moves = {}
Moves.words = {} :: { (c: Actions.Ctx, text: any) -> boolean } -- кому отдать word и leave, если игрок не в бою
Moves.orders = {} :: { (player: Player, order: Types.Order) -> () } -- приказ не в своём бою: Свалка
Moves.leaves = {} :: { (c: Actions.Ctx) -> () }
Moves.busy = function(_: Player): boolean -- ждут ли его в общем раунде: тогда «Ещё» значит «Дальше»
	return false
end

local function mine(player: Player): (Live?, Side?, number)
	local d = Bout.inside[player]
	for i, s in if d then d.sides else {} do
		if s.player == player and not s.gone then
			return d, s, i
		end
	end
	return nil, nil, 0
end

-- сдал: сопернику остаётся не больше восьми секунд; победитель, который ещё думает над заменой, — три
local function hand(d: Live, i: number)
	local s, foe = d.sides[i], d.sides[3 - i]
	s.ready, s.acted, s.auto, s.idle = true, true, false, 0
	if foe.player and not foe.ready and not s.kept then -- победитель соперника не торопит
		d.till = math.min(d.till, Bout.now() + (if foe.kept then 3 else Config.hurry))
	end
	Bout.stage(d)
end

function Moves.word(player: Player, raw: any): boolean
	local d, s, i = mine(player)
	if not d or not s then
		return false
	elseif d.state ~= "write" or s.ready or s.checking then
		return true
	elseif s.kept then -- победитель оставил бойца как есть
		hand(d, i)
		return true
	end
	local round, rule = d.round, d.o.rule
	s.checking = true
	local text = Filter(player, raw, Config.prompt, Base.words(player, d.human))
	s.checking = false
	if not text or d.round ~= round or d.state ~= "write" or s.ready or s.gone then
		return true
	end
	if rule and not Ask.fits(rule.ask, text) then
		Seat.toast(player, rule.text)
		return true
	elseif s.lost and s.body and Bout.bodyOf(text) == s.body then
		Seat.toast(player, "Этот боец уже проиграл. Придумай другого.")
		return true
	end
	s.text = text
	Dream.order(player, text) -- сразу: пока соперник думает, модель уже делается
	hand(d, i)
	return true
end

-- Замена слова: победителю раунда — одно, Clawde — ещё одно за матч после сдачи. Тело менять нельзя.
local function swap(player: Player, old: any, new: any)
	local d, s, i = mine(player)
	if not d or not s or d.state ~= "write" or s.checking or not s.text or type(old) ~= "string" or #old > 100 then
		return
	end
	local winner = s.kept and not s.swapped
	if not winner and not (s.ai == "claw" and s.ready and not s.clawed) then
		return
	end
	local from, word = Text.tokens(old)[1], Text.clean(new, 30)
	local parts, hit = (s.text :: string):split(" "), false
	for k, p in parts do
		if not hit and from and Text.tokens(p)[1] == from then
			parts[k], hit = word, true
		end
	end
	local text = Text.trim((table.concat(parts, " "):gsub("%s+", " ")))
	if not hit then
		return
	elseif Bout.bodyOf(text) ~= Bout.bodyOf(s.text :: string) then
		Seat.toast(player, "Само тело менять нельзя, только слова при нём.")
		return
	end
	local round = d.round
	s.checking = true
	local clean = Filter(player, text, Config.prompt, Base.words(player, d.human))
	s.checking = false
	if not clean or d.round ~= round or d.state ~= "write" or d.o.rule and not Ask.fits(d.o.rule.ask, clean) then
		return
	end
	s.text = clean
	Dream.order(player, clean)
	if winner then
		s.swapped = true
	else
		s.clawed = true
	end
	hand(d, i)
end

-- решение в открытом окне такта
local function choose(player: Player, kind: string, input: Types.Input)
	local d, s, i = mine(player)
	local b = if d then d.beat else nil
	if d and s and b and b.kind == kind and Bout.now() <= d.at + b.close + Config.grace and Bout.now() >= d.at + b.open - 0.4 then
		s.acted, s.auto, s.idle = true, false, 0
		local must = if kind == "clash" then Fight.must(d.F, i) else nil
		if must and input.order ~= must then -- первый бой: не та кнопка — приказ не засчитан, окно ещё открыто
			Net.get("Match"):FireClient(player, "no", d.id, b.n, input.order, must)
			return
		end
		s.input, s.pressed = input, Bout.now()
	end
end

local KNOWN: { [string]: boolean } = {}
for _, c in Cards.all.patch do
	KNOWN[c[1]], KNOWN[c[2]] = true, true
end
local function patch(player: Player, raw: any)
	local d, s = mine(player)
	local b = if d then d.beat else nil
	if not d or not s or not b or b.kind ~= "patch" or s.input or s.checking then
		return
	end
	local text: string? = Text.clean(raw, Config.patch)
	if text == "" then
		return
	elseif not KNOWN[text :: string] then
		s.checking = true
		text = Filter(player, raw, Config.patch, 4)
		s.checking = false
	end
	if text and d.beat == b then
		text = Public.patch(text) -- её увидят все
		choose(player, "patch", { patch = text })
		local ok, x = pcall(Lexicon.patch, text)
		if ok and s.input and type(x) == "table" and x.kind then
			s.used[x.kind] = true
		end
	end
end

local function jail(player: Player, key: any)
	local d, s = mine(player)
	local p = Store.get(player)
	if not d or not s or not p or s.jailed or s.input or not d.beat or d.beat.kind ~= "patch" then
		return
	end
	for _, j in d.jail do
		if j.key == key and (not d.o.own or (p.jails[j.key] or 0) > 0) then
			choose(player, "patch", { jail = j.key, luck = math.random() })
			if s.input then
				s.jailed = true
				if d.o.own then
					p.jails[j.key] = if p.jails[j.key] > 1 then p.jails[j.key] - 1 else nil :: any
					Seat.me(player)
				end
				Goals.count(player, "jail")
			end
			return
		end
	end
end

local function guess(player: Player, who: any, id: any)
	local d = if type(id) == "number" then Bout.live[id] else Match.at(0)
	if d and (who == 1 or who == 2) and Bout.inside[player] ~= d and not d.guesses[player] then
		-- угадывать можно, пока не ударили по-настоящему
		if d.state == "write" or d.state == "born" or d.state == "fight" and d.F.clash <= 1 then
			d.guesses[player] = who
			Bout.stage(d)
		end
	end
end

function Moves.start()
	-- подсказка «выдал себя — жми то же»: первые два раза за всю игру
	local function cues(p: Store.Profile): number
		return math.clamp(math.floor(tonumber(p.more.cues) or 0), 0, 2)
	end
	Seat.view(function(_, p, me)
		me.cues = cues(p)
	end)
	Actions.on("cue", function(c)
		c.p.more.cues = math.min(2, cues(c.p) + 1)
		Seat.me(c.player)
	end)
	Actions.on("word", function(c, text)
		if not Moves.word(c.player, text) then
			for _, fn in Moves.words do
				if fn(c, text) then
					return
				end
			end
		end
	end)
	Actions.on("swap", function(c, old, new)
		swap(c.player, old, new)
	end)
	Actions.on("order", function(c, order)
		if order == "hit" or order == "guard" or order == "dodge" then
			if Bout.inside[c.player] then
				choose(c.player, "clash", { order = order :: Types.Order })
			else
				for _, fn in Moves.orders do
					fn(c.player, order :: Types.Order)
				end
			end
		end
	end)
	Actions.on("patch", function(c, text)
		patch(c.player, text)
	end)
	Actions.on("jail", function(c, key)
		jail(c.player, key)
	end)
	Actions.on("fix", function(c, on)
		choose(c.player, "glitch", { fix = on == true })
	end)
	Actions.on("guess", function(c, who, id)
		guess(c.player, who, id)
	end)
	Actions.on("again", function(c)
		local d, s, i = mine(c.player)
		if d and d.state == "done" and Moves.busy(c.player) then
			Match.leave(c.player, true)
		elseif d and s and d.state == "done" and not s.again then
			s.again = true
			local foe = d.sides[3 - i]
			if foe.player and not foe.gone and not foe.again then
				d.till = math.max(d.till, Bout.now() + 6)
				Seat.toast(foe.player, "{nick} хочет реванш", { nick = s.nick })
			end
			Bout.stage(d)
		end
	end)
	Actions.on("leave", function(c)
		local d = Bout.inside[c.player]
		if d and d.state == "done" and d.o.hold then -- между кругами турнира «Дальше» — не выход
			return
		end
		Match.leave(c.player, true)
		for _, fn in Moves.leaves do
			fn(c)
		end
	end)
end

return Moves
