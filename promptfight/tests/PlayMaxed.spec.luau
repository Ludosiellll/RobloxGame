--!strict
local Kit = require("./PlayKit") :: any
local Stage = require("./Stage") :: any

return function(t: any)
	local k = Kit(t)
	local function saved(up: any, more: any?): any
		local e = Stage.new({ published = true })
		e.stores["PromptFight_v1"] = {}
		local data = { ai = "claw", coins = 5000, up = up, version = 1, rung = 4, fights = 9, wins = 5, cups = 12, album = {} } :: any
		for key, v in more or {} do
			data[key] = v
		end
		for _, s in e.stores do
			s.p5 = { at = 0, data = data }
		end
		return e
	end
	t.test("одна линия прокачана до конца", function()
		local e = saved({ context = 4, size = 0, training = 2, gpu = 1 })
		local c = e:join({ name = "Kira", id = 5, locale = "ru-ru" })
		k.wait(e, c, "queue", 8)
		k.has(c, "максимум")
		k.press(c, "up-size")
		e:run(1)
		k.has(c, "3 → 4")
		k.clean(e)
	end)
	t.test("новая версия ИИ", function()
		local e = saved({ context = 4, size = 4, training = 4, gpu = 4 })
		local c = e:join({ name = "Kira", id = 5, locale = "ru-ru" })
		k.wait(e, c, "version", 8)
		k.press(c, "version")
		e:run(1.5)
		k.has(c, "Слов в контексте: 0 из 5")
		t.truthy(Stage.button(c, "up-context"), "линии снова с нуля")
		k.clean(e)
	end)
end
