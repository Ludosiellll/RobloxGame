--!strict
-- Ринг для проверок и съёмки: весь клиентский бой на поддельном движке, а вместо сервера — свой ведущий с тем же Fight.
-- r = Ring.new(o); r.fight({ a, b, orders, force, seed, live }) → m; r.run(сек, каждый_кадр)
local fs = require("@lune/fs") :: any
local process = require("@lune/process") :: any
local Brawl = require("../src/shared/core/Brawl") :: any
local Brawls = require("../src/shared/data/Brawls") :: any
local Fight = require("../src/shared/core/Fight") :: any
local Recipe = require("../src/shared/Recipe") :: any
local Stage = require("./Stage") :: any
local Data = require("../../roblox/tests/engine/Data") :: any
local Instances = require("../../roblox/tests/engine/Instances") :: any

-- crowd: зрители настоящими сетками. В поддельном движке набор пустой, а загрузка знает только ссылки
do -- до первого клиента: потом классы уже собраны
	local Mesh = Instances.class("MeshPart")
	Mesh.ApplyMesh = function() end -- сетку узнаём по имени детали
	local Provider = Instances.class("ContentProvider")
	local load = Provider.PreloadAsync
	Provider.PreloadAsync = function(d: any, list: any, fn: any)
		if type(list[1]) == "string" or list[1].ClassName ~= "MeshPart" then
			return load(d, list, fn)
		end
		local ids = {}
		for i in list do
			ids[i] = `rbxassetid://{i}`
		end
		return load(d, ids, fn)
	end
end

local Ring = {}
local root = ((debug.info(1, "s") :: string):gsub("^%[string \"", ""):gsub("\"%]$", ""):gsub("tests/Ring%.?l?u?a?u?$", ""))
local MAIN = [[
local Net = require("@game/ReplicatedStorage/Shared/Net")
local State = require("./State")
local RunService = game:GetService("RunService")
State.user, State.screen = 1, "fight"
State.me = { ready = true, ai = "gpd", busy = nil, lang = State.lang }
local mods, all = {}, { State = State, played = {}, warned = {} }
all.Play, all.Places = require("./Fight/Play"), require("@game/ReplicatedStorage/Shared/Places")
_G.T = all
Net.get("Match").OnClientEvent:Connect(function(k, a, b)
	if k == "stage" then State.stages[a.id] = a elseif k == "close" then State.stages[a] = nil end
end)
Net.get("World").OnClientEvent:Connect(function(k, a) if k == "yard" then State.yard = a end end)
all.State = State
for _, name in { "Sound", "Fx", "Camera", "Arena", "FightUi", "Crowd", "Raid" } do
	local m = require(script.Parent:FindFirstChild(name))
	all[name] = m
	if m.start then m.start() end
	if m.step then table.insert(mods, m) end
end
State.sound = function(name) all.played[name] = (all.played[name] or 0) + 1 end
all.Puppet = require("./Puppet")
all.Mark, all.Orders = require("./Fight/Mark"), require("./Fight/Orders")
all.Pool = require("./Fight/Pool")
all.Tell, all.Actor = require("./Fight/Tell"), require("./Fight/Actor")
all.Items, all.Things, all.Finish, all.Shout, all.Play = require("./Fight/Items"), require("./Fight/Things"), require("./Fight/Finish"), require("./Fight/Shout"), all.Play
all.Nouns, all.Lexicon, all.Rules = require("@game/ReplicatedStorage/Shared/data/Nouns"), require("@game/ReplicatedStorage/Shared/core/Lexicon"), require("@game/ReplicatedStorage/Shared/core/Rules")
all.Duel, all.Scene = require("./Fight/Duel"), require("./Scene")
all.Panels, all.Doubt = require("./Fight/Panels"), require("./Fight/Doubt")
all.Prompt, all.Ui = require("./Prompt"), require("./Ui")
all.Words, all.Caption, all.Bodies, all.Lesson, all.Learned, all.Acts = require("./Fight/Words"), require("./Fight/Caption"), require("./Fight/Bodies"), require("./Fight/Lesson"), require("./Fight/Learned"), require("./Fight/Acts")
all.Forge, all.Power, all.Look = require("./Fight/Forge"), require("./Fight/Power"), require("./Fight/Look")
all.Brawl, all.Stage = require("./Brawl"), require("./Fight/BrawlStage")
all.ready = true
RunService.RenderStepped:Connect(function(dt)
	dt = math.min(dt, 0.05)
	all.busy = true
	for _, m in mods do m.step(dt) end
	all.Prompt.step()
	all.Puppet.flush()
	all.busy = false
end)
]]

local function ready(r: any)
	r.e:run(20, function()
		local g = r.c.world.globals
		local T = g and g._G.T
		return T ~= nil and T.ready
	end)
	if #r.e.errors > 0 or not ((r.c.world.globals or { _G = {} })._G.T or {}).ready then
		error("клиент боя не поднялся: " .. Stage.errors(r.e))
	end
end

local FAKE = [[
local function fake(info: any): Model
	local m = Instance.new("Model")
	for name, d in info.parts do
		local p = Instance.new("MeshPart")
		p.Name, p.Size, p.CFrame = name, d.size, FLIP * CFrame.new(d.at)
		p:SetAttribute("Glb", info.name .. "/" .. name)
		p.Parent = m
	end
	return m
end
]]
function Ring.new(o: any?): any
	local opt = o or {}
	local patch: any = {
		["src/client/Main.client.luau"] = function() return MAIN end,
		["src/server/Main.server.luau"] = function() return 'require("@game/ReplicatedStorage/Shared/Net").start()' end,
	}
	if opt.world then -- крыша и базы из запечённых моделей: папка U, как у tools/shots
		local U = process.env.U
		patch["src/shared/data/Props.luau"] = function() return fs.readFile(U .. "/props.luau") end
		patch["src/server/Stock.luau"] = function(text) return (text:gsub("pcall%(InsertService%.LoadAsset, InsertService, info%.id%)", "pcall(fake, info)"):gsub("function Stock%.load%(%)", FAKE .. "function Stock.load()", 1)) end
		patch["src/server/Main.server.luau"] = function() return 'require("@game/ReplicatedStorage/Shared/Net").start()\nrequire("./World").start()' end
	end
	local puppet = opt.puppet or process.env.PUPPET
	if not fs.isFile(root .. "src/client/Puppet.luau") and puppet then
		patch["src/client/Puppet.luau"] = function() return fs.readFile(puppet) end
	end
	for path, fn in opt.patch or {} do
		patch[path] = fn
	end
	local e = Stage.new({ patch = patch, fps = opt.fps or 30 })
	local c = e:join({ name = "Player", id = 1, touch = opt.touch ~= false, viewport = Data.v2(opt.w or 844, opt.h or 390), locale = opt.locale or "ru-ru", ping = 20, loss = 0, loadTime = 0.1 })
	local r: any = { e = e, c = c, todo = {}, stages = {}, id = 0, sent = {} }
	local held: ((...any) -> ())? = nil
	function r.hold(fn: any) -- письма боя уходят в fn, а не клиенту
		held = fn
	end
	local function tell(channel: string, ...: any)
		if held then
			held(channel, ...)
			return
		end
		(e.server:service("ReplicatedStorage").proxy.Net :: any)[channel]:FireAllClients(...)
	end
	r.tell = tell;
	(e.server:service("ReplicatedStorage").proxy.Net :: any).Do.OnServerEvent:Connect(function(_p: any, ...: any)
		table.insert(r.sent, { ... })
		if r.live then
			r.live(...)
		end
	end)
	function r.at(after: number, fn: () -> ())
		table.insert(r.todo, { t = e.t + after, fn = fn })
	end
	function r.run(sec: number, each: (() -> boolean?)?): boolean
		return e:run(sec, function(): boolean?
			for i = #r.todo, 1, -1 do
				local x = r.todo[i]
				if x and x.t <= e.t then
					table.remove(r.todo, i)
					x.fn()
				end
			end
			return if each then each() else nil
		end)
	end
	function r.client(): any
		return c.world.globals._G.T
	end
	if opt.crowd then
		r.seat = function()
			local g = c.world.globals
			local kit = g.game:GetService("ReplicatedStorage"):FindFirstChild("Kit")
			for _, kind in { "sign", "corn", "cap", "scarf", "finger", "beard" } do
				for _, tail in { "", "_own", "_up", "_up_own" } do
					local p = g.Instance.new("MeshPart")
					p.Name = `fan_{kind}{tail}`
					p.Parent = kit
				end
			end
		end
	end
	ready(r)
	if r.seat then
		r.seat()
	end

	function r.button(name: string): any
		return Stage.button(c, name)
	end
	function r.press(name: string)
		c:click(r.button(name))
	end
	-- письмо игрока серверу: последнее с таким именем
	function r.got(name: string): any
		for i = #r.sent, 1, -1 do
			if r.sent[i][1] == name then
				return r.sent[i][2]
			end
		end
		return nil
	end
	-- модель в ReplicatedStorage.Dreams у игрока: x = { kind, parts = { имя = { at, size } } }, glb — чем рисовать на снимке
	function r.model(key: string, x: any, glb: string?)
		local g = c.world.globals
		local store = g.game:GetService("ReplicatedStorage")
		local folder = store:FindFirstChild("Dreams")
		if not folder then
			folder = g.Instance.new("Folder")
			folder.Name = "Dreams"
			folder.Parent = store
		end
		local model = g.Instance.new("Model")
		model.Name = key
		model:SetAttribute("kind", x.kind)
		for name, q in x.parts do
			local p = g.Instance.new("MeshPart")
			p.Name, p.Size = name, g.Vector3.new(q.size[1], q.size[2], q.size[3])
			p.CFrame = g.CFrame.new(q.at[1], q.at[2], q.at[3])
			if glb then
				p:SetAttribute("Glb", `{glb}/{name}`)
			end
			p.Parent = model
		end
		model.Parent = folder
	end
	-- бой целиком. plan(n, kind, who) → Input или nil (тогда решает бот); glitch — ключ сбоя вместо выпавшего
	function r.fight(x: any): any
		r.id += 1
		local a = Recipe.new(x.a, { ai = x.aiA or "gpd", nick = "Саша", user = if x.watch then 3 else 1, seed = x.seed or 5, accuracy = 0.5, heat = 0, patches = 2, power = 1, stars = x.stars, scene = x.scene, birth = x.birth, cheer = x.cheer, bot = if x.live then false else nil })
		local b = Recipe.new(x.b, { ai = x.aiB or "deep", nick = "Мира", user = 2, lie = x.lie, seed = (x.seed or 5) + 1, accuracy = 0.5, heat = 0, patches = 2, power = 1 })
		a.poster, b.poster = x.poster, x.posterB
		for i, q in { a, b } do -- вид бойца, как вписывает server/Dream: way, face, trick, size, dream
			for k, v in (if i == 1 then x.lookA else x.lookB) or {} do
				q[k] = v
			end
		end
		local m = { id = r.id, place = x.place or 1, kind = "duel", seed = x.seed or 5, round = 1, best = 1, score = { 0, 0 }, a = a, b = b, jail = x.jail or {}, teach = x.teach, pace = x.pace, used = { {}, {} }, force = x.force, cond = x.cond }
		local s: any = { id = m.id, place = m.place, kind = "duel", cond = x.cond, state = x.state or "born", till = e:serverTime() + 3, round = 1, score = { 0, 0 }, guess = { 0, 0 }, max = 1, best = 1, sides = {} }
		for i, q in { a, b } do
			s.sides[i] = { nick = q.nick, ai = q.ai, user = q.user, ready = true, last = q.prompt, bot = false, ghost = false }
		end
		local F = Fight.new(m)
		tell("Match", "stage", s)
		tell("Match", "open", m, e:serverTime() + 0.2)
		-- wait = { { sec, ok, own }, … } по бойцам: письма о лепке, как у server/Bout. sec — через сколько модель готова, edge — крайний срок
		local start = 3
		local edge = e:serverTime() + (x.edge or 30)
		for i, w in x.wait2 or {} do
			tell("Match", "dream", m.id, i, "wait", edge)
			r.at(w[1], function()
				if w[3] then
					w[3]()
				end
				tell("Match", "dream", m.id, i, "out", e:serverTime() + 0.25, w[2])
			end)
			start = math.max(start, w[1] + 0.25 + 3)
		end
		local beat: any
		local done = 0 -- такт, который уже развязан
		local function go(at: number, bt: any, own: string?)
			if done >= bt.n then
				return
			end
			done = bt.n
			local inputs = {}
			for i = 1, 2 do
				inputs[i] = (if x.plan then x.plan(bt.n, bt.kind, i, F, bt) else nil) or Fight.bot(F, i, 0.7)
				inputs[i].luck = inputs[i].luck or 0.01
				if i == 1 and own then
					inputs[i].order = own
				end
			end
			local events = Fight.go(F, inputs)
			local start = e:serverTime() + 0.25
			tell("Match", "go", m.id, bt.n, inputs, start)
			local last = 0
			for _, v in events do
				last = math.max(last, v.t)
			end
			if F.win then
				r.at(1.6 + last, function()
					s.state, s.win, s.till = "done", F.win, e:serverTime() + 5
					s.score[F.win] += 1
					tell("Match", "over", m.id, { win = F.win, why = Fight.reason(F), done = true, score = s.score })
					tell("Match", "stage", s)
					if not x.stay then
						r.at(4, function()
							tell("Match", "close", m.id)
						end)
					end
					r.over = true
				end)
			else
				beat(math.max(at + bt.dur, start + last + 0.2))
			end
		end
		beat = function(at: number)
			local bt = Fight.beat(F)
			tell("Match", "beat", m.id, bt, at)
			local pressed = 0
			-- live: приказ игрока принимаем, как server/Moves: в первом бою только верный
			r.live = if x.live and bt.kind == "clash" then function(what: string, order: any)
				local must = Fight.must(F, 1)
				if what == "order" and done < bt.n and must and must ~= order then
					tell("Match", "no", m.id, bt.n, order, must)
				elseif what == "order" and x.wait then -- как server/Moves против бота: развязка через полсекунды после нажатия
					pressed += 1
					local mark = pressed
					r.at(x.wait, function()
						if mark == pressed then -- новое нажатие отсчитывает паузу заново
							go(at, bt, order)
						end
					end)
				elseif what == "order" then
					go(at, bt, order)
				end
			end else nil
			r.at(at - e:serverTime() + bt.close, function()
				go(at, bt)
			end)
		end
		r.over, r.F, r.stage, r.m = false, F, s, m
		r.at(start, function()
			s.state = "fight"
			tell("Match", "stage", s)
			beat(e:serverTime() + 0.25)
		end)
		return m
	end
	-- бой Двора: круг «пишем — дерёмся», потом победа или поражение
	function r.raid(x: any): any
		local T = r.client()
		T.State.screen, T.State.me.busy = "base", "boss"
		local v: any = { key = x.key, name = x.name or x.key, hp = 200, max = 200, weak = "Боится огня, но никому не скажет", round = 1, state = "write", till = e:serverTime() + 3, fighters = {}, hits = {}, down = {}, crew = #x.words }
		local function send()
			tell("World", "yard", { phase = "boss", till = v.till, boss = table.clone(v) })
		end
		local function round(n: number)
			v.round, v.state, v.till, v.fighters, v.hits, v.down = n, "write", e:serverTime() + 3, {}, {}, {}
			send()
			r.at(1.5, function()
				for i, w in x.words do
					table.insert(v.fighters, Recipe.new(w, { ai = ({ "gpd", "claw", "grok", "deep" })[i % 4 + 1], nick = "Мира", user = i, seed = i }))
				end
				send()
			end)
			r.at(3, function()
				local per = v.max / 2 / #x.words * (if x.lose then 0.5 else 1)
				for i in x.words do
					table.insert(v.hits, { user = i, nick = "Мира", p = "", d = math.round(per), t = 0.6 + (i - 1) * math.min(1, 6 / #x.words), weak = i % 3 == 0, again = false })
				end
				v.hp = math.max(0, v.hp - per * #x.words)
				v.state, v.till, v.down = "fight", e:serverTime() + 10, { #x.words }
				send()
			end)
			r.at(13, function()
				if n == 2 then
					v.state, v.till = if x.lose then "lost" else "won", e:serverTime() + 8
					send()
				else
					round(n + 1)
				end
			end)
		end
		round(1)
		return v
	end
	-- Свалка: письма как у server/Melee. words — промпты, первая половина в первой команде; mine — чей номер у игрока; want(n, i, turn, F) → приказ
	function r.brawl(x: any): any
		local T = r.client()
		T.State.screen, T.State.me.busy = x.screen or "base", if x.watch then nil else "party"
		r.id += 1
		local mine = if x.watch then 0 else x.mine or 1
		local half = x.half or math.ceil(#x.words / 2)
		local list, f = {}, {}
		for i, w in x.words do
			local k = if i <= half then 1 else 2
			local seat = if k == 1 then i else i - half
			local rec = Recipe.new(w, { ai = if x.ais then x.ais[k] else ({ "gpd", "claw", "grok", "deep" })[i % 4 + 1], nick = (x.nicks or { "Саша", "Мира", "Лёва", "Ника", "Тим", "Боря", "Яна", "Глеб" })[i], user = if i == mine then 1 else 100 + i, seed = i })
			list[i] = { team = k, seat = seat, nick = rec.nick, f = Recipe.build(rec), living = i == mine, skill = 0.35 }
			f[i] = { team = k, seat = seat, user = rec.user, nick = rec.nick, ai = rec.ai, kind = if i == mine then nil else "ghost", r = rec, down = false }
		end
		local F = Brawl.new(x.seed or 5, list)
		for i, m in F.men do
			f[i].hp, f[i].max = m.hp, m.max
		end
		local at = e:serverTime() + Brawls.time.lead
		local m: any = { id = r.id, place = x.place or 0, at = at, first = at + Brawls.time.enter, turns = Brawls.turns, theme = "Что угодно", teams = { { ai = if x.ais then x.ais[1] else nil }, { ai = if x.ais then x.ais[2] else nil } }, f = f }
		r.B, r.bm, r.closed, r.go = F, m, false, {}
		local function say(...: any)
			tell("World", "brawl", ...)
		end
		if not x.late then
			say("open", m)
		end
		local want: { [number]: any } = {}
		r.live = function(what: string, order: any)
			if what == "order" and F.turn and not F.win then
				want[mine] = order
				say("call", m.id, F.n, list[mine].team, { [mine] = order })
			end
		end
		local function turn(from: number)
			local b = Brawl.turn(F)
			b = table.clone(b)
			b.at, want = from, {}
			r.turn = b
			m.turn = b
			if x.late == b.n then -- зашёл посреди боя
				for i, q in F.men do
					f[i].hp, f[i].down = q.hp, q.down
				end
				say("open", m)
			end
			say("turn", m.id, b)
			if x.press then -- нажимает сам, как живой игрок
				r.at(from + 1.1 - e:serverTime(), function()
					local o = x.want(b.n, mine, b, F)
					if r.button("order-" .. o) then
						r.press("order-" .. o)
					end
				end)
			end
			r.at(from + b.close - e:serverTime() + 0.05, function()
				if x.want then
					want[mine] = want[mine] or x.want(b.n, mine, b, F)
				end
				local g = Brawl.go(F, want)
				g.n, g.at = b.n, from + b.close + 0.15
				table.insert(r.go, g)
				say("go", m.id, g)
				local next = g.at + b.dur - b.close
				r.at(next - 0.25 - e:serverTime(), function()
					if F.win or b.n == x.stop then
						F.win = F.win or 1
						r.over = { win = F.win, by = F.by or "ko", moment = Brawl.best(F) }
						say("over", m.id, r.over)
						r.at(Brawls.time.over, function()
							r.closed = true
							say("close", m.id)
						end)
					else
						turn(next)
					end
				end)
			end)
		end
		r.at(Brawls.time.lead + Brawls.time.enter - 0.25, function()
			turn(m.first)
		end)
		return m
	end
	return r
end

return Ring
