--!strict
-- «Это медведь?» — слово с опечаткой узнали с догадкой: спрашиваем, пока игрок ещё пишет. Одно нажатие ставит верное слово.
-- Поле промпта одно на всю игру (client/Prompt), здесь только смотрим на него и меняем текст.
local Lexicon = require("@game/ReplicatedStorage/Shared/core/Lexicon") :: any
local Prompt = require("../Prompt")
local State = require("../State")
local Ui = require("../Ui")

local Doubt = {}
local WAIT = 0.6 -- столько игрок не печатает, прежде чем спросим
local seen, since, asked = "", 0, ""
-- словарь постарше спрашивать не умеет
local function ask(text: string): any
	local fn = rawget(Lexicon, "doubt") :: ((string) -> any)?
	return if fn then fn(text) else nil
end
local chip: TextButton? = nil
local tr = State.tr

local function drop()
	if chip then
		chip:Destroy()
		chip = nil
	end
end
function Doubt.fix(text: string, from: string, to: string): string
	local i, j = text:lower():find(from:lower(), 1, true)
	if not i then
		i, j = text:find(from, 1, true)
	end
	return if i and j then text:sub(1, i - 1) .. to .. text:sub(j + 1) else text
end
function Doubt.step(dt: number)
	local on = Prompt.shown and State.screen == "write"
	local layer = if on then Ui.layer("Prompt", 11) else nil
	local sheet = if layer then layer:FindFirstChild("Sheet") :: Frame? else nil
	local box = if sheet then sheet:FindFirstChild("prompt", true) :: TextBox? else nil
	if not box or not sheet then
		drop()
		seen, asked = "", ""
		return
	end
	if box.Text ~= seen then
		seen, since = box.Text, 0
		drop()
	end
	since += dt
	if since > WAIT and asked ~= seen then
		asked = seen
		local d: any = ask(seen)
		if d then
			local title = if State.lang == "en" then d.en else d.ru
			local w = math.max(Ui.measure(title, 22, "black"), Ui.measure(tr("Нажми — поправлю"), 16)) + 60
			local W = Ui.size()
			chip = Ui.button(layer :: Frame, (W - w) / 2, 0, w, 58, title, "main", function()
				box.Text = Doubt.fix(box.Text, d.word, d.fixed)
				seen, asked = box.Text, box.Text -- исправили сами: больше не спрашиваем
				drop()
			end, { size = 22, sub = tr("Нажми — поправлю"), name = "doubt" })
			Ui.pop(chip :: TextButton, 0.7)
		end
	elseif asked ~= seen then
		drop()
	end
	local c = chip
	if c then -- над листом, а если лист под потолком от клавиатуры — под ним
		local y = if Prompt.high then sheet.Position.Y.Offset + sheet.Size.Y.Offset + 6 else sheet.Position.Y.Offset - 66
		c.Position = UDim2.fromOffset(c.Position.X.Offset, y)
	end
end
return Doubt
