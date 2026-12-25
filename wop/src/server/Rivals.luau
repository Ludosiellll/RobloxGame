--!strict
-- Общее у турнира и общего раунда: кем занять пустые места, бой без живых, несколько боёв разом.
local Ask = require("@game/ReplicatedStorage/Shared/core/Ask")
local Cycle = require("@game/ReplicatedStorage/Shared/core/Cycle")
local Fight = require("@game/ReplicatedStorage/Shared/core/Fight")
local Public = require("@game/ReplicatedStorage/Shared/core/Public")
local Recipe = require("@game/ReplicatedStorage/Shared/Recipe")
local Ladder = require("@game/ReplicatedStorage/Shared/data/Story")

local Ghosts = require("./Ghosts")
local Match = require("./Match")

export type Rule = { ask: Ask.Ask, prompts: { { string } } }
export type Pair = { a: Match.Who, b: Match.Who, live: Match.Live?, win: number?, F: any } -- F: итог боя без живых
local Rivals = {}

-- n соперников под правило: сначала записи, потом боты с лестницы. player — кому записи ещё не попадались. Ждёт фильтр.
function Rivals.fill(rule: Rule, n: number, lang: string, player: Player?): { Match.Who }
	local out: { Match.Who } = {}
	while #out < n and player do
		local g = Ghosts.pick(player, function(prompt)
			return Ask.fits(rule.ask, prompt)
		end)
		if not g then
			break
		end
		g.prompts = { g.prompts[1] }
		table.insert(out, g :: any)
	end
	local nicks = Cycle.some(math.random(1, 1e6), n, #Ladder.rungs)
	local tongue = if lang == "ru" then 1 else 2
	local prompts: { string } = {}
	for i, at in Cycle.some(math.random(1, 1e6), n, #rule.prompts) do
		prompts[i] = rule.prompts[at][tongue]
	end
	for _, at in if #out + #prompts < n then Cycle.some(math.random(1, 1e6), #Ladder.rungs, #Ladder.rungs) else {} do -- Свалке нужно больше бойцов, чем примеров у темы: берём подходящих с лестницы
		for _, x in Ladder.rungs[at].prompts do
			if #out + #prompts < n and not table.find(prompts, x[tongue]) and Ask.fits(rule.ask, x[tongue]) then
				table.insert(prompts, x[tongue])
			end
		end
	end
	local given = 0
	while #out < n do
		local i = #out + 1
		local r = Ladder.rungs[nicks[i]]
		table.insert(out, { nick = r.nick, ai = r.ai, bot = true, prompts = { prompts[given % #prompts + 1] }, skill = 0.2 + math.random() * 0.3 })
		given += 1
	end
	return out
end

-- бой без живых: считаем сразу, показывать некому. Кто выиграл и сам бой
function Rivals.quick(a: Match.Who, b: Match.Who): (number, any)
	local function recipe(w: Match.Who): any
		local r = Recipe.new((w.prompts :: { string })[1], { ai = w.ai, nick = w.nick, accuracy = 0.5, avatar = w.avatar })
		return if w.ghost then Public.recipe(r) else r
	end
	local F = Fight.new({ id = 0, place = 0, kind = "tour", cond = nil, seed = math.random(1, 2 ^ 30), round = 1, best = 1, score = { 0, 0 }, a = recipe(a), b = recipe(b), jail = {}, teach = nil })
	for _ = 1, 40 do
		if Fight.beat(F).kind == "over" then
			break
		end
		Fight.go(F, { Fight.bot(F, 1, a.skill or 0.5), Fight.bot(F, 2, b.skill or 0.5) })
	end
	return F.win or 1, F
end

-- метка у имени: запись, бот или никакой
function Rivals.kind(w: Match.Who): string?
	return if w.ghost then "ghost" elseif w.bot then "bot" else nil
end

-- Разбить список на пары и провести все бои разом. begin — начать бой с живым; show — пары изменились. Ждёт последний бой.
function Rivals.fight(list: { Match.Who }, gone: { [Player]: boolean }, begin: (x: Pair) -> Match.Live?, show: ({ Pair }) -> ()): { Pair }
	local pairs_: { Pair } = {}
	for i = 1, #list, 2 do
		local x: Pair = { a = list[i], b = list[i + 1] }
		for k, w in { x.a, x.b } do
			if w.player and gone[w.player] then
				x.win = x.win or 3 - k
			end
		end
		if x.win == nil and (x.a.player or x.b.player) then
			x.live = begin(x)
			x.win = if x.live then nil else (if x.a.player then 2 else 1)
		elseif x.win == nil then
			x.win, x.F = Rivals.quick(x.a, x.b)
		end
		table.insert(pairs_, x)
	end
	show(pairs_)
	local open = true
	while open do
		open = false
		for _, x in pairs_ do
			if x.live and not x.win then
				if x.live.win then
					x.win = x.live.win
					show(pairs_)
				elseif not Match.runs(x.live) then -- бой сломался: дальше идём без него
					x.win = 1
				else
					open = true
				end
			end
		end
		task.wait(0.1)
	end
	return pairs_
end

return Rivals
