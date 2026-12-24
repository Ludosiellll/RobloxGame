--!strict
-- Проверка слов игрока. Другим показываем только слова словаря (core/Public), и то после фильтра Roblox.
-- Filter(player, text, limit?, words?) → чистый текст или nil: тогда игрок уже знает почему. Ждёт ответа Roblox.
local TextService = game:GetService("TextService")

local Cards = require("@game/ReplicatedStorage/Shared/Cards")
local Config = require("@game/ReplicatedStorage/Shared/Config")
local Lexicon = require("@game/ReplicatedStorage/Shared/core/Lexicon") :: any
local Log = require("./Log")
local Public = require("@game/ReplicatedStorage/Shared/core/Public")
local Rng = require("@game/ReplicatedStorage/Shared/core/Rng")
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
	Log.unknown(Lexicon.parse(clean).unknown)
	return clean
end

--------------------------------------------------------------------- сохранённый текст

-- Боец-карточка вместо строки, которую показать нельзя: тело и стихия угаданы по разобранным словам.
function Filter.card(text: string): string
	local p, h = Lexicon.parse(text), Rng.hash(text)
	local lang = if p.en then "en" else "ru"
	local nouns, adjs = Cards.all.nouns, Cards.all.adj
	local noun, adj = nouns[h % #nouns + 1], adjs[h % #adjs + 1]
	for _, n in nouns do
		if p.main and Lexicon.parse(n[1]).main == p.main then
			noun = n
			break
		end
	end
	for _, a in adjs do
		if p.el and Lexicon.parse(a[3]).el == p.el then
			adj = a
			break
		end
	end
	return `{Cards.agree(adj, noun[2], lang)} {if lang == "ru" then noun[1] else noun[3]}`
end

-- Строка из хранилища перед показом: слова словаря и ещё раз фильтр. Ждёт ответа Roblox. Не прошла — карточка.
local safe: { [string]: string }, kept = {}, 0
local retry: { [string]: number } = {}
function Filter.stored(player: Player, text: string): string
	local s = Public.text(text)
	if safe[s] then
		return safe[s]
	elseif #Public.words(s) == 0 then
		return Filter.card(text)
	end
	local out = ask(player, s)
	if not out then
		retry[s] = os.clock() + 60
		return Filter.card(text)
	end
	if kept >= 400 then
		safe, kept, retry = {}, 0, {}
	end
	safe[s], kept = if out == s then s else Filter.card(text), kept + 1
	return safe[s]
end
-- То же без ожидания: пока фильтр думает — карточка, ответил — снимок игрока уйдёт заново.
function Filter.peek(player: Player, text: string): string
	local s = Public.text(text)
	if safe[s] then
		return safe[s]
	end
	if (retry[s] or 0) < os.clock() and #Public.words(s) > 0 then
		retry[s] = os.clock() + 60
		task.spawn(function()
			Filter.stored(player, text)
			if safe[s] then
				Seat.me(player)
			end
		end)
	end
	return Filter.card(text)
end
Seat.clean = Filter.peek

return setmetatable(Filter, {
	__call = function(_: any, player: Player, raw: any, limit: number?, words: number?): string?
		return run(player, raw, limit, words)
	end,
}) :: any
