--!strict
-- Случайная игра: все серверные модули вместе, игроки просят законное и незаконное, покупают, уходят посреди чего угодно и возвращаются.
-- Случай держится на семени: упало — повторится точь-в-точь. Ни одной ошибки, токены целые и не меньше нуля, никто не застрял занятым, за участком не больше одного.
local Hardware = require("../src/shared/data/Hardware") :: any
local Kit = require("./FightKit") :: any
local Places = { "compute", "cool", "power", "decor" }
local Stage = require("./Stage") :: any
local Themes = require("../src/shared/data/Themes") :: any
local process = require("@lune/process") :: any

local IDS = { plus = "EXP-1", double = 11, nightshift = 12, gold = 13, album = 14, skins = 15, finishers = 16, starter = 21, tokens1 = 22, tokens2 = 23, tokens3 = 24, train10 = 25, train60 = 26, night2 = 27, bossback = 28, bossword = 29, rain = 30, gift = 31, bank2 = 32, theme = 33, retry = 36, poster = 37, birthbolt = 34, winufo = 35 }
local PRODUCTS = { "starter", "tokens1", "tokens2", "tokens3", "train10", "train60", "night2", "bossback", "bossword", "rain", "gift", "bank2", "theme", "retry", "poster" }
local WORDS = { "огненный", "злой", "гигантская", "кот", "пицца", "дракон", "робот", "с", "мечом", "ice", "duck", "tank", "badword", "абракадабра", "щит", "лечение", "!!!", "42", "без", "ракета", "котопёс", "слонопотам" }
-- бойцы особого вида: верхом, невидимый, сам игрок
local ODD = { "кот верхом на драконе", "рыцарь на самокате", "a knight riding a horse", "невидимый кот", "invisible dragon", "я", "я с мечом", "я на скейте", "me with a sword", "невидимый я верхом на коте" }
local NAMES = {
	"pick", "word", "swap", "order", "patch", "jail", "fix", "story", "daily", "queue", "challenge", "accept", "decline", "vote", "revenge", "join", "guess", "again", "leave", "buy", "sell", "floor", "collect", "train", "lesson",
	"night", "wake", "guard", "cage", "deal", "chores", "gift", "code", "look", "shop", "step", "use", "model", "endless", "room", "ad", "start", "call", "cue", "нет такого",
}
local STUCK = 420 -- дольше не длится ни бой, ни турнир, ни босс

return function(t: any, o: { players: number, seed: number, seconds: number, at: number })
	local k = Kit(t)
	local seed = o.seed + (tonumber(process.env.SOAK) or 0) -- SOAK=100 tools/tests.sh "^Soak" — другая игра
	local r = Stage.Random.new(seed)
	local function one(list: { any }): any
		return list[r:NextInteger(1, math.max(1, #list))]
	end
	local function text(): string
		if r:NextNumber() < 0.3 then
			return one(ODD)
		end
		local s = {}
		for i = 1, r:NextInteger(1, 5) do
			s[i] = one(WORDS)
		end
		return table.concat(s, " ")
	end
	local function junk(): any
		return one({ 0, -1, 1, 2, 3, 1.5, 1e300, -1e300, 0 / 0, math.huge, "", "кот", "boss", "tour", "hit", "bossword", ("я"):rep(3000), "\255\254", true, false, {}, { {} }, { key = "x" }, 100 + r:NextInteger(1, 8) })
	end

	-- законная просьба по тому, что игрок сейчас видит
	local function wish(c: any): { any }
		local me = c.me
		local yard = k.yard(c)
		local floor = r:NextInteger(1, me.base.floors + 1)
		local kind = one(Places)
		local items = {}
		for _, it in Hardware.list do
			if it.kind == kind and it.price <= me.tokens * 2 + 200 then
				table.insert(items, it.id)
			end
		end
		return one({
			{ "queue", true }, { "queue", true }, { "queue", r:NextNumber() < 0.5 }, { "story" }, { "story" }, { "daily" }, { "revenge" }, { "again" }, { "challenge", 100 + r:NextInteger(1, o.players) }, { "accept", 100 + r:NextInteger(1, o.players) },
			{ "join", if yard.phase == "tour" then "tour" else "boss" }, { "join", "tour" }, { "join", "boss" }, { "join", "party" }, { "call", "party", r:NextNumber() < 0.7, nil, one({ "brawl", "pairs", "нет такого" }) }, { "call", "party", true, one({ "band", "bus", "нет темы" }), "brawl" }, { "cue" }, { "vote", r:NextInteger(1, 9) }, { "decline", r:NextInteger(100, 108) }, { "guess", r:NextInteger(1, 2) }, { "word", text() }, { "swap", one(WORDS), one(WORDS) }, { "patch", text() }, { "order", one({ "hit", "guard", "dodge" }) },
			{ "fix", r:NextNumber() < 0.5 }, { "jail", next(me.jails or {}) or "forget" }, { "leave" },
			{ "buy", `{floor}-{kind}-{r:NextInteger(1, 6)}`, one(items) or "c_laptop" }, { "buy", `{floor}-compute-{r:NextInteger(1, 6)}`, "c_laptop" }, { "sell", (next(me.base.slots)) }, { "floor" }, { "collect" }, { "train" }, { "lesson", r:NextInteger(1, 3) },
			{ "night", one(me.nightPick or { "кот" }) }, { "wake" }, { "guard", r:NextInteger(1, math.max(1, #me.album)) }, { "cage", r:NextNumber() < 0.5 }, { "deal", one({ "forget", "please", "fridge", "norules" }) },
			{ "chores", if me.chore then me.chore.id else 0 }, { "gift" }, { "code", one({ "WAR", "ROOFTOP", "x" }) }, { "look", "skin", one({ "gold", "war", "own" }) }, { "shop", one(PRODUCTS) }, { "use", one({ "bossword", "rain", "bossback", "poster" }), text() },
			{ "pick", one({ "gpd", "claw", "deep", "gem", "grok" }) }, { "model" }, { "retry" }, { "retry" }, { "endless" }, { "endless" }, { "look", "title", one({ "fuse", "zero" }) }, { "look", one({ "birth", "cheer" }), one({ "bolt", "cake", "ufo", "own" }) }, { "room", one({ "lights", "tank", "hangar", "lab", "vault", "gym", "masts", "neon" }) },
		})
	end

	t.test(`случайная игра: игроков {o.players}, семя {seed}`, function()
		local e = k.arena({ avatars = { [101] = { HeadColor = "#7c5c46", TorsoColor = "#3355ff", has = { "Hair" } }, [102] = { HeadColor = "#ffcc99" } }, avatarWait = 3, at = o.at, fps = 10, published = true, owns = { ["EXP-1"] = true }, patch = { ["src/shared/data/Ids.luau"] = function()
			local s = ""
			for key, id in IDS do
				s ..= if type(id) == "string" then `{key} = "{id}", ` else `{key} = {id}, `
			end
			return `return \{ {s} }`
		end } })
		-- половина бывалых, половина новичков; у бывалых есть кого отбивать и держать в клетке
		for i = 1, o.players do
			if i % 2 == 1 then
				local later = e:serverTime() + 5000
				k.skilled(e, 100 + i, {
					tokens = 3000 * i, gen = 3 + i, jails = { forget = 3, please = 2 }, floors = 1 + i % 3, credits = { theme = 2, bossback = 2, rain = 1, bossword = 1 }, shadow = 9,
					grudge = { p = "злой кот", nick = "Макс", foe = "ледяной дракон", ai = "gem", till = later }, prisoner = { p = "быстрый суп", ai = "grok", nick = "Лена", till = later }, models = i // 3,
				})
			end
		end
		local players: { any } = {}
		local gone, spots, sent, bought = 0, {} :: { [string]: number }, {} :: { [string]: number }, {} :: { { id: number, purchase: string, ok: boolean } }
		local function come(i: number)
			local x = { c = nil :: any, back = nil :: number?, busy = nil :: string?, since = 0 }
			players[i] = x
			x.c = k.fighter(e, { id = 100 + i, name = `P{i}`, locale = if i % 3 == 0 then "en-us" else "ru-ru", wait = false, play = true, ping = 40 + i * 20, boss = function()
				return text()
			end })
		end
		for i = 1, o.players do
			come(i)
		end

		local function buy(i: number)
			local id, key = 100 + i, one(PRODUCTS)
			local receipt = { id = id, purchase = `{#bought}`, ok = false }
			table.insert(bought, receipt)
			Stage.Engine.Scheduler.spawn(e.server, function()
				local answer = e.server:service("MarketplaceService").callbacks.ProcessReceipt({ PlayerId = id, PurchaseId = receipt.purchase, ProductId = (IDS :: any)[key], CurrencySpent = 1 })
				receipt.ok = tostring(answer):find("PurchaseGranted", 1, true) ~= nil
			end)
		end
		-- то, что должно быть верно всегда
		local function check()
			k.on(e, function(need: any)
				local seen, plots = {}, {}
				if need("Melee").live then
					spots["Свалка"] = (spots["Свалка"] or 0) + 1
				end
				for _, s in need("Seat").list() do
					t.truthy(not seen[s.player.UserId] and (s.plot == 0 or not plots[s.plot]), `участок {s.plot} занят дважды`)
					seen[s.player.UserId], plots[s.plot] = true, true
					if s.plot == 0 then
						spots["без базы"] = (spots["без базы"] or 0) + 1
					end
					local p = need("Store").get(s.player)
					for _, name in { "tokens", "shadow", "cups", "bank", "fame", "points" } do
						local v = p[name]
						t.truthy(v == v and v >= 0 and v < 1e12 and (name == "bank" or v == math.floor(v)), `{s.player.Name}: {name} = {v}`)
					end
					local x = players[s.player.UserId - 100]
					if x.busy ~= s.busy then
						x.busy, x.since = s.busy, e.t
					end
					spots[s.busy or "свободен"] = (spots[s.busy or "свободен"] or 0) + 1
					t.truthy(not s.busy or e.t - x.since < STUCK, `{s.player.Name} застрял: {s.busy} с {x.since}`)
				end
			end)
		end

		local nextAct, nextCheck = 3, 1
		local quiet = false
		local function tick(): boolean
			for i, x in players do
				if x.back and e.t >= x.back then
					come(i)
				end
			end
			if e.t >= nextCheck then
				nextCheck = e.t + 1
				check()
			end
			if e.t < nextAct or quiet then
				return false
			end
			nextAct = e.t + 0.4
			e.options.filterFails = r:NextNumber() < 0.05
			e.options.sortedFails = r:NextNumber() < 0.1
			for i, x in players do
				local c = x.c
				if x.back or not c.me then
					continue
				end
				local dice = r:NextNumber()
				c.play = dice > 0.1 -- иногда зевает
				local busy = c.me.busy
				if dice < (if busy == "tour" or busy == "boss" or busy == "duel" then 0.006 else 0.002) then
					if r:NextNumber() < 0.4 then
						buy(i) -- покупка и выход в один миг
					end
					spots[`вышел: {busy or "свободен"}`] = (spots[`вышел: {busy or "свободен"}`] or 0) + 1
					e:leave(c)
					gone += 1
					x.back, x.busy = e.t + one({ 0.05, 0.5, 3, 20 }), nil
				elseif dice < 0.015 then
					buy(i)
				elseif dice < 0.25 then
					k.send(c, one(NAMES), junk(), junk(), junk())
				elseif dice < (if busy then 0.4 else 0.8) then
					local yard = k.yard(c)
					local open = yard.tour and yard.tour.state == "sign" -- набор в турнир короткий: идём чаще
					local party = yard.party and yard.party.state == "sign"
					local w = if open and not busy and r:NextNumber() < 0.5 then { "join", "tour" } elseif party and r:NextNumber() < 0.5 then { "join", "party", r:NextNumber() < 0.9 } else wish(c)
					if busy == "party" and r:NextNumber() < 0.7 then -- в раунде пишут по теме, на ринге жмут приказы
						for _, theme in Themes.list do
							if yard.party and yard.party.key == theme.key then
								w = if yard.party.state == "write" then { "word", theme.prompts[r:NextInteger(1, 4)][1] } else { "order", one({ "hit", "guard", "dodge" }) }
							end
						end
					end
					if w[1] ~= "leave" or r:NextNumber() < 0.15 then
						sent[w[1]] = (sent[w[1]] or 0) + 1
						k.send(c, table.unpack(w))
					end
				end
			end
			return false
		end
		e:run(o.seconds, tick)

		-- тишина: никто ничего не просит, все дела должны закончиться сами
		quiet = true
		e.options.filterFails, e.options.sortedFails = false, false
		for _, x in players do
			if not x.back then
				x.c.play, x.c.boss = false, nil
				k.send(x.c, "queue", false)
			end
		end
		local function free(): boolean
			return k.on(e, function(need: any): any
				local n = 0
				for _, s in need("Seat").list() do
					n += if s.busy then 0 else 1
				end
				return n == o.players
			end)
		end
		local calm = e:run(260, function()
			tick()
			return free()
		end)
		local names = {}
		for name, n in spots do
			table.insert(names, `{name} {n}`)
		end
		table.sort(names)
		print(`выходов {gone}, покупок {#bought}; {table.concat(names, ", ")}`)
		k.clean(e)
		t.truthy(calm, "кто-то остался занят: " .. table.concat(names, ", "))
		e:close()
		k.clean(e)
		for i = 1, o.players do
			local row = k.row(e, 100 + i)
			t.truthy(row and row.lock == nil, `P{i}: запись не отпущена`)
			t.truthy(row.data.tokens >= 0)
		end
		for _, x in bought do -- подтвердили чек — товар в записи
			if x.ok then
				t.truthy(table.find(k.saved(e, x.id).receipts, x.purchase), `чек {x.purchase} подтверждён, а в записи его нет`)
			end
		end
	end)
end
