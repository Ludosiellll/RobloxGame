--!strict
-- Случайная игра троих: два круга Двора.
local Soak = require("./SoakKit") :: any

return function(t: any)
	Soak(t, { players = 3, seed = 2, seconds = 1440, at = 0 })
end
