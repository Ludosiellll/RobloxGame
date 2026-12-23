--!strict
-- Где что лежит на экране: размеры под пальцы, отступы от прыжка и джойстика Roblox. Без обращений к Roblox.

export type Screen = {
	w: number, -- безопасная область: без верхней полосы, вырезов и домашней черты
	h: number,
	unit: number, -- во сколько раз всё крупнее, чем на телефоне
	touch: boolean,
	jump: { number }?, -- измеренная кнопка прыжка: x, y, сторона
}

local Place = {
	window = nil :: Vector2?, -- середина окна снимка на итоге, в точках экрана: туда Camera ставит команду
}

local GAP = 22 -- между прыжком и кнопкой помещается и полоса вокруг неё
local BUTTON = 92 -- большая кнопка на телефоне

function Place.unit(w: number, h: number): number
	return math.clamp(1 + (math.min(w, h) - 390) * 0.0009, 1, 1.45)
end

-- Прыжок рисует сам Roblox. Числа из его TouchJump: на низком экране 70, на высоком 120.
function Place.jump(w: number, h: number): (number, number, number)
	local size = if math.min(w, h) <= 500 then 70 else 120
	return w - size * 1.5 + 10, if size == 70 then h - size - 20 else h - size * 1.75, size
end

-- Левый верхний угол и сторона большой кнопки. На телефоне слева от прыжка, с клавиатурой снизу посередине.
function Place.action(s: Screen): (number, number, number)
	local size = math.round(BUTTON * s.unit)
	if s.touch then
		local jx, jy, js = Place.jump(s.w, s.h)
		if s.jump then
			jx, jy, js = s.jump[1], s.jump[2], s.jump[3]
		end
		return math.round(jx - GAP * s.unit) - size, math.min(jy + js - size, s.h - size - 12), size
	end
	return math.round((s.w - size) / 2), s.h - size - math.round(34 * s.unit), size
end

-- Маленькая кнопка «Выпустить»: рядом с большой, но не под тем же пальцем.
function Place.drop(s: Screen): (number, number, number)
	local x, y, size = Place.action(s)
	local small = math.round(56 * s.unit)
	return if s.touch then x - small - 12 else x + size + 26, y + size - small, small
end

return Place
