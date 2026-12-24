--!strict
-- Где что стоит на крыше. Всё, кроме plot и ring, отдаёт места относительно участка: умножь Places.plot(i) на них.
-- У мест под вещи +Z — лицо вещи (как у моделей). Участок и персонажи смотрят по -Z, как принято в Roblox.
export type Slot = { floor: number, kind: string, n: number }

local Places = {}
local rad = math.rad

Places.PLOTS = 8
Places.FLOOR = Vector3.new(26, 11, 16) -- этаж: ширина X, высота, глубина Z
Places.FLOORS = 6
Places.LOW = 0.4 -- пол первого этажа над крышей
Places.ROOF = Vector3.new(192, 0, 176) -- размер крыши
Places.PAD = 26 -- радиус площадки
Places.RING = Vector3.new(24, 0, 14)
Places.ROW = 68 -- на столько ряды баз отстоят от середины

local XS = { -60, -20, 20, 60 }

-- Участок: середина пола первого этажа, -Z к центру крыши. 1–4 на стороне +Z, 5–8 напротив.
function Places.plot(i: number): CFrame
	local side = if i <= 4 then 1 else -1
	local x = XS[(i - 1) % 4 + 1]
	return CFrame.new(x, Places.LOW, side * Places.ROW) * CFrame.Angles(0, if side == 1 then 0 else math.pi, 0)
end

-- Кольцо для боя: середина настила. Бойцы стоят вдоль X, основная камера смотрит с +Z (от базы). 0 — площадка.
function Places.ring(i: number): CFrame
	if i == 0 then
		return CFrame.new(0, 1.2, 0)
	end
	return Places.plot(i) * CFrame.new(0, 0.2, -21)
end

-- Сколько стадов в единице боя: поле боя ±6,2 на ±1,9.
function Places.unit(i: number): number
	return if i == 0 then 3 else 1.6
end

function Places.floor(floor: number): CFrame
	return CFrame.new(0, (floor - 1) * Places.FLOOR.Y, 0)
end

-- Сколько мест этого вида на этаже.
function Places.count(floor: number, kind: string): number
	if floor < 1 or floor > Places.FLOORS then
		return 0
	end
	return if kind == "compute" then (if floor == 1 then 4 else 6) elseif kind == "decor" then 3 elseif kind == "cool" or kind == "power" then 1 else 0
end

local BACK, LEFT, RIGHT = CFrame.Angles(0, math.pi, 0), CFrame.Angles(0, rad(90), 0), CFrame.Angles(0, rad(-90), 0)
local GROUND = { compute = { -6.6, -2.4, 1.8, 6 }, power = -10.4, cool = 10.4 } -- всё у задней стены: слева занимает верстак
local UPPER = { compute = { -10.2, -6, -1.8, 2.4, 6.6 }, last = 2.2, power = -1.8, cool = -5.4 }
local DECOR = { 1.8, -2.2, -6 } -- вдоль правой стены

-- Место под вещь относительно участка: середина опоры на полу.
function Places.slot(floor: number, kind: string, n: number): CFrame
	assert(n >= 1 and n <= Places.count(floor, kind), `нет места {floor}-{kind}-{n}`)
	local at: CFrame
	if kind == "decor" then
		at = CFrame.new(10.7, 0, DECOR[n]) * RIGHT
	elseif floor == 1 then
		local x = if kind == "compute" then GROUND.compute[n] elseif kind == "power" then GROUND.power else GROUND.cool
		at = CFrame.new(x, 0, 6) * BACK
	elseif kind == "compute" and n <= 5 then
		at = CFrame.new(UPPER.compute[n], 0, 6) * BACK
	else
		at = CFrame.new(-10.9, 0, if kind == "compute" then UPPER.last elseif kind == "power" then UPPER.power else UPPER.cool) * LEFT
	end
	return Places.floor(floor) * at
end

-- Как украшение висит на своём месте: floor, wall (плакат, неон), ceiling (шар), rug (ковёр посреди этажа).
function Places.mount(slot: CFrame, mount: string): CFrame
	if mount == "wall" then
		return slot * CFrame.new(0, 5.4, -1.75)
	elseif mount == "ceiling" then
		return slot * CFrame.new(0, 10, 3.4)
	elseif mount == "rug" then
		return slot * CFrame.new(0, 0, 7.5)
	end
	return slot
end

function Places.slotId(floor: number, kind: string, n: number): string
	return `{floor}-{kind}-{n}`
end

function Places.parse(id: string): Slot?
	local parts = id:split("-")
	local floor, n = tonumber(parts[1]), tonumber(parts[3])
	if #parts ~= 3 or not floor or not n or floor % 1 ~= 0 or n % 1 ~= 0 then
		return nil
	end
	local s = { floor = floor, kind = parts[2], n = n }
	return if s.n >= 1 and s.n <= Places.count(s.floor, s.kind) then s else nil
end

-- Все места базы такой высоты по порядку покупки.
function Places.slots(floors: number): { string }
	local out = {}
	for f = 1, math.min(floors, Places.FLOORS) do
		for _, kind in { "compute", "power", "cool", "decor" } do
			for n = 1, Places.count(f, kind) do
				table.insert(out, Places.slotId(f, kind, n))
			end
		end
	end
	return out
end

-- Верстак с главным компьютером: у левой стены, лицом в комнату.
function Places.desk(): CFrame
	return CFrame.new(-11, 0, -1.7) * LEFT
end
-- Пять ядер на полке над верстаком.
function Places.core(n: number): CFrame
	return Places.desk() * CFrame.new((n - 3) * 1.65, 7.35, -0.7)
end

-- Остальное у базы. Имена: spawn — где появляется хозяин; terminal, cage, chest, board, guard; drop — куда дрон ставит коробку;
-- night — силуэт под тканью; birth — где боец вылезает из компьютера.
local SPOTS: { [string]: CFrame } = {
	spawn = CFrame.new(1.5, 3, -4.5) * CFrame.Angles(0, rad(110), 0),
	terminal = CFrame.new(-15.8, -Places.LOW, -7.6) * BACK,
	cage = CFrame.new(-17.6, -Places.LOW, 0.4) * BACK,
	chest = CFrame.new(-20, -Places.LOW, -7) * CFrame.Angles(0, rad(160), 0),
	board = CFrame.new(-12.4, 6.2, 4.6) * LEFT,
	guard = CFrame.new(9.5, -Places.LOW, -10.6) * BACK,
	drop = CFrame.new(-7.5, -Places.LOW, -11.4) * BACK,
	night = CFrame.new(3.2, 0, -0.6) * BACK,
	birth = CFrame.new(-4.4, 0, -1.7) * LEFT,
}
function Places.spot(name: string): CFrame
	return SPOTS[name] or error(`нет места {name}`)
end

-- Двор: места в мире, лицом (+Z) к игрокам. Где сегодня торговец — Yard.dealer.
Places.dealers = { -- за вентиляцией, в пустом лифте, под вывеской, за большим экраном, у бельевой верёвки, за углом базы
	CFrame.new(71, 0, 31) * RIGHT,
	CFrame.new(-88.5, 0.3, 0) * LEFT,
	CFrame.new(82, 0, -8) * RIGHT,
	CFrame.new(-59, 0, 13) * RIGHT,
	CFrame.new(-84, 0, -32) * LEFT,
	CFrame.new(86, 0, -46) * RIGHT,
}
Places.lift = CFrame.new(-79, 3, 0) * CFrame.Angles(0, rad(-90), 0) -- сюда выходят из лифта, если своего участка ещё нет
Places.vip = CFrame.new(39.5, 3, 0) * CFrame.Angles(0, rad(90), 0) -- помост для золотых: лицом (-Z) к площадке

-- Зрители вокруг площадки: n с нуля, четыре трибуны по диагоналям, ряды выше к краю.
Places.SEATS = 48
function Places.seat(n: number): CFrame
	n = n % Places.SEATS
	local stand, k = n % 4, n // 4
	local row, col = k // 6, k % 6
	local a = rad(45 + stand * 90 + (col - 2.5) * 8.5)
	local r = 31 + row * 3
	return CFrame.new(math.cos(a) * r, 1.5 + row * 1.5, math.sin(a) * r) * CFrame.Angles(0, math.pi / 2 - a, 0)
end

return Places
