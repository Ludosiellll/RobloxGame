--!strict
-- Сами ИИ: попугай chatGPD и кот Clawde. Прокачка видна на них: рост, очки, шапка магистра, плащ и корона новых версий.
local Config = require("./Config")
local Kits = require("./data/Kits")
local Rules = require("./core/Rules")

local Mascots = {}

local function p(s: string, on: string, at: { number }, size: { number }, rot: { number }, c: string): Rules.Part
	return { s = s, on = on, at = at, size = size, rot = rot, c = c, glow = false }
end

local function raw(ai: string, skin: string): (any, { Rules.Part })
	local own = if ai == "gpd" then { "#2fa862", "#c9f0a4", "#ffcf33" } else { "#c4512f", "#ffe6cf", "#3a1c14" }
	for _, s in Config.skins do
		if s.key == skin and s.colors then
			own = s.colors
		end
	end
	if ai == "gpd" then
		return { plan = "bird", colors = own }, {
			p("cone", "head", { 0, 0.62, -0.1 }, { 0.2, 0.6, 0.2 }, { -20, 0, 0 }, "#ffcf33"),
			p("cone", "head", { 0.15, 0.56, -0.2 }, { 0.18, 0.5, 0.18 }, { -34, 0, -18 }, "#ff6a4d"),
			p("cone", "head", { -0.15, 0.56, -0.2 }, { 0.18, 0.5, 0.18 }, { -34, 0, 18 }, "#ff6a4d"),
			p("box", "body", { 0, 0.98, 0.93 }, { 0.62, 0.3, 0.12 }, { 0, 0, 0 }, "#2b2b33"),
		}
	end
	local out = {
		p("cone", "head", { 0.3, 0.55, 0 }, { 0.34, 0.46, 0.2 }, { 0, 0, -10 }, own[1]),
		p("cone", "head", { -0.3, 0.55, 0 }, { 0.34, 0.46, 0.2 }, { 0, 0, 10 }, own[1]),
		p("box", "body", { 0.18, 1.8, 0.45 }, { 0.32, 0.24, 0.12 }, { 0, 0, 20 }, "#1f7d74"),
		p("box", "body", { -0.18, 1.8, 0.45 }, { 0.32, 0.24, 0.12 }, { 0, 0, -20 }, "#1f7d74"),
	}
	for _, s in { -1, 1 } do
		for _, d in { -0.12, 0, 0.12 } do
			table.insert(out, p("cone", "body", { s * 0.82 + d, 0.78, 0.28 }, { 0.09, 0.34, 0.09 }, { 115, 0, 0 }, "#fffaf0"))
		end
	end
	return { plan = "biped", colors = own }, out
end

function Mascots.make(ai: string, skin: string, up: Rules.Levels, version: number): Rules.Fighter
	local r, extra = raw(ai, skin)
	local f = Rules.normalize(r, 4)
	for _, x in extra do
		table.insert(f.extra, x)
	end
	local function wear(kit: string)
		local k = Kits[kit]
		if k then
			for _, x in k.parts do
				table.insert(f.extra, { s = x.s, on = k.on, at = x.at, size = x.size, rot = x.rot, c = if type(x.c) == "string" then x.c else f.colors[(tonumber(x.c) or 1) + 1], glow = x.glow == true })
			end
		end
	end
	if up.training >= 2 then
		wear("glasses")
	end
	if version >= 2 then
		wear("cape")
	end
	if version >= 3 then
		wear("crown")
	elseif up.training >= 4 then -- шапка магистра
		for _, x in { p("box", "top", { 0, 0.1, 0 }, { 0.7, 0.2, 0.7 }, { 0, 0, 0 }, "#2b2b33"), p("box", "top", { 0, 0.24, 0 }, { 1.2, 0.08, 1.2 }, { 0, 0, 0 }, "#2b2b33"), p("box", "top", { 0.5, 0.06, 0.5 }, { 0.08, 0.4, 0.08 }, { 0, 0, 0 }, "#ffd23c") } do
			table.insert(f.extra, x)
		end
	end
	f.scale = 0.9 + up.size * 0.09
	return f
end

return Mascots
