--!strict
-- Вид раунда на настоящем сервере: один на всех, решает сервер, время и награды те же. И бот новичка: не сильнее ступени, до которой тот дошёл.
local Climb = require("../src/shared/core/Climb") :: any
local Kit = require("./FightKit") :: any
local Pace = require("../src/shared/core/Pace") :: any
local Paces = require("../src/shared/data/Paces") :: any
local Story = require("../src/shared/data/Story") :: any
local Themes = require("../src/shared/data/Themes") :: any

return function(t: any)
	local k = Kit(t)
	local function wait(e: any, seconds: number, fn: () -> any, what: string)
		t.truthy(e:run(seconds, function()
			return fn() and true or false
		end), `не дождались: {what}. {k.why(e)}`)
	end
	-- сервер, где каждый раунд одного вида; key = "" — всегда обычный
	local function arena(key: string, o: any?): any
		local options = table.clone(o or {})
		options.fps = 10
		options.patch = { ["src/shared/core/Pace.luau"] = function(text: string): string
			local out, n = text:gsub("return Pace%s*$", `Pace.pick = function() return {if key == "" then "nil" else `"{key}"`} end\nreturn Pace\n`)
			assert(n == 1)
			return out
		end }
		return k.arena(options)
	end
	-- вид каждого раунда: в матче и в первом такте
	local function seen(c: any): ({ string }, { string }, { any })
		local a, b, m = {}, {}, {}
		for _, x in c.log do
			if x[1] == "open" then
				table.insert(a, x[2].pace or "-")
				table.insert(m, x[2])
			elseif x[1] == "beat" and x[3].n == 1 then
				table.insert(b, x[3].pace or "-")
			end
		end
		return a, b, m
	end
	local function pair(e: any): (any, any)
		k.skilled(e, 1)
		k.skilled(e, 2)
		return k.fighter(e, { id = 1, name = "Ann", locale = "ru-ru", say = function() return "огненный кот" end }), k.fighter(e, { id = 2, name = "Bob", say = function() return "ледяной дракон" end })
	end

	t.test("вид раунда одинаков у бойцов, зрителя и зашедшего посреди боя; клиент его не меняет", function()
		for _, p in Paces.list do
			local e = arena(p.key)
			local a, b = pair(e)
			k.skilled(e, 3)
			local c = k.fighter(e, { id = 3, name = "Cat" })
			k.act(a, "queue", true)
			k.act(b, "queue", true)
			k.till(e, a, "fight", 30)
			for _, x in { "queue", "word", "order", "patch", "fix", "again" } do -- лишнее в просьбах сервер не читает
				k.send(a, x, { pace = "double", stake = 1 }, "double")
			end
			local d = k.enter(e, { id = 4, name = "Dan" })
			d.log = {}
			d.world:service("ReplicatedStorage").proxy.Net.Match.OnClientEvent:Connect(function(kind: string, x: any, y: any, z: any)
				table.insert(d.log, { kind, x, y, z })
			end)
			k.till(e, a, "done", 300)
			local ma, ba, full = seen(a)
			t.truthy(#ma >= 2 and #ba == #ma, `раундов {#ma}, первых тактов {#ba}`)
			for i, m in full do
				t.eq({ ma[i], ba[i], m.stake, m.last }, { p.key, p.key, nil, nil } :: any)
			end
			for _, x in { b, c } do
				local m, first, other = seen(x)
				t.eq({ m, first }, { ma, ba } :: any)
				for i, y in other do
					t.eq(y.seed, full[i].seed)
				end
			end
			for _, key in (seen(d)) do
				t.eq(key, p.key)
			end
			k.clean(e)
		end
	end)

	t.test("награда за бой одна и та же при любом виде раунда", function()
		local want: any = nil
		for _, key in { "", "early", "late", "short", "double" } do
			local e = arena(key)
			local a, b = pair(e)
			k.act(a, "queue", true)
			k.act(b, "queue", true)
			k.till(e, a, "done", 300)
			e:run(0.5)
			local got: any = {}
			for _, c in { a, b } do
				local n = 0
				for _, x in c.tells do
					n += if x[1] == "reward" and type(x[2]) == "table" and x[2].kind == "fight" then 1 else 0
				end
				t.eq(n, 1)
				local r = k.told(c, "reward", "fight")
				got[if r.win then "win" else "lost"] = { r.tokens, r.cups, c.me.fights }
			end
			want = want or got
			t.eq(got, want)
			k.clean(e)
		end
	end)

	t.test("вызов друга, общий раунд и турнир кончаются вовремя при любом виде", function()
		for _, p in Paces.list do
			local e = arena(p.key, { at = 10 })
			local a, b = pair(e)
			k.act(a, "challenge", 2)
			k.act(b, "accept", 1)
			k.till(e, a, "done", 300)
			t.eq(k.mine(a).kind, "friend")
			t.eq((seen(a))[1], p.key)
			k.act(a, "leave")
			k.act(b, "leave")
			local late = false
			local kinds: any = {}
			local signed: any = {}
			wait(e, 570, function() -- общий раунд, потом турнир: записались оба
				for i, c in { a, b } do
					local y = k.yard(c)
					for _, what in { "party", "tour" } do
						local v = y[what]
						local key = `{what}{i}`
						if v and v.state == "sign" and not signed[key] and not c.me.busy then
							signed[key] = true
							k.send(c, "join", what)
						end
					end
					local v = y.party
					if v and v.state == "write" and not signed[`w{i}`] and c.me.busy == "party" then
						signed[`w{i}`] = true
						for _, x in Themes.list do
							if x.key == v.key then
								k.send(c, "word", x.prompts[i][1])
							end
						end
					end
					late = late or v ~= nil and v.state == "fight" and e:serverTime() > v.till + 3
				end
				for _, s in a.stages do
					kinds[s.kind] = true
				end
				local n = 0
				for _, c in { a, b } do
					n += if k.told(c, "reward", "tour") then 1 else 0
				end
				return n == 2 or kinds.tour and k.yard(a).tour == nil and not a.me.busy and not b.me.busy
			end, "конец турнира")
			t.eq({ kinds.party, kinds.tour, late }, { true, true, false })
			for _, key in (seen(a)) do
				t.eq(key, p.key)
			end
			k.clean(e)
		end
	end)

	t.test("первые пять боёв: бот и запись не умнее ступени игрока, лицо бота — не дальше неё, раунды обычные", function()
		local e = k.arena({ fps = 10 })
		for fights = 0, 6 do
			k.skilled(e, fights + 1, { fights = fights, rung = math.min(fights, 4), wins = fights, gen = 2 })
			k.fighter(e, { id = fights + 1, name = `P{fights}`, locale = "ru-ru" })
			local most = Climb.at(0, math.min(fights, 4)).skill
			local me = k.player(e, fights + 1)
			k.on(e, function(need: any)
				local Queue, Match, Bout, Rivals, Seat = need("Queue"), need("Match"), need("Bout"), need("Rivals"), need("Seat")
				local ghost = { nick = "Zed", ai = "claw", user = 77, ghost = true, prompts = { "злой медведь" }, skill = 0.35 }
				local function look(d: any, what: string)
					local s = d.sides[2]
					if fights < Pace.FROM then
						t.truthy(s.skill <= most + 1e-9, `{what}, боёв {fights}: ум {s.skill}, ступень {most}`)
						t.truthy((s.power or 1) <= 1)
					else
						t.truthy(s.skill > most, `{what}, боёв {fights}: ум {s.skill}`)
					end
				end
				local function stop(d: any)
					Bout.live[d.id] = nil
					Bout.inside[me] = nil
					for _, s in d.sides do
						s.gone = true
					end
					Seat.busy(me, nil)
				end
				for _ = 1, 25 do
					local d = Queue.duel(me, nil, nil, "duel")
					look(d, "бот")
					for n, r in Story.rungs do
						if r.nick == d.sides[2].nick and fights < Pace.FROM then
							t.truthy(n <= math.min(fights, 4) + 1, `боёв {fights}: соперник со ступени {n}`)
							break
						end
					end
					stop(d)
				end
				local d = Queue.duel(me, nil, table.clone(ghost), "friend")
				look(d, "запись друга")
				stop(d)
				local rest = Rivals.fill(Themes.list[1], 1, "ru")
				d = Match.begin({ kind = "party", best = 1, sides = { Queue.me(me), rest[1] }, again = function() end })
				look(d, "общий раунд")
				stop(d)
			end)
		end
		k.clean(e)
	end)
end
