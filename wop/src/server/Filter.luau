--!strict
-- Проверка слов игрока. Чужие слова другим показываем только после фильтра Roblox.
-- Filter(player, text, limit?, words?) → чистый текст или nil: тогда игрок уже знает почему. Ждёт ответа Roblox.
local TextService = game:GetService("TextService")

local Config = require("@game/ReplicatedStorage/Shared/Config")
local Lexicon = require("@game/ReplicatedStorage/Shared/core/Lexicon") :: any
local Log = require("./Log")
local Nouns = require("@game/ReplicatedStorage/Shared/data/Nouns")
local Seat = require("./Seat")
local Text = require("@game/ReplicatedStorage/Shared/core/Text")

local Filter = {}

-- Ответ фильтра; nil — Roblox не ответил и со второй попытки.
local function ask(player: Player, text: string): string?
	for try = 1, 2 do
		local ok, out = pcall(function()
			local result = TextService:FilterStringAsync(text, player.UserId, Enum.TextFilterContext.PublicChat) :: TextFilterResult
			return result:GetNonChatStringForBroadcastAsync()
		end)
		if ok and type(out) == "string" then
			return out
		elseif try == 1 then
			task.wait(0.5)
		end
	end
	return nil
end

local waiting: { [Player]: boolean } = {}
local SILENT = "Проверка слов не ответила. Отправь ещё раз."
local BANNED = "Roblox не пропустил этот промпт. Напиши иначе."
-- чистый текст или nil и почему
local function check(player: Player, text: string): (string?, string?)
	local out = ask(player, text)
	if out == text then
		return text, nil
	elseif not out then
		return nil, SILENT
	end
	-- Модератор съел часть слов: остальное играет, если и без них проходит
	local rest = {}
	for w in out:gmatch("%S+") do
		if not w:find("#", 1, true) then
			table.insert(rest, w)
		end
	end
	local left = table.concat(rest, " ")
	if #Text.words(left) == 0 or ask(player, left) ~= left then
		return nil, BANNED
	end
	Seat.toast(player, "Модератор съел слово. Остальное годится.")
	return left, nil
end

local function run(player: Player, raw: any, limit: number?, most: number?): string?
	local text = Text.clean(raw, limit or Config.prompt)
	local n, room = #Text.words(text), most or Config.words
	if n == 0 then
		Seat.toast(player, "Промпт пустой: напиши, кого создать.")
		return nil
	elseif n > room then
		Seat.toast(player, "Контекст переполнен, убери слов: {n}", { n = n - room })
		return nil
	elseif waiting[player] then
		return nil -- прошлый промпт ещё проверяется
	end
	waiting[player] = true
	local ok, clean, why = pcall(check, player, text)
	waiting[player] = nil
	if not ok or not clean then
		Seat.toast(player, if ok and why then why else SILENT)
		return nil
	end
	return clean
end

------------------------------------------------------------------------ незнакомое слово

-- Незнакомое английское слово нейросеть меняет на ближайшее из словаря. По-русски она отвечать не умеет.
local WAIT = 4
local MENU: { [string]: string } = {}
local menu = {}
for _, n in Nouns do
	for _, s in n.stems do
		if Text.latin(s) and #s > 2 then
			MENU[s] = n.id
			table.insert(menu, s)
			break
		end
	end
end
local cache: { [string]: string } = {}
local cached = 0
local generator: any = nil

function Filter.hint(prompt: string): string?
	local good, p = pcall(Lexicon.parse, prompt)
	if not good or type(p.unknown) ~= "table" or #p.unknown == 0 then
		return nil
	end
	Log.unknown(p.unknown)
	if p.main or not p.en then
		return nil
	end
	local word = table.concat(p.unknown, " ", 1, math.min(3, #p.unknown))
	if cache[word] then
		return if cache[word] ~= "" then cache[word] else nil
	end
	local answer: string? = nil
	local done = false
	task.spawn(function()
		local ok, reply = pcall(function()
			if not generator then
				generator = Instance.new("TextGenerator")
				generator.SystemPrompt = "You match a creature or object to the closest item of a fixed list by how it looks. Reply with one item from the list, nothing else. List: " .. table.concat(menu, ", ")
				generator.Temperature = 0.2
				generator.Parent = script
			end
			return generator:GenerateTextAsync({ UserPrompt = `Closest to: {word}`, MaxTokens = 8 })
		end)
		if ok and type(reply) == "table" and type(reply.GeneratedText) == "string" then
			for w in (reply.GeneratedText :: string):lower():gmatch("%l+") do
				if MENU[w] then
					answer = MENU[w]
					break
				end
			end
			if cached < 2000 then
				cached += 1
				cache[word] = answer or ""
			end
		end
		done = true
	end)
	local till = os.clock() + WAIT
	while not done and os.clock() < till do
		task.wait(0.1)
	end
	return answer
end

return setmetatable(Filter, {
	__call = function(_: any, player: Player, raw: any, limit: number?, words: number?): string?
		return run(player, raw, limit, words)
	end,
}) :: any
