--!strict
local Kit = require("./PlayKit") :: any
local Stage = require("./Stage") :: any

return function(t: any)
	local k = Kit(t)
	local clean, texts, has, press, wait, write, enter = k.clean, k.texts, k.has, k.press, k.wait, k.write, k.enter
	t.test("новичок: выбор ИИ, первый бой, победа, прокачка", function()
		local e = Stage.new({ published = true })
		local c = enter(e, { name = "Den", locale = "ru-ru" })
		t.eq(#c:find(function(d: any) return d.name:sub(1, 3) == "up-" end), 0, "в первый раз прокачки нет")
		write(c, "огненный дракон")
		wait(e, c, "patch-1", 14)
		e:run(6)
		press(c, "patch-1")
		t.truthy(e:run(70, function() return Stage.button(c, "lab") ~= nil end), texts(c))
		has(c, "Токенов: +60")
		press(c, "lab")
		e:run(0.5)
		press(c, "up-context")
		e:run(1)
		has(c, "0 токенов")
		has(c, "Слов в контексте: 0 из 5")
		has(c, "Соперник 2: mashka.exe")
		clean(e)
	end)
end
