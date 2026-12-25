--!strict
-- Оживление: у каждого за спиной экран его ИИ с промптом. Слова по одному слетают с экрана и становятся телом, вещью, материалом.
local Actor = require("./Actor")
local Acts = require("./Acts")
local Burst = require("./Burst")
local Duel = require("./Duel")
local Entry = require("./Entry")
local Factions = require("@game/ReplicatedStorage/Shared/data/Factions") :: any
local Forge = require("./Forge")
local Fight = require("@game/ReplicatedStorage/Shared/core/Fight")
local Fx = require("../Fx")
local Learned = require("./Learned")
local Look = require("./Look")
local Kits = require("@game/ReplicatedStorage/Shared/data/Kits") :: { [string]: any }
local Puppet = require("../Puppet") :: any
local State = require("../State")
local Story = require("./Story")
local Stuff = require("./Stuff")
local Things = require("./Things")
local Ui = require("../Ui")
local Words = require("./Words")

type D = Duel.Duel
type Item = { word: Story.Word, at: number, tag: Words.Tag?, from: Vector3, done: boolean, gold: Learned.Word?, fly: number }
type Half = { items: { Item }, thing: Things.Thing, board: Part, label: TextLabel, on: CFrame, up: number, born: boolean, full: any, prompt: string, way: string?, bornAt: number, act: any }
local Birth = {}
local V = Vector3.new
local tr = State.tr
local FLY = 0.34

-- табличка с незнакомым словом на груди
local function chest(d: D, i: number, word: string)
	local a = d.A[i]
	local p = Instance.new("Part")
	p.Name = "Word"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Color, p.Material = Color3.fromHex("#f7f4ee"), Enum.Material.SmoothPlastic
	local w = math.clamp((utf8.len(word) or 5) * 0.2 + 0.2, 0.7, 1.6) * math.max(0.8, a.r) * d.u
	p.Size = V(w, 0.42 * math.max(0.8, a.r) * d.u, 0.05)
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.PixelsPerStud, gui.LightInfluence = Enum.NormalId.Back, 90, 0.4
	Ui.text(gui, 0, 0, 0, 0, word, 40, Ui.C.ink, "mono", { Size = UDim2.fromScale(1, 1), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Center })
	gui.Parent = p
	p.Parent = d.folder
	d.fx["chest" .. i] = p
end

function Birth.start(d: D, after: number)
	local halves: { Half } = {}
	for i, r in { d.m.a, d.m.b } do
		local a = d.A[i]
		local s = a.side
		local ai = Factions[r.ai]
		local color = Color3.fromHex(if ai then ai.color else "#f2c14e")
		local thing = Things.make("screen", d.u * 0.86, color)
		local on = d.cf * CFrame.new(V(s * 5.9, 2.7, -d.cam * 2.6) * d.u) * CFrame.Angles(0, if d.cam > 0 then -s * 0.5 else math.pi + s * 0.5, 0)
		local board = Instance.new("Part")
		board.Name = "Screen"
		board.Anchored, board.CanCollide, board.CanQuery, board.CanTouch, board.Transparency, board.CastShadow = true, false, false, false, 1, false
		board.Size = V(5.1 * 0.86, 2.6 * 0.86, 0.05) * d.u
		local gui = Instance.new("SurfaceGui")
		gui.Face, gui.PixelsPerStud, gui.LightInfluence = Enum.NormalId.Back, 40, 0
		local label = Ui.text(gui, 0, 0, 0, 0, "", 40, color, "mono", { Position = UDim2.fromScale(0.05, 0.08), Size = UDim2.fromScale(0.9, 0.84), TextScaled = true, TextWrapped = true, RichText = true })
		gui.Parent = board
		board.Parent = d.folder
		local half: Half = { items = {}, thing = thing, board = board, label = label, on = on, up = 0, born = false, full = a.own, prompt = r.prompt, way = (r :: any).birth, bornAt = 2.35, act = nil }
		local list = Story.of(r)
		local gap = math.min(0.3, 1.75 / #list)
		local top, gold = Learned.top(r, list)
		for k, w in list do
			if w.what == "body" and w.f then -- в этот миг появится боец: к нему готовится купленное рождение
				half.bornAt = 0.45 + (k - 1) * gap + (if k == top then 0.5 else FLY)
				break
			end
		end
		for k, w in list do
			-- изученное слово летит крупнее и дольше остальных
			table.insert(half.items, { word = w, at = 0.45 + (k - 1) * gap, tag = nil, from = Vector3.zero, done = false, gold = if k == top then gold else nil, fly = if k == top then 0.5 else FLY })
		end
		halves[i] = half
		a.x, a.z, a.hidden, a.still = s * 2.3, 0, true, true
	end
	d.birth = { t = -after, halves = halves, signs = false }
	d.busy = d.t + after + 3
	Duel.look(d, "birth", 0, after + 2.6)
end

-- слово долетело: боец меняется
local function arrive(d: D, i: number, h: Half, w: Story.Word, p: Vector3)
	if Forge.of(d, i) then -- модель ещё лепят: слово остаётся на силуэте
		Duel.sound(d, "pop", 1.2, 0.5)
		return
	end
	local a = d.A[i]
	local color = Fx.color(a.f.element)
	if not w.f then
		Fx.puff(p, 3, Color3.fromHex("#f7f4ee"), d.u, 0.5, 0.5)
		Duel.sound(d, "hit_paper", 1.3, 0.35)
		return
	end
	local fx = w.what
	a.own = Look.of(if i == 1 then d.m.a else d.m.b, w.f)
	Actor.dress(a, d, "", nil)
	local mid = Duel.body(d, i, 0.5)
	if fx == "body" then
		if not h.born then
			h.born, a.hidden = true, false
			Actor.play(a, "born", { fade = 0 })
		end
		Fx.puff(mid, 12, Color3.fromHex("#fbf3e4"), d.u, 1.3, 1.5)
		Fx.star(mid, color, 2.6 * d.u, 11)
		Fx.ring(Duel.point(d, a.x, 0.1, a.z), color, 2.2 * d.u)
		Duel.sound(d, "pop", 0.8, 1)
		Duel.punch(d, V(0, -0.4, 0), 0.4)
	elseif fx == "kit" then
		Fx.star(p, Color3.new(1, 1, 1), 1.1 * d.u, 7)
		Duel.sound(d, "block", 1.3, 0.6)
	elseif fx == "mat" then
		local stuff = Stuff.of(a.f)
		Burst.throw(stuff.main, mid, V(0, 1, 0), 14, Color3.fromHex(a.f.colors[1]), d.u, 0.9, d.floor)
		Duel.sound(d, stuff.sound, 1, 0.8)
	elseif fx == "el" then
		Fx.element(a.f.element or "normal", mid, V(0, 1, 0), 1.3, d.u)
		Duel.sound(d, a.f.element or "normal", nil, 0.7)
	elseif fx == "size" then
		Duel.sound(d, "boot", if a.f.scale > 1 then 0.7 else 1.5, 0.7)
		Fx.puff(Duel.point(d, a.x, 0.2, a.z), 6, Color3.fromHex("#efe6d6"), d.u)
	else
		Fx.puff(mid, 6, Color3.fromHex(a.f.colors[1]), d.u, 0.8)
		Duel.sound(d, "pop", 1.2, 0.6)
	end
	Puppet.squash(a.P, if fx == "body" or fx == "size" then 1 else 0.5)
	Puppet.flash(a.P)
end

local function rich(prompt: string, gone: number): string
	local out, k = {}, 0
	for w in prompt:gmatch("%S+") do
		k += 1
		w = w:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
		table.insert(out, if k <= gone then `<font transparency="0.75">{w}</font>` else w)
	end
	return table.concat(out, " ")
end

function Birth.step(d: D, dt: number)
	local b = d.birth
	if not b then
		return
	end
	b.t += dt
	local t = b.t
	for i, h: Half in b.halves do
		local a = d.A[i]
		-- экран выезжает снизу и уходит обратно
		local up = if t < 2.75 then math.clamp((t + 0.25) / 0.35, 0, 1) else math.clamp((3.15 - t) / 0.4, 0, 1)
		up = 1 - (1 - up) ^ 3
		if up ~= h.up then
			h.up = up
			local at = h.on * CFrame.new(0, (up - 1) * 5.4 * d.u, 0)
			Things.put(h.thing, at)
			h.board.CFrame = at * CFrame.new(0, 0, 0.15 * d.u)
		end
		local forge = Forge.of(d, i)
		if forge and h.way then -- купленное рождение ждёт настоящего выхода
			forge.entry, h.way = h.way, nil
		end
		if h.way and t >= h.bornAt - (Entry.lead[h.way] or 0) then
			if d.near then
				h.act = Entry.start(d, i, h.way, if h.full.scale then h.full.scale else 1)
			end
			h.way = nil
		end
		local gone = 0
		for k, x in h.items do
			if t < x.at then
				break
			end
			gone = x.word.n
			local q = (t - x.at) / x.fly
			if q < 1 then
				if not x.tag then
					x.from = (h.board.CFrame * CFrame.new(((k - 0.5) / #h.items - 0.5) * 3.4 * d.u, 0.3 * d.u, 0.3 * d.u)).Position
					local g = x.gold
					x.tag = Words.take(if g then `{x.word.text} {string.rep("★", g.n)}` else x.word.text, x.from, (if g then 1.05 else 0.85) * d.u, if g then g.color else State.color((if i == 1 then d.m.a else d.m.b).ai))
					if g and x.tag then
						x.tag.gui.AlwaysOnTop = true -- поверх щита с промптом
					end
					Duel.sound(d, "word", 0.94 + k * 0.05, 0.6)
				end
				if x.tag then
					local w = x.word
					local to = if w.kit and not a.hidden then Actor.at(a, Kits[w.kit] and Kits[w.kit].on or "chest").Position else Duel.body(d, i, 0.55)
					to = if forge then Forge.slot(d, i, k) else V(to.X, Duel.body(d, i, 1).Y + 1.1 * d.u, to.Z) -- слово гаснет над головой, а не поперёк бойца
					local e = q * q * (3 - 2 * q)
					Words.put(x.tag, x.from:Lerp(to, e) + V(0, math.sin(q * math.pi) * 1.4 * d.u, 0))
					if x.gold and d.near then
						Learned.trail(d, x.gold, x.tag.p, h.full.element)
					end
				end
			elseif not x.done then
				x.done = true
				local p = if x.tag then x.tag.p else Duel.body(d, i, 0.5)
				if x.tag then
					Words.free(x.tag)
					x.tag = nil
				end
				arrive(d, i, h, x.word, p)
				if forge then
					Forge.word(d, i, k, x.word.text, p)
				elseif x.gold then
					Learned.land(d, i, x.gold, x.word.text, h.full.element)
				end
				if x.word.what == "unknown" or h.full.guess and x.word.text:lower():find(h.full.unknown or "\0", 1, true) then
					chest(d, i, x.word.text)
				end
			end
		end
		local text = rich(h.prompt, gone)
		if h.label.Text ~= text then
			h.label.Text = text
		end
		if t > 2.35 and not forge and not a.held and a.own ~= h.full then
			a.own = h.full
			Actor.dress(a, d, "", nil)
			a.hidden = false
		end
	end
	-- две подписи: что против чего
	if t > 2.25 and not b.signs then
		b.signs = true
		for _, w in Fight.signs(d.F) do
			Duel.caption(d, tr(w.text), Fx.color(d.F.who[w.who].el)) -- покажет по одной
		end
		Duel.sound(d, "chime", 1, 0.5)
		for i in d.A do
			if not Forge.of(d, i) then
				Actor.play(d.A[i], "taunt", { fade = 0.12 })
			end
		end
	end
	if t > 3.2 then
		Birth.close(d)
	end
end

-- Закончить сразу: опоздавший видит уже готовых бойцов.
function Birth.stop(d: D)
	Birth.close(d)
	Forge.stop(d)
end
-- обычное рождение кончилось; кого ещё лепят, того ведёт Forge
function Birth.close(d: D)
	local b = d.birth
	if not b then
		for i, a in d.A do
			if not Forge.of(d, i) then
				a.hidden, a.still = false, false
			end
		end
		return
	end
	d.birth = nil
	for i, h: Half in b.halves do
		local a = d.A[i]
		local forge = Forge.of(d, i)
		if not forge then
			a.hidden, a.still = false, false
		end
		Acts.stop(h.act)
		if a.own ~= h.full and not forge then
			a.own = h.full
			Actor.dress(a, d, "", nil)
		end
		for _, x in h.items do
			if x.tag then
				Words.free(x.tag)
			end
		end
		Things.free(h.thing)
		h.board:Destroy()
		if h.full.unknown and not forge and not d.fx["chest" .. i] then
			chest(d, i, h.full.unknown)
		end
	end
end

return Birth
