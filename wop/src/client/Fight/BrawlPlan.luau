--!strict
-- Свалка, расстановка: где стоит команда, куда бежит бьющий, какие удары показать крупно, на кого смотрит камера. Чистые функции, проверяются тестами.
-- Места — в единицах боя, как у обычного боя: X вдоль ринга, Z к камере. Своя команда всегда слева.
type Event = { t: number, k: string, who: number, v: any }
export type Spot = { x: number, z: number }
export type Man = { team: number, seat: number, front: number } -- front: сколько тела впереди
local Plan = {}
Plan.X, Plan.Z = 7.5, 4.4 -- канаты
Plan.OUT = 8.9 -- лежащие за ними
Plan.BIG, Plan.WINDOW = 3, 0.35 -- крупных ударов одновременно

local LANE: { { number } } = { { 0 }, { -1.7, 1.7 }, { -2.7, 0, 2.7 }, { -3.3, -1.1, 1.1, 3.3 } }

-- место в строю; n — сколько в команде, left — команда слева
function Plan.home(seat: number, n: number, left: boolean): Spot
	local lanes = LANE[math.clamp(n, 1, 4)]
	local z = lanes[math.clamp(seat, 1, #lanes)]
	return { x = (if left then -1 else 1) * (2.7 + (if seat % 2 == 0 then 1 else 0)), z = z }
end
-- Дорожка: свой боец и тот, кто против него, — на ближней к камере, чтобы никто не заслонял
function Plan.lane(seat: number, mine: number, n: number): number
	return if mine == 0 or mine > n then seat elseif seat == mine then n elseif seat == n then mine else seat
end
-- место за канатами: там лежат и кидаются
function Plan.out(seat: number, n: number, left: boolean): Spot
	local h = Plan.home(seat, n, left)
	return { x = (if left then -1 else 1) * Plan.OUT, z = h.z * 0.9 }
end

-- Куда бежит каждый: пара сходится посередине, третий бьёт сбоку, стрелки стоят. order[i] нет — боец лежит. far[i] — бьёт издалека
function Plan.meet(men: { Man }, home: { Spot }, foe: { [number]: number }, up: { boolean }, far: { boolean }): { Spot }
	local out: { Spot } = {}
	local busy: { [number]: number } = {} -- сколько уже идут на этого
	for i in men do
		out[i] = { x = home[i].x, z = home[i].z }
	end
	for i, m in men do -- пары
		local j = foe[i]
		if up[i] and j and j > i and up[j] and foe[j] == i then
			local reach = (m.front + men[j].front) / 2 + 0.15
			local s = if home[j].x > home[i].x then 1 else -1
			local x, z = (home[i].x + home[j].x) / 2, (home[i].z + home[j].z) / 2
			if far[i] and far[j] then
				continue
			elseif far[i] or far[j] then -- ближний добегает до стрелка
				local a, b = if far[i] then j else i, if far[i] then i else j
				out[a] = { x = home[b].x - (if home[b].x > home[a].x then 1 else -1) * reach * 2, z = home[b].z }
			else
				out[i], out[j] = { x = x - s * reach, z = z - 0.1 }, { x = x + s * reach, z = z + 0.1 }
			end
			busy[i], busy[j] = 1, 1
		end
	end
	for i, m in men do -- остальные заходят сбоку
		local j = foe[i]
		if up[i] and j and up[j] and foe[j] ~= i and not far[i] then
			local n = busy[j] or 0
			busy[j] = n + 1
			local s = if home[i].x < home[j].x then -1 else 1
			local reach = m.front + men[j].front + 0.2
			local dz = if n == 0 then 0 else (if home[i].z < home[j].z then -1 else 1) * reach * 0.8
			out[i] = { x = math.clamp(out[j].x + s * reach * (if n == 0 then 1 else 0.6), -Plan.X + 0.8, Plan.X - 0.8), z = math.clamp(out[j].z + dz, -Plan.Z + 0.5, Plan.Z - 0.5) }
		end
	end
	return out
end

-- Какие удары хода крупные: последний для кого-то, мои, общий, победные. В любые 0,35 с не больше трёх. me — номер своего бойца
function Plan.big(ev: { Event }, me: number?): { [Event]: boolean }
	local out: { [any]: boolean } = {}
	local fell: { [number]: boolean } = {}
	for _, e in ev do
		if e.k == "ko" then
			fell[e.who] = true
		end
	end
	local list: { { e: any, v: number } } = {}
	for _, e in ev do
		if e.k == "hurt" then
			local v: any = e.v
			local mine = me ~= nil and (e.who == me or v.by == me)
			table.insert(list, { e = e, v = (if fell[e.who] and v.hp <= 0 then 200 else 0) + (if mine then 100 else 0) + (if v.team then 60 else 0) + (if v.big then 30 else 0) + v.d })
		end
	end
	table.sort(list, function(a: any, b: any)
		return if a.v == b.v then a.e.t < b.e.t else a.v > b.v
	end)
	for _, x in list do
		out[x.e] = true
		for a: any in out do
			local n = 0
			for b: any in out do
				n += if b.t >= a.t and b.t < a.t + Plan.WINDOW then 1 else 0
			end
			if n > Plan.BIG then
				out[x.e] = nil
				break
			end
		end
	end
	return out
end

-- Один крупный план за ход: кто-то упал, иначе мой удар, иначе общий. nil — весь ход общим планом. Возвращает миг, кого и второго
function Plan.look(ev: { Event }, me: number?): (number?, number, number?)
	local best: Event?, top = nil, 0
	for _, x in ev do
		local e: any = x
		local v = 0
		if e.k == "hurt" and e.v.hp <= 0 then
			v = 100 + (if me and (e.who == me or e.v.by == me) then 50 else 0)
		elseif e.k == "hurt" and me and (e.v.by == me or e.who == me and e.v.big) and not e.v.toss then
			v = 40 + e.v.d
		elseif e.k == "hold" then
			v = 90
		end
		if v > top then
			best, top = e, v
		end
	end
	if not best then
		return nil, 0, nil
	end
	return best.t, best.who, best.v.by
end

-- Что повторить: события момента с этим бойцом и тем, кого он ударил
function Plan.replay(ev: { Event }, m: { i: number, foe: number?, t: number }): { Event }
	local out = {}
	for _, e in ev do
		local by, foe = (e.v :: any).by, (e.v :: any).foe or (e.v :: any).ally
		local mine = e.who == m.i and (e.k == "strike" and (foe == m.foe or not m.foe) or e.k == "toss" or e.k == "hold") or by == m.i and (e.who == m.foe or not m.foe)
		if mine or e.who == m.i and e.k == "hurt" and not m.foe then
			table.insert(out, e)
		end
	end
	return out
end

return Plan
