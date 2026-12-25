--!strict
-- Пятнадцать повадок (паспорт бойца, поле way): имя → как двигается.
local Way = require("./Way")
local list: { [string]: Way.Way } = {}
for _, part in { require("./WayHeavy"), require("./WayQuick"), require("./WayOdd"), require("./WayGrand"), require("./WaySmall") } :: { any } do
	for name, way in part do
		list[name] = way
	end
end
return list
