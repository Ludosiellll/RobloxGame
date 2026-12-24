--!strict
-- Покупки: пропуск, подписка, токены; отказы сервисов Roblox; подсказки нейросети.
local Kit = require("./PlayKit") :: any
local Stage = require("./Stage") :: any

return function(t: any)
	local k = Kit(t)
	-- те же товары, но уже с номерами, как после создания на сайте
	local function numbered(s: string): string
		return (s:gsub('key = "plus", kind = "sub", id = ""', 'key = "plus", kind = "sub", id = "EXP-1"')
			:gsub('key = "ultra", kind = "sub", id = ""', 'key = "ultra", kind = "sub", id = "EXP-2"')
			:gsub('key = "skins", kind = "pass", id = 0', 'key = "skins", kind = "pass", id = 11')
			:gsub('key = "cheers", kind = "pass", id = 0', 'key = "cheers", kind = "pass", id = 13')
			:gsub('key = "tokens1", kind = "product", id = 0', 'key = "tokens1", kind = "product", id = 21'))
	end
	local function start(o: any?): (any, any)
		local options = o or {}
		options.published = true
		options.patch = { ["src/shared/Config.luau"] = numbered }
		local e = Stage.new(options)
		e.stores["PromptFight_v1"] = {}
		for _, s in e.stores do
			s.p5 = { at = 0, data = { ai = "claw", coins = 100, up = { context = 0, size = 0, training = 0, gpu = 1 }, version = 1, rung = 1, fights = 3, wins = 1, cups = 0, album = {} } }
		end
		local c = e:join({ name = "Kira", id = 5, locale = "ru-ru" })
		k.wait(e, c, "shop", 8)
		return e, c
	end
	local function market(e: any): any
		return e.server:service("MarketplaceService")
	end

	t.test("пропуск открывает облики сразу", function()
		local e, c = start()
		k.press(c, "shop")
		e:run(0.5)
		k.press(c, "buy-skins")
		e:run(0.5)
		t.eq(#(e.prompts or {}), 1)
		t.eq(e.prompts[1].id, 11)
		local player = e.server:service("Players").proxy:GetPlayerByUserId(5)
		Stage.Engine.Instances.emit(market(e), "PromptGamePassPurchaseFinished", player, 11, true)
		e:run(1)
		k.has(c, "Есть")
		k.press(c, "tab-skin")
		e:run(0.3)
		k.press(c, "look-gold")
		e:run(1)
		k.has(c, "Выбрано")
		e:leave(c)
		e:run(2)
		t.eq(k.saved(e, 5).skin, "gold")
		k.clean(e)
	end)

	t.test("токены за покупку приходят один раз", function()
		local e, c = start()
		local receipt = { PlayerId = 5, PurchaseId = "r-1", ProductId = 21, CurrencySpent = 49 }
		local answers = {}
		for _ = 1, 2 do
			Stage.Engine.Scheduler.spawn(e.server, function()
				table.insert(answers, tostring(market(e).callbacks.ProcessReceipt(receipt)))
			end)
			e:run(4)
		end
		t.eq(#answers, 2)
		t.truthy(answers[1]:find("PurchaseGranted") and answers[2]:find("PurchaseGranted"), table.concat(answers, " "))
		k.has(c, "600 токенов")
		t.eq(k.saved(e, 5).coins, 600)
		k.clean(e)
	end)

	t.test("своя подписка «Ультра» снимает предел слов на своём сервере", function()
		local e, c = start({ owner = 5, owns = { ["EXP-2"] = true } })
		k.has(c, "Слов в контексте: 0 из 40")
		k.press(c, "shop")
		e:run(0.5)
		k.has(c, "Есть")
		k.clean(e)
	end)

	t.test("хранилище не отвечает: играть можно, чужого сохранения не портим", function()
		local e = Stage.new({ published = true, storeFails = true })
		local c = e:join({ name = "Kira", id = 5, locale = "ru-ru" })
		t.truthy(e:run(60, function()
			return Stage.button(c, "pick-gpd") ~= nil
		end), "не пустили в игру: " .. k.texts(c))
		k.press(c, "pick-gpd")
		k.wait(e, c, "prompt", 4)
		k.write(c, "злой кот")
		k.wait(e, c, "patch-1", 14)
		k.clean(e)
	end)

	t.test("фильтр не отвечает: промпт не уходит в игру", function()
		local e, c = start({ filterFails = true })
		k.write(c, "злой кот")
		e:run(2)
		k.has(c, "Roblox не пропустил этот промпт. Напиши иначе.")
		k.clean(e)
	end)

	t.test("нейросеть подсказывает похожее слово, а без неё бой всё равно идёт", function()
		local asked = 0
		local e, c = start({ generator = function(prompt: string)
			asked += 1
			t.truthy(prompt:find("wendigo", 1, true), prompt)
			return "zombie"
		end })
		k.write(c, "wendigo")
		k.wait(e, c, "patch-1", 14)
		t.eq(asked, 1)
		k.clean(e)
		local e2, c2 = start()
		k.write(c2, "wendigo")
		k.wait(e2, c2, "patch-1", 14)
		k.clean(e2)
	end)
end
