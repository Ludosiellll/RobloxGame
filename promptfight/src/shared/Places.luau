--!strict
-- Где что стоит на столе. Стол огромный, игрок ростом с клавишу. Верх стола — y = 0.
export type Key = { x: number, z: number, w: number, ch: string, hue: string }
export type Place = { at: CFrame, unit: number, size: number }

local Places = {}

Places.DESK = Vector3.new(380, 6, 290)
Places.BASES = 8
Places.KEY = 1.18 -- шаг клавиши в единицах боя
Places.LIFT = 1.12 -- верх клавиш над столом

-- Арена: центр клавиатуры на верху клавиш, +Z — к зрителю. 0 — большая клавиатура, 1–8 — ноутбуки игроков.
local list: { [number]: Place } = { [0] = { at = CFrame.new(0, Places.LIFT * 5, 0), unit = 5, size = 0 } }
for i, deg in { -20, 20, -55, 55, -90, 90, -122, 122 } do
	local a = math.rad(deg)
	local x, z = math.sin(a) * 128, math.cos(a) * 98
	-- экран спиной наружу: с середины стола видны все бои сразу
	list[i] = { at = CFrame.new(x, Places.LIFT * 2.2, z) * CFrame.Angles(0, a + math.pi, 0), unit = 2.2, size = 1 }
end
Places.list = list

-- точка боя → точка мира
function Places.point(place: Place, x: number, y: number, z: number): Vector3
	return place.at * (Vector3.new(x, y, z) * place.unit)
end

-- где появляется хозяин ноутбука: перед ним, лицом к экрану
function Places.spawn(i: number): CFrame
	local p = list[i]
	local at = Places.point(p, 0, -Places.LIFT, 7.2)
	return CFrame.lookAt(at + Vector3.new(0, 4, 0), Vector3.new(p.at.X, at.Y + 4, p.at.Z))
end

local ROWS = { "1234567890-=<", "QWERTYUIOP[]\\", "ASDFGHJKL;'~", "^ZXCVBNM,./^", "" }
local keys: { Key } = {}
for r, row in ROWS do
	local chars, widths = {}, {}
	for c in row:gmatch(".") do
		table.insert(chars, c)
		table.insert(widths, 1)
	end
	if r == 3 then
		widths[12] = 2
	elseif r == 4 then
		widths[1], widths[12] = 1.5, 1.5
	elseif r == 5 then
		chars, widths = { "esc", "ctrl", "alt", " ", "alt", "fn", "ctrl" }, { 1.2, 1.2, 1.2, 5.8, 1.2, 1.2, 1.2 }
	end
	local x = -13 * Places.KEY / 2
	for i, ch in chars do
		local w = widths[i] * Places.KEY
		local hue = if ch == "esc" or ch == "~" then "hot" elseif #ch > 1 or ch == "<" or ch == "^" or ch == "\\" then "soft" else "plain"
		table.insert(keys, { x = x + w / 2, z = (r - 3) * Places.KEY, w = w, ch = if ch == "~" then "enter" elseif ch == "<" then "del" elseif ch == "^" then "shift" else ch, hue = hue })
		x += w
	end
end
Places.keys = keys

return Places
