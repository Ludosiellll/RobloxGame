--!strict
-- Звери на четырёх лапах, птицы и драконы.
local Build = require("./Build")
local V = Vector3.new
local rad = math.rad

local Animals = {}
local function shape(base: { [string]: any }, over: { [string]: any }): any
	local out = table.clone(base)
	for k, v in over do
		out[k] = v
	end
	return out
end

-- body и bk — корпус и его растяжение, a и b — бедро и голень, ank — высота стопы, lx, fz, rz — где лапы, lk — толщина ног,
-- neck — { y, z, длина, наклон вперёд, толщина }, headk — голова
local CAT: { [string]: any } = { body = "bo_cat", belly = true, bk = V(1, 1, 0.92), a = 0.33, b = 0.3, ank = 0.125, lx = 0.21, fz = 0.36, rz = -0.4, lk = 1, up = "lf_up", back = "lh_up", low = "lo_cat", foot = "fo_paw", fk = 1, neck = { 0.16, 0.5, 0.3, 28, 1 }, headk = 1.22, tail = { 0, 0.12, -0.66 } }
local BEASTS: { [string]: any } = {
	cat = CAT,
	small = shape(CAT, { body = "bo_bulk", bk = V(0.74, 0.76, 0.66), a = 0.2, b = 0.18, lx = 0.2, fz = 0.26, rz = -0.28, neck = { 0.12, 0.34, 0.24, 25, 0.9 }, headk = 1.42, tail = { 0, 0.02, -0.5 } }),
	long = shape(CAT, { bk = V(1, 0.95, 1.1), a = 0.2, b = 0.18, fz = 0.44, rz = -0.48, neck = { 0.14, 0.56, 0.28, 25, 1 }, tail = { 0, 0.12, -0.78 } }),
	bulk = shape(CAT, { body = "bo_bulk", bk = V(0.95, 0.95, 0.88), a = 0.32, b = 0.29, lx = 0.3, fz = 0.38, rz = -0.42, lk = 1.22, fk = 1.25, neck = { 0.2, 0.46, 0.32, 38, 1.35 }, headk = 1.22, tail = { 0, 0.1, -0.74 } }),
	cow = shape(CAT, { body = "bo_bulk", bk = V(0.9, 0.92, 0.95), a = 0.32, b = 0.3, lx = 0.28, fz = 0.42, rz = -0.46, lk = 1.05, foot = "fo_hoof", neck = { 0.22, 0.5, 0.34, 36, 1.2 }, headk = 1.15, tail = { 0, 0.2, -0.78 } }),
	pig = shape(CAT, { body = "bo_bulk", bk = V(0.95, 0.94, 0.86), a = 0.2, b = 0.18, lx = 0.27, fz = 0.36, rz = -0.4, lk = 1.05, foot = "fo_hoof", neck = { 0.1, 0.42, 0.22, 40, 1.25 }, headk = 1.25, tail = { 0, 0.14, -0.72 } }),
	eleph = shape(CAT, { body = "bo_bulk", bk = V(1.08, 1.1, 0.92), a = 0.33, b = 0.3, ank = 0.13, lx = 0.32, fz = 0.4, rz = -0.44, lk = 1.3, low = "lo_col", foot = "fo_col", fk = 1.12, neck = { 0.26, 0.46, 0.26, 40, 1.4 }, headk = 1.25, tail = { 0, 0.2, -0.78 } }),
	horse = shape(CAT, { body = "bo_horse", belly = false, bk = V(0.98, 0.98, 0.95), a = 0.44, b = 0.42, lx = 0.21, fz = 0.42, rz = -0.46, low = "lo_thin", foot = "fo_hoof", fk = 0.92, neck = { 0.24, 0.56, 0.46, 30, 1.05 }, headk = 1.18, tail = { 0, 0.3, -0.78 } }),
	croc = shape(CAT, { body = "bo_long", bk = V(1, 1, 0.95), a = 0.2, b = 0.18, lx = 0.42, fz = 0.42, rz = -0.48, neck = { 0.02, 0.62, 0.14, 70, 1.05 }, headk = 1.12, tail = { 0, 0.0, -0.84 }, wide = 0.12 }),
	turtle = shape(CAT, { body = "bo_bulk", bk = V(0.88, 0.6, 0.74), a = 0.21, b = 0.18, lx = 0.36, fz = 0.36, rz = -0.34, lk = 1.15, fk = 1.15, neck = { 0.04, 0.44, 0.38, 48, 0.95 }, headk = 1.25, tail = { 0, -0.05, -0.56 }, wide = 0.1 }),
	frog = shape(CAT, { body = "bo_bulk", bk = V(0.82, 0.68, 0.62), a = 0.24, b = 0.22, ank = 0.09, lx = 0.32, fz = 0.26, rz = -0.22, lk = 0.85, foot = "fo_frog", neck = { 0.12, 0.24, 0.2, 20, 1.1 }, headk = 1.4, tail = { 0, 0, -0.4 }, wide = 0.12, pitch = -18 }),
}

function Animals.beast(B: Build.Builder)
	local look, f = B.look, B.f
	local s = BEASTS[look.body or "cat"] or CAT
	local c = look.c or {}
	if not look.stuff then
		B.stuff = { a = "fur", b = "fur", c = "fur", k = "rubber" }
	end
	local H = s.a + s.b + s.ank + 0.02
	Build.node(B, "hip", "root", V(0, H, 0))
	Build.node(B, "torso", "hip", CFrame.Angles(rad(s.pitch or 0), 0, 0))
	Build.put(B, "torso", s.body, c.body or "a", { k = s.bk, only = true })
	if s.belly and look.belly ~= false then
		Build.put(B, "torso", s.body .. "_2", c.belly or "b", { k = s.bk })
	end
	local n = s.neck
	local tilt, long = rad(n[4]), n[3] * (1 + (f.neck or 0) * 1.5)
	if (f.neck or 0) > 0 then
		tilt *= 0.62
	end
	Build.node(B, "neck", "torso", CFrame.new(0, n[1], n[2]) * CFrame.Angles(tilt, 0, 0))
	Build.put(B, "neck", "nk_beast", c.neck or "a", { k = V(n[5], long / 0.4, n[5]) })
	if look.maneneck then
		Build.put(B, "neck", "mane_neck", look.maneneck, { k = V(1, long / 0.4, 1) })
	end
	Build.node(B, "head", "neck", CFrame.new(0, long, 0) * CFrame.Angles(-tilt - rad(s.pitch or 0), 0, 0), s.headk * (look.headk or 1))
	Build.head(B, "head", look.head or "hd_cat", c.head or "a")
	Animals.ears(B)
	if look.trunk then -- хобот: звенья, каждое чуть ниже прошлого
		for i = 1, 4 do
			local k = 1 - (i - 1) * 0.13
			Build.node(B, "trunk" .. i, if i == 1 then "head" else "trunk" .. (i - 1), if i == 1 then CFrame.new(0, 0.02, 0.5) * CFrame.Angles(rad(-28), 0, 0) else CFrame.new(0, -0.24, 0) * CFrame.Angles(rad(9), 0, 0))
			Build.put(B, "trunk" .. i, if i == 4 then "tr_end" else "tr_1", "a", { k = V(k, 1, k) })
		end
	end
	for _, front in { true, false } do
		for i, side in { "L", "R" } do
			local d = if i == 2 then 1 else -1
			local tag = (if front then "F" else "B") .. side
			local z = if front then s.fz else s.rz
			Build.leg(B, tag, "hip", V(d * s.lx, -0.02, z), s.a, s.b, if front then -1 else 1, V(d * (s.lx + 0.02 + (s.wide or 0)), s.ank * s.fk, z + (if front then 0.03 else -0.06)))
			Build.put(B, "leg" .. tag, if front then s.up else s.back, c.leg or "a", { k = V(s.lk, s.a / 0.34, s.lk), left = d < 0 })
			Build.put(B, "shin" .. tag, s.low, c.shin or c.leg or "a", { k = V(s.lk, s.b / 0.32, s.lk) })
			Build.put(B, "foot" .. tag, look.foot or s.foot, c.foot or "b", { k = s.fk })
		end
	end
	local top = 0.46 * s.bk.Y
	Build.mount(B, "back", "torso", CFrame.new(0, top, 0.02) * CFrame.Angles(rad(62), 0, 0))
	Build.mount(B, "chest", "torso", V(0, -0.02, 0.62 * s.bk.Z))
	Build.around(B, "torso", s.body, s.bk, 1.06)
	Build.mount(B, "roof", "torso", CFrame.new(0, top - 0.02, -0.06) * CFrame.Angles(rad(-(s.pitch or 0)), 0, 0), 0.58 * s.bk.X)
	Build.mount(B, "neck", "neck", V(0, long * 0.3, 0))
	Build.mount(B, "waist", "torso", V(0, 0, -0.1))
	Build.mount(B, "tail", "torso", V(s.tail[1], s.tail[2], s.tail[3]))
	for _, x in look.onback or {} do
		Build.put(B, "torso", x[1], x[2], { at = CFrame.new(x[3] or 0, x[4] or 0, x[5] or 0) * CFrame.Angles(rad(x[6] or 0), 0, 0), k = x[9] })
	end
	if look.tail then
		Build.tail(B, look.tail)
	end
	if f.fly then
		Build.wings(B, "torso", 0.2, top - 0.1, 0.2, look.wings or "feather", 1.15)
	end
	B.R.height = H + n[1] + long * math.cos(tilt) + 0.6 * s.headk
	B.R.width = 1.1
end

-- Уши отдельными узлами: болтаются. ears = { деталь, краска, наклон вбок, масштаб, вперёд }
function Animals.ears(B: Build.Builder)
	local e, m = B.look.ears, B.R.mounts.earR
	if not e or not m then
		return
	end
	for i, side in { "L", "R" } do
		local d = if i == 2 then 1 else -1
		local p = m.cf.Position
		Build.node(B, "ear" .. side, "head", CFrame.new(d * p.X, p.Y - 0.03, p.Z) * CFrame.Angles(0, rad(d * (e[5] or 12)), 0) * CFrame.Angles(0, 0, rad(-d * (e[3] or 14))))
		Build.put(B, "ear" .. side, e[1], e[2] or "a", { left = d < 0, k = e[4] })
	end
end

-- ==== птицы: body, шея, крылья, веер хвоста
local BIRD: { [string]: any } = { body = "bd_bird", bk = V(1, 1, 1), a = 0.2, b = 0.24, ank = 0.05, lx = 0.17, neck = { 0.3, 0.26, 0.24, 18, 0.95 }, headk = 1.18, wing = { 0.4, 0.2, 0.02 }, wk = 1, fan = { 0, 0.0, -0.52 }, pitch = 0 }
local BIRDS: { [string]: any } = {
	bird = BIRD,
	duck = shape(BIRD, { bk = V(1.02, 0.9, 1.12), a = 0.14, b = 0.16, pitch = 10, neck = { 0.24, 0.34, 0.3, 8, 0.95 }, headk = 1.22, fan = { 0, 0.14, -0.62 } }),
	eagle = shape(BIRD, { bk = V(1.08, 1.12, 1), a = 0.24, b = 0.24, neck = { 0.36, 0.24, 0.22, 18, 1.1 }, headk = 1.24, wk = 1.35, lk = 1.35, pitch = -16 }),
	owl = shape(BIRD, { bk = V(1.16, 1.2, 0.96), a = 0.15, b = 0.16, neck = { 0.36, 0.06, 0.12, 0, 1.2 }, headk = 1.32, wk = 1.05, pitch = -20 }),
	penguin = shape(BIRD, { bk = V(1.12, 1.34, 0.94), a = 0.13, b = 0.12, neck = { 0.5, 0.04, 0.14, 0, 1.3 }, headk = 1.18, wk = 0.95, wing = { 0.46, 0.34, 0 }, pitch = -26, fan = { 0, -0.3, -0.42 } }),
	tall = shape(BIRD, { bk = V(0.95, 0.88, 1.02), a = 0.46, b = 0.5, neck = { 0.24, 0.32, 0.3, 10, 0.62 }, headk = 1.1 }),
	bat = shape(BIRD, { bk = V(0.8, 0.86, 0.72), a = 0.14, b = 0.14, neck = { 0.24, 0.08, 0.12, 0, 1 }, headk = 1.4, wk = 1.05, pitch = -24 }),
}
function Animals.bird(B: Build.Builder)
	local look, f = B.look, B.f
	local s = BIRDS[look.body or "bird"] or BIRD
	local c = look.c or {}
	if not look.stuff then
		B.stuff = { a = "fur", b = "fur", c = "fur", o = "rubber" }
	end
	local H = s.a + s.b + s.ank + 0.3
	local pitch = rad(s.pitch)
	Build.node(B, "hip", "root", V(0, H, 0))
	Build.node(B, "torso", "hip", CFrame.Angles(pitch, 0, 0))
	Build.put(B, "torso", s.body, "a", { k = s.bk, only = true })
	if look.belly ~= false then
		Build.put(B, "torso", s.body .. "_2", c.belly or "b", { k = s.bk })
	end
	local n = s.neck
	local long = n[3] * (1 + (f.neck or 0) * 2.6)
	Build.node(B, "neck", "torso", CFrame.new(0, n[1], n[2]) * CFrame.Angles(rad(n[4]) - pitch, 0, 0))
	Build.put(B, "neck", "nk_beast", c.neck or "a", { k = V(n[5] * 0.8, long / 0.4, n[5] * 0.8) })
	Build.node(B, "head", "neck", CFrame.new(0, long, 0) * CFrame.Angles(-rad(n[4]), 0, 0), s.headk * (look.headk or 1))
	Build.head(B, "head", look.head or "hd_crow", c.head or "a")
	Animals.ears(B)
	local legc, lk = c.leg or "o", s.lk or 1
	for i, side in { "L", "R" } do
		local d = if i == 2 then 1 else -1
		Build.leg(B, side, "hip", V(d * s.lx * s.bk.X, -0.3, 0.02), s.a, s.b, -1, V(d * (s.lx * s.bk.X + 0.03), s.ank, 0.06))
		Build.put(B, "leg" .. side, "bl_up", c.thigh or "a", { k = V(lk, s.a / 0.2, lk) })
		Build.put(B, "shin" .. side, "bl_low", legc, { k = V(lk, s.b / 0.24, lk) })
		Build.put(B, "foot" .. side, look.foot or "bl_foot", legc, { k = lk, left = d < 0 })
	end
	Build.wings(B, "torso", s.wing[1] * s.bk.X, s.wing[2], s.wing[3], look.wings or "feather", s.wk * (if f.fly then 1.25 else 0.9))
	Build.mount(B, "back", "torso", CFrame.new(0, 0.34 * s.bk.Y, -0.3) * CFrame.Angles(rad(30), 0, 0))
	Build.mount(B, "chest", "torso", V(0, 0.02, 0.5 * s.bk.Z))
	Build.around(B, "torso", s.body, s.bk, 1.06)
	Build.mount(B, "neck", "neck", V(0, 0.06, 0))
	Build.mount(B, "waist", "torso", V(0, -0.2, 0))
	Build.mount(B, "tail", "torso", CFrame.new(s.fan[1], s.fan[2], s.fan[3] * s.bk.Z) * CFrame.Angles(rad(28) - pitch, 0, 0))
	if look.fan ~= false then
		Build.node(B, "tail1", B.R.mounts.tail.node, B.R.mounts.tail.cf)
		Build.put(B, "tail1", look.fan or "tl_fan", c.fan or "a", { c = c.fan2 })
	end
	B.look.wires = B.look.wires or { 0.4, 0.05, 0.3, 0.85 }
	B.R.height, B.R.width = H + n[1] + long + 0.62 * s.headk, 1
end

-- ==== драконы: стоят на двух ногах, хвост — противовес
function Animals.dragon(B: Build.Builder)
	local look, f = B.look, B.f
	local c = look.c or {}
	local lean = rad(look.lean or 14)
	if not look.stuff then
		B.stuff = { a = "plastic", b = "plastic" }
	end
	local a, b, ank = 0.36, 0.36, 0.14
	local H = a + b + ank + 0.06
	Build.node(B, "hip", "root", V(0, H, -0.1))
	Build.node(B, "torso", "hip", CFrame.Angles(lean, 0, 0))
	Build.put(B, "torso", "bd_dragon", "a", { c = c.belly })
	Build.node(B, "neck", "torso", CFrame.new(0, 0.78, 0.1) * CFrame.Angles(rad(22), 0, 0))
	local long = look.neck or 0.42
	Build.put(B, "neck", "nk_dragon", "a", { k = V(1, long / 0.42, 1), c = c.belly })
	Build.node(B, "head", "neck", CFrame.new(0, long, 0.02) * CFrame.Angles(-rad(22) - lean, 0, 0), look.headk or 1.12)
	Build.head(B, "head", look.head or "hd_dragon", "a")
	local ak = look.armk or 1
	for i, side in { "L", "R" } do
		local d = if i == 2 then 1 else -1
		Build.node(B, "arm" .. side, "torso", V(d * 0.44, 0.52, 0.16), ak)
		Build.node(B, "fore" .. side, "arm" .. side, V(0, -0.28, 0))
		Build.node(B, "hand" .. side, "fore" .. side, V(0, -0.26, 0))
		Build.put(B, "arm" .. side, "ar_man", "a", { k = V(0.72, 0.8, 0.72) })
		Build.put(B, "fore" .. side, "fo_man", "a", { k = V(0.76, 0.78, 0.76) })
		Build.put(B, "hand" .. side, "ha_claw", "a", { left = d < 0 })
		Build.leg(B, side, "hip", V(d * 0.32, -0.04, 0.02), a, b, 1, V(d * 0.36, ank, 0.08))
		Build.put(B, "leg" .. side, "dl_up", "a", { left = d < 0 })
		Build.put(B, "shin" .. side, "dl_low", "a", { k = V(1, b / 0.34, 1) })
		Build.put(B, "foot" .. side, "fo_drag", "a")
	end
	Build.hands(B, 0.8)
	Build.mount(B, "back", "torso", V(0, 0.6, -0.42))
	Build.mount(B, "chest", "torso", V(0, 0.45, 0.42))
	Build.around(B, "torso", "bd_dragon", 1, 1.06)
	Build.mount(B, "neck", "neck", V(0, 0.12, 0))
	Build.mount(B, "waist", "hip", V(0, 0, 0))
	Build.mount(B, "tail", "hip", CFrame.new(0, -0.02, -0.3) * CFrame.Angles(rad(-12), 0, 0))
	for i = 1, 4 do -- толстый хвост: звенья разной сетки
		Build.node(B, "tail" .. i, if i == 1 then "hip" else "tail" .. (i - 1), if i == 1 then B.R.mounts.tail.cf else CFrame.new(0, 0, -0.36) * CFrame.Angles(rad(if i == 2 then 0 else 9), 0, 0))
		local k = 1 - (i - 1) * 0.2
		Build.put(B, "tail" .. i, if i == 4 then "dt_end" else "dt_1", "a", { k = V(k, k, 1.1) })
	end
	if not f.nowings then
		Build.wings(B, "torso", 0.2, 0.66, -0.26, "skin", 1.45)
	end
	B.R.height, B.R.width = H + 0.78 + long + 0.6, 1.4
end

return Animals
