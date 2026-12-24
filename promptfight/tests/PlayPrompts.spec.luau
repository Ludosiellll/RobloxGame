--!strict
local Kit = require("./PlayKit") :: any
local Stage = require("./Stage") :: any

return function(t: any)
	local k = Kit(t)
	local clean, has, press, enter = k.clean, k.has, k.press, k.enter
	t.test("лишние слова, плохие слова и пустота не проходят", function()
		local e = Stage.new({ published = true })
		local c = enter(e, { name = "Den", locale = "ru-ru" })
		c:type(Stage.button(c, "prompt"), "раз два три четыре")
		has(c, "Контекст переполнен, убери слов: 1")
		-- сервер проверяет сам, что бы ни прислал клиент
		c.world.playerGui.proxy.Parent.Parent.Parent.ReplicatedStorage.Net.Do:FireServer("make", "раз два три четыре", false)
		e:run(2)
		has(c, "Контекст переполнен, убери слов: 1")
		c:type(Stage.button(c, "prompt"), "badword cat")
		press(c, "send")
		e:run(1.5)
		has(c, "Roblox не пропустил этот промпт. Напиши иначе.")
		t.truthy(Stage.button(c, "prompt"), "вернулись к промпту")
		clean(e)
	end)
end
