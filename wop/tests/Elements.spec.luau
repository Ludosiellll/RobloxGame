--!strict
-- Стихия слышна в прилагательном любого рода, числа и падежа.
local Rules = require("../src/shared/core/Rules")

local HARD = { "ый", "ого", "ому", "ым", "ом", "ая", "ой", "ую", "ое", "ые", "ых", "ыми" }
local SOFT = { "ий", "его", "ему", "им", "ем", "ая", "ей", "ую", "ее", "ие", "их", "ими" }
local K = { "ий", "ого", "ому", "им", "ом", "ая", "ой", "ую", "ое", "ие", "их", "ими" }
local OY = { "ой", "ого", "ому", "ым", "ом", "ая", "ую", "ое", "ые", "ых", "ыми" }
local RU: { [string]: { { any } } } = {
	fire = { { "огненн", HARD }, { "пламенн", HARD }, { "горящ", SOFT }, { "горяч", SOFT }, { "раскалённ", HARD }, { "жарк", K }, { "лавов", HARD }, { "пылающ", SOFT } },
	ice = { { "ледян", OY }, { "ледов", HARD }, { "снежн", HARD }, { "морозн", HARD }, { "холодн", HARD }, { "замёрзш", SOFT }, { "замороженн", HARD } },
	electric = { { "электрическ", K }, { "молниеносн", HARD }, { "грозов", OY }, { "громов", OY }, { "наэлектризованн", HARD } },
	water = { { "водян", OY }, { "водн", HARD }, { "морск", K }, { "мокр", HARD }, { "дождлив", HARD }, { "океанск", K }, { "подводн", HARD } },
	nature = { { "травян", OY }, { "лесн", OY }, { "деревянн", HARD }, { "растительн", HARD }, { "природн", HARD } },
	metal = { { "металлическ", K }, { "железн", HARD }, { "стальн", OY }, { "титанов", HARD } },
	dark = { { "тёмн", HARD }, { "мрачн", HARD }, { "теневы", { "м", "ми", "х", "е" } }, { "призрачн", HARD }, { "проклят", HARD } },
	light = { { "светл", HARD }, { "светящ", { "ийся", "аяся", "ееся", "иеся" } }, { "солнечн", HARD }, { "свят", OY }, { "радужн", HARD }, { "сияющ", SOFT } },
	poison = { { "ядовит", HARD }, { "токсичн", HARD }, { "кислотн", HARD }, { "отравленн", HARD } },
	wind = { { "ветрян", OY }, { "воздушн", HARD }, { "ураганн", HARD }, { "штормов", OY } },
}
local EN: { [string]: string } = {
	fire = "fire fiery flaming burning blazing molten magma lava", ice = "ice icy frozen frosty freezing snowy", electric = "electric electrical electrified thunder lightning thundering",
	water = "water watery wet ocean aqua rainy", nature = "nature natural forest leafy grassy plant", metal = "metal metallic iron steel titanium", dark = "dark darkness shadow shadowy ghostly cursed gloomy",
	light = "light sunny holy glowing shining radiant rainbow bright", poison = "poison poisonous toxic acidic venomous", wind = "wind windy stormy airy tornado",
}

return function(t: any)
	for el, rows in RU do
		t.test("русские прилагательные: " .. el, function()
			for _, row in rows do
				for _, e in row[2] do
					t.eq(Rules.elementOf(row[1] .. e), el, row[1] .. e)
				end
			end
		end)
	end
	for el, list in EN do
		t.test("английские прилагательные: " .. el, function()
			for w in list:gmatch("%S+") do
				t.eq(Rules.elementOf(w), el, w)
			end
		end)
	end
	t.test("чужие слова стихией не считаются", function()
		for w in ("мороженое леденец водитель лавка светофор цветной токарь firefighter watermelon window lighter search season кот"):gmatch("%S+") do
			t.eq(Rules.elementOf(w), nil, w)
		end
	end)
end
