--!strict
-- 36 сбоев: у каждого своя сценка. Начинается, как только сбой объявлен, чтобы было видно, что чинить; живёт до «Исправь!» или до конца четвёртой стычки.
-- По ключу data/Glitches: dress — как меняется вид (поля Rig), start — что происходит. Сценка возвращает свои Acts, их останавливает stop.
local Actor = require("./Actor")
local Acts = require("./Acts")
local Duel = require("./Duel")
local Extras = require("./Extras")
local Fx = require("../Fx")
local GlitchA = require("./GlitchA")
local GlitchB = require("./GlitchB")
local Glitches = require("@game/ReplicatedStorage/Shared/data/Glitches")
local Puppet = require("../Puppet") :: any

type D = Duel.Duel
local Glitch = {}
local WHITE = Color3.new(1, 1, 1)
local ROWS = table.clone(GlitchA)
for key, row in GlitchB do
	ROWS[key] = row
end

-- who 0 — общий сбой: сценку играют оба
function Glitch.start(d: D, key: string, who: number)
	local row, g = ROWS[key], Glitches.by[key]
	if not row or not g then
		return
	end
	for i, a in d.A do
		local slot = `g{key}{i}`
		if (who == 0 or who == i) and not d.fx[slot] and not a.gone then
			if row.dress then
				Fx.puff(Duel.body(d, i, 0.5), 9, Color3.fromHex("#fbf3e4"), d.u, 1.1, 1.2)
				Actor.dress(a, d, "g" .. key, row.dress)
			end
			if g.side ~= "good" and not a.path then
				Actor.play(a, "glitch", { fade = 0.05 })
			end
			d.fx[slot] = (if row.start and d.near then row.start(d, i, a) else nil) or {}
		end
	end
	Duel.sound(d, "glitch", if g.side == "good" then 1.3 else 0.9, 0.8)
	if g.side == "good" and who > 0 then
		Fx.star(Duel.body(d, who, 0.6), Color3.fromHex("#ffd23c"), 2.4 * d.u, 10)
		Puppet.mood(d.A[who].P, "happy")
	end
end
function Glitch.stop(d: D, key: string, who: number, fixed: boolean?)
	local row = ROWS[key]
	for i, a in d.A do
		local slot = `g{key}{i}`
		local acts = d.fx[slot]
		if (who == 0 or who == i) and acts then
			d.fx[slot] = nil
			for _, x in acts do
				Acts.stop(x)
			end
			if row.stop then
				row.stop(d, a)
			end
			if fixed then -- по голове гаечным ключом — и работает
				Extras.drop(d, "wrench", function()
					return Extras.at(d, i, 0, a.h + 0.8, 0)
				end, 0.16, 0.5, 0.8, function()
					Duel.sound(d, "hit_metal", 1.2)
					Puppet.squash(a.P, 1.1)
					Fx.star(Duel.body(d, i, 1.05), WHITE, 1.4 * d.u, 7)
				end)
			end
			if row.dress and not a.gone then
				Fx.puff(Duel.body(d, i, 0.5), 7, Color3.fromHex("#fbf3e4"), d.u)
				Actor.dress(a, d, "g" .. key, nil)
			end
		end
	end
end

Glitch.rows = ROWS
return Glitch
