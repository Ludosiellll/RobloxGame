--!strict
-- Звук: у каждого имени есть номер из магазина и замена из файлов клиента. Послушать здесь нечем, проверяем, что и когда включается.
local StageKit = require("./StageKit") :: any

local function playing(s: any, at: any?): { [string]: boolean }
	local out: { [string]: boolean } = {}
	for d in s.clients[1].world.playing do
		if d.props.Playing and (d.props.Volume or 0.5) > 0.02 then
			out[d.props.SoundId] = true
		end
	end
	return out
end

local function quiet(s: any)
	s.till("тихо", 30, function()
		return s.run.w.phase == "quiet"
	end)
end

return function(t: any)
	t.test("every sound has a sane slot and a stand-in", function()
		StageKit.alone([[
			local Sound = require(script.Parent.Sound)
			local seen = 0
			for name, slot in Sound.slots do
				seen += 1
				assert(slot.id:match("^rbxassetid://%d+$"), name .. ": id " .. slot.id)
				assert(slot.volume > 0 and slot.volume <= 10, name .. ": громкость")
				assert(slot.from >= 0 and slot.from < 6, name .. ": начало")
				assert(slot.length == nil or slot.length > 0, name .. ": длина")
				-- музыке и фону замены нет: без них просто тише
				assert(Sound.voices[name] or Sound.loops[name] ~= nil, name .. ": нет замены")
			end
			assert(seen >= 35, "звуков " .. seen)
		]])
	end)

	t.test("quiet part has its music, the sea outside and the sound of each chore; the loud part drops them", function()
		local s = StageKit.stage({})
		quiet(s)
		local slots: any = nil
		do
			local w = s.clients[1].world
			for d, m in w.modules do
				if d.name == "Sound" then
					slots = m.value.slots
				end
			end
		end
		s.run.w.finish += 600 -- дела выпадают в случайном порядке, а услышать надо все
		s.e:run(3)
		local on = playing(s)
		t.truthy(on[slots.musicQuiet.id], "музыка тихой части")
		t.truthy(on[slots.house.id], "шум дома")
		t.truthy(not on[slots.musicLoud.id], "погони ещё нет")
		local h = s.run.w.host
		for _, x in { { "soup", "stir" }, { "clock", "clock" }, { "accordion", "accordion" }, { "telescope", "telescope" } } do
			s.till("дело " .. x[1], 90, function()
				return h.act == "chore" and h.chore == x[1]
			end)
			s.e:run(0.5)
			t.truthy(playing(s)[slots[x[2]].id], `дело {x[1]} слышно`)
			s.till("дело кончилось", 30, function()
				return h.act ~= "chore"
			end)
			s.e:run(1)
			t.truthy(not playing(s)[slots[x[2]].id], `после дела {x[1]} тихо`)
		end
		s.clean()
	end)

	t.test("when the store gives nothing, the client's own files take over", function()
		local s = StageKit.stage({ soundsFail = true })
		quiet(s)
		s.e:run(2)
		table.clear(s.e.sounds)
		s.run.w.events[#s.run.w.events + 1] = { k = "alarm", at = s.e:serverTime(), id = 1 }
		s.run.w.events[#s.run.w.events + 1] = { k = "yawn", at = s.e:serverTime(), finish = s.e:serverTime() + 1 }
		s.e:run(1.5)
		local count = 0
		for id in s.e.sounds do
			count += 1
			t.truthy(id:find("rbxasset://", 1, true) == 1, `играет {id}`)
		end
		t.truthy(count >= 2, `файлов сыграло {count}`)
	end)
end
