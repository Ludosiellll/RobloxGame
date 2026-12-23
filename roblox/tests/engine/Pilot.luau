--!strict
-- Игрок-автомат для проверки целой игры: видит только то, что пришло его клиенту, ходит стиком и жмёт одну кнопку.
-- Пока у клиента нет своего Input, нажатия уходят прямо в канал Press.
--   Pilot.new(engine, client, { quiet = "loot" | "heart" | "gong" | "lead" | "help" | "idle", loud = "win" | "feed" | "idle", loot = 2, again = true })
local Codec = require("../../src/shared/core/Codec") :: any
local Config = require("../../src/shared/core/Config") :: any
local Data = require("./Data") :: any
local Gui = require("./Gui") :: any
local Geo = require("../../src/shared/core/Geo") :: any
local Hold = require("../../src/shared/core/Hold") :: any
local Layout = require("../../src/shared/core/Layout") :: any
local Offer = require("../../src/shared/core/Offer") :: any
local Water = require("../../src/shared/core/Water") :: any

local Pilot: any = {}
Pilot.__index = Pilot

local setmetatable: any = setmetatable
local v3 = Data.v3
local ZERO = Data.Vector3.zero
local KeyCode = Data.Enum.KeyCode
local S, G = Layout.spots, Layout.gallery
local HOLD_KEY: any = { wheel = true, row = true, struggle = true, cut = true }
local ALWAYS: any = { polite = true, struggle = true, row = true, pearl = true, cut = true }

export type Plan = {
	quiet: string?,
	loud: string?,
	loot: number?, -- сколько вещей снести в тихой части
	item: string?, -- какую большую вещь несёт lead; help берётся за неё вторым
	again: boolean?,
	favour: boolean?, -- исполняет просьбы хозяина
	wheel: boolean?, -- крутит колесо; остальные ждут у ванны
	level: number?,
}

---------------------------------------------------------------- дорога по полу: поле расстояний от цели

local X0, X1, Z0, Z1 = -57, 57, -49, 60
local W = X1 - X0 + 1
local PAD = 1.4
local closed: { [number]: boolean } = {}
do
	local function block(b: any)
		for x = math.max(X0, math.ceil(b.x - b.sx / 2 - PAD)), math.min(X1, math.floor(b.x + b.sx / 2 + PAD)) do
			for z = math.max(Z0, math.ceil(b.z - b.sz / 2 - PAD)), math.min(Z1, math.floor(b.z + b.sz / 2 + PAD)) do
				closed[(z - Z0) * W + x - X0] = true
			end
		end
	end
	for _, list in { Layout.walls, Layout.furniture } do
		for _, b in list do
			if b.y0 < 5.5 then
				block(b)
			end
		end
	end
	for _, s in G.stairs do
		block({ x = (s.x0 + s.x1) / 2, z = (3 + s.zBottom) / 2, sx = s.x1 - s.x0 - 1, sz = s.zBottom - 3 })
	end
	block({ x = 0, z = 17, sx = Config.tub.width, sz = Config.tub.length })
	for x = X0, X1 do
		for z = 24, Z1 do
			if math.abs(x) > 6.5 then
				closed[(z - Z0) * W + x - X0] = true
			end
		end
	end
end

local fields: { [number]: { [number]: number } } = {}
local function field(gx: number, gz: number): { [number]: number }
	local cx, cz = math.clamp(math.round(gx), X0, X1), math.clamp(math.round(gz), Z0, Z1)
	local start = (cz - Z0) * W + cx - X0
	local f = fields[start]
	if f then
		return f
	end
	f = { [start] = 0 }
	fields[start] = f
	local list, head = { start }, 1
	-- цель может стоять в закрытом месте: пускаем до ближайших свободных клеток
	while head <= #list do
		local at = list[head]
		head += 1
		local d = f[at] + 1
		local x, z = at % W, at // W
		for i = 1, 4 do
			local nx, nz = x + (if i == 1 then 1 elseif i == 2 then -1 else 0), z + (if i == 3 then 1 elseif i == 4 then -1 else 0)
			local n = nz * W + nx
			if nx >= 0 and nx < W and nz >= 0 and nz <= Z1 - Z0 and f[n] == nil and (not closed[n] or (closed[at] and d < 9)) then
				f[n] = d
				table.insert(list, n)
			end
		end
	end
	return f
end

local function open(ax: number, az: number, bx: number, bz: number): boolean
	local n = math.ceil(math.max(math.abs(bx - ax), math.abs(bz - az)) * 2)
	for i = 1, n do
		local x, z = math.round(ax + (bx - ax) * i / n), math.round(az + (bz - az) * i / n)
		if closed[(z - Z0) * W + x - X0] then
			return false
		end
	end
	return true
end

-- Ближайшая точка, куда идти прямо, чтобы прийти к цели.
local function floorStep(x: number, z: number, gx: number, gz: number): (number, number)
	if open(x, z, gx, gz) then
		return gx, gz
	end
	local f = field(gx, gz)
	local cx, cz = math.clamp(math.round(x), X0, X1), math.clamp(math.round(z), Z0, Z1)
	local best, bx, bz = math.huge, gx, gz
	-- если сам в закрытой клетке, выходим к ближайшей открытой
	for r = 0, 8 do
		for dx = -r, r do
			for dz = -r, r do
				local d = f[(cz + dz - Z0) * W + cx + dx - X0]
				if d and not closed[(cz + dz - Z0) * W + cx + dx - X0] and math.max(math.abs(dx), math.abs(dz)) == r and d < best then
					best, bx, bz = d, cx + dx, cz + dz
				end
			end
		end
		if best < math.huge then
			break
		end
	end
	local tx, tz = bx, bz
	for _ = 1, 14 do
		local at = (bz - Z0) * W + bx - X0
		local d = f[at]
		if not d or d == 0 then
			break
		end
		for i = 1, 4 do
			local nx, nz = bx + (if i == 1 then 1 elseif i == 2 then -1 else 0), bz + (if i == 3 then 1 elseif i == 4 then -1 else 0)
			local nd = f[(nz - Z0) * W + nx - X0]
			if nd and nd < d and nx >= X0 and nx <= X1 then
				bx, bz = nx, nz
				break
			end
		end
		if open(x, z, bx, bz) then
			tx, tz = bx, bz
		end
	end
	return tx, tz
end

--------------------------------------------------------------------------------

function Pilot.new(engine: any, client: any, plan: Plan): any
	local self: any = setmetatable({
		engine = engine,
		client = client,
		plan = plan,
		id = tostring(client.player.props.UserId),
		snap = {},
		pose = nil,
		put = 0,
		pressedAt = {},
		keys = {},
		jumpUntil = 0,
		stuckAt = 0,
		stuckX = 0,
		stuckZ = 0,
		events = {}, -- что было: { k → сколько }
		said = {}, -- нажатые действия
	}, Pilot)
	client.onRemote = function(name: string, a: any)
		if name == "State" then
			for section, value in a do
				self.snap[section] = if value == false then nil else value
			end
		elseif name == "Pose" then
			self.pose = Codec.unpack(a)
		elseif name == "Events" then
			for _, e in a do
				self.events[e.k] = (self.events[e.k] or 0) + 1
				if tostring(e.id) == self.id then
					self.events["my " .. e.k] = (self.events["my " .. e.k] or 0) + 1
				end
			end
		end
	end
	client.pilot = self
	engine.onRender = function(c: any)
		if c.pilot then
			c.pilot:frame()
		end
	end
	return self
end

local function moduleOf(world: any, name: string): any
	for d, m in world.modules do
		if d.name == name and m.state == "ready" and d.source then
			return m.value
		end
	end
	return nil
end

function Pilot.key(self: any, code: any, down: boolean)
	if (self.keys[code] == true) ~= down then
		self.keys[code] = down or nil
		self.client:key(code, down)
	end
end

-- Большая кнопка: E, X на геймпаде или палец на экране.
function Pilot.button(self: any, down: boolean)
	if self.buttonDown == down then
		return
	end
	self.buttonDown = down
	local device = self.client.device
	if not device.touch then
		self.client:key(if device.gamepad then KeyCode.ButtonX else KeyCode.E, down)
		return
	end
	if down then
		local hit = (moduleOf(self.client.world, "Button") :: any).hits()
		if not hit or not Gui.shown(hit._) then
			self.buttonDown = false
			return
		end
		self.finger = self.client:touch(hit._)
	elseif self.finger then
		self.client:lift(self.finger)
		self.finger = nil
	end
end

function Pilot.press(self: any, action: string, arg: any)
	local now = self.engine.t
	local real = moduleOf(self.client.world, "Input") ~= nil
	local held = HOLD_KEY[action] == true
	if real then
		if held then
			self:button(true)
			self.holdUntil = now + 0.3
		elseif now - (self.pressedAt[action] or -9) > 0.5 then
			self.pressedAt[action] = now
			self.said[action] = (self.said[action] or 0) + 1
			self:button(false)
			self:button(true)
			self.holdUntil = now + 0.05
		end
		return
	end
	if now - (self.pressedAt[action] or -9) > (if held then 0.2 else 0.5) then
		self.pressedAt[action] = now
		self.said[action] = (self.said[action] or 0) + 1
		self.client.world.services.ReplicatedStorage.proxy.Net.Press:FireServer(action, if action == "wheel" then true else arg)
	end
end

function Pilot.jump(self: any)
	self.jumpUntil = self.engine.t + 0.12
end

function Pilot.go(self: any, dx: number, dz: number)
	local len = math.sqrt(dx * dx + dz * dz)
	self.client:walk(if len < 0.3 then ZERO else v3(dx / len, 0, dz / len))
	-- упёрся: прыжок обычно помогает
	local now = self.engine.t
	if len < 0.3 or Geo.distance(self.x, self.z, self.stuckX, self.stuckZ) > 2 then
		self.stuckAt, self.stuckX, self.stuckZ = now, self.x, self.z
	elseif now - self.stuckAt > 0.7 then
		self.stuckAt = now
		self:jump()
	end
end

-- Идти к точке. up — цель на галерее.
function Pilot.goto(self: any, gx: number, gz: number, up: boolean?, near: number?)
	local x, z, feet = self.x, self.z, self.feet
	if Geo.distance(x, z, gx, gz) <= (near or 0.5) and (not up or feet > G.top - 2) then
		self:go(0, 0)
		return
	end
	local side = if x < 0 then -1 else 1
	local onStairs = feet > 0.7 and math.abs(x) > 25.5 and z > -1 and z < 24
	if up then
		if feet > G.top - 2 and z < 0.5 then
			-- по галерее: сначала к северной стене, потом вдоль неё
			if z > -18 and math.abs(x) > 23 then
				self:go(28 * side - x, -20 - z)
			else
				self:go(gx - x, math.clamp(gz, -22, -18) - z)
			end
		elseif onStairs or (math.abs(x) > 27 and z > 20 and z < 24) then
			self:go((29 * side - x) * 0.5, -6)
		else
			local tx, tz = floorStep(x, z, 24 * side, 21.5)
			if Geo.distance(x, z, 24 * side, 21.5) < 1.2 or (math.abs(x) > 23.5 and z > 19.5 and z < 24) then
				tx, tz = 29 * side, 22
			end
			self:go(tx - x, tz - z)
		end
		return
	end
	if feet > G.bottom and z < 0 and z > -25 and math.abs(x) < 33 then
		-- с галереи вниз — через перила
		if math.abs(x) < 23 then
			self:go(0, 1)
			if z > -18.5 then
				self:jump()
			end
		else
			self:go(-side, 0)
			if math.abs(x) < 26.5 then
				self:jump()
			end
		end
		return
	end
	if z > 60 or gz > 58 or self.feet > 5.5 then
		-- снаружи и на плаву выше мебели — прямо, но стены остаются
		local tx, tz = floorStep(x, math.min(z, 60), gx, math.min(gz, 58))
		self:go(tx - x, (if gz > 58 and z > 25 then gz else tz) - z)
		return
	end
	local tx, tz = floorStep(x, z, gx, gz)
	self:go(tx - x, tz - z)
end

------------------------------------------------------------------ дорога внутри моржа

local HOP: any = { [1] = 2, [2] = 4 } -- бочка посередине каждого разрыва
function Pilot.hold(self: any, goalX: number, goalS: number, now: number): string?
	local H = Layout.hold
	local x, s = self.x - H.origin.x, self.z - H.origin.z
	local dir = if goalS > s then 1 else -1
	local at = Hold.platformAt(s)
	if at and goalS >= H.platforms[at][1] and goalS <= H.platforms[at][2] then
		-- сундук и колокол твёрдые: вплотную не подойти, хватает двух шагов
		local near = Geo.distance(x, s, goalX, goalS) < 2
		self:go(if near then 0 else goalX - x, if near then 0 else goalS - s)
		return nil
	end
	local gap: number
	if at then
		gap = if dir > 0 then at else at - 1
		local edge = if dir > 0 then H.platforms[at][2] else H.platforms[at][1]
		if gap == 3 then
			self:go(-x, edge - dir * 1.5 - s)
			return if self.grounded and math.abs(edge - s) < 4 then "swing" else nil
		end
		local b = Hold.barrel(HOP[gap], now + 0.45)
		local bx, bs = b.x - H.origin.x, b.z - H.origin.z
		local wait = edge - dir * 1
		if math.abs(s - wait) > 0.8 then
			self:go(math.clamp(bx, -5, 5) - x, wait - s)
		elseif math.abs(bx - x) < 2.2 then
			self:go(bx - x, bs - s)
			self:jump()
		else
			self:go(bx - x, wait - s)
		end
		return nil
	end
	-- над водой: к бочке, а с неё сразу на берег
	gap = if s < 30 then 1 elseif s < 60 then 2 else 3
	local b = Hold.barrel(HOP[gap] or 4, now + 0.1)
	local bx, bs = b.x - H.origin.x, b.z - H.origin.z
	local land = if dir > 0 then H.platforms[gap + 1][1] + 1.5 else H.platforms[gap][2] - 1.5
	if self.feet > -0.5 and self.grounded then
		self:go(0, land - s)
		self:jump()
		self.leaving = now + 0.7
	elseif (self.leaving or 0) > now or (bs - s) * dir < -0.6 then
		self:go(0, land - s)
	else
		self:go(bx - x, bs - s)
	end
	return nil
end

---------------------------------------------------------------------------- решения

local function pick(s: any, x: number, z: number, big: boolean): (string?, any)
	local best, item, bestD = nil, nil, math.huge
	for _, it in Layout.items do
		local view = s.items[it.id]
		if view and (view.state == "shelf" or view.state == "floor" or view.state == "float") and (big or it.size ~= "large") then
			local d = Geo.distance(x, z, view.x, view.z)
			if d < bestD then
				best, item, bestD = it.id, view, d
			end
		end
	end
	return best, item
end

function Pilot.dodge(self: any, s: any, now: number): boolean
	local a = s.host.attack
	if not a or now > a.hit + 0.1 or self.feet > 12 then
		return false
	end
	local dx, dz = self.x - a.x, self.z - a.z
	if a.kind == "slam" then
		local d = math.max(0.1, math.sqrt(dx * dx + dz * dz))
		if d < Config.attack.slam.radius + 3 then
			self:goto(self.x + dx / d * 6, self.z + dz / d * 6)
			return true
		end
		return false
	end
	local fx, fz = Geo.forward(a.yaw)
	local along, across = dx * fx + dz * fz, dx * fz - dz * fx
	local width = if a.kind == "rope" then Config.attack.rope.width else Config.attack.ram.width
	if along > -3 and along < 48 and math.abs(across) < width / 2 + 2 then
		local k = if across >= 0 then 1 else -1
		self:goto(self.x + fz * k * 6, self.z - fx * k * 6)
		return true
	end
	return false
end

-- Возвращает действие, которое сейчас хочется нажать.
function Pilot.quiet(self: any, s: any, me: any, now: number): string?
	local plan = self.plan
	local kind = plan.quiet or "gong"
	local host = self.pose
	if kind == "idle" then
		self:go(0, 0)
		return nil
	end
	local lead: any = nil
	local big = plan.item and s.items[plan.item]
	if kind == "help" and big and big.by then
		lead = self.others[tostring(big.by)]
	end
	if lead then
		-- и берётся, и потом идёт следом за первым
		self:goto(lead.x, lead.z, false, 4)
		return "help"
	end
	if me.holds == "favour" and host then
		self:goto(host.x, host.z, false, Config.favour.range - 2.5)
		return "serve"
	end
	local f = s.favour
	if plan.favour and f and f.state == "wait" and me.holds == nil then
		self:goto(f.x, f.z, false, 3)
		return "fetch"
	end
	if me.holds and me.holds ~= "tea" then
		if kind == "lead" and not me.helper then
			self:go(0, 0) -- один такую не унесёт: ждём второго
			return nil
		end
		self:goto(0, 17, false, Config.quiet.depositRange - 1.5)
		return "put"
	end
	if big and big.state ~= "tub" then
		if kind == "lead" and big.state ~= "locked" then
			self:goto(big.x, big.z, false, 3)
			return "take"
		end
		self:goto(-8, 10)
		return nil
	end
	if kind == "heart" and s.items.heart.state == "chest" and host then
		if me.holds == "tea" then
			self:goto(host.x, host.z, false, Config.tea.giveRange - 2.5)
			return "give"
		elseif s.tea.state == "ready" then
			self:goto(5, 3.5)
			return "tea"
		elseif s.host.act == "yawn" or s.host.act == "sip" then
			self:goto(13, -5, false, 1)
			return "dive"
		end
		-- пока чая нет, ждём сбоку от двери
		self:goto(-8, 10)
		return nil
	end
	if kind ~= "gong" and self.put < (plan.loot or 2) and s.run.finish - now > 25 then
		local id, item = pick(s, self.x, self.z, false)
		if id then
			self:goto(item.x, item.z, false, 3)
			return "take"
		end
	end
	self:goto(S.gong.x, S.gong.z + 2, false, 2)
	return "gong"
end

function Pilot.loud(self: any, s: any, me: any, now: number): string?
	local plan = self.plan
	local kind = plan.loud or "win"
	if kind == "idle" then
		self:go(0, 0)
		return nil
	end
	if kind == "feed" then
		if self.pose and self.feet < 12 then
			self:goto(self.pose.x, self.pose.z, false, 3)
		end
		return nil
	end
	if me.state == "tub" then
		self:go(0, 0)
		return "row"
	end
	local tub = Geo.railAt(Layout.rail, s.tub.s)
	local open = s.wheel.openAt ~= nil
	if open then
		self:goto(tub.x, tub.z, false, 3)
		return "sit"
	end
	if plan.wheel ~= false then
		self:goto(S.wheel.x, S.wheel.z, true, 2)
		return "wheel"
	end
	if self:dodge(s, now) then
		return nil
	end
	if me.holds then
		self:goto(tub.x, tub.z, false, Config.quiet.depositRange - 1.5)
		return "put"
	end
	local id, item = pick(s, self.x, self.z, false)
	if id then
		self:goto(item.x, item.z, false, 3)
		return "take"
	end
	self:goto(9, 13, false, 2)
	return nil
end

function Pilot.inside(self: any, s: any, me: any, now: number): string?
	local heart = me.holds == "heart"
	local late = me.holdFinish ~= nil and me.holdFinish - now < 6
	if not heart and s.items.heart.state == "chest" and s.run.phase == "quiet" and not late then
		return self:hold(Layout.hold.chest.x, Layout.hold.chest.s, now) or "heart"
	end
	return self:hold(Layout.hold.bell.x + 2, Layout.hold.bell.s, now) or "bell"
end

function Pilot.frame(self: any)
	local client, now = self.client, self.engine:serverTime()
	local t = self.engine.t
	if self.holdUntil and t > self.holdUntil then
		self.holdUntil = nil
		self:button(false)
	end
	client.device.jump = t < self.jumpUntil
	local s = self.snap
	local root, hum = client:character()
	local me = s.players and s.players[self.id]
	if not root or not me or not s.run or self.asleep then
		client:walk(ZERO)
		return
	end
	local p = root.proxy.Position
	self.x, self.z = p.X, p.Z
	self.feet = p.Y - root.props.Size.Y / 2 - hum.proxy.HipHeight
	self.grounded = hum.actor.grounded
	if s.run.phase == "result" then
		client:walk(ZERO)
		if self.plan.again ~= false and s.result and not table.find(s.result.again, self.id) then
			self:press("again")
		end
		return
	end
	if s.run.id ~= self.runId then
		self.runId = s.run.id
		self.put = 0
	end
	local others: any = {}
	for id, view in s.players do
		local model = client.world.services.Players.proxy:GetPlayerByUserId(tonumber(id))
		local r = view and model and model.Character and model.Character.PrimaryPart
		if r then
			others[id] = { x = r.Position.X, y = r.Position.Y - 3, z = r.Position.Z }
		end
	end
	self.others = others
	local want: string? = nil
	if me.state == "hold" then
		want = self:inside(s, me, now)
	elseif me.state == "tub" or me.state == "house" then
		if s.run.phase == "quiet" then
			want = self:quiet(s, me, now)
		elseif s.run.phase ~= "door" then
			want = self:loud(s, me, now)
		else
			client:walk(ZERO)
		end
	else
		client:walk(ZERO)
	end
	local offer = Offer.best(s, tonumber(self.id) or 0, self.x, self.feet, self.z, now, { host = self.pose, players = others })
	-- кнопка на экране узнаёт о действии кадром позже, чем мы
	local steady = offer ~= nil and offer.action == self.lastOffer
	self.lastOffer = if offer then offer.action else nil
	-- отданные моржу не вырываются и не режут канат друг другу
	local bait = self.plan.loud == "feed" and s.run.phase == "loud" and me.state == "house"
	if offer and steady and (offer.action == want or (ALWAYS[offer.action] and not bait)) then
		self:press(offer.action, offer.arg)
		if offer.action == "put" and (self.putAt or -9) < t - 1 then
			self.putAt = t
			self.put += 1
		end
	end
end

-- Глубина воды под человеком: для отчётов проверки.
function Pilot.depth(self: any): number
	return Water.at(self.snap.water, self.engine:serverTime(), self.x, self.z) - self.feet
end

return Pilot
