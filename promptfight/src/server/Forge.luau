--!strict
-- Проверка промпта и помощь нейросети Roblox. Чужие слова другим игрокам показываем только после фильтра.
local TextService = game:GetService("TextService")

local Lexicon = require("@game/ReplicatedStorage/Shared/core/Lexicon")
local Nouns = require("@game/ReplicatedStorage/Shared/data/Nouns")
local Text = require("@game/ReplicatedStorage/Shared/core/Text")

local Forge = {}

-- Слова, прошедшие фильтр без единой правки, или nil.
function Forge.filter(player: Player, text: string): string?
	local ok, out = pcall(function()
		local result = TextService:FilterStringAsync(text, player.UserId, Enum.TextFilterContext.PublicChat) :: TextFilterResult
		return result:GetNonChatStringForBroadcastAsync()
	end)
	return if ok and out == text then text else nil
end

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

function Forge.hint(prompt: string): string?
	local p = Lexicon.parse(prompt)
	if p.main or not p.en or #p.unknown == 0 then
		return nil
	end
	local word = table.concat(p.unknown, " ", 1, math.min(3, #p.unknown))
	if cache[word] ~= nil then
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

return Forge
