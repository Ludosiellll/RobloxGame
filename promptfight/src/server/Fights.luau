--!strict
-- Идущие бои. Сервер считает каждый сам; игрокам уходит рецепт, зерно и дополнения, картинку они считают у себя.
local Config = require("@game/ReplicatedStorage/Shared/Config")
local Fight = require("@game/ReplicatedStorage/Shared/core/Fight")
local Net = require("@game/ReplicatedStorage/Shared/Net")
local Recipe = require("@game/ReplicatedStorage/Shared/Recipe")
local Text = require("@game/ReplicatedStorage/Shared/core/Text")

type Live = { m: Recipe.Match, sim: Fight.Fight, onOver: (win: number) -> (), overAt: number?, botText: string?, used: { number } }

local Fights = {}
local live: { [number]: Live } = {}
local nextId = 0

local function now(): number
	return workspace:GetServerTimeNow()
end

function Fights.at(place: number): Live?
	for _, l in live do
		if l.m.place == place then
			return l
		end
	end
	return nil
end

-- botText — чем бот дополнит промпт, когда ему станет плохо
function Fights.start(place: number, a: Recipe.Recipe, b: Recipe.Recipe, kind: string, botText: string?, onOver: (win: number) -> ()): Recipe.Match
	local old = Fights.at(place)
	if old then
		Fights.stop(old.m.id)
	end
	nextId += 1
	local m: Recipe.Match = { id = nextId, place = place, a = a, b = b, seed = math.random(1, 2 ^ 30), start = now() + Config.countdown, patches = {}, kind = kind }
	live[m.id] = { m = m, sim = Recipe.fight(m), onOver = onOver, botText = botText, used = { 0, 0 } }
	Net.get("Fight"):FireAllClients("start", m)
	return m
end

function Fights.stop(id: number)
	if live[id] then
		live[id] = nil
		Net.get("Fight"):FireAllClients("stop", id)
	end
end

local function patch(l: Live, who: number, text: string)
	local tick = math.max(l.sim.tick, math.floor((now() - l.m.start + Config.lead) / Fight.DT))
	local p = { tick = tick, who = who, text = text }
	table.insert(l.m.patches, p)
	l.used[who] += 1
	Net.get("Fight"):FireAllClients("patch", l.m.id, p)
end

-- Дописал ли: место в бою есть, слова не пустые, видеокарты свободны.
function Fights.canPatch(player: Player): Live?
	for _, l in live do
		for who, r in { l.m.a, l.m.b } do
			if r.user == player.UserId and not l.sim.win and now() > l.m.start and l.used[who] < r.patches then
				return l
			end
		end
	end
	return nil
end
function Fights.patch(player: Player, text: string): boolean
	local l = Fights.canPatch(player)
	if not l or #Text.words(text) == 0 then
		return false
	end
	patch(l, if l.m.a.user == player.UserId then 1 else 2, text)
	return true
end

function Fights.step()
	local t = now()
	for id, l in table.clone(live) do
		local m, sim = l.m, l.sim
		Recipe.advance(sim, m, math.floor((t - m.start) / Fight.DT))
		if l.botText and not sim.win and sim.who[2].hp < sim.who[2].hpMax * 0.45 and l.used[2] == 0 then
			patch(l, 2, l.botText)
		end
		if sim.win and not l.overAt then
			l.overAt = t + Config.after
		elseif l.overAt and t >= l.overAt then
			live[id] = nil
			m.over = sim.win
			Net.get("Fight"):FireAllClients("over", id)
			task.spawn(l.onOver, sim.win :: number)
		end
	end
end

-- Кто вошёл посреди боя, видит его с нужного места.
function Fights.greet(player: Player)
	for _, l in live do
		Net.get("Fight"):FireClient(player, "start", l.m)
	end
end

function Fights.nick(player: Player): string
	return if player.DisplayName ~= "" then player.DisplayName else player.Name
end

return Fights
