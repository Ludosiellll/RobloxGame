--!strict
local Kit = require("./PlayKit") :: any
local Stage = require("./Stage") :: any

return function(t: any)
	local k = Kit(t)
	local clean, texts, write, enter = k.clean, k.texts, k.write, k.enter
	t.test("английский экран без русских букв", function()
		local e = Stage.new({ published = true })
		local c = enter(e, { name = "Ann", locale = "en-us" }, "claw")
		t.truthy(not texts(c):find("[\208\209]"), texts(c))
		write(c, "ice knight")
		t.truthy(e:run(90, function() return Stage.button(c, "lab") ~= nil end))
		t.truthy(not texts(c):find("[\208\209]"), texts(c))
		clean(e)
	end)
end
