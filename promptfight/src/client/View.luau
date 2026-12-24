--!strict
-- Камера. За ноутбуком и в бою её ставит игра, на прогулке — сам Roblox.
local Places = require("@game/ReplicatedStorage/Shared/Places")

export type Shot = { place: number, x: number, y: number, half: number, tall: number, tilt: number, dock: number, roof: number }
local View = {}
local pos, look = Vector3.zero, Vector3.zero
local shake, held = 0, false
View.snap = false

local lamp = Instance.new("Part")
lamp.Name = "Lamp"
lamp.Anchored, lamp.CanCollide, lamp.CanQuery, lamp.CanTouch, lamp.CastShadow = true, false, false, false, false
lamp.Transparency, lamp.Size = 1, Vector3.one
lamp.Parent = workspace
local light = Instance.new("PointLight")
light.Brightness, light.Color, light.Shadows, light.Enabled = 1.1, Color3.fromHex("#fff0da"), false, false
light.Parent = lamp

function View.shake(k: number)
	shake = math.min(0.6, shake + k)
end

function View.free()
	if held then
		held = false
		light.Enabled = false
		local cam = workspace.CurrentCamera
		cam.CameraType = Enum.CameraType.Custom
		cam.FieldOfView = 70
		local c = game:GetService("Players").LocalPlayer.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		if h then
			cam.CameraSubject = h
		end
	end
end

-- half и tall — сколько единиц боя вправо и вверх от середины должно влезть, dock и roof — доли экрана под нижней карточкой и под верхней полосой
function View.aim(s: Shot, t: number, dt: number)
	local cam = workspace.CurrentCamera
	local place = Places.list[s.place]
	if not held or cam.CameraType ~= Enum.CameraType.Scriptable then
		held = true
		cam.CameraType = Enum.CameraType.Scriptable
		cam.FieldOfView = 38
		View.snap = true
	end
	local size = cam.ViewportSize
	local aspect = size.X / math.max(1, size.Y)
	local tan = math.tan(math.rad(19))
	local roof = s.roof
	local d = math.max(s.half / (tan * aspect), s.tall / (tan * (1 - s.dock - roof)))
	-- середина сцены — в середине свободной части экрана
	local wantLook = Vector3.new(s.x, s.y - tan * d * (s.dock - roof) * 0.98, 0)
	local wantPos = Vector3.new(s.x + math.sin(t / 5.2) * 0.5, wantLook.Y + d * math.sin(s.tilt), d * math.cos(s.tilt))
	local k = if View.snap then 1 else 1 - math.exp(-dt * 3.4)
	wantPos, wantLook = place.at * (wantPos * place.unit), place.at * (wantLook * place.unit)
	View.snap = false
	pos = pos:Lerp(wantPos, k)
	look = look:Lerp(wantLook, k)
	shake *= math.exp(-dt * 7)
	local jolt = Vector3.new(math.random() - 0.5, math.random() - 0.5, 0) * shake * place.unit
	local from = pos + jolt
	from = Vector3.new(from.X, math.max(from.Y, 1.5), from.Z)
	cam.CFrame = CFrame.lookAt(from, look)
	-- свет со стороны зрителя: половина ноутбуков стоит спиной к солнцу, а лица бойцов нужны всегда
	lamp.CFrame = place.at * CFrame.new(Vector3.new(-15, 9, 9) * place.unit)
	light.Range = 60
	light.Enabled = place.unit < 4 -- большая клавиатура и так лицом к солнцу
end

return View
