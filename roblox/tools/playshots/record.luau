--!strict
-- Запись одного захода на поддельном движке: два игрока-автомата, настоящие скрипты, настоящий морж, если есть roblox/local.
--   lune run roblox/tools/playshots/record.luau <папка> [seed=5] [view=844x390] [at=12.5,40] [mouse]
-- На выходе в папке: visit.json — весь заход по десять раз в секунду (люди, морж, клип и его секунда, вода, слова на экране),
-- shots/<имя>.json — всё видимое одним клиентом в нужный миг. Рисует их render.py.
local fs = require("@lune/fs") :: any
local process = require("@lune/process") :: any
local serde = require("@lune/serde") :: any

local Engine = require("../../tests/engine/Engine") :: any
local Gui = require("../../tests/engine/Gui") :: any
local Physics = require("../../tests/engine/Physics") :: any
local Pilot = require("../../tests/engine/Pilot") :: any
local StageKit = require("../../tests/StageKit") :: any
local WalrusKit = require("../../tests/WalrusKit") :: any
local Config = require("../../src/shared/core/Config") :: any
local Geo = require("../../src/shared/core/Geo") :: any
local Layout = require("../../src/shared/core/Layout") :: any
local Water = require("../../src/shared/core/Water") :: any

local Data = Engine.Data
local prop = Physics.prop
local round = math.round

local out = assert(process.args[1], "нужна папка")
local options: { [string]: string } = {}
for i = 2, #process.args do
	local k, v = process.args[i]:match("^(%w+)=?(.*)$")
	options[k :: string] = v :: string
end
local width, height = (options.view or "844x390"):match("^(%d+)x(%d+)$")
local HERE = (debug.info(1, "s") :: string):gsub('^%[string "', ""):gsub('"%]$', ""):gsub("tools/playshots/[^/]*$", "")
if HERE == "" then
	HERE = "./"
end
fs.writeDir(out .. "/shots")

------------------------------------------------------------------------- сцена

-- Морж и пасть кладутся в Models так, как их положит импорт.
local raw = WalrusKit.real()
local models, clips = nil :: string?, {}
if raw then
	models = `local clips = {WalrusKit.source({ bones = raw.bones, parents = raw.parents, rest = raw.rest })}\n{WalrusKit.IMPORT}\nlocal models = game:GetService("ReplicatedStorage").Models\nwalrus("Walrus").Parent = models\nmaw("Maw").Parent = models`
	for i = 1, 20 do
		local name = if i == 1 then "WalrusClips" else `WalrusClips{i}`
		if fs.isFile(HERE .. `local/{name}.luau`) then
			clips[name] = fs.readFile(HERE .. `local/{name}.luau`)
		end
	end
else
	print("roblox/local нет: морж будет собран из блоков")
end
local s = StageKit.stage({
	players = 2,
	models = models,
	clips = clips,
	seed = tonumber(options.seed) or 5,
	touch = options.mouse == nil,
	viewport = Data.v2(tonumber(width), tonumber(height)),
})
local e, w = s.e, s.run.w
local pilots = {
	Pilot.new(e, s.clients[1], { quiet = "heart", favour = true, again = false }),
	Pilot.new(e, s.clients[2], { quiet = "loot", loot = 5, wheel = false, again = false }),
}

local saved: { [string]: boolean } = {}
-- Автомат жмёт кнопку в тот же миг. Для снимков пусть видит то же, что человек: сперва картинку, потом кнопку.
local quiet, press = pilots[1].quiet, pilots[1].press
for i, pilot in pilots do
	pilot.quiet = function(self: any, snap: any, me: any, now: number): string?
		-- под взглядом человек замирает и улыбается, а не бежит дальше
		if me.alarm then
			self:go(0, 0)
			return nil
		end
		-- второй, набрав своё, ходит за хозяином поодаль: ему и видно просьбу, спасибо и живот
		local act = w.host.act
		if (act == "sip" or act == "yawn") and not saved["4-yawn"] and me.holds == nil then
			self:goto(if i == 1 then 11 else 7, if i == 1 then -6 else -13, false, 1) -- полукругом перед креслом
			return nil
		elseif i == 2 and self.put >= 2 and me.holds == nil and self.pose then
			self:goto(self.pose.x, self.pose.z, false, 13)
			return nil
		end
		local want = quiet(self, snap, me, now)
		return if want == "dive" and not saved["4-yawn"] then nil else want
	end
	pilot.press = function(self: any, action: string, arg: any)
		local p = w.players[tonumber(self.id)]
		if not (action == "polite" and p and p.alarm and w.now < p.alarm.start + 0.6) then
			press(self, action, arg)
		end
	end
end

local function module(world: any, name: string): any
	for d, m in world.modules do
		if d.name == name then
			return m.value
		end
	end
	return nil
end

-- Что играет скелет у каждого клиента
local rigs: { any } = {}
for i, client in s.clients do
	local Rig = module(client.world, "WalrusRig")
	local step = Rig.step
	Rig.step = function(rig: any, now: number, dt: number)
		step(rig, now, dt)
		local name, time = rig:playing(now)
		local upper, at = rig:handling(now)
		rigs[i] = { rig = rig, name = name, time = time, upper = upper, at = at }
	end
end

------------------------------------------------------------------------- съёмка

local function color(c: any): { number }
	return { c.R, c.G, c.B }
end

-- Все видимые детали клиента: форма, размер, место, цвет, прозрачность вместе с приглушением мебели.
local function parts(world: any): { any }
	local list = {}
	local function walk(d: any, tag: string)
		for _, c in d.children do
			if c.desc.isa.BasePart then
				local seen = (1 - prop(c, "Transparency")) * (1 - prop(c, "LocalTransparencyModifier"))
				if seen > 0.02 then
					local cf, size = c.proxy.CFrame, prop(c, "Size")
					local shape = if c.desc.name == "Part" then prop(c, "Shape").Name else c.desc.name
					for _, m in c.children do
						if m.desc.name == "SpecialMesh" then
							local k = prop(m, "Scale")
							shape = if prop(m, "MeshType").Name == "Sphere" then "Ball" else prop(m, "MeshType").Name
							size = Data.v3(size.X * k.X, size.Y * k.Y, size.Z * k.Z)
						end
					end
					table.insert(list, {
						k = shape,
						n = c.name,
						tag = tag,
						s = { size.X, size.Y, size.Z },
						c = { cf:GetComponents() },
						rgb = color(prop(c, "Color")),
						a = 1 - seen,
						neon = prop(c, "Material").Name == "Neon",
					})
				end
			end
			if c.desc.name == "Beam" and prop(c, "Enabled") and c.proxy.Attachment0 and c.proxy.Attachment1 then
				-- лента движка (канат моржа) — короткими брусками вдоль той же кривой
				local from, to = c.proxy.Attachment0.WorldCFrame, c.proxy.Attachment1.WorldCFrame
				local a, d = from.Position, to.Position
				local b, k = a + from.RightVector * c.proxy.CurveSize0, d - to.RightVector * c.proxy.CurveSize1
				local wide = c.proxy.Width0
				local last = a
				for i = 1, 14 do
					local u = i / 14
					local at = a * (1 - u) ^ 3 + b * (3 * u * (1 - u) ^ 2) + k * (3 * u * u * (1 - u)) + d * u ^ 3
					if (at - last).Magnitude > 0.01 then
						local cf = Data.CFrame.lookAt((at + last) / 2, at)
						table.insert(list, { k = "Block", n = c.name, tag = tag, s = { wide, wide, (at - last).Magnitude * 1.02 }, c = { cf:GetComponents() }, rgb = color(c.proxy.Color.Keypoints[1].Value), a = 0, neon = false })
					end
					last = at
				end
			end
			walk(c, `{tag}/{c.name}`)
		end
	end
	walk(world.workspace, "")
	return list
end

-- Дерево экрана: места уже посчитаны, осталось нарисовать.
local function screen(world: any): { any }
	local guis = {}
	local function walk(d: any): any
		if d.desc.name == "Path2D" then
			local box = Gui.rectOf(d.parent)
			local list = {}
			for _, p in d.points or {} do
				local at = p.Position
				table.insert(list, { at.X.Scale * box.w + at.X.Offset * box.scale, at.Y.Scale * box.h + at.Y.Offset * box.scale })
			end
			return if #list > 1 and prop(d, "Visible") then { path = list, z = prop(d, "ZIndex"), color = color(prop(d, "Color3")), alpha = 1 - prop(d, "Transparency"), thick = prop(d, "Thickness") * box.scale } else nil
		elseif not d.desc.isa.GuiObject or not prop(d, "Visible") then
			return nil
		end
		local r = Gui.rectOf(d)
		local node: any = { class = d.desc.name, name = d.name, x = r.x, y = r.y, w = r.w, h = r.h, z = prop(d, "ZIndex"), turn = prop(d, "Rotation"), clip = prop(d, "ClipsDescendants"), back = color(prop(d, "BackgroundColor3")), alpha = 1 - prop(d, "BackgroundTransparency"), children = {} }
		if d.desc.isa.TextLabel or d.desc.isa.TextButton then
			node.text, node.size = prop(d, "Text"), prop(d, "TextSize") * r.scale
			node.color, node.ink = color(prop(d, "TextColor3")), 1 - prop(d, "TextTransparency")
			node.across, node.down, node.wrap, node.line = prop(d, "TextXAlignment").Name, prop(d, "TextYAlignment").Name, prop(d, "TextWrapped"), prop(d, "LineHeight")
		end
		for _, c in d.children do
			if c.desc.name == "UICorner" then
				local k = prop(c, "CornerRadius")
				node.round = k.Scale * math.min(r.w, r.h) + k.Offset * r.scale
			elseif c.desc.name == "UIStroke" and prop(c, "Enabled") then
				node.stroke = { thick = prop(c, "Thickness") * r.scale, color = color(prop(c, "Color")), alpha = 1 - prop(c, "Transparency"), border = prop(c, "ApplyStrokeMode").Name == "Border" }
			else
				table.insert(node.children, walk(c))
			end
		end
		return node
	end
	for _, d in world.playerGui.children do
		if d.desc.name == "ScreenGui" and prop(d, "Enabled") then
			local children = {}
			for _, c in d.children do
				table.insert(children, walk(c))
			end
			if #children > 0 then
				local r = Gui.rectOf(d)
				table.insert(guis, { name = d.name, order = prop(d, "DisplayOrder"), x = r.x, y = r.y, w = r.w, h = r.h, children = children })
			end
		end
	end
	table.sort(guis, function(a, b)
		return a.order < b.order
	end)
	return guis
end

local function words(nodes: { any }, into: { string }): { string }
	for _, n in nodes do
		if n.text and n.text ~= "" and n.ink > 0.3 then
			table.insert(into, n.text)
		end
		words(n.children or {}, into)
	end
	return into
end

local function numbers(t: any): { number }
	return { t:GetComponents() }
end

local function info(i: number): any
	local h, r = w.host, rigs[i]
	return {
		t = e.t,
		phase = w.phase,
		act = h.act,
		chore = h.chore,
		attack = if h.attack then { kind = h.attack.kind, hit = h.attack.hit - w.now } else nil,
		host = { h.x, h.y, h.z, h.yaw },
		clip = r and r.name,
		clipTime = r and r.time,
		upper = r and r.upper,
		upperTime = r and r.at,
		water = Water.level(w.water, w.now),
		words = words(screen(s.clients[i].world), {}),
	}
end

local function shoot(name: string, i: number)
	local world = s.clients[i].world
	local camera = world.workspace.props.CurrentCamera
	local shot = info(i)
	shot.name, shot.client = name, i
	shot.view = { tonumber(width), tonumber(height) }
	shot.camera, shot.fov = numbers(camera.proxy.CFrame), prop(camera, "FieldOfView")
	shot.parts, shot.gui = parts(world), screen(world)
	local r = rigs[i]
	if r then
		local at = r.rig.frame.Position
		shot.rig = { q = table.clone(r.rig.pose.q), t = table.clone(r.rig.pose.t), scale = r.rig.scale, frame = numbers(r.rig.frame), bones = raw.bones }
		shot.level, shot.floor = Water.at(w.water, w.now, at.X, at.Z), Water.floorAt(at.X, at.Z, 0)
	end
	local people = {}
	for k, client in s.clients do
		local root = client:character()
		people[k] = root and { root.proxy.Position.X, root.proxy.Position.Y, root.proxy.Position.Z } or nil
	end
	shot.people = people
	shot.touch = world.device.touch
	fs.writeFile(`{out}/shots/{name}.json`, serde.encode("json", shot))
	saved[name] = true
	print(string.format("%6.1f с  %-14s %s %s %s %.2f", e.t, name, w.phase, w.host.act, tostring(shot.clip), shot.clipTime or 0))
end

---------------------------------------------------------------- глаза игрока

local turned: { { yaw: number, pitch: number } } = {}
local function near(a: number, b: number): number
	return math.atan2(math.sin(a - b), math.cos(a - b))
end

-- Человек поглядывает на моржа, а в дороге и внутри — туда, куда идёт. Поставленные кадры игры не трогаем.
local function look(i: number, dt: number)
	local client = s.clients[i]
	local root = client:character()
	local id = client.player.props.UserId
	local p = w.players[id]
	if not root or not p or w.phase == "door" or w.phase == "result" or p.state == "moving" then
		return
	end
	local at = root.proxy.Position
	local dx, dz = w.host.x - at.X, w.host.z - at.Z
	local far = math.sqrt(dx * dx + dz * dz)
	if p.state == "hold" or far > 48 then
		local go = client.device.walk
		if go.Magnitude < 0.1 then
			return
		end
		dx, dz = go.X, go.Z
	end
	local camera = client.world.workspace.props.CurrentCamera
	local cf = camera.proxy.CFrame
	local ahead = cf.LookVector
	local me = turned[i] or { yaw = math.atan2(-ahead.X, -ahead.Z), pitch = -0.2 }
	turned[i] = me
	local step = near(math.atan2(-dx, -dz), me.yaw)
	me.yaw += math.clamp(step * 4 * dt, -2.6 * dt, 2.6 * dt)
	me.pitch = if p.state == "tub" then -0.12 else -0.2
	camera.proxy.CFrame = Data.CFrame.new(cf.Position) * Data.CFrame.Angles(0, me.yaw, 0) * Data.CFrame.Angles(me.pitch, 0, 0)
end

------------------------------------------------------------------- что снимаем

local function clip(i: number, name: string, from: number): boolean
	local r = rigs[i]
	return r ~= nil and ((r.name == name and r.time >= from) or (r.upper == name and r.at >= from))
end
local function view(i: number): any
	return w.players[s.clients[i].player.props.UserId]
end
local function to(i: number, x: number, z: number): number
	local root = s.clients[i]:character()
	return if root then Geo.distance(root.proxy.Position.X, root.proxy.Position.Z, x, z) else math.huge
end
-- Морж в кадре: грудь не у края и не за стеной, сам он не дальше far. through — мебель не мешает.
local function sees(i: number, far: number, through: boolean?): boolean
	local camera = s.clients[i].world.workspace.props.CurrentCamera.proxy
	local at = camera:WorldToViewportPoint(Data.v3(w.host.x, w.host.y + 7, w.host.z))
	local view = camera.ViewportSize
	local eye = camera.CFrame.Position
	return at.Z > 5 and at.Z < far and at.X > view.X * 0.2 and at.X < view.X * 0.75 and at.Y > view.Y * 0.15 and at.Y < view.Y * 0.8
		and not Geo.hidden(eye.X, eye.Z, w.host.x, 9, w.host.z, Layout.occluders)
		and (through or module(s.clients[i].world, "Lens").blocking(eye.X, eye.Y, eye.Z, w.host.x, w.host.y + 9, w.host.z) == nil)
end
-- Насколько он повёрнут к камере лицом: 1 — прямо в неё, 0 — боком.
local function face(i: number): number
	local eye = s.clients[i].world.workspace.props.CurrentCamera.proxy.CFrame.Position
	local fx, fz = Geo.forward(w.host.yaw)
	local dx, dz = eye.X - w.host.x, eye.Z - w.host.z
	return (fx * dx + fz * dz) / math.max(1, math.sqrt(dx * dx + dz * dz))
end
-- Идёт удар kind, и до попадания (минус) или после него прошло столько.
local function blow(kind: string, from: number): boolean
	local a = w.host.attack
	return a ~= nil and a.kind == kind and w.now - a.hit > from
end

local resultAt = math.huge
local WANT: { { any } } = {
	{ "1-door", 1, function() return w.phase == "door" and clip(1, "greet", 1.6) end },
	{ "2-caught", nil, function(i) return view(i).alarm and w.now > view(i).alarm.start + 0.45 end },
	{ "2-smile", nil, function(i) return view(i).smile and clip(i, "nod", 0.3) and sees(i, 44, true) end, 4 },
	{ "3-asks", nil, function(i) return w.favour and w.favour.state == "wait" and clip(i, "ask", 0.9) and sees(i, 40) end },
	{ "3-brings", nil, function(i) return view(i).holds == "favour" and to(i, w.host.x, w.host.z) < 15 and sees(i, 40) end },
	{ "3-favour", nil, function(i) return clip(i, "thanks", 0.9) and sees(i, 30) end },
	{ "4-yawn", nil, function(i) return clip(i, "yawn", 2.2) and view(i).holds == nil and sees(i, 32) and face(i) > 0.25 end, 4 },
	{ "5-hold", nil, function(i) return view(i).state == "hold" and w.now > (view(i).holdFinish or 0) - Config.hold.limit + 4 end },
	{ "5-heart", nil, function(i) return view(i).state == "hold" and view(i).holds == "heart" end },
	{ "5-belly", 2, function() return view(1).state == "hold" and w.host.act == "walk" and w.now > w.host.start + 1.2 and sees(2, 44, true) end },
	{ "6-rage", nil, function(i) return clip(i, "rage", 1.1) and sees(i, 40) end },
	{ "7-ready", nil, function(i) return blow("slam", -0.6) and sees(i, 44) end, 4 },
	{ "7-slam", nil, function(i) return blow("slam", 0.25) and sees(i, 44) end, 4 },
	{ "8-ready", nil, function(i) return blow("rope", -0.4) and sees(i, 44) end, 4 },
	{ "8-rope", nil, function(i) return clip(i, "reel", 0.4) and sees(i, 44) end, 4 },
	{ "9-ready", nil, function(i) return blow("ram", -0.5) and sees(i, 44) end, 4 },
	{ "9-ram", nil, function(i) return clip(i, "ram", 0.35) and sees(i, 44) end, 4 },
	{ "10-slip", 1, function() return w.phase == "finale" and w.host.onRail and w.tub.s - w.host.s < 19 and w.tub.s > 34 and view(1).state == "tub" and sees(1, 60) end, 4 },
	{ "10-lunge", 1, function() return w.phase == "finale" and clip(1, "ram", 0.1) end, 4 },
	{ "11-pier", 1, function() return w.phase == "result" and w.now > resultAt end },
}
local times: { number } = {}
for t in (options.at or ""):gmatch("[%d%.]+") do
	table.insert(times, tonumber(t) :: number)
end

local tape = {}
local nextAt, resultFrom = 0, nil :: number?
local kinds = { "slam", "rope", "ram" }
local SHOT: { [string]: string } = { slam = "7-slam", rope = "8-rope", ram = "9-ram" }
local order = 0
local taken: { [string]: number } = {}
local takenAt: { [string]: number } = {}
local lastSeq = 0
local done = e:run(420, function()
	for i in s.clients do
		look(i, e.dt)
	end
	if w.phase == "result" and not resultFrom then
		resultFrom = w.now
		resultAt = w.now + 2.6
	end
	-- за короткую громкую часть нужны все три удара: следующий вид задаём по кругу
	local a = w.host.attack
	if a and a.seq ~= lastSeq then
		lastSeq = a.seq
		order += 1
	end
	if w.phase == "loud" then
		local kind = kinds[1 + order % 3]
		for k = 0, 2 do
			local next = kinds[1 + (order + k) % 3]
			if not saved[SHOT[next]] then
				kind = next
				break
			end
		end
		w.host.kind = kind
	end
	for _, want in WANT do
		-- четвёртое — сколько раз снять: выбирать кадр удобнее из нескольких
		local name, who = want[1], want[2]
		local takes = taken[name] or 0
		if takes < (want[4] or 1) and w.now > (takenAt[name] or 0) + 2.5 then
			for _, i in if w.phase == "loud" then { 2, 1 } else { 1, 2 } do
				if (who == nil or who == i) and view(i) and want[3](i) then
					shoot(name .. (if takes == 0 then "" else string.char(97 + takes)), i)
					taken[name], takenAt[name] = takes + 1, w.now
					break
				end
			end
		end
	end
	for k, t in times do
		if e.t >= t and not saved[`t{t}`] then
			shoot(`t{t}`, 1)
		end
	end
	if e.t >= nextAt then
		nextAt = e.t + 0.1
		local line = info(1)
		line.people = {}
		for i, client in s.clients do
			local root = client:character()
			local p = view(i)
			line.people[i] = { at = root and { round(root.proxy.Position.X * 10) / 10, round(root.proxy.Position.Y * 10) / 10, round(root.proxy.Position.Z * 10) / 10 }, state = p and p.state, holds = p and p.holds, words = words(screen(client.world), {}) }
		end
		table.insert(tape, line)
	end
	return if resultFrom and w.now > resultFrom + 6 then true else nil
end)
fs.writeFile(`{out}/visit.json`, serde.encode("json", tape))
s.clean()
local missing = {}
for _, want in WANT do
	if not saved[want[1]] then
		table.insert(missing, want[1])
	end
end
print(`записано {#tape} строк, итог {done and "есть" or "не дождались"}, побег {w.result and w.result.win}; не случилось: {if #missing > 0 then table.concat(missing, ", ") else "всё было"}`)
