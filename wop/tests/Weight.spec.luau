--!strict
-- Вес бойца (client/Fight/Weight): большой медленнее, раньше замахивается, сильнее трясёт пол, хуже отскакивает; у каждой повадки свой шаг.
local Passport = require("../src/shared/core/Passport") :: any
local Weight = require("../src/client/Fight/Weight") :: any

return function(t: any)
	t.test("вес растёт от роста, ширины и повадки", function()
		local small, plain, huge = Weight.of("small", "cute", 0.7, 1.4), Weight.of("normal", "boxer", 1, 1.7), Weight.of("huge", "brute", 1.5, 2.6)
		t.truthy(small < plain and plain < huge, `{small} {plain} {huge}`)
		t.truthy(Weight.of("normal", "boxer", 1, 2.6) > plain, "ширина не в счёт")
		t.truthy(Weight.of("normal", "brute", 1, 1.7) > Weight.of("normal", "mage", 1, 1.7), "повадка не в счёт")
		t.eq(Weight.of(nil, nil, 1, 1.7), 1)
	end)
	t.test("от веса меняются шаг, замах, дрожь пола и отскок, но в разумных пределах", function()
		local last = nil
		for i = 4, 30 do
			local m = i / 10
			local now = { Weight.pace(m), Weight.wind(m), -Weight.quake(m), Weight.bounce(m) }
			for k, x in now do
				t.truthy(not last or x <= last[k], `вес {m}, свойство {k}`)
			end
			last = now
			t.truthy(now[1] >= 0.6 and now[1] <= 1.3 and now[2] >= 0.7 and now[2] <= 1.25, `вес {m}: {now[1]} {now[2]}`)
		end
		t.eq(Weight.quake(0.9), 0)
		t.truthy(Weight.push(2.6, 0.6) > 1.5 and Weight.push(0.6, 2.6) <= 0.5, "отдача")
	end)
	t.test("у каждой повадки есть свой шаг", function()
		for _, way in Passport.WAYS do
			t.truthy(Weight.steps[way], way)
		end
		local up, turns, mark = Weight.step("ninja", 2, 1)
		t.truthy(up < 2 and turns == 1 and mark == "vanish")
		up, turns = Weight.step("acrobat", 2, 0)
		t.truthy(up > 2 and turns >= 1)
		up, turns = Weight.step(nil, 2, 1)
		t.eq({ up, turns }, { 2, 1 })
	end)
end
