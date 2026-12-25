--!strict
-- Жизнь комнаты: пыль и вспышки, жар, искры, мелкие дела и силуэт под тканью. Всё только на своей базе.
local Hardware = require("@game/ReplicatedStorage/Shared/data/Hardware") :: any
local Look = require("./Fight/Look")
local Places = require("@game/ReplicatedStorage/Shared/Places")
local Recipe = require("@game/ReplicatedStorage/Shared/Recipe") :: any
local Spots = require("./Spots")
local State = require("./State")

local Mess = {}
local folder = Instance.new("Folder")
folder.Name = "Mess"
folder.Parent = workspace

local function spot(size: number?): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Transparency = true, false, false, false, false, 1
	p.Size = Vector3.one * (size or 1)
	p.Parent = folder
	return p
end
local function emitter(parent: Instance, props: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	for k, v in props do
		(e :: any)[k] = v
	end
	e.Parent = parent
	return e
end
local function fade(a: number, b: number): NumberSequence
	return NumberSequence.new(a, b)
end

-- Один излучатель на всю комнату: переставляем и выпускаем горсть.
local puff: Part, puffs: ParticleEmitter
function Mess.dust(at: Vector3)
	if not puff then
		puff = spot(3)
		puffs = emitter(puff, { Rate = 0, Lifetime = NumberRange.new(0.5, 1), Speed = NumberRange.new(4, 9), Drag = 5, SpreadAngle = Vector2.new(180, 20), Size = NumberSequence.new(0.6, 2.4), Transparency = fade(0.45, 1), Color = ColorSequence.new(Color3.fromHex("#b9a78e")), LightInfluence = 1 })
	end
	puff.CFrame = CFrame.new(at + Vector3.new(0, 0.4, 0))
	puffs:Emit(18)
end
local lamp: Part, light: PointLight
local glare = 0
function Mess.flash(at: Vector3)
	if not lamp then
		lamp = spot()
		light = Instance.new("PointLight")
		light.Range, light.Brightness = 22, 0
		light.Parent = lamp
	end
	lamp.CFrame = CFrame.new(at)
	light.Color = State.color()
	glare = 1
end

------------------------------------------------------------------- жар и искры
local heat: { part: Part, haze: ParticleEmitter, glow: PointLight }? = nil
local zap: { part: Part, sparks: ParticleEmitter }? = nil
local hot, dark = 0, false
local function weather()
	local me = State.me
	local at = Places.plot(State.mine :: number)
	hot = me.base.hot or math.clamp((me.base.heat - me.base.cool) / math.max(1, me.base.cool), 0, 1)
	dark = me.base.watts > me.base.power
	if hot > 0 and not heat then
		local p = spot()
		p.Size = Vector3.new(20, 1, 8)
		heat = {
			part = p,
			haze = emitter(p, { Rate = 0, Lifetime = NumberRange.new(1.6, 2.6), Speed = NumberRange.new(2, 4), Size = NumberSequence.new(2.5, 5), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.86), NumberSequenceKeypoint.new(1, 1) }), Color = ColorSequence.new(Color3.fromHex("#ffb08a")), RotSpeed = NumberRange.new(-20, 20) }),
			glow = Instance.new("PointLight"),
		}
		local h = heat :: any
		h.glow.Color, h.glow.Range = Color3.fromHex("#ff4a26"), 24
		h.glow.Parent = p
	end
	if heat then
		heat.part.CFrame = at * CFrame.new(0, 3, 5)
		heat.haze.Rate = hot * 14
		heat.glow.Enabled = hot > 0
	end
	if dark and not zap then
		local p = spot(0.4)
		zap = { part = p, sparks = emitter(p, { Rate = 0, Lifetime = NumberRange.new(0.25, 0.6), Speed = NumberRange.new(10, 20), Acceleration = Vector3.new(0, -50, 0), SpreadAngle = Vector2.new(70, 70), Size = fade(0.22, 0.02), Color = ColorSequence.new(Color3.fromHex("#ffd873")), LightEmission = 1, LightInfluence = 0 }) }
	end
	if zap then
		zap.part.CFrame = at * Places.slot(1, "power", 1) * CFrame.new(0, 4, 1)
	end
end

------------------------------------------------------------------- мелкие дела
-- Каждое дело — несколько нажатий на вещи подряд: 5–15 секунд руками.
local CHORES: { [string]: { text: string, icon: string, sound: string, at: { CFrame }, color: string, size: Vector3 } } = {
	power = { text = "Подними рубильник", icon = "power", sound = "bolt", color = "#ffd23c", size = Vector3.new(0.5, 1.2, 0.5), at = { Places.slot(1, "power", 1) * CFrame.new(0, 4.4, 1.2), Places.slot(1, "power", 1) * CFrame.new(0.9, 4.4, 1.2) } },
	rat = { text = "Прогони крысу", icon = "spark", sound = "broom", color = "#6b5a4e", size = Vector3.new(0.9, 0.7, 1.6), at = { CFrame.new(-7, 0.4, 2), CFrame.new(5, 0.4, -2), CFrame.new(-2, 0.4, -6) } },
	bug = { text = "Хлопни баг", icon = "spark", sound = "broom", color = "#e8493a", size = Vector3.new(0.8, 0.5, 1), at = { Places.desk() * CFrame.new(0, 4.4, 0.6), Places.desk() * CFrame.new(1.6, 3.4, 0.9) } },
	dust = { text = "Сбей пыль", icon = "broom", sound = "broom", color = "#b9a78e", size = Vector3.new(2.6, 0.5, 2), at = {} },
}
local chore: string? = nil
local id = 0 -- номер дела у сервера
local done = 0
local thing: Part? = nil
local function points(kind: string): { CFrame }
	if kind ~= "dust" then
		return CHORES[kind].at
	end
	local out = {}
	for slot, id in State.me.base.slots do
		local it, s = Hardware.byId[id], Places.parse(slot)
		if it and s and it.kind == "compute" and s.floor == 1 and #out < 3 then
			table.insert(out, Places.slot(1, "compute", s.n) * CFrame.new(0, 5.2, 0.4))
		end
	end
	if #out == 0 then
		table.insert(out, Places.desk() * CFrame.new(0, 4.2, 0.4))
	end
	return out
end
local function nextPoint()
	local kind = chore :: string
	local c, list = CHORES[kind], points(kind)
	if done >= #list then
		Spots.set("chore", nil)
		if thing then
			thing:Destroy()
			thing = nil
		end
		State.go("chores", State.me.chore and State.me.chore.id)
		return
	end
	local at = Places.plot(State.mine :: number) * list[done + 1]
	if not thing then
		local p = spot()
		p.Transparency, p.Color, p.Size, p.Material = 0, Color3.fromHex(c.color), c.size, if kind == "dust" then Enum.Material.Sand else Enum.Material.SmoothPlastic
		thing = p
	end
	(thing :: Part).CFrame = at
	Spots.set("chore", { at = at, text = c.text, icon = c.icon, reach = 11, press = function()
		done += 1
		State.play(c.sound, 0.9 + done * 0.1)
		Mess.dust(at.Position)
		nextPoint()
	end })
end
local function chores()
	local now = State.me.chore
	local kind: string? = if now and CHORES[now.kind] then now.kind else nil
	if (if kind then now.id else 0) ~= id then
		chore, done, id = kind, 0, if kind then now.id else 0
		if thing then
			thing:Destroy()
			thing = nil
		end
		if kind then
			nextPoint()
		else
			Spots.set("chore", nil)
		end
	end
end

------------------------------------------------------------------ ночь: силуэт под тканью
local Puppet: any = nil
local sleeper: any = nil
local sleeping = ""
local born: any = nil
local bornAt = 0
local function make(word: string, cloth: boolean): any
	local m = script.Parent:FindFirstChild("Puppet")
	Puppet = Puppet or (m and (require :: any)(m))
	if not Puppet then
		return nil
	end
	local ok, p = pcall(function()
		return Puppet.new(Look.build(Recipe.new(word)), 1.4, folder)
	end)
	if not ok then
		return nil
	end
	if cloth then
		for _, d in folder:GetDescendants() do
			if d:IsA("BasePart") and d:FindFirstAncestorOfClass("Model") then
				d.Color, d.Material, d.Reflectance = Color3.fromHex("#6e2c33"), Enum.Material.Fabric, 0
			end
		end
	end
	return p
end
local function night()
	local n = State.me.night
	local word = if n then n.word else ""
	if word ~= sleeping then
		if sleeper then
			Puppet.destroy(sleeper)
			sleeper = nil
		end
		sleeping = word
		if word ~= "" then
			sleeper = make(word, true)
		end
	end
end
-- Утро: ткань слетает, под ней боец.
function Mess.reveal(word: string)
	if sleeper then
		Puppet.destroy(sleeper)
		sleeper, sleeping = nil, ""
	end
	if born then
		Puppet.destroy(born)
	end
	born, bornAt = make(word, false), os.clock()
	State.play("cloth")
	if born then
		Puppet.play(born, "born")
	end
	if State.mine then
		Mess.dust((Places.plot(State.mine) * Places.spot("night")).Position)
	end
end

function Mess.sync()
	if State.me and State.mine then
		weather()
		chores()
		night()
	end
end
function Mess.step(t: number, dt: number)
	if glare > 0 and light then
		glare = math.max(0, glare - dt * 1.6)
		light.Brightness = glare * 4
	end
	if heat and hot > 0 then
		heat.glow.Brightness = hot * (1.6 + 0.5 * math.sin(t * 2.1))
	end
	if zap and dark and math.random() < dt * 0.9 then
		zap.sparks:Emit(math.random(6, 16))
		State.play("spark", 1, 0.5)
	end
	if thing and chore == "rat" then
		thing.CFrame *= CFrame.Angles(0, math.sin(t * 14) * 0.05, 0)
	end
	if State.mine and (sleeper or born) then
		local at = Places.plot(State.mine) * Places.spot("night")
		if sleeper then
			Puppet.step(sleeper, at * CFrame.new(0, math.sin(t * 1.4) * 0.05, 0), dt * 0.3)
		end
		if born then
			Puppet.step(born, at, dt)
			if os.clock() - bornAt > 8 then
				Puppet.destroy(born)
				born = nil
			end
		end
	end
end

return Mess
