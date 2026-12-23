--!strict
-- Все перемещения частей за кадр копятся здесь и уходят одним BulkMoveTo: на телефоне это главный запас скорости.
-- Main вызывает flush один раз, после всех step.

local Batch = {}

local parts: { BasePart } = {}
local frames: { CFrame } = {}

function Batch.move(part: BasePart, cf: CFrame)
	table.insert(parts, part)
	table.insert(frames, cf)
end

function Batch.flush()
	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(parts)
		table.clear(frames)
	end
end

return Batch
