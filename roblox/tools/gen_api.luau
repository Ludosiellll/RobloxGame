--!strict
-- Собирает tests/engine/api.luau: какие классы, свойства, методы, события и перечисления есть в Roblox.
-- Запуск: lune run roblox/tools/gen_api.luau <путь к api.json>. Нужен, только когда не хватает класса из списка ниже.
local fs = require("@lune/fs") :: any
local process = require("@lune/process") :: any
local roblox = require("@lune/roblox") :: any
local serde = require("@lune/serde") :: any

local CLASSES = [[
AnimationConstraint AvatarRules AvatarBodyRules AvatarClothingRules Accessory AccessoryDescription Accoutrement Actor AlignOrientation AlignPosition AngularVelocity Animation AnimationController
AnimationTrack Animator ArcHandles Atmosphere Attachment BallSocketConstraint Beam BillboardGui BindableEvent BindableFunction
BlockMesh BloomEffect BlurEffect BodyColors BodyGyro BodyPosition BodyVelocity Bone BoolValue BoxHandleAdornment BrickColorValue
CFrameValue Camera CanvasGroup CharacterMesh ClickDetector Clouds Color3Value ColorCorrectionEffect Configuration ConeHandleAdornment
CornerWedgePart CylinderHandleAdornment CylinderMesh DataStore DataStoreIncrementOptions DataStoreKeyInfo DataStoreOptions
DataStoreSetOptions Decal DepthOfFieldEffect Dialog EqualizerSoundEffect ReverbSoundEffect CompressorSoundEffect Explosion Face Fire
FloorWire Folder ForceField Frame GlobalDataStore Glue GuiButton Highlight HingeConstraint HopperBin Humanoid HumanoidDescription
ImageButton ImageLabel InputAction InputBinding InputContext InputObject IntValue Keyframe KeyframeSequence LineForce
LineHandleAdornment LinearVelocity LocalScript LocalizationTable ManualWeld MaterialVariant MeshPart Model ModuleScript Motor6D Mouse
NoCollisionConstraint NumberPose NumberValue ObjectValue OrderedDataStore Pants Part ParticleEmitter PartOperation Path2D
PathfindingModifier PitchShiftSoundEffect Player PlayerGui PlayerScripts PointLight Pose PrismaticConstraint ProximityPrompt RayValue
RemoteEvent RemoteFunction RigidConstraint RocketPropulsion RodConstraint RopeConstraint ScreenGui Script ScrollingFrame Seat Shirt
ShirtGraphic SelectionBox SelectionSphere Sky Smoke Snap Sound SoundGroup Sparkles SpawnLocation SpecialMesh SphereHandleAdornment
SpotLight SpringConstraint StarterCharacterScripts StarterGear StarterPlayerScripts StringValue SunRaysEffect SurfaceAppearance
SurfaceGui SurfaceLight Team TeleportOptions Terrain TextBox TextButton TextChannel TextLabel Texture Tool Torque Trail TrussPart Tween
UIAspectRatioConstraint UICorner UIFlexItem UIGradient UIGridLayout UIListLayout UIPadding UIPageLayout UIScale UISizeConstraint
UIStroke UITableLayout UITextSizeConstraint UnionOperation UnreliableRemoteEvent VectorForce Vector3Value VehicleSeat VideoFrame
ViewportFrame WedgePart Weld WeldConstraint WireframeHandleAdornment WorldModel WrapLayer WrapTarget
AnalyticsService AnimationClipProvider AssetService BadgeService Chat CollectionService ContentProvider ContextActionService
DataStoreService Debris GuiService HapticService HttpService InsertService KeyframeSequenceProvider Lighting LocalizationService
LogService MarketplaceService MaterialService MemoryStoreService MessagingService PathfindingService PhysicsService Players
PolicyService ProximityPromptService ReplicatedFirst ReplicatedStorage RunService ServerScriptService ServerStorage SocialService
TextGenerator TextFilterResult SoundService StarterGui StarterPack StarterPlayer Stats Teams TeleportService TestService TextChatService TextService TweenService
UserInputService UserService VRService Workspace DataModel
]]
local EXTRA_ENUMS = [[ActionPriority? RunContext EasingStyle EasingDirection PlaybackState RaycastFilterType PartType FontWeight FontStyle
CoreGuiType RenderPriority ContextActionPriority ContextActionResult HumanoidStateType RollOffMode AssetFetchStatus DateTime? SignalBehavior
InfoType ProductPurchaseDecision TextFilterContext BulkMoveMode SurfaceGuiSizingMode HighlightDepthMode MeshType GameAvatarType AvatarSettingsScaleMode AvatarSettingsBuildMode ContentSourceType NormalId RotationOrder
PreferredInput UserInputType UserInputState KeyCode ParticleOrientation TextXAlignment TextYAlignment AutomaticSize]]

local path = process.args[1] or error("укажи путь к api.json")
local dump = serde.decode("json", fs.readFile(path)) :: any
local byName: { [string]: any } = {}
for _, c in dump.Classes do
	byName[c.Name] = c
end
local enumByName: { [string]: any } = {}
for _, e in dump.Enums do
	enumByName[e.Name] = e
end

local function has(tags: any, tag: string): boolean
	return tags ~= nil and table.find(tags, tag) ~= nil
end

local wanted: { [string]: boolean } = {}
for name in CLASSES:gmatch("%S+") do
	local at = name
	while byName[at] do
		wanted[at] = true
		at = byName[at].Superclass
	end
end
local enums: { [string]: boolean } = {}
for name in EXTRA_ENUMS:gmatch("%S+") do
	if enumByName[name] then
		enums[name] = true
	end
end

local PRIMITIVE: any = { User = "number", int = "number", int64 = "number", float = "number", double = "number", bool = "boolean", string = "string", null = "" }
local function typeName(t: any): string
	local optional = t.Name:sub(-1) == "?"
	local name = if optional then t.Name:sub(1, -2) else t.Name
	local out: string
	if t.Category == "Class" then
		out = "@" .. name
	elseif t.Category == "Enum" then
		enums[name] = true
		out = "#" .. name
	else
		out = PRIMITIVE[name] or name
	end
	return out .. (if optional then "?" else "")
end

local function num(n: number): string
	return if n == math.huge then "inf" elseif n == -math.huge then "-inf" else (string.format("%.6g", n))
end
local function nums(...: number): string
	local out = {}
	for _, n in { ... } do
		table.insert(out, num(n))
	end
	return table.concat(out, ",")
end

-- Значение по умолчанию строкой; nil — не умеем записать, поддельный движок возьмёт ноль своего типа.
local function show(v: any): string?
	local t = typeof(v) :: string
	if t == "number" then
		return num(v)
	elseif t == "string" or t == "boolean" then
		return tostring(v)
	elseif t == "Vector3" then
		return nums(v.X, v.Y, v.Z)
	elseif t == "Vector2" then
		return nums(v.X, v.Y)
	elseif t == "Color3" then
		return nums(v.R, v.G, v.B)
	elseif t == "UDim2" then
		return nums(v.X.Scale, v.X.Offset, v.Y.Scale, v.Y.Offset)
	elseif t == "UDim" then
		return nums(v.Scale, v.Offset)
	elseif t == "NumberRange" then
		return nums(v.Min, v.Max)
	elseif t == "Rect" then
		return nums(v.Min.X, v.Min.Y, v.Max.X, v.Max.Y)
	elseif t == "CFrame" then
		return nums(v:GetComponents())
	elseif t == "EnumItem" then
		return v.Name
	elseif t == "BrickColor" then
		return tostring(v.Number)
	elseif t == "NumberSequence" then
		local out = {}
		for _, k in v.Keypoints do
			table.insert(out, nums(k.Time, k.Value, k.Envelope))
		end
		return table.concat(out, ";")
	elseif t == "ColorSequence" then
		local out = {}
		for _, k in v.Keypoints do
			table.insert(out, nums(k.Time, k.Value.R, k.Value.G, k.Value.B))
		end
		return table.concat(out, ";")
	elseif t == "Font" then
		return `{v.Family},{v.Weight.Name},{v.Style.Name}`
	end
	return nil
end

local defaults: { [string]: { [string]: string } } = {}
local function defaultsOf(name: string): { [string]: string }
	if defaults[name] then
		return defaults[name]
	end
	local out: { [string]: string } = {}
	defaults[name] = out
	local ok, inst = pcall(roblox.Instance.new, name)
	if not ok then
		return out
	end
	local at = name
	while byName[at] do
		for _, m in byName[at].Members do
			if m.MemberType == "Property" then
				local got, value = pcall(function()
					return (inst :: any)[m.Name]
				end)
				local text = if got and value ~= nil then show(value) else nil
				if text then
					out[m.Name] = text
				end
			end
		end
		at = byName[at].Superclass
	end
	return out
end

local function keyOf(name: string): string
	return if name:match("^[%a_][%w_]*$") then name else `[{string.format("%q", name)}]`
end

local lines = { "--!strict", "-- Создано tools/gen_api.luau из описания Roblox API. Руками не править." }
local function add(s: string)
	table.insert(lines, s)
end
local names = {}
for name in wanted do
	table.insert(names, name)
end
table.sort(names)

add("local classes: { [string]: any } = {}")
for _, name in names do
	local c = byName[name]
	add(`classes.{name} = \{`)
	add(`\tbase = "{c.Superclass}", create = {tostring(not has(c.Tags, "NotCreatable"))}, service = {tostring(has(c.Tags, "Service"))},`)
	local groups = { Property = {} :: { string }, Function = {} :: { string }, Event = {} :: { string }, Callback = {} :: { string } }
	for _, m in c.Members do
		local flags = ""
		local security = m.Security
		if type(security) == "table" then
			if security.Read ~= "None" then
				flags ..= "s"
			end
			if security.Write ~= "None" then
				flags ..= "w"
			end
		elseif security ~= nil and security ~= "None" then
			flags ..= "s"
		end
		for tag, letter in { ReadOnly = "r", NotReplicated = "n", NotScriptable = "x", Deprecated = "d", Yields = "y" } :: any do
			if has(m.Tags, tag) then
				flags ..= letter
			end
		end
		local text: string
		if m.MemberType == "Property" then
			text = typeName(m.ValueType) .. "|" .. flags
		elseif m.MemberType == "Function" then
			local params = {}
			for _, p in m.Parameters do
				local t = typeName(p.Type)
				if p.Default ~= nil and t:sub(-1) ~= "?" then
					t ..= "?"
				end
				table.insert(params, t)
			end
			text = table.concat(params, ",") .. "|" .. flags
		else
			text = flags
		end
		table.insert(groups[m.MemberType], `{keyOf(m.Name)} = "{text}"`)
	end
	for key, group in { props = groups.Property, methods = groups.Function, events = groups.Event, callbacks = groups.Callback } :: any do
		if #group > 0 then
			table.sort(group)
			add(`\t{key} = \{ {table.concat(group, ", ")} },`)
		end
	end
	local own = defaultsOf(name)
	local base = if wanted[c.Superclass] then defaultsOf(c.Superclass) else {}
	local list = {}
	for prop, text in own do
		if base[prop] ~= text then
			table.insert(list, `{keyOf(prop)} = {string.format("%q", text)}`)
		end
	end
	if #list > 0 then
		table.sort(list)
		add(`\tdefaults = \{ {table.concat(list, ", ")} },`)
	end
	add("}")
end

add("local enums: { [string]: { [string]: number } } = {}")
local enumNames = {}
for name in enums do
	table.insert(enumNames, name)
end
table.sort(enumNames)
for _, name in enumNames do
	local items = {}
	for _, item in enumByName[name].Items do
		table.insert(items, `{keyOf(item.Name)} = {item.Value}`)
	end
	add(`enums.{name} = \{ {table.concat(items, ", ")} }`)
end
-- Прежние имена элементов: Roblox их принимает (KeyCode.Unknown теперь None).
add("local legacy: { [string]: { [string]: string } } = {}")
for _, name in enumNames do
	local old = {}
	for _, item in enumByName[name].Items do
		for _, was in item.LegacyNames or {} do
			table.insert(old, `{keyOf(was)} = "{item.Name}"`)
		end
	end
	if #old > 0 then
		add(`legacy.{name} = \{ {table.concat(old, ", ")} }`)
	end
end
-- Имена всех остальных классов: чтобы отличать «такого нет в Roblox» от «нет в поддельном движке».
local others = {}
for _, c in dump.Classes do
	if not wanted[c.Name] then
		table.insert(others, c.Name)
	end
end
table.sort(others)
add(`local others = " {table.concat(others, " ")} "`)
add("return { classes = classes, enums = enums, legacy = legacy, others = others }")
local file = (debug.info(1, "s") :: string):gsub("^%[string \"", ""):gsub("\"%]$", ""):gsub("tools/gen_api%.?l?u?a?u?$", "tests/engine/api.luau")
fs.writeFile(file, table.concat(lines, "\n") .. "\n")
print(`{#names} classes, {#enumNames} enums -> {file}`)
