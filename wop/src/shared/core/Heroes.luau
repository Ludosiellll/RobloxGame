--!strict
-- Известное имя в словах игрока → как этот герой выглядит обычными словами. Само имя дальше не идёт. Списки — data/Heroes*.
local Lang = require("./Lang")
local Text = require("./Text")

local FILES: { string } = {
	require("../data/HeroesAnime") :: any, require("../data/HeroesComics") :: any, require("../data/HeroesGames") :: any,
	require("../data/HeroesToons") :: any, require("../data/HeroesTales") :: any, require("../data/HeroesMemes") :: any,
}
local JOBS = require("../data/HeroesJobs") :: any

local Heroes = {}
export type Hero = { id: string, form: string, way: string, face: string, power: string, size: string, kind: string, body: string }
-- job — занятие живого человека; name — обычное детское имя
export type Found = { hero: Hero?, job: string?, name: boolean?, size: number }
type Name = { words: { string }, hero: Hero?, job: string?, name: boolean? }

Heroes.all = {} :: { [string]: Hero }
local first: { [string]: { Name } } = {} -- по первому слову имени
local singles: { string } = {} -- имена для поиска опечаток
local ready = false

local function add(names: string, hero: Hero?, job: string?)
	for n in names:gmatch("%S+") do
		local words = n:split("-")
		local plain = (job == "boy" or job == "girl")
		local x: Name = { words = words, hero = hero, job = job, name = plain }
		local shelf = first[words[1]] or {}
		first[words[1]] = shelf
		table.insert(shelf, x)
		if #words > 1 then -- «человекпаук»
			local glued = table.concat(words)
			if not first[glued] then
				first[glued] = { { words = { glued }, hero = hero, job = job, name = plain } }
				table.insert(singles, glued)
			end
		elseif not plain and Text.len(n) >= 5 then
			table.insert(singles, n)
		end
	end
end

local function load()
	ready = true
	for _, file in FILES do
		for line in file:gmatch("[^\n]+") do
			local p = line:split(" | ")
			if #p == 5 then
				local x = p[4]:split(" ")
				local h: Hero = { id = p[1], form = p[3], way = x[1], face = x[2], power = x[3], size = x[4], kind = x[5] or "person", body = p[5] }
				Heroes.all[h.id] = h
				add(p[2], h, nil)
			end
		end
	end
	for line in JOBS:gmatch("[^\n]+") do
		local p = line:split(" | ")
		if #p == 2 then
			add(p[2], nil, (p[1]:gsub("_", " ")))
		end
	end
	for _, shelf in first do
		table.sort(shelf, function(a: Name, b: Name): boolean
			return if #a.words ~= #b.words then #a.words > #b.words else (a.words[2] or "") < (b.words[2] or "")
		end)
	end
end

local TAILS = { "", "а", "я", "й", "ь", "и", "ы", "о", "е", "ий", "ый", "ой", "ая", "ец", "ок" }
-- то же ли слово: «бэтмена» — «бэтмен», «бабу» — «баба»
local function same(w: string, name: string): boolean
	if w == name then
		return true
	elseif Text.latin(w) then
		return w == name .. "s" or w == name .. "es"
	end
	for _, s in Lang.stems(w) do
		if Text.len(s) >= 2 then
			for _, t in TAILS do
				if s .. t == name then
					return true
				end
			end
		end
	end
	return false
end

local function chars(w: string): { string }
	local out = {}
	for _, c in utf8.codes(w) do
		table.insert(out, utf8.char(c))
	end
	return out
end
-- одна ошибка: лишняя, пропущенная, чужая буква или две местами; в длинном слове — две
local function near(a: { string }, b: { string }): number
	local n, m = #a, #b
	if math.abs(n - m) > 2 then
		return 9
	end
	local before: { number }, last: { number } = {}, {}
	for j = 0, m do
		last[j + 1] = j
	end
	for i = 1, n do
		local row = { i }
		for j = 1, m do
			local d = math.min(last[j + 1] + 1, row[j] + 1, last[j] + (if a[i] == b[j] then 0 else 1))
			if i > 1 and j > 1 and a[i] == b[j - 1] and a[i - 1] == b[j] then
				d = math.min(d, before[j - 1] + 1)
			end
			row[j + 1] = d
		end
		before, last = last, row
	end
	return last[m + 1]
end

local spread: { [string]: { string } } = {}
function Heroes.mend(w: string): string?
	if not ready then
		load()
	end
	local a = chars(w)
	if #a < 5 then
		return nil
	end
	for _, s in Lang.stems(w) do
		local x = if #s < #w and #s > 8 then chars(s) else a
		for _, name in singles do
			local b = spread[name] or chars(name)
			spread[name] = b
			if b[1] == x[1] and #b >= 5 and near(x, b) <= (if #b >= 9 then 2 else 1) then
				return name
			end
		end
	end
	return nil
end

-- имя, которое начинается с i-го слова
function Heroes.at(ws: { string }, i: number): Found?
	if not ready then
		load()
	end
	local w = ws[i]
	local keys = { w }
	if Text.latin(w) then
		if #w > 4 and w:sub(-1) == "s" then
			table.insert(keys, w:sub(1, -2))
		end
	else
		for _, s in Lang.stems(w) do
			if Text.len(s) >= 2 then
				for _, t in TAILS do
					table.insert(keys, s .. t)
				end
			end
		end
	end
	local best: Name? = nil
	for _, key in keys do
		for _, x in first[key] or {} do
			if not best or #x.words > #best.words then
				local ok = true
				for k = 2, #x.words do
					ok = ok and ws[i + k - 1] ~= nil and same(ws[i + k - 1], x.words[k])
				end
				if ok then
					best = x
				end
			end
		end
	end
	if not best then
		return nil
	end
	local x = best :: Name
	if #x.words == 1 and not (x.hero and x.words[1] == w and #ws == 1) then
		local own = Lang.word(w)
		local next = if ws[i + 1] then Lang.word(ws[i + 1]) else nil
		if own and x.words[1] ~= w and own.en ~= "" and own.kind ~= "other" then -- «в маске», «синей» — не фамилия
			return nil
		elseif x.name and own and own.en ~= "" and own.kind ~= "other" then -- «роман», «рома»: слово языка важнее имени
			return nil
		elseif own and Text.latin(w) and next and next.kind == "thing" and Text.latin(ws[i + 1]) then -- «flash drive», «storm cloud»
			return nil
		end
	end
	return { hero = x.hero, job = x.job, name = x.name, size = #x.words }
end

return Heroes
