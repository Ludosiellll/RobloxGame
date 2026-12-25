--!strict
-- «Поделиться» и съёмка: снимок или видео средствами Roblox, если они есть на устройстве. Нет — говорим честно.
local State = require("../State")
local Style = require("../Style")
local Ui = require("../Ui")

local Share = {}
local CaptureService: any = nil
pcall(function()
	CaptureService = game:GetService("CaptureService")
end)
local filming = false
local busy = false

local function offer(capture: any)
	local ok = pcall(function()
		CaptureService:PromptShareCapture(capture, "", function() end, function() end)
	end)
	if not ok then
		pcall(function()
			CaptureService:PromptSaveCapturesToGallery({ capture }, function() end)
		end)
	end
end

-- before прячет кнопки, after возвращает; fail — если снимок не вышел
function Share.picture(before: () -> (), after: () -> (), fail: () -> ())
	if busy then
		return
	end
	busy = true
	before()
	State.play("chime", 1.5)
	task.delay(0.12, function()
		local done = false
		local function finish(capture: any?)
			if done then
				return
			end
			done, busy = true, false
			after()
			if capture then
				offer(capture)
			else
				fail()
			end
		end
		local ok = pcall(function()
			CaptureService:CaptureScreenshot(finish)
		end)
		if not ok then
			finish(nil)
		end
		task.delay(4, finish)
	end)
end

function Share.film(on: boolean)
	if on == filming then
		return
	end
	filming = on
	pcall(function()
		if on then
			CaptureService:StartVideoCaptureAsync(function(capture: any)
				if capture then
					offer(capture)
				end
			end, {})
		else
			CaptureService:StopVideoCapture()
		end
	end)
end

-- Кнопка съёмки: камера из простых фигур и слово под ней. Слово «Снять» дети читали как «сдаться».
function Share.button(root: Instance, x: number, y: number, press: () -> ()): TextButton
	local b = Ui.button(root, x, y, 92, 60, "", "plain", press, { name = "film", size = 20, paint = "yellow" })
	b.ZIndex = 2
	local cap = b:FindFirstChild("Cap") :: Frame
	local icon = Ui.frame(cap, 31, 6, 30, 22, nil, nil, { Name = "icon-camera" })
	Ui.frame(icon, 0, 2, 20, 18, Ui.C.text, 4)
	Ui.frame(icon, 4, 6, 6, 6, Style.paint.yellow, 3)
	local lens = Ui.frame(icon, 19, 6, 10, 10, Ui.C.text, 1, { Rotation = 45 })
	lens.ZIndex = 0
	Ui.text(cap, 0, 27, 92, 26, State.tr("Видео"), 20, Ui.C.text, "bold", Ui.MIDDLE)
	return b
end

return Share
