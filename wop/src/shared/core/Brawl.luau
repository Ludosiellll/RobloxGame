--!strict
-- Свалка: до восьми бойцов на одном ринге, две команды. Ходы по 3,8 секунды: каждый жмёт один из трёх приказов, цель выбирается сама, большинство команды даёт общий удар,
-- упавший кидает на ринг вещи. Считает сервер, экран проигрывает события (docs/SERVER.md, «Свалка»). Одно зерно и одни нажатия — один и тот же бой.
local B = require("../data/Brawls")
local N = require("../data/Numbers")
local Rng = require("./Rng")
local Rules = require("./Rules")
local State = require("./State")
local Types = require("../Types")

type Order = Types.Order
export type Man = {
	i: number, team: number, seat: number, nick: string, f: Rules.Fighter, living: boolean, skill: number, -- living: за него решает человек
	hp: number, max: number, k: number, slip: number, down: boolean, last: { Order }, dealt: number, acted: number, idle: number, held: boolean, foe: number,
}
export type Moment = { i: number, key: string, n: number, t: number, foe: number?, thing: string?, d: number, v: number }
export type Turn = { n: number, open: number, close: number, dur: number, foe: { [number]: number }, tell: { [number]: Order }, late: boolean }
export type Call = { order: Order?, n: number, of: number }
export type Result = { order: { [number]: Order }, team: { Call }, ev: { Types.Event }, hp: { [number]: number }, left: { number } }
export type Fight = {
	men: { Man }, seed: number, r: () -> number, n: number, turn: Turn?, ev: { Types.Event }, win: number?, by: string?, calls: { { Order } }, moments: { Moment }, things: number,
}
-- до боя: ai — чей ИИ, living — человек, power — опыт: чем делить поровну; team — команда уже решена
export type Who = { ai: string, living: boolean, power: number, team: number? }

local Brawl = {}
local ORDERS = State.ORDERS

----------------------------------------------------------------------------- команды

-- Людей двух ИИ хватает: у обоих хотя бы двое, и команда вмещает всех своих. seats — сколько всего мест
function Brawl.ais(list: { Who }, seats: number): { string }?
	local count: { [string]: number } = {}
	for _, w in list do
		if w.living then
			count[w.ai] = (count[w.ai] or 0) + 1
		end
	end
	local names = {}
	for ai, n in count do
		if n >= 2 then
			table.insert(names, ai)
		end
	end
	table.sort(names, function(a, b)
		return if count[a] == count[b] then a < b else count[a] > count[b]
	end)
	return if #names >= 2 and count[names[1]] <= math.ceil(seats / 2) and count[names[2]] <= seats // 2 then { names[1], names[2] } else nil
end

-- Кому в какую команду. ais — команды по ИИ, остальные добирают; nil — поровну: и людей, и опыта. У кого команда уже есть, тот в ней и остаётся.
function Brawl.teams(list: { Who }, seats: number, ais: { string }?): { number }
	local most = { math.ceil(seats / 2), seats // 2 }
	local order = {}
	for i in list do
		order[i] = i
	end
	table.sort(order, function(a, b) -- сначала люди, опытные первыми
		local x, y = list[a], list[b]
		if x.living ~= y.living then
			return x.living
		end
		return if x.power == y.power then a < b else x.power > y.power
	end)
	local size, living, power = { 0, 0 }, { 0, 0 }, { 0, 0 }
	local team: { [number]: number } = {}
	local function put(i: number, k: number)
		team[i] = k
		size[k] += 1
		living[k] += if list[i].living then 1 else 0
		power[k] += list[i].power
	end
	for i, w in list do
		if w.team then
			put(i, w.team)
		end
	end
	for _, i in order do -- люди своих ИИ занимают места раньше остальных
		local k = if ais and list[i].living and not team[i] then table.find(ais, list[i].ai) else nil
		if k and size[k] < most[k] then
			put(i, k)
		end
	end
	for _, i in order do
		if not team[i] then
			local w = list[i]
			local k = if ais then table.find(ais, w.ai) else nil -- запись того же ИИ идёт к своим, пока есть место
			if not k or size[k] >= most[k] then
				local a, b = if w.living then living[1] else size[1], if w.living then living[2] else size[2]
				k = if a ~= b then (if a < b then 1 else 2) elseif power[1] <= power[2] then 1 else 2
			end
			put(i, if size[k :: number] >= most[k :: number] then 3 - k :: number else k :: number)
		end
	end
	return team
end

----------------------------------------------------------------------------- бой

-- list: бойцы по номерам. Неравные команды (вышло 2 на 3) уравнивают здоровье и сила.
function Brawl.new(seed: number, list: { { team: number, seat: number, nick: string, f: Rules.Fighter, living: boolean, skill: number, power: number? } }): Fight
	local size = { 0, 0 }
	for _, x in list do
		size[x.team] += 1
	end
	local men: { Man } = {}
	for i, x in list do
		local even = (size[3 - x.team] / size[x.team]) ^ (B.even * (math.min(size[1], size[2]) - 1))
		local k = math.clamp(100 / x.f.build * x.f.even * (x.power or 1), 1 / B.most, B.most)
		local max = math.floor(math.clamp(x.f.hp, 94, 106) * even + 0.5)
		men[i] = {
			i = i, team = x.team, seat = x.seat, nick = x.nick, f = x.f, living = x.living, skill = x.skill,
			hp = max, max = max, k = k * even, slip = 1, down = false, last = {}, dealt = 0, acted = 0, idle = 0, held = false, foe = 0,
		}
	end
	return { men = men, seed = seed, r = Rng.new(seed), n = 0, turn = nil, ev = {}, win = nil, by = nil, calls = { {}, {} }, moments = {}, things = seed % #B.things }
end

-- сколько в командах стоит на ногах
function Brawl.left(F: Fight): { number }
	local out = { 0, 0 }
	for _, m in F.men do
		out[m.team] += if m.down then 0 else 1
	end
	return out
end

local function cent(t: number): number
	return math.floor(t * 100 + 0.5) / 100
end
local function push(F: Fight, t: number, k: string, who: number, v: any)
	table.insert(F.ev, { t = cent(t), k = k, who = who, v = v })
end

-- Кто за кем выбирает цель и бьёт: через одного, команды начинают по очереди. Иначе первая команда чаще побеждает
local function row(F: Fight): { Man }
	local side: { { Man } } = { {}, {} }
	for _, m in F.men do
		table.insert(side[m.team], m)
	end
	local first = (F.n + F.seed) % 2 + 1
	local out = {}
	for k = 1, math.max(#side[1], #side[2]) do
		for _, i in { first, 3 - first } do
			if side[i][k] then
				table.insert(out, side[i][k])
			end
		end
	end
	return out
end

-- Начать ход: кто на кого смотрит и кто чем замахнулся. nil — бой кончен.
function Brawl.turn(F: Fight): Turn?
	if F.win then
		return nil
	end
	F.n += 1
	local foe: { [number]: number }, tell: { [number]: Order }, busy: { [number]: number } = {}, {}, {}
	for _, me in row(F) do
		local best, low = 0, math.huge
		for _, x in F.men do
			if x.team ~= me.team and not x.down then
				-- стоящие держатся своей пары, но на побитого идут вдвоём; лежащему всё равно, в кого кидать
				local v = if me.down then F.r() else (busy[x.i] or 0) * 10 - (1 - x.hp / x.max) * B.focus + math.abs(x.seat - me.seat) - (if foe[x.i] == me.i then 8 else 0) - (if me.foe == x.i then 0.5 else 0)
				if v < low then
					best, low = x.i, v
				end
			end
		end
		foe[me.i], me.foe = best, best
		if not me.down then
			busy[best] = (busy[best] or 0) + 1
			local lean = me.f.lean
			local x = F.r() * (lean.hit + lean.guard + lean.dodge)
			local o: Order = if x < lean.hit then "hit" elseif x < lean.hit + lean.guard then "guard" else "dodge"
			if me.last[1] == o and me.last[2] == o then -- третий раз подряд сам не замахнётся
				o = N.counter[o] :: Order
			end
			tell[me.i] = o
		end
	end
	local turn: Turn = { n = F.n, open = B.time.open, close = B.time.close, dur = B.time.dur, foe = foe, tell = tell, late = F.n >= B.lateFrom }
	F.turn = turn
	return turn
end

-- Какой приказ набрал больше голосов и сколько. Поровну у двух — договориться не вышло.
function Brawl.major(votes: { [number]: Order }): (Order?, number)
	local n: { [string]: number } = { hit = 0, guard = 0, dodge = 0 }
	for _, o in votes do
		n[o] += 1
	end
	local best: Order?, top = nil, 0
	for _, o in ORDERS do
		if n[o] > top then
			best, top = o, n[o]
		elseif n[o] == top then
			best = nil
		end
	end
	return best, top
end

-- бот и запись: чаще слушают живых из своей команды (без живых — своего капитана), иначе отвечают на замах врага, то просто бьют, чем замахнулись
local function think(F: Fight, me: Man, turn: Turn, call: Order?, listen: number): Order
	local a, b, c, any = F.r(), F.r(), F.r(), ORDERS[math.floor(F.r() * 3) + 1]
	if call and a < listen then
		return call
	elseif me.down then
		return any
	elseif b < 0.15 + 0.5 * (if me.living then 0 else me.skill) then
		return N.counter[turn.tell[turn.foe[me.i]]] :: Order
	end
	return if c < 0.6 then turn.tell[me.i] else any
end

local function moment(F: Fight, i: number, key: string, t: number, d: number, foe: number?, thing: string?)
	local v = B.moments[key].v + d * 0.2 + F.n * 0.5 + (if F.men[i].living then B.living else 0)
	table.insert(F.moments, { i = i, key = key, n = F.n, t = cent(t), foe = foe, thing = thing, d = d, v = v })
end

-- удар по бойцу; v.by — кто бил
local function hurt(F: Fight, me: Man, d: number, t: number, v: any)
	if me.down then
		return
	end
	d = State.round(d)
	local left = Brawl.left(F)
	local fall, hold = me.hp - d < 1, left[me.team] == 1 and (F.n < B.keep or left[3 - me.team] == 0)
	d = if not fall then d elseif hold then math.max(0, me.hp - 1) else me.hp
	me.hp = State.round(me.hp - d)
	v.d, v.hp = State.round(d), me.hp
	push(F, t, "hurt", me.i, v)
	if fall and hold then
		push(F, t, "hold", me.i, {})
		if not me.held then
			me.held = true
			moment(F, me.i, "hold", t, 0)
		end
	elseif fall then
		me.down = true
		push(F, t + 0.05, "ko", me.i, { by = v.by, team = v.team })
	end
	local by: Man? = if v.by then F.men[v.by] else nil
	if by then
		by.dealt += d
		if not me.down then
			moment(F, by.i, "hit", t, v.d, me.i, v.thing)
		elseif v.toss then
			moment(F, by.i, "toss", t, v.d, me.i, v.thing)
		else
			moment(F, by.i, if left[by.team] == 1 and not by.down then "last" elseif by.hp <= by.max * 0.2 then "edge" else "ko", t, v.d, me.i)
		end
	end
end

local function bored(last: { Order }, o: Order): number
	return if last[1] == o and last[2] == o then B.bored else 1
end
-- самый побитый из стоящих в команде: своему помогают, чужого добивают
local function pick(F: Fight, team: number): Man?
	local out: Man? = nil
	for _, x in F.men do
		if x.team == team and not x.down and (not out or x.hp / x.max < out.hp / out.max) then
			out = x
		end
	end
	return out
end
-- Чей приказ подхватят боты: большинство живых; разошлись поровну — кто-то из них; живых нет — капитан, самый меткий из стоящих ботов.
local function lead(F: Fight, turn: Turn, team: number, votes: { [number]: Order }): (Order?, number)
	local o = (Brawl.major(votes))
	local x = F.r()
	if o then
		return o, B.listen
	end
	local said: { Order } = {}
	for _, m in F.men do
		local v = votes[m.i]
		if v then
			table.insert(said, v)
		end
	end
	if #said > 0 then
		return said[math.floor(x * #said) + 1], B.listen
	end
	local best: Man? = nil
	for _, m in F.men do
		if m.team == team and not m.down and not m.living and (not best or m.skill > best.skill) then
			best = m
		end
	end
	return if best then think(F, best, turn, nil, 0) else nil, B.band
end

-- Время вышло: побеждает команда, у которой осталась большая доля здоровья.
function Brawl.stop(F: Fight)
	local hp, max, dealt = { 0, 0 }, { 0, 0 }, { 0, 0 }
	for _, m in F.men do
		hp[m.team] += m.hp
		max[m.team] += m.max
		dealt[m.team] += m.dealt
	end
	local a, b = hp[1] / max[1], hp[2] / max[2]
	F.win, F.by = if a == b then (if dealt[1] >= dealt[2] then 1 else 2) elseif a > b then 1 else 2, "time"
end

-- Развязка хода. want: что нажали живые; нет — промолчал. За ботов и записи решает сама.
function Brawl.go(F: Fight, want: { [number]: Order? }): Result
	local turn = F.turn :: Turn
	F.ev = {}
	local late = 1 + B.late * math.max(0, F.n - B.lateFrom + 1)
	local order: { [number]: Order } = {}
	local votes: { { [number]: Order } } = { {}, {} }
	for _, me in F.men do
		local o = if me.living then want[me.i] else nil
		me.idle = if o then 0 else me.idle + 1
		if o then
			me.acted += 1
			votes[me.team][me.i] = o
		end
	end
	-- у чьей команды меньше здоровья, та бьёт сильнее: перевес не должен решать бой с первых ходов
	local share, rage = { 0, 0 }, { 1, 1 }
	for i = 1, 2 do
		local hp, max = 0, 0
		for _, m in F.men do
			if m.team == i then
				hp, max = hp + m.hp, max + m.max
			end
		end
		share[i] = hp / max
	end
	for i = 1, 2 do
		rage[i] = 1 + B.rage * math.max(0, share[3 - i] - share[i])
	end
	local calls: { [number]: Order? }, listen = {}, { 0, 0 }
	for i = 1, 2 do
		calls[i], listen[i] = lead(F, turn, i, votes[i])
	end
	for _, me in F.men do
		if not me.living then
			votes[me.team][me.i] = think(F, me, turn, calls[me.team], listen[me.team])
		end
		order[me.i] = votes[me.team][me.i]
			or (if me.idle >= B.quiet then think(F, me, turn, nil, 0) else turn.tell[me.i]) -- промолчал второй ход подряд — решает бот, но в приказ команды молчание не идёт
			or "hit"
	end
	-- стычки: все бьют разом, поэтому упавший в этом ходу свой удар ещё наносит
	local up: { Man } = {}
	for _, me in row(F) do
		if not me.down then
			table.insert(up, me)
		end
	end
	for k, me in up do
		local foe = F.men[turn.foe[me.i]]
		local o, his = order[me.i], order[foe.i]
		local res = if N.beats[o] == his then "win" elseif N.beats[his] == o then "lose" else "draw"
		local move, told, star = (me.f.moves :: any)[o], o == turn.tell[me.i], o == me.f.star
		local t = 0.05 + (k - 1) * 0.07
		local d = (if res == "win" then B.win elseif res == "draw" then B.draw else B.lose) * late * rage[me.team] * me.k * me.slip * bored(me.last, o)
		d *= if not votes[me.team][me.i] then B.idle elseif told then B.told else 1
		d *= if star then B.star else 1
		d *= if (N.strong[me.f.element] or {})[foe.f.element] then B.element elseif (N.strong[foe.f.element] or {})[me.f.element] then 1 / B.element else 1
		d *= 1 - N.spread + F.r() * N.spread * 2
		push(F, t, "strike", me.i, { order = o, foe = foe.i, move = move, told = told, star = star, el = move.el, res = res })
		if res == "win" and o == "guard" then
			push(F, t + 0.2, "block", me.i, { foe = foe.i })
		elseif res == "lose" and his == "dodge" then
			push(F, t + 0.2, "miss", me.i, { foe = foe.i, why = "dodge" })
		end
		hurt(F, foe, d, t + 0.3, { by = me.i, el = move.el, move = move.kind, big = if res == "win" then true else nil })
	end
	for _, me in up do
		me.slip = 1
	end
	-- лежащие кидают вещи; упавший в этом ходу ещё падает
	local n = 0
	for _, me in row(F) do
		if not me.down or table.find(up, me) then
			continue
		end
		local t, o = 0.75 + n * 0.06, order[me.i]
		local pow = if votes[me.team][me.i] then 1 else B.lazy
		n += 1
		F.things += 1
		local thing = B.things[F.things % #B.things + 1]
		local foe, ally = F.men[turn.foe[me.i]], pick(F, me.team)
		foe = if foe.down then pick(F, 3 - me.team) or foe else foe -- того, в кого целил, уже сбили: летит в самого побитого
		if o == "guard" and ally then
			push(F, t, "toss", me.i, { thing = thing, ally = ally.i, order = o })
			local low = ally.hp <= ally.max * 0.15
			local d = State.round(math.min(B.heal * pow, ally.max - ally.hp))
			ally.hp = State.round(ally.hp + d)
			push(F, t + 0.3, "heal", ally.i, { d = d, hp = ally.hp, by = me.i })
			if low then
				moment(F, me.i, "save", t, d, ally.i, thing)
			end
		elseif o ~= "guard" and not foe.down then
			push(F, t, "toss", me.i, { thing = thing, foe = foe.i, order = o })
			if o == "hit" then
				hurt(F, foe, B.toss * pow * late * rage[me.team], t + 0.3, { by = me.i, toss = true, thing = thing, el = "normal", move = "throw" })
			else
				foe.slip = math.min(foe.slip, if pow < 1 then (1 + B.slip) / 2 else B.slip)
				push(F, t + 0.3, "status", foe.i, { key = "slip", on = true, by = me.i })
			end
		end
	end
	-- общий удар: приказ, который дала больше чем половина команды; добивает самого побитого врага
	local team: { Call } = {}
	for k = 1, 2 do
		local i = if (F.n + F.seed) % 2 == 0 then k else 3 - k
		local of = 0
		for _, m in F.men do
			of += if m.team == i then 1 else 0
		end
		local o, count = Brawl.major(votes[i])
		o = if count * 2 > of then o else nil
		team[i] = { order = o, n = count, of = of }
		local foe = pick(F, 3 - i)
		if o and of > 1 and foe and Brawl.left(F)[i] > 0 then
			local t = 1.05 + (k - 1) * 0.08
			push(F, t, "team", 0, { team = i, order = o, foe = foe.i, n = count })
			hurt(F, foe, B.team * late * rage[i] * count / of * bored(F.calls[i], o) * (if N.beats[o] == order[foe.i] then B.teamWin else 1), t + 0.2, { team = true, el = "normal", big = true })
		end
		F.calls[i] = if o then { o, F.calls[i][1] } else {}
	end
	for _, me in F.men do
		me.last = { order[me.i], me.last[1] }
	end
	-- конец: одна команда лежит или вышли ходы — тогда у кого больше здоровья
	local left, hp = Brawl.left(F), {}
	if left[1] == 0 or left[2] == 0 then
		F.win, F.by = if left[1] == 0 then 2 else 1, "ko"
	elseif F.n >= B.turns then
		Brawl.stop(F)
	end
	local at = {}
	for i, e in F.ev do -- по времени; одновременные — как случились
		at[e] = i
	end
	table.sort(F.ev, function(a: Types.Event, b: Types.Event)
		return if a.t == b.t then at[a] < at[b] else a.t < b.t
	end)
	for i, m in F.men do
		hp[i] = m.hp
	end
	return { order = order, team = team, ev = F.ev, hp = hp, left = left }
end

-- Лучший момент боя: чей, когда и подпись на двух языках.
function Brawl.best(F: Fight): any
	local best: Moment? = nil
	for _, m in F.moments do
		if not best or m.v > best.v then
			best = m
		end
	end
	if not best then
		return nil
	end
	local m: Moment = best
	local function fill(s: string): string
		return (s:gsub("{(%a+)}", { foe = if m.foe then F.men[m.foe].nick else "", n = tostring(math.floor(m.d + 0.5)) }))
	end
	local text = B.moments[m.key]
	return { i = m.i, key = m.key, n = m.n, t = m.t, foe = m.foe, thing = m.thing, ru = fill(text.ru), en = fill(text.en) }
end

return Brawl
