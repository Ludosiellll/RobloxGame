--!strict
-- Крупная надпись на экране одна: имя приёма, слово дописки, строка внизу, имя легенды.
-- Важная вытесняет мелкую. Кого вытеснили, решает сам: строка внизу возвращается в очередь, остальные пропадают.
local Loud = {}
Loud.RANK = { line = 1, must = 2, name = 3, legend = 4 } -- строка, важная строка, приём или слово дописки, легенда
export type Slot = { rank: number, left: number, drop: () -> () }
local now: Slot? = nil

-- Занять место на sec секунд; nil — сейчас говорит кто-то важнее
function Loud.take(rank: number, sec: number, drop: () -> ()): Slot?
	local was = now
	if was and was.rank > rank then
		return nil
	end
	local slot = { rank = rank, left = sec, drop = drop }
	now = slot
	if was then
		was.drop()
	end
	return slot
end
function Loud.free(slot: Slot?)
	if slot and now == slot then
		now = nil
	end
end
function Loud.busy(): boolean
	return now ~= nil
end
function Loud.step(dt: number)
	local x = now
	if x then
		x.left -= dt
		if x.left <= 0 then -- отпустить забыли: место не держим
			now = nil
			x.drop()
		end
	end
end

return Loud
