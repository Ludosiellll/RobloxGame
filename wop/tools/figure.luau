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
local Fit = Rigs.load("src/shared/rig/Fit")
local Shapes = require("../tests/Shapes") :: any -- «~пончик+tophat»: чужая форма вместо тела (Fit)
local shape: { [string]: any } = {}

local out = {}
local last: any = nil
for i = 2, #process.args do
	local a = process.args[i]:split("|")
	local odd = a[1]:match("^~([^+]+)")
	local f = Rigs.fighter(Nouns, if odd then "слиз" .. a[1]:sub(#odd + 2) else a[1], a[5])
	if odd then
		if not shape[odd] then
			local x = Shapes.get(odd)
			local was = os.clock()
			Fit.seats[odd], shape[odd] = Fit.find(x.cast, x.size), x
			local s = Fit.seats[odd]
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
	local clip, t = a[2] or "idle", tonumber(a[3] or "0") or 0
	if clip == "idle" then
		clip = Anim.stance(R.family, R.stance)
	end
	local pose = if clip == "тихо" then {} else Anim.sample(R.family, clip, t)
	if R.under then
		Ride.pose(R, clip, t, pose, { speed = f.speed or 0, phase = t % 1, dist = t * 3, time = t })
	end
	Face.apply(R, pose, Anim.face(if a[4] and a[4] ~= "" then a[4] else Anim.mood(R.family, clip, t) or R.mood), 0, 0)
	local F = Rig.pose(R, pose)
	local parts = {}
	local mouth = Face.mouth(R, Anim.face(if a[4] and a[4] ~= "" then a[4] else Anim.mood(R.family, clip, t) or R.mood))
	for _, q in R.pieces do
		if not q.tag or q.tag:sub(1, 6) ~= "mouth:" or q.tag == "mouth:" .. mouth then
			local cf = F[q.node] * q.cf
			table.insert(parts, { n = if q.dream then `dream:{shape[q.dream].body}:{table.concat(shape[q.dream].turn, ",")}:{table.concat(shape[q.dream].colors, ",")}` else q.part, tint = q.tint and { q.tint.R, q.tint.G, q.tint.B, q.much }, cf = { cf:GetComponents() }, size = { q.size.X, q.size.Y, q.size.Z }, c = { q.color.R, q.color.G, q.color.B }, mat = q.mat, refl = q.refl, trans = q.trans, shape = q.shape })
		end
	end
	table.insert(out, { name = a[1], clip = if clip:sub(1, 4) == "idle" then "idle" else clip, t = t, scale = R.scale, height = R.height, width = R.width, parts = parts })
	print(a[1], R.family, #R.pieces, "деталей", R.mood, R.stance)
end
fs.writeFile(process.args[1], serde.encode("json", out))
