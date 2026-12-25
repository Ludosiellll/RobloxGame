--!strict
-- Контур вместо заливки: удар виден, а тело остаётся своего цвета. Одна подсветка на бойца, создаётся один раз.
local Duel = require("./Duel")

local Rim = {}
function Rim.show(d: Duel.Duel, who: number, color: Color3, sec: number)
	local a = d.A[who]
	if not d.near or a.gone then
		return
	end
	local h: Highlight? = d.fx["rim" .. who]
	if not h then
		local new = Instance.new("Highlight")
		new.Name, new.FillTransparency, new.DepthMode = "Rim", 1, Enum.HighlightDepthMode.Occluded
		new.Parent = d.folder
		d.fx["rim" .. who], h = new, new
	end
	local x = h :: Highlight
	local till = d.t + sec
	d.fx["rimTill" .. who] = till
	x.Adornee, x.OutlineColor, x.OutlineTransparency, x.Enabled = a.P.model, color, 0, true
	Duel.cue(d, sec, function()
		if d.fx["rimTill" .. who] == till then
			x.Enabled = false
		end
	end)
end
return Rim
