--!strict
-- Причины вернуться: уведомления, значки, реклама за награду. Нет номеров и ключа — тишина; есть — ровно то, что разрешает Roblox.
local Kit = require("./PlayKit") :: any
local Season = require("../src/shared/core/Season")
local Stage = require("./Stage") :: any
local fs = require("@lune/fs") :: any
local serde = require("@lune/serde") :: any

local Instances = Stage.Engine.Instances
local root = ((debug.info(1, "s") :: string):gsub("^%[string \"", ""):gsub("\"%]$", ""):gsub("tests/Reach%.spec%.?l?u?a?u?$", ""))

-- Open Cloud: options.secret — ключ в секретах игры, options.http = false — запросы запрещены, function(o) — ответ; всё спрошенное — в engine.asked
local Http = Instances.class("HttpService")
Http.GetSecret = function(d: any, name: any): any
	return if name == "API_KEY" and d.world.engine.options.secret then "SECRET" else error("Can't find secret with given key", 0)
end
Http.UrlEncode = function(_: any, s: any): any
	return (s:gsub("[^%w]", function(c: string)
		return string.format("%%%02X", c:byte())
	end))
end
Http.RequestAsync = function(d: any, o: any): any
	local e = d.world.engine
	e.asked = e.asked or {}
	table.insert(e.asked, o)
	if e.options.http == false then
		error("Http requests are not enabled. Enable via game settings", 0)
	end
	local code, body = 200, {}
	if type(e.options.http) == "function" then
		code, body = e.options.http(o)
	end
	return { StatusCode = code, Success = code < 300, Body = serde.encode("json", body) }
end
-- Значки: options.badges(id) → есть ли; выданное — в engine.badges
local Badge = Instances.class("BadgeService")
Badge.GetBadgeInfoAsync = function(d: any, id: any): any
	if d.world.engine.options.badgesFail then
		error("HTTP 500", 0)
	end
	return { IsEnabled = id ~= 666 }
end
Badge.AwardBadgeAsync = function(d: any, user: any, id: any): any
	local e = d.world.engine
	e.badges = e.badges or {}
	table.insert(e.badges, `{user}:{id}`)
	return true
end

return function(t: any)
	local k = Kit(t)
	local DAY = 86400
	local function push(): any
		return { ["src/shared/data/Push.luau"] = function(text: string): string
			local n = 0
			return (text:gsub('id = ""', function()
				n += 1
				return `id = "id-{n}"`
			end))
		end }
	end
	local function save(e: any, id: number, more: any?)
		local data: any = { ai = "gpd", tokens = 5000, floors = 2, gen = 5, fights = 9, wins = 0, slots = { ["1-compute-1"] = "c_tower" }, step = 60, goals = { offer = 1 }, bankAt = e:serverTime(), seen = e:serverTime() }
		for key, v in more or {} do
			data[key] = v
		end
		k.put(e, id, data)
	end
	local function asked(e: any, part: string): { any }
		local out = {}
		for _, o in e.asked or {} do
			if o.Url:find(part, 1, true) then
				table.insert(out, o)
			end
		end
		return out
	end

	---------------------------------------------------------------- уведомления
	t.test("тексты уведомлений короче 99 знаков, параметры на обоих языках те же", function()
		for key, note in require("../src/shared/data/Push") do
			t.truthy(utf8.len(note.text) :: number <= 99 and utf8.len(note.en) :: number <= 99, key)
			local a, b = {}, {}
			for name in note.text:gmatch("{(%w+)}") do
				table.insert(a, name)
			end
			for name in note.en:gmatch("{(%w+)}") do
				table.insert(b, name)
			end
			t.eq(a, b, key)
		end
	end)

	t.test("нет строк или ключа — ни одного запроса, клиента не зовём", function()
		for _, o in { { secret = true }, { patch = push() } } :: { any } do
			local e = k.server(o)
			save(e, 5, { night = { word = "кот", till = e:serverTime() + 3600 } })
			local c = k.enter(e, { id = 5 })
			t.eq(c.me.push, nil)
			k.on(e, function(need: any)
				need("Inbox").send(77, { kind = "caged", by = 5, nick = "x", p = "кот", till = e:serverTime() + 3600 })
			end)
			e:run(8)
			e:leave(c)
			e:run(5)
			t.eq(e.asked, nil)
			k.clean(e)
		end
	end)

	t.test("ушёл с ночным словом: согласие проверено, старое снято, новое — ровно к утру", function()
		local e = k.server({ secret = true, patch = push(), http = function(o: any): (number, any)
			if o.Url:find("opt-in", 1, true) then
				return 200, { isOptedIn = true }
			elseif o.Url:find("filter=", 1, true) then
				return 200, { notifications = { { id = "old1" } } }
			end
			return 200, { id = "new" }
		end })
		local till = math.floor(e:serverTime()) + 8 * 3600
		save(e, 5, { night = { word = "кот", till = till } })
		local c = k.enter(e, { id = 5, locale = "en-us" })
		t.eq(c.me.push, true)
		e:run(7)
		t.eq(#asked(e, "old1:cancel"), 1) -- уже здесь: звать не нужно
		e:leave(c)
		e:run(5)
		local sent = asked(e, "users/5/notifications")
		t.eq(#sent, 1)
		t.eq(sent[1].Headers["x-api-key"], "SECRET")
		local body = serde.decode("json", sent[1].Body)
		t.eq(body.source.universe, "universes/1000")
		t.eq(body.payload.messageId, "id-1")
		t.eq(body.payload.type, "MOMENT")
		t.eq(body.payload.parameters.word.stringValue, "cat")
		t.eq(body.payload.scheduleTime, os.date("!%Y-%m-%dT%H:%M:%SZ", till))
		for _, o in e.asked do
			t.truthy(not o.Url:find(" ", 1, true), o.Url)
		end
		k.clean(e)
	end)

	t.test("не согласился — не пишем", function()
		local e = k.server({ secret = true, patch = push(), http = function(): (number, any)
			return 200, { isOptedIn = false }
		end })
		save(e, 5, { night = { word = "кот", till = e:serverTime() + 9999 } })
		local c = k.enter(e, { id = 5 })
		e:leave(c)
		e:run(5)
		t.eq(#asked(e, "users/5/"), 0)
		k.clean(e)
	end)

	t.test("конец сезона: только тем, кто играл и не дошёл, накануне", function()
		local e = k.server({ patch = push(), secret = true })
		local s = Season.at(e:serverTime())
		local t0 = s.till - 5 * DAY
		k.on(e, function(need: any)
			local Push, Store = need("Push"), need("Store")
			local p = Store.fresh()
			t.eq(#Push.plans(p, "ru", t0), 0)
			p.season = { n = s.n, points = 730, free = 7, plus = 0, day = 0, today = 0 }
			local list = Push.plans(p, "ru", t0)
			t.eq(list[1].args, { step = 7, left = 70 })
			t.eq(s.till - list[1].at, 30 * 3600)
			t.eq(#Push.plans(p, "ru", s.till - DAY), 0) -- уже поздно
			p.season.points = 3000
			t.eq(#Push.plans(p, "ru", t0), 0)
			p.season = { n = s.n - 1, points = 730, free = 7, plus = 0, day = 0, today = 0 }
			t.eq(#Push.plans(p, "ru", t0), 0)
		end)
		k.clean(e)
	end)

	t.test("бойца забрали, пока хозяина нет: одно письмо, без чужих имён и слов", function()
		local e = k.server({ secret = true, patch = push(), http = function(): (number, any)
			return 200, { isOptedIn = true }
		end })
		for _ = 1, 3 do
			k.on(e, function(need: any)
				need("Inbox").send(77, { kind = "caged", by = 5, nick = "Kira", p = "злой кот", till = e:serverTime() + 3600 })
			end)
			e:run(3)
		end
		local sent = asked(e, "users/77/notifications")
		t.eq(#sent, 1)
		t.truthy(not sent[1].Body:find("Kira", 1, true) and not sent[1].Body:find("кот", 1, true))
		t.eq(serde.decode("json", sent[1].Body).payload.scheduleTime, nil)
		k.clean(e)
	end)

	t.test("Roblox отказывает или запросы запрещены: игра цела, после пяти отказов тишина", function()
		for _, http in { false, function(): (number, any)
			return 400, { message = "Notification scheduling is not enabled" }
		end } :: { any } do
			local e = k.server({ secret = true, patch = push(), http = http })
			for i = 1, 20 do
				k.on(e, function(need: any)
					need("Inbox").send(100 + i, { kind = "caged", by = 5, nick = "x", p = "кот", till = e:serverTime() + 3600 })
				end)
				e:run(0.5)
			end
			t.eq(#e.asked, 5)
			k.clean(e)
		end
	end)

	---------------------------------------------------------------- значки
	local function numbers(from: number): any
		return { ["src/shared/data/Badges.luau"] = function(text: string): string
			local n = from
			return (text:gsub("id = 0", function()
				n += 1
				return `id = {n}`
			end))
		end }
	end
	t.test("вех от восьми до десяти, у каждой есть условие", function()
		local list = require("../src/shared/data/Badges")
		t.truthy(#list >= 8 and #list <= 10)
		local e = k.server({})
		k.on(e, function(need: any)
			local p = need("Store").fresh()
			for _, b in list do
				t.eq(need("Badges").rules[b.key](p), false, b.key)
			end
		end)
		save(e, 5, { wins = 3 })
		k.enter(e, { id = 5 })
		e:run(15)
		t.eq(e.badges, nil) -- номеров нет
		k.clean(e)
	end)
	t.test("store/badges.json — те же значки, и у каждого сказано, какая нужна картинка", function()
		local list = require("../src/shared/data/Badges")
		local store = serde.decode("json", fs.readFile(root .. "store/badges.json"))
		t.eq(#store, #list)
		for n, b in list do
			local x = store[n]
			t.eq({ x.key, x.id, x.ru, x.ruDesc, x.name, x.desc }, { b.key, b.id, b.name, b.about, b.en, b.enAbout }, b.key)
			t.truthy(#x.picture > 20, b.key)
		end
	end)
	t.test("значки приходят и за старое, каждый один раз, и помнятся", function()
		local e = k.server({ patch = numbers(100) })
		save(e, 5, { wins = 3, floors = 4, rung = 48, words = { ["кот"] = 100000 }, rooms = { lights = true, tank = true, hangar = true, lab = true, terrace = true, masts = true } })
		local c = k.enter(e, { id = 5 })
		k.on(e, function(need: any)
			need("Goals").count(k.player(e, 5), "boss")
			need("Goals").count(k.player(e, 5), "cage")
		end)
		e:run(70)
		local list = table.clone(e.badges)
		table.sort(list)
		t.eq(list, { "5:101", "5:102", "5:103", "5:104", "5:105", "5:106", "5:107", "5:108", "5:110" }) -- 109 — сезон, ещё не пройден
		e:leave(c)
		e:run(5)
		local d = k.enter(e, { id = 5 })
		e:run(30)
		t.eq(#e.badges, 9)
		e:leave(d)
		k.clean(e)
	end)
	t.test("служба значков молчит — повторим позже, выключенный не выдаём", function()
		local e = k.server({ patch = numbers(100), badgesFail = true })
		save(e, 5, { wins = 3, floors = 1, gen = 1 })
		k.enter(e, { id = 5 })
		e:run(20)
		t.eq(e.badges, nil)
		e.options.badgesFail = false
		e:run(130)
		t.eq(e.badges, { "5:101" })
		k.clean(e)
		local off = k.server({ patch = numbers(665) })
		save(off, 5, { wins = 3, floors = 1, gen = 1 })
		k.enter(off, { id = 5 })
		off:run(20)
		t.eq(off.badges, nil)
	end)

	---------------------------------------------------------------- реклама
	-- поддельная служба рекламы: ответ — в атрибуте Workspace.Ad, что показали — в Workspace.Shown
	local function ads(more: any?): any
		local patch: any = {
			["src/shared/data/Ids.luau"] = function()
				return "return { bank2 = 90 }"
			end,
			["src/server/Ads.luau"] = function(text: string): string
				return (text:gsub('game:GetService%("AdService"%) :: any', [[{
					CreateAdRewardFromDevProductId = function(_: any, id: number) return id end,
					ShowRewardedVideoAdAsync = function(_: any, _: any, id: number)
						task.wait(2)
						workspace:SetAttribute("Shown", (workspace:GetAttribute("Shown") or 0) + 1)
						return workspace:GetAttribute("Ad")
					end } :: any]]):gsub("Enum%.ShowAdResult%.ShowCompleted", '"ShowCompleted"'))
			end,
		}
		for path, fn in more or {} do
			patch[path] = fn
		end
		return patch
	end
	local receipts = 0
	local function pay(e: any, id: number)
		receipts += 1
		local answer = ""
		Stage.Engine.Scheduler.spawn(e.server, function()
			answer = tostring(e.server:service("MarketplaceService").callbacks.ProcessReceipt({ PlayerId = id, PurchaseId = `ad{receipts}`, ProductId = 90, CurrencySpent = 0 }))
		end)
		e:run(1)
		t.truthy(answer:find("PurchaseGranted", 1, true), answer)
	end
	local function shown(e: any): number
		return e.server.workspace.proxy:GetAttribute("Shown") or 0
	end
	local function forgot(e: any, id: number, hours: number, more: any?)
		local at = e:serverTime() - hours * 3600
		local o: any = { bankAt = at, seen = at }
		for key, v in more or {} do
			o[key] = v
		end
		save(e, id, o)
	end

	t.test("четверть забытой копилки: ролик досмотрен, чек — ровно обещанное, следующий ролик завтра", function()
		local e = k.server({ patch = ads() })
		forgot(e, 5, 5)
		local c = k.enter(e, { id = 5 })
		local n = c.me.ad.tokens
		t.truthy(n >= 20, n)
		t.truthy(math.abs(n - c.me.base.bank / 4) <= c.me.base.rate, `{n} и {c.me.base.bank}`)
		e.server.workspace.proxy:SetAttribute("Ad", "ShowCompleted")
		local was = c.me.tokens
		k.burst(c, 3, "ad")
		e:run(3)
		t.eq(shown(e), 1)
		t.eq(c.me.tokens, was) -- выдаёт только чек
		pay(e, 5)
		t.eq(c.me.tokens, was + n)
		t.eq(c.me.ad, nil)
		k.act(c, "ad")
		e:run(3)
		t.eq(shown(e), 1)
		e:leave(c)
		e:run(5)
		local row = k.saved(e, 5)
		row.bankAt -= 3 * 3600
		row.bank = 0
		local d = k.enter(e, { id = 5 })
		t.eq(d.me.ad, nil)
		e:leave(d)
		e:run(5)
		row = k.saved(e, 5)
		row.bankAt -= 3 * 3600
		row.bank = 0
		row.more.adDay -= 1
		t.truthy(k.enter(e, { id = 5 }).me.ad)
		k.clean(e)
	end)

	t.test("без номера, после короткой отлучки и новичку рекламы не предлагаем", function()
		local e = k.server({ patch = { ["src/shared/data/Ids.luau"] = function()
			return "return {}"
		end } })
		forgot(e, 5, 5)
		local c = k.enter(e, { id = 5 })
		t.eq(c.me.ad, nil)
		t.eq(c.me.goods.bank2, nil)
		k.act(c, "ad")
		k.act(c, "shop", "bank2")
		t.eq(e.prompts, nil)
		k.clean(e)
		e = k.server({ patch = ads() })
		forgot(e, 5, 0.2)
		t.eq(k.enter(e, { id = 5 }).me.ad, nil)
		local new = k.enter(e, { id = 6 })
		t.eq(new.me.ad, nil)
		t.eq(new.me.goods.bank2, nil)
		k.clean(e)
	end)

	t.test("ролик закрыли или он сломался — токенов нет; оплаченное раньше не пропадает", function()
		local e = k.server({ patch = ads() })
		forgot(e, 5, 5)
		local c = k.enter(e, { id = 5 })
		local was, n = c.me.tokens, c.me.ad.tokens
		e.server.workspace.proxy:SetAttribute("Ad", "ShowInterrupted")
		k.act(c, "ad")
		e:run(3)
		t.eq(c.me.tokens, was)
		t.eq(k.told(c, "toast"), "Ролик не досмотрен: прибавки не будет")
		t.eq(c.me.ad.tokens, n)
		k.act(c, "ad") -- вышел посреди ролика
		e:leave(c)
		e:run(5)
		local d = k.enter(e, { id = 5 })
		t.eq(d.me.ad, nil)
		pay(e, 5)
		t.eq(d.me.tokens, was + n)
		k.clean(e)
	end)

	t.test("экран: кнопка рекламы — только когда ролик есть; согласие на уведомления просим один раз", function()
		for _, yes in { true, false } do
			local patch = ads(push())
			patch["src/client/Reach.luau"] = function(text: string): string
				return (text:gsub('%(game:GetService%("AdService"%) :: any%)', `(\{ GetAdAvailabilityNowAsync = function(_: any) return \{ AdAvailabilityResult = {yes} \} end \} :: any)`):gsub("Enum%.AdFormat%.RewardedVideo", "nil"):gsub("Enum%.AdAvailabilityResult%.IsAvailable", "true"):gsub('game:GetService%("ExperienceNotificationService"%) :: any', [[{
					CanPromptOptInAsync = function() return true end,
					PromptOptIn = function() workspace:SetAttribute("Asked", (workspace:GetAttribute("Asked") or 0) + 1) end } :: any]]))
			end
			local e = Stage.new({ published = true, secret = true, patch = patch })
			forgot(e, 5, 5, { night = { word = "кот", till = e:serverTime() + 3600 } })
			local c = e:join({ id = 5, name = "Den", locale = "ru-ru" })
			k.wait(e, c, "story", 40)
			e:run(4)
			t.eq(Stage.button(c, "ad") ~= nil, yes)
			t.eq(c.world.workspace.proxy:GetAttribute("Asked"), 1)
			if yes then
				k.has(c, "Посмотри рекламу: +")
				e.server.workspace.proxy:SetAttribute("Ad", "ShowInterrupted")
				k.press(c, "ad")
				e:run(4)
				t.eq(shown(e), 1)
			end
			k.clean(e)
		end
	end)
end
