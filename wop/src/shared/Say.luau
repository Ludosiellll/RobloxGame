--!strict
-- Два языка. В коде стоят русские строки, они же ключи к английским в data/English.
local English: { [string]: string } = {}
for _, m in script.Parent.data.en:GetChildren() do
	for k, v in require(m) :: any do
		English[k] = v
	end
end

local Nouns = require("./data/Nouns") :: { any }
local Traits = require("./data/Traits") :: any

local Say = {}

-- Названия ударов лежат в словаре сразу на двух языках; боец говорит на языке своего промпта, а зритель может быть с другим.
local toEnglish: { [string]: string }, toRussian: { [string]: string } = {}, {}
local function learn(x: any)
	if type(x) == "table" then
		if type(x.name) == "string" and type(x.en) == "string" then
			toEnglish[x.name] = toEnglish[x.name] or x.en
			toRussian[x.en] = toRussian[x.en] or x.name
		end
		for _, y in x do
			learn(y)
		end
	end
end
learn(Nouns)
learn(Traits)

-- кому показывать русский
local RUSSIAN = { ru = true, be = true, uk = true, kk = true }
function Say.russian(locale: string): boolean
	return RUSSIAN[locale:sub(1, 2):lower()] == true
end

-- args подставляются вместо {имя}
function Say.to(lang: string, text: string, args: any?): string
	local s = if lang == "ru" then toRussian[text] or text else English[text] or toEnglish[text] or text
	if args then
		s = s:gsub("{(%w+)}", function(k: string): string
			local v = args[k]
			return if v == nil then `\{{k}}` else tostring(v)
		end)
	end
	return s
end

return Say
