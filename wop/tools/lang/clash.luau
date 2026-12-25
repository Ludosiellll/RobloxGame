-- Какие обычные слова наш словарь принимает за свои: «кошелка» — «кош» и «елка», «taxes» — «taxis».
-- lune run tools/lang/clash.luau ПАПКА: читает cand.txt (его пишет build.py), пишет coll.txt. Запускать после правок Nouns и Aliases, потом снова build.py.
local Words = require("../../src/shared/core/Words") :: any
local fs = require("@lune/fs") :: any
local dir = (require("@lune/process") :: any).args[1]

local out = {}
for w in fs.readFile(dir .. "/cand.txt"):gmatch("%S+") do
	local f = Words.look(w)
	local how, own = "look", nil
	if f then
		if f.nv > 0 and f.nv < 100 and f.nv >= math.max(f.tv, f.iv) - 60 then
			own, how = f.own, if f.nv < 50 then "pre" else "end"
		end
	else
		local m = Words.mend(w)
		if m then
			how, own = "mend", table.concat(m, "+")
		else
			f = Words.typo(w)
			if f and f.nv > 0 then
				how, own = "typo", f.fixed
			end
		end
	end
	if own then
		table.insert(out, `{how}\t{w}\t{own}`)
	end
end
fs.writeFile(dir .. "/coll.txt", table.concat(out, "\n"))
