--!strict
-- Что лепить нейросети, когда словарь слова не понял: короткая английская фраза «видимые свойства + предмет». Без действий, имён и вещи в руках.
local Lang = require("./Lang")
local Text = require("./Text")

local Sculpt = {}
Sculpt.LETTERS = 60

-- at — каким по счёту словом назван предмет; pair — перевод, если предмет назван двумя словами; thing — это предмет, а не отвлечённое понятие
export type Phrase = { en: string, at: number, thing: boolean, pair: string? }

local STOP = Text.set("with in on under at by near from holding wearing riding carrying using has have having that who which whose while and or but vs versus against for to into inside without about like as is are was were be с со в во на из под над у от к по за для без и а но или который которая которое которые где когда против через перед при про как это который что чтобы")
local SKIP = Text.set("a an the my your his her our their this that these those some any very really super so too one two three four five six seven eight nine ten many fast slow quickly slowly i am im мой моя мое мои твой твоя его ее их наш наша свой своя этот эта это эти тот та очень самый самая самое самые один одна одно два две три четыре пять много я")
local MADE = Text.set("made built сделан сделана сделанный сделанная слеплен слепленный построен") -- «made of cheese», «сделан из сыра»
-- английские слова, которые чаще действие, чем предмет: после предмета фраза на них кончается
local ACTS = Text.set("eating playing fighting shoots shoot plays play eats eat drinks drink drives drive fights fight jumps jump runs run rides throws throw sings sing dances dance sleeps kicks kick punches punch attacks attack hits hit loves love hates hate wants likes flies cooks makes make steals burns destroys kills kill bites chases explodes does do can will")

local PLACE = Text.set("shop store forest space hell heaven game movie film school city village sea ocean river lake future past house box bag jungle desert galaxy world country") -- «кот из леса»: лес не материал
type Bit = { at: number, en: string, kind: string, pair: string? }

local function meaning(ws: { string }, i: number, name: boolean?): (Lang.Word?, number)
	local pair = if ws[i + 1] then Lang.pair(ws[i], ws[i + 1]) else nil
	if pair then
		return { en = pair, kind = "thing" }, 2
	end
	return Lang.word(ws[i]) or (if name then nil else Lang.mend(ws[i])), 1
end

-- names — какие по счёту слова словарь узнал, хотя в языке их нет: это имена
function Sculpt.phrase(ws: { string }, names: { [number]: boolean }): Phrase?
	local looks: { string }, nouns: { Bit } = {}, {}
	local ru, named, made, tail = false, false, nil :: string?, nil :: string?
	local i = 1
	while i <= #ws do
		local w = ws[i]
		local last = #nouns > 0
		if last and (w == "of" or w == "из" or MADE[w]) then
			local k = if MADE[w] then i + 1 else i
			k = if ws[k] == "of" or ws[k] == "from" or ws[k] == "из" then k + 1 else k
			while ws[k] and SKIP[ws[k]] do
				k += 1
			end
			local f = if ws[k] then Lang.word(ws[k]) else nil
			if f and not PLACE[f.en] and (f.kind == "thing" or f.kind == "look" or w == "of") and f.kind ~= "other" then
				if w == "of" then
					tail = `of {f.en}`
				else
					made = f.en
				end
			end
			break
		elseif last and (w == "and" or w == "n" or w == "и") then -- «fish and chips»
			local f = if ws[i + 1] then Lang.word(ws[i + 1]) else nil
			if f and f.kind == "thing" and not ACTS[ws[i + 1]] then
				tail = `and {f.en}`
			end
			break
		elseif STOP[w] then
			if last or named then
				break
			end
			i += 1
			continue
		elseif w == "s" or w == "t" then -- «sister's hair dryer»: чей — не важно
			if w == "s" and last then
				table.remove(nouns)
			end
			i += 1
			continue
		elseif SKIP[w] or w:match("^%d+$") then
			i += 1
			continue
		elseif last and ACTS[w] and (ws[i + 1] ~= nil or w:match("ing$")) then
			break
		end
		local f, size = meaning(ws, i, names[i])
		if not f then -- имя или набор букв
			if last then
				break
			end
			named = true
		elseif f.kind == "look" then
			local next = ws[i + 1]
			if f.thing and (not next or STOP[next] or ACTS[next]) then -- «liquid gold», «cat toy»: последнее слово — сам предмет
				table.insert(nouns, { at = i, en = f.en, kind = "thing" })
			elseif not table.find(looks, f.en) then
				table.insert(looks, f.en)
			end
			ru = ru or not Text.latin(w)
		elseif f.kind == "other" then
			if last then
				break
			end
		else
			ru = ru or not Text.latin(w)
			table.insert(nouns, { at = i + size - 1, en = f.en, kind = f.kind, pair = if size == 2 then f.en else nil })
		end
		i += size
	end
	if #nouns == 0 and #looks > 0 and not named then -- «ржавый и древний»: названы только свойства
		table.insert(nouns, { at = 0, en = "creature", kind = "idea" })
	elseif #nouns == 0 then
		return nil
	end
	-- по-английски главное слово последнее, по-русски первое: «зуб дракона» — «dragon tooth»
	local head = nouns[if ru then 1 else #nouns]
	local words: { string } = {}
	if ru then
		for k = math.min(#nouns, 3), 1, -1 do
			table.insert(words, nouns[k].en)
		end
	else
		for k = math.max(1, #nouns - 2), #nouns do
			table.insert(words, nouns[k].en)
		end
	end
	if made then
		table.insert(words, 1, made)
	end
	local out = table.concat(words, " ")
	if tail and #out + #tail < Sculpt.LETTERS then
		out ..= ` {tail}`
	end
	while #out > Sculpt.LETTERS and out:find(" ") do
		out = (out:gsub("^%S+ ", "", 1))
	end
	for k = #looks, 1, -1 do
		if #out + #looks[k] + 1 <= Sculpt.LETTERS and #looks - k < 4 then
			out = `{looks[k]} {out}`
		end
	end
	return { en = out, at = head.at, thing = head.kind == "thing", pair = head.pair }
end

return Sculpt
