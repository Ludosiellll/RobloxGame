--!strict
-- Просмотр: считает настоящую позу Rig + Anim и пишет json для models/figure.py.
-- lune run tools/figure.luau выход.json id|клип|секунда|настроение|материал|ex … ; клип «тихо» — стоять прямо
local fs = require("@lune/fs") :: any
local process = require("@lune/process") :: any
local serde = require("@lune/serde") :: any
local Rigs = require("../tests/Rigs") :: any
local Rig, Anim, Nouns = Rigs.load("src/shared/Rig"), Rigs.load("src/client/Anim"), Rigs.load("src/shared/data/Nouns")
local Face = Rigs.load("src/client/Face")
local Ride = Rigs.load("src/client/Ride")
local Shapes = require("../tests/Shapes") :: any -- «~пончик+tophat»: чужая форма вместо тела (Fit)
local shape: { [string]: any } = {}
local Doll = Rigs.load("src/shared/rig/Doll")
local dolls = process.env.DOLLS -- папка образцов: <имя>.json с частями; «@имя» вместо бойца, лицо, повадка и цвета — через «:»
local function doll(name: string, face: string?, way: string?): string
	if not shape[name] then
		local raw, parts = serde.decode("json", fs.readFile(`{dolls}/{name}.json`)), {}
		for key, p in raw.parts do
			local list = {}
			for i = 1, #p.p, 3 do
				table.insert(list, Rigs.roblox.Vector3.new(p.p[i], p.p[i + 1], p.p[i + 2]))
			end
			local tri = table.create(#p.f)
			for i, x in p.f do
				tri[i] = x + 1
			end
			local _, cast = Shapes.solid(list, tri)
			parts[key] = { at = Rigs.roblox.Vector3.new(table.unpack(p.at)), size = Rigs.roblox.Vector3.new(table.unpack(p.size)), cast = if process.env.BLIND then nil else cast }
		end
		local kind = if parts.wheelFL then "car" elseif parts.head and parts.legFL then "beast" elseif parts.wingL then "winged" elseif parts.head then "person" else "thing"
		local was = os.clock()
		Doll.seats[name], shape[name] = Doll.measure(parts, kind, way, face), parts
		print(name, kind, `{math.round((os.clock() - was) * 1000)} мс`)
	end
	return name
end

local out = {}
local last: any = nil
for i = 2, #process.args do
	local a = process.args[i]:split("|")
	local odd = a[1]:match("^~([^+]+)")
	local own = a[1]:match("^@(.+)$")
	local f = Rigs.fighter(Nouns, if own then "рыцар" elseif odd then "слиз" .. a[1]:sub(#odd + 2) else a[1], a[5])
	if own then
		local b = own:split(":")
		f.dream, f.face, f.way, f.name = doll(b[1], b[2], b[3]), b[2] or "hero", b[3], b[1]
		f.colors = if b[4] then b[4]:split(",") else f.colors -- цвета из слов; пятым «named» — цвет назвал игрок
		f.painted = b[5] == "named"
	end
	if odd then
		if not shape[odd] then
			local x = Shapes.get(odd)
			local was = os.clock()
			Doll.seats[odd], shape[odd] = Doll.measure({ body = { at = Rigs.roblox.Vector3.new(0, 0, 0), size = x.size, cast = x.cast } }, "thing", nil, nil), x
			local s = Doll.seats[odd].fit
			print(odd, s.kind, `{math.round(s.wide * 100)}×{math.round(s.high * 100)}×{math.round(s.deep * 100)}`, `лицо {s.s}, {x.tris} тр., {math.round((os.clock() - was) * 1000)} мс`)
		end
		f.dream, f.name = odd, odd
	end
	if a[4] and a[4] ~= "" then -- названный нрав лепит и сборку
		f.char, f.mood = "лист", a[4]
	end
	for flag in (a[6] or ""):gmatch("%S+") do
		local n = flag:match("^heads(%d)")
		if n then
			f.heads = tonumber(n)
			continue
		end
		local key, value = flag:match("^(%w+)=(.+)$")
		if key == "mount" then -- mount=scooter, mount=лошад, mount=лошад+longears:#8d8f96:#d9d4cc:#3a3a40
			local bits = value:split(":")
			f.mount = if value:find("[+:]") then Rigs.fighter(Nouns, bits[1]) else value
			if #bits > 1 then
				f.mount.colors = table.move(bits, 2, #bits, 1, {})
			end
			continue
		elseif key == "me" then -- me=кожа:волосы:причёска:верх:низ
			local b = value:split(":")
			f.me = { skin = b[1], hair = b[2], style = b[3], shirt = b[4], pants = b[5] }
			continue
		elseif key == "speed" then
			f.speed = tonumber(value)
			continue
		end
		f[flag] = if flag == "headless" then "toaster" elseif flag == "headScale" then 1.6 else true
	end
	local R = Rig.build(f, last)
	last = R
	local family = Anim.of(R, f.way)
	local clip, t = a[2] or "idle", tonumber(a[3] or "0") or 0
	if clip == "idle" and not own then
		clip = Anim.stance(family, R.stance)
	end
	local pose = if clip == "тихо" then {} else Anim.sample(family, clip, t)
	if R.under then
		Ride.pose(R, clip, t, pose, { speed = f.speed or 0, phase = t % 1, dist = t * 3, time = t })
	end
	local look = Anim.face(if a[4] and a[4] ~= "" then a[4] else Anim.mood(family, clip, t) or R.mood)
	Face.apply(R, pose, look, 0, 0)
	local F = Rig.pose(R, pose)
	local shut = Face.shut(R, look)
	local parts = {}
	local mouth = Face.mouth(R, look)
	for _, q in R.pieces do
		if q.tag == (if shut then "open" else "shut") then
			continue
		end
		if not q.tag or q.tag:sub(1, 6) ~= "mouth:" or q.tag == "mouth:" .. mouth then
			local cf = F[q.node] * q.cf
			table.insert(parts, { n = if own and q.dream then `doll:{q.dream}:{q.part}` elseif q.dream then `dream:{shape[q.dream].body}:{table.concat(shape[q.dream].turn, ",")}:{table.concat(shape[q.dream].colors, ",")}` else q.part, tint = q.tint and { q.tint.R, q.tint.G, q.tint.B, q.much }, cf = { cf:GetComponents() }, size = { q.size.X, q.size.Y, q.size.Z }, c = { q.color.R, q.color.G, q.color.B }, mat = q.mat, refl = q.refl, trans = q.trans, shape = q.shape })
		end
	end
	table.insert(out, { name = a[1], clip = if clip:sub(1, 4) == "idle" then "idle" else clip, t = t, scale = R.scale, height = R.height, width = R.width, parts = parts })
	print(a[1], R.family, #R.pieces, "деталей", R.mood, R.stance)
end
fs.writeFile(process.args[1], serde.encode("json", out))
