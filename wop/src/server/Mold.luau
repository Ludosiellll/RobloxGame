--!strict
-- Форма для лепки: что просить у GenerationService по виду бойца и как из ответа сделать модель с нашими именами частей (docs/DREAM.md).
local Passport = require("@game/ReplicatedStorage/Shared/core/Passport")
local Rng = require("@game/ReplicatedStorage/Shared/core/Rng")

local Mold = {}
type Kind = { size: Vector3, parts: { { string } } } -- имя у нас, имя в запросе; пары «левая, правая» стоят рядом

-- Больше восьми частей служба не берёт: «Schema is not a valid type».
Mold.kinds = {
	person = { size = Vector3.new(5, 5, 3), parts = {
		{ "head", "head" }, { "body", "body" }, { "armL", "left upper arm" }, { "foreL", "left forearm with hand" }, { "armR", "right upper arm" }, { "foreR", "right forearm with hand" }, { "legL", "left leg" }, { "legR", "right leg" },
	} },
	beast = { size = Vector3.new(4, 3, 5), parts = {
		{ "head", "head" }, { "body", "body" }, { "legFL", "front left leg" }, { "legFR", "front right leg" }, { "legBL", "back left leg" }, { "legBR", "back right leg" }, { "tail", "tail" },
	} },
	winged = { size = Vector3.new(6, 4, 5), parts = {
		{ "head", "head" }, { "body", "body" }, { "wingL", "left wing" }, { "wingR", "right wing" }, { "legL", "left leg" }, { "legR", "right leg" }, { "tail", "tail" },
	} },
	car = { size = Vector3.new(4, 3, 6), parts = {
		{ "body", "body" }, { "wheelFL", "front left wheel" }, { "wheelFR", "front right wheel" }, { "wheelBL", "back left wheel" }, { "wheelBR", "back right wheel" },
	} },
	thing = { size = Vector3.new(4, 5, 4), parts = { { "body", "body" } } },
} :: { [string]: Kind }
-- бывает, что служба путает стороны: левой считаем ту, что стоит на -X
local PAIRS = { { "armL", "armR" }, { "foreL", "foreR" }, { "legL", "legR" }, { "wingL", "wingR" }, { "legFL", "legFR" }, { "legBL", "legBR" }, { "wheelFL", "wheelFR" }, { "wheelBL", "wheelBR" } }
local LOST = 2 -- без стольких частей кукла ещё собирается

function Mold.key(form: string): string
	return string.format("d%08x%02x", Rng.hash(form), #form % 256)
end

function Mold.inputs(p: Passport.Passport, level: number): { [string]: any }
	local kind = Mold.kinds[p.kind] or Mold.kinds.thing
	return { TextPrompt = p.form, Size = kind.size, MaxTriangles = 2500 + math.floor((math.clamp(level, 1, 10) - 1) * (if p.kind == "thing" then 1700 else 3500) / 9) }
end
function Mold.schema(name: string): { [string]: any }
	local kind = Mold.kinds[name] or Mold.kinds.thing
	if #kind.parts == 1 then
		return { PredefinedSchema = "Body1" }
	end
	local groups = {}
	for i, x in kind.parts do
		groups[i] = x[2]
	end
	return { SchemaDefinition = { Groups = groups } }
end

-- Ответ службы — Model, в ней по модели на часть, в каждой одна сетка «имя_geom». nil — собирать не из чего.
function Mold.cast(made: Instance, name: string): Model?
	local kind = Mold.kinds[name] or Mold.kinds.thing
	local got: { [string]: MeshPart }, count = {}, 0
	for _, x in kind.parts do
		local group = made:FindFirstChild(x[2])
		local mesh = if group and group:IsA("MeshPart") then group elseif group then group:FindFirstChildWhichIsA("MeshPart", true) else nil
		if not mesh and #kind.parts == 1 then
			mesh = made:FindFirstChildWhichIsA("MeshPart", true)
		end
		if mesh then
			got[x[1]], count = mesh :: MeshPart, count + 1
		end
	end
	if not got.body or count < #kind.parts - LOST then
		return nil
	end
	for _, x in PAIRS do
		local a, b = got[x[1]], got[x[2]]
		if a and b and a.Position.X > b.Position.X then
			got[x[1]], got[x[2]] = b, a
		end
	end
	local model = Instance.new("Model")
	for part, mesh in got do
		for _, x in mesh:GetChildren() do
			if not x:IsA("SurfaceAppearance") then
				x:Destroy()
			end
		end
		mesh.Name = part
		mesh.Anchored, mesh.CanCollide, mesh.CanTouch, mesh.CanQuery = true, false, false, false
		mesh.Parent = model
	end
	model.PrimaryPart = got.body
	return model
end

return Mold
