--!strict
-- Геометрия рисунка: контуры из строк, как в SVG, живая линия и заливка полосками. Без обращений к Roblox.
-- Линия — плоский список чисел x1, y1, x2, y2…

export type Line = { number }
export type Contour = { points: Line, closed: boolean }
export type Span = { number } -- x0, x1, x0, x1… по возрастанию
export type Strip = { x: number, y: number, w: number, h: number }

local Shape = {}

local CURVE_STEPS = 10
Shape.maxPoints = 48 -- у Path2D предел 50 точек

local function bezier(out: Line, x0: number, y0: number, x1: number, y1: number, x2: number, y2: number, x3: number, y3: number)
	for i = 1, CURVE_STEPS do
		local t = i / CURVE_STEPS
		local u = 1 - t
		local a, b, c, d = u * u * u, 3 * u * u * t, 3 * u * t * t, t * t * t
		table.insert(out, a * x0 + b * x1 + c * x2 + d * x3)
		table.insert(out, a * y0 + b * y1 + c * y2 + d * y3)
	end
end

-- Понимает M L C Q Z с абсолютными координатами.
function Shape.parse(d: string): { Contour }
	local contours: { Contour } = {}
	local current: Contour? = nil
	for command, body in d:gmatch("([MLCQZ])([^MLCQZ]*)") do
		local n: { number } = {}
		for word in (body :: string):gmatch("[%-%d%.]+") do
			table.insert(n, tonumber(word) :: number)
		end
		if command == "M" then
			current = { points = { n[1], n[2] }, closed = false }
			table.insert(contours, current :: Contour)
			continue
		end
		local shape = assert(current, "path must start with M")
		local p = shape.points
		if command == "Z" then
			shape.closed = true
		elseif command == "L" then
			for i = 1, #n, 2 do
				table.insert(p, n[i])
				table.insert(p, n[i + 1])
			end
		elseif command == "C" then
			for i = 1, #n, 6 do
				bezier(p, p[#p - 1], p[#p], n[i], n[i + 1], n[i + 2], n[i + 3], n[i + 4], n[i + 5])
			end
		else
			for i = 1, #n, 4 do
				local x0, y0 = p[#p - 1], p[#p]
				local cx, cy, x1, y1 = n[i], n[i + 1], n[i + 2], n[i + 3]
				bezier(p, x0, y0, x0 + (cx - x0) * 2 / 3, y0 + (cy - y0) * 2 / 3, x1 + (cx - x1) * 2 / 3, y1 + (cy - y1) * 2 / 3, x1, y1)
			end
		end
	end
	return contours
end

function Shape.ellipse(cx: number, cy: number, rx: number, ry: number): Contour
	local points = {}
	for i = 0, 35 do
		local a = i / 36 * math.pi * 2
		table.insert(points, cx + math.cos(a) * rx)
		table.insert(points, cy + math.sin(a) * ry)
	end
	return { points = points, closed = true }
end

-- Дуга: углы в радианах от «12 часов» по ходу стрелки.
function Shape.arc(cx: number, cy: number, r: number, from: number, to: number): Line
	local steps = math.clamp(math.ceil(math.abs(to - from) / 0.2), 2, 40)
	local out = {}
	for i = 0, steps do
		local a = from + (to - from) * i / steps
		table.insert(out, cx + math.sin(a) * r)
		table.insert(out, cy - math.cos(a) * r)
	end
	return out
end

function Shape.transform(line: Line, scale: number, dx: number, dy: number): Line
	local out: Line = {}
	for i = 1, #line, 2 do
		out[i] = line[i] * scale + dx
		out[i + 1] = line[i + 1] * scale + dy
	end
	return out
end

function Shape.length(line: Line): number
	local sum = 0
	for i = 3, #line, 2 do
		sum += math.sqrt((line[i] - line[i - 2]) ^ 2 + (line[i + 1] - line[i - 1]) ^ 2)
	end
	return sum
end

-- Точки через равные промежутки. Замкнутая линия возвращается без повтора первой точки.
function Shape.resample(line: Line, closed: boolean, step: number): Line
	local src = line
	if closed then
		src = table.clone(line)
		table.insert(src, line[1])
		table.insert(src, line[2])
	end
	local total = Shape.length(src)
	local count = math.max(if closed then 4 else 1, math.round(total / step))
	local gap = total / count
	local out: Line = { src[1], src[2] }
	local walked, want = 0, gap
	for i = 3, #src, 2 do
		local x0, y0, x1, y1 = src[i - 2], src[i - 1], src[i], src[i + 1]
		local len = math.sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2)
		while len > 0 and want <= walked + len + 1e-6 and #out / 2 < count do
			local k = (want - walked) / len
			table.insert(out, x0 + (x1 - x0) * k)
			table.insert(out, y0 + (y1 - y0) * k)
			want += gap
		end
		walked += len
	end
	if not closed then
		table.insert(out, src[#src - 1])
		table.insert(out, src[#src])
	end
	return out
end

-- Смягчить углы: Path2D плохо рисует острые повороты.
function Shape.soften(line: Line, closed: boolean, passes: number): Line
	local n = #line // 2
	local p = line
	for _ = 1, passes do
		local q = table.clone(p)
		for i = 1, n do
			if not closed and (i == 1 or i == n) then
				continue
			end
			local a, b = (i - 2) % n + 1, i % n + 1
			q[i * 2 - 1] = (p[a * 2 - 1] + 2 * p[i * 2 - 1] + p[b * 2 - 1]) / 4
			q[i * 2] = (p[a * 2] + 2 * p[i * 2] + p[b * 2]) / 4
		end
		p = q
	end
	return p
end

local function simplify(line: Line, tolerance: number): Line
	local n = #line // 2
	local keep: { [number]: boolean } = { [1] = true, [n] = true }
	local stack = { { 1, n } }
	while #stack > 0 do
		local range = table.remove(stack) :: { number }
		local a, b = range[1], range[2]
		local ax, ay = line[a * 2 - 1], line[a * 2]
		local dx, dy = line[b * 2 - 1] - ax, line[b * 2] - ay
		local len = math.sqrt(dx * dx + dy * dy)
		local worst, at = tolerance, 0
		for i = a + 1, b - 1 do
			local px, py = line[i * 2 - 1] - ax, line[i * 2] - ay
			local off = if len < 1e-6 then math.sqrt(px * px + py * py) else math.abs(px * dy - py * dx) / len
			if off > worst then
				worst, at = off, i
			end
		end
		if at > 0 then
			keep[at] = true
			table.insert(stack, { a, at })
			table.insert(stack, { at, b })
		end
	end
	local out = {}
	for i = 1, n do
		if keep[i] then
			table.insert(out, line[i * 2 - 1])
			table.insert(out, line[i * 2])
		end
	end
	return out
end

-- Убрать лишние точки, но не больше предела Path2D.
function Shape.thin(line: Line): Line
	local tolerance = 0.12
	local out = simplify(line, tolerance)
	while #out // 2 > Shape.maxPoints do
		tolerance *= 1.5
		out = simplify(line, tolerance)
	end
	return out
end

-- Сдвинуть каждую точку по нормали. push получает нормаль наружу (для контура, обходимого по часовой) и путь s.
function Shape.offset(line: Line, closed: boolean, push: (nx: number, ny: number, s: number) -> number): Line
	local n = #line // 2
	local out: Line = {}
	local s = 0
	for i = 1, n do
		local a = if closed then (i - 2) % n + 1 else math.max(1, i - 1)
		local b = if closed then i % n + 1 else math.min(n, i + 1)
		local dx, dy = line[b * 2 - 1] - line[a * 2 - 1], line[b * 2] - line[a * 2]
		local len = math.max(1e-6, math.sqrt(dx * dx + dy * dy))
		local nx, ny = dy / len, -dx / len
		local d = push(nx, ny, s)
		out[i * 2 - 1] = line[i * 2 - 1] + nx * d
		out[i * 2] = line[i * 2] + ny * d
		s += len / 2
	end
	return out
end

-- Площадь со знаком: больше нуля — обход по часовой на экране.
function Shape.area(line: Line): number
	local n = #line // 2
	local sum = 0
	for i = 1, n do
		local j = i % n + 1
		sum += line[i * 2 - 1] * line[j * 2] - line[j * 2 - 1] * line[i * 2]
	end
	return sum / 2
end

-- Дрожь руки: медленная волна меньше полупикселя.
local function wobble(s: number, seed: number): number
	return 0.3 * math.sin(s * 0.09 + seed) + 0.2 * math.sin(s * 0.21 + seed * 2.3)
end

-- Контур пером: первая линия ровная, вторая уходит наружу снизу справа, поэтому линия там толще.
-- Возвращает пары {толщина, линия}; у замкнутого контура конец заходит на начало, чтобы не было шва.
function Shape.ink(line: Line, closed: boolean, width: number, seed: number): { { width: number, points: Line } }
	local p = Shape.soften(Shape.resample(line, closed, 2), closed, if closed then 3 else 2)
	if not closed then
		-- открытая линия сходит на нет: тонкая во всю длину и толстая посередине
		local n = #p // 2
		local full = Shape.offset(p, false, function(_, _, s)
			return wobble(s, seed)
		end)
		local a, b = math.max(1, math.floor(n * 0.16)), math.min(n, math.ceil(n * 0.74))
		local middle = {}
		for i = a * 2 - 1, b * 2 do
			table.insert(middle, full[i])
		end
		local out = { { width = math.max(1, width * 0.55), points = Shape.thin(full) } }
		if #middle >= 4 and width > 1.4 then
			table.insert(out, { width = width, points = Shape.thin(middle) })
		end
		return out
	end
	local turn = if Shape.area(p) > 0 then 1 else -1
	local function closeUp(l: Line): Line
		local copy = table.clone(l)
		for i = 1, 6 do
			table.insert(copy, l[i])
		end
		return Shape.thin(copy)
	end
	local thin = width * 0.62
	local first = Shape.offset(p, true, function(_, _, s)
		return wobble(s, seed)
	end)
	local second = Shape.offset(p, true, function(nx, ny, s)
		local heavy = math.max(0, (nx * 0.55 + ny * 0.83) * turn)
		return wobble(s, seed) + turn * width * 0.56 * heavy
	end)
	return { { width = thin, points = closeUp(first) }, { width = thin, points = closeUp(second) } }
end

-- Где горизонталь y пересекает контур (правило чёт-нечет).
function Shape.spans(lines: { Line }, y: number): Span
	local xs = {}
	for _, line in lines do
		local n = #line // 2
		for i = 1, n do
			local j = i % n + 1
			local y0, y1 = line[i * 2], line[j * 2]
			if (y0 <= y) ~= (y1 <= y) then
				local x0, x1 = line[i * 2 - 1], line[j * 2 - 1]
				table.insert(xs, x0 + (x1 - x0) * (y - y0) / (y1 - y0))
			end
		end
	end
	table.sort(xs)
	return xs
end

-- Что осталось от a без b.
function Shape.minus(a: Span, b: Span): Span
	local out = {}
	local function inside(s: Span, x: number): boolean
		local hit = false
		for _, v in s do
			if v <= x then
				hit = not hit
			end
		end
		return hit
	end
	local cuts = table.clone(a)
	table.move(b, 1, #b, #cuts + 1, cuts)
	table.sort(cuts)
	for i = 1, #cuts - 1 do
		local x0, x1 = cuts[i], cuts[i + 1]
		local mid = (x0 + x1) / 2
		if x1 > x0 and inside(a, mid) and not inside(b, mid) then
			if #out > 0 and out[#out] == x0 then
				out[#out] = x1
			else
				table.insert(out, x0)
				table.insert(out, x1)
			end
		end
	end
	return out
end

-- Заливка целыми пикселями: полоски высотой row, одинаковые соседние слиты в одну.
function Shape.strips(top: number, bottom: number, row: number, spansAt: (y: number) -> Span): { Strip }
	local out: { Strip } = {}
	local open: { Strip } = {}
	local y = math.floor(top)
	while y < bottom do
		local spans = spansAt(y + row / 2)
		local now: { Strip } = {}
		for i = 1, #spans - 1, 2 do
			local x0, x1 = math.round(spans[i]), math.round(spans[i + 1])
			if x1 > x0 then
				local grown: Strip? = nil
				for _, s in open do
					if s.x == x0 and s.w == x1 - x0 then
						grown = s
					end
				end
				if grown then
					(grown :: Strip).h += row
					table.insert(now, grown :: Strip)
				else
					local s = { x = x0, y = y, w = x1 - x0, h = row }
					table.insert(out, s)
					table.insert(now, s)
				end
			end
		end
		open = now
		y += row
	end
	return out
end

function Shape.bounds(line: Line): (number, number, number, number)
	local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
	for i = 1, #line, 2 do
		local x, y = line[i], line[i + 1]
		x0, x1 = math.min(x0, x), math.max(x1, x)
		y0, y1 = math.min(y0, y), math.max(y1, y)
	end
	return x0, y0, x1, y1
end

-- Куски линии, лежащие внутри контуров: граница тени поверх заливки.
function Shape.inside(line: Line, within: { Line }): { Line }
	local runs: { Line } = {}
	local run: Line = {}
	local n = #line // 2
	for i = 1, n + 1 do
		local k = (i - 1) % n + 1
		local x, y = line[k * 2 - 1], line[k * 2]
		local hit = false
		for _, v in Shape.spans(within, y) do
			if v <= x then
				hit = not hit
			end
		end
		if hit then
			table.insert(run, x)
			table.insert(run, y)
		end
		if not hit or i == n + 1 then
			if #run >= 6 then
				table.insert(runs, run)
			end
			run = {}
		end
	end
	return runs
end

return Shape
