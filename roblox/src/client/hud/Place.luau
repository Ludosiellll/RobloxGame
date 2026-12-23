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
	frame = nil :: Vector2?, -- размер этого окна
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

-- Полоса для знаков в мире, в точках всего экрана: ниже верхнего ряда и выше кнопки с подписью.
function Place.bands(s: Screen, viewHeight: number): (number, number)
	local _, y = Place.action(s)
	local top = viewHeight - s.h
	return top + 58 * s.unit, top + y - 62 * s.unit
end

-- Стрелка к цели: середина и поворот (0 — вниз, дальше против часовой). x, y — цель на экране, front — перед глазами ли она,
-- dx, dy — в какую сторону цель от взгляда: вправо и вверх. Цель под верхним рядом показываем снизу, за краем — от края.
function Place.arrow(x: number, y: number, front: boolean, dx: number, dy: number, w: number, h: number, under: number, above: number, box: number): (number, number, number)
	local side = box * 0.9
	if front and x >= side and x <= w - side and y > 0 and y < h - 30 then
		if y > under + box * 0.6 then
			return x, y - box * 0.55, 0
		end
		return x, math.max(y, under) + box * 0.55, math.pi
	end
	if not front then
		dy = -math.abs(dy) - math.abs(dx) * 0.3 -- за спиной: вниз и в ту сторону, куда ближе повернуться
	end
	local len = math.max(1e-3, math.sqrt(dx * dx + dy * dy))
	dx, dy = dx / len, -dy / len
	local cx, cy = w / 2, (under + above) / 2
	-- у края, но рядом со счётом добычи и часами, а не поверх них
	local wide, tall = cx - box * 1.95, math.max(0, (above - under - box) / 2)
	return cx + math.clamp(dx * wide * 1.3, -wide, wide), cy + math.clamp(dy * wide * 1.3, -tall, tall), math.atan2(dx, dy)
end

return Place
