--!strict
-- Обычные слова, которые совпали с чужими именами: Roblox отказывается их лепить, хотя игрок имел в виду сам предмет или зверя.
-- Берём обычное название того же самого. Героев это не касается: их знает data/Heroes. Проверенные отказом на сервере отмечены в tested.
return {
	tested = "toad",
	-- сетевые прозвища и детские написания
	slang = { kat = "cat", kitteh = "cat", doggo = "dog", doggy = "dog", pupper = "puppy", birb = "bird", snek = "snake", smol = "small", lil = "little", smoll = "small", biggest = "big", thicc = "wide", chonk = "fat", bois = "boy", boi = "boy", gurl = "girl", lazer = "laser", lazers = "lasers", mashine = "machine", glitch = "glitchy pixel monster", tv = "television", trex = "t-rex dinosaur", impostor = "suspicious", imposter = "suspicious", bro = "dude", noobie = "noob", mech = "giant robot" },
	words = {
		thing = "strange creature",
		toad = "frog", daisy = "chamomile flower", peach = "nectarine fruit", bumblebee = "fuzzy striped bee", robin = "small bird with orange chest", minion = "small servant", joker = "jester", wolverine = "stocky dark badger", venom = "poison",
		sonic = "very fast", flash = "bright light", falcon = "hunting hawk", thumper = "bunny", goofy = "silly", dumbo = "elephant", barbie = "fashion doll", tigger = "tiger", simba = "lion", transformer = "transforming car robot", beast = "monster",
		sponge = "bath sponge", stitch = "thread", creeper = "climbing plant", knuckles = "fists", shadow = "dark shade", storm = "thunder cloud",
	},
}
