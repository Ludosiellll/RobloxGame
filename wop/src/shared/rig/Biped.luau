--!strict
-- Двуногие: люди, роботы, скелеты, обезьяны, звери на задних лапах.
local Animals = require("./Animals")
local Build = require("./Build")

local Biped = {}
-- sh — плечо, neck — шея (от пояса), lx — расстояние до бедра, th и sn — бедро и голень, ank — высота щиколотки, ua и fa — плечо и предплечье,
-- ak и lk — толщина рук и ног, limb — длина сетки руки, hk, fk и headk — размер кулака, стопы и головы, tk и hipk — туловище и таз
local BASE: { [string]: any } = {
	torso = "to_man", hip = "hi_man", belt = true, arm = "ar_man", fore = "fo_man", hand = "ha_man", leg = "le_man", shin = "sh_man", foot = "fo_boot",
	sh = { 0.6, 0.8, 0 }, neck = { 0, 0.96, 0.01 }, lx = 0.2, th = 0.37, sn = 0.34, ank = 0.17, ua = 0.36, fa = 0.34, ak = 1, lk = 1, hk = 1.1, fk = 1, headk = 1.12, tk = 1, hipk = 1, limb = 1,
}
local function shape(over: { [string]: any }): any
	local out = table.clone(BASE)
	for k, v in over do
		out[k] = v
	end
	return out
end
local V = Vector3.new
local SHAPES: { [string]: any } = {
	man = shape({}),
	buff = shape({ torso = "to_buff", arm = "ar_buff", fore = "fo_buff", sh = { 0.78, 0.84, 0.02 }, neck = { 0, 1.02, 0.04 }, hk = 1.32, lk = 1.05, headk = 0.98, ua = 0.38, fa = 0.36 }),
	fat = shape({ torso = "to_fat", sh = { 0.66, 0.78, 0 }, neck = { 0, 0.94, 0.02 }, lx = 0.27, th = 0.31, sn = 0.29, ak = 1.12, lk = 1.12, hk = 1.12, belt = false, hipk = V(1.2, 1, 1.35) }),
	thin = shape({ tk = V(0.78, 1, 0.8), sh = { 0.47, 0.8, 0 }, ak = 0.74, lk = 0.76, hk = 0.98, lx = 0.17, headk = 1.14, hipk = V(0.8, 1, 0.82) }),
	fem = shape({ torso = "to_fem", sh = { 0.5, 0.75, 0 }, neck = { 0, 0.88, 0.01 }, ak = 0.8, lk = 0.9, hk = 0.95, lx = 0.19, hipk = V(0.98, 1, 1), headk = 1.16, belt = false }),
	small = shape({ tk = V(0.86, 0.8, 0.9), sh = { 0.5, 0.63, 0 }, neck = { 0, 0.76, 0.01 }, th = 0.27, sn = 0.25, ua = 0.29, fa = 0.28, ak = 0.86, lk = 0.92, hk = 1.05, headk = 1.32, limb = 0.82, hipk = V(0.88, 1, 0.92) }),
	bone = shape({ torso = "to_bone", hip = "hi_bone", belt = false, arm = "li_bone", fore = "li_bone", leg = "li_bone", shin = "li_bone", hand = "ha_bone", foot = "fo_bone", sh = { 0.52, 0.86, 0.03 }, neck = { 0, 1.0, -0.06 }, hk = 1.3, ak = 1.15, lk = 1.2, ua = 0.4, fa = 0.4, th = 0.4, sn = 0.38, ank = 0.16, headk = 1.18 }),
	plate = shape({ torso = "to_plate", arm = "ar_plate", fore = "fo_plate", leg = "le_plate", shin = "sh_plate", foot = "fo_plate2", sh = { 0.6, 0.78, 0 }, neck = { 0, 0.9, 0 }, hk = 1.14, ank = 0.18, headk = 1.06 }),
	bot = shape({ torso = "to_bot", hip = "hi_bot", belt = false, arm = "li_bot", fore = "li_bot", leg = "li_bot", shin = "li_bot", hand = "ha_bot", foot = "fo_bot", sh = { 0.68, 0.76, 0.02 }, neck = { 0, 0.98, 0 }, hk = 1.05, ak = 1.05, lk = 1.12, lx = 0.24, fk = 1.12, ank = 0.2, th = 0.35, sn = 0.33, headk = 1.04 }),
	ape = shape({ torso = "to_ape", arm = "ar_buff", fore = "fo_buff", foot = "fo_ape", sh = { 0.76, 0.86, 0.06 }, neck = { 0, 0.94, 0.16 }, ua = 0.46, fa = 0.46, limb = 1.2, th = 0.28, sn = 0.26, ank = 0.13, lx = 0.26, hk = 1.45, fk = 1.15, belt = false, headk = 1.05, lk = 1.05 }),
	monkey = shape({ foot = "fo_ape", sh = { 0.52, 0.78, 0.02 }, tk = V(0.86, 0.96, 0.92), ua = 0.4, fa = 0.4, limb = 1.1, ak = 0.72, lk = 0.8, th = 0.31, sn = 0.29, ank = 0.13, hk = 1.05, belt = false, headk = 1.22, hipk = V(0.88, 1, 0.9) }),
	giant = shape({ torso = "to_shag", arm = "ar_shag", fore = "fo_shag", hand = "ha_mitt", leg = "le_shag", shin = "le_shag", sh = { 0.5, 0.98, 0.02 }, neck = { 0, 1.02, 0.05 }, ua = 0.52, fa = 0.5, limb = 1.45, ak = 0.86, th = 0.25, sn = 0.23, ank = 0.13, lx = 0.26, lk = 0.92, hk = 1.35, fk = 1.15, belt = false, headk = 1.08 }),
	pole = shape({ torso = "to_post", hip = "hi_bot", belt = false, arm = "li_pole", fore = "li_pole", leg = "li_pole", shin = "li_pole", foot = "fo_bot", sh = { 0.38, 0.9, 0 }, neck = { 0, 0.98, 0 }, ua = 0.52, fa = 0.5, limb = 1.42, th = 0.52, sn = 0.5, ank = 0.18, lx = 0.17, ak = 1.1, lk = 1.35, hk = 1.35, fk = 0.9, hipk = V(0.66, 0.9, 0.7), headk = 1.05 }),
	imp = shape({ torso = "to_imp", sh = { 0.32, 0.6, 0 }, neck = { 0, 0.66, 0.02 }, th = 0.2, sn = 0.18, ank = 0.125, ua = 0.24, fa = 0.23, limb = 0.68, ak = 0.72, lk = 0.85, hk = 0.9, fk = 1, lx = 0.17, belt = false, headk = 1.36, hipk = V(0.78, 0.9, 0.85) }),
	shark = shape({ torso = "to_shark", hip = "hi_man", belt = false, sh = { 0.42, 0.78, 0.04 }, neck = { 0, 0.92, 0.05 }, ua = 0.27, fa = 0.24, limb = 0.76, ak = 0.86, lk = 0.86, lx = 0.21, hk = 1.35, fk = 1.18, ank = 0.21, headk = 1.18, hipk = V(1.02, 1, 1.1) }),
	dancer = shape({ torso = "to_fem", sh = { 0.42, 0.74, 0 }, neck = { 0, 0.88, 0.01 }, tk = V(0.82, 1, 0.84), ak = 0.58, lk = 0.64, hk = 0.8, lx = 0.13, th = 0.46, sn = 0.44, ank = 0.19, belt = false, hipk = V(0.78, 0.9, 0.82), headk = 1.12, fk = 1 }),
	snow = shape({ torso = "to_snow", hip = false, belt = false, arm = "li_twig", fore = "li_twig", sh = { 0.5, 0.62, 0 }, neck = { 0, 0.84, 0 }, th = 0.2, sn = 0.2, headk = 1.15 }),
}

function Biped.build(B: Build.Builder)
	local look, f = B.look, B.f
	local s = SHAPES[look.body or "man"] or SHAPES.man
	if (f.wide or 1) > 1.2 and (look.body or "man") == "man" then
		s = SHAPES.fat
	end
	if look.board then -- едет на доске: ступни выше на её толщину
		s = table.clone(s)
		s.ank += 0.17
		s.lx = 0.1
		Build.put(B, "root", "cr_board", "c")
		B.R.glide = true
	end
	-- краски: a одежда, b штаны, s кожа, k ботинки
	local c = look.c or {}
	local own = if f.skin then "s" else "a"
	local torso = c.torso or "a"
	local arm, fore, hips = c.arm or torso, c.fore or own, c.hip or "b"
	local hand, leg, foot = c.hand or c.fore or (if f.skin then "s" else "b"), c.leg or hips, c.foot or "k"
	if not look.stuff then
		B.stuff = { a = "cloth", b = "cloth", k = "rubber", s = "skin" }
	end
	local hipY = s.th + s.sn + s.ank + 0.08
	local lean = math.rad(look.lean or 0)
	Build.node(B, "hip", "root", V(0, hipY, 0))
	if s.hip then
		Build.put(B, "hip", s.hip, hips, { k = s.hipk })
	end
	if s.belt and not look.nobelt then
		Build.put(B, "hip", "hi_belt", "w", { k = s.hipk })
	end
	Build.node(B, "torso", "hip", CFrame.new(0, 0.1, 0) * CFrame.Angles(lean, 0, 0))
	Build.put(B, "torso", s.torso, torso, { k = s.tk })
	Build.node(B, "head", "torso", CFrame.new(s.neck[1], s.neck[2], s.neck[3]) * CFrame.Angles(-lean, 0, 0), s.headk * (look.headk or 1))
	if s.torso ~= "to_bone" and s.torso ~= "to_bot" then
		Build.put(B, "torso", "neck", c.neck or own, { at = CFrame.new(s.neck[1], s.neck[2], s.neck[3]), k = look.neckk })
	end
	Build.head(B, "head", look.head or "hd_man", c.head or own)
	local ak, lk = V(s.ak, s.limb, s.ak), V(s.lk, (s.th + s.sn) / 0.71, s.lk)
	for i, side in { "L", "R" } do
		local d = if i == 2 then 1 else -1
		local left = d < 0
		Build.node(B, "arm" .. side, "torso", V(d * s.sh[1], s.sh[2], s.sh[3]))
		Build.node(B, "fore" .. side, "arm" .. side, V(0, -s.ua, 0))
		Build.node(B, "hand" .. side, "fore" .. side, V(0, -s.fa, 0), s.hk)
		Build.put(B, "arm" .. side, s.arm, arm, { k = ak, left = left })
		Build.put(B, "fore" .. side, s.fore, fore, { k = ak, left = left })
		Build.put(B, "hand" .. side, look.hand or s.hand, hand, { left = left })
		Build.leg(B, side, "hip", V(d * s.lx, -0.08, 0), s.th, s.sn, 1, V(d * (s.lx + 0.05), s.ank, 0))
		Build.put(B, "leg" .. side, s.leg, leg, { k = lk, left = left })
		Build.put(B, "shin" .. side, s.shin, c.shin or leg, { k = lk, left = left })
		Build.put(B, "foot" .. side, look.foot or s.foot, foot, { k = s.fk, left = left })
	end
	local z = if s.torso == "to_fat" then 0.5 elseif s.torso == "to_ape" then 0.42 else 0.34
	for _, x in look.onbody or {} do
		Build.put(B, "torso", x[1], x[2], { at = CFrame.new(0, 0.62, z) })
	end
	for _, x in look.onspine or {} do
		Build.put(B, "torso", x[1], x[2], { at = CFrame.new(0, 0.6, -0.34) })
	end
	Animals.ears(B)
	Build.hands(B)
	Build.mount(B, "back", "torso", V(0, 0.62, -0.36))
	Build.mount(B, "chest", "torso", V(0, 0.6, z))
	Build.around(B, "torso", s.torso, s.tk, 1.14)
	Build.mount(B, "rear", "hip", V(0, 0.12, -0.36), 0.55)
	Build.mount(B, "front", "hip", V(0, 0.12, z), 0.5)
	Build.mount(B, "neck", "torso", V(s.neck[1], s.neck[2] - 0.05, s.neck[3]))
	Build.mount(B, "waist", "hip", V(0, 0.07, 0))
	Build.mount(B, "tail", "hip", V(0, 0, -0.28))
	for _, side in { "L", "R" } do
		Build.mount(B, "shoulder" .. side, "arm" .. side, Vector3.zero)
		Build.mount(B, "foot" .. side, "foot" .. side, V(0, -s.ank, 0))
	end
	if look.tail then
		Build.tail(B, look.tail)
	end
	if f.fly and not f.nowings and look.wings ~= false then
		Build.wings(B, "torso", 0.2, 0.72, -0.3, look.wings or "feather", look.wingk or 1)
	end
	B.R.height, B.R.width = hipY + 0.1 + s.neck[2] + 0.95 * s.headk, s.sh[1] * 2 + 0.6
end

return Biped
