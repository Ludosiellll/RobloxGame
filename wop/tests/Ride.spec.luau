--!strict
-- Езда верхом, невидимка, человек игрока и вещи для броска.
local Rigs = require("./Rigs") :: any

return function(t: any)
	local Rig, Nouns, Kit = Rigs.load("src/shared/Rig"), Rigs.load("src/shared/data/Nouns"), Rigs.load("src/shared/data/Kit")
	local Anim, Ride, Pair = Rigs.load("src/client/Anim"), Rigs.load("src/client/Ride"), Rigs.load("src/shared/rig/Ride")
	local V = Rigs.roblox.Vector3
	local function pair(id: string, mount: any): any
		local f = Rigs.fighter(Nouns, id)
		f.mount = mount
		return Rig.build(f)
	end
	local function pose(R: any, clip: string, at: number, go: any?): { any }
		return Rig.pose(R, Ride.pose(R, clip, at, Anim.sample(R.family, clip, at), go))
	end
	local function good(R: any, name: string)
		local tris = 0
		for _, p in R.pieces do
			tris += if Kit[p.part] then Kit[p.part].tris else 0
		end
		t.truthy(#R.pieces <= Pair.CAP and tris <= 36000, `{name}: деталей {#R.pieces}, треугольников {tris}`)
		t.truthy(R.height * R.scale <= 3.31 and R.width * R.scale <= 4.6, `{name}: {R.height * R.scale} × {R.width * R.scale}`)
		local eyes, under = 0, 0
		for _, p in R.pieces do
			t.truthy(R.nodes[p.node], name)
			if p.node > R.under.from then
				under += 1
			elseif p.tag == "eye" then
				eyes += 1
			end
		end
		t.truthy(eyes > 0 and under > 0, `{name}: глаз {eyes}, верхового {under}`)
	end

	t.test("любой боец едет на любой вещи и на любом семействе", function()
		for _, n in Rigs.all(Nouns) do
			for name in Pair.things do
				good(pair(n.id, name), `{n.id} на {name}`)
			end
			for _, m in { "лошад", "акул", "страус", "дракон", "змея", "паук", "бабушк", "танк", "холодильник", "мыш", "слон" } do
				good(pair(n.id, m), `{n.id} на {m}`)
			end
		end
	end)

	t.test("любое существо годится в верховые", function()
		for _, n in Nouns do
			local R = pair("рыцар", n.id)
			good(R, `рыцарь на {n.id}`)
			for _, clip in { "idle", "run", "jab", "ko" } do
				for i, cf in pose(R, clip, 0.3, { speed = 1, phase = 0.3 }) do
					t.truthy(cf.X == cf.X and cf.Position.Magnitude < 12, `{n.id} {clip} {i}`)
				end
			end
		end
	end)

	t.test("наездник сидит в седле, оба двигаются, удар идёт от наездника", function()
		for _, case in { { "тролл", "лошад" }, { "коров", "scooter" }, { "рыцар", "акул" }, { "ведьм", "broom" }, { "панд", "bike" }, { "ковбо", "дракон" } } do
			local R = pair(case[1], case[2])
			local U, name = R.under, case[1] .. " на " .. case[2]
			local a, b = table.clone(pose(R, "idle", 0.2)), table.clone(pose(R, "idle", 0.9))
			local seat = (a[U.from + U.node] * U.at).Position
			local hip = a[R.index.hip].Position
			t.truthy((V.new(hip.X, 0, hip.Z) - V.new(seat.X, 0, seat.Z)).Magnitude < 0.55 and hip.Y > seat.Y - 0.2, `{name}: таз {hip}, седло {seat}`)
			t.truthy((a[R.index.head or R.index.torso].Position - b[R.index.head or R.index.torso].Position).Magnitude > 0.002, name .. ": наездник замер")
			local x, y = table.clone(pose(R, "walk", 0.1, { speed = 1, phase = 0.1, dist = 0.3, time = 0.1 })), table.clone(pose(R, "walk", 0.1, { speed = 1, phase = 0.55, dist = 1, time = 0.6 }))
			local moved = 0
			for i = U.from + 1, #R.nodes do
				moved = math.max(moved, (x[i].Position - y[i].Position).Magnitude, (x[i].LookVector - y[i].LookVector).Magnitude)
			end
			t.truthy(moved > 0.03, `{name}: верховой стоит {moved}`)
			-- выпад несёт обоих
			local clip = "charge"
			local before, hit = table.clone(pose(R, clip, 0)), table.clone(pose(R, clip, Anim.info(R.family, clip).hit))
			t.truthy(hit[U.from + 1].Z - before[U.from + 1].Z > 0.2, `{name}: верховой не понёс`)
		end
	end)

	t.test("копыта и колёса на земле", function()
		for _, case in { { "тролл", "лошад" }, { "рыцар", "страус" }, { "пират", "moto" }, { "коров", "scooter" }, { "бабушк", "car" } } do
			local R = pair(case[1], case[2])
			local F, low = pose(R, "idle", 0.4), math.huge
			for _, p in R.pieces do
				local cf = F[p.node] * p.cf
				local s = p.size
				low = math.min(low, cf.Y - (math.abs(cf.RightVector.Y) * s.X + math.abs(cf.UpVector.Y) * s.Y + math.abs(cf.LookVector.Y) * s.Z) / 2)
			end
			t.truthy(low > -0.12 and low < 0.3, `{case[1]} на {case[2]}: низ {low}`)
		end
	end)

	t.test("незнакомый верховой не ломает бойца", function()
		local R = pair("рыцар", "чего-нет")
		t.eq(R.under, nil)
	end)

	t.test("невидимка: тело почти прозрачно, глаза и вещи видны", function()
		for _, id in { "человек+sword+cap", "кот+crown", "рыцар", "призрак" } do
			local R = Rig.build(Rigs.fighter(Nouns, id, "ghost"))
			t.eq(R.ghost, true)
			local body, eyes, gear = 0, 0, 0
			for _, p in R.pieces do
				if p.tag == "eye" then
					eyes += 1
					t.truthy(p.trans < 0.3, `{id}: глаз {p.part} {p.trans}`)
				elseif p.tag == "gear" then
					gear += 1
					t.truthy(p.trans < 0.8, `{id}: вещь {p.part} {p.trans}`)
				elseif R.nodes[p.node].name == "torso" and p.trans > 0.8 then
					body += 1
				end
			end
			t.truthy(body > 0 and eyes > 0 and (gear > 0 or not id:find("+")), `{id}: {body} {eyes} {gear}`)
		end
		t.eq(Rig.build(Rigs.fighter(Nouns, "кот")).ghost, nil)
	end)

	t.test("человек игрока: кожа, причёска и одежда из поля me", function()
		local hex = function(c: any): string
			return string.format("#%02x%02x%02x", math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255))
		end
		for style, mesh in Rig.styles do
			local f = Rigs.fighter(Nouns, "человек")
			f.me = { skin = "#8d5524", hair = "#c0392b", style = style, shirt = "#2ecc71", pants = "#34495e" }
			local kit = table.clone(f.kit)
			local R = Rig.build(f)
			local seen = {}
			for _, p in R.pieces do
				seen[p.part] = hex(p.color)
			end
			t.eq(seen.hd_man, "#8d5524")
			t.eq(seen.to_man, "#2ecc71")
			if mesh ~= "" then
				t.eq(seen[mesh], "#c0392b")
			end
			for _, other in Rig.styles do
				t.truthy(other == mesh or other == "" or not seen[other], `{style}: лишние {other}`)
			end
			t.eq(table.concat(f.kit), table.concat(kit)) -- исходный боец не тронут
		end
	end)

	t.test("я без цветов — обычный человек, «я ниндзя» берёт только кожу и волосы", function()
		local f = Rigs.fighter(Nouns, "человек")
		f.me = true
		t.eq(#Rig.build(f).pieces, #Rig.build(Rigs.fighter(Nouns, "человек")).pieces)
		f = Rigs.fighter(Nouns, "ниндз")
		f.me, f.avatar = true, { skin = "#8d5524", hair = "#c0392b", shirt = "#2ecc71" }
		local R = Rig.build(f)
		t.eq(R.f.id, "ниндз")
		t.eq(R.f.colors[1], Rigs.fighter(Nouns, "ниндз").colors[1])
		t.eq(R.f.skin, "#8d5524")
	end)

	t.test("слова словаря доходят до облика: верхом, прозрачный", function()
		local Recipe = require("../src/shared/Recipe") :: any
		local function built(prompt: string): any
			return Rig.build(Recipe.build(Recipe.new(prompt)))
		end
		t.truthy(built("тролль на осле").under)
		t.eq(built("корова на самокате").under.thing, "scooter")
		t.eq(built("ведьма на метле").under.thing, "broom")
		t.eq(built("кот на скейте").under.thing, "skate")
		t.eq(built("knight riding a shark").under.family, "blob")
		t.truthy(built("невидимый кот").ghost and built("прозрачный рыцарь").ghost)
	end)

	t.test("вещи для броска: тридцать шесть, одна сетка, не тяжелее 400", function()
		local seen, n = {}, 0
		for key, x in Rigs.load("src/shared/data/Shots").extra do
			local name = x[1].n
			if name:sub(1, 5) == "toss_" then
				t.truthy(#x == 1 and Kit[name] and Kit[name].tris <= 400, key)
				n += if seen[name] then 0 else 1
				seen[name] = true
			end
		end
		t.eq(n, 36)
		local by = Rigs.load("src/shared/data/Shots").by
		for name, thing in { ["перья"] = "feather", ["бамбук"] = "bamboo", ["украсть ключи"] = "keys", ["погремушка"] = "rattle", ["зелье"] = "potion", ["пульт"] = "remote", ["вишенка"] = "cherry", ["клубок"] = "yarn", ["иголки"] = "needle", ["таблетки"] = "pill", ["грязь"] = "mud", ["наггетс в лоб"] = "nugget", ["гайка на верёвке"] = "hexnut" } do
			t.eq(by[name], thing, name)
			t.truthy(seen["toss_" .. thing], thing)
		end
	end)
end
