--!strict
-- Чем дополнить вид, когда игрок его не назвал: одежда обычных людей и существа для непонятых слов. Читает core/Passport.
local function set(list: string): { [string]: boolean }
	local out = {}
	for w in list:gmatch("%S+") do
		out[w] = true
	end
	return out
end
return {
	colors = set("red orange yellow green blue purple pink brown black white gray grey golden silver turquoise cyan crimson scarlet teal lime maroon beige"),
	kinds = { ["rock star"] = "person", ["pop star"] = "person", ["wind elemental"] = "person", ["fire elemental"] = "person", ["hot dog"] = "thing", ["teddy bear"] = "person", ["yellow rubber duck"] = "thing", ["rubber duck"] = "thing", ["bear cub"] = "beast", ["monster truck"] = "car", ["gummy bear"] = "person", ["paper airplane"] = "thing", ["polar bear"] = "beast" },
	guests = set("beast winged fish bug person food"), -- с кем и с чем он — на повадку не влияет
	-- люди без своего вида
	plain = set("man boy girl kid child person woman guy dude friend brother sister mom dad human teenager lady streamer gamer fighter toddler uncle aunt father mother son daughter neighbor student schoolboy schoolgirl actress youtuber"),
	hair = { "messy brown hair", "short black hair", "spiky blond hair", "curly red hair", "long dark hair", "bowl haircut, brown hair", "tall green mohawk", "wavy golden hair", "blue bandana", "grey knitted hat", "backwards yellow cap", "big curly black hair" },
	tops = { "green hoodie", "red checkered shirt", "blue sweater with white stripes", "yellow raincoat", "purple jacket", "orange vest over white shirt", "black leather jacket", "teal t-shirt", "white shirt with red scarf", "brown bomber jacket", "pink sweater", "grey hooded cape" },
	bottoms = { "blue jeans", "black pants and red sneakers", "brown shorts and high socks", "grey sweatpants", "dark pants and big boots", "green shorts and yellow sneakers", "beige pants with patches", "white pants and blue sneakers" },
	outfits = (function(): { [string]: { string } }
		local suits = { "red and gold suit, short white cape", "green suit, black mask band, yellow belt, long cape", "purple suit with silver shoulders, orange cape", "white and blue suit, red scarf, silver gloves", "black suit with yellow stripes, teal cape", "orange suit, dark blue cape, big golden belt" }
		local formal = { "dark blue suit and red tie", "grey suit, round glasses", "black suit, white shirt, bow tie", "brown checkered suit, neat short hair" }
		local ball = { "blue jersey, white shorts, high socks", "yellow jersey, green shorts, white socks", "red and white striped jersey, black shorts" }
		return {
			["teacher lady"] = { "grey hair bun, round glasses, green cardigan, long brown skirt", "red hair bun, big square glasses, white blouse, dark blue skirt", "short curly hair, pearl necklace, purple dress, round glasses" },
			["sports teacher"] = { "red tracksuit with white stripes, whistle on a cord, white cap", "dark blue tracksuit, whistle on a cord, bald head" }, ["gym teacher"] = { "green tracksuit with white stripes, whistle on a cord, white cap" },
			teacher = { "round glasses, brown checkered suit, short grey beard", "square glasses, green knitted vest over white shirt, red tie", "bald head, round glasses, dark blue suit with patches" },
			["cafeteria lady"] = { "white chef cap, white apron over pink dress, curly hair" }, ["school principal"] = formal, director = formal, boss = formal,
			hero = suits, superhero = suits, superheroine = suits, politician = formal, businessman = formal, president = formal,
			player = ball, singer = { "sparkly silver jacket, tall blond hair", "long glittery red dress, curly hair", "white suit with golden stars, black quiff hair" },
			rapper = { "huge red hoodie, thick gold chain, backwards cap", "white tracksuit, gold chain, bucket hat", "black puffy jacket, gold chain, dreadlocks" },
			blogger = { "green hoodie, big headphones", "orange t-shirt, black cap, wide jeans", "blue bomber jacket, spiky dyed hair" }, actor = { "black leather jacket, short dark hair", "white shirt, rolled sleeves, neat beard" },
			scientist = { "white lab coat, wild grey hair, round glasses", "white lab coat, green gloves, bald head" }, wrestler = { "red wrestling singlet, high black boots", "blue shorts, green face paint, white wrist bands" },
		}
	end)(),
	strangers = {
		"purple furry monster with two horns, long arms, yellow belly", "round blue monster with three antennae and striped tail", "green mushroom hat creature with leaf cape", "orange spiky creature with big hands and boots", "tall pink candy creature with curly horns", "grey rock creature with moss hair and glowing cracks",
		"yellow fluffy creature with huge ears and red scarf", "turquoise slime man with bucket hat", "red imp in blue overalls", "striped black and white alien with one tall antenna", "brown teapot headed creature with green gloves", "white cloud creature with golden belt",
	},
}
