--!strict
-- Боец или вещь в окошке. Живое окно одно на экран (live), остальные стоят на месте и ничего не стоят процессору.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Hardware = require("@game/ReplicatedStorage/Shared/data/Hardware") :: any
local Recipe = require("@game/ReplicatedStorage/Shared/Recipe") :: any
local Ui = require("./Ui")

local Portrait = {}
export type Options = { live: boolean?, dark: boolean?, bright: boolean?, turn: number?, near: number?, face: any?, avatar: any? } -- face: чужой боец «я» и его вид; avatar: мой вид для своих промптов

local Puppet: any = nil
local function puppet(): any
	if not Puppet then
		local m = script.Parent:FindFirstChild("Puppet")
		Puppet = if m then (require :: any)(m) else nil
	end
	return Puppet
end

local function window(parent: Instance, x: number, y: number, w: number, h: number, dark: boolean?, bright: boolean?): (ViewportFrame, Camera)
	local v = Ui.make("ViewportFrame", parent, {
		Name = "Portrait", Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, Ambient = Color3.fromHex(if dark then "#0b0d10" elseif bright then "#d6d8de" else "#8d8b93"), LightColor = Color3.fromHex(if dark then "#20262c" elseif bright then "#ffffff" else "#fff0dc"), LightDirection = Vector3.new(-0.6, -1, -0.9),
	})
	local cam = Instance.new("Camera")
	cam.FieldOfView = 24
	cam.Parent = v
	v.CurrentCamera = cam
	return v, cam
end

-- Камера так, чтобы всё влезло.
local function frame(cam: Camera, top: Instance, w: number, h: number, near: number, turn: CFrame)
	local low: Vector3, high: Vector3 = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, p in top:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 then
			local s = p.Size / 2
			local r, u, l = p.CFrame.RightVector * s.X, p.CFrame.UpVector * s.Y, p.CFrame.LookVector * s.Z
			local e = Vector3.new(math.abs(r.X) + math.abs(u.X) + math.abs(l.X), math.abs(r.Y) + math.abs(u.Y) + math.abs(l.Y), math.abs(r.Z) + math.abs(u.Z) + math.abs(l.Z))
			low = low:Min(p.Position - e) :: Vector3
			high = high:Max(p.Position + e) :: Vector3
		end
	end
	if low.X > high.X then
		return
	end
	local mid, size = (low + high) / 2, high - low
	local tan = math.tan(math.rad(12))
	local wide = math.sqrt(size.X ^ 2 + size.Z ^ 2) * 0.86
	local d = math.max(size.Y / 2 / tan, wide / 2 / (tan * w / h)) * near + wide / 2
	cam.CFrame = CFrame.lookAt(mid + turn:VectorToWorldSpace(Vector3.new(0, 0.16, 1)).Unit * d, mid)
end

local running: { [Instance]: (number) -> () } = {}
local now = 0
function Portrait.step(dt: number)
	now += dt
	for v, fn in running do
		if v.Parent and v:IsDescendantOf(game) then
			fn(dt)
		else
			running[v] = nil
		end
	end
end

-- Боец по рецепту (Types.Recipe).
function Portrait.window(parent: Instance, recipe: any, x: number, y: number, w: number, h: number, o: Options?): ViewportFrame
	local opt: Options = o or {}
	local v, cam = window(parent, x, y, w, h, opt.dark)
	local P = puppet()
	task.defer(function()
		if not v.Parent or not P then
			return
		end
		local world = Instance.new("WorldModel")
		world.Parent = v
		local p = P.new(Recipe.build(recipe), 1, world)
		local at = CFrame.Angles(0, opt.turn or 0.45, 0)
		P.step(p, at, 0)
		P.flush()
		frame(cam, world, w, h, opt.near or 1.08, CFrame.identity)
		if opt.live then
			P.mood(p, "sly")
			running[v] = function(dt: number)
				P.step(p, CFrame.Angles(0, 0.45 + math.sin(now * 0.7) * 0.5, 0), dt)
			end
		end
		if opt.dark then
			for _, d in world:GetDescendants() do
				if d:IsA("BasePart") then
					d.Color = Color3.fromHex("#1b2024")
					d.Material = Enum.Material.SmoothPlastic
				end
			end
		end
	end)
	return v
end
-- Из слов: альбом, охранник, пленный.
function Portrait.prompt(parent: Instance, prompt: string, ai: string, x: number, y: number, w: number, h: number, o: Options?): ViewportFrame
	local face = o and o.face
	return Portrait.window(parent, { me = if face then true else nil, avatar = face or o and o.avatar, prompt = prompt, ai = ai, nick = "", user = 0, bot = true, ghost = false, power = 1, accuracy = 1, heat = 0, patches = 0, seed = 1 }, x, y, w, h, o)
end

---------------------------------------------------------------------------- вещи
-- Модель вещи: настоящая из Props, а пока её нет — коробка тех же размеров и цвета.
local BOX: { [string]: { any } } = {
	compute = { Vector3.new(3, 5, 2.6), "#23292c" }, power = { Vector3.new(2, 3.4, 1.4), "#d8a12c" }, cool = { Vector3.new(2.4, 3, 1.6), "#bfc9cc" }, decor = { Vector3.new(2, 2.6, 2), "#8a5a34" },
}
function Portrait.thing(id: string): Model
	local props = ReplicatedStorage:FindFirstChild("Props")
	local real = props and props:FindFirstChild(id)
	if real then
		local m = real:Clone()
		if m:IsA("Model") then
			return m
		end
		local wrap = Instance.new("Model")
		wrap.Name = id
		m.Parent = wrap
		if m:IsA("BasePart") then
			wrap.PrimaryPart = m
		end
		return wrap
	end
	local it = Hardware.byId[id]
	local k = BOX[if it then it.kind else "decor"]
	local size: Vector3 = k[1]
	if it then
		size *= math.min(1.5, 0.62 + it.tier * 0.1)
	end
	local m = Instance.new("Model")
	m.Name = id
	m:SetAttribute("Box", true)
	local function part(s: Vector3, at: CFrame, color: Color3, material: Enum.Material?): Part
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Size, p.CFrame, p.Color, p.Material = s, at, color, material or Enum.Material.SmoothPlastic
		p.Parent = m
		return p
	end
	m.PrimaryPart = part(size, CFrame.new(0, size.Y / 2, 0), Color3.fromHex(k[2]))
	if it and it.kind == "compute" then
		for i = 1, math.min(6, it.tier + 1) do
			part(Vector3.new(size.X * 0.8, 0.12, 0.05), CFrame.new(0, size.Y * i / (math.min(6, it.tier + 1) + 1), size.Z / 2 + 0.02), Color3.fromHex("#7ddc8c"), Enum.Material.Neon)
		end
	end
	return m
end
function Portrait.item(parent: Instance, id: string, x: number, y: number, w: number, h: number, o: Options?): ViewportFrame
	local opt: Options = o or {}
	local v, cam = window(parent, x, y, w, h, opt.dark, opt.bright)
	local m = Portrait.thing(id)
	m.Parent = v
	frame(cam, m, w, h, opt.near or 1.04, CFrame.Angles(0, opt.turn or 0.6, 0) * CFrame.Angles(-0.12, 0, 0))
	return v
end

return Portrait
