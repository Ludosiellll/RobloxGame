--!strict
-- Поза моржа и место ванны одним пакетом. 28 байт, 15 раз в секунду.
local Codec = {}

local SIZE = 28

export type Pose = { t: number, x: number, y: number, z: number, yaw: number, s: number }

function Codec.pack(t: number, x: number, y: number, z: number, yaw: number, s: number): buffer
	local b = buffer.create(SIZE)
	buffer.writef64(b, 0, t)
	buffer.writef32(b, 8, x)
	buffer.writef32(b, 12, y)
	buffer.writef32(b, 16, z)
	buffer.writef32(b, 20, yaw)
	buffer.writef32(b, 24, s)
	return b
end

function Codec.unpack(b: any): Pose?
	if type(b) ~= "buffer" or buffer.len(b) ~= SIZE then
		return nil
	end
	return {
		t = buffer.readf64(b, 0),
		x = buffer.readf32(b, 8),
		y = buffer.readf32(b, 12),
		z = buffer.readf32(b, 16),
		yaw = buffer.readf32(b, 20),
		s = buffer.readf32(b, 24),
	}
end

return Codec
