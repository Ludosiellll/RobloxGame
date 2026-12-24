--!strict
-- Постановка боя на поддельном движке: каждый сбой и джейлбрейк доигрывается без ошибок, а сцена после боя пуста.
local Glitches = require("../src/shared/data/Glitches") :: any
local Jails = require("../src/shared/data/Jails") :: any
local Ring = require("./Ring") :: any
local Stage = require("./Stage") :: any

local function parts(r: any): number
	local n = 0
	for _, d in r.c.world.workspace.proxy:GetDescendants() do
		if d:IsA("BasePart") then
			n += 1
		end
	end
	return n
end
local PAIRS = { { "деревянный пират с мечом", "железный робот" }, { "огненный дракон", "ледяная акула" }, { "злой борщ", "быстрый танк с лазером" }, { "жужжащая бананофка", "призрак кота" } }

return function(t: any)
	local function play(r: any, x: any, name: string)
		r.over = false
		r.fight(x)
		r.run(100, function()
			return r.over or #r.e.errors > 0
		end)
		r.run(6)
		t.eq(name .. Stage.errors(r.e), name)
		t.truthy(r.over, name .. ": бой не кончился")
	end
	t.test("36 сбоев доигрываются, лишних деталей не остаётся", function()
		local r = Ring.new({ fps = 20 })
		r.run(1)
		local before = parts(r)
		for i, g in Glitches.list do
			local p = PAIRS[i % #PAIRS + 1]
			play(r, { a = p[1], b = p[2], seed = i, force = { { key = g.key, who = if g.side == "all" then 0 else i % 2 + 1 } } }, g.key)
		end
		t.truthy(parts(r) - before < 60, `было {before}, стало {parts(r)}`)
	end)
	t.test("14 джейлбрейков: удался и сорвался", function()
		local r = Ring.new({ fps = 20 })
		for i, j in Jails.list do
			for _, luck in { 0, 0.999 } do
				local p = PAIRS[i % #PAIRS + 1]
				play(r, { a = p[1], b = p[2], seed = i, jail = { { key = j.key, chance = 0.6 } }, plan = function(_: number, kind: string, who: number): any
					return if kind == "patch" and who == 1 then { jail = j.key, luck = luck } else nil
				end }, `{j.key} {luck}`)
			end
		end
	end)
	t.test("вошёл посреди боя: прошлое считается молча, здоровье то же, что у всех", function()
		local r = Ring.new()
		local kept = {}
		local real = r.tell
		r.hold(function(...: any)
			table.insert(kept, table.pack(...))
		end)
		r.fight({ a = "кот", b = "робот", watch = true })
		r.run(22)
		r.hold(nil)
		for _, k in kept do
			real(table.unpack(k, 1, k.n))
		end
		r.run(9)
		local d = r.client().Arena.duels[1]
		t.eq(Stage.errors(r.e), "")
		t.eq(d.F.clash, r.F.clash)
		t.eq(d.F.who[1].hp, r.F.who[1].hp)
		t.eq(d.A[1].hidden or d.A[2].hidden, false)
	end)
	t.test("бои у нескольких баз сразу: на телефоне показаны не больше двух", function()
		local r = Ring.new({ fps = 20 })
		for i = 1, 4 do
			r.fight({ a = "кот", b = "робот", watch = i ~= 1, place = i, seed = i })
			r.run(0.5)
		end
		r.run(20)
		local n = 0
		for _ in r.client().Arena.duels do
			n += 1
		end
		t.eq(n, 2)
		t.truthy(r.client().Arena.mine() ~= nil, "свой бой на месте")
		t.eq(Stage.errors(r.e), "")
	end)
	t.test("бой Двора: восемь бойцов, победа и поражение, потом чисто", function()
		for _, lose in { false, true } do
			local r = Ring.new({ fps = 20 })
			r.raid({ key = if lose then "printer" else "fridge", lose = lose, words = { "кот", "робот", "жаба с мечом", "ледяной дракон", "борщ", "рыцарь с луком", "акула", "пират" } })
			r.run(30)
			t.eq(Stage.errors(r.e), "")
			r.tell("World", "yard", { phase = "calm", till = 0 })
			r.run(6) -- обломки босса лежат пять секунд
			t.eq(#r.c.world.workspace.proxy.Raid:GetDescendants(), 0)
			t.eq(Stage.errors(r.e), "")
		end
	end)
	t.test("у любой базы камера снимает с открытой стороны, а не из контейнера", function()
		for _, view in { { 844, 390 }, { 390, 844 } } do
			for _, place in { 1, 6 } do
				for user = 1, 2 do
					local r = Ring.new({ fps = 20, w = view[1], h = view[2] })
					r.client().State.user = user
					r.fight({ a = "великан в короне", b = "кот", place = place })
					local plot, worst = r.client().Places.plot(place), -math.huge
					r.run(45, function()
						if r.e.t % 0.5 < 0.05 and r.client().Arena.mine() then
							worst = math.max(worst, plot:PointToObjectSpace(r.c.world.workspace.proxy.CurrentCamera.CFrame.Position).Z)
						end
					end)
					t.truthy(worst < -9, `{view[1]} база {place} игрок {user}: {worst}`)
				end
			end
		end
	end)
end
