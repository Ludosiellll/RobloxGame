--!strict
-- Одна строка внизу кадра: причина удара, что против чего. Строки ждут очереди, поэтому никогда не ложатся на бойцов и друг на друга.
local Ui = require("../Ui")

local Caption = {}
type Line = { text: string, color: Color3, age: number, must: boolean }
local LONG, SHORT, STALE = 1.7, 1.1, 2.6 -- сколько строка стоит, сколько — если ждёт следующая, и когда ждать уже поздно
local queue: { Line } = {}
local now: Line? = nil
local label: TextLabel? = nil
local at = 0 -- при какой плашке строку поставили
Caption.low = 0 -- сколько единиц снизу занято плашкой

-- must — показать, даже если внизу открыта плашка: строка встанет над ней
function Caption.push(text: string, color: Color3?, must: boolean?)
	if now and now.text == text then
		return
	end
	for _, l in queue do
		if l.text == text then
			return
		end
	end
	table.insert(queue, { text = text, color = color or Ui.C.text, age = 0, must = must == true })
	if #queue > 3 then
		table.remove(queue, 1)
	end
end
function Caption.clear()
	table.clear(queue)
	now = nil
	if label then
		label.Visible = false
	end
end
function Caption.text(): string?
	return if now then now.text else nil
end

local function show(l: Line)
	local x = label
	if not x then
		local new = Ui.text(Ui.layer("Caption", 7), 0, 0, 0, 34, "", 22, nil, "black", { Name = "Caption", TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.None })
		Ui.make("UIStroke", new, { Color = Ui.C.plate, Thickness = 3 })
		label, x = new, new
	end
	local W, H = Ui.size()
	local w = math.min(W - 24, H * 1.6)
	local t = x :: TextLabel
	t.Text, t.TextColor3 = l.text, l.color
	t.TextSize = Ui.fit(l.text, w, 24, "black", 18)
	t.Size = UDim2.fromOffset(w, 34)
	t.Position = UDim2.fromOffset((W - w) / 2, H - 50 - (if l.must then Caption.low else 0))
	at = Caption.low
	t.Visible = true
	Ui.pop(t, 1.25)
end

-- busy: внизу кнопки или плашка, строка ждёт
function Caption.step(dt: number, busy: boolean)
	local l = now
	if l then
		l.age += dt
		if l.must and label and at ~= Caption.low then -- кнопки открылись под уже стоящей строкой
			label.Position += UDim2.fromOffset(0, at - Caption.low)
			at = Caption.low
		end
		if l.age > (if #queue > 0 then SHORT else LONG) or busy and not l.must then
			now = nil
			if label then
				label.Visible = false
			end
		end
	end
	for i = #queue, 1, -1 do
		queue[i].age += dt
		if queue[i].age > STALE then
			table.remove(queue, i)
		end
	end
	local first = queue[1]
	if not now and first and (not busy or first.must) then
		table.remove(queue, 1)
		first.age = 0
		now = first
		show(first)
	end
end

return Caption
