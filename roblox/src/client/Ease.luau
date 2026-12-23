--!strict
-- Кривые движения. Аргумент и результат 0..1, если не сказано иное.

local Ease = {}

function Ease.clamp01(v: number): number
	return math.clamp(v, 0, 1)
end

function Ease.smooth(v: number): number
	local k = math.clamp(v, 0, 1)
	return k * k * (3 - 2 * k)
end

-- Прилетает с перелётом и возвращается: так вещи «встают» на место.
function Ease.backOut(v: number): number
	local k = math.clamp(v, 0, 1) - 1
	return 1 + 2.4 * k * k * k + 1.4 * k * k
end

-- Затухающее качание через t секунд после толчка: сразу 0, потом туда-обратно.
function Ease.ring(t: number, freq: number, decay: number): number
	return if t < 0 or t > 8 / decay then 0 else math.exp(-t * decay) * math.sin(t * freq)
end

-- Доля пути за кадр для плавного следования.
function Ease.follow(dt: number, rate: number): number
	return 1 - math.exp(-dt * rate)
end

return Ease
