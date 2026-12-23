--!strict
-- Баланс ботами: сотни заходов через открытые функции Run, середины, разбросы и цели.
-- Запуск: lune run roblox/tools/sim.luau — короткий прогон; --full — все составы и уровни; число — заходов на состав.
local process = require("@lune/process") :: any
local serde = require("@lune/serde") :: any
local task = require("@lune/task") :: any

local Match = require("../tests/bots/Match")
local Stats = require("../tests/bots/Stats")

type Setup = { name: string, level: number, team: { string }, full: boolean, times: number }
type Summary = Stats.Summary

local WORKERS = 4
local QUICK, FULL = 40, 30 -- заходов на состав; у составов, по которым судят о балансе, в три раза больше

local setups: { Setup } = {}
local function setup(level: number, team: string, full: boolean)
	local who = string.split(team, "+")
	local main = level == 1 and (who[1] == "newcomer" or who[1] == "careful")
	for _, kind in who do
		main = main and kind == who[1]
	end
	table.insert(setups, { name = `{level} {team}`, level = level, team = who, full = full, times = if main then 3 else 1 })
end

setup(1, "newcomer", false)
setup(1, "newcomer+newcomer", false)
setup(1, "newcomer+newcomer+newcomer", true)
setup(1, "newcomer+newcomer+newcomer+newcomer", false)
setup(1, "careful", false)
setup(1, "careful+careful", false)
setup(1, "careful+careful+careful", true)
setup(1, "careful+careful+careful+careful", false)
for _, kind in { "diver", "skipper", "greedy", "blind", "gonger", "rusher" } do
	setup(1, kind, kind ~= "blind" and kind ~= "skipper")
	setup(1, `{kind}+{kind}`, true)
end
setup(1, "gonger+gonger+gonger+gonger", false)
setup(1, "careful+newcomer", true)
setup(1, "careful+griefer", true)
setup(1, "newcomer+newcomer+newcomer+griefer", false)
setup(1, "careful+idle", true)
setup(1, "idle", true)
for level = 2, 5 do
	for _, team in { "careful", "careful+careful", "careful+careful+careful+careful" } do
		setup(level, team, level < 5)
	end
end

local args: { string } = process.args
local worker = if args[1] == "--work" then tonumber(args[2]) else nil
local full = table.find(args, "--full") ~= nil
local runs = if full then FULL else QUICK
for i, a in args do
	if a ~= args[2] or worker == nil then
		runs = tonumber(a) or runs
	end
end

-- Свою долю заходов каждый процесс находит сам: одинаковый список, каждый четвёртый номер.
if worker then
	local out = {}
	local n = 0
	for id, s in setups do
		if s.full and not full then
			continue
		end
		for i = 1, runs * s.times do
			n += 1
			if n % WORKERS == worker then
				table.insert(out, { id = id, report = Match.play(s.team, s.level, i * 37 + s.level * 100003) })
			end
		end
	end
	print("@@" .. serde.encode("json", out))
	process.exit(0)
end

local reports: { { Match.Report } } = {}
for id in setups do
	reports[id] = {}
end
local here = (debug.info(1, "s") :: string):gsub("^%[string \"", ""):gsub("\"%]$", "")
if not here:match("%.luau$") then
	here ..= ".luau"
end
local lune = process.env.LUNE or (process.env.ROBLOX_TOOLS and `{process.env.ROBLOX_TOOLS}/bin/lune`) or "lune"
local started = os.clock()
local left = WORKERS
for w = 0, WORKERS - 1 do
	task.spawn(function()
		local list = { "run", here, "--work", tostring(w), tostring(runs) }
		if full then
			table.insert(list, "--full")
		end
		local got = process.exec(lune, list)
		local line = got.stdout:match("@@([^\n]+)")
		if not line then
			print(`процесс {w} упал:\n{got.stdout}\n{got.stderr}`)
			process.exit(1)
		end
		for _, r in serde.decode("json", line) do
			table.insert(reports[r.id], r.report)
		end
		left -= 1
	end)
end
while left > 0 do
	task.wait(0.05)
end

local found: { [string]: Summary } = {}
local total = 0
print(Stats.head)
for id, s in setups do
	if #reports[id] > 0 then
		local sum = Stats.summary(reports[id])
		found[s.name] = sum
		total += sum.runs
		print(Stats.line(s.name, sum))
	end
end
print(`{total} заходов за {math.floor(os.clock() - started)} с`)

------------------------------------------------------------------------- цели

-- Цели из описания; границы шире на 8 сотых: столько гуляет доля побегов на 90–120 заходах.
local failed = 0
local function check(ok: boolean, text: string)
	if not ok then
		failed += 1
		print(`FAIL {text}`)
	end
end
local function within(what: string, value: number, low: number, high: number)
	check(value >= low and value <= high, string.format("%s: %.2f, нужно %.2f–%.2f", what, value, low, high))
end
local function crew(kind: string, n: number): string
	return string.rep(kind .. "+", n - 1) .. kind
end

for name, s in found do
	-- морж бросает канат с одного места и, бывает, полминуты стоит на дороге; дольше — человек застрял
	within(`{name}: топтание на месте, с`, s.stuck, 0, 40)
	if s.escapes > 0 then
		within(`{name}: первый выезд, с`, s.leave.min, 24, 90)
	end
end
local NEW = { { 0.5, 0.65 }, { 0.5, 0.65 }, { 0.6, 0.9 }, { 0.75, 0.9 } } -- побеги новичков по числу игроков
local IDLE = { 15, 20, 30, 30 } -- секунд без дела у новичка, середина
for _, n in { 1, 2, 4 } do
	local new, old = found[`1 {crew("newcomer", n)}`], found[`1 {crew("careful", n)}`]
	within(`новички ×{n}: побеги`, new.escapes, NEW[n][1] - 0.08, NEW[n][2] + 0.08)
	within(`опытные ×{n}: побеги`, old.escapes, 0.8 - 0.05, 0.95 + 0.05)
	check(old.escapes >= new.escapes - 0.05, `опытные ×{n} сбегают реже новичков`)
	for _, s in { new, old } do
		within(`×{n}: заход, с`, s.time.mid, 165, 200)
		within(`×{n}: выезд, с`, s.leave.mid, 30, 52)
	end
	within(`новички ×{n}: ждёт без дела, с`, new.wait.mid, 0, IDLE[n])
	-- канат пугает, но глотает не каждый заход
	within(`новички ×{n}: заходы, где кого-то проглотили`, new.eaten, 0.1, 0.6)
	within(`опытные ×{n}: звезда за вещи в удачных заходах`, old.star, 0.3, 0.7)
	check(old.served > 0.2, `опытные ×{n} не отвечают на просьбы хозяина`)
	local top = found[`5 {crew("careful", n)}`]
	within(`уровень 5, опытные ×{n}: побеги`, top.escapes, 0.28, 1)
end
within("один: ждёт без дела, с", found["1 careful"].wait.mid, 0, 15)

local careful = found["1 careful"].perMinute
check(careful > found["1 skipper"].perMinute, "внутрь ходить невыгодно")
check(careful > found["1 blind"].perMinute * 0.9, "не смотреть на моржа выгоднее, чем беречься")
check(found[`1 {crew("careful", 4)}`].perMinute > found[`1 {crew("gonger", 4)}`].perMinute, "гонг после четырёх вещей выгоднее целого захода")
within("вредный в команде: худшие монеты остальных", found[`1 {crew("newcomer", 3)}+griefer`].coins.low, 60, math.huge)

local function mean(level: number): number
	local sum = 0
	for _, n in { 1, 2, 4 } do
		sum += found[`{level} {crew("careful", n)}`].escapes / 3
	end
	return sum
end
check(mean(5) < mean(1) - 0.05, "уровень 5 не труднее первого")
if full then
	for level = 2, 5 do
		check(mean(level) <= mean(level - 1) + 0.1, `уровень {level} легче предыдущего`)
	end
end

print(if failed == 0 then "цели держатся" else `{failed} целей не держатся`)
process.exit(if failed > 0 then 1 else 0)
