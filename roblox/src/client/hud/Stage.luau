--!strict
-- Полотна интерфейса и размеры экрана. Одни на всех: кнопку заводит Input, остальное Hud.

local GuiService = game:GetService("GuiService")
local LocalizationService = game:GetService("LocalizationService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Text = require("@game/ReplicatedStorage/Shared/core/Text")
local Place = require("./Place")

export type Device = "touch" | "keys" | "pad"
export type Stage = {
	hud: ScreenGui, -- в безопасной области: кнопки, часы, строка
	world: ScreenGui, -- во весь экран: знаки над головами и стрелка
	result: ScreenGui,
	screen: Place.Screen,
	device: Device,
	version: number, -- растёт, когда всё пора нарисовать заново
	say: (key: string, args: any?) -> string,
}

local Stage = {}

local stage: Stage? = nil
local seen = ""

local function gui(parent: Instance, name: string, order: number, insets: Enum.ScreenInsets): ScreenGui
	local g = Instance.new("ScreenGui")
	g.Name = name
	g.DisplayOrder = order
	g.ScreenInsets = insets
	g.ResetOnSpawn = false
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.Parent = parent
	return g
end

local function device(): Device
	local preferred = UserInputService.PreferredInput
	if preferred == Enum.PreferredInput.Touch then
		return "touch"
	end
	return if preferred == Enum.PreferredInput.KeyboardAndMouse then "keys" else "pad"
end

-- Настоящая кнопка прыжка, если Roblox её уже нарисовал: x, y, сторона в координатах hud.
local function jumpButton(player: Player, hud: ScreenGui): { number }?
	local gui0 = (player:FindFirstChildOfClass("PlayerGui") :: any):FindFirstChild("TouchGui")
	local frame = gui0 and gui0:FindFirstChild("TouchControlFrame")
	local jump = frame and frame:FindFirstChild("JumpButton")
	if jump and jump:IsA("GuiObject") and jump.AbsoluteSize.X > 20 then
		local at = jump.AbsolutePosition - hud.AbsolutePosition
		return { math.round(at.X), math.round(at.Y), math.round(jump.AbsoluteSize.X) }
	end
	return nil
end

function Stage.get(player: Player): Stage
	if not stage then
		local home = player:WaitForChild("PlayerGui")
		local lang = if LocalizationService.RobloxLocaleId:sub(1, 2) == "ru" then "ru" else "en"
		stage = {
			world = gui(home, "HudWorld", 8, Enum.ScreenInsets.None),
			hud = gui(home, "Hud", 10, Enum.ScreenInsets.CoreUISafeInsets),
			result = gui(home, "HudResult", 20, Enum.ScreenInsets.CoreUISafeInsets),
			screen = { w = 0, h = 0, unit = 1, touch = false },
			device = "keys",
			version = 0,
			say = function(key: string, args: any?): string
				return Text.get(lang, key, args)
			end,
		}
		Stage.refresh(player)
	end
	return stage :: Stage
end

-- Проверяет, не сменились ли размер экрана и способ управления.
function Stage.refresh(player: Player)
	local s = stage :: Stage
	local size = s.hud.AbsoluteSize
	local now = device()
	local jump = if now == "touch" then jumpButton(player, s.hud) else nil
	local mark = `{size.X}x{size.Y} {now} {if jump then table.concat(jump, " ") else ""}`
	if mark == seen or size.X < 1 then
		return
	end
	seen = mark
	s.device = now
	s.screen = { w = size.X, h = size.Y, unit = Place.unit(size.X, size.Y), touch = now == "touch", jump = jump }
	s.version += 1
end

function Stage.viewport(): Vector2
	local camera = Workspace.CurrentCamera
	return if camera then camera.ViewportSize else Vector2.new(1280, 720)
end

function Stage.calm(): boolean
	return GuiService.ReducedMotionEnabled
end

return Stage
