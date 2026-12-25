--!strict
-- Вес и походка: чем больше боец, тем он медленнее, дольше замахивается, сильнее трясёт пол и хуже отскакивает. Чистые функции, проверяет tests/Weight.spec.
-- Числа боя не трогаем: это только вид. 1 — обычный человек.
local Weight = {}
local SIZE: { [string]: number } = { small = 0.62, normal = 1, big = 1.45, huge = 2 }
-- повадка тоже весит: громила и глыба топают, крылья и маг почти ничего
local WAY: { [string]: number } = { brute = 1.3, guard = 1.2, machine = 1.15, royal = 1.05, boxer = 1, acrobat = 0.85, ninja = 0.75, rubber = 0.85, spooky = 0.8, mage = 0.7, cute = 0.7, goof = 0.95, coward = 0.9, prowl = 0.9, flyer = 0.65 }

-- wide — ширина тела в единицах чертежа, scale — множитель роста из слов
function Weight.of(size: string?, way: string?, scale: number, wide: number): number
	return math.clamp((SIZE[size or "normal"] or 1) * (WAY[way or ""] or 1) * math.clamp(scale, 0.45, 2.1) ^ 1.2 * math.clamp(wide / 1.7, 0.7, 1.7) ^ 0.7, 0.4, 3)
end
function Weight.pace(m: number): number -- во сколько раз быстрее идёт
	return math.clamp(m ^ -0.36, 0.66, 1.3)
end
function Weight.wind(m: number): number -- во сколько раз быстрее замах; сам удар всегда вовремя
	return math.clamp(m ^ -0.34, 0.7, 1.22)
end
function Weight.push(by: number, on: number): number -- отдача от удара: тяжёлый по лёгкому отбрасывает, лёгкий по тяжёлому едва качает
	return math.clamp((by / on) ^ 0.5, 0.5, 1.75)
end
function Weight.quake(m: number): number -- дрожь пола от шага: у лёгкого её нет
	return math.clamp((m - 1.15) * 0.16, 0, 0.26)
end
function Weight.bounce(m: number): number -- высота отскока после падения, в единицах боя
	return math.clamp(0.95 - m * 0.42, 0, 0.75)
end

-- Как повадка проходит путь: множитель высоты прыжка, кувырки (nil — как поставлено, 0 — без них, 1 — всегда), след
local STEP: { [string]: { any } } = {
	brute = { 0.55, 0, "stomp" }, guard = { 0.45, 0, "stomp" }, royal = { 0.5, 0, "" }, boxer = { 0.6, 0, "dust" }, machine = { 0.6, 0, "jet" },
	acrobat = { 1.3, 1, "arc" }, ninja = { 0.7, nil, "vanish" }, rubber = { 1.15, nil, "arc" }, goof = { 1, nil, "dust" }, coward = { 0.7, 0, "dust" },
	mage = { 0.8, 0, "float" }, spooky = { 0.6, 0, "float" }, cute = { 1.15, nil, "arc" }, prowl = { 0.6, 0, "dust" }, flyer = { 1.35, 0, "wings" },
}
function Weight.step(way: string?, up: number?, turns: number?): (number?, number?, string)
	local s = STEP[way or ""]
	if not s then
		return up, turns, ""
	end
	local high = if up then up * s[1] else nil
	local spins = if s[2] == 0 then 0 elseif s[2] and (up or 0) > 0.5 then math.max(s[2], turns or 0) else turns
	return high, spins, s[3]
end
Weight.steps = STEP
return Weight
