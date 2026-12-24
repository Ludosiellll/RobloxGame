--!strict
local Build = require("./Build")
local M = {}
for _, n in { "beast", "bird", "dragon", "thing", "machine", "blob", "serpent" } do
	(M :: any)[n] = function(B: Build.Builder)
		Build.node(B, "hip", "root", Vector3.new(0, 1, 0))
	end
end
return M :: any
