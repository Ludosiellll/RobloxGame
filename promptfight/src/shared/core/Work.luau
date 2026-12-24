--!strict
-- Заказы и задания дня. Тот же код, что prototypes/prompt-fight/work.js.
local Lexicon = require("./Lexicon")
local Numbers = require("../data/Numbers") :: any
local Rng = require("./Rng")
local Rules = require("./Rules")
local Text = require("./Text")

export type Bug = { id: number, x: number, z: number, sp: number, w: number, gold: boolean, dead: boolean? }
export type Work = { r: () -> number, span: number, t: number, tick: number, bugs: { Bug }, id: number, next: number, hit: number, eaten: number, bonus: number, combo: number, best: number, pay: number, rate: number, order: number, asks: { any }, asked: number, ask: any, askT: number, over: boolean }

local Work = {}
Work.TIME = 24
Work.DT = 1 / 30

function Work.new(seed: number, up: Rules.Levels): Work
	local r = Rng.new(seed)
	local total = up.context + up.size + up.training + up.gpu
	local asks = {}
	while #asks < 2 do
		local a = Numbers.asks[math.floor(r() * #Numbers.asks) + 1]
		if not table.find(asks, a) then
			table.insert(asks, a)
		end
	end
	return {
		r = r, span = 11, t = 0, tick = 0, bugs = {}, id = 0, next = 1, hit = 0, eaten = 0, bonus = 0, combo = 0, best = 0, pay = 34 + total * 7, rate = math.max(0.55, 1.05 - total * 0.04) * (1 + up.training * 0.06),
		order = math.floor(r() * #Numbers.orders) + 1, asks = asks, asked = 0, ask = nil, askT = 0, over = false,
	}
end

-- Баг ползёт от пробела к монитору. Дополз — съел строчку кода.
function Work.step(W: Work): { any }
	local ev, dt = {}, Work.DT
	if W.over then
		return ev
	end
	W.t += dt
	W.tick += 1
	if W.asked < #W.asks and not W.ask and W.t > 6 + W.asked * 8 then
		W.asked += 1
		W.ask = W.asks[W.asked]
		W.askT = 6
		table.insert(ev, { t = "ask", q = W.ask })
	end
	if W.ask then
		W.askT -= dt
		if W.askT <= 0 then
			W.ask = nil
			table.insert(ev, { t = "askoff" })
		end
	end
	if W.t < Work.TIME - 2 then
		W.next -= dt
		if W.next <= 0 then
			W.next = W.rate * (0.7 + W.r() * 0.6)
			local gold = W.r() < 0.1
			W.id += 1
			local x = (W.r() - 0.5) * W.span
			local sp = (if gold then 1.9 else 0.95 + W.t * 0.022) * (0.85 + W.r() * 0.3)
			local b: Bug = { id = W.id, x = x, z = 2.6, sp = sp, w = W.r() * 6, gold = gold }
			table.insert(W.bugs, b)
			table.insert(ev, { t = "bug", b = b })
		end
	end
	local left = {}
	for _, b in W.bugs do
		b.z -= b.sp * dt
		b.x += math.sin(W.t * 3 + b.w) * dt * 0.9
		if b.z < -2.9 then
			b.dead = true
			W.combo = 0
			if not b.gold then
				W.eaten += 1
			end
			table.insert(ev, { t = "eat", b = b })
		else
			table.insert(left, b)
		end
	end
	W.bugs = left
	if W.t >= Work.TIME and #left == 0 then
		W.over = true
		table.insert(ev, { t = "done" })
	end
	return ev
end

function Work.slap(W: Work, x: number, z: number, reach: number?): Bug?
	local best, at, d = nil, 0, reach or 1
	for i, b in W.bugs do
		local k = math.sqrt((b.x - x) ^ 2 + (b.z - z) ^ 2)
		if k < d then
			d, best, at = k, b, i
		end
	end
	if not best then
		W.combo = 0
		return nil
	end
	table.remove(W.bugs, at)
	W.hit += 1
	W.combo += 1
	W.best = math.max(W.best, W.combo)
	if best.gold then
		W.bonus += 12
	end
	return best
end

-- which: 1 или 2
function Work.answer(W: Work, which: number): (number?, string?)
	if not W.ask then
		return nil, nil
	end
	local a = W.ask[1 + which]
	W.bonus += a[2]
	W.ask = nil
	return a[2], a[3]
end

function Work.pay(W: Work): (number, number)
	local all = W.hit + W.eaten
	local share = if all == 0 then 0 else W.hit / all
	return math.max(1, Rules.round(share * 5)), math.max(8, Rules.round(W.pay * (0.35 + share * 0.65) + W.bonus + math.min(10, W.best)))
end

-- ——— задание дня: одно на всех, меняется в полночь по UTC
local function mainOf(p: string): string?
	local m = Lexicon.parse(p).main
	return if m then m.id else nil
end
local ARMS = Text.set("sword axe gun hammer trident bow")
local CHECKS: { (p: string) -> boolean } = {
	function(p)
		return #Text.words(p) <= 2
	end,
	function(p)
		return table.find(Numbers.food, mainOf(p) or "") ~= nil
	end,
	function(p)
		return Rules.elementOf(p) == nil
	end,
	function(p)
		for _, x in Lexicon.parse(p).traits do
			if (x.t.scale or 1) < 1 then
				return true
			end
		end
		return table.find(Numbers.small, mainOf(p) or "") ~= nil
	end,
	function(p)
		return table.find(Numbers.kitchen, mainOf(p) or "") ~= nil
	end,
	function(p)
		return #Text.words(p) == 3
	end,
	function(p)
		local x = Lexicon.parse(p)
		if #x.items > 0 or x.main and x.main.fly then
			return false
		end
		for _, k in if x.main then (x.main :: any).kit else {} do
			if ARMS[k] then
				return false
			end
		end
		for _, y in x.traits do
			if y.t.fly then
				return false
			end
		end
		return true
	end,
}
function Work.day(now: number): number
	return math.floor(now / 86400)
end
function Work.daily(day: number): (number, any)
	local i = day % #Numbers.daily + 1
	return i, Numbers.daily[i]
end
function Work.fits(i: number, prompt: string): boolean
	return #Text.words(prompt) > 0 and CHECKS[i](prompt)
end

return Work
