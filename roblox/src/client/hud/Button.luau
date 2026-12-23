--!strict
-- Большая кнопка действия и маленькая «Выпустить». Только вид и зона нажатия, решает Input.

local Art = require("./Art")
local Ink = require("./Ink")
local Place = require("./Place")
local Shape = require("./Shape")
local Stage = require("./Stage")

local Button = {}

type Face = {
	holder: Frame,
	body: Frame, -- проседает при нажатии
	calm: Frame,
	urgent: Frame,
	icons: { [string]: Frame },
	icon: string?,
	size: number,
	hit: TextButton,
	down: boolean,
}

local SINK = 4

local disc: Ink.Picture = {
	{ round = { 50, 50, 45 }, fill = "slate", shade = "slateDark", cut = { 9, 8 }, ink = 6 },
}
local hot: Ink.Picture = {
	{ round = { 50, 50, 45 }, fill = "ochre", shade = "mustard", cut = { 9, 8 }, ink = 6 },
}
local shadow: Ink.Picture = {
	{ round = { 50, 50, 46 }, fill = "ink" },
}
local tag: Ink.Picture = {
	{ d = "M14 12 C36 7 66 9 88 12 C94 34 93 66 87 89 C64 94 34 93 13 88 C7 66 8 34 14 12 Z", fill = "cream", shade = "creamDark", cut = { 9, 9 }, ink = 9 },
}

local main: Face? = nil
local small: Face? = nil
local label: TextLabel? = nil
local ring: Path2D? = nil
local ringBack: Path2D? = nil
local ringSize = 0
local urgentNow = false
local standIn: TextButton? = nil

local function face(parent: Instance, x: number, y: number, size: number): Face
	local holder = Ink.holder(parent, "Button", x, y, size, size + SINK, 5)
	local scale = size / 100
	Ink.draw(holder, shadow, 0, SINK, scale, 1)
	local body = Ink.holder(holder, "Face", 0, 0, size, size, 2)
	local calm = Ink.draw(body, disc, 0, 0, scale, 1)
	local urgent = Ink.draw(body, hot, 0, 0, scale, 1)
	urgent.Visible = false
	local hit = Instance.new("TextButton")
	hit.Name = "Hit"
	hit.Text = ""
	hit.AutoButtonColor = false
	hit.BackgroundTransparency = 1
	hit.Selectable = false
	hit.Position = UDim2.fromOffset(-10, -10)
	hit.Size = UDim2.new(1, 20, 1, 20)
	hit.ZIndex = 9
	hit.Parent = holder
	return { holder = holder, body = body, calm = calm, urgent = urgent, icons = {}, size = size, hit = hit, down = false }
end

local function setIcon(f: Face, name: string)
	if f.icon == name then
		return
	end
	local old = if f.icon then f.icons[f.icon] else nil
	if old then
		old.Visible = false
	end
	f.icon = name
	local picture = Art.action[name]
	local icon = f.icons[name]
	if not icon and picture then
		local scale = f.size * 0.64 / 100
		icon = Ink.draw(f.body, picture, f.size * 0.18, f.size * 0.17, scale, 3)
		f.icons[name] = icon
	end
	if icon then
		icon.Visible = true
	end
end

local function keyTag(parent: Instance, x: number, y: number, size: number, text: string)
	local holder = Ink.draw(parent, tag, x, y, size / 100, 6)
	local t = Ink.text(holder, 0, 0, size, size, math.round(size * 0.86), Ink.color.ink, 9)
	t.Text = text
end

function Button.build(stage: Stage.Stage)
	for _, f in { main, small } do
		if f then
			(f :: Face).holder:Destroy()
		end
	end
	if label then
		label:Destroy()
	end
	local screen = stage.screen
	local x, y, size = Place.action(screen)
	local big = face(stage.hud, x, y, size)
	local dx, dy, less = Place.drop(screen)
	local drop = face(stage.hud, dx, dy, less)
	setIcon(drop, "drop")
	main, small = big, drop

	local pad = math.round(size * 0.2)
	ringSize = size + pad * 2
	local around = Ink.holder(big.holder, "Ring", -pad, -pad, ringSize, ringSize, 1)
	ringBack = Ink.path(around, Ink.color.ink, size * 0.15, 1)
	ring = Ink.path(around, Ink.color.rust, size * 0.085, 2)

	local text = math.round(34 * screen.unit)
	label = Ink.text(stage.hud, x - 60, y - pad - text, size + 120, text, text, Ink.color.cream, 6, 3)
	if stage.device ~= "touch" then
		local keys = if stage.device == "keys" then { "E", "Q" } else { "X", "Y" }
		local tagSize = math.round(34 * screen.unit)
		keyTag(big.holder, size - tagSize * 0.7, size - tagSize * 0.8, tagSize, keys[1])
		keyTag(drop.holder, less - tagSize * 0.55, less - tagSize * 0.65, math.round(tagSize * 0.8), keys[2])
	end
	Button.show(nil, "")
	Button.showDrop(false)
	Button.time(nil)
end

-- action nil — предлагать нечего, кнопки нет.
function Button.show(action: string?, text: string, urgent: boolean?)
	local f = main
	if not f then
		return
	end
	f.holder.Visible = action ~= nil
	if label then
		label.Visible = action ~= nil
		label.Text = text
	end
	if action then
		setIcon(f, action)
	end
	f.calm.Visible = not urgent
	f.urgent.Visible = urgent == true
	urgentNow = urgent == true
end

function Button.showDrop(on: boolean)
	if small then
		small.holder.Visible = on
	end
end

-- Полоса вокруг кнопки. Срок: сгорает от 1 до 0. Дело, которое держат (gain): растёт от 0 до 1. nil — нет полосы.
function Button.time(share: number?, gain: boolean?)
	local band, back = ring, ringBack
	if not band or not back then
		return
	end
	local k = math.clamp(share or 0, 0, 1)
	local on = k > 0.02
	band.Visible, back.Visible = on, on
	if on then
		band.Color3 = if gain then Ink.color.gold else Ink.color.rust
		local c = ringSize / 2
		Ink.setLine(back, Shape.arc(c, c, c - ringSize * 0.055, 0, math.pi * 2 * k + 0.03))
		Ink.setLine(band, Shape.arc(c, c, c - ringSize * 0.055, 0, math.pi * 2 * k))
	end
end

function Button.press(down: boolean, drop: boolean?)
	local f = if drop then small else main
	if f then
		f.down = down
	end
end

-- Нажатая проседает, срочная подпрыгивает.
function Button.step(now: number)
	for _, f in { main, small } do
		if f then
			local hop = if f == main and urgentNow and not Stage.calm() then math.abs(math.sin(now * 8)) * 6 else 0
			f.body.Position = UDim2.fromOffset(0, if f.down then SINK else -math.round(hop))
		end
	end
end

-- На итоге роль большой кнопки играет «Ещё раз». nil — снова обычная.
function Button.replace(hit: TextButton?)
	standIn = hit
end

-- Зоны нажатия: большая и маленькая. nil — кнопки сейчас нет на экране.
function Button.hits(): (TextButton?, TextButton?)
	local function shown(f: Face?): TextButton?
		return if f and f.holder.Visible then f.hit else nil
	end
	return standIn or shown(main), shown(small)
end

return Button
