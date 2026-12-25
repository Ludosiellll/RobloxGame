--!strict
-- Предметы как меню: подошёл — над вещью плашка с одним действием. Подсказка на экране всегда одна.
local ProximityPromptService = game:GetService("ProximityPromptService")
local Players = game:GetService("Players")

local State = require("./State")
local Style = require("./Style")
local Ui = require("./Ui")

local tr, C = State.tr, Ui.C
export type Spot = { at: CFrame, text: string, icon: string, press: () -> (), reach: number?, sub: (() -> string?)? }

local Spots = {}
local list: { [string]: { part: Part, prompt: ProximityPrompt, spot: Spot } } = {}
local folder = Instance.new("Folder")
folder.Name = "Spots"
folder.Parent = workspace

function Spots.set(key: string, spot: Spot?)
	local old = list[key]
	if old and (not spot or old.spot.text ~= spot.text or old.spot.at ~= spot.at) then
		old.part:Destroy()
		list[key] = nil
		old = nil :: any
	end
	if not spot then
		return
	elseif old then
		old.spot = spot
		return
	end
	local part = Instance.new("Part")
	part.Name = key
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow, part.Transparency = true, false, false, false, false, 1
	part.Size, part.CFrame = Vector3.one, spot.at
	local prompt = Instance.new("ProximityPrompt")
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt.Exclusivity = Enum.ProximityPromptExclusivity.OneGlobally
	prompt.RequiresLineOfSight, prompt.HoldDuration, prompt.MaxActivationDistance = false, 0, spot.reach or 9
	prompt.ActionText = tr(spot.text)
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonB
	prompt:SetAttribute("Spot", key)
	prompt.Parent = part
	prompt.Triggered:Connect(function(_by: Player)
		State.play("tap")
		list[key].spot.press()
	end)
	part.Parent = folder
	list[key] = { part = part, prompt = prompt, spot = spot }
end
function Spots.enable(on: boolean)
	ProximityPromptService.Enabled = on
end

local sign: BillboardGui? = nil
local function hide()
	if sign then
		sign:Destroy()
		sign = nil
	end
end
ProximityPromptService.PromptShown:Connect(function(prompt: ProximityPrompt, input: Enum.ProximityPromptInputType)
	local key = prompt:GetAttribute("Spot")
	local s = if key then list[key :: string] else nil
	if not s then
		return
	end
	hide()
	local text = prompt.ActionText
	local sub = if s.spot.sub then s.spot.sub() else nil
	local finger = input == Enum.ProximityPromptInputType.Touch
	local w = 58 + math.max(Ui.measure(text, 20, "bold"), if sub then Ui.measure(sub, 16) else 0) + (if finger then 0 else 34)
	local g = Ui.make("BillboardGui", nil, { Name = "SpotSign", Adornee = s.part, Size = UDim2.fromOffset(w, 58), AlwaysOnTop = true, LightInfluence = 0, Active = true, ResetOnSpawn = false })
	local b = Ui.button(g, 0, 0, w, 56, "", "plain", function()
		prompt:InputHoldBegin()
		prompt:InputHoldEnd()
	end, { name = "spot-" .. (key :: string), paint = "yellow", tilt = -1.2 })
	local cap = b:FindFirstChild("Cap") :: Frame
	if Style.toy[s.spot.icon] then
		Ui.toy(cap, 2, 6, 42, Style.toy[s.spot.icon])
	else
		Ui.icon(cap, 11, 14, 24, s.spot.icon, C.ink)
	end
	Ui.text(cap, 44, if sub then 4 else 0, w - 50, if sub then 26 else 52, text, 20, C.text, "bold")
	if sub then
		Ui.note(cap, 44, 29, w - 50, sub)
	end
	if not finger then
		local k = Ui.frame(cap, w - 38, 12, 27, 28, C.light, 5)
		Ui.text(k, 0, 0, 27, 28, if input == Enum.ProximityPromptInputType.Gamepad then "B" else "E", 20, C.ink, "bold", Ui.MIDDLE)
	end
	g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	sign = g
	Ui.pop(b, 0.7)
end)
ProximityPromptService.PromptHidden:Connect(hide)

return Spots
