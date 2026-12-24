--!strict
-- Краски бойца: цвета слова, кожа, волосы и что меняет слово-материал.
local Materials = require("../Materials")
local Nouns = require("../data/Nouns")

local Paint = {}
local white = Color3.new(1, 1, 1)
local ORIGIN: { [string]: string } = {} -- главный цвет слова по словарю
for _, n in Nouns do
	ORIGIN[n.id] = n.colors[1]
end

function Paint.shade(c: Color3, k: number): Color3
	return if k <= 1 then Color3.new(c.R * k, c.G * k, c.B * k) else c:Lerp(white, k - 1)
end
local shade = Paint.shade
local function light(c: Color3): number
	return c.R * 0.3 + c.G * 0.59 + c.B * 0.11
end

-- краски, материал и цвет света (если слово светится)
function Paint.of(f: any): ({ [string]: Color3 }, any, Color3?)
	local c = f.colors
	local a: Color3, b: Color3, d: Color3 = Color3.fromHex(c[1]), Color3.fromHex(c[2] or c[1]), Color3.fromHex(c[3] or "#2b2b33")
	local word = if f.mat then Materials.get(f.mat) else nil
	-- огонь, неон, молния, космос светятся только на акцентах: тело остаётся телом, лишь оттенок чуть теплее или холоднее
	local glow: Color3? = nil
	if word and word.mat == "Neon" then
		local own = Color3.fromHex(ORIGIN[f.id or ""] or c[1])
		if f.painted or c[1] ~= word.color then
			own = a
		end
		local lamp: Color3 = if word.color then Color3.fromHex(word.color) else own
		if light(lamp) < 0.42 then
			lamp = lamp:Lerp(white, 0.4)
		end
		glow = lamp
		a = own:Lerp(lamp, 0.16) :: Color3
		b = b:Lerp(lamp, 0.12) :: Color3
		if word.color == nil then -- неоновый: тёмное тело, свет его собственного цвета
			a, b = shade(own, 0.42), shade(b :: Color3, 0.3)
		end
		if math.abs(light(a) - light(b :: Color3)) < 0.12 then
			b = shade(a, 0.55)
		end
		d = lamp
	elseif word then -- «железный кот»: цвет даёт материал, если игрок сам не назвал другой (тогда главный цвет уже не тот, что в словаре)
		local own = if word.color and ORIGIN[f.id or ""] == c[1] and not f.painted then Color3.fromHex(word.color) else a
		a, b, d = own, own:Lerp(b, 0.3) :: Color3, shade(own, 0.5) :: Color3
		if math.abs(light(a) - light(b :: Color3)) < 0.1 then -- одним цветом боец сливается в пятно
			b = shade(own, 0.68)
		end
		if word.key == "lava" then -- остывшая корка рядом с жаром
			b, d = Color3.fromHex("#3a2b2c"), Color3.fromHex("#ffb347")
		end
	end
	local skin: Color3 = if word and not glow then a elseif f.skin then Color3.fromHex(f.skin) else a
	-- брови видны на любой коже
	local hair: Color3 = if math.abs(light(d :: Color3) - light(skin)) > 0.22 then d else if light(skin) > 0.35 then shade(skin, 0.3) else skin:Lerp(white, 0.55)
	local paint = { a = a :: Color3, b = b :: Color3, c = d :: Color3, s = skin, w = white, h = hair, l = shade(skin, 0.8), k = shade(b :: Color3, 0.36):Lerp(Color3.fromHex("#241c18"), 0.5), y = Color3.fromHex("#ffd84a"), r = Color3.fromHex("#ff4a3a"), g = Color3.fromHex("#8cf26a"), t = Color3.fromHex("#5fe6ff"), o = Color3.fromHex("#ff9a2e"), p = Color3.fromHex("#ff9fb0") }
	return paint, word, glow
end

return Paint
