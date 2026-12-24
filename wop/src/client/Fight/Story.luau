--!strict
-- Что дало каждое слово промпта. Собираем бойца по первым словам, потом по первым двум… и смотрим, что изменилось.
-- Чистая функция: никаких догадок о словаре, правда всегда та же, что в бою.
local Recipe = require("@game/ReplicatedStorage/Shared/Recipe")
local Types = require("@game/ReplicatedStorage/Shared/Types")

-- what: body тело, kit вещь, mat материал, color цвет, size размер, el стихия, mood характер, count число, unknown незнакомое, none ничего
export type Word = { text: string, n: number, what: string, f: any?, kit: string?, el: string? }
local Story = {}
local SMALL: { [string]: boolean } = {}
for _, w in ("с со в во на из и без под от за к по a an the with in on of and from no"):split(" ") do
	SMALL[w] = true
end

local function fresh(was: { string }, now: { string }): string?
	local had: { [string]: boolean } = {}
	for _, k in was do
		had[k] = true
	end
	for _, k in now do
		if not had[k] then
			return k
		end
	end
	return nil
end

function Story.of(r: Types.Recipe): { Word }
	local out: { Word } = {}
	local words = {}
	local ends: { number } = {} -- сколько слов промпта позади
	local small, k = "", 0
	for w in r.prompt:gmatch("%S+") do
		k += 1
		if SMALL[w:lower()] and small == "" then
			small = w .. " " -- «с» летит вместе с «мечом»
		else
			table.insert(words, small .. w)
			table.insert(ends, k)
			small = ""
		end
	end
	if small ~= "" then
		table.insert(words, (small:gsub(" $", "")))
		table.insert(ends, k)
	end
	local was: any = nil
	for i, w in words do
		local last = i == #words
		local part: any = table.clone(r)
		part.prompt = table.concat(words, " ", 1, i)
		if not last then
			part.hint = nil
		end
		local f: any = Recipe.build(part)
		local x: Word = { text = w, n = ends[i], what = "none" }
		if f.guess and not last then
			-- тела ещё нет: слово ждёт
			x.what = "wait"
		elseif was == nil or was.id ~= f.id or was.plan ~= f.plan then
			x.what, x.f = "body", f
		else
			local kit = fresh(was.kit, f.kit)
			if kit then
				x.what, x.kit = "kit", kit
			elseif was.mat ~= f.mat then
				x.what = "mat"
			elseif was.colors[1] ~= f.colors[1] or was.colors[2] ~= f.colors[2] then
				x.what = "color"
			elseif math.abs(was.scale - f.scale) > 0.01 or math.abs(was.wide - f.wide) > 0.01 then
				x.what = "size"
			elseif was.element ~= f.element then
				x.what, x.el = "el", f.element
			elseif was.mood ~= f.mood then
				x.what = "mood"
			elseif (was.count or 1) ~= (f.count or 1) then
				x.what = "count"
			end
			if x.what ~= "none" then
				x.f = f
			end
		end
		if f.unknown == w or f.unknown and w:lower():find(f.unknown, 1, true) then
			x.what = if x.what == "body" then "body" else "unknown"
			x.f = x.f or f
		end
		if x.f then
			was = f
		end
		table.insert(out, x)
	end
	-- последнее слово, которое меняет вид, приносит бойца целиком
	for i = #out, 1, -1 do
		if out[i].f then
			out[i].f = Recipe.build(r)
			break
		end
	end
	return out
end

return Story
