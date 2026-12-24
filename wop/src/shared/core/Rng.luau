--!strict
-- Случайные числа, одинаковые на сервере, у игроков и в браузерной пробе: бой считается у всех один и тот же.
local Rng = {}

-- произведение по модулю 2^32: сомножители целиком не помещаются в double
local function imul(a: number, b: number): number
	local ah, al = bit32.rshift(a, 16), bit32.band(a, 0xFFFF)
	return (bit32.lshift(bit32.band(ah * bit32.band(b, 0xFFFF) + al * bit32.rshift(b, 16), 0xFFFF), 16) + al * bit32.band(b, 0xFFFF)) % 4294967296
end
Rng.imul = imul

function Rng.new(seed: number): () -> number
	local s = seed % 4294967296
	return function(): number
		s = (s + 0x6D2B79F5) % 4294967296
		local t = imul(bit32.bxor(s, bit32.rshift(s, 15)), bit32.bor(1, s))
		t = bit32.bxor((t + imul(bit32.bxor(t, bit32.rshift(t, 7)), bit32.bor(61, t))) % 4294967296, t)
		return bit32.bxor(t, bit32.rshift(t, 14)) / 4294967296
	end
end

-- число из слов: одно и то же незнакомое слово у всех даёт одно и то же существо
function Rng.hash(text: string): number
	local h = 7
	for _, c in utf8.codes(text) do
		h = (imul(h, 31) + c) % 4294967296
	end
	return h
end

return Rng
