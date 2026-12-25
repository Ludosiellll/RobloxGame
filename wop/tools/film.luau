--!strict
-- Киноплёнка боя без Roblox: играет настоящий бой на поддельном движке и пишет кадры (детали, камера, экран) в один json.
-- Быстро смотреть — node tools/film.mjs, красиво — models/film.py.
--   lune run tools/film.luau выход.json a="огненный кот" b="ледяной рыцарь" [seed=5] [fps=15] [from=0] [to=60] [view=844x390] [glitch=ключ]
--   [wayA=повадка trickA=приём sizeA=рост faceA=лицо, так же wayB…] [dreamA=образец dolls=файл.json — модель из слепленных] [waitA=секунд лепили] [okA=0 — не слепилась] [swapA=секунда]
--   [orders=hit:dodge,guard:hit] [jail=ключ] [patch=слово] [world] [cond=условие] [ring=место, 0 — площадка] [en] [stars=ключ:5] [fights=сколько сыграно, без него 1] [menu] [finish=сценка] [press=кнопка:секунда] [effect=ключ] [knock=секунда] [bare] [watch] [stay]
local fs = require("@lune/fs") :: any
local process = require("@lune/process") :: any
local serde = require("@lune/serde") :: any

local Gui = require("../../roblox/tests/engine/Gui") :: any
local Physics = require("../../roblox/tests/engine/Physics") :: any
local Ring = require("../tests/Ring") :: any
local Shapes = require("../tests/Shapes") :: any
local Stage = require("../tests/Stage") :: any
local Glitches = require("../src/shared/data/Glitches") :: any
local Effects = require("../src/shared/data/Effects") :: any
local prop = Physics.prop
local Vector3 = (require("@lune/roblox") :: any).Vector3
local ROOT = ((debug.info(1, "s") :: string):gsub("^%[string \"", ""):gsub("\"%]$", ""):gsub("tools/film%.?l?u?a?u?$", ""))

local o: { [string]: string } = {}
for i = 2, #process.args do
	local k, v = process.args[i]:match("^(%w+)=?(.*)$")
	o[k :: string] = v :: string
end
local function num(key: string, own: number): number
	return tonumber(o[key]) or own
end

------------------------------------------------------------------------- что видно
local function r3(n: number): number
	return math.round(n * 1000) / 1000
end
local function color(c: any): { number }
	return { r3(c.R), r3(c.G), r3(c.B) }
end
local function frame(cf: any): { number }
	local c = { cf:GetComponents() }
	for i, v in c do
		c[i] = math.round(v * 1e4) / 1e4
	end
	return c
end
local function xyz(v: any): { number }
	return { r3(v.X), r3(v.Y), r3(v.Z) }
end

local rims: { [any]: { number } } = {} -- модель → цвет контура (Highlight без заливки)
local function part(c: any): any?
	local seen = (1 - prop(c, "Transparency")) * (1 - prop(c, "LocalTransparencyModifier"))
	local cf = c.proxy.CFrame
	if seen < 0.02 or cf.Position.Y < -200 then
		return nil
	end
	local size = prop(c, "Size")
	local name = c.desc.name
	local shape = if name == "Part" then prop(c, "Shape").Name elseif name == "WedgePart" then "Wedge" else name
	local s = { size.X, size.Y, size.Z }
	for _, m in c.children do
		if m.desc.name == "SpecialMesh" then
			local kind = prop(m, "MeshType").Name
			if kind == "Sphere" then
				shape = "Ball"
			elseif kind == "Wedge" then
				shape = "Wedge"
			elseif kind == "FileMesh" then
				local k = prop(m, "Scale")
				shape, s = "Ring", { k.X * 1.115, k.Y * 1.115, k.Z * 0.8 }
			end
		end
	end
	local up = c.parent
	local mesh = if name == "MeshPart" then prop(c, "MeshId") else nil
	if up and (up.name == "Puppet" or up.name == "Fx" or up.name:match("^Duel")) and fs.isFile(ROOT .. "models/kit/" .. c.name .. ".glb") then
		mesh = "kit:" .. c.name
	end
	local rgb = color(prop(c, "Color"))
	local glow = if up and up.name == "Puppet" then up.proxy:FindFirstChildOfClass("Highlight") else nil
	if glow and glow.Enabled then -- вспышка бойца
		local k, to = 1 - glow.FillTransparency, glow.FillColor
		for i, x in { to.R, to.G, to.B } do
			rgb[i] = r3(rgb[i] + (x - rgb[i]) * k)
		end
	end
	return { k = shape, s = { r3(s[1]), r3(s[2]), r3(s[3]) }, c = frame(cf), rgb = rgb, a = r3(seen), m = prop(c, "Material").Name, r = r3(prop(c, "Reflectance")), glb = c.proxy:GetAttribute("Glb"), mesh = mesh, n = c.name, o = if up then rims[up.proxy] else nil }
end

local FONTS = { Montserrat = "m", RobotoMono = "r", AmaticSC = "h", PermanentMarker = "k", SourceSansPro = "s", Oswald = "o" }
local SHEETS: { [string]: string } = {} -- номер картинки → лист из Style
for name, id in fs.readFile(ROOT .. "src/client/Style.luau"):match("Style%.sheet = (%b{})"):gmatch('(%w+) = "([^"]+)"') do
	SHEETS[id] = name
end
local function gui(d: any): any
	if not d.desc.isa.GuiObject or not prop(d, "Visible") then
		return nil
	end
	local r = Gui.rectOf(d)
	local isa = d.desc.isa
	local node: any = { name = d.name, x = r.x, y = r.y, w = r.w, h = r.h, z = prop(d, "ZIndex"), clip = prop(d, "ClipsDescendants"), back = color(prop(d, "BackgroundColor3")), alpha = 1 - prop(d, "BackgroundTransparency"), turn = prop(d, "Rotation"), children = {} }
	if isa.TextLabel or isa.TextButton or isa.TextBox then
		local empty = isa.TextBox and prop(d, "Text") == ""
		node.text = if empty then prop(d, "PlaceholderText") else prop(d, "Text")
		if prop(d, "RichText") then
			node.text = node.text:gsub("<[^>]+>", "")
		end
		node.size = prop(d, "TextSize") * r.scale
		if prop(d, "TextScaled") then -- движок подбирает размер сам, здесь грубо
			local n = math.max(1, utf8.len(node.text) or 1)
			local lines = if prop(d, "TextWrapped") then math.clamp(math.ceil(math.sqrt(n * 0.6 * r.h / math.max(1, r.w))), 1, 4) else 1
			node.size = math.min(r.h / lines, r.w * lines / n / 0.36) -- буквы интерфейса узкие
		end
		node.color, node.ink = color(prop(d, if empty then "PlaceholderColor3" else "TextColor3")), 1 - prop(d, "TextTransparency")
		node.across, node.down, node.wrap = prop(d, "TextXAlignment").Name, prop(d, "TextYAlignment").Name, prop(d, "TextWrapped")
		local face = prop(d, "FontFace")
		node.font, node.weight = FONTS[(tostring(face.Family):match("(%w+)%.json") or "") :: string] or "m", face.Weight.Value
	elseif isa.ImageLabel then
		local at, size = prop(d, "ImageRectOffset"), prop(d, "ImageRectSize")
		node.img = { art = d.name:sub(1, 4) == "art-", x = at.X, y = at.Y, s = size.X, t = size.Y, sheet = SHEETS[prop(d, "Image")], rgb = color(prop(d, "ImageColor3")), a = 1 - prop(d, "ImageTransparency") }
		if prop(d, "ScaleType").Name == "Slice" then
			local m = prop(d, "SliceCenter")
			node.img.slice = { m.Min.Y, size.X - m.Max.X, size.Y - m.Max.Y, m.Min.X, prop(d, "SliceScale") * r.scale }
		end
	end
	for _, c in d.children do
		local n = c.desc.name
		if n == "UICorner" then
			local v = prop(c, "CornerRadius")
			node.round = v.Offset * r.scale + v.Scale * math.min(r.w, r.h)
		elseif n == "UIStroke" then
			node.stroke = { color = color(prop(c, "Color")), thick = prop(c, "Thickness") * r.scale, alpha = 1 - prop(c, "Transparency"), border = not node.text }
		else
			local x = gui(c)
			if x then
				table.insert(node.children, x)
			end
		end
	end
	return node
end
local function layer(g: any): { any }
	local list = {}
	for _, c in g.children do
		local x = gui(c)
		if x then
			table.insert(list, x)
		end
	end
	return list
end

local trails: { [any]: { any } } = {}
local function look(c: any, t: number, still: { any }?): any
	local world = c.world
	local parts, boards, faces, strips = {}, {}, {}, {}
	local lamps = {}
	table.clear(rims)
	for _, h in world.workspace.proxy:GetDescendants() do
		if h:IsA("Highlight") and h.Enabled and h.OutlineTransparency < 0.9 and h.Adornee then
			rims[h.Adornee] = color(h.OutlineColor)
		end
	end
	local function walk(d: any)
		for _, x in d.children do
			local name = x.desc.name
			if x.name == "World" and not still then
				continue
			elseif x.desc.isa.BasePart then
				local p = part(x)
				if p then
					table.insert(still or parts, p)
				end
			elseif name == "BillboardGui" and prop(x, "Enabled") then
				local on = x.proxy.Adornee or x.proxy.Parent
				local at = on and (if on:IsA("Attachment") then on.WorldPosition else on.Position)
				if at and at.Y > -200 then
					local r, so = Gui.rectOf(x), prop(x, "SizeOffset")
					table.insert(boards, { p = xyz(at + x.proxy.StudsOffsetWorldSpace), w = r.w, h = r.h, x = r.x, y = r.y, ox = so.X, oy = so.Y, world = prop(x, "Size").X.Scale > 0, top = prop(x, "AlwaysOnTop"), nodes = layer(x) })
				end
			elseif name == "SurfaceGui" and prop(x, "Enabled") and not still then
				local on = x.proxy.Adornee or x.proxy.Parent
				if on and on:IsA("BasePart") and on.Position.Y > -200 then
					local r = Gui.rectOf(x)
					table.insert(faces, { c = frame(on.CFrame), s = xyz(on.Size), face = prop(x, "Face").Name, w = r.w, h = r.h, x = r.x, y = r.y, nodes = layer(x) })
				end
			elseif name == "PointLight" and not still and prop(x, "Enabled") and prop(x, "Brightness") > 0.05 then
				table.insert(lamps, { p = xyz(x.proxy.Parent.Position), rgb = color(prop(x, "Color")), k = r3(prop(x, "Brightness")), r = r3(prop(x, "Range")) })
			elseif name == "Trail" and not still then
				local line = trails[x] or {}
				trails[x] = line
				if prop(x, "Enabled") then
					local a, b = x.proxy.Attachment0, x.proxy.Attachment1
					table.insert(line, { t = t, a = xyz(a.WorldPosition), b = xyz(b.WorldPosition) })
				end
				while line[1] and t - line[1].t > prop(x, "Lifetime") do
					table.remove(line, 1)
				end
				if #line > 1 then
					table.insert(strips, { rgb = color(x.proxy.Color.Keypoints[1].Value), points = table.clone(line) })
				end
			end
			walk(x)
		end
	end
	walk(if still then world.workspace.proxy:FindFirstChild("World")._ else world.workspace)
	if still then
		return nil
	end
	local layers = {}
	for _, g in world.playerGui.children do
		if g.desc.name == "ScreenGui" and prop(g, "Enabled") then
			table.insert(layers, { order = prop(g, "DisplayOrder"), nodes = layer(g) })
		end
	end
	local grade = { 0, 0, 0, 1, 1, 1 }
	for _, x in world.services.Lighting.children do
		if x.desc.name == "ColorCorrectionEffect" and prop(x, "Enabled") then
			local q = prop(x, "TintColor")
			grade = { grade[1] + prop(x, "Brightness"), grade[2] + prop(x, "Contrast"), grade[3] + prop(x, "Saturation"), grade[4] * q.R, grade[5] * q.G, grade[6] * q.B }
		end
	end
	local cam = world.workspace.proxy.CurrentCamera
	return { t = r3(t), cam = frame(cam.CFrame), fov = r3(cam.FieldOfView), parts = parts, boards = boards, faces = faces, strips = strips, lamps = lamps, layers = layers, grade = grade }
end

----------------------------------------------------------------------------- съёмка
local vw, vh = (o.view or "844x390"):match("^(%d+)x(%d+)$")
local r = Ring.new({ w = tonumber(vw), h = tonumber(vh), locale = if o.en then "en-us" else "ru-ru", puppet = o.puppet or process.env.PUPPET, fps = 60, world = o.world ~= nil, touch = o.pc == nil, crowd = true })
r.run(2) -- зрители загрузились и сели
local orders: { { string } } = {}
for pair in (o.orders or ""):gmatch("[^,]+") do
	table.insert(orders, pair:split(":"))
end
local fights = num("fights", 1) -- сколько боёв игрок уже сыграл; по умолчанию новичок во втором бою
r.client().State.me.fights = fights
-- чему уже научили: как Bout.teach на сервере, иначе снимок покажет новичку чужие окна
local TEACH = { [0] = { hit = true, guard = true, glitch = true, led = true }, { hit = true, guard = true, glitch = true, patch = true } }
local teach = if fights >= 10 then nil else TEACH[fights] or { hit = true, guard = true, dodge = true, glitch = true, patch = true, jail = true }
local clash = 0
local last = 0
local still = {}
local jailed = false
if o.raid then
	r.raid({ key = o.raid, words = (o.words or "огненный кот,робот,жаба с мечом,ледяной дракон,борщ,рыцарь,акула,пират"):split(","), lose = o.lose ~= nil })
elseif o.brawl then -- brawl=0 — площадка, иначе номер ринга; mine= номер своего бойца; want=hit,guard… приказы по ходам
	local want = (o.want or "hit,guard,dodge"):split(",")
	r.brawl({ words = (o.words or "огненный кот с мечом,робот,жаба в шляпе,ледяной дракон,борщ,рыцарь,акула,пират с крюком"):split(","), place = tonumber(o.brawl), seed = num("seed", 5), mine = num("mine", 1), stop = tonumber(o.stop or ""),
		press = o.taps ~= nil, ais = if o.ais then o.ais:split(",") else nil, want = function(n: number, i: number, b: any)
			if want[1] == "best" then -- отвечает на замах врага
				return ({ hit = "guard", guard = "dodge", dodge = "hit" } :: any)[b.tell[b.foe[i]]]
			end
			return want[(n - 1) % #want + 1]
		end })
else
	local dolls = if o.dolls then serde.decode("json", fs.readFile(o.dolls)) else {}
	local look, wait: { any }, late = {}, {}, {}
	-- лучи примерки куклы (Puppet.fit) идут по настоящей сетке: DOLLS — папка образцов, как у tools/figure.luau
	local casts: { [string]: any } = {}
	if process.env.DOLLS then
		for _, s in { "A", "B" } do
			local name = o["dream" .. s]
			for key, q in if name then serde.decode("json", fs.readFile(`{process.env.DOLLS}/{name}.json`)).parts else {} do
				local list, tri = {}, table.create(#q.f)
				for i = 1, #q.p, 3 do
					table.insert(list, Vector3.new(q.p[i], q.p[i + 1], q.p[i + 2]))
				end
				for i, x in q.f do
					tri[i] = x + 1
				end
				local _, cast = Shapes.solid(list, tri)
				casts[`doll_{name}/{key}`] = cast
			end
		end
		local plain = Physics.cast
		Physics.cast = function(world: any, from: any, way: any, wide: number, params: any)
			local only = params and params.FilterDescendantsInstances
			local p = only and #only == 1 and only[1] :: any
			local cast = p and p:IsA("MeshPart") and casts[p:GetAttribute("Glb") or ""]
			if not cast then
				return plain(world, from, way, wide, params)
			end
			local at, normal = cast(Vector3.new(from.X - p.Position.X, from.Y - p.Position.Y, from.Z - p.Position.Z), Vector3.new(way.X, way.Y, way.Z))
			local V = world.globals.Vector3.new -- у движка свои векторы, у сетки — из Lune
			return if at then { Position = p.Position + V(at.X, at.Y, at.Z), Normal = V(normal.X, normal.Y, normal.Z) } else nil
		end
	end
	for i, s in { "A", "B" } do
		look[i] = { way = o["way" .. s], trick = o["trick" .. s], size = o["size" .. s], face = o["face" .. s] }
		local name = o["dream" .. s]
		local function put()
			if name then
				r.model("d" .. name, dolls[name], "doll_" .. name)
			end
		end
		if name then
			look[i].dream = "d" .. name
			look[i].way, look[i].face, look[i].trick, look[i].size = look[i].way or "boxer", look[i].face or "hero", look[i].trick or "smash", look[i].size or "normal"
		end
		if o["wait" .. s] then
			wait[i] = { tonumber(o["wait" .. s]), o["ok" .. s] ~= "0", put }
		elseif o["swap" .. s] then
			late[i] = put
		else
			put()
		end
	end
r.fight({
	lookA = look[1], lookB = look[2], wait2 = wait, edge = tonumber(o.edge or ""),
	lie = if o.lie then 1 else nil, stars = if o.stars then { [o.stars:match("^[^:]+")] = tonumber(o.stars:match("%d$")) } else nil, scene = if o.stars and o.stars:match("5$") then o.stars:match("^[^:]+") else nil,
	a = o.a or "огненный рыцарь с мечом", b = o.b or "ледяной дракон", seed = num("seed", 5), force = if o.glitch then { { key = o.glitch, who = if Glitches.by[o.glitch].side == "all" then 0 else num("who", 1) } } else nil, watch = o.watch ~= nil, pace = o.pace, birth = o.birth, cheer = o.cheer, place = num("place", 1), stay = o.stay ~= nil,
	aiA = o.aiA, aiB = o.aiB, poster = o.poster, posterB = o.posterB, cond = o.cond, place = num("ring", 1),
	plan = function(n: number, kind: string, who: number): any
		if kind == "clash" then
			if n ~= last then
				last, clash = n, clash + 1
			end
			local p = orders[clash]
			return if p then { order = p[who] } else nil
		elseif kind == "patch" and who == 1 then
			if o.jail and not jailed then
				jailed = true
				return { jail = o.jail, luck = num("luck", 0.01) }
			end
			return if o.patch then { patch = o.patch } else nil
		end
		return nil
	end,
	live = o.press ~= nil, teach = if o.press then { hit = true, guard = true, glitch = true, led = true } else teach,
	jail = if o.jail then { { key = o.jail, chance = 0.6 } } else nil,
})
	for i, put in late do
		r.at(tonumber(o["swap" .. ({ "A", "B" })[i]]) :: number, function()
			put()
			r.tell("Match", "dream", r.id, i, "swap", r.e:serverTime() + 0.3)
		end)
	end
end
if o.film then
	r.run(0.5)
	r.client().Camera.shoot(true)
end
local from, to, step = num("from", 0), num("to", 60), 1 / num("fps", 15)
local start, next = r.e.t, from
local frames, log = {}, {}
local seen, played = "", false
local taps = {}
local knocks: number? = nil
for name, at in (o.press or ""):gmatch("(%a+):([%d.]+)") do
	table.insert(taps, { o = name, t = tonumber(at) :: number })
end
local shown = r.client().Mark.show
if o.effect then -- свои следы боя не мешают снимку
	r.client().Mark.show = function() end
end
r.run(to, function(): boolean?
	local t = r.e.t - start
	if o.world and #still == 0 and t > 0.3 then -- камера уже наша, ринг развёрнут
		look(r.c, 0, still)
	end
	if t >= next then
		next += step
		local f = look(r.c, t)
		if o.bare then
			f.layers = {}
		end
		table.insert(frames, f)
	end
	local d = if o.brawl then nil else r.client().Arena.mine() or r.client().Arena.focus()
	if d and `{d.phase}{d.n}` ~= seen then
		seen = `{d.phase}{d.n}`
		table.insert(log, string.format("%.2f %s %s hp %d/%d", t, d.phase, table.concat(d.F.tell, ":"), d.hud[1].hp, d.hud[2].hp))
	end
	if o.menu and d and d.phase == "patch" and not played and r.button("jail") then -- открыть выбор джейлбрейка
		played = true
		r.press("jail")
	end
	if o.finish and d and d.phase == "choose" and not played then -- finish=carry: враг на последнем вздохе, конец выбран
		played = true
		r.F.who[2].hp, d.F.who[2].hp, d.hud[2].hp = 5, 5, 5
		if r.client().Finish.scenes[o.finish] then
			r.client().Finish.pick = function()
				return o.finish
			end
		end
	end
	if o.knock and t > 2.5 and t < 60 and math.floor(t * 4) ~= math.floor((t - 1 / 60) * 4) then -- knock: игрок стучит по экрану четыре раза в секунду
		r.client().Forge.tap(d)
	end
	for k, x in taps do -- press=dodge:6,guard:8 — первый бой, нажать кнопки в эти секунды
		if t >= x.t then
			table.remove(taps, k)
			r.press("order-" .. x.o)
			break
		end
	end
	if o.write and t > 1 and not played then -- write=текст: лист промпта с набранным
		played = true
		local T = r.client()
		T.State.screen = "write"
		T.Prompt.open({ kind = "word", title = "Промпт", words = 6, limit = 80, till = r.e:serverTime() + 30, button = "Оживить", send = function() end })
		for _, x in r.c:find(function(q: any)
			return q.name == "prompt" and q.desc.isa.TextBox
		end) do
			x.proxy.Text = o.write
		end
	end
	if o.effect and t > num("when", 4.9) and d and not played then -- поставить след стихии или вещи на второго
		played = true
		local el = Effects.el[o.effect]
		r.client().Mark.show = shown
		r.client().Play.one(d, { t = 0, k = "effect", who = num("who", 2), v = { key = o.effect, by = 1, el = if el then o.effect else "metal", text = (if el then el.say else Effects.gift[o.effect]).ru } })
		r.client().Mark.show = function() end
	end
	if o.power and t > num("when", 4.9) and d and not played then -- приём бойца А по очереди: защита, дальний удар, удар вблизи
		played = true
		local c = r.client()
		local P, D = c.Power, c.Duel
		c.Mark.show = shown
		D.look(d, "close", 0, 9)
		D.clip(d, 1, "guard", 0.1)
		D.cue(d, 0.1, function()
			P.ward(d, 1, 0.8)
		end)
		D.clip(d, 1, "beam", 1.5)
		D.cue(d, 1.5, function()
			P.shot(d, 1, function()
				return D.body(d, 2, 0.55)
			end, 0.35, 2)
		end)
		D.cue(d, 1.85, function()
			P.hit(d, 1, 2, d.cf.RightVector, 0.7)
			c.Actor.play(d.A[2], "hurt", { fade = 0.05 })
		end)
		D.clip(d, 1, "slam", 3.1)
		D.cue(d, 3.1, function()
			P.hit(d, 1, 2, d.cf.RightVector, 1.3)
			c.Actor.play(d.A[2], "hurt_big", { fade = 0.05 })
		end)
		c.Mark.show = function() end
	end
	if o.knock and d and t > num("knock", 5) then -- knock=секунда: хозяин стучит по коробке
		knocks = (knocks or 0) + step
		if knocks > 0.28 then
			knocks = 0
			r.client().Forge.tap(d)
		end
	end
	if o.legend and t > 4.9 and d and not played then -- поставить одну сцену легендарного приёма
		played = true
		r.client().Play.legend(d, num("who", 1), { el = o.legend, order = "hit", long = true }, 2.5)
	end
	return #r.e.errors > 0
end)
print(table.concat(log, "\n"))
if #r.e.errors > 0 then
	print(Stage.errors(r.e))
end
for _, l in r.e.log do
	if l.kind == "warn" then
		print("ПРЕДУПРЕЖДЕНИЕ", l.text)
	end
end
fs.writeFile(process.args[1], serde.encode("json", { view = { tonumber(vw), tonumber(vh) }, fps = 1 / step, fights = fights, still = still, frames = frames }))
print(`кадров {#frames}`)
