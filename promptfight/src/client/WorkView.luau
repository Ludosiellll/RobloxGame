--!strict
-- Заказ: ИИ пишет код, баги лезут по клавишам, игрок бьёт тапком. Удары записываем: сервер проиграет их у себя.
local UserInputService = game:GetService("UserInputService")

local Bases = require("./Bases")
local Fx = require("./Fx")
local Hero = require("./Hero")
local Numbers = require("@game/ReplicatedStorage/Shared/data/Numbers") :: any
local Places = require("@game/ReplicatedStorage/Shared/Places")
local Shapes = require("./Shapes")
local Sound = require("./Sound")
local State = require("./State")
local View = require("./View")
local Work = require("@game/ReplicatedStorage/Shared/core/Work")

local WorkView = {}
WorkView.now = nil :: Work.Work?
WorkView.onAsk = function(_q: any) end
WorkView.onDone = function(_log: { any }) end

type Limb = { bit: Shapes.Bit, at: CFrame, leg: number? }
type Bug = { model: Model, limbs: { Limb } }
local bugs: { [number]: Bug } = {}
local log: { { any } } = {}
local lines: { string } = {}
local left, wrote, base = 0, 0, 1
local slipper: Bug? = nil
local slap, slapAt, slapYaw = 0, Vector3.zero, 0

local CODE = { "сделать_красиво()", "if (не работает) { перезапусти }", "const баги = 0 // проверено", "while (true) { кофе++ }", "спасибо_за_вопрос()", "return \"у меня работает\"", "delete прошлая_версия", "цена = цена * 2", "не_трогать() // сломается", "пароль = \"пароль1\"" }
local ERR = { "undefined", "NaN", "404", "null", "ой", "баг", "-1", "фича" }

local function assemble(list: { { any } }, k: number): Bug
	local m = Instance.new("Model")
	local limbs: { Limb } = {}
	for _, p in list do
		local at, size, rot = p[3], p[4], p[5] or { 0, 0, 0 }
		for _, bit in Shapes.make(p[1], Vector3.new(size[1], size[2], size[3]) * k, Color3.fromHex(p[2]), false, m) do
			table.insert(limbs, { bit = bit, at = CFrame.new(at[1] * k, at[2] * k, at[3] * k) * CFrame.Angles(math.rad(rot[1]), math.rad(rot[2]), math.rad(rot[3])), leg = p[6] })
		end
	end
	m.Parent = Fx.folder
	return { model = m, limbs = limbs }
end

local SHELL = { "#7d5bb0", "#3f9b8e", "#d9573f", "#5a7fd1" }
local function makeBug(gold: boolean, id: number): Bug
	local dark = "#2d241d"
	local list: { { any } } = {
		{ "ball", if gold then "#ffcf33" else SHELL[id % 4 + 1], { 0, 0.34, 0.05 }, { 0.86, 0.56, 1 } },
		{ "box", dark, { 0, 0.56, 0.1 }, { 0.05, 0.16, 0.8 } },
		{ "ball", dark, { 0, 0.3, -0.52 }, { 0.56, 0.42, 0.46 } },
	}
	for _, s in { -1, 1 } do
		table.insert(list, { "ball", "#fffdf4", { s * 0.16, 0.42, -0.7 }, { 0.24, 0.26, 0.16 } })
		table.insert(list, { "ball", dark, { s * 0.15, 0.42, -0.78 }, { 0.11, 0.13, 0.08 } })
		table.insert(list, { "cyl", dark, { s * 0.16, 0.62, -0.62 }, { 0.05, 0.34, 0.05 }, { -30, 0, s * -20 } })
		for _, z in { -0.25, 0.05, 0.35 } do
			table.insert(list, { "cyl", dark, { s * 0.5, 0.16, z }, { 0.09, 0.5, 0.09 }, { 0, 0, s * 58 }, z * 9 + s })
		end
	end
	return assemble(list, 1.15 * Places.list[base].unit)
end

local function pose(b: Bug, at: CFrame, t: number, speed: number)
	for _, l in b.limbs do
		local swing = if l.leg then CFrame.Angles(math.sin(t * 26 * speed + l.leg * 2) * 0.5, 0, 0) else CFrame.identity
		Shapes.move(l.bit.part, at * l.at * swing * l.bit.at)
	end
end

function WorkView.start(at: number, seed: number, up: any)
	WorkView.stop()
	base = at
	local W = Work.new(seed, up)
	WorkView.now = W
	table.clear(log)
	lines, left, wrote = { State.tr("> начинаю") }, 0, 0
	WorkView.write()
end
function WorkView.write()
	local W = WorkView.now
	if W then
		local n = #lines
		Bases.write(base, Numbers.ais[State.me.ai].name, State.tr(Numbers.orders[W.order][1]), { lines[n - 2] or "", lines[n - 1] or "", lines[n] or "" }, State.me.ai)
	end
end
function WorkView.stop()
	for id, b in bugs do
		b.model:Destroy()
		bugs[id] = nil
	end
	if slipper then
		slipper.model:Destroy()
		slipper = nil
	end
	WorkView.now = nil
end

local function word(x: number, z: number, text: string, kind: string?, life: number?)
	Fx.float(Places.point(Places.list[base], x, 1, z), text, kind, life)
end

function WorkView.hit(x: number, z: number, wide: boolean)
	local W = WorkView.now
	if not W or W.over or #log >= 380 then
		return
	end
	table.insert(log, { W.tick, x, z, wide })
	local b = Work.slap(W, x, z, if wide then 1.35 else 1)
	slap, slapYaw = 0.3, math.random() * 0.8 - 0.4
	slapAt = if b then Vector3.new(b.x, 0, b.z) else Vector3.new(x, 0, z)
	Fx.press(base, slapAt.X, slapAt.Z - 0.5, 0.3)
	Fx.press(base, slapAt.X, slapAt.Z + 0.5, 0.3)
	Sound.play("hit", 1.2, 0.6)
	if b then
		local m = bugs[b.id]
		if m then
			m.model:Destroy()
			bugs[b.id] = nil
		end
		Fx.burst(Places.point(Places.list[base], b.x, 0.4, b.z), Color3.fromHex(if b.gold then "#ffcf33" else "#9ad13c"), 14, 5, Places.list[base].unit)
		View.shake(0.1)
		Sound.play("pop", 1 + math.min(1, W.combo * 0.05))
		word(b.x, b.z, if b.gold then "+12" elseif W.combo > 2 and W.combo % 3 == 0 then State.tr("подряд: {n}", { n = W.combo }) else State.tr(ERR[b.id % #ERR + 1]), if b.gold then "big" else "word", 0.7)
	end
end

function WorkView.answer(which: number)
	local W = WorkView.now
	if W and W.ask then
		table.insert(log, { W.tick, "a", which })
		local gain, text = Work.answer(W, which)
		if gain and text then
			Hero.say(State.tr(text), 3)
			word(0, -2.6, (if gain > 0 then "+" else "") .. gain, "big")
			Sound.play(if gain > 0 then "coins" else "fail", 1, 0.6)
		end
		WorkView.onAsk(nil)
	end
end

local CHARS: { [Enum.KeyCode]: string } = {
	[Enum.KeyCode.Comma] = ",", [Enum.KeyCode.Period] = ".", [Enum.KeyCode.Slash] = "/", [Enum.KeyCode.Semicolon] = ";", [Enum.KeyCode.Quote] = "'", [Enum.KeyCode.LeftBracket] = "[", [Enum.KeyCode.RightBracket] = "]", [Enum.KeyCode.Minus] = "-", [Enum.KeyCode.Equals] = "=",
	[Enum.KeyCode.Zero] = "0", [Enum.KeyCode.One] = "1", [Enum.KeyCode.Two] = "2", [Enum.KeyCode.Three] = "3", [Enum.KeyCode.Four] = "4", [Enum.KeyCode.Five] = "5", [Enum.KeyCode.Six] = "6", [Enum.KeyCode.Seven] = "7", [Enum.KeyCode.Eight] = "8", [Enum.KeyCode.Nine] = "9",
}
UserInputService.InputBegan:Connect(function(input: InputObject, taken: boolean)
	local W = WorkView.now
	if not W or taken then
		return
	end
	local touch = input.UserInputType == Enum.UserInputType.Touch
	if touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		local place = Places.list[base]
		local ray = workspace.CurrentCamera:ScreenPointToRay(input.Position.X, input.Position.Y)
		local o, d = place.at:PointToObjectSpace(ray.Origin), place.at:VectorToObjectSpace(ray.Direction)
		if d.Y < -0.01 then
			local p = o + d * ((0.3 * place.unit - o.Y) / d.Y)
			WorkView.hit(p.X / place.unit, p.Z / place.unit, touch)
		end
	elseif input.UserInputType == Enum.UserInputType.Keyboard then
		local ch = CHARS[input.KeyCode] or input.KeyCode.Name
		for _, k in Places.keys do
			if k.ch == ch then
				WorkView.hit(k.x, k.z, true)
				return
			end
		end
	end
end)

function WorkView.step(t: number, dt: number)
	local W = WorkView.now
	if not W then
		return
	end
	left += dt
	while left >= Work.DT and not W.over do
		left -= Work.DT
		for _, e in Work.step(W) do
			if e.t == "bug" then
				bugs[e.b.id] = makeBug(e.b.gold, e.b.id)
			elseif e.t == "eat" then
				local b = bugs[e.b.id]
				if b then
					b.model:Destroy()
					bugs[e.b.id] = nil
				end
				if not e.b.gold then
					word(e.b.x, e.b.z, State.tr("баг в коде"), "word")
					Hero.hurt()
					Sound.play("fail", 1.4, 0.4)
					table.insert(lines, State.tr("ОШИБКА в строке {n}", { n = wrote + 7 }))
					WorkView.write()
				end
			elseif e.t == "ask" then
				WorkView.onAsk(e.q)
				Sound.play("bell", 1.2)
			elseif e.t == "askoff" then
				WorkView.onAsk(nil)
				Hero.say(State.tr("Ладно, решил сам."), 2)
			elseif e.t == "done" then
				WorkView.onDone(table.clone(log))
			end
		end
	end
	local n = math.floor(W.t / 2)
	if n > wrote and not W.over then
		wrote = n
		table.insert(lines, State.tr(CODE[(n + W.order) % #CODE + 1]))
		Hero.act()
		WorkView.write()
	end
	local place = Places.list[base]
	for _, b in W.bugs do
		local m = bugs[b.id]
		if m then
			pose(m, place.at * CFrame.new(b.x * place.unit, math.abs(math.sin(t * 13 + b.w)) * 0.06 * place.unit, b.z * place.unit) * CFrame.Angles(0, math.cos(W.t * 3 + b.w) * -0.45, 0), t, b.sp)
		end
	end
	slap = math.max(0, slap - dt)
	if not slipper then
		slipper = assemble({ { "box", "#e4492b", { 0, 0, 0 }, { 1.15, 0.2, 2.3 } }, { "box", "#fff1da", { 0, 0.14, 0.1 }, { 1, 0.1, 2.1 } }, { "box", "#2f8f86", { 0, 0.42, -0.4 }, { 1.2, 0.5, 0.85 } } }, place.unit)
	end
	local y = if slap > 0.24 then 0.4 + (slap - 0.24) * 40 else 0.4 + math.max(0, 0.1 - slap) * 26
	pose(slipper :: Bug, if slap > 0 then place.at * CFrame.new(slapAt.X * place.unit, y * place.unit, slapAt.Z * place.unit) * CFrame.Angles(if slap > 0.24 then -0.5 else 0, slapYaw, 0) else CFrame.new(0, -4000, 0), t, 0)
end

return WorkView
