--!strict
-- Кирпичи чертежа: узел, деталь набора с краской и материалом, лицо, вещи.
local Gear = require("./Gear") :: any
local Heads = require("./Heads") :: any
local Kit = require("../data/Kit") :: { [string]: any }
local Looks = require("../data/Looks") :: any
local Materials = require("../Materials")
local Paint = require("./Paint")

export type Look = {
	plan: string, id: string?, colors: { string }, skin: string?, scale: number?, wide: number?, neck: number?, mount: any, me: any, clear: number?, fly: boolean?, nowings: boolean?, body: string?, eyes: number?,
	kit: { string }?, mat: string?, painted: boolean?, headless: string?, derp: boolean?, flip: boolean?, limp: boolean?, headScale: number?, heads: number?, [string]: any,
}
export type Leg = { hip: number, knee: number, foot: number, step: string, a: number, b: number, bend: number, rest: Vector3, up: boolean?, solid: { toe: number, heel: number, stiff: boolean, up: Vector3 }? } -- solid: нога без колена (rig/Doll)
export type Node = { name: string, p: number, at: CFrame, k: number, leg: Leg? }
export type Piece = { node: number, part: string, cf: CFrame, size: Vector3, color: Color3, mat: string, refl: number, trans: number, tag: string?, shape: string, dream: string? } -- dream: часть модели ReplicatedStorage.Dreams[dream], rig/Doll
export type Mount = { node: number, cf: CFrame, k: any } -- k у точки body — размер тела
export type Rig = {
	f: Look, look: any, family: string, nodes: { Node }, index: { [string]: number }, pieces: { Piece }, mounts: { [string]: Mount }, legs: { Leg },
	height: number, width: number, scale: number, mouths: { [string]: boolean }, jaw: boolean, jawpart: any, mood: string, stance: string, glide: boolean?, wings: { any }?,
	flat: boolean?, doll: any, -- лицо из пластин (моргает подменой) и мерки куклы, rig/Doll
	dream: string?, under: any, ghost: boolean?, -- на ком едет (rig/Ride) и невидимка: тело почти прозрачно, Puppet рисует контур
}
export type Builder = { f: Look, look: any, R: Rig, wide: number, paint: { [string]: Color3 }, stuff: { [string]: string }, word: any, glow: Color3?, lit: number }
export type Opt = { at: CFrame?, k: any, c: any, tag: string?, left: boolean?, mat: string?, only: boolean? }

local Build = {}
local SUFFIX: { { string } } = { { "_2", "b" }, { "_3", "c" }, { "_own", "w" }, { "_metal", "w", "metal" }, { "_glow", "w", "neon" }, { "_glass", "w", "glass" } }
-- без набора: примерная форма по началу имени
local SPARE: { [string]: { any } } = {
	hd = { "ball", 0.95, 0.9, 0.9, 0.45 }, to = { "ball", 1.1, 1, 0.7, 0.5 }, hi = { "ball", 0.8, 0.4, 0.6, 0 }, ha = { "ball", 0.38, 0.38, 0.38, -0.18 }, eye = { "ball", 0.26, 0.26, 0.2, 0 },
	jw = { "ball", 0.4, 0.15, 0.45, 0 }, bo = { "ball", 0.9, 0.9, 1.7, 0 }, li = { "ball", 0.24, 0.5, 0.24, -0.2 }, ma = { "box", 1.6, 0.9, 2.2, 0.3 }, so = { "ball", 1.7, 1.7, 1.7, 0.85 },
}
local white = Color3.new(1, 1, 1)
local rad = math.rad

Build.shade = Paint.shade
-- точка из осей Blender (вперёд -Y, вверх Z) в оси игры
local function spot(x: number, y: number, z: number): Vector3
	return Vector3.new(x, z, -y)
end
Build.spot = spot

-- near — чертёж соседа: лицо и стойка не повторяют его
function Build.new(f: Look, family: string, near: Rig?): Builder
	local look = Looks.find(f, family)
	local mood = Looks.rest(f, look, near and near.mood)
	local paint, word, glow = Paint.of(f)
	local wide = f.wide or 1
	if f.me then -- причёска игрока — цвета его волос
		look = table.clone(look)
		look.tint = { hair = "c", longhair = "c", bun = "c", curls = "c", mohawk = "c", tuft = "c" }
	end
	return {
		f = f, look = look, wide = wide, word = word, glow = glow, lit = 0,
		paint = paint,
		stuff = look.stuff or {},
		R = { f = f, look = look, family = family, nodes = { { name = "root", p = 0, at = CFrame.identity, k = 1 } }, index = { root = 1 }, pieces = {}, mounts = {}, legs = {}, height = 0, width = 0, scale = f.scale or 1, mouths = {}, jaw = false, jawpart = nil, ghost = if word and word.key == "ghost" or f.clear then true else nil, mood = mood, stance = Looks.stance(f, look, mood, near and near.stance) },
	}
end

function Build.node(B: Builder, name: string, parent: string | number, at: any, k: number?): number
	local R = B.R
	local p = if type(parent) == "string" then R.index[parent] else parent
	table.insert(R.nodes, { name = name, p = p, at = if typeof(at) == "Vector3" then CFrame.new(at) else at, k = k or 1 })
	R.index[name] = #R.nodes
	return #R.nodes
end

local function one(B: Builder, node: number, name: string, slot: string, o: Opt, stuff: string?)
	local e = Kit[name]
	local k: Vector3 = if typeof(o.k) == "Vector3" then o.k else Vector3.one * (o.k or 1)
	local size: Vector3, at: Vector3, shape = nil :: any, nil :: any, "mesh"
	if e then
		size, at = e.size, e.at
	else
		local s = SPARE[name:match("^(%a+)_") or name] or { "ball", 0.3, 0.3, 0.3, 0 }
		size, at, shape = Vector3.new(s[2], s[3], s[4]), Vector3.new(0, s[5], 0), s[1]
	end
	slot = (e and e.c or slot) :: string
	stuff = e and e.mat or stuff or o.mat or B.stuff[slot] or "plastic"
	local word, glow = B.word, B.glow
	if word and word.key == "ghost" and (o.tag == "gear" or o.tag == "eye") then -- у невидимки видны глаза и вещи
		word = nil
	end
	local accent = glow and o.tag ~= "gear" and (slot == "c" or o.tag == "eye" and slot ~= "w")
	-- слово-материал красит всё, кроме глаз, зубов и светящегося
	local m = if glow then Materials.base(if accent then "neon" else stuff :: string) elseif word and slot ~= "w" and slot ~= "h" and stuff ~= "neon" and stuff ~= "glass" and slot ~= "l" then word else Materials.base(stuff :: string)
	local clear = if name == "glasses_glass" then 0.88 else m.trans -- за стёклами очков видны глаза
	if B.R.ghost and o.tag ~= "gear" and o.tag ~= "eye" and not (slot == "w" and o.tag) then -- f.clear из словаря: 0,75 невидимый, 0,5 прозрачный
		clear = math.max(clear, math.min(0.9, (B.f.clear or 0.75) + 0.13))
	end
	if word and word.key == "lava" and slot == "b" then
		m = Materials.get("coal") or m
	end
	local color = if string.sub(slot, 1, 1) == "#" then Color3.fromHex(slot) else B.paint[slot] or white
	if glow and accent then
		color = glow
		B.lit += if o.tag == "eye" then 0 else 1
	end
	table.insert(B.R.pieces, { node = node, part = name, cf = (o.at or CFrame.identity) * CFrame.new(at * k), size = size * k, color = color, mat = m.mat, refl = m.refl, trans = clear, tag = o.tag, shape = shape })
end

Build.one, Build.SUFFIX = one, SUFFIX
Build.around = Gear.around

-- Деталь и её вторые цвета (имя_2, имя_3, …). left — левая сторона: берёт зеркальную сетку, если она есть.
function Build.put(B: Builder, node: string | number, name: string, slot: string?, o: Opt?)
	local n = if type(node) == "string" then B.R.index[node] else node
	local opt: Opt = o or {}
	local side = if opt.left and Kit[name .. "_l"] then "_l" else ""
	one(B, n, name .. side, slot or "a", opt, nil)
	if opt.only then
		return
	end
	for _, s in SUFFIX do
		if Kit[name .. s[1]] then
			one(B, n, name .. s[1] .. (if side ~= "" and Kit[name .. s[1] .. "_l"] then "_l" else ""), if s[2] == "b" and opt.c then opt.c else s[2], opt, s[3])
		end
	end
end

function Build.mount(B: Builder, name: string, node: string, cf: any, k: any)
	B.R.mounts[name] = { node = B.R.index[node], cf = if typeof(cf) == "Vector3" then CFrame.new(cf) else cf, k = k or 1 }
end

function Build.leg(B: Builder, side: string, parent: string, at: Vector3, a: number, b: number, bendTo: number, ankle: Vector3, up: boolean?)
	local R = B.R
	local hip = Build.node(B, "leg" .. side, parent, at)
	local knee = Build.node(B, "shin" .. side, hip, Vector3.new(0, -a, 0))
	local foot = Build.node(B, "foot" .. side, knee, Vector3.new(0, -b, 0))
	local leg: Leg = { hip = hip, knee = knee, foot = foot, step = "step" .. side, a = a, b = b, bend = bendTo, rest = ankle, up = up }
	R.nodes[hip].leg, R.nodes[knee].leg, R.nodes[foot].leg = leg, leg, leg
	table.insert(R.legs, leg)
end

-- Лицо по пометкам головы: глаза, веки, брови, рты или челюсть.
function Build.face(B: Builder, head: string, m: any)
	local f, look, R = B.f, B.look, B.R
	local e = m.eye or { 0.19, -0.35, 0.5, 1 }
	-- нрав лепит лицо: зрачки, размер глаз, брови и свой рот
	local how = Looks.faces[R.mood] or {}
	local eyes = look.eyes or m.eyes or (if f.eyes == nil or f.eyes ~= 1 then how.eyes else nil) or "eye"
	local plain = eyes ~= "eye_bot" and eyes ~= "eye_hole" and eyes ~= "eye_dot"
	-- под козырьком и повязкой бровь тоньше и ниже, иначе она торчит сквозь них
	local capped = false
	for _, x in f.kit or {} do
		capped = capped or x == "cap" or x == "headband" or x == "hardhat" or x == "firehat" or x == "policecap"
	end
	local function eye(tag: string, x: number, y: number, z: number, s: number)
		s *= if plain then (how.k or 1) * (if tag == "L" and how.l then how.l else 1) else 1
		local side = if x > 0 then 1 elseif x < 0 then -1 else 0
		local node = Build.node(B, "eye" .. tag, head, CFrame.new(spot(x, y, z)) * CFrame.Angles(0, rad(side * 7), 0), s)
		if f.derp then
			R.nodes[node].at *= CFrame.Angles(rad(side * 14), rad(side * 24), 0)
		end
		Build.put(B, node, eyes, "w", { c = look.eyec or "t", tag = "eye" })
		if not m.nolid then
			Build.put(B, Build.node(B, "lid" .. tag, head, spot(x, y, z), s), "lid", look.lidc or "l")
			Build.put(B, Build.node(B, "low" .. tag, head, spot(x, y, z), s), "low", look.lidc or "l")
		end
		if how.cheek and not m.nolid and side ~= 0 and (m.mouth or m.jaw) and R.family == "biped" and m.cheek ~= false then
			Build.put(B, head, "cheek", "w", { at = CFrame.new(spot(x * 1.42, y + 0.02 * s, z - 0.2 * s)) * CFrame.Angles(0, rad(side * 34), 0), tag = "blush" })
		end
		if not m.nobrow and not look.nobrow and (side ~= 0 or tag == "R") then
			local at = CFrame.new(spot(x * 1.13 * (0.62 + 0.38 * (how.brow or 1.15)), y - (if capped then 0.1 else 0.075) * s, z + (if capped then 0.13 else 0.17) * s)) * (if side < 0 then CFrame.Angles(0, math.pi, 0) else CFrame.identity)
			-- длиннее расстояния до переносицы бровь не бывает: две срослись бы в одну
			local wide = Kit.brow and Kit.brow.size.X * 0.5 or 0.18
			local bk = if side == 0 then s * 1.2 else math.min(s * (how.brow or 1.15), math.abs(at.X) / wide * 0.98)
			-- левая бровь — та же сетка, развёрнутая вокруг Y; изгиб у неё в обе стороны одинаковый
			local brow = Build.node(B, "brow" .. tag, head, CFrame.new(at.Position), bk)
			Build.put(B, brow, if capped then "brow" else look.brow or "brow", "h", { left = side < 0 })
		end
	end
	if e[1] == 0 or f.eyes == 1 then -- один глаз посередине
		eye("R", 0, e[2] - (if e[1] == 0 then 0 else 0.07), e[3], e[4] * (if e[1] == 0 then 1 else 1.5))
	else
		eye("R", e[1], e[2], e[3], e[4])
		eye("L", -e[1], e[2], e[3], e[4] * (m.eyel or 1))
	end
	if f.eyes == 3 and not look.heads then -- трёхголовому третий глаз ни к чему
		eye("M", 0, e[2] + 0.04, e[3] + 0.27 * e[4], e[4] * 0.95)
	end
	if m.jaw then
		Build.node(B, "jaw", head, spot(0, m.jaw[2], m.jaw[3]))
		Build.put(B, "jaw", m.jaw[1], look.jawc or m.jawc or "s")
		R.jaw, R.jawpart = true, Kit[m.jaw[1]]
		local j = R.jawpart
		if how.mouth == "tongue" and j and j.size.Z > 0.2 then -- язык набок
			Build.put(B, "jaw", "tongue", "w", { at = CFrame.new(j.size.X * 0.16, j.at.Y + j.size.Y * 0.3, j.at.Z + j.size.Z * 0.42), k = math.clamp(j.size.X / 0.42, 0.6, 1.1) })
		end
	end
	if m.mouth then
		Build.node(B, "mouth", head, spot(0, m.mouth[1], m.mouth[2]), m.mouth[3] * (if m.mouths then 1 else how.mk or 1.08))
		local set: { string } = m.mouths or if (f.heads or look.heads or 1) > 1 then { "mouth_grit", "mouth_open" } else { "mouth_grin", "mouth_grit", "mouth_open", "mouth_flat", "mouth_smile" }
		if not m.mouths and how.mouth and not table.find(set, "mouth_" .. how.mouth) then
			set = table.clone(set)
			table.insert(set, "mouth_" .. how.mouth)
		end
		for _, name in set do
			local key = name:sub(7)
			Build.put(B, "mouth", name, "w", { tag = if #set > 1 then "mouth:" .. key else nil })
			if #set > 1 then
				R.mouths[key] = true
			end
		end
		if look.fangs then
			Build.put(B, "mouth", "fangs", "w")
		end
	end
	local t, c, r = m.top or { 0, 0.9, 1 }, m.face or { -0.45, 0.5, 1 }, m.ear or { 0.46, 0, 0.45 }
	Build.mount(B, "top", head, spot(0, t[1], t[2]), t[3])
	Build.mount(B, "face", head, spot(0, c[1], c[2]), c[3])
	Build.mount(B, "earR", head, spot(r[1], r[2], r[3]))
	Build.mount(B, "earL", head, CFrame.new(spot(-r[1], r[2], r[3])) * CFrame.Angles(0, math.pi, 0))
end
-- Голова целиком: сетка с пометками и лицо на ней.
function Build.head(B: Builder, node: string, name: string, slot: string)
	local m = Kit[name] or {}
	Build.put(B, node, name, if m.skin then "s" else slot, { c = B.look.head2 })
	Build.face(B, node, m)
	for _, x in B.look.onhead or {} do
		Build.put(B, node, x[1], x[2], { at = CFrame.new(x[3] or 0, x[4] or 0, x[5] or 0) * CFrame.Angles(rad(x[6] or 0), rad(x[7] or 0), rad(x[8] or 0)), k = x[9] })
	end
end

-- Тонкие руки-провода с кулаками: предметы и все, у кого своих рук нет.
function Build.wires(B: Builder, parent: string, x: number, y: number, z: number, k: number?)
	for i, side in { "L", "R" } do
		local s = if i == 2 then 1 else -1
		Build.node(B, "arm" .. side, parent, Vector3.new(s * x, y, z), k)
		Build.node(B, "fore" .. side, "arm" .. side, Vector3.new(0, -0.34, 0))
		Build.node(B, "hand" .. side, "fore" .. side, Vector3.new(0, -0.32, 0))
		Build.put(B, "arm" .. side, "li_wire", B.look.wirec or "k", { mat = "rubber" })
		Build.put(B, "fore" .. side, "li_wire", B.look.wirec or "k", { mat = "rubber" })
		Build.put(B, "hand" .. side, "ha_man", B.look.glove or "w", { left = s < 0, k = 1.05, mat = "rubber" })
	end
	Build.hands(B)
end
function Build.hands(B: Builder, k: number?)
	for name, node in { hand = "handR", hand2 = "handL" } :: { [string]: string } do
		Build.mount(B, name, node, CFrame.new(0, -0.2, 0.02) * CFrame.Angles(math.pi / 2, 0, 0), k)
	end
end

-- Крыло из двух частей: плечо крыла и концы перьев, перепонка или прозрачное крыло насекомого.
local WING: { [string]: { string } } = { feather = { "wg_arm", "wg_tip" }, skin = { "wm_arm", "wm_tip" }, bug = { "wb_arm", "wb_tip" }, flip = { "wf_arm", "wf_tip" } }
function Build.wings(B: Builder, parent: string, x: number, y: number, z: number, kind: string, k: number)
	local w = WING[kind] or WING.feather
	for i, side in { "L", "R" } do
		local s = if i == 2 then 1 else -1
		Build.node(B, "wing" .. side, parent, Vector3.new(s * x, y, z), k)
		Build.put(B, "wing" .. side, w[1], B.look.wingc or "a", { left = s < 0 })
		Build.node(B, "tip" .. side, "wing" .. side, Vector3.new(s * 0.62, 0, 0))
		Build.put(B, "tip" .. side, w[2], B.look.wingc2 or "b", { left = s < 0 })
	end
end

-- Хвост из звеньев: { деталь, конец, сколько, длина звена, краска, краска конца, толщина, сужение 0…1 }
function Build.tail(B: Builder, t: { any })
	local n: number, step: number = t[3], t[4]
	for i = 1, n do
		local m = B.R.mounts.tail
		local node = Build.node(B, "tail" .. i, if i == 1 then m.node else B.R.index["tail" .. (i - 1)], if i == 1 then m.cf else CFrame.new(0, 0, -step))
		local last = i == n
		local thick = (t[7] or 1) * (1 - (i - 1) / n * (t[8] or 0))
		Build.put(B, node, if last then t[2] else t[1], (if last then t[6] else nil) or t[5], { k = Vector3.new(thick, thick, step / 0.3 * (if last then 1 else 1.1)) })
	end
end

-- Ноги-провода в ботинках: y — где они выходят из тела.
function Build.boots(B: Builder, parent: string, x: number, y: number, z: number, k: number)
	local a = (y - 0.13 * k) / 2 * 1.02
	for i, side in { "L", "R" } do
		local s = if i == 2 then 1 else -1
		local at = B.R.nodes[B.R.index[parent]].at.Position
		Build.leg(B, side, parent, Vector3.new(s * x, y, z) - at, a, a, 1, Vector3.new(s * (x + 0.03), 0.13 * k, z + 0.02))
		for _, n in { "leg", "shin" } do
			local w = B.look.legk or 1.05
			Build.put(B, n .. side, B.look.legm or "li_wire", if B.look.legm then "a" else B.look.wirec or "k", { k = Vector3.new(w, a / 0.34, w), mat = if B.look.legm then nil else "rubber" })
		end
		Build.put(B, "foot" .. side, B.look.foot or "fo_boot", B.look.footc or B.look.boot or "k", { k = k, left = s < 0, mat = if B.look.legm then nil else "rubber" })
		Build.mount(B, "foot" .. side, "foot" .. side, Vector3.zero)
	end
end

-- Масштабы узлов — в места и размеры, потом рост и ширина.
function Build.finish(B: Builder): Rig
	local R, f = B.R, B.f
	Gear.dress(Build, B)
	local head: number? = R.index.head
	if f.headScale and head then
		R.nodes[head].k *= f.headScale
	end
	if f.flip and head and R.mounts.top then
		local n = R.nodes[head]
		local top = R.mounts.top :: Mount
		n.at *= CFrame.new(0, top.cf.Y, 0) * CFrame.Angles(0, 0, math.pi)
	end
	if f.headless and head then -- вместо головы конус или тостер: своя голова прячется вместе со всем, что на ней
		local under: { [number]: boolean } = { [head] = true }
		for i, n in R.nodes do
			under[i] = under[i] or under[n.p] or nil
		end
		for i = #R.pieces, 1, -1 do
			if under[R.pieces[i].node] then
				table.remove(R.pieces, i)
			end
		end
		B.look = { brow = "brow" }
		R.index.eyeL, R.index.eyeR, R.index.jaw, R.index.mouth, R.mouths, R.jaw = nil :: any, nil :: any, nil :: any, nil :: any, {}, false
		Build.head(B, "head", if f.headless == "cone" then "hd_cone" else "hd_toaster", "w")
	end
	if not f.headless then
		Heads.grow(Build, B)
	end
	if B.glow and B.lit < 2 then -- третьего цвета на теле нет: светятся кулаки и ступни или то, чем он кончается
		for _, p in R.pieces do
			local n = R.nodes[p.node].name
			if p.tag == nil and (n:sub(1, 4) == "hand" or n:sub(1, 4) == "foot" or n == "tail1" or n:sub(1, 3) == "tip" or n == "wheel" or n == "track" or n == "rotor" or n:sub(1, 3) == "fin" or n:sub(1, 3) == "ear") then
				p.color, p.mat, p.refl, p.trans = B.glow, "Neon", 0, 0
			end
		end
	end
	-- масштаб узла действует на всё, что ниже
	local ks: { number } = {}
	for i, n in R.nodes do
		local p = if n.p == 0 then 1 else ks[n.p]
		ks[i] = p * n.k
		n.at = CFrame.new(n.at.Position * p) * n.at.Rotation
	end
	for _, p in R.pieces do
		local k = ks[p.node]
		p.cf, p.size = CFrame.new(p.cf.Position * k) * p.cf.Rotation, p.size * k
	end
	for _, m in R.mounts do
		local k = ks[m.node]
		m.cf = CFrame.new(m.cf.Position * k) * m.cf.Rotation
		m.k *= k
	end
	R.height *= ks[1]
	R.width *= ks[1]
	local w = B.wide
	if w ~= 1 then
		-- вширь растёт тело, а голова и кисти нет
		local thin: { [number]: boolean } = {}
		for i, n in R.nodes do
			thin[i] = thin[n.p] or n.name == "head" or n.name:sub(1, 4) == "hand" or nil
			if i > 1 and (n.p == 1 or not thin[n.p]) then
				n.at = CFrame.new(n.at.X * w, n.at.Y, n.at.Z * w) * n.at.Rotation
			end
		end
		for _, p in R.pieces do
			if not thin[p.node] then
				local c = p.cf
				local function along(v: Vector3): number
					return math.sqrt((v.X * w) ^ 2 + v.Y ^ 2 + (v.Z * w) ^ 2)
				end
				p.size *= Vector3.new(along(c.RightVector), along(c.UpVector), along(c.LookVector))
				p.cf = CFrame.new(c.X * w, c.Y, c.Z * w) * c.Rotation
			end
		end
		for _, l in R.legs do
			l.rest = Vector3.new(l.rest.X * w, l.rest.Y, l.rest.Z * w)
		end
	end
	-- нижние углы перьев: по ним Rig.pose держит крылья над полом
	for _, side in { "L", "R" } do
		local wing, tip = R.index["wing" .. side], R.index["tip" .. side]
		if wing and tip then
			local spots: { any } = {}
			for _, p in R.pieces do
				if p.node == wing or p.node == tip then
					for _, x in { -0.44, 0.44 } do
						for _, y in { -0.44, 0.3 } do
							table.insert(spots, { p.node, (p.cf * CFrame.new(p.size.X * x, p.size.Y * y, 0)).Position })
						end
					end
				end
			end
			R.wings = R.wings or {};
			(R.wings :: any)[#(R.wings :: any) + 1] = { wing = wing, tip = tip, spots = spots, out = if side == "R" then 1 else -1 }
		end
	end
	return R
end

return Build
