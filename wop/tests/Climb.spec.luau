--!strict
-- Лестница после «Новой модели», бесконечная лестница с таблицей, помост золотых.
local Climb = require("../src/shared/core/Climb") :: any
local Conds = require("../src/shared/data/Conds") :: any
local Kit = require("./FightKit") :: any
local Story = require("../src/shared/data/Story") :: any

return function(t: any)
	local k = Kit(t)

	t.test("порядок: первый раз как в истории, потом другой; боссы на местах, никто не потерян, ум растёт", function()
		for i, r in Story.rungs do
			t.eq(Climb.at(0, i - 1).foe, r)
		end
		t.eq(Climb.at(0, 0).conds, nil)
		local last = Climb.order(0)
		for models = 1, 6 do
			local list, seen, moved = Climb.order(models), {}, 0
			t.eq(#list, 48)
			for i, r in list do
				t.truthy(not seen[r.key], r.key)
				seen[r.key] = true
				moved += if last[i] ~= r then 1 else 0
				t.eq(r.boss, i % 6 == 0)
				if r.boss then
					t.eq(r, Story.rungs[i])
				end
				local s, was = Climb.at(models, i - 1), Climb.at(models - 1, i - 1)
				t.truthy(s.skill >= was.skill and s.skill <= 1)
				t.truthy(#s.conds == 3 and s.conds[1] ~= s.conds[2] and s.conds[2] ~= s.conds[3] and Conds.by[s.conds[3]])
			end
			t.truthy(moved >= 30, `на {models} круге сдвинулось {moved}`)
			last = list
		end
		local before = 0
		for n = 1, 200 do
			local s = Climb.endless(743, n)
			t.truthy(s.power + s.skill > before and s.foe.nick)
			before = s.power + s.skill
			t.eq(Climb.endless(743, n), s)
		end
		t.eq({ Climb.rest(0), Climb.rest(4), Climb.rest(7), Climb.rest(10) }, { 0, 0, 5, 10 })
	end)

	t.test("вторая модель: другой соперник, условие своё в каждом раунде", function()
		local e = k.arena()
		k.skilled(e, 1, { models = 1, rung = 2 })
		local c = k.fighter(e, { id = 1, name = "Ann", locale = "ru-ru" })
		k.act(c, "story")
		local s = k.till(e, c, "cond", 3)
		local at = Climb.at(1, 2)
		t.eq({ s.sides[2].nick, s.rung, s.cond }, { at.foe.nick, 3, at.conds[1] })
		t.eq(s.conds, at.conds)
		k.till(e, c, "done", 200)
		local conds = {}
		for _, x in c.log do
			if x[1] == "open" then
				table.insert(conds, x[2].cond)
			end
		end
		t.truthy(#conds >= 2)
		for i, key in conds do
			t.eq(key, at.conds[i])
		end
		k.clean(e)
	end)

	t.test("бесконечная: закрыта новичку; рекорд, веха, побег не спасает, таблица сезона", function()
		local e = k.arena()
		k.skilled(e, 1, { models = 1, endless = { n = 730, run = 6, top = 6, best = 9 }, up = { context = 4, params = 10 } })
		k.skilled(e, 2)
		k.skilled(e, 3, { rung = 48 })
		local c, d, f = k.fighter(e, { id = 1, name = "Ann" }), k.fighter(e, { id = 2, name = "Bob" }), k.fighter(e, { id = 3, name = "Cat" })
		t.eq({ c.me.endless, d.me.endless.open }, { { open = true, run = 6, top = 6, best = 9 }, false } :: any)
		k.act(d, "endless")
		t.eq(d.me.busy, nil)
		k.act(f, "story") -- лестница пройдена: «История» ведёт сюда же
		t.truthy(k.till(e, f, "write", 6).endless)
		k.act(c, "endless")
		local s = k.till(e, c, "write", 6)
		t.eq({ s.kind, s.rung, s.endless, s.best }, { "story", 7, true, 1 } :: any)
		k.on(e, function(need: any) -- победа наверняка
			need("Bout").inside[k.player(e, 1)].sides[2].power = 0.01
		end)
		k.till(e, c, "done", 90)
		e:run(0.2)
		local r = k.told(c, "reward", "fight")
		t.eq({ r.win, r.run, r.best, r.record }, { true, 7, 9, false } :: any)
		t.eq({ c.me.endless.run, c.me.endless.top }, { 7, 7 })
		k.act(c, "leave")
		k.act(c, "endless")
		k.till(e, c, "write", 6)
		e:leave(c)
		e:run(90)
		t.eq(k.saved(e, 1).endless, { n = 730, run = 5, top = 7, best = 9 })
		t.eq(e.sorted["WoP_endless_730"]["1"], 7)
		local board
		for _, x in d.worlds do
			board = if x[1] == "endless" then x[2] else board
		end
		t.eq({ board.top[1].user, board.top[1].points }, { 1, 7 })
		k.clean(e)
	end)

	t.test("помост: чужого мягко ставим рядом, хозяин золота стоит", function()
		local e = k.arena({ owns = { [13] = true }, patch = { ["src/shared/data/Ids.luau"] = function()
			return "return { gold = 13 }"
		end } })
		local a = k.fighter(e, { id = 1, name = "Ann" })
		e.options.owns = {}
		local b = k.fighter(e, { id = 2, name = "Bob" })
		local function put(id: number, x: number, y: number, z: number): any
			return k.on(e, function(need: any): any
				local Places = e.server:require(e.server:service("ReplicatedStorage").proxy.Shared.Places, nil)
				k.player(e, id).Character:PivotTo(Places.vip * e.server.globals.CFrame.new(x, y, z))
				return need("Vip").inside(k.player(e, id).Character.HumanoidRootPart.Position)
			end)
		end
		local function on(id: number): boolean
			return k.on(e, function(need: any): any
				return need("Vip").inside(k.player(e, id).Character.HumanoidRootPart.Position)
			end)
		end
		for id = 1, 2 do
			k.on(e, function()
				k.player(e, id):LoadCharacterAsync()
				k.player(e, id).Character.HumanoidRootPart.Anchored = true -- крыши в этой проверке нет
			end)
		end
		e:run(2)
		local x, y = put(1, 0, 3, 0), put(2, 3, 3, 1)
		t.truthy(x and y)
		e:run(1)
		t.eq({ on(1), on(2) }, { true, false })
		t.truthy((k.told(b, "toast") or ""):find("Помост"), "подсказка")
		t.eq(k.told(a, "toast"), nil)
		put(2, -5.4, 0, -6) -- рядом стоять можно
		local n = #b.tells
		e:run(1)
		t.eq({ on(2), #b.tells }, { false, n } :: any)
		k.clean(e)
	end)
end
