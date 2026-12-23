--!strict
-- Ограничение частоты нажатий: ведро, которое наполняется со временем. Время передаётся снаружи.

export type Limiter = { allow: (key: number, now: number) -> boolean, forget: (key: number) -> () }

local RateLimit = {}

function RateLimit.new(perSecond: number, burst: number): Limiter
	local buckets: { [number]: { tokens: number, at: number } } = {}
	return {
		allow = function(key: number, now: number): boolean
			local b = buckets[key] or { tokens = burst, at = now }
			buckets[key] = b
			b.tokens = math.min(burst, b.tokens + math.max(0, now - b.at) * perSecond)
			b.at = now
			if b.tokens < 1 then
				return false
			end
			b.tokens -= 1
			return true
		end,
		forget = function(key: number)
			buckets[key] = nil
		end,
	}
end

return RateLimit
