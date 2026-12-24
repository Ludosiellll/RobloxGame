--!strict
local Kit = require("./PlayKit") :: any
local Stage = require("./Stage") :: any

return function(t: any)
	local k = Kit(t)
	local clean, texts, has, press, write, enter = k.clean, k.texts, k.has, k.press, k.write, k.enter
	t.test("нет людей — выходит бот; ушёл — проиграл", function()
		local e = Stage.new({ published = true })
		local a = enter(e, { name = "Ann", locale = "ru-ru" })
		write(a, "огненный дракон")
		t.truthy(e:run(100, function() return Stage.button(a, "lab") ~= nil end))
		press(a, "lab")
		e:run(0.5)
		press(a, "queue")
		e:run(1)
		has(a, "Ищу соперника")
		e:run(11)
		has(a, "Раунд 1")
		press(a, "leave")
		e:run(2)
		t.truthy(Stage.button(a, "prompt"), "снова в мастерской: " .. texts(a))
		clean(e)
	end)
end
