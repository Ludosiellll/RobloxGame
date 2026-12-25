--!strict
-- Дописка по делу: одно и то же слово помогает по-разному, смотря что происходит в бою. Всё, на что она смотрит, игроку видно: здоровье, шкала, щит, стихия и кто враг.
local Lexicon = require("./Lexicon")
local N = require("../data/Numbers")
local Patches = require("../data/Patches")
local Recipe = require("../Recipe")
local Rng = require("./Rng")
local State = require("./State")
local Why = require("./Why")

type Who = State.Who
type F = State.F
export type Verdict = { p: Lexicon.Patch, grade: string, k: number, ru: string, en: string } -- grade: good, ok, bad, joke; k — во сколько раз сильнее
local Patch = {}

local function grade(F: F, me: Who, p: Lexicon.Patch, text: string): (string, { string }?)
	local foe = F.who[3 - me.i]
	local kind = p.kind
	if p.el then -- стихия против стихии
		local up, down = (N.strong[p.el] or {})[foe.el], (N.strong[foe.el] or {})[p.el]
		if up then
			return "good", up
		elseif down and kind == "element" then
			return "bad", down
		end
	end
	if kind == "help" or kind == "strike" or kind == "hat" then -- смысл слова против врага: «кот» против мыши
		local tags = (Recipe.build(Recipe.new(text)) :: any)
		local up = if tags.guess then nil else Why.link(tags.tags, foe.f.tags)
		if up and up.w > 1 then
			return "good", { up.ru, up.en }
		end
	end
	local left = math.min(me.hp, foe.hp)
	local g = "ok"
	if kind == "shield" then
		g = if foe.meter >= 85 then "good" else "ok"
	elseif kind == "heal" then
		g = if me.hp <= 45 then "good" elseif me.hp >= 80 then "bad" else "ok"
	elseif kind == "strike" then
		g = if foe.shield > 0 then "bad" elseif foe.hp <= 45 then "good" else "ok"
	elseif kind == "grow" then
		g = if left >= 60 then "good" elseif left <= 25 then "bad" else "ok"
	elseif kind == "speed" then
		g = if me.meter >= 85 then "bad" elseif me.meter >= 40 then "good" else "ok"
	elseif kind == "help" then
		g = if me.hp <= foe.hp - 12 then "good" else "ok"
	elseif kind == "hat" then
		g = if Lexicon.known(text) then "ok" else "joke"
	end
	return g, nil
end

function Patch.judge(F: F, me: Who, text: string): Verdict
	local p = Lexicon.patch(text)
	local g, say = grade(F, me, p, text)
	if not say then
		say = if g == "joke" then Patches.joke[Rng.hash(text) % #Patches.joke + 1] else (Patches :: any)[g][p.kind] or (Patches.ok :: any)[p.kind]
	end
	local line = say :: { string }
	return { p = p, grade = g, k = (N.patch.grade :: any)[g], ru = line[1], en = line[2] }
end

-- слова, из которых выбирает бот; стихию он пишет ту, что бьёт врага
Patch.cards = { "shield", "heal", "rocket", "grow", "faster", "friends" }
local KIND: { [string]: string } = { rocket = "strike", faster = "speed", friends = "help" }

-- сколько здоровья даст дописка именно сейчас
function Patch.gain(F: F, me: Who, text: string): number
	local foe = F.who[3 - me.i]
	local P = N.patch
	local x = Patch.judge(F, me, text)
	local left = math.min(F.last - F.clash, math.min(me.hp, foe.hp) / 14) -- примерно стычек до конца
	local kind = x.p.kind
	local v = if kind == "shield" then P.shield * x.k
		elseif kind == "heal" then math.min(P.heal * x.k, me.max - me.hp)
		elseif kind == "strike" or kind == "element" then math.min(P.strike * x.k, foe.hp - 1)
		elseif kind == "grow" then (P.grow - 1) * 15 * left * x.k
		elseif kind == "speed" then P.rush * 0.15 * x.k + (P.speed - 1) * left * (if me.star == "dodge" then 1.3 else 1)
		elseif kind == "help" then P.help * 17 * math.min(x.k, 1.6)
		else P.hat * x.k
	local used = (F.m :: any).used
	return v * (if used and used[me.i] and used[me.i][KIND[kind] or kind] then P.again else 1)
end

function Patch.best(F: F, me: Who): string
	local foe = F.who[3 - me.i]
	local best, top = Patch.cards[1], -1
	local list = table.clone(Patch.cards)
	for _, el in { "fire", "water", "ice", "nature", "light" } do -- по порядку, а не как лежит в таблице: у всех одинаково
		if (N.strong[el] or {})[foe.el] then
			table.insert(list, el)
			break
		end
	end
	for _, c in list do
		local v = Patch.gain(F, me, c)
		if v > top then
			best, top = c, v
		end
	end
	return best
end

return Patch
