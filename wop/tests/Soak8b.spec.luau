--!strict
-- Случайная игра восьмерых: круг второй, с турнира.
local Soak = require("./SoakKit") :: any

return function(t: any)
	Soak(t, { players = 8, seed = 4, seconds = 720, at = 330 })
end
