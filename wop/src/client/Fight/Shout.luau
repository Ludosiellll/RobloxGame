--!strict
-- Имя приёма табличкой в миг удара: «Тапок!». Одна строка под плашкой, меньше секунды, дальше говорит подпись внизу.
-- Вместе с другой крупной надписью не стоит: место одно (Loud).
local Loud = require("./Loud")
local Ui = require("../Ui")
local Words = require("./Words")

local Shout = {}
local LIFE, HIGH = 0.75, 60
local slot: Loud.Slot? = nil
local label: TextLabel? = nil
local board: Frame? = nil
local left = 0

-- первая буква заглавная, и для русского
function Shout.big(s: string): string
	local first = utf8.codepoint(s, 1)
	local n = utf8.offset(s, 2) or #s + 1
	local up = if first >= 0x430 and first <= 0x44F then first - 32 elseif first == 0x451 then 0x401 elseif first >= 97 and first <= 122 then first - 32 else first
	return utf8.char(up) .. s:sub(n)
end
function Shout.line(name: string): string
	local s = Shout.big(name)
	return if s:match("[!?…%.]$") then s else s .. "!"
end

function Shout.clear()
	left = 0
	Words.roof = 0
	local was = slot
	slot = nil
	Loud.free(was)
	if board then
		board.Visible = false
	end
end
-- side: чей приём, −1 слева, 1 справа: имя встаёт над своим бойцом и не лезет на цифру урона
function Shout.show(text: string, color: Color3, side: number)
	local got = Loud.take(Loud.RANK.name, LIFE + 0.1, Shout.clear)
	if not got then
		return -- говорит легенда
	end
	slot = got
	local l = label
	if not l then
		local f = Ui.board(Ui.layer("Shout", 8), 0, 0, 200, 58, "white", { name = "ShoutBoard" })
		local new = Ui.text(f, 0, 0, 0, 0, "", 36, nil, "black", { Name = "Shout", TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.None })
		label, l, board = new, new, f
	end
	local x = l :: TextLabel
	local W = Ui.size()
	local f = board :: Frame
	local size = Ui.fit(text, W * 0.35, 36, "black", 24)
	Ui.write(x, text, size, "black")
	Ui.paint(f, color)
	x.TextColor3 = Ui.on(color)
	local w = Ui.measure(text, size, "black") + 40
	x.Size, f.Size = UDim2.fromOffset(w, 52), UDim2.fromOffset(w, 58)
	f.Position = UDim2.fromOffset(W * (if side < 0 then 0.33 else 0.59) - w / 2, Words.top + 6)
	f.Rotation = if side < 0 then -3 else 3
	f.Visible = true
	Ui.pop(f, 1.4)
	left = LIFE
	Words.roof = HIGH -- цифры и реплики мира встают под именем
end
function Shout.text(): string?
	return if label and left > 0 then label.Text else nil
end
function Shout.step(dt: number)
	if left > 0 then
		left -= dt
		if left <= 0 then
			Shout.clear()
		end
	end
end

return Shout
