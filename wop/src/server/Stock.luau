--!strict
-- Склад моделей: грузит всё из data/Props и складывает заготовки в ReplicatedStorage.Props.
-- У заготовки начало координат — точка опоры, лицо +Z, части названы: main, glow (неон), glass, spin…, lid…; screen_<имя> — плоский экран под SurfaceGui (грань Front).
local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Props = require("@game/ReplicatedStorage/Shared/data/Props") :: any

local Stock = {}
local folder = Instance.new("Folder")
folder.Name = "Props"
local ready: { [string]: Model } = {}
local gone: { [string]: boolean } = {}
Stock.left = 0

local FLIP = CFrame.Angles(0, math.pi, 0) -- загрузчик Roblox разворачивает glb лицом к −Z
local BIG = 10 -- тень бросает только крупное

local function shape(name: string, from: Instance): Model
	local info = Props[name]
	local m = Instance.new("Model")
	m.Name = name
	for _, d in from:GetDescendants() do
		if not d:IsA("MeshPart") then
			continue
		end
		local p = d:Clone()
		local own = info.parts[p.Name]
		p.CFrame = FLIP * d.CFrame
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = true, false, false, false, true
		p.CastShadow = math.max(p.Size.X, p.Size.Y, p.Size.Z) >= BIG
		p.Color = Color3.new(1, 1, 1)
		if p.Name:find("glow$") then
			p.Material, p.CastShadow = Enum.Material.Neon, false
		elseif p.Name:find("glass$") then
			p.Material, p.Transparency, p.CastShadow = Enum.Material.Glass, 0.6, false
		end
		if own and own.joint then
			p.PivotOffset = p.CFrame:ToObjectSpace(CFrame.new(own.joint)) -- поворачивать часть через PivotTo
			p:SetAttribute("Joint", own.joint)
		end
		p.Parent = m
	end
	for key, s in info.screens or {} do
		local p = Instance.new("Part")
		p.Name = `screen_{key}`
		p.Size = Vector3.new(s.w, s.h, 0.05)
		p.CFrame = CFrame.lookAt(s.at, s.at + s.look, s.up)
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material, p.Color = Enum.Material.SmoothPlastic, Color3.fromHex("#07090c")
		p.Parent = m
	end
	m.WorldPivot = CFrame.identity
	m:SetAttribute("Foot", CFrame.identity)
	m:SetAttribute("Prop", name)
	return m
end

-- Раскрытая коробка: та же, крышки отогнуты.
local function open(m: Model): Model
	local o = m:Clone()
	o.Name = m.Name .. "_open"
	for n, turn in { CFrame.Angles(math.rad(125), 0, 0), CFrame.Angles(math.rad(-120), 0, 0), CFrame.Angles(0, 0, math.rad(115)), CFrame.Angles(0, 0, math.rad(-128)) } do
		local flap = o:FindFirstChild(`flap{n}`)
		if flap and flap:IsA("BasePart") then
			flap:PivotTo(flap:GetPivot() * turn)
		end
	end
	return o
end

function Stock.load()
	folder.Parent = ReplicatedStorage
	for name, info in Props do
		Stock.left += 1
		task.spawn(function()
			for try = 1, 4 do
				local ok, got = pcall(InsertService.LoadAsset, InsertService, info.id)
				if ok and got then
					local m = shape(name, got)
					m.Parent = folder
					ready[name] = m
					if m:FindFirstChild("flap1") then
						open(m).Parent = folder
					end
					got:Destroy()
					break
				elseif try == 4 then
					warn(`[Stock] {name}: {got}`)
				else
					task.wait(try * 1.5)
				end
			end
			gone[name] = ready[name] == nil
			Stock.left -= 1
		end)
	end
end

-- Поставить копию. Модель ещё едет — встанет, когда приедет. stretch — растянуть, k — увеличить целиком.
function Stock.put(name: string, at: CFrame, parent: Instance, more: { stretch: Vector3?, scale: number?, shadow: boolean?, done: ((Model) -> ())? }?)
	local o = (more or {}) :: any
	local function set(from: Model): ()
		if not parent:IsDescendantOf(game) and parent.Parent == nil and parent:GetAttribute("Gone") then
			return
		end
		local m = from:Clone()
		if o.stretch then -- панель из одной сетки
			for _, p in m:GetChildren() do
				if p:IsA("BasePart") then
					p.Size *= o.stretch
					p.CFrame = CFrame.new(p.Position * o.stretch) * p.CFrame.Rotation
				end
			end
		end
		if o.scale then
			m:ScaleTo(o.scale)
		end
		if o.shadow ~= nil then
			for _, p in m:GetChildren() do
				if p:IsA("BasePart") then
					p.CastShadow = o.shadow
				end
			end
		end
		m:PivotTo(at)
		m.Parent = parent
		local done = o.done :: ((Model) -> ())?
		if done then
			done(m)
		end
	end
	local now = ready[name]
	if now then
		set(now)
	elseif Props[name] and not gone[name] then
		task.spawn(function()
			while not ready[name] and gone[name] == nil do
				task.wait(0.1)
			end
			if ready[name] then
				set(ready[name])
			end
		end)
	end
end

return Stock
