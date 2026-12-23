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

-- Выдуманный морж: 20 костей и клипы idle, walk, run, hit, chore.
function WalrusKit.raw(): any
	local bones, parents, rest = {}, {}, {}
	for i, b in BONES :: { any } do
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
