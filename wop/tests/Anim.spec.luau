--!strict
-- Клипы: полный набор у каждого семейства, удар внутри клипа, без скачков и дыр; кукла целиком на поддельном мире.
local Rigs = require("./Rigs") :: any
local Rig = Rigs.load("src/shared/Rig")
local Anim = Rigs.load("src/client/Anim")
local Nouns = Rigs.load("src/shared/data/Nouns")
local Face = Rigs.load("src/client/Face")

local WHO = { biped = "человек", beast = "кот", bird = "орёл", dragon = "дракон", serpent = "змея", blob = "слиз", machine = "машин", thing = "холодильник" }
local LIVE = { "tail", "wing", "tip", "ear", "trunk", "ten", "fin", "rotor", "turret", "boom", "sting", "claw", "wheel", "prop" }
local function alive(name: string): boolean
	if name:match("%d$") then
		return true
	end
	for _, x in LIVE do
		if name:sub(1, #x) == x then
			return true
		end
	end
	return false
end

return function(t)
	t.test("у двуногих не меньше тридцати клипов, у остальных все основные свои", function()
		t.truthy(#Anim.list("biped") >= 30, tostring(#Anim.list("biped")))
		for family in WHO do
			local own = {}
			for _, c in Anim.list(family) do
				own[c] = true
			end
			for _, c in Anim.basic do
				t.truthy(own[c], `{family}: нет {c}`)
			end
		end
	end)

	t.test("удар раньше конца, числа конечны, позы не улетают", function()
		for family, id in WHO do
			local R = Rig.build(Rigs.fighter(Nouns, id))
			local names = Anim.list(family)
			for _, extra in { "throw", "summon", "glitch", "win3", "нет такого" } do
				table.insert(names, extra)
			end
			for _, clip in names do
				local i = Anim.info(family, clip)
				t.truthy(i.len > 0.1 and i.hit < i.len, `{family} {clip}`)
				local pose
				for n = 0, 12 do
					pose = Anim.sample(family, clip, i.len * n / 12, pose)
					for k, cf in Rig.pose(R, pose) do
						local p = cf.Position
						t.truthy(p.X == p.X and p.Magnitude < 5, `{family} {clip} {n}: {R.nodes[k].name} {p}`)
					end
				end
			end
		end
	end)

	t.test("клип кончается стойкой, петля сходится, движение без рывков", function()
		for family in WHO do
			local base = Anim.sample(family, "jab", 0)
			for _, clip in Anim.list(family) do
				local i = Anim.info(family, clip)
				if clip == "glitch" then
					continue -- дёргается нарочно
				elseif i.loop then
					local a, b = Anim.sample(family, clip, 0), Anim.sample(family, clip, i.len - 1e-4)
					for name, v in a do
						if not alive(name) and family ~= "serpent" then -- змея вьётся по общему времени, не по клипу
							for k = 1, 6 do
								local d = math.abs(v[k] - b[name][k]) % 360
								t.truthy(math.min(d, 360 - d) < (if k < 4 then 4 else 0.05), `{family} {clip}: петля {name}[{k}] {v[k]} → {b[name][k]}`)
							end
						end
					end
				elseif not i.hold then
					local z = Anim.sample(family, clip, i.len)
					for name, v in z do
						if not alive(name) then
							for k = 1, 6 do
								local d = math.abs(v[k] - (if base[name] then base[name][k] else 0)) % 360
								t.truthy(math.min(d, 360 - d) < (if k < 4 then 7 else 0.12), `{family} {clip}: конец {name}[{k}] {v[k]}`)
							end
						end
					end
				end
			end
		end
	end)

	t.test("в секунду удара кулак дальше всего впереди", function()
		for _, id in { "человек", "горилл", "холодильник", "дракон" } do
			local R = Rig.build(Rigs.fighter(Nouns, id))
			local function reach(at: number): number
				local F = Rig.pose(R, Anim.sample(R.family, "jab", at))
				return math.max(F[R.index.handR].Z, F[R.index.handL].Z)
			end
			local hit = Anim.info(R.family, "jab").hit
			t.truthy(reach(hit) > reach(0) + 0.4 and reach(hit) > reach(0.1), `{id}: {reach(0)} → {reach(hit)}`)
		end
	end)

	t.test("нравы из Looks известны лицу", function()
		for _, n in Rigs.all(Nouns) do
			local mood = Rig.build(Rigs.fighter(Nouns, n.id)).mood
			t.truthy(Anim.faces[mood], `{n.id}: {mood}`)
			local R = Rig.build(Rigs.fighter(Nouns, n.id))
			if next(R.mouths) then
				for name, e in Anim.faces do
					t.truthy(R.mouths[Face.mouth(R, e)], `{n.id}: нет рта для {name}`)
				end
			end
		end
	end)

	t.test("стойки: у двуногого и зверя свои клипы, соседи по папке стоят по-разному", function()
		for _, x in { "box", "boast", "slouch", "stately", "bounce", "sneak" } do
			t.eq(Anim.stance("biped", x), if x == "box" then Anim.stance("biped", "box") else "idle_" .. x)
			t.truthy(x == "box" or Anim.stance("beast", x) == "idle_" .. x, x)
		end
		t.eq(Anim.stance("machine", "boast"), "idle")
		t.eq(Anim.stance("serpent", nil), "idle")
		-- стойки на глаз разные: кулаки далеко друг от друга хотя бы у одной пары рук
		local R = Rig.build(Rigs.fighter(Nouns, "человек"))
		local seen: { any } = {}
		for _, x in { "box", "boast", "slouch", "stately", "bounce", "sneak" } do
			local F = Rig.pose(R, Anim.sample("biped", Anim.stance("biped", x), 0.3))
			local now = { F[R.index.handR].Position, F[R.index.handL].Position, F[R.index.head].Position }
			for _, old in seen do
				local far = 0
				for i, p in now do
					far = math.max(far, (p - old[i]).Magnitude)
				end
				t.truthy(far > 0.22, `{x}: {far}`)
			end
			table.insert(seen, now)
		end
	end)

	t.test("смешивание: края точны, полный оборот не раскручивается назад", function()
		local a, b = { hip = { 0, 350, 0, 0, 0, 0 } }, { hip = { 10, 0, 0, 0, 1, 0 } }
		t.near(Anim.mix(a, b, 0).hip[2], 350)
		t.near(Anim.mix(a, b, 0.5).hip[2], 355)
		t.near(Anim.mix(a, b, 1).hip[5], 1)
	end)

	t.test("кукла: ставится, бьёт, моргает, рассыпается и не оставляет мусора", function()
		local moved = 0
		local function instance(class: string): any
			local kids, self = {}, nil :: any
			local data: any = { ClassName = class }
			local api: any = {
				IsA = function(_, c) return c == class or c == "BasePart" and class == "Part" end,
				IsDescendantOf = function(_, x) return x.ClassName == "Workspace" and data.Parent ~= nil or class == "Folder" end,
				FindFirstChild = function() return nil end,
				Destroy = function()
					data.Parent, data.Dead = nil, true
				end,
			}
			self = setmetatable({}, { __index = function(_, k)
				return if api[k] then api[k] else data[k]
			end, __newindex = function(_, k, v)
				data[k] = v
			end })
			data.kids = kids
			return self
		end
		local world = instance("Workspace")
		world.BulkMoveTo = function(_, parts, cfs)
			moved = #parts
			t.eq(#parts, #cfs)
			for _, cf in cfs do
				t.truthy(cf.X == cf.X)
			end
		end
		Rigs.extra.Instance = { new = instance }
		Rigs.extra.game = { GetService = function(_, name)
			return if name == "Workspace" then world else instance(name)
		end }
		local Puppet = Rigs.load("src/client/Puppet")
		local CF, V3 = Rigs.roblox.CFrame, Rigs.roblox.Vector3
		for _, id in { "рыцар", "кот", "орёл", "слиз", "танк" } do
			local P = Puppet.new(Rigs.fighter(Nouns, id), 1.8, instance("Folder"))
			Puppet.look(P, V3.new(0, 3, 9))
			Puppet.move(P, 1.6)
			for i = 1, 30 do
				Puppet.step(P, CF.new(0, 0, i * 0.1), 1 / 60)
			end
			local hit, len = Puppet.play(P, "slam", { speed = 2 })
			t.truthy(hit > 0 and hit < len)
			Puppet.squash(P, 1)
			Puppet.shake(P, 1)
			Puppet.flash(P)
			for _ = 1, 90 do
				Puppet.step(P, CF.new(0, 0, 3), 1 / 60)
			end
			Puppet.flush()
			t.truthy(P.act == nil, "клип не кончился")
			t.truthy(math.abs(P.sq) < 0.02, "пружина не успокоилась")
			t.eq(moved % #P.parts, 0)
			t.truthy(Puppet.at(P, "top").Y > Puppet.at(P, "waist").Y, id)
			Puppet.play(P, "ko")
			for _ = 1, 200 do
				Puppet.step(P, CF.new(0, 0, 3), 1 / 60)
			end
			t.truthy(P.act and P.act.clip == "ko", "нокаут должен держаться")
			local bits = Puppet.shatter(P)
			t.truthy(#bits > 5 and #bits <= #P.parts)
			Puppet.step(P, CF.new(0, 0, 3), 1 / 60)
			moved = -1
			Puppet.flush()
			t.eq(moved, -1, "после рассыпания в очереди остались детали")
		end
	end)
end
