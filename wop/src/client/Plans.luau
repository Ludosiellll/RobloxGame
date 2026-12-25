--!strict
-- Куда расти: на пустых местах своей базы полупрозрачные силуэты железа, у следующей покупки ценник. Нажал на ценник — купил или выбрал.
local Players = game:GetService("Players")

local Body = require("./Body")
local Crate = require("./Crate")
local Next = require("./Next")
local Places = require("@game/ReplicatedStorage/Shared/Places")
local Portrait = require("./Portrait")
local State = require("./State")
local Ui = require("./Ui")

local C = Ui.C
local Plans = {}
local MOST = 12 -- силуэтов сразу: дальше базе и так есть что показать
local folder = Instance.new("Folder")
folder.Name = "Plans"
folder.Parent = workspace
local shown: { [string]: { key: string, model: Model } } = {}
local tag: BillboardGui? = nil
local tagKey = ""

-- Из модели остаётся только форма: один цвет, без картинок, света и столкновений.
local function shade(m: Model, main: boolean)
	for _, x in m:GetDescendants() do
		if x:IsA("BasePart") then
			x.Anchored, x.CanCollide, x.CanQuery, x.CanTouch, x.CastShadow = true, false, false, false, false
			x.Material, x.Color, x.Transparency = Enum.Material.SmoothPlastic, if main then State.color() else C.tape, if main then 0.4 else 0.55
			if x:IsA("MeshPart") then
				x.TextureID = ""
			end
		elseif x:IsA("SurfaceAppearance") or x:IsA("Light") or x:IsA("ParticleEmitter") or x:IsA("SurfaceGui") or x:IsA("Decal") then
			x:Destroy()
		end
	end
end
local function price(buy: Next.Buy?, plot: CFrame)
	local key = if buy then `{buy.slot}|{buy.price}|{State.me.tokens >= buy.price}|{State.me.ai}|{plot.Position}` else ""
	if key == tagKey then
		return
	end
	tagKey = key
	if tag then
		(tag.Adornee :: Instance):Destroy()
		tag:Destroy()
		tag = nil
	end
	if not buy then
		return
	end
	local s = Places.parse(buy.slot) :: any
	local at = Instance.new("Part")
	at.Name, at.Anchored, at.CanCollide, at.CanQuery, at.CanTouch, at.Transparency = "PlanTag", true, false, false, false, 1
	at.Size, at.CFrame = Vector3.one * 0.2, plot * Places.slot(s.floor, s.kind, s.n) * CFrame.new(0, 0.2, -1.6)
	at.Parent = folder
	local text = if buy.price > 0 then Ui.num(buy.price) else State.tr("Бесплатно")
	local w = 62 + Ui.measure(text, 22, "black")
	local g = Ui.make("BillboardGui", nil, { Name = "PlanTag", Adornee = at, Size = UDim2.fromOffset(w, 52), SizeOffset = Vector2.new(0, -0.5), AlwaysOnTop = true, LightInfluence = 0, Active = true, ResetOnSpawn = false, MaxDistance = 70, Enabled = State.screen == "base" })
	Ui.button(g, 0, 0, w, 52, text, if State.me.tokens >= buy.price then "main" else "plain", function()
		Next.go(buy.slot)
	end, { name = "plan", icon = "token", size = 22 })
	g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	tag = g
end

function Plans.sync()
	local me, mine = State.me, State.mine
	local want: { [string]: { it: any, main: boolean } } = {}
	-- первое поколение: зовём купить один компьютер, остальное потом
	local new = me ~= nil and me.gen < 2
	local buy = if me and mine and me.ai and me.fights > 0 and not (new and not Next.first()) then Next.pick() else nil
	if buy then
		for n, x in Next.all() do
			if (n <= MOST and not new or x.slot == buy.slot) and not Crate.waiting[x.slot] then
				want[x.slot] = { it = x.it, main = x.slot == buy.slot }
			end
		end
	end
	local plot = if mine then Places.plot(mine) else CFrame.identity
	for slot, old in shown do
		local w = want[slot]
		if not w or old.key ~= `{w.it.id}{w.main}{mine}{me.ai}` then
			old.model:Destroy()
			shown[slot] = nil
		end
	end
	for slot, w in want do
		if not shown[slot] then
			local s = Places.parse(slot) :: any
			local m = Portrait.thing(w.it.id)
			m:SetAttribute("Plan", slot)
			shade(m, w.main)
			Body.put(Body.of(m), plot * Places.slot(s.floor, s.kind, s.n))
			m.Parent = folder
			shown[slot] = { key = `{w.it.id}{w.main}{mine}{me.ai}`, model = m }
		end
	end
	price(buy, plot)
end
-- Под страницами и в бою ценника нет.
State.onChange(function()
	if tag then
		tag.Enabled = State.screen == "base"
	end
end)

return Plans
