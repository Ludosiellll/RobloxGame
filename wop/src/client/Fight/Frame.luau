--!strict
-- Где поставить камеру, чтобы нужные точки попали в свободную от кнопок часть кадра. Чистый расчёт, проверяется тестом.
export type Box = { l: number, r: number, b: number, t: number } -- от -1 до 1: левый, правый, нижний и верхний край места под бойцов
local Frame = {}

-- az — поворот вокруг бойцов (0 — с +Z), el — подъём; fov — вертикальный, градусы; aspect — ширина к высоте.
-- Возвращает место камеры, куда она смотрит, и расстояние.
function Frame.fit(points: { Vector3 }, az: number, el: number, fov: number, aspect: number, box: Box): (CFrame, number)
	local turn = CFrame.Angles(0, az, 0) * CFrame.Angles(-el, 0, 0) -- камера Roblox смотрит в -Z, стоит на +Z
	local mid = Vector3.zero
	for _, p in points do
		mid += p / #points
	end
	local ty = math.tan(math.rad(fov) / 2)
	local tx = ty * aspect
	local dist, x, y = 1, 0, 0
	-- крайние точки по каждой стороне рамки: x = (l + tx·край)·глубина. Пара встречных сторон даёт расстояние и сдвиг.
	local function solve(axis: Vector3, back: Vector3, t: number, lo: number, hi: number): (number, number)
		local a, b = -math.huge, -math.huge -- a: нужно не выйти за верхний край, b: за нижний
		for _, p in points do
			local q = p - mid
			local s, z = q:Dot(axis), q:Dot(back)
			a = math.max(a, s + z * t * hi) -- s - c <= t·hi·(d - z)
			b = math.max(b, -s - z * t * lo) -- -(s - c) <= -t·lo·(d - z)
		end
		local d = (a + b) / (t * (hi - lo))
		return d, a - t * hi * d
	end
	local right, up, back = turn.RightVector, turn.UpVector, -turn.LookVector
	local dx, cx = solve(right, back, tx, box.l, box.r)
	local dy, cy = solve(up, back, ty, box.b, box.t)
	dist = math.max(dx, dy, 2)
	-- у той оси, где есть запас, ставим точки посередине рамки
	local function centre(axis: Vector3, t: number, lo: number, hi: number): number
		local top, low = -math.huge, math.huge
		for _, p in points do
			local q = p - mid
			local depth = dist - q:Dot(back)
			top = math.max(top, q:Dot(axis) - t * hi * depth)
			low = math.min(low, q:Dot(axis) - t * lo * depth)
		end
		return (top + low) / 2
	end
	x = if dx >= dist - 1e-4 then cx else centre(right, tx, box.l, box.r)
	y = if dy >= dist - 1e-4 then cy else centre(up, ty, box.b, box.t)
	return turn + (mid + right * x + up * y + back * dist), dist
end

-- точка в кадре: от -1 до 1 по обеим осям, третье — глубина
function Frame.project(cam: CFrame, fov: number, aspect: number, p: Vector3): Vector3
	local q = cam:PointToObjectSpace(p)
	local ty = math.tan(math.rad(fov) / 2)
	return Vector3.new(q.X / (-q.Z * ty * aspect), q.Y / (-q.Z * ty), -q.Z)
end

return Frame
