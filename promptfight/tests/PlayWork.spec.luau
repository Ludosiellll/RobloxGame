--!strict
local Kit = require("./PlayKit") :: any
local Stage = require("./Stage") :: any

return function(t: any)
	local k = Kit(t)
	local clean, texts, has, press, write, enter = k.clean, k.texts, k.has, k.press, k.write, k.enter
	t.test("заказ: шлепки проверяет сервер", function()
		local e = Stage.new({ published = true })
		local c = enter(e, { name = "Den", locale = "ru-ru" })
		write(c, "огненный дракон")
		t.truthy(e:run(90, function() return Stage.button(c, "lab") ~= nil end))
		press(c, "lab")
		e:run(0.5)
		local before = 60
		press(c, "work")
		e:run(1)
		has(c, "убито: 0")
		local n = 0
		local done = e:run(60, function()
			n += 1
			if n % 12 == 0 then
				for _, key in { "Q", "E", "T", "U", "O", "A", "D", "G", "J", "L", "Z", "C", "B", "M" } do
					local Enum = c.world.env and c.world.env.Enum or nil
					c:tap(((Stage.Enum or Enum) :: any).KeyCode[key])
				end
			end
			local a = Stage.button(c, "answer-1")
			if a then
				c:click(a)
			end
			return texts(c):find("Заказ сдан", 1, true) ~= nil
		end)
		t.truthy(done, texts(c))
		t.truthy(not texts(c):find("Багов убито 0", 1, true), texts(c))
		clean(e)
	end)
end
