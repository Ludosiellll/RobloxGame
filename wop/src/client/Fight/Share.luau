--!strict
-- «Поделиться» и съёмка: снимок или видео средствами Roblox, если они есть на устройстве. Нет — говорим честно.
local State = require("../State")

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

return Share
