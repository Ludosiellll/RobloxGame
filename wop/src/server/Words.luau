--!strict
-- Мастерство слов: матч — очко, победа — два, не больше пяти на слово в сутки. Силы не даёт.
local Economy = require("@game/ReplicatedStorage/Shared/core/Economy")
local Lexicon = require("@game/ReplicatedStorage/Shared/core/Lexicon") :: any
local Store = require("./Store")

local Words = {}

-- Словарные имена слов промпта: у существ id, у признаков и вещей — первая основа.
function Words.keys(prompt: string): { string }
	local ok, d = pcall(Lexicon.parse, prompt)
	local out, seen = {}, {}
	local function add(e: any)
		local key = if type(e) == "table" then e.id or (type(e.stems) == "table" and e.stems[1]) else nil
		if type(key) == "string" and not seen[key] then
			seen[key] = true
			table.insert(out, key)
		end
	end
	if ok and type(d) == "table" then
		add(d.main)
		add(d.second)
		for _, x in d.traits or {} do
			add(x.t or x)
		end
		for _, x in d.items or {} do
			add(x)
		end
	end
	return out
end

-- Прибавить очки; вернёт слова, у которых выросла звезда. free — мимо суточного предела (ночь, урок).
function Words.add(p: Store.Profile, keys: { string }, points: number, free: boolean?): { string }
	local today = Economy.day(workspace:GetServerTimeNow())
	if p.wordDay.day ~= today then
		p.wordDay = { day = today, n = {} }
	end
	local grown = {}
	for _, key in keys do
		local used = p.wordDay.n[key] or 0
		local n = if free then points else math.min(points, Economy.wordDay - used)
		if n > 0 then
			local before = p.words[key] or 0
			p.words[key] = before + n
			if not free then
				p.wordDay.n[key] = used + n
			end
			if Economy.stars(before + n) > Economy.stars(before) then
				table.insert(grown, key)
			end
		end
	end
	return grown
end

-- Ночь: слово сразу получает следующую звезду.
function Words.star(p: Store.Profile, key: string)
	local have = p.words[key] or 0
	p.words[key] = Economy.starPoints[math.min(5, Economy.stars(have) + 1)]
	if p.words[key] < have then
		p.words[key] = have
	end
end

-- Звёзды: всех слов игрока или только слов промпта.
function Words.stars(p: Store.Profile, prompt: string?): { [string]: number }
	local out = {}
	if prompt then
		for _, key in Words.keys(prompt) do
			local n = Economy.stars(p.words[key] or 0)
			if n > 0 then
				out[key] = n
			end
		end
		return out
	end
	for key, points in p.words do
		out[key] = Economy.stars(points)
	end
	return out
end

return Words
