--!strict
-- Езда верхом: чертёж верхового зверя или вещи вливается в чертёж наездника. Узлы верхового зовутся «m:имя» и двигаются своей позой,
-- наездник привязан к седлу. f.mount — слово вещи (Ride.list), id существительного или готовый боец-таблица. Позы пары считает client/Ride.
local Kit = require("../data/Kit") :: { [string]: any }
local Nouns = require("../data/Nouns") :: { any }
local V = Vector3.new
local rad = math.rad

local Ride = {}
Ride.CAP = 42 -- 1,4 от 30 деталей обычного бойца
Ride.PRE = "m:"
local TRIS = 36000

-- mesh — { деталь, узел, место, масштаб }; wheels — { x, y, z, масштаб, деталь }; seat, hands, feet — в мерках вещи; hover — висит над землёй
-- how: sit верхом, stand стоя, side боком на доске, lotus по-турецки
local THING: { [string]: any } = {
	scooter = { how = "stand", mesh = { { "rd_scooter", "body" } }, wheels = { { 0, 0.16, 0.71, 0.37 }, { 0, 0.16, -0.66, 0.37 } }, seat = V(0, 0.325, -0.1), hands = V(0.42, 1.46, 0.46), color = "#e4392b" },
	skate = { how = "side", mesh = { { "cr_board", "body" } }, wheels = {}, seat = V(0, 0.24, 0), color = "#ff7a2b" },
	bike = { how = "sit", mesh = { { "rd_bike", "body" } }, wheels = { { 0, 0.42, 0.72, 0.95 }, { 0, 0.42, -0.7, 0.95 } }, pedals = V(0, 0.42, -0.06), seat = V(0, 1.03, -0.3), hands = V(0.44, 1.16, 0.22), k = 0.92, color = "#2f9be0" },
	moto = { how = "sit", mesh = { { "rd_moto", "body" } }, wheels = { { 0, 0.4, 0.86, 1, "rd_tire" }, { 0, 0.4, -0.82, 1.05, "rd_tire" } }, seat = V(0, 0.92, -0.3), hands = V(0.5, 1.2, 0.2), feet = V(0.34, 0.42, 0.2), color = "#c8302a" },
	car = { how = "sit", mesh = { { "rd_car", "body" } }, wheels = { { 0.68, 0.3, 0.8, 0.78, "rd_tire" }, { -0.68, 0.3, 0.8, 0.78, "rd_tire" }, { 0.68, 0.3, -0.82, 0.78, "rd_tire" }, { -0.68, 0.3, -0.82, 0.78, "rd_tire" } }, seat = V(0, 0.52, -0.14), hands = V(0.14, 0.9, 0.22), feet = V(0.16, 0.42, 0.5), inside = true, color = "#ffc52e" },
	carpet = { how = "lotus", mesh = { { "rd_carpet", "body" }, { "rd_carpetend", "front", CFrame.new(0, 0, 0.37) }, { "rd_carpetend", "back", CFrame.new(0, 0, -0.37) * CFrame.Angles(0, math.pi, 0) } }, wheels = {}, seat = V(0, 0.04, 0), hover = 0.6, k = 1.12, color = "#b3263a" },
	broom = { how = "sit", mesh = { { "broom", "body", nil, 1.35, CFrame.Angles(-math.pi / 2, 0, 0) } }, wheels = {}, seat = V(0, 0.04, -0.12), hands = V(0.05, 0.02, 0.62), feet = V(0.2, -0.5, -0.5), hover = 1, color = "#e0b04a" },
	rocket = { how = "sit", mesh = { { "rd_rocket", "body" }, { "rd_flame", "flame", CFrame.new(0, 0, -1.12) } }, wheels = {}, seat = V(0, 0.42, -0.16), hands = V(0.35, 0.64, 0.4), feet = V(0.42, -0.1, 0.16), hover = 0.72, color = "#e4392b" },
}
Ride.things = THING
-- существительные словаря, которые едут как вещь
local SAME: { [string]: string } = { ["самокат"] = "scooter", ["скейт"] = "skate", ["велосипед"] = "bike", ["мотоцикл"] = "moto", ["машин"] = "car", ["гоночн"] = "car", ["такси"] = "car", ["ковёр-самолёт"] = "carpet", ["метл"] = "broom", ["ракет"] = "rocket", ["подушк"] = "carpet" } -- слово «ковёр» в словаре ведёт на подушку
Ride.same = SAME

local NOUN: { [string]: any } = {}
for _, n in Nouns do
	NOUN[n.id] = n
end
local function fighter(m: any): any
	if type(m) == "table" then
		return m
	end
	local n = NOUN[m]
	return if n then { id = n.id, name = n.id, plan = n.plan, colors = n.colors, kit = n.kit, scale = n.scale, neck = n.neck, fly = n.fly, nowings = n.nowings, body = n.body, eyes = n.eyes, skin = if n.mon then n.colors[1] else nil } else nil
end
-- На чём едет боец: имя вещи или nil, если это существо.
function Ride.thing(f: any): string?
	local m = f.mount
	local id = if type(m) == "table" then m.id or m.name else m
	return if id == nil then nil elseif THING[id] then id else SAME[id]
end

local function slotted(name: string): string
	return (name:gsub("_l$", ""):gsub("_l_", "_"))
end

-- Вещь — такой же чертёж, только без лица: корень, корпус, колёса.
local function vehicle(Build: any, name: string, m: any): (any, any)
	local d = THING[name]
	local colors = if type(m) == "table" and m.colors then m.colors else { d.color, "#fbf7ee", "#2b2d34" }
	local B = Build.new({ plan = "machine", id = "", name = name, colors = colors, mat = if type(m) == "table" then m.mat else nil }, "machine")
	B.stuff = { a = "gloss", b = "gloss", c = "gloss" }
	Build.node(B, "body", "root", V(0, d.hover or 0, 0))
	local function put(mesh: string, node: number, k: number?, turn: CFrame?)
		if Kit[mesh] then
			Build.one(B, node, mesh, "a", { k = k, at = turn }, nil)
		end
		for _, s in Build.SUFFIX do
			if Kit[mesh .. s[1]] then
				Build.one(B, node, mesh .. s[1], s[2], { k = k, at = turn }, s[3])
			end
		end
	end
	for _, x in d.mesh do
		put(x[1], if x[2] == "body" then B.R.index.body else Build.node(B, x[2], "body", x[3] or CFrame.identity), x[4], x[5])
	end
	for _, w in d.wheels do
		put(w[5] or "rd_wheel", Build.node(B, "wheel", "root", V(w[1], w[2], w[3])), w[4])
	end
	if d.pedals then
		put("rd_pedals", Build.node(B, "pedals", "root", d.pedals))
	end
	return B.R, d
end

-- Седло существа: верх тела, а у двуногого — плечи.
local function saddle(M: any, long: boolean): (number, CFrame, number)
	local b = M.mounts.body
	local rest: { CFrame } = {}
	for i, n in M.nodes do -- ног здесь нет, а тело от поз не зависит
		rest[i] = if n.p == 0 then n.at else rest[n.p] * n.at
	end
	local size: Vector3 = if typeof(b.k) == "Vector3" then b.k else V(0.9, 0.9, 0.9) * b.k
	local node, at = b.node, rest[b.node] * b.cf
	local y, z = at.Y + size.Y * 0.44, at.Z
	if M.family == "biped" and M.mounts.top and not long then -- коротконогому на плечах лица не видно: едет на макушке
		node = M.mounts.top.node
		local n = rest[node] * M.mounts.top.cf
		y, z = n.Y - 0.06, n.Z
	elseif M.family == "biped" and M.mounts.neck then
		node = M.mounts.neck.node
		local n = rest[node] * M.mounts.neck.cf
		y, z = n.Y + 0.04, n.Z - 0.4
	elseif M.family == "serpent" and M.index.hip then -- за поднятой шеей
		node = M.index.hip
		y, z = rest[node].Y + 0.2, rest[node].Z - 0.34
	elseif M.family == "dragon" then
		y, z = at.Y + size.Y * 0.26, at.Z - size.Z * 0.3
	elseif M.family == "bird" then
		y, z = at.Y + size.Y * 0.4, at.Z - size.Z * 0.12
	elseif M.family == "machine" or M.family == "thing" then
		y = at.Y + size.Y * 0.44
	end
	return node, rest[node]:Inverse() * CFrame.new(at.X, y, z), size.X
end

-- Что видно хуже всего, уходит первым: веки, щёки, лишние рты, мелочь на теле верхового. Парные детали уходят вместе.
local function prune(R: any, from: number, inside: boolean, cap: number)
	local groups: { [string]: any } = {}
	local legs: { [number]: boolean } = {}
	if inside then
		for _, l in R.legs do
			legs[l.hip], legs[l.knee], legs[l.foot] = true, true, true
		end
	end
	for i = #R.pieces, 1, -1 do -- ног в машине не видно
		if legs[R.pieces[i].node] then
			table.remove(R.pieces, i)
		end
	end
	local keep: { [string]: boolean } = { grit = true, open = true, [R.rest or ""] = true }
	for _, q in R.pieces do
		local under, tag = q.node > from, q.tag :: string?
		local name = R.nodes[q.node].name:gsub("^m:", ""):gsub("[LR]$", "")
		local s = q.size
		local w = s.X * s.Y * s.Z / math.max(1e-4, math.min(s.X, s.Y, s.Z))
		if q.part:match("^rd_") or q.part:match("^broom") and under or name == "head" and q.tag ~= "blush" or q.part:match("^hd_") then
			w += 100
		elseif q.tag == "eye" then
			w += 60
		elseif q.tag == "gear" then
			w = if under then w * 2 else w * 3 + 0.35
		elseif name == "torso" then
			w = w * 2 + (if under then 0.2 else 1)
		elseif name == "hand" or name == "shin" or name == "ear" or name == "wing" then
			w = w * 2 + (if under then 0.25 else 0.6)
		elseif name == "neck" then -- без шеи голова оторвётся
			w += 2
		elseif name == "lid" or name == "low" then
			w = if under then 0 else 0.02 + w * 0.2
		elseif name == "brow" then
			w += if under then 0 else 0.3
		elseif q.tag == "blush" then
			w = 0
		elseif tag and tag:sub(1, 6) == "mouth:" then
			w = if keep[tag:sub(7)] then 0.5 else 0.01
		elseif name == "mouth" then
			w += 0.4
		end
		local key = (if under then "m " else "") .. name .. " " .. slotted(q.part)
		local g = groups[key] or { w = 0, n = 0, key = key }
		groups[key] = g
		g.w, g.n = g.w + w, g.n + 1
		q.group = g
	end
	local list = {}
	for _, g in groups do
		table.insert(list, g)
	end
	table.sort(list, function(a: any, b: any)
		local x, y = a.w / a.n, b.w / b.n
		return if x ~= y then x < y else a.key < b.key
	end)
	local n = #R.pieces
	for _, g in list do
		if n <= cap then
			break
		end
		g.gone = true
		n -= g.n
	end
	-- вес: сперва облегчённые копии у верхового, потом у наездника, потом снова лишнее вон
	local sum = 0
	local function tris(q: any): number
		return if Kit[q.part] then Kit[q.part].tris else 0
	end
	for _, q in R.pieces do
		sum += if q.group.gone then 0 else tris(q)
	end
	for _, under in { true, false } do
		for _, q in R.pieces do
			if sum > TRIS and not q.group.gone and (q.node > from) == under and Kit[q.part .. "_x"] then
				sum -= tris(q) - Kit[q.part .. "_x"].tris
				q.part ..= "_x"
			end
		end
	end
	for _, g in list do
		if sum > TRIS and not g.gone then
			g.gone = true
			for _, q in R.pieces do
				sum -= if q.group == g then tris(q) else 0
			end
		end
	end
	for i = #R.pieces, 1, -1 do
		local q = R.pieces[i]
		if q.group.gone then
			table.remove(R.pieces, i)
			local tag = q.tag
			if tag and tag:sub(1, 6) == "mouth:" then
				R.mouths[tag:sub(7)] = nil
			end
		end
		q.group = nil
	end
end

-- Руки наездника: углы плеча и локтя, при которых кулак ложится на руль или поводья. at — от седла.
local function reach(R: any, side: string, at: Vector3, lean: number): { number }?
	local arm, fore, hand = R.nodes[R.index["arm" .. side] or 0], R.nodes[R.index["fore" .. side] or 0], R.nodes[R.index["hand" .. side] or 0]
	local torso, hip = R.nodes[R.index.torso or 0], R.nodes[R.index.hip or 0]
	if not (arm and fore and hand and torso and hip) or arm.p ~= R.index.torso then
		return nil
	end
	local body = CFrame.new(torso.at.Position) * CFrame.Angles(lean, 0, 0)
	local d = body:PointToObjectSpace(at) - arm.at.Position
	local a, b = fore.at.Position.Magnitude, hand.at.Position.Magnitude + 0.1
	local out = if side == "R" then 1 else -1
	local flat = math.sqrt(d.Y * d.Y + d.Z * d.Z)
	local far = math.clamp(d.Magnitude, math.abs(a - b) + 0.05, (a + b) * 0.985)
	local up = math.acos(math.clamp((a * a + far * far - b * b) / (2 * a * far), -1, 1))
	local down = math.acos(math.clamp((b * b + far * far - a * a) / (2 * b * far), -1, 1))
	local pitch = math.atan2(d.Z, -d.Y)
	return { math.deg(-(pitch - up)), 0, math.deg(math.atan2(d.X, flat)) + out * 3, math.deg(-(up + down)) }
end

function Ride.join(Build: any, R: any, f: any, make: (any) -> any): any
	local name = Ride.thing(f)
	local M: any, d: any, k: number
	local mine: number = f.scale or 1
	if name then
		M, d = vehicle(Build, name, f.mount)
		k = math.clamp(R.height * (if R.family == "beast" then 1.2 else 1) / 2.35, 0.8, 1.2) * (d.k or 1)
	else
		local who = fighter(f.mount)
		if not who then
			return R
		end
		who = table.clone(who)
		who.mount, who.heads, who.headScale, who.wide = nil, nil, nil, nil
		if who.kit then -- снаряжение верхового — только то, что делает его собой: уши, рога, грива
			local kit = {}
			for _, x in who.kit do
				local on = (Kit[x] or {}).on
				if on == "top" or on == "ear" or on == "neck" then
					table.insert(kit, x)
				end
			end
			who.kit = kit
		end
		M = make(who)
		k = math.clamp((who.scale or 1) / mine, 0.9, 1.5)
		if M.family ~= "beast" and M.family ~= "dragon" and M.family ~= "machine" and M.family ~= "biped" then
			k = math.max(k, 1.25)
		end
	end
	-- один рот у верхового: тот, что к лицу
	local rest: string = if M.mouths.grin then "grin" else (next(M.mouths) or "") :: any
	for i = #M.pieces, 1, -1 do
		local tag = M.pieces[i].tag
		if tag and tag:sub(1, 6) == "mouth:" then
			if tag == "mouth:" .. rest then
				M.pieces[i].tag = nil
			else
				table.remove(M.pieces, i)
			end
		end
	end
	local U: any = { R = M, k = k, from = #R.nodes, family = M.family, thing = name, F = {}, names = {}, legs = #R.legs, fly = not name and M.f.fly == true or name ~= nil and d.hover ~= nil }
	if name then
		U.node, U.at = M.index.body, CFrame.new(d.seat)
		U.how = d.how
	else
		U.node, U.at, U.wide = saddle(M, R.family == "biped" or R.family == "dragon")
		U.how = "sit"
	end
	-- узлы и детали верхового — в общий список
	for i, n in M.nodes do
		U.names[n.name] = Ride.PRE .. n.name
		n.name = Ride.PRE .. n.name
		table.insert(R.nodes, { name = n.name, p = if n.p == 0 then 0 else n.p + U.from, at = n.at, k = 1 })
		R.index[n.name] = U.from + i
	end
	for _, l in M.legs do
		U.names[l.step] = Ride.PRE .. l.step
		l.step = Ride.PRE .. l.step
	end
	for _, q in M.pieces do
		q.node += U.from
		q.cf, q.size = CFrame.new(q.cf.Position * k) * q.cf.Rotation, q.size * k
		table.insert(R.pieces, q)
	end
	-- посадка: у кого две ноги, сидит или стоит; у кого четыре — поднялся на задние; остальные едут как есть
	local two = R.index.stepless == nil and #R.legs == 2 and R.legs[1].bend == 1 and R.index.hip ~= nil
	local four = R.family == "beast" and R.index.legBL ~= nil
	local how: string = U.how
	local seat = Vector3.zero -- где корень наездника относительно седла
	local hipY = if R.index.hip then R.nodes[R.index.hip].at.Y else 0
	U.step, U.set, U.hipY = {}, {}, hipY
	local seatY = (if name then d.seat.Y + (d.hover or 0) else (function()
		local y = U.at.Y
		local i = U.node
		while i ~= 0 do
			y += M.nodes[i].at.Y
			i = M.nodes[i].p
		end
		return y
	end)()) * k
	local function foot(leg: any, at: Vector3, toe: number, turn: number)
		local s = at - leg.rest
		U.step[leg.step] = { toe, turn, 0, s.X, s.Y, s.Z }
	end
	local hands: Vector3? = if name and d.hands then (d.hands - d.seat) * k else nil
	if two then
		local fat = if R.family == "thing" or R.family == "machine" then 0.02 else 0.12
		local long = R.legs[1].a + R.legs[1].b
		if how == "sit" or how == "lotus" then
			seat = V(0, fat - hipY, 0)
			for _, l in R.legs do
				local out = if l.rest.X > 0 then 1 else -1
				local at: Vector3
				if name and d.feet then
					at = (d.feet - d.seat) * k
				elseif how == "lotus" then
					at = V(0.24, 0.06, 0.36)
				elseif name then
					at = V(0.2 * k, -long * 0.8, 0.12)
				else
					local side = math.clamp((U.wide or 0.8) * k * 0.5 + 0.1, 0.3, 0.62)
					local drop = math.min(long * 0.78, math.max(0.12, seatY - l.rest.Y - 0.04))
					at = if M.family == "biped" then V(0.24, -long * 0.72, 0.42) else V(side, -drop, 0.16)
				end
				foot(l, V(out * at.X, at.Y - seat.Y + l.rest.Y * (if name and d.feet then 1 else 0.6), at.Z), if how == "lotus" then 0 else 8, out * (if how == "lotus" then 70 else 14))
			end
		elseif how == "stand" then
			for i, l in R.legs do
				local out = if l.rest.X > 0 then 1 else -1
				foot(l, V(out * 0.11, l.rest.Y, if out > 0 then -0.24 else 0.2), 0, out * 8)
			end
		else
			U.turn = -72
			for _, l in R.legs do
				foot(l, V((if l.rest.X > 0 then 1 else -1) * 0.42, l.rest.Y, 0), 0, 0)
			end
		end
		hands = hands or if name then nil else V(0.12, 0.34, 0.5)
	elseif four then
		-- стоит на задних, передние — на руле или на шее верхового
		local l0 = R.legs[1]
		for _, l in R.legs do
			if l.step:sub(5, 5) == "B" then
				l0 = l
			end
		end
		local long = l0.a + l0.b
		local tilt = 56
		local back = R.nodes[l0.hip].at.Position
		local swing = CFrame.Angles(-rad(tilt), 0, 0) * back
		local hipAt = (if how == "sit" then 0.2 else l0.rest.Y + long * 0.9) - swing.Y
		U.set.hip = { -tilt, 0, 0, 0, hipAt - hipY, -swing.Z - 0.1 }
		U.set.neck = { tilt * 0.5, 0, 0 }
		U.set.head = { tilt * 0.45, 0, 0 }
		local grip = hands or V(0.16, 0.6, 0.5)
		for _, l in R.legs do
			local out = if l.rest.X > 0 then 1 else -1
			if l.step:sub(5, 5) == "B" then
				foot(l, if how == "sit" then V(out * (if name then 0.2 else math.clamp((U.wide or 0.8) * k * 0.5 + 0.06, 0.28, 0.6)), 0.1 - long * 0.62, 0.24) else V(out * 0.13, l.rest.Y, 0), 0, out * 10)
			else
				foot(l, V(out * math.max(0.14, grip.X * 0.9), grip.Y + 0.06, grip.Z), 0, 0)
			end
		end
		hands = nil
	end
	U.sit = CFrame.new(seat) * CFrame.Angles(0, rad(U.turn or 0), 0)
	-- рука с оружием свободна, пустая держится
	if hands then
		local busy: { [string]: boolean } = {}
		for _, q in R.pieces do
			if q.tag == "gear" and q.node <= U.from then
				busy[R.nodes[q.node].name] = true
			end
		end
		U.lean = if name == "bike" or name == "moto" then 16 elseif name == "broom" then 22 elseif name == "car" then -4 else 8
		for _, side in { "L", "R" } do
			if not busy["hand" .. side] then
				local at = hands + V(0, -(seat.Y + hipY), 0)
				U.set["reach" .. side] = reach(R, side, V(at.X * (if side == "R" then 1 else -1), at.Y, at.Z), rad(U.lean))
			end
		end
	end
	R.rest = R.mood
	prune(R, U.from, name ~= nil and d.inside == true, Ride.CAP)
	U.high = seatY
	local tall = if two and how ~= "stand" and how ~= "side" then R.height - hipY + 0.1 elseif four then R.height * 1.15 else R.height
	R.under, R.stance, R.glide = U, "box", nil
	R.height = seatY + tall
	R.width = math.max(R.width, M.width * k)
	-- пара не выше полутора обычных бойцов
	R.scale = math.min(R.scale, 3.3 / R.height)
	return R
end

return Ride
