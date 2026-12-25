--!strict
-- Поле промпта — большая картонка под маркер, под ней пять карточек-слов: одно на всю игру. Синяя черта — слово понято, красный вопрос — нет. Как звать — docs/CLIENT.md.
local UserInputService = game:GetService("UserInputService")

local Cards = require("@game/ReplicatedStorage/Shared/Cards")
local Lexicon = require("@game/ReplicatedStorage/Shared/core/Lexicon")
local State = require("./State")
local Text = require("@game/ReplicatedStorage/Shared/core/Text")
local Ui = require("./Ui")

local tr, C = State.tr, Ui.C
export type Options = { kind: string, title: string, words: number, limit: number, till: number?, send: (string) -> (), back: (() -> ())?, button: string?, text: string?, keep: ((string) -> ())?, crowd: boolean? } -- crowd: над листом есть место болельщикам с примерами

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
local HEIGHT = 190
local HEAD, BOARD = 42, 84 -- строка заголовка и картонка с полем
-- Живые примеры на языке игрока: показывают, что писать можно что угодно
local IDEAS: { [string]: { string } } = {
	ru = { "бабушка верхом на акуле", "злой холодильник в короне", "трусливая утка в ластах", "толстый кот из сыра", "гигантский тостер с крыльями", "пират на улитке" },
	en = { "grandma riding a shark", "angry fridge with a crown", "scared duck in flippers", "fat cat made of cheese", "giant toaster with wings", "pirate riding a snail" },
}
local PAINT: { [string]: string } = { ["кто"] = "white", ["из чего"] = "orange", ["какой"] = "yellow", ["с чем"] = "green" } -- цвет карточки — что это за слово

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
	local f = Ui.frame(root, home.X.Offset, home.Y.Offset, w, HEIGHT, nil, nil, { Name = "Sheet", Active = true })
	sheet = f

	-- верхняя строка: что пишем, сколько слов занято; время — на будильнике
	local big = Ui.fit(o.title, w * 0.6, 24, "black", 20)
	local tw = Ui.measure(o.title, big, "black") + 36
	local head = Ui.board(f, 6, 0, tw, 40, "yellow", { name = "Head", tilt = -0.8 })
	Ui.text(head, 18, 0, tw - 24, 36, o.title, big, C.ink, "black", { Name = "Title" })
	local pips = Ui.frame(f, tw + 20, 14, o.words * 17, 13, nil, nil, { Name = "Pips" })
	local dots: { Frame } = {}
	for i = 1, o.words do
		dots[i] = Ui.frame(pips, (i - 1) * 17, 0, 14, 13, C.light, 2)
		Ui.make("UIStroke", dots[i], { Color = C.ink, Thickness = 2 })
	end
	local warn = Ui.board(f, 0, 0, 100, 40, "white", { name = "WarnBoard", tilt = 0.8 })
	local warning = Ui.text(warn, 0, 0, 100, 36, "", 20, C.bad, "bold", Ui.MIDDLE)
	warning.Name = "Warn"

	-- картонка, на которой пишут маркером
	local bw = if w > 700 then 190 else 150
	local pw = w - bw - 12
	local paper = Ui.board(f, 0, HEAD, pw, BOARD, "white", { name = "Paper" })
	local under = Ui.frame(paper, 0, 0, pw, BOARD, nil, nil, { Name = "Known" })
	local hint = if o.kind == "patch" then tr("допиши слово") elseif o.kind == "poster" then tr("слово для плаката") else tr("кто выйдет на ринг?")
	local input: TextBox = Ui.make("TextBox", paper, {
		Name = "prompt", Position = UDim2.fromOffset(20, 0), Size = UDim2.new(1, -78, 1, -4), BackgroundTransparency = 1, Text = "", TextColor3 = C.ink,
		PlaceholderText = hint, PlaceholderColor3 = Color3.fromHex("#9a917e"),
		TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, ClipsDescendants = true, TextTruncate = Enum.TextTruncate.None,
	})
	box = input
	local row = Ui.frame(f, 0, HEAD + BOARD + 4, w, 60, nil, nil, { Name = "Cards" })
	local ideas = Ui.frame(f, 0, -64, w, 60, nil, nil, { Name = "Ideas" })
	local go: TextButton
	local dice = State.me.fights ~= 0 -- в первом бою хватает пяти слов
	local wipe = Ui.button(paper, pw - 58, 8, 56, 60, "", "quiet", function()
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
	-- черта под понятым словом, вопрос над непонятым; пока слово не дописано, вопроса нет
	local function marks(size: number)
		Ui.clear(under)
		local text = input.Text
		if text == "" or o.kind == "patch" or Ui.measure(text, size, "mono") > pw - 78 then
			return
		end
		local lost: { [string]: boolean } = {}
		for _, u in Lexicon.parse(text).unknown do
			lost[u] = true
		end
		local tall = size * Ui.scale(text, "mono")
		local from = 1
		for _, word in Text.words(text) do
			local a, b = text:find(word, from, true)
			if not a or not b then
				break
			end
			from = b + 1
			local x = 20 + (if a > 1 then Ui.measure(text:sub(1, a - 1), size, "mono") - 3 else 0)
			local long = Ui.measure(word, size, "mono") - 3
			if Lexicon.known(word) then
				Ui.mark(under, x, (BOARD - 4) / 2 + tall * 0.34, long, 11, "under", C.blue)
			elseif lost[Text.tokens(word)[1] or ""] and b < #text then
				Ui.text(under, x + long - 4, 0, 24, 30, "?", 24, C.red, "black", { Name = "Lost" })
			end
		end
	end
	local function look()
		local n, ok = count()
		for i, d in dots do
			d.BackgroundColor3 = if n > o.words then C.bad elseif i <= n then C.blue else C.light
		end
		pips.Visible = n >= o.words - 2 -- счёт слов нужен, когда место кончается
		wipe.Visible = o.back ~= nil or input.Text ~= ""
		local many = if n > o.words then tr("убери слов: {n}", { n = n - o.words }) else ""
		warning.Text, warn.Visible = many, many ~= ""
		if warn.Visible then
			local ww = Ui.measure(many, 20, "bold") + 28
			warn.Size, warning.Size = UDim2.fromOffset(ww, 40), UDim2.fromOffset(ww, 36)
			warn.Position = UDim2.fromOffset(tw + 28 + o.words * 17, 0)
			Ui.write(warning, many, 20, "bold")
		end
		if go then
			go:Destroy()
		end
		local label = o.button or tr("Оживить")
		go = Ui.button(f, w - bw, HEAD, bw, BOARD, label, "main", send, { off = not ok, size = Ui.fit(label, bw - 28, 32, "black", 20), name = "send", tilt = 1, under = ok })
		-- длинный промпт мельче, чтобы было видно целиком
		local size = Ui.fit(if input.Text == "" then hint else input.Text, pw - 84, 40, "mono", 20)
		Ui.write(input, nil, size, "mono")
		local fat = input:FindFirstChild("Fat") :: UIStroke?
		if fat then
			fat.Color = if input.Text == "" then input.PlaceholderColor3 else input.TextColor3
		end
		marks(size)
		ideas.Visible = input.Text == "" and not Prompt.high
	end
	deal = function()
		Ui.clear(row)
		local list = Cards.deal(input.Text, State.lang, seed, o.kind)
		local gap = 8
		local cw = (w - (if dice then 64 + gap else 0) - gap * 4) / 5
		for i, c in list do
			local b = Ui.button(row, (i - 1) * (cw + gap), 0, cw, 60, "", "label", function()
				State.play("card", 0.9 + i * 0.05)
				input.Text = Cards.add(input.Text, c)
				if input:IsFocused() then
					input.CursorPosition = #input.Text + 1
				end
			end, { name = `card-{i}`, paint = PAINT[c.sub] or "white" })
			local cap = b:FindFirstChild("Cap") :: Frame
			Ui.text(cap, 4, 0, cw - 8, 56, c.text, Ui.fit(c.text, cw - 14, 26, "mono", 20), C.ink, "mono", Ui.MIDDLE)
		end
		if dice then
			Ui.button(row, w - 64, 0, 64, 60, "", "plain", function()
				seed += 1
				deal()
			end, { icon = "dice", name = "deal", size = 26, paint = "blue" })
		end
	end

	local x = paper:FindFirstChild("icon-close", true) :: ImageLabel
	x.ImageColor3 = C.red

	-- примеры держат болельщики: нажал — он в поле, дальше правь
	if o.crowd then
		local list = table.clone(IDEAS[State.lang] or IDEAS.en)
		local at = 0
		local turn = seed % #list
		for i = 1, 3 do
			local text = list[(turn + i - 1) % #list + 1]
			local size = if w > 700 then 22 else 20
			local iw = Ui.measure(text, size, "mono") + 30
			if at + iw > w - 70 then
				break -- справа будильник
			end
			Ui.fan(ideas, at + iw / 2, -58, 100, i + 2)
			Ui.button(ideas, at, 0, iw, 60, text, "plain", function()
				State.play("card")
				input.Text = text
				if input:IsFocused() then
					input.CursorPosition = #text + 1
				end
			end, { name = `idea-{i}`, size = size, paint = ({ "yellow", "green", "orange" })[i], tilt = ({ -1.6, 1.1, -0.9 })[i] })
			at += iw + 12
		end
	end

	-- время: будильник на углу
	if o.till then
		local bell = Ui.toy(f, w - 76, -32, 76, "clock", 5)
		bell.Name = "Bell"
		local face = Ui.text(bell, 0, 8, 76, 64, "", 24, C.red, "black", Ui.MIDDLE)
		face.Name = "Clock"
		tick = function()
			local left = math.max(0, math.ceil((o.till :: number) - State.now()))
			face.Text = tostring(left)
			bell.Rotation = if left < 6 then 5 + math.sin(os.clock() * 24) * 7 else 5
		end
		tick()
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
		local head, ideas = s:FindFirstChild("Head") :: GuiObject, s:FindFirstChild("Ideas") :: GuiObject
		head.Position = UDim2.fromOffset(if up then math.max(6, Ui.top() - want.X.Offset) else 6, 0)
		local bell = s:FindFirstChild("Bell") :: GuiObject?
		if bell then -- под потолком будильнику хватает места только в строке заголовка
			local scale = bell:FindFirstChildOfClass("UIScale") or Ui.make("UIScale", bell, {})
			scale.Scale = if up then 0.62 else 1
			bell.Position = UDim2.fromOffset(s.Size.X.Offset - (if up then 250 else 76), if up then -4 else -32)
		end
		ideas.Visible = not up and (box :: TextBox).Text == ""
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
