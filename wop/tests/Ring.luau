--!strict
-- Ринг для проверок и съёмки: весь клиентский бой на поддельном движке, а вместо сервера — свой ведущий с тем же Fight.
-- r = Ring.new(o); r.fight({ a, b, orders, glitch, seed }) → m; r.run(сек, каждый_кадр)
local fs = require("@lune/fs") :: any
local Fight = require("../src/shared/core/Fight") :: any
local Recipe = require("../src/shared/Recipe") :: any
local Stage = require("./Stage") :: any
local Data = require("../../roblox/tests/engine/Data") :: any

local Ring = {}
local root = ((debug.info(1, "s") :: string):gsub("^%[string \"", ""):gsub("\"%]$", ""):gsub("tests/Ring%.?l?u?a?u?$", ""))
local MAIN = [[
local Net = require("@game/ReplicatedStorage/Shared/Net")
local State = require("./State")
local RunService = game:GetService("RunService")
State.user, State.screen = 1, "fight"
State.me = { ready = true, ai = "gpd", busy = nil, lang = State.lang }
local mods, all = {}, { State = State, played = {}, warned = {} }
_G.T = all
Net.get("Match").OnClientEvent:Connect(function(k, a, b)
	if k == "stage" then State.stages[a.id] = a elseif k == "close" then State.stages[a] = nil end
end)
Net.get("World").OnClientEvent:Connect(function(k, a) if k == "yard" then State.yard = a end end)
State.sound = function(name) all.played[name] = (all.played[name] or 0) + 1 end
for _, name in { "Sound", "Fx", "Camera", "Arena", "FightUi", "Crowd", "Raid" } do
	local m = require(script.Parent:FindFirstChild(name))
	all[name] = m
	if m.start then m.start() end
	if m.step then table.insert(mods, m) end
end
all.Puppet = require("./Puppet")
all.Prompt, all.Ui = require("./Prompt"), require("./Ui")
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

function Ring.new(o: any?): any
	local opt = o or {}
	local patch: any = {
		["src/client/Main.client.luau"] = function() return MAIN end,
		["src/server/Main.server.luau"] = function() return 'require("@game/ReplicatedStorage/Shared/Net").start()' end,
	}
	if not fs.isFile(root .. "src/client/Puppet.luau") and opt.puppet then
		patch["src/client/Puppet.luau"] = function() return fs.readFile(opt.puppet) end
	end
	for path, fn in opt.patch or {} do
		patch[path] = fn
	end
	local e = Stage.new({ patch = patch, fps = opt.fps or 30 })
	local c = e:join({ name = "Player", id = 1, touch = opt.touch ~= false, viewport = Data.v2(opt.w or 844, opt.h or 390), locale = opt.locale or "ru-ru", ping = 20, loss = 0, loadTime = 0.1 })
	local r: any = { e = e, c = c, todo = {}, stages = {}, id = 0, sent = {} }
	local function tell(channel: string, ...: any)
		(e.server:service("ReplicatedStorage").proxy.Net :: any)[channel]:FireAllClients(...)
	end
	r.tell = tell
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
	ready(r)

	-- бой целиком. plan(n, kind, who) → Input или nil (тогда решает бот); glitch — ключ сбоя вместо выпавшего
	function r.fight(x: any): any
		r.id += 1
		local a = Recipe.new(x.a, { ai = x.aiA or "gpd", nick = "Саша", user = if x.watch then 3 else 1, seed = x.seed or 5, accuracy = 0.5, heat = 0, patches = 2, power = 1 })
		local b = Recipe.new(x.b, { ai = x.aiB or "deep", nick = "Мира", user = 2, seed = (x.seed or 5) + 1, accuracy = 0.5, heat = 0, patches = 2, power = 1 })
		local m = { id = r.id, place = x.place or 1, kind = "duel", seed = x.seed or 5, round = 1, best = 1, score = { 0, 0 }, a = a, b = b, jail = x.jail or {}, used = { {}, {} } }
		local s: any = { id = m.id, place = m.place, kind = "duel", state = "born", till = e:serverTime() + 3, round = 1, score = { 0, 0 }, guess = { 0, 0 }, max = 1, best = 1, sides = {} }
		for i, q in { a, b } do
			s.sides[i] = { nick = q.nick, ai = q.ai, user = q.user, ready = true, last = q.prompt, bot = false, ghost = false }
		end
		local F = Fight.new(m)
		tell("Match", "stage", s)
		tell("Match", "open", m, e:serverTime() + 0.2)
		local beat: any
		local function go(at: number, bt: any)
			local inputs = {}
			for i = 1, 2 do
				inputs[i] = (if x.plan then x.plan(bt.n, bt.kind, i, F, bt) else nil) or Fight.bot(F, i, 0.7)
				inputs[i].luck = inputs[i].luck or 0.01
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
			if x.glitch and bt.glitch then
				for _, g in bt.glitch do
					g.key = x.glitch
				end
			end
			tell("Match", "beat", m.id, bt, at)
			r.at(at - e:serverTime() + bt.close, function()
				go(at, bt)
			end)
		end
		r.over, r.F, r.stage, r.m = false, F, s, m
		r.at(3, function()
			s.state = "fight"
			tell("Match", "stage", s)
			beat(e:serverTime() + 0.25)
		end)
		return m
	end
	return r
end

return Ring
