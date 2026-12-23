--!strict
-- Случайность от зерна: один и тот же заход можно повторить в проверке.
export type Rng = { state: number }

local Rng = {}

local M = 2147483647

function Rng.new(seed: number): Rng
	return { state = math.floor(math.abs(seed)) % (M - 1) + 1 }
end

-- Число от 0 до 1.
function Rng.next(r: Rng): number
	r.state = r.state * 48271 % M
	return r.state / M
end

function Rng.range(r: Rng, a: number, b: number): number
	return a + (b - a) * Rng.next(r)
end

function Rng.int(r: Rng, n: number): number
	return math.min(n, 1 + math.floor(Rng.next(r) * n))
end

function Rng.shuffle<T>(r: Rng, list: { T })
	for i = #list, 2, -1 do
		local j = Rng.int(r, i)
		list[i], list[j] = list[j], list[i]
	end
end

return Rng
