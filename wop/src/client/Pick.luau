--!strict
-- Первый экран: пять модулей на полке, под каждым карточка: имя, одна фраза, «Выбрать». Нажал на модуль или карточку — подробности.
local Body = require("./Body")
local Factions = require("@game/ReplicatedStorage/Shared/data/Factions") :: any
local Minds = require("./Minds")
local Places = require("@game/ReplicatedStorage/Shared/Places")
local Portrait = require("./Portrait")
local State = require("./State")
local Ui = require("./Ui")

local tr, C = State.tr, Ui.C
local Pick = {}
local chosen: number? = nil -- чьи подробности открыты
local cores: { { body: Body.Body, k: number } } = {}
local layer: Frame? = nil
local taps: { TextButton } = {}
local eye: CFrame? = nil
local clock, gone = 0, nil :: number?

local function take(key: string)
	if not gone then
		gone = 0
		chosen = table.find(Factions.list, key)
		State.play("bolt")
		State.go("pick", key)
	end
end
-- кнопка цвета этой ИИ, а не своей
local function own(parent: Instance, x: number, y: number, w: number, h: number, text: string, key: string, size: number)
	local color = Color3.fromHex(Factions[key].color)
	local b = Ui.button(parent, x, y, w, h, text, "main", function()
		take(key)
	end, { name = "pick-" .. key, size = Ui.fit(text, w - 14, size, "black", 20) })
	b.BackgroundColor3 = Color3.new(color.R * 0.62, color.G * 0.62, color.B * 0.62);
	(b:FindFirstChild("Cap") :: Frame).BackgroundColor3 = color
end

local draw: () -> ()
local function look(i: number?)
	if chosen ~= i and not gone then
		chosen = i
		State.play("card", 0.8 + (i or 0) * 0.1)
		draw()
	end
end
local function five(root: Frame, W: number, H: number)
	local gap = 8
	local w = math.min(190, (W - 24 - gap * 4) / 5)
	local from = (W - w * 5 - gap * 4) / 2
	for i, key in Factions.list do
		local a = Factions[key]
		local f = Ui.make("TextButton", root, { Name = "mind-" .. key, Position = UDim2.fromOffset(from + (i - 1) * (w + gap), H - 192), Size = UDim2.fromOffset(w, 184), BackgroundColor3 = C.label, Text = "", AutoButtonColor = false, round = 8 })
		f.Activated:Connect(function()
			look(i)
		end)
		Ui.frame(f, 0, 0, w, 40, Color3.fromHex(a.color), 8)
		Ui.text(f, 0, 0, w, 40, State.named(key), 24, C.ink, "black", Ui.MIDDLE)
		Ui.text(f, 8, 44, w - 14, 78, tr(Minds[key].line), 20, C.ink, "bold", { TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center })
		own(f, 7, 124, w - 14, 54, tr("Выбрать"), key, 22)
	end
end
local function one(root: Frame, W: number, H: number, i: number)
	local key = Factions.list[i]
	local a, m = Factions[key], Minds[key]
	local color = Color3.fromHex(a.color)
	local w = math.min(W - 24, 860)
	local f = Ui.plate(root, (W - w) / 2, H - 172, w, 162)
	Ui.frame(f, 0, 0, 8, 162, color, 4)
	Ui.text(f, 26, 8, w - 280, 40, State.named(key), 32, color, "black", { Name = "Name" })
	local tw = w - 306
	for n, line in { m.plus, m.minus } do
		local y = 52 + (n - 1) * 52
		Ui.text(f, 26, y, 18, 26, if n == 1 then "+" else "–", 24, if n == 1 then color else C.dim, "black")
		Ui.text(f, 50, y, tw, 50, tr(line), 20, if n == 1 then C.text else C.dim, "body", Ui.WRAP)
	end
	own(f, w - 236, 14, 222, 70, tr("Выбрать"), key, 26)
	Ui.button(f, w - 236, 94, 222, 56, tr("Все пять"), "plain", function()
		look(nil)
	end, { icon = "back", name = "all" })
end
function draw()
	local root = layer :: Frame
	local old = root:FindFirstChild("Cards")
	if old then
		old:Destroy()
	end
	local W, H = Ui.size()
	local f = Ui.frame(root, 0, 0, W, H, nil, nil, { Name = "Cards", ZIndex = 2 })
	if chosen then
		one(f, W, H, chosen)
	else
		five(f, W, H)
	end
end

function Pick.show()
	if layer and (layer :: any).Parent.Enabled and #cores > 0 then
		return
	end
	layer = Ui.layer("Pick", 6)
	Ui.show("Pick", true)
	gone, chosen = nil, nil
	for i, key in Factions.list do
		local m = Portrait.thing(Factions[key].core)
		local color = Color3.fromHex(Factions[key].color)
		if m:GetAttribute("Box") then
			-- пока модели нет: брусок своего цвета и огонёк
			for _, p in m:GetDescendants() do
				if p:IsA("BasePart") then
					p.Color, p.Size = color, Vector3.new(1.05, 1.5, 0.9)
				end
			end
		end
		cores[i] = { body = Body.of(m), k = 0 }
		m.Parent = workspace
		local b = Ui.make("TextButton", layer, { Name = "core-" .. key, BackgroundTransparency = 1, Text = "", Size = UDim2.fromOffset(96, 120), AnchorPoint = Vector2.new(0.5, 0.5) })
		b.Activated:Connect(function()
			look(i)
		end)
		taps[i] = b
	end
	draw()
end
function Pick.hide()
	for i, c in cores do
		Body.drop(c.body)
		taps[i]:Destroy()
	end
	table.clear(cores)
	table.clear(taps)
	Ui.show("Pick", false)
	eye = nil
end

function Pick.busy(): boolean
	return #cores > 0
end
function Pick.step(dt: number)
	if #cores == 0 then
		return
	end
	clock += dt
	if gone then
		gone = (gone :: number) + dt
	end
	local plot = Places.plot(State.mine or 1) -- гостю без базы полку показываем у первой
	local cam = workspace.CurrentCamera
	local mid = plot * Places.core(3)
	local W, H = Ui.size()
	-- полка во всю ширину, над карточкой
	local d = math.max(7, 4.5 / (math.tan(math.rad(21)) * W / H))
	local want = mid * CFrame.new(math.sin(clock * 0.4) * 0.25, 0.9, d) * CFrame.Angles(-0.02, 0, 0)
	want = CFrame.lookAt(want.Position, (mid * CFrame.new(0, -0.05 - (if chosen then 0.1 else 0.13) * d, 0)).Position)
	eye = if eye then (eye :: CFrame):Lerp(want, 1 - math.exp(-dt * 5)) else want
	cam.CameraType, cam.FieldOfView, cam.CFrame = Enum.CameraType.Scriptable, 42, eye :: CFrame
	for i, c in cores do
		local on = i == chosen
		c.k += ((if on then 1 else 0) - c.k) * math.min(1, dt * 9)
		local at = plot * Places.core(i) * CFrame.new(0, c.k * (0.35 + math.sin(clock * 2) * 0.06), c.k * 1.1) * CFrame.Angles(0, c.k * math.sin(clock * 1.1) * 0.5, 0)
		local size = 1 + c.k * 0.12
		if on and gone then
			-- модуль ныряет в компьютер на верстаке
			local k = math.clamp(gone / 0.55, 0, 1)
			at = at:Lerp(plot * Places.desk() * CFrame.new(0.4, 3.6, 0), k * k)
			size = math.max(0.1, 1.12 - k)
		end
		Body.put(c.body, at, size)
		local p = cam:WorldToViewportPoint((plot * Places.core(i) * CFrame.new(0, 0.8, 0)).Position)
		local u = Ui.unit()
		taps[i].Position = UDim2.fromOffset(p.X / u, p.Y / u)
	end
end
Ui.onSize(function()
	if #cores > 0 then
		draw()
	end
end)

return Pick
