--!strict
-- Чертёж бойца: у каждого слова словаря есть своё тело, узлы и точки целы, ноги стоят на земле, вес в пределах.
local Rigs = require("./Rigs") :: any
local Rig = Rigs.load("src/shared/Rig")
local Kit = Rigs.load("src/shared/data/Kit")
local Looks = Rigs.load("src/shared/data/Looks")
local Materials = Rigs.load("src/shared/Materials")
local Nouns = Rigs.load("src/shared/data/Nouns")
local Traits = Rigs.load("src/shared/data/Traits")

local function finite(v: Vector3): boolean
	return v.X == v.X and v.Y == v.Y and v.Z == v.Z and v.Magnitude < 60
end
local function color(R: any, tagless: string): string
	for _, p in R.pieces do
		if p.part == tagless then
			return "#" .. p.color:ToHex():lower()
		end
	end
	return "нет " .. tagless
end

return function(t)
	t.test("каждое слово словаря собирается: детали целы, узлы на месте", function()
		for _, n in Rigs.all(Nouns) do
			local f = Rigs.fighter(Nouns, n.id)
			local R = Rig.build(f)
			t.truthy(#R.pieces >= 8, `{n.id}: мало деталей`)
			t.truthy(#R.pieces <= 90, `{n.id}: {#R.pieces} деталей`)
			t.truthy(R.height > 0.7 and R.height < 4 and R.width > 0.3 and R.width < 4, `{n.id}: {R.height} × {R.width}`)
			for _, p in R.pieces do
				t.truthy(R.nodes[p.node] and finite(p.cf.Position) and finite(p.size) and p.size.X > 0 and p.size.Y > 0 and p.size.Z > 0, `{n.id}: {p.part}`)
			end
			for _, m in { "top", "face", "earL", "earR", "back", "chest", "waist", "tail", "body", "neck" } do
				t.truthy(R.mounts[m], `{n.id}: нет точки {m}`)
			end
			for i, cf in Rig.rest(R) do
				t.truthy(finite(cf.Position), `{n.id}: узел {R.nodes[i].name}`)
			end
			t.truthy(R.index.eyeR, `{n.id}: нет лица`)
		end
	end)

	t.test("у тел есть слепленные детали, а не запасные шары", function()
		for _, n in Rigs.all(Nouns) do
			if n.plan ~= "thing" then
				t.truthy(Looks.all[n.id], `нет вида {n.id}`)
				local R = Rig.build(Rigs.fighter(Nouns, n.id))
				for _, p in R.pieces do
					t.truthy(p.shape == "mesh", `{n.id}: нет детали {p.part}`)
				end
			end
		end
	end)

	t.test("вес: деталь тела до 3500, голова до 3700, боец до 36 тысяч треугольников", function()
		for name, e in Kit do
			t.truthy(e.tris <= (if name:sub(1, 3) == "hd_" then 3700 elseif name:sub(1, 3) == "th_" then 5000 else 3500), `{name}: {e.tris}`)
		end
		local worst, who = 0, ""
		for _, n in Rigs.all(Nouns) do
			local sum = 0
			for _, p in Rig.build(Rigs.fighter(Nouns, n.id)).pieces do
				sum += if Kit[p.part] then Kit[p.part].tris else 0
			end
			if sum > worst then
				worst, who = sum, n.id
			end
		end
		t.truthy(worst <= 36000, `{who}: {worst}`)
	end)

	t.test("лица и стойки разные: все выражения, соседи не повторяют друг друга", function()
		local moods, stances, people = {}, {}, {}
		local last: any = nil
		for _, n in Rigs.all(Nouns) do
			local f = Rigs.fighter(Nouns, n.id)
			local R = Rig.build(f)
			moods[R.mood] = (moods[R.mood] or 0) + 1
			stances[R.stance] = (stances[R.stance] or 0) + 1
			if last then
				local two = Rig.build(f, last)
				t.truthy(two.mood ~= last.mood, `{n.id}: лицо как у {last.f.id}: {two.mood}`)
				t.truthy(two.stance ~= last.stance, `{n.id}: стойка как у {last.f.id}: {two.stance}`)
			end
			last = R
			for _, p in R.pieces do
				if n.role and p.part:sub(1, 3) == "hd_" then
					people[p.part] = true
				end
			end
		end
		for _, m in { "angry", "sly", "goofy", "sleepy", "scared", "proud", "mad", "kind" } do
			t.truthy((moods[m] or 0) >= 5, `{m}: {moods[m] or 0}`)
		end
		for _, x in { "box", "boast", "slouch", "stately", "bounce", "sneak" } do
			t.truthy((stances[x] or 0) >= 5, `{x}: {stances[x] or 0}`)
		end
		local heads = 0
		for _ in people do
			heads += 1
		end
		t.truthy(heads >= 10, `голов у людей {heads}`)
		-- слово игрока сильнее нрава тела и соседа
		local f = Rigs.fighter(Nouns, "рыцар")
		f.char, f.mood = "scared", "scared"
		local a = Rig.build(f)
		t.eq(a.mood, "scared")
		t.eq(Rig.build(f, a).mood, "scared")
		t.truthy(Rig.build(f, a).stance ~= a.stance)
	end)

	t.test("две и три головы у любого тела в пределах веса", function()
		local function heads(R: any): number
			local n = 0
			for _, x in R.nodes do
				n += if x.name == "eyeR" then 1 else 0
			end
			return n
		end
		for _, n in Rigs.all(Nouns) do
			for want = 2, 5 do
				local f = Rigs.fighter(Nouns, n.id)
				f.heads = want
				local R = Rig.build(f)
				local sum = 0
				for _, p in R.pieces do
					sum += if Kit[p.part] then Kit[p.part].tris else 0
				end
				t.truthy(sum <= 36000 and #R.pieces <= 90, `{n.id} × {want}: {sum}, деталей {#R.pieces}`)
				local got = heads(R)
				t.truthy(got <= want and got >= math.min(want, 2), `{n.id}: голов {got} из {want}`)
			end
		end
		for _, id in { "дракон", "кот", "рыцар", "робот", "змея", "холодильник", "собак" } do
			local f = Rigs.fighter(Nouns, id)
			f.heads = 3
			t.eq(heads(Rig.build(f)), 3)
		end
		t.eq(heads(Rig.build(Rigs.fighter(Nouns, "цербер"))), 3)
		local one = Rigs.fighter(Nouns, "рыцар")
		one.eyes = 1
		t.truthy(not Rig.build(one).index.eyeL)
	end)

	t.test("нет детали в наборе — боец собирается из простых форм", function()
		local saved = table.clone(Kit)
		table.clear(Kit)
		for _, id in { "рыцар", "кот", "холодильник", "змея", "танк", "дракон", "сов", "паук" } do
			local R = Rig.build(Rigs.fighter(Nouns, id))
			t.truthy(#R.pieces >= 8, id)
			t.truthy(R.pieces[1].shape ~= "mesh")
		end
		for k, v in saved do
			Kit[k] = v
		end
	end)

	t.test("ступни на земле, кости ног не растягиваются", function()
		for _, id in { "рыцар", "качок", "малыш", "горилл", "кот", "слон", "лошад", "утк", "дракон" } do
			local R = Rig.build(Rigs.fighter(Nouns, id))
			local F = Rig.pose(R, { stepL = { 20, 0, 0, 0, 0.3, 0.6 }, hip = { 0, 30, 0, 0, -0.2, 0.1 } })
			local low = math.huge
			for _, p in R.pieces do
				if R.nodes[p.node].name:sub(1, 4) == "foot" then
					local cf = Rig.rest(R)[p.node] * p.cf
					low = math.min(low, cf.Y - p.size.Y / 2)
				end
			end
			t.truthy(math.abs(low) < 0.09, `{id}: подошва на {low}`)
			for _, l in R.legs do
				local a, b = (F[l.knee].Position - F[l.hip].Position).Magnitude, (F[l.foot].Position - F[l.knee].Position).Magnitude
				t.truthy(math.abs(a - l.a) < 0.01 and math.abs(b - l.b) < 0.02, `{id}: {a} {b}`)
			end
		end
	end)

	t.test("перья не уходят в пол ни в одном клипе", function()
		local Anim = Rigs.load("src/client/Anim")
		for _, id in { "орёл", "утк", "павлин", "сов", "летуч-мыш", "страус", "феникс", "дракон" } do
			local R = Rig.build(Rigs.fighter(Nouns, id))
			for _, clip in { "idle", "walk", "tell_hit", "tell_guard", "jab", "slam", "guard", "stun", "lose", "win1" } do
				local len = Anim.info(R.family, clip).len
				for n = 0, 8 do
					local F = Rig.pose(R, Anim.sample(R.family, clip, len * n / 8))
					for _, w in R.wings do
						for _, s in w.spots do
							local y = (F[s[1]] * s[2]).Y
							t.truthy(y > -0.02, `{id} {clip} {n}: {y}`)
						end
					end
				end
			end
		end
	end)

	t.test("любая вещь видна на любом теле и не повторяется", function()
		local Kits, Gear = Rigs.load("src/shared/data/Kits"), Rigs.load("src/shared/rig/Gear")
		local names = {}
		for name in Kits do
			table.insert(names, name)
		end
		t.truthy(#names > 140, `вещей {#names}`)
		local function meshes(name: string): { [string]: boolean }
			local out = {}
			for _, m in Kits[name].mesh do
				out[m.n] = true
			end
			return out
		end
		local function check(id: string, kit: { string })
			local f = Rigs.fighter(Nouns, id)
			f.kit = kit
			local R = Rig.build(f)
			local seen, count = {}, {}
			for _, p in R.pieces do
				count[p.part] = (count[p.part] or 0) + 1
				if p.tag == "gear" then
					local at = `{p.part} {p.node} {math.round(p.cf.X * 50)} {math.round(p.cf.Y * 50)} {math.round(p.cf.Z * 50)}`
					t.truthy(not seen[at], `{id}: двоится {at}`)
					seen[at] = true
				end
			end
			local own = Gear.sculpted({ look = R.look, R = R, f = f })
			for _, name in kit do
				if not own[name] and not Gear.hidden(kit, name) then
					local ok = false
					for mesh in meshes(name) do
						ok = ok or (count[mesh] or 0) > 0
					end
					t.truthy(ok, `{id}: пропала вещь {name}`)
				end
			end
		end
		for _, n in Rigs.all(Nouns) do
			check(n.id, names)
			check(n.id, n.kit)
			check(n.id, { "hair", "cap", "cap", "grillz", "cannon", "spoiler", "scoop", "flippers", "shoulders" })
		end
		-- слепленное на предмете второй раз не вешается, волосы под шлемом спрятаны
		for _, case in { { "торт", "candle" }, { "яблок", "leaf" }, { "телевизор", "antenna" }, { "рыцар", "hair" } } do
			for _, p in Rig.build(Rigs.fighter(Nouns, case[1] .. "+" .. case[2])).pieces do
				t.truthy(not meshes(case[2])[p.part], `{case[1]}: лишняя {p.part}`)
			end
		end
	end)

	t.test("вещь в руке есть даже у того, у кого нет рук", function()
		for _, id in { "рыцар", "кот", "орёл", "змея", "слиз", "акул", "танк", "холодильник", "слон" } do
			local R = Rig.build(Rigs.fighter(Nouns, id .. "+sword"))
			local found = false
			for _, p in R.pieces do
				found = found or p.part:match("^sword") ~= nil
			end
			t.truthy(found and R.mounts.hand, id)
		end
	end)

	t.test("цвет: материал красит сам, но слово-цвет игрока сильнее", function()
		local gold = Rig.build(Rigs.fighter(Nouns, "кот", "gold"))
		t.eq(color(gold, "hd_cat"), "#" .. Materials.get("gold").color:sub(2))
		t.eq(gold.pieces[1].mat, "Foil")
		local f = Rigs.fighter(Nouns, "кот", "iron")
		f.colors[1] = "#2f7de0"
		t.eq(color(Rig.build(f), "hd_cat"), "#2f7de0")
	end)

	t.test("огонь, неон, молния и космос светятся на акцентах, а тело читается", function()
		for _, id in { "рыцар", "кот", "маг", "дракон", "змея", "акул", "холодильник", "танк", "утк" } do
			for _, mat in { "fire", "electric", "neon", "cosmos" } do
				local R = Rig.build(Rigs.fighter(Nouns, id, mat))
				local lit, all, tones = 0, 0, {}
				for _, p in R.pieces do
					if not p.tag then
						local v = p.size.X * p.size.Y * p.size.Z
						all += v
						lit += if p.mat == "Neon" then v else 0
						tones[p.color:ToHex()] = true
					end
				end
				local n = 0
				for _ in tones do
					n += 1
				end
				t.truthy(n >= 3, `{mat} {id}: тонов {n}`)
				t.truthy(lit > 0 and lit < all * 0.4, `{mat} {id}: светится {lit / all}`)
			end
		end
	end)

	t.test("нрав в покое разный, злых мало, слово игрока сильнее", function()
		local seen, kinds, angry, all = {}, 0, 0, 0
		for _, n in Rigs.all(Nouns) do
			if n.plan == "biped" then
				local mood = Rig.build(Rigs.fighter(Nouns, n.id)).mood
				all += 1
				angry += if mood == "angry" then 1 else 0
				if not seen[mood] then
					seen[mood] = true
					kinds += 1
				end
			end
		end
		t.truthy(kinds >= 8 and angry < all * 0.2, `{kinds} видов, злых {angry} из {all}`)
		local f = Rigs.fighter(Nouns, "бабушк")
		t.eq(Rig.build(f).mood, "sly")
		f.mood, f.tags = "angry", {}
		t.eq(Rig.build(f).mood, "angry")
	end)

	t.test("сбои вида: без головы, вверх головой, большая голова", function()
		for _, id in { "рыцар", "кот", "холодильник", "танк" } do
			for flag, v in { headless = "cone", flip = true, derp = true, headScale = 1.7, limp = true } :: { [string]: any } do
				local f = Rigs.fighter(Nouns, id)
				f[flag] = v
				t.truthy(#Rig.build(f).pieces > 7, `{id} {flag}`)
			end
		end
	end)

	t.test("материалы: не меньше сорока, на двух языках, и все слова словаря известны", function()
		t.truthy(#Materials.keys >= 40, tostring(#Materials.keys))
		for word, key in { ["железный"] = "iron", ["Золотая"] = "gold", ["деревянный"] = "wood", ["ледяная"] = "ice", ["стеклянный"] = "glass", ["плюшевый"] = "plush", ["wooden"] = "wood", ["golden"] = "gold", ["lava"] = "lava" } :: { [string]: string } do
			local m = Materials.get(word)
			t.eq(m and m.key, key, word)
		end
		for _, x in Traits.all do
			if x.mat then
				t.truthy(Materials.get(x.mat), `материал {x.mat}`)
			end
		end
		for _, w in { "кот", "ледокол", "собака", "банан" } do
			t.truthy(w == "ледокол" or Materials.get(w) == nil, w)
		end
	end)

	t.test("попит лопается от урона, даритель уступает руку мечу, сталкер в своей маске", function()
		local Anim = Rigs.load("src/client/Anim")
		local function parts(id: string, kit: { string }?): { [string]: number }
			local f = Rigs.fighter(Nouns, id)
			if kit then
				f.kit = table.clone(f.kit or {})
				table.move(kit, 1, #kit, #f.kit + 1, f.kit)
			end
			local out = {}
			for _, p in Rig.build(f).pieces do
				out[p.part] = (out[p.part] or 0) + 1
			end
			return out
		end
		local function pressed(clip: string, time: number): number
			local n, pose = 0, Anim.sample("blob", clip, time)
			for i = 1, 8 do
				n += if pose["pop" .. i] and pose["pop" .. i][6] < -0.2 then 1 else 0
			end
			return n
		end
		t.eq(parts("попит").po_pair, 8)
		t.eq({ pressed("idle", 0.4), pressed("hurt", 0.3), pressed("hurt_big", 0.4), pressed("ko", 0.9) }, { 0, 4, 8, 8 })
		local giver, armed = parts("даритель"), parts("даритель", { "sword" })
		t.eq({ giver.cashpack_own, giver.giftbox_own, giver.money }, { 1, 1 })
		t.eq({ armed.cashpack_own or 0, armed.giftbox_own }, { 0, 1 })
		local zone = parts("сталкер")
		t.truthy(zone.hd_stalk and zone.hd_stalk_own and zone.st_pack and not zone.gasmask and not zone.backpack)
	end)
end
