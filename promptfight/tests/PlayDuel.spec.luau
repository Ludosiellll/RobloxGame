--!strict
local Kit = require("./PlayKit") :: any
local Stage = require("./Stage") :: any

return function(t: any)
	local k = Kit(t)
	local clean, texts, has, press, write, enter = k.clean, k.texts, k.has, k.press, k.write, k.enter
	t.test("бой двоих людей до двух побед, третий угадывает", function()
		local e = Stage.new({ published = true })
		local a = enter(e, { name = "Ann", locale = "ru-ru" })
		local b = enter(e, { name = "Bob", locale = "en-us" }, "claw")
		local w = enter(e, { name = "Wat", locale = "ru-ru" })
		for _, c in { a, b, w } do
			write(c, if c == b then "robot cat" else "огненный дракон")
		end
		t.truthy(e:run(100, function()
			return Stage.button(a, "lab") and Stage.button(b, "lab") and Stage.button(w, "lab")
		end), "первые бои не кончились")
		for _, c in { a, b, w } do
			press(c, "lab")
		end
		e:run(0.6)
		press(w, "walk")
		press(a, "queue")
		press(b, "queue")
		e:run(2)
		has(a, "Раунд 1")
		has(b, "Round 1")
		press(w, "guess-1")
		write(a, "ледяной рыцарь с мечом")
		e:run(1)
		has(a, "Промпт сдан")
		write(b, "fire dragon with laser")
		local rounds = 0
		local over = e:run(200, function()
			for _, c in { a, b } do
				local box = Stage.button(c, "prompt")
				if box and Stage.button(c, "leave") then
					rounds += 1
					write(c, if c == a then "гигантский робот" else "giant shark king")
				end
			end
			return texts(a):find("Счёт", 1, true) ~= nil and texts(b):find("Score", 1, true) ~= nil
		end)
		t.truthy(over, texts(a) .. " // " .. texts(b))
		t.truthy(rounds >= 2, "второй раунд был")
		clean(e)
	end)
end
