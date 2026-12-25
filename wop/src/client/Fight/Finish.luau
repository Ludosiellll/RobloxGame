--!strict
-- Смешной конец по приёму добивания. Боец уже не живёт сам — его ведёт сценка; сценки лежат в FinishA…FinishD.
-- focus — точки, которые камера держит в кадре вместе с победителем (план finish).
local Actor = require("./Actor")
local Acts = require("./Acts")
local Duel = require("./Duel")
local FinishKit = require("./FinishKit")
local Items = require("./Items")
local Puppet = require("../Puppet") :: any
local State = require("../State")

type D = Duel.Duel
type Last = FinishKit.Last
local Finish = {}
local SCENES: { [string]: FinishKit.Scene } = {}
for _, list in { require("./FinishA"), require("./FinishB"), require("./FinishC"), require("./FinishD") } :: { any } do
	for name, s in list do
		SCENES[name] = s
	end
end
Finish.scenes = SCENES

-- вид приёма → его концы; words — рассыпался на слова промпта (Ending)
local OF: { [string]: { string } } = {
	throw = { "carry", "glass", "rocket" }, shot = { "carry", "deflate", "drill" }, slam = { "sticker", "nail" }, slash = { "neat", "slices", "words" },
	bite = { "deflate", "gulp" }, kick = { "ropes", "glass", "rocket" }, charge = { "ropes", "drill", "glass" }, melee = { "ropes", "rocket", "nail" },
	beam = { "ash", "statue", "hole" }, swarm = { "swarm", "strip" }, heal = { "pillow", "balloon", "bubble" }, shield = { "pillow", "ropes", "balloon" }, counter = { "ropes", "pillow", "sticker" },
	cast = { "frog", "tiny", "words" },
}
-- у волшебства и луча конец по стихии
local MAGIC: { [string]: { string } } = {
	fire = { "ash", "rocket", "frog" }, ice = { "cube", "statue" }, water = { "bubble", "frog" }, electric = { "ash", "tiny", "strip" }, nature = { "frog", "balloon" }, metal = { "statue", "nail" },
	dark = { "hole", "tiny" }, light = { "statue", "tiny", "words" }, poison = { "frog", "balloon" }, wind = { "whirl", "balloon" },
}
-- у приёма бойца свои концы: сначала самый узнаваемый, вторым — запасной, чтобы два боя подряд не кончились одинаково
local TRICK: { [string]: { string } } = {
	web = { "cocoon", "strip" }, stretch = { "sling", "balloon" }, lightning = { "zap", "ash" }, fire = { "ash", "rocket" }, ice = { "cube", "statue" }, smash = { "nail", "sticker" },
	shadow = { "hole", "tiny" }, beam = { "boots", "words" }, magic = { "frog", "bubble" }, claws = { "slices", "deflate" }, sound = { "rattle", "glass" }, poison = { "puddle", "frog" },
	food = { "pie", "gulp" }, wind = { "whirl", "carry" }, tech = { "upload", "rocket" }, clones = { "mob", "ropes" },
}
Finish.of, Finish.magic, Finish.trick = OF, MAGIC, TRICK

function Finish.list(last: Last?): { string }
	if not last or not last.move then
		return { "words" }
	end
	if last.trick and TRICK[last.trick] then
		return TRICK[last.trick]
	end
	local kind = last.move.kind
	local far = kind == "beam" or kind == "cast" or kind == "shot" and not Items.of(last.move)
	return if far and MAGIC[last.el] then MAGIC[last.el] else OF[kind] or { "words" }
end
-- Какой покажем: по очереди, чтобы два боя подряд не кончились одинаково. nil — рассыпался на слова.
local seen: { [string]: number } = {}
local tick = 0
function Finish.pick(last: Last?): string?
	local best, old = "words", math.huge
	for _, name in Finish.list(last) do
		if (seen[name] or 0) < old then
			best, old = name, seen[name] or 0
		end
	end
	tick += 1
	seen[best] = tick
	return if best == "words" then nil else best
end

-- Начать сценку; возвращает её длину в секундах показа.
function Finish.play(d: D, who: number, name: string, last: Last, dir: Vector3): number
	local a, s = d.A[who], SCENES[name]
	local P = a.P -- на итог проигравший может вернуться с новой куклой (Ending)
	a.gone = true
	d.fx.left = s.stay == true
	Puppet.mood(a.P, "dizzy")
	Duel.look(d, "finish", 3 - who, s.dur + 0.4)
	local act: Acts.Act
	act = Acts.add(d, if s.stay then math.huge else s.dur, function(x)
		return s.make(x, d, who, last, dir)
	end)
	local own = act.done
	act.done = function()
		local late: (() -> ())? = (act :: any).late
		if late then
			late()
		end
		if own then
			own()
		end
		Puppet.destroy(P)
		d.fx.focus = nil
	end
	if s.text then
		Duel.cue(d, 0.45, function()
			Duel.caption(d, State.tr(s.text :: string), State.color((if who == 1 then d.m.b else d.m.a).ai))
		end)
	end
	local foe = d.A[3 - who]
	Duel.cue(d, 0.35, function()
		if not foe.gone then
			foe.turned = { z = d.cam * 5, till = s.dur, back = false }
			Puppet.mood(foe.P, "happy")
			Actor.play(foe, "taunt", { fade = 0.15 })
		end
	end)
	return s.dur
end

return Finish
