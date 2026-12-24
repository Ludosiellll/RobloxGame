--!strict
local Kit = require("./PlayKit") :: any
local Stage = require("./Stage") :: any

return function(t: any)
	local k = Kit(t)
	local clean, has, write, enter, saved = k.clean, k.has, k.write, k.enter, k.saved
	t.test("сохранение: выход и новый вход", function()
		local e = Stage.new({ published = true })
		local a = enter(e, { name = "Ann", id = 77, locale = "ru-ru" })
		write(a, "огненный дракон")
		t.truthy(e:run(100, function() return Stage.button(a, "lab") ~= nil end))
		e:leave(a)
		e:run(3)
		t.eq(saved(e, 77).coins, 60)
		t.eq(saved(e, 77).ai, "gpd")
		local again = e:join({ name = "Ann", id = 77, locale = "ru-ru" })
		e:run(5)
		has(again, "60 токенов")
		clean(e)
	end)
end
