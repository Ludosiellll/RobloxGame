--!strict
-- Вещи из kit: куда вешать на каком теле, что прячется под шлемом, чего не повторять. Слово игрока не пропадает: место находится всегда.
local Kit = require("../data/Kit") :: { [string]: any }
local Kits = require("../data/Kits") :: { [string]: any }
local Things = require("../data/Things") :: { [string]: any }
local V = Vector3.new
local rad = math.rad
-- вещи, которые тело держит само (look.wear); словами их не зовут, поэтому в Kits их нет
local WORN: { [string]: string } = { cashpack = "hand", giftbox = "hand2" }

local Gear = {}
local ON: { [string]: { string } } = { skull = { "top" }, hands = { "hand", "hand2" }, behind = { "back" }, mount = { "back" }, ear = { "earR", "earL" }, shoulder = { "shoulderR", "shoulderL" }, feet = { "footR", "footL" } }
-- вещи с крыши машины на двуногом: точка, сдвиг, наклон, масштаб
local WEAR: { [string]: { any } } = {
	cannon = { "neck", V(0.62, 0.08, -0.06), 0, 0.5 }, rockets = { "neck", V(0, 0.04, -0.12), 0, 0.72 }, propeller = { "top", V(0, 0, 0), 0, 0.55 }, siren = { "top", V(0, -0.02, 0), 0, 0.7 },
	dome = { "top", V(0, -0.92, 0), 0, V(1.02, 1.9, 1.02) }, chimney = { "back", V(0, -0.3, -0.16), 0, 0.6 }, sail = { "back", V(0, -0.45, -0.12), 0, 0.62 }, ladder = { "back", V(0, -0.05, -0.08), 90, 0.62 }, cabin = { "back", V(0, -0.3, -0.42), 0, 0.42 },
}
local function set(list: string): { [string]: boolean }
	local out = {}
	for x in list:gmatch("%S+") do
		out[x] = true
	end
	return out
end
-- закрытый шлем прячет волосы целиком; под шапкой чуб убран, а причёска примята и видна по бокам
local HELMET, HAT = set("helmet vikinghelm paperbag"), set("cap policecap hardhat firehat santahat pothat propcap chefhat tophat cowboyhat piratehat wizhat witchhat foilhat")
local HAIR, CREST = set("hair longhair bun clownhair curls"), set("mohawk tuft comb")
local PRESSED = V(0.94, 0.68, 0.9)
-- то, что держится у пасти, а не между глаз; y и z — середина вещи от точки face
local MUZZLE: { [string]: { number } } = { grillz = { -0.255, 0.03 }, bigteeth = { -0.24, 0.02 } }

-- Точка body: вещь слеплена вокруг куба 1×1×1 и растягивается по сетке тела.
function Gear.around(B: any, node: string, mesh: string, k: any, fat: number)
	local e = Kit[mesh]
	if not e then
		B.R.mounts.body = { node = B.R.index[node], cf = CFrame.identity, k = 1 }
		return
	end
	local s: Vector3 = if typeof(k) == "Vector3" then k else Vector3.one * k
	B.R.mounts.body = { node = B.R.index[node], cf = CFrame.new(e.at * s), k = e.size * s * fat }
end

-- Недостающие точки: крыша, зад, перёд, плечи и ступни есть у каждого тела.
local function complete(R: any)
	local M = R.mounts
	local function rel(name: string, from: string, at: Vector3, k: number, flat: boolean?)
		local m = M[from]
		if not M[name] and m then
			local u: number = if type(m.k) == "number" then m.k else 1
			M[name] = { node = m.node, cf = (if flat then CFrame.new(m.cf.Position) else m.cf) * CFrame.new(at * u), k = u * k }
		end
	end
	rel("roof", "top", V(0, -0.02, 0), 0.5)
	rel("rear", "tail", V(0, 0.12, -0.04), 0.6, true)
	rel("front", "chest", V(0, -0.12, 0.04), 0.5, true)
	local b = M.body
	local size: Vector3 = if typeof(b.k) == "Vector3" then b.k else Vector3.one * 0.9 * b.k
	for tag, d in { R = 1, L = -1 } :: { [string]: number } do
		if not M["shoulder" .. tag] then
			M["shoulder" .. tag] = { node = b.node, cf = b.cf * CFrame.new(d * size.X * 0.42, size.Y * 0.24, size.Z * 0.12) * CFrame.Angles(0, if d < 0 then math.pi else 0, 0), k = math.clamp(size.X, 0.6, 1.1) }
		end
		if not M["foot" .. tag] and #R.legs == 0 then
			local low = b.cf.Y - size.Y / 2
			M["foot" .. tag] = { node = b.node, cf = CFrame.new(b.cf.X + d * math.max(0.2, size.X * 0.26), low + 0.02, b.cf.Z + size.Z * 0.12), k = math.clamp(size.X, 0.7, 1.1) }
		end
	end
	if not M.footR then -- у кого лап много, обуты все
		for i, leg in R.legs do
			M["foot" .. i] = { node = leg.foot, cf = CFrame.new(0, -leg.rest.Y, 0), k = 0.85 }
		end
	end
end

local function hang(Build: any, B: any, name: string, worn: any)
	local e, old = Kit[name], Kits[name]
	local on: string? = e and e.on or old and old.on or WORN[name]
	if not on or not (e or Kit[name .. "_2"] or Kit[name .. "_own"] or Kit[name .. "_metal"]) then
		return
	end
	local R, look = B.R, B.look
	if on:sub(1, 4) == "hand" and not R.mounts.hand then
		local w = look.wires or { 0.6, 0, 0.3 }
		Build.wires(B, look.wireson or "hip", w[1], w[2], w[3], w[4])
	end
	local slots: { [string]: string } = { a = "a", b = "b", c = "c" }
	for slot in slots do
		local p = e and e[slot]
		if type(p) == "string" then
			slots[slot] = if p == "0" then "a" elseif p == "1" then "b" elseif p == "2" then "c" else p
		end
	end
	local at: { any } = {}
	local wear, muzzle = WEAR[name], MUZZLE[name]
	if wear and R.family == "biped" then
		local m = R.mounts[wear[1]]
		table.insert(at, { node = m.node, cf = m.cf * CFrame.new(wear[2] * m.k) * CFrame.Angles(rad(wear[3]), 0, 0), k = wear[4] * m.k })
	elseif look.place and look.place[name] then -- своё место на этом теле: { вверх, вперёд, масштаб }
		local p = look.place[name]
		table.insert(at, { node = R.index.torso, cf = CFrame.new(0, p[1], p[2]), k = p[3] })
	elseif muzzle and R.jaw and R.jawpart then
		-- на морде: у края нижней челюсти и вместе с ней
		local j = R.jawpart
		local k = math.clamp(j.size.X / 0.46, 0.55, 1.1)
		table.insert(at, { node = R.index.jaw, cf = CFrame.new(0, j.at.Y + j.size.Y * 0.42 - muzzle[1] * k, j.at.Z + j.size.Z / 2 - muzzle[2] * k - 0.02), k = k })
	elseif on == "feet" and not R.mounts.footR then
		for i in R.legs do
			table.insert(at, R.mounts["foot" .. i])
		end
	else
		for _, point in ON[on] or { on } do
			table.insert(at, R.mounts[point] or R.mounts.body)
		end
	end
	for _, m in at do
		local cf, k = m.cf, m.k
		if worn.hat and HAIR[name] then
			local mid = V(0, -0.42, 0)
			cf, k = cf * CFrame.new((mid - mid * PRESSED) * m.k), PRESSED * m.k
		end
		local o = { at = cf, k = k, tag = "gear" }
		if e then
			Build.one(B, m.node, name, look.tint and look.tint[name] or slots.a, o, "plastic")
		end
		for _, s in Build.SUFFIX do
			if Kit[name .. s[1]] then
				Build.one(B, m.node, name .. s[1], if s[2] == "w" then "w" else slots[s[2]], o, s[3])
			end
		end
	end
end

-- Что из kit уже слеплено на самом теле.
function Gear.sculpted(B: any): { [string]: boolean }
	local out: { [string]: boolean } = {}
	local thing = B.R.family == "thing" and Things[B.f.id or ""]
	for _, list in { B.look.has or {}, thing and thing.has or {} } do
		for _, name in list do
			out[name] = true
		end
	end
	return out
end
-- Спрятано ли name под шапкой из того же набора.
function Gear.hidden(kit: { string }, name: string): boolean
	for _, x in kit do
		if HELMET[x] and (HAIR[name] or CREST[name]) or HAT[x] and CREST[name] then
			return true
		end
	end
	return false
end

function Gear.dress(Build: any, B: any)
	complete(B.R)
	local kit: { string } = B.f.kit or {}
	local skip, worn = Gear.sculpted(B), { hat = false }
	for _, name in kit do
		worn.hat = worn.hat or HAT[name] == true
	end
	for _, name in kit do
		if not skip[name] and not Gear.hidden(kit, name) then
			hang(Build, B, name, worn)
		end
		skip[name] = true
	end
	-- своё в руках: уступает вещи из слов игрока, если рука занята
	local busy: { [string]: boolean } = {}
	for _, name in kit do
		local e = not (B.look.has and table.find(B.look.has, name)) and Kits[name]
		if e then
			busy[e.on] = true
		end
	end
	for _, name in B.look.wear or {} do
		if not busy[WORN[name]] and not busy.hands then
			hang(Build, B, name, worn)
		end
	end
end

return Gear
