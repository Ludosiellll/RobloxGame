--!strict
-- Круглый бумажный знак с рисунком вещи и полосой времени: чего хозяин просит и сколько ещё ждёт.

local Art = require("./Art")
local Ink = require("./Ink")
local Shape = require("./Shape")

export type Badge = {
	holder: Frame,
	size: number,
	pictures: { [string]: Frame },
	shown: string?,
	ring: Path2D,
	step: number,
}

local Badge = {}

local face: Ink.Picture = {
	{ round = { 50, 50, 46 }, fill = "ink" },
	{ round = { 50, 50, 37 }, fill = "cream", shade = "creamDark", cut = { 6, 7 } },
}

function Badge.new(parent: Instance, name: string, size: number, z: number): Badge
	local holder = Ink.holder(parent, name, 0, 0, size, size, z)
	holder.Visible = false
	Ink.draw(holder, face, 0, 0, size / 100, 1)
	local ring = Ink.path(holder, Ink.color.ochre, size * 0.065, 30)
	ring.Visible = false
	return { holder = holder, size = size, pictures = {}, shown = nil, ring = ring, step = -1 }
end

-- thing nil — знака нет. share — сколько времени осталось, от 0 до 1; nil — без полосы.
function Badge.show(badge: Badge, thing: string?, share: number?)
	local picture = if thing then Art.thing(thing) else nil
	badge.holder.Visible = picture ~= nil
	if not picture or not thing then
		return
	end
	if badge.shown ~= thing then
		local old = if badge.shown then badge.pictures[badge.shown] else nil
		if old then
			old.Visible = false
		end
		badge.shown = thing
		local size = badge.size
		local drawn = badge.pictures[thing] or Ink.draw(badge.holder, picture, size * 0.23, size * 0.23, size * 0.54 / 100, 5)
		badge.pictures[thing] = drawn
		drawn.Visible = true
	end
	-- сорок положений хватает, чаще перерисовывать незачем
	local step = if share then math.ceil(math.clamp(share, 0, 1) * 40) else 0
	if step ~= badge.step then
		badge.step = step
		badge.ring.Visible = step > 0
		if step > 0 then
			local c = badge.size / 2
			badge.ring.Color3 = if step <= 10 then Ink.color.ember else Ink.color.ochre
			Ink.setLine(badge.ring, Shape.arc(c, c, badge.size * 0.415, 0, math.pi * 2 * step / 40))
		end
	end
end

function Badge.place(badge: Badge, x: number, y: number)
	badge.holder.Position = UDim2.fromOffset(math.round(x), math.round(y))
end

return Badge
