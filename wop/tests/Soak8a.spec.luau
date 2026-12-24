--!strict
-- Случайная игра восьмерых: круг первый.
local Soak = require("./SoakKit") :: any

return function(t: any)
	Soak(t, { players = 8, seed = 3, seconds = 720, at = 0 })
end
