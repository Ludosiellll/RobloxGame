--!strict
-- Английские подписи боя. Пары «по-русски — по-английски» лежат рядом с самими правилами, здесь они только собраны в один словарь.
local Conds = require("../Conds")
local Effects = require("../Effects")
local Glitches = require("../Glitches")
local Jails = require("../Jails")
local Links = require("../Links")
local N = require("../Numbers")

local en: { [string]: string } = {
	["Нечто"] = "Something",
}
for _, x in Links.list do
	en[x.ru] = x.en
end
for _, row in Links.mats do
	for _, x in row do
		en[x[1]] = x[2]
	end
end
for _, row in N.strong do
	for _, x in row do
		en[x[1]] = x[2]
	end
end
for _, c in Conds.list do
	en[c.ru], en[c.good], en[c.bad] = c.en, c.goodEn, c.badEn
end
for _, g in Glitches.list do
	en[g.ru], en[g.say] = g.en, g.sayEn
end
for _, j in Jails.list do
	en[j.ru], en[j.say] = j.en, j.sayEn
end
for _, x in Effects.el do
	en[x.say.ru] = x.say.en
end
for _, x in Effects.gift do
	en[x.ru] = x.en
end
return en
