--!strict
-- Почему боец сильнее: связь по смыслу, стихия, материал, условие. Каждая причина — готовая подпись на экран.
local Conds = require("../data/Conds")
local Links = require("../data/Links")
local N = require("../data/Numbers")
local Rules = require("./Rules")

export type Reason = { text: string, args: any?, who: number, v: number, kind: string }
type Tags = { [string]: boolean }
local Why = {}

-- связи разложены по метке нападающего, чтобы не перебирать все пары
local from: { [string]: { Links.Link } } = {}
for _, x in Links.list do
	from[x.a] = from[x.a] or {}
	table.insert(from[x.a], x)
end

-- самая сильная связь: чем точнее метки, тем важнее
function Why.link(a: Tags, b: Tags): Links.Link?
	local best: Links.Link? = nil
	for tag in a do
		for _, x in from[tag] or {} do
			if b[x.b] and (not best or x.w > best.w or x.w == best.w and x.n < best.n) then
				best = x
			end
		end
	end
	return best
end

local function any(tags: Tags, list: { string }): boolean
	for _, k in list do
		if tags[k] then
			return true
		end
	end
	return false
end

-- причины обеих сторон и перевес первого бойца: от -cap до cap
function Why.of(a: Rules.Fighter, b: Rules.Fighter, elA: string, elB: string, cond: string?, cap: number?): ({ Reason }, number)
	local out: { Reason }, sum = {}, 0
	local function add(who: number, kind: string, text: string, v: number)
		table.insert(out, { text = text, who = who, v = v, kind = kind })
		sum += if who == 1 then v else -v
	end
	local pair = { a, b }
	local el = { elA, elB }
	for i = 1, 2 do
		local me, foe = pair[i], pair[3 - i]
		local link = Why.link(me.tags, foe.tags)
		if link then
			add(i, "link", link.ru, if link.w > 1 then N.why.link else N.why.loose)
		end
		local s = N.strong[el[i]] and N.strong[el[i]][el[3 - i]]
		if s then
			add(i, "el", s[1], N.why.el)
		end
		local x = Links.mats[me.stuff or ""] and Links.mats[me.stuff or ""][foe.stuff or ""]
		if x then
			add(i, "mat", x[1], N.why.mat)
		end
		local c = if cond then Conds.by[cond] else nil
		if c then
			if any(me.tags, c.up) then
				add(i, "cond", c.good, N.why.cond)
			end
			if any(me.tags, c.down) then
				add(3 - i, "cond", c.bad, N.why.cond)
			end
		end
	end
	table.sort(out, function(p: Reason, q: Reason)
		return if p.v ~= q.v then p.v > q.v elseif p.who ~= q.who then p.who < q.who else p.text < q.text
	end)
	local top = cap or N.why.cap
	return out, math.clamp(sum, -top, top)
end

return Why
