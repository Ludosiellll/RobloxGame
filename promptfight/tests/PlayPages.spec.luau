--!strict
local Kit = require("./PlayKit") :: any
local Stage = require("./Stage") :: any

return function(t: any)
	local k = Kit(t)
	local clean, has, press, write, enter = k.clean, k.has, k.press, k.write, k.enter
	t.test("альбом, магазин, прогулка", function()
		local e = Stage.new({ published = true })
		local a = enter(e, { name = "Ann", locale = "ru-ru", touch = true })
		write(a, "огненный дракон")
		t.truthy(e:run(100, function() return Stage.button(a, "lab") ~= nil end))
		press(a, "lab")
		e:run(0.5)
		press(a, "album")
		e:run(0.5)
		has(a, "побед 1 из 1")
		press(a, "page-1")
		e:run(0.5)
		has(a, "Слов в контексте: 2 из 3")
		press(a, "shop")
		e:run(0.3)
		has(a, "Скоро")
		for _, tab in { "tab-skin", "tab-board", "tab-cheer" } do
			press(a, tab)
			e:run(0.3)
			has(a, "Закрыто")
		end
		press(a, "look-ducks")
		e:run(0.5)
		press(a, "back")
		press(a, "walk")
		e:run(1)
		press(a, "lab")
		e:run(0.5)
		has(a, "Соперник 2")
		clean(e)
	end)
end
