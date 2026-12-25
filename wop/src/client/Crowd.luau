--!strict
-- Зрители: шесть слепленных фигур (models/crowd.py) за рингом и на трибунах площадки. Подпрыгивают на ударах, вскидывают руки, держат плакаты с промптами.
-- Зритель — две сетки: одежда и всё остальное. Созданы один раз, двигаются по трети за кадр. На больших экранах площадки — оба промпта и счёт.
local CollectionService = game:GetService("CollectionService")
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arena = require("./Arena")
local Factions = require("@game/ReplicatedStorage/Shared/data/Factions") :: any
local Kit = require("@game/ReplicatedStorage/Shared/data/Kit") :: any
local Places = require("@game/ReplicatedStorage/Shared/Places")
local Pool = require("./Fight/Pool")
local Poster = require("./Fight/Poster")
local State = require("./State")
local Ui = require("./Ui")

type Fan = { kind: string, colors: { Color3 }, parts: { MeshPart }, at: { Vector3 }, up: boolean, from: number, till: number, home: CFrame, jump: number, vy: number, phase: number, side: number, k: number, away: boolean }
type Board = { part: Part, label: TextLabel, fan: number }
local Crowd = {}
local fans: { Fan } = {}
local boards: { Board } = {}
local V = Vector3.new
local N = if Pool.small then 22 else 40
local rnd = Random.new(7)
local where = "" -- за каким рингом сидят
local mood, chant = 0, 0
local seen: Arena.Duel? = nil

-- Фигуры: сетка одежды fan_имя, остальное — fan_имя_own, то же с поднятыми руками — fan_имя_up. Первая держит плакат.
local KINDS = { "sign", "corn", "cap", "scarf", "finger", "beard" }
local stock: { [string]: MeshPart } = {} -- образцы сеток из набора
local ready: { [string]: boolean } = {} -- сетки фигуры дошли до экрана
local function names(kind: string, up: boolean): { string }
	local n = `fan_{kind}{if up then "_up" else ""}`
	return { n, n .. "_own" }
end

-- переодеть в спокойный вид или в радость: детали те же, меняется сетка
local function wear(f: Fan, up: boolean)
	f.up = up
	for n, name in names(f.kind, up) do
		local e, from = Kit[name], stock[name]
		local p = f.parts[n]
		if p then
			p:ApplyMesh(from)
		else
			p = from:Clone()
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.Material, p.Color, p.CFrame = Enum.Material.SmoothPlastic, f.colors[n], Pool.AWAY
			p.Parent = Pool.folder
			f.parts[n] = p
		end
		p.Name, p.Size, f.at[n] = name, e.size * f.k, e.at * f.k
	end
end

-- Сетки приходят по сети. Пока фигура не загрузилась целиком, её зрителей нет.
local function load(kind: string)
	local list: { Instance } = {}
	for _, up in { false, true } do
		for _, name in names(kind, up) do
			while not stock[name] do
				local kit = ReplicatedStorage:FindFirstChild("Kit")
				local from = kit and kit:FindFirstChild(name)
				if from and from:IsA("MeshPart") then
					stock[name] = from
				else
					task.wait(0.5)
				end
			end
			table.insert(list, stock[name])
		end
	end
	local ok = false
	for try = 1, 5 do
		ok = true
		ContentProvider:PreloadAsync(list, function(_: string, status: Enum.AssetFetchStatus)
			ok = ok and status == Enum.AssetFetchStatus.Success
		end)
		if ok then
			break
		end
		task.wait(try * 4)
	end
	ready[kind] = ok
end

local function make()
	local shirts = {}
	for _, a in Factions do
		if type(a) == "table" and a.color then
			table.insert(shirts, a.color)
		end
	end
	table.sort(shirts)
	local dusk = Color3.fromHex("#2c2a3a") -- зрители в тени: ярче всех те, кто дерётся
	for i = 1, N do
		local holds = i == 1 or i == 11
		fans[i] = {
			kind = if holds then KINDS[1] else KINDS[(i * 5 + i // 6) % #KINDS + 1],
			colors = { Color3.fromHex(shirts[i % #shirts + 1]):Lerp(dusk, 0.3), Color3.new(1, 1, 1):Lerp(dusk, 0.15 + rnd:NextNumber() * 0.2) },
			parts = {}, at = {}, up = false, from = 0, till = 0,
			home = Pool.AWAY, jump = 0, vy = 0, phase = rnd:NextNumber() * 6, side = i % 2 + 1, k = if holds then 1.15 else 0.85 + rnd:NextNumber() * 0.35, away = true,
		}
	end
	for _, kind in KINDS do
		task.spawn(load, kind)
	end
	for i = 1, 2 do
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material, p.Color, p.Size = Enum.Material.SmoothPlastic, Color3.fromHex("#f2efe8"), V(3.8, 1.5, 0.12)
		p.CFrame = Pool.AWAY
		local gui = Instance.new("SurfaceGui")
		gui.Face, gui.PixelsPerStud, gui.LightInfluence = Enum.NormalId.Back, 45, 0.6
		local label = Ui.text(gui, 0, 0, 0, 0, "", 40, Ui.C.ink, "mono", { Position = UDim2.fromScale(0.05, 0.08), Size = UDim2.fromScale(0.9, 0.84), TextScaled = true, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center })
		gui.Parent = p
		p.Parent = Pool.folder
		boards[i] = { part = p, label = label, fan = ({ 1, 11 })[i] } -- с краёв: в середине кадра бой
	end
end

-- Свалка на телефоне: бойцов восемь, и зрителей остаётся шестеро — за дальним краем, где их видно
local FEW = { 3, 22, 7, 18, 11, 14 } -- места трибун по обе стороны от середины
local function few(): boolean
	return Pool.small and seen ~= nil and seen == Arena.brawl
end
-- сколько деталей сейчас занимают зрители
function Crowd.parts(): number
	local n = 0
	for i, f in fans do
		n += if f.away or f.home.Position.Y < -100 then 0 else #f.parts
	end
	return n + #boards
end

-- Рассадка. У ринга базы — буквой П: за дальним от камеры краем и по бокам, у площадки — по трибунам.
local function sit(place: number, ring: CFrame, cam: number)
	for i, f in fans do
		if few() and i > #FEW then
			f.home = Pool.AWAY
		elseif place == 0 and few() then
			f.home = Places.seat(FEW[i]) * CFrame.Angles(0, math.pi, 0)
		elseif place == 0 then
			f.home = Places.seat((i * 7) % Places.SEATS) * CFrame.Angles(0, math.pi, 0) -- у места вперёд -Z, у фигуры лицо +Z
		else
			local face = ring * CFrame.Angles(0, if cam > 0 then 0 else math.pi, 0)
			if i <= 11 then
				f.home = face * CFrame.new((i - 6) * 2.3, -0.2, -11.2 + math.abs(i - 6) * 0.1)
			else
				local n = i - 12
				local side, row, step = n % 2 * 2 - 1, n // 12, n % 12 // 2 -- по шесть вдоль бока, второй ряд только на сильных устройствах
				f.home = if row < 2 then face * CFrame.new(side * (15.4 + row * 2.3), -0.2, -8 + step * 2.6 + row * 1.2) * CFrame.Angles(0, -side * 1.35, 0) else Pool.AWAY
			end
		end
		f.away = false
	end
end

local screens: { [Instance]: { gui: SurfaceGui, a: TextLabel, b: TextLabel, s: TextLabel } } = {}
local function screen(p: Instance)
	if not p:IsA("BasePart") or screens[p] then
		return
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name, gui.Face, gui.SizingMode, gui.PixelsPerStud, gui.LightInfluence, gui.ZOffset, gui.Enabled = "Bout", Enum.NormalId.Back, Enum.SurfaceGuiSizingMode.PixelsPerStud, 24, 0, 2, false
	local old = p:FindFirstChildOfClass("SurfaceGui")
	if old then
		gui.Face = old.Face
	end
	local f = Ui.make("Frame", gui, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.C.plate })
	local function line(y: number, h: number): TextLabel
		return Ui.text(f, 0, 0, 0, 0, "", 60, Ui.C.text, "mono", { Position = UDim2.fromScale(0.04, y), Size = UDim2.fromScale(0.92, h), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Center })
	end
	local a, s, b = line(0.06, 0.3), line(0.38, 0.22), line(0.64, 0.3)
	s.FontFace = Ui.face("", "black").font
	gui.Parent = p
	screens[p] = { gui = gui, a = a, b = b, s = s }
end

local function show(d: Arena.Duel?)
	if d then
		for i, b in boards do
			local r = if i % 2 == 1 then d.m.a else d.m.b
			Poster.put(b.part, b.label, r.prompt, r.poster)
			b.part.Color = Color3.fromHex("#f2efe8"):Lerp(State.color(r.ai), 0.25)
		end
	end
	local pad: Arena.Duel? = nil
	for _, x in Arena.duels do
		if x.place == 0 then
			pad = x
		end
	end
	for _, s in screens do
		s.gui.Enabled = pad ~= nil
		if pad then
			s.a.Text, s.b.Text = pad.m.a.prompt, pad.m.b.prompt
			s.a.TextColor3, s.b.TextColor3 = State.color(pad.m.a.ai), State.color(pad.m.b.ai)
			s.s.Text = `{pad.m.score[1]} : {pad.m.score[2]}`
		end
	end
end

-- все, кто болеет за side (0 — все), подпрыгивают
function Crowd.cheer(power: number, side: number?)
	mood = math.max(mood, power)
	local now = State.now()
	for _, f in fans do
		if (side or 0) == 0 or f.side == side then
			f.vy = math.max(f.vy, (3 + rnd:NextNumber() * 5) * power)
			if power > 0.5 then -- руки вверх: не все разом и ненадолго
				f.from = now + rnd:NextNumber() * 0.3
				f.till = f.from + (0.8 + rnd:NextNumber()) * power
			end
		end
	end
end

local function event(d: Arena.Duel, k: string, who: number, v: any)
	if d ~= seen or not d.near then
		if k == "open" or k == "close" then
			show(seen)
		end
		return
	end
	if k == "hurt" and v.big then
		Crowd.cheer(0.8, 3 - who)
		State.play("ooh", 0.95 + rnd:NextNumber() * 0.15, 0.35)
	elseif k == "legend" then
		Crowd.cheer(1.2)
		State.play("cheer", 1.1, 0.4)
	elseif k == "ko" or k == "win" then
		Crowd.cheer(1.7, if k == "win" then who else 0)
	elseif k == "glitch" and not v.off then
		Crowd.cheer(0.6)
		State.play("laugh", nil, 0.4)
		chant = if v.key == "crowd" then 12 else chant
	elseif k == "jail" then
		State.play(if v.ok then "cheer" else "sigh", nil, 0.5)
		Crowd.cheer(if v.ok then 1.2 else 0.2)
	elseif k == "cage" then
		State.play("laugh", 0.9, 0.5)
	end
end

local turn = 0
function Crowd.step(dt: number)
	if #fans == 0 then
		return
	end
	local d = Arena.focus(75)
	if d and d.place > 0 and not d.mine and not d.near then
		d = nil
	end
	if d ~= seen then
		seen = d
		show(d)
	end
	local yard = State.yard
	local raid = d == nil and yard ~= nil and yard.boss ~= nil
	local key = if d then `{d.place} {d.cam}{if few() then " few" else ""}` elseif raid then "raid" else ""
	if key ~= where then
		where = key
		if key == "" then
			for _, f in fans do
				f.home, f.away = Pool.AWAY, false
			end
		else
			sit(if d then d.place else 0, if d then d.cf else Places.ring(0), if d then d.cam else 1)
		end
	end
	mood = math.max(0, mood - dt * 0.8)
	chant = math.max(0, chant - dt)
	turn = (turn + 1) % 3
	local now = State.now()
	local s = dt * 3
	for i = turn + 1, N, 3 do
		local f = fans[i]
		if f.away then
			continue
		end
		if ready[f.kind] then
			local up = now >= f.from and now < f.till or chant > 0
			if #f.parts == 0 or up ~= f.up then
				wear(f, up)
			end
		end
		local up = 0
		if f.home.Position.Y > -100 then
			f.vy -= 26 * s
			f.jump += f.vy * s
			if f.jump <= 0 then
				f.jump = 0
				-- в такт скандированию или просто переминаются
				f.vy = if chant > 0 and math.sin(now * 10) > 0.6 then 5 elseif mood > 0.5 and rnd:NextNumber() < 0.3 then 4 + mood * 2 else 0
			end
			up = f.jump
		else
			f.away = true
		end
		local lean = math.sin(now * 2.1 + f.phase) * 0.07
		local at = f.home * CFrame.new(0, up, 0) * CFrame.Angles(0, math.sin(now * 0.7 + f.phase) * 0.15, lean)
		for n, p in f.parts do
			Pool.shift(p, if f.away then Pool.AWAY else at * CFrame.new(f.at[n]))
		end
	end
	for i, b in boards do
		local f = fans[b.fan]
		if f and (i - 1) % 3 == turn then
			Pool.shift(b.part, if f.away or #f.parts == 0 then Pool.AWAY else f.home * CFrame.new(0, 4 + f.jump + math.sin(now * 3 + i) * 0.12, 0.3) * CFrame.Angles(0, 0, math.sin(now * 2.4 + i) * 0.1))
		end
	end
end

function Crowd.start()
	make()
	Arena.on(event)
	CollectionService:GetInstanceAddedSignal("BigScreen"):Connect(screen)
	for _, p in CollectionService:GetTagged("BigScreen") do
		screen(p)
	end
end

return Crowd
