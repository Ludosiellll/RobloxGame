--!strict
-- Полоски жизни над бойцами чужих боёв: свои крупно показаны на экране.
local Arena = require("./Arena")
local Fx = require("./Fx")
local Places = require("@game/ReplicatedStorage/Shared/Places")
local Ui = require("./Ui")

type Plate = { gui: BillboardGui, spot: Attachment, name: TextLabel, bar: Frame }
local Plates = {}
local pool: { Plate } = {}

local function plate(i: number): Plate
	if not pool[i] then
		local spot = Instance.new("Attachment")
		spot.Parent = workspace.Terrain
		local gui = Ui.make("BillboardGui", nil, { Name = "Plate", Adornee = spot, Size = UDim2.fromOffset(150, 38), AlwaysOnTop = true, LightInfluence = 0, MaxDistance = 100, Enabled = false, ResetOnSpawn = false })
		local name = Ui.text(gui, 0, 0, 150, 22, "", 16, Ui.C.white, true, { TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false })
		Ui.make("UIStroke", name, { Color = Ui.C.ink, Thickness = 2 })
		local back = Ui.frame(gui, 15, 24, 120, 11, Ui.C.ink, 6)
		local bar = Ui.frame(back, 2, 2, 116, 7, Ui.C.red, 4)
		gui.Parent = Fx.folder
		pool[i] = { gui = gui, spot = spot, name = name, bar = bar }
	end
	return pool[i]
end

function Plates.step()
	local n = 0
	for _, s in Arena.shows do
		if s.seen and not s.mine then
			for i, a in s.who do
				if a.pup then
					n += 1
					local p, w = plate(n), s.F.who[i]
					p.spot.WorldPosition = Places.point(s.place, a.x, 0, a.z) + Vector3.new(0, a.pup.height + 0.7 * s.place.unit, 0)
					local nick = if i == 1 then s.m.a.nick else s.m.b.nick
					if p.name.Text ~= nick then
						p.name.Text = nick
					end
					p.bar.Size = UDim2.fromOffset(math.max(0, 116 * w.hp / w.hpMax), 7)
					p.gui.Enabled = true
				end
			end
		end
	end
	for i = n + 1, #pool do
		pool[i].gui.Enabled = false
	end
end

return Plates
