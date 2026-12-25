--!strict
-- Награды с летящими токенами и число в кошельке, которое доезжает до настоящего.
local State = require("./State")
local Ui = require("./Ui")

local tr, C = State.tr, Ui.C
local Gain = {}
local over = Ui.layer("Over", 20)

Gain.shown = -1 -- что сейчас написано на счётчике
Gain.wallets = {} :: { [string]: TextLabel } -- счётчики базы и страницы
Gain.quiet = 0 -- до этого времени на экране крупная награда: напарник молчит
Gain.goal = Vector2.new(36, 317) -- куда летят токены на базе

---------------------------------------------------------------------- награды
-- Токены вылетают из точки (в единицах экрана) и летят в кошелёк.
local flights: { { o: ImageLabel, from: Vector2, mid: Vector2, t: number } } = {}
function Gain.fly(n: number, x: number?, y: number?)
	local W, H = Ui.size()
	local from = Vector2.new(x or W / 2, y or H * 0.45)
	for i = 1, math.clamp(math.floor(4 + math.log(math.max(1, n)) * 1.6), 5, 18) do
		local o = Ui.toy(over, from.X - 17, from.Y - 17, 34, "coin")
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
			f.o.Position = UDim2.fromOffset(p.X - 17, p.Y - 17)
		end
	end
end

-- Награда: табличка с крупным числом посреди экрана и токены в кошелёк. r — { tokens, word?, stars?, why? }.
function Gain.reward(r: any)
	Gain.quiet = os.clock() + 2.4
	local W, H = Ui.size()
	local y = H * 0.4
	local n = r.tokens or 0
	if n > 0 then
		local text = "+" .. Ui.num(n)
		local w = Ui.measure(text, 48, "black") + 110
		local f = Ui.board(over, (W - w) / 2, y - 44, w, 88, "yellow", { name = "GainBoard", tilt = -2 })
		Ui.toy(f, 2, -2, 90, "coins")
		Ui.text(f, 88, 0, w - 92, 84, text, 48, C.red, "black", { Name = "Gain" })
		if r.why then
			local why = tr(r.why)
			local ww = Ui.measure(why, 20, "bold") + 34
			Ui.text(Ui.board(f, (w - ww) / 2, 80, ww, 38, "white", { name = "WhyBoard", tilt = 3 }), 0, 0, ww, 34, why, 20, C.text, "bold", Ui.MIDDLE)
		end
		Ui.pop(f, 0.4)
		task.delay(0.55, Gain.fly, n, W / 2, y)
		task.delay(1.5, function()
			Ui.tween(f, 0.2, { Position = f.Position - UDim2.fromOffset(0, H) })
			task.wait(0.22)
			f:Destroy()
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
