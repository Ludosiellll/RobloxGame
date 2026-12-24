--!strict
-- Камера. За ноутбуком и в бою её ставит игра, на прогулке — сам Roblox.
local Places = require("@game/ReplicatedStorage/Shared/Places")

export type Shot = { place: number, x: number, y: number, half: number, tall: number, tilt: number, dock: number }
local View = {}
local pos, look = Vector3.zero, Vector3.zero
local shake, held = 0, false
View.snap = false

function View.shake(k: number)
	shake = math.min(0.6, shake + k)
end

function View.free()
	if held then
		held = false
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

-- half и tall — сколько единиц боя вправо и вверх от середины должно влезть, dock — доля экрана под нижней панелью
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
	local d = math.max(s.half / (tan * aspect), s.tall / (tan * (1 - s.dock)))
	-- середина сцены — в середине свободной части экрана
	local wantLook = Vector3.new(s.x, s.y - tan * d * s.dock * 0.98, 0)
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
end

return View
