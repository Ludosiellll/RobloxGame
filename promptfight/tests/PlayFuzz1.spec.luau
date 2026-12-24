--!strict
local Fuzz = require("./Fuzz") :: any

return function(t: any)
	Fuzz(t, 1)
end
