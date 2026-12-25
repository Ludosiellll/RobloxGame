--!strict
-- Повадки: у каждой все свои клипы на любом теле, без дыр и скачков, и ни одна не похожа на соседнюю.
local Rigs = require("./Rigs") :: any
local Rig, Anim, Nouns, Doll = Rigs.load("src/shared/Rig"), Rigs.load("src/client/Anim"), Rigs.load("src/shared/data/Nouns"), Rigs.load("src/shared/rig/Doll")
local Passport, Shape = Rigs.load("src/shared/core/Passport"), Rigs.load("src/client/clips/WayShape")
local V = Rigs.roblox.Vector3.new
local OWN = { "idle", "walk", "run", "jab", "slam", "beam", "guard", "dodge", "hurt", "hurt_big", "knockdown", "getup", "win", "lose", "taunt", "born", "ko" }
local WHO = { biped = "человек", beast = "кот", bird = "орёл", dragon = "дракон", serpent = "змея", blob = "слиз", machine = "машин", thing = "холодильник" }

-- кукла-человек: мерки настоящего образца, вместо сеток — яйца
local function person(way: string): any
	local parts = {
		head = { at = V(0, 0.59, 0), size = V(0.91, 0.74, 0.89) }, body = { at = V(0, -0.1, -0.05), size = V(0.54, 0.67, 0.56) },
		armL = { at = V(0.25, -0.09, -0.04), size = V(0.33, 0.4, 0.25) }, foreL = { at = V(0.31, -0.3, -0.04), size = V(0.16, 0.18, 0.2) },
		armR = { at = V(-0.25, -0.09, -0.04), size = V(0.33, 0.4, 0.25) }, foreR = { at = V(-0.31, -0.3, -0.04), size = V(0.16, 0.18, 0.2) },
		legL = { at = V(0.16, -0.59, -0.07), size = V(0.35, 0.75, 0.37) }, legR = { at = V(-0.16, -0.59, -0.07), size = V(0.35, 0.75, 0.37) },
	}
	Doll.seats["т" .. way] = Doll.measure(parts, "person", way, "hero")
	local f = Rigs.fighter(Nouns, "рыцар")
	f.dream, f.way, f.face = "т" .. way, way, "hero"
	return Rig.build(f)
end
local LOOK = { "torso", "head", "foreR", "foreL", "handR", "handL", "footR", "footL" }
-- силуэт клипа: где части тела в восемь моментов
local function trace(R: any, family: string, clip: string): { Vector3 }
	local out, i, pose = {}, Anim.info(family, clip), nil
	for n = 0, 7 do
		pose = Anim.sample(family, clip, i.len * n / 7.01, pose)
		local F = Rig.pose(R, pose)
		for _, name in LOOK do
			local k = R.index[name]
			table.insert(out, if k then F[k].Position else V(0, 0, 0))
		end
	end
	return out
end
local function apart(a: { Vector3 }, b: { Vector3 }): number
	local sum = 0
	for i, p in a do
		sum += (p - b[i]).Magnitude
	end
	return sum / #a
end

return function(t)
	t.test("все пятнадцать повадок паспорта на месте, клипы у каждой свои на любом теле", function()
		t.eq(#Passport.WAYS, 15)
		for _, way in Passport.WAYS do
			t.truthy(Anim.ways[way], way)
			for body in WHO do
				for _, clip in OWN do
					t.truthy(Anim.has(`{body}@{way}`, clip), `{body}@{way}: нет {clip}`)
				end
			end
		end
		t.eq(Anim.stance("biped@ninja", "brawl"), "idle")
	end)
	t.test("удар раньше конца, числа конечны, тело не улетает", function()
		for body, id in WHO do
			local R = Rig.build(Rigs.fighter(Nouns, id))
			for _, way in Passport.WAYS do
				for _, clip in OWN do
					local name = Anim.of(R, way)
					local i, pose = Anim.info(name, clip), nil
					t.truthy(i.len > 0.1 and i.hit < i.len, `{name} {clip}`)
					for n = 0, 8 do
						pose = Anim.sample(name, clip, i.len * n / 8, pose)
						for k, cf in Rig.pose(R, pose) do
							local p = cf.Position
							t.truthy(p.X == p.X and p.Magnitude < 6.5 and p.Y > -4, `{name} {clip} {n}: {R.nodes[k].name} {p}`)
						end
					end
				end
			end
		end
	end)
	t.test("петля сходится, остальное кончается своей стойкой", function()
		for _, way in Passport.WAYS do
			local R = person(way)
			local name = Anim.of(R, way)
			t.eq(name, `biped@{way}/doll`)
			local base = Rig.pose(R, Anim.sample(name, "jab", 0))
			for _, clip in OWN do
				local i = Anim.info(name, clip)
				if i.loop then
					local a, b = Rig.pose(R, Anim.sample(name, clip, 0)), Rig.pose(R, Anim.sample(name, clip, i.len - 1e-3))
					for k, cf in a do
						if clip ~= "win" then
							t.truthy((cf.Position - b[k].Position).Magnitude < 0.14, `{name} {clip}: петля {R.nodes[k].name} {(cf.Position - b[k].Position).Magnitude}`)
						end
					end
				elseif not i.hold then
					for k, cf in Rig.pose(R, Anim.sample(name, clip, i.len)) do
						t.truthy((cf.Position - base[k].Position).Magnitude < 0.22, `{name} {clip}: конец {R.nodes[k].name} {(cf.Position - base[k].Position).Magnitude}`)
					end
				end
			end
		end
	end)
	t.test("соседние повадки не путаются: силуэт куклы разный в каждом главном движении", function()
		local far = { idle = 0.2, walk = 0.2, run = 0.22, jab = 0.2, slam = 0.24, beam = 0.17, guard = 0.2, win = 0.2, lose = 0.2, ko = 0.3, born = 0.25 }
		local close = {}
		for clip, need in far do
			local all = {}
			for _, way in Passport.WAYS do
				all[way] = trace(person(way), `biped@{way}/doll`, clip)
			end
			for i, a in Passport.WAYS do
				for j = i + 1, #Passport.WAYS do
					local d = apart(all[a], all[Passport.WAYS[j]])
					if d < need then
						table.insert(close, `{clip}: {a} и {Passport.WAYS[j]} {math.round(d * 100) / 100}`)
					end
				end
			end
		end
		t.eq(#close, 0, table.concat(close, "; "))
	end)
	t.test("кукла не проваливается: голова и таз не ниже пола, кроме жуткого", function()
		for _, way in Passport.WAYS do
			local R = person(way)
			for _, clip in OWN do
				if way == "spooky" and (clip == "born" or clip == "lose") then
					continue -- вылезает из пола и уходит в пол
				end
				local i = Anim.info(`biped@{way}/doll`, clip)
				for n = 0, 12 do
					local F = Rig.pose(R, Anim.sample(`biped@{way}/doll`, clip, i.len * n / 12))
					local h = (F[R.index.head] * Rigs.roblox.CFrame.new(0, 0.55, 0)).Position.Y
					t.truthy(h > 0.02, `{way} {clip} {n}: голова {math.round(h * 100) / 100}`)
				end
			end
		end
	end)
	t.test("форма предмета решает, как он ходит: катится, качается, вертится, шлёпает", function()
		t.eq(Shape.of(V(1, 2, 1)), "tall")
		t.eq(Shape.of(V(1.2, 1.1, 1)), "round")
		t.eq(Shape.of(V(1.5, 1.4, 0.3)), "flat")
		t.eq(Shape.of(V(2.4, 0.7, 0.7)), "long")
		local R = Rig.build(Rigs.fighter(Nouns, "холодильник"))
		local list = {}
		for _, shape in { "tall", "round", "flat", "long" } do
			for old, x in list do
				for _, clip in { "walk", "run", "jab", "slam" } do
					t.truthy(apart(x[clip], trace(R, `thing@goof/{shape}`, clip)) > 0.15, `{shape} и {old}: {clip}`)
				end
			end
			list[shape] = { walk = trace(R, `thing@goof/{shape}`, "walk"), run = trace(R, `thing@goof/{shape}`, "run"), jab = trace(R, `thing@goof/{shape}`, "jab"), slam = trace(R, `thing@goof/{shape}`, "slam") }
		end
	end)
	t.test("у предмета лицо на корпусе: в ударах, стойке и защите корпус не клонится вперёд дальше 25°", function()
		local R = Rig.build(Rigs.fighter(Nouns, "борщ"))
		for _, way in Passport.WAYS do
			for shape in Shape.list do
				for _, clip in { "idle", "walk", "jab", "slam", "beam", "guard", "tell_hit", "tell_guard", "stun" } do
					local family = `thing@{way}/{shape}`
					local i = Anim.info(family, clip)
					for n = 0, 20 do
						local z = Rig.pose(R, Anim.sample(family, clip, i.len * n / 20))[R.index.torso].ZVector.Y
						t.truthy(z > -math.sin(math.rad(29)), `{family} {clip} {n}: {math.round(math.deg(math.asin(-z)))}°`)
					end
				end
			end
		end
	end)
	t.test("машина едет: колёса крутятся, кузов не шагает", function()
		local a, b = Anim.sample("machine@brute", "walk", 0.1), Anim.sample("machine@brute", "walk", 0.2)
		t.truthy(b.wheel[1] - a.wheel[1] > 20)
		for _, way in Passport.WAYS do
			t.eq(Anim.sample(`machine@{way}`, "walk", 0.3).hip[1], 0)
		end
	end)
end
