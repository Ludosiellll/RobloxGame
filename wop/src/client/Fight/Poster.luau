--!strict
-- Плакат болельщика: купленное слово стоит целиком и как можно крупнее, длинному плакат шире. Без слова на нём промпт, как всегда.
local Ui = require("../Ui")

local Poster = {}
local WIDE, HIGH, LONG = 3.8, 1.5, 5.4 -- плакат в стадах; LONG — для длинного слова
local PIXELS = 45

-- кегль и число строк, при которых ни одно слово не рвётся и всё влезает
function Poster.fit(text: string, w: number, h: number): (number, number)
	for size = 44, 9, -1 do
		local whole = true
		for word in text:gmatch("%S+") do
			whole = whole and Ui.measure(word, size, "black") <= w
		end
		if whole then
			local lines, now = 1, ""
			for word in text:gmatch("%S+") do
				local try = if now == "" then word else `{now} {word}`
				if Ui.measure(try, size, "black") > w then
					lines += 1
					now = word
				else
					now = try
				end
			end
			if lines * size * 1.15 <= h then
				return size, lines
			end
		end
	end
	return 9, 1
end
function Poster.put(part: BasePart, label: TextLabel, prompt: string, word: string?)
	local wide = WIDE
	if word and word ~= "" then
		local size = Poster.fit(word, WIDE * PIXELS * 0.9, HIGH * PIXELS * 0.9)
		if size < 20 then
			wide = LONG
			size = Poster.fit(word, LONG * PIXELS * 0.9, HIGH * PIXELS * 0.9)
		end
		label.TextScaled, label.TextSize, label.Text = false, size, word
		label.FontFace = Ui.face(label.Text, "black").font
	else
		label.TextScaled, label.Text = true, prompt
		label.FontFace = Ui.face(label.Text, "mono").font
	end
	if part.Size.X ~= wide then
		part.Size = Vector3.new(wide, HIGH, part.Size.Z)
	end
end

return Poster
