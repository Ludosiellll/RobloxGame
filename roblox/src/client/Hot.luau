--!strict
-- Подсветка того, что предлагает большая кнопка: толстый светлый контур. Предмет на это время переезжает
-- в отдельную модель — у вложенных Highlight движок рисует только один.

local Look = require("@game/ReplicatedStorage/Shared/Look")
local Shapes = require("./Shapes")

local Hot = {}

local holder: Model
local homes: { [Shapes.Group]: Instance } = {}

function Hot.start(view: Instance)
	holder = Instance.new("Model")
	holder.Name = "Hot"
	holder.Parent = view
	local h = Instance.new("Highlight")
	h.FillColor = Look.color.rope
	h.FillTransparency = 0.72
	h.OutlineColor = Color3.new(1, 1, 1)
	h.OutlineTransparency = 0
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Adornee = holder
	h.Parent = holder
end

function Hot.set(group: Shapes.Group, on: boolean)
	local home = homes[group]
	if on == (home ~= nil) then
		return
	end
	if on then
		homes[group] = group.home
		group.home = holder
	else
		homes[group] = nil
		group.home = home :: Instance
	end
	if group.shown then
		group.model.Parent = group.home
	end
end

return Hot
