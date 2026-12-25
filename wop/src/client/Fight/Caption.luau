--!strict
-- Одна строка внизу кадра: причина удара, что против чего. Строки ждут очереди, поэтому никогда не ложатся на бойцов и друг на друга.
-- Пока на экране имя приёма или слово дописки, строка ждёт; если те появились при ней — уступает и потом возвращается (Loud).
local Loud = require("./Loud")
local Ui = require("../Ui")

local Caption = {}
type Line = { text: string, color: Color3, age: number, must: boolean }
local READ = 0.7 -- за столько строку прочли: вытесненную второй раз не показываем
local LONG, SHORT, STALE = 1.7, 1.1, 2.6 -- сколько строка стоит, сколько — если ждёт следующая, и когда ждать уже поздно
local queue: { Line } = {}
local now: Line? = nil
local slot: Loud.Slot? = nil
local label: TextLabel? = nil
local board: Frame? = nil
local HIGH = 42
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
	local line: Line = { text = text, color = color or Ui.C.text, age = 0, must = must == true }
	local at = #queue + 1
	if line.must then -- важная встаёт перед мелкими
		for i, l in queue do
			if not l.must then
				at = i
				break
			end
		end
	end
	table.insert(queue, at, line)
	if #queue > 3 then
		table.remove(queue)
	end
end
local function hide()
	now = nil
	local was = slot
	slot = nil
	Loud.free(was)
	if board then
		board.Visible = false
	end
end
local function yield() -- вытеснили: недочитанное вернётся первым
	local l = now
	hide()
	if l and l.age < READ then
		l.age = 0
		table.insert(queue, 1, l)
	end
end
function Caption.clear()
	table.clear(queue)
	hide()
end
function Caption.text(): string?
	return if now then now.text else nil
end

local function show(l: Line)
	local x = label
	if not x then
		local f = Ui.board(Ui.layer("Caption", 7), 0, 0, 100, HIGH, "white", { name = "CaptionBoard", tilt = -0.5 })
		local new = Ui.text(f, 0, 0, 0, HIGH - 4, "", 22, nil, "black", { Name = "Caption", TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.None })
		label, x, board = new, new, f
	end
	local W, H = Ui.size()
	local w = math.min(W - 24, H * 1.6)
	local t = x :: TextLabel
	local f = board :: Frame
	local size = Ui.fit(l.text, w - 30, 24, "black", 18)
	Ui.write(t, l.text, size, "black")
	w = math.min(w, Ui.measure(l.text, size, "black") + 34)
	-- цветная строка — цветная бумага, текст всегда читается
	local paint = if l.color == Ui.C.text then Color3.fromHex("#fbf8f0") else l.color
	Ui.paint(f, paint)
	t.TextColor3 = Ui.on(paint)
	t.Size, f.Size = UDim2.fromOffset(w, HIGH - 4), UDim2.fromOffset(w, HIGH)
	f.Position = UDim2.fromOffset((W - w) / 2, H - 54 - (if l.must then Caption.low else 0))
	at = Caption.low
	f.Visible = true
	Ui.pop(f, 1.25)
end

-- busy: внизу кнопки или плашка, строка ждёт
function Caption.step(dt: number, busy: boolean)
	local l = now
	if l then
		l.age += dt
		if l.must and board and at ~= Caption.low then -- кнопки открылись под уже стоящей строкой
			board.Position += UDim2.fromOffset(0, at - Caption.low)
			at = Caption.low
		end
		if l.age > (if queue[1] and queue[1].must and not l.must then READ elseif #queue > 0 then SHORT else LONG) or busy and not l.must then
			hide()
		end
	end
	for i = #queue, 1, -1 do
		queue[i].age += dt
		if queue[i].age > STALE then
			table.remove(queue, i)
		end
	end
	local first = queue[1]
	if not now and first and (not busy or first.must) and not Loud.busy() then
		table.remove(queue, 1)
		first.age = 0
		now = first
		slot = Loud.take(if first.must then Loud.RANK.must else Loud.RANK.line, LONG + 1, yield)
		show(first)
	end
end

return Caption
