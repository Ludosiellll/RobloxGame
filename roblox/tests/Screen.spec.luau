--!strict
-- Кнопка, стрелка и скорость: то, что клиент считает по снимку. И то, что он рисует: реплики моржа, бирки, итог.
local fs = require("@lune/fs") :: any
local luau = require("@lune/luau") :: any
local Config = require("../src/shared/core/Config")
local Guide = require("../src/shared/core/Guide")
local Hold = require("../src/shared/core/Hold")
local Layout = require("../src/shared/core/Layout")
local Move = require("../src/shared/core/Move")
local Offer = require("../src/shared/core/Offer")
local Text = require("../src/shared/core/Text")
local RunKit = require("./RunKit")
local Engine = require("./engine/Engine") :: any
local Data, Instances = Engine.Data, Engine.Instances
local StageKit = require("./StageKit") :: any

local ROOT = (debug.info(1, "s") :: string):gsub('^%[string "', ""):gsub('"%]$', ""):gsub("tests/Screen%.spec%.?l?u?a?u?$", "")
if ROOT == "" then
	ROOT = "./"
end

-- Модуль клиента, которому не нужен Roblox.
local loaded: { [string]: any } = {}
local function pure(path: string): any
	if loaded[path] == nil then
		local scope: any = setmetatable({
			require = function(name: string): any
				local shared = name:match("^@game/ReplicatedStorage/Shared/(.+)$")
				return pure(if shared then `src/shared/{shared}` else `{path:match("^(.*)/")}/{name:gsub("^%./", "")}`)
			end,
		}, { __index = getfenv(1) } :: any)
		loaded[path] = luau.load(fs.readFile(`{ROOT}{path}.luau`), { debugName = path, environment = scope })()
	end
	return loaded[path]
end

-- Слова, которые сейчас видны на экране.
local function texts(client: any): { string }
	local out = {}
	for _, label in client:find(function(d: any)
		return d.desc.isa.TextLabel == true
	end) do
		if label.proxy.Text ~= "" then
			table.insert(out, (label.proxy.Text:gsub("\n", " ")))
		end
	end
	return out
end

local function shows(client: any, key: string): boolean
	return table.find(texts(client), Text.get("en", key)) ~= nil
end

-- Морж стоит и ни на кого не смотрит.
local function park(s: any, x: number, z: number, yaw: number?)
	local h = s.run.w.host
	h.x, h.z, h.yaw = x, z, yaw or 0
	h.act, h.chore, h.start, h.finish = "chore", "clock", s.e:serverTime(), s.e:serverTime() + 1e6
	h.path, h.target, h.quietUntil = {}, nil, 0
	s.e:run(0.4)
end

local function near(k: any): any
	local pose = k.run:pose()
	local players = {}
	for id, p in k.at do
		players[tostring(id)] = { x = p.x, y = p.y, z = p.z }
	end
	return { host = { x = pose.x, z = pose.z }, players = players }
end

local function best(k: any, id: number): any
	local p = k.at[id]
	local o = Offer.best(k.run:snapshot(), id, p.x, p.y, p.z, k.now, near(k))
	if o then
		assert(Text.get("en", o.key) ~= o.key, `no text for {o.key}`)
	end
	return o
end

local function action(k: any, id: number): string
	local o = best(k, id)
	return if o then o.action else "none"
end

-- То, что предложила кнопка, сервер обязан принять.
local function accept(k: any, id: number, want: string)
	local o = best(k, id)
	assert(o and o.action == want, `expected {want}, got {if o then o.action else "none"}`)
	assert(k:press(id, o.action, o.arg), `the server refused {want}`)
	k:tick()
end

local function guide(k: any, id: number): string
	local p = k.at[id]
	local g = Guide.step(k.run:snapshot(), id, k.now, p.x, p.y, p.z, near(k))
	if g then
		assert(Text.get("en", g.key) ~= g.key, `no text for {g.key}`)
	end
	return if g then g.key else "none"
end

return function(t: any)
	t.test("quiet: take, put, tea, give, dive, heart, bell in turn", function()
		local k = RunKit.new({ newcomer = true })
		t.eq(action(k, 1), "none")
		k:phase("quiet")
		k:tick()
		t.eq(guide(k, 1), "guide.spoon")
		k:put(1, -26, 0, -20)
		accept(k, 1, "take")
		k.w.players[1].teachAt = nil
		t.eq(guide(k, 1), "guide.put")
		k:put(1, 8, 0, 17)
		accept(k, 1, "put")
		t.eq(guide(k, 1), "guide.grab")
		k:till("tea", Config.tea.first + 5, function()
			return k.w.tea.state == "ready"
		end)
		t.eq(guide(k, 1), "guide.tea")
		k:put(1, 5, 0, 2)
		accept(k, 1, "tea")
		t.eq(guide(k, 1), "guide.give")
		k:till("offer to give", 20, function()
			local h = k.w.host
			k.at[1].x, k.at[1].z = h.x + 5, h.z
			return action(k, 1) == "give" and k:press(1, "give")
		end)
		k:put(1, 12, 0, -10)
		k:till("yawn", 30, function()
			return action(k, 1) == "dive"
		end)
		t.eq(guide(k, 1), "guide.dive")
		accept(k, 1, "dive")
		t.eq(guide(k, 1), "guide.heart")
		t.eq(action(k, 1), "none")
		k:put(1, Hold.bell.x, 0, Hold.bell.z)
		t.eq(action(k, 1), "none", "no bell without the Heart")
		k:put(1, Layout.hold.origin.x, 0, 70)
		accept(k, 1, "swing")
		k:put(1, Hold.chest.x, 0, Hold.chest.z)
		accept(k, 1, "heart")
		t.eq(guide(k, 1), "guide.bell")
		k:put(1, Hold.pearls[2].x, 0, Hold.pearls[2].z)
		accept(k, 1, "pearl")
		k:put(1, Hold.bell.x, 0, Hold.bell.z)
		accept(k, 1, "bell")
		t.eq(action(k, 1), "none", "once is enough")
	end)
	t.test("polite comes first and vanishes when he no longer believes", function()
		local k = RunKit.new({})
		k:phase("quiet")
		k:take(1, "spoon")
		k:pin(-14, 5, -math.pi / 2)
		k:put(1, 5, 0, 10)
		k:step(0.6)
		local o = best(k, 1)
		t.eq({ o.action, o.urgent }, { "polite", true } :: any)
		k.w.players[1].alarm.trust = false
		t.eq(action(k, 1), "none")
		k.w.players[1].alarm.trust = true
		accept(k, 1, "polite")
		t.eq(action(k, 1), "none", "he smiles with his hands behind his back")
	end)
	t.test("help with a large thing, cut the rope, pepper", function()
		local k = RunKit.new({ n = 2 })
		k:phase("quiet")
		k.w.items.safe.state = "shelf"
		k:take(1, "safe")
		k:put(2, 44, 0, -8)
		accept(k, 2, "help")
		t.eq(action(k, 2), "none")
		k:put(1, 8, 0, 17)
		k:put(2, 10, 0, 17)
		accept(k, 2, "put")
		t.eq(k.w.items.safe.state, "tub")

		k = RunKit.new({ n = 2 })
		k:loud()
		k:calm()
		k.w.players[1].rope = { finish = k.now + 2, need = 8, have = 0 }
		k.w.host.act, k.w.host.target = "reel", 1
		k:put(1, -14, 0, -4)
		k:put(2, -12, 0, -4)
		t.eq(action(k, 1), "struggle")
		accept(k, 2, "cut")
	end)
	t.test("a favour: fetch what he asks for, hand it over", function()
		local Favour = require("../src/shared/core/Favour")
		local k = RunKit.new({})
		k:phase("quiet")
		k:take(1, "watch")
		k:put(1, 8, 0, 17)
		accept(k, 1, "put")
		k:pin(50, -16, 0)
		t.truthy(Favour.ask(k.w, "soup"), "he did not ask")
		local salt = Layout.favours[1]
		k:put(1, salt.x, 0, salt.z)
		accept(k, 1, "fetch")
		t.eq(guide(k, 1), "guide.serve")
		k.w.host.act, k.w.host.chore, k.w.host.finish = "chore", "soup", k.now + 9
		k:put(1, k.w.host.x + 5, 0, k.w.host.z)
		accept(k, 1, "serve")
		t.eq(k.w.host.act, "thanks")
	end)
	t.test("the gong is the last choice", function()
		local k = RunKit.new({})
		k:phase("quiet")
		k:put(1, -22, 0, 6)
		accept(k, 1, "gong")
		t.eq(k.w.phase, "loud")
	end)
	t.test("loud: wheel, tub, row, one arrow at a time", function()
		local k = RunKit.new({})
		k:loud()
		k:calm()
		t.eq(guide(k, 1), "guide.stairs")
		k:put(1, 0, 17, -20)
		t.eq(guide(k, 1), "guide.wheel")
		accept(k, 1, "wheel")
		t.eq(guide(k, 1), "none")
		t.eq(action(k, 1), "none")
		k:till("gate", 40, function()
			return k.w.wheel.openAt
		end)
		t.eq(guide(k, 1), "guide.tub")
		k:put(1, 9, 2, 17)
		accept(k, 1, "sit")
		k:step(0.3)
		t.eq(guide(k, 1), "guide.row")
		accept(k, 1, "row")
	end)
	t.test("with the gate shut loot comes before the seat", function()
		local k = RunKit.new({})
		k:loud()
		k:calm()
		k:take(1, "watch")
		k:put(1, 9, 0, 17)
		accept(k, 1, "put")
	end)
	t.test("walking speeds: loot, pairs, one person alone", function()
		local k = RunKit.new({ n = 2 })
		k:phase("quiet")
		local function speed(id: number, depth: number?): number
			return Move.speed(k.run:snapshot(), id, depth or 0, k.now)
		end
		t.eq(speed(1), Config.carry.empty)
		k:take(1, "spoon")
		t.eq(speed(1), Config.carry.small)
		k:press(1, "drop")
		k.w.items.helmet.state = "shelf"
		k:take(1, "helmet")
		t.eq(speed(1), Config.carry.medium)
		t.eq(speed(1, 9), 9)
		k:press(1, "drop")
		k.w.items.safe.state = "shelf"
		k:take(1, "safe")
		t.eq(speed(1), 4)
		t.eq(speed(1, 9), 4)
		k:put(2, 44, 0, -8)
		k:press(2, "help", "safe")
		t.eq({ speed(1), speed(2) }, { Config.carry.largeTogether, Config.carry.largeTogether })
		t.eq(speed(1, 9), 9)
		local one = RunKit.new({})
		one:phase("quiet")
		one.w.items.safe.state = "shelf"
		one:take(1, "safe")
		t.eq(Move.speed(one.run:snapshot(), 1, 0, one.now), 9)
	end)
	t.test("speed falls smoothly from the ankles to swimming", function()
		local k = RunKit.new({})
		k:phase("quiet")
		local s = k.run:snapshot()
		t.eq(Move.speed(s, 1, 1), Config.carry.empty)
		t.near(Move.speed(s, 1, 2.25), 13.5)
		t.eq(Move.speed(s, 1, 3.5), Config.carry.swimEmpty)
		t.eq(Move.speed(s, 99, 0), Config.carry.empty)
	end)
	t.test("smiling, lying, roped and caught people stand still", function()
		local k = RunKit.new({})
		k:phase("quiet")
		local p = k.w.players[1]
		local function speed(): number
			return Move.speed(k.run:snapshot(), 1, 0, k.now)
		end
		p.smile = k.now + 1
		t.eq(speed(), 0)
		p.smile = nil
		p.down = k.now + 1
		t.eq(speed(), 0)
		p.down = nil
		p.rope = { finish = k.now + 1, need = 8, have = 0 }
		t.eq(speed(), 0)
		p.rope = nil
		k.w.host.act, k.w.host.target = "take", 1
		t.eq(speed(), 0)
	end)
	local Voice = pure("src/client/hud/Voice")
	local KEYS = { "say.alarm.1", "say.alarm.2", "say.alarm.3", "say.shelf", "say.caught", "say.polite.1", "say.inhale", "say.rage", "say.rage.heart", "say.sew", "say.miss2" }
	local function voice(): any
		local n = 0
		return Voice.new(KEYS, function(): number
			n = (n * 7 + 3) % 11
			return n / 11
		end)
	end
	t.test("he says one thing at a time and the important one wins", function()
		local v = voice()
		t.eq(v:line(0), nil)
		t.truthy(v:say(0, "shelf"))
		t.truthy(v:say(0.3, "caught"), "caught breaks into the chatter")
		t.eq(v:line(0.4).key, "say.caught")
		t.eq(v:say(0.5, "shelf"), false)
		t.eq(v:say(1, "alarm"), false)
		t.eq(v:line(0.3 + Voice.time - 0.01).key, "say.caught")
		t.eq(v:line(0.3 + Voice.time), nil)
	end)
	t.test("a quick polite smile is answered at once", function()
		local v = voice()
		t.truthy(v:say(0, "alarm"))
		t.truthy(v:say(0.4, "polite"), "the one who smiled at once hears nothing")
		t.truthy(v:line(0.5).key:find("^say%.polite"))
	end)
	t.test("the same words are not heard twice in 20 seconds, other words are", function()
		local v = voice()
		t.truthy(v:say(0, "shelf"))
		t.eq(v:say(15, "shelf"), false)
		t.truthy(v:say(20, "shelf"))
		local heard: { [string]: number } = {}
		local before = ""
		local count = 0
		for now = 100, 400, 6 do
			if v:say(now, "alarm") then
				local key = v:line(now).key
				t.truthy(key ~= before, "the same line in a row")
				t.truthy(heard[key] == nil or now - heard[key] >= 20, `{key} again after {now - (heard[key] or 0)} s`)
				heard[key], before = now, key
				count += 1
			end
		end
		t.truthy(count > 30, `only {count} lines in 300 s`)
		t.truthy(heard["say.alarm.1"] and heard["say.alarm.2"] and heard["say.alarm.3"], "a variant is never used")
	end)
	t.test("the reason comes first, then what he means to do", function()
		local v = voice()
		t.truthy(v:say(0, "rage.heart"))
		v:after("sew")
		t.eq(v:line(1).key, "say.rage.heart")
		t.eq(v:line(3).key, "say.sew")
		t.eq(v:line(3 + Voice.time), nil)
		-- нет строки для этой причины — общая
		t.truthy(v:say(10, "rage.time"))
		t.eq(v:line(10).key, "say.rage")
	end)
	t.test("a sneeze grows word by word; a reason without words is silence", function()
		local v = voice()
		t.truthy(v:say(0, "inhale", 4))
		local line = v:line(0)
		local a, big = Voice.shown(line, "А... а... а...", 0.1)
		t.eq({ a, big } :: any, { "А...", 1 } :: any)
		t.eq((Voice.shown(line, "А... а... а...", 2)), "А... а...")
		local c, bigger = Voice.shown(line, "А... а... а...", 3.9)
		t.eq(c, "А... а... а...")
		t.truthy(bigger > 1.3, "the last one is the loudest")
		t.eq(v:say(5, "nothing"), false)
		t.truthy(v:say(5, "miss"), "say.miss2 is a variant of miss")
	end)
	t.test("the width guess is close to the real font", function()
		local Letters = pure("src/client/hud/Letters")
		-- ширины из файла M PLUS Rounded 1c ExtraBold при TextSize 100
		for text, real in { ["Крутить колесо"] = 564, ["Спасибо, что предупредили"] = 1016, ["Do write to me"] = 534 } :: { [string]: number } do
			local guess = Letters.width(text, 100)
			t.truthy(guess > real * 0.94 and guess < real * 1.12, `{text}: {guess} against {real}`)
		end
	end)

	t.test("a long line breaks in two even halves, a short one does not", function()
		local Letters = pure("src/client/hud/Letters")
		t.eq(Letters.split("Это моё, дружок", 30, 400), { "Это моё, дружок" })
		local two = Letters.split("Прелестная вещица, не правда ли?", 34, 300)
		t.eq(two, { "Прелестная вещица,", "не правда ли?" })
		for _, lang in { "ru", "en" } do
			for _, key in Text.keys() do
				if key:sub(1, 4) == "say." then
					local lines = Letters.split(Text.get(lang, key), 34, 300)
					t.truthy(#lines <= 2, key)
					for _, one in lines do
						t.truthy(Letters.width(one, 34) < 330, `{lang} {key}: «{one}» {Letters.width(one, 34)} px wide`)
					end
				end
			end
		end
	end)
	t.test("every line of his has a reason to be said and every reason has words", function()
		local names: { [string]: boolean } = {}
		for _, key in Text.keys() do
			local name = Voice.nameOf(key)
			if name then
				names[name] = true
				t.truthy(Voice.rules[name] or Voice.rules[(name:gsub("%..*$", ""))], `nothing makes him say {key}`)
			end
		end
		for name in Voice.rules do
			local has = names[name]
			for known in names do
				has = has or known:sub(1, #name + 1) == name .. "."
			end
			t.truthy(has, `no words for {name}`)
		end
	end)
	t.test("he is heard near, seen far, silent behind walls unless it matters", function()
		-- must, расстояние, виден на экране, закрыт стеной
		t.eq(Voice.heard(false, 20, false, true), true)
		t.eq(Voice.heard(false, 80, true, false), true)
		t.eq(Voice.heard(false, 80, true, true), false)
		t.eq(Voice.heard(false, 80, false, false), false)
		t.eq(Voice.heard(true, 200, false, true), true)
	end)

	local Refuse = pure("src/client/hud/Refuse")
	local function refused(k: any, id: number): any
		local p = k.at[id]
		if action(k, id) ~= "none" then
			return "offered"
		end
		local r = Refuse.why(k.run:snapshot(), id, p.x, p.y, p.z, k.now, near(k))
		if r then
			assert(Text.get("en", r.key) ~= r.key, `no text for {r.key}`)
		end
		return if r then `{r.key} {r.action}` else "none"
	end
	t.test("a silent button says why: hands are full, he is busy, no room inside", function()
		local k = RunKit.new({ n = 3 })
		k:phase("quiet")
		k:pin(-14, 5, -math.pi / 2)
		k:put(1, -26, 0, -20)
		t.eq(refused(k, 1), "offered")
		k:take(1, "watch")
		k:put(1, -26, 0, -20)
		t.eq(refused(k, 1), "hint.handsFull take")
		k:put(1, -60, 0, -30)
		t.eq(refused(k, 1), "none")
		-- тяжёлая вещь в своих руках — не повод жаловаться на неё же
		k.w.items.safe.state = "shelf"
		k:take(2, "safe")
		k:put(2, -60, 0, -30)
		t.eq(refused(k, 2), "none")
		k.w.players[3].holds = "favour"
		k.w.host.act, k.w.host.finish = "stare", k.now + 60
		k:put(3, k.w.host.x + 5, 0, k.w.host.z)
		t.eq(refused(k, 3), "hint.busy serve")
		k.w.players[3].holds = "tea"
		t.eq(refused(k, 3), "hint.busy give")
	end)

	t.test("on screen: he greets by the door and the hint steps aside", function()
		local s = StageKit.stage({ players = 1 })
		local me = s.clients[1]
		s.till("the greeting", 6, function()
			return shows(me, "say.door.1") or shows(me, "say.door.2")
		end)
		s.till("quiet", 20, function()
			return s.run.w.phase == "quiet"
		end)
		s.till("the first hint", 6, function()
			return shows(me, "guide.spoon")
		end)
		s.run.w.players[me.player.props.UserId].holds = nil
		park(s, 0, 0)
		s.run.w.events[#s.run.w.events + 1] = { k = "polite", id = me.player.props.UserId }
		s.till("his answer", 2, function()
			return shows(me, "say.polite.1") or shows(me, "say.polite.2") or shows(me, "say.polite.3")
		end)
		t.eq(shows(me, "guide.spoon"), false, "the hint is still there while he speaks")
		s.till("the hint again", 4, function()
			return shows(me, "guide.spoon")
		end)
		s.clean()
	end)
	t.test("on screen: one tap turns the wheel, a second one changes nothing", function()
		local s = StageKit.stage({ players = 1, touch = true })
		local me = s.clients[1]
		local w = s.run.w
		s.till("quiet", 20, function()
			return w.phase == "quiet"
		end)
		park(s, 40, 0)
		s.put(1, -22, 0, 6)
		t.truthy(s.press(1, "gong"))
		s.e:run(3)
		park(s, 40, 0)
		s.put(1, 0, 17, -20)
		local function hit(): any
			for d, m in me.world.modules do
				if d.name == "Button" then
					return (m.value.hits())
				end
			end
			return nil
		end
		me:click(hit()._)
		s.e:run(1)
		local p = w.players[me.player.props.UserId]
		t.truthy(p.turning, "one tap did not start the wheel")
		s.e:run(2)
		t.truthy(p.turning, "the wheel stopped without a finger on it")
		t.truthy(hit(), "no button while he turns")
		me:click(hit()._)
		s.e:run(1)
		t.truthy(p.turning, "a second tap stopped the wheel")
		s.clean()
	end)
	t.test("on screen: a refused press says why", function()
		local s = StageKit.stage({ players = 1 })
		local me = s.clients[1]
		local w = s.run.w
		s.till("quiet", 20, function()
			return w.phase == "quiet"
		end)
		park(s, 40, 0)
		local spoon, watch = w.items.spoon, w.items.watch
		s.put(1, spoon.x, 0, spoon.z)
		t.truthy(s.press(1, "take", "spoon"))
		s.put(1, watch.x, 0, watch.z + 3)
		t.eq(shows(me, "hint.handsFull"), false)
		me:tap(Data.Enum.KeyCode.E)
		s.e:run(0.3)
		t.truthy(shows(me, "hint.handsFull"), table.concat(texts(me), " | "))
		s.e:run(4)
		t.eq(shows(me, "hint.handsFull"), false)
		s.clean()
	end)

	-- Итог без сервера: снимок придуман, время идёт по кадрам.
	local CARD = [[
		local Players = game:GetService("Players")
		local Stage = require("./hud/Stage")
		local Results = require("./hud/Results")
		local Store = require("./Store")
		local Text = require("@game/ReplicatedStorage/Shared/core/Text")
		local now = 100
		local store = Store.new({ id = "1", now = function() return now end, root = function() return nil end })
		local pressed = {}
		local ctx: any = {
			store = store,
			player = Players.LocalPlayer,
			net = { get = function() return { OnClientEvent = { Connect = function(_, fn) _G.profile = fn end } } end },
			press = function(action, arg) table.insert(pressed, `{action} {arg}`) end,
		}
		Results.start(ctx)
		_G.profile({ coins = 50, level = 2, shelf = { spoon = 3 } })
		local stage = Stage.get(ctx.player)
		local function snap(id: number, phase: string, result: any, run: any?): any
			local s = {
				run = { id = id, phase = phase, start = now, level = 1, next = 1, cap = 2, count = 2, active = 2, buttons = 3, buttonsMax = 3, bonus = false, stage = 0 },
				host = { act = "idle", start = now, gaze = false, range = 36, belly = false, free = false, thirsty = false },
				players = { ["1"] = { state = "house", seen = 0, newcomer = false } }, items = {}, pearls = { true, false },
				water = { scale = 1 }, tub = { state = "parked", s = 0, v = 0, seats = {}, sum = 0 }, wheel = { progress = 0, turning = {} },
				tea = { state = "brewing", divers = 0 }, pepper = { state = "table" }, result = result,
			}
			for k, v in run or {} do s.run[k] = v end
			return s
		end
		local function frames(seconds: number)
			for _ = 1, math.round(seconds * 60) do
				now += 1 / 60
				Stage.refresh(ctx.player)
				Results.step(ctx, stage)
			end
		end
		local function parts(): { [Instance]: boolean }
			local set = {}
			for _, d in stage.result:GetDescendants() do set[d] = true end
			return set
		end
		local function fresh(old: { [Instance]: boolean }): number
			local n = 0
			for d in parts() do n += if old[d] then 0 else 1 end
			return n
		end
		local function shows(text: string): TextLabel?
			for _, d in stage.result:GetDescendants() do
				if d:IsA("TextLabel") and d.Text == text then
					local at: any = d
					while at and at:IsA("GuiObject") and at.Visible do at = at.Parent end
					if at == stage.result then return d end
				end
			end
			return nil
		end
		local function win(items: { string }, more: any?): any
			local r = { win = true, sum = 100, items = items, stars = { true, false, false }, coins = { ["1"] = 40 }, again = {}, finish = now + 30 }
			for k, v in more or {} do (r :: any)[k] = v end
			return r
		end
	]]
	t.test("the result card is drawn little by little and only once", function()
		StageKit.alone(CARD .. [[
			store:apply(snap(1, "quiet", nil))
			local most, before = 0, 0
			for _ = 1, 240 do
				frames(1 / 60)
				local n = #stage.result:GetDescendants()
				most, before = math.max(most, n - before), n
			end
			assert(before > 500, `nothing was drawn in advance: {before}`)
			assert(most < 260, `{most} parts in one frame of {before}`)
			assert(stage.result.Enabled == false or not shows(Text.get("en", "result.win")), "the card is seen too early")
			local ready = parts()
			store:apply(snap(1, "result", win({ "spoon", "watch", "duck" })))
			frames(4)
			assert(shows(Text.get("en", "result.win")), "no card")
			assert(shows("+40"), "no coins")
			local first = fresh(ready)
			assert(first < 60, `{first} new parts at the first result`)
			local seen = parts()
			store:apply(snap(2, "quiet", nil))
			frames(1)
			assert(not shows(Text.get("en", "result.win")), "the old card stays")
			store:apply(snap(2, "result", win({ "helmet", "globe", "boot", "spoon", "watch", "sextant", "jam", "heart", "mug" }, { win = false })))
			frames(4)
			assert(shows(Text.get("en", "result.lose")), "no second card")
			assert(fresh(seen) < 60, `{fresh(seen)} new parts at the second result`)
			local count = 0
			for d in seen do count += if d.Parent then 0 else 1 end
			assert(count == 0, `{count} parts were thrown away`)
		]])
	end)
	t.test("the level rings follow the crew, a shut one explains itself", function()
		StageKit.alone(CARD .. [[
			store:apply(snap(1, "result", win({ "spoon" })))
			frames(2)
			local function ring(i: number): any
				return stage.result:FindFirstChild(`Level{i}`, true)
			end
			local function chosen(): number
				local n = 0
				for i = 1, 5 do
					local c = ring(i):FindFirstChild("Chosen", true)
					if c and c.Visible then n = n * 10 + i end
				end
				return n
			end
			assert(chosen() == 1, `chosen {chosen()}`)
			-- выбрал кто-то другой
			local s = snap(1, "result", win({ "spoon" }), { next = 2, start = now - 2 })
			store:apply({ run = s.run })
			frames(0.1)
			assert(chosen() == 2, `the ring did not follow: {chosen()}`)
			local press = Results.level
			press(ctx, stage, 1)
			assert(pressed[1] == "level 1", `sent {pressed[1]}`)
			press(ctx, stage, 3)
			frames(0.1)
			assert(#pressed == 1, "a shut ring was sent to the server")
			assert(shows(Text.get("en", "level.locked")), "a shut ring says nothing")
			frames(4)
			assert(not shows(Text.get("en", "level.locked")), "the note stays for ever")
			-- мне открыт, но не всем
			s.run.cap = 1
			store:apply({ run = s.run })
			frames(0.1)
			press(ctx, stage, 2)
			frames(0.1)
			assert(shows(Text.get("en", "level.team")), "no word about the crew")
			store:apply(snap(2, "result", win({ "spoon" }, { opened = 2 }), { next = 2 }))
			frames(4)
			assert(shows(Text.get("en", "result.nextLevel")), "nobody is told about the new level")
			assert(chosen() == 2, "the new level is not chosen")
		]])
	end)

	-- ---------- вещи в доме и в руках
	local function value(client: any, name: string): any
		for d, m in client.world.modules do
			if d.name == name then
				return m.value
			end
		end
		error(`no module {name}`, 2)
	end
	local function off(cf: any, x: number, y: number, z: number): number
		local p = cf.Position
		return math.sqrt((p.X - x) ^ 2 + (p.Y - y) ^ 2 + (p.Z - z) ^ 2)
	end
	-- Вещь у человека перед грудью: не дальше двух с половиной и не над головой.
	local function carried(s: any, i: number, cf: any): boolean
		if not cf then
			return false
		end
		local p = s.clients[i]:character().proxy.CFrame.Position
		local d = cf.Position - p
		return math.sqrt(d.X ^ 2 + d.Z ^ 2) < 2.6 and d.Y > -2.5 and d.Y < 1.5
	end

	t.test("on screen: his words fit the screen wherever he stands", function()
		local s = StageKit.stage({ players = 1, touch = true })
		local w, me = s.run.w, s.clients[1]
		s.till("quiet", 20, function()
			return w.phase == "quiet"
		end)
		s.put(1, 0, 0, 12)
		local crew = value({ world = s.e.server }, "Crew")
		local view = me.world.services.Workspace.props.CurrentCamera.proxy.ViewportSize
		local aside = 0
		for i, from in { { -16, 12 }, { 16, 12 }, { 0, 21 }, { 0, -10 } } do
			park(s, from[1], from[2])
			crew.emit(w, "favour", { favour = Layout.favours[i].id, chore = "soup", finish = w.now + 30 })
			s.e:run(0.5)
			local tag = me:find(function(d: any)
				return d.name == "Words"
			end)[1]
			t.truthy(tag, `silent when he stands at {from[1]}; {from[2]}`)
			local at, size = tag.proxy.AbsolutePosition, tag.proxy.AbsoluteSize
			t.truthy(at.X >= 0 and at.Y >= 0 and at.X + size.X <= view.X and at.Y + size.Y <= view.Y, `the tag is cut off: {at.X}; {at.Y}`)
			aside += if at.X < 90 or at.X + size.X > view.X - 90 then 1 else 0
			s.e:run(3)
		end
		t.truthy(aside >= 1, "he never spoke from behind the edge")
		s.clean()
	end)
	t.test("on screen: right beside him his head is above the screen, and the words hang beside it", function()
		local s = StageKit.stage({ players = 1, touch = true })
		local w, me = s.run.w, s.clients[1]
		s.till("quiet", 20, function()
			return w.phase == "quiet"
		end)
		local camera = me.world.services.Workspace.props.CurrentCamera.proxy
		s.put(1, 0, 0, 8)
		s.e:run(0.5)
		local dir = camera.CFrame.LookVector
		local n = math.sqrt(dir.X ^ 2 + dir.Z ^ 2)
		park(s, dir.X / n * 2, 8 + dir.Z / n * 2)
		s.e:run(0.3)
		local at = camera:WorldToViewportPoint(value(me, "HostView").top())
		t.truthy(at.Z > 0 and at.Y < 0, `his head is on the screen: {at.Y}`)
		value({ world = s.e.server }, "Crew").emit(w, "favour", { favour = Layout.favours[1].id, chore = "soup", finish = w.now + 30 })
		s.e:run(0.5)
		local tag = me:find(function(d: any)
			return d.name == "Words"
		end)[1]
		t.truthy(tag, "silent")
		-- над головой места нет: бирка сбоку, лицо остаётся видно
		local x, wide = tag.proxy.AbsolutePosition.X, tag.proxy.AbsoluteSize.X
		at = camera:WorldToViewportPoint(value(me, "HostView").top())
		local gap = if x > at.X then x - at.X else at.X - x - wide
		t.truthy(gap > 30, `the words cover his face: {gap}`)
		t.truthy(gap < 110, `the words went to the edge: {gap}`)
		s.clean()
	end)
	t.test("on screen: a friend in the belly is marked on the walrus, not somewhere behind the walls", function()
		local s = StageKit.stage({ players = 2, touch = true })
		local w, me = s.run.w, s.clients[1]
		s.till("quiet", 20, function()
			return w.phase == "quiet"
		end)
		s.put(1, 0, 0, 10)
		park(s, 0, -8)
		local camera = me.world.services.Workspace.props.CurrentCamera.proxy
		local p = w.players[s.clients[2].player.props.UserId]
		p.state, p.holds, p.holdFinish, p.voluntary = "hold", "heart", w.now + 60, true
		s.clients[2]:character().proxy.CFrame = Data.CFrame.new(400, 5, 90)
		s.e:run(0.5)
		local head = me:find(function(d: any)
			return d.name == "Head"
		end)
		t.eq(#head, 1, "one mark for the friend")
		local at = camera:WorldToViewportPoint(value(me, "HostView").mouth().Position)
		local x = head[1].proxy.AbsolutePosition.X + head[1].proxy.AbsoluteSize.X / 2
		t.near(x, at.X, 40, "the mark is not on him")
		s.clean()
	end)
	t.test("in the house: the tub does not swallow the camera of the one who stands before it", function()
		local s = StageKit.stage({ players = 1 })
		local w, me = s.run.w, s.clients[1]
		s.till("quiet", 20, function()
			return w.phase == "quiet"
		end)
		park(s, 40, 0)
		local function hull(): number
			for _, d in me.world.services.Workspace.proxy:GetDescendants() do
				if d:IsA("BasePart") and d.Parent.Name == "Hull" and d.Parent.Parent.Name == "TubView" then
					return d.LocalTransparencyModifier
				end
			end
			error("no tub")
		end
		s.put(1, 0, 0, -14)
		s.e:run(1)
		t.eq(hull(), 0, "far from the tub it is solid")
		s.put(1, 0, 0, 9)
		-- смотрит на дом почти без наклона: камера опускается в ванну
		local world = me.world
		local before = world.look
		local tilt = 0
		world.look = function(self: any): (number, number)
			local yaw, pitch = before(self)
			local step = if tilt < 0.39 then 0.05 else 0
			tilt += step
			return yaw, pitch + step
		end
		s.e:run(1)
		local camera = me.world.services.Workspace.props.CurrentCamera.proxy.CFrame.Position
		t.truthy(camera.Z > 14, `the camera is not behind him: {camera.Z}`)
		t.truthy(hull() > 0.5, `the tub hides the house: {hull()}`)
		s.clean()
	end)
	t.test("on screen: the votes for the gong stay out of the middle, the price hangs beside the mouth", function()
		local s = StageKit.stage({ players = 3, touch = true })
		local w, me = s.run.w, s.clients[1]
		s.till("quiet", 20, function()
			return w.phase == "quiet"
		end)
		s.put(2, -22, 0, 6)
		t.truthy(s.press(2, "gong"), "no gong")
		s.e:run(0.3)
		local function box(name: string): any
			local d = me:find(function(d: any)
				return d.name == name
			end)[1]
			t.truthy(d, `no {name}`)
			return { x = d.proxy.AbsolutePosition.X, y = d.proxy.AbsolutePosition.Y, w = d.proxy.AbsoluteSize.X, h = d.proxy.AbsoluteSize.Y }
		end
		local view = me.world.services.Workspace.props.CurrentCamera.proxy.ViewportSize
		local gong = box("Gong")
		t.truthy(gong.x + gong.w < view.X * 0.4, `the gong ends at {gong.x + gong.w}`)
		t.truthy(gong.y + gong.h < view.Y * 0.32, `the gong reaches down to {gong.y + gong.h}`)
		local clock = box("Clock")
		t.truthy(gong.x + gong.w < clock.x, "over the clock")
		s.clean()
	end)
	t.test("in the house: the odds and ends stand where the rules put them", function()
		for count = 1, 4, 3 do
			local s = StageKit.stage({ players = count })
			local w = s.run.w
			s.till("quiet", 20, function()
				return w.phase == "quiet"
			end)
			s.e:run(1)
			local view = value(s.clients[1], "ItemView")
			for _, it in Layout.extras do
				local at = view.at(it.id)
				if it.from <= count then
					t.truthy(at, `{it.id} is not drawn for {count}`)
					t.truthy(off(at, it.x, it.y, it.z) < 0.1, `{it.id} is out of its place`)
				else
					t.eq(at, nil, `{it.id} is drawn for {count}`)
				end
			end
			s.clean()
		end
	end)
	t.test("in the house: what he asks for lies, travels and comes back", function()
		local s = StageKit.stage({ players = 2 })
		local w = s.run.w
		s.till("quiet", 20, function()
			return w.phase == "quiet"
		end)
		park(s, 40, 0)
		s.e:run(1)
		local view = value(s.clients[1], "ItemView")
		local salt = Layout.favours[1]
		for _, f in Layout.favours do
			t.truthy(view.at(f.id) and off(view.at(f.id), f.x, f.y, f.z) < 0.1, `{f.id} does not lie in its place`)
		end
		w.favour = { id = salt.id, chore = salt.chore, state = "wait", x = salt.x, y = salt.y, z = salt.z, start = w.now, finish = w.now + 60 }
		s.put(2, salt.x + 3, 0, salt.z + 4)
		t.truthy(s.press(2, "fetch"), "could not take it")
		s.e:run(1)
		t.truthy(carried(s, 2, view.at("salt")), "the salt is not in the hands")
		s.put(2, 10, 0, 6)
		t.truthy(carried(s, 2, view.at("salt")), "the salt stays behind")
		park(s, 16, 6)
		t.truthy(s.press(2, "serve"), "could not hand it over")
		s.e:run(0.5)
		local at = view.at("salt")
		t.truthy(at and off(at, w.host.x, at.Position.Y, w.host.z) < 9, "he did not get the salt")
		s.e:run(2) -- кланяется с ней в лапе, потом прячет за пазуху
		t.eq(view.at("salt"), nil, "the salt still hangs in the air")
		s.e:run(20)
		t.truthy(view.at("salt") and off(view.at("salt"), salt.x, salt.y, salt.z) < 0.1, "the salt did not come back")
		s.clean()
	end)
	t.test("in the house: the pepper pot and the cup go with the one who took them", function()
		local s = StageKit.stage({ players = 2 })
		local w = s.run.w
		s.till("quiet", 20, function()
			return w.phase == "quiet"
		end)
		park(s, 40, 0)
		s.e:run(1)
		local tea = value(s.clients[1], "Tea")
		local pot, kettle = Layout.spots.pepper, Layout.spots.kettle
		t.truthy(off(tea.at("pepper"), pot.x, pot.y, pot.z) < 0.1, "the pot is not on the table")
		local id = s.clients[2].player.props.UserId
		s.put(2, 12, 0, 12)
		w.pepper, w.players[id].holds, w.players[id].tookAt = { state = "held", by = id }, "pepper", w.now
		-- пока Сердце не внутри, перечница возвращается сама
		w.list[1].state, w.list[1].holds = "hold", "heart"
		w.items.heart.state, w.items.heart.by = "held", w.list[1].id
		s.e:run(1)
		t.truthy(carried(s, 2, tea.at("pepper")), "the pot is not in the hands")
		w.list[1].state, w.list[1].holds = "house", nil
		w.items.heart.state, w.items.heart.by = "chest", nil
		w.pepper, w.players[id].holds = { state = "table" }, nil
		s.e:run(1)
		t.truthy(off(tea.at("pepper"), pot.x, pot.y, pot.z) < 0.1, "the pot did not come back")
		t.eq(tea.at("cup"), nil, "a cup before the tea")
		s.put(2, kettle.x, 0, kettle.z + 7)
		w.tea = { state = "ready", divers = 0 }
		s.e:run(0.5)
		t.truthy(tea.at("cup"), "no cup by the kettle")
		t.truthy(s.press(2, "tea"), "could not take the tea")
		s.e:run(1)
		t.truthy(carried(s, 2, tea.at("cup")), "the cup is not in the hands")
		s.clean()
	end)
	t.test("in the house: every drawing stands on the floor and is as tall as the table says", function()
		StageKit.alone([[
			local Import = require("@game/ReplicatedStorage/Shared/Import")
			local Items = require("./Items")
			local folder = Instance.new("Folder")
			folder.Parent = workspace
			for id, tall in Items.height do
				local group = Items.new(id, folder)
				local lo, hi = Import.bounds(group.model)
				near(lo.Y, 0, 0.35, id .. " bottom")
				near(hi.Y, tall, 0.4, id .. " top")
			end
		]])
	end)
	t.test("in the house: a made model replaces the drawing", function()
		local s = StageKit.stage({
			players = 3,
			models = [[
				local models = game:GetService("ReplicatedStorage").Models
				for _, id in { "duck", "compass", "salt", "pepper", "cup", "kettle" } do
					local part = Instance.new("Part")
					part.Name = id
					part.Size = Vector3.new(2, 4, 2)
					part.Color = Color3.fromRGB(1, 2, 3)
					part.Parent = models
				end
			]],
		})
		local w = s.run.w
		s.till("quiet", 20, function()
			return w.phase == "quiet"
		end)
		w.tea = { state = "ready", divers = 0 }
		s.e:run(1)
		local height = value(s.clients[1], "Items").height
		for id, folder in { duck = "Items", compass = "Items", salt = "Items", pepper = "Table", cup = "Table", kettle = "Table" } do
			local group = Instances.find(s.folder(folder), id, false)
			t.truthy(group, `no {id}`)
			local parts = {}
			local function walk(d: any)
				for _, child in d.children do
					if child.desc.isa.BasePart then
						table.insert(parts, child)
					end
					walk(child)
				end
			end
			walk(group)
			t.eq(#parts, 1, `{id} is still drawn by hand`)
			t.near(parts[1].props.Size.Y, height[id], 0.01, `{id} height`)
		end
		s.clean()
	end)
end
