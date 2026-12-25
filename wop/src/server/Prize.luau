--!strict
-- Итог матча для игрока: кубки, пленник, награда на экран. Токены, альбом, слова и очки недели считает Goals.
local Economy = require("@game/ReplicatedStorage/Shared/core/Economy")
local Public = require("@game/ReplicatedStorage/Shared/core/Public")

local Capture = require("./Capture")
local Ghosts = require("./Ghosts")
local Goals = require("./Goals")
local Offers = require("./Offers")
local Seat = require("./Seat")
local Store = require("./Store")

local Prize = {}
-- кубки за победу и поражение; без записи — ноль
local CUPS: { [string]: { number } } = { duel = { 10, -6 }, tour = { 5, 0 }, revenge = { 8, 0 } }
local TAKES = { duel = true, friend = true }
local FRESH = 3 -- тело, которого не было столько последних бойцов, даёт шкалу на старте

local function cups(p: Store.Profile, d: any, i: number, won: boolean): number
	local row, foe = CUPS[d.kind], d.sides[3 - i]
	if not row then
		return 0
	end
	local n = if won then row[1] else row[2]
	if d.kind == "duel" and not foe.player then -- запись и бот стоят меньше живого
		n = if foe.ghost then n // 2 else math.max(0, n) // 3
	elseif foe.player and (p.foes.n[tostring(foe.user)] or 0) > Economy.sameLimit then -- с одним человеком весь день — без кубков
		n = 0
	end
	n = math.max(-p.cups, n) + 0 -- плюс ноль: чтобы не вышло «−0»
	p.cups += n
	return n
end

local function remember(p: Store.Profile, bodies: { string })
	local list: { string } = if type(p.more.bodies) == "table" then p.more.bodies :: any else {}
	for _, b in bodies do
		table.insert(list, b)
	end
	while #list > FRESH do
		table.remove(list, 1)
	end
	p.more.bodies = list
end

-- left: соперник вышел, победа полная
function Prize.give(d: any, i: number, won: boolean, left: boolean)
	local s, foe = d.sides[i], d.sides[3 - i]
	local player: Player = s.player
	local p = Store.get(player)
	if not p or not Seat.of(player) then
		return
	end
	local prompt = s.last or s.text
	if s.auto then
		Seat.toast(player, "За тебя дрался бот, поэтому награды нет. Нажимай сам!")
		return
	elseif not prompt then -- соперник вышел раньше первого промпта
		Seat.toast(player, "Соперник вышел. Победа за тобой.")
		return
	end
	remember(p, s.bodies)
	local out: any = { kind = "fight", match = d.kind, win = won, left = left, score = { d.score[i], d.score[3 - i] }, prompt = prompt, foe = Public.text(foe.last or foe.text or ""), nick = foe.nick }
	out.tokens = Goals.fought(player, { kind = d.kind, win = won, prompt = prompt, ai = p.ai, human = foe.player ~= nil, ghost = foe.ghost == true, foe = if foe.player then foe.user else nil, rung = d.o.rung })
	out.cups = cups(p, d, i, won)
	if won and (foe.player or foe.ghost) and TAKES[d.kind] and foe.last then
		out.cage = Capture.won(player, foe, prompt)
	end
	Ghosts.save(player, s)
	local over: ((any, number, boolean) -> any)? = d.o.over
	local more = if over then over(d, i, won) else nil
	for k, v in more or {} do
		out[k] = v
	end
	Seat.me(player)
	Seat.tell(player, "reward", out)
	Offers.fought(player, d, i, won)
end

-- Сбежал: поражение в счёт, награды нет.
function Prize.quit(d: any, i: number)
	local s = d.sides[i]
	local p = if s.player then Store.get(s.player) else nil
	local foe = d.sides[3 - i]
	if p and (foe.player or foe.ghost) then -- вышел из боя с человеком или его записью: проиграл
		p.fights += 1
		p.more.fell = true
		cups(p, d, i, false)
	end
end

return Prize
