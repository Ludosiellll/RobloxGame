--!strict
-- Свалка, расстановка: где стоит команда, куда бежит бьющий, какие удары показать крупно, на кого смотрит камера. Чистые функции, проверяются тестами.
-- Места — в единицах боя, как у обычного боя: X вдоль ринга, Z к камере. Своя команда всегда слева.
type Event = { t: number, k: string, who: number, v: any }
export type Spot = { x: number, z: number }
export type Man = { team: number, seat: number, front: number, mine: boolean? } -- front: сколько тела впереди
local Plan = {}
Plan.X, Plan.Z = 9, 3.7 -- канаты
Plan.OUT = 10.5 -- лежащие за ними
Plan.BIG, Plan.WINDOW = 3, 0.35 -- крупных ударов одновременно

-- Строй в два ряда вразбежку, как на командном снимке: дальние стоят в просветах ближних. Последнее место — ближе всех к камере и к середине, оно у своего бойца
local HOME: { { Spot } } = {
	{ { x = 2.6, z = 0.4 } },
	{ { x = 4.6, z = -1.5 }, { x = 2.3, z = 1.3 } },
	{ { x = 4.3, z = -1.9 }, { x = 6.3, z = 1.2 }, { x = 2.3, z = 1.6 } },
	{ { x = 7.8, z = -1.8 }, { x = 4.2, z = -2 }, { x = 6.3, z = 1.2 }, { x = 2.3, z = 1.6 } },
}
local OUT: { { number } } = { { 0 }, { -1.6, 1.6 }, { -2.4, 0, 2.4 }, { -2.9, -1, 1, 2.9 } }
-- места схваток: ближний ряд и дальний, тоже вразбежку
local MEET: { Spot } = { { x = -1.2, z = 1.6 }, { x = 5.4, z = 1.3 }, { x = -4.9, z = -1.8 }, { x = 2.1, z = -2 }, { x = -7, z = 1.2 } }

-- место в строю; n — сколько в команде, left — команда слева
function Plan.home(seat: number, n: number, left: boolean): Spot
	local all = HOME[math.clamp(n, 1, 4)]
	local s = all[math.clamp(seat, 1, #all)]
	return { x = if left then -s.x else s.x, z = s.z }
end
-- дальний ряд: этим бойцам хватит деталей попроще
function Plan.far(seat: number, n: number): boolean
	return Plan.home(seat, n, true).z < 0
end
-- Дорожка: свой боец и тот, кто против него, — на ближней к камере, чтобы никто не заслонял
function Plan.lane(seat: number, mine: number, n: number): number
	return if mine == 0 or mine > n then seat elseif seat == mine then n elseif seat == n then mine else seat
end
-- место за канатами: там лежат и кидаются
function Plan.out(seat: number, n: number, left: boolean): Spot
	local all = OUT[math.clamp(n, 1, 4)]
	return { x = (if left then -1 else 1) * Plan.OUT, z = all[math.clamp(seat, 1, #all)] }
end

-- Куда бежит каждый: каждая пара сходится на своём месте, третий бьёт сбоку, стрелки стоят. order[i] нет — боец лежит. far[i] — бьёт издалека
function Plan.meet(men: { Man }, home: { Spot }, foe: { [number]: number }, up: { boolean }, far: { boolean }): { Spot }
	local out: { Spot } = {}
	local busy: { [number]: number } = {} -- сколько уже идут на этого
	for i in men do
		out[i] = { x = home[i].x, z = home[i].z }
	end
	local free = table.clone(MEET)
	local function where(i: number, j: number): Spot -- ближайшее свободное место схватки, своему — в ближнем ряду
		local x, z = (home[i].x + home[j].x) / 2, (home[i].z + home[j].z) / 2
		local best, far = 1, math.huge
		for k, s in free do
			local d = (s.x - x) ^ 2 + (s.z - z) ^ 2 + (if s.z < 0 and (men[i].mine or men[j].mine) then 40 else 0)
			if d < far then
				best, far = k, d
			end
		end
		return table.remove(free, best) or { x = x, z = z }
	end
	local order = {} -- свой выбирает первым
	for i, m in men do
		table.insert(order, if m.mine then 1 else #order + 1, i)
	end
	for _, i in order do -- пары
		local m, j = men[i], foe[i]
		if up[i] and j and not busy[i] and up[j] and foe[j] == i then
			local reach = (m.front + men[j].front) / 2 + 0.15
			local s = if home[j].x > home[i].x then 1 else -1
			if far[i] and far[j] then
				continue
			elseif far[i] or far[j] then -- ближний добегает до стрелка
				local a, b = if far[i] then j else i, if far[i] then i else j
				out[a] = { x = home[b].x - (if home[b].x > home[a].x then 1 else -1) * reach * 2, z = home[b].z }
			else
				local c = where(i, j)
				local x, z = c.x, c.z
				out[i], out[j] = { x = x - s * reach, z = z - 0.1 }, { x = x + s * reach, z = z + 0.1 }
			end
			busy[i], busy[j] = 1, 1
		end
	end
	-- Остальные окружают: второй встаёт за спиной врага, третий и четвёртый — с боков, ближе к середине ринга. Сначала место получает тот, на кого идут
	local done: { [number]: boolean } = {}
	local function join(i: number)
		local m, j = men[i], foe[i]
		if done[i] then
			return
		end
		done[i] = true
		if up[i] and j and up[j] and foe[j] ~= i and not far[i] then
			join(j)
			local n = busy[j] or 0
			busy[j] = n + 1
			local s = (if home[i].x < home[j].x then -1 else 1) * (if n % 2 == 1 then -1 else 1)
			local reach = m.front + men[j].front + 0.2
			local dz = if n < 2 then 0 else (if out[j].z > 0 then -1 else 1) * reach * 0.8
			out[i] = { x = math.clamp(out[j].x + s * reach * (if n < 2 then 1 else 0.6), -Plan.X + 0.8, Plan.X - 0.8), z = math.clamp(out[j].z + dz, -Plan.Z + 0.5, Plan.Z - 0.5) }
		end
	end
	for i in men do
		join(i)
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
-- Повтор как в кино: на ринге только двое, стоят рядом и поперёк кадра. down — герой лежит за канатами. Возвращает место героя, второго и куда второй падает
function Plan.pair(left: boolean, down: boolean, reach: number, far: boolean): (Spot, Spot, Spot)
	local s = if left then -1 else 1
	local at: Spot = if down then { x = s * Plan.OUT, z = 0.6 } else { x = s * (if far then 3 else reach / 2), z = 0.6 }
	local foe: Spot = { x = at.x - s * (if down then 5.4 elseif far then 6 else reach), z = 0.6 }
	return at, foe, { x = foe.x - s * 3.4, z = 0.2 }
end

return Plan
