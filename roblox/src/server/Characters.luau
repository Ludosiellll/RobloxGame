--!strict
-- Персонажи: появление, одинаковый рост, без столкновений между игроками, проверка скорости.
-- Сам никого не переносит — это делает Transfer.

local Build = require("@game/ReplicatedStorage/Shared/Build")
local Config = require("@game/ReplicatedStorage/Shared/core/Config")
local Seats = require("@game/ReplicatedStorage/Shared/Seats")

export type Body = { character: Model, humanoid: Humanoid, root: BasePart }
export type Input = { x: number, y: number, z: number, ping: number }

type Track = {
	loading: boolean,
	at: number, -- начало отрезка, на котором меряем скорость
	x: number,
	z: number,
	freeUntil: number, -- до этого времени скорость не проверяем: перенос, удар, канат
	mutedUntil: number,
}

local Characters = {}

-- Персонаж погиб или нажал сброс. Ставит Game.
Characters.onLost = function(_player: Player) end

local tracks: { [Player]: Track } = {}

local RULES = {
	AvatarRules = {
		AvatarBodyRules = {
			AvatarType = Enum.GameAvatarType.R15,
			ScaleMode = Enum.AvatarSettingsScaleMode.CustomScale,
			CustomWorldHeight = NumberRange.new(Config.player.height, Config.player.height),
		},
	},
}
local SPEED_SHARE, SPEED_SPARE = 1.3, 12
local MUTE = 2

local function track(player: Player): Track
	local t = tracks[player]
	if not t then
		t = { loading = false, at = 0, x = 0, z = 0, freeUntil = 0, mutedUntil = 0 }
		tracks[player] = t
	end
	return t
end

function Characters.forget(player: Player)
	tracks[player] = nil
end

-- Живой персонаж целиком в мире, иначе nil.
function Characters.body(player: Player): Body?
	local character = player.Character
	if not character or not character.Parent or track(player).loading then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return { character = character, humanoid = humanoid, root = root }
	end
	return nil
end

-- Расстояние от ступней до середины HumanoidRootPart.
function Characters.lift(body: Body): number
	return body.root.Size.Y / 2 + body.humanoid.HipHeight
end

local function sane(n: number): boolean
	return n == n and math.abs(n) < 1e5
end

-- Положение для логики. Клиент владеет персонажем и может прислать что угодно, даже NaN.
function Characters.input(player: Player): Input?
	local body = Characters.body(player)
	if not body then
		return nil
	end
	local p = body.root.Position
	if not (sane(p.X) and sane(p.Y) and sane(p.Z)) then
		return nil
	end
	return { x = p.X, y = p.Y - Characters.lift(body), z = p.Z, ping = math.clamp(player:GetNetworkPing(), 0, 2) }
end

local function prepare(player: Player, character: Model)
	local function sort(d: Instance)
		if d:IsA("BasePart") then
			d.CollisionGroup = Build.group.players
		end
	end
	character.DescendantAdded:Connect(sort)
	for _, d in character:GetDescendants() do
		sort(d)
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Died:Connect(function()
			if player.Character == character then
				Characters.onLost(player)
			end
		end)
	end
end

-- Запасной путь, если правила аватара недоступны: рост по обычным множителям R15.
local function fixScale(character: Model)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local scales: { [string]: number } = { BodyHeightScale = 1, BodyWidthScale = 1, BodyDepthScale = 1, HeadScale = 1, BodyTypeScale = 0, BodyProportionScale = 0 }
	for name, value in scales do
		local v = humanoid:FindFirstChild(name)
		if v and v:IsA("NumberValue") then
			v.Value = value
		end
	end
end

-- Создаёт персонажа заново. Ждёт, пока движок его соберёт и поставит на точку появления: только после этого
-- его можно двигать. Если загрузка уже идёт, ждёт её. false — игрок вышел или не загрузился.
function Characters.load(player: Player): boolean
	local t = track(player)
	if t.loading then
		while t.loading do
			task.wait()
		end
		return Characters.body(player) ~= nil
	end
	t.loading = true
	local ok, err = pcall(function()
		player:LoadCharacterWithAvatarRulesAsync(RULES)
	end)
	local plain = false
	if not ok and player.Parent then
		print(`[Персонаж] правила роста не сработали, загружаю обычного: {err}`)
		plain = true
		ok, err = pcall(function()
			player:LoadCharacterAsync()
		end)
	end
	t.loading = false
	local character = player.Character
	if not ok or not player.Parent or not character then
		if player.Parent then
			print(`[Персонаж] не загрузился: {err}`)
		end
		return false
	end
	if plain then
		fixScale(character)
	end
	prepare(player, character)
	return true
end

-- Кто двигает персонажа: его игрок (обычно) или сервер (пока идёт перенос).
function Characters.own(player: Player, byPlayer: boolean)
	local body = Characters.body(player)
	if body and not Seats.sits(body.humanoid) and body.root:CanSetNetworkOwnership() then
		body.root:SetNetworkOwner(if byPlayer then player else nil)
	end
end

-- Столько секунд скорость не проверять.
function Characters.allow(player: Player, now: number, seconds: number)
	local t = track(player)
	t.freeUntil = math.max(t.freeUntil, now + seconds)
end

-- Раз в секунду сравнивает пройденное с возможным. Слишком быстрый на 2 с теряет кнопки, больше ничего.
function Characters.watch(player: Player, now: number, input: Input, seated: boolean)
	local t = track(player)
	if seated or now < t.freeUntil then
		t.at, t.x, t.z = now, input.x, input.z
		return
	end
	local dt = now - t.at
	if dt < 1 then
		return
	end
	local moved = math.sqrt((input.x - t.x) ^ 2 + (input.z - t.z) ^ 2)
	if moved > Config.carry.empty * SPEED_SHARE * dt + SPEED_SPARE then
		t.mutedUntil = now + MUTE
	end
	t.at, t.x, t.z = now, input.x, input.z
end

function Characters.muted(player: Player, now: number): boolean
	return now < track(player).mutedUntil
end

return Characters
