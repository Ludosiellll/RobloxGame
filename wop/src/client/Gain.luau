--!strict
-- Тосты, награды с летящими токенами и число в кошельке, которое доезжает до настоящего.
local State = require("./State")
local Ui = require("./Ui")

local tr, C = State.tr, Ui.C
local Gain = {}
local over = Ui.layer("Over", 20)

Gain.shown = -1 -- что сейчас написано на счётчике
Gain.wallets = {} :: { [string]: TextLabel } -- счётчики базы и страницы
Gain.quiet = 0 -- до этого времени на экране крупная награда: напарник молчит
Gain.goal = Vector2.new(36, 317) -- куда летят токены на базе

---------------------------------------------------------------------- тосты и награды
local toasts: { Frame } = {}
function Gain.toast(text: string, icon: string?)
	local W = Ui.size()
	-- длинный тост переносится: кегль не мельчает, а кнопка «закрыть» остаётся видна
	local pad = if icon then 45 else 16
	local lines, wide = Ui.lines(text, 20, "bold", math.min(W - 60, 600) - pad - 18)
	local w, h = wide + pad + 18, 20 + lines * 24
	for i, t in toasts do
		if i <= #toasts - 1 then
			t:Destroy()
		end
	end
	toasts = { toasts[#toasts] }
	local f = Ui.frame(over, (W - w) / 2, if State.screen == "page" then 6 else 62, w, h, C.plate, 6, { BackgroundTransparency = 0.05, Name = "Toast" })
	if icon then
		Ui.icon(f, 13, h / 2 - 12, 24, icon, State.color())
	end
	Ui.text(f, pad, 0, wide + 2, h, text, 20, C.text, "bold", { TextWrapped = true })
	local old = toasts[1]
	if old and old.Parent then
		Ui.tween(old, 0.2, { Position = old.Position + UDim2.fromOffset(0, h + 2) })
	end
	table.insert(toasts, f)
	f.Position -= UDim2.fromOffset(0, 70)
	Ui.tween(f, 0.3, { Position = f.Position + UDim2.fromOffset(0, 70) }, Enum.EasingStyle.Back)
	task.delay(3.4, function()
		if f.Parent then
			Ui.tween(f, 0.25, { Position = f.Position - UDim2.fromOffset(0, 110) })
			task.wait(0.26)
			f:Destroy()
		end
	end)
end

-- Токены вылетают из точки (в единицах экрана) и летят в кошелёк.
local flights: { { o: ImageLabel, from: Vector2, mid: Vector2, t: number } } = {}
function Gain.fly(n: number, x: number?, y: number?)
	local W, H = Ui.size()
	local from = Vector2.new(x or W / 2, y or H * 0.45)
	for i = 1, math.clamp(math.floor(4 + math.log(math.max(1, n)) * 1.6), 5, 18) do
		local o = Ui.icon(over, from.X - 13, from.Y - 13, 26, "token", State.color())
		o.Name = "Flying"
		local a = i * 2.4
		table.insert(flights, { o = o, from = from, mid = from + Vector2.new(math.cos(a), math.sin(a)) * (46 + i * 5), t = -i * 0.035 })
	end
	State.play("coins")
end
local function flying(dt: number)
	for i = #flights, 1, -1 do
		local f = flights[i]
		f.t += dt / 0.85
		if f.t >= 1 then
			f.o:Destroy()
			table.remove(flights, i)
		elseif f.t > 0 then
			local goal = if State.screen == "page" then Vector2.new(select(1, Ui.size()) - 150, 26) else Gain.goal
			local t = f.t
			local p = if t < 0.35 then f.from:Lerp(f.mid, 1 - (1 - t / 0.35) ^ 3) else f.mid:Lerp(goal, ((t - 0.35) / 0.65) ^ 2)
			f.o.Position = UDim2.fromOffset(p.X - 13, p.Y - 13)
		end
	end
end

-- Награда: крупное число посреди экрана и токены в кошелёк. r — { tokens, word?, stars?, why? }.
function Gain.reward(r: any)
	Gain.quiet = os.clock() + 2.4
	local W, H = Ui.size()
	local y = H * 0.4
	local n = r.tokens or 0
	if n > 0 then
		local text = "+" .. Ui.num(n)
		local l = Ui.text(over, W / 2 - 200, y - 34, 400, 68, text, 56, State.color(), "black", { TextXAlignment = Enum.TextXAlignment.Center, Name = "Gain" })
		Ui.make("UIStroke", l, { Color = C.plate, Thickness = 4 })
		if r.why then
			local w = Ui.text(l, 0, 62, 400, 28, tr(r.why), 20, C.text, "bold", Ui.MIDDLE)
			Ui.make("UIStroke", w, { Color = C.plate, Thickness = 2 })
		end
		Ui.pop(l, 0.4)
		task.delay(0.55, Gain.fly, n, W / 2, y)
		task.delay(1.5, function()
			for _, d in { l, table.unpack(l:GetDescendants()) } :: { Instance } do
				if d:IsA("TextLabel") then
					Ui.tween(d, 0.2, { TextTransparency = 1 })
				elseif d:IsA("UIStroke") then
					Ui.tween(d, 0.2, { Transparency = 1 })
				end
			end
			task.wait(0.22)
			l:Destroy()
		end)
	end
end

function Gain.step(dt: number)
	local me = State.me
	if Gain.shown ~= me.tokens and Gain.shown >= 0 then
		-- пока токены летят, число ждёт первых
		if #flights == 0 or flights[1].t > 0.8 or me.tokens < Gain.shown then
			local d = me.tokens - Gain.shown
			Gain.shown = if math.abs(d) < 2 then me.tokens else Gain.shown + d * math.min(1, dt * 9)
		end
		for _, l in Gain.wallets do
			l.Text = Ui.num(math.max(0, Gain.shown))
		end
	end
	flying(dt)
end

return Gain
