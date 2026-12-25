--!strict
-- Предметы и шары на ножках, змеи, рыбы, осьминоги, насекомые, машины.
local Build = require("./Build")
local Fit = require("./Fit")
local Heads = require("./Heads") :: any
local Kit = require("../data/Kit") :: { [string]: any }
local V = Vector3.new
local rad = math.rad

local Others = {}
-- id из словаря → предмет-тело второго набора (th_…)
local THING: { [string]: any } = {}
for _, e in Kit do
	if e.noun then
		THING[e.noun] = e
	end
end
local SUFFIX = { "", "_2", "_3", "_own", "_metal", "_glow", "_glass" }
-- верх, полуширина и полуглубина всех сеток детали
local function bounds(name: string): (number, number, number, number)
	local top, wide, front, back = 0, 0.3, 0.3, 0.3
	for _, s in SUFFIX do
		local e = Kit[name .. s]
		if e then
			top = math.max(top, e.at.Y + e.size.Y / 2)
			wide = math.max(wide, math.abs(e.at.X) + e.size.X / 2)
			front = math.max(front, e.at.Z + e.size.Z / 2)
			back = math.max(back, e.size.Z / 2 - e.at.Z)
		end
	end
	return if top > 0 then top else 1.4, wide, front, back
end

local function mounts(B: Build.Builder, node: string, top: number, wide: number, front: number, back: number, low: number)
	local mid = (top + low) / 2
	local k = math.clamp(wide / 0.55, 0.7, 1.35)
	Build.mount(B, "back", node, V(0, mid + (top - low) * 0.12, -back), k)
	Build.mount(B, "chest", node, V(0, low + (top - low) * 0.28, front * 0.92), k * 0.85)
	B.R.mounts.body = { node = B.R.index[node], cf = CFrame.new(0, mid, (front - back) / 2), k = V(wide * 2, top - low, front + back) * (if B.R.family == "thing" or B.R.family == "machine" then 1.14 else 1.04) }
	if B.R.family == "thing" or B.R.family == "machine" then
		local roof = math.clamp(math.min(wide / 0.78, (front + back) / 2.1), 0.42, 1.05)
		Build.mount(B, "roof", node, V(0, top - 0.02, (front - back) / 2), roof)
		Build.mount(B, "rear", node, V(0, low + (top - low) * 0.72, -back * 0.96), math.clamp(wide / 0.8, 0.5, 1.1))
		Build.mount(B, "front", node, V(0, low + (top - low) * 0.22, front * 0.98), math.clamp(wide / 0.88, 0.45, 1.05))
	end
	Build.mount(B, "neck", node, V(0, low + (top - low) * 0.62, 0), k * 1.5)
	Build.mount(B, "waist", node, V(0, low + (top - low) * 0.18, 0), k * 1.2)
	Build.mount(B, "tail", node, V(0, low + (top - low) * 0.2, -back * 0.95), k)
	Build.mount(B, "shoulderR", node, V(wide * 0.95, low + (top - low) * 0.7, 0), k)
	Build.mount(B, "shoulderL", node, CFrame.new(-wide * 0.95, low + (top - low) * 0.7, 0) * CFrame.Angles(0, math.pi, 0), k)
end

-- Пузыри попита парами по кругу: { x, y от середины, стоймя, краска }. Вдавливает их клип урона: узлы pop1…pop8.
local POPS: { { any } } = {
	{ -0.45, 0.6, false, "b" }, { 0.15, 0.6, false, "#8ee35f" }, { 0.6, 0.45, true, "c" }, { 0.6, -0.15, true, "#ff9a3d" },
	{ 0.45, -0.6, false, "b" }, { -0.15, -0.6, false, "#8ee35f" }, { -0.6, -0.45, true, "c" }, { -0.6, 0.15, true, "#ff9a3d" },
}

-- Модель от Roblox: сетка чужая, глаза, брови, рот, руки и ботинки наши. Места уже найдены по форме (Fit).
local function dream(B: Build.Builder, seat: Fit.Seat)
	local f, R = B.f, B.R
	local look: any = {} -- общий пустой вид не портим
	B.look, R.look = look, look
	local s, w, h = seat.s, seat.wide / 2, seat.high
	local legs = not f.fly
	local lift = if legs then 0.5 else 0.55
	local own: Color3? = if seat.color then Color3.fromHex(seat.color) else nil
	local lid = own or Color3.fromHex("#d6cdbd") -- цвет модели неизвестен: веки как у куклы, светлые
	B.paint.l, B.paint.k = Build.shade(lid, 0.82), Color3.fromHex("#2b2730")
	B.paint.h = if own and own.R * 0.3 + own.G * 0.59 + own.B * 0.11 < 0.25 then Build.shade(own, 1.55) else Color3.fromHex("#2a2026")
	Build.node(B, "hip", "root", V(0, lift, 0))
	Build.node(B, "torso", "hip", CFrame.identity)

	-- сетка с текстурой: слово-материал меняет поверхность, а цвет ложится лёгким оттенком поверх (client/Puppet)
	local word, glow = B.word, B.glow
	local tint: Color3?, much = nil, 0
	if glow then
		tint, much = glow, 0.24
	elseif word and word.color and word.trans < 0.6 then
		tint, much = Color3.fromHex(if f.painted then f.colors[1] else word.color), 0.38
	elseif f.painted then
		tint, much = Color3.fromHex(f.colors[1]), 0.34
	end
	local m = if word and not glow then word else { mat = "SmoothPlastic", refl = 0, trans = 0 }
	local clear = if R.ghost then math.max(m.trans, math.min(0.9, (f.clear or 0.75) + 0.13)) else m.trans
	table.insert(R.pieces, { node = R.index.torso, part = "dream", dream = f.dream, cf = seat.cf, size = seat.size, color = own or B.paint.a, mat = m.mat, refl = m.refl, trans = clear, shape = "mesh", tint = tint, much = much } :: any)

	local eyes, brows, mouth = seat.eyes, seat.brows, seat.mouth
	local mid = (eyes[1].at + eyes[2].at) / 2
	local half = (eyes[2].at.X - eyes[1].at.X) / 2
	Build.face(B, "torso", {
		eye = { half, -mid.Z, mid.Y, s }, mouth = { -mouth.at.Z, mouth.at.Y, s * 0.98 }, top = { -seat.top.Z, seat.top.Y, seat.brim },
		face = { -mid.Z, mid.Y - 0.06 * s, s * 1.05 }, ear = { seat.ears[2].X, -seat.ears[2].Z, mid.Y },
	})
	-- каждая деталь лица — на своё место поверхности и по её наклону
	local function seatOn(name: string, x: Fit.Spot, out: number, lean: number)
		local n = R.index[name]
		if n then
			local turn = CFrame.Angles(0, x.yaw * lean, 0) * CFrame.Angles(x.pitch * lean, 0, 0)
			R.nodes[n].at = CFrame.new(x.at) * turn * CFrame.new(0, 0, out) * R.nodes[n].at.Rotation
		end
	end
	for i, tag in { "L", "R" } do
		local eye = eyes[i]
		if not R.index.eyeL then -- один глаз посередине
			eye = { at = mid, yaw = (eyes[1].yaw + eyes[2].yaw) / 2, pitch = (eyes[1].pitch + eyes[2].pitch) / 2 }
		end
		for _, name in { "eye", "lid", "low" } do
			seatOn(name .. tag, eye, -0.045 * s, 0.85)
		end
		local brow = brows[i]
		local z = math.max(brow.at.Z, eye.at.Z - 0.015 * s) -- бровь не прячется за глазом
		seatOn("brow" .. tag, { at = V(if R.index.eyeL then brow.at.X else mid.X, brow.at.Y, z), yaw = brow.yaw, pitch = brow.pitch }, 0.03 * s, 0.8)
	end
	for _, name in { "eyeM", "lidM", "lowM", "browM" } do
		local n = R.index[name]
		if n then
			R.nodes[n].at += V(mid.X, 0, 0)
		end
	end
	seatOn("mouth", mouth, 0.015 * s, 1)

	Build.wires(B, "torso", w, h * 0.5, 0, math.clamp(0.72 + h * 0.16, 0.85, 1.05))
	for i, tag in { "L", "R" } do
		R.nodes[R.index["arm" .. tag]].at = CFrame.new(seat.arms[i])
	end
	if legs then
		Build.boots(B, "hip", seat.step, lift + math.max(seat.legs[1], seat.legs[2]), seat.foot.Z, 1)
		for _, leg in R.legs do
			R.nodes[leg.hip].at += V(seat.foot.X, 0, 0)
			leg.rest += V(seat.foot.X, 0, 0)
		end
	end
	mounts(B, "torso", seat.top.Y, w, seat.deep / 2, seat.deep / 2, 0.05)
	local function move(name: string, at: Vector3)
		local x = R.mounts[name]
		if x then
			x.cf = CFrame.new(at) * x.cf.Rotation
		end
	end
	move("top", seat.top)
	move("face", V(mid.X, mid.Y - 0.06 * s, mid.Z))
	move("earL", seat.ears[1])
	move("earR", seat.ears[2])
	move("back", seat.back)
	move("chest", seat.chest)
	move("shoulderL", seat.arms[1] + V(0, 0.12, 0))
	move("shoulderR", seat.arms[2] + V(0, 0.12, 0))
	move("roof", seat.top - V(0, 0.02, 0))
	move("front", V(mouth.at.X, seat.chest.Y, seat.chest.Z))
	look.wires, look.wireson = { w * 0.95, h * 0.42, 0, 1 }, "torso"
	R.dream = f.dream
	R.height, R.width = lift + math.max(h, seat.top.Y), math.max(seat.wide, seat.arms[2].X - seat.arms[1].X)
end

-- Предмет: тело стоит на ногах-проводах, лицо по пометкам face и facew.
function Others.thing(B: Build.Builder)
	local seat = Fit.seats[B.f.dream or ""]
	if seat then
		dream(B, seat)
		return
	end
	local look, f = B.look, B.f
	local e = THING[f.id or ""] or Kit[look.body or "th_box"] or {}
	local body: string = e.body or look.body or "th_box"
	local top, wide, front, back = bounds(body)
	local legs = look.legs ~= false and not f.fly
	local leg = e.leg or { 0.24, 0 }
	local lift = if legs then 0.5 else if f.fly then 0.55 else 0.02
	Build.node(B, "hip", "root", V(0, lift, 0))
	Build.node(B, "torso", "hip", CFrame.identity)
	Build.put(B, "torso", body, look.slot or "a")
	for _, x in look.onbody or {} do
		Build.put(B, "torso", x[1], x[2], { at = CFrame.new(x[3] or 0, x[4] or 0, x[5] or 0) * CFrame.Angles(rad(x[6] or 0), 0, 0), k = x[7] })
	end
	for i, x in if look.pops then POPS else {} do
		Build.node(B, "pop" .. i, "torso", V(x[1], look.pops + x[2], 0.12))
		Build.put(B, "pop" .. i, "po_pair", x[4], { at = if x[3] then CFrame.Angles(0, 0, rad(90)) else nil })
	end
	local m = e
	if e.facew then -- пометки предмета: только место глаз и ширина между ними
		local s = math.clamp((e.facew or 0.44) / 0.42, 0.55, 1.25)
		local x, y, z = (e.facew or 0.44) / 2, e.face[2], e.face[3]
		m = { eye = { x, y + 0.05 * s, z, s }, mouth = e.mouthat or { y - 0.01, z - 0.32 * s, s }, top = { 0, top, wide / 0.52 }, face = { y - 0.06, z, s * 1.05 }, ear = { wide * 0.96, 0, z } }
		m.top[3] = math.clamp(m.top[3], 0.7, 1.3)
	end
	local h = look.headat
	if h then -- голова на шее торчит из предмета: { высота, вперёд, наклон, длина шеи, размер }
		Build.node(B, "neck", "torso", CFrame.new(0, h[1], h[2]) * CFrame.Angles(rad(h[3]), 0, 0))
		Build.put(B, "neck", "nk_long", "s", { k = V(1, h[4] / 0.4 * 1.1, 1) })
		Build.node(B, "head", "neck", CFrame.new(0, h[4], 0) * CFrame.Angles(-rad(h[3]), 0, 0), h[5])
		Build.head(B, "head", look.head, look.headc or "s")
	else
		Build.face(B, "torso", m)
	end
	local arm = e.arm or { math.min(wide, 0.9) * 0.94, 0, if m.eye then m.eye[3] - 0.25 else 0.6 }
	if look.limbs == "goo" then -- руки из того же, что и тело
		for i, side in { "L", "R" } do
			local d = if i == 2 then 1 else -1
			Build.node(B, "arm" .. side, "torso", V(d * arm[1] * 0.92, arm[3], 0.06))
			Build.node(B, "fore" .. side, "arm" .. side, V(0, -0.28, 0))
			Build.node(B, "hand" .. side, "fore" .. side, V(0, -0.26, 0))
			Build.put(B, "arm" .. side, "fo_man", "a", { k = V(0.95, 0.85, 0.95) })
			Build.put(B, "fore" .. side, "fo_man", "a", { k = V(0.85, 0.85, 0.85) })
			Build.put(B, "hand" .. side, "ha_open", look.handc or "a", { left = d < 0, k = 0.95 })
		end
		Build.hands(B, 0.9)
	elseif look.limbs ~= false then
		Build.wires(B, "torso", arm[1], arm[3], -arm[2], 1)
	end
	if legs then
		Build.boots(B, "hip", math.max(leg[1], 0.17), lift + 0.1, -(leg[2] or 0), 1)
	end
	for _, x in look.spin or {} do -- щётки: { деталь, x, y, z, масштаб }
		Build.node(B, "rotor", "torso", V(x[2], x[3], x[4]))
		Build.put(B, "rotor", x[1], "w", { k = x[5] })
	end
	local w = look.wingat
	if w then
		Build.wings(B, "torso", w[1], w[2], w[3], look.wings, w[4])
	end
	mounts(B, "torso", top, wide, front, back, 0.05)
	B.R.glide = look.legs == false and look.limbs == false or nil
	B.R.height, B.R.width = lift + top + (if h then h[1] + h[4] + 0.9 * h[5] - top else 0), wide * 2
end

-- ==== змеи и улитки. Звено сетки смотрит назад (-Z); у поднятой части тела его ставим вверх животом вперёд.
local UP = CFrame.fromMatrix(Vector3.zero, V(-1, 0, 0), V(0, 0, -1), V(0, -1, 0))
function Others.serpent(B: Build.Builder)
	local look = B.look
	local seg, thick = look.seg or "sn_1", look.thick or 1
	local r = 0.205 * thick
	local step = look.step or 0.3
	B.R.nodes[1].k = 1.2
	Build.node(B, "hip", "root", V(0, r, look.at or -0.15))
	if look.snail then
		Build.node(B, "torso", "hip", V(0, -r, 0))
		Build.put(B, "torso", "snail_foot", "a")
		Build.put(B, "torso", "snail_shell", "c", { at = CFrame.new(0, 0.12, -0.08), k = 1.12 })
		Build.node(B, "neck", "torso", CFrame.new(0, 0.16, 0.42) * CFrame.Angles(rad(24), 0, 0))
		Build.put(B, "neck", "nk_beast", "a", { k = V(0.92, 1.15, 0.92) })
		Build.node(B, "head", "neck", CFrame.new(0, 0.5, 0.02) * CFrame.Angles(rad(-24), 0, 0), 1.15)
		Build.head(B, "head", "hd_snail", "a")
		mounts(B, "torso", 1.0, 0.45, 0.2, 0.5, 0.2)
		B.R.height, B.R.width = 1.35, 1
		return
	end
	-- хвост по земле, к концу тоньше
	local n = look.n or 5
	for i = 1, n do
		local k = thick * (1 - (i - 1) / n * 0.45)
		local was = thick * (1 - math.max(0, i - 2) / n * 0.45)
		Build.node(B, "tail" .. i, if i == 1 then "hip" else "tail" .. (i - 1), V(0, if i == 1 then 0 else (k - was) * 0.205, if i == 1 then 0 else -step))
		Build.put(B, "tail" .. i, if i == n then look.last or "sn_end" else seg, "a", { k = V(k, k, step / 0.3 * 1.05) })
	end
	local function front(tag: string, x: number, turn: number, k: number)
		local prev = "hip"
		for i, a in look.rise or { 40, -34, -16 } do
			local name = ({ "torso", "chest", "neck" })[i] .. tag
			Build.node(B, name, prev, CFrame.new(if i == 1 then x else 0, if i == 1 then 0 else step * 1.12, 0) * CFrame.Angles(0, if i == 1 then rad(turn) else 0, 0) * CFrame.Angles(rad(a), 0, 0), if i == 1 then k else 1)
			local t = thick * (1 - (i - 1) * 0.05)
			Build.put(B, name, seg, "a", { at = UP, k = V(t, t, step / 0.3 * 1.18) })
			prev = name
		end
		Build.node(B, "head" .. tag, prev, CFrame.new(0, step, 0.04) * CFrame.Angles(rad(look.nod or 12), 0, 0), look.headk or 1.5)
		Build.head(B, "head" .. tag, look.head or "hd_snake", "a")
	end
	-- шей столько, сколько голов: первая — главная
	local list = Heads.places(if look.heads == true and not B.f.heads then 3 else Heads.count(B))
	for i = #list, 2, -1 do
		front(tostring(i), list[i] * 0.2, list[i] * 38, 0.84)
	end
	front("", list[1] * 0.2, list[1] * 38, 1)
	mounts(B, "chest", 0.3, 0.24, 0.2, 0.2, 0)
	Build.mount(B, "tail", "tail" .. n, V(0, 0, -0.3))
	if B.R.mounts.back and look.backon then
		Build.mount(B, "back", "hip", CFrame.new(0, r, 0) * CFrame.Angles(rad(60), 0, 0))
	end
	B.look.wireson, B.look.wires = "chest", { r * 0.95, 0.12, 0.02, 0.85 }
	if look.limbs ~= false then
		Build.wires(B, "chest", r * 0.92, 0.14, 0.02, 0.85)
	end
	B.R.height, B.R.width = 1.7, 0.9
end

-- ==== шары, рыбы, осьминоги, насекомые
local BLOB: { [string]: (Build.Builder) -> () } = {}
function BLOB.fish(B: Build.Builder)
	local look = B.look
	Build.node(B, "hip", "root", V(0, look.y or 1.05, 0))
	Build.node(B, "torso", "hip", CFrame.identity, look.k or 1)
	Build.head(B, "torso", look.head, "a")
	local e = Kit[look.head] or { size = V(0.8, 0.9, 1.9) }
	local w, h, l = e.size.X / 2, e.size.Y / 2, e.size.Z / 2
	Build.node(B, "tail1", "torso", V(0, 0.03, -l * 0.72))
	Build.put(B, "tail1", look.tailfin or "fi_tail", look.finc or "a", { k = look.tk or 1 })
	for i, side in { "L", "R" } do
		local d = if i == 2 then 1 else -1
		Build.node(B, "fin" .. side, "torso", V(d * w * 0.82, -h * 0.3, 0.05), look.tk or 1)
		Build.put(B, "fin" .. side, "fi_fin", look.finc or "a", { left = d < 0 })
	end
	mounts(B, "torso", h * 0.9, w, l * 0.7, l * 0.6, -h)
	Build.around(B, "torso", look.head, 1, 1.05)
	Build.mount(B, "back", "torso", CFrame.new(0, h * 0.7, -0.1) * CFrame.Angles(rad(70), 0, 0))
	B.look.wires, B.look.wireson = { w * 0.95, -0.12, 0.2, 1 }, "torso"
	B.R.height, B.R.width = (look.y or 1.05) + h, 1
end
function BLOB.octo(B: Build.Builder)
	local look = B.look
	local float = look.thin and 1.05 or 0.62
	Build.node(B, "hip", "root", V(0, float, 0))
	Build.node(B, "torso", "hip", V(0, look.down or -0.3, 0))
	Build.head(B, "torso", look.head, "a")
	local n = if look.thin then 7 else 8
	for i = 1, n do
		local a = (i - 0.5) / n * 2 * math.pi
		local r = if look.thin then 0.36 else 0.34
		local at = CFrame.new(math.sin(a) * r, look.ty or 0.36, math.cos(a) * r) * CFrame.Angles(0, a, 0) * CFrame.Angles(rad(if look.thin then -8 else -62), 0, 0)
		Build.node(B, "ten" .. i, "torso", at)
		Build.node(B, "tenb" .. i, "ten" .. i, CFrame.new(0, -0.28, 0) * CFrame.Angles(rad(if look.thin then 4 else 18), 0, 0))
		if look.thin then
			Build.put(B, "ten" .. i, "tn_thin", "b", { k = 1.1 })
			Build.put(B, "tenb" .. i, "tn_thin", "b", { k = V(0.8, 1.2, 0.8) })
		else
			Build.put(B, "ten" .. i, "tn_1", "a", { k = 1.12 })
			Build.node(B, "tenc" .. i, "tenb" .. i, CFrame.new(0, -0.32, 0) * CFrame.Angles(rad(-14), 0, 0))
			Build.put(B, "tenb" .. i, "tn_1", "a", { k = V(0.95, 1.1, 0.95) })
			Build.put(B, "tenc" .. i, "tn_end", "a", { k = 1.1 })
		end
	end
	mounts(B, "torso", 1.45, 0.6, 0.5, 0.5, 0.4)
	Build.around(B, "torso", look.head, 1, 1.05)
	B.look.wires, B.look.wireson = { 0.6, 0.62, 0.1, 1.1 }, "torso"
	Build.wires(B, "torso", 0.52, 0.6, 0.12, 1.1)
	B.R.height, B.R.width = float + 1.1, 1.3
end
function BLOB.bug(B: Build.Builder)
	local look, f = B.look, B.f
	local H = look.h or 0.5
	Build.node(B, "hip", "root", V(0, H, 0))
	Build.node(B, "torso", "hip", CFrame.Angles(rad(look.pitch or -10), 0, 0))
	if look.head == "bg_crab" then
		Build.head(B, "torso", "bg_crab", "a")
	else
		Build.put(B, "torso", look.mid or "bg_mid", look.midc or "a")
		Build.node(B, "tail1", "torso", CFrame.new(0, look.ty or 0.02, -0.16) * CFrame.Angles(rad(look.tp or 8), 0, 0))
		Build.put(B, "tail1", look.rear, look.rearc or "a")
		Build.node(B, "head", "torso", CFrame.new(0, 0.1, 0.36) * CFrame.Angles(rad(-(look.pitch or -10)), 0, 0), look.headk or 1.2)
		Build.head(B, "head", "hd_bug", look.headc or "a")
	end
	if look.sting then -- хвост скорпиона дугой над спиной
		local prev = "tail1"
		for i = 1, 5 do
			Build.node(B, "sting" .. i, prev, CFrame.new(0, if i == 1 then 0.12 else 0, if i == 1 then -0.72 else -0.27) * CFrame.Angles(rad(if i == 1 then 38 else 40), 0, 0))
			Build.put(B, "sting" .. i, if i == 5 then "st_end" else "st_1", "a", { k = if i == 5 then 1.15 else 1.2 - i * 0.05 })
			prev = "sting" .. i
		end
	end
	local n = look.legs or 3
	local out = look.out or 0.72
	for _, side in { "L", "R" } do
		local d = if side == "R" then 1 else -1
		for i = 1, n do
			local a = rad(-42 + (i - 1) / math.max(1, n - 1) * 84 + (look.sweep or 0))
			local x, z = math.cos(a), -math.sin(a)
			local w = look.w or 0.2
			local tag = side .. i
			Build.leg(B, tag, "hip", V(d * x * w, 0, z * w * 1.1), 0.42 * (look.lk or 1), 0.48 * (look.lk or 1), 1, V(d * x * out, 0.03, z * out), true)
			Build.put(B, "leg" .. tag, "bg_leg", look.legc or "a", { k = V(1.15, (look.lk or 1) * 1.05, 1.15) })
			Build.put(B, "shin" .. tag, "bg_tip", look.legc or "a", { k = V(1.15, (look.lk or 1) * 1.04, 1.15) })
		end
	end
	if look.claws then
		for i, side in { "L", "R" } do
			local d = if i == 2 then 1 else -1
			Build.node(B, "arm" .. side, "torso", V(d * (look.cx or 0.5), 0.0, 0.3))
			Build.node(B, "fore" .. side, "arm" .. side, V(0, -0.34, 0))
			Build.node(B, "hand" .. side, "fore" .. side, V(0, -0.24, 0), look.claws)
			Build.put(B, "arm" .. side, "bg_leg", "a", { k = V(1.5, 0.9, 1.5) })
			Build.put(B, "fore" .. side, "bg_leg", "a", { k = V(1.5, 0.7, 1.5) })
			Build.put(B, "hand" .. side, "cl_big", "a", { left = d < 0 })
			Build.node(B, "claw", "hand" .. side, CFrame.new(0, -0.18, -0.14) * CFrame.Angles(rad(8), 0, 0))
			Build.put(B, "claw", "cl_jaw", "a", { left = d < 0 })
		end
		Build.hands(B, 0.8)
	end
	if look.wings then
		if look.wings == "butterfly" then
			for i, side in { "L", "R" } do
				Build.node(B, "wing" .. side, "torso", CFrame.new((if i == 2 then 1 else -1) * 0.1, 0.16, -0.12) * CFrame.Angles(rad(-14), 0, 0), 1.25)
				Build.put(B, "wing" .. side, "bf_wing", "a", { left = i == 1 })
			end
		else
			B.look.wingc, B.look.wingc2, B.stuff.t = "t", "t", "wing"
			Build.wings(B, "torso", 0.1, 0.2, -0.1, "bug", 1.05)
		end
	end
	mounts(B, "torso", 0.3, 0.4, 0.3, 0.3, -0.25)
	if look.rear then
		Build.around(B, "tail1", look.rear, 1, 1.05)
	else
		Build.around(B, "torso", "bg_crab", 1, 1.05)
	end
	Build.mount(B, "back", "torso", CFrame.new(0, 0.28, -0.2) * CFrame.Angles(rad(66), 0, 0))
	B.look.wires, B.look.wireson = { 0.32, 0.02, 0.26, 0.9 }, "torso"
	if f.fly then
		B.R.nodes[1].at = CFrame.new(0, 0.5, 0)
	end
	B.R.height, B.R.width = H + 0.85, 1.4
end
function Others.blob(B: Build.Builder)
	local kind = B.look.kind;
	(BLOB[kind or ""] or Others.thing)(B)
end

-- ==== машины. Узлы wheel и rotor зовутся одинаково: поза крутит все сразу.
function Others.machine(B: Build.Builder)
	local look, f = B.look, B.f
	local body: string = look.body or "ca_car"
	local e = Kit[body] or {}
	if not look.stuff then
		B.stuff = { a = "gloss", b = "gloss", c = "gloss" }
	end
	local y = look.y or if f.fly then 1.0 else 0.27
	Build.node(B, "hip", "root", V(0, y, 0))
	Build.node(B, "torso", "hip", CFrame.identity)
	Build.put(B, "torso", body, "a")
	for _, x in look.onbody or {} do
		Build.put(B, "torso", x[1], x[2], { at = CFrame.new(x[3] or 0, x[4] or 0, x[5] or 0) })
	end
	local h = look.headat
	if h then -- своя голова вместо кабины: { высота, вперёд, наклон, длина шеи, размер }
		Build.node(B, "head", "torso", CFrame.new(0, h[1], h[2]), h[5])
		Build.head(B, "head", look.head, "a")
	else
		Build.face(B, "torso", e)
	end
	if look.spider then -- корпус на паучьих лапах
		for _, side in { "L", "R" } do
			local d = if side == "R" then 1 else -1
			for i = 1, 4 do
				local z = 0.72 - (i - 1) * 0.46
				local tag = side .. i
				Build.leg(B, tag, "hip", V(d * 0.42, 0.06, z), 0.8, 1.06, 1, V(d * 1.25, 0.03, z * 1.5), true)
				Build.put(B, "leg" .. tag, "bg_leg", "k", { k = V(1.7, 2, 1.7), mat = "metal" })
				Build.put(B, "shin" .. tag, "bg_tip", "k", { k = V(1.7, 2.3, 1.7), mat = "metal" })
			end
		end
	end
	for _, w in if look.nowheels then {} else e.wheels or {} do
		for _, d in { -1, 1 } do
			if w[1] > 0 or d == 1 then
				Build.node(B, "wheel", "hip", CFrame.new(d * w[1], w[3] + (w[4] - 1) * 0.25, -w[2]) * CFrame.Angles(0, if d < 0 then math.pi else 0, 0))
				Build.put(B, "wheel", w[5] or look.wheel or "wh_car", "w", { k = w[4] })
			end
		end
	end
	if look.tracks then
		for _, d in { -1, 1 } do
			Build.node(B, "track", "hip", V(d * look.tracks, 0, 0))
			Build.put(B, "track", "tk_track", "w", { left = d < 0 })
		end
	end
	if look.turret then
		Build.node(B, "turret", "torso", V(0, 0.62, -0.18))
		Build.put(B, "turret", "tk_turret", "a")
	end
	if look.boom then
		Build.node(B, "boom1", "torso", V(0.44, 1.3, 0.2))
		Build.node(B, "boom2", "boom1", V(0, 0.42, 0.7))
		Build.node(B, "boom3", "boom2", V(0, -0.7, 0.24))
		for i, name in { "arm_ex_1", "arm_ex_b", "arm_ex_3" } do
			Build.put(B, "boom" .. i, name, "a")
		end
	end
	for _, r in look.rotors or {} do -- { деталь, x, y, z, масштаб, узел }
		Build.node(B, r[6] or "rotor", "torso", V(r[2], r[3], r[4]))
		Build.put(B, r[6] or "rotor", r[1], "w", { k = r[5] })
	end
	local top, wide, front, back = bounds(body)
	mounts(B, "torso", top, math.min(wide, 0.7), front, back, 0)
	Build.mount(B, "back", "torso", CFrame.new(0, look.backy or top * 0.8, -back * 0.55) * CFrame.Angles(rad(60), 0, 0))
	local arm = look.arm
	if arm then
		Build.wires(B, "torso", arm[1], arm[2], arm[3], arm[4] or 1.15)
	end
	B.look.wireson, B.look.wires = "torso", { math.min(wide, 0.62), 0.35, front * 0.5, 1.15 }
	B.R.height, B.R.width = y + top, wide * 2
end

return Others
