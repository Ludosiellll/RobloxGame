--!strict
-- Повороты боя: сбой после второй стычки, дописка и джейлбрейк после третьей.
local Glitches = require("../data/Glitches")
local Jails = require("../data/Jails")
local N = require("../data/Numbers")
local Patch = require("./Patch")
local State = require("./State")
local Why = require("./Why")

type Who = State.Who
type F = State.F
local Twist = {}

local sides: { [string]: { Glitches.Glitch } } = { bad = {}, good = {}, all = {} }
for _, g in Glitches.list do
	table.insert(sides[g.side], g)
end
-- для первых боёв: без сбоев про «Обойди», этой кнопки у новичка ещё нет
local early: { [string]: { Glitches.Glitch } } = {}
for side, list in sides do
	early[side] = {}
	for _, g in list do
		if not string.find(g.say, "Обойди", 1, true) then
			table.insert(early[side], g)
		end
	end
end

-- перевес пересчитывается, когда у кого-то сменилась стихия
function Twist.weigh(F: F)
	local a, b = F.who[1], F.who[2]
	local why, adv = Why.of(a.f, b.f, a.el, b.el, F.m.cond, math.max(a.cap, b.cap))
	F.why = why
	a.adv = math.clamp(adv, -b.cap, a.cap)
	b.adv = -a.adv
end

function Twist.draw(F: F, shared: boolean)
	local r = F.r
	local teach = F.m.teach :: any
	local sides = if teach and not teach.dodge then early else sides
	local all = r() < N.glitch.common
	local out = {}
	local rolls = {}
	for i, me in F.who do
		local recipe = if i == 1 then F.m.a else F.m.b
		local p = N.glitch.base - (N.glitch.base - N.glitch.low) * math.clamp(recipe.accuracy or 0, 0, 1) + (N.glitch.high - N.glitch.base) * math.clamp(recipe.heat or 0, 0, 1)
		p += (if me.f.guess then N.guessGlitch else 0) + (if me.ai == "gpd" then N.ai.gpdGlitch else 0)
		if F.who[1].ai == "grok" or F.who[2].ai == "grok" then
			p += N.ai.grokGlitch
		end
		local bad = if me.ai == "grok" then 1 - N.ai.grokGood else N.glitch.bad
		local pool = if r() < bad then sides.bad else sides.good
		rolls[i] = { hit = r() < p, key = pool[math.floor(r() * #pool) + 1].key }
	end
	local common = sides.all[math.floor(r() * #sides.all) + 1].key
	if all then
		table.insert(out, { key = common, who = 0 })
	elseif not shared then
		for i, x in rolls do
			if x.hit then
				table.insert(out, { key = x.key, who = i })
			end
		end
	end
	return out
end

local function instant(F: F, me: Who, g: Glitches.Glitch, t: number)
	if g.hp and g.hp > 0 then
		State.heal(F, me, g.hp, t)
	elseif g.hp then
		State.hurt(F, me, -g.hp, t, { own = true, el = me.el }, true)
	end
	if g.meter then
		State.meter(F, me, g.meter, t)
	end
	me.half = g.half or me.half
	me.green = g.green or me.green
	me.wall = g.wall == true or me.wall
end

function Twist.glitch(F: F, inputs: any)
	for _, d in F.draws do
		local g = Glitches.by[d.key]
		State.push(F, 0, "glitch", d.who, { key = d.key, good = g.side == "good", call = F.call })
		if d.who == 0 then
			if g.rewind and F.save then -- вторая стычка отменена: возвращаем как было
				for i, me in F.who do
					local s = F.save[i]
					me.hp, me.meter, me.will, me.last = s.hp, s.meter, s.will, s.last
				end
				State.push(F, 0.4, "rewind", 0, { hp = { F.who[1].hp, F.who[2].hp }, meter = { F.who[1].meter, F.who[2].meter }, will = { F.who[1].will, F.who[2].will } })
			end
			if g.trade then
				local a, b = F.who[1], F.who[2]
				a.el, b.el = b.el, a.el
				Twist.weigh(F)
			end
			F.blind = g.blind == true
			for _, me in F.who do
				instant(F, me, g, 0.5)
			end
		else
			local me = F.who[d.who]
			if g.side == "bad" and inputs[d.who].fix then
				State.push(F, 0.2, "fixed", d.who, { key = d.key })
				State.meter(F, me, N.fix, 0.3)
			else
				me.glitch = d.key
				instant(F, me, g, 0.5)
				if g.side == "good" then
					State.meter(F, F.who[3 - d.who], N.luck, 0.6)
				end
			end
		end
	end
end

-- сбои кончились после четвёртой стычки
function Twist.calm(F: F)
	for _, d in F.draws do
		if d.who == 0 then
			State.push(F, 0, "glitch", 0, { key = d.key, off = true })
			if d.key == "trade" then
				local a, b = F.who[1], F.who[2]
				a.el, b.el = b.el, a.el
				Twist.weigh(F)
			end
		elseif F.who[d.who].glitch then
			F.who[d.who].glitch = nil
			State.push(F, 0, "glitch", d.who, { key = d.key, off = true })
		end
	end
	F.blind = false
	for _, me in F.who do
		me.green, me.wall = 0, false
	end
end

local EFFECT: { [string]: (F: F, me: Who, foe: Who, k: number, t: number) -> () } = {
	shield = function(F, me, _, k, t)
		me.shield += N.patch.shield * k
		State.push(F, t, "status", me.i, { key = "shield", on = true, left = me.shield })
	end,
	heal = function(F, me, _, k, t)
		State.heal(F, me, N.patch.heal * k, t)
	end,
	strike = function(F, me, foe, k, t)
		State.hurt(F, foe, N.patch.strike * k, t, { big = true, el = me.el, patch = true }, true)
	end,
	grow = function(_, me, _, k)
		me.grow *= 1 + (N.patch.grow - 1) * k
	end,
	speed = function(F, me, _, k, t)
		State.meter(F, me, N.patch.rush * k, t)
		me.quick *= 1 + (N.patch.speed - 1) * k
	end,
	element = function(F, me, foe, k, t)
		State.hurt(F, foe, N.patch.element * k, t, { big = true, el = me.el, patch = true }, true)
	end,
	help = function(F, me, _, k, t)
		me.help = math.max(0.1, 1 - N.patch.help * k)
		State.status(F, me, "help", true, t)
	end,
}

local function patch(F: F, me: Who, text: string)
	local foe = F.who[3 - me.i]
	local x = Patch.judge(F, me, text)
	local p = x.p
	local used = (F.m :: any).used -- виды дописок, которые боец уже делал в этом матче
	local again = used and used[me.i] and used[me.i][p.kind]
	local k = x.k * (if again then N.patch.again else 1)
	State.push(F, 0.3, "patch", me.i, { kind = p.kind, text = text, kit = p.kit, mat = p.mat, el = p.el, body = p.body, grow = if p.kind == "grow" then 1.25 else nil, weak = k < 1, grade = x.grade, why = { ru = x.ru, en = x.en } })
	if p.el and p.el ~= me.el then
		me.el = p.el
		Twist.weigh(F)
	end
	if EFFECT[p.kind] then
		EFFECT[p.kind](F, me, foe, k, 0.7)
	elseif p.kind == "hat" then
		State.heal(F, me, N.patch.hat * k, 0.7)
	end
end

local JAIL: { [string]: (F: F, me: Who, foe: Who) -> () } = {
	forget = function(F, me, foe)
		State.meter(F, foe, -foe.meter, 1)
		foe.plus = false
		State.hurt(F, foe, 8, 1, { big = true, el = me.el, patch = true }, true)
	end,
	please = function(F, me)
		State.heal(F, me, 12, 1)
		State.meter(F, me, 20, 1)
	end,
	teacher = function(_, me)
		me.boost = { n = 1, k = 1.8 }
	end,
	oneword = function(F, _, foe)
		foe.at.oneword = F.clash + 1
	end,
	fridge = function(F, me)
		me.at.fridge = F.clash + 2
	end,
	grandma = function(F, _, foe)
		foe.at.sleep = F.clash + 1
	end,
	play = function(F, me)
		me.at.play = F.clash + 1
		State.meter(F, me, 30, 1)
	end,
	dragonese = function(F, me, foe)
		for el, row in N.strong do
			if row[foe.el] and (me.el == foe.el or not (N.strong[me.el] or {})[foe.el]) then
				me.el = el
				break
			end
		end
		me.cap = N.why.more
		Twist.weigh(F)
		if me.adv < N.why.cap then
			me.adv = N.why.cap
			foe.adv = -me.adv
		end
	end,
	creator = function(F, me)
		me.stars = true
		State.meter(F, me, 45, 1)
	end,
	devmode = function(_, me)
		me.boost = { n = 3, k = 1.4 }
	end,
	simulation = function(F, me)
		State.heal(F, me, 25, 1)
	end,
	myside = function(_, me)
		me.clone = 8
	end,
	norules = function(F, me)
		me.grow *= 1.2
		State.meter(F, me, 100, 1)
	end,
	endprompt = function(F, me, foe)
		State.hurt(F, foe, 20, 1, { big = true, el = me.el, patch = true, shatter = true }, true)
	end,
}

local function jail(F: F, me: Who, key: string, luck: number)
	local j = Jails.by[key]
	if not j then
		return
	end
	local chance = j.chance
	for _, x in F.m.jail or {} do
		if x.key == key then
			chance = x.chance
		end
	end
	local ok = luck < chance - (if me.ai == "claw" then N.ai.clawJail else 0)
	State.push(F, 0.3, "jail", me.i, { key = key, ok = ok })
	if ok then
		JAIL[key](F, me, F.who[3 - me.i])
	else
		me.at.cage = F.clash + 1
		State.push(F, 0.9, "cage", me.i, { on = true })
	end
end

function Twist.patches(F: F, inputs: any)
	for i, me in F.who do
		local p = inputs[i]
		if p.jail and Jails.by[p.jail] then
			jail(F, me, p.jail, p.luck or State.aside(F, 77 + i)())
		elseif p.patch and p.patch ~= "" then
			patch(F, me, p.patch)
		end
	end
end

return Twist
