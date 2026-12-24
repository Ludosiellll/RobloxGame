--!strict
-- Случайная игра одного: два круга Двора. Остальные части — Soak3, Soak8a, Soak8b; всё устройство в SoakKit.
local Soak = require("./SoakKit") :: any

return function(t: any)
	Soak(t, { players = 1, seed = 1, seconds = 1440, at = 0 })
end
