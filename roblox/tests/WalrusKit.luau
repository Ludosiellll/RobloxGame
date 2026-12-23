--!strict
-- Для проверок моржа: выдуманный скелет и клипы (в открытом репозитории нет ничего из модели) и настоящие из roblox/local, если они есть.
local ClipMath = require("../src/shared/core/ClipMath")

local WalrusKit = {}

local LETTERS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

function WalrusKit.base64(b: buffer): string
	local out, n = {}, buffer.len(b)
	for i = 0, n - 1, 3 do
		local v = 0
		for k = 0, 2 do
			v = v * 256 + (if i + k < n then buffer.readu8(b, i + k) else 0)
		end
		for k = 3, 0, -1 do
			local s = v // 64 ^ k % 64
			table.insert(out, if k < 2 and i + 3 - k > n then "=" else LETTERS:sub(s + 1, s + 1))
		end
	end
	return table.concat(out)
end

-- Тот же вид, что пишет export.py. rot и pos: [кость] = { { кадр, числа… }, … }.
function WalrusKit.pack(count: number, frames: number, rot: { [number]: any }, pos: { [number]: any }): string
	local b = buffer.create(7 + count * 4 + 7 * count * 2 * (frames + 1))
	local size = 0.001
	for _, keys in pos do
		for _, k in keys do
			size = math.max(size, math.abs(k[2]), math.abs(k[3]), math.abs(k[4]))
		end
	end
	buffer.writeu16(b, 0, frames)
	buffer.writeu8(b, 2, 0)
	buffer.writef32(b, 3, size)
	local at = 7 + count * 4
	for bone = 1, count do
		for kind = 0, 1 do
			local keys = (if kind == 0 then rot else pos)[bone] or {}
			buffer.writeu16(b, 7 + (bone - 1) * 4 + kind * 2, #keys)
			for _, k in keys do
				buffer.writeu8(b, at, k[1])
				at += 1
			end
			for _, k in keys do
				if kind == 1 then
					for c = 0, 2 do
						buffer.writei16(b, at + c * 2, math.round(k[c + 2] / size * 32767))
					end
				else
					local q, big = { k[2], k[3], k[4], k[5] }, 1
					for i = 2, 4 do
						if math.abs(q[i]) > math.abs(q[big]) then
							big = i
						end
					end
					local s, v = if q[big] < 0 then -1 else 1, {}
					for i = 1, 4 do
						if i ~= big then
							table.insert(v, math.round((q[i] * s * math.sqrt(2) + 1) / 2 * 32767))
						end
					end
					buffer.writeu16(b, at, v[1] + (big - 1) // 2 * 32768)
					buffer.writeu16(b, at + 2, v[2] + (big - 1) % 2 * 32768)
					buffer.writeu16(b, at + 4, v[3])
				end
				at += 6
			end
		end
	end
	local cut = buffer.create(at)
	buffer.copy(cut, 0, b, 0, at)
	return WalrusKit.base64(cut)
end

local BONES = {
	{ "Root", 0, 0, 0, 0 },
	{ "Hips", 1, 0, 3, 0 },
	{ "Spine", 2, 0, 0.5, 0 },
	{ "Chest", 3, 0, 1, -0.1 },
	{ "Neck", 4, 0, 1.2, 0 },
	{ "Head", 5, 0, 0.6, 0.3 },
	{ "Jaw", 6, 0, 0.1, 0.5 },
	{ "Belly", 3, 0, 0.6, 0.3 },
	{ "UpperArm.L", 4, 1.5, 1.2, -0.2 },
	{ "UpperArm.R", 4, -1.5, 1.2, -0.2 },
	{ "Forearm.L", 9, 0.5, -1.2, 0 },
	{ "Forearm.R", 10, -0.5, -1.2, 0 },
	{ "Hand.L", 11, 0.3, -1, 0.3 },
	{ "Hand.R", 12, -0.3, -1, 0.3 },
	{ "Thigh.L", 2, 0.7, -0.1, 0 },
	{ "Thigh.R", 2, -0.7, -0.1, 0 },
	{ "Shin.L", 15, 0.3, -1.1, 0.1 },
	{ "Shin.R", 16, -0.3, -1.1, 0.1 },
	{ "Foot.L", 17, 0.2, -1.1, -0.3 },
	{ "Foot.R", 18, -0.2, -1.1, -0.3 },
}

local function q(x: number, y: number, z: number): (number, number, number, number)
	return ClipMath.euler(math.rad(x), math.rad(y), math.rad(z))
end

-- Выдуманный морж: 20 костей и клипы idle, walk, run, hit, chore. more — ещё кости в конец.
function WalrusKit.raw(more: { any }?): any
	local bones, parents, rest = {}, {}, {}
	local list: { any } = table.clone(BONES :: { any })
	for _, b in more or {} do
		table.insert(list, b)
	end
	for i, b in list do
		bones[i], parents[i] = b[1], b[2]
		for c = 3, 5 do
			table.insert(rest, b[c])
		end
	end
	local n = #bones
	local function swing(frames: number, a: number): string
		local rot = {}
		for i, bone in { 15, 16 } do
			local s = if i == 1 then -a else a
			rot[bone] = { { 0, q(s, 0, 0) }, { frames // 2, q(-s, 0, 0) }, { frames, q(s, 0, 0) } }
		end
		return WalrusKit.pack(n, frames, rot, { [2] = { { 0, 0, -0.1, 0 }, { frames // 4, 0, 0.1, 0 }, { frames // 2, 0, -0.1, 0 }, { frames, 0, -0.1, 0 } } })
	end
	return {
		fps = 30,
		height = 7.2,
		bones = bones,
		parents = parents,
		rest = rest,
		points = { Mouth = { bone = "Head", at = { 0, 0.1, 0.9 } }, Belly = { bone = "Belly", at = { 0, 0, 1.4 } } },
		clips = {
			idle = { seconds = 2, loop = true, speed = 0, phases = {}, data = WalrusKit.pack(n, 60, { [3] = { { 0, q(2, 0, 0) } } }, {}) },
			walk = { seconds = 4 / 3, loop = true, speed = 2.5, phases = {}, data = swing(40, 25) },
			run = { seconds = 0.8, loop = true, speed = 9, phases = {}, data = swing(24, 45) },
			hit = {
				seconds = 2,
				loop = false,
				speed = 0,
				hit = 1,
				hold = { 0.5, 0.7 },
				phases = { { name = "impact", at = 1 } },
				data = WalrusKit.pack(n, 60, { [10] = { { 0, q(0, 0, 0) }, { 15, q(70, 0, -20) }, { 21, q(72, 0, -20) }, { 30, q(-95, 10, 0) }, { 60, q(0, 0, 0) } } }, { [2] = { { 0, 0, 0, 0 }, { 30, 0.1, -0.4, 0.6 }, { 60, 0, 0, 0 } } }),
			},
			chore = { seconds = 3, loop = false, speed = 0, part = { 0.5, 2.5 }, phases = {}, data = WalrusKit.pack(n, 90, { [4] = { { 0, q(0, 0, 0) }, { 15, q(20, 0, 0) }, { 45, q(30, 0, 0) }, { 75, q(20, 0, 0) }, { 90, q(0, 0, 0) } } }, {}) },
		},
	}
end

-- Все клипы, которые ждёт игра: имена, длина, миг удара и повторы как у настоящих, движения выдуманные.
local ACTS: { { any } } = {
	-- имя, секунд, скорость цикла, { hit, hold, part }
	{ "attack", 2.2, nil, 0.7, { 0.47, 0.57 } },
	{ "special", 3.4, nil, 1.3, { 0.7, 0.87 } },
	{ "swim", 1.6, 11 },
	{ "wade", 1.1, 6.4 },
	{ "ram", 0.5, 22 },
	{ "slip_chase", 1.2, 7.8 },
	{ "reel", 2, 0 },
	{ "surge", 0.7 },
	{ "rage", 2.5 },
	{ "gulp", 2.4, nil, 0.4 },
	{ "ram_ready", 1.5, nil, 1.4, { 0.82, 1.02 } },
	{ "ram_stun", 2 },
	{ "miss", 0.8 },
	{ "rope_cut", 1 },
	{ "grab_miss", 5, nil, 0.56 },
	{ "farewell", 7 },
	{ "look", 3, 0 },
	{ "lookR", 3, 0 },
	{ "stare", 1.9, nil, nil, nil, { 0.62, 1.42 } },
	{ "nod", 2 },
	{ "take", 2, nil, 0.95, { 0.62, 0.78 } },
	{ "carryback", 4 / 3, 2.5 },
	{ "putback", 2.6, nil, 0.8 },
	{ "sitdown", 1, nil, 0.62 },
	{ "standup", 1 },
	{ "sip", 3 },
	{ "yawn", 6 },
	{ "tea", 7, nil, nil, nil, { 1.35, 5.35 } },
	{ "soup", 6.4, nil, nil, nil, { 1.2, 5.2 } },
	{ "telescope", 7.4, nil, nil, nil, { 1.5, 6.1 } },
	{ "clock", 5.7, nil, nil, nil, { 1, 2.8 } },
	{ "accordion", 6.8, nil, nil, nil, { 1, 5.8 } },
	{ "bed", 6.6, nil, nil, nil, { 1, 4 } },
	{ "search", 5 },
	{ "hiccup", 1 },
	{ "inhale", 4, nil, nil, { 3.45, 3.95 } },
	{ "sneeze", 1, nil, 0.07 },
	{ "greet", 4.4, nil, nil, nil, { 2.75, 3.75 } },
	{ "wave", 4.8, nil, nil, nil, { 2.1, 3.9 } },
}

function WalrusKit.full(): any
	local raw = WalrusKit.raw({ { "Brow", 6, 0, 0.6, 0.6 }, { "Toe.L", 19, 0, -0.1, 0.7 }, { "Toe.R", 20, 0, -0.1, 0.7 } })
	local n = #raw.bones
	for i, a in ACTS do
		local name, seconds = a[1], a[2]
		local frames = math.round(seconds * 30)
		local pos = {}
		if name == "yawn" then
			-- рот у настоящих клипов раскрывает сдвиг челюсти назад
			pos[7] = { { 0, 0, 0, 0 }, { 36, 0, 0, -0.75 }, { 162, 0, 0, -0.75 }, { 180, 0, 0, 0 } }
		end
		if name == "ram" or name == "slip_chase" or name == "grab_miss" then
			-- в броске он тянется далеко вперёд от основания
			pos[2] = { { 0, 0, 0, 2.6 }, { frames // 2, 0, 0, 3.4 }, { frames, 0, 0, 2.6 } }
		end
		raw.clips[name] = {
			seconds = seconds,
			loop = a[3] ~= nil,
			speed = a[3] or 0,
			hit = a[4],
			hold = a[5],
			part = a[6],
			phases = {},
			data = WalrusKit.pack(n, frames, { [4] = { { 0, q(i % 7, 0, 0) }, { frames // 2, q(8, i % 9, 0) }, { frames, q(i % 7, 0, 0) } } }, pos),
		}
	end
	local function at(bone: string, x: number, y: number, z: number): any
		return { bone = bone, at = { x, y, z } }
	end
	raw.points = {
		Mouth = at("Head", 0, 0.1, 0.9),
		Belly = at("Belly", 0, 0, 1.4),
		Back = at("Chest", 0, 0.7, -1.2),
		Crown = at("Head", 0, 0.9, 0),
		Eyes = at("Head", 0, 0.5, 1),
		["Hand.L"] = at("Hand.L", 0.1, -0.4, 0.1),
		["Hand.R"] = at("Hand.R", -0.1, -0.4, 0.1),
		["Cuff.L"] = at("Forearm.L", 0.2, -0.8, 0.2),
		["Cuff.R"] = at("Forearm.R", -0.2, -0.8, 0.2),
		["Sole.L"] = at("Toe.L", 0, -0.2, 0),
		["Sole.R"] = at("Toe.R", 0, -0.2, 0),
	}
	return raw
end

-- Кусок серверного скрипта: кладёт в Models моржа с такими костями (и пасть), как после импорта. До него — local clips = { … }.
WalrusKit.IMPORT = [[
	local function walrus(name: string, squash: number?): Model
		local model = Instance.new("Model")
		model.Name = name
		local part = Instance.new("MeshPart")
		part.Name, part.Size, part.Anchored = "Body", Vector3.new(4, 7.2, 3), true
		part.CFrame = CFrame.new(20, 30, -4) * CFrame.Angles(0, 1, 0)
		part.Parent = model
		model.PrimaryPart = part
		local made: { Bone } = {}
		for i, bone in clips.bones do
			local b = Instance.new("Bone")
			b.Name = bone
			local up = clips.parents[i] == 0
			b.CFrame = CFrame.new(clips.rest[i * 3 - 2], clips.rest[i * 3 - 1] * (squash or 1) - (if up then 3.6 else 0), clips.rest[i * 3])
			b.Parent = if up then part else made[clips.parents[i] ]
			made[i] = b
		end
		return model
	end
	local function maw(name: string): Model
		local model = Instance.new("Model")
		model.Name = name
		for i, piece in { "Maw", "Tongue", "Lid", "Button", "Fangs" } do
			local p = Instance.new("MeshPart")
			p.Name, p.Anchored = piece, true
			p.CFrame = CFrame.new(40, 30, (i - 1) * 4)
			p.Parent = model
		end
		return model
	end
]]

-- Настоящие клипы и эталон из Blender: только на машине, где собран roblox/local.
function WalrusKit.real(): (any?, any?)
	local ok, raw = pcall(function()
		return (require)("../local/WalrusClips")
	end)
	if not ok then
		return nil, nil
	end
	local read, reference = pcall(function()
		local fs, serde = (require)("@lune/fs"), (require)("@lune/serde")
		local dir = (debug.info(1, "s") :: string):gsub('^%[string "', ""):gsub('"%]$', ""):gsub("tests/WalrusKit%.?l?u?a?u?$", "local/")
		return serde.decode("json", fs.readFile(dir .. "walrus_reference.json"))
	end)
	return raw, if read then reference else nil
end

-- Таблица → исходник модуля: поддельный движок берёт файлы строками.
function WalrusKit.source(v: any): string
	if type(v) ~= "table" then
		return if type(v) == "string" then string.format("%q", v) else tostring(v)
	end
	local out = {}
	for k, x in v do
		table.insert(out, `[{WalrusKit.source(k)}] = {WalrusKit.source(x)}`)
	end
	return "{ " .. table.concat(out, ", ") .. " }"
end

return WalrusKit
