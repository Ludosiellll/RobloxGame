--!strict
-- Рождение бойца с изученным словом. 3★ — слово и искры своего цвета, 4★ — ещё вспышка и след стихии, 5★ — короткая сцена по роду слова.
-- На всех ступенях над бойцом встают его звёзды, а внизу подпись: сразу видно, какое слово изучено.
local Actor = require("./Actor")
local Acts = require("./Acts")
local Duel = require("./Duel")
local Extras = require("./Extras")
local Fx = require("../Fx")
local Lexicon = require("@game/ReplicatedStorage/Shared/core/Lexicon") :: any
local Puppet = require("../Puppet") :: any
local Story = require("./Story")
local Types = require("@game/ReplicatedStorage/Shared/Types")

type D = Duel.Duel
export type Word = { n: number, kind: string, color: Color3 }
local Learned = {}
local V, M, WHITE = Vector3.new, Enum.Material, Color3.new(1, 1, 1)
local cf, turn, HALF = CFrame.new, CFrame.Angles, math.pi / 2
local function hex(s: string): Color3
	return Color3.fromHex(s)
end
local GOLD = hex("#ffd23c")
Learned.color = { [3] = hex("#59d0ff"), [4] = hex("#c58bff"), [5] = GOLD } :: { [number]: Color3 }

------------------------------------------------------------------- какое слово изучено
-- род слова: зверь, еда, техника, человек, стихия, остальное — предмет
local function kindOf(e: any): string
	local tags = " " .. (e.tags or "") .. " "
	local function has(list: string): boolean
		for w in list:gmatch("%S+") do
			if tags:find(" " .. w .. " ", 1, true) then
				return true
			end
		end
		return false
	end
	if has("food drink fruit veg sweet meat") and not has("kitchen home animal") then
		return "food"
	elseif has("tech computer vehicle internet") or e.plan == "machine" then
		return "tech"
	elseif e.plan == "beast" or e.plan == "bird" or e.plan == "dragon" or e.plan == "serpent" or has("animal") then
		return "beast"
	elseif e.plan == "biped" or e.role or e.slot == "char" or e.slot == "move" then
		return "human"
	elseif e.element and (e.slot or has("flame wind water storm")) and e.slot ~= "item" then
		return "element"
	end
	return "thing"
end
Learned.kind = kindOf

-- звёзды слова: те же ключи, что у сервера (id или первая основа)
function Learned.of(r: Types.Recipe, word: string): Word?
	local stars = r.stars
	if not stars or next(stars) == nil then
		return nil
	end
	local p = Lexicon.parse(word)
	local best: Word? = nil
	local function look(e: any)
		local key = if e then e.id or e.stems and e.stems[1] else nil
		local n = if key then stars[key] or 0 else 0
		if (r :: any).scene == key and key then
			n = 5
		end
		if n >= 3 and (not best or n > best.n) then
			best = { n = math.min(n, 5), kind = kindOf(e), color = Learned.color[math.min(n, 5)] }
		end
	end
	look(p.main)
	look(p.second)
	for _, x in p.traits do
		look(x.t)
	end
	for _, x in p.items do
		look(x)
	end
	return best
end
-- Самое изученное слово промпта: сцена у бойца одна, чтобы две не шли сразу.
function Learned.top(r: Types.Recipe, list: { Story.Word }): (number, Word?)
	local at, best = 0, nil :: Word?
	for i, w in list do
		local x = Learned.of(r, w.text)
		if x and (not best or x.n > (best :: Word).n) then
			at, best = i, x
		end
	end
	return at, best
end

------------------------------------------------------------------------- сцены 5★
type Scene = (x: Acts.Act, at: CFrame, u: number, h: number, d: D, who: number, el: string) -> (t: number, out: number) -> ()
local function out3(k: number): number -- быстро приехать и мягко встать
	return 1 - (1 - math.clamp(k, 0, 1)) ^ 3
end
local SCENE: { [string]: Scene } = {
	beast = function(x, at, u, _, d) -- по полу топают огромные золотые следы: от зрителя к бойцу
		local steps, n = {}, 0
		for i = 1, 4 do
			local toes = {}
			for k = 1, 4 do
				toes[k] = x.bit("cyl", V(1, 1, 1), GOLD, M.Neon)
			end
			steps[i] = toes
		end
		return function(t: number, out: number)
			for i, toes in steps do
				local k = math.clamp((t - i * 0.18) / 0.1, 0, 1)
				if k > 0 and n < i then
					n = i
					Duel.sound(d, "boom", 1.5 + i * 0.1, 0.5)
					Duel.punch(d, V(0, -0.5, 0), 0.35)
				end
				-- дуга вокруг бойца, следы левой и правой лапы
				local a = -0.1 + (i - 1) / 3 * 3.2
				local place = at * cf(math.cos(a) * 2.9 * u, 0.06 * u, math.sin(a) * 2.1 * u) * turn(0, -a, 0) 
				local grow = k * (1.35 - 0.35 * k) * out
				for j, b in toes do
					local w = (if j == 1 then 1.15 else 0.52) * u * grow + 0.02
					Acts.size(b, V(0.1 * u, w, w))
					Acts.move(b, place * cf(if j == 1 then 0 else (j - 3) * 0.72 * u, 0, if j == 1 then 0 elseif j == 3 then -1.12 * u else -0.86 * u) * turn(0, 0, HALF))
				end
			end
		end
	end,
	thing = function(x, at, u) -- подарочный ящик раскрывается, из него выходит вещь
		local walls = {}
		for i = 1, 4 do
			walls[i] = { x.bit("box", V(3.2, 2.9, 0.16) * u, hex("#c98a4a"), M.Wood), x.bit("box", V(0.5, 2.92, 0.2) * u, GOLD) }
		end
		local lid = x.bit("box", V(3.4, 0.24, 3.4) * u, GOLD)
		return function(t: number, out: number)
			local open = out3((t - 0.28) / 0.35)
			for i, w in walls do
				local side = at * turn(0, i * HALF, 0) * cf(0, 0, 1.6 * u) * turn(open * 1.5, 0, 0)
				Acts.size(w[1], V(3.2, 2.9 * out + 0.02, 0.16) * u)
				Acts.size(w[2], V(0.5, 2.92 * out + 0.02, 0.2) * u)
				Acts.move(w[1], side * cf(0, 1.45 * u * out, 0))
				Acts.move(w[2], side * cf(0, 1.45 * u * out, 0.02 * u))
			end
			Acts.move(lid, at * cf(0, (3 + out3((t - 0.24) / 0.5) * 5) * u, -open * 2 * u) * turn(-open * 2.6, 0, open))
		end
	end,
	human = function(x, at, u, _, d) -- красная дорожка к зрителю и вспышки камер
		local rug, posts = x.bit("box", V(1, 1, 1), hex("#c4202e"), M.Fabric), {}
		for i = 1, 4 do
			posts[i] = { x.bit("cyl", V(1.5, 0.2, 0.2) * u, GOLD, M.Metal), x.bit("ball", V(0.42, 0.42, 0.42) * u, GOLD, M.Metal) }
		end
		local drapes = { x.bit("box", V(1, 1, 1), hex("#8f1622"), M.Fabric), x.bit("box", V(1, 1, 1), hex("#8f1622"), M.Fabric) }
		local n = 0
		return function(t: number, out: number)
			local long = 4.6 * u * out3(t / 0.35) * out + 0.02
			Acts.size(rug, V(2.1 * u, 0.08 * u, long))
			Acts.move(rug, at * cf(0, 0.06 * u, long / 2 - 1.3 * u))
			for i, p in posts do
				local up = out3((t - 0.1 - i * 0.05) / 0.2) * out
				local spot = at * cf((i % 2 * 2 - 1) * 1.35 * u, (0.75 * up - 1.6 * (1 - up)) * u, (if i > 2 then 2.1 else 0.3) * u)
				Acts.move(p[1], spot * turn(0, 0, HALF))
				Acts.move(p[2], spot * cf(0, 0.85 * u, 0))
			end
			local gap = out3((t - 0.15) / 0.4)
			for i, b in drapes do
				Acts.size(b, V((2.4 - gap * 1.3) * u, 5 * u * out + 0.02, 0.3 * u))
				Acts.move(b, at * cf((i * 2 - 3) * (1.2 + gap * 1.5) * u, 2.5 * u * out, -1.5 * u))
			end
			if t > 0.35 + n * 0.16 and n < 7 then
				n += 1
				Fx.star((at * cf((n * 7 % 5 - 2) * 1.2 * u, (0.8 + n * 3 % 4 * 0.6) * u, 2 * u)).Position, WHITE, 0.9 * u, 7)
				Duel.sound(d, "tick", 1.6, 0.6)
			end
		end
	end,
	food = function(x, at, u, h, d) -- официант снимает блестящую крышку, под ней боец на блюде
		local plate, rim = x.bit("cyl", V(0.16, 5, 5) * u, WHITE), x.bit("cyl", V(0.12, 4, 4) * u, GOLD)
		local dome, knob, band = x.bit("ball", V(1, 1, 1), hex("#cfd8df"), M.Metal), x.bit("ball", V(0.6, 0.6, 0.6) * u, GOLD, M.Metal), x.bit("cyl", V(0.3, 1, 1), GOLD, M.Metal)
		local steam = 0
		return function(t: number, out: number)
			Acts.size(plate, V(0.16, 5 * out + 0.02, 5 * out + 0.02) * u)
			Acts.move(plate, at * cf(0, 0.1 * u, 0) * turn(0, 0, HALF))
			Acts.size(rim, V(0.12, 4 * out + 0.02, 4 * out + 0.02) * u)
			Acts.move(rim, at * cf(0, 0.14 * u, 0) * turn(0, 0, HALF))
			local lift = out3((t - 0.32) / 0.45)
			local w = math.max(3.6, h * 1.5) * u * out + 0.02
			local mid = at * cf(lift * 2.4 * u, (0.6 + lift * (h + 2.4)) * u, -lift * 1.5 * u) * turn(0, 0, -lift * 0.7)
			Acts.size(dome, V(w, w, w))
			Acts.move(dome, mid)
			Acts.move(knob, mid * cf(0, w * 0.55, 0))
			Acts.size(band, V(0.3 * u, w * 1.04, w * 1.04))
			Acts.move(band, mid * turn(0, 0, HALF))
			if t > 0.35 and t - steam > 0.12 then
				steam = t
				Fx.puff((at * cf(math.sin(t * 20) * u, 1.2 * u, 0)).Position, 4, WHITE, u, 0.9, 0.8)
				if t < 0.5 then
					Duel.sound(d, "chime", 0.9, 0.8)
				end
			end
		end
	end,
	tech = function(x, at, u, h) -- сканер печатает бойца снизу вверх
		local rings, rails, dots = {}, {}, {}
		for i = 1, 3 do
			rings[i] = x.bit("ring", V(1, 1, 1), if i == 2 then WHITE else hex("#3fe0ff"), M.Neon)
		end
		for i = 1, 4 do
			rails[i] = x.bit("box", V(0.22, 1, 0.22) * u, hex("#2b3440"), M.Metal)
		end
		for i = 1, 12 do
			dots[i] = x.bit("box", V(0.26, 0.26, 0.26) * u, hex(if i % 2 == 0 then "#3fe0ff" else "#ffd23c"), M.Neon)
		end
		return function(t: number, out: number)
			local tall = (h + 1) * u
			for i, b in rings do
				local y = (0.5 - 0.5 * math.cos((t * 1.5 + i * 0.22) * math.pi)) * tall
				local w = 3.6 * u * out + 0.02
				Acts.size(b, V(w, w, 0.3 * u))
				Acts.move(b, at * cf(0, y, 0) * turn(HALF, 0, t * 3))
			end
			for i, b in rails do
				local up = out3((t - i * 0.05) / 0.2) * out
				Acts.size(b, V(0.22 * u, tall * up + 0.02, 0.22 * u))
				Acts.move(b, at * turn(0, i * HALF + 0.78, 0) * cf(0, tall * up / 2, 2 * u))
			end
			for i, b in dots do -- кубики слетаются в бойца
				local q = (t * 1.4 + i / 12) % 1
				local a = i * 2.4
				local r = 2.8 * (1 - q) * u
				Acts.move(b, at * cf(math.cos(a) * r, (0.4 + i / 12 * h) * u, math.sin(a) * r) * turn(t * 5, i, 0))
				local w = 0.3 * u * out * math.min(1, (1 - q) * 3) + 0.02
				Acts.size(b, V(w, w, w))
			end
		end
	end,
	element = function(x, at, u, h, d, _, el) -- столб своей стихии закручивается вокруг бойца
		local color = Fx.color(el)
		local list = {}
		for i = 1, 20 do
			list[i] = x.bit(if i % 2 == 0 then "wedge" else "ball", V(1, 1, 1), if i % 3 == 0 then GOLD elseif i % 3 == 1 then color else color:Lerp(WHITE, 0.6), M.Neon)
		end
		local n = 0
		return function(t: number, out: number)
			for i, b in list do
				local q = (i / 20 + t * 0.9) % 1
				local a = i * 2.1 + t * 7
				local r = (1.3 + q * 1.3) * u
				local w = (0.95 - q * 0.5) * u * out * math.min(1, t * 5) + 0.02
				Acts.size(b, V(w * 0.5, w * 1.3, w * 0.8))
				Acts.move(b, at * cf(math.cos(a) * r, q * (h + 2.4) * u, math.sin(a) * r) * turn(0, -a, 0.5))
			end
			if t > n * 0.35 and n < 4 then
				n += 1
				Fx.element(el, (at * cf(0, h * 0.3 * n * u, 0)).Position, V(0, 1, 0), 1.2, u)
				Duel.sound(d, el, 0.9 + n * 0.08, 0.8)
			end
		end
	end,
}
Learned.scenes = SCENE
Learned.LONG = 1.8

----------------------------------------------------------------------- слово долетело
-- звёзды по одной встают дугой над бойцом
local function stars(d: D, who: number, w: Word, dur: number)
	Acts.add(d, dur, function(x)
		local list, rang = {}, 0
		for i = 1, w.n do
			list[i] = x.thing("star", 0.85)
			for _, b in list[i].bits do
				Acts.paint(b.b, w.color, M.Neon)
			end
		end
		return function(t: number)
			for i, s in list do
				local k = math.clamp((t - i * 0.09) / 0.14, 0, 1)
				if k > 0 and rang < i then
					rang = i
					Duel.sound(d, "chime", 0.9 + i * 0.12, 0.5)
				end
				local a = (i - (w.n + 1) / 2)
				local place = Extras.at(d, who, 0, d.A[who].h + 0.95 - a * a * 0.12, 0.3)
				Acts.put(s, place * cf(a * 0.95 * d.u, 0, 0) * turn(0, 0, math.sin(t * 3 + i) * 0.15), k * (1.6 - 0.6 * k) * math.clamp((dur - t) / 0.15, 0, 1))
			end
		end
	end)
end

-- пока слово летит: 4★ и 5★ тянут за собой след стихии
function Learned.trail(d: D, w: Word, p: Vector3, el: string)
	Fx.throw(Fx.chip("box", M.Neon, V(0.16, 0.16, 0.16), { grav = 3, up = 0.5, speed = 1, life = 0.4 }), p, V(0, 1, 0), 2, w.color, d.u)
	if w.n >= 4 then
		Fx.element(el, p, V(0, 1, 0), 0.2, d.u)
	end
end

-- word — как слово написал игрок; el — стихия бойца
function Learned.land(d: D, who: number, w: Word, word: string, el: string)
	if not d.near then
		return
	end
	local mid = Duel.body(d, who, 0.5)
	Fx.throw(Fx.chip("box", M.Neon, V(0.2, 0.2, 0.2), { grav = 9, up = 7, speed = 5, life = 0.8 }), mid, V(0, 1, 0), 6 + w.n * 3, w.color, d.u)
	Fx.star(mid, w.color, (1 + w.n * 0.45) * d.u, 11)
	stars(d, who, w, 1.9)
	d.fx["high" .. who] = d.t + 1.9 -- камера держит в кадре и звёзды
	Duel.caption(d, `{word} {string.rep("★", w.n)}`, w.color)
	if w.n >= 4 then
		Fx.light(mid, w.color, 6, 18 * d.u, 0.5)
		Fx.ring(Duel.point(d, d.A[who].x, 0.12, d.A[who].z), w.color, 3.4 * d.u, 0.5)
		Fx.element(el, mid, V(0, 1, 0), 1.6, d.u)
		Puppet.flash(d.A[who].P, w.color)
		Duel.punch(d, V(0, -0.4, 0), 0.5)
	end
	if w.n >= 5 then
		Duel.sound(d, "cheer", 1.2, 0.6)
		if w.kind == "beast" then
			Duel.sound(d, "roar", 1, 0.8)
		end
		Actor.play(d.A[who], "taunt", { fade = 0.1 })
		local a = d.A[who]
		local at = Extras.at(d, who, 0, -a.y - a.lift, 0)
		Acts.add(d, Learned.LONG, function(x)
			local move = SCENE[w.kind](x, at, d.u, a.h, d, who, el)
			return function(t: number)
				move(t, math.clamp((Learned.LONG - t) / 0.2, 0, 1))
			end
		end)
	end
end

return Learned
