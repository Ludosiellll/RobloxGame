--!strict
-- Пасть, веки, пуговицы и места вещей в руках моржа. Детали — ReplicatedStorage.Models.Maw (рисует tools/walrus/maw.py export).
-- Сама ничего не решает: раскрытие и веки записаны в клипах сдвигом Jaw и Brow, остаётся звать step после rig:step.
--
--   local maw = WalrusMaw.new(rig, clips, Models.Maw, folder)   -- nil, если деталей нет
--   maw.buttons = 2                       -- сколько пуговиц ещё держится, 0…3, отлетают сверху
--   maw:step()                            -- раз за кадр, после rig:step
--   maw.open                              -- 0…1,07: раскрыта целиком при 1
--   maw:mouth() / maw:core()              -- середина рта и место Сердца; LookVector — наружу
--   WalrusMaw.grip(rig, "cup")            -- CFrame вещи в руке: стоит прямо, лицом вперёд от моржа

local WalrusRig = require("./WalrusRig")

type Vec = { number }
type Piece = { part: BasePart, name: string, turn: CFrame, swap: boolean }

local WalrusMaw = {}
WalrusMaw.__index = WalrusMaw

local BACK = CFrame.fromMatrix(Vector3.zero, -Vector3.xAxis, Vector3.yAxis) -- в файле перёд по +z, в игре по −z

-- Те же числа, что в maw.py: стады файла, место в покое.
local JAW_BACK = 0.75
local ANCHOR = Vector3.new(0, 6.4, 1.28)
local LIPS = Vector3.new(0, 5.5, 1.5)
local CORE = Vector3.new(0, 5.45, 0.6) -- над корнем языка: Сердце видно с обычной камеры
local LID_AT = { L = Vector3.new(0.285, 6.812, 1.092), R = Vector3.new(-0.262, 6.812, 1.112) }
local LID_TURN = Vector3.new(-4, 33, -14) -- градусы, для левого; правое зеркально
local LID_SIZE = Vector2.new(0.135, 0.066)
local BUTTON_SIZE = 0.17
local BUTTONS = {
	{ bone = "Chest", at = Vector3.new(1.17, 5.05, 1.05), pitch = 0, yaw = 24 },
	{ bone = "Spine", at = Vector3.new(1.28, 4.42, 1.05), pitch = -8, yaw = 46 },
	{ bone = "Spine", at = Vector3.new(1.31, 3.8, 1.04), pitch = 0, yaw = 48 },
}
-- середина и размер детали: печатает maw.py export
local BOX: { [string]: Vec } = {
	Maw = { 0.0139, 5.2898, 0.5579, 2.4372, 2.3248, 2.1159 },
	Tongue = { 0.0000, 5.0128, 0.9051, 1.2318, 0.5072, 0.9600 },
	Fangs = { 0.0098, 6.1115, 1.2265, 0.9234, 0.3030, 0.2260 },
	Lid = { 0.0000, -0.6500, 0.0810, 2.0000, 2.0000, 0.6619 },
	Button = { 0.0000, 0.0000, 0.1789, 2.2600, 2.2033, 0.5578 },
}

-- Вещь в руке: кость, сдвиг в осях rig:where (x вправо от моржа, y вверх, −z вперёд), стады при росте 13, поворот в градусах.
WalrusMaw.GRIPS = {
	cup = { bone = "Hand.R", at = Vector3.new(-0.25, -0.85, -0.15), turn = Vector3.new(-90, 0, 0) },
	teapot = { bone = "Hand.R", at = Vector3.new(-0.22, -1.25, 0.15), turn = Vector3.new(-90, 0, 0) },
	ladle = { bone = "Hand.R", at = Vector3.new(-0.22, -0.12, 0), turn = Vector3.new(-90, 0, 0) },
	accordionR = { bone = "Hand.R", at = Vector3.new(-0.38, 0, 0), turn = Vector3.new(-90, 0, 0) },
	accordionL = { bone = "Hand.L", at = Vector3.new(0.38, 0, 0), turn = Vector3.new(-90, 0, 0) },
	blanket = { bone = "Hand.L", at = Vector3.new(0.3, -0.45, 0), turn = Vector3.new(-90, 0, 0) },
	key = { bone = "Hand.R", at = Vector3.new(-0.3, -0.25, 0), turn = Vector3.new(-90, 0, 0) },
	item = { bone = "Hand.R", at = Vector3.new(-0.72, -0.35, 0), turn = Vector3.new(-90, 0, 0) },
} :: { [string]: { bone: string, at: Vector3, turn: Vector3 } }

-- С какой по какую секунду клипа вещь в руке. До и после её рисует тот, у кого она стоит.
WalrusMaw.HELD = {
	sip = { { "cup", 0, 3 } },
	tea = { { "teapot", 0.8, 5.95 } },
	soup = { { "ladle", 0.7, 5.75 } },
	clock = { { "key", 0.6, 3.05 } },
	accordion = { { "accordionL", 0, 6.8 }, { "accordionR", 0, 6.8 } },
	bed = { { "blanket", 0.8, 4 } },
	take = { { "item", 0.95, 2 } },
	carryback = { { "item", 0, 2 } },
	putback = { { "item", 0, 0.8 } },
	thanks = { { "item", 0.5, 2.1 } },
} :: { [string]: { { any } } }

local max, clamp = math.max, math.clamp

local function euler(x: number, y: number, z: number): CFrame
	return CFrame.fromOrientation(math.rad(x), math.rad(y), math.rad(z))
end

local function find(source: Instance, name: string): BasePart?
	for _, d in source:GetDescendants() do
		if d:IsA("BasePart") and d.Name:lower():match("^%a+") == name:lower() then
			return d
		end
	end
	return nil
end

function WalrusMaw.new(rig: WalrusRig.Rig, clips: any, source: Instance?, folder: Instance): Maw?
	if not source then
		return nil
	end
	local found: { [string]: BasePart } = {}
	for name in BOX do
		local p = find(source, name)
		if not p then
			warn(`[Морж] в Models.Maw нет детали {name}: собери maw.glb заново (tools/walrus/maw.py export) и импортируй без Merge Meshes`)
			return nil
		end
		found[name] = p
	end
	-- места покоя костей в файле
	local rest: { [string]: Vector3 }, own: { [string]: Vector3 } = {}, {}
	for i, name in clips.bones do
		local o = Vector3.new(clips.rest[i * 3 - 2], clips.rest[i * 3 - 1], clips.rest[i * 3])
		local up = clips.parents[i]
		own[name] = o
		rest[name] = o + (if up > 0 then rest[clips.bones[up]] else Vector3.zero)
	end
	-- детали стоят в файле в ряд от Maw к Button вдоль +z: отсюда видно, как их повернул импорт
	local row = (found.Button.Position - found.Maw.Position) * Vector3.new(1, 0, 1)
	local world = if row.Magnitude > 0.01 then CFrame.lookAlong(Vector3.zero, row.Unit) * BACK else BACK
	local self = setmetatable({
		rig = rig,
		open = 0,
		shut = { L = 0, R = 0 },
		buttons = 3,
		rest = rest,
		own = own,
		folder = Instance.new("Folder"),
		pieces = {} :: { [string]: Piece },
	}, WalrusMaw)
	self.folder.Name = "Maw"
	self.folder.Parent = folder
	for _, pair in { { "Maw", "Maw" }, { "Tongue", "Tongue" }, { "Fangs", "Fangs" }, { "LidL", "Lid" }, { "LidR", "Lid" }, { "Button1", "Button" }, { "Button2", "Button" }, { "Button3", "Button" } } do
		local id, name = pair[1], pair[2]
		local from = found[name]
		local p = from:Clone()
		p.Name = id
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, name == "Maw"
		if p:IsA("MeshPart") then
			p.DoubleSided = false -- контур — вывернутая оболочка
		end
		p.Transparency = 1
		p.Parent = self.folder
		-- оси сетки относительно осей файла
		local turn = from.CFrame.Rotation:Inverse() * world
		self.pieces[id] = { part = p, name = name, turn = turn:Inverse(), swap = math.abs(turn.LookVector.X) > 0.7 }
	end
	return (self :: any) :: Maw
end

-- Ставит деталь: середина и размер в стадах файла, оси файла, кость bone.
local function put(self: Maw, id: string, bone: string, at: Vector3, turn: CFrame, size: Vector3)
	local piece = self.pieces[id]
	local s = self.rig.scale
	local cf = self.rig:where(bone) * BACK
	local mid = at - (self.rest[bone] or Vector3.zero)
	piece.part.Size = (if piece.swap then Vector3.new(size.Z, size.Y, size.X) else size) * s
	piece.part.CFrame = cf * CFrame.new(mid * s) * turn * piece.turn
	piece.part.Transparency = 0
end

local function box(name: string): (Vector3, Vector3)
	local b = BOX[name]
	return Vector3.new(b[1], b[2], b[3]), Vector3.new(b[4], b[5], b[6])
end

-- Сначала щель вширь, потом вниз, глубина последней.
local function spread(o: number): Vector3
	return Vector3.new(0.3 + 0.7 * math.min(o, 1) ^ 0.75 + 0.25 * max(o - 1, 0), max(o, 0.02), 0.25 + 0.75 * o)
end

-- Верхние зубы вырастают только в раскрытой пасти: в щели они читаются как глаза.
local function fangs(o: number): number
	local k = clamp((o - 0.52) / 0.33, 0, 1)
	return k * k * (3 - 2 * k)
end

-- Насколько кость сдвинута от своего места в осях головы, стады файла.
local function moved(self: Maw, bone: string): Vector3
	local own = self.own[bone]
	if not own then
		return Vector3.zero
	end
	local at = (self.rig:where("Head") * BACK):PointToObjectSpace(self.rig:where(bone).Position)
	return at / self.rig.scale - own
end

function WalrusMaw.step(self: Maw)
	local o = clamp(-moved(self, "Jaw").Z / JAW_BACK, 0, 1.07) ^ 2
	self.open = o
	for _, id in { "Maw", "Tongue", "Fangs" } do
		local grown = if id == "Fangs" then fangs(o) else 1
		if o > 0.03 and grown > 0.02 then
			local k = spread(o)
			local mid, size = box(id)
			-- зубы растут вниз от десны: верх стоит на месте
			mid += Vector3.new(0, size.Y / 2 * (1 - grown), 0)
			size *= Vector3.new(1, grown, 1)
			put(self, id, "Head", ANCHOR + (mid - ANCHOR) * k, CFrame.identity, size * k)
		else
			self.pieces[id].part.Transparency = 1
		end
	end
	-- бровь вниз закрывает оба глаза, вбок — один
	local brow = moved(self, "Brow")
	local down = (-brow.Y - 0.05) / 0.04
	self.shut.L, self.shut.R = clamp(down + brow.X / 0.03, 0, 1), clamp(down - brow.X / 0.03, 0, 1)
	local mid, size = box("Lid")
	for i, side in { "L", "R" } do
		local side1 = 3 - 2 * i
		local shut = self.shut[side]
		if shut > 0.05 then
			local k = Vector3.new(LID_SIZE.X, LID_SIZE.Y * shut, LID_SIZE.X * 0.5)
			local turn = euler(LID_TURN.X, LID_TURN.Y * side1, LID_TURN.Z * side1)
			local lift = Vector3.new(0, LID_SIZE.Y * (1 - 0.25 * shut), 0)
			put(self, "Lid" .. side, "Head", (LID_AT :: { [string]: Vector3 })[side] + turn:VectorToWorldSpace(mid * k + lift), turn, size * k)
		else
			self.pieces["Lid" .. side].part.Transparency = 1
		end
	end
	mid, size = box("Button")
	for i, b in BUTTONS do
		if i > 3 - self.buttons then
			local turn = euler(b.pitch, b.yaw, 0)
			put(self, "Button" .. i, b.bone, b.at + turn:VectorToWorldSpace(mid * BUTTON_SIZE), turn, size * BUTTON_SIZE)
		else
			self.pieces["Button" .. i].part.Transparency = 1
		end
	end
end

local function inside(self: Maw, at: Vector3): CFrame
	local p = ANCHOR + (at - ANCHOR) * spread(self.open) - self.rest.Head
	return self.rig:where("Head") * BACK * CFrame.new(p * self.rig.scale) * BACK
end

function WalrusMaw.mouth(self: Maw): CFrame
	return inside(self, LIPS)
end

function WalrusMaw.core(self: Maw): CFrame
	return inside(self, CORE)
end

-- Где пуговица i сейчас: отсюда её отрывать. LookVector — от куртки.
function WalrusMaw.button(self: Maw, i: number): CFrame
	local b = BUTTONS[i]
	return self.rig:where(b.bone) * BACK * CFrame.new((b.at - self.rest[b.bone]) * self.rig.scale) * euler(b.pitch, b.yaw, 0) * BACK
end

function WalrusMaw.grip(rig: WalrusRig.Rig, name: string): CFrame
	local g = WalrusMaw.GRIPS[name]
	return rig:where(g.bone) * CFrame.new(g.at * (rig.scale / 1.8056)) * euler(g.turn.X, g.turn.Y, g.turn.Z)
end

function WalrusMaw.destroy(self: Maw)
	self.folder:Destroy()
end

export type Maw = typeof(setmetatable(
	{} :: {
		rig: WalrusRig.Rig,
		open: number,
		shut: { [string]: number },
		buttons: number,
		rest: { [string]: Vector3 },
		own: { [string]: Vector3 },
		folder: Folder,
		pieces: { [string]: Piece },
	},
	WalrusMaw
))

return WalrusMaw
