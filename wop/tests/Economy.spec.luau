--!strict
-- Числа экономики и прогон-модель: за сколько минут игры открывается каждый этаж.
local Economy = require("../src/shared/core/Economy")
local Hardware = require("../src/shared/data/Hardware")
local Marks = require("../src/shared/data/Marks")
local Rooms = require("../src/shared/data/Rooms")

local AD, AD_DAY = 0.25, 1 -- как в server/Ads: прибавка к копилке и сколько раз в сутки
local ROOM = { 4, 6, 6, 6, 6, 6 }
local GOALS = { { 1.25, 60 }, { 2, 40 }, { 4, 60 }, { 7, 60 }, { 10, 100 }, { 25, 100 }, { 35, 150 } } -- когда примерно сделано дело первого дня и сколько за него

type Who = { name: string, day: number, visits: number, win: number, pass: boolean, pack: number, all: boolean?, spree: boolean?, ads: boolean?, shy: boolean? }
-- day — минут игры в сутки, visits — на сколько заходов разбиты, pass — «Двойные токены» и «Ночная смена», pack — раз в столько дней покупает коробку токенов, all — каждый день все три пакета, ads — смотрит рекламу на каждом заходе, но не чаще AD_DAY раз в сутки, shy — копит на этаж, а железо берёт, только если окупится за несколько часов
local WHO: { Who } = {
	{ name = "обычный", day = 40, visits = 1, win = 0.5, pass = false, pack = 0 },
	{ name = "активный", day = 120, visits = 3, win = 0.58, pass = false, pack = 0 },
	{ name = "осторожный", day = 40, visits = 1, win = 0.5, pass = false, pack = 0, shy = true },
	{ name = "с рекламой", day = 40, visits = 1, win = 0.5, pass = false, pack = 0, ads = true },
	{ name = "два захода", day = 40, visits = 2, win = 0.5, pass = false, pack = 0 },
	{ name = "два захода с рекламой", day = 40, visits = 2, win = 0.5, pass = false, pack = 0, ads = true },
	{ name = "активный с рекламой", day = 120, visits = 3, win = 0.58, pass = false, pack = 0, ads = true },
	{ name = "платящий", day = 40, visits = 1, win = 0.5, pass = true, pack = 7 },
	{ name = "все пакеты каждый день", day = 40, visits = 1, win = 0.5, pass = true, pack = 0, all = true },
}

local function play(who: Who, days: number): any
	local slots: { [string]: string } = {}
	local floors, tokens, rung, gen, minute = 1, 0, 0, 1, 0
	local first: number? = nil
	local at: { [number]: number }, gens: { [number]: number } = {}, {}
	local mult = if who.pass then 2 else 1
	local rooms: { [string]: boolean } = {}
	local extra = { night = who.pass, rooms = rooms }
	local notable: { { day: number, what: string } } = {} -- что видно с Двора: этаж, пристройка, железо новой ступени
	local best: { [string]: number } = {}
	local function seen(what: string)
		table.insert(notable, { day = minute / who.day, what = what })
	end
	local sum = Economy.base(slots, extra)
	local trainLeft, win = 0, 0

	local function price(slots_: any, slot: string, it: any): number
		local old = slots_[slot] and Hardware.byId[slots_[slot]]
		return it.price - (if old then math.floor(old.price * Economy.sell) else 0)
	end
	-- Лучшая по окупаемости покупка: вычислитель вместе со светом и холодом, которых ему не хватает.
	local function choose(): (any, number)
		local plan, payback = nil, math.huge
		for f = 1, floors do
			local seen = {}
			for n = 1, ROOM[f] do
				local slot = `{f}-compute-{n}`
				local have = if slots[slot] then Hardware.byId[slots[slot]].tier else 0
				if seen[have] then
					continue -- такое же место на этом этаже уже считали
				end
				seen[have] = true
				for _, it in Hardware.list do
					if it.kind ~= "compute" or it.tier <= have or it.tier > Economy.tier("compute", floors) then
						continue
					end
					local try = table.clone(slots)
					local cost = price(try, slot, it)
					try[slot] = it.id
					local s = Economy.base(try, extra)
					for _ = 1, 12 do
						local kind = if next(s.off) then "power" elseif s.hot > 0.15 then "cool" else nil
						if not kind then
							break
						end
						local spot, low = nil :: string?, 99
						for g = 1, floors do
							local id = `{g}-{kind}-1`
							local tier = if try[id] then Hardware.byId[try[id]].tier else 0
							if tier < low then
								spot, low = id, tier
							end
						end
						local up: any = nil
						for _, x in Hardware.list do
							if x.kind == kind and x.tier == math.min(low + 1, 5) and x.tier > low and x.tier <= Economy.tier(kind, floors) then
								up = x
							end
						end
						if not spot or not up then
							break
						end
						cost += price(try, spot, up)
						try[spot] = up.id
						s = Economy.base(try, extra)
					end
					local gain = s.rate - sum.rate
					if gain > 0 and cost / gain < payback then
						plan, payback = { slots = try, cost = cost }, cost / gain
					end
				end
			end
		end
		return plan, payback
	end
	local function shop()
		for _ = 1, 40 do
			local floor = Economy.floorPrice(floors)
			local plan, payback = choose()
			local room: any = nil -- самая дешёвая пристройка; из редких комнат — первая
			for _, r in Rooms.list do
				if r.floor <= floors and not rooms[r.key] and not (r.pick and (rooms.lab or rooms.vault or rooms.gym)) and (not room or r.price < room.price) then
					room = r
				end
			end
			-- на этаж копит, когда до него ближе, чем окупится покупка
			local wait = if floor then math.max(0, floor - tokens) / ((sum.rate * (1 + 120 / who.day) + 15) * mult) else math.huge
			if floor and tokens >= floor then
				tokens -= floor
				floors += 1
				at[floors] = minute
				seen(`этаж {floors}`)
			elseif plan and tokens >= plan.cost and (payback / (if who.shy then 1 else 1 + 120 / who.day) < wait * 1.2 or not first) then
				tokens -= plan.cost
				for _, id in plan.slots do
					local it = Hardware.byId[id]
					if (best[it.kind] or 0) < it.tier then
						best[it.kind] = it.tier
						seen(it.id)
					end
				end
				slots = plan.slots
				sum = Economy.base(slots, extra)
				first = first or minute
			elseif room and tokens >= room.price then
				tokens -= room.price
				rooms[room.key] = true
				sum = Economy.base(slots, extra)
				seen(room.key)
			else
				return
			end
		end
	end

	if who.spree then -- всё за один присест: сколько поддонов подряд до шестого этажа
		local n = 0
		while floors < 6 and n < 500 do
			n += 1
			tokens += Economy.pack(30000, 20, sum.rate)
			shop()
		end
		return n
	end
	local fightIn, choreIn = 1.25, 5
	for day = 1, days do
		if day > 1 then -- пока игрока не было: копилка до предела, обучение, подарок
			local ads = if who.ads then math.min(who.visits, AD_DAY) * AD else 0
			tokens += (who.visits + ads) * math.min(sum.cap, sum.rate * 1440 / who.visits) * mult
			tokens += Economy.gift(day, sum.rate) * mult
			trainLeft -= 1440 - who.day
			if who.pack > 0 and day % who.pack == 0 then
				tokens += Economy.pack(6500, 5, sum.rate)
			end
		end
		if who.all then -- 947 Robux в день
			tokens += Economy.pack(1200, 1, sum.rate) + Economy.pack(6500, 5, sum.rate) + Economy.pack(30000, 20, sum.rate)
		end
		for _ = 1, who.day * 4 do -- по четверти минуты
			minute += 0.25
			tokens += sum.rate * 0.25 * mult
			fightIn -= 0.25
			choreIn -= 0.25
			trainLeft -= 0.25
			local spent = false
			if fightIn <= 0 then
				win += who.win
				local story = rung < 6 or minute % 2 < 1 and rung < 40
				local won = win >= 1 or rung < 3
				win -= if win >= 1 then 1 else 0
				tokens += Economy.fight(if minute < 2 then "tutorial" elseif story then "story" else "duel", won, rung, sum.rate) * mult
				rung += if story and won then 1 else 0
				fightIn = if minute < 12 then 2 else 3.3
				spent = true
			end
			if choreIn <= 0 then
				choreIn = 5 -- замечает чуть больше половины
				tokens += Economy.chore("rat", sum.rate) * mult
			end
			for _, g in GOALS do
				if minute == g[1] then
					tokens += g[2] * mult
				end
			end
			if who.pass and minute == 20 then
				tokens += 600 -- набор новичка
			end
			if trainLeft <= 0 and minute > 1.5 then
				gens[gen] = minute
				trainLeft = Economy.trainTime(gen, sum.compute, 1 - Economy.rooms(rooms, "train")) / 60
				gen += 1
			end
			if spent or minute % 5 == 0 then
				shop()
			end
		end
	end
	return { notable = notable, first = first, at = at, rate = sum.rate, compute = sum.compute, gen = gen, gens = gens, tokens = tokens, floors = floors }
end

return function(t: any)
	t.test("прогон: сроки этажей", function()
		local out: { [string]: any } = {}
		for _, who in WHO do
			local r = play(who, 100)
			out[who.name] = r
			local line = `{who.name}, {who.day} мин в день: первая карта {r.first} мин`
			for f = 2, 6 do
				line ..= if r.at[f] then `; {f} этаж {math.round(r.at[f])} мин ({string.format("%.1f", r.at[f] / who.day)} дн.)` else `; {f} этаж — нет`
			end
			local list = ""
			for _, x in r.notable do
				list ..= ` {x.what}@{string.format("%.1f", x.day)}`
			end
			print(who.name .. ":" .. list)
			print(line .. `; через 100 дней {math.round(r.rate)} в мин; поколение 5 на {r.gens[5]}, 8 на {r.gens[8]}, 10 на {r.gens[10]}, всего {r.gen}`)
		end
		local spree = play({ name = "за раз", day = 40, visits = 1, win = 0.5, pass = true, pack = 0, spree = true }, 1)
		print(`все шесть этажей за один присест: {spree} поддонов по 699 = {spree * 699} Robux`)
		local function between(v: number?, lo: number, hi: number, what: string)
			t.truthy(v and v >= lo and v <= hi, `{what}: {v}, надо {lo}–{hi}`)
		end
		local a = out["обычный"].at
		between(out["обычный"].first, 0, 2, "вторая карта")
		between(a[2], 12, 18, "2 этаж, минут")
		between(a[3], 80, 150, "3 этаж, минут")
		between(a[4], 3 * 40, 5 * 40 + 5, "4 этаж, минут")
		between(a[5], 12 * 40, 14 * 40, "5 этаж, минут")
		between(a[6], 57 * 40, 90 * 40, "6 этаж, минут") -- до пристроек тот же игрок строил его на 55-й день
		-- большие вехи заполняют пустоту между пятым и шестым этажом
		for i, day in { 20, 30, 42, 52 } do
			local m = Marks.list[i]
			for _, name in { "обычный", "осторожный", "платящий" } do
				local at = out[name].gens[m.need] / 40 -- need-е обучение закончено
				print(`{name}: веха {m.key} на {string.format("%.1f", at)} день`)
				between(at, day - 3, day + 3, m.key)
			end
		end
		between(out["осторожный"].at[6], 70 * 40, 95 * 40, "6 этаж у осторожного, минут") -- было 70
		between(out["осторожный"].at[5], 12 * 40, 20 * 40 + 5, "5 этаж у осторожного, минут")
		for _, with in { "с рекламой", "два захода с рекламой", "активный с рекламой" } do -- реклама ускоряет не больше чем на 15 %: при +50 % выходило 21–25
			local plain = out[if with == "с рекламой" then "обычный" else (with:gsub(" с рекламой", ""))].at
			for f = 4, 6 do
				local part = out[with].at[f] / plain[f]
				print(`{with}: {f} этаж за {string.format("%.2f", part)} обычного срока`)
				t.truthy(part >= 0.85 and part <= 1.02, `{with}, {f} этаж: {part}`)
			end
		end
		local n, last, gap, late = 0, 0, 0, 0
		for _, x in out["обычный"].notable do
			n += if x.day * 40 > a[4] and x.day * 40 < a[5] then 1 else 0
			if last > 0 and last < 20 then
				gap = math.max(gap, x.day - last)
			elseif last > 0 and x.day * 40 <= a[6] then
				late = math.max(late, x.day - last)
			end
			last = x.day
		end
		t.truthy(n >= 6, `покупок между 4 и 5 этажом {n}`)
		t.truthy(gap <= 3, `до 20-го дня пусто {gap} дн.`)
		t.truthy(late <= 14, `потом пусто {late} дн.`)
		print(`между 4 и 5 этажом {n} заметных покупок, до 20-го дня самый долгий перерыв {string.format("%.1f", gap)} дн., потом {string.format("%.1f", late)}`)
		between(out["платящий"].at[6], 14 * 40, 40 * 40, "6 этаж за деньги, минут")
		between(out["все пакеты каждый день"].at[6], 5 * 40, 40 * 40, "6 этаж, если каждый день покупать всё, минут")
		between(out["активный"].at[6], 20 * 120, 45 * 120, "6 этаж у активного, минут")
	end)

	t.test("свет, жар и предел копилки", function()
		local s = Economy.base({})
		t.eq(s.compute, Economy.desk)
		t.eq(s.cap, math.round(s.rate * 120))
		-- четыре системных блока розетка не тянет: что не влезло, стоит выключенным
		local four = Economy.base({ ["1-compute-1"] = "c_laptop", ["1-compute-2"] = "c_tower", ["1-compute-3"] = "c_tower", ["1-compute-4"] = "c_tower" })
		t.truthy(four.watts > four.power)
		t.eq(four.off, { ["1-compute-4"] = true })
		local fed = Economy.base({ ["1-compute-1"] = "c_laptop", ["1-compute-2"] = "c_tower", ["1-compute-3"] = "c_tower", ["1-compute-4"] = "c_tower", ["1-power-1"] = "w_strip" })
		t.eq(fed.off, {})
		t.truthy(fed.hot > 0 and fed.hot < 1, `жар {fed.hot}`)
		local fan = Economy.base({ ["1-compute-1"] = "c_laptop", ["1-compute-2"] = "c_tower", ["1-compute-3"] = "c_tower", ["1-compute-4"] = "c_tower", ["1-power-1"] = "w_strip", ["1-cool-1"] = "k_fan" })
		t.eq(fan.hot, 0)
		t.truthy(fan.compute > fed.compute and fan.rate > fed.rate)
		-- железа нет в каталоге — место пустое, а не ошибка
		t.eq(Economy.base({ ["1-compute-1"] = "нет такого" }).compute, Economy.desk)
	end)

	t.test("обучение: второй запуск не дольше минуты, потом не дольше 8 часов", function()
		t.truthy(Economy.trainTime(1, Economy.desk) <= 60 and Economy.trainTime(2, Economy.desk) <= 60)
		local last = 0
		for g = 1, 60 do
			local v = Economy.trainTime(g, Economy.desk)
			t.truthy(v >= last and v <= 8 * 3600, `поколение {g}: {v}`)
			last = v
		end
		t.truthy(Economy.trainTime(8, 100) < Economy.trainTime(8, 50))
		t.truthy(Economy.trainTime(8, 50, 0.85) < Economy.trainTime(8, 50))
	end)

	t.test("неделя: с понедельника", function()
		local monday = 1766361600 -- 22 декабря 2025, 00:00
		t.eq(Economy.week(monday), Economy.week(monday - 1) + 1)
		t.eq(Economy.weekEnd(monday), monday + 7 * 86400)
		t.eq(Economy.weekEnd(monday - 1), monday)
		t.eq(Economy.stars(0), 0)
		t.eq(Economy.stars(14), 2)
		t.eq(Economy.stars(500), 5)
	end)
end
