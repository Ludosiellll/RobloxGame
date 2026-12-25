--!strict
-- Размер надписи так, как её видит игрок: ширины букв того шрифта, которым она и правда написана (client/Style.faces), и её настоящий TextSize.
local Widths = require("../src/client/Widths") :: any
local Hand = {}

function Hand.face(p: any): (string, number)
	local family = tostring(p.FontFace.Family)
	for _, x in { { "AmaticSC", "brush", 1.02 }, { "PermanentMarker", "marker", 1.06 }, { "Oswald", "poster", 1.06 } } :: { { any } } do
		if family:find(x[1]) then
			return x[2], x[3]
		end
	end
	return "print", 1.06
end
function Hand.wide(p: any, text: string?): number
	return Widths(text or p.Text, p.TextSize, (Hand.face(p)))
end
-- сколько строк займёт в своей ширине; слово шире места — 99
function Hand.rows(p: any, w: number): number
	local n, line = 0, ""
	for _, part in (p.Text :: string):split("\n") do
		n += 1
		line = ""
		for _, word in part:split(" ") do
			local try = if line == "" then word else line .. " " .. word
			if line ~= "" and Hand.wide(p, try) > w then
				n += 1
				line = word
			else
				line = try
			end
			if Hand.wide(p, line) > w + 2 then
				n += 99
			end
		end
	end
	return n
end
return Hand
