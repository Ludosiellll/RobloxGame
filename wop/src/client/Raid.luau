--!strict
-- Бой Двора: огромный босс посреди площадки, вокруг до восьми бойцов. Всё берёт из State.yard.boss: кто пришёл, чей удар когда и на сколько.
local Actor = require("./Fight/Actor")
local Bosses = require("@game/ReplicatedStorage/Shared/data/Bosses")
local Brawl = require("./Brawl")
local Camera = require("./Camera")
local Crowd = require("./Crowd")
local Fx = require("./Fx")
local Places = require("@game/ReplicatedStorage/Shared/Places")
local Pool = require("./Fight/Pool")
local Prompt = require("./Prompt")
local Puppet = require("./Puppet") :: any
local Recipe = require("@game/ReplicatedStorage/Shared/Recipe")
local Sound = require("./Sound")
local State = require("./State")
local Strikes = require("./Fight/Strikes")
local Stuff = require("./Fight/Stuff")
local Ui = require("./Ui")
local Words = require("./Fight/Words")

type Man = { user: number, a: Actor.Actor, home: { number }, r: any, struck: boolean, down: boolean }
local Raid = {}
local tr, V = State.tr, Vector3.new
local ring = { cf = Places.ring(0), u = Places.unit(0) * 0.9, folder = Instance.new("Folder") }
local boss: Actor.Actor? = nil
local bossKey, round, state = "", 0, ""
local men: { Man } = {}
local cues: { { t: number, fn: () -> () } } = {}
local hp, flip = 0, 0
local set: ((number) -> ())? = nil
local numbers: TextLabel? = nil
local sent = 0

local function cue(after: number, fn: () -> ())
	table.insert(cues, { t = State.now() + after, fn = fn })
end
local function crew(): boolean
	return State.me ~= nil and State.me.busy == "boss"
end
local function chest(a: Actor.Actor, k: number): Vector3
	return Actor.point(a, ring, k)
end

local function clear()
	for _, m in men do
		Actor.destroy(m.a)
	end
	table.clear(men)
end
local function gone()
	clear()
	if boss then
		Actor.destroy(boss)
		boss = nil
	end
	table.clear(cues)
	bossKey, round, state = "", 0, ""
end

local function spawnBoss(key: string)
	local b: any = nil
	for _, x in Bosses.list do
		b = if x.key == key then x else b
	end
	if not b then
		return
	end
	local f = table.clone(Recipe.build(Recipe.new(b.prompt[1], { ai = b.ai })) :: any)
	f.scale = 2.3 * (f.scale or 1) ^ 0.4
	local a = Actor.new(1, f, ring)
	a.x, a.z, a.hidden = 0, -1, false
	boss, bossKey = a, key
	Actor.play(a, "born")
	Puppet.mood(a.P, "angry")
	Fx.puff(chest(a, 0.3), 14, Color3.fromHex("#efe6d6"), ring.u, 2.4, 3)
	Fx.say(a, chest(a, 1.05), tr(b.intro), 5)
	State.play("roar", 0.5)
	Crowd.cheer(1.2)
end

local function spawnMan(i: number, r: any)
	-- места дугой перед боссом: свой в середине
	local slot = (i - 1) % 8
	local a = (if slot % 2 == 0 then 1 else -1) * (math.ceil(slot / 2) * 0.36)
	local home = { math.sin(a) * 5.6, math.cos(a) * 4.4 - 0.6 }
	local act = Actor.new(if home[1] < 0 then 1 else 2, Recipe.build(r), ring)
	act.x, act.z, act.hidden = home[1], home[2], false
	Actor.play(act, "born", { fade = 0 })
	table.insert(men, { user = r.user, a = act, home = home, r = r, struck = false, down = false })
	Fx.puff(chest(act, 0.5), 8, Color3.fromHex("#fbf3e4"), ring.u, 1.1)
	Fx.float(chest(act, 1.1), r.prompt, "title", State.color(r.ai))
	State.play("pop", 0.9 + i * 0.04)
end

-- удар бойца: добежал, прыгнул, врезал, вернулся
local function blow(m: Man, h: any)
	local b = boss
	if not b or m.a.gone then
		return
	end
	local a = m.a
	local move = (a.own.moves :: any).hit
	local el = if move.el ~= "normal" then move.el else a.own.element or "normal"
	local far = move.kind == "shot" or move.kind == "throw" or move.kind == "beam" or move.kind == "cast" or move.kind == "swarm"
	local power = if h.weak then 2 else 1.2
	local function land()
		if b.gone then
			return
		end
		local dir = ring.cf:VectorToWorldSpace(V(-m.home[1], 0.2, -m.home[2])).Unit
		local p = chest(b, 0.5) - dir * b.r * ring.u
		Fx.hit(b.f, p, dir, power, el, ring.u * 1.3)
		Fx.float(p + V(0, 2, 0), `−{h.d}`, "big", if m.user == State.user then Color3.fromHex("#ffd23c") else nil)
		if h.weak then
			Fx.float(p, tr("В слабость ×2"), "note", Color3.fromHex("#8fe06a"))
		elseif h.again then
			Fx.float(p, tr("Такой уже был"), "note")
		end
		State.play(Stuff.of(b.f).sound, 0.8)
		State.play("heavy", nil, 0.7)
		Puppet.flash(b.P)
		Puppet.shake(b.P, power * 0.7)
		Puppet.squash(b.P, 0.25 * power)
		Actor.play(b, if h.weak then "hurt_big" else "hurt", { fade = 0.05 })
		hp = math.max(0, hp - h.d)
		Crowd.cheer(if h.weak then 1.1 else 0.6)
	end
	if far then
		Actor.play(a, Actor.clip(move.kind))
		cue(0.15, function()
			local from = chest(a, 0.7)
			local to = function()
				return chest(b, 0.55)
			end
			if move.kind == "beam" then
				Strikes.beam(el, function()
					return chest(a, 0.7)
				end, to, 0.35, ring.u)
			elseif move.kind == "swarm" then
				Strikes.swarm(el, from, to, 0.35, ring.u)
			else
				Strikes.shot(move.kind, el, from, to, 0.35, ring.u)
			end
		end)
		cue(0.5, land)
	else
		Actor.go(a, m.home[1] * 0.42, m.home[2] * 0.45, 0.42, 2.6, 1)
		cue(0.24, function()
			Actor.play(a, Actor.clip(move.kind))
		end)
		cue(0.42, land)
		cue(0.52, function()
			Actor.go(a, m.home[1], m.home[2], 0.5, 1.6)
		end)
	end
end

local function fight(v: any)
	local passed = 10 - (v.till - State.now())
	for _, h in v.hits or {} do
		if h.t >= passed - 0.3 then
			cue(math.max(0, h.t - passed), function()
				for _, m in men do
					if m.user == h.user and not m.struck then
						m.struck = true
						blow(m, h)
						return
					end
				end
			end)
		end
	end
	-- ответ босса: лапой по полу, слабейший падает
	cue(math.max(0.2, 7.4 - passed), function()
		local b = boss
		if not b or v.hp <= 0 then
			return
		end
		Actor.play(b, "slam", { fade = 0.1, speed = 0.8 })
		State.play("roar", 0.6)
		cue(0.55, function()
			Fx.ring(ring.cf.Position + V(0, 0.2, 0), Color3.fromHex("#efe6d6"), 22, 0.6)
			State.play("boom", 0.8)
			Crowd.cheer(0.9)
			for _, m in men do
				local a = m.a
				local lying = table.find(v.down or {}, m.user) ~= nil
				m.down = lying
				Actor.go(a, m.home[1] * (if lying then 1.25 else 1.05), m.home[2] * 1.05, 0.4, if lying then 1.6 else 0.6, if lying then 1 else 0)
				Actor.play(a, if lying then "knockdown" else "hurt", { hold = lying })
				if lying then
					a.down = true
					Puppet.mood(a.P, "dizzy")
				end
			end
		end)
	end)
end

local function over(v: any)
	local b = boss
	if not b then
		return
	end
	if v.state == "won" then
		Sound.sting("win")
		State.play("crash", 0.7)
		State.play("cheer")
		local words = tr(v.name or bossKey):split(" ")
		b.gone = true
		Fx.shatter(Puppet.shatter(b.P), words, chest(b, 0.5), V(0, 1, 0), ring.u * 1.4, ring.cf.Position.Y, Color3.fromHex("#ff6b57"))
		Fx.star(chest(b, 0.5), Color3.new(1, 1, 1), 12, 15)
		Fx.ring(ring.cf.Position + V(0, 0.2, 0), Color3.fromHex("#ffd23c"), 26, 0.8)
		Fx.say(b, nil)
	else
		Sound.sting("lose")
		Actor.play(b, "win1")
	end
	for i, m in men do
		if not m.down then
			Actor.play(m.a, if v.state == "won" then "win" .. (i % 3 + 1) else "lose", { hold = v.state ~= "won" })
		end
	end
	Crowd.cheer(2)
end

----------------------------------------------------------------------------- экран
local built = ""
local function screen(v: any?)
	local on = v ~= nil and crew()
	local key = if on then `{v.key} {v.round} {v.state} {math.floor((Ui.size()))}` else ""
	if key == built then
		return
	end
	built = key
	local root = Ui.layer("Raid", 6)
	Ui.clear(root)
	set, numbers = nil, nil
	if State.screen == "base" then
		Ui.show("Base", not on)
	end
	if not on then
		if Prompt.shown and sent == -1 then
			Prompt.close()
		end
		return
	end
	local W = Ui.size()
	local left = Ui.top()
	local w = math.min(W - left - 80, 560)
	local x = math.max(left, (W - w) / 2)
	local f = Ui.plate(root, x, 6, w, 82)
	Words.top = 88
	Ui.text(f, 14, 4, w - 110, 28, tr(v.name or v.key), 24, Ui.C.text, "black")
	numbers = Ui.text(f, w - 94, 4, 80, 28, "", 20, Ui.C.text, "bold", Ui.RIGHT)
	set = (Ui.bar(f, 14, 35, w - 28, 16, Ui.C.bad))
	local weak = tr(v.weak)
	Ui.text(f, 14, 54, w - 28, 24, weak, Ui.fit(weak, w - 30, 18, "bold", 14), Color3.fromHex("#8fe06a"), "bold")
	Ui.button(root, W - 70, 7, 62, 60, "", "plain", function()
		State.go("leave")
	end, { icon = "leave", name = "leave", size = 20 })
	local lying = table.find(v.down or {}, State.user) ~= nil
	if v.state == "write" and not lying and sent ~= v.round then
		sent = -1
		local n = v.round
		Prompt.open({ kind = "word", title = tr("Кто победит босса?"), words = 8, limit = 90, till = v.till, button = tr("В бой"), send = function(text: string)
			sent = n
			State.go("word", text)
		end } :: any)
	elseif v.state ~= "write" and sent == -1 then
		sent = 0
		Prompt.close()
	end
end

------------------------------------------------------------------------------- шаг
function Raid.step(dt: number)
	Brawl.step(dt)
	local yard = State.yard :: any
	local v = yard and yard.boss
	if not v or v.state == "gather" then
		if boss then
			gone()
		end
		screen(nil)
		return
	end
	if bossKey ~= v.key then
		gone()
		spawnBoss(v.key)
		hp = v.hp
	end
	if v.round ~= round then
		round = v.round
		clear()
	end
	if #v.fighters > #men then
		for i = #men + 1, math.min(8, #v.fighters) do
			spawnMan(i, v.fighters[i])
		end
	end
	if v.state ~= state then
		state = v.state
		if state == "fight" then
			fight(v)
		elseif state == "won" or state == "lost" then
			over(v)
		else
			hp = v.hp
		end
	end
	if state == "write" then
		hp = v.hp
	end
	screen(v)
	if set and numbers then
		set(hp / math.max(1, v.max))
		numbers.Text = Ui.clock(v.till - State.now())
	end
	for i = #cues, 1, -1 do
		local c = cues[i]
		if c and c.t <= State.now() then
			table.remove(cues, i)
			c.fn()
		end
	end
	-- босс каждый кадр, бойцы через один: на телефоне их восемь
	local b = boss
	flip = (flip + 1) % 2
	if b then
		local first = men[1]
		if not b.gone then
			Actor.step(b, if first then first.a else b, { 0, -1 }, 1, ring, dt)
			Fx.sayAt(b, chest(b, 1.05))
		end
		for i, m in men do
			if i % 2 == flip or not Pool.small then
				Actor.step(m.a, b, m.home, 1, ring, if Pool.small then dt * 2 else dt)
			end
		end
	end
end

function Raid.start()
	Brawl.start()
	ring.folder.Name = "Raid"
	ring.folder.Parent = workspace
	Camera.raid = function(): ({ Vector3 }?, number, number, number)
		local b = boss
		if not b or not crew() or State.screen ~= "base" then
			return nil, 0, 0, 0
		end
		local pts = {}
		for _, x in { -6.4, 6.4 } do
			table.insert(pts, (ring.cf * (V(x, 0, 3.6) * ring.u)))
		end
		table.insert(pts, (ring.cf * (V(0, b.h * 1.32, -1) * ring.u)))
		return pts, math.sin(State.now() * 0.2) * 0.22, 0.17, 46
	end
end

return Raid
