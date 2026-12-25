--!strict
-- Одна стычка: обычные удары на сближении и развязка двух приказов. Числа и правила — docs/FIGHT.md.
local Effect = require("./Effect")
local Glitches = require("../data/Glitches")
local Manner = require("./Manner")
local N = require("../data/Numbers")
local State = require("./State")
local Types = require("../Types")

type Order = Types.Order
type Who = State.Who
type F = State.F
type Glitch = Glitches.Glitch
local Clash = {}

-- во сколько раз сильнее всё, что делает боец: телосложение, причины, рост, фракция сюда не входит
local function might(F: F, me: Who): number
	local k = (100 / me.f.build) * (1 + me.adv) * me.f.even * me.grow * me.power * (if me.f.guess then N.guess else 1)
	return k * (if F.clash >= F.late then N.late else 1)
end

local function held(F: F, me: Who, key: string): boolean
	return (me.at[key] or 0) >= F.clash
end
Clash.held = held

local function taken(F: F, me: Who): number
	local k = if held(F, me, "fridge") or held(F, me, "cage") then 0.5 else 1
	for _, g in State.glitches(F, me) do
		k *= g.taken or 1
	end
	return if held(F, me, "play") then 0 else k
end

-- обычные удары: до окна приказа, не добивают
function Clash.jabs(F: F)
	Effect.tick(F)
	local first = if F.r() < 0.5 then 1 else 2
	for k, i in { first, 3 - first } do
		local me, foe = F.who[i], F.who[3 - i]
		local roll = 1 - N.spread + F.r() * N.spread * 2
		local d = N.jab * roll * might(F, me) * taken(F, foe) * Effect.jab(F, me)
		for _, g in State.glitches(F, me) do
			d *= (g.chip or 1) * (if g.quiet == State.phase(F) then 0 else 1)
		end
		for _, g in State.glitches(F, foe) do
			d *= g.chipIn or 1
		end
		if held(F, me, "sleep") then
			d = 0
		end
		local t = 0.35 + k * 0.25
		if d > 0 then
			State.push(F, t - 0.15, "move", i, { move = "jab" })
			State.hurt(F, foe, d, t, { jab = true, el = me.el }, true)
		end
		if me.clone > 0 then
			State.hurt(F, foe, me.clone * (if F.clash >= F.late then N.late else 1), t + 0.1, { jab = true, clone = true, el = foe.el }, true)
		end
	end
end

-- что боец сделает на самом деле и насколько сильно; spend — нажат ли приказ против замаха
function Clash.plan(F: F, me: Who, want: Order?): (Order, number, boolean)
	local tell = F.tell[me.i]
	local order: Order, k = want or tell, 1
	local cage, sleep = held(F, me, "cage"), held(F, me, "sleep")
	if cage then
		return "guard", 0.5, false
	elseif sleep then
		return "guard", 0, false
	elseif held(F, me, "oneword") then
		order = tell
	end
	local gl = State.glitches(F, me)
	for _, g in gl do
		if g.only and g.only[State.phase(F)] then
			return g.only[State.phase(F)] :: Order, 1, false
		elseif g.ban == order then
			order, want = if tell == g.ban then "guard" else tell, nil
		end
	end
	local spend = false
	if want == nil then
		k = 1
	elseif order == tell then
		k = N.tell
	elseif me.will > 0 then
		k, spend = N.bluff, true
	else
		k = N.tired
	end
	if order ~= tell then
		for _, g in State.glitches(F, F.who[3 - me.i]) do
			k *= g.eye or 1
		end
	end
	if held(F, me, "oneword") then
		k = 0.6
	end
	return order, k, spend
end

-- множитель приказа: звезда, повтор, сбой, дописка
function Clash.power(F: F, me: Who, order: Order): (number, number)
	local k, add = might(F, me), if me.plus then (me.f.plus :: any)[order] else 0
	local star = me.stars or order == me.star
	for _, g in State.glitches(F, me) do
		star = star or g.stars == true
		if g.mul then
			k *= (g.mul :: any)[order] or 1
		end
		if g.at then
			k *= g.at[State.phase(F)] or 1
		end
		k *= g.all or 1
		if g.add then
			add += (g.add :: any)[order] or 0
		end
		if g.noPlus then
			add -= (me.f.plus :: any)[order]
		end
		if g.call and F.call == order then
			k *= g.call
		end
	end
	if F.clash == F.stake then -- двойная ставка
		k *= 2
	end
	if star then
		k *= N.star
	end
	if me.last[1] == order and me.last[2] == order then
		k *= N.bored
	end
	if order == "dodge" then
		k *= me.quick
	end
	k *= Effect.power(F, me, order)
	if me.boost and me.boost.n > 0 then
		k *= me.boost.k
	end
	return k, add
end

-- проигравший стычку: щадящие состояния смягчают один удар
local function land(F: F, me: Who, foe: Who, d: number, t: number, v: any, lost: boolean): number
	local green = if lost and d > 0 then foe.green else 0
	if lost and d > 0 then
		for _, key in { "help", "half" } do
			if (foe :: any)[key] > 0 then
				d *= (foe :: any)[key];
				(foe :: any)[key] = 0
				State.status(F, foe, key, false, t)
				break
			end
		end
	end
	d *= taken(F, foe)
	if d > 0 then
		State.hurt(F, foe, d, t, v)
	end
	if green > 0 then
		foe.green = 0
		State.status(F, foe, "minusminus", false, t + 0.1)
		if foe.hp > 0 then
			State.heal(F, foe, green, t + 0.1)
		end
	end
	return d
end

-- Почему так вышло для бойца i: ключ data/Clashes. Сначала редкое, потом обман, потом слабый приказ, потом сам расклад
local function why(F: F, i: number, order: { Order }, k: { number }, win: number): string
	local me, foe = F.who[i], F.who[3 - i]
	local mine, his = order[i], order[3 - i]
	local lied, tricked = mine ~= F.tell[i], his ~= F.tell[3 - i]
	if win > 0 and N.beats[order[win]] ~= order[3 - win] then
		return if win == i then "sleeping" else "asleep"
	elseif win > 0 and order[win] == "hit" and F.who[3 - win].wall then
		return if win == i then "through" else "ghost"
	elseif win == 0 then
		return "draw_" .. mine
	elseif win == i then
		if lied and his == N.counter[F.tell[i]] then
			return "fooled"
		end
		return if tricked and foe.skip then "caught" else "win_" .. mine
	end
	if tricked and mine == N.counter[F.tell[3 - i]] then
		return "tricked"
	elseif tricked and foe.skip and mine == F.tell[3 - i] then -- ждал простого обмана, а он соврал дважды
		return "doubled"
	elseif k[i] <= N.tired then
		return if me.will == 0 and lied then "tired" else "lose_" .. mine
	elseif me.last[1] == mine and me.last[2] == mine then
		return "bored"
	end
	return "lose_" .. mine
end

-- Редкий приём: выиграл две стычки подряд разными приказами — боец сам добавляет четвёртый удар, раз за раунд. Долбить одну кнопку не поможет
local function special(F: F, win: number, order: string, t: number)
	for i, me in F.who do
		local before = me.streak
		me.streak = if win == i then order else nil
		local foe = F.who[3 - i]
		if win == i and before and before ~= order and not me.special and not F.m.teach and foe.hp > 0 then
			me.special = true
			local x = me.f.special
			State.push(F, t, "special", i, { name = x.name, en = x.en, kind = x.kind, el = me.el })
			State.hurt(F, foe, N.special, t + 0.35, { el = me.el, move = x.kind, special = true })
		end
	end
end

local function seen(F: F, i: number, order: Order): State.Past
	return { tell = F.ask[i].order, order = order, cue = F.ask[i].cue ~= nil }
end

function Clash.go(F: F, inputs: { Types.Input })
	local a, b = F.who[1], F.who[2]
	local order: { Order }, k, legend = {} :: any, { 0, 0 }, { false, false }
	local mute = false
	for _, d in F.draws do
		mute = mute or d.key == "loading" and State.phase(F) == 3
	end
	if mute then -- стычка без приказов
		State.push(F, 0, "draw", 0, { mute = true, why = "mute" })
		return
	end
	local t = 0
	for i, me in F.who do
		local o, mult, spend = Clash.plan(F, me, inputs[i].order)
		for _, g in State.glitches(F, me) do
			if g.swap and o ~= "guard" then
				o = if o == "hit" then "dodge" else "hit"
			end
			if g.own and (g.own :: any)[o] then
				State.hurt(F, me, (g.own :: any)[o], 0.1, { own = true, el = me.el }, true)
			end
			if g.drain and o == "hit" then
				State.meter(F, F.who[3 - i], -g.drain, 0.4)
			end
		end
		if spend then
			me.will -= 1
			State.push(F, 0, "will", i, { v = me.will })
		end
		order[i], k[i] = o, mult
		if me.meter >= 100 and mult > 0 and not held(F, me, "cage") then -- полная шкала: приказ сам становится легендарным
			legend[i] = true
			State.push(F, t, "legend", i, { el = me.el, body = me.f.id or me.f.plan, name = me.f.name, order = o, long = me.legends == 0 })
			t += if me.legends == 0 then N.legend.scene else N.legend.again
			me.legends += 1
			me.meter = 0
			State.push(F, t, "meter", i, { v = 0, d = -100 })
		end
	end
	local win = if N.beats[order[1]] == order[2] then 1 elseif N.beats[order[2]] == order[1] then 2 else 0
	for i in F.who do -- по спящему бьют без ответа
		if held(F, F.who[3 - i], "sleep") and not held(F, F.who[i], "sleep") then
			win = i
		end
	end
	local pow, add = {}, {}
	for i, me in F.who do
		pow[i], add[i] = Clash.power(F, me, order[i])
		State.push(F, t, "strike", i, { order = order[i], power = k[i], told = order[i] == F.tell[i], star = me.stars or order[i] == me.star, el = (me.f.moves :: any)[order[i]].el, move = (me.f.moves :: any)[order[i]], legend = legend[i], why = why(F, i, order, k, win) })
	end
	if win > 0 and order[win] == "hit" and F.who[3 - win].wall then -- «Бей» прошёл сквозь
		F.who[3 - win].wall = false
		State.push(F, t + 0.35, "miss", win, { why = "ghosting" })
		State.status(F, F.who[3 - win], "ghosting", false, t + 0.35)
		State.meter(F, a, N.drawMeter, t + 0.7)
		State.meter(F, b, N.drawMeter, t + 0.7)
	elseif win > 0 then
		local me, foe = F.who[win], F.who[3 - win]
		local row = N.win[order[win]]
		local d = (row.d + add[win] + (if legend[win] then N.legend.win else 0)) * k[win] * pow[win] * (if me.ai == "gpd" then N.ai.gpdWin else 1)
		if order[win] == "guard" then
			State.push(F, t + 0.25, "block", win, {})
			State.push(F, t + 0.45, "counter", win, { move = me.f.moves.guard })
		elseif order[win] == "dodge" then
			State.push(F, t + 0.2, "miss", foe.i, { why = "dodge" })
		end
		local v = { big = true, el = me.el, order = order[win], move = (me.f.moves :: any)[order[win]].kind, legend = legend[win] }
		land(F, me, foe, d, t + (if order[win] == "hit" then 0.3 else 0.5), v, true)
		if not held(F, foe, "play") and k[win] > 0 then
			Effect.win(F, me, foe, (me.f.moves :: any)[order[win]], t + 0.6)
		end
		if legend[foe.i] then -- легендарный приём бьёт и в проигранной стычке
			land(F, foe, me, N.legend.lose * pow[foe.i], t + 0.65, { el = foe.el, legend = true }, false)
		end
		for _, g in State.glitches(F, me) do
			if g.heal and order[win] == "guard" then
				State.heal(F, me, g.heal, t + 0.6)
			end
		end
		for _, g in State.glitches(F, foe) do
			if g.lava then
				State.hurt(F, foe, g.lava, t + 0.7, { el = "fire", lava = true }, true)
			end
		end
		State.meter(F, me, if legend[win] then 0 else row.me, t + 0.7)
		State.meter(F, foe, if legend[foe.i] then 0 else row.foe, t + 0.7)
	else
		State.push(F, t + 0.3, "draw", 0, { order = order[1] })
		for i, me in F.who do
			local base = if legend[i] then N.legend.draw else N.draw[order[i]]
			if base > 0 then
				land(F, me, F.who[3 - i], base * k[i] * pow[i], t + 0.3, { el = me.el, order = order[i], move = (me.f.moves :: any)[order[i]].kind, legend = legend[i] }, false)
			end
		end
		for i, me in F.who do
			if order[i] ~= "guard" and k[i] > 0 and not held(F, F.who[3 - i], "play") then
				Effect.draw(F, me, F.who[3 - i], t + 0.55)
			end
			State.meter(F, me, if legend[i] then 0 else N.drawMeter, t + 0.7)
		end
	end
	special(F, win, if win > 0 then order[win] else "", t + 0.95)
	F.turned = false
	table.insert(F.past, { clash = F.clash, win = win, seen(F, 1, order[1]), seen(F, 2, order[2]) })
	for i, me in F.who do
		-- привычки для бота: идёт за замахом, отвечает на чужой, давит одну кнопку, играет наугад
		local want = { F.tell[i], N.counter[F.tell[3 - i]], me.last[1] or "" }
		for h = 1, 4 do
			me.habit[h] *= if h == 4 then 0.33 elseif want[h] == order[i] then 0.7 else 0.15
		end
		local n, key = me.tally, why(F, i, order, k, win)
		n.idle += if inputs[i].order then 0 else 1
		n.tricked += if key == "tricked" or key == "doubled" then 1 else 0
		n.tired += if win == 3 - i and k[i] <= N.tired and order[i] ~= F.tell[i] then 1 else 0
		n.bored += if key == "bored" then 1 else 0
		me.fell = win == 3 - i
		if me.fell and N.beats[order[win]] == order[i] and order[win] == F.tell[win] then -- замах был честный, его можно было прочитать
			n.lost[order[win]] += 1
		end
		me.lied = order[i] ~= F.tell[i]
		Manner.learn(F, me, order[i])
		if me.boost and me.boost.n > 0 then
			me.boost.n -= 1
		end
	end
	for i, me in F.who do
		me.last = { order[i], me.last[1] }
	end
end

return Clash
