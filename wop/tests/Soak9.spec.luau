--!strict
-- Случайная игра девятерых: баз восемь, одному всегда не хватает.
local Soak = require("./SoakKit") :: any

return function(t: any)
	Soak(t, { players = 9, seed = 5, seconds = 760, at = 90 })
end
