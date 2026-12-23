--!strict
-- Из многих заходов — середины и разбросы.
local Config = require("../../src/shared/core/Config")
local Match = require("./Match")

type Report = Match.Report
type Person = Match.Person

export type Spread = { low: number, mid: number, high: number, min: number }
export type Summary = {
	runs: number,
	escapes: number, -- доля
	time: Spread,
	quiet: Spread,
	leave: Spread,
	empty: Spread,
	wait: Spread, -- секунд без дела у одного человека за заход
	waits: { [string]: number }, -- из чего складывается, в среднем
	reasons: { [string]: number }, -- чем кончилась тихая часть, доли
	buttons: number,
	items: number,
	heart: number, -- доля заходов с Сердцем в ванне
	dives: number, -- доля людей, нырнувших своей кнопкой
	alarms: number, -- «!» на человека за заход
	polite: number, -- доли от всех «!»
	caught: number,
	attacks: number,
	hits: number, -- сбит или пойман канатом, на человека за заход
	swallowed: number,
	coins: Spread,
	perMinute: number,
	stuck: number,
}

local Stats = {}

function Stats.spread(values: { number }): Spread
	if #values == 0 then
		return { low = 0, mid = 0, high = 0, min = 0 }
	end
	local list = table.clone(values)
	table.sort(list)
	local function at(k: number): number
		return list[math.clamp(math.ceil(#list * k), 1, #list)]
	end
	return { low = at(0.1), mid = at(0.5), high = at(0.9), min = list[1] }
end

local function share(part: number, whole: number): number
	return if whole > 0 then part / whole else 0
end

-- Вредных и неподвижных в счёт людей не берём: важно, каково с ними остальным.
local function counts(p: Person, alone: boolean): boolean
	return alone or (p.kind ~= "griefer" and p.kind ~= "idle")
end

function Stats.summary(reports: { Report }): Summary
	local time, quiet, leave, empty, wait, coins = {}, {}, {}, {}, {}, {}
	local waits: { [string]: number }, reasons: { [string]: number } = {}, {}
	local n, people, wins, buttons, items, hearts, attacks = #reports, 0, 0, 0, 0, 0, 0
	local alarms, polite, caught, dives, hits, swallowed = 0, 0, 0, 0, 0, 0
	local paid, minutes, stuck = 0, 0, 0
	for _, r in reports do
		wins += if r.win then 1 else 0
		table.insert(time, r.time)
		table.insert(quiet, r.quiet)
		table.insert(empty, r.empty)
		if r.leave then
			table.insert(leave, r.leave)
		end
		reasons[r.reason] = (reasons[r.reason] or 0) + 1 / n
		buttons += r.buttons
		items += r.items
		hearts += if r.heart > 0 then 1 else 0
		attacks += r.attacks
		stuck = math.max(stuck, r.stuck)
		for _, p in r.people do
			if not counts(p, #r.people == 1) then
				continue
			end
			people += 1
			alarms += p.alarms
			polite += p.polite
			caught += p.caught
			dives += if p.dives > 0 then 1 else 0
			swallowed += p.swallowed
			hits += p.knocks + p.ropes
			table.insert(coins, p.coins)
			paid += p.coins
			-- до следующего захода ещё экран итога
			minutes += (r.time + Config.result.time) / 60
			local sum = 0
			for why, s in p.wait do
				sum += s
				waits[why] = (waits[why] or 0) + s
			end
			table.insert(wait, sum)
		end
	end
	for why in waits do
		waits[why] /= people
	end
	return {
		runs = n,
		escapes = share(wins, n),
		time = Stats.spread(time),
		quiet = Stats.spread(quiet),
		leave = Stats.spread(leave),
		empty = Stats.spread(empty),
		wait = Stats.spread(wait),
		waits = waits,
		reasons = reasons,
		buttons = share(buttons, n),
		items = share(items, n),
		heart = share(hearts, n),
		dives = share(dives, people),
		alarms = share(alarms, people),
		polite = share(polite, alarms),
		caught = share(caught, alarms),
		attacks = share(attacks, n),
		hits = share(hits, people),
		swallowed = share(swallowed, people),
		coins = Stats.spread(coins),
		perMinute = share(paid, minutes),
		stuck = stuck,
	}
end

local function map(list: { [string]: number }, format: string): string
	local keys = {}
	for k in list do
		table.insert(keys, k)
	end
	table.sort(keys, function(a, b)
		return list[a] > list[b]
	end)
	local out = {}
	for _, k in keys do
		table.insert(out, k .. string.format(format, list[k]))
	end
	return table.concat(out, " ")
end

Stats.head =
	"setup                     runs  esc%  time p10/50/90   quiet  leave min/p10/50/90  empty  wait 50/90  ! /pers polite caught  btn  items heart% dive%  atk hits  eaten coins p10/50  c/min"

function Stats.line(name: string, s: Summary): string
	local percent = {}
	for k, v in s.reasons do
		percent[k] = v * 100
	end
	return string.format(
		"%-25s %4d  %3.0f%%  %4.0f/%3.0f/%3.0f     %4.0f   %3.0f/%3.0f/%3.0f/%3.0f     %4.0f   %3.0f/%3.0f     %4.1f   %3.0f%%   %3.0f%%  %4.1f  %4.1f  %3.0f%%  %3.0f%%  %4.1f  %3.1f  %4.2f %4.0f/%4.0f  %5.1f\n    quiet ends: %s | waits: %s",
		name, s.runs, s.escapes * 100, s.time.low, s.time.mid, s.time.high, s.quiet.mid,
		s.leave.min, s.leave.low, s.leave.mid, s.leave.high, s.empty.mid, s.wait.mid, s.wait.high,
		s.alarms, s.polite * 100, s.caught * 100, s.buttons, s.items, s.heart * 100, s.dives * 100,
		s.attacks, s.hits, s.swallowed, s.coins.low, s.coins.mid, s.perMinute,
		map(percent, " %.0f%%"), map(s.waits, " %.1f")
	)
end

return Stats
