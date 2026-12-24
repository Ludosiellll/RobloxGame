--!strict
-- Ноутбуки вокруг стола: чей, какой у него ИИ, сколько видеокарт, кто дрался последним и что на экране.
local Config = require("@game/ReplicatedStorage/Shared/Config")
local Fx = require("./Fx")
local Mascots = require("@game/ReplicatedStorage/Shared/Mascots")
local Numbers = require("@game/ReplicatedStorage/Shared/data/Numbers") :: any
local Places = require("@game/ReplicatedStorage/Shared/Places")
local Puppet = require("./Puppet")
local Recipe = require("@game/ReplicatedStorage/Shared/Recipe")
local Shapes = require("./Shapes")
local State = require("./State")
local Ui = require("./Ui")

type Screen = { title: TextLabel, body: TextLabel, bar: TextLabel }
type Base = { sign: string, look: string, last: string, pup: Puppet.Puppet?, mini: Puppet.Puppet?, cards: { Instance }, fans: { { part: BasePart, at: CFrame } }, tag: BillboardGui?, screen: Screen? }

local Bases = {}
local list: { [number]: Base } = {}
Bases.hide = false -- свой ИИ сейчас стоит на клавиатуре, у ноутбука его не показываем

local function desk(i: number): Instance?
	local d = workspace:FindFirstChild("Desk")
	return d and d:FindFirstChild(if i == 0 then "Centre" else `Base{i}`)
end

local function screen(i: number): Screen?
	local model = desk(i)
	local part = model and model:FindFirstChild("Screen")
	if not part then
		return nil
	end
	local density = if i == 0 then 12 else 26
	local g = Ui.make("SurfaceGui", nil, { Name = `Screen{i}`, Adornee = part, Face = Enum.NormalId.Back, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = density, LightInfluence = 0, MaxDistance = 420, ResetOnSpawn = false })
	local size = (part :: BasePart).Size * density
	local top = Ui.make("Frame", g, { Size = UDim2.new(1, 0, 0, 52), BackgroundColor3 = Color3.fromHex("#323936") })
	local bar = Ui.text(top, 28, 0, size.X - 56, 52, "", 28, Color3.fromHex("#cfd8d2"), true)
	local title = Ui.text(g, 34, 74, size.X - 68, 130, "", 58, Ui.C.paper, true, { TextYAlignment = Enum.TextYAlignment.Top, TextScaled = false })
	local body = Ui.text(g, 34, 214, size.X - 68, size.Y - 226, "", 32, Color3.fromHex("#8ff0b4"), false, { TextYAlignment = Enum.TextYAlignment.Top, LineHeight = 1.15 })
	g.Parent = Fx.folder
	return { title = title, body = body, bar = bar }
end

local function fresh(): Base
	return { sign = "", look = "", last = "", pup = nil, mini = nil, cards = {}, fans = {}, tag = nil, screen = nil } :: any
end

local shown: { [number]: string } = {}
-- Что на экране ноутбука i (0 — большой монитор).
function Bases.write(i: number, bar: string, title: string, lines: { string }, ai: string?)
	local text = table.concat(lines, "\n")
	local sign = bar .. "|" .. title .. "|" .. text
	if shown[i] == sign then
		return
	end
	local b = list[i]
	if not b then
		b = fresh()
		list[i] = b
	end
	b.screen = b.screen or screen(i)
	local s = b.screen
	if s then
		shown[i] = sign
		s.bar.Text, s.title.Text, s.body.Text = bar, title, text
		local n = utf8.len(title) or 20
		s.title.TextSize = if n > 44 then 34 elseif n > 26 then 44 else 58
		s.body.TextColor3 = Color3.fromHex(if ai == "gpd" then "#8ff0b4" elseif ai == "claw" then "#ffb59f" else "#fff1cf")
	end
end

local function paint(i: number, key: string)
	local model = desk(i)
	local keys = model and model:FindFirstChild("Keys")
	if not keys then
		return
	end
	local set = Config.boards[1]
	for _, b in Config.boards do
		if b.key == key then
			set = b
		end
	end
	for _, p in keys:GetChildren() do
		if p:IsA("BasePart") then
			p.Color = Color3.fromHex(set[p:GetAttribute("hue") or "plain"])
		end
	end
end

local function gpu(b: Base, i: number, count: number)
	for _, c in b.cards do
		c:Destroy()
	end
	table.clear(b.cards)
	table.clear(b.fans)
	local place = Places.list[i]
	local u = place.unit
	for n = 1, count do
		local at = place.at * CFrame.new((9.9 + (n - 1) * 0.95) * u, (-Places.LIFT + 1.35) * u, -2.6 * u)
		local m = Instance.new("Model")
		m.Name = "Gpu"
		Shapes.plain("Part", Vector3.new(0.6, 2.4, 4) * u, at, Color3.fromHex("#2d2a2b"), m)
		Shapes.plain("Part", Vector3.new(0.66, 0.24, 4.04) * u, at * CFrame.new(0, 1.05 * u, 0), Color3.fromHex(({ "#ef5b3a", "#ffd23c", "#2f8f86", "#7fbfae", "#e4492b" })[n]), m).Material = Enum.Material.Neon
		if n == count then
			for _, z in { -0.95, 0.95 } do
				Shapes.plain("Part", Vector3.new(0.1, 1.7, 1.7) * u, at * CFrame.new(0.3 * u, -0.1 * u, z * u), Color3.fromHex("#6b6766"), m)
				for blade = 0, 1 do
					local where = at * CFrame.new(0.38 * u, -0.1 * u, z * u) * CFrame.Angles(blade * math.pi / 2, 0, 0)
					local p = Shapes.plain("Part", Vector3.new(0.08, 1.5, 0.3) * u, where, Color3.fromHex("#fffaf0"), m)
					table.insert(b.fans, { part = p, at = where })
				end
			end
		end
		m.Parent = Fx.folder
		table.insert(b.cards, m)
	end
end

local function tag(b: Base, i: number, v: any)
	if not b.tag then
		local model = desk(i)
		local on = model and model:FindFirstChild("Lid")
		if not on then
			return
		end
		local g = Ui.make("BillboardGui", nil, { Name = "Tag", Adornee = on, Size = UDim2.fromOffset(230, 54), StudsOffsetWorldSpace = Vector3.new(0, 14, 0), LightInfluence = 0, MaxDistance = 260, ResetOnSpawn = false })
		local back = Ui.make("Frame", g, { Name = "Back", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.C.paper, round = 14 })
		Ui.text(back, 10, 4, 210, 26, "", 20, Ui.C.ink, true, { Name = "Nick", TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false })
		Ui.text(back, 10, 29, 210, 20, "", 15, Ui.C.soft, false, { Name = "Info", TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false })
		g.Parent = Fx.folder
		b.tag = g
	end
	local back = (b.tag :: any).Back
	back.Nick.Text = v.nick
	back.Info.Text = if v.ai then State.tr("{ai} {v}, кубков: {c}", { ai = Numbers.ais[v.ai].name, v = v.version, c = v.cups }) else State.tr("выбирает ИИ")
end

local function drop(b: Base)
	if b.pup then
		Puppet.destroy(b.pup)
	end
	if b.mini then
		Puppet.destroy(b.mini)
	end
	b.pup, b.mini, b.look, b.last = nil, nil, "", ""
	for _, c in b.cards do
		c:Destroy()
	end
	table.clear(b.cards)
	table.clear(b.fans)
	if b.tag then
		b.tag:Destroy()
		b.tag = nil
	end
end

function Bases.update()
	for i = 1, Places.BASES do
		local v = State.bases[tostring(i)]
		local b: Base = list[i] or fresh()
		list[i] = b
		if not v then
			drop(b)
			b.sign = ""
			Bases.write(i, "", State.tr("Свободно"), { State.tr("Здесь может сидеть твой друг.") })
			continue
		end
		local up = v.up
		local look = `{v.user} {v.ai} {v.skin} {up.size} {up.training} {v.version}`
		if look ~= b.look then
			if b.pup then
				Puppet.destroy(b.pup)
				b.pup = nil
			end
			b.look = look
			if v.ai then
				b.pup = Puppet.new(Mascots.make(v.ai, v.skin, up, v.version), Places.list[i].unit, Fx.folder, true)
			end
		end
		local sign = `{v.ai} {up.gpu} {v.board}`
		if sign ~= b.sign then
			b.sign = sign
			gpu(b, i, if v.ai then up.gpu + 1 else 0)
			paint(i, v.board)
		end
		local last = if v.last then `{v.last.prompt} {v.last.seed}` else ""
		if last ~= b.last then
			b.last = last
			if b.mini then
				Puppet.destroy(b.mini)
				b.mini = nil
			end
			if v.last then
				local p = Puppet.new(Recipe.build(v.last), Places.list[i].unit * 0.7, Fx.folder, true)
				b.mini = p
				local place = Places.list[i]
				Puppet.pose(p, CFrame.new(Places.point(place, 12.2, -Places.LIFT + 0.5, 1.6)) * place.at.Rotation * CFrame.Angles(0, -0.35, 0), 1, 0)
			end
		end
		tag(b, i, v)
		local mine = v.user == State.user
		if not mine then
			Bases.write(i, if v.ai then Numbers.ais[v.ai].name else State.tr("новая папка (3)"), v.nick, { State.tr("слов в контексте: {n}", { n = Numbers.upgrades.context.val[up.context + 1] + (if v.ai == "claw" then 2 else 0) }), if v.last then "> " .. v.last.prompt else State.tr("> жду промпт") }, v.ai)
		end
	end
	local s = State.stage
	if s then
		local a, z = s.sides[1], s.sides[2]
		local lines = {}
		if s.state == "write" then
			table.insert(lines, State.tr("> оба пишут промпты"))
		end
		for _, x in s.sides do
			if x.last then
				table.insert(lines, `{x.nick}: {x.last}`)
			end
		end
		Bases.write(0, State.tr("раунд {n}", { n = s.round }), `{a.nick}  {a.wins} : {z.wins}  {z.nick}`, lines)
	else
		Bases.write(0, State.tr("бой промптов"), State.tr("Кто следующий?"), { State.tr("Встань на красные ступеньки и нажми кнопку."), State.tr("До двух побед. У обоих поровну слов.") })
	end
end

function Bases.step(t: number, dt: number)
	local eye = workspace.CurrentCamera.CFrame.Position
	for i, b in list do
		local place = Places.list[i]
		local far = (place.at.Position - eye).Magnitude
		local p = b.pup
		if p then
			local v = State.bases[tostring(i)]
			local hide = Bases.hide and v and v.user == State.user
			if p.shown == hide then
				p.shown = not hide
				p.model.Parent = if hide then nil else Fx.folder
			end
			if not hide and far < 130 then
				Puppet.pose(p, CFrame.new(Places.point(place, -12.2, -Places.LIFT + 0.12, 1.6)) * place.at.Rotation * CFrame.Angles(0, 0.35, 0), t + i * 2.3, dt)
			end
		end
		if far < 90 then
			for _, f in b.fans do
				Shapes.move(f.part, f.at * CFrame.Angles(t * 9, 0, 0))
			end
		end
	end
end

-- Подписи на столе пришли сразу на двух языках.
function Bases.translate()
	if State.lang ~= "ru" then
		return
	end
	local d = workspace:WaitForChild("Desk", 20)
	if d then
		for _, x in d:GetDescendants() do
			local ru = x:IsA("TextLabel") and x:GetAttribute("ru")
			if ru then
				(x :: TextLabel).Text = ru :: any
			end
		end
	end
end

return Bases
