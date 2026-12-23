--!strict
-- Морж из файла: ReplicatedStorage.Models.Walrus. Ответ с теми же методами, что у заглушки (HostBody).
-- Что умеет без настройки: подгоняет рост под 13, ставит ступни на пол, по костям понимает, где перёд,
-- включает анимации по именам, а чего нет — гнёт кости по HostPose. Подсказка, если перёд не угадан: атрибут Yaw в градусах.

local Look = require("@game/ReplicatedStorage/Shared/Look")
local Batch = require("./Batch")
local HostBody = require("./HostBody")
local HostPose = require("./HostPose")
local Shapes = require("./Shapes")

type Pose = HostPose.Pose
export type Body = HostBody.Body & { play: (self: Body, act: string, chore: string?, speed: number) -> boolean }

local HostModel = {}

local HEIGHT = 13
local FADE = 0.22

-- Имена костей приводятся к строчным буквам без знаков и приставок.
local BONES: { [string]: { string } } = {
	hips = { "hips", "hip", "pelvis" },
	spine = { "spine01", "spine1", "spine", "waist", "spine02", "spine2", "chest" },
	head = { "head" },
	jaw = { "jaw", "lowerjaw", "jawbone" },
	armL = { "lupperarm", "upperarml", "leftarm", "leftupperarm" },
	armR = { "rupperarm", "upperarmr", "rightarm", "rightupperarm" },
	foreL = { "lforearm", "forearml", "leftforearm", "llowerarm", "lowerarml", "leftlowerarm" },
	foreR = { "rforearm", "forearmr", "rightforearm", "rlowerarm", "lowerarmr", "rightlowerarm" },
	handL = { "lhand", "handl", "lefthand" },
	handR = { "rhand", "handr", "righthand" },
	legL = { "lthigh", "thighl", "leftupleg", "leftupperleg", "lupperleg", "upperlegl" },
	legR = { "rthigh", "thighr", "rightupleg", "rightupperleg", "rupperleg", "upperlegr" },
}

-- Действие → куски имён анимаций, по порядку.
local ANIMATIONS: { [string]: { string } } = {
	idle = { "idle", "breath" },
	walk = { "walk" },
	greet = { "greet", "nod", "bow" },
	look = { "look", "search" },
	search = { "search", "look" },
	stare = { "stare", "notice", "alert" },
	take = { "take", "reach", "walk" },
	putback = { "putback", "place", "putdown" },
	sip = { "sip", "drink" },
	yawn = { "yawn" },
	hiccup = { "hiccup" },
	inhale = { "inhale" },
	sneeze = { "sneeze" },
	stun = { "stun", "dizzy" },
	rage = { "rage", "roar", "transform" },
	swim = { "swim" },
	slam = { "slam", "belly" },
	rope = { "rope", "throw" },
	reel = { "reel", "pull" },
	ram = { "ram", "charge" },
	wave = { "wave", "bye", "bow" },
	tea = { "pour", "tea" },
	soup = { "stir", "soup" },
	telescope = { "telescope" },
	clock = { "clock", "wind" },
	accordion = { "accordion" },
	bed = { "bed", "blanket" },
}
local LOOPED: { [string]: boolean } =
	{ idle = true, walk = true, take = true, look = true, search = true, swim = true, reel = true, stun = true, tea = true, soup = true, telescope = true, clock = true, accordion = true, bed = true }

local rad = math.rad

local function plain(name: string): string
	local s = name:lower():gsub("mixamorig", ""):gsub("ccbase", ""):gsub("[^%w]", "")
	return s
end

local function findBones(model: Instance): { [string]: Bone }
	local byName: { [string]: Bone } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Bone") and not byName[plain(d.Name)] then
			byName[plain(d.Name)] = d
		end
	end
	local out: { [string]: Bone } = {}
	for joint, names in BONES do
		for _, name in names do
			if byName[name] then
				out[joint] = byName[name]
				break
			end
		end
	end
	return out
end

-- Поворот, который переводит направление from в to.
local function between(from: Vector3, to: Vector3): CFrame
	local a, b = from.Unit, to.Unit
	local axis = a:Cross(b)
	if axis.Magnitude < 1e-4 then
		return CFrame.identity
	end
	return CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(a:Dot(b), -1, 1)))
end

local function loadTracks(model: Instance): { [string]: AnimationTrack }
	local animations: { Animation } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Animation") and d.AnimationId ~= "" then
			table.insert(animations, d)
		end
	end
	local tracks: { [string]: AnimationTrack } = {}
	if #animations == 0 then
		return tracks
	end
	local animator = model:FindFirstChildWhichIsA("Animator", true)
	if not animator then
		local controller: Instance = model:FindFirstChildWhichIsA("AnimationController", true) or Instance.new("AnimationController")
		if not controller.Parent then
			controller.Parent = model
		end
		local fresh = Instance.new("Animator")
		fresh.Parent = controller
		animator = fresh
	end
	local loaded: { [Animation]: AnimationTrack } = {}
	for act, words in ANIMATIONS do
		for _, word in words do
			for _, animation in animations do
				if not tracks[act] and plain(animation.Name):find(word, 1, true) then
					local track = loaded[animation] or (animator :: Animator):LoadAnimation(animation)
					loaded[animation] = track
					track.Looped = LOOPED[act] == true
					tracks[act] = track
				end
			end
		end
	end
	return tracks
end

function HostModel.new(source: Instance, parent: Instance): Body?
	local model = Instance.new("Model")
	model.Name = "Host"
	local copy = source:Clone()
	copy.Parent = model
	local parts: { BasePart } = {}
	local jointed = false
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.Anchored = true
			table.insert(parts, d)
		elseif d:IsA("Motor6D") or d:IsA("WeldConstraint") or d:IsA("Weld") then
			jointed = true
		elseif d:IsA("LuaSourceContainer") or d:IsA("Humanoid") then
			d:Destroy()
		end
	end
	if #parts == 0 then
		model:Destroy()
		return nil
	end

	local function bounds(): (Vector3, Vector3)
		local lo: Vector3, hi: Vector3 = Vector3.one * math.huge, Vector3.one * -math.huge
		for _, p in parts do
			local half = p.Size / 2
			for corner = 0, 7 do
				local v = p.CFrame
					* Vector3.new(if corner % 2 == 0 then half.X else -half.X, if corner // 2 % 2 == 0 then half.Y else -half.Y, if corner // 4 == 0 then half.Z else -half.Z)
				lo, hi = lo:Min(v) :: Vector3, hi:Max(v) :: Vector3
			end
		end
		return lo, hi
	end

	local lo, hi = bounds()
	model:ScaleTo(HEIGHT / math.max(hi.Y - lo.Y, 0.1))
	lo, hi = bounds()

	local bones = findBones(model)
	local yaw = 0
	local hint = source:GetAttribute("Yaw")
	if type(hint) == "number" then
		yaw = rad(hint)
	else
		local left, right = bones.armL :: Bone?, bones.armR :: Bone?
		if left and right then
			-- лицо смотрит туда, где правая рука справа
			local front = Vector3.yAxis:Cross(right.WorldPosition - left.WorldPosition)
			yaw = math.atan2(-front.X, -front.Z)
		end
	end
	local ground = CFrame.new((lo.X + hi.X) / 2, lo.Y, (lo.Z + hi.Z) / 2) * CFrame.Angles(0, yaw, 0)

	-- при сочленённой модели двигаем только корень, остальное держится на нём
	local primary = if copy:IsA("Model") then copy.PrimaryPart else nil
	local root: BasePart = primary or parts[1]
	local moved: { BasePart } = if jointed then { root } else parts
	local offsets: { CFrame } = {}
	local offsetOf: { [Instance]: CFrame } = {}
	for i, p in moved do
		offsets[i] = ground:ToObjectSpace(p.CFrame)
		offsetOf[p] = offsets[i]
	end
	if jointed then
		for _, p in parts do
			p.Anchored = p == root
		end
	end

	local restOf: { [string]: CFrame } = {}
	for joint, bone in bones do
		restOf[joint] = ground:ToObjectSpace(bone.WorldCFrame)
	end
	-- руки в файле обычно разведены в стороны: наши углы считаются от опущенных
	local lower: { [string]: CFrame } = {}
	for _, side in { "L", "R" } do
		local arm, fore = restOf["arm" .. side], restOf["fore" .. side]
		if arm and fore and (fore.Position - arm.Position).Magnitude > 0.01 then
			local hang = Vector3.new(if side == "L" then -0.42 else 0.42, -0.9, 0)
			lower["arm" .. side] = between(fore.Position - arm.Position, hang)
		end
	end

	model.Parent = parent
	Shapes.outline(model, Look.color.ink)
	local tracks = loadTracks(model)
	local playing: AnimationTrack? = nil

	local buttons: { BasePart } = {}
	local waves: { BasePart } = {}
	for _, p in parts do
		local n = plain(p.Name):match("^button(%d)")
		if n then
			buttons[tonumber(n) :: number] = p
		elseif plain(p.Name):find("wave", 1, true) then
			table.insert(waves, p)
		end
	end
	local waveRest: { { color: Color3, material: Enum.Material } } = {}
	for i, p in waves do
		waveRest[i] = { color = p.Color, material = p.Material }
	end
	local bellyLight = Shapes.light(root, Look.color.gold, 0, 22)
	local waveLight = Shapes.light(root, Look.color.glow, 0, 22)
	local mouthPoint = model:FindFirstChild("Mouth", true)

	-- Повернуть кость в осях модели, что бы ни было с её собственными осями.
	local function bend(joint: string, pitch: number, turn: number, roll: number, shift: Vector3?)
		local bone = bones[joint]
		if not bone then
			return
		end
		local basis = restOf[joint].Rotation
		local spin = CFrame.Angles(rad(pitch), rad(turn), rad(roll)) * (lower[joint] or CFrame.identity)
		local t = basis:Inverse() * spin * basis
		bone.Transform = if shift then CFrame.new(basis:Inverse() * shift) * t else t
	end

	-- Точка на теле, стоящем в base. Сам движок ответил бы местом прошлого кадра: части уходят в конце кадра разом.
	local function onBody(point: Attachment, base: CFrame): CFrame
		local cf = CFrame.identity
		local at: Instance? = point
		while at do
			if at:IsA("Bone") then
				cf = at.CFrame * at.Transform * cf
			elseif at:IsA("Attachment") then
				cf = at.CFrame * cf
			elseif at:IsA("BasePart") then
				local offset = offsetOf[at]
				return (if offset then base * offset else at.CFrame) * cf
			end
			at = at.Parent
		end
		return cf
	end

	local function where(joint: string, base: CFrame, fallback: Vector3): CFrame
		local bone = bones[joint]
		return CFrame.new(if bone then onBody(bone, base).Position else base * fallback) * base.Rotation
	end

	local lastBase = CFrame.identity
	local body: any = {
		model = model,
		hand = CFrame.identity,
		handLeft = CFrame.identity,
		mouth = CFrame.identity,
		belly = CFrame.identity,

		play = function(_self: any, act: string, chore: string?, speed: number): boolean
			local track = tracks[if act == "chore" then (chore or "") else act]
			if track ~= playing then
				if playing then
					(playing :: AnimationTrack):Stop(FADE)
				end
				if track then
					track:Play(FADE)
				end
				playing = track
			end
			if track and act == "walk" then
				track:AdjustSpeed(math.max(0.2, speed / 9))
			end
			return track ~= nil
		end,

		pose = function(self: any, base: CFrame, p: Pose, _dt: number, _speed: number, _seated: boolean)
			lastBase = base
			for i, part in moved do
				Batch.move(part, base * offsets[i])
			end
			if not playing then
				bend("hips", 0, 0, 0, Vector3.new(0, p.hipY, 0))
				bend("spine", -p.spinePitch, p.spineYaw, p.spineRoll)
				bend("head", -p.headPitch, p.headYaw, p.headRoll)
				bend("jaw", -40 * p.jaw, 0, 0)
				bend("armL", p.armL, 0, -p.outL)
				bend("armR", p.armR, 0, p.outR)
				bend("foreL", p.elbowL, 0, 0)
				bend("foreR", p.elbowR, 0, 0)
				bend("legL", p.legL, 0, 0)
				bend("legR", p.legR, 0, 0)
			end
			self.hand = where("handR", base, Vector3.new(4.4, 5, -1))
			self.handLeft = where("handL", base, Vector3.new(-4.4, 5, -1))
			self.belly = base * CFrame.new(0, 7.4, 0)
			if mouthPoint and mouthPoint:IsA("Attachment") then
				self.mouth = CFrame.new(onBody(mouthPoint, base).Position) * base.Rotation
			else
				self.mouth = where("head", base, Vector3.new(0, 10.6, 0)) * CFrame.new(0, 0, -2.4)
			end
		end,

		buttons = function(_self: any, count: number): CFrame?
			local torn: CFrame? = nil
			for i, part in buttons do
				local on = i <= count
				if not on and part.Transparency < 1 then
					torn = part.CFrame
				end
				part.Transparency = if on then 0 else 1
			end
			return torn or lastBase * CFrame.new(-1.5, 7.5, -3)
		end,

		loud = function(_self: any, on: boolean)
			for i, part in waves do
				part.Material = if on then Enum.Material.Neon else waveRest[i].material
				part.Color = if on then Look.color.glow else waveRest[i].color
			end
			waveLight.Brightness = if on then 2.2 else 0
		end,

		gold = function(_self: any, amount: number)
			bellyLight.Brightness = 3 * amount
		end,
	}
	return body :: Body
end

return HostModel
