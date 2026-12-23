--!strict
-- Один заход ботов через открытые функции Run: step, press, snapshot, drain, pose, stats. Внутрь Run не смотрит.
local Config = require("../../src/shared/core/Config")
local Layout = require("../../src/shared/core/Layout")
local Rng = require("../../src/shared/core/Rng")
local Run = require("../../src/shared/core/Run")
local Types = require("../../src/shared/core/Types")
local Bot = require("./Bot")
local Kinds = require("./Kinds")
local Legs = require("./Legs")

export type Person = {
	kind: string,
	coins: number,
	alarms: number,
	polite: number,
	caught: number,
	dives: number,
	swallowed: number,
	knocks: number,
	ropes: number,
	put: number,
	served: number, -- исполненных просьб
	pepper: number,
	wait: { [string]: number }, -- причина и секунды
}
export type Report = {
	win: boolean,
	time: number, -- от открытия двери до итога
	quiet: number,
	reason: string, -- чем кончилась тихая часть
	leave: number?, -- секунда громкой части, на которой ванна прошла ворота
	buttons: number, -- потеряно
	items: number,
	extras: number, -- из них мелочь для компании
	stars: { boolean }, -- за побег, за Сердце, за вещи
	asked: number, -- просьб хозяина
	heart: number, -- 0 нет, 1 без звезды, 2 со звездой
	pearls: number,
	attacks: number,
	empty: number, -- секунд тихой части, когда взять нечего
	firstDive: number?,
	stuck: number, -- самое долгое топтание на месте: ошибка ботов или плана дома
	people: { Person },
}

local Match = {}

local extra: { [string]: boolean } = {}
for _, it in Layout.extras do
	extra[it.id] = true
end

local DT = Config.tick
local LIMIT = 700
local POSE_LAG = 3 -- клиент рисует моржа на 0,15 с позже

type Trail = { { x: number, y: number, z: number, ping: number } }

function Match.play(team: { string }, level: number, seed: number, watch: ((now: number, run: any, bots: { Bot.Bot }) -> ())?): Report
	local rng = Rng.new(seed * 7919 + 13)
	local players: { Types.PlayerInfo }, bots: { Bot.Bot }, people: { Person } = {}, {}, {}
	local trails: { Trail } = {}
	for i, name in team do
		local kind = Kinds[name]
		table.insert(players, { id = i, name = `p{i}`, newcomer = kind.newcomer })
		bots[i] = Bot.new(i, kind, Rng.range(rng, 0.06, 0.25), seed * 31 + i * 1009)
		people[i] = { kind = name, coins = 0, alarms = 0, polite = 0, caught = 0, dives = 0, swallowed = 0, knocks = 0, ropes = 0, put = 0, served = 0, pepper = 0, wait = {} }
		trails[i] = {}
	end
	local opened = 1.7e9
	local now = opened
	local run = Run.new({ now = now, seed = seed, level = level, players = players, again = not Kinds[team[1]].newcomer })
	local report: Report = {
		win = false,
		time = 0,
		quiet = 0,
		reason = "",
		buttons = 0,
		items = 0,
		extras = 0,
		stars = { false, false, false },
		asked = 0,
		heart = 0,
		pearls = 0,
		attacks = 0,
		empty = 0,
		stuck = 0,
		people = people,
	}
	local quietFrom, loudFrom = now, now
	local views: { Types.Snapshot } = { run:snapshot() }
	local times: { number } = { now }
	local poses: { Bot.Pose } = {}
	local inputs: { [number]: Types.Input } = {}
	local anchor: { { x: number, z: number, at: number } } = {}
	local crossings: { () -> (number, boolean) } = {}
	for i, b in bots do
		crossings[i] = function()
			return Bot.crossing(b)
		end
		anchor[i] = { x = 0, z = 0, at = now }
	end

	local function hear(e: Types.Event)
		local b = if type(e.id) == "number" then bots[e.id] else nil
		if e.k == "move" and b then
			Legs.place(b.legs, e.x, e.y, e.z)
			trails[b.id] = {}
			b.goal, b.dodge, b.jumpAt, b.want = nil, nil, nil, nil
		elseif e.k == "swing" and b then
			b.legs.flight = { x = e.x, z = e.z, fx = b.legs.x, fz = b.legs.z, start = now, finish = e.finish }
		elseif e.k == "knock" and b then
			b.legs.shove = { vx = e.dx * e.speed, vz = e.dz * e.speed, stop = now + 0.4 }
			b.legs.aim, b.dodge = nil, nil
			people[b.id].knocks += if e.time >= Config.attack.knockdown then 1 else 0
		elseif e.k == "pull" and b then
			people[b.id].ropes += 1
		elseif e.k == "sign" and e.sign == "dive" then
			report.firstDive = report.firstDive or now - quietFrom
		elseif e.k == "loud" then
			loudFrom = now
			report.reason = e.reason
			report.quiet = now - quietFrom
		elseif e.k == "favour" then
			report.asked += 1
		elseif e.k == "attack" then
			report.attacks += 1
		end
	end

	local phase = "door"
	local tick = 0
	while phase ~= "result" do
		tick += 1
		now += DT
		if now - opened > LIMIT then
			error(`seed {seed}: no result after {LIMIT} s, phase {phase}`)
		end
		for i, b in bots do
			local queue = b.queue
			while queue[1] and queue[1].at <= now do
				local q = table.remove(queue, 1) :: Bot.Press
				run:press(now, i, q.action, q.arg)
			end
			-- сервер видит человека там, где он был полпути связи назад
			local trail = trails[i]
			table.insert(trail, { x = b.legs.x, y = b.legs.y, z = b.legs.z, ping = b.ping })
			if #trail > 1 + math.round(b.ping / 2 / DT) then
				table.remove(trail, 1)
			end
			inputs[i] = trail[1]
		end
		run:step(now, inputs)
		for _, e in run:drain() do
			hear(e)
		end
		local pose = run:pose() :: Bot.Pose
		table.insert(poses, pose)
		if #poses > POSE_LAG + 1 then
			table.remove(poses, 1)
		end
		if tick % 2 == 0 then
			table.insert(views, run:snapshot())
			table.insert(times, now)
			if #views > 4 then
				table.remove(views, 1)
				table.remove(times, 1)
			end
		end
		local s = views[#views]
		if s.run.phase ~= phase then
			phase = s.run.phase
			if phase == "quiet" then
				quietFrom = now
			elseif phase == "finale" then
				report.leave = now - loudFrom
			end
		end
		-- думают десять раз в секунду, вместе со снимком
		if tick % 2 == 0 then
			local near: { [string]: { x: number, y: number, z: number } } = {}
			for i, b in bots do
				near[tostring(i)] = { x = b.legs.x, y = b.legs.y, z = b.legs.z }
			end
			local scene: Bot.Scene = { now = now, pose = poses[1], near = { host = poses[1], players = near }, bots = bots }
			for _, b in bots do
				local seen = 1
				for v = #views, 1, -1 do
					if times[v] <= now - b.ping / 2 then
						seen = v
						break
					end
				end
				Bot.step(b, views[seen], scene)
			end
		end
		for i, b in bots do
			Legs.step(b.legs, s, i, b.goal, pose, b.kind.pace, now, DT, crossings[i])
			local p = s.players[tostring(i)]
			if p and p.state == "tub" then
				-- сидит: едет вместе с ванной
				local t = Bot.tubAt(s)
				b.legs.x, b.legs.z = t.x, t.z
			end
			if b.idle and phase ~= "door" and p and p.down == nil then
				local w = people[i].wait
				w[b.idle] = (w[b.idle] or 0) + DT
			end
			local a = anchor[i]
			if b.goal == nil or math.abs(b.legs.x - a.x) + math.abs(b.legs.z - a.z) > 1 or Bot.close(b) then
				a.x, a.z, a.at = b.legs.x, b.legs.z, now
			else
				report.stuck = math.max(report.stuck, now - a.at)
			end
		end
		if phase == "quiet" and tick % 2 == 0 and Bot.stealable(s) == 0 then
			report.empty += DT * 2
		end
		if watch then
			watch(now - opened, run, bots)
		end
	end

	local s = run:snapshot()
	local r = s.result :: Types.Result
	report.time = now - opened
	report.win = r.win
	report.buttons = s.run.buttonsMax - s.run.buttons
	for _, id in r.items do
		if id == "heart" then
			report.heart = if r.stars[2] then 2 else 1
		else
			report.items += 1
			report.extras += if extra[id] then 1 else 0
		end
	end
	report.stars = table.clone(r.stars)
	for _, got in s.pearls do
		report.pearls += if got then 1 else 0
	end
	for i, p in people do
		local st = run:stats(i) :: Types.Stats
		p.coins, p.alarms, p.polite, p.caught = st.coins, st.alarms, st.polite, st.caught
		p.dives, p.swallowed, p.put = st.dives, st.swallowed, st.put
		p.served, p.pepper = st.served, st.pepper
	end
	return report
end

return Match
