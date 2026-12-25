--!strict
-- Поле промпта и пять карточек-слов: одно на всю игру. Как звать — docs/CLIENT.md.
local UserInputService = game:GetService("UserInputService")

local Cards = require("@game/ReplicatedStorage/Shared/Cards")
local State = require("./State")
local Text = require("@game/ReplicatedStorage/Shared/core/Text")
local Ui = require("./Ui")

local tr, C = State.tr, Ui.C
export type Options = { kind: string, title: string, words: number, limit: number, till: number?, send: (string) -> (), back: (() -> ())?, button: string?, text: string?, keep: ((string) -> ())? }

local Prompt = {}
Prompt.shown = false
Prompt.high = false -- лист поднят клавиатурой к самому верху
Prompt.draft = "" -- недописанный промпт боя переживает закрытие окна

local layer: Frame? = nil
local sheet: Frame? = nil
local open: Options? = nil
local box: TextBox? = nil
local tick: (() -> ())? = nil
local seed = math.random(1, 9999)
local high, home = 0, UDim2.new()
local HEIGHT = 160

function Prompt.dock(): number
	local _, h = Ui.size()
	return if Prompt.shown then (high + 8) / h else 0
end
function Prompt.close()
	Prompt.shown, open, tick = false, nil, nil
	if box and box:IsFocused() then
		box:ReleaseFocus(false)
	end
	box = nil
	if sheet then
		sheet:Destroy()
		sheet = nil
	end
end

local function build(o: Options)
	local root = Ui.layer("Prompt", 11)
	layer = root
	local W, H = Ui.size()
	local w = math.min(W - 16, 900)
	high = HEIGHT
	home = UDim2.fromOffset((W - w) / 2, H - HEIGHT - 6)
	local f = Ui.frame(root, home.X.Offset, home.Y.Offset, w, HEIGHT, C.plate, 8, { Name = "Sheet", BackgroundTransparency = 0.08, Active = true })
	sheet = f

	-- верхняя строка: что пишем, сколько слов занято, часы
	local title = Ui.text(f, 14, 4, w * 0.62, 26, o.title, 20, C.text, "bold", { Name = "Title" })
	local pips = Ui.frame(f, w - 14 - o.words * 15, 13, o.words * 15, 9, nil, nil, { Name = "Pips" })
	local dots: { Frame } = {}
	for i = 1, o.words do
		dots[i] = Ui.frame(pips, (i - 1) * 15 + 3, 0, 12, 9, C.text, 2)
	end
	local warn = Ui.text(f, w * 0.5, 4, w * 0.5 - 24 - o.words * 15, 26, "", 20, C.bad, "bold", Ui.RIGHT)
	warn.Name = "Warn"

	-- поле — белая наклейка, буквы моноширинные
	local bw = if w > 700 then 176 else 140
	local by = HEIGHT - 60
	local paper = Ui.frame(f, 10, by, w - bw - 28, 52, C.label, 6)
	local input: TextBox = Ui.make("TextBox", paper, {
		Name = "prompt", Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -64, 1, 0), BackgroundTransparency = 1, Text = "", TextSize = 26, TextColor3 = C.ink, FontFace = Ui.font.mono,
		PlaceholderText = if o.kind == "patch" then tr("допиши слово") elseif o.kind == "poster" then tr("слово для плаката") else tr("напиши, кого создать"), PlaceholderColor3 = Color3.fromHex("#8d8a82"),
		TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, ClipsDescendants = true, TextTruncate = Enum.TextTruncate.None,
	})
	box = input
	local row = Ui.frame(f, 10, 34, w - 20, 58, nil, nil, { Name = "Cards" })
	local go: TextButton
	local dice = State.me.fights ~= 0 -- в первом бою хватает пяти слов
	local wipe = Ui.button(paper, paper.Size.X.Offset - 50, 0, 50, 52, "", "quiet", function()
		local back = o.back
		if back and input.Text == "" then
			Prompt.close()
			back()
		else
			input.Text = ""
		end
	end, { icon = "close", name = "clear" })
	local function count(): (number, boolean)
		local n = #Text.words(input.Text)
		return n, n > 0 and n <= o.words
	end
	local function send()
		local _, ok = count()
		if ok then
			local text = Text.trim(input.Text)
			State.play("word", 0.8)
			if o.kind == "word" then
				Prompt.draft = ""
			end
			Prompt.close()
			o.send(text)
		else
			State.play("no")
			input:CaptureFocus()
		end
	end
	local deal: () -> ()
	local function look()
		local n, ok = count()
		for i, d in dots do
			d.BackgroundColor3 = if n > o.words then C.bad elseif i <= n then State.color() else C.text
			d.BackgroundTransparency = if i <= n then 0 else 0.8
		end
		pips.Visible = n >= o.words - 2 -- счёт слов нужен, когда место кончается
		wipe.Visible = o.back ~= nil or input.Text ~= ""
		warn.Text = if n > o.words then tr("убери слов: {n}", { n = n - o.words }) else ""
		if go then
			go:Destroy()
		end
		go = Ui.button(f, w - bw - 10, by, bw, 52, o.button or tr("Оживить"), "main", send, { off = not ok, size = 20, name = "send", icon = if ok then "next" else nil })
		-- длинный промпт мельче, чтобы было видно целиком
		input.TextSize = Ui.fit(input.Text, paper.Size.X.Offset - 70, 26, "mono", 20)
	end
	deal = function()
		Ui.clear(row)
		local list = Cards.deal(input.Text, State.lang, seed, o.kind)
		local gap = 8
		local cw = (w - 20 - (if dice then 52 + gap else 0) - gap * 4) / 5
		for i, c in list do
			local b = Ui.button(row, (i - 1) * (cw + gap), 0, cw, 58, "", "label", function()
				State.play("card", 0.9 + i * 0.05)
				input.Text = Cards.add(input.Text, c)
				if input:IsFocused() then
					input.CursorPosition = #input.Text + 1
				end
			end, { name = `card-{i}` })
			local cap = b:FindFirstChild("Cap") :: Frame
			Ui.text(cap, 4, 2, cw - 8, 30, c.text, Ui.fit(c.text, cw - 12, 21, "mono", 20), C.ink, "mono", Ui.MIDDLE)
			Ui.note(cap, 4, 30, cw - 8, tr(c.sub), C.soft, Ui.MIDDLE)
		end
		if dice then
			Ui.button(row, w - 20 - 52, 0, 52, 58, "", "plain", function()
				seed += 1
				deal()
			end, { icon = "dice", name = "deal", size = 20 })
		end
	end

	local x = paper:FindFirstChild("icon-close", true) :: ImageLabel
	x.ImageColor3, x.Size = C.soft, UDim2.fromOffset(18, 18)
	x.Position = UDim2.fromOffset(16, 17)

	-- время: полоса по верхнему краю листа
	if o.till then
		local from = State.now()
		local whole = math.max(1, o.till - from)
		local set, line = Ui.bar(f, 8, 0, w - 16, 3, State.color())
		line.ZIndex = 3
		tick = function()
			local left = (o.till :: number) - State.now()
			set(left / whole)
			title.Text = `{o.title}  {math.max(0, math.ceil(left))}`
			title.TextColor3 = if left < 5 then C.bad else C.text
		end
	end

	input:GetPropertyChangedSignal("Text"):Connect(function()
		local cut = Text.cut(input.Text, o.limit)
		if cut ~= input.Text then
			input.Text = cut
			return
		end
		if o.kind == "word" then
			Prompt.draft = input.Text
		elseif o.keep then
			o.keep(input.Text)
		end
		look()
		deal()
	end)
	input.FocusLost:Connect(function(entered)
		if entered then
			send()
		end
	end)
	input.Text = o.text or (if o.kind == "word" then Prompt.draft else "")
	if input.Text == "" then
		look()
		deal()
	end
	if not UserInputService.TouchEnabled and not UserInputService.GamepadEnabled then
		task.defer(function()
			if box == input then
				input:CaptureFocus()
			end
		end)
	end
end

function Prompt.open(o: Options)
	Prompt.close()
	Prompt.high = false
	open, Prompt.shown = o, true
	build(o)
	if sheet then
		Ui.rise(sheet, HEIGHT)
	end
end
-- Стоит то же самое окно? Тогда не мешаем печатать.
function Prompt.is(kind: string, till: number?): boolean
	return open ~= nil and open.kind == kind and open.till == till
end

-- Срок продлили: часы идут дальше, набранное и клавиатура на месте.
function Prompt.extend(till: number)
	if open then
		open.till = till
	end
end

-- Экранная клавиатура закрыла низ — лист встаёт на неё.
function Prompt.step()
	if tick then
		tick()
	end
	local s = sheet
	if not s or not layer then
		return
	end
	local want = home
	if UserInputService.OnScreenKeyboardVisible then
		local top = (UserInputService.OnScreenKeyboardPosition.Y - (layer :: Frame).AbsolutePosition.Y) / Ui.unit()
		local _, h = Ui.size()
		if top > 0 and top < h then
			want = UDim2.fromOffset(home.X.Offset, math.max(0, top - HEIGHT - 4))
		end
	end
	if s:GetAttribute("At") ~= want then
		s:SetAttribute("At", want)
		-- поднялся к самому верху: слева сверху кнопки Roblox, под листом счёт — отступаем и закрываем
		local up = want.Y.Offset < 40
		Prompt.high = up
		s.BackgroundTransparency = if up then 0 else 0.08
		local title = s:FindFirstChild("Title") :: TextLabel
		title.Position = UDim2.fromOffset(if up then math.max(14, Ui.top() - want.X.Offset) else 14, 4)
		if want ~= home or s.Position.Y.Offset < home.Y.Offset then
			Ui.tween(s, 0.18, { Position = want })
		end
	end
end

Ui.onSize(function()
	local o = open
	if o and sheet then
		local text = if box then box.Text else nil
		local focused = box ~= nil and box:IsFocused()
		if not focused then
			o.text = text
			sheet:Destroy()
			build(o)
		end
	end
end)

return Prompt
