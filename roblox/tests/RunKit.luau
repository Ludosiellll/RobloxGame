--!strict
-- Подставные игроки для проверок захода: стоят там, куда их поставили, и слушаются переносов.
local Layout = require("../src/shared/core/Layout")
local Run = require("../src/shared/core/Run")

local RunKit: any = {}
RunKit.__index = RunKit

local DT = 1 / 20

function RunKit.new(o: any): any
	local players = {}
	for i = 1, o.n or 1 do
		table.insert(players, { id = i, name = `p{i}`, newcomer = o.newcomer == true, unlocked = if o.each then o.each[i] else nil })
	end
	local now = 1.7e9
	local run = Run.new({ now = now, seed = o.seed or 1, level = o.level or 1, players = players, again = o.again == true, test = o.test, unlocked = o.unlocked })
	local self: any = setmetatable({ run = run, w = (run :: any).w, now = now, at = {}, events = {}, still = {}, onStep = function() end }, RunKit)
	for i = 1, #players do
		self.at[i] = { x = 0, y = 0, z = 30, ping = 0 }
	end
	self:collect()
	return self
end

function RunKit.collect(self: any)
	for _, e in self.run:drain() do
		table.insert(self.events, e)
		if e.k == "move" and self.at[e.id] then
			local p = self.at[e.id]
			p.x, p.y, p.z = e.x, e.y, e.z
		elseif e.k == "swing" then
			local p = self.at[e.id]
			p.x, p.y, p.z = e.x, e.y, e.z
		end
	end
end

function RunKit.tick(self: any)
	self.now += DT
	self.onStep(DT)
	-- в проверках люди подолгу стоят, но не спят: замерший — только тот, кого назвали в still
	for id, p in self.w.players do
		if not self.still[id] then
			p.activeAt = self.now
		end
	end
	self.run:step(self.now, self.at)
	self:collect()
end

function RunKit.step(self: any, seconds: number)
	for _ = 1, math.round(seconds / DT) do
		self:tick()
	end
end

-- Крутит время, пока условие не выполнится. Ошибка, если не дождались.
function RunKit.till(self: any, what: string, limit: number, fn: () -> any): number
	local from = self.now
	while not fn() do
		if self.now - from > limit then
			error(`did not happen in {limit} s: {what} (phase {self.w.phase}, host {self.w.host.act})`, 2)
		end
		self:tick()
	end
	return self.now - from
end

function RunKit.phase(self: any, name: string, limit: number?): number
	return self:till(`phase {name}`, limit or 200, function()
		return self.w.phase == name
	end)
end

function RunKit.put(self: any, id: number, x: number, y: number, z: number)
	local p = self.at[id]
	p.x, p.y, p.z = x, y, z
	self:tick()
end

function RunKit.press(self: any, id: number, action: string, arg: any): boolean
	local ok = self.run:press(self.now, id, action, arg)
	self:collect()
	return ok
end

-- Ставит игрока к вещи и берёт её.
function RunKit.take(self: any, id: number, item: string): boolean
	local it = self.w.items[item]
	self:put(id, it.x, it.y, it.z)
	return self:press(id, "take", item)
end

-- Морж застывает за бесконечным делом и смотрит, куда сказано.
function RunKit.pin(self: any, x: number, z: number, yaw: number)
	local h = self.w.host
	h.x, h.z, h.yaw = x, z, yaw
	h.act, h.chore, h.start, h.finish = "chore", "clock", self.now, self.now + 1e6
	h.path, h.target, h.quietUntil = {}, nil, 0
end

function RunKit.count(self: any, k: string, match: any?): number
	local n = 0
	for _, e in self.events do
		if e.k == k then
			local ok = true
			if match then
				for f, v in match do
					ok = ok and e[f] == v
				end
			end
			n += if ok then 1 else 0
		end
	end
	return n
end

function RunKit.last(self: any, k: string): any
	for i = #self.events, 1, -1 do
		if self.events[i].k == k then
			return self.events[i]
		end
	end
	return nil
end

-- Сразу в громкую часть: гонгом или, в команде, двумя ударами.
function RunKit.loud(self: any)
	self:phase("quiet")
	for id in self.at do
		self:put(id, Layout.spots.gong.x, 0, Layout.spots.gong.z)
	end
	for id in self.at do
		self:press(id, "gong")
	end
	self:tick()
	assert(self.w.phase == "loud", "gong did not start the loud part")
end

-- Морж спит: для проверок воды, колеса и ванны.
function RunKit.calm(self: any)
	self.w.host.nextAttack = math.huge
	self.w.host.raged = true
end

function RunKit.view(self: any, id: number): any
	return self.run:snapshot().players[tostring(id)]
end

return RunKit
