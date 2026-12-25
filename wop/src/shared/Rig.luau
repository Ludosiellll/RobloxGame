--!strict
-- Чертёж бойца: узлы скелета, детали набора на них и точки крепления. Ничего не создаёт — это делает client/Puppet.
-- Имена узлов, семейства и договор: docs/RIG.md. Лицом в +Z, ступни на Y = 0.
local Build = require("./rig/Build")
local Biped = require("./rig/Biped")
local Animals = require("./rig/Animals")
local Others = require("./rig/Others")
local Doll = require("./rig/Doll")
local Ride = require("./rig/Ride")

export type Look = Build.Look
export type Node = Build.Node
export type Piece = Build.Piece
export type Leg = Build.Leg
export type Rig = Build.Rig
-- поза: узел → { rx, ry, rz, x, y, z }, градусы и единицы; step* — куда ушла стопа от своего места
export type Pose = { [string]: { number } }

local Rig = {}
local FAMILY: { [string]: (Build.Builder) -> () } = {
	biped = Biped.build, thing = Others.thing, machine = Others.machine, blob = Others.blob, serpent = Others.serpent,
	beast = Animals.beast, bird = Animals.bird, dragon = Animals.dragon,
}
local rad = math.rad
local NOLEGS: { [string]: string } = { slouch = "hang", sneak = "shrink" }

-- Человек, похожий на игрока: f.me = { skin, hair, style, shirt, pants } — цвета строками "#rrggbb", чего нет, остаётся от слова.
-- f.me = true ставит словарь, тогда цвета ждём в f.avatar. Другой герой («я ниндзя») берёт только кожу и волосы, зверь — ничего.
local STYLE: { [string]: string } = { short = "hair", long = "longhair", bun = "bun", curly = "curls", mohawk = "mohawk", tuft = "tuft", bald = "" }
Rig.styles = STYLE
local function likeMe(f: Look): Look
	local m, c = if type(f.me) == "table" then f.me else f.avatar, f.colors
	local plain = f.id == nil or f.id == "человек"
	if type(m) ~= "table" or not plain and not f.skin then
		return f
	end
	local out = table.clone(f)
	out.skin = m.skin or f.skin or "#e8b98f"
	if not plain then
		out.colors = { c[1], c[2], m.hair or c[3] }
		return out
	end
	out.id, out.plan, out.painted = "человек", "biped", true
	out.colors = { m.shirt or c[1], m.pants or c[2] or c[1], m.hair or c[3] or "#3a2418" }
	local kit: { string } = {}
	local style = STYLE[m.style or "short"] or "hair"
	if style ~= "" then
		table.insert(kit, style)
	end
	for _, x in f.kit or {} do
		local hair = false
		for _, s in STYLE do
			hair = hair or s == x
		end
		if not hair then
			table.insert(kit, x)
		end
	end
	out.kit = kit
	return out
end

-- near — чертёж соседа: лицо и стойка будут другими
local SIZE: { [string]: number } = { small = 0.86, big = 1.15, huge = 1.3 }
function Rig.build(from: Look, near: Rig?): Rig
	local f = if from.me or from.avatar then likeMe(from) else from
	if f.dream and Doll.find then
		Doll.find(f)
	end
	local doll = f.dream and Doll.seats[f.dream]
	if doll then -- слеплен по частям: вещи, краски и головы словаря ему не нужны
		f = table.clone(f)
		f.id, f.plan, f.kit, f.body, f.skin, f.me, f.avatar, f.mat, f.heads, f.headless, f.mount, f.fly = "dream", doll.family, {}, nil, nil, nil, nil, if f.mat == "ghost" then f.mat else nil, nil, nil, nil, nil
		local B = Build.new(f, doll.family, near)
		Doll.build(B)
		local R = Build.finish(B)
		if math.abs(R.scale - 1) < 0.05 then -- рост из паспорта, если слова игрока не задали свой
			R.scale *= SIZE[f.size or ""] or 1
		end
		return R
	end
	if f.kit and Ride.thing(f) == "broom" then -- на метле уже сидят, вторая в руке не нужна
		f = table.clone(f)
		local kit: { string } = {}
		for _, x in f.kit :: { string } do
			if x ~= "broom" then
				table.insert(kit, x)
			end
		end
		f.kit = kit
	end
	local family = if FAMILY[f.plan] then f.plan else "blob"
	local B = Build.new(f, family, near)
	FAMILY[family](B)
	local R = Build.finish(B)
	if #R.legs == 0 then -- без ног не присесть
		R.stance = NOLEGS[R.stance] or R.stance
		if near and near.stance == R.stance then
			R.stance = if R.stance == "hang" then "stately" else "hang"
		end
	end
	return if f.mount then Ride.join(Build, R, f, Rig.build) else R
end

-- Места узлов без движения.
function Rig.rest(R: Rig): { CFrame }
	return Rig.pose(R, {})
end

local function turned(v: { number }): CFrame
	return CFrame.new(v[4] or 0, v[5] or 0, v[6] or 0) * CFrame.Angles(0, rad(v[2]), 0) * CFrame.Angles(rad(v[1]), 0, 0) * CFrame.Angles(0, 0, rad(v[3]))
end

-- Нога куклы — палка от бедра до подошвы: стоит подошвой там, куда её поставили, лишняя длина уходит в тело.
local function stick(F: { CFrame }, leg: Leg, hip: CFrame, foot: CFrame, step: { number }?, d: Vector3, far: number, k: number)
	local own, len = leg.solid :: any, leg.a
	local base = F[1]
	local floor = if step then (step[5] or 0) * k else 0
	if far > len * 1.05 then -- не достаёт: стопа отрывается и идёт за бедром
		d *= len * 1.05 / far
	elseif floor > 0.05 and far < len * 0.6 then -- поджал ноги в прыжке: из тела всё равно видна половина
		d *= len * 0.6 / far
	end
	local sole = hip.Position + d
	-- стопа слеплена с ногой: чем сильнее наклон, тем выше носок, поэтому на полу нога наклоняется вполовину, а верх ездит внутри тела
	local up = -d.Unit
	if floor < 0.02 then
		up = (up + base:VectorToWorldSpace(own.up)).Unit
	end
	local z = foot.LookVector * -1
	z -= up * z:Dot(up)
	z = if z.Magnitude < 1e-3 then hip.LookVector * -1 else z.Unit
	-- носок и пятка не уходят в пол
	local low = math.huge
	for _, s in { own.toe, -own.heel } do
		low = math.min(low, base:PointToObjectSpace(sole + z * s).Y)
	end
	if low < floor - 1e-3 and floor >= -0.01 then
		sole += base.UpVector * (floor - low)
	end
	F[leg.hip] = CFrame.fromMatrix(sole + up * len, up:Cross(z), up, z)
	F[leg.knee] = F[leg.hip] * CFrame.new(0, -len, 0)
	F[leg.foot] = CFrame.new(sole) * foot.Rotation
end

-- Нога из двух костей: стопа стоит там, куда её поставили, колено находит место само.
local function bend(R: Rig, F: { CFrame }, leg: Leg, pose: Pose)
	local step = pose[leg.step]
	local hip = F[R.nodes[leg.hip].p] * R.nodes[leg.hip].at
	local own = pose[R.nodes[leg.hip].name]
	local foot = CFrame.new(leg.rest)
	if step then
		local k = if leg.solid then R.doll.k * (if leg.solid.stiff then 0.2 else 1) else 1
		foot = CFrame.new(leg.rest + Vector3.new(step[4] or 0, step[5] or 0, step[6] or 0) * k) * CFrame.Angles(0, rad(step[2]), 0) * CFrame.Angles(rad(step[1]), 0, rad(step[3]))
	end
	foot = F[1] * foot
	local d = foot.Position - hip.Position
	local far = math.max(d.Magnitude, 1e-3)
	if leg.solid then
		stick(F, leg, hip, foot, step, d, far, R.doll.k)
		return
	end
	local reach = (leg.a + leg.b) * 0.999
	if far > reach then
		d *= reach / far
		foot = CFrame.new(hip.Position + d) * foot.Rotation
		far = reach
	end
	local short = math.abs(leg.a - leg.b) + 0.02
	local dist = math.max(far, short)
	-- вперёд колено смотрит туда же, куда таз, с поправкой на разворот стопы
	local front = (hip.LookVector * -1 + foot.LookVector * -1) * leg.bend
	if own then
		front = (hip * CFrame.Angles(0, rad(own[2]), rad(own[3]))).LookVector * -leg.bend
	end
	if leg.up then
		front = F[1].UpVector * leg.bend
	end
	local down = d.Unit
	front -= down * front:Dot(down)
	front = if front.Magnitude < 1e-3 then hip.UpVector * leg.bend else front.Unit
	local along = (leg.a * leg.a - leg.b * leg.b + dist * dist) / (2 * dist)
	local side = math.sqrt(math.max(0, leg.a * leg.a - along * along))
	local knee = hip.Position + down * along + front * side
	local function aim(from: Vector3, to: Vector3): CFrame
		local up = (from - to).Unit
		local z = front * leg.bend
		z = (z - up * z:Dot(up)).Unit
		return CFrame.fromMatrix(from, up:Cross(z), up, z)
	end
	F[leg.hip] = aim(hip.Position, knee)
	F[leg.knee] = aim(knee, foot.Position)
	F[leg.foot] = foot
end

-- Перья не уходят в пол: опустившуюся часть крыла поднимаем вокруг её сустава, пока нижний угол не окажется над землёй.
local function lift(F: { CFrame }, w: any, node: number, whole: boolean): boolean
	local root = F[node].Position
	local low, spot = 0.01, nil :: Vector3?
	for _, s in w.spots do
		if whole or s[1] == node then
			local at: Vector3 = F[s[1]] * s[2]
			if at.Y < low then
				low, spot = at.Y, at
			end
		end
	end
	if not spot then
		return false
	end
	local d = (spot :: Vector3) - root
	local flat = Vector3.new(d.X, 0, d.Z)
	flat = if flat.Magnitude < 0.05 then F[1].RightVector * w.out else flat.Unit
	local want = math.asin(math.clamp((0.03 - root.Y) / d.Magnitude, -1, 1))
	local turn = want - math.asin(math.clamp(d.Y / d.Magnitude, -1, 1))
	local spin = CFrame.new(root) * CFrame.fromAxisAngle(flat:Cross(Vector3.yAxis), turn) * CFrame.new(-root)
	F[node] = spin * F[node]
	if node == w.wing then
		F[w.tip] = spin * F[w.tip]
	end
	return true
end
local function clear(F: { CFrame }, w: any)
	for _ = 1, 4 do
		local a = lift(F, w, w.wing, false)
		local b = F[w.tip].Y > 0.12 and lift(F, w, w.tip, false) or lift(F, w, w.wing, true)
		if not a and not b then
			return
		end
	end
	local low = 0 -- крыло длиннее, чем высота плеча: остаток просто приподнимаем
	for _, s in w.spots do
		low = math.min(low, (F[s[1]] * s[2]).Y)
	end
	F[w.wing] += Vector3.new(0, -low, 0)
	F[w.tip] += Vector3.new(0, -low, 0)
end

-- Верховой: своя поза под именами «m:…», потом место седла — от него считается наездник.
-- «m:follow» — насколько наездник наклоняется вместе со зверем: 0 сидит прямо, 1 падает с ним.
local function carry(R: Rig, U: any, pose: Pose, F: { CFrame }): CFrame
	local G = Rig.pose(U.R, pose, U.F)
	local k: number, from: number = U.k, U.from
	for i, cf in G do
		F[from + i] = CFrame.new(cf.Position * k) * cf.Rotation
	end
	local s = G[U.node] * U.at
	local follow = pose["m:follow"]
	return CFrame.new(s.Position * k) * CFrame.identity:Lerp(s.Rotation, if follow then follow[1] else 0.5) * U.sit
end

-- Поза → места всех узлов относительно ступней. out переиспользуется каждый кадр.
function Rig.pose(R: Rig, pose: Pose, out: { CFrame }?): { CFrame }
	local F = out or {}
	local U = R.under
	local base = if U then carry(R, U, pose, F) else CFrame.identity
	for i, n in R.nodes do
		if U and i > U.from then
			break
		end
		if not n.leg then
			local at = if n.p == 0 then base * n.at else F[n.p] * n.at
			local v = pose[n.name]
			if v and i == R.index.hip and R.doll then -- ноги куклы короче: присед и шаг меряются ими
				local k = R.doll.k
				at *= CFrame.new((v[4] or 0) * (k - 1), (v[5] or 0) * (k - 1), (v[6] or 0) * (k - 1))
			end
			F[i] = if v then at * turned(v) else at
		elseif n.leg.hip == i then
			bend(R, F, n.leg, pose)
		end
	end
	for _, w in R.wings or {} do
		clear(F, w)
	end
	return F
end

return Rig
