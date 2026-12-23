--!strict
-- Всё, что клиент знает о заходе: последний снимок, события, поза моржа между двумя присланными.
-- Сам ничего не слушает и не рисует: данные приносит Main. Поэтому работает и в проверках.

local Types = require("@game/ReplicatedStorage/Shared/core/Types")

export type Snapshot = Types.Snapshot
export type PlayerState = Types.PlayerView
export type ItemState = Types.ItemView
export type Attack = Types.Attack
export type Event = Types.Event
export type Pose = { x: number, y: number, z: number, yaw: number, s: number, speed: number, turn: number, ahead: number, known: boolean }
export type Offer = { action: string, arg: any?, key: string, urgent: boolean }

type Sample = { t: number, x: number, y: number, z: number, yaw: number, s: number }
type Listener = (...any) -> ()

export type Store = {
	snapshot: Snapshot,
	offer: Offer?,
	id: string,
	now: () -> number,
	ready: (self: Store) -> boolean,
	changed: (self: Store, section: string, fn: (value: any, previous: any) -> ()) -> () -> (),
	onEvent: (self: Store, kind: string, fn: (event: Event) -> ()) -> () -> (),
	onPress: (self: Store, fn: (action: string, arg: any) -> ()) -> () -> (),
	emit: (self: Store, event: { [string]: any }) -> (),
	pressed: (self: Store, action: string, arg: any) -> (),
	pose: () -> Pose,
	me: (self: Store) -> PlayerState?,
	root: (self: Store, id: string | number) -> BasePart?,
	apply: (self: Store, changes: { [string]: any }) -> (),
	addPose: (self: Store, t: number, x: number, y: number, z: number, yaw: number, s: number) -> (),
	advance: (self: Store, dt: number) -> (),
}

export type Ctx = {
	store: Store,
	net: any,
	player: Player,
	press: (action: string, arg: any?) -> (),
	view: Folder,
}

local Store = {}

local DELAY = 0.15 -- морж рисуется настолько в прошлом
local EASE = 0.03 -- из них столько уходит на сглаживание изломов между посылками
local AHEAD = 0.2 -- дальше вперёд не додумываем
local JUMP = 12 -- скачок дальше этого — перенос, а не движение
local KEEP = 16
local NEEDED = { "run", "host", "players", "items", "water", "tub", "wheel", "tea" }

local PI = math.pi

local function angleDiff(a: number, b: number): number
	return (b - a + PI) % (2 * PI) - PI
end

local function far(a: Sample, b: Sample): boolean
	return (a.x - b.x) ^ 2 + (a.z - b.z) ^ 2 > JUMP * JUMP
end

local function mix(a: Sample, b: Sample, k: number): Sample
	return {
		t = a.t + (b.t - a.t) * k,
		x = a.x + (b.x - a.x) * k,
		y = a.y + (b.y - a.y) * k,
		z = a.z + (b.z - a.z) * k,
		yaw = a.yaw + angleDiff(a.yaw, b.yaw) * k,
		s = a.s + (b.s - a.s) * k,
	}
end

-- Поза на момент t по присланным: между двумя соседними или чуть вперёд от последней.
local function sampleAt(list: { Sample }, t: number): Sample
	local n = #list
	local last = list[n]
	if t >= last.t then
		local before = list[n - 1]
		if not before or far(before, last) then
			return last
		end
		return mix(before, last, 1 + math.min(t - last.t, AHEAD) / math.max(last.t - before.t, 1e-3))
	end
	for i = n - 1, 1, -1 do
		local a = list[i]
		if t >= a.t then
			local b = list[i + 1]
			return if far(a, b) then a else mix(a, b, (t - a.t) / math.max(b.t - a.t, 1e-3))
		end
	end
	return list[1]
end

local function subscribe(list: { Listener }, fn: Listener): () -> ()
	table.insert(list, fn)
	return function()
		local i = table.find(list, fn)
		if i then
			table.remove(list, i)
		end
	end
end

function Store.new(o: { id: string, now: () -> number, root: (id: string) -> BasePart? }): Store
	local sections: { [string]: { Listener } } = {}
	local kinds: { [string]: { Listener } } = {}
	local presses: { Listener } = {}
	local samples: { Sample } = {}
	local pose: Pose = { x = 0, y = 0, z = 0, yaw = 0, s = 0, speed = 0, turn = 0, ahead = 0, known = false }

	local function listeners(map: { [string]: { Listener } }, key: string): { Listener }
		local list = map[key]
		if not list then
			list = {}
			map[key] = list
		end
		return list
	end

	-- Ошибка одного слушателя не должна глотать событие для остальных.
	local function call(list: { Listener }, ...: any)
		for _, fn in table.clone(list) do
			local ok, err: any = xpcall(fn :: any, debug.traceback, ...)
			if not ok then
				warn(err)
			end
		end
	end

	local store: Store
	store = {
		snapshot = {} :: any,
		offer = nil :: Offer?,
		id = o.id,
		now = o.now,
		pose = function(): Pose
			return pose
		end,

		ready = function(self: Store): boolean
			for _, name in NEEDED do
				if (self.snapshot :: any)[name] == nil then
					return false
				end
			end
			return true
		end,

		changed = function(self: Store, section: string, fn: (any, any) -> ()): () -> ()
			local off = subscribe(listeners(sections, section), fn :: Listener)
			local value = (self.snapshot :: any)[section]
			if value ~= nil then
				call({ fn :: Listener }, value, nil)
			end
			return off
		end,

		onEvent = function(_self: Store, kind: string, fn: (Event) -> ()): () -> ()
			return subscribe(listeners(kinds, kind), fn :: Listener)
		end,

		onPress = function(_self: Store, fn: (string, any) -> ()): () -> ()
			return subscribe(presses, fn :: Listener)
		end,

		emit = function(_self: Store, event: { [string]: any })
			call(listeners(kinds, event.k), event)
			call(listeners(kinds, "*"), event)
		end,

		pressed = function(_self: Store, action: string, arg: any)
			call(presses, action, arg)
		end,

		me = function(self: Store): PlayerState?
			local players = (self.snapshot :: any).players -- до первого снимка их ещё нет
			return if players then players[self.id] else nil
		end,

		root = function(_self: Store, id: string | number): BasePart?
			return o.root(tostring(id))
		end,

		-- false в рассылке значит «раздела больше нет»: nil по сети не передать.
		apply = function(self: Store, changes: { [string]: any })
			local snapshot = self.snapshot :: any
			local before: { [string]: any } = {}
			for section, value in changes do
				before[section] = snapshot[section]
				snapshot[section] = if value == false then nil else value
			end
			for section in changes do
				call(listeners(sections, section), snapshot[section], before[section])
			end
		end,

		addPose = function(_self: Store, t: number, x: number, y: number, z: number, yaw: number, s: number)
			local last = samples[#samples]
			if last and t <= last.t then
				return -- посылки без гарантии приходят и вразнобой, старые не нужны
			end
			table.insert(samples, { t = t, x = x, y = y, z = z, yaw = yaw, s = s })
			if #samples > KEEP then
				table.remove(samples, 1)
			end
		end,

		advance = function(self: Store, dt: number)
			if #samples == 0 then
				return
			end
			local raw = sampleAt(samples, self.now() - (DELAY - EASE))
			local jumped = (raw.x - pose.x) ^ 2 + (raw.z - pose.z) ^ 2 > JUMP * JUMP
			local k = if jumped or not pose.known then 1 else 1 - math.exp(-dt / EASE)
			local x, z = pose.x + (raw.x - pose.x) * k, pose.z + (raw.z - pose.z) * k
			local turned = angleDiff(pose.yaw, raw.yaw) * k
			if dt > 0 then
				local blend = math.min(1, dt * 12)
				local speed = if k == 1 then 0 else math.sqrt((x - pose.x) ^ 2 + (z - pose.z) ^ 2) / dt
				pose.speed += (speed - pose.speed) * blend
				pose.turn += ((if k == 1 then 0 else turned / dt) - pose.turn) * blend
			end
			pose.x, pose.z = x, z
			pose.y += (raw.y - pose.y) * k
			pose.s += (raw.s - pose.s) * (if math.abs(raw.s - pose.s) > JUMP then 1 else k)
			pose.yaw = (pose.yaw + turned + PI) % (2 * PI) - PI
			-- куда он уже повернулся на сервере: голова идёт впереди тела
			pose.ahead = angleDiff(pose.yaw, samples[#samples].yaw)
			pose.known = true
		end,
	}
	return store
end

return Store
