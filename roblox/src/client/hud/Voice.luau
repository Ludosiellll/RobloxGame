--!strict
-- Что морж говорит сейчас: одна реплика за раз, важная перебивает болтовню, одна и та же не чаще раза в 20 с.
-- Только решения, без рисунка и без обращений к Roblox.

local Letters = require("./Letters")

type Rule = {
	rank: number, -- кто кого перебивает
	must: boolean?, -- слышно везде и повторяется всегда: без этого непонятно, что происходит
	every: number?, -- не чаще, даже если есть что сказать иначе
	grow: boolean?, -- слова прибавляются: «А... а... а...»
}
export type Line = { name: string, key: string, rank: number, must: boolean, grow: boolean, start: number, finish: number }
export type Voice = {
	say: (self: Voice, now: number, name: string, finish: number?) -> boolean,
	after: (self: Voice, name: string) -> (), -- сказать следом, когда договорит
	line: (self: Voice, now: number) -> Line?,
	clear: (self: Voice) -> (),
	has: (self: Voice, name: string) -> boolean, -- есть ли слова именно на этот повод
}

local Voice = {}

Voice.time = 2.5
Voice.again = 20 -- столько молчит уже сказанная строка
local YIELD = 1.2 -- равная по важности реплика ждёт, пока прочтут эту

local RULES: { [string]: Rule } = {
	shelf = { rank = 1, every = 10 },
	search = { rank = 2, every = 15 },
	found = { rank = 2, every = 10 },
	hiccup = { rank = 3, every = 16 },
	miss = { rank = 3, every = 9 },
	stun = { rank = 4, every = 8 },
	free = { rank = 4, every = 6 },
	late = { rank = 3 },
	button = { rank = 4 },
	sew = { rank = 4, must = true },
	favour = { rank = 4, must = true },
	tea = { rank = 5 },
	alarm = { rank = 5, every = 5 },
	polite = { rank = 6 }, -- ответ на улыбку: он важнее вопроса, на который ответили
	thanks = { rank = 5, must = true },
	caught = { rank = 6 },
	yawn = { rank = 6, must = true },
	swallow = { rank = 6, every = 6 },
	gong = { rank = 7, must = true, every = 8 },
	door = { rank = 7, must = true },
	again = { rank = 7, must = true },
	insist = { rank = 7, must = true },
	grabmiss = { rank = 8, must = true },
	win = { rank = 8, must = true },
	lose = { rank = 8, must = true },
	inhale = { rank = 9, must = true, grow = true },
	sneeze = { rank = 9, must = true },
	rage = { rank = 10, must = true },
}
Voice.rules = RULES

-- «rage.heart» живёт по правилам «rage», «favour.salt» — по правилам «favour».
local function ruleOf(name: string): Rule
	return RULES[name] or RULES[(name:gsub("%..*$", ""))] or { rank = 1 }
end

-- «say.favour.salt.2» → «favour.salt».
function Voice.nameOf(key: string): string?
	return key:match("^say%.(.-)%.?%d*$")
end

-- Слышно ли его отсюда: рядом — всегда, издали — только если он на экране и не за стеной.
local NEAR = 45
function Voice.heard(must: boolean, distance: number, onScreen: boolean, hidden: boolean): boolean
	return must or distance <= NEAR or (onScreen and not hidden)
end

function Voice.must(name: string): boolean
	return ruleOf(name).must == true
end

-- keys — все ключи Text. Запасные строки называются так же с номером: say.alarm, say.alarm.2, say.alarm3.
function Voice.new(keys: { string }, random: () -> number): Voice
	local variants: { [string]: { string } } = {}
	for _, key in keys do
		local name = Voice.nameOf(key)
		if name then
			local list = variants[name] or {}
			variants[name] = list
			table.insert(list, key)
		end
	end
	local spoken: { [string]: number } = {} -- строка → когда звучала
	local last: { [string]: string } = {} -- повод → какой строкой ответил в прошлый раз
	local heard: { [string]: number } = {} -- повод → когда
	local current: Line? = nil
	local queue: { string } = {}

	local function pick(name: string, now: number, must: boolean): string?
		local list = variants[name]
		if not list then
			local family = name:gsub("%..*$", "")
			if family == name or not variants[family] then
				return nil
			end
			list = variants[family]
		end
		local fresh, stale = {}, {}
		for _, key in list do
			local at = spoken[key]
			if at == nil or now - at >= Voice.again then
				table.insert(fresh, key)
			elseif must then
				table.insert(stale, key)
			end
		end
		local choice = if #fresh > 0 then fresh else stale
		if #choice > 1 then
			local at = table.find(choice, last[name] or "")
			if at then
				table.remove(choice, at)
			end
		end
		return choice[math.clamp(math.floor(random() * #choice) + 1, 1, math.max(1, #choice))]
	end

	local self = {} :: Voice

	function self.say(_: Voice, now: number, name: string, finish: number?): boolean
		local rule = ruleOf(name)
		local must = rule.must == true
		local c = current
		if c and now < c.finish then
			if rule.rank < c.rank or (rule.rank == c.rank and now - c.start < YIELD) then
				return false
			end
		end
		if rule.every and heard[name] and now - heard[name] < rule.every then
			return false
		end
		local key = pick(name, now, must)
		if not key then
			return false
		end
		spoken[key], last[name], heard[name] = now, key, now
		table.clear(queue)
		current = {
			name = name,
			key = key,
			rank = rule.rank,
			must = must,
			grow = rule.grow == true,
			start = now,
			finish = finish or now + Voice.time,
		}
		return true
	end

	function self.after(_: Voice, name: string)
		table.insert(queue, name)
	end

	function self.line(voice: Voice, now: number): Line?
		local c = current
		if c and now >= c.finish then
			current = nil
			local rest = table.clone(queue)
			local name = table.remove(rest, 1)
			if name then
				voice:say(now, name)
				queue = rest
			end
		end
		return current
	end

	function self.has(_: Voice, name: string): boolean
		return variants[name] ~= nil
	end

	function self.clear(_: Voice)
		current = nil
		table.clear(queue)
	end
	return self
end

-- Что видно в этот миг: у растущей реплики слова прибавляются, и каждое громче прежнего.
function Voice.shown(line: Line, text: string, now: number): (string, number)
	if not line.grow then
		return text, 1
	end
	local words = Letters.words(text)
	local k = (now - line.start) / math.max(0.1, line.finish - line.start)
	local n = math.clamp(math.floor(k * #words) + 1, 1, #words)
	return table.concat(words, " ", 1, n), 1 + 0.22 * (n - 1)
end

return Voice
