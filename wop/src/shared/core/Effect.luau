--!strict
-- След от удара стихией и польза вещи. Каждый след — от приёма той стихии, которым выиграна стычка; числа — Numbers.effect и Numbers.gift, слова — data/Effects.
local Effects = require("../data/Effects")
local N = require("../data/Numbers")
local Rules = require("./Rules")
local State = require("./State")
local Types = require("../Types")

type Who = State.Who
type F = State.F
local Effect = {}

local function push(F: F, on: Who, by: Who, key: string, t: number)
	local x = (Effects.el :: any)[key]
	local say = if x then x.say else (Effects.gift :: any)[key]
	State.push(F, t, "effect", on.i, { key = key, by = by.i, el = if x then key else by.el, text = say.ru })
end

-- до первой стычки: щит и разгон от вещи
function Effect.start(F: F)
	for _, me in F.who do
		if me.f.gift == "cover" then
			me.shield += N.gift.cover
		elseif me.f.gift == "lift" then
			me.meter = math.min(100, me.meter + N.gift.lift)
		end
	end
end

-- победный приказ
function Effect.win(F: F, me: Who, foe: Who, move: Rules.Move, t: number)
	if me.f.gift == "edge" and not me.used and move.item then
		me.used = true
		push(F, foe, me, "edge", t)
		State.hurt(F, foe, N.gift.edge, t, { el = me.el, own = true }, true)
	end
	local key, v = move.el, N.effect[move.el]
	if not v or foe.hp <= 0 then
		return
	end
	local self = key == "metal" or key == "light" or key == "wind"
	push(F, if self then me else foe, me, key, t)
	if key == "fire" or key == "poison" then
		foe.burn = { el = key, n = if key == "poison" then 2 else 1 }
	elseif key == "ice" or key == "electric" or key == "nature" then
		foe.at[key] = F.clash + 1
	elseif key == "water" then
		State.meter(F, foe, -v.v, t)
	elseif key == "wind" then
		State.meter(F, me, v.v, t)
	elseif key == "metal" then
		me.shield = math.min(20, me.shield + v.v)
		State.push(F, t, "status", me.i, { key = "shield", on = true, left = me.shield })
	elseif key == "light" then
		State.heal(F, me, v.v, t)
	elseif key == "dark" then
		State.hurt(F, foe, v.v, t, { el = "dark", own = true }, true)
		State.heal(F, me, v.v, t + 0.1)
	end
end

function Effect.draw(F: F, me: Who, foe: Who, t: number)
	if me.f.gift == "volley" and foe.hp > 0 then
		push(F, foe, me, "volley", t)
		State.hurt(F, foe, N.gift.volley, t, { el = me.el, own = true }, true)
	end
end

-- на сближении: огонь и яд догорают
function Effect.tick(F: F)
	for _, me in F.who do
		local b = me.burn
		if b then
			b.n -= 1
			me.burn = if b.n > 0 then b else nil
			State.hurt(F, me, N.effect[b.el].v, 0.1, { el = b.el, own = true, burn = true }, true)
		end
	end
end

local function on(F: F, me: Who, key: string): boolean
	return (me.at[key] or 0) >= F.clash
end
-- замёрзший бьёт слабее на сближении
function Effect.jab(F: F, me: Who): number
	return if on(F, me, "ice") then N.effect.ice.v else 1
end
-- ток сбивает любой приказ, корни — «Обойди»
function Effect.power(F: F, me: Who, order: Types.Order): number
	return (if on(F, me, "electric") then N.effect.electric.v else 1) * (if order == "dodge" and on(F, me, "nature") then N.effect.nature.v else 1)
end

return Effect
