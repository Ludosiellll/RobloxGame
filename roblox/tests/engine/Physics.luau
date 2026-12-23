--!strict
-- Детали, сварка, столкновения и лучи. Приближённо: ящики и клинья точные, всё остальное считается ящиком.
-- Тело (assembly) — детали, скреплённые сваркой; хранится место корня, остальные — смещением от него.
local Data = require("./Data") :: any
local Instances = require("./Instances") :: any

local Physics: any = {}

local v3 = Data.v3
local IDENTITY = Data.CFrame.identity
local ZERO = Data.Vector3.zero
local CELL = 8
local sqrt, abs, floor, max, min = math.sqrt, math.abs, math.floor, math.max, math.min

local function prop(d: any, name: string): any
	local v = d.props[name]
	if v == nil then
		return d.desc.props[name].default
	end
	return v
end
Physics.prop = prop

function Physics.new(world: any): any
	return {
		world = world,
		grid = {}, -- ячейка → список тел столкновений
		big = {}, -- слишком большие для сетки
		dirty = {},
		roots = {}, -- незакреплённые корни
		actors = {}, -- персонажи: humanoid → запись
		forces = {}, -- связи, которые тянут тела
		touch = {}, -- детали, у которых слушают Touched
		stamp = 0,
		groups = { Default = {} },
	}
end

--------------------------------------------------------------------- тела и сварка

local function rootOf(d: any): any
	return if d.asm then d.asm.root else d
end
Physics.rootOf = rootOf

local function cfOf(d: any): any
	local asm = d.asm
	if asm and asm.root ~= d then
		return asm.root.cf * d.off
	end
	return d.cf or IDENTITY
end
Physics.cfOf = cfOf

local function touchGrid(d: any)
	if d.col ~= nil then
		d.world.phys.dirty[d] = true
	end
end

local function moved(root: any)
	if root.asm then
		for _, part in root.asm.parts do
			touchGrid(part)
		end
	else
		touchGrid(root)
	end
end

-- Поставить деталь: всё тело едет вместе с ней.
local function setCF(d: any, cf: any)
	local root = rootOf(d)
	root.cf = if root == d then cf else cf * d.off:Inverse()
	root.net = nil
	moved(root)
end
Physics.setCF = setCF

local WELDS = { Weld = true, Motor6D = true, ManualWeld = true, Snap = true, Glue = true, Motor = true }

local function jointEnds(j: any): (any, any)
	if j.desc.name == "RigidConstraint" then
		local a, b = prop(j, "Attachment0"), prop(j, "Attachment1")
		return a and a.parent, b and b.parent
	end
	return prop(j, "Part0"), prop(j, "Part1")
end

local function massOf(d: any): number
	if prop(d, "Massless") then
		return 0
	end
	local s = prop(d, "Size")
	local custom = d.props.CustomPhysicalProperties
	return s.X * s.Y * s.Z * (if custom then custom.Density else 0.7)
end
Physics.massOf = massOf

local function better(a: any, b: any): boolean
	if a.anchored ~= b.anchored then
		return a.anchored
	end
	local pa, pb = prop(a, "RootPriority"), prop(b, "RootPriority")
	if pa ~= pb then
		return pa > pb
	end
	local ha, hb = a.name == "HumanoidRootPart", b.name == "HumanoidRootPart"
	if ha ~= hb then
		return ha
	end
	local ma, mb = massOf(a), massOf(b)
	return if ma ~= mb then ma > mb else a.id < b.id
end

-- Собрать тело заново: обойти сварку от детали, выбрать корень, посчитать смещения.
local function rebuild(start: any)
	local seen: any = { [start] = true }
	local list = { start }
	local i = 1
	while i <= #list do
		local d = list[i]
		for j in d.joints or {} do
			local a, b = jointEnds(j)
			local other = if a == d then b else a
			if other and other.inWorkspace and not seen[other] then
				seen[other] = true
				table.insert(list, other)
			end
		end
		i += 1
	end
	local at: any = {}
	local root = start
	for _, d in list do
		at[d] = cfOf(d)
		d.anchored = prop(d, "Anchored") == true
		if better(d, root) then
			root = d
		end
	end
	local phys = start.world.phys
	for _, d in list do
		phys.roots[d] = nil
		d.asm = nil
		d.off = nil
		d.cf = at[d]
	end
	if not root.anchored then
		phys.roots[root] = true
	end
	if #list == 1 then
		return
	end
	local asm = { root = root, parts = list }
	local placed: any = { [root] = IDENTITY }
	local queue = { root }
	i = 1
	while i <= #queue do
		local d = queue[i]
		for j in d.joints or {} do
			local a, b = jointEnds(j)
			local other = if a == d then b else a
			if other and seen[other] and not placed[other] then
				local rel: any -- место other относительно d
				if WELDS[j.desc.name] then
					local step = prop(j, "C0") * prop(j, "C1"):Inverse()
					rel = if a == d then step else step:Inverse()
				elseif j.desc.name == "RigidConstraint" then
					local step = prop(prop(j, "Attachment0"), "CFrame") * prop(prop(j, "Attachment1"), "CFrame"):Inverse()
					rel = if a == d then step else step:Inverse()
				else
					rel = if a == d then j.rel else j.rel:Inverse()
				end
				placed[other] = placed[d] * rel
				table.insert(queue, other)
			end
		end
		i += 1
	end
	for _, d in list do
		d.asm = asm
		if d ~= root then
			d.off = placed[d]
		end
	end
	moved(root)
end
Physics.rebuild = rebuild

local function joinUpdate(j: any)
	local old = j.ends
	if old then
		j.ends = nil
		for _, d in old do
			d.joints[j] = nil
		end
		for _, d in old do
			if d.inWorkspace then
				rebuild(d)
			end
		end
	end
	if not j.live or not Instances.isBelow(j, j.world.workspace) then
		return
	end
	local a, b = jointEnds(j)
	if not a or not b or a == b or not a.inWorkspace or not b.inWorkspace or prop(j, "Enabled") == false then
		return
	end
	if j.desc.name == "WeldConstraint" then
		j.rel = cfOf(a):Inverse() * cfOf(b)
	end
	j.ends = { a, b }
	for _, d in j.ends do
		d.joints = d.joints or {}
		d.joints[j] = true
	end
	rebuild(a)
end
Physics.joinUpdate = joinUpdate

---------------------------------------------------------------------- тела столкновений

local function removeFromGrid(phys: any, col: any)
	if col.cells then
		for _, cell in col.cells do
			local i = table.find(cell, col)
			if i then
				cell[i] = cell[#cell]
				cell[#cell] = nil
			end
		end
		col.cells = nil
	end
	phys.big[col] = nil
end

function Physics.dropCol(d: any)
	removeFromGrid(d.world.phys, d.col)
	d.world.phys.dirty[d] = nil
	d.col = nil
end

local function cellKey(ix: number, iz: number): number
	return (ix + 2048) * 4096 + iz + 2048
end

local function place(phys: any, d: any)
	local col = d.col
	removeFromGrid(phys, col)
	local solid, query = prop(d, "CanCollide"), prop(d, "CanQuery")
	if not solid and not query and not d.touchy then
		return
	end
	local cf = cfOf(d)
	local size = prop(d, "Size")
	local hx, hy, hz = size.X / 2, size.Y / 2, size.Z / 2
	col.cf, col.hx, col.hy, col.hz = cf, hx, hy, hz
	col.solid, col.query = solid, query
	col.group = prop(d, "CollisionGroup")
	col.wedge = d.desc.name == "WedgePart" or (d.desc.name == "Part" and prop(d, "Shape").Name == "Wedge")
	local ex = abs(cf.a) * hx + abs(cf.b) * hy + abs(cf.c) * hz
	local ey = abs(cf.d) * hx + abs(cf.e) * hy + abs(cf.f) * hz
	local ez = abs(cf.g) * hx + abs(cf.h) * hy + abs(cf.i) * hz
	col.x0, col.x1, col.y0, col.y1, col.z0, col.z1 = cf.X - ex, cf.X + ex, cf.Y - ey, cf.Y + ey, cf.Z - ez, cf.Z + ez
	local ix0, ix1, iz0, iz1 = floor(col.x0 / CELL), floor(col.x1 / CELL), floor(col.z0 / CELL), floor(col.z1 / CELL)
	if (ix1 - ix0 + 1) * (iz1 - iz0 + 1) > 400 then
		phys.big[col] = true
		return
	end
	local cells = {}
	for ix = ix0, ix1 do
		for iz = iz0, iz1 do
			local key = cellKey(ix, iz)
			local cell = phys.grid[key]
			if not cell then
				cell = {}
				phys.grid[key] = cell
			end
			table.insert(cell, col)
			table.insert(cells, cell)
		end
	end
	col.cells = cells
end

local function flush(phys: any)
	if next(phys.dirty) == nil then
		return
	end
	local dirty = phys.dirty
	phys.dirty = {}
	for d in dirty do
		if d.inWorkspace and d.col then
			place(phys, d)
		end
	end
end

-- Все тела столкновений рядом с прямоугольником на полу.
function Physics.near(phys: any, x0: number, x1: number, z0: number, z1: number): { any }
	flush(phys)
	phys.stamp += 1
	local stamp = phys.stamp
	local out = {}
	for col in phys.big do
		table.insert(out, col)
	end
	local grid = phys.grid
	for ix = floor(x0 / CELL), floor(x1 / CELL) do
		for iz = floor(z0 / CELL), floor(z1 / CELL) do
			local cell = grid[cellKey(ix, iz)]
			if cell then
				for _, col in cell do
					if col.stamp ~= stamp then
						col.stamp = stamp
						if col.x1 >= x0 and col.x0 <= x1 and col.z1 >= z0 and col.z0 <= z1 then
							table.insert(out, col)
						end
					end
				end
			end
		end
	end
	return out
end

-- Плоскости тела в его осях: {nx, ny, nz, расстояние}. Клин: высокая сторона сзади (+z), склон смотрит вперёд.
local function planesOf(col: any): { { number } }
	local hx, hy, hz = col.hx, col.hy, col.hz
	local out: { { number } } = { { 1, 0, 0, hx }, { -1, 0, 0, hx }, { 0, -1, 0, hy }, { 0, 0, 1, hz } }
	if col.wedge then
		local m = sqrt(hy * hy + hz * hz)
		table.insert(out, { 0, hz / m, -hy / m, 0 })
	else
		table.insert(out, { 0, 1, 0, hy })
		table.insert(out, { 0, 0, -1, hz })
	end
	return out
end

-- Луч против тела, раздутого на r. Доля пути 0..1 и нормаль в мире; nil — мимо или начало внутри.
function Physics.rayCol(col: any, ox: number, oy: number, oz: number, dx: number, dy: number, dz: number, r: number): (number?, any)
	if max(ox, ox + dx) + r < col.x0 or min(ox, ox + dx) - r > col.x1 or max(oy, oy + dy) + r < col.y0 or min(oy, oy + dy) - r > col.y1 or max(oz, oz + dz) + r < col.z0 or min(oz, oz + dz) - r > col.z1 then
		return nil, nil
	end
	local cf = col.cf
	local px, py, pz = ox - cf.X, oy - cf.Y, oz - cf.Z
	local lx, ly, lz = cf.a * px + cf.d * py + cf.g * pz, cf.b * px + cf.e * py + cf.h * pz, cf.c * px + cf.f * py + cf.i * pz
	local vx, vy, vz = cf.a * dx + cf.d * dy + cf.g * dz, cf.b * dx + cf.e * dy + cf.h * dz, cf.c * dx + cf.f * dy + cf.i * dz
	local t0, t1 = -math.huge, math.huge
	local hit: { number }? = nil
	for _, p in planesOf(col) do
		local dist = p[4] + r - (p[1] * lx + p[2] * ly + p[3] * lz)
		local speed = p[1] * vx + p[2] * vy + p[3] * vz
		if abs(speed) < 1e-12 then
			if dist < 0 then
				return nil, nil
			end
		else
			local t = dist / speed
			if speed < 0 then
				if t > t0 then
					t0 = t
					hit = p
				end
			else
				t1 = min(t1, t)
			end
		end
	end
	if not hit or t0 < 0 or t0 > 1 or t0 > t1 then
		return nil, nil
	end
	local n = hit :: { number }
	return t0, v3(cf.a * n[1] + cf.b * n[2] + cf.c * n[3], cf.d * n[1] + cf.e * n[2] + cf.f * n[3], cf.g * n[1] + cf.h * n[2] + cf.i * n[3])
end
local rayCol = Physics.rayCol

-- Шар против тела: куда и насколько вытолкнуть. nil — не касаются.
function Physics.pushOut(col: any, x: number, y: number, z: number, r: number): (number?, number, number, number)
	if x + r < col.x0 or x - r > col.x1 or y + r < col.y0 or y - r > col.y1 or z + r < col.z0 or z - r > col.z1 then
		return nil, 0, 0, 0
	end
	local cf = col.cf
	local px, py, pz = x - cf.X, y - cf.Y, z - cf.Z
	local lx, ly, lz = cf.a * px + cf.d * py + cf.g * pz, cf.b * px + cf.e * py + cf.h * pz, cf.c * px + cf.f * py + cf.i * pz
	local nx, ny, nz, depth
	if not col.wedge then
		local qx, qy, qz = max(-col.hx, min(col.hx, lx)), max(-col.hy, min(col.hy, ly)), max(-col.hz, min(col.hz, lz))
		local ex, ey, ez = lx - qx, ly - qy, lz - qz
		local d2 = ex * ex + ey * ey + ez * ez
		if d2 >= r * r then
			return nil, 0, 0, 0
		elseif d2 > 1e-12 then
			local d = sqrt(d2)
			nx, ny, nz, depth = ex / d, ey / d, ez / d, r - d
		end
	end
	if not nx then
		-- клин или центр внутри: ближайшая плоскость
		local best: { number }? = nil
		local bestDist = -math.huge
		for _, p in planesOf(col) do
			local dist = p[1] * lx + p[2] * ly + p[3] * lz - p[4]
			if dist > bestDist then
				bestDist = dist
				best = p
			end
		end
		if bestDist >= r then
			return nil, 0, 0, 0
		end
		local b = best :: { number }
		nx, ny, nz, depth = b[1], b[2], b[3], r - bestDist
	end
	return depth, cf.a * nx + cf.b * ny + cf.c * nz, cf.d * nx + cf.e * ny + cf.f * nz, cf.g * nx + cf.h * ny + cf.i * nz
end

function Physics.groupsCollide(phys: any, a: string, b: string): boolean
	local g = phys.groups[a]
	return not (g and g[b] == false)
end

------------------------------------------------------------------------------ лучи

local function filterOf(world: any, params: any): (any) -> boolean
	if not params then
		return function()
			return true
		end
	end
	local v = params.values
	local list = v.FilterDescendantsInstances
	local include = v.FilterType.Name == "Include"
	local set: any = {}
	for _, inst in list do
		set[inst._] = true
	end
	local empty = #list == 0
	return function(d: any): boolean
		if v.RespectCanCollide and not prop(d, "CanCollide") then
			return false
		elseif v.CollisionGroup ~= "Default" and not Physics.groupsCollide(world.phys, v.CollisionGroup, prop(d, "CollisionGroup")) then
			return false
		elseif v.CollisionGroup == "Default" and not Physics.groupsCollide(world.phys, "Default", prop(d, "CollisionGroup")) then
			return false
		end
		if empty then
			return not include
		end
		local at = d
		while at do
			if set[at] then
				return include
			end
			at = at.parent
		end
		return not include
	end
end

-- Детали персонажей не лежат в сетке: их мало, и они двигаются каждый кадр.
local function actorCols(phys: any, x0: number, x1: number, z0: number, z1: number, out: { any })
	for _, actor in phys.actors do
		local at = cfOf(actor.root)
		if at.X + 4 >= x0 and at.X - 4 <= x1 and at.Z + 4 >= z0 and at.Z - 4 <= z1 then
			for _, part in actor.parts do
				if part.inWorkspace and prop(part, "CanQuery") then
					local size, cf = prop(part, "Size"), cfOf(part)
					local r = size.Magnitude / 2
					table.insert(out, { d = part, cf = cf, hx = size.X / 2, hy = size.Y / 2, hz = size.Z / 2, query = true, solid = false, group = prop(part, "CollisionGroup"), x0 = cf.X - r, x1 = cf.X + r, y0 = cf.Y - r, y1 = cf.Y + r, z0 = cf.Z - r, z1 = cf.Z + r })
				end
			end
		end
	end
end

function Physics.cast(world: any, origin: any, direction: any, radius: number, params: any): any
	local phys = world.phys
	local ox, oy, oz, dx, dy, dz = origin.X, origin.Y, origin.Z, direction.X, direction.Y, direction.Z
	if direction.Magnitude > 15000 then
		error("Raycast: direction is longer than 15000 studs", 0)
	end
	local x0, x1, z0, z1 = min(ox, ox + dx) - radius, max(ox, ox + dx) + radius, min(oz, oz + dz) - radius, max(oz, oz + dz) + radius
	local list = Physics.near(phys, x0, x1, z0, z1)
	actorCols(phys, x0, x1, z0, z1, list)
	local passes = filterOf(world, params)
	local best, normal, who = 2, nil :: any, nil :: any
	for _, col in list do
		if col.query then
			local t, n = rayCol(col, ox, oy, oz, dx, dy, dz, radius)
			if t and t < best and passes(col.d) then
				best, normal, who = t, n, col.d
			end
		end
	end
	if not who then
		return nil
	end
	local at = origin + direction * best
	return Data.rayResult(who.proxy, at - normal * radius, normal, direction.Magnitude * best, prop(who, "Material"))
end

-- Детали, чей ящик пересекает шар (обычный запрос по объёму тоже сводится к шару вокруг ящика).
function Physics.overlap(world: any, test: (any) -> boolean, x: number, z: number, reach: number, params: any): { any }
	local phys = world.phys
	local list = Physics.near(phys, x - reach, x + reach, z - reach, z + reach)
	actorCols(phys, x - reach, x + reach, z - reach, z + reach, list)
	local passes = filterOf(world, params)
	local out = {}
	local limit = if params then params.values.MaxParts else 0
	for _, col in list do
		if col.query and test(col) and passes(col.d) then
			table.insert(out, col.d.proxy)
			if limit > 0 and #out >= limit then
				break
			end
		end
	end
	return out
end

---------------------------------------------------------------------- движение тел

local function attachmentCF(a: any): any
	local own = prop(a, "CFrame")
	return if a.parent and a.parent.desc.isa.BasePart then cfOf(a.parent) * own elseif a.parent and a.parent.desc.name == "Attachment" then attachmentCF(a.parent) * own else own
end
Physics.attachmentCF = attachmentCF

-- Какие связи тянут это тело прямо сейчас.
function Physics.forcesOn(phys: any, root: any): { any }
	local out = {}
	for f in phys.forces do
		local a = f.props.Attachment0
		if a and a.parent and a.parent.inWorkspace and rootOf(a.parent) == root and prop(f, "Enabled") ~= false then
			table.insert(out, f)
		end
	end
	return out
end

function Physics.assemblyMass(root: any): number
	if not root.asm then
		return massOf(root)
	end
	local sum = 0
	for _, part in root.asm.parts do
		sum += massOf(part)
	end
	return max(sum, 0.01)
end

local function limited(change: any, most: number): any
	local m = change.Magnitude
	return if m > most and m > 0 then change * (most / m) else change
end

-- Новая скорость тела после всех связей. gravity уже вычтена из velocity.
function Physics.applyForces(world: any, root: any, velocity: any, dt: number): any
	local list = Physics.forcesOn(world.phys, root)
	if #list == 0 then
		return velocity
	end
	local mass = Physics.assemblyMass(root)
	for _, f in list do
		local kind = f.desc.name
		if kind == "LinearVelocity" then
			local most = if prop(f, "ForceLimitsEnabled") then prop(f, "MaxForce") / mass * dt else math.huge
			local mode = prop(f, "VelocityConstraintMode").Name
			local change
			if mode == "Vector" then
				if prop(f, "ForceLimitsEnabled") and prop(f, "ForceLimitMode").Name == "PerAxis" then
					local axes = prop(f, "MaxAxesForce") * (dt / mass)
					local want = prop(f, "VectorVelocity") - velocity
					change = v3(math.clamp(want.X, -axes.X, axes.X), math.clamp(want.Y, -axes.Y, axes.Y), math.clamp(want.Z, -axes.Z, axes.Z))
				else
					change = limited(prop(f, "VectorVelocity") - velocity, most)
				end
			elseif mode == "Line" then
				local dir = prop(f, "LineDirection").Unit
				change = limited(dir * (prop(f, "LineVelocity") - velocity:Dot(dir)), most)
			else
				local a, b = prop(f, "PrimaryTangentAxis").Unit, prop(f, "SecondaryTangentAxis").Unit
				local want = prop(f, "PlaneVelocity")
				change = limited(a * (want.X - velocity:Dot(a)) + b * (want.Y - velocity:Dot(b)), most)
			end
			velocity += change
		elseif kind == "VectorForce" then
			local force = prop(f, "Force")
			if prop(f, "RelativeTo").Name == "Attachment0" then
				force = attachmentCF(f.props.Attachment0):VectorToWorldSpace(force)
			end
			velocity += force * (dt / mass)
		elseif kind == "AlignPosition" then
			local target: any
			if prop(f, "Mode").Name == "OneAttachment" then
				target = prop(f, "Position")
			else
				target = f.props.Attachment1 and attachmentCF(f.props.Attachment1).Position
			end
			if target then
				local gap = target - attachmentCF(f.props.Attachment0).Position
				local want = if prop(f, "RigidityEnabled") then gap / dt else limited(gap * min(prop(f, "Responsiveness"), 1 / dt), prop(f, "MaxVelocity"))
				local most = if prop(f, "RigidityEnabled") then math.huge else prop(f, "MaxForce") / mass * dt
				velocity += limited(want - velocity, most)
			end
		end
	end
	return velocity
end

local function turn(world: any, root: any, dt: number)
	for _, f in Physics.forcesOn(world.phys, root) do
		if f.desc.name == "AlignOrientation" then
			local a = f.props.Attachment0
			local goal = if prop(f, "Mode").Name == "OneAttachment" then prop(f, "CFrame") else f.props.Attachment1 and attachmentCF(f.props.Attachment1)
			if goal then
				local k = if prop(f, "RigidityEnabled") then 1 else 1 - math.exp(-prop(f, "Responsiveness") * dt)
				local want = goal.Rotation * (if a.parent == root then prop(a, "CFrame").Rotation:Inverse() else IDENTITY)
				root.cf = root.cf.Rotation:Lerp(want, k) + root.cf.Position
			end
		end
	end
end

-- Незакреплённое тело без персонажа: тяжесть, связи, пол снизу.
function Physics.stepBody(world: any, root: any, dt: number)
	local gravity = prop(world.workspace, "Gravity")
	local before = root.vel or ZERO
	local velocity = Physics.applyForces(world, root, before - v3(0, gravity * dt, 0), dt)
	local delta = velocity * dt
	local cf = root.cf or IDENTITY
	if prop(root, "CanCollide") and velocity.Y < 0 then
		local half = prop(root, "Size").Y / 2
		local top: number? = nil
		for _, col in Physics.near(world.phys, cf.X, cf.X, cf.Z, cf.Z) do
			if col.solid and rootOf(col.d) ~= root and Physics.groupsCollide(world.phys, prop(root, "CollisionGroup"), col.group) then
				local t = rayCol(col, cf.X, cf.Y, cf.Z, 0, -half + delta.Y, 0, 0)
				if t then
					top = max(top or -math.huge, cf.Y + (-half + delta.Y) * t)
				end
			end
		end
		if top then
			delta = v3(0, top + half - cf.Y, 0)
			velocity = ZERO
		end
	end
	root.vel = velocity
	if delta.Magnitude > 0 then
		root.cf = cf + delta
		moved(root)
	end
	turn(world, root, dt)
end

-- Тело, которым управляет другая машина: плавно едет к последнему присланному месту.
function Physics.stepRemote(root: any, now: number)
	local net = root.net
	if not net then
		return
	end
	local k = min(1, (now - net.at) / net.time)
	root.cf = if k >= 1 then net.to else net.from:Lerp(net.to, k)
	if k >= 1 then
		root.net = nil
	end
	moved(root)
end

-------------------------------------------------------------- свойства и методы деталей

local impl = Instances.impl
local M, G, S = Instances.class("BasePart")

impl.enter.BasePart = function(d: any)
	if not Instances.isBelow(d, d.world.workspace) then
		return
	end
	d.inWorkspace = true
	d.anchored = prop(d, "Anchored") == true
	d.cf = d.cf or IDENTITY
	if not d.actor then
		d.col = d.col or { d = d }
		d.world.phys.dirty[d] = true
	end
	if not d.anchored then
		d.world.phys.roots[d] = true
	end
	for _, j in table.clone(d.waiting or {}) do
		joinUpdate(j)
	end
end
impl.leave.BasePart = function(d: any)
	if not d.inWorkspace then
		return
	end
	d.cf = cfOf(d)
	d.inWorkspace = false
	if d.col then
		removeFromGrid(d.world.phys, d.col)
	end
	d.world.phys.roots[d] = nil
	d.world.phys.dirty[d] = nil
	for j in table.clone(d.joints or {}) do
		joinUpdate(j)
	end
	d.asm = nil
	d.off = nil
end

-- Сварка может появиться раньше своих деталей: она ждёт их и включается, когда обе на месте.
local function watch(j: any)
	local a, b = jointEnds(j)
	for _, d in { a, b } do
		d.waiting = d.waiting or {}
		if not table.find(d.waiting, j) then
			table.insert(d.waiting, j)
		end
	end
	joinUpdate(j)
end
local function unwatch(j: any)
	local a, b = jointEnds(j)
	for _, d in { a, b } do
		local i = d.waiting and table.find(d.waiting, j)
		if i then
			table.remove(d.waiting, i)
		end
	end
	joinUpdate(j)
end
for _, class in { "JointInstance", "WeldConstraint", "RigidConstraint" } do
	impl.enter[class] = watch
	impl.leave[class] = unwatch
	local _, _, set = Instances.class(class)
	for _, name in if class == "RigidConstraint" then { "Attachment0", "Attachment1" } else { "Part0", "Part1", "C0", "C1", "Enabled" } do
		if class ~= "WeldConstraint" or (name ~= "C0" and name ~= "C1") then
			set[name] = function(d: any, v: any)
				d.props[name] = v
				if v == nil then
					d.unset = d.unset or {}
					d.unset[name] = true
				end
				if d.live then
					watch(d)
				end
			end
		end
	end
end
for _, class in { "LinearVelocity", "AlignPosition", "AlignOrientation", "VectorForce", "AngularVelocity" } do
	impl.enter[class] = function(d: any)
		d.world.phys.forces[d] = true
	end
	impl.leave[class] = function(d: any)
		d.world.phys.forces[d] = nil
	end
end
for _, class in { "RodConstraint", "RopeConstraint", "SpringConstraint", "HingeConstraint", "PrismaticConstraint", "BallSocketConstraint", "BodyVelocity", "BodyPosition", "BodyGyro", "Torque", "LineForce", "RocketPropulsion" } do
	impl.enter[class] = function(d: any)
		if Instances.isBelow(d, d.world.workspace) then
			error(`not implemented in mock: {class} in Workspace`, 0)
		end
	end
end

G.CFrame = cfOf
S.CFrame = function(d: any, v: any)
	setCF(d, v)
	if d.world.isServer then
		d.world.engine.network:teleported(rootOf(d))
	end
end
G.Position = function(d: any)
	return cfOf(d).Position
end
S.Position = function(d: any, v: any)
	S.CFrame(d, cfOf(d).Rotation + v)
	Instances.changed(d, "CFrame")
	if d.shared then
		d.world.engine.network:property(d, "CFrame")
	end
end
local function degrees(cf: any): any
	local x, y, z = cf:ToOrientation()
	return v3(math.deg(x), math.deg(y), math.deg(z))
end
G.Orientation = function(d: any)
	return degrees(cfOf(d))
end
S.Orientation = function(d: any, v: any)
	S.CFrame(d, Data.CFrame.fromOrientation(math.rad(v.X), math.rad(v.Y), math.rad(v.Z)) + cfOf(d).Position)
	if d.shared then
		d.world.engine.network:property(d, "CFrame")
	end
end
G.Rotation = function(d: any)
	local x, y, z = cfOf(d):ToEulerAnglesXYZ()
	return v3(math.deg(x), math.deg(y), math.deg(z))
end
S.Rotation = function(d: any, v: any)
	S.CFrame(d, Data.CFrame.Angles(math.rad(v.X), math.rad(v.Y), math.rad(v.Z)) + cfOf(d).Position)
	if d.shared then
		d.world.engine.network:property(d, "CFrame")
	end
end
S.Size = function(d: any, v: any)
	d.props.Size = v3(max(v.X, 0.001), max(v.Y, 0.001), max(v.Z, 0.001))
	touchGrid(d)
end
for _, name in { "CanCollide", "CanQuery", "CanTouch", "CollisionGroup" } do
	S[name] = function(d: any, v: any): any
		if prop(d, name) == v then
			return false
		end
		if name == "CollisionGroup" and not d.world.phys.groups[v] then
			d.world.engine:warn(d.world, `CollisionGroup "{v}" is not registered`)
		end
		d.props[name] = v
		touchGrid(d)
		return nil
	end
end
for _, name in { "Anchored", "RootPriority", "Massless" } do
	S[name] = function(d: any, v: any): any
		if prop(d, name) == v then
			return false
		end
		d.props[name] = v
		if d.inWorkspace then
			rebuild(d)
			if name == "Anchored" then
				d.vel = ZERO
			end
		end
		return nil
	end
end
S.BrickColor = function(d: any, v: any)
	d.props.BrickColor = v
	Instances.write(d, "Color", v.Color)
end
local _, _, partSet = Instances.class("Part")
partSet.Shape = function(d: any, v: any)
	d.props.Shape = v
	touchGrid(d)
end
G.AssemblyLinearVelocity = function(d: any)
	return rootOf(d).vel or ZERO
end
S.AssemblyLinearVelocity = function(d: any, v: any)
	local root = rootOf(d)
	root.vel = v
	if d.world.isServer and root.owner then
		d.world.engine:note("server-velocity", `the server set AssemblyLinearVelocity of {Instances.fullName(d)}, but a client owns it`)
	end
end
G.AssemblyAngularVelocity = function(d: any)
	return rootOf(d).ang or ZERO
end
S.AssemblyAngularVelocity = function(d: any, v: any)
	rootOf(d).ang = v
end
G.AssemblyRootPart = function(d: any)
	return if d.inWorkspace then rootOf(d) else nil
end
G.AssemblyMass = function(d: any)
	return Physics.assemblyMass(rootOf(d))
end
G.AssemblyCenterOfMass = function(d: any)
	return cfOf(rootOf(d)).Position
end
G.Mass = massOf
G.ExtentsSize = function(d: any)
	return prop(d, "Size")
end
G.ExtentsCFrame = cfOf
G.CenterOfMass = function()
	return ZERO
end
M.GetMass = massOf
M.IsGrounded = function(d: any)
	return rootOf(d).anchored == true
end
M.ApplyImpulse = function(d: any, v: any)
	local root = rootOf(d)
	root.vel = (root.vel or ZERO) + v / Physics.assemblyMass(root)
end
M.ApplyAngularImpulse = function() end
M.GetVelocityAtPosition = function(d: any)
	return rootOf(d).vel or ZERO
end
M.GetConnectedParts = function(d: any)
	local out = {}
	for _, part in if d.asm then d.asm.parts else { d } do
		table.insert(out, part.proxy)
	end
	return out
end
M.CanCollideWith = function(d: any, other: any)
	return prop(d, "CanCollide") and prop(other._, "CanCollide") and Physics.groupsCollide(d.world.phys, prop(d, "CollisionGroup"), prop(other._, "CollisionGroup"))
end
M.GetTouchingParts = function(d: any)
	return Physics.partsIn(d.world, cfOf(d), prop(d, "Size"), nil, d)
end
local function ownership(d: any, name: string)
	if not d.world.isServer then
		error(`Network Ownership API ({name}) can only be called from the Server`, 0)
	elseif not d.inWorkspace then
		error(`Can only call Network Ownership API for a part that is descendent of Workspace`, 0)
	elseif rootOf(d).anchored then
		error(`Network Ownership API cannot be called on Anchored parts or parts welded to Anchored parts.`, 0)
	end
end
M.SetNetworkOwner = function(d: any, player: any)
	ownership(d, "SetNetworkOwner")
	local root = rootOf(d)
	root.explicitOwner = true
	root.owner = if player then player._ else nil
	d.world.engine.network:owned(root)
end
M.GetNetworkOwner = function(d: any)
	ownership(d, "GetNetworkOwner")
	local owner = rootOf(d).owner
	return if owner then owner.proxy else nil
end
M.CanSetNetworkOwnership = function(d: any): (boolean, string?)
	local ok, err = pcall(ownership, d, "CanSetNetworkOwnership")
	return ok, if ok then nil else tostring(err)
end
M.SetNetworkOwnershipAuto = function(d: any)
	ownership(d, "SetNetworkOwnershipAuto")
	rootOf(d).explicitOwner = false
end
M.GetNetworkOwnershipAuto = function(d: any)
	ownership(d, "GetNetworkOwnershipAuto")
	return rootOf(d).explicitOwner ~= true
end
for _, name in { "Touched", "TouchEnded" } do
	Instances.onSignal[name] = function(d: any)
		if d.desc.isa.BasePart then
			d.world.phys.touch[d] = true
			d.touchy = true
			touchGrid(d)
		end
	end
end

local _, AG, AS = Instances.class("Attachment")
AG.WorldCFrame = attachmentCF
AG.WorldPosition = function(d: any)
	return attachmentCF(d).Position
end
AG.WorldOrientation = function(d: any)
	return degrees(attachmentCF(d))
end
AG.WorldAxis = function(d: any)
	return attachmentCF(d).XVector
end
AG.WorldSecondaryAxis = function(d: any)
	return attachmentCF(d).YVector
end
AS.WorldCFrame = function(d: any, v: any)
	Instances.write(d, "CFrame", if d.parent and d.parent.desc.isa.BasePart then cfOf(d.parent):Inverse() * v else v)
end
AS.WorldPosition = function(d: any, v: any)
	Instances.write(d, "Position", if d.parent and d.parent.desc.isa.BasePart then cfOf(d.parent):PointToObjectSpace(v) else v)
end
AG.Position = function(d: any)
	return prop(d, "CFrame").Position
end
AS.Position = function(d: any, v: any)
	Instances.write(d, "CFrame", prop(d, "CFrame").Rotation + v)
end
AG.Orientation = function(d: any)
	return degrees(prop(d, "CFrame"))
end
AS.Orientation = function(d: any, v: any)
	Instances.write(d, "CFrame", Data.CFrame.fromOrientation(math.rad(v.X), math.rad(v.Y), math.rad(v.Z)) + prop(d, "CFrame").Position)
end
AG.Axis = function(d: any)
	return prop(d, "CFrame").XVector
end
AS.Axis = function(d: any, v: any)
	local cf = prop(d, "CFrame")
	local x = v.Unit
	local y = if abs(x.Y) > 0.99 then v3(1, 0, 0) else v3(0, 1, 0)
	local z = x:Cross(y).Unit
	Instances.write(d, "CFrame", Data.CFrame.fromMatrix(cf.Position, x, z:Cross(x), z))
end
AG.SecondaryAxis = function(d: any)
	return prop(d, "CFrame").YVector
end

--------------------------------------------------------------------- модели и повороты

local PM = Instances.class("PVInstance")

local function boundsOf(d: any): (any, any)
	local lo: any, hi: any = nil, nil
	Instances.eachBelow(d, function(x: any)
		if x.desc.isa.BasePart then
			local cf, s = cfOf(x), prop(x, "Size") * 0.5
			local e = v3(abs(cf.a) * s.X + abs(cf.b) * s.Y + abs(cf.c) * s.Z, abs(cf.d) * s.X + abs(cf.e) * s.Y + abs(cf.f) * s.Z, abs(cf.g) * s.X + abs(cf.h) * s.Y + abs(cf.i) * s.Z)
			local p = cf.Position
			lo = if lo then lo:Min(p - e) else p - e
			hi = if hi then hi:Max(p + e) else p + e
		end
	end)
	if not lo then
		return ZERO, ZERO
	end
	return (lo + hi) * 0.5, hi - lo
end

local function pivotOf(d: any): any
	if d.desc.isa.BasePart then
		return cfOf(d) * prop(d, "PivotOffset")
	elseif d.desc.isa.Model then
		local primary = d.props.PrimaryPart
		if primary then
			return cfOf(primary) * prop(primary, "PivotOffset")
		elseif d.props.WorldPivot then
			return d.props.WorldPivot
		end
		return Data.CFrame.new((boundsOf(d)))
	end
	return prop(d, "CFrame")
end
Physics.pivotOf = pivotOf

function Physics.pivotTo(d: any, target: any)
	if d.desc.isa.BasePart then
		Instances.write(d, "CFrame", target * prop(d, "PivotOffset"):Inverse())
		return
	end
	local step = target * pivotOf(d):Inverse()
	local done: any = {}
	Instances.eachBelow(d, function(x: any)
		if x.desc.isa.BasePart then
			local root = rootOf(x)
			if not done[root] then
				done[root] = true
				Instances.write(root, "CFrame", step * cfOf(root))
			end
		elseif x.desc.isa.Model and x.props.WorldPivot then
			x.props.WorldPivot = step * x.props.WorldPivot
		end
	end)
	if d.desc.isa.Model and not d.props.PrimaryPart then
		d.props.WorldPivot = target
	end
end
PM.GetPivot = pivotOf
PM.PivotTo = Physics.pivotTo

local MM, MG, MS = Instances.class("Model")
MG.WorldPivot = pivotOf
MS.WorldPivot = function(d: any, v: any)
	d.props.WorldPivot = v
end
MM.GetBoundingBox = function(d: any)
	local middle, size = boundsOf(d)
	return Data.CFrame.new(middle), size
end
MM.GetExtentsSize = function(d: any)
	local _, size = boundsOf(d)
	return size
end
MM.MoveTo = function(d: any, position: any)
	Physics.pivotTo(d, pivotOf(d).Rotation + position)
end
MM.TranslateBy = function(d: any, by: any)
	Physics.pivotTo(d, pivotOf(d) + by)
end
MM.SetPrimaryPartCFrame = Physics.pivotTo
MM.GetPrimaryPartCFrame = pivotOf
MM.GetScale = function(d: any)
	return d.scale or 1
end
MM.ScaleTo = function(d: any, scale: any)
	if scale <= 0 then
		error("Model:ScaleTo: scale must be positive", 0)
	end
	local k = scale / (d.scale or 1)
	d.scale = scale
	local pivot = pivotOf(d)
	Instances.eachBelow(d, function(x: any)
		if x.desc.isa.BasePart then
			local rel = pivot:Inverse() * cfOf(x)
			Instances.write(x, "Size", prop(x, "Size") * k)
			local root = rootOf(x)
			if root == x then
				Instances.write(x, "CFrame", pivot * (rel.Rotation + rel.Position * k))
			else
				x.off = x.off.Rotation + x.off.Position * k
			end
		elseif x.desc.isa.Attachment then
			local cf = prop(x, "CFrame")
			Instances.write(x, "CFrame", cf.Rotation + cf.Position * k)
		end
	end)
end

----------------------------------------------------------------------------- WorldRoot

local WM = Instances.class("WorldRoot")
WM.Raycast = function(d: any, origin: any, direction: any, params: any)
	return Physics.cast(d.world, origin, direction, 0, params)
end
WM.Spherecast = function(d: any, origin: any, radius: any, direction: any, params: any)
	return Physics.cast(d.world, origin, direction, radius, params)
end
WM.Blockcast = function(d: any, cf: any, size: any, direction: any, params: any)
	return Physics.cast(d.world, cf.Position, direction, min(size.X, size.Y, size.Z) / 2, params)
end
function Physics.partsIn(world: any, cf: any, size: any, params: any, skip: any): { any }
	local s = size * 0.5
	local out = Physics.overlap(world, function(col: any): boolean
		if col.d == skip then
			return false
		end
		-- центр тела в осях ящика и половины размеров; для повёрнутых тел с запасом
		local p = cf:PointToObjectSpace(col.cf.Position)
		local e = v3((col.x1 - col.x0) / 2, (col.y1 - col.y0) / 2, (col.z1 - col.z0) / 2)
		return abs(p.X) < s.X + e.X and abs(p.Y) < s.Y + e.Y and abs(p.Z) < s.Z + e.Z
	end, cf.X, cf.Z, s.Magnitude, params)
	return out
end
WM.GetPartBoundsInBox = function(d: any, cf: any, size: any, params: any)
	return Physics.partsIn(d.world, cf, size, params, nil)
end
WM.GetPartBoundsInRadius = function(d: any, at: any, radius: any, params: any)
	return Physics.overlap(d.world, function(col: any): boolean
		return Physics.pushOut(col, at.X, at.Y, at.Z, radius) ~= nil
	end, at.X, at.Z, radius, params)
end
WM.GetPartsInPart = function(d: any, part: any, params: any)
	return Physics.partsIn(d.world, cfOf(part._), prop(part._, "Size"), params, part._)
end
WM.BulkMoveTo = function(_d: any, parts: any, cframes: any, _mode: any)
	if #parts ~= #cframes then
		error("BulkMoveTo: the part list and the CFrame list have different lengths", 0)
	end
	for i, part in parts do
		if not Instances.isInstance(part) or not part._.desc.isa.BasePart then
			error(`BulkMoveTo: item {i} is not a BasePart`, 0)
		end
		Instances.write(part._, "CFrame", Instances.convert("CFrame", cframes[i], "BulkMoveTo"))
	end
end

local function group(d: any, name: string): any
	local g = d.world.phys.groups[name]
	if not g then
		error(`Collision group "{name}" is not registered`, 0)
	end
	return g
end
local function registerGroup(d: any, name: any)
	d.world.phys.groups[name] = d.world.phys.groups[name] or {}
	d.world.engine.network:groups(d.world)
end
local function setCollidable(d: any, a: any, b: any, on: any)
	group(d, a)[b] = on
	group(d, b)[a] = on
	d.world.engine.network:groups(d.world)
end
local PS = Instances.class("PhysicsService")
for _, methods in { WM, PS } do
	methods.RegisterCollisionGroup = registerGroup
	methods.CollisionGroupSetCollidable = setCollidable
	methods.CollisionGroupsAreCollidable = function(d: any, a: any, b: any)
		return group(d, a)[b] ~= false
	end
	methods.IsCollisionGroupRegistered = function(d: any, name: any)
		return d.world.phys.groups[name] ~= nil
	end
	methods.GetRegisteredCollisionGroups = function(d: any)
		local out = {}
		for name in d.world.phys.groups do
			table.insert(out, { name = name, mask = 0 })
		end
		return out
	end
end

return Physics
