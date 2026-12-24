--!strict
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local State = require("../State")
local Ui = require("../Ui")

local tr, C = State.tr, Ui.C

local function draw(P: any)
	local w = math.min(560, P.w - 20)
	local x = (P.w - w) / 2
	-- поле стоит вверху страницы: клавиатура телефона занимает нижнюю половину
	local paper = Ui.sticker(P.f, x, 8, w - 170, 58)
	local input: TextBox = Ui.make("TextBox", paper, { Name = "code", Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -28, 1, 0), BackgroundTransparency = 1, Text = "", TextSize = 24, TextColor3 = C.ink, FontFace = Ui.font.mono, PlaceholderText = tr("код"), PlaceholderColor3 = Color3.fromHex("#8d8a82"), TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, ClipsDescendants = true })
	local function send()
		if #input.Text > 0 then
			State.go("code", input.Text)
			input.Text = ""
		else
			input:CaptureFocus()
		end
	end
	Ui.button(P.f, x + w - 160, 8, 160, 58, tr("Ввести"), "main", send, { name = "send-code", size = 20 })
	input.FocusLost:Connect(function(entered)
		if entered then
			send()
		end
	end)
	Ui.text(P.f, x, 78, w, 44, tr("Коды мы пишем в описании игры и в группе."), 16, C.dim, "body", Ui.WRAP)
	local list = State.me.codes
	if #list > 0 then
		Ui.text(P.f, x, 118, w, 44, tr("Уже введены: {list}", { list = table.concat(list, ", ") }), 15, C.dim, "body", Ui.WRAP)
	end
	if not UserInputService.TouchEnabled and not GuiService.SelectedObject then
		task.defer(input.CaptureFocus, input)
	end
end

return { title = "Ввести код", draw = draw, keep = true }
