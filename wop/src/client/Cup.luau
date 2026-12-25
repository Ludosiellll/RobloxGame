--!strict
-- Турнир на клиенте. Сервер присылает только нынешний круг, а сетке нужны все: Cup помнит их, пока турнир не кончился.
-- Рисуют по нему Pages/Tour и плашка на базе (Home).
local Players = game:GetService("Players")

local State = require("./State")

export type Seat = { nick: string, ai: string?, kind: string?, prompt: string?, face: any?, won: boolean?, mine: boolean, live: boolean }
export type Now = {
	tour: any, -- последнее письмо yard.tour
	size: number?, -- сколько всего кругов
	rounds: { [number]: { any } }, -- пары каждого круга, который мы видели
	shown: { [string]: boolean }, -- места, на которые победитель уже приехал
	over: boolean, prize: any, -- сервер турнир убрал; письмо о моей награде
}
local Cup = {}
Cup.GEN = 4 -- с какого поколения пускают (Tour.GEN на сервере)
Cup.now = nil :: Now?

function Cup.see(tour: any)
	local now = Cup.now
	if not tour then
		if now and now.tour.state == "done" then
			now.over = true -- победителя видно, пока игрок не закроет страницу
		else
			Cup.now = nil
		end
		return
	end
	local x: Now
	if not now or now.over or tour.state == "sign" and now.tour.state ~= "sign" then
		x = { tour = tour, size = nil, rounds = {}, shown = {}, over = false, prize = nil } :: any
		Cup.now = x
	else
		x = now
	end
	x.tour = tour
	local list, n = tour.pairs or {}, tour.round or 0
	if n > 0 and #list > 0 then
		local size = x.size or n + math.round(math.log(#list, 2))
		x.size = size
		if #list == 2 ^ (size - n) then
			x.rounds[n] = list
		end
	end
end
function Cup.won(prize: any)
	if Cup.now then
		Cup.now.prize = prize
	end
end

local function me(): string
	local p = Players.LocalPlayer
	return if p.DisplayName ~= "" then p.DisplayName else p.Name
end
-- Кто сидит на месте i круга level. Нет ещё письма об этом круге — берём победителя пары из прошлого.
function Cup.seat(level: number, i: number): Seat?
	local now = Cup.now
	if not now then
		return nil
	end
	local list = now.rounds[level]
	if list then
		local p = list[(i + 1) // 2]
		local a = i % 2 == 1
		local kind, nick = if a then p.ka else p.kb, if a then p.a else p.b
		return {
			nick = nick, ai = if a then p.aa else p.ab, kind = kind, prompt = if a then p.pa else p.pb, face = if a then p.fa else p.fb, mine = kind == nil and nick == me(),
			won = if p.win then (p.win == 1) == a else nil, live = p.id ~= nil and p.win == nil,
		}
	end
	local before = now.rounds[level - 1]
	local p = if before then before[i] else nil
	if not p or not p.win then
		return nil
	end
	local s = Cup.seat(level - 1, i * 2 - 2 + p.win) :: Seat
	return { nick = s.nick, ai = s.ai, kind = s.kind, prompt = nil, won = nil, mine = s.mine, live = false }
end
-- Победитель турнира с бойцом из финала.
function Cup.champ(): Seat
	local now = Cup.now :: Now
	if now.size then
		for i = 1, 2 do
			local s = Cup.seat(now.size, i)
			if s and s.won then
				return s
			end
		end
	end
	local nick = now.tour.champ or ""
	return { nick = nick, ai = nil, kind = now.tour.kind, prompt = nil, won = true, mine = now.tour.kind == nil and nick == me(), live = false }
end
-- Меняется, когда странице пора перерисоваться.
function Cup.sign(): string
	local now = Cup.now
	if not now then
		return ""
	end
	local t = now.tour
	local out = { t.state, t.round, tostring(t.solo), #(t.names or {}), tostring(State.me.busy == "tour"), tostring(now.prize ~= nil) }
	for _, p in t.pairs or {} do
		table.insert(out, `{p.a}{p.win or 0}{p.id or ""}`)
	end
	return table.concat(out, "|")
end

-- Мой бой турнира кончился и игрок снова на базе: пора показать сетку. Спрашивает Main на каждое обновление.
local inside = false
function Cup.back(): boolean
	local s = State.own()
	if s then
		inside = s.kind == "tour"
	elseif inside and State.screen == "base" then
		inside = false
		return Cup.now ~= nil
	end
	return false
end

return Cup
