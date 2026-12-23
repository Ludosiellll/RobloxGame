--!strict
-- Громкая часть на экране: по воде видно, где морж, куда плывёт и куда ударил, и всё это без новых тел на ходу.
local StageKit = require("./StageKit") :: any
local Engine = require("./engine/Engine") :: any
local Geo = require("../src/shared/core/Geo") :: any
local Water = require("../src/shared/core/Water") :: any
local Config = require("../src/shared/core/Config") :: any

-- Громкая часть с водой в рост: приставка to к часам прилива.
local function flood(o: any): any
	local s = StageKit.stage(o)
	s.till("тихо", 30, function()
		return s.run.w.phase == "quiet"
	end)
	s.run.w.loudReason = "gong"
	s.till("громко", 10, function()
		return s.run.w.phase == "loud"
	end)
	local w = s.run.w
	w.water.start -= 60
	-- человек на галерее: морж его не бьёт, пока проверка сама не решит
	s.put(1, 27, 17, -18)
	s.e:run(3)
	return s
end

-- Морж делает только то, что велит проверка: шаг правил для него выключен.
local function hold(s: any): any
	local Storm = s.e.server.modules[s.e.server:resolve("@game/ReplicatedStorage/Shared/core/Storm")].value
	local h = s.run.w.host
	Storm.step = function() end
	h.attack, h.why, h.target = nil, nil, nil
	h.act, h.start = "swim", s.e:serverTime()
	return h
end

local function swim(s: any, h: any, seconds: number, speed: number)
	local fx, fz = Geo.forward(h.yaw)
	local steps = math.round(seconds * 30)
	for _ = 1, steps do
		h.x += fx * speed / 30
		h.z += fz * speed / 30
		h.speed = speed
		s.e:run(1 / 30)
	end
end

local function group(s: any, name: string): any
	return (s.folder("Surge").proxy :: any):FindFirstChild(name)
end

-- Самая высокая точка видимых тел и их середина.
local function top(model: any): (number, any)
	local best, sum, n = -1000, Engine.Data.Vector3.new(0, 0, 0), 0
	if model then
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 0.9 and d.Position.Y > -60 then
				best = math.max(best, d.Position.Y + d.Size.Y / 2)
				sum += d.Position
				n += 1
			end
		end
	end
	return best, if n > 0 then sum / n else nil
end

return function(t: any)
	t.test("a swimming walrus pushes a wave in front and leaves a wake behind, a resting one does not", function()
		local s = flood({})
		local h = hold(s)
		h.x, h.z, h.yaw, h.speed = -16, 12, Geo.yawTo(1, 0), 0
		s.e:run(1.5)
		local level = Water.level(s.run.w.water, s.e:serverTime())
		local still = top(group(s, "Bow"))
		t.truthy(still < level + 0.2, `стоит: волна утоплена ({still}, вода {level})`)
		local made = StageKit.made(s.clients[1].world, function()
			swim(s, h, 1.8, 12)
		end)
		t.eq(made, 0, "новых тел на ходу")
		local high, at = top(group(s, "Bow"))
		t.truthy(high > level + 0.8 and high < level + 5, `плывёт: гребень {high}, вода {level}`)
		t.truthy(at.X > h.x + 1, `волна перед ним: {at}, морж {h.x}`)
		local _, back = top(group(s, "Wake"))
		t.truthy(back and back.X < h.x - 4, `след позади: {back}, морж {h.x}`)
		s.clean()
	end)

	t.test("the ram drives a growing wave, and the wall answers with a splash that covers the walrus", function()
		local s = flood({})
		local h = hold(s)
		h.x, h.z, h.yaw, h.speed = -14, 14, Geo.yawTo(1, 0), 0
		s.e:run(1)
		local now = s.e:serverTime()
		local level = Water.level(s.run.w.water, now)
		h.act, h.start = "ram", now
		h.attack = { kind = "ram", x = h.x, z = h.z, yaw = h.yaw, start = now, hit = now + 0.6, seq = 700, len = 36, latencyMax = 0 }
		s.e:run(0.6)
		swim(s, h, 0.25, Config.attack.ram.speed)
		local early = top(group(s, "Bow"))
		swim(s, h, 0.55, Config.attack.ram.speed)
		local late, at = top(group(s, "Bow"))
		t.truthy(late > early + 0.5, `волна растёт: {early} → {late}`)
		t.truthy(late > level + 3, `в конце высокая: {late}, вода {level}`)
		-- брызги с обоих плеч
		local left, right = 0, 0
		for _, d in (s.folder("Bits").proxy :: any):GetChildren() do
			if d.Position.Y > level - 3 and math.abs(d.Position.X - h.x) < 14 then
				if d.Position.Z > h.z + 1.5 then
					right += 1
				elseif d.Position.Z < h.z - 1.5 then
					left += 1
				end
			end
		end
		t.truthy(left > 4 and right > 4, `брызги слева {left}, справа {right}`)
		-- удар о стену
		h.attack, h.speed = nil, 0
		h.act, h.why, h.start = "stun", "wall", s.e:serverTime()
		h.finish = s.e:serverTime() + 2
		local seen = false
		s.till("морж оглушён у клиента", 1, function()
			local burst = group(s, "Crash")
			seen = top(burst) > level + 4
			return seen
		end)
		local _, middle = top(group(s, "Crash"))
		t.truthy(math.abs(middle.X - h.x) < 9 and math.abs(middle.Z - h.z) < 4, `всплеск на морже: {middle}`)
		s.e:run(1.6)
		t.truthy(top(group(s, "Crash")) < level + 0.5, "опал")
		s.clean()
	end)

	t.test("the belly slam throws up a column of water", function()
		local s = flood({})
		local h = hold(s)
		h.x, h.z, h.yaw, h.speed = 0, 6, 0, 0
		s.e:run(0.6)
		local level = Water.level(s.run.w.water, s.e:serverTime())
		table.insert(s.run.w.events, { k = "boom", at = s.e:serverTime(), kind = "slam", x = h.x, z = h.z })
		local best = -100
		for _ = 1, 20 do
			s.e:run(1 / 30)
			best = math.max(best, (top(group(s, "Column"))))
		end
		t.truthy(best > level + 9, `столб {best}, вода {level}`)
		s.e:run(1.5)
		t.truthy(top(group(s, "Column")) < level, "упал")
		s.clean()
	end)

	t.test("the water line is drawn on the walls, not across the doors, and leaves what has drowned", function()
		local s = flood({})
		local level = Water.level(s.run.w.water, s.e:serverTime())
		local walls, across, drowned = 0, 0, 0
		for _, d in (s.folder("Water").proxy :: any):GetDescendants() do
			local p = if d:IsA("BasePart") then d.Position else Engine.Data.Vector3.new(0, -100, 0)
			if d.Name == "line" and p.Y > -60 then
				t.truthy(math.abs(p.Y - level) < 0.9, `кайма на {p.Y}, вода {level}`)
				t.truthy(d.Size.Y >= 0.4, "кайма видна сбоку")
				walls += 1
				-- главный проём: x −8…8 на z = 24
				if level < 12 and math.abs(p.Z - 23) < 1.5 and math.abs(p.X) < 4 then
					across += 1
				end
			elseif d.Name == "collar" and p.Y > -60 and math.abs(p.X - 0) < 4 and math.abs(p.Z + 4) < 3 and level > 9 then
				drowned += 1
			end
		end
		t.truthy(walls > 20, `линий {walls}`)
		t.eq(across, 0, "кайма поперёк ворот")
		t.eq(drowned, 0, "пена вокруг утонувшего стола")
		s.clean()
	end)
end
