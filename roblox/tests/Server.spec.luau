--!strict
-- Сервер вокруг правил: что помнит о человеке, что говорит заходу и что доходит до клиента.
local StageKit = require("./StageKit") :: any

local function quiet(s: any)
	s.till("тихо", 30, function()
		return s.run.w.phase == "quiet"
	end)
end

return function(t: any)
	t.test("a save of the first version loads whole, and small extras never reach the trophy shelf", function()
		local old = { coins = 321, shelf = { spoon = 3, heart = 1 }, stars = { ["1"] = { true, true, true } }, level = 2, runs = 5, newcomer = false }
		local saves = { player_1001 = old }
		local s = StageKit.stage({ saves = saves, ids = { 1001 } })
		quiet(s)
		t.eq(s.run.w.level, 2, "уровень из сохранения")
		local w = s.run.w
		w.phase = "result"
		w.start = s.e:serverTime()
		w.result = {
			win = true, sum = 60, items = { "spoon", "compass", "duck", "heart" }, stars = { true, false, false },
			coins = { ["1001"] = 40 }, again = {}, finish = s.e:serverTime() + 12,
		}
		s.till("запись", 10, function()
			return saves.player_1001.coins == 361
		end)
		local new: any = saves.player_1001
		t.eq(new.shelf, { spoon = 4, heart = 2 })
		t.eq({ new.level, new.runs, new.newcomer }, { 2, 6, false })
		for key in old :: any do
			t.truthy(new[key] ~= nil, `поле {key} осталось`)
		end
		for key in new do
			t.truthy((old :: any)[key] ~= nil, `новое поле {key} первая версия не прочтёт`)
		end
		s.clean()
	end)

	t.test("everyone brings his own open level, the late one too", function()
		local saves = {
			player_1001 = { coins = 0, shelf = {}, stars = {}, level = 3, runs = 9, newcomer = false },
			player_1002 = { coins = 0, shelf = {}, stars = {}, level = 1, runs = 0, newcomer = true },
			player_1003 = { coins = 0, shelf = {}, stars = {}, level = 2, runs = 2, newcomer = false },
		}
		local s = StageKit.stage({ saves = saves, ids = { 1001 } })
		quiet(s)
		t.eq(s.run.w.players[1001].unlocked, 3)
		for _, id in { 1002, 1003 } do
			s.e:join({ name = `L{id}`, id = id })
			s.till("вошёл", 15, function()
				return s.run.w.players[id]
			end)
			t.eq(s.run.w.players[id].unlocked, (saves :: any)[`player_{id}`].level)
		end
		s.clean()
	end)

	t.test("favour, pepper and the reason of the stun reach the client and leave it", function()
		local s = StageKit.stage({})
		quiet(s)
		local w = s.run.w
		local now = s.e:serverTime()
		w.favour = { id = "salt", chore = "soup", state = "wait", x = -5, y = 4, z = -11.5, start = now, finish = now + 25 }
		w.pepper.state, w.pepper.by = "held", 1
		s.e:run(0.4)
		local seen = s.known[1]
		t.eq(seen.favour and seen.favour.id, "salt")
		t.eq(seen.pepper, { state = "held", by = 1 })
		w.favour = nil
		w.pepper.state, w.pepper.by = "table", nil
		s.e:run(0.4)
		t.eq(seen.favour, nil)
		t.eq(seen.pepper, { state = "table" })
		s.clean()
	end)

	t.test("every new action goes through the press channel", function()
		local s = StageKit.stage({})
		quiet(s)
		local got: { [string]: any } = {}
		s.run.press = function(_: any, _: number, _: number, action: string, arg: any): boolean
			got[action] = if arg == nil then "nil" else arg
			return true
		end
		local net = s.clients[1].world.services.ReplicatedStorage.proxy.Net.Press
		for _, action in { "fetch", "serve", "pot", "pepper", "wheel", "level" } do
			net:FireServer(action, if action == "level" then 2 elseif action == "wheel" then true else nil)
			s.e:run(0.2)
		end
		t.eq(got.fetch, "nil")
		t.eq(got.serve, "nil")
		t.eq(got.pot, "nil")
		t.eq(got.pepper, "nil")
		t.eq(got.wheel, true)
		t.eq(got.level, 2)
	end)
end
